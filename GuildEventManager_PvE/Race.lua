local ADDON, R = ...
-- Raid vs raid (beta, 1.2). Several raids of the guild in the same raid during
-- one ID week compete: raids that start within 15 minutes of each other race
-- live, later raids race against the times of the earlier ones (challenge).
-- Every client in a raid reads the game's own damage meter after each boss
-- (the combat log is closed to addons on Forever); one client per raid tells
-- the guild: the raid lead at once, assistants and the others only when no one
-- else did. The raid test log (/gem raidtest) records what this client gives
-- addons, so the beta can be checked against real raids.
local core = R.core
if not core then return end
local API = GuildEventManagerAPI
local U, G, E = core.U, core.Guild, core.Events
local L = R.L
local RC = { heard = {}, cur = {} }
R.Race = RC

local secret = issecretvalue or function() return false end
local function val(v) if v == nil or secret(v) then return nil end return v end
local function show(v) if v == nil then return "nil" end if secret(v) then return "<secret>" end return tostring(v) end

RC.GITHUB = "https://github.com/psappz/guildeventmanager/issues/new?template=raid-test.yml"
RC.LIVE_WINDOW = 15 * 60
RC.COLORS = { "ff5aa9e6", "ffd98bd9", "ff9fd36b", "ffe0b84f", "fff08f6f", "ff6fd3c8" }

---------------------------------------------------------------------------
-- Test log (per account, last 600 lines)
---------------------------------------------------------------------------
local function tlog()
  local db = core.db
  if not db then return { lines = {} } end
  db.raidtest = db.raidtest or { lines = {} }
  db.raidtest.lines = db.raidtest.lines or {}
  return db.raidtest
end
function RC.Log(fmt, ...)
  local ok, s = pcall(string.format, fmt, ...)
  if not ok then s = tostring(fmt) end
  local t = tlog()
  t.lines[#t.lines + 1] = date("%m-%d %H:%M:%S") .. " " .. s
  while #t.lines > 600 do table.remove(t.lines, 1) end
end

---------------------------------------------------------------------------
-- Player options
---------------------------------------------------------------------------
function RC.Opt()
  local db = core.db
  if not db then return { overlay = true, dim = true, toast = true } end
  db.race = db.race or {}
  local o = db.race
  if o.overlay == nil then o.overlay = true end
  if o.dim == nil then o.dim = true end
  if o.toast == nil then o.toast = true end
  return o
end

---------------------------------------------------------------------------
-- ID week: starts at the weekly reset (EU Wednesday, US Tuesday)
---------------------------------------------------------------------------
local WEEK = 7 * 86400
function RC.WeekStart(at)
  at = tonumber(at) or U.Now()
  local f = C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset
  local ws
  if f then
    local ok, s = pcall(f)
    if ok and type(s) == "number" and not secret(s) then ws = U.Now() + s - WEEK end
  end
  if not ws then
    -- fallback: Wednesday 05:00
    local t = date("*t", at)
    local back = (t.wday - 4) % 7
    ws = at - back * 86400 - (t.hour * 3600 + t.min * 60 + t.sec) + 5 * 3600
    if ws > at then ws = ws - WEEK end
  end
  while at < ws do ws = ws - WEEK end
  while at >= ws + WEEK do ws = ws + WEEK end
  return math.floor(ws / 3600 + 0.5) * 3600
end

---------------------------------------------------------------------------
-- Storage: race[week][eventId] = run
-- run = { e, tpl, ws, s = start, n = size, b = { [boss] = rec }, w = wipes,
--         tr = { [boss] = tries }, fin, ta = top dps over all bosses, upd }
-- Bosses are kept by encounter id (the names differ per client language);
-- rec.n is the name in the language of the client that recorded it.
-- rec = { n, id, p = pull, k = kill, f = fight, a = approach, t = tries, dmg, dps,
--         top = { { name, dps } x3 }, heal = { { name, hps } x3 }, d = deaths,
--         i = interrupts, av = avoidable damage }
---------------------------------------------------------------------------
function RC.Store()
  local s = R.Store()
  s.race = s.race or {}
  return s.race
end
function RC.Run(eid, ws, make)
  local s = RC.Store()
  ws = ws or RC.WeekStart()
  local wk = s[ws]
  if not wk then
    if not make then return nil end
    wk = {}; s[ws] = wk
  end
  local r = wk[eid]
  if not r and make then r = { e = eid, ws = ws, b = {}, tr = {}, w = 0 }; wk[eid] = r end
  return r
end
function RC.Prune()
  local s = RC.Store()
  local keep = RC.WeekStart() - 6 * WEEK
  for ws in pairs(s) do if tonumber(ws) and tonumber(ws) < keep then s[ws] = nil end end
end

local function killed(run)
  local n = 0
  for _ in pairs(run and run.b or {}) do n = n + 1 end
  return n
end
RC.Killed = killed
local function lastKill(run)
  local k, rec = run.s, nil
  for _, x in pairs(run.b) do if (x.k or 0) > (k or 0) then k, rec = x.k, x end end
  return k, rec
end

---------------------------------------------------------------------------
-- The field: raid events of one template in one ID week (sorted by start)
---------------------------------------------------------------------------
function RC.Field(e)
  local t = R.TemplateOf(e)
  if not t then return {} end
  local ws = RC.WeekStart(e.start)
  local out = {}
  for _, x in ipairs(E.List(function(x) return R.TemplateOf(x) == t and x.status ~= "cancelled" end)) do
    if RC.WeekStart(x.start) == ws then out[#out + 1] = x end
  end
  table.sort(out, function(a, b)
    if (a.start or 0) ~= (b.start or 0) then return (a.start or 0) < (b.start or 0) end
    return tostring(a.id) < tostring(b.id)
  end)
  return out
end
function RC.ColorOf(e)
  for i, x in ipairs(RC.Field(e)) do if x.id == e.id then return RC.COLORS[(i - 1) % #RC.COLORS + 1] end end
  return RC.COLORS[1]
end

-- short names: the raid lead's own, else one from the list, unique in the field
local NAMES = 12
local function nameAt(i) return L["RACE_NAME_" .. ((i - 1) % NAMES + 1)] end
local trimName
local function custom(x)
  local n = x.pve and x.pve.nick
  if type(n) == "string" and n ~= "" then return n end
  n = x.set and x.set.nick
  if type(n) == "string" and n ~= "" then n = trimName(n); return n ~= "" and n or nil end
end
function RC.Nick(e)
  if not e then return "?" end
  local own = custom(e)
  if own then return own end
  local field = RC.Field(e)
  local used = {}
  for _, x in ipairs(field) do local n = custom(x); if n then used[n] = true end end
  local base = math.floor(RC.WeekStart(e.start) / 3600) % NAMES
  local k = 0
  for _, x in ipairs(field) do
    if not custom(x) then
      repeat k = k + 1 until not used[nameAt(base + k)] or k > 2 * NAMES
      if x.id == e.id then return nameAt(base + k) end
    end
  end
  return nameAt(base + 1)
end
function RC.NickFree(e, name)
  for _, x in ipairs(RC.Field(e)) do
    if x.id ~= e.id and RC.Nick(x) == name then return false end
  end
  return true
end
function trimName(s)
  s = tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""):gsub("|", "")
  local out, n = {}, 0
  for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    n = n + 1
    if n > 14 then break end
    out[#out + 1] = ch
  end
  return table.concat(out)
end
function RC.SetNick(e, name)
  if not R.CanEdit(e) then return false end
  name = trimName(name)
  if name == "" then R.Plan(e).nick = nil; R.Changed(e); return true end
  if not RC.NickFree(e, name) then return false, L.RACE_NICK_TAKEN end
  R.Plan(e).nick = name
  R.Changed(e)
  return true
end
function RC.RollNick(e)
  local free = {}
  for i = 1, NAMES do
    local n = nameAt(i)
    if n ~= RC.Nick(e) and RC.NickFree(e, n) then free[#free + 1] = n end
  end
  if #free > 0 then return RC.SetNick(e, free[math.random(#free)]) end
end

-- runs of the other raids (events of the field plus runs without event)
function RC.Rivals(e)
  local out, seen = {}, {}
  local ws = RC.WeekStart(e.start)
  for _, x in ipairs(RC.Field(e)) do
    if x.id ~= e.id then
      seen[x.id] = true
      out[#out + 1] = { e = x, run = RC.Run(x.id, ws), nick = RC.Nick(x), color = RC.ColorOf(x),
        live = math.abs((x.start or 0) - (e.start or 0)) <= RC.LIVE_WINDOW }
    end
  end
  local t = R.TemplateOf(e)
  local wk = RC.Store()[ws]
  for eid, run in pairs(wk or {}) do
    if eid ~= e.id and not seen[eid] and t and run.tpl == t.id then
      out[#out + 1] = { run = run, nick = run.nick or "?", color = RC.COLORS[#out % #RC.COLORS + 1], live = false }
    end
  end
  return out
end
---------------------------------------------------------------------------
-- Comparisons and statistics
---------------------------------------------------------------------------
-- time difference at the last boss both have killed (negative = mine is ahead)
function RC.Delta(mine, other)
  if not (mine and other and mine.s and other.s) then return nil end
  local best, boss
  for name, a in pairs(mine.b) do
    local b = other.b[name]
    if b and a.k and b.k and (not best or a.k > best) then best, boss = a.k, name end
  end
  if not boss then return nil end
  return (mine.b[boss].k - mine.s) - (other.b[boss].k - other.s), boss
end

function RC.Stats(run)
  local st = { bosses = 0, deaths = 0, wipes = run and run.w or 0 }
  if not run then return st end
  local dmg, f = 0, 0
  local _, last = lastKill(run)
  for name, x in pairs(run.b) do
    st.bosses = st.bosses + 1
    st.deaths = st.deaths + (x.d or 0)
    if x.dps and (not st.bestDps or x.dps > st.bestDps) then st.bestDps, st.bestBoss = x.dps, name end
    if x.dmg and x.f and x.f > 0 then dmg = dmg + x.dmg; f = f + x.f end
    local t1 = x.top and x.top[1]
    if t1 and t1[2] and (not st.topOne or t1[2] > st.topOne[2]) then st.topOne = { t1[1], t1[2], name } end
  end
  if last then st.lastDps = last.dps end
  if f > 0 then st.allDps = dmg / f end
  local ta = run.ta and run.ta[1]
  if ta then st.topAll = { ta[1], ta[2] } end
  return st
end

---------------------------------------------------------------------------
-- Where am I? Raid instance and the guild's raid event for it
---------------------------------------------------------------------------
function RC.Instance()
  if not GetInstanceInfo then return nil end
  local ok, name, itype, diff, diffName, maxP, dyn, iid = pcall(GetInstanceInfo)
  if not ok or val(itype) ~= "raid" then return nil end
  return { name = val(name), max = tonumber(val(maxP)), id = val(iid), diff = val(diffName) }
end
local function rosterKeys()
  local keys = {}
  if GetRaidRosterInfo and GetNumGroupMembers then
    for i = 1, GetNumGroupMembers() or 0 do
      local ok, name = pcall(GetRaidRosterInfo, i)
      name = ok and val(name)
      local key = type(name) == "string" and G.Resolve(name)
      if key then keys[key] = true end
    end
  end
  return keys
end
-- the raid event of this raid: the one most of the raid signed up for, then
-- the own sign-up, then the nearest start. Once chosen it stays until the raid
-- is left (two raids of one template may run at the same time).
function RC.MyEvent()
  local inst = RC.Instance()
  if not inst then RC.cur.eid = nil; return nil end
  if RC.cur.eid then
    local e = E.Get(RC.cur.eid)
    if e and e.status ~= "cancelled" then return e end
    RC.cur.eid = nil
  end
  local now = U.Now()
  local me = G.MyKey()
  local keys = rosterKeys()
  local best, score, n = nil, nil, 0
  for _, e in ipairs(R.RaidEvents(false)) do
    local t = R.TemplateOf(e)
    local fin = tonumber(e.finish) or ((e.start or 0) + 4 * 3600)
    if e.status ~= "cancelled" and now >= (e.start or 0) - 3600 and now <= fin + 3 * 3600 then
      n = n + 1
      local sc = math.abs(now - (e.start or 0)) / 60
      if inst.max and t.size ~= inst.max then sc = sc + 1000 end
      local st = E.Status(e, me)
      if st ~= "in" and st ~= "late" then sc = sc + 200 end
      for key in pairs(keys) do
        local s2 = E.Status(e, key)
        if s2 == "in" or s2 == "late" then sc = sc - 30 end
      end
      if not score or sc < score then best, score = e, sc end
    end
  end
  -- size does not fit: only when it is the only raid event right now
  if best and score >= 1000 - 30 * 40 and inst.max and R.TemplateOf(best).size ~= inst.max and n > 1 then return nil end
  return best
end

---------------------------------------------------------------------------
-- Damage meter (C_DamageMeter): read after a boss, out of combat
---------------------------------------------------------------------------
local function meterKinds()
  local D = Enum and Enum.DamageMeterType
  if not D then return {} end
  return { dmg = D.DamageDone, heal = D.HealingDone, deaths = D.Deaths, ints = D.Interrupts, av = D.AvoidableDamageTaken }
end
local loggedKeys = {}
local function keysOf(t)
  local k = {}
  for key, v in pairs(type(t) == "table" and t or {}) do k[#k + 1] = tostring(key) .. "=" .. (type(v) == "table" and "{}" or show(v)) end
  table.sort(k)
  return table.concat(k, ", "):sub(1, 400)
end
function RC.Session(boss)
  local DM = C_DamageMeter
  if not DM or not DM.GetAvailableCombatSessions then return nil, "no C_DamageMeter" end
  local ok, list = pcall(DM.GetAvailableCombatSessions)
  if not ok or type(list) ~= "table" then return nil, "sessions: " .. show(list) end
  if not loggedKeys.session and list[#list] then loggedKeys.session = true; RC.Log("meter session fields: %s", keysOf(list[#list])) end
  for i = #list, 1, -1 do
    local nm = val(list[i].name)
    if boss and type(nm) == "string" and nm:find(boss, 1, true) then return val(list[i].sessionID), "by name (" .. #list .. ")" end
  end
  local last = list[#list]
  return last and val(last.sessionID), "newest of " .. #list
end
function RC.Sources(sid, kind)
  local DM = C_DamageMeter
  if not (DM and DM.GetCombatSessionFromID and sid and kind) then return nil, "no session/type" end
  local ok, sess = pcall(DM.GetCombatSessionFromID, sid, kind)
  if not ok or type(sess) ~= "table" then return nil, "error " .. show(sess) end
  local src = sess.combatSources
  if secret(src) then return nil, "sources <secret>" end
  if type(src) ~= "table" then return nil, "no sources" end
  if not loggedKeys[kind] and src[1] then loggedKeys[kind] = true; RC.Log("meter source fields (type %s): %s", tostring(kind), keysOf(src[1])) end
  local out, hidden = {}, 0
  for _, x in ipairs(src) do
    local n, v, ps = val(x.name), val(x.totalAmount), val(x.amountPerSecond)
    if secret(x.totalAmount) or secret(x.name) then hidden = hidden + 1 end
    out[#out + 1] = { n = n and tostring(n):gsub("%-.*$", "") or nil, v = tonumber(v), ps = tonumber(ps) }
  end
  return out, hidden > 0 and (hidden .. " secret") or "ok"
end
local function top3(list, f)
  local t = {}
  for _, x in ipairs(list or {}) do if x.n and x.v then t[#t + 1] = x end end
  table.sort(t, function(a, b) return a.v > b.v end)
  local out = {}
  for i = 1, math.min(3, #t) do
    local per = (f and f > 0) and (t[i].v / f) or t[i].ps or 0
    out[i] = { t[i].n, math.floor(per + 0.5) }
  end
  return out
end
local function sum(list)
  local s, any = 0, false
  for _, x in ipairs(list or {}) do if x.v then s = s + x.v; any = true end end
  return any and s or nil
end

-- read the meter for a killed boss into rec; true when something was read
function RC.ReadMeter(run, rec)
  local sid, how = RC.Session(rec.n)
  RC.Log("meter %s: session %s (%s)", rec.n, show(sid), tostring(how))
  if not sid then return false end
  local K = meterKinds()
  local f = rec.f or 0
  local dmg, s1 = RC.Sources(sid, K.dmg)
  local heal, s2 = RC.Sources(sid, K.heal)
  local deaths, s3 = RC.Sources(sid, K.deaths)
  local ints, s4 = RC.Sources(sid, K.ints)
  local av, s5 = RC.Sources(sid, K.av)
  RC.Log("meter %s: damage %s · healing %s · deaths %s · interrupts %s · avoidable %s", rec.n, tostring(s1), tostring(s2), tostring(s3), tostring(s4), tostring(s5))
  rec.dmg = sum(dmg)
  if rec.dmg and f > 0 then rec.dps = math.floor(rec.dmg / f + 0.5) end
  rec.top = top3(dmg, f)
  rec.heal = top3(heal, f)
  rec.d = deaths and #deaths or nil
  rec.i = sum(ints)
  rec.av = sum(av)
  -- top dps over all bosses (local sums of every player)
  if dmg and f > 0 then
    run.pd = run.pd or {}
    run.ft = (run.ft or 0) + f
    for _, x in ipairs(dmg) do if x.n and x.v then run.pd[x.n] = (run.pd[x.n] or 0) + x.v end end
    local all = {}
    for n, v in pairs(run.pd) do all[#all + 1] = { n = n, v = v } end
    run.ta = top3(all, run.ft)
  end
  RC.Log("meter %s: raid dps %s · top %s · deaths %s", rec.n, show(rec.dps), rec.top[1] and (rec.top[1][1] .. " " .. rec.top[1][2]) or "-", show(rec.d))
  return rec.dmg ~= nil
end

---------------------------------------------------------------------------
-- Sending: one client per raid. Raid lead at once, assistants after 8-14 s,
-- the others after 20-35 s, each only if nobody of the raid sent it before.
---------------------------------------------------------------------------
local function busy()
  if IsEncounterInProgress then local ok, r = pcall(IsEncounterInProgress); if ok and r then return true end end
  return false
end
local function myDelay()
  if UnitIsGroupLeader and UnitIsGroupLeader("player") then return 0.5 end
  if UnitIsGroupAssistant and UnitIsGroupAssistant("player") then return 8 + math.random() * 6 end
  return 20 + math.random() * 15
end
function RC.Share(kind, data, key)
  if not API.CanSend() then return end
  local delay = myDelay()
  local function go()
    if RC.heard[key] then RC.Log("send %s skipped (sent by someone else)", key); return end
    if busy() then core.Schedule("raceSend" .. key, 5, go); return end
    API.Send("pve", kind, data)
    RC.heard[key] = true
    RC.Log("sent %s (%s)", kind, key)
  end
  core.Schedule("raceSend" .. key, delay, go)
end
local function pack(run)
  local b = {}
  for name, x in pairs(run.b) do
    b[name] = { n = x.n, id = x.id or name, p = x.p, k = x.k, f = x.f, a = x.a, t = x.t, dmg = x.dmg, dps = x.dps, top = x.top, heal = x.heal, d = x.d, i = x.i, av = x.av }
  end
  return { e = run.e, tpl = run.tpl, ws = run.ws, s = run.s, n = run.n, b = b, w = run.w, tr = run.tr, fin = run.fin, ta = run.ta, upd = run.upd, nick = run.nick }
end
RC.Pack = pack

local function touch(run, e)
  run.upd = U.Now()
  if RC.UpdateRecords then
    local new = RC.UpdateRecords(run)
    if new and #new > 0 and run.fin and RC.cur.eid == run.e and RC.Opt().toast then
      for _, k in ipairs(new) do if k == "time" then API.Alert(L.RACE_RECORD:format(RC.MMSS and RC.MMSS(run.fin - run.s) or ""), { sound = false, seconds = 5 }) end end
    end
  end
  if e then run.nick = RC.Nick(e); run.tpl = run.tpl or (R.TemplateOf(e) and R.TemplateOf(e).id) end
  if RC.UpdateOverlay then RC.UpdateOverlay() end
  API.Refresh()
end

---------------------------------------------------------------------------
-- Recording
---------------------------------------------------------------------------
local function myRun(make)
  local e = RC.MyEvent()
  if not e then return nil end
  local run = RC.Run(e.id, RC.WeekStart(e.start), make)
  if run then run.tpl = run.tpl or (R.TemplateOf(e) and R.TemplateOf(e).id) end
  return run, e
end
RC.MyRun = myRun

local noEventLogged
function RC.OnCombat()
  local inst = RC.Instance()
  if not inst then return end
  local run, e = myRun(true)
  if not run then
    if not noEventLogged then noEventLogged = true; RC.Log("combat in raid %s (max %s): no raid event of the guild found", show(inst.name), show(inst.max)) end
    return
  end
  RC.cur.eid = e.id
  if not run.s and U.Now() >= (e.start or 0) - 15 * 60 then
    run.s = U.Now()
    run.n = GetNumGroupMembers and GetNumGroupMembers() or nil
    RC.Log("raid start %s (%s, %s players, instance %s max %s)", RC.Nick(e), e.id, show(run.n), show(inst.name), show(inst.max))
    touch(run, e)
    RC.Share("RSTART", { e = run.e, ws = run.ws, s = run.s, n = run.n, tpl = run.tpl, nick = run.nick }, run.e .. "|s")
  end
end

-- addon message test: does a message to the guild get through in a boss fight?
local PING = "GEMRT"
local function ping(tag)
  local f = C_ChatInfo and C_ChatInfo.SendAddonMessage
  if not f then RC.Log("ping %s: no C_ChatInfo.SendAddonMessage", tag); return end
  local ok, res = pcall(f, PING, tag .. ":" .. U.Now(), "GUILD")
  RC.Log("ping %s sent: ok %s result %s (encounter %s)", tag, tostring(ok), show(res), tostring(busy()))
end

function RC.OnEncounterStart(id, name, diff, size)
  RC.Log("ENCOUNTER_START id %s name %s difficulty %s size %s", show(id), show(name), show(diff), show(size))
  name = val(name)
  if not name then return end
  local key = val(id) and tostring(val(id)) or name
  local run, e = myRun(true)
  RC.cur.enc = { name = name, key = key, pull = U.Now(), gt = GetTime() }
  if not run then return end
  RC.cur.eid = e.id
  if not run.s then run.s = U.Now(); run.n = GetNumGroupMembers and GetNumGroupMembers() or nil end
  run.tr[key] = (run.tr[key] or 0) + 1
  touch(run, e)
  ping("start")
  -- test: does the meter give values while the fight is on?
  core.Schedule("raceInFight", 20, function()
    if not RC.cur.enc then return end
    local sid, how = RC.Session(name)
    local K = meterKinds()
    local list, st = RC.Sources(sid, K.dmg)
    RC.Log("meter during the fight (20 s): session %s (%s), damage %s, %s sources", show(sid), tostring(how), tostring(st), list and #list or 0)
  end)
end

local function readLater(run, e, rec, tries)
  core.Schedule("raceRead", 2, function()
    if (InCombatLockdown and InCombatLockdown()) and tries < 30 then readLater(run, e, rec, tries + 1); return end
    local ok, err = pcall(RC.ReadMeter, run, rec)
    if not ok then RC.Log("meter error: %s", tostring(err)) end
    touch(run, e)
    if RC.Toast then RC.Toast(e, run, rec) end
    RC.Share("RBOSS", { e = run.e, ws = run.ws, s = run.s, n = run.n, tpl = run.tpl, nick = run.nick, b = pack(run).b[rec.id], w = run.w, ta = run.ta }, run.e .. "|" .. rec.id)
    local t = R.TPL[run.tpl or ""]
    if t and killed(run) >= #t.bosses and not run.fin then
      run.fin = rec.k
      RC.Log("raid finished %s in %ds", run.e, run.fin - (run.s or run.fin))
      RC.Share("REND", { e = run.e, ws = run.ws, fin = run.fin }, run.e .. "|end")
    end
  end)
end

function RC.OnEncounterEnd(id, name, diff, size, success)
  RC.Log("ENCOUNTER_END id %s name %s difficulty %s size %s success %s", show(id), show(name), show(diff), show(size), show(success))
  local enc = RC.cur.enc
  RC.cur.enc = nil
  name = val(name) or (enc and enc.name)
  if not name then return end
  local key = (enc and enc.key) or (val(id) and tostring(val(id))) or name
  ping("end")
  local run, e = myRun(true)
  if not run then return end
  local now = U.Now()
  local pull = enc and enc.pull or now
  local ok = val(success)
  if ok == 1 or ok == true then
    local prev = lastKill(run) or run.s or pull
    local rec = { n = name, id = key, p = pull, k = now, f = enc and math.max(1, math.floor(GetTime() - enc.gt + 0.5)) or (now - pull), a = math.max(0, pull - prev), t = run.tr[key] or 1 }
    run.b[key] = rec
    touch(run, e)
    readLater(run, e, rec, 0)
  else
    run.w = (run.w or 0) + 1
    touch(run, e)
    RC.Share("RWIPE", { e = run.e, ws = run.ws, w = run.w, tr = run.tr }, run.e .. "|w" .. run.w)
  end
end

---------------------------------------------------------------------------
-- Messages
---------------------------------------------------------------------------
local function runFrom(data)
  if type(data) ~= "table" or type(data.e) ~= "string" then return nil end
  local ws = tonumber(data.ws)
  if not ws then return nil end
  return RC.Run(data.e, ws, true)
end
local function meta(run, data)
  if tonumber(data.s) then run.s = tonumber(data.s) end
  if tonumber(data.n) then run.n = tonumber(data.n) end
  if type(data.tpl) == "string" and R.TPL[data.tpl] then run.tpl = data.tpl end
  if type(data.nick) == "string" then run.nick = trimName(data.nick) end
end
local function cleanRec(x, name)
  if type(x) ~= "table" then return nil end
  local function list(l)
    local out = {}
    for i = 1, 3 do local y = type(l) == "table" and l[i]; if type(y) == "table" then out[#out + 1] = { tostring(y[1] or "?"):sub(1, 24), tonumber(y[2]) or 0 } end end
    return out
  end
  return { n = tostring(x.n or name):sub(1, 60), id = name, p = tonumber(x.p), k = tonumber(x.k), f = tonumber(x.f), a = tonumber(x.a), t = tonumber(x.t), dmg = tonumber(x.dmg), dps = tonumber(x.dps),
    top = list(x.top), heal = list(x.heal), d = tonumber(x.d), i = tonumber(x.i), av = tonumber(x.av) }
end

API.Listen("pve", "RSTART", function(data, from)
  local run = runFrom(data); if not run then return end
  RC.heard[data.e .. "|s"] = true
  meta(run, data)
  RC.Log("heard RSTART %s from %s", data.e, tostring(from))
  touch(run)
end)
API.Listen("pve", "RBOSS", function(data, from)
  local run = runFrom(data); if not run or type(data.b) ~= "table" then return end
  local name = tostring(data.b.id or data.b.n or ""):sub(1, 60)
  if name == "" then return end
  RC.heard[data.e .. "|" .. name] = true
  meta(run, data)
  local rec = cleanRec(data.b, name)
  rec.n = tostring(data.b.n or name):sub(1, 60)
  -- keep the own reading when the sender's has no meter values
  local mine = run.b[name]
  if not (mine and mine.dmg and not rec.dmg) then run.b[name] = rec end
  if tonumber(data.w) then run.w = math.max(run.w or 0, tonumber(data.w)) end
  if type(data.ta) == "table" then run.ta = cleanRec({ top = data.ta }, "").top end
  RC.Log("heard RBOSS %s %s from %s", data.e, name, tostring(from))
  touch(run)
  if RC.Toast then RC.Toast(E.Get(data.e), run, run.b[name], true) end
end)
API.Listen("pve", "RWIPE", function(data)
  local run = runFrom(data); if not run then return end
  RC.heard[data.e .. "|w" .. tostring(data.w)] = true
  run.w = math.max(run.w or 0, tonumber(data.w) or 0)
  if type(data.tr) == "table" then for k, v in pairs(data.tr) do if type(k) == "string" and tonumber(v) then run.tr[k] = math.max(run.tr[k] or 0, tonumber(v)) end end end
  touch(run)
end)
API.Listen("pve", "REND", function(data)
  local run = runFrom(data); if not run then return end
  RC.heard[data.e .. "|end"] = true
  run.fin = tonumber(data.fin) or run.fin
  touch(run)
end)
API.Listen("pve", "RRESET", function(data)
  local run = runFrom(data); if not run then return end
  run.s, run.b, run.tr, run.w, run.fin, run.ta, run.pd, run.ft = nil, {}, {}, 0, nil, nil, nil, nil
  RC.Log("heard RRESET %s", data.e)
  touch(run)
end)
API.Listen("pve", "RREADY", function(data, from)
  local run = runFrom(data); if not run then return end
  run.rd = { r = data.r and true or false, bm = tostring(data.bm or "-"):sub(1, 12), by = tostring(from or ""):sub(1, 30), t = U.Now() }
  touch(run)
end)

-- catching up: who logs in later asks for the week (and the best run of the week before)
function RC.Ask()
  if not API.CanSend() then return end
  API.Send("pve", "RASK", { ws = RC.WeekStart() })
end
local lastSum = {}
API.Listen("pve", "RASK", function(data)
  local ws = tonumber(type(data) == "table" and data.ws)
  if not ws then return end
  local wk = RC.Store()[ws]
  if not wk or not next(wk) then return end
  local n = 0
  for _ in pairs(wk) do n = n + 1 end
  core.Schedule("raceSum", 3 + math.random() * 10, function()
    if (lastSum[ws] or 0) >= n and (lastSum.at or 0) > U.Now() - 60 then return end
    local runs = {}
    for _, run in pairs(wk) do runs[#runs + 1] = pack(run) end
    local prev = {}
    for _, t in ipairs(R.TEMPLATES) do local b = RC.Best(t.id, ws - WEEK); if b then prev[#prev + 1] = pack(b) end end
    local recs = {}
    for _, t in ipairs(R.TEMPLATES) do recs[t.id] = RC.Records(t.id) end
    API.Send("pve", "RSUM", { ws = ws, runs = runs, prev = prev, rec = recs })
  end)
end)
local function merge(x)
  if type(x) ~= "table" or type(x.e) ~= "string" or not tonumber(x.ws) then return end
  local run = RC.Run(x.e, tonumber(x.ws), true)
  if (run.upd or 0) > (tonumber(x.upd) or 0) then return end
  meta(run, x)
  for name, rec in pairs(type(x.b) == "table" and x.b or {}) do
    if type(name) == "string" then run.b[name:sub(1, 60)] = cleanRec(rec, name:sub(1, 60)) end
  end
  run.w = tonumber(x.w) or run.w
  run.fin = tonumber(x.fin) or run.fin
  if type(x.tr) == "table" then for k, v in pairs(x.tr) do if type(k) == "string" and tonumber(v) then run.tr[k] = tonumber(v) end end end
  if type(x.ta) == "table" then run.ta = cleanRec({ top = x.ta }, "").top end
  run.upd = tonumber(x.upd) or run.upd
end
API.Listen("pve", "RSUM", function(data)
  if type(data) ~= "table" or not tonumber(data.ws) then return end
  local n = 0
  for _, x in ipairs(type(data.runs) == "table" and data.runs or {}) do merge(x); n = n + 1 end
  for _, x in ipairs(type(data.prev) == "table" and data.prev or {}) do merge(x) end
  for tplId, x in pairs(type(data.rec) == "table" and data.rec or {}) do if RC.MergeRecords then RC.MergeRecords(tplId, x) end end
  lastSum[tonumber(data.ws)] = math.max(lastSum[tonumber(data.ws)] or 0, n); lastSum.at = U.Now()
  if RC.UpdateOverlay then RC.UpdateOverlay() end
  API.Refresh()
end)

---------------------------------------------------------------------------
-- Pull for all raids: each raid's lead starts the usual pull timer
---------------------------------------------------------------------------
local function loaded(n)
  local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  if not f then return false end
  local ok, r = pcall(f, n)
  return ok and r and true or false
end
function RC.BossMod()
  local t = {}
  if loaded("DBM-Core") then t[#t + 1] = "DBM" end
  if loaded("BigWigs_Core") or loaded("BigWigs") then t[#t + 1] = "BigWigs" end
  return #t > 0 and table.concat(t, "+") or nil
end
-- the handler of the /pull slash command (DBM, BigWigs or another addon)
local function pullSlash()
  for k, v in pairs(_G) do
    if type(k) == "string" and type(v) == "string" and v:lower() == "/pull" then
      local key = k:match("^SLASH_(.-)%d+$")
      if key and SlashCmdList and SlashCmdList[key] then return SlashCmdList[key], key end
    end
  end
end
RC.PullSlash = pullSlash
function RC.Countdown(sec)
  sec = math.max(0, math.min(60, tonumber(sec) or 10))
  if C_PartyInfo and C_PartyInfo.DoCountdown then
    local ok, err = pcall(C_PartyInfo.DoCountdown, sec)
    RC.Log("countdown C_PartyInfo.DoCountdown(%d): ok %s %s", sec, tostring(ok), show(err))
    if ok then return "blizzard" end
  end
  local fn, key = pullSlash()
  if fn then
    local ok, err = pcall(fn, tostring(sec))
    RC.Log("countdown /pull %d via %s: ok %s %s", sec, tostring(key), tostring(ok), show(err))
    if ok then return key end
  end
  RC.Log("countdown %d: no way to start it", sec)
  return nil
end

local function raidLeadKey()
  if not (GetRaidRosterInfo and GetNumGroupMembers) then return nil end
  for i = 1, GetNumGroupMembers() do
    local ok, name, rank = pcall(GetRaidRosterInfo, i)
    if ok and val(rank) == 2 and val(name) then return G.Resolve(val(name)) end
  end
end
local function leadHasAddon()
  local key = raidLeadKey()
  local st = key and R.Store().state[key]
  return st and (U.Now() - (st.t or 0)) < 3 * 86400
end
function RC.IsTrigger()
  if UnitIsGroupLeader and UnitIsGroupLeader("player") then return true end
  if UnitIsGroupAssistant and UnitIsGroupAssistant("player") and not leadHasAddon() then return true end
  return false
end
function RC.OnPull(data)
  if type(data) ~= "table" then return end
  local e = RC.MyEvent()
  local t = e and R.TemplateOf(e)
  if not e or not t or t.id ~= data.tpl or RC.WeekStart(e.start) ~= tonumber(data.ws) then
    RC.Log("pull for %s: not for my raid (%s)", tostring(data.tpl), e and e.id or "no raid event")
    return
  end
  if not RC.IsTrigger() then RC.Log("pull for %s: my raid lead starts it", tostring(data.tpl)); return end
  local s = tonumber(data.s) or 10
  local delay = math.max(0, (tonumber(data.at) or U.Now()) - U.Now())
  RC.Log("pull %ds for all %s raids in %ds", s, tostring(data.tpl), delay)
  core.Schedule("racePull", delay, function() RC.Countdown(s) end)
end
API.Listen("pve", "RPULL", function(data) RC.OnPull(data) end)
if core.Comm and core.Comm.URGENT then core.Comm.URGENT["pve:RPULL"] = true end
function RC.PullAll(e, sec)
  if not R.CanEdit(e) then return false end
  local t = R.TemplateOf(e)
  local data = { at = U.Now() + (sec == 0 and 0 or 2), s = sec, tpl = t and t.id, ws = RC.WeekStart(e.start), e = e.id }
  API.Send("pve", "RPULL", data)
  RC.OnPull(data)
  return true
end
function RC.SetReady(e, on)
  local run = RC.Run(e.id, RC.WeekStart(e.start), true)
  run.tpl = run.tpl or (R.TemplateOf(e) and R.TemplateOf(e).id)
  run.rd = { r = on and true or false, bm = RC.BossMod() or "-", by = G.MyKey(), t = U.Now() }
  API.Send("pve", "RREADY", { e = e.id, ws = run.ws, r = on, bm = run.rd.bm })
  touch(run, e)
end
function RC.ResetStart(e)
  if not R.CanEdit(e) then return end
  local run = RC.Run(e.id, RC.WeekStart(e.start), true)
  run.s, run.b, run.tr, run.w, run.fin, run.ta, run.pd, run.ft = nil, {}, {}, 0, nil, nil, nil, nil
  API.Send("pve", "RRESET", { e = e.id, ws = run.ws })
  RC.Log("start reset %s", e.id)
  touch(run, e)
end

---------------------------------------------------------------------------
-- Guild settings (raid settings > Race): what the first raid of a week sees,
-- what "best raid" means, GP for the winner of a week, suggestions
---------------------------------------------------------------------------
function RC.Rules()
  local pr = core.Profile.Get()
  local r = pr.pve and pr.pve.race or {}
  return { first = r.first == "none" and "none" or "best", best = r.best == "dps" and "dps" or "time",
    gp = math.max(0, math.floor(tonumber(r.gp) or 0)), suggest = r.suggest ~= false }
end
function RC.SetRule(key, v)
  core.Profile.Update(function(pr) pr.pve = pr.pve or {}; pr.pve.race = pr.pve.race or {}; pr.pve.race[key] = v end)
end

-- the better of two runs by the guild's rule (finished runs first)
local function better(a, b, rule)
  if not b then return true end
  if (a.fin ~= nil) ~= (b.fin ~= nil) then return a.fin ~= nil end
  if rule == "dps" then
    local x, y = RC.Stats(a).allDps or 0, RC.Stats(b).allDps or 0
    if x ~= y then return x > y end
  end
  if a.fin and b.fin then return (a.fin - a.s) < (b.fin - b.s) end
  local ka, kb = killed(a), killed(b)
  if ka ~= kb then return ka > kb end
  local la, lb = lastKill(a), lastKill(b)
  return (la or 0) - (a.s or 0) < (lb or 0) - (b.s or 0)
end
-- best run of a template in a week by the guild's rule (finished only unless any)
function RC.Best(tplId, ws, but, any)
  local best
  local rule = RC.Rules().best
  for eid, run in pairs(RC.Store()[ws] or {}) do
    if eid ~= but and run.tpl == tplId and run.s and (run.fin or any) and killed(run) > 0 then
      if better(run, best, rule) then best = run end
    end
  end
  return best
end
-- the ghost of the first raid of a week
function RC.Ghost(e)
  local t = R.TemplateOf(e)
  if not t or RC.Rules().first == "none" then return nil end
  return RC.Best(t.id, RC.WeekStart(e.start) - WEEK)
end

-- records of the guild per template: fastest raid, raid dps over all bosses,
-- best raid dps at one boss, best player dps at one boss
function RC.Records(tplId)
  local s = R.Store()
  s.raceRec = s.raceRec or {}
  s.raceRec[tplId] = s.raceRec[tplId] or {}
  return s.raceRec[tplId]
end
local function setRec(rec, key, v, info, lower)
  local cur = rec[key]
  if not v then return false end
  if cur and ((lower and v >= cur.v) or (not lower and v <= cur.v)) then return false end
  info.v = v
  rec[key] = info
  return true
end
function RC.UpdateRecords(run)
  if not (run and run.tpl and run.s) then return end
  local rec = RC.Records(run.tpl)
  local st = RC.Stats(run)
  local base = { nick = run.nick or "?", ts = run.s, e = run.e }
  local new = {}
  if run.fin then
    local t = R.TPL[run.tpl]
    if t and killed(run) >= #t.bosses and setRec(rec, "time", run.fin - run.s, U.Copy(base), true) then new[#new + 1] = "time" end
  end
  if setRec(rec, "all", st.allDps and math.floor(st.allDps) or nil, U.Copy(base)) then new[#new + 1] = "all" end
  if setRec(rec, "boss", st.bestDps, U.Copy(base)) then new[#new + 1] = "boss" end
  if st.topOne then
    local info = U.Copy(base); info.who = st.topOne[1]
    if setRec(rec, "top", st.topOne[2], info) then new[#new + 1] = "top" end
  end
  return new
end
local function mergeRecords(tplId, x)
  if type(x) ~= "table" or not R.TPL[tplId] then return end
  local rec = RC.Records(tplId)
  for key, lower in pairs({ time = true, all = false, boss = false, top = false }) do
    local y = x[key]
    if type(y) == "table" and tonumber(y.v) then
      setRec(rec, key, tonumber(y.v), { nick = tostring(y.nick or "?"):sub(1, 24), ts = tonumber(y.ts), e = tostring(y.e or ""):sub(1, 40), who = y.who and tostring(y.who):sub(1, 24) or nil }, lower)
    end
  end
end
RC.MergeRecords = mergeRecords

-- suggestions to the raid leads: two or more raids of one raid in an ID week
function RC.CheckSuggest()
  if not R.CanCreate() or not RC.Rules().suggest then return end
  local ws0 = RC.WeekStart()
  for _, t in ipairs(R.TEMPLATES) do
    for _, ws in ipairs({ ws0, ws0 + WEEK }) do
      local list = {}
      for _, e in ipairs(R.RaidEvents(true)) do
        if R.TemplateOf(e) == t and RC.WeekStart(e.start) == ws then list[#list + 1] = e end
      end
      local key = "racesug:" .. t.id .. ":" .. ws
      if #list >= 2 then
        table.sort(list, function(a, b) return (a.start or 0) < (b.start or 0) end)
        local live = false
        for i = 2, #list do if math.abs((list[i].start or 0) - (list[i - 1].start or 0)) <= RC.LIVE_WINDOW then live = true end end
        API.AddNotice({ key = key, group = L.TAB_RAIDS,
          text = L.RACE_SUGGEST:format(#list, R.TplName(t), live and L.RACE_SUG_LIVE or L.RACE_SUG_CHAL),
          open = function() if R.V then R.V.sel = list[1].id end; API.Open("raidrace") end })
      else
        API.RemoveNotice(key)
      end
    end
  end
end
core.On("EVENT_UPDATED", function(e) if R.IsRaid(e) then core.Schedule("raceSuggest", 3, RC.CheckSuggest) end end)

-- GP for the winner of a week (guild master's client, once per week and raid)
local function awarded(ws, tplId)
  local tag = ws .. "|" .. tplId
  for _ in pairs(API.GetEntries(function(x) return x.why == "race_win" and x.rw == tag end)) do return true end
  return false
end
function RC.Winner(tplId, ws)
  local n = 0
  for _, run in pairs(RC.Store()[ws] or {}) do if run.tpl == tplId and run.s then n = n + 1 end end
  if n < 2 then return nil end
  return RC.Best(tplId, ws)
end
function RC.AwardWeek()
  local gp = RC.Rules().gp
  if gp <= 0 or not G.IsLeader() then return end
  local cur = RC.WeekStart()
  for ws, wk in pairs(RC.Store()) do
    if tonumber(ws) and tonumber(ws) < cur and tonumber(ws) >= cur - 3 * WEEK then
      for _, t in ipairs(R.TEMPLATES) do
        local win = RC.Winner(t.id, ws)
        local e = win and E.Get(win.e)
        if e and not awarded(ws, t.id) then
          local who = {}
          if e.attended and next(e.attended) then for key in pairs(e.attended) do who[#who + 1] = key end
          else for _, su in ipairs(E.SignupList(e)) do if su.st == "in" or su.st == "late" then who[#who + 1] = su.key end end end
          local live = false
          for _, x in ipairs(RC.Rivals(e)) do if x.live then live = true end end
          for _, key in ipairs(who) do
            core.Points.Add(key, "event", gp, "race_win", e.id, nil, { rw = ws .. "|" .. t.id, nick = RC.Nick(e), tpl = t.id, live = live or nil })
          end
          RC.Log("week %s %s: winner %s, %d GP to %d players", date("%m-%d", ws), t.id, RC.Nick(e), gp, #who)
        end
      end
    end
  end
end

---------------------------------------------------------------------------
-- Game events
---------------------------------------------------------------------------
local f = CreateFrame("Frame")
local wanted = { "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
  "ENCOUNTER_START", "ENCOUNTER_END", "START_PLAYER_COUNTDOWN", "CANCEL_PLAYER_COUNTDOWN", "CHAT_MSG_ADDON" }
RC.registered = {}
for _, ev in ipairs(wanted) do
  local ok = pcall(f.RegisterEvent, f, ev)
  RC.registered[ev] = ok
end
if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PING) end
local wasInRaid, sawBoss, asked = false, false, false
f:SetScript("OnEvent", function(_, ev, a1, a2, a3, a4, a5)
  if ev == "PLAYER_REGEN_DISABLED" then
    if RC.Instance() then wasInRaid = true end
    RC.OnCombat()
    if RC.Dim then RC.Dim(true) end
  elseif ev == "PLAYER_REGEN_ENABLED" then
    if RC.Dim then RC.Dim(false) end
  elseif ev == "ENCOUNTER_START" then
    sawBoss = true
    if RC.Instance() then wasInRaid = true end
    RC.OnEncounterStart(a1, a2, a3, a4)
  elseif ev == "ENCOUNTER_END" then
    RC.OnEncounterEnd(a1, a2, a3, a4, a5)
  elseif ev == "START_PLAYER_COUNTDOWN" or ev == "CANCEL_PLAYER_COUNTDOWN" then
    RC.Log("%s by %s time %s total %s", ev, show(a1), show(a2), show(a3))
  elseif ev == "CHAT_MSG_ADDON" then
    if a1 == PING then RC.Log("ping received: %s from %s via %s (encounter %s)", show(a2), show(a4), show(a3), tostring(busy())) end
  else
    local inst = RC.Instance()
    if inst and not wasInRaid then
      RC.Log("entered raid %s (max %s, id %s, %s) · event %s", show(inst.name), show(inst.max), show(inst.id), show(inst.diff), (RC.MyEvent() or {}).id or "none")
      RC.Prune()
      core.Schedule("raceAsk", 4, RC.Ask)
    elseif not inst and wasInRaid then
      RC.Log("left the raid")
      RC.cur.eid = nil
      if sawBoss and RC.AskForReport then RC.AskForReport() end
    end
    wasInRaid = inst and true or false
    if ev == "PLAYER_ENTERING_WORLD" and not asked then
      asked = true
      core.Schedule("raceAskLogin", 25, RC.Ask)
      core.Schedule("raceLogin", 60, function() RC.CheckSuggest(); RC.AwardWeek() end)
    end
    if RC.UpdateOverlay then core.Schedule("raceOverlay", 1, RC.UpdateOverlay) end
  end
end)

---------------------------------------------------------------------------
-- /gem raidtest: the report for GitHub
---------------------------------------------------------------------------
local function fnList(t)
  local n = {}
  for k, v in pairs(type(t) == "table" and t or {}) do if type(v) == "function" then n[#n + 1] = k end end
  table.sort(n)
  return #n > 0 and table.concat(n, ", ") or "none"
end
function RC.ClientLines()
  local out = {}
  local function add(k, v) out[#out + 1] = k .. ": " .. tostring(v) end
  local build = GetBuildInfo and { pcall(GetBuildInfo) } or {}
  add("game", table.concat({ tostring(build[2]), tostring(build[3]), tostring(build[5]) }, " · "))
  add("addon", tostring(core.VERSION) .. " · locale " .. tostring(GetLocale and GetLocale()))
  add("boss mod", RC.BossMod() or "none")
  local _, key = pullSlash()
  add("/pull handled by", key or "nobody")
  add("C_PartyInfo.DoCountdown", (C_PartyInfo and C_PartyInfo.DoCountdown) and "yes" or "no")
  add("C_DamageMeter", C_DamageMeter and fnList(C_DamageMeter) or "missing")
  local D = Enum and Enum.DamageMeterType
  if D then
    local k = {}
    for name, v in pairs(D) do k[#k + 1] = name .. "=" .. tostring(v) end
    table.sort(k)
    add("Enum.DamageMeterType", table.concat(k, ", "))
  else
    add("Enum.DamageMeterType", "missing")
  end
  add("IsEncounterInProgress", IsEncounterInProgress and "yes" or "no")
  add("weekly reset in", (C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset) and show(select(2, pcall(C_DateAndTime.GetSecondsUntilWeeklyReset))) or "no API")
  local ev = {}
  for _, name in ipairs(wanted) do ev[#ev + 1] = name .. (RC.registered[name] and "" or " (FAILED)") end
  add("events", table.concat(ev, ", "))
  local inst = RC.Instance()
  add("instance", inst and (show(inst.name) .. " max " .. show(inst.max) .. " id " .. show(inst.id)) or "not in a raid")
  return out
end
function RC.RunLines()
  local out = {}
  local ws = RC.WeekStart()
  for _, w in ipairs({ ws, ws - WEEK }) do
    for eid, run in pairs(RC.Store()[w] or {}) do
      local st = RC.Stats(run)
      out[#out + 1] = ("%s %s %s %s · start %s · %d bosses · %d wipes · fin %s · raid dps all %s"):format(date("%m-%d", w), tostring(run.tpl), eid, tostring(run.nick),
        run.s and date("%H:%M:%S", run.s) or "-", st.bosses, run.w or 0, run.fin and date("%H:%M:%S", run.fin) or "-", st.allDps and math.floor(st.allDps) or "-")
      for name, x in pairs(run.b) do
        out[#out + 1] = ("   %s: pull %s fight %ss approach %ss tries %s dps %s deaths %s ints %s avoid %s top %s"):format(name, x.p and date("%H:%M:%S", x.p) or "-",
          tostring(x.f), tostring(x.a), tostring(x.t), tostring(x.dps), tostring(x.d), tostring(x.i), tostring(x.av), x.top and x.top[1] and (x.top[1][1] .. " " .. x.top[1][2]) or "-")
      end
    end
  end
  return out
end
function RC.Report()
  local t = {}
  t[#t + 1] = L.RACE_TEST_HOW:format(RC.GITHUB)
  t[#t + 1] = ""
  t[#t + 1] = "=== GuildEventManager raid test (Raid vs Raid beta) · " .. date("%Y-%m-%d %H:%M") .. " ==="
  t[#t + 1] = "--- client ---"
  for _, l in ipairs(RC.ClientLines()) do t[#t + 1] = l end
  t[#t + 1] = "--- runs ---"
  for _, l in ipairs(RC.RunLines()) do t[#t + 1] = l end
  t[#t + 1] = "--- log ---"
  for _, l in ipairs(tlog().lines) do t[#t + 1] = l end
  return table.concat(t, "\n")
end
function RC.ShowReport()
  if R.ShowText then R.ShowText(L.RACE_TEST_TITLE, RC.Report(), { url = RC.GITHUB, urlLabel = L.RACE_URL_LABEL, hint = L.RACE_URL_HINT }) end
  U.Print(L.RACE_TEST_PRINT:format(RC.GITHUB))
end
function RC.AskForReport()
  local t = tlog()
  local today = date("%Y-%m-%d")
  if t.asked == today then return end
  t.asked = today
  API.AddNotice({ key = "raidtest", group = L.TAB_RAIDS, text = L.RACE_TEST_NOTICE, open = function() RC.ShowReport() end })
  U.Print(L.RACE_TEST_THANKS)
end

API.AddCommand("raidtest", function(arg)
  arg = (arg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if arg == "clear" then tlog().lines = {}; U.Print(L.RACE_TEST_CLEARED); return end
  if arg == "pull" then
    if not RC.IsTrigger() then U.Print(L.RACE_PULL_NEED_LEAD); return end
    RC.Log("test pull (5 s) by /gem raidtest pull")
    local how = RC.Countdown(5)
    U.Print(L.RACE_TEST_PULLED:format(tostring(how or "-")))
    return
  end
  RC.ShowReport()
end)
API.AddExport("Raid test", function()
  local out = RC.ClientLines()
  for _, l in ipairs(RC.RunLines()) do out[#out + 1] = l end
  local lines = tlog().lines
  for i = math.max(1, #lines - 150), #lines do out[#out + 1] = lines[i] end
  return out
end)
