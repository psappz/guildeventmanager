local ADDON, ns = ...
-- Guild profile: what the guild master (or the guild event manager rank) has
-- set for the whole guild. Versioned and sent to every member. Members follow
-- the profile, not their installed modules.
local U, G, C = ns.U, ns.Guild, ns.Comm
local P = {}
ns.Profile = P

P.DEFAULTS = {
  v = 0,
  activeTypes = { rp = true, meet = true, ritual = true },
  weights = { event = 1, honor = 1, ach = 1 },
  managerRank = nil,        -- rank index with event rights (nil = only the guild master)
  managerRankName = nil,
  managerHigher = true,     -- higher ranks included
  raidRank = 1,             -- lowest rank index that may create raids (1 = the rank below the guild master)
  twinkRankAuto = true,     -- put recognised twinks into the guild rank twinkRank (0.9)
  twinkRank = "Twink",      -- name of that rank (nothing happens if the guild has no such rank)
  inactiveOn = true,        -- inactive members get the rank inactiveRank (0.9)
  inactiveRank = "Inaktiv",
  inactiveDays = 30,        -- a person (all characters) offline this long is inactive
  officerTwinkRank = "Offizierstwink", -- twinks whose main belongs to the guild leadership
  purgeOn = true,           -- suggest removing persons offline purgeDays (0.9)
  purgeDays = 90,
  leadRanks = { 1 },        -- guild leadership besides the guild master (rank indexes); only the GM changes it
  managerCap = 100,         -- most GP per entry a manager may book without the guild master (0 = no limit)
  season = "month",         -- "month" | "quarter" | "date" (seasonFrom .. seasonUntil, then months); "2weeks" = month
  pvpMode = "balanced",     -- 1.4: "pve" | "balanced" | "pvp" | "custom" (sets weights.honor and pvpCap)
  pvpCap = 600,             -- most PvP GP per person and season (0 = no cap)
  pts = { participate = 10, goal = 5, lead = 15, leadMin = 5 },
  banner = { 1000, 3000, 6000 },  -- thresholds for banner levels 2, 3, 4 per month of a season (all GP of the guild)
  bannerFor = {},           -- 1.4: thresholds the leadership set for one season { [season start] = { a, b, c } }
  typesKnown = {},
  areas = {},               -- unlocked module areas (0.9): { module = { pvp = true, pve = true } }, guild master only
  holidays = {},            -- holiday dates moved by the guild (0.9): { id = { from = { m, d }, to = { m, d } } }
}

---------------------------------------------------------------------------
-- Per-guild storage
---------------------------------------------------------------------------
function ns.Store()
  if ns.demo then return ns.demoStore end
  local key = G.StoreKey()
  if not key or not ns.db then return nil end
  ns.db.guilds = ns.db.guilds or {}
  local s = ns.db.guilds[key]
  if not s then
    s = { profile = U.Copy(P.DEFAULTS), events = {}, ledger = {} }
    ns.db.guilds[key] = s
  end
  return s
end

function P.Get()
  local s = ns.Store()
  if not s then return P.DEFAULTS end
  -- fill keys added in later versions
  for k, v in pairs(P.DEFAULTS) do if s.profile[k] == nil then s.profile[k] = U.Copy(v) end end
  return s.profile
end

-- New types (e.g. from a module) are on until a manager switches them off
function P.IsTypeActive(id) return P.Get().activeTypes[id] ~= false end

-- 1.4: PvP emphasis presets: honor weight and cap
P.PVP_MODES = { pve = { w = 0.5, cap = 300 }, balanced = { w = 1, cap = 600 }, pvp = { w = 1, cap = 0 } }

function P.Weight(pot) return tonumber(P.Get().weights[pot]) or 1 end

---------------------------------------------------------------------------
-- Changing and sending (managers only; rank settings: guild master only)
---------------------------------------------------------------------------
local function remember(p)
  p.typesKnown = p.typesKnown or {}
  for id, t in pairs(ns.Modules.types) do
    p.typesKnown[id] = { module = t.module, name = ns.Modules.TypeName(id) }
  end
end

function P.Update(fn)
  if not G.IsManager() then U.Print(ns.L.NO_RIGHTS); return false end
  local p = P.Get()
  local oldRank, oldHigher, oldRaid = p.managerRank, p.managerHigher, p.raidRank
  local oldAreas = U.Copy(p.areas or {})
  local bundled = ns.Bundled and ns.Bundled.State(p)
  local oldModsOn, oldMods = U.Copy(p.modsOn), U.Copy(p.mods or {})
  fn(p)
  -- 1.1.1: which bundled modules are on: guild master only (also through the catalogue)
  if not G.IsLeader() and bundled and ns.Bundled.State(p) ~= bundled then
    p.modsOn = oldModsOn
    for _, m in ipairs(ns.Bundled.LIST) do p.mods = p.mods or {}; p.mods[m.id] = oldMods[m.id] end
  end
  -- module areas (0.9): guild master only
  if not G.IsLeader() and ns.Catalog and not ns.Catalog.SameAreas(oldAreas, p.areas) then
    p.areas = oldAreas
    U.Print(ns.L.AREA_ONLY_GM)
  end
  if not G.IsLeader() and (p.managerRank ~= oldRank or p.managerHigher ~= oldHigher or p.raidRank ~= oldRaid) then
    p.managerRank, p.managerHigher, p.raidRank = oldRank, oldHigher, oldRaid
    U.Print(ns.L.ONLY_GM_RANK)
  end
  remember(p)
  p.v = (p.v or 0) + 1
  p.by = G.MyKey()
  p.at = U.Now()
  P.Broadcast()
  ns.Fire("PROFILE_CHANGED")
  if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
  return true
end

function P.Broadcast() C.Send("PROF", { p = P.Get() }) end

function P.ResetDefaults()
  P.Update(function(p)
    local keep = { managerRank = p.managerRank, managerRankName = p.managerRankName, managerHigher = p.managerHigher, v = p.v }
    for k in pairs(p) do p[k] = nil end
    for k, v in pairs(U.Copy(P.DEFAULTS)) do p[k] = v end
    for k, v in pairs(keep) do p[k] = v end
  end)
end

C.On("PROF", function(data, from)
  local new = data.p
  if type(new) ~= "table" then return end
  local s = ns.Store()
  if not s then return end
  local old = P.Get()
  if (tonumber(new.v) or 0) <= (old.v or 0) then return end
  if not G.IsManager(from) and not G.IsLead(from) then return end
  -- only the guild master may change who holds event rights and who leads the guild
  local function same(a, b)
    a, b = a or {}, b or {}
    if #a ~= #b then return false end
    for i = 1, #a do if a[i] ~= b[i] then return false end end
    return true
  end
  local function leadOf(pr)
    if type(pr.struct) == "table" and type(pr.struct.funcs) == "table" then
      for _, f in ipairs(pr.struct.funcs) do
        if f.base == "lead" then local t = U.Copy(f.ranks or {}); table.sort(t); return t end
      end
    end
    return pr.leadRanks
  end
  if G.RankOf(from) ~= 0 and (not same(new.leadRanks, old.leadRanks) or not same(leadOf(new), leadOf(old))) then return end
  if G.RankOf(from) ~= 0 and (new.managerRank ~= old.managerRank or new.managerHigher ~= old.managerHigher or new.raidRank ~= old.raidRank
    or (new.managerCap or 100) ~= (old.managerCap or 100)) then return end
  if G.RankOf(from) ~= 0 and ns.Catalog and not ns.Catalog.SameAreas(new.areas, old.areas) then return end
  -- 1.1.1: which bundled modules are on: guild master only
  if G.RankOf(from) ~= 0 and ns.Bundled and ns.Bundled.State(new) ~= ns.Bundled.State(old) then return end
  s.profile = new
  P.Get()
  ns.Fire("PROFILE_CHANGED")
  if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
end)

---------------------------------------------------------------------------
-- Sync: on login every client says what it has; managers answer with what
-- is newer (profile, events, point entries).
---------------------------------------------------------------------------
function P.Hello()
  local s = ns.Store()
  if not s then return end
  local evMax, lgMax = 0, 0
  for _, e in pairs(s.events) do evMax = math.max(evMax, e.upd or 0) end
  for _, e in pairs(s.ledger) do lgMax = math.max(lgMax, e.ts or 0) end
  C.Send("HELLO", { pv = P.Get().v or 0, ev = evMax, lg = lgMax, ps = ns.Persons and ns.Persons.MaxV() or 0, pt = ns.Part and ns.Part.MaxV() or 0, pa = ns.Part and ns.Part.Own() or nil, vs = ns.Catalog and ns.Catalog.Versions() or nil })
end

-- versions of the sender (API 7): everybody looks, an older client is told ours
C.On("HELLO", function(data, from)
  if ns.Catalog and ns.Catalog.SeeVersions(data.vs, from) then ns.Catalog.MaybeTell() end
end)

C.On("HELLO", function(data, from)
  if not G.IsManager() then return end
  local s = ns.Store()
  if not s then return end
  local delay = 1 + math.random() * 4
  ns.Schedule("gemAnswer" .. tostring(from), delay, function()
    if (P.Get().v or 0) > (tonumber(data.pv) or 0) then P.Broadcast() end
    local since = tonumber(data.ev) or 0
    local old = U.Now() - 60 * 86400
    for _, e in pairs(s.events) do
      if (e.upd or 0) > since and ((e.start or 0) > old or e.status == "planned" or e.status == "running") then
        C.Send("EVT", { e = e })
      end
    end
    local lsince = tonumber(data.lg) or 0
    local batch = {}
    for id, e in pairs(s.ledger) do
      if (e.ts or 0) > lsince then
        batch[#batch + 1] = e
        if #batch >= 8 then C.Send("LEDG", { l = batch }); batch = {} end
      end
    end
    if #batch > 0 then C.Send("LEDG", { l = batch }) end
  end)
end)
