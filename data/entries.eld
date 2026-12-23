;;; entries.eld :: Works, methods, tools and problems.  -*- mode: lisp-data -*-

(entry c-language
       :kind language
       :title "C"
       :aliases ("C programming language")
       :summary "A small, general-purpose systems programming language created at Bell Labs."
       :topics ("programming languages" "systems programming")
       :status candidate
       :identifiers (:wikidata "Q15777")
       :credits
       ((:person dennis-ritchie
                 :role designed
                 :confidence established
                 :status proposed
                 :sources (ritchie-1993)
                 :note "Date left out until the paper text is read."
                 :proposed-by "claude-opus-5-5")))

(entry dijkstras-algorithm
       :kind algorithm
       :title "Dijkstra's algorithm"
       :summary "A greedy method that finds shortest paths from one vertex in a graph with non-negative edge weights."
       :topics ("graph theory" "shortest paths")
       :status candidate
       :rubric (:openness 2 :non-triviality 2 :notability 2 :adoption 2 :provenance 2)
       :identifiers (:wikidata "Q8548")
       :credits
       ((:person edsger-dijkstra
                 :role originated
                 :date (:year 1959 :basis published)
                 :confidence established
                 :status proposed
                 :sources (dijkstra-1959)
                 :note "Wikipedia says it was conceived in 1956. That date needs its own primary source before it is added."
                 :proposed-by "claude-opus-5-5")
        (:person michael-fredman
                 :role improved
                 :date (:year 1987 :basis published)
                 :confidence established
                 :status proposed
                 :sources (fredman-tarjan-1987)
                 :note "The Fibonacci heap gave a faster running time. Wikipedia dates this to 1984, which is probably the conference version and is not yet sourced."
                 :proposed-by "claude-opus-5-5")
        (:person robert-tarjan
                 :role improved
                 :date (:year 1987 :basis published)
                 :confidence established
                 :status proposed
                 :sources (fredman-tarjan-1987)
                 :proposed-by "claude-opus-5-5"))
       :named-after
       ((:person edsger-dijkstra
                 :status proposed
                 :sources (wikipedia-dijkstras-algorithm)
                 :proposed-by "claude-opus-5-5"))
       :links
       ((:type solves
               :entry single-source-shortest-path
               :status proposed
               :sources (dijkstra-1959)
               :proposed-by "claude-opus-5-5")))

(entry fibonacci-heap
       :kind data-structure
       :title "Fibonacci heap"
       :summary "A priority queue with cheap amortized insert and decrease-key, used to speed up graph algorithms."
       :topics ("priority queues" "amortized analysis")
       :status candidate
       :identifiers (:wikidata "Q1410737")
       :credits
       ((:person michael-fredman
                 :role originated
                 :date (:year 1987 :month 7 :basis published)
                 :confidence established
                 :status proposed
                 :sources (fredman-tarjan-1987)
                 :note "Journal version. An earlier conference version still needs a source."
                 :proposed-by "claude-opus-5-5")
        (:person robert-tarjan
                 :role originated
                 :date (:year 1987 :month 7 :basis published)
                 :confidence established
                 :status proposed
                 :sources (fredman-tarjan-1987)
                 :proposed-by "claude-opus-5-5")))

(entry git
       :kind tool
       :title "Git"
       :summary "A distributed version control system, first written for Linux kernel development."
       :topics ("version control")
       :status candidate
       :identifiers (:wikidata "Q186055")
       :credits
       ((:person linus-torvalds
                 :role founded
                 :date (:year 2005 :month 4 :day 3 :basis started)
                 :confidence established
                 :status proposed
                 :sources (wikipedia-git)
                 :evidence
                 ((:source wikipedia-git
                           :quote "The development of Git began on 3 April 2005."))
                 :proposed-by "claude-opus-5-5")
        (:person junio-hamano
                 :role maintained
                 :period (:from (:year 2005 :month 7 :day 26))
                 :confidence established
                 :status proposed
                 :sources (wikipedia-git)
                 :evidence
                 ((:source wikipedia-git
                           :quote "Torvalds turned over maintenance on 26 July 2005 to Junio Hamano, a major contributor to the project."))
                 :note "Needs a primary source, such as the hand-over message on the Git mailing list."
                 :proposed-by "claude-opus-5-5")))

(entry linus-law
       :kind law
       :title "Linus's law"
       :summary "The claim that with enough reviewers, every bug is quickly found and its fix is obvious to someone."
       :topics ("software engineering" "open source")
       :status candidate
       :identifiers (:wikidata "Q189286")
       :credits
       ((:person eric-raymond
                 :role originated
                 :confidence established
                 :status proposed
                 :sources (raymond-cathedral-bazaar)
                 :evidence
                 ((:source raymond-cathedral-bazaar
                           :quote "Or, less formally, ``Given enough eyeballs, all bugs are shallow.'' I dub this: ``Linus's Law''."))
                 :note "Stated and named by Raymond, after Torvalds. The namesake did not state it."
                 :proposed-by "claude-opus-5-5"))
       :named-after
       ((:person linus-torvalds
                 :status proposed
                 :sources (raymond-cathedral-bazaar)
                 :proposed-by "claude-opus-5-5")))

(entry single-source-shortest-path
       :kind problem
       :title "Single-source shortest path"
       :aliases ("Shortest path problem")
       :summary "Find the path of least total length from one vertex of a weighted graph to the others."
       :topics ("graph theory")
       :status candidate
       :identifiers (:wikidata "Q1058754"))

(entry tcp
       :kind protocol
       :title "Transmission Control Protocol"
       :aliases ("TCP")
       :summary "A protocol for reliable, ordered delivery of a byte stream between programs on a packet network."
       :topics ("networking" "internet")
       :status candidate
       :identifiers (:wikidata "Q8803")
       :credits
       ((:person vint-cerf
                 :role designed
                 :date (:year 1974 :month 5 :basis published)
                 :confidence established
                 :status proposed
                 :sources (cerf-kahn-1974)
                 :proposed-by "claude-opus-5-5")
        (:person bob-kahn
                 :role designed
                 :date (:year 1974 :month 5 :basis published)
                 :confidence established
                 :status proposed
                 :sources (cerf-kahn-1974)
                 :proposed-by "claude-opus-5-5")
        (:person jon-postel
                 :role specified
                 :date (:year 1981 :month 9 :basis published)
                 :confidence established
                 :status proposed
                 :sources (request-for-comments-793)
                 :proposed-by "claude-opus-5-5")))
