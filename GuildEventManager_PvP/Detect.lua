local ADDON, P = ...
-- Open world kills and blood debts.
-- The Forever client runs on the Midnight engine: the combat log
-- (COMBAT_LOG_EVENT_UNFILTERED) is closed to addons, and even registering
-- for it is blocked. So this module uses what addons may still read:
-- * kills: the honorable-kill counter (PLAYER_PVP_KILLS_CHANGED with
--   GetPVPSessionStats) plus the honor chat line for the victim's name
-- * own death: PLAYER_DEAD, and the enemy player who last targeted us
--   (nameplates) or whom we last had as target during the fight
local core = P.core
if not core then return end
local U, G, T, Pts = core.U, core.Guild, core.Theme, core.Points
local L = P.L

local lastEnemy           -- { name, level, t } enemy player seen during the fight
local lastDeath = 0
local lastHK = nil        -- session honorable kills at the last check
local honorLines = {}     -- victim names from the honor chat line { name, t }
local readAt = nil        -- 1.4.x: GetTime() of the last successful read of the kill counter
-- 1.4.x: battleground kills are often counted only after leaving the battleground
-- (the counter is hidden in combat). They must not become open-world kills of the
-- zone outside (Alterac Valley -> Alterac Mountains). instKind: where we were at
-- the last look; bgFlush: kills still to count belong to that battleground.
local instKind, bgFlush = nil, nil
-- 1.4.1: in dungeons and raids there are no enemy players: the health and damage
-- paths of the enemy detection stay idle there (battlegrounds and arenas keep them)
local pveInst = false
local function curKind()
  local ok, inst, k = pcall(IsInInstance)
  if not ok or not inst then return "none" end
  return k or "unknown"
end
local reminded = {}       -- debt id -> GetTime() of the last reminder

-- guild members in the own group or raid, oneself included (0.9, "Shoulder to Shoulder")
function P.GuildInGroup()
  local n = 1
  local raid = IsInRaid and IsInRaid()
  local count = (GetNumGroupMembers and GetNumGroupMembers()) or 0
  if count <= 1 then return nil end
  for i = 1, count do
    local unit = raid and ("raid" .. i) or (i < count and ("party" .. i) or nil)
    if unit and not (UnitIsUnit and UnitIsUnit(unit, "player")) then
      if U.UnitTrue(UnitIsInMyGuild, unit) then n = n + 1 end
    end
  end
  return n
end

local secret = U.IsSecret

local function unitName(unit)
  local n, second = U.UnitNames(unit)
  if not n then return nil end
  if second and second ~= "" then return n .. " " .. second end
  return n
end

-- (unit queries can return secret values in battlegrounds: U.UnitTrue/UnitVal)
local function isEnemyPlayer(unit)
  if not U.UnitTrue(UnitExists, unit) or not U.UnitTrue(UnitIsPlayer, unit) then return false end
  local f = U.UnitVal(UnitFactionGroup, unit)
  if not f then return U.UnitTrue(UnitIsEnemy, "player", unit) end
  local mine = U.UnitVal(UnitFactionGroup, "player")
  return f ~= mine and (f == "Horde" or f == "Alliance")
end

local function key(name) return name and tostring(name):lower():gsub("[%-%s]+", " ") or nil end
P.IsEnemyPlayer, P.UnitNameOf, P.NameKey = isEnemyPlayer, unitName, key

---------------------------------------------------------------------------
-- Debts (by name: GUIDs of enemies are not readable without the combat log)
---------------------------------------------------------------------------
-- 1.0.1: is there any open debt? (no list; for the per-event check in combat)
function P.HasOpenDebt()
  local now = U.Now()
  local maxAge = (P.Rules().debtDays or 7) * 86400
  for _, d in ipairs(P.Char().debts) do
    if d.state == "open" and now - d.t <= maxAge then return true end
  end
  return false
end

function P.OpenDebts()
  local list, now = {}, U.Now()
  local maxAge = (P.Rules().debtDays or 7) * 86400
  for _, d in ipairs(P.Char().debts) do
    if d.state == "open" and now - d.t > maxAge then d.state = "expired" end
    if d.state == "open" then list[#list + 1] = d end
  end
  return list
end

local function addDebt(name)
  local c = P.Char()
  for _, d in ipairs(c.debts) do
    if d.state == "open" and key(d.name) == key(name) then
      d.t = U.Now(); d.zone = GetZoneText and GetZoneText() or d.zone
      return d
    end
  end
  local d = { id = U.NewId(), name = name, t = U.Now(), zone = GetZoneText and GetZoneText() or "", state = "open" }
  table.insert(c.debts, 1, d)
  while #c.debts > 50 do table.remove(c.debts) end
  return d
end

-- 1.4: who killed us. The enemy seen last (lastEnemy) is only a guess: with
-- several enemies around, another one may have dealt the killing blow. The
-- game's death recap names the source of the killing blow; it is readable a
-- few seconds after the death (out of combat). So the blood debt waits for the
-- recap (up to 20 s) and only falls back to the last seen enemy when the recap
-- cannot be read. A killing blow by an NPC gives no debt.
local recent = {}   -- enemies seen in the last minute: [key] = { name, t }
local function noteRecent(name) recent[key(name)] = { name = name, t = GetTime() } end
P.NoteRecentEnemy = noteRecent

local function commitDeath(name, src)
  if P.Off() then return end   -- 1.4.3: no blood debts when not taking part
  if not name then core.Fire("PVP_DEATH", nil); return end
  local d = addDebt(name)
  d.src = src
  U.Print(L.PVP_DEBT_NEW:format(T.Word("DEBT"), d.name, P.Rules().debtDays)
    .. (src == "seen" and ("  " .. L.PVP_DEBT_GUESS) or ""))
  core.Fire("PVP_DEATH", name)
  core.Fire("PVP_DEBT_NEW", d)
  if core.UI then core.UI.Refresh() end
end

-- the recap (or its absence) decides; r = result of P.ReadDeathRecap or nil
function P.ResolveDeath(r)
  local pd = P.pendingDeath
  if not pd then return end
  if r and r.killer then
    local k = key(r.killer)
    local isPlayer = r.killerPlayer
    if isPlayer == nil then
      -- GUID not readable: a player we saw in this fight, else most likely an NPC
      local seen = recent[k]
      isPlayer = (pd.cand and key(pd.cand) == k) or (seen and GetTime() - seen.t < 60) or false
    end
    P.pendingDeath = nil
    pd.result = isPlayer and "recap" or "npc"
    P.lastDeathDiag = { at = date("%H:%M:%S"), cand = pd.cand, killer = r.killer, player = isPlayer }
    commitDeath(isPlayer and ((recent[k] and recent[k].name) or r.killer) or nil, "recap")
    return
  end
  if not r or r.final then
    P.pendingDeath = nil
    P.lastDeathDiag = { at = date("%H:%M:%S"), cand = pd.cand, killer = nil }
    commitDeath(pd.cand, "seen")
  end
end

function P.OnDeath()
  if GetTime() - lastDeath < 5 then return end
  lastDeath = GetTime()
  if not P.OpenWorld() or not G.IsActivated() then return end
  local cand
  if lastEnemy and GetTime() - lastEnemy.t < 20 then cand = lastEnemy.name end
  lastEnemy = nil
  P.pendingDeath = { cand = cand, at = GetTime() }
  -- no recap within 20 s: the last seen enemy (if any)
  core.Schedule("gemPvpDeathFinal", 20, function()
    if not P.pendingDeath then return end
    local ok, r = pcall(P.ReadDeathRecap, "final")
    r = ok and r or {}
    r.final = true
    P.ResolveDeath(r)
  end)
end

---------------------------------------------------------------------------
-- Kills
---------------------------------------------------------------------------
local function killsToday()
  local c = P.Char()
  local day = P.Today()
  if not c.kills or c.kills.day ~= day then c.kills = { day = day, honor = 0, victims = {} } end
  return c.kills
end
function P.KillsToday() return killsToday() end

-- Redeem an open debt against this enemy (from a kill or from his death in our target)
-- how: "kill" (honorable kill), "target" (died in our target), "near" (died near us, nameplate)
function P.RedeemDebt(name, how)
  if not name or not P.OpenWorld() or not G.IsActivated() then return false end
  local r = P.Rules()
  for _, d in ipairs(P.OpenDebts()) do
    if key(d.name) == key(name) then
      d.state = "paid"; d.paid = U.Now(); d.how = how or "kill"
      local after = U.Now() - d.t
      local cold = after <= (r.coldMin or 5) * 60
      Pts.AddSelf("honor", r.debt, "debt", { flag = cold and "cold" or nil, note = d.name, how = how or "kill", after = after,
        zone = GetZoneText and GetZoneText() or "" })
      P.Notice(L.PVP_DEBT_PAID:format(T.Word("DEBT"), d.name, r.debt))
      P.QueueGuildChat(d.name)
      core.Fire("PVP_DEBT_PAID", d, cold)
      P.PlaySignal()
      return true
    end
  end
  return false
end

-- name may be nil when the client gives no honor line
-- kills while the guild state is unknown (reconnect, loading): kept for 15 minutes
P.pendingKills = {}
function P.FlushKills()
  if not G.IsActivated() then return end
  local list = P.pendingKills
  P.pendingKills = {}
  for _, k in ipairs(list) do
    if GetTime() - k.t < 900 then core.SafeCall("pvpKill", P.OnKill, k.name, k.kind, k.source) end
  end
end
core.On("ACTIVATED", function() core.Schedule("gemPvpFlush", 2, P.FlushKills) end)

-- source: how the name was found ("honor line", "dead target", "seen dying target",
-- "seen dying" = a nameplate died, may be somebody else's kill)
function P.OnKill(name, kind, source)
  if not G.IsActivated() then
    if #P.pendingKills < 30 then P.pendingKills[#P.pendingKills + 1] = { name = name, kind = kind, source = source, t = GetTime() } end
    return
  end
  if P.Off() then return end   -- 1.4.3: not taking part in PvP
  core.Fire("PVP_KILL", name, kind or "none", source)
  -- 1.4.x: only open-world kills go into the honour book (kind says where the kill was)
  if (kind and kind ~= "none") or not P.OpenWorld() then return end
  local r = P.Rules()
  local zone = GetZoneText and GetZoneText() or ""
  local victim = name or L.PVP_UNKNOWN_NAME

  if name then P.RedeemDebt(name, "kill") end

  local k = killsToday()
  if name then
    local n = (k.victims[key(name)] or 0) + 1
    k.victims[key(name)] = n
    if n > (r.perVictim or 2) then return end
  end
  if k.honor + r.kill > (r.dailyCap or 100) then
    if not k.capped then k.capped = true; U.Print(L.PVP_CAP:format(r.dailyCap)) end
    return
  end
  k.honor = k.honor + r.kill
  -- 1.4: the victim's level (seen on his unit), shown in the honour book and on the guild points page
  local seen = name and P.SeenInfo and P.SeenInfo(name)
  local lv = seen and tonumber(seen.lv) or nil
  Pts.AddSelf("honor", r.kill, "kill", { note = victim, zone = zone, grp = P.GuildInGroup and P.GuildInGroup() or nil, lv = lv })
  if not (core.db and core.db.pvpQuiet) and not P.Quiet() then U.Print(L.PVP_KILL:format(r.kill, victim)) end
end

local function sessionHK()
  if core.demo then return nil end
  if not GetPVPSessionStats then return nil end
  local ok, hk = pcall(GetPVPSessionStats)
  if not ok or secret(hk) then return nil end
  return tonumber(hk)
end

-- "%s dies, honorable kill Rank: %s (%d Honor Points)" and variants -> victim name
local function victimFromHonorLine(msg)
  if not msg or secret(msg) then return nil end
  for _, gs in ipairs({ "COMBATLOG_HONORGAIN", "COMBATLOG_HONORGAIN_NO_RANK", "COMBATLOG_HONORGAIN_EXHAUSTION1" }) do
    local fmt = _G[gs]
    if type(fmt) == "string" then
      local first = fmt:find("%%s") or fmt:find("%%1%$s")
      if first then
        local prefix = fmt:sub(1, first - 1)
        local after = fmt:sub(first + 2):match("^([^%%]+)")
        if after then
          local pat = "^" .. prefix:gsub("%p", "%%%0") .. "(.-)" .. after:gsub("%p", "%%%0")
          local n = msg:match(pat)
          if n and n ~= "" then return n end
        end
      end
    end
  end
  return nil
end

-- name of an enemy player in this unit slot who is dead right now
-- name of the current target, remembered while it was readable (in combat the
-- game may hide it); cleared when the target changes
local targetName

local function deadEnemyName(unit)
  if not isEnemyPlayer(unit) then return nil end
  local ok, dead = pcall(UnitIsDeadOrGhost, unit)
  if not ok or secret(dead) or not dead then return nil end
  return unitName(unit) or (unit == "target" and targetName) or nil
end

-- Enemy players we saw die (target or nameplate), oldest first. The game's kill
-- counter is sometimes unreadable during a fight and is counted afterwards; by
-- then the target is gone, so the kills take the names from this list.
--
-- Feign Death: a hunter who plays dead looks dead to us and drops out of our
-- target. So (1) "died in my target" only counts if the target still shows the
-- dead enemy half a second later (a real corpse stays selected), and (2) an
-- enemy we saw dead and then see alive again is taken off the list.
local deadSeen = {}
local function confirmTarget(d)
  local name = UnitExists("target") and deadEnemyName("target")
  if name and name == d.name then d.tgt = true; d.suspect = nil
  else d.suspect = true end   -- gone from the target right after "dying": Feign Death
end
local function noteDead(unit)
  local name = deadEnemyName(unit)
  if not name then return end
  local now = GetTime()
  local d
  for _, x in ipairs(deadSeen) do if x.name == name and now - x.t < 30 then d = x; break end end
  if not d then
    d = { name = name, t = now }
    deadSeen[#deadSeen + 1] = d
    while #deadSeen > 20 do table.remove(deadSeen, 1) end
  end
  -- tgt: died while in my target (a nameplate alone may be somebody else's kill)
  if unit == "target" and not d.tgt and not d.checking then
    d.checking = true
    if C_Timer and C_Timer.After then
      C_Timer.After(0.5, function() d.checking = nil; core.SafeCall("pvpDeadTarget", confirmTarget, d) end)
    else
      d.checking = nil; confirmTarget(d)
    end
  end
end
-- seen alive again: feigned (or resurrected before the kill was counted)
local function noteAlive(unit)
  if not unit or not isEnemyPlayer(unit) then return end
  local ok, dead = pcall(UnitIsDeadOrGhost, unit)
  if not ok or secret(dead) or dead then return end
  local name = unitName(unit)
  if not name then return end
  local now = GetTime()
  for i = #deadSeen, 1, -1 do
    local d = deadSeen[i]
    if d.name == name and now - d.t > 0.3 then table.remove(deadSeen, i); P.feignSeen = (P.feignSeen or 0) + 1 end
  end
end
P.NoteAlive = noteAlive

-- Enemy players we had in the target during the fight: the last resort for the
-- name of a kill (the most recent first). Not sure enough for a bounty.
local foes = {}
local function noteFoe(unit)
  if not isEnemyPlayer(unit) then return end
  local name = unitName(unit)
  if not name then return end
  for i = #foes, 1, -1 do if foes[i].name == name then table.remove(foes, i) end end
  foes[#foes + 1] = { name = name, t = GetTime() }
  while #foes > 10 do table.remove(foes, 1) end
end
local function takeFoe()
  local now = GetTime()
  for i = #foes, 1, -1 do
    local f = foes[i]
    if now - f.t < 120 then table.remove(foes, i); return f.name end
  end
end
local function takeDead()
  local now = GetTime()
  while deadSeen[1] and now - deadSeen[1].t > 180 do table.remove(deadSeen, 1) end
  for i, d in ipairs(deadSeen) do
    if d.checking and not d.tgt then confirmTarget(d) end   -- counted within the half second
    if not d.suspect then
      table.remove(deadSeen, i)
      return d.name, d.tgt
    end
  end
end

-- what the module saw at the last kills (for /gem debug pvp and /gem errors export)
P.killDiag = {}
local function diagKill(source, name)
  local t = U.UnitTrue(UnitExists, "target")
  local ok, dead = pcall(UnitIsDeadOrGhost, "target")
  local n
  if t then n = select(2, pcall(UnitName, "target")) end
  table.insert(P.killDiag, 1, {
    at = date("%H:%M:%S"), source = source, name = name,
    target = t and true or false, player = t and U.UnitTrue(UnitIsPlayer, "target") or false,
    dead = (ok and secret(dead)) and "<secret>" or (ok and dead) or false,
    nameSecret = secret(n), cached = targetName, seen = #deadSeen, feigned = P.feignSeen or 0,
  })
  while #P.killDiag > 8 do table.remove(P.killDiag) end
end

function P.KillCounterState() return lastHK, sessionHK() end

-- 1.4.7: the counter jumps by many kills at once with no name to them: kills
-- counted late (a battleground left after /reload, a session restart). Up to
-- 1.4.0 they became open-world kills without names (33 in one second). From
-- BURST kills on, a kill without a name is not booked; the player and the
-- guild leaders are told.
P.BURST = 5
local C = core.Comm

local function checkKills()
  local here = curKind()
  if here ~= "none" then instKind = here end
  local hk = sessionHK()
  if not hk then
    if GetPVPSessionStats then P.hkSecretAt = date("%H:%M:%S") end
    return
  end
  -- the game restarted its session counter (new session after a disconnect)
  if lastHK and hk < lastHK then lastHK = 0 end
  -- 1.4.x: in a long fight (battlegrounds) the counter is often unreadable and
  -- only counted after the fight – minutes after the honor lines came in. The
  -- old 10-second limit threw those names away ("name unknown"). Now every
  -- honor line since the last read of the counter belongs to these kills.
  local since = (readAt or 0) - 2
  while honorLines[1] and honorLines[1].t < since do table.remove(honorLines, 1) end
  if lastHK and hk > lastHK then
    local burst = hk - lastHK > P.BURST
    local dropped = 0
    for i = 1, hk - lastHK do
      local line = table.remove(honorLines, 1)
      local name = line and line.name or nil
      local lineKind = line and line.kind
      local source = name and "honor line"
      -- the honor line may not be readable on this client: then the enemy we saw
      -- die (target / nameplate), then the dead enemy in the target right now
      if not name then
        local tgt
        name, tgt = takeDead()
        source = name and (tgt and "seen dying target" or "seen dying")
      end
      if not name then name = deadEnemyName("target"); source = name and "dead target" end
      if not name then name = deadEnemyName("mouseover"); source = name and "dead mouseover" end
      -- in a burst the last target is no proof: one foe would be every victim
      if not name and not burst then name = takeFoe(); source = name and "last target" end
      if name then for j = #foes, 1, -1 do if foes[j].name == name then table.remove(foes, j) end end end
      diagKill(source or "none", name)
      -- where the kill happened: the honor line knows; else a battleground just left; else here
      local kind = (lineKind and lineKind ~= "none" and lineKind) or bgFlush or here
      if burst and not name and kind == "none" then
        dropped = dropped + 1
      else
        if P.RecordHK then core.SafeCall("pvpStat", P.RecordHK, kind) end
        core.SafeCall("pvpKill", P.OnKill, name, kind, source)
      end
    end
    if dropped > 0 then core.SafeCall("pvpBurst", P.BurstDropped, dropped) end
  end
  -- counter readable and nothing new: a line that found no kill is not kept for a later one
  if lastHK == hk then
    local now = GetTime()
    while honorLines[1] and now - honorLines[1].t > 5 do table.remove(honorLines, 1) end
  end
  lastHK = hk
  readAt = GetTime()
  bgFlush = nil
  if here == "none" then instKind = nil end
end

-- kills not booked: the player reads why, the guild leaders get a notice
function P.BurstDropped(n)
  local zone = GetZoneText and GetZoneText() or ""
  U.Print(L.PVP_BURST_ME:format(n))
  if G.IsActivated() and not core.demo then C.Send("PVPBURST", { n = n, z = zone:sub(1, 40) }) end
end
C.On("PVPBURST", function(data, from)
  if type(data) ~= "table" or not from or not G.IsManager() then return end
  local n = tonumber(data.n)
  if not n or n < 1 then return end
  local zone = type(data.z) == "string" and data.z:sub(1, 40) or "?"
  core.Notices.Add({ key = "pvpburst:" .. from, group = L.TAB_PVP, view = "pvp",
    text = L.PVP_BURST_LEAD:format(G.Display(from), math.min(n, 999), zone) })
end)

---------------------------------------------------------------------------
-- Units we see: remember the last enemy of the fight, remind of debts
---------------------------------------------------------------------------
local function seeUnit(unit)
  if not unit or not isEnemyPlayer(unit) then return end
  local name = unitName(unit)
  if not name then return end
  if U.UnitTrue(UnitAffectingCombat, "player") or unit == "target" then
    lastEnemy = { name = name, t = GetTime() }
    noteRecent(name)
  end
  -- what we know about him (race, class, level, where): for the WANTED posters
  if P.NoteEnemy then core.SafeCall("pvpNoteEnemy", P.NoteEnemy, unit, name) end
  -- wanted enemies (bounty, blood debt, oath, watch list): alarm window
  if P.CheckWanted then P.CheckWanted(unit, name) end
end

-- Who is hitting us: enemy players among the nameplates that target the player
local function scanAttackers()
  if not (C_NamePlate and C_NamePlate.GetNamePlates) then return end
  local ok, plates = pcall(C_NamePlate.GetNamePlates)
  if not ok or type(plates) ~= "table" then return end
  for _, plate in ipairs(plates) do
    local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
    if unit and isEnemyPlayer(unit) then
      if U.UnitTrue(UnitIsUnit, unit .. "target", "player") then
        local name = unitName(unit)
        if name then lastEnemy = { name = name, t = GetTime() }; noteRecent(name) end
      end
    end
  end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self, event, arg1)
  core.Perf.Event(event)
  if event == "PLAYER_LOGIN" then
    for _, e in ipairs({ "PLAYER_PVP_KILLS_CHANGED", "CHAT_MSG_COMBAT_HONOR_GAIN", "PLAYER_DEAD",
      "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "NAME_PLATE_UNIT_ADDED", "PLAYER_REGEN_ENABLED",
      "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_ENTERING_WORLD" }) do
      pcall(self.RegisterEvent, self, e)
    end
    -- all units: player (who hits us), target and nameplates (a debtor dying near us)
    pcall(self.RegisterEvent, self, "UNIT_HEALTH")
    lastHK = sessionHK()
    if lastHK then readAt = GetTime() end
    -- safety net: look at the kill counter every 20 s (missed events, reconnects)
    if C_Timer and C_Timer.NewTicker then
      C_Timer.NewTicker(20, function()
        if not (InCombatLockdown and InCombatLockdown()) then core.SafeCall("pvpHK", checkKills) end
      end)
    end
  elseif event == "PLAYER_PVP_KILLS_CHANGED" then
    core.Schedule("gemPvpHK", 0.3, checkKills)
  elseif event == "CHAT_MSG_COMBAT_HONOR_GAIN" then
    -- diagnostics for /gem debug pvp: what the client really delivers
    if core.db then
      core.db.pvpDiag = core.db.pvpDiag or {}
      core.db.pvpDiag.honorLine = secret(arg1) and "<secret>" or tostring(arg1)
      core.db.pvpDiag.honorLineAt = date("%Y-%m-%d %H:%M:%S")
    end
    local name = victimFromHonorLine(arg1)
    if name then honorLines[#honorLines + 1] = { name = name, t = GetTime(), kind = curKind() } end
    core.Schedule("gemPvpHK", 0.3, checkKills)
  elseif event == "PLAYER_ENTERING_WORLD" then
    -- left a battleground or arena: kills not yet counted belong to it
    local here = curKind()
    if here == "none" and (instKind == "pvp" or instKind == "arena") then
      bgFlush = instKind
      core.SafeCall("pvpHK", checkKills)
    end
    if here ~= "none" then instKind = here end
    pveInst = (here == "party" or here == "raid" or here == "scenario")
  elseif event == "PLAYER_REGEN_ENABLED" then
    P.lastCombat = GetTime()
    -- the kill counter may have been unreadable during the fight
    core.Schedule("gemPvpHK", 1, checkKills)
    if P.recapPending then core.Schedule("gemPvpRecap", 2, function() P.TryRecap("after combat") end) end
  elseif event == "PLAYER_DEAD" then
    core.SafeCall("pvpDeath", P.OnDeath)
    P.recapPending = true
    core.Schedule("gemPvpRecap", 3, function() P.TryRecap("3s after death") end)
    core.Schedule("gemPvpRecap2", 15, function() P.TryRecap("15s after death") end)
  elseif event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
    core.Schedule("gemPvpRecap", 2, function() P.TryRecap("alive again") end)
  elseif event == "PLAYER_TARGET_CHANGED" then
    targetName = isEnemyPlayer("target") and unitName("target") or nil
    core.SafeCall("pvpSee", seeUnit, "target")
    core.SafeCall("pvpFoe", noteFoe, "target")
    core.SafeCall("pvpAlive", noteAlive, "target")
  elseif event == "UPDATE_MOUSEOVER_UNIT" then
    core.SafeCall("pvpSee", seeUnit, "mouseover")
  elseif event == "NAME_PLATE_UNIT_ADDED" then
    core.SafeCall("pvpSee", seeUnit, arg1)
    core.SafeCall("pvpAlive", noteAlive, arg1)
  elseif event == "UNIT_HEALTH" and pveInst then
    return
  elseif event == "UNIT_HEALTH" and (arg1 == "target" or (type(arg1) == "string" and arg1:sub(1, 9) == "nameplate")) then
    -- 1.0.1: everything below is about enemy players – creatures leave here
    -- (before: two protected calls and a list of all debts per health tick)
    if not isEnemyPlayer(arg1) then return end
    local t0 = core.Perf.Start()
    if arg1 == "target" and not targetName then targetName = unitName("target") end
    core.SafeCall("pvpAlive", noteAlive, arg1)
    core.SafeCall("pvpDeadSeen", noteDead, arg1)
    -- a debtor dies in our target or near us (nameplate) while we fight: revenge taken
    local fighting = U.UnitTrue(UnitAffectingCombat, "player") or (GetTime() - (P.lastCombat or 0) < 10)
    if fighting and P.HasOpenDebt() then
      local name = deadEnemyName(arg1)
      -- wait 2 seconds: a hunter playing dead gets up again (then he is off the list).
      -- 1.4.1: one pending check per death record, with a fixed callback (no closure or
      -- timer per health tick); every victim keeps his own record and check
      local d
      if name then for _, x in ipairs(deadSeen) do if x.name == name then d = x; break end end end
      if d and not d.redeemPending then
        d.how = arg1 == "target" and "target" or "near"
        d.redeemFn = d.redeemFn or function()
          d.redeemPending = nil
          for _, x in ipairs(deadSeen) do
            if x == d then
              if not d.suspect then core.SafeCall("pvpDebtNear", P.RedeemDebt, d.name, d.how) end
              return
            end
          end
        end
        d.redeemPending = true
        if C_Timer and C_Timer.After then C_Timer.After(2, d.redeemFn) else d.redeemFn() end
      end
    end
    core.Perf.Stop("pvp unit_health", t0)
  elseif event == "UNIT_HEALTH" and arg1 == "player" then
    -- we take damage: note which enemy player is on us
    core.Schedule("gemPvpScan", 0.2, scanAttackers)
  end
end)

---------------------------------------------------------------------------
-- Death recap test (/gem debug recap): does the game's own death recap name the
-- enemy who killed us? Details! reads it the same way: the server-side damage
-- meter (C_DamageMeter, type "Deaths") lists the dead with a deathRecapID,
-- C_DeathRecap gives the last hits with sourceName - readable after combat only.
-- Diagnostics only for now; the result is kept in core.db.pvpDiag.recap.
---------------------------------------------------------------------------
local function sv(v)
  if secret(v) then return "<secret>" end
  if v == nil then return "nil" end
  return tostring(v)
end

local function apiNames(t)
  local n = {}
  for k, v in pairs(t or {}) do if type(v) == "function" then n[#n + 1] = k end end
  table.sort(n)
  return table.concat(n, ",")
end

-- deathRecapIDs of the local player from the damage meter, newest session first
local function myRecapIDs(out)
  local DM = C_DamageMeter
  local deaths = Enum and Enum.DamageMeterType and Enum.DamageMeterType.Deaths
  if not DM or not deaths then out[#out + 1] = "damage meter: " .. (DM and "no Deaths type" or "missing"); return {} end
  local ids, seen = {}, {}
  local me, myGUID = UnitName("player"), UnitGUID("player")
  local function scan(session, label)
    if type(session) ~= "table" then return end
    local src = session.combatSources
    if secret(src) then out[#out + 1] = label .. ": sources <secret>"; return end
    out[#out + 1] = ("%s: %d dead"):format(label, type(src) == "table" and #src or 0)
    for _, s in ipairs(type(src) == "table" and src or {}) do
      local mine = (not secret(s.isLocalPlayer) and s.isLocalPlayer)
        or (not secret(s.sourceGUID) and s.sourceGUID == myGUID)
        or (not secret(s.name) and s.name == me)
      out[#out + 1] = ("  %s recap=%s mine=%s"):format(sv(s.name), sv(s.deathRecapID), tostring(mine and true or false))
      local id = s.deathRecapID
      if mine and id and not secret(id) and not seen[id] then seen[id] = true; ids[#ids + 1] = id end
    end
  end
  local ok, sessions = pcall(DM.GetAvailableCombatSessions)
  if ok and type(sessions) == "table" then
    for i = #sessions, math.max(1, #sessions - 2), -1 do
      local sid = sessions[i] and sessions[i].sessionID
      if sid and not secret(sid) then
        local ok2, sess = pcall(DM.GetCombatSessionFromID, sid, deaths)
        if ok2 then scan(sess, "session " .. sid) else out[#out + 1] = "session " .. sid .. ": " .. tostring(sess) end
      end
    end
  else
    out[#out + 1] = "sessions: " .. tostring(sessions)
  end
  for st = 1, 0, -1 do
    local ok3, sess = pcall(DM.GetCombatSessionFromType, st, deaths)
    if ok3 then scan(sess, st == 1 and "current" or "overall") end
  end
  return ids
end

function P.ReadDeathRecap(reason)
  local out = { ("%s · %s · in combat=%s"):format(date("%H:%M:%S"), reason or "manual", tostring(InCombatLockdown and InCombatLockdown() or false)) }
  local result = { at = date("%Y-%m-%d %H:%M:%S"), reason = reason }
  local DR = C_DeathRecap
  out[#out + 1] = "C_DeathRecap: " .. (DR and apiNames(DR) or "missing")
  if C_DamageMeter then out[#out + 1] = "C_DamageMeter: " .. apiNames(C_DamageMeter) end
  local ids = myRecapIDs(out)
  if #ids == 0 then out[#out + 1] = "no deathRecapID of mine found" end
  -- 1.4: the newest death only (the highest id)
  table.sort(ids, function(a, b) return (tonumber(a) or 0) > (tonumber(b) or 0) end)
  for i = #ids, 2, -1 do table.remove(ids, i) end
  for _, id in ipairs(ids) do
    local okH, has = pcall(DR.HasRecapEvents, id)
    local okE, events = pcall(DR.GetRecapEvents, id)
    out[#out + 1] = ("recap %s: has=%s events=%s"):format(tostring(id), okH and sv(has) or "error", okE and (secret(events) and "<secret>" or (type(events) == "table" and #events or sv(events))) or tostring(events))
    if okE and type(events) == "table" and not secret(events) then
      for i = 1, math.min(#events, 5) do
        local e = events[i]
        if type(e) == "table" then
          out[#out + 1] = ("  #%d %s spell=%s amount=%s overkill=%s guid=%s"):format(i, sv(e.sourceName), sv(e.spellId),
            sv(e.amount), sv(e.overkill), sv(e.sourceGUID))
        end
      end
      -- the killing blow: the event with overkill, else the first (the recap lists it first)
      local kb
      for i = 1, #events do
        local e = events[i]
        if type(e) == "table" and not secret(e.overkill) and (tonumber(e.overkill) or -1) > 0 then kb = e; break end
      end
      kb = kb or events[1]
      if type(kb) == "table" and not secret(kb.sourceName) and kb.sourceName and kb.sourceName ~= "" then
        result.killer, result.spell, result.overkill = kb.sourceName, kb.spellId, kb.overkill
        local g = kb.sourceGUID
        if g and not secret(g) and type(g) == "string" and g ~= "" then result.killerPlayer = g:find("^Player%-") ~= nil end
      end
    end
  end
  result.lines = out
  if core.db then
    core.db.pvpDiag = core.db.pvpDiag or {}
    local list = core.db.pvpDiag.recap or {}
    table.insert(list, 1, result)
    while #list > 5 do table.remove(list) end
    core.db.pvpDiag.recap = list
  end
  return result
end

-- after an own death: read the recap once combat is over (tries a few times)
function P.TryRecap(reason)
  if not P.recapPending then return end
  if InCombatLockdown and InCombatLockdown() then return end
  P.recapPending = nil
  local ok, r = pcall(P.ReadDeathRecap, reason)
  if P.pendingDeath and ok and r and r.killer then P.ResolveDeath(r) end
end

core.SlashExt.recap = function(rest)
  if rest and rest:find("last") then
    local list = core.db and core.db.pvpDiag and core.db.pvpDiag.recap
    if not list or not list[1] then U.Print("no death recap stored yet"); return end
    for _, l in ipairs(list[1].lines or {}) do U.Print(l) end
    return
  end
  local r = P.ReadDeathRecap("manual")
  for _, l in ipairs(r.lines) do U.Print(l) end
  U.Print(r.killer and ("killer: " .. tostring(r.killer)) or "killer: -")
end

-- /gem debug pvp: what this client lets the module read
core.SlashExt.pvpcheck = function()
  local ver, build = GetBuildInfo and GetBuildInfo()
  U.Print(("build=%s (%s)  secrets=%s  HK=%s  recap=%s  nameplates=%s"):format(tostring(ver), tostring(build),
    tostring(issecretvalue ~= nil), tostring(sessionHK()), tostring(C_DeathRecap ~= nil), tostring(C_NamePlate ~= nil)))
  U.Print(("honor line: %s"):format(tostring(_G.COMBATLOG_HONORGAIN)))
  local d = core.db and core.db.pvpDiag
  U.Print(("last honor message: %s (%s)"):format(tostring(d and d.honorLine), tostring(d and d.honorLineAt)))
  U.Print(("kill counter unreadable last at: %s"):format(tostring(P.hkSecretAt or "-")))
  for i, k in ipairs(P.killDiag) do
    if i > 4 then break end
    U.Print(("kill %s: name=%s via %s · target=%s player=%s dead=%s nameSecret=%s cached=%s seen=%d"):format(k.at,
      tostring(k.name), k.source, tostring(k.target), tostring(k.player), tostring(k.dead), tostring(k.nameSecret), tostring(k.cached), k.seen))
  end
  local r = d and d.recap and d.recap[1]
  U.Print(("last death recap: %s · killer %s (/gem debug recap last)"):format(tostring(r and r.at), tostring(r and r.killer)))
  local dd = P.lastDeathDiag
  U.Print(("last death: %s · seen last %s · recap killer %s · player %s"):format(tostring(dd and dd.at), tostring(dd and dd.cand),
    tostring(dd and dd.killer), tostring(dd and dd.player)))
end

---------------------------------------------------------------------------
-- Revenge of a guild member: message for everyone (chat / banner / off).
-- The debt entry reaches every client through the ledger anyway; several
-- revenges within a few seconds (warband) are shown as one line.
---------------------------------------------------------------------------
local revenges = {}

function P.RevengeText(e)
  local who, victim = G.Display(e.who), e.note or L.PVP_UNKNOWN
  if e.flag == "cold" and tonumber(e.after) then
    return L.PVP_REVENGE_COLD:format(who, math.max(1, math.floor(tonumber(e.after) / 60)), victim)
  end
  return L.PVP_REVENGE:format(who, victim, (e.zone and e.zone ~= "") and e.zone or "?", tonumber(e.amt) or 0)
end

local function flushRevenges()
  local list = revenges
  revenges = {}
  if #list == 0 or P.Quiet() then return end
  local mode = (core.db and core.db.pvpRevenge) or "chat"
  local text
  if #list == 1 then
    text = P.RevengeText(list[1])
  else
    local names = {}
    for _, e in ipairs(list) do names[#names + 1] = G.Display(e.who) end
    text = L.PVP_REVENGE_MANY:format(#list, T.Word("DEBTS"), table.concat(names, ", "))
  end
  local inGuildChat = tonumber(P.Rules().revengeChat) == 1 and not (core.db and core.db.pvpHideGuildChat)
  if not inGuildChat then U.Print(U.Color(T.Hex(T.Current().title), "[" .. T.Word("GUILD") .. "] ") .. text) end
  if mode == "banner" then
    if RaidNotice_AddMessage and RaidWarningFrame then
      pcall(RaidNotice_AddMessage, RaidWarningFrame, text, { r = 1, g = 0.75, b = 0.2 })
    end
    P.PlaySignal()
  end
end

core.On("POINTS_ADDED", function(e)
  if e.why ~= "debt" or (tonumber(e.amt) or 0) <= 0 then return end
  if core.demo or e.who == G.MyKey() then return end          -- own revenge: shown at once
  if U.Now() - (tonumber(e.ts) or 0) > 300 then return end    -- old entries from the login sync
  if ((core.db and core.db.pvpRevenge) or "chat") == "off" then return end
  revenges[#revenges + 1] = e
  core.Schedule("gemPvpRevenge", 3, flushRevenges)
end)

-- /gem debug revenge: shows every blood-debt message once with sample names (nothing is saved or sent)
core.SlashExt.revenge = function()
  local r = P.Rules()
  local word = T.Word("DEBT")
  U.Print(L.PVP_DEBT_NEW:format(word, "Daizon Morathir", r.debtDays))
  core.Schedule("gemRevengeDemo1", 2.5, function()
    P.Notice(L.PVP_DEBTOR_SEEN:format(word, "Daizon Morathir")); P.PlaySignal()
  end)
  core.Schedule("gemRevengeDemo2", 5.5, function()
    P.Notice(L.PVP_DEBT_PAID:format(word, "Daizon Morathir", r.debt)); P.PlaySignal()
  end)
  core.Schedule("gemRevengeDemo3", 9, function()
    local e = { who = G.MyKey(), note = "Shanghai Nights", zone = GetZoneText and GetZoneText() or "?", amt = r.debt }
    local text = P.RevengeText(e)
    U.Print(U.Color(T.Hex(T.Current().title), "[" .. T.Word("GUILD") .. "] ") .. text)
    if RaidNotice_AddMessage and RaidWarningFrame then pcall(RaidNotice_AddMessage, RaidWarningFrame, text, { r = 1, g = 0.75, b = 0.2 }) end
    P.PlaySignal()
  end)
  core.Schedule("gemRevengeDemo4", 12.5, function()
    local e = { who = G.MyKey(), note = "Lazy Shiv", flag = "cold", after = 180, amt = r.debt }
    local text = P.RevengeText(e)
    U.Print(U.Color(T.Hex(T.Current().title), "[" .. T.Word("GUILD") .. "] ") .. text)
    if RaidNotice_AddMessage and RaidWarningFrame then pcall(RaidNotice_AddMessage, RaidWarningFrame, text, { r = 1, g = 0.75, b = 0.2 }) end
    P.PlaySignal()
  end)
end

---------------------------------------------------------------------------
-- Revenge in the guild chat (guild setting "revengeChat", default off).
-- Posted by the avenger's own client, out of combat only, several revenges
-- as one line, at most one line per revengeChatMin minutes. Every member can
-- switch off his own posts and hide the lines of others (PvP tab).
---------------------------------------------------------------------------
P.CHAT_TAG = "[GEM]"
local chatQueue = {}

local function inCombat()
  return U.InCombat()
end

local function flushGuildChat()
  if #chatQueue == 0 then return end
  if inCombat() then core.Schedule("gemPvpGuildChat", 3, flushGuildChat); return end
  local r = P.Rules()
  local c = P.Char()
  local wait = (tonumber(r.revengeChatMin) or 2) * 60 - (U.Now() - (c.lastGuildChat or 0))
  if wait > 0 then core.Schedule("gemPvpGuildChat", wait + 1, flushGuildChat); return end
  local names = {}
  for _, n in ipairs(chatQueue) do names[#names + 1] = n end
  chatQueue = {}
  local zone = GetZoneText and GetZoneText() or ""
  local text = P.CHAT_TAG .. " " .. L.PVP_GUILDCHAT:format(table.concat(names, ", "), zone, T.Word("DEBT"))
  c.lastGuildChat = U.Now()
  local fn = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
  local ok, err = pcall(fn, text, "GUILD")
  if not ok then core.LogError("guildchat", err) end
end

function P.QueueGuildChat(name)
  if core.demo or tonumber(P.Rules().revengeChat) ~= 1 then return end
  if core.db and core.db.pvpNoGuildChat then return end
  table.insert(chatQueue, name)
  core.Schedule("gemPvpGuildChat", 8, flushGuildChat)   -- collect revenges of the next seconds
end

-- Hide the revenge lines of others in the guild chat (personal setting)
if ChatFrame_AddMessageEventFilter then
  ChatFrame_AddMessageEventFilter("CHAT_MSG_GUILD", function(_, _, msg)
    if ((core.db and core.db.pvpHideGuildChat) or P.Quiet()) and type(msg) == "string" and not secret(msg)
      and msg:sub(1, #P.CHAT_TAG) == P.CHAT_TAG then
      return true
    end
    return false
  end)
end
