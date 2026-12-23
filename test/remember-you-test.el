;;; remember-you-test.el --- Essential tests for remember-you -*- lexical-binding: t; -*-

;;; Commentary:

;; Run with: emacs --batch -Q -L . -l test/remember-you-test.el -f ert-run-tests-batch-and-exit

;;; Code:

(require 'ert)
(require 'remember-you)

(defun remember-you-test--problems (text)
  "Return the problem messages for TEXT read as an entries file."
  (let ((file (make-temp-file "remember-you-test" nil ".eld" text)))
    (unwind-protect
        (mapcar (lambda (problem) (plist-get problem :message))
                (plist-get (remember-you-read-file file 'entry) :problems))
      (delete-file file))))

(defconst remember-you-test--good-entry
  "(entry method :kind algorithm :title \"A method\" :summary \"Solves it.\" :status candidate
     :credits ((:person ada :role originated :confidence established
                :status proposed :sources (paper)
                :evidence ((:source paper :quote \"SECRET-QUOTE\")))))"
  "A valid entry with one credit and one evidence quote.")

(defun remember-you-test--dataset-problems (entry)
  "Return problem messages for a small dataset holding ENTRY text.
The dataset has one person, ada, and two sources: paper (primary) and
blog (tertiary)."
  (let ((directory (make-temp-file "remember-you-data" t)))
    (unwind-protect
        (progn
          (with-temp-file (expand-file-name "entries.eld" directory) (insert entry))
          (with-temp-file (expand-file-name "people.eld" directory) (insert "(person ada :name \"Ada\")"))
          (with-temp-file (expand-file-name "groups.eld" directory))
          (with-temp-file (expand-file-name "sources.eld" directory)
            (insert "(source paper :type paper :tier primary :title \"P\" :digital-object-identifier \"10.1/x\")
                     (source blog :type web :tier tertiary :title \"B\" :web-address \"https://example.org\")"))
          (mapcar (lambda (problem) (plist-get problem :message))
                  (plist-get (remember-you-load directory) :problems)))
      (delete-directory directory t))))

(defun remember-you-test--entry-with-credit (credit &optional extra)
  "Return entry text with CREDIT text as its only credit and EXTRA fields."
  (format "(entry method :kind algorithm :title \"M\" :summary \"S\" :status candidate %s
             :credits ((:person ada :role originated :confidence established %s)))"
          (or extra "") credit))

(ert-deftest remember-you-test-small-dataset-is-valid ()
  "The small test dataset has no problems, so each rule test breaks one thing."
  (should (null (remember-you-test--dataset-problems
                 (remember-you-test--entry-with-credit ":status proposed :sources (paper)")))))

(ert-deftest remember-you-test-unknown-reference ()
  "A claim that names a missing person or source is reported."
  (let ((messages (remember-you-test--dataset-problems
                   (remember-you-test--entry-with-credit ":status proposed :sources (paper missing-paper)"))))
    (should (seq-some (lambda (message) (string-search "unknown source missing-paper" message)) messages))))

(ert-deftest remember-you-test-verified-needs-scholarly-source ()
  "A verified claim backed only by a tertiary source is reported."
  (let ((messages (remember-you-test--dataset-problems
                   (remember-you-test--entry-with-credit
                    ":status verified :sources (blog) :verified-by \"me\" :verified-on \"2026-12-23\""))))
    (should (seq-some (lambda (message) (string-search "primary or secondary" message)) messages))))

(ert-deftest remember-you-test-accepted-entry-needs-rubric ()
  "An accepted entry with a low rubric total is reported."
  (let ((messages (remember-you-test--dataset-problems
                   (string-replace ":status candidate" ":status accepted"
                                   (remember-you-test--entry-with-credit
                                    ":status proposed :sources (paper)"
                                    ":rubric (:openness 1 :non-triviality 1 :notability 1 :adoption 1 :provenance 1)")))))
    (should (seq-some (lambda (message) (string-search "rubric total" message)) messages))))

(ert-deftest remember-you-test-seed-data-is-valid ()
  "The project's own data loads with no problems."
  (let ((data (remember-you-load)))
    (should (null (plist-get data :problems)))
    (should (> (length (plist-get data :records)) 0))))

(ert-deftest remember-you-test-good-entry-has-no-problems ()
  "A valid entry reads with no problems."
  (should (null (remember-you-test--problems remember-you-test--good-entry))))

(ert-deftest remember-you-test-mistakes-fail-loudly ()
  "Typos, numbers as ids, unknown symbols, repeated keys and bad parentheses are reported."
  (dolist (case '(("(entry x :kind algorithm :titel \"T\" :summary \"S\" :status candidate)" . "unknown key :titel")
                  ("(entry x :kind algorithm :title \"T\" :summary \"S\" :status candidate :source 1984)" . "reads as a number")
                  ("(entry x :kind algoritm :title \"T\" :summary \"S\" :status candidate)" . "not a known entry-kind")
                  ("(entry x :kind algorithm :kind tool :title \"T\" :summary \"S\" :status candidate)" . "appears twice")
                  ("(entry x :kind algorithm :title \"T\"" . "cannot be read")))
    (let ((messages (remember-you-test--problems (car case))))
      (should (seq-some (lambda (message) (string-search (cdr case) message)) messages)))))

(ert-deftest remember-you-test-claim-needs-sources ()
  "A claim without sources is reported."
  (should (remember-you-test--problems
           "(entry x :kind algorithm :title \"T\" :summary \"S\" :status candidate
              :credits ((:person ada :role originated :confidence established :status proposed :sources ())))")))

(ert-deftest remember-you-test-credit-points-from-person-to-work ()
  "A credit edge goes from the person to the entry, and evidence stays out."
  (let* ((file (make-temp-file "remember-you-test" nil ".eld" remember-you-test--good-entry))
         (records (plist-get (remember-you-read-file file 'entry) :records))
         (graph (remember-you-graph records))
         (edge (aref (alist-get 'edges graph) 0)))
    (delete-file file)
    (should (equal (alist-get 'from edge) "person:ada"))
    (should (equal (alist-get 'to edge) "entry:method"))
    (should-not (string-search "SECRET-QUOTE" (json-serialize graph)))))

(ert-deftest remember-you-test-release-shows-only-verified ()
  "A release build drops candidate entries and proposed claims; drafts keep them."
  (let* ((records (plist-get (remember-you-load) :records))
         (entries (lambda (published) (seq-filter (lambda (record) (eq (plist-get record :kind) 'entry)) published))))
    (should (null (funcall entries (remember-you-publish records))))
    (should (funcall entries (remember-you-publish records t)))))

(ert-deftest remember-you-test-takedown-hides-personal-fields ()
  "A takedown request removes personal fields and keeps the record."
  (let* ((record (list :kind 'person :id 'ada
                       :fields (list :name "Ada" :born '(:year 1815) :takedown 'requested
                                     :background '((:kind education :text "Tutored." :status proposed :sources (paper))))))
         (published (plist-get (car (remember-you-publish (list record) t)) :fields)))
    (should (equal (plist-get published :name) "Ada"))
    (should-not (plist-member published :born))
    (should-not (plist-member published :background))))

(ert-deftest remember-you-test-format-keeps-the-data ()
  "Formatting keeps every value and is stable when run twice."
  (let* ((form (car (read-from-string remember-you-test--good-entry)))
         (once (remember-you-format-record form)))
    (should (equal (car (read-from-string once)) form))
    (should (equal (remember-you-format-record (car (read-from-string once))) once))))

(provide 'remember-you-test)
;;; remember-you-test.el ends here
