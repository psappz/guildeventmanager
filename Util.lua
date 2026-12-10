local ADDON, ns = ...
local U = {}
ns.U = U

U.BLUE = "ff4fa3ff"
U.ADDON = "ffd4af37"
U.GOLD = "ffffd100"
U.WARN = "fff0b45a"
U.OK = "ff8fe39f"
U.MUTED = "ff9fb4c8"

function U.Color(hex, text) return "|c" .. hex .. tostring(text) .. "|r" end

function U.Print(msg)
  print(U.Color(U.ADDON, "GuildEventManager") .. ": " .. tostring(msg))
end

function U.Timestamp() return date("%Y-%m-%d %H:%M:%S") end

-- Scope of the storage keys: region, plus "-HC" on hardcore. Forever has no
-- realms; names of guilds and characters are unique per region and ruleset.
-- (A ruleset query does not exist; GetRealmName is empty on Forever.)
local REGIONS = { [1] = "US", [2] = "KR", [3] = "EU", [4] = "TW", [5] = "CN" }
function U.Scope()
  local r
  if GetCurrentRegionName then
    local ok, v = pcall(GetCurrentRegionName)
    if ok and type(v) == "string" and v ~= "" then r = v:upper() end
  end
  if not r and GetCurrentRegion then
    local ok, v = pcall(GetCurrentRegion)
    if ok then r = REGIONS[tonumber(v) or 0] end
  end
  local db = _G.GuildEventManagerDB
  if not r then return type(db) == "table" and db.scope or nil end
  if C_GameRules and C_GameRules.IsHardcoreActive then
    local ok, hc = pcall(C_GameRules.IsHardcoreActive)
    if ok and hc == true then r = r .. "-HC" end
  end
  if type(db) == "table" and db.scope ~= r then db.scope = r end
  return r
end

-- Storage key of this character: "Name Second@EU"
function U.CharKey()
  local n, second = U.UnitNames("player")
  local name = (n or "?") .. ((second and second ~= "") and (" " .. second) or "")
  local sc = U.Scope()
  return sc and (name .. "@" .. sc) or name
end

-- Unit queries that may return "secret" values (in battlegrounds, arenas and
-- combat on Forever 1.60): comparing or testing a secret raises an error.
-- U.UnitTrue(fn, ...) is true only for a readable true; U.UnitVal returns the
-- first value, or nil when it is secret or the call fails.
local function isSecret(v) return issecretvalue and issecretvalue(v) or false end
U.IsSecret = isSecret
function U.UnitVal(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if not ok or isSecret(v) then return nil end
  return v
end
function U.UnitTrue(fn, ...)
  local v = U.UnitVal(fn, ...)
  return v == true or (v ~= nil and v ~= false and type(v) ~= "boolean" and true) or false
end
-- 1.4.1: both names of a unit (Forever: first and last name; elsewhere name and
-- realm), each checked for secret before it is compared or joined (LBYL: UnitName
-- does not raise for a unit token, it may only return hidden values)
function U.UnitNames(unit)
  if type(unit) ~= "string" or not UnitName then return nil end
  local n, second = UnitName(unit)
  if n == nil or isSecret(n) or type(n) ~= "string" then return nil end
  if second ~= nil and (isSecret(second) or type(second) ~= "string") then second = nil end
  return n, second
end
-- 1.4.1: the player in combat, as a readable boolean
function U.InCombat()
  return (InCombatLockdown and InCombatLockdown()) or U.UnitTrue(UnitAffectingCombat, "player")
end

function U.IsAddOnLoaded(name)
  if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(name) end
  return IsAddOnLoaded and IsAddOnLoaded(name)
end

---------------------------------------------------------------------------
-- Error log: errors in event handlers are kept in the saved variables, so an
-- error during logout can still be read after the next login (/gem errors).
---------------------------------------------------------------------------
local function logError(where, err, stack)
  stack = stack or (debugstack and debugstack(3, 12, 0)) or ""
  local db = ns.db
  if db then
    db.errors = db.errors or {}
    table.insert(db.errors, 1, { t = U.Timestamp(), where = where, msg = tostring(err), stack = stack })
    while #db.errors > 20 do table.remove(db.errors) end
    db.unseenErrors = true
  end
  if not ns.leaving then U.Print(U.Color(U.WARN, tostring(err)) .. "  (/gem errors)") end
end
ns.LogError = logError

-- The handler runs at the error site, so the logged stack shows where it failed.
local lastStack
local function captureStack(err)
  lastStack = debugstack and debugstack(2, 12, 0) or nil
  return err
end

function ns.SafeCall(where, fn, ...)
  local ok, err = xpcall(fn, captureStack, ...)
  if not ok then logError(where, err, lastStack); lastStack = nil end
  return ok, err
end

---------------------------------------------------------------------------
-- Scheduler without timer objects (WoW Forever limits an addon to 500 timers).
-- A job with the same name replaces the pending one, which also debounces.
---------------------------------------------------------------------------
local due, ticker = {}, CreateFrame("Frame")
ticker:Hide()
local ready = {}
ticker:SetScript("OnUpdate", function(self)
  local now = GetTime()
  -- Collect first: a job may schedule new jobs, and adding keys to `due`
  -- while pairs() walks it is undefined ("invalid key to 'next'").
  for name, job in pairs(due) do
    if now >= job.at then ready[#ready + 1] = name end
  end
  for i = 1, #ready do
    local name = ready[i]
    ready[i] = nil
    local job = due[name]
    -- An earlier job may have unscheduled or rescheduled this one.
    if job and now >= job.at then
      due[name] = nil
      ns.SafeCall(name, job.fn)
    end
  end
  if not next(due) then self:Hide() end
end)

function ns.Schedule(name, delay, fn)
  -- 1.0.1: a pending job is updated in place (no new table per debounce)
  local j = due[name]
  if j then j.at = GetTime() + delay; j.fn = fn
  else due[name] = { at = GetTime() + delay, fn = fn } end
  ticker:Show()
end

function ns.Unschedule(name) due[name] = nil end
function ns.Pending(name) return due[name] ~= nil end

---------------------------------------------------------------------------
-- Names: Forever writes characters as "First Last" in some logs and as
-- "First-Realm" in others. Keys are the plain character name without realm.
---------------------------------------------------------------------------
function U.Short(name)
  if not name then return nil end
  name = tostring(name):gsub("%-.*$", "")
  return name
end

function U.Me() return U.Short(UnitName("player")) end

function U.Now() return (GetServerTime and GetServerTime()) or time() end

-- Short unique id: name + hash of the whole character + time + counter + random
-- (1.1.1: before, "Monaco" and "Monalisa" got the same id in the same second)
local idCounter, idHash = 0, nil
local function hashOf(s)
  local h = 5381
  for i = 1, #s do h = (h * 33 + s:byte(i)) % 4096 end
  return h
end
function U.NewId()
  idCounter = (idCounter + 1) % 4096
  idHash = idHash or hashOf(U.CharKey())
  return string.format("%s%03x%x%03x%02x", (U.Me() or "x"):sub(1, 4), idHash, U.Now(), idCounter, math.random(0, 255))
end

function U.FormatTime(ts)
  if not ts or ts == 0 then return "–" end
  return date("%d.%m. %H:%M", ts)
end

function U.FormatSpan(sec)
  sec = math.max(0, math.floor(sec or 0))
  local d, h, m = math.floor(sec / 86400), math.floor(sec % 86400 / 3600), math.floor(sec % 3600 / 60)
  if d > 0 then return string.format("%dd %dh", d, h) end
  if h > 0 then return string.format("%d:%02d h", h, m) end
  return string.format("%d min", m)
end

---------------------------------------------------------------------------
-- Callbacks for modules: ns.Fire("EVENT_ENDED", e, attended) -> every
-- function registered with GuildEventManagerAPI.On("EVENT_ENDED", fn)
---------------------------------------------------------------------------
ns.callbacks = {}
function ns.On(name, fn)
  ns.callbacks[name] = ns.callbacks[name] or {}
  table.insert(ns.callbacks[name], fn)
end
function ns.Fire(name, ...)
  for _, fn in ipairs(ns.callbacks[name] or {}) do ns.SafeCall("callback:" .. name, fn, ...) end
end

function U.Copy(t)
  if type(t) ~= "table" then return t end
  local c = {}
  for k, v in pairs(t) do c[k] = U.Copy(v) end
  return c
end

-- The GP coin as an inline texture for text; it takes the height of the font.
-- big: the detailed 64 px coin for large numbers, else the plain 32 px one.
function U.Coin(big)
  return "|TInterface\\AddOns\\GuildEventManager\\Media\\" .. (big and "gp_coin" or "gp_coin_small") .. ":0|t"
end

-- a small gold dot for small GP numbers (lists), where a coin would be too busy
function U.Dot()
  return "|TInterface\\AddOns\\GuildEventManager\\Media\\gp_dot:0|t"
end
