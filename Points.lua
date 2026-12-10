local ADDON, ns = ...
-- Point ledger. Every point is one entry, written by a guild event manager and
-- sent to the guild. Totals are summed from the ledger on every client, so all
-- members see the same numbers. Pots: event, ach (core), honor (PvP module), ...
local U, G, C = ns.U, ns.Guild, ns.Comm
local Pts = {}
ns.Points = Pts

local DAY = 86400

local function ledger()
  local s = ns.Store()
  return s and s.ledger or {}
end

---------------------------------------------------------------------------
-- Periods
---------------------------------------------------------------------------
-- Start of the running season (from the profile: month, quarter, or up to a
-- date the guild leadership sets – the next patch or raid tier; after that
-- date the seasons are months again). "2weeks" (before 1.4) counts as month.
local function monthStart(t) return time({ year = t.year, month = t.month, day = 1, hour = 0 }) end
local function dateSpan(p)
  local from, to = tonumber(p.seasonFrom), tonumber(p.seasonUntil)
  if p.season == "date" and from and to and to > from then return from, to end
end
function Pts.SeasonStart(now)
  now = now or U.Now()
  local p = ns.Profile.Get()
  local t = date("*t", now)
  if p.season == "quarter" then
    return time({ year = t.year, month = math.floor((t.month - 1) / 3) * 3 + 1, day = 1, hour = 0 })
  end
  local ms = monthStart(t)
  local from, to = dateSpan(p)
  if from then
    if now >= from and now < to then return from end
    if now >= to and ms < to then return to end   -- the rest of that month after the date
  end
  return ms
end

function Pts.SeasonEnd(now)
  now = now or U.Now()
  local p = ns.Profile.Get()
  local st = Pts.SeasonStart(now)
  local from, to = dateSpan(p)
  if from and st == from then return to end
  local t = date("*t", st)
  local months = (p.season == "quarter") and 3 or 1
  return time({ year = t.year, month = t.month + months, day = 1, hour = 0 })
end

-- length of the season starting at st in months (banner thresholds are per month)
function Pts.SeasonUnits(st)
  local p = ns.Profile.Get()
  if p.season == "quarter" then return 3 end
  local from = dateSpan(p)
  if from and st == from then return math.max(0.25, (Pts.SeasonEnd(st) - st) / (30.44 * DAY)) end
  return 1
end

function Pts.PeriodStart(period)
  local now = U.Now()
  if period == "week" then return now - 7 * DAY end
  if period == "month" then return now - 30 * DAY end
  if period == "season" then return Pts.SeasonStart(now) end
  if period == "banner" then return Pts.SeasonStart(now) end
  return 0
end

---------------------------------------------------------------------------
-- Writing (managers only)
---------------------------------------------------------------------------
-- why: "participate" | "lead" | "goal" | "manual" | module specific
-- Most GP per entry a manager may book alone; above it the guild master
-- confirms (request over the officer channel). 0 = no limit.
function Pts.Cap()
  local p = ns.Profile and ns.Profile.Get()
  local c = p and tonumber(p.managerCap)
  if c == nil then c = 100 end
  return math.max(0, math.floor(c))
end
function Pts.OverCap(amt, key)
  local cap = Pts.Cap()
  if cap == 0 then return false end
  local isGM
  if key == nil or key == G.MyKey() then isGM = G.IsLeader() or G.RankOf(G.MyKey()) == 0
  else isGM = G.RankOf(key) == 0 end
  return not isGM and math.abs(tonumber(amt) or 0) > cap
end

function Pts.Add(who, pot, amt, why, ev, note, extra)
  if not G.IsManager() then U.Print(ns.L.NO_RIGHTS); return nil end
  amt = tonumber(amt)
  if not who or not amt or amt == 0 then return nil end
  if Pts.OverCap(amt) then
    return nil, Pts.Request(who, pot, amt, why, ev, note, extra)
  end
  local e = { id = U.NewId(), who = who, pot = pot or "event", amt = amt, why = why or "manual",
    ev = ev, note = note, ts = U.Now(), by = G.MyKey() }
  for k, v in pairs(extra or {}) do if e[k] == nil then e[k] = v end end
  ledger()[e.id] = e
  Pts.ver = (Pts.ver or 0) + 1
  ns.Fire("POINTS_ADDED", e)
  Pts.queue = Pts.queue or {}
  Pts.queue[#Pts.queue + 1] = e
  -- send in batches (an event end writes many entries at once)
  ns.Schedule("gemLedgerFlush", 0.5, Pts.Flush)
  ns.Achievements.Check()
  if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
  return e
end

-- Own deeds (PvP module and others): every member reports only what he did
-- himself, in pots other than the core ones. Managers can revert them.
Pts.CORE_POTS = { event = true, ach = true }
Pts.SELF_MAX = 100
-- why-codes for which a member may also book a minus for himself (he can only
-- harm himself): a bounty is paid in advance from the own honor (API 4)
Pts.SELF_NEG = { bounty = true }
-- why-codes of marker entries without points (0.9, Deeds.lua): they only carry
-- a fact for achievements (a character at 60, gold paid into the guild bank)
Pts.MARKERS = { alt60 = true, dblagent = true, gbank = true, death = true, ding60 = true }

local function selfAmtOk(amt, why)
  amt = tonumber(amt) or 0
  if amt == 0 then return Pts.MARKERS[why] == true end
  if amt > 0 then return amt <= Pts.SELF_MAX end
  return amt < 0 and Pts.SELF_NEG[why] and amt >= -Pts.SELF_MAX or false
end

function Pts.AddSelf(pot, amt, why, extra)
  amt = tonumber(amt)
  if not amt or Pts.CORE_POTS[pot] then return nil end
  if amt == 0 and not Pts.MARKERS[why] then return nil end
  if amt > 0 then amt = math.min(amt, Pts.SELF_MAX) end
  if not selfAmtOk(amt, why) then return nil end
  if not ns.Comm.CanSend() then return nil end
  if pot == "honor" and amt > 0 and why ~= "bounty" and ns.Part and ns.Part.Off("pvp") then return nil end
  local me = G.MyKey()
  local e = { id = U.NewId(), who = me, pot = pot, amt = amt, why = why, ts = U.Now(), by = me }
  for k, v in pairs(extra or {}) do if e[k] == nil then e[k] = v end end
  ledger()[e.id] = e
  ns.Fire("POINTS_ADDED", e)
  Pts.queue = Pts.queue or {}
  Pts.queue[#Pts.queue + 1] = e
  ns.Schedule("gemLedgerFlush", 0.5, Pts.Flush)
  ns.Achievements.Check()
  if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
  return e
end

-- Seen in the guild roster (27.11.): a member with GEM reports that another
-- member (who may not have GEM) went from below 60 to 60. Only a marker
-- without points; every receiver checks the roster itself.
function Pts.AddObserved(who, why, extra)
  if why ~= "ding60" or not who or who == G.MyKey() then return nil end
  if not ns.Comm.CanSend() then return nil end
  local e = { id = U.NewId(), who = who, pot = "deed", amt = 0, why = why, ts = U.Now(), by = G.MyKey(), seen = 1 }
  for k, v in pairs(extra or {}) do if e[k] == nil then e[k] = v end end
  ledger()[e.id] = e
  ns.Fire("POINTS_ADDED", e)
  Pts.queue = Pts.queue or {}
  Pts.queue[#Pts.queue + 1] = e
  ns.Schedule("gemLedgerFlush", 0.5, Pts.Flush)
  ns.Achievements.Check()
  if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
  return e
end

local function observedOk(e, from)
  if e.why ~= "ding60" or e.pot ~= "deed" or tonumber(e.amt) ~= 0 or e.by ~= from or e.who == from then return false end
  local r = G.roster[e.who]
  return r ~= nil and (tonumber(r.level) or 0) >= 60 and r.class == e.flag
end

local function selfEntryOk(e, from)
  return e.who == from and e.by == from and not Pts.CORE_POTS[e.pot]
    and selfAmtOk(e.amt, e.why) and e.why ~= "revert"
end

function Pts.Flush()
  local q = Pts.queue or {}
  Pts.queue = {}
  local batch = {}
  for _, e in ipairs(q) do
    batch[#batch + 1] = e
    if #batch >= 8 then C.Send("LEDG", { l = batch }); batch = {} end
  end
  if #batch > 0 then C.Send("LEDG", { l = batch }) end
end

-- A correction is a new entry with the opposite amount (the ledger never forgets)
function Pts.Revert(id)
  local e = ledger()[id]
  if not e or e.reverted then return end
  local r = Pts.Add(e.who, e.pot, -e.amt, "revert", e.ev, id)
  if r then e.reverted = r.id; Pts.ver = (Pts.ver or 0) + 1 end   -- caches see the strike
end

-- 1.4.x: complete deletion (an entry booked by mistake, e.g. battleground kills
-- counted as open world). The points are taken back as with a strike, and a
-- marker entry (0 GP, why = "purge") hides the entry, its strike and the marker
-- itself everywhere the story is told. Striking (Revert) keeps the line visible.
function Pts.Purge(id)
  if not G.IsManager() then U.Print(ns.L.NO_RIGHTS); return nil end
  local l = ledger()
  local e = l[id]
  if not e or e.purged or e.why == "purge" then return end
  if not e.reverted and (e.amt or 0) ~= 0 then Pts.Revert(id) end
  local m = { id = U.NewId(), who = e.who, pot = e.pot or "event", amt = 0, why = "purge", ev = e.ev, note = id, ts = U.Now(), by = G.MyKey() }
  l[m.id] = m
  e.purged = m.id
  Pts.ver = (Pts.ver or 0) + 1
  Pts.queue = Pts.queue or {}
  Pts.queue[#Pts.queue + 1] = m
  ns.Schedule("gemLedgerFlush", 0.5, Pts.Flush)
  if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
  return m
end

-- ids of entries deleted completely (cached until the ledger changes)
local purgedCache, purgedVer
function Pts.PurgedSet()
  local v = (Pts.ver or 0)
  if purgedCache and purgedVer == v then return purgedCache end
  local set = {}
  for _, e in pairs(ledger()) do if e.why == "purge" and e.note then set[e.note] = true end end
  purgedCache, purgedVer = set, v
  return set
end
-- not shown in the honour book, the overview, the honour roll and the account:
-- the purge marker, the deleted entry and the strike that belongs to it
function Pts.IsPurged(e)
  if not e then return false end
  if e.why == "purge" then return true end
  local set = Pts.PurgedSet()
  if set[e.id] then return true end
  return e.why == "revert" and e.note and set[e.note] or false
end

C.On("LEDG", function(data, from)
  if type(data.l) ~= "table" then return end
  local manager = G.IsManager(from)
  local l = ledger()
  local changed = false
  for _, e in ipairs(data.l) do
    -- above the cap only the guild master's own client is believed (also when
    -- relaying: an officer cannot pass on large entries, the guild master can)
    if type(e) == "table" and e.id and e.who and tonumber(e.amt) and not l[e.id]
      and (selfEntryOk(e, from) or observedOk(e, from) or (manager and not Pts.OverCap(e.amt, from))) then
      e.amt = tonumber(e.amt); e.ts = tonumber(e.ts) or U.Now()
      local to = ns.Persons.Merged()[e.who]   -- 1.4: from a client that did not merge yet
      if to then e.who = to end
      l[e.id] = e
      ns.Fire("POINTS_ADDED", e)
      if e.why == "revert" and e.note and l[e.note] then l[e.note].reverted = e.id end
      if e.why == "purge" and e.note and l[e.note] then l[e.note].purged = e.id end
      changed = true
    end
  end
  if changed then
    Pts.ver = (Pts.ver or 0) + 1
    ns.Achievements.Check()
    if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
  end
end)

---------------------------------------------------------------------------
-- Reading
---------------------------------------------------------------------------
-- 1.4.1: the ledger sorted newest first is kept until it changes (Pts.ver, or
-- another guild's ledger); each call filters it into a new table of its own, so
-- callers (and API.GetEntries) may change the result as before
local sorted, sortedVer, sortedLed
function Pts.LedgerRef() return ledger() end
function Pts.Entries(filter)
  local led = ledger()
  if not sorted or sortedVer ~= Pts.ver or sortedLed ~= led then
    local all = {}
    for _, e in pairs(led) do all[#all + 1] = e end
    table.sort(all, function(a, b) return (a.ts or 0) > (b.ts or 0) end)
    sorted, sortedVer, sortedLed = all, Pts.ver, led
    ns.Perf.Count("ledger sort")
  end
  local out = {}
  for i = 1, #sorted do
    local e = sorted[i]
    if not filter or filter(e) then out[#out + 1] = e end
  end
  return out
end

-- 1.3.2: a member who reached 60 could be booked twice ("level 60 (Rogue)" by
-- himself and later by a member who saw it in the roster before the ledger
-- had come in). Only the earliest counts (achievements already did so); the
-- honour book shows only that one. true = a later copy.
-- 1.4.1: the earliest valid level-60 entry per member is indexed once per ledger
-- change (before: a full ledger scan for every level-60 entry checked)
local dingFirst, dingVer, dingLed
local function earlier(x, e)
  return (x.ts or 0) < (e.ts or 0) or ((x.ts or 0) == (e.ts or 0) and tostring(x.id) < tostring(e.id))
end
function Pts.IsLaterDing(e)
  if e.why ~= "ding60" or not e.who then return false end
  local led = ledger()
  if not dingFirst or dingVer ~= Pts.ver or dingLed ~= led then
    dingFirst = {}
    for _, x in pairs(led) do
      if x.why == "ding60" and x.who and not x.reverted then
        local f = dingFirst[x.who]
        if not f or earlier(x, f) then dingFirst[x.who] = x end
      end
    end
    dingVer, dingLed = Pts.ver, led
  end
  local f = dingFirst[e.who]
  -- a later copy: an earlier valid entry of the same member exists (a struck one does not count)
  return f ~= nil and f ~= e and earlier(f, e)
end

-- 1.3.2: a marker (0 GP: level 60, character at 60, first death, guild bank
-- gold) gives its GP through achievements, which are worked out and not
-- booked. What came of a marker: names, GP (nil if nothing).
function Pts.MarkerResult(e)
  if not (Pts.MARKERS[e.why] and tonumber(e.amt) == 0 and e.who) then return nil end
  local earned = ns.Achievements.Earned() or {}
  local p = ns.Persons.MainOf(e.who) or e.who
  local names, pts = {}, 0
  for _, a in ipairs(earned[p] or earned[e.who] or {}) do
    if (a.ts or 0) == (e.ts or 0) and a.def then
      names[#names + 1] = ns.Achievements.Name(a.def)
      pts = pts + (tonumber(a.pts) or 0)
    end
  end
  if #names == 0 then return nil end
  return table.concat(names, ", "), pts
end

-- Totals per member for a period: { [key] = { total, pots = { pot = n } } }
-- The ach pot is not in the ledger: achievements are worked out from it.
-- 1.0.1: results are cached. A cached result stays valid while the ledger,
-- the persons, the weights and the achievements are unchanged and no counted
-- entry has dropped out of the period yet (rolling periods: since <= minTs).
Pts.ver = 0
ns.On("POINTS_ADDED", function() Pts.ver = Pts.ver + 1 end)
ns.On("PROFILE_CHANGED", function() Pts.ver = Pts.ver + 1 end)
local tCache = {}
local function cacheOk(c, since, ach)
  return c and c.ver == Pts.ver and c.led == ledger() and c.pver == (ns.Persons.ver or 0) and c.ach == ach
    and since >= c.since and since <= c.minTs
end

-- 1.4: PvP GP count up to a cap per person and season (profile pvpCap, in GP;
-- 0 = no cap). Bounties are left out: they only move GP between members.
-- Returns the share of an entry that counts (in the entry's own unit).
local effCache
local function honorEff()
  local led = ledger()
  local cap = tonumber(ns.Profile.Get().pvpCap) or 0
  local c = effCache
  if c and c.ver == Pts.ver and c.led == led and c.pver == (ns.Persons.ver or 0) and c.cap == cap then return c.map end
  local map = {}
  if cap > 0 then
    local list = {}
    for _, e in pairs(led) do
      if e.pot == "honor" and e.why ~= "bounty" and (tonumber(e.amt) or 0) ~= 0 then list[#list + 1] = e end
    end
    table.sort(list, function(a, b)
      if (a.ts or 0) ~= (b.ts or 0) then return (a.ts or 0) < (b.ts or 0) end
      return tostring(a.id) < tostring(b.id)
    end)
    local w = ns.Profile.Weight("honor")
    local sum, memo = {}, {}
    for _, e in ipairs(list) do
      local who = ns.Persons.MainOf(e.who) or e.who
      local h = math.floor((e.ts or 0) / 3600)
      local st = memo[h]; if not st then st = Pts.SeasonStart(e.ts or 0); memo[h] = st end
      local k = tostring(who) .. "|" .. st
      local have = sum[k] or 0
      local gp = e.amt * w
      local eff = gp
      if gp > 0 and have + gp > cap then eff = math.max(0, cap - have) end
      sum[k] = have + eff
      if eff ~= gp then map[e] = (w ~= 0) and eff / w or 0 end
    end
  end
  effCache = { ver = Pts.ver, led = led, pver = ns.Persons.ver or 0, cap = cap, map = map }
  return map
end
-- amount of an entry that counts, and whether the cap cut it
function Pts.Counts(e)
  local v = honorEff()[e]
  if v == nil then return e.amt, false end
  return v, true
end

local function addTo(res, who, pot, amt)
  local r = res[who]
  if not r then r = { total = 0, pots = {} }; res[who] = r end
  r.pots[pot] = (r.pots[pot] or 0) + amt
  r.total = r.total + amt * ns.Profile.Weight(pot)
end

function Pts.Totals(period)
  local since = Pts.PeriodStart(period)
  local ach = ns.Achievements.Earned()
  local c = tCache[period]
  if cacheOk(c, since, ach) then return c.res end
  local t0 = ns.Perf.Start()
  local res, minTs = {}, math.huge
  for _, e in pairs(ledger()) do
    local ts = e.ts or 0
    if ts >= since then
      addTo(res, ns.Persons.MainOf(e.who), e.pot, (Pts.Counts(e)))
      if ts < minTs then minTs = ts end
    end
  end
  for who, list in pairs(ach) do
    for _, a in ipairs(list) do
      local ts = a.ts or 0
      if ts >= since then
        addTo(res, who, "ach", a.pts or 0)
        if ts < minTs then minTs = ts end
      end
    end
  end
  res = ns.Persons.ByPerson(res)
  tCache[period] = { res = res, ver = Pts.ver, led = ledger(), pver = ns.Persons.ver or 0, ach = ach, since = since, minTs = minTs }
  ns.Perf.Stop("totals", t0)
  return res
end

-- Sorted ranking: { { key, total, pots } }
function Pts.Ranking(period)
  local list = {}
  for who, r in pairs(Pts.Totals(period)) do
    list[#list + 1] = { key = who, total = r.total, pots = r.pots, alts = ns.Persons.Alts(who) }
  end
  table.sort(list, function(a, b)
    if a.total ~= b.total then return a.total > b.total end
    return G.Display(a.key) < G.Display(b.key)
  end)
  return list
end

function Pts.GuildTotal(period)
  local sum = 0
  for _, r in pairs(Pts.Totals(period)) do sum = sum + r.total end
  return sum
end

---------------------------------------------------------------------------
-- Clan banner (Horde) / order banner (Alliance), 1.4: the GP of the whole
-- guild in the running season (PvP after the cap, achievements included,
-- bounties left out); every season starts at 0. Thresholds are per month in
-- the profile (banner) and grow with longer seasons. A season that ends
-- legendary sets the next one's goal: its GP projected to a month + 20 %,
-- rounded down to 500. The leadership can set a season's thresholds before or
-- during it (profile bannerFor[season start]).
---------------------------------------------------------------------------
Pts.BANNER_FROM = time({ year = 2026, month = 12, day = 1, hour = 0 })   -- no automatic goals before

local svCache
-- { [season start] = guild GP }
function Pts.SeasonValues()
  local ach = ns.Achievements.Earned()
  local c = svCache
  if c and c.ver == Pts.ver and c.led == ledger() and c.ach == ach and c.pver == (ns.Persons.ver or 0) then return c.map end
  local t0 = ns.Perf.Start()
  local map, memo = {}, {}
  local function st(ts)
    local h = math.floor(ts / 3600)
    local s = memo[h]; if not s then s = Pts.SeasonStart(ts); memo[h] = s end
    return s
  end
  local W = ns.Profile.Weight
  for _, e in pairs(ledger()) do
    if e.why ~= "bounty" and (tonumber(e.amt) or 0) ~= 0 then
      local s = st(e.ts or 0)
      map[s] = (map[s] or 0) + (Pts.Counts(e)) * W(e.pot)
    end
  end
  for _, list in pairs(ach or {}) do
    for _, a in ipairs(list) do
      if (a.pts or 0) ~= 0 then
        local s = st(a.ts or 0)
        map[s] = (map[s] or 0) + a.pts * W("ach")
      end
    end
  end
  svCache = { map = map, ver = Pts.ver, led = ledger(), ach = ach, pver = ns.Persons.ver or 0 }
  ns.Perf.Stop("banner", t0)
  return map
end

local function base() return ns.Profile.Get().banner or { 1000, 3000, 6000 } end
local function scaled(th, f)
  local o = {}
  for i, v in ipairs(th) do o[i] = (f == 1) and v or math.max(100, math.floor(v * f / 100 + 0.5) * 100) end
  return o
end

-- thresholds from a legendary goal: the lower levels keep the ratios of the profile
function Pts.FromTop(top)
  local b = base()
  local o = { 0, 0, top }
  for i = 2, 1, -1 do
    local v = math.floor(top * b[i] / math.max(1, b[3]) / 100) * 100
    if v >= o[i + 1] then v = o[i + 1] - 100 end
    o[i] = math.max(100 * i, v)
  end
  return o
end

-- the goal a season with this many GP suggests for a season of `units` months
function Pts.Suggest(perMonth, units)
  local top = math.max(500, math.floor(perMonth * 1.2 / 500) * 500)
  return Pts.FromTop(math.floor(top * (units or 1) / 100 + 0.5) * 100)
end

-- thresholds of the season starting at st; how: "set" | "auto" | "carry" | "base"
function Pts.Thresholds(st, depth)
  local p = ns.Profile.Get()
  local units = Pts.SeasonUnits(st)
  local set = type(p.bannerFor) == "table" and p.bannerFor[tostring(st)]
  if type(set) == "table" and #set == 3 then return { set[1], set[2], set[3] }, "set" end
  depth = depth or 0
  if st > Pts.BANNER_FROM and depth < 24 then
    local prev = Pts.SeasonStart(st - 1)
    if prev < st then
      local pth = Pts.Thresholds(prev, depth + 1)
      local pv = Pts.SeasonValues()[prev] or 0
      local pu = Pts.SeasonUnits(prev)
      if pv > 0 and pv >= pth[3] then return Pts.Suggest(pv / pu, units), "auto" end
      return scaled(pth, units / pu), "carry"
    end
  end
  return scaled(base(), units), "base"
end

-- day of the season (1 on the first day) and its length in days
local function days(st, en, now)
  return math.floor((now - st) / DAY) + 1, math.max(1, math.floor((en - st) / DAY + 0.5))
end

function Pts.Banner()
  local now = U.Now()
  local st, en = Pts.SeasonStart(now), Pts.SeasonEnd(now)
  local value = Pts.SeasonValues()[st] or 0
  local th, how = Pts.Thresholds(st)
  local level = 1
  for i, v in ipairs(th) do if value >= v then level = i + 1 end end
  local day, len = days(st, en, now)
  local proj = value / math.max(1, math.min(day, len)) * len
  local b = { level = level, value = value, nextAt = th[level], from = (level > 1) and th[level - 1] or 0,
    th = th, how = how, st = st, en = en, day = day, len = len, left = math.max(0, en - now), proj = proj }
  -- last week of the season and the goal not reached
  b.warn = level < 4 and b.left <= 7 * DAY and (th[3] - value) or nil
  -- the next season: set by the leadership, else what this one suggests (taken on day 1)
  local nst = en
  local p = ns.Profile.Get()
  local set = type(p.bannerFor) == "table" and p.bannerFor[tostring(nst)]
  local nu, u = Pts.SeasonUnits(nst), Pts.SeasonUnits(st)
  if type(set) == "table" and #set == 3 then b.nextTh, b.nextHow = { set[1], set[2], set[3] }, "set"
  elseif level >= 4 then b.nextTh, b.nextHow = Pts.Suggest(proj / u, nu), "auto"
  else b.nextTh, b.nextHow = scaled(th, nu / u), "carry" end
  b.nextSt = nst
  return b
end

-- the leadership sets the thresholds of a season (nil = automatic again)
function Pts.SetThresholds(st, th)
  return ns.Profile.Update(function(p)
    p.bannerFor = p.bannerFor or {}
    p.bannerFor[tostring(st)] = th and { th[1], th[2], th[3] } or nil
    -- keep a year
    for k in pairs(p.bannerFor) do if (tonumber(k) or 0) < U.Now() - 400 * DAY then p.bannerFor[k] = nil end end
  end)
end

-- warning once a day in the last week (all members)
function Pts.BannerWarn()
  local b = Pts.Banner()
  if not b.warn or not G.InGuild() or not (G.IsActivated and G.IsActivated()) then return end
  local today = date("%Y%m%d", U.Now())
  if ns.db.bannerWarned == today then return end
  ns.db.bannerWarned = today
  U.Print(ns.L.BANNER_WARN:format(math.max(1, math.ceil(b.left / DAY)), math.ceil(b.warn), ns.Theme.Tier(4)))
end

---------------------------------------------------------------------------
-- Requests to the guild master (entries above the cap). They travel over the
-- officer channel only; an officer re-sends his open ones when the guild master
-- comes online (HELLO). Kept 14 days.
---------------------------------------------------------------------------
local REQ_DAYS = 14
local function requests()
  local s = ns.Store()
  if not s then return {} end
  s.requests = s.requests or {}
  local now = U.Now()
  for id, r in pairs(s.requests) do
    if type(r) ~= "table" or now - (tonumber(r.ts) or 0) > REQ_DAYS * DAY then s.requests[id] = nil end
  end
  return s.requests
end
Pts.Requests = requests

function Pts.Request(who, pot, amt, why, ev, note, extra)
  local r = { id = U.NewId(), who = who, pot = pot or "event", amt = amt, why = why or "manual", ev = ev,
    note = note, ts = U.Now(), by = G.MyKey(), state = "open" }
  if type(extra) == "table" and extra.flag then r.flag = extra.flag end
  requests()[r.id] = r
  C.SendOfficer("LEDGREQ", { r = r })
  U.Print(ns.L.AW_REQ_SENT:format(amt, G.Display(who), Pts.Cap()))
  ns.Fire("POINTS_REQUEST", r)
  if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
  return r
end

function Pts.OpenRequests()
  local out = {}
  for _, r in pairs(requests()) do if r.state == "open" then out[#out + 1] = r end end
  table.sort(out, function(a, b) return (a.ts or 0) < (b.ts or 0) end)
  return out
end

local function isGM() return G.IsLeader() or G.RankOf(G.MyKey()) == 0 end
Pts.IsGM = isGM

-- the guild master decides: ok = true books the entry in his name
function Pts.Decide(id, ok)
  if not isGM() then U.Print(ns.L.NO_RIGHTS); return end
  local r = requests()[id]
  if not r or r.state ~= "open" then return end
  if ok then
    local extra = { ask = r.by, req = r.id }
    if r.flag then extra.flag = r.flag end
    local note = r.note
    Pts.Add(r.who, r.pot, r.amt, r.why, r.ev, note, extra)
  end
  r.state = ok and "ok" or "no"
  r.done = U.Now()
  C.SendOfficer("LEDGREQDONE", { id = r.id, ok = ok and 1 or 0 })
  if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
end

C.On("LEDGREQ", function(data, from, dist)
  local r = data.r
  if dist ~= "OFFICER" or type(r) ~= "table" or type(r.id) ~= "string" then return end
  if r.by ~= from or not G.IsManager(from) or not tonumber(r.amt) or not r.who then return end
  local list = requests()
  if list[r.id] then return end
  list[r.id] = { id = r.id, who = r.who, pot = r.pot, amt = tonumber(r.amt), why = r.why, ev = r.ev,
    note = type(r.note) == "string" and r.note:sub(1, 120) or nil, ts = tonumber(r.ts) or U.Now(), by = from,
    state = "open", flag = r.flag }
  if isGM() then
    U.Print(ns.L.AW_REQ_IN:format(G.Display(from), list[r.id].amt, G.Display(r.who)))
    if ns.Notices then
      ns.Notices.Add({ key = "req:" .. r.id, gkey = "TAB_LEDGER", fmt = "AW_REQ_IN",
        args = { G.Display(from), list[r.id].amt, G.Display(r.who) }, view = "ledgeraward" })
    end
  end
  if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
end)

C.On("LEDGREQDONE", function(data, from, dist)
  if dist ~= "OFFICER" or G.RankOf(from) ~= 0 then return end
  local r = requests()[data.id]
  if not r or r.state ~= "open" then return end
  r.state = (tonumber(data.ok) == 1) and "ok" or "no"
  r.done = U.Now()
  if r.by == G.MyKey() then
    U.Print((r.state == "ok" and ns.L.AW_REQ_OK or ns.L.AW_REQ_NO):format(r.amt, G.Display(r.who)))
  end
  if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
end)

-- the guild master came online: send him the open requests again
C.On("HELLO", function(data, from)
  if G.RankOf(from) ~= 0 or not G.IsManager() then return end
  local me = G.MyKey()
  ns.Schedule("gemReqResend", 3 + math.random() * 5, function()
    for _, r in pairs(requests()) do
      if r.state == "open" and r.by == me then C.SendOfficer("LEDGREQ", { r = r }) end
    end
  end)
end)
