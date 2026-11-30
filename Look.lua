local ADDON, ns = ...
-- Look of the other faction (27.11.): /gem debug alliance, /gem debug horde, /gem debug look off.
-- Only colours, crests, words, banner art and posters change; every piece of
-- data stays the same and nothing is sent. The choice is saved for this
-- account and needs a /reload, as the window is built in the faction colours.
local T = ns.Theme
local LK = {}
ns.Look = LK

-- read by Theme.Faction(): a running demo (T.forced) still wins
local real = T.Faction
function T.Faction()
  if T.forced then return T.forced end
  local lf = ns.db and ns.db.lookFaction
  if lf == "alliance" or lf == "horde" then return lf end
  return real()
end

local function own()
  local f = UnitFactionGroup and UnitFactionGroup("player")
  return (f == "Alliance") and "alliance" or "horde"
end

function LK.Set(faction)
  if faction == own() then faction = nil end
  if (ns.db.lookFaction or nil) == faction then
    ns.U.Print(faction and ns.L.LOOK_ALREADY or ns.L.LOOK_OWN)
    return
  end
  ns.db.lookFaction = faction
  ns.U.Print(faction and ns.L.LOOK_SET or ns.L.LOOK_RESET)
  if ReloadUI then ReloadUI() end
end

-- reminder after login, so nobody forgets the borrowed look
function LK.Remind()
  local lf = ns.db and ns.db.lookFaction
  if lf and lf ~= own() then ns.U.Print(ns.L.LOOK_ACTIVE) end
end

local f = CreateFrame("Frame")
pcall(f.RegisterEvent, f, "PLAYER_LOGIN")
f:SetScript("OnEvent", function() ns.SafeCall("lookRemind", LK.Remind) end)

ns.SlashExt = ns.SlashExt or {}
ns.SlashExt.alliance = function() LK.Set("alliance") end
ns.SlashExt.allianz = ns.SlashExt.alliance
ns.SlashExt.horde = function() LK.Set("horde") end
ns.SlashExt.look = function(rest)
  rest = (rest or ""):lower()
  if rest:find("^al") then LK.Set("alliance")
  elseif rest:find("^ho") then LK.Set("horde")
  else LK.Set(nil) end
end
