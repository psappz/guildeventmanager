local ADDON, ns = ...
-- 1.4: glory group, guild points page, honour book as a story, achievements in two tabs
ns.AddLocale("enUS", {
  NAV_GLORY = "Glory",
  TAB_GP = "Guild Points",
  GP_OF = "Account of",
  GP_ME = "Me (%s)",
  GP_SEASON = "Season",
  GP_ALL = "All time",
  GP_BALANCE = "Balance",
  GP_C_DATE = "Date",
  GP_C_WHY = "What for",
  GP_C_AMT = "GP",
  GP_C_BAL = "Balance",
  GP_HINT = "Every credit and debit with the running balance – achievements too. The honor book tells what happened.",
  GP_ACH = "Achievement: %s",
  LEDGER_F_ACH = "Achievements",
  LEDGER_TODAY = "today",
  LEDGER_YESTERDAY = "yesterday",
  LEDGER_EARNED = "earned “%s”",
  ACH_TAB_MINE = "My achievements",
  ACH_TAB_GUILD = "Guild achievements",
})
ns.AddLocale("deDE", {
  NAV_GLORY = "Ruhm",
  TAB_GP = "Gildenpunkte",
  GP_OF = "Konto von",
  GP_ME = "Ich (%s)",
  GP_SEASON = "Saison",
  GP_ALL = "Gesamt",
  GP_BALANCE = "Kontostand",
  GP_C_DATE = "Datum",
  GP_C_WHY = "Wofür",
  GP_C_AMT = "GP",
  GP_C_BAL = "Stand",
  GP_HINT = "Jede Gutschrift und Abbuchung mit laufendem Stand – auch Erfolge. Was passiert ist, erzählt das Ehrenbuch.",
  GP_ACH = "Erfolg: %s",
  LEDGER_F_ACH = "Erfolge",
  LEDGER_TODAY = "heute",
  LEDGER_YESTERDAY = "gestern",
  LEDGER_EARNED = "erreicht „%s“",
  ACH_TAB_MINE = "Meine Erfolge",
  ACH_TAB_GUILD = "Gildenerfolge",
})
ns.AddLocale("frFR", {
  NAV_GLORY = "Gloire",
  TAB_GP = "Points de guilde",
  GP_OF = "Compte de",
  GP_ME = "Moi (%s)",
  GP_SEASON = "Saison",
  GP_ALL = "Total",
  GP_BALANCE = "Solde",
  GP_C_DATE = "Date",
  GP_C_WHY = "Pour",
  GP_C_AMT = "PG",
  GP_C_BAL = "Solde",
  GP_HINT = "Chaque crédit et débit avec le solde courant – hauts faits compris. Le livre d'honneur raconte ce qui s'est passé.",
  GP_ACH = "Haut fait : %s",
  LEDGER_F_ACH = "Hauts faits",
  LEDGER_TODAY = "aujourd'hui",
  LEDGER_YESTERDAY = "hier",
  LEDGER_EARNED = "obtient « %s »",
  ACH_TAB_MINE = "Mes hauts faits",
  ACH_TAB_GUILD = "Hauts faits de guilde",
})
ns.AddLocale("esES", {
  NAV_GLORY = "Gloria",
  TAB_GP = "Puntos de hermandad",
  GP_OF = "Cuenta de",
  GP_ME = "Yo (%s)",
  GP_SEASON = "Temporada",
  GP_ALL = "Total",
  GP_BALANCE = "Saldo",
  GP_C_DATE = "Fecha",
  GP_C_WHY = "Por",
  GP_C_AMT = "PH",
  GP_C_BAL = "Saldo",
  GP_HINT = "Cada abono y cargo con el saldo – también los logros. El libro de honor cuenta lo que pasó.",
  GP_ACH = "Logro: %s",
  LEDGER_F_ACH = "Logros",
  LEDGER_TODAY = "hoy",
  LEDGER_YESTERDAY = "ayer",
  LEDGER_EARNED = "consigue «%s»",
  ACH_TAB_MINE = "Mis logros",
  ACH_TAB_GUILD = "Logros de hermandad",
})
ns.AddLocale("itIT", {
  NAV_GLORY = "Gloria",
  TAB_GP = "Punti gilda",
  GP_OF = "Conto di",
  GP_ME = "Io (%s)",
  GP_SEASON = "Stagione",
  GP_ALL = "Totale",
  GP_BALANCE = "Saldo",
  GP_C_DATE = "Data",
  GP_C_WHY = "Per",
  GP_C_AMT = "PG",
  GP_C_BAL = "Saldo",
  GP_HINT = "Ogni accredito e addebito con il saldo – anche le imprese. Il libro d'onore racconta cosa è successo.",
  GP_ACH = "Impresa: %s",
  LEDGER_F_ACH = "Imprese",
  LEDGER_TODAY = "oggi",
  LEDGER_YESTERDAY = "ieri",
  LEDGER_EARNED = "ottiene «%s»",
  ACH_TAB_MINE = "Le mie imprese",
  ACH_TAB_GUILD = "Imprese di gilda",
})
ns.AddLocale("ptBR", {
  NAV_GLORY = "Glória",
  TAB_GP = "Pontos de guilda",
  GP_OF = "Conta de",
  GP_ME = "Eu (%s)",
  GP_SEASON = "Temporada",
  GP_ALL = "Total",
  GP_BALANCE = "Saldo",
  GP_C_DATE = "Data",
  GP_C_WHY = "Por",
  GP_C_AMT = "PG",
  GP_C_BAL = "Saldo",
  GP_HINT = "Cada crédito e débito com o saldo – conquistas também. O livro de honra conta o que aconteceu.",
  GP_ACH = "Conquista: %s",
  LEDGER_F_ACH = "Conquistas",
  LEDGER_TODAY = "hoje",
  LEDGER_YESTERDAY = "ontem",
  LEDGER_EARNED = "conquistou “%s”",
  ACH_TAB_MINE = "Minhas conquistas",
  ACH_TAB_GUILD = "Conquistas da guilda",
})
ns.AddLocale("enUS", { GP_C_CHAR = "Character" })
ns.AddLocale("deDE", { GP_C_CHAR = "Charakter" })
ns.AddLocale("frFR", { GP_C_CHAR = "Personnage" })
ns.AddLocale("esES", { GP_C_CHAR = "Personaje" })
ns.AddLocale("itIT", { GP_C_CHAR = "Personaggio" })
ns.AddLocale("ptBR", { GP_C_CHAR = "Personagem" })
ns.AddLocale("enUS", { LEDGER_DAY = "%s, %d %s" })
ns.AddLocale("deDE", { LEDGER_DAY = "%s, der %d. %s" })
ns.AddLocale("frFR", { LEDGER_DAY = "%s %d %s" })
ns.AddLocale("esES", { LEDGER_DAY = "%s, %d de %s" })
ns.AddLocale("itIT", { LEDGER_DAY = "%s %d %s" })
ns.AddLocale("ptBR", { LEDGER_DAY = "%s, %d de %s" })
ns.AddLocale("enUS", { LEDGER_CONT = "continued", LEDGER_PAGE = "page %d", LEDGER_HINT3 = "The story of the guild – turn the pages with the mouse wheel, the bookmarks filter. The points are on the Guild Points page.", LEDGER_HINT3_MGR = "The story of the guild – turn the pages with the mouse wheel, the bookmarks filter. Right-click a line to strike it." })
ns.AddLocale("deDE", { LEDGER_CONT = "Fortsetzung", LEDGER_PAGE = "Seite %d", LEDGER_HINT3 = "Die Geschichte der Gilde – blättern mit dem Mausrad, die Lesezeichen filtern. Die Punkte stehen unter Gildenpunkte.", LEDGER_HINT3_MGR = "Die Geschichte der Gilde – blättern mit dem Mausrad, die Lesezeichen filtern. Rechtsklick auf eine Zeile streicht sie." })
ns.AddLocale("frFR", { LEDGER_CONT = "suite", LEDGER_PAGE = "page %d", LEDGER_HINT3 = "L'histoire de la guilde – tournez les pages avec la molette, les signets filtrent. Les points sont dans Points de guilde.", LEDGER_HINT3_MGR = "L'histoire de la guilde – tournez les pages avec la molette, les signets filtrent. Clic droit sur une ligne pour la barrer." })
ns.AddLocale("esES", { LEDGER_CONT = "continuación", LEDGER_PAGE = "página %d", LEDGER_HINT3 = "La historia de la hermandad – pasa páginas con la rueda, los marcadores filtran. Los puntos están en Puntos de hermandad.", LEDGER_HINT3_MGR = "La historia de la hermandad – pasa páginas con la rueda, los marcadores filtran. Clic derecho en una línea para tacharla." })
ns.AddLocale("itIT", { LEDGER_CONT = "seguito", LEDGER_PAGE = "pagina %d", LEDGER_HINT3 = "La storia della gilda – sfoglia con la rotellina, i segnalibri filtrano. I punti sono in Punti gilda.", LEDGER_HINT3_MGR = "La storia della gilda – sfoglia con la rotellina, i segnalibri filtrano. Clic destro su una riga per barrarla." })
ns.AddLocale("ptBR", { LEDGER_CONT = "continuação", LEDGER_PAGE = "página %d", LEDGER_HINT3 = "A história da guilda – vire as páginas com a roda do mouse, os marcadores filtram. Os pontos estão em Pontos de guilda.", LEDGER_HINT3_MGR = "A história da guilda – vire as páginas com a roda do mouse, os marcadores filtram. Clique direito numa linha para riscá-la." })
ns.AddLocale("enUS", {
  LEDGER_TODAY_BTN = "Today", LEDGER_S = "Today the guild %s.", LEDGER_S_AND = "and",
  LEDGER_S_KILL1 = "defeated an enemy", LEDGER_S_KILL = "defeated %s enemies", LEDGER_S_BOUNTY1 = "set a bounty", LEDGER_S_BOUNTY = "set %s bounties",
  LEDGER_S_DEED1 = "did a deed", LEDGER_S_DEED = "did %s deeds", LEDGER_S_EV1 = "held an event", LEDGER_S_EV = "held %s events", LEDGER_S_ACH1 = "earned an achievement", LEDGER_S_ACH = "earned %s achievements",
  LEDGER_NUM = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve" },
})
ns.AddLocale("deDE", {
  LEDGER_TODAY_BTN = "Heute", LEDGER_S = "Heute hat die Gilde %s.", LEDGER_S_AND = "und",
  LEDGER_S_KILL1 = "einen Feind erschlagen", LEDGER_S_KILL = "%s Feinde erschlagen", LEDGER_S_BOUNTY1 = "ein Kopfgeld ausgesetzt", LEDGER_S_BOUNTY = "%s Kopfgelder ausgesetzt",
  LEDGER_S_DEED1 = "eine Tat vollbracht", LEDGER_S_DEED = "%s Taten vollbracht", LEDGER_S_EV1 = "ein Event bestritten", LEDGER_S_EV = "%s Events bestritten", LEDGER_S_ACH1 = "einen Erfolg errungen", LEDGER_S_ACH = "%s Erfolge errungen",
  LEDGER_NUM = { "eins", "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun", "zehn", "elf", "zwölf" },
})
ns.AddLocale("frFR", {
  LEDGER_TODAY_BTN = "Aujourd'hui", LEDGER_S = "Aujourd'hui, la guilde a %s.", LEDGER_S_AND = "et",
  LEDGER_S_KILL1 = "vaincu un ennemi", LEDGER_S_KILL = "vaincu %s ennemis", LEDGER_S_BOUNTY1 = "posé une prime", LEDGER_S_BOUNTY = "posé %s primes",
  LEDGER_S_DEED1 = "accompli un exploit", LEDGER_S_DEED = "accompli %s exploits", LEDGER_S_EV1 = "tenu un évènement", LEDGER_S_EV = "tenu %s évènements", LEDGER_S_ACH1 = "obtenu un haut fait", LEDGER_S_ACH = "obtenu %s hauts faits",
  LEDGER_NUM = { "un", "deux", "trois", "quatre", "cinq", "six", "sept", "huit", "neuf", "dix", "onze", "douze" },
})
ns.AddLocale("esES", {
  LEDGER_TODAY_BTN = "Hoy", LEDGER_S = "Hoy la hermandad ha %s.", LEDGER_S_AND = "y",
  LEDGER_S_KILL1 = "derrotado a un enemigo", LEDGER_S_KILL = "derrotado a %s enemigos", LEDGER_S_BOUNTY1 = "puesto una recompensa", LEDGER_S_BOUNTY = "puesto %s recompensas",
  LEDGER_S_DEED1 = "realizado una hazaña", LEDGER_S_DEED = "realizado %s hazañas", LEDGER_S_EV1 = "celebrado un evento", LEDGER_S_EV = "celebrado %s eventos", LEDGER_S_ACH1 = "conseguido un logro", LEDGER_S_ACH = "conseguido %s logros",
  LEDGER_NUM = { "uno", "dos", "tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve", "diez", "once", "doce" },
})
ns.AddLocale("itIT", {
  LEDGER_TODAY_BTN = "Oggi", LEDGER_S = "Oggi la gilda ha %s.", LEDGER_S_AND = "e",
  LEDGER_S_KILL1 = "sconfitto un nemico", LEDGER_S_KILL = "sconfitto %s nemici", LEDGER_S_BOUNTY1 = "posto una taglia", LEDGER_S_BOUNTY = "posto %s taglie",
  LEDGER_S_DEED1 = "compiuto un'impresa", LEDGER_S_DEED = "compiuto %s imprese", LEDGER_S_EV1 = "tenuto un evento", LEDGER_S_EV = "tenuto %s eventi", LEDGER_S_ACH1 = "ottenuto un'impresa", LEDGER_S_ACH = "ottenuto %s imprese",
  LEDGER_NUM = { "uno", "due", "tre", "quattro", "cinque", "sei", "sette", "otto", "nove", "dieci", "undici", "dodici" },
})
ns.AddLocale("ptBR", {
  LEDGER_TODAY_BTN = "Hoje", LEDGER_S = "Hoje a guilda %s.", LEDGER_S_AND = "e",
  LEDGER_S_KILL1 = "derrotou um inimigo", LEDGER_S_KILL = "derrotou %s inimigos", LEDGER_S_BOUNTY1 = "colocou uma recompensa", LEDGER_S_BOUNTY = "colocou %s recompensas",
  LEDGER_S_DEED1 = "realizou um feito", LEDGER_S_DEED = "realizou %s feitos", LEDGER_S_EV1 = "realizou um evento", LEDGER_S_EV = "realizou %s eventos", LEDGER_S_ACH1 = "obteve uma conquista", LEDGER_S_ACH = "obteve %s conquistas",
  LEDGER_NUM = { "um", "dois", "três", "quatro", "cinco", "seis", "sete", "oito", "nove", "dez", "onze", "doze" },
})
ns.AddLocale("enUS", { GP_LEDGER_TITLE = "Guild ledger", GP_OF_N = "of %d", GP_PAID_BY = "paid in by %s", GP_POTS_SEASON = "Pots this season", GP_POTS_ALL = "Pots, all time" })
ns.AddLocale("deDE", { GP_LEDGER_TITLE = "Kontobuch der Gilde", GP_OF_N = "von %d", GP_PAID_BY = "eingezahlt von %s", GP_POTS_SEASON = "Töpfe dieser Saison", GP_POTS_ALL = "Töpfe, gesamt" })
ns.AddLocale("frFR", { GP_LEDGER_TITLE = "Livre de comptes de la guilde", GP_OF_N = "sur %d", GP_PAID_BY = "versé par %s", GP_POTS_SEASON = "Caisses de la saison", GP_POTS_ALL = "Caisses, total" })
ns.AddLocale("esES", { GP_LEDGER_TITLE = "Libro de cuentas de la hermandad", GP_OF_N = "de %d", GP_PAID_BY = "ingresado por %s", GP_POTS_SEASON = "Botes de la temporada", GP_POTS_ALL = "Botes, total" })
ns.AddLocale("itIT", { GP_LEDGER_TITLE = "Libro dei conti della gilda", GP_OF_N = "su %d", GP_PAID_BY = "versato da %s", GP_POTS_SEASON = "Casse della stagione", GP_POTS_ALL = "Casse, totale" })
ns.AddLocale("ptBR", { GP_LEDGER_TITLE = "Livro-caixa da guilda", GP_OF_N = "de %d", GP_PAID_BY = "depositado por %s", GP_POTS_SEASON = "Caixas da temporada", GP_POTS_ALL = "Caixas, total" })
ns.AddLocale("enUS", { AE_COL_WHO = "Who", AE_COL_WHEN = "Earned on" })
ns.AddLocale("deDE", { AE_COL_WHO = "Wer", AE_COL_WHEN = "Erreicht am" })
ns.AddLocale("frFR", { AE_COL_WHO = "Qui", AE_COL_WHEN = "Obtenu le" })
ns.AddLocale("esES", { AE_COL_WHO = "Quién", AE_COL_WHEN = "Conseguido el" })
ns.AddLocale("itIT", { AE_COL_WHO = "Chi", AE_COL_WHEN = "Ottenuto il" })
ns.AddLocale("ptBR", { AE_COL_WHO = "Quem", AE_COL_WHEN = "Conquistado em" })

-- 1.4.x: strike (visible) or delete completely
ns.AddLocale("enUS", { LEDGER_STRIKE_KEEP = "Strike – take the points back, keep the line", LEDGER_PURGE = "Delete completely",
  LEDGER_PURGE_ASK = "Delete this entry completely? The points are taken back and the entry disappears for the whole guild (honor book, overview, honor roll, account). Use it for entries booked by mistake." })
ns.AddLocale("deDE", { LEDGER_STRIKE_KEEP = "Streichen – Punkte aberkennen, Zeile bleibt sichtbar", LEDGER_PURGE = "Komplett löschen",
  LEDGER_PURGE_ASK = "Diesen Eintrag komplett löschen? Die Punkte werden zurückgenommen und der Eintrag verschwindet für die ganze Gilde (Ehrenbuch, Übersicht, Ehrentafel, Konto). Für Einträge, die durch einen Fehler entstanden sind." })
ns.AddLocale("frFR", { LEDGER_STRIKE_KEEP = "Annuler – retirer les points, garder la ligne", LEDGER_PURGE = "Supprimer complètement",
  LEDGER_PURGE_ASK = "Supprimer complètement cette entrée ? Les points sont retirés et l'entrée disparaît pour toute la guilde." })
ns.AddLocale("esES", { LEDGER_STRIKE_KEEP = "Anular – retirar los puntos, mantener la línea", LEDGER_PURGE = "Borrar por completo",
  LEDGER_PURGE_ASK = "¿Borrar esta entrada por completo? Se retiran los puntos y la entrada desaparece para toda la hermandad." })
ns.AddLocale("itIT", { LEDGER_STRIKE_KEEP = "Annulla – togli i punti, la riga resta", LEDGER_PURGE = "Elimina del tutto",
  LEDGER_PURGE_ASK = "Eliminare del tutto questa voce? I punti vengono tolti e la voce sparisce per tutta la gilda." })
ns.AddLocale("ptBR", { LEDGER_STRIKE_KEEP = "Anular – tirar os pontos, manter a linha", LEDGER_PURGE = "Apagar por completo",
  LEDGER_PURGE_ASK = "Apagar esta entrada por completo? Os pontos são retirados e a entrada some para toda a guilda." })
