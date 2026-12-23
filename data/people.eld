;;; people.eld :: The humans behind the work.  -*- mode: lisp-data -*-

(person bob-kahn
        :name "Bob Kahn"
        :ids (:wikidata "Q62843"))

(person dennis-ritchie
        :name "Dennis M. Ritchie"
        :born (:year 1941)
        :died (:year 2011)
        :summary "American computer scientist who created the C language and, with Ken Thompson, the Unix operating system."
        :ids (:wikidata "Q45575")
        :writings (ritchie-1993)
        :affiliations
        ((:group bell-labs
                 :period (:from (:year 1967))
                 :status proposed
                 :sources (smith-humanities-in-the-machine)
                 :note "The essay says he joined in 1967 and stayed for forty years. Needs a T1 or T2 source."
                 :proposed-by "claude-opus-5-5")))

(person edsger-dijkstra
        :name "Edsger W. Dijkstra"
        :born (:year 1930)
        :died (:year 2002)
        :summary "Dutch computer scientist who worked on algorithms, programming methodology and concurrency, and wrote over a thousand numbered manuscripts."
        :ids (:wikidata "Q8556")
        :writings (dijkstra-1959)
        :background
        ((:kind education
                :text "Studied classical Greek and Latin, alongside modern languages and sciences, at the Erasmiaans Gymnasium in Rotterdam."
                :status proposed
                :sources (smith-humanities-in-the-machine)
                :note "From a popular essay. Needs a biography or an oral history (T1 or T2) before it can be verified."
                :proposed-by "claude-opus-5-5")
         (:kind early-interest
                :text "Wanted to study law and represent the Netherlands at the United Nations before choosing theoretical physics."
                :status proposed
                :sources (smith-humanities-in-the-machine)
                :proposed-by "claude-opus-5-5")))

(person eric-raymond
        :name "Eric S. Raymond"
        :ids (:wikidata "Q188954"))

(person jon-postel
        :name "Jon Postel"
        :born (:year 1943)
        :died (:year 1998)
        :ids (:wikidata "Q92623"))

(person junio-hamano
        :name "Junio Hamano"
        :ids (:wikidata "Q4495220"))

(person linus-torvalds
        :name "Linus Torvalds"
        :ids (:wikidata "Q34253"))

(person michael-fredman
        :name "Michael L. Fredman"
        :ids (:wikidata "Q6830425"))

(person robert-tarjan
        :name "Robert Endre Tarjan"
        :ids (:wikidata "Q92638"))

(person vint-cerf
        :name "Vint Cerf"
        :ids (:wikidata "Q92743"))
