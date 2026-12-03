local ADDON, M = ...
-- GuildEventManager Management (0.1): built only on the public API.
--
--  * Member file (guild leadership only): joined, probation until, recruited
--    by, notes. Shared over the officer channel, newest version wins.
--  * Voluntary details of every member (role, raid days, times, Discord name):
--    the member decides, visible to the guild.
--  * Activity of the last four weeks per person: events, raids, GP, last online.
--  * Promotion suggestions by rules of the guild master (days in the guild,
--    events in four weeks, probation over). Ranks are changed in Blizzard's
--    guild window – addons cannot do it on Forever.
local API = GuildEventManagerAPI
if not API then return end
M.API, M.L, M.MOD = API, API.L, "management"
local L, MOD = API.L, "management"
local DAY = 86400
M.DAY = DAY

---------------------------------------------------------------------------
-- Storage (per account, kept per guild)
---------------------------------------------------------------------------
function M.Data()
  if M.demo and API.IsDemo() then return M.demo end
  local s = API.Storage(MOD)
  local g = API.GuildName() or "?"
  s.guilds = s.guilds or {}
  s.guilds[g] = s.guilds[g] or { files = {}, self = {} }
  return s.guilds[g]
end

local function person(key) return key and (API.MainOf(key) or key) or nil end
M.Person = person

function M.IsLead() return API.IsLeadership() or API.IsManager() end

---------------------------------------------------------------------------
-- Member files (leadership)
---------------------------------------------------------------------------
local FIELDS = { joined = "n", before = "b", trial = "n", by = "s", note = "s" }

local function clean(rec)
  if type(rec) ~= "table" then return nil end
  local out = { v = tonumber(rec.v) or 0, who = type(rec.who) == "string" and rec.who:sub(1, 60) or nil }
  for k, kind in pairs(FIELDS) do
    local x = rec[k]
    if kind == "n" then out[k] = tonumber(x)
    elseif kind == "b" then out[k] = x and true or nil
    elseif type(x) == "string" and x ~= "" then out[k] = x:sub(1, k == "note" and 300 or 60) end
  end
  return out
end
M.Clean = clean

function M.File(key)
  return M.Data().files[person(key)]
end

local function store(key, rec)
  local d = M.Data()
  local old = d.files[key]
  if old and (old.v or 0) >= (rec.v or 0) then return false end
  d.files[key] = rec
  return true
end

-- the leadership changes a file: fn(rec) edits a copy
function M.EditFile(key, fn)
  if not M.IsLead() then API.Print(L.MG_ONLY_LEAD); return false end
  key = person(key)
  local rec = {}
  for k, v in pairs(M.File(key) or {}) do rec[k] = v end
  fn(rec)
  rec.v = math.max(API.Now(), (rec.v or 0) + 1)
  rec.who = API.PlayerKey()
  rec = clean(rec)
  M.Data().files[key] = rec
  API.SendOfficer(MOD, "FILE", { k = key, r = rec })
  API.Refresh()
  return true
end

API.Listen(MOD, "FILE", function(data, from)
  if type(data) ~= "table" or type(data.k) ~= "string" or not from then return end
  if not (API.IsLeadership(from) or API.IsManager(from)) then return end
  local rec = clean(data.r)
  if rec and store(data.k, rec) then API.Refresh() end
end)

-- after login: ask the other leaders for newer files
API.Listen(MOD, "FQ", function(data, from)
  if not M.IsLead() or type(data) ~= "table" or not from or from == API.PlayerKey() then return end
  if not (API.IsLeadership(from) or API.IsManager(from)) then return end
  local since = tonumber(data.since) or 0
  local batch = {}
  for k, rec in pairs(M.Data().files) do
    if (rec.v or 0) > since then batch[#batch + 1] = { k = k, r = rec } end
  end
  if #batch == 0 then return end
  -- every leader waits a little: the first answer is enough for the others
  API.Schedule("gemMgAns", 2 + math.random() * 6, function()
    for i = 1, #batch, 8 do
      local part = {}
      for j = i, math.min(i + 7, #batch) do part[#part + 1] = batch[j] end
      API.SendOfficer(MOD, "FILES", { l = part })
    end
  end)
end)

API.Listen(MOD, "FILES", function(data, from)
  if type(data) ~= "table" or type(data.l) ~= "table" or not from then return end
  if not (API.IsLeadership(from) or API.IsManager(from)) then return end
  local changed = false
  for _, x in ipairs(data.l) do
    local rec = type(x) == "table" and type(x.k) == "string" and clean(x.r)
    if rec and store(x.k, rec) then changed = true end
  end
  if changed then API.Refresh() end
end)

local function maxV()
  local m = 0
  for _, rec in pairs(M.Data().files) do m = math.max(m, rec.v or 0) end
  return m
end

---------------------------------------------------------------------------
-- Joined: the leadership's client notes new members (members already in the
-- guild before the first look count as "before GEM")
---------------------------------------------------------------------------
function M.ScanRoster()
  if not M.IsLead() or not API.IsActivated() then return end
  local d = M.Data()
  local members = API.Members() or {}
  if #members == 0 then return end
  local now = API.Now()
  if not d.init then
    for _, k in ipairs(members) do
      local p = person(k)
      if not d.files[p] then d.files[p] = { v = 1, before = true } end
    end
    d.init = now
    return
  end
  for _, k in ipairs(members) do
    local p = person(k)
    if not d.files[p] then
      M.EditFile(p, function(r) r.joined = now; r.trial = now + 14 * DAY end)
    end
  end
end

---------------------------------------------------------------------------
-- Voluntary details (every member about himself, visible to the guild)
---------------------------------------------------------------------------
local SELF = { role = 30, days = 60, times = 60, discord = 40 }

function M.Self(key) return M.Data().self[person(key)] end

function M.SetSelf(fn)
  local me = person(API.PlayerKey())
  local rec = {}
  for k, v in pairs(M.Self(me) or {}) do rec[k] = v end
  fn(rec)
  local out = { v = math.max(API.Now(), (rec.v or 0) + 1) }
  for k, n in pairs(SELF) do if type(rec[k]) == "string" and rec[k] ~= "" then out[k] = rec[k]:sub(1, n) end end
  M.Data().self[me] = out
  API.Send(MOD, "SELF", { r = out })
  API.Refresh()
end

API.Listen(MOD, "SELF", function(data, from)
  if type(data) ~= "table" or type(data.r) ~= "table" or not from then return end
  local p = person(from)
  local old = M.Data().self[p]
  local v = tonumber(data.r.v) or 0
  if old and (old.v or 0) >= v then return end
  local out = { v = v }
  for k, n in pairs(SELF) do if type(data.r[k]) == "string" and data.r[k] ~= "" then out[k] = data.r[k]:sub(1, n) end end
  M.Data().self[p] = out
  API.Refresh()
end)

---------------------------------------------------------------------------
-- Activity of the last four weeks (per person)
---------------------------------------------------------------------------
local function charsOf(p)
  local set = { [p] = true }
  local x = API.Person(p)
  for _, c in ipairs(x and x.chars or {}) do set[c] = true end
  return set
end

-- { key, name, rank, rankIndex, events, raids, gp, off, online, file, self } per person
function M.Activity()
  local since = API.Now() - 28 * DAY
  local byP, list = {}, {}
  for _, k in ipairs(API.Members() or {}) do
    local p = person(k)
    if not byP[p] then
      local info = API.MemberInfo(p) or API.MemberInfo(k) or {}
      local r = { key = p, name = API.DisplayName(p), rank = info.rank, rankIndex = info.rankIndex, events = 0, raids = 0, gp = 0, off = nil, online = false }
      byP[p] = r
      list[#list + 1] = r
    end
    local r, info = byP[p], API.MemberInfo(k)
    if info then
      if info.online then r.online = true end
      local off = tonumber(info.offDays) or (info.online and 0) or nil
      if off and (not r.off or off < r.off) then r.off = off end
      if k == p and info.rankIndex then r.rank, r.rankIndex = info.rank, info.rankIndex end
    end
  end
  for _, e in ipairs(API.GetEvents(function(e) return e.status == "done" and (tonumber(e.ended) or e.finish or e.start or 0) >= since end)) do
    local seen = {}
    for k, on in pairs(e.attended or {}) do
      local p = on and person(k)
      if p and byP[p] and not seen[p] then
        seen[p] = true
        byP[p].events = byP[p].events + 1
        if type(e.type) == "string" and e.type:find("^raid") then byP[p].raids = byP[p].raids + 1 end
      end
    end
  end
  for _, x in ipairs(API.GetEntries(function(x) return (x.ts or 0) >= since end) or {}) do
    local p = person(x.who)
    if p and byP[p] then byP[p].gp = byP[p].gp + (tonumber(x.amt) or 0) end
  end
  for _, r in ipairs(list) do r.file, r.self = M.File(r.key), M.Self(r.key) end
  return list
end

---------------------------------------------------------------------------
-- Promotion suggestions (rules of the guild master, kept in the guild profile)
---------------------------------------------------------------------------
-- rule = { from = rankIndex, to = rankIndex, days = n, events = n, trial = true }
function M.Rules()
  local r = API.GetRules(MOD)
  r.promote = type(r.promote) == "table" and r.promote or {}
  return r.promote
end

function M.SetRule(i, rule)
  if not API.IsGuildMaster() then API.Print(L.MG_ONLY_GM); return end
  API.SetRules(MOD, function(r)
    r.promote = type(r.promote) == "table" and r.promote or {}
    r.promote[i] = rule
    -- no holes
    local out = {}
    for j = 1, 5 do if type(r.promote[j]) == "table" then out[#out + 1] = r.promote[j] end end
    r.promote = out
  end)
end

-- persons that fit a rule: { { r = activity row, rule, why } }
function M.Suggestions()
  local now, out = API.Now(), {}
  if #M.Rules() == 0 then return out end       -- 1.1.2: nothing to suggest without rules
  for _, row in ipairs(M.Activity()) do
    for _, rule in ipairs(M.Rules()) do
      if row.rankIndex ~= nil and row.rankIndex == tonumber(rule.from) and tonumber(rule.to) then
        local f = row.file or {}
        local days = f.joined and math.floor((now - f.joined) / DAY) or (f.before and 9999 or 0)
        local okDays = days >= (tonumber(rule.days) or 0)
        local okEv = row.events >= (tonumber(rule.events) or 0)
        local okTrial = not rule.trial or not f.trial or f.trial <= now
        if okDays and okEv and okTrial then
          out[#out + 1] = { row = row, rule = rule, days = days }
          break
        end
      end
    end
  end
  table.sort(out, function(a, b) return a.row.name < b.row.name end)
  return out
end

---------------------------------------------------------------------------
API.RegisterModule({
  id = MOD, nameKey = "MG_MOD", version = 1, addon = "GuildEventManager_Management",
  requires = { api = 7 },
  rules = { promote = {} },
  about = { descKey = "MG_ABOUT", points = { "MG_ABOUT_1", "MG_ABOUT_2", "MG_ABOUT_3" }, get = "CurseForge: GuildEventManager Management" },
})

-- after login: roster look and files of the other leaders
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("GUILD_ROSTER_UPDATE")
local function onEvent(_, ev)
  if ev == "PLAYER_LOGIN" then
    API.Schedule("gemMgLogin", 20, function()
      if M.IsLead() and API.CanSend() then API.SendOfficer(MOD, "FQ", { since = maxV() }) end
      local me = M.Self(API.PlayerKey())
      if me and API.CanSend() then API.Send(MOD, "SELF", { r = me }) end
    end)
  end
  API.Schedule("gemMgScan", 10, function() API.SafeCall("mgScan", M.ScanRoster) end)
end
f:SetScript("OnEvent", onEvent)
-- 1.1: loaded later by the core (switched on by the guild master): log in now
if IsLoggedIn and IsLoggedIn() then onEvent(f, "PLAYER_LOGIN") end

---------------------------------------------------------------------------
-- Demo for screenshots (/gem debug demo): sample files and details, memory only
---------------------------------------------------------------------------
API.On("DEMO_START", function(info)
  local now, m = info.now, info.members
  local DAY = 86400
  local de = (info.lang == "deDE")
  local d = { files = {}, self = {} }
  local notes = de and { "Sehr zuverlässig, führt gern Gruppen.", "Neu dabei, bisher jede Woche im Raid.", "Hat Hammerfall verteidigt, als alle offline waren." }
    or { "Very reliable, likes to lead groups.", "New, in every raid so far.", "Held Hammerfall when everyone else was offline." }
  for i, k in ipairs(m) do
    local rec = { v = now - i, joined = now - (120 - i * 6) * DAY }
    if i <= 3 then rec.before = true; rec.joined = nil end
    if i >= #m - 2 then rec.joined = now - (5 + i % 4) * DAY; rec.trial = rec.joined + 14 * DAY; rec.by = m[2] end
    if notes[i - 1] then rec.note = notes[i - 1] end
    d.files[k] = rec
  end
  local roles = de and { "Tank", "Heiler", "Schaden (Fernkampf)", "Schaden (Nahkampf)" } or { "Tank", "Healer", "Ranged damage", "Melee damage" }
  local days = de and { "Mi, Fr, So", "Di, Do", "Wochenende", "Mo–Fr" } or { "Wed, Fri, Sun", "Tue, Thu", "Weekend", "Mon–Fri" }
  for i = 1, math.min(#m, 10) do
    d.self[m[i]] = { v = now - i, role = roles[(i - 1) % #roles + 1], days = days[(i - 1) % #days + 1], times = (i % 2 == 0) and "19–23" or "20–24",
      discord = "demo" .. i }
  end
  M.demo = d
end)
API.On("DEMO_STOP", function() M.demo = nil end)
