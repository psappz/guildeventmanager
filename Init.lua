local ADDON, ns = ...
local U, G, C, P, E = ns.U, ns.Guild, ns.Comm, ns.Profile, ns.Events

ns.VERSION = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version"))
  or (GetAddOnMetadata and GetAddOnMetadata(ADDON, "Version")) or "0.1.0"

-- WoW Forever has no realms any more (mega realms per region and ruleset): the
-- realm the client reports is "CAMWOWEU5Realm4PvP", "CAMWOW EU5 Realm 4 PvP",
-- "" or nothing. Up to 0.9.0 the stores were keyed by it ("Guild@Realm",
-- "Name-Realm"), and every spelling got its own store, so points, bounties and
-- settings seemed to vanish. From 0.9.0 keys carry no realm: fold all old
-- spellings into one, the fullest first.
local function isArray(t) return t[1] ~= nil end
local function deepMerge(dst, src)
  for k, v in pairs(src) do
    local d = dst[k]
    if d == nil then dst[k] = v
    elseif type(d) == "table" and type(v) == "table" and not isArray(d) and not isArray(v) then deepMerge(d, v) end
  end
end
local function size(t, depth)
  if type(t) ~= "table" then return 0 end
  local n = 0
  for _, v in pairs(t) do
    n = n + 1
    if depth > 0 then n = n + size(v, depth - 1) end
  end
  return n
end
-- current keys end in "@<scope>" (EU, EU-HC, US, …); everything else for the
-- same name is an old spelling: "Name", "Name@Realm", "Name-Realm"
local SCOPES = { US = true, KR = true, EU = true, TW = true, CN = true }
local function isScope(sx) return sx and SCOPES[(sx:gsub("%-HC$", ""))] == true end
local function baseOf(key, dash)
  key = tostring(key)
  local b, sx = key:match("^(.*)@(.*)$")
  if b then return b, sx end
  b = dash and key:match("^(.*)%-[^%-]*$")
  if b then return b, nil end
  return key, nil
end
local function fold(tbl, scope, dash)
  if type(tbl) ~= "table" then return 0 end
  local groups = {}
  for key in pairs(tbl) do
    local base, sx = baseOf(key, dash)
    if base ~= "" and not isScope(sx) then
      groups[base] = groups[base] or {}
      table.insert(groups[base], key)
    end
  end
  local n = 0
  for base, keys in pairs(groups) do
    local target = base .. "@" .. scope
    table.sort(keys, function(x, y) return size(tbl[x], 2) > size(tbl[y], 2) end)
    for _, key in ipairs(keys) do
      if key ~= target then
        local from, to = tbl[key], tbl[target]
        if to == nil then tbl[target] = from
        elseif type(to) == "table" and type(from) == "table" then deepMerge(to, from) end
        tbl[key] = nil
        n = n + 1
      end
    end
  end
  return n
end
function ns.FoldRealms(db)
  if type(db) ~= "table" then return 0 end
  local scope = U.Scope()
  if not scope then return 0 end
  local n = fold(db.guilds, scope) + fold(db.markers, scope) + fold(db.chars, scope, true)
  for _, c in pairs(db.chars or {}) do
    if type(c) == "table" then n = n + fold(c.seenAch, scope) end
  end
  db.realm, db.realmName = nil, nil
  return n
end

local function initDB()
  -- 1.0: a first installation (no saved variables yet) – officers get a short introduction
  if GuildEventManagerDB == nil then ns.freshInstall = true end
  GuildEventManagerDB = GuildEventManagerDB or {}
  local db = GuildEventManagerDB
  db.guilds = db.guilds or {}
  db.minimap = db.minimap or {}
  db.chars = db.chars or {}
  ns.FoldRealms(db)
  db.chars[U.CharKey()] = db.chars[U.CharKey()] or {}
  -- 1.1: the model and sound probes are gone; their old logs too
  db.modelProbe, db.soundProbe = nil, nil
  ns.db = db
  ns.char = db.chars[U.CharKey()]
  if ns.freshInstall then db.introPending = time() end
end

-- Activation follows the marker in the guild info. Until it is there the
-- addon sends nothing and ignores nothing-but-reads.
function ns.CheckActivation()
  -- the preview ends as soon as the guild is switched on (before anything is sent)
  if ns.Demo then ns.Demo.SyncPreview(ns.UI and ns.UI.Frame() and ns.UI.Frame():IsShown()) end
  local active = G.IsActivated()
  if active and not ns.wasActive then
    ns.wasActive = true
    ns.Fire("ACTIVATED")
    if not ns.helloSent then
      ns.helloSent = true
      ns.Schedule("gemHello", 4 + math.random() * 6, function()
        P.Hello()
        E.LoginNotice()
        ns.Achievements.Check()
      end)
    end
  elseif not active and ns.wasActive then
    ns.wasActive = false
  end
  if ns.UI then ns.UI.Refresh() end
end

local function showErrors()
  local errs = ns.db.errors or {}
  if #errs == 0 then U.Print(ns.L.ERRORS_NONE); return end
  U.Print(ns.L.ERRORS_TITLE .. " (" .. #errs .. ")")
  for i = math.min(#errs, 5), 1, -1 do
    local e = errs[i]
    print(("  %s  [%s]  %s"):format(e.t or "?", e.where or "?", e.msg or "?"))
  end
  ns.db.unseenErrors = false
end

local function showDebug()
  ns.debug = not ns.debug
  U.Print(ns.debug and ns.L.DEBUG_ON or ns.L.DEBUG_OFF)
  U.Print(("guild=%s marker=%s activated=%s manager=%s leader=%s rank=%s roster=%d"):format(
    tostring(G.Name()), tostring(G.Marker()), tostring(G.IsActivated()), tostring(G.IsManager()),
    tostring(G.IsLeader()), tostring(G.RankOf(G.MyKey())), (function() local n = 0 for _ in pairs(G.roster) do n = n + 1 end return n end)()))
  local raw = {}
  for i = 1, math.min(3, GetNumGuildMembers and GetNumGuildMembers() or 0) do raw[#raw + 1] = tostring((GetGuildRosterInfo(i))) end
  local ver, build = GetBuildInfo and GetBuildInfo()
  U.Print(("client=%s (%s)"):format(tostring(ver), tostring(build)))
  U.Print(("me=%s / %s  key=%s  realm=%s  roster: %s"):format(tostring(UnitName("player")), tostring((select(2, UnitName("player")))),
    tostring(G.MyKey()), tostring(GetRealmName and GetRealmName()), table.concat(raw, ", ")))
  local log = ns.db.commLog or {}
  for i = math.min(#log, 10), 1, -1 do
    local l = log[i]
    if l then print("  " .. tostring(l.t or "") .. " " .. tostring(l.dir or "") .. " " .. tostring(l.kind or "") .. " " .. tostring(l.who or "") .. " " .. tostring(l.size or "")) end
  end
end

ns.SlashExt = ns.SlashExt or {}   -- modules add commands: ns.SlashExt.drum = function(rest) end
ns.DebugExt = ns.DebugExt or {}   -- test and diagnosis: /gem debug <name> (1.0)

-- 1.0: players see only the commands that make sense for them; every test and
-- diagnosis command lives under /gem debug (modules still register some of
-- them as ns.SlashExt.<old name>; they are moved here on first use).
local MOVED = { probe = "probe", export = "export", demo = "demo", tabard = "tabard", testteams = "teams", alliance = "alliance",
  allianz = "alliance", horde = "horde", look = "look", wanted = "wanted", recap = "recap", pvpcheck = "pvp", revenge = "revenge",
  holiday = "holiday" }
local function moveDebug()
  for old, new in pairs(MOVED) do
    local fn = ns.SlashExt[old]
    if fn and not ns.DebugExt[new] then ns.DebugExt[new] = fn end
    ns.SlashExt[old] = nil
  end
end
ns.MoveDebugCommands = moveDebug

ns.DebugExt.status = function()
  for _, l in ipairs(ns.Minimap.StatusLines()) do U.Print(l[1]) end
  U.Print(ns.Family.Line(ns.L.FAMILY))
end
ns.DebugExt.sync = function() ns.helloSent = false; ns.wasActive = false; ns.CheckActivation() end
ns.DebugExt.plaque = function(rest)
  local f = (rest or ""):lower()
  if f:find("^gu") or f:find("^gi") then ns.SafeCall("plaque", ns.Plaque.TestGuild)   -- /gem debug plaque guild
  else ns.SafeCall("plaque", ns.Plaque.Test, f:find("^al") and "alliance" or f:find("^ho") and "horde" or nil) end
end
ns.DebugExt.log = function() showDebug() end

local function debugCmd(rest)
  local sub, args = (rest or ""):match("^%s*(%S*)%s*(.-)%s*$")
  sub = (sub or ""):lower()
  if sub == "" then
    showDebug()
    local list = {}
    for k in pairs(ns.DebugExt) do list[#list + 1] = k end
    table.sort(list)
    U.Print(ns.L.DEBUG_LIST .. " " .. table.concat(list, ", "))
  elseif ns.DebugExt[sub] then ns.SafeCall("debug:" .. sub, ns.DebugExt[sub], args)
  else U.Print(ns.L.DEBUG_UNKNOWN:format(sub)) end
end

local function errorsCmd(rest)
  local a = (rest or ""):lower():match("^%s*(%S*)")
  if a == "clear" then ns.db.errors = {}; ns.db.unseenErrors = false; U.Print(ns.L.ERRORS_CLEARED)
  elseif a == "export" and ns.DebugExt.export then ns.SafeCall("export", ns.DebugExt.export, rest:match("full") and "full" or "")
  else showErrors(); U.Print(ns.L.ERRORS_HINT) end
end

SLASH_GUILDEVENTMANAGER1, SLASH_GUILDEVENTMANAGER2 = "/guildeventmanager", "/gem"
SlashCmdList.GUILDEVENTMANAGER = function(msg)
  local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = (cmd or ""):lower()
  if not ns.debugMoved then ns.debugMoved = true; moveDebug() end
  if cmd == "" then ns.SafeCall("open", ns.UI.Toggle)
  elseif cmd == "events" or cmd == "banner" or cmd == "settings" or cmd == "home" or cmd == "ledger" then ns.SafeCall("open", ns.UI.Show, cmd)
  elseif cmd == "ach" or cmd == "achievements" or cmd == "erfolge" then ns.SafeCall("open", ns.UI.Show, "ach")
  elseif cmd == "minimap" then ns.Minimap.ToggleShown()
  elseif cmd == "errors" then errorsCmd(rest)
  elseif cmd == "debug" then debugCmd(rest)
  elseif ns.SlashExt[cmd] then ns.SafeCall("slash:" .. cmd, ns.SlashExt[cmd], rest)
  else U.Print(ns.L.HELP .. " · /gem events · /gem ach · /gem banner · /gem ledger · /gem minimap · /gem errors" .. (ns.HelpExt or "")) end
end

local handlers = {}

function handlers.ADDON_LOADED(name)
  if name ~= ADDON then return end
  initDB()
  ns.ApplyLocale(ns.db.language)
end

function handlers.PLAYER_LOGIN(frame)
  C.Init()
  for _, ev in ipairs({ "CHAT_MSG_ADDON", "GUILD_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT" }) do
    frame:RegisterEvent(ev)
  end
  G.RequestRoster()
  ns.Schedule("gemEventTick", 30, E.Tick)
  -- 1.4: last week of the season and the banner goal not reached: once a day
  ns.Schedule("gemBannerWarn", 120, function() ns.SafeCall("bannerwarn", ns.Points.BannerWarn) end)
  if ns.db.unseenErrors then U.Print(ns.L.ERRORS_PENDING) end
end

function handlers.PLAYER_ENTERING_WORLD()
  -- created late on purpose (as in the other Manager addons): minimap skins
  -- rescan shortly after login and would hide a button that already exists
  if not ns.minimapPlanned then
    ns.minimapPlanned = true
    ns.Schedule("gemMinimap", 3, function() ns.Minimap.Create() end)
  end
  ns.Schedule("gemRoster", 2, G.RequestRoster)
end

-- every minute: notices a code that was pasted into the guild info while
-- playing (cheap: the guild info is read again only while there is no code)
local function pollActivation()
  ns.CheckActivation()
  ns.Schedule("gemActPoll", 60, pollActivation)
end

function handlers.GUILD_ROSTER_UPDATE()
  ns.Schedule("gemRosterRead", 0.5, function()
    local t0 = ns.Perf.Start()
    G.ReadRoster()
    ns.Perf.Stop("roster read", t0)
    ns.CheckActivation()
    ns.Fire("ROSTER_READ")
    if not ns.actPoll then ns.actPoll = true; ns.Schedule("gemActPoll", 60, pollActivation) end
  end)
end

function handlers.PLAYER_GUILD_UPDATE()
  ns.helloSent = false
  G.markerRead = nil
  G.RequestRoster()
end

function handlers.CHAT_MSG_ADDON(prefix, text, dist, sender)
  C.OnMessage(prefix, text, dist, sender)
end

function handlers.PLAYER_LOGOUT() ns.leaving = true end

-- Blocked / forbidden calls: keep addon and function in the error log
local function blocked(kind, addon, fn)
  if addon == ADDON or tostring(addon):find("^GuildEventManager") then
    ns.LogError(kind, tostring(addon) .. " -> " .. tostring(fn))
  end
end
function handlers.ADDON_ACTION_BLOCKED(addon, fn) blocked("ADDON_ACTION_BLOCKED", addon, fn) end
function handlers.ADDON_ACTION_FORBIDDEN(addon, fn) blocked("ADDON_ACTION_FORBIDDEN", addon, fn) end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("ADDON_ACTION_BLOCKED")
f:RegisterEvent("ADDON_ACTION_FORBIDDEN")
f:SetScript("OnEvent", function(self, event, ...)
  local h = handlers[event]
  if not h then return end
  ns.Perf.Event(event)
  if event == "PLAYER_LOGIN" then ns.SafeCall(event, h, self) else ns.SafeCall(event, h, ...) end
end)
