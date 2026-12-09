local ADDON, P = ...
local core = GuildEventManagerAPI and GuildEventManagerAPI.core
if not core then return end
-- 1.4: blood debt from the death recap; marked when only the last seen enemy was available
core.AddLocale("enUS", { PVP_DEBT_GUESS = "(death recap not readable: the enemy you saw last)" })
core.AddLocale("deDE", { PVP_DEBT_GUESS = "(Todesrückblick nicht lesbar: der zuletzt gesehene Gegner)" })
core.AddLocale("frFR", { PVP_DEBT_GUESS = "(récapitulatif de mort illisible : le dernier ennemi vu)" })
core.AddLocale("esES", { PVP_DEBT_GUESS = "(resumen de muerte ilegible: el último enemigo visto)" })
core.AddLocale("itIT", { PVP_DEBT_GUESS = "(riepilogo della morte illeggibile: l'ultimo nemico visto)" })
core.AddLocale("ptBR", { PVP_DEBT_GUESS = "(resumo da morte ilegível: o último inimigo visto)" })
