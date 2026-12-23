;;; remember-you-site.el --- The remember.you website, built with Denden -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Dilip

;; Author: Dilip <dilip@fossunited.org>
;; Assisted-by: Claude:claude-opus-5-5
;; Version: 0.1.0
;; Package-Requires: ((emacs "30.1"))
;; Keywords: data, hypermedia
;; URL: https://github.com/idlip/remember-you
;; SPDX-License-Identifier: GPL-3.0-or-later

;; This file is not part of GNU Emacs.

;;; Commentary:

;; One view of the remember.you graph: a static website made with
;; Denden.  The Org pages in site/content (such as the home page) are
;; ordinary Denden pages.  Every entry, person and group in the data
;; becomes a page too, through `remember-you-site-outputs', and the
;; published graph is written as graph.json so other tools can use it.
;;
;; A link to a record is written only when that record has a page in
;; this build, so generated pages never link to nothing.
;;
;; `just build' makes the release site; `just preview' also shows
;; candidate entries and proposed claims.

;;; Code:

(require 'denden)
(require 'remember-you)

(defvar remember-you-site-drafts nil
  "Non-nil means the site shows candidate entries and proposed claims.")

(defconst remember-you-site-role-words
  '((originated . "originated") (independently-originated . "independently originated")
    (posed . "posed the problem") (first-solved . "first solved it") (improved . "improved")
    (proved . "proved") (designed . "designed") (specified . "specified")
    (implemented . "implemented") (founded . "founded") (maintained . "maintained")
    (contributed . "contributed") (named . "named it") (popularized . "popularized"))
  "How each credit role reads on a page.")

(defconst remember-you-site-link-words
  '((solves "solves" . "solved by") (improves "improves" . "improved by")
    (generalizes "generalizes" . "generalized by") (based-on "based on" . "basis of")
    (inspired-by "inspired by" . "inspired") (influenced-by "influenced by" . "influenced")
    (uses "uses" . "used by") (implements "implements" . "implemented by")
    (forked-from "forked from" . "forked as") (successor-of "successor of" . "succeeded by"))
  "How each link type reads, as (TYPE FORWARD . BACKWARD).")

;;;; The view

(defun remember-you-site-view ()
  "Return the published data as a view plist for the page layouts.
The plist holds :records, :index from (KIND . ID) to record, :pages
from (KIND . ID) to t for records with a page, and :backlinks."
  (let* ((data (remember-you-load))
         (problems (plist-get data :problems)))
    (when problems
      (remember-you--print-problems problems)
      (error "The data has %d problem(s); fix them before building the site" (length problems)))
    (let ((records (remember-you-publish (plist-get data :records) remember-you-site-drafts)))
      (list :records records
            :index (remember-you--index records)
            :pages (remember-you-page-keys records)
            :backlinks (remember-you-site--backlinks records)))))

(defun remember-you-site--backlinks (records)
  "Return a hash table from entry id to the links that point at it in RECORDS.
Each value is a list of (FROM-ID . LINK)."
  (let ((backlinks (make-hash-table :test #'eq)))
    (dolist (record records backlinks)
      (dolist (link (plist-get (plist-get record :fields) :links))
        (push (cons (plist-get record :id) link) (gethash (plist-get link :entry) backlinks))))))

(defun remember-you-site--record (view kind id)
  "Return the record of KIND with ID in VIEW."
  (gethash (cons kind id) (plist-get view :index)))

(defun remember-you-site--label (view kind id)
  "Return the name or title of the record of KIND with ID in VIEW."
  (let ((fields (plist-get (remember-you-site--record view kind id) :fields)))
    (or (plist-get fields :name) (plist-get fields :title) (symbol-name id))))

(defun remember-you-site--url (kind id)
  "Return the site address of the page of KIND with ID."
  (format "/%s/%s/" (alist-get kind '((entry . "entries") (person . "people") (group . "groups"))) id))

(defun remember-you-site--link (view kind id)
  "Return a link to the page of KIND with ID in VIEW, or its plain name.
The plain name is used when the record has no page in this build."
  (let ((label (remember-you-site--label view kind id)))
    (if (gethash (cons kind id) (plist-get view :pages))
        `(a (:href ,(remember-you-site--url kind id)) ,label)
      label)))

;;;; Small pieces

(defun remember-you-site--key (kind)
  "Return the plist key that names a record of KIND, such as :person."
  (intern (format ":%s" kind)))

(defun remember-you-site--date (date)
  "Return DATE as text, such as \"1959\", \"c. 300 BCE\" or \"1974-05\"."
  (when date
    (let* ((year (plist-get date :year))
           (shown (if (< year 0) (format "%d BCE" (- year)) (number-to-string year))))
      (concat (and (plist-get date :circa) "c. ")
              shown
              (and (plist-get date :month) (format "-%02d" (plist-get date :month)))
              (and (plist-get date :day) (format "-%02d" (plist-get date :day)))))))

(defun remember-you-site--when (claim)
  "Return the date or period of CLAIM as text, or nil."
  (if-let* ((period (plist-get claim :period)))
      (if (plist-get period :to)
          (format "%s to %s" (remember-you-site--date (plist-get period :from)) (remember-you-site--date (plist-get period :to)))
        (format "since %s" (remember-you-site--date (plist-get period :from))))
    (remember-you-site--date (plist-get claim :date))))

(defun remember-you-site--sources-node (claim view)
  "Return links to the sources of CLAIM on the sources page, using VIEW.
Each link reads \"source\" but is named by the source's title, so a
list of links stays clear to screen reader users (WCAG 2.4.4)."
  `(span (:class "sources")
         ,@(mapcar (lambda (source)
                     (let ((title (remember-you-site--label view 'source source)))
                       `(a (:href ,(format "/sources/#%s" source)
                                  :aria-label ,(format "Source: %s" title)
                                  :title ,title)
                           "source")))
                   (plist-get claim :sources))))

(defun remember-you-site--status-node (claim)
  "Return a mark for CLAIM when it is not verified yet."
  (unless (eq (plist-get claim :status) 'verified)
    `(span (:class ,(format "status %s" (plist-get claim :status))) ,(symbol-name (plist-get claim :status)))))

(defun remember-you-site--section (title items)
  "Return a section titled TITLE listing ITEMS, or nil when ITEMS is empty."
  (when items
    `(section nil (h2 nil ,title) (ul nil ,@(mapcar (lambda (item) `(li nil ,@item)) items)))))

(defun remember-you-site--claim-tail (claim view)
  "Return the nodes that end the line of CLAIM, using VIEW.
They are its date, confidence, status and sources."
  (delq nil (list (when-let* ((shown (remember-you-site--when claim))) (format ", %s" shown))
                  (unless (memq (plist-get claim :confidence) '(nil established))
                    (format " (%s)" (plist-get claim :confidence)))
                  " "
                  (remember-you-site--status-node claim)
                  " "
                  (remember-you-site--sources-node claim view))))

;;;; Entry pages

(defun remember-you-site-entry-layout (_site page _pages)
  "Return the main part of the entry PAGE: who is behind it, and its links."
  (let* ((view (plist-get (denden-page-meta page) :view))
         (record (plist-get (denden-page-meta page) :record))
         (fields (plist-get record :fields)))
    `(article (:class "record entry")
              (p (:class "kind") ,(symbol-name (plist-get fields :kind))
                 ,@(mapcar (lambda (topic) `(span (:class "topic") ,topic)) (plist-get fields :topics)))
              (h1 nil ,(plist-get fields :title))
              (p (:class "summary") ,(plist-get fields :summary))
              ,(remember-you-site--section "Who is behind it" (remember-you-site--credit-items view fields))
              ,(when (eq (plist-get fields :kind) 'problem)
                 (remember-you-site--section "Solutions over time" (remember-you-site--solution-items view record)))
              ,(remember-you-site--section "Named after" (remember-you-site--named-after-items view fields))
              ,(remember-you-site--section "Connections" (remember-you-site--connection-items view record)))))

(defun remember-you-site--credit-items (view fields)
  "Return list items for the credits in entry FIELDS, oldest first, using VIEW."
  (mapcar (lambda (credit)
            (append (list (if (plist-get credit :person)
                              (remember-you-site--link view 'person (plist-get credit :person))
                            (remember-you-site--link view 'group (plist-get credit :group)))
                          (format " %s" (alist-get (plist-get credit :role) remember-you-site-role-words)))
                    (remember-you-site--claim-tail credit view)))
          (seq-sort-by #'remember-you--claim-year #'< (plist-get fields :credits))))

(defun remember-you--claim-year (claim)
  "Return the first year of CLAIM, or a large number when it has none."
  (or (plist-get (or (plist-get claim :date) (plist-get (plist-get claim :period) :from)) :year)
      most-positive-fixnum))

(defun remember-you-site--solution-items (view problem)
  "Return list items, oldest first, for entries in VIEW that solve PROBLEM."
  (let ((solutions
         (cl-loop for (from-id . link) in (gethash (plist-get problem :id) (plist-get view :backlinks))
                  when (eq (plist-get link :type) 'solves)
                  collect (let* ((fields (plist-get (remember-you-site--record view 'entry from-id) :fields))
                                 (origins (seq-filter (lambda (credit) (memq (plist-get credit :role)
                                                                             '(originated independently-originated designed founded)))
                                                      (plist-get fields :credits))))
                            (list (apply #'min most-positive-fixnum (mapcar #'remember-you--claim-year origins))
                                  from-id origins)))))
    (mapcar (pcase-lambda (`(,year ,from-id ,origins))
              (append (list (if (= year most-positive-fixnum) "" (format "%d " year))
                            (remember-you-site--link view 'entry from-id))
                      (when origins
                        (cons " by "
                              (remember-you-site--join
                               (mapcar (lambda (credit) (remember-you-site--link view 'person (plist-get credit :person)))
                                       (seq-filter (lambda (credit) (plist-get credit :person)) origins)))))))
            (seq-sort-by #'car #'< solutions))))

(defun remember-you-site--join (nodes)
  "Return NODES with \", \" between them."
  (cdr (mapcan (lambda (node) (list ", " node)) nodes)))

(defun remember-you-site--named-after-items (view fields)
  "Return list items for what entry FIELDS is named after, using VIEW."
  (mapcar (lambda (claim)
            (let ((kind (seq-find (lambda (kind) (plist-get claim (remember-you-site--key kind))) '(person group entry))))
              (append (list (remember-you-site--link view kind (plist-get claim (remember-you-site--key kind))))
                      (remember-you-site--claim-tail claim view))))
          (plist-get fields :named-after)))

(defun remember-you-site--connection-items (view record)
  "Return list items for the links from and to entry RECORD, using VIEW."
  (append
   (mapcar (lambda (link)
             (append (list (format "%s " (car (alist-get (plist-get link :type) remember-you-site-link-words)))
                           (remember-you-site--link view 'entry (plist-get link :entry)))
                     (remember-you-site--claim-tail link view)))
           (plist-get (plist-get record :fields) :links))
   (cl-loop for (from-id . link) in (gethash (plist-get record :id) (plist-get view :backlinks))
            unless (eq (plist-get link :type) 'solves)
            collect (append (list (format "%s " (cdr (alist-get (plist-get link :type) remember-you-site-link-words)))
                                  (remember-you-site--link view 'entry from-id))
                            (remember-you-site--claim-tail link view)))))

;;;; Person and group pages

(defun remember-you-site-person-layout (_site page _pages)
  "Return the main part of the person PAGE: background, work and influences."
  (let* ((view (plist-get (denden-page-meta page) :view))
         (record (plist-get (denden-page-meta page) :record))
         (fields (plist-get record :fields)))
    `(article (:class "record person")
              (h1 nil ,(plist-get fields :name))
              ,(when (plist-get fields :died)
                 `(p (:class "years") ,(format "%s to %s" (remember-you-site--date (plist-get fields :born))
                                               (remember-you-site--date (plist-get fields :died)))))
              ,(when (plist-get fields :summary) `(p (:class "summary") ,(plist-get fields :summary)))
              ,(remember-you-site--section
                "Background" (mapcar (lambda (claim) (cons (plist-get claim :text) (remember-you-site--claim-tail claim view)))
                                     (plist-get fields :background)))
              ,(remember-you-site--section "Work" (remember-you-site--work-items view 'person (plist-get record :id)))
              ,(remember-you-site--section
                "Places of work" (mapcar (lambda (claim) (cons (remember-you-site--link view 'group (plist-get claim :group))
                                                                (remember-you-site--claim-tail claim view)))
                                         (plist-get fields :affiliations))))))

(defun remember-you-site--work-items (view kind id)
  "Return list items, oldest first, for credits in VIEW naming KIND with ID."
  (let (items)
    (dolist (record (plist-get view :records))
      (dolist (credit (plist-get (plist-get record :fields) :credits))
        (when (eq (plist-get credit (remember-you-site--key kind)) id)
          (push (cons credit (plist-get record :id)) items))))
    (mapcar (pcase-lambda (`(,credit . ,entry-id))
              (append (list (format "%s " (capitalize (alist-get (plist-get credit :role) remember-you-site-role-words)))
                            (remember-you-site--link view 'entry entry-id))
                      (remember-you-site--claim-tail credit view)))
            (seq-sort-by (lambda (item) (remember-you--claim-year (car item))) #'< items))))

(defun remember-you-site-group-layout (_site page _pages)
  "Return the main part of the group PAGE: its work and its people."
  (let* ((view (plist-get (denden-page-meta page) :view))
         (record (plist-get (denden-page-meta page) :record))
         (fields (plist-get record :fields)))
    `(article (:class "record group")
              (p (:class "kind") ,(symbol-name (plist-get fields :kind)))
              (h1 nil ,(plist-get fields :name))
              ,(when (plist-get fields :summary) `(p (:class "summary") ,(plist-get fields :summary)))
              ,(remember-you-site--section "Work" (remember-you-site--work-items view 'group (plist-get record :id)))
              ,(remember-you-site--section "People" (remember-you-site--member-items view (plist-get record :id))))))

(defun remember-you-site--member-items (view group-id)
  "Return list items for people in VIEW with an affiliation to GROUP-ID."
  (cl-loop for record in (plist-get view :records)
           append (cl-loop for claim in (plist-get (plist-get record :fields) :affiliations)
                           when (eq (plist-get claim :group) group-id)
                           collect (cons (remember-you-site--link view 'person (plist-get record :id))
                                         (remember-you-site--claim-tail claim view)))))

;;;; Directory and sources pages

(defun remember-you-site-directory-layout (_site page _pages)
  "Return the main part of the directory PAGE: entries by kind, then people."
  (let* ((view (plist-get (denden-page-meta page) :view))
         (records (plist-get view :records)))
    `(article (:class "directory")
              (h1 nil "Directory")
              ,@(cl-loop for kind in (alist-get 'entry-kind remember-you-vocabulary)
                         for entries = (seq-filter (lambda (record) (and (eq (plist-get record :kind) 'entry)
                                                                         (eq (plist-get (plist-get record :fields) :kind) kind)))
                                                   records)
                         when entries
                         collect (remember-you-site--section
                                  (capitalize (string-replace "-" " " (symbol-name kind)))
                                  (mapcar (lambda (record) (list (remember-you-site--link view 'entry (plist-get record :id))))
                                          entries)))
              ,(remember-you-site--section
                "People"
                (cl-loop for record in records
                         when (and (eq (plist-get record :kind) 'person)
                                   (gethash (cons 'person (plist-get record :id)) (plist-get view :pages)))
                         collect (list (remember-you-site--link view 'person (plist-get record :id))))))))

(defun remember-you-site-sources-layout (_site page _pages)
  "Return the main part of the sources PAGE: every source, with an anchor."
  (let* ((view (plist-get (denden-page-meta page) :view))
         (cited (remember-you-site--cited-sources view)))
    `(article (:class "sources-page")
              (h1 nil "Sources")
              (p nil "A primary source is the original record. A secondary source is an independent, reliable study of it. A tertiary source is a summary or a popular account.")
              (ul nil ,@(cl-loop for record in (plist-get view :records)
                                 when (and (eq (plist-get record :kind) 'source) (memq (plist-get record :id) cited))
                                 collect (remember-you-site--source-item record))))))

(defun remember-you-site--cited-sources (view)
  "Return the ids of sources that a record with a page in VIEW cites."
  (delete-dups
   (cl-loop for record in (plist-get view :records)
            when (gethash (cons (plist-get record :kind) (plist-get record :id)) (plist-get view :pages))
            append (cl-loop for (_location kind id) in (remember-you--references record)
                            when (eq kind 'source) collect id))))

(defun remember-you-site--source-item (record)
  "Return the list item for source RECORD."
  (let* ((fields (plist-get record :fields))
         (identifier (plist-get fields :digital-object-identifier))
         (address (or (plist-get fields :web-address)
                      (and identifier (concat "https://doi.org/" identifier)))))
    `(li (:id ,(symbol-name (plist-get record :id)))
         (span (:class "tier") ,(symbol-name (plist-get fields :tier)))
         " "
         (a (:href ,address) ,(plist-get fields :title))
         ,@(when-let* ((date (plist-get fields :date))) (list (format ", %s" (remember-you-site--date date))))
         ,@(when-let* ((venue (plist-get fields :published-in))) (list (format ", %s" venue))))))

;;;; Output

(defun remember-you-site-outputs (site pages)
  "Return the generated pages of SITE and graph.json, as (URL . TEXT).
PAGES are the Org pages Denden collected; they are passed on to the
page shell."
  (let* ((view (remember-you-site-view))
         (records (plist-get view :records)))
    (append
     (cl-loop for record in records
              for kind = (plist-get record :kind)
              when (gethash (cons kind (plist-get record :id)) (plist-get view :pages))
              collect (remember-you-site--render site pages view record))
     (list (remember-you-site--render-list site pages view "directory/" "Directory" "remember-you-directory")
           (remember-you-site--render-list site pages view "sources/" "Sources" "remember-you-sources")
           (cons "graph.json" (json-serialize (remember-you-graph records)))))))

(defun remember-you-site--render (site pages view record)
  "Return (URL . HTML) of the page of RECORD in VIEW, for SITE and PAGES."
  (let* ((kind (plist-get record :kind))
         (fields (plist-get record :fields))
         (page (denden-page-create
                :url (substring (remember-you-site--url kind (plist-get record :id)) 1)
                :title (or (plist-get fields :title) (plist-get fields :name))
                :description (plist-get fields :summary)
                :layout (format "remember-you-%s" kind)
                :body ""
                :meta (list :view view :record record))))
    (cons (denden-page-url page) (denden-render-page site page pages))))

(defun remember-you-site--render-list (site pages view url title layout)
  "Return (URL . HTML) of list page TITLE at URL with LAYOUT over VIEW.
SITE and PAGES go to the page shell."
  (let ((page (denden-page-create :url url :title title :layout layout :body "" :meta (list :view view))))
    (cons url (denden-render-page site page pages))))

;;;; The site

(denden-define-site remember-you-site
  "The remember.you directory: the humans behind technology."
  :title "remember.you"
  :description "The humans behind technology."
  :base-url "https://remember.you/"
  :author "remember.you"
  :root-directory remember-you-root
  :content-directory "site/content"
  :static-directory "site/static"
  :publishing-directory "public"
  :menu '(("Home" . "/") ("Directory" . "/directory/") ("Sources" . "/sources/") ("Graph" . "/graph.json"))
  :stylesheets '("/style.css")
  :layouts '(("remember-you-entry" . remember-you-site-entry-layout)
             ("remember-you-person" . remember-you-site-person-layout)
             ("remember-you-group" . remember-you-site-group-layout)
             ("remember-you-directory" . remember-you-site-directory-layout)
             ("remember-you-sources" . remember-you-site-sources-layout))
  :outputs (list #'remember-you-site-outputs #'denden-sitemap-output #'denden-robots-output))

;;;; Link check

(defun remember-you-site-broken-links (directory)
  "Return (PAGE . TARGET) for internal links in DIRECTORY that lead nowhere.
Denden checks links on its Org pages; this also covers the pages
`remember-you-site-outputs' makes."
  (let (broken)
    (dolist (file (directory-files-recursively directory (rx ".html" eos)) (nreverse broken))
      (with-temp-buffer
        (insert-file-contents file)
        (while (re-search-forward (rx "href=\"/" (group (* (not (any "\"#"))))) nil t)
          (let* ((target (match-string 1))
                 (written (expand-file-name (if (or (string-empty-p target) (string-suffix-p "/" target))
                                                (concat target "index.html")
                                              target)
                                            directory)))
            (unless (file-exists-p written)
              (push (cons (file-relative-name file directory) (concat "/" target)) broken))))))))

(defun remember-you-site-batch-build ()
  "Build the site, then stop with status 1 if any internal link is broken."
  (let ((denden-lastmod-from-git nil)
        (denden-broken-link-action 'error))
    (denden-build remember-you-site))
  (let ((broken (remember-you-site-broken-links (expand-file-name "public" remember-you-root))))
    (dolist (link broken)
      (princ (format "broken link: %s -> %s\n" (car link) (cdr link))))
    (when broken (kill-emacs 1))
    (princ "links: every internal link resolves\n")))

(provide 'remember-you-site)
;;; remember-you-site.el ends here
