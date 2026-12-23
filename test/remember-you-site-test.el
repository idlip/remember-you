;;; remember-you-site-test.el --- Essential tests for the remember.you site -*- lexical-binding: t; -*-

;;; Commentary:

;; Needs Denden on the load path.  Run with `just test'.

;;; Code:

(require 'ert)
(require 'remember-you-site)

(ert-deftest remember-you-site-test-drafts-build ()
  "A drafts build writes record pages whose internal links all resolve."
  (let* ((directory (make-temp-file "remember-you-public" t))
         (site (copy-sequence remember-you-site))
         (remember-you-site-drafts t)
         (denden-lastmod-from-git nil)
         (denden-broken-link-action 'error)
         (read-page (lambda (url)
                      (with-temp-buffer
                        (insert-file-contents (expand-file-name (concat url "index.html") directory))
                        (buffer-string)))))
    (setf (denden-site-publishing-directory site) directory)
    (unwind-protect
        (progn
          (denden-build site)
          (should (null (remember-you-site-broken-links directory)))
          (should (string-search "Solutions over time" (funcall read-page "entries/single-source-shortest-path/")))
          (should (string-search "/entries/dijkstras-algorithm/" (funcall read-page "people/edsger-dijkstra/")))
          (should (file-exists-p (expand-file-name "graph.json" directory))))
      (delete-directory directory t))))

(ert-deftest remember-you-site-test-no-link-without-page ()
  "A record without a page in this build shows as its name, not a link."
  (let* ((record (list :kind 'person :id 'ada :fields (list :name "Ada")))
         (index (make-hash-table :test #'equal))
         (pages (make-hash-table :test #'equal))
         (view (list :index index :pages pages)))
    (puthash '(person . ada) record index)
    (should (equal (remember-you-site--link view 'person 'ada) "Ada"))
    (puthash '(person . ada) t pages)
    (should (eq (car (remember-you-site--link view 'person 'ada)) 'a))))

(provide 'remember-you-site-test)
;;; remember-you-site-test.el ends here
