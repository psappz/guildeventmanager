local ADDON, ns = ...
-- Strings of holidays and module areas (0.9), all six languages
ns.AddLocale("enUS", {
  TYPE_CLOSED = "This event type is not available right now (area locked or holiday not running).",
  AREA_ONLY_GM = "Only the guild master unlocks the areas of a module.",
  AREA_PVP = "PvP",
  AREA_PVE = "PvE",
  AREA_UNLOCK = "Unlocked for the guild:",
  AREA_ON = "unlocked",
  AREA_OFF = "locked",
})
ns.AddLocale("deDE", {
  TYPE_CLOSED = "Diese Event-Art ist gerade nicht verfügbar (Bereich gesperrt oder Feiertag läuft nicht).",
  AREA_ONLY_GM = "Nur der Gildenmeister schaltet die Bereiche eines Moduls frei.",
  AREA_PVP = "PvP",
  AREA_PVE = "PvE",
  AREA_UNLOCK = "Für die Gilde freigeschaltet:",
  AREA_ON = "freigeschaltet",
  AREA_OFF = "gesperrt",
})
ns.AddLocale("frFR", {
  TYPE_CLOSED = "Ce type d'évènement n'est pas disponible pour l'instant (domaine verrouillé ou fête pas en cours).",
  AREA_ONLY_GM = "Seul le maître de guilde déverrouille les domaines d'un module.",
  AREA_PVP = "JcJ",
  AREA_PVE = "JcE",
  AREA_UNLOCK = "Déverrouillé pour la guilde :",
  AREA_ON = "déverrouillé",
  AREA_OFF = "verrouillé",
})
ns.AddLocale("esES", {
  TYPE_CLOSED = "Este tipo de evento no está disponible ahora (área bloqueada o la festividad no está en curso).",
  AREA_ONLY_GM = "Solo el maestro de hermandad desbloquea las áreas de un módulo.",
  AREA_PVP = "JcJ",
  AREA_PVE = "JcE",
  AREA_UNLOCK = "Desbloqueado para la hermandad:",
  AREA_ON = "desbloqueado",
  AREA_OFF = "bloqueado",
})
ns.AddLocale("itIT", {
  TYPE_CLOSED = "Questo tipo di evento ora non è disponibile (area bloccata o festività non in corso).",
  AREA_ONLY_GM = "Solo il maestro di gilda sblocca le aree di un modulo.",
  AREA_PVP = "PvP",
  AREA_PVE = "PvE",
  AREA_UNLOCK = "Sbloccato per la gilda:",
  AREA_ON = "sbloccato",
  AREA_OFF = "bloccato",
})
ns.AddLocale("ptBR", {
  TYPE_CLOSED = "Este tipo de evento não está disponível agora (área bloqueada ou feriado fora do período).",
  AREA_ONLY_GM = "Só o mestre da guilda desbloqueia as áreas de um módulo.",
  AREA_PVP = "JxJ",
  AREA_PVE = "JxA",
  AREA_UNLOCK = "Desbloqueado para a guilda:",
  AREA_ON = "desbloqueado",
  AREA_OFF = "bloqueado",
})
