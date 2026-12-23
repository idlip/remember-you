;;; sources.eld :: Everything the claims cite.  -*- mode: lisp-data -*-

(source cerf-kahn-1974
        :type paper
        :tier T1
        :title "A Protocol for Packet Network Intercommunication"
        :authors
        ((:person vint-cerf)
         (:person bob-kahn))
        :date (:year 1974 :month 5 :basis published)
        :published-in "IEEE Transactions on Communications"
        :volume "22"
        :pages "637-648"
        :doi "10.1109/TCOM.1974.1092259"
        :accessed "2026-12-23"
        :note "Bibliographic data checked against the Crossref REST API.")

(source dijkstra-1959
        :type paper
        :tier T1
        :title "A note on two problems in connexion with graphs"
        :authors
        ((:person edsger-dijkstra))
        :date (:year 1959 :month 12 :basis published)
        :published-in "Numerische Mathematik"
        :volume "1"
        :pages "269-271"
        :doi "10.1007/BF01386390"
        :accessed "2026-12-23"
        :note "Bibliographic data checked against the Crossref REST API.")

(source fredman-tarjan-1987
        :type paper
        :tier T1
        :title "Fibonacci heaps and their uses in improved network optimization algorithms"
        :authors
        ((:person michael-fredman)
         (:person robert-tarjan))
        :date (:year 1987 :month 7 :basis published)
        :published-in "Journal of the ACM"
        :volume "34"
        :pages "596-615"
        :doi "10.1145/28869.28874"
        :accessed "2026-12-23"
        :note "Bibliographic data checked against the Crossref REST API.")

(source raymond-cathedral-bazaar
        :type essay
        :tier T1
        :title "The Cathedral and the Bazaar"
        :authors
        ((:person eric-raymond))
        :url "http://www.catb.org/~esr/writings/cathedral-bazaar/cathedral-bazaar/ar01s04.html"
        :accessed "2026-12-23"
        :note "The author's own text, section \"Release Early, Release Often\". Publication year not yet checked.")

(source rfc-793
        :type rfc
        :tier T1
        :title "Transmission Control Protocol"
        :authors
        ((:person jon-postel))
        :date (:year 1981 :month 9 :basis published)
        :url "https://www.rfc-editor.org/rfc/rfc793"
        :accessed "2026-12-23"
        :note "Author and date checked against https://www.rfc-editor.org/rfc/rfc793.json.")

(source ritchie-1993
        :type paper
        :tier T1
        :title "The development of the C language"
        :authors
        ((:person dennis-ritchie))
        :date (:year 1993 :month 3 :basis published)
        :published-in "The second ACM SIGPLAN conference on History of programming languages (HOPL-II)"
        :pages "201-208"
        :doi "10.1145/154766.155580"
        :accessed "2026-12-23"
        :note "Bibliographic data checked against the Crossref REST API. The paper text itself was not read yet.")

(source smith-humanities-in-the-machine
        :type essay
        :tier T3
        :title "Humanities in the Machine"
        :authors
        ((:name "Blain Smith"))
        :date (:year 2026 :month 3 :day 13 :basis published)
        :url "https://blainsmith.com/essays/humanities-in-the-machine/"
        :accessed "2026-12-23"
        :licence "CC BY-SA"
        :note "The essay that inspired remember.you. A popular essay, so claims taken from it stay T3 until a scholarly source backs them.")

(source wikipedia-dijkstras-algorithm
        :type encyclopedia
        :tier T3
        :title "Dijkstra's algorithm (English Wikipedia)"
        :url "https://en.wikipedia.org/wiki/Dijkstra%27s_algorithm"
        :accessed "2026-11-25"
        :licence "CC BY-SA 4.0"
        :note "No revision id was recorded when this page was read.")

(source wikipedia-git
        :type encyclopedia
        :tier T3
        :title "Git (English Wikipedia)"
        :url "https://en.wikipedia.org/w/index.php?title=Git&oldid=1392482925"
        :revision "1392482925"
        :accessed "2026-12-23"
        :licence "CC BY-SA 4.0")
