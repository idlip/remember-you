;;; remember-you.el --- Read, check and export the remember.you graph -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Dilip

;; Author: Dilip <dilip@fossunited.org>
;; Assisted-by: Claude:claude-opus-5-5
;; Version: 0.1.0
;; Package-Requires: ((emacs "30.1"))
;; Keywords: data, tools
;; URL: https://github.com/idlip/remember-you
;; SPDX-License-Identifier: GPL-3.0-or-later

;; This file is not part of GNU Emacs.

;;; Commentary:

;; remember.you is a directory of the humans behind technology.  Its
;; data lives in four Lisp data files under data/: entries.eld,
;; people.eld, groups.eld and sources.eld.  Each file holds records
;; of the form (KIND ID :key value ...).
;;
;; This file reads those records with `read' only, so data never runs
;; as code.  It checks every field against `remember-you-shapes', the
;; one table that defines the data, and writes build/records.json and
;; build/graph.json for any site generator or tool to use.
;;
;; From a shell, `just check' runs `remember-you-batch-check' and
;; `just export' runs `remember-you-batch-export' (see the justfile).
;;
;; In a data buffer, M-x remember-you-format-buffer prints every
;; record with one key per line, in the order the shapes table gives.

;;; Code:

(require 'cl-lib)
(require 'json)
(require 'seq)

;;;; Where things live

(defvar remember-you-root
  (file-name-directory (or load-file-name buffer-file-name default-directory))
  "Directory of the remember.you project, holding data/ and build/.")

(defconst remember-you-files
  '((entry . "entries.eld")
    (person . "people.eld")
    (group . "groups.eld")
    (source . "sources.eld"))
  "The data file for each kind of record, inside the data/ directory.")

;;;; Vocabulary

(defconst remember-you-vocabulary
  '((entry-kind problem algorithm data-structure protocol format language
                tool method law concept writing antecedent)
    (entry-status candidate accepted rejected)
    (claim-status proposed verified rejected)
    (role originated independently-originated posed first-solved improved
          proved designed specified implemented founded maintained
          contributed named popularized)
    (confidence established contested uncertain)
    (link-type solves improves generalizes based-on inspired-by
               influenced-by uses implements forked-from successor-of)
    (basis conceived published presented released announced started
           standardized)
    (background-kind education early-interest work turning-point
                     beyond-computing other)
    (relation influenced-by studied-under tutored-by collaborated-with read)
    (group-kind team lab company foundation committee community university
                school)
    (source-type paper book chapter request-for-comments standard thesis report interview
                 oral-history talk essay manual repository commit
                 mailing-list web encyclopedia database)
    (tier primary secondary tertiary)
    (takedown none requested honoured)
    (antecedent-domain nature mythology literature philosophy mathematics
                       science craft))
  "The allowed symbols of every closed field, by vocabulary name.")

;;;; Shapes

(defconst remember-you-claim-fields
  '((:status (member claim-status) required)
    (:sources (list id) required non-empty)
    (:evidence (list (shape evidence)))
    (:note string)
    (:proposed-by string)
    (:verified-by string)
    (:verified-on day))
  "Fields every claim has, after its own fields.")

(defconst remember-you-shapes
  '((date
     :fields ((:year (range -5000 2100) required)
              (:month (range 1 12))
              (:day (range 1 31))
              (:circa boolean)
              (:basis (member basis))))
    (period
     :fields ((:from (shape date) required)
              (:to (shape date))))
    (identifiers
     :fields ((:wikidata string) (:orcid string) (:dblp string)
              (:openalex string) (:github string) (:website string)
              (:repository string) (:software-heritage string) (:algorithms-dictionary string)))
    (evidence
     :fields ((:source id required)
              (:quote string required)
              (:locator string)))
    (rubric
     :fields ((:openness (range 0 2) required)
              (:non-triviality (range 0 2) required)
              (:notability (range 0 2) required)
              (:adoption (range 0 2) required)
              (:provenance (range 0 2) required)))
    (credit
     :claim t
     :fields ((:person id) (:group id)
              (:role (member role) required)
              (:date (shape date))
              (:period (shape period))
              (:confidence (member confidence) required))
     :exactly-one (:person :group)
     :at-most-one (:date :period))
    (named-after
     :claim t
     :fields ((:person id) (:group id) (:entry id))
     :exactly-one (:person :group :entry))
    (link
     :claim t
     :fields ((:type (member link-type) required)
              (:entry id required)))
    (best-known
     :claim t
     :fields ((:entry id required)
              (:measure string required)
              (:as-of (shape date) required)))
    (background
     :claim t
     :fields ((:kind (member background-kind) required)
              (:text string required)
              (:date (shape date))))
    (influence
     :claim t
     :fields ((:relation (member relation) required)
              (:person id) (:entry id))
     :exactly-one (:person :entry))
    (affiliation
     :claim t
     :fields ((:group id required)
              (:position string)
              (:period (shape period))))
    (own-words
     :fields ((:quote string required)
              (:source id required)
              (:locator string)
              (:context string)
              (:status (member claim-status) required)))
    (author
     :fields ((:person id) (:name string))
     :exactly-one (:person :name))
    (entry
     :fields ((:kind (member entry-kind) required)
              (:title string required)
              (:aliases (list string))
              (:summary string required)
              (:topics (list string))
              (:status (member entry-status) required)
              (:rubric (shape rubric))
              (:first-appeared (shape date))
              (:licence string)
              (:antecedent-domain (member antecedent-domain))
              (:source id)
              (:identifiers (shape identifiers))
              (:credits (list (shape credit)))
              (:named-after (list (shape named-after)))
              (:links (list (shape link)))
              (:best-known (list (shape best-known)))))
    (person
     :fields ((:name string required)
              (:aliases (list string))
              (:born (shape date))
              (:died (shape date))
              (:summary string)
              (:identifiers (shape identifiers))
              (:writings (list id))
              (:background (list (shape background)))
              (:influences (list (shape influence)))
              (:affiliations (list (shape affiliation)))
              (:own-words (list (shape own-words)))
              (:takedown (member takedown))))
    (group
     :fields ((:name string required)
              (:kind (member group-kind) required)
              (:summary string)
              (:identifiers (shape identifiers))))
    (source
     :fields ((:type (member source-type) required)
              (:tier (member tier) required)
              (:title string required)
              (:authors (list (shape author)))
              (:date (shape date))
              (:published-in string)
              (:volume string)
              (:pages string)
              (:digital-object-identifier string)
              (:web-address string)
              (:archived-web-address string)
              (:revision string)
              (:accessed day)
              (:licence string)
              (:note string))
     :at-least-one (:web-address :digital-object-identifier)))
  "Every shape of data, with its fields in the order they are written.
A field is (KEY TYPE FLAG...).  TYPE is string, boolean, id, day,
\(range MIN MAX), (member VOCABULARY), (list TYPE) or (shape NAME).
FLAG is required or non-empty.  A shape with :claim t also takes
`remember-you-claim-fields'.")

(defconst remember-you-edge-fields
  '((entry (:credits . credit) (:named-after . named-after)
           (:links . link) (:best-known . best-known))
    (person (:influences . influence) (:affiliations . affiliation)))
  "Claim lists that become graph edges, by record kind.")

(defun remember-you-shape (name)
  "Return the plist that defines shape NAME."
  (or (alist-get name remember-you-shapes)
      (error "No shape named %s" name)))

(defun remember-you-shape-fields (name)
  "Return the fields of shape NAME in written order, claim fields included."
  (let ((shape (remember-you-shape name)))
    (append (plist-get shape :fields)
            (and (plist-get shape :claim) remember-you-claim-fields))))

;;;; Checking values

(defconst remember-you--id-regexp
  (rx bos (+ (in "a-z" "0-9")) (* "-" (+ (in "a-z" "0-9"))) eos)
  "Ids are lower case words joined by single hyphens.")

(defconst remember-you--day-regexp
  (rx bos (= 4 digit) "-" (= 2 digit) "-" (= 2 digit) eos)
  "Days are written YYYY-MM-DD.")

(defun remember-you-check-value (value type where)
  "Return problem messages for VALUE against TYPE, at WHERE."
  (pcase type
    ('string (unless (stringp value) (list (format "%s: expected a string, got %S" where value))))
    ('boolean (unless (eq value t) (list (format "%s: write t, or leave the key out" where))))
    ('id (remember-you--check-id value where))
    ('day (unless (and (stringp value) (string-match-p remember-you--day-regexp value))
            (list (format "%s: expected \"YYYY-MM-DD\", got %S" where value))))
    (`(range ,low ,high)
     (unless (and (integerp value) (<= low value high))
       (list (format "%s: expected a whole number from %d to %d, got %S" where low high value))))
    (`(member ,vocabulary)
     (unless (memq value (alist-get vocabulary remember-you-vocabulary))
       (list (format "%s: %S is not a known %s" where value vocabulary))))
    (`(list ,element-type) (remember-you--check-list value element-type where))
    (`(shape ,name) (remember-you-check-plist value name where))
    (_ (error "Unknown type %S" type))))

(defun remember-you--check-id (value where)
  "Return problem messages if VALUE at WHERE is not a valid id symbol."
  (cond
   ((numberp value) (list (format "%s: %S reads as a number; ids must start with a letter or hold one" where value)))
   ((or (not (symbolp value)) (keywordp value) (null value))
    (list (format "%s: expected an id symbol, got %S" where value)))
   ((not (string-match-p remember-you--id-regexp (symbol-name value)))
    (list (format "%s: id %S must be lower case words joined by hyphens" where value)))))

(defun remember-you--check-list (value element-type where)
  "Return problem messages for VALUE as a list of ELEMENT-TYPE, at WHERE."
  (if (not (proper-list-p value))
      (list (format "%s: expected a list, got %S" where value))
    (let ((index -1))
      (mapcan (lambda (element)
                (remember-you-check-value element element-type (format "%s[%d]" where (cl-incf index))))
              value))))

(defun remember-you-check-plist (plist name where)
  "Return problem messages for PLIST against shape NAME, at WHERE."
  (if (not (and (proper-list-p plist) (cl-evenp (length plist))))
      (list (format "%s: expected :key value pairs" where))
    (let ((fields (remember-you-shape-fields name)))
      (append (remember-you--check-keys plist fields where)
              (remember-you--check-fields plist fields where)
              (remember-you--check-key-rules plist (remember-you-shape name) where)))))

(defun remember-you--check-keys (plist fields where)
  "Return problems for keys in PLIST, at WHERE, unknown to FIELDS or repeated."
  (let (seen problems)
    (cl-loop for key in plist by #'cddr
             do (cond
                 ((not (assq key fields))
                  (push (format "%s: unknown key %S" where key) problems))
                 ((memq key seen)
                  (push (format "%s: key %S appears twice" where key) problems)))
             (push key seen))
    (nreverse problems)))

(defun remember-you--check-fields (plist fields where)
  "Return problems for the values in PLIST against FIELDS, at WHERE."
  (mapcan (lambda (field)
            (pcase-let ((`(,key ,type . ,flags) field))
              (let ((label (format "%s.%s" where (substring (symbol-name key) 1))))
                (cond
                 ((not (plist-member plist key))
                  (and (memq 'required flags) (list (format "%s: required" label))))
                 ((and (memq 'non-empty flags) (null (plist-get plist key)))
                  (list (format "%s: must not be empty" label)))
                 (t (remember-you-check-value (plist-get plist key) type label))))))
          fields))

(defun remember-you--check-key-rules (plist shape where)
  "Return problems for the key rules of SHAPE that PLIST breaks, at WHERE."
  (let ((count (lambda (keys) (seq-count (lambda (key) (plist-member plist key)) keys))))
    (append
     (when-let* ((keys (plist-get shape :exactly-one)))
       (unless (= (funcall count keys) 1)
         (list (format "%s: needs exactly one of %S" where keys))))
     (when-let* ((keys (plist-get shape :at-most-one)))
       (when (> (funcall count keys) 1)
         (list (format "%s: use only one of %S" where keys))))
     (when-let* ((keys (plist-get shape :at-least-one)))
       (when (zerop (funcall count keys))
         (list (format "%s: needs one of %S" where keys)))))))

;;;; Reading records

(defun remember-you-read-file (file kind)
  "Read records of KIND from FILE.
Return a plist (:records RECORDS :problems PROBLEMS).  A record is a
plist (:kind KIND :id ID :fields FIELDS :file FILE :line LINE)."
  (let (records problems)
    (with-temp-buffer
      (insert-file-contents file)
      (dolist (form (remember-you--read-forms file))
        (pcase-let ((`(,line . ,value) form))
          (if (eq value :unreadable)
              (push (remember-you--problem file line "this form cannot be read; check its parentheses and strings") problems)
            (let ((messages (remember-you--check-form value kind)))
              (if messages
                  (dolist (message messages) (push (remember-you--problem file line message) problems))
                (push (list :kind kind :id (cadr value) :fields (cddr value) :file file :line line) records)))))))
    (list :records (nreverse records) :problems (nreverse problems))))

(defun remember-you--read-forms (file)
  "Return (LINE . FORM) for every top-level form in FILE.
FORM is :unreadable when `read' fails; reading then stops."
  (with-temp-buffer
    (insert-file-contents file)
    (let (forms)
      (catch 'done
        (while (progn (forward-comment (buffer-size)) (not (eobp)))
          (let ((line (line-number-at-pos)))
            (condition-case nil
                (push (cons line (read (current-buffer))) forms)
              ((end-of-file invalid-read-syntax)
               (push (cons line :unreadable) forms)
               (throw 'done nil))))))
      (nreverse forms))))

(defun remember-you--check-form (form kind)
  "Return problem messages for FORM as a record of KIND."
  (cond
   ((not (consp form)) (list (format "expected (%s ID :key value ...), got %S" kind form)))
   ((not (eq (car form) kind)) (list (format "this file holds %s records, not %S" kind (car form))))
   (t (or (remember-you--check-id (cadr form) (format "%s id" kind))
          (remember-you-check-plist (cddr form) kind (format "%s %s" kind (cadr form)))))))

(defun remember-you--problem (file line message)
  "Return a problem for MESSAGE at LINE of FILE."
  (list :file file :line line :message message))

(defun remember-you-load (&optional directory)
  "Read every data file in DIRECTORY, or data/ under `remember-you-root'.
Return a plist (:records RECORDS :problems PROBLEMS), with problems
for ids that repeat within one kind."
  (let ((directory (or directory (expand-file-name "data" remember-you-root)))
        records problems)
    (pcase-dolist (`(,kind . ,name) remember-you-files)
      (let ((result (remember-you-read-file (expand-file-name name directory) kind)))
        (setq records (append records (plist-get result :records))
              problems (append problems (plist-get result :problems)))))
    (list :records records
          :problems (append problems
                            (remember-you--duplicate-ids records)
                            (remember-you-check-rules records)))))

(defun remember-you--duplicate-ids (records)
  "Return problems for RECORDS that share a kind and an id."
  (let ((seen (make-hash-table :test #'equal)) problems)
    (dolist (record records)
      (let ((key (cons (plist-get record :kind) (plist-get record :id))))
        (if (gethash key seen)
            (push (remember-you--problem (plist-get record :file) (plist-get record :line)
                                         (format "%s %s is defined twice" (car key) (cdr key)))
                  problems)
          (puthash key t seen))))
    (nreverse problems)))

;;;; Rules across records

(defconst remember-you-claim-lists
  '((entry :credits :named-after :links :best-known)
    (person :background :influences :affiliations))
  "The claim lists of each record kind.")

(defconst remember-you-scholarly-tiers '(primary secondary)
  "Source tiers that can make a claim verified.")

(defconst remember-you-accept-score 6
  "The lowest rubric total an accepted entry may have.")

(defun remember-you-check-rules (records)
  "Return problems for rules that need more than one record of RECORDS."
  (let ((index (remember-you--index records)))
    (mapcan (lambda (record)
              (mapcar (lambda (message)
                        (remember-you--problem (plist-get record :file) (plist-get record :line) message))
                      (append (remember-you--reference-problems record index)
                              (remember-you--claim-problems record index)
                              (remember-you--record-problems record))))
            records)))

(defun remember-you--index (records)
  "Return a hash table from (KIND . ID) to the record, for RECORDS."
  (let ((index (make-hash-table :test #'equal)))
    (dolist (record records index)
      (puthash (cons (plist-get record :kind) (plist-get record :id)) record index))))

(defun remember-you-claims (record)
  "Return (LOCATION . CLAIM) for every claim in RECORD."
  (let ((fields (plist-get record :fields))
        (name (format "%s %s" (plist-get record :kind) (plist-get record :id))))
    (cl-loop for list-key in (alist-get (plist-get record :kind) remember-you-claim-lists)
             append (cl-loop for claim in (plist-get fields list-key)
                             for position from 0
                             collect (cons (format "%s %s[%d]" name (substring (symbol-name list-key) 1) position)
                                           claim)))))

(defun remember-you--references (record)
  "Return (LOCATION KIND ID) for every record that RECORD points at."
  (let ((fields (plist-get record :fields))
        (name (format "%s %s" (plist-get record :kind) (plist-get record :id))))
    (append
     (cl-loop for (location . claim) in (remember-you-claims record)
              append (remember-you--claim-references location claim))
     (when-let* ((source (plist-get fields :source))) (list (list name 'source source)))
     (mapcar (lambda (source) (list name 'source source)) (plist-get fields :writings))
     (mapcar (lambda (words) (list name 'source (plist-get words :source))) (plist-get fields :own-words))
     (cl-loop for author in (plist-get fields :authors)
              when (plist-get author :person) collect (list name 'person (plist-get author :person))))))

(defun remember-you--claim-references (location claim)
  "Return (LOCATION KIND ID) for every record CLAIM points at."
  (append
   (cl-loop for (key . kind) in '((:person . person) (:group . group) (:entry . entry))
            when (plist-member claim key) collect (list location kind (plist-get claim key)))
   (mapcar (lambda (source) (list location 'source source)) (plist-get claim :sources))
   (mapcar (lambda (item) (list location 'source (plist-get item :source))) (plist-get claim :evidence))))

(defun remember-you--reference-problems (record index)
  "Return messages for references of RECORD that INDEX does not hold."
  (cl-loop for (location kind id) in (remember-you--references record)
           unless (gethash (cons kind id) index)
           collect (format "%s: unknown %s %s" location kind id)))

(defun remember-you--claim-problems (record index)
  "Return messages for claims of RECORD that break a claim rule, using INDEX."
  (cl-loop for (location . claim) in (remember-you-claims record)
           append (append
                   (when (eq (plist-get claim :status) 'verified)
                     (remember-you--verified-problems location claim index))
                   (when (and (eq (plist-get claim :confidence) 'contested) (not (plist-get claim :note)))
                     (list (format "%s: a contested credit needs a note that explains the dispute" location)))
                   (when (and (eq (plist-get claim :role) 'maintained) (not (plist-get claim :period)))
                     (list (format "%s: a maintained credit needs a period" location))))))

(defun remember-you--verified-problems (location claim index)
  "Return messages if verified CLAIM at LOCATION lacks a good source or reviewer.
A good source has a tier in `remember-you-scholarly-tiers'.  INDEX
finds the sources."
  (append
   (unless (seq-some (lambda (source)
                       (memq (plist-get (plist-get (gethash (cons 'source source) index) :fields) :tier)
                             remember-you-scholarly-tiers))
                     (plist-get claim :sources))
     (list (format "%s: a verified claim needs at least one primary or secondary source" location)))
   (unless (and (plist-get claim :verified-by) (plist-get claim :verified-on))
     (list (format "%s: a verified claim needs :verified-by and :verified-on" location)))))

(defun remember-you--record-problems (record)
  "Return messages for rules about RECORD on its own."
  (pcase (plist-get record :kind)
    ('entry (remember-you--entry-problems record))
    ('person (remember-you--person-problems record))))

(defun remember-you--entry-problems (record)
  "Return messages for entry RECORD: kind rules, links and the rubric."
  (let* ((fields (plist-get record :fields))
         (name (format "entry %s" (plist-get record :id)))
         (antecedent (eq (plist-get fields :kind) 'antecedent)))
    (append
     (when (and (plist-get fields :best-known) (not (eq (plist-get fields :kind) 'problem)))
       (list (format "%s: only problem entries have :best-known" name)))
     (unless (eq antecedent (and (plist-member fields :antecedent-domain) t))
       (list (format "%s: :antecedent-domain is for antecedent entries, and they need one" name)))
     (remember-you--link-problems record)
     (when (eq (plist-get fields :status) 'accepted)
       (remember-you--rubric-problems name (plist-get fields :rubric))))))

(defun remember-you--link-problems (record)
  "Return messages for links of RECORD that point at itself or repeat."
  (let (seen messages)
    (dolist (link (plist-get (plist-get record :fields) :links) (nreverse messages))
      (let ((key (list (plist-get link :type) (plist-get link :entry))))
        (when (eq (plist-get link :entry) (plist-get record :id))
          (push (format "entry %s: links to itself" (plist-get record :id)) messages))
        (when (member key seen)
          (push (format "entry %s: repeats the %s link to %s" (plist-get record :id) (car key) (cadr key)) messages))
        (push key seen)))))

(defun remember-you--rubric-problems (name rubric)
  "Return messages if RUBRIC does not let entry NAME be accepted."
  (cond
   ((null rubric) (list (format "%s: an accepted entry needs a :rubric" name)))
   ((< (plist-get rubric :openness) 1) (list (format "%s: an accepted entry needs openness of at least 1" name)))
   ((< (apply #'+ (cl-loop for (_key value) on rubric by #'cddr collect value)) remember-you-accept-score)
    (list (format "%s: an accepted entry needs a rubric total of at least %d" name remember-you-accept-score)))))

(defun remember-you--person-problems (record)
  "Return messages for person RECORD: living people keep only a birth year."
  (let* ((fields (plist-get record :fields)) (born (plist-get fields :born)))
    (when (and (not (plist-get fields :died)) (or (plist-get born :month) (plist-get born :day)))
      (list (format "person %s: store only the birth year for living people" (plist-get record :id))))))

;;;; Publishing

(defconst remember-you-published-statuses
  '((release (entry accepted) (claim verified))
    (drafts (entry accepted candidate) (claim verified proposed)))
  "Entry and claim statuses that each kind of build shows.")

(defconst remember-you-personal-fields
  '(:born :background :influences :affiliations :own-words)
  "Person fields a takedown request hides.  Credits for the work stay.")

(defun remember-you-publish (records &optional drafts)
  "Return the RECORDS a build may show, with hidden claims removed.
A release build shows accepted entries and verified claims; with
DRAFTS it also shows candidate entries and proposed claims.  People,
groups and sources are all kept, so names always resolve; use
`remember-you-page-keys' to know which of them get a page."
  (let* ((statuses (alist-get (if drafts 'drafts 'release) remember-you-published-statuses))
         (entries (cl-loop for record in records
                           when (and (eq (plist-get record :kind) 'entry)
                                     (memq (plist-get (plist-get record :fields) :status) (alist-get 'entry statuses)))
                           collect (plist-get record :id))))
    (cl-loop for record in records
             unless (and (eq (plist-get record :kind) 'entry) (not (memq (plist-get record :id) entries)))
             collect (remember-you--published-record record (alist-get 'claim statuses) entries))))

(defun remember-you--published-record (record claim-statuses entries)
  "Return RECORD keeping claims whose status is in CLAIM-STATUSES.
A claim that points at an entry not in ENTRIES is dropped too."
  (let ((fields (copy-sequence (plist-get record :fields))))
    (when (and (eq (plist-get record :kind) 'person)
               (memq (plist-get fields :takedown) '(requested honoured)))
      (dolist (key remember-you-personal-fields)
        (setq fields (remember-you--plist-without fields key))))
    (dolist (list-key (alist-get (plist-get record :kind) remember-you-claim-lists))
      (when (plist-member fields list-key)
        (setq fields (plist-put fields list-key
                                (seq-filter (lambda (claim)
                                              (and (memq (plist-get claim :status) claim-statuses)
                                                   (or (not (plist-member claim :entry))
                                                       (memq (plist-get claim :entry) entries))))
                                            (plist-get fields list-key))))))
    (when (plist-member fields :own-words)
      (setq fields (plist-put fields :own-words
                              (seq-filter (lambda (words) (memq (plist-get words :status) claim-statuses))
                                          (plist-get fields :own-words)))))
    (append (list :fields fields) (remember-you--plist-without record :fields))))

(defun remember-you--plist-without (plist key)
  "Return a copy of PLIST without KEY."
  (cl-loop for (name value) on plist by #'cddr unless (eq name key) append (list name value)))

(defun remember-you-page-keys (records)
  "Return a hash table of (KIND . ID) for RECORDS that get a page.
Every entry does.  A person or group does when a credit or an
affiliation in RECORDS names them."
  (let ((keys (make-hash-table :test #'equal)))
    (dolist (record records)
      (let ((fields (plist-get record :fields)))
        (pcase (plist-get record :kind)
          ('entry
           (puthash (cons 'entry (plist-get record :id)) t keys)
           (dolist (credit (plist-get fields :credits))
             (puthash (if (plist-get credit :person) (cons 'person (plist-get credit :person))
                        (cons 'group (plist-get credit :group)))
                      t keys))))))
    (dolist (record records keys)
      (when (and (eq (plist-get record :kind) 'person) (gethash (cons 'person (plist-get record :id)) keys))
        (dolist (affiliation (plist-get (plist-get record :fields) :affiliations))
          (puthash (cons 'group (plist-get affiliation :group)) t keys))))))

;;;; JSON

(defun remember-you-json-key (key)
  "Return the JSON name of plist KEY: :named-after becomes named_after."
  (intern (string-replace "-" "_" (substring (symbol-name key) 1))))

(defun remember-you-json-value (value type)
  "Return VALUE of TYPE in the form `json-serialize' expects."
  (pcase type
    ((or 'id `(member ,_)) (symbol-name value))
    (`(list ,element-type) (vconcat (mapcar (lambda (element) (remember-you-json-value element element-type)) value)))
    (`(shape ,name) (remember-you-json-object value name))
    (_ value)))

(defun remember-you-json-object (plist name &optional skip)
  "Return PLIST of shape NAME as a JSON alist, leaving out keys in SKIP.
Evidence is always left out, because quotes keep their source's licence."
  (let (object)
    (pcase-dolist (`(,key ,type . ,_) (remember-you-shape-fields name))
      (when (and (plist-member plist key) (not (memq key (cons :evidence skip))))
        (push (cons (remember-you-json-key key) (remember-you-json-value (plist-get plist key) type)) object)))
    (nreverse object)))

(defun remember-you-record-json (record)
  "Return RECORD as a JSON alist, with its id first."
  (cons (cons 'id (symbol-name (plist-get record :id)))
        (remember-you-json-object (plist-get record :fields) (plist-get record :kind))))

;;;; Graph

(defun remember-you-node-key (kind id)
  "Return the graph key of the record of KIND with ID, such as \"person:ada\"."
  (format "%s:%s" kind id))

(defun remember-you-graph (records)
  "Return the graph of RECORDS as a JSON alist of nodes and edges.
Every record is a node.  Every claim that points at a record is an
edge, and so are source authors, writings and an entry's source."
  `((format . "remember-you-graph")
    (version . 1)
    (nodes . ,(vconcat (mapcar #'remember-you--node records)))
    (edges . ,(vconcat (mapcan #'remember-you--edges records)))))

(defun remember-you--node (record)
  "Return RECORD as a graph node: its fields without the claim lists."
  (let* ((kind (plist-get record :kind))
         (skip (mapcar #'car (alist-get kind remember-you-edge-fields))))
    `((key . ,(remember-you-node-key kind (plist-get record :id)))
      (kind . ,(symbol-name kind))
      (id . ,(symbol-name (plist-get record :id)))
      ,@(remember-you-json-object (plist-get record :fields) kind skip))))

(defun remember-you--edges (record)
  "Return every edge that starts from, or is owned by, RECORD."
  (let ((kind (plist-get record :kind))
        (fields (plist-get record :fields))
        (key (remember-you-node-key (plist-get record :kind) (plist-get record :id))))
    (append
     (cl-loop for (list-key . shape) in (alist-get kind remember-you-edge-fields)
              append (mapcar (lambda (claim) (remember-you--claim-edge key shape claim))
                             (plist-get fields list-key)))
     (remember-you--plain-edges kind key fields))))

(defun remember-you--claim-edge (owner shape claim)
  "Return CLAIM of SHAPE, owned by node OWNER, as an edge.
A credit points from the person or group to the work.  Every other
claim points from its owner to its target."
  (let* ((target-key (seq-find (lambda (key) (plist-member claim key)) '(:person :group :entry)))
         (target (remember-you-node-key (intern (substring (symbol-name target-key) 1))
                                        (plist-get claim target-key)))
         (credit (eq shape 'credit)))
    `((from . ,(if credit target owner))
      (to . ,(if credit owner target))
      (relation . ,(symbol-name shape))
      ,@(remember-you-json-object claim shape '(:person :group :entry)))))

(defun remember-you--plain-edges (kind key fields)
  "Return edges from the unsourced links in FIELDS of node KEY of KIND."
  (pcase kind
    ('source (cl-loop for author in (plist-get fields :authors)
                      when (plist-get author :person)
                      collect `((from . ,(remember-you-node-key 'person (plist-get author :person)))
                                (to . ,key) (relation . "authored"))))
    ('person (mapcar (lambda (source) `((from . ,key) (to . ,(remember-you-node-key 'source source))
                                        (relation . "notable-writing")))
                     (plist-get fields :writings)))
    ('entry (when-let* ((source (plist-get fields :source)))
              (list `((from . ,key) (to . ,(remember-you-node-key 'source source))
                      (relation . "documented-by")))))))

;;;; Writing files

(defun remember-you-write-json (object file)
  "Write OBJECT as pretty JSON to FILE, creating its directory."
  (make-directory (file-name-directory file) t)
  (with-temp-file file
    (set-buffer-file-coding-system 'utf-8-unix)
    (insert (json-serialize object))
    (json-pretty-print-buffer)
    (goto-char (point-max))
    (insert "\n")))

(defun remember-you-records-json (records)
  "Return RECORDS as a JSON alist: kind, then id, then the record."
  (mapcar (lambda (kind)
            (cons kind (mapcar (lambda (record) (cons (plist-get record :id) (remember-you-record-json record)))
                               (seq-filter (lambda (record) (eq (plist-get record :kind) kind)) records))))
          (mapcar #'car remember-you-files)))

;;;; Formatting

(defun remember-you-format-record (form)
  "Return record FORM as text, one key per line, in shapes table order.
Keys the table does not know are kept at the end, so nothing is lost."
  (pcase-let ((`(,kind ,id . ,fields) form))
    (concat (format "(%s %s" kind id)
            (remember-you--format-fields fields kind)
            ")")))

(defun remember-you--format-fields (plist name)
  "Return the fields of PLIST of shape NAME as text, each on its own line."
  (let* ((known (remember-you-shape-fields name))
         (keys (append (seq-filter (lambda (key) (plist-member plist key)) (mapcar #'car known))
                       (cl-loop for key in plist by #'cddr unless (assq key known) collect key))))
    (mapconcat (lambda (key)
                 (let ((type (cadr (assq key known))) (value (plist-get plist key)))
                   (pcase type
                     ((and `(list (shape ,shape)) (guard value))
                      (format "\n%s\n(%s)" key (mapconcat (lambda (item) (concat "(" (string-trim-left (remember-you--format-fields item shape)) ")"))
                                                          value "\n")))
                     (_ (format "\n%s %s" key (prin1-to-string value))))))
               keys "")))

(defun remember-you-format-buffer ()
  "Print every record in this buffer with one key per line.
A record that holds a comment is left as it is, because printing it
again would drop the comment.  Text between records is kept."
  (interactive)
  (let ((skipped 0) (changed 0))
    (save-excursion
      (dolist (bounds (reverse (remember-you--form-bounds)))
        (pcase-let* ((`(,start . ,end) bounds)
                     (old (buffer-substring-no-properties start end)))
          (if (remember-you--has-comment-p start end)
              (cl-incf skipped)
            (let ((new (remember-you--indented (remember-you-format-record (read old)))))
              (unless (equal old new)
                (cl-incf changed)
                (goto-char start)
                (delete-region start end)
                (insert new)))))))
    (message "Formatted %d record(s)%s" changed
             (if (zerop skipped) "" (format "; left %d with comments as they were" skipped)))))

(defun remember-you--indented (text)
  "Return TEXT indented the way `lisp-data-mode' indents it, with spaces."
  (with-temp-buffer
    (lisp-data-mode)
    (setq-local indent-tabs-mode nil)
    (insert text)
    (indent-region (point-min) (point-max))
    (buffer-string)))

(defun remember-you--form-bounds ()
  "Return (START . END) of every top-level form in the buffer."
  (save-excursion
    (goto-char (point-min))
    (let (bounds)
      (while (progn (forward-comment (buffer-size)) (not (eobp)))
        (let ((start (point)))
          (forward-sexp)
          (push (cons start (point)) bounds)))
      (nreverse bounds))))

(defun remember-you--has-comment-p (start end)
  "Return non-nil if a comment begins between START and END."
  (save-excursion
    (goto-char start)
    (comment-normalize-vars)
    (comment-search-forward end t)))

;;;; Batch commands

(defun remember-you--print-problems (problems)
  "Print PROBLEMS as FILE:LINE: MESSAGE lines and return their count."
  (dolist (problem problems)
    (princ (format "%s:%d: %s\n" (file-relative-name (plist-get problem :file) remember-you-root)
                   (plist-get problem :line) (plist-get problem :message))))
  (length problems))

(defun remember-you-batch-check ()
  "Check the data and exit with status 1 if there are problems."
  (let* ((data (remember-you-load)) (count (remember-you--print-problems (plist-get data :problems))))
    (if (> count 0)
        (kill-emacs 1)
      (princ (format "ok: %d records\n" (length (plist-get data :records)))))))

(defun remember-you-batch-format ()
  "Format each data file named on the command line, in place.
Tools such as treefmt call this with the file names as arguments."
  (let ((make-backup-files nil))
    (dolist (file command-line-args-left)
      (with-current-buffer (find-file-noselect file)
        (lisp-data-mode)
        (remember-you-format-buffer)
        (save-buffer)
        (kill-buffer))))
  (setq command-line-args-left nil))

(defun remember-you-batch-export ()
  "Check the data, then write build/records.json and build/graph.json."
  (let ((data (remember-you-load)))
    (when (> (remember-you--print-problems (plist-get data :problems)) 0)
      (kill-emacs 1))
    (let* ((records (plist-get data :records))
           (graph (remember-you-graph records)))
      (remember-you-write-json (remember-you-records-json records) (expand-file-name "build/records.json" remember-you-root))
      (remember-you-write-json graph (expand-file-name "build/graph.json" remember-you-root))
      (princ (format "wrote build/records.json and build/graph.json: %d nodes, %d edges\n"
                     (length (alist-get 'nodes graph)) (length (alist-get 'edges graph)))))))

(provide 'remember-you)
;;; remember-you.el ends here
