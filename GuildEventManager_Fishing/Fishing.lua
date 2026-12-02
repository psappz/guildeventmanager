local ADDON, F = ...
-- GuildEventManager Fishing (0.1): built only on the public API
-- (GuildEventManagerAPI), as an outside developer would.
--
-- Three event types:
--  * fish_guild   – guild scoring next to the official Stranglethorn Fishing
--                   Extravaganza (Sunday 14:00 realm time): every fish of the
--                   scoring that a member catches counts; places 1–3 get GP,
--                   an official win ("Master Angler") a bonus.
--  * fish_teams   – fishing PvP in teams: every honorable kill in Stranglethorn
--                   during the event counts for the team; the best team's
--                   members get GP.
--  * fish_own     – own guild fishing contest (0.2): a zone or anywhere, one or
--                   more fish, a target amount; whoever reaches it first wins
--                   and counting ends for everyone; places 2 and 3 as at that
--                   moment; nobody reaches it: most fish wins.
--  * fish_geddon  – Anglergeddon: one or several raids, all kills together
--                   towards a goal; reached: everyone gets the same GP, the
--                   group or raid with the most kills a bonus.
local API = GuildEventManagerAPI
if not API then return end
local L = API.L

local STV = 1434                     -- Stranglethorn Vale (map id, probe 22.11.)
local SPECKLED = 19807               -- Speckled Tastyfish
local RARE = { 19803, 19805, 19806 } -- Brownell's Blue Striped Racer, Keefer's Angelfish, Dezian Queenfish
local MASTER_ANGLER = 8193           -- quest: 40 Speckled Tastyfish to Riggle Bassbait
local RIGGLE = { ["Riggle Bassbait"] = true, ["Riggle Barschköder"] = true, ["Riggle Bassbait "] = true }
local FISH_ICON = "Interface\\Icons\\INV_Misc_Fish_02"

F.STV, F.SPECKLED, F.RARE = STV, SPECKLED, RARE

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
-- own fishing skill: rank, max (nil if unknown)
function F.FishingSkill()
  if not GetProfessions then return nil end
  local ok, _, _, _, fishing = pcall(GetProfessions)
  if not ok or not fishing then return nil end
  local ok2, _, _, rank, maxRank = pcall(GetProfessionInfo, fishing)
  if not ok2 then return nil end
  return tonumber(rank), tonumber(maxRank)
end

-- which items count in a guild scoring event
function F.ScoringItems(e)
  local s = API.EventSettings(e)
  local set = {}
  if s.scoring == "one" then
    set[tonumber(s.fish) or SPECKLED] = true
  elseif s.scoring == "all" then
    set[SPECKLED] = true
    for _, id in ipairs(RARE) do set[id] = true end
  else
    set[SPECKLED] = true
  end
  return set
end

local function inSTV(x)
  if x and x.map then return x.map == STV end
  return API.ZoneIs(STV)
end

-- running events of a type that I take part in
local function myRunning(typeId)
  local out = {}
  for _, e in ipairs(API.GetEvents(function(e) return e.type == typeId end)) do
    if API.ContestRunning(e) and API.IsSigned(e) then out[#out + 1] = e end
  end
  return out
end
F.MyRunning = myRunning

---------------------------------------------------------------------------
-- Own storage: bonus per event (win + partial turn-ins), unknown NPC yells
---------------------------------------------------------------------------
local function store() return API.Storage("fishing") end

local function bonusOf(e)
  local s = store()
  s.bonus = s.bonus or {}
  s.bonus[e.id] = s.bonus[e.id] or { win = 0, small = 0, big = 0 }
  return s.bonus[e.id]
end

-- the bonus proposal for the referee: win + partial turn-ins
local function suggest(e)
  local set = API.EventSettings(e)
  local b = bonusOf(e)
  local pts = b.win * (tonumber(set.winBonus) or 0) + b.small * (tonumber(set.gpSmall) or 0) + b.big * (tonumber(set.gpBig) or 0)
  if pts > 0 then API.SuggestBonus(e, nil, pts, b.win > 0 and "FISH_BONUS_MASTER" or "FISH_BONUS_SACKS") end
end

-- NPC yells we do not know yet are kept for the next probe (wording of start and end)
local function logYell(x)
  local s = store()
  s.yells = s.yells or {}
  if #s.yells >= 50 then table.remove(s.yells, 1) end
  s.yells[#s.yells + 1] = { at = x.at, npc = x.npc, text = x.text, chat = x.chat, zone = x.zone }
end

---------------------------------------------------------------------------
-- Game watcher
---------------------------------------------------------------------------
-- fish caught: every own loot of a scoring fish (the tournament fish come only
-- from fishing; the loot window of fishing is not reliable on Forever, the
-- loot chat line is – probe of 22.11.)
API.OnGame("loot", function(x)
  if x.pushed then return end
  for _, e in ipairs(myRunning("fish_guild")) do
    if F.ScoringItems(e)[x.item] then API.AddScore(e, x.qty or 1) end
  end
end, "fishing")

-- partial turn-ins: the count of Speckled Tastyfish drops by 5 or 10
API.WatchItem(SPECKLED)
API.OnGame("itemcount", function(x)
  if x.item ~= SPECKLED or not x.prev or x.count >= x.prev then return end
  local drop = x.prev - x.count
  for _, e in ipairs(API.GetEvents(function(e) return e.type == "fish_guild" and API.IsSigned(e) and e.status ~= "cancelled" end)) do
    local from = e.start or 0
    if x.at and x.at >= from and x.at <= (e.finish or from) + 3600 then
      local b = bonusOf(e)
      if drop == 10 then b.big = b.big + 1 elseif drop == 5 then b.small = b.small + 1 end
      if drop == 5 or drop == 10 then suggest(e) end
    end
  end
end, "fishing")

-- official win: quest "Master Angler"
API.OnGame("questdone", function(x)
  if x.id ~= MASTER_ANGLER then return end
  for _, e in ipairs(API.GetEvents(function(e) return e.type == "fish_guild" and API.IsSigned(e) and e.status ~= "cancelled" end)) do
    local from = e.start or 0
    if x.at and x.at >= from - 600 and x.at <= (e.finish or from) + 3600 then
      bonusOf(e).win = 1
      suggest(e)
      API.Alert(L.FISH_WON_ALERT)
    end
  end
end, "fishing")

-- Riggle: everything he says is logged; a call after 10 minutes of counting
-- reports the end (provisional, the referee confirms)
API.OnGame("npcsay", function(x)
  -- everything NPCs say around a tournament is kept (wording of start and end call)
  local near = false
  for _, e in ipairs(API.GetEvents(function(e) return e.type == "fish_guild" and e.status ~= "cancelled" end)) do
    if x.at and x.at >= (e.start or 0) - 1800 and x.at <= (e.finish or e.start or 0) + 1800 then near = true end
  end
  if near then logYell(x) end
  -- Riggle (any language: the name contains "Riggle")
  if not (x.npc and (RIGGLE[x.npc] or x.npc:find("Riggle"))) then return end
  for _, e in ipairs(myRunning("fish_guild")) do
    if x.at and x.at - (e.start or 0) > 600 and not API.EndPending(e) then API.ReportEnd(e, "riggle") end
  end
end, "fishing")

-- honorable kills in Stranglethorn: teams and Anglergeddon
API.OnGame("pvpkill", function(x)
  if not inSTV(x) then return end
  for _, t in ipairs({ "fish_teams", "fish_geddon" }) do
    for _, e in ipairs(myRunning(t)) do API.AddScore(e, 1) end
  end
end, "fishing")

-- teams: at the end the referee's client proposes the GP for the best team
API.On("CONTEST_END", function(e)
  if not e or e.type ~= "fish_teams" or not API.CanManage(e) then return end
  local gp = tonumber(API.EventSettings(e).teamGP) or 0
  if gp <= 0 then return end
  local st = API.TeamStandings(e)
  local top = st[1] and st[1].value or 0
  if top <= 0 then return end
  for _, t in ipairs(st) do
    if t.value == top then for _, k in ipairs(t.members or {}) do API.SuggestBonus(e, k, gp, "FISH_BONUS_TEAM") end end
  end
end)

---------------------------------------------------------------------------
-- Own guild contest (stage 2): zones and fish
---------------------------------------------------------------------------
-- zones with water (uiMapID; English names only as a fallback, the client
-- gives the localized name)
local ZONES = {
  { 1411, "Durotar", "kal" }, { 1412, "Mulgore", "kal" }, { 1413, "The Barrens", "kal" }, { 1438, "Teldrassil", "kal" },
  { 1439, "Darkshore", "kal" }, { 1440, "Ashenvale", "kal" }, { 1441, "Thousand Needles", "kal" }, { 1442, "Stonetalon Mountains", "kal" },
  { 1443, "Desolace", "kal" }, { 1444, "Feralas", "kal" }, { 1445, "Dustwallow Marsh", "kal" }, { 1446, "Tanaris", "kal" },
  { 1447, "Azshara", "kal" }, { 1448, "Felwood", "kal" }, { 1449, "Un'Goro Crater", "kal" }, { 1450, "Moonglade", "kal" },
  { 1451, "Silithus", "kal" }, { 1452, "Winterspring", "kal" },
  { 1429, "Elwynn Forest", "ek" }, { 1426, "Dun Morogh", "ek" }, { 1420, "Tirisfal Glades", "ek" }, { 1421, "Silverpine Forest", "ek" },
  { 1436, "Westfall", "ek" }, { 1432, "Loch Modan", "ek" }, { 1433, "Redridge Mountains", "ek" }, { 1431, "Duskwood", "ek" },
  { 1437, "Wetlands", "ek" }, { 1424, "Hillsbrad Foothills", "ek" }, { 1416, "Alterac Mountains", "ek" }, { 1417, "Arathi Highlands", "ek" },
  { 1434, "Stranglethorn Vale", "ek" }, { 1435, "Swamp of Sorrows", "ek" }, { 1425, "The Hinterlands", "ek" }, { 1422, "Western Plaguelands", "ek" },
  { 1423, "Eastern Plaguelands", "ek" }, { 1428, "Burning Steppes", "ek" }, { 1419, "Blasted Lands", "ek" },
}
-- fish by the level of the waters (a hint for the leader, not a rule:
-- what bites depends on zone and water)
local WATERS = {
  { id = "w1", labelKey = "FISH_W1", fish = { { 6291, "Raw Brilliant Smallfish" }, { 6303, "Raw Slitherskin Mackerel" }, { 6289, "Raw Longjaw Mud Snapper" } } },
  { id = "w2", labelKey = "FISH_W2", fish = { { 6308, "Raw Bristle Whisker Catfish" }, { 6361, "Raw Rainbow Fin Albacore" }, { 6317, "Raw Loch Frenzy" }, { 6522, "Deviate Fish" }, { 21071, "Raw Sagefish" } } },
  { id = "w3", labelKey = "FISH_W3", fish = { { 8365, "Raw Mithril Head Trout" }, { 6362, "Raw Rockscale Cod" }, { 6358, "Oily Blackmouth" }, { 6359, "Firefin Snapper" }, { 4603, "Raw Spotted Yellowtail" } } },
  { id = "w4", labelKey = "FISH_W4", fish = { { 13754, "Raw Glossy Mightfish" }, { 13758, "Raw Redgill" }, { 13756, "Raw Summer Bass" }, { 13755, "Winter Squid" },
    { 13759, "Raw Nightfin Snapper" }, { 13760, "Raw Sunscale Salmon" }, { 13422, "Stonescale Eel" }, { 13889, "Raw Whitescale Salmon" },
    { 13893, "Large Raw Mightfish" }, { 13888, "Darkclaw Lobster" }, { 21153, "Raw Greater Sagefish" } } },
}
F.ZONES, F.WATERS = ZONES, WATERS

local function itemName(id, fallback)
  local get = (C_Item and C_Item.GetItemNameByID) or (GetItemInfo and function(i) return (GetItemInfo(i)) end)
  if get then
    local ok, n = pcall(get, id)
    if ok and type(n) == "string" and n ~= "" then return n end
  end
  return fallback
end
-- ask the client for the names early (they come from the server)
if C_Item and C_Item.RequestLoadItemDataByID then
  for _, w in ipairs(WATERS) do for _, f in ipairs(w.fish) do pcall(C_Item.RequestLoadItemDataByID, f[1]) end end
end

local function zoneName(id, fallback)
  if C_Map and C_Map.GetMapInfo then
    local ok, info = pcall(C_Map.GetMapInfo, id)
    if ok and type(info) == "table" and type(info.name) == "string" and info.name ~= "" then return info.name end
  end
  return fallback
end

local function zoneOptions(cont)
  local out = {}
  for _, z in ipairs(ZONES) do if z[3] == cont then out[#out + 1] = { z[1], zoneName(z[1], z[2]) } end end
  table.sort(out, function(a, b) return a[2] < b[2] end)
  return out
end

-- the zone and the fish of an own contest (from its settings)
function F.OwnZone(e)
  local s = API.EventSettings(e)
  if s.cont == "kal" then return tonumber(s.zoneK) end
  if s.cont == "ek" then return tonumber(s.zoneE) end
  return nil
end

function F.OwnFish(e)
  local s = API.EventSettings(e)
  local set, any = {}, false
  local list = s["fish_" .. tostring(s.water or "w3")]
  for _, id in ipairs(type(list) == "table" and list or {}) do
    if tonumber(id) then set[tonumber(id)] = true; any = true end
  end
  if not any then
    -- nothing ticked: every fish of these waters counts
    for _, w in ipairs(WATERS) do
      if w.id == (s.water or "w3") then for _, f in ipairs(w.fish) do set[f[1]] = true end end
    end
  end
  return set
end

-- a short line: "Raw Rockscale Cod, Firefin Snapper · Stranglethorn Vale · 20"
function F.OwnSummary(e)
  local s = API.EventSettings(e)
  local names, set = {}, F.OwnFish(e)
  local ticked = s["fish_" .. tostring(s.water or "w3")]
  if type(ticked) == "table" and #ticked > 0 then
    for _, w in ipairs(WATERS) do for _, f in ipairs(w.fish) do if set[f[1]] then names[#names + 1] = itemName(f[1], f[2]) end end end
  else
    for _, w in ipairs(WATERS) do if w.id == (s.water or "w3") then names[1] = L.FISH_ALL_OF:format(L[w.labelKey]) end end
  end
  local z = F.OwnZone(e)
  local zn = L.FISH_ANYWHERE
  if z then for _, x in ipairs(ZONES) do if x[1] == z then zn = zoneName(x[1], x[2]) end end end
  return table.concat(names, ", "), zn, tonumber(s.target) or 0
end

local function ownCounts(e, x)
  if not F.OwnFish(e)[x.item] then return false end
  local z = F.OwnZone(e)
  if not z then return true end
  if x.map then return x.map == z end
  return API.ZoneIs(z)
end
F.OwnCounts = ownCounts

API.OnGame("loot", function(x)
  if x.pushed then return end
  for _, e in ipairs(myRunning("fish_own")) do
    if ownCounts(e, x) then API.AddScore(e, x.qty or 1) end
  end
end, "fishing")

local function canSignUpOwn(e, key)
  if key and key ~= API.PlayerKey() then return true end
  if GetProfessions then
    local ok, _, _, _, fishing = pcall(GetProfessions)
    if ok and fishing == nil then return false, L.FISH_NO_SKILL end
  end
  return true
end

---------------------------------------------------------------------------
-- Sign-up: fishing skill and level (own character only)
---------------------------------------------------------------------------
local function canSignUpGuild(e, key)
  if key and key ~= API.PlayerKey() then return true end
  local hints = {}
  local rank = F.FishingSkill()
  if rank then
    if rank < 150 then return false, L.FISH_SKILL_LOW:format(rank) end
    if rank < 225 then hints[#hints + 1] = L.FISH_NEED_LURES:format(rank) end
  end
  local lvl = API.MemberLevel()
  if lvl and lvl < 35 then hints[#hints + 1] = L.FISH_LEVEL_LOW:format(lvl) end
  return true, nil, hints
end

local function canSignUpPvP(e, key)
  if key and key ~= API.PlayerKey() then return true end
  local lvl = API.MemberLevel()
  if lvl and lvl < 40 then return true, nil, { L.FISH_PVP_LEVEL:format(lvl) } end
  return true
end

---------------------------------------------------------------------------
-- Event types
---------------------------------------------------------------------------
local function num(id, labelKey, default, max)
  return { id = id, kind = "number", labelKey = labelKey, default = default, min = 0, max = max or 500 }
end

local FISH_OPTIONS = {
  { SPECKLED, "FISH_19807" }, { 19803, "FISH_19803" }, { 19805, "FISH_19805" }, { 19806, "FISH_19806" },
}

local guild = {
  id = "fish_guild", nameKey = "FISH_T_GUILD", descKey = "FISH_T_GUILD_D", icon = FISH_ICON,
  kind = "short", group = "none", remind = true, color = { 0.25, 0.6, 0.85 },
  repeatDefault = { every = "week" },
  settings = {
    { id = "scoring", kind = "choice", labelKey = "FISH_S_SCORING", default = "speckled",
      options = { { "speckled", "FISH_S_SPECKLED" }, { "all", "FISH_S_ALL" }, { "one", "FISH_S_ONE" } } },
    { id = "fish", kind = "choice", labelKey = "FISH_S_FISH", default = SPECKLED, options = FISH_OPTIONS,
      showIf = function(v) return v.scoring == "one" end },
    num("gp1", "FISH_S_GP1", 50), num("gp2", "FISH_S_GP2", 30), num("gp3", "FISH_S_GP3", 15),
    num("winBonus", "FISH_S_WIN", 25),
    num("gpSmall", "FISH_S_SMALL", 0, 50), num("gpBig", "FISH_S_BIG", 0, 50),
  },
  canSignUp = canSignUpGuild,
  contest = {
    rank = "high", ties = "shared",
    places = function(e) local s = API.EventSettings(e); return { tonumber(s.gp1) or 0, tonumber(s.gp2) or 0, tonumber(s.gp3) or 0 } end,
    format = function(v) return L.FISH_N:format(v) end,
  },
  reminders = {
    { before = 30 * 60, textKey = "FISH_REMIND", checklist = { "FISH_CL_HEARTH", "FISH_CL_BAGS", "FISH_CL_LURES", "FISH_CL_SPOT", "FISH_CL_RELOAD" } },
  },
  rules = function(e)
    local s = API.EventSettings(e)
    return {
      { icon = "clock", title = L.FISH_R1_T, text = L.FISH_R1 },
      { icon = "fish", title = L.FISH_R2_T, text = L.FISH_R2 },
      { icon = "trophy", title = L.FISH_R3_T, text = L.FISH_R3:format(s.gp1 or 0, s.gp2 or 0, s.gp3 or 0, s.winBonus or 0) },
      { icon = "warning", title = L.FISH_R4_T, text = L.FISH_R4 },
      { icon = "check", title = L.FISH_R5_T, text = L.FISH_R5 },
      { icon = "info", title = L.FISH_R6_T, text = L.FISH_R6 },
    }
  end,
}

local teams = {
  id = "fish_teams", nameKey = "FISH_T_TEAMS", descKey = "FISH_T_TEAMS_D", icon = "Interface\\Icons\\INV_Fishingpole_02",
  kind = "short", group = "teams", color = { 0.85, 0.3, 0.25 },
  settings = { num("teamGP", "FISH_S_TEAMGP", 30) },
  canSignUp = canSignUpPvP,
  contest = { rank = "high", ties = "shared", places = { 0, 0, 0 }, format = function(v) return L.FISH_KILLS:format(v) end },
  rules = function(e)
    local s = API.EventSettings(e)
    return {
      { icon = "group", title = L.FISH_RT1_T, text = L.FISH_RT1 },
      { icon = "sword", title = L.FISH_RT2_T, text = L.FISH_RT2 },
      { icon = "trophy", title = L.FISH_RT3_T, text = L.FISH_RT3:format(s.teamGP or 0) },
      { icon = "warning", title = L.FISH_RT4_T, text = L.FISH_RT4 },
    }
  end,
}

local ownSettings = {
  { id = "cont", kind = "choice", labelKey = "FISH_S_CONT", default = "any",
    options = { { "any", "FISH_ANYWHERE" }, { "kal", "FISH_KALIMDOR" }, { "ek", "FISH_EK" } } },
  { id = "zoneK", kind = "choice", labelKey = "FISH_S_ZONE", default = 1446, options = function() return zoneOptions("kal") end,
    showIf = function(v) return v.cont == "kal" end },
  { id = "zoneE", kind = "choice", labelKey = "FISH_S_ZONE", default = 1434, options = function() return zoneOptions("ek") end,
    showIf = function(v) return v.cont == "ek" end },
  { id = "water", kind = "choice", labelKey = "FISH_S_WATER", default = "w3",
    options = { { "w1", "FISH_W1" }, { "w2", "FISH_W2" }, { "w3", "FISH_W3" }, { "w4", "FISH_W4" } } },
}
for _, w in ipairs(WATERS) do
  local wid = w.id
  ownSettings[#ownSettings + 1] = { id = "fish_" .. wid, kind = "multi", labelKey = "FISH_S_FISHES", default = {},
    options = function()
      local o = {}
      for _, f in ipairs(w.fish) do o[#o + 1] = { f[1], itemName(f[1], f[2]) } end
      return o
    end,
    showIf = function(v) return (v.water or "w3") == wid end }
end
for _, d in ipairs({ { id = "target", kind = "number", labelKey = "FISH_S_TARGET", default = 20, min = 1, max = 1000 },
  num("gp1", "FISH_S_GP1", 30), num("gp2", "FISH_S_GP2", 20), num("gp3", "FISH_S_GP3", 10) }) do
  ownSettings[#ownSettings + 1] = d
end

local own = {
  id = "fish_own", nameKey = "FISH_T_OWN", descKey = "FISH_T_OWN_D", icon = "Interface\\Icons\\INV_Misc_Fish_09",
  kind = "short", group = "none", remind = true, color = { 0.3, 0.7, 0.6 },
  settings = ownSettings,
  canSignUp = canSignUpOwn,
  contest = {
    rank = "high", ties = "shared",
    target = function(e) return tonumber(API.EventSettings(e).target) end,
    places = function(e) local s = API.EventSettings(e); return { tonumber(s.gp1) or 0, tonumber(s.gp2) or 0, tonumber(s.gp3) or 0 } end,
    format = function(v) return L.FISH_N:format(v) end,
  },
  rules = function(e)
    local fish, zone, target = F.OwnSummary(e)
    local s = API.EventSettings(e)
    return {
      { icon = "fish", title = L.FISH_RO1_T, text = L.FISH_RO1:format(fish, zone) },
      { icon = "trophy", title = L.FISH_RO2_T, text = L.FISH_RO2:format(target) },
      { icon = "clock", title = L.FISH_RO3_T, text = L.FISH_RO3 },
      { icon = "coin", title = L.FISH_RO4_T, text = L.FISH_RO4:format(s.gp1 or 0, s.gp2 or 0, s.gp3 or 0) },
    }
  end,
}

local geddon = {
  id = "fish_geddon", nameKey = "FISH_T_GEDDON", descKey = "FISH_T_GEDDON_D", icon = "Interface\\Icons\\INV_Misc_Fish_14",
  kind = "short", group = "raid", color = { 0.85, 0.3, 0.25 },
  settings = { num("goal", "FISH_S_GOAL", 150, 5000), num("reward", "FISH_S_REWARD", 30), num("bonus", "FISH_S_BONUS", 10) },
  canSignUp = canSignUpPvP,
  contest = {
    rank = "high", ties = "shared", places = { 0, 0, 0 },
    format = function(v) return L.FISH_KILLS:format(v) end,
    goal = {
      target = function(e) return tonumber(API.EventSettings(e).goal) end,
      reward = function(e) return tonumber(API.EventSettings(e).reward) end,
      groupBonus = function(e) return tonumber(API.EventSettings(e).bonus) end,
    },
  },
  rules = function(e)
    local s = API.EventSettings(e)
    return {
      { icon = "fish", title = L.FISH_RG1_T, text = L.FISH_RG1 },
      { icon = "sword", title = L.FISH_RG2_T, text = L.FISH_RG2:format(s.goal or 0) },
      { icon = "coin", title = L.FISH_RG3_T, text = L.FISH_RG3:format(s.reward or 0, s.bonus or 0) },
      { icon = "warning", title = L.FISH_RG4_T, text = L.FISH_RG4 },
    }
  end,
}

---------------------------------------------------------------------------
-- Guild achievements of the module (decided 23.11.)
---------------------------------------------------------------------------
local gach = {
  { id = "f_tight", nameKey = "FISH_GA_TIGHT", descKey = "FISH_GA_TIGHT_D", icon = "Interface\\Icons\\INV_Fishingpole_01", tiers = { 1, 5, 20 },
    stat = function(ctx, def, from, to)
      -- official wins: members whose bonus proposal names "Master Angler"
      local out = {}
      for _, x in ipairs(ctx.events) do
        if x.type == "fish_guild" and x.ts >= from and x.ts < to then
          for k, s in pairs(x.ev.scores or {}) do
            if type(s) == "table" and type(s.bo) == "table" and s.bo.r == "FISH_BONUS_MASTER" then out[#out + 1] = { ts = x.ts, add = 1, who = k } end
          end
        end
      end
      table.sort(out, function(a, b) return a.ts < b.ts end)
      return out
    end },
  { id = "f_save", nameKey = "FISH_GA_SAVE", descKey = "FISH_GA_SAVE_D", icon = "Interface\\Icons\\INV_Misc_Fish_14", tiers = { 1, 3, 10 },
    stat = function(ctx, def, from, to)
      local out = {}
      for _, x in ipairs(ctx.events) do
        local ts = tonumber(x.ev.cend) or x.ts
        if x.type == "fish_geddon" and x.ev.cendWhy == "goal" and ts >= from and ts < to then out[#out + 1] = { ts = ts, add = 1 } end
      end
      return out
    end },
}

---------------------------------------------------------------------------
API.RegisterModule({
  id = "fishing", nameKey = "FISH_MOD", version = 1, addon = "GuildEventManager_Fishing",
  requires = { api = 7 },
  eventTypes = { guild, own, teams, geddon },
  guildAchievements = gach,
  about = { descKey = "FISH_ABOUT", points = { "FISH_ABOUT_1", "FISH_ABOUT_2", "FISH_ABOUT_3" }, get = "CurseForge: GuildEventManager Fishing" },
})

---------------------------------------------------------------------------
-- Sidebar page "Fishing" (under modules, next to Raids and PvP)
---------------------------------------------------------------------------
local TYPES = { fish_guild = true, fish_own = true, fish_teams = true, fish_geddon = true }
local TYPE_ICON = { fish_guild = guild.icon, fish_own = own.icon, fish_teams = teams.icon, fish_geddon = geddon.icon }
local TYPE_DEF = { fish_guild = guild, fish_own = own, fish_teams = teams, fish_geddon = geddon }
local W = API.Widgets

-- planned or running fishing events, soonest first
function F.Upcoming()
  local now = API.Now()
  local out = API.GetEvents(function(e)
    if not TYPES[e.type] or e.status == "cancelled" or e.status == "done" then return false end
    return API.ContestRunning(e) or (e.finish or e.start or 0) >= now
  end)
  table.sort(out, function(a, b) return (a.start or 0) < (b.start or 0) end)
  return out
end

-- finished tournaments of the season (newest first) and the season's anglers
function F.Season()
  local from, to = API.SeasonStart(), API.SeasonEnd() or math.huge
  local evs = API.GetEvents(function(e)
    return e.type == "fish_guild" and e.status ~= "cancelled" and (e.start or 0) >= (from or 0) and (e.start or 0) < to
      and (e.status == "done" or API.ContestEnded(e) ~= nil)
  end)
  table.sort(evs, function(a, b) return (a.start or 0) > (b.start or 0) end)
  local by = {}
  for _, e in ipairs(evs) do
    for k, sc in pairs(e.scores or {}) do
      if type(sc) == "table" and tonumber(sc.v) then
        local who = API.MainOf(k) or k
        local r = by[who] or { key = who, fish = 0, n = 0, wins = 0 }
        by[who] = r
        r.fish = r.fish + tonumber(sc.v); r.n = r.n + 1
        if type(sc.bo) == "table" and sc.bo.r == "FISH_BONUS_MASTER" then r.wins = r.wins + 1 end
      end
    end
  end
  local list = {}
  for _, r in pairs(by) do if r.fish > 0 or r.wins > 0 then list[#list + 1] = r end end
  table.sort(list, function(a, b)
    if a.fish ~= b.fish then return a.fish > b.fish end
    return a.key < b.key
  end)
  return evs, list, by
end

local function statusText(e)
  if API.ContestRunning(e) or e.status == "running" then return "|cff6fbf73" .. L.FISH_P_LIVE .. "|r" end
  local st = API.SignupStatus(e)
  if st then return L["ST_" .. st] or st end
  return "|cff9a8f80" .. L.HOME_NOT_SIGNED .. "|r"
end

local function eventRow(parent)
  local th = API.Theme()
  local r = CreateFrame("Button", nil, parent, "BackdropTemplate")
  r:SetHeight(28)
  W.Paint(r, { th.panel[1], th.panel[2], th.panel[3], 0.6 }, th.line)
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(20, 20); r.icon:SetPoint("LEFT", 5, 0)
  r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  r.when = W.Text(r, 11, "title")
  r.when:SetPoint("LEFT", r.icon, "RIGHT", 8, 0); r.when:SetWidth(150)
  r.name = W.Text(r, 12, "text")
  r.name:SetPoint("LEFT", r.when, "RIGHT", 6, 0)
  r.st = W.Text(r, 11, "muted")
  r.st:SetPoint("RIGHT", -8, 0); r.st:SetJustifyH("RIGHT")
  r.name:SetPoint("RIGHT", r.st, "LEFT", -8, 0); r.name:SetWordWrap(false)
  r:SetScript("OnEnter", function(self) self:SetBackdropColor(th.panel2[1], th.panel2[2], th.panel2[3], 1) end)
  r:SetScript("OnLeave", function(self) self:SetBackdropColor(th.panel[1], th.panel[2], th.panel[3], 0.6) end)
  r:SetScript("OnClick", function(self) if self.ev then API.OpenEvent(self.ev) end end)
  return r
end

local function newFields(typeId)
  if typeId ~= "fish_guild" then return nil end
  -- the official tournament: Sunday 14:00–16:00 realm time
  local start = API.NextServerTime(1, "14:00")
  return { start = start, finish = start + 2 * 3600 }
end

local function buildPage(p)
  p.head = API.Section(p, L.FISH_P_NEXT)
  p.head:SetPoint("TOPLEFT", 0, -4)
  p.btns = {}
  local prev
  for _, x in ipairs({ { "fish_geddon", L.FISH_P_NEW_GEDDON }, { "fish_teams", L.FISH_P_NEW_TEAMS }, { "fish_own", L.FISH_P_NEW_OWN }, { "fish_guild", L.FISH_P_NEW_GUILD } }) do
    local b = W.Button(p, x[2], x[1] == "fish_guild", 22)
    b:SetWidth(math.max(90, (b.label and b.label:GetStringWidth() or 80) + 20))
    if prev then b:SetPoint("RIGHT", prev, "LEFT", -6, 0) else b:SetPoint("TOPRIGHT", 0, 0) end
    b.type = x[1]
    b:SetScript("OnClick", function(self) API.NewEvent(self.type, newFields(self.type)) end)
    p.btns[#p.btns + 1] = b
    prev = b
  end
  p.head.line:SetPoint("RIGHT", prev, "LEFT", -10, 0)
  p.rows = W.Pool(p, function(parent) return eventRow(parent) end)
  p.none = W.Text(p, 11, "muted")
  p.tip = W.Text(p, 10, "muted")

  p.me = API.Section(p, L.FISH_P_ME)
  p.meText = W.Text(p, 11, "text"); p.meText:SetSpacing(5)
  p.rank = API.Section(p, L.FISH_P_RANK)
  p.rankText = W.Text(p, 11, "text"); p.rankText:SetSpacing(5)
  p.last = API.Section(p, L.FISH_P_LAST)
  p.lastText = W.Text(p, 11, "text"); p.lastText:SetSpacing(5)
end

local function refreshPage(p)
  for _, b in ipairs(p.btns) do b:SetShown(API.CanCreate(b.type) and true or false) end
  -- upcoming
  local up = F.Upcoming()
  local y = -30
  for i, e in ipairs(up) do
    if i > 6 then break end
    local r = p.rows:Get(i)
    r.ev = e
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, y); r:SetPoint("RIGHT", p, "RIGHT", 0, 0)
    r.icon:SetTexture(TYPE_ICON[e.type] or FISH_ICON)
    r.when:SetText(API.FormatTime(e.start, "datetime"))
    local tn = L[(TYPE_DEF[e.type] or geddon).nameKey]
    local nm = e.name and e.name ~= "" and e.name or tn
    r.name:SetText(nm ~= tn and (nm .. "  |cff9a8f80" .. tn .. "|r") or nm)
    r.st:SetText(statusText(e))
    y = y - 32
  end
  p.rows:HideFrom(math.min(#up, 6) + 1)
  p.none:ClearAllPoints()
  if #up == 0 then
    p.none:SetPoint("TOPLEFT", 4, y - 2); p.none:SetText(L.FISH_P_NONE); p.none:Show(); y = y - 22
  else p.none:Hide() end
  p.tip:ClearAllPoints(); p.tip:SetPoint("TOPLEFT", 4, y - 2); p.tip:SetText(L.FISH_P_TIP)
  y = y - 30

  -- two columns: my fishing | best anglers
  local evs, list, by = F.Season()
  local half = math.floor((p:GetWidth() or 600) / 2) - 10
  p.me:ClearAllPoints(); p.me:SetPoint("TOPLEFT", 0, y)
  p.me.line:ClearAllPoints(); p.me.line:SetPoint("LEFT", p.me, "RIGHT", 8, 0); p.me.line:SetPoint("RIGHT", p, "LEFT", half, 0)
  p.rank:ClearAllPoints(); p.rank:SetPoint("TOPLEFT", half + 20, y)
  local me = API.MainOf(API.PlayerKey()) or API.PlayerKey()
  local mine = me and by[me] or { fish = 0, n = 0, wins = 0 }
  local rank, max = F.FishingSkill()
  local lines = {
    rank and L.FISH_P_SKILL:format(rank, max or 300) or L.FISH_P_SKILL_NONE,
    L.FISH_P_BAG:format(API.ItemCount(SPECKLED) or 0),
    L.FISH_P_SEASON:format(mine.fish, mine.n),
    L.FISH_P_WINS:format(mine.wins),
  }
  p.meText:ClearAllPoints(); p.meText:SetPoint("TOPLEFT", 4, y - 22); p.meText:SetWidth(half - 4)
  p.meText:SetText(table.concat(lines, "\n"))
  local rl = {}
  for i, r in ipairs(list) do
    if i > 8 then break end
    local medal = r.wins > 0 and ("  |T" .. guild.icon .. ":12:12|t" .. r.wins) or ""
    local nm = API.DisplayName(r.key)
    if r.key == me then nm = "|cffd4af37" .. nm .. "|r" end
    rl[#rl + 1] = i .. ". " .. nm .. "  |cff9a8f80" .. L.FISH_P_ROW:format(r.fish, r.n) .. "|r" .. medal
  end
  p.rankText:ClearAllPoints(); p.rankText:SetPoint("TOPLEFT", half + 24, y - 22); p.rankText:SetPoint("RIGHT", p, "RIGHT", 0, 0)
  p.rankText:SetText(#rl > 0 and table.concat(rl, "\n") or ("|cff9a8f80" .. L.FISH_P_RANK_NONE .. "|r"))
  local h = math.max(p.meText:GetStringHeight() or 60, p.rankText:GetStringHeight() or 60)
  y = y - 22 - h - 24

  -- last tournaments: top 3 each
  p.last:ClearAllPoints(); p.last:SetPoint("TOPLEFT", 0, y)
  local ll = {}
  for i, e in ipairs(evs) do
    if i > 3 then break end
    local top = {}
    for _, s in ipairs(API.Standings(e)) do
      if s.place > 3 then break end
      top[#top + 1] = s.place .. ". " .. API.DisplayName(s.key) .. " (" .. s.value .. ")"
    end
    ll[#ll + 1] = "|cffd4af37" .. API.FormatTime(e.start, "date") .. "|r  " .. (#top > 0 and table.concat(top, "   ") or ("|cff9a8f80" .. L.FISH_P_NOBODY .. "|r"))
  end
  p.lastText:ClearAllPoints(); p.lastText:SetPoint("TOPLEFT", 4, y - 22); p.lastText:SetPoint("RIGHT", p, "RIGHT", 0, 0)
  p.lastText:SetText(#ll > 0 and table.concat(ll, "\n") or ("|cff9a8f80" .. L.FISH_P_LAST_NONE .. "|r"))
end

API.AddModule("fishing", {
  label = function() return L.FISH_MOD end,
  icon = "Interface\\Icons\\Trade_Fishing",
  category = "module",
  order = 12,
  badge = function()
    local n = 0
    for _, e in ipairs(F.Upcoming()) do if not API.SignupStatus(e) and not API.ContestRunning(e) then n = n + 1 end end
    return n > 0 and tostring(n) or nil
  end,
  tabs = { { id = "fishing", label = function() return L.TAB_HOME end, build = buildPage, refresh = refreshPage } },
})

-- /gem fishyells: what Riggle said (for the end call's wording)
-- /gem debug fish (1.0; was /gemfish)
local function fishYells()
  local s = store()
  print("|cffd4af37GEM Fishing|r: " .. #(s.yells or {}) .. " NPC lines")
  for _, y in ipairs(s.yells or {}) do print(API.FormatTime(y.at, "datetime") .. "  " .. tostring(y.npc) .. " (" .. tostring(y.chat) .. "): " .. tostring(y.text)) end
end
if API.AddDebugCommand then API.AddDebugCommand("fish", fishYells) end

API.AddHelp("fishing", function() return L.FISH_HELP_T, L.FISH_HELP_X end)

-- Demo for screenshots (/gem debug demo): a running guild tournament with scores
API.On("DEMO_START", function(info)
  local m, now, ev = info.members, info.now, info.store.events
  local scores, sig = {}, {}
  local catch = { 31, 27, 24, 19, 17, 15, 12, 9, 6, 4 }
  for i, n in ipairs(catch) do
    if m[i + 1] then
      scores[m[i + 1]] = { v = n, at = now - (12 - i) * 60 }
      sig[m[i + 1]] = { on = true, st = "in", t = now - 86400 }
    end
  end
  ev.demoFish = { id = "demoFish", type = "fish_guild", name = L.FISH_T_GUILD, desc = "", leader = m[2], kind = "short",
    start = now - 50 * 60, finish = now + 70 * 60, group = "none", status = "running", signups = sig, scores = scores,
    set = { scoring = "speckled", gp1 = 50, gp2 = 30, gp3 = 15, winBonus = 25 }, upd = now, created = now - 2 * 86400, by = m[2] }
end)
