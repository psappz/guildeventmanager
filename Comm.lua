local ADDON, ns = ...
-- Guild communication over the guild addon channel.
-- * silent until the guild is activated (marker in the guild info)
-- * accepts only senders from the own guild roster
-- * splits long messages, throttles sending, drops duplicates
local U, G = ns.U, ns.Guild
local C = {}
ns.Comm = C

C.PREFIX = "GEM1"
local MAXLEN = 240
local handlers = {}
local queue = {}
local partial = {}   -- sender .. mid -> { total, parts, count, t }
local seen = {}      -- message ids already handled

---------------------------------------------------------------------------
-- Serialiser: tables of strings, numbers, booleans and nested tables
---------------------------------------------------------------------------
local function esc(s) return (s:gsub("[\\{}=;]", function(c) return "\\" .. c end)) end

local function ser(v)
  local t = type(v)
  if t == "string" then return "s" .. esc(v)
  elseif t == "number" then return "n" .. tostring(v)
  elseif t == "boolean" then return v and "b1" or "b0"
  elseif t == "table" then
    local out = {}
    for k, x in pairs(v) do
      local tk = type(k)
      if (tk == "string" or tk == "number") and type(x) ~= "function" then
        out[#out + 1] = ser(k) .. "=" .. ser(x)
      end
    end
    return "{" .. table.concat(out, ";") .. "}"
  end
  return "b0"
end
C.Serialize = ser

local function deser(s, i)
  local tag = s:sub(i, i)
  if tag == "{" then
    local t = {}
    i = i + 1
    while s:sub(i, i) ~= "}" do
      if i > #s then error("bad table") end
      local k; k, i = deser(s, i)
      if s:sub(i, i) ~= "=" then error("bad pair") end
      local v; v, i = deser(s, i + 1)
      t[k] = v
      if s:sub(i, i) == ";" then i = i + 1 end
    end
    return t, i + 1
  end
  -- scalar: read until an unescaped = ; or }
  local j, buf = i + 1, {}
  while j <= #s do
    local c = s:sub(j, j)
    if c == "\\" then buf[#buf + 1] = s:sub(j + 1, j + 1); j = j + 2
    elseif c == "=" or c == ";" or c == "}" then break
    else buf[#buf + 1] = c; j = j + 1 end
  end
  local raw = table.concat(buf)
  if tag == "s" then return raw, j
  elseif tag == "n" then return tonumber(raw), j
  elseif tag == "b" then return raw == "1", j end
  error("bad tag " .. tostring(tag))
end

function C.Deserialize(s)
  local ok, v = pcall(deser, s, 1)
  if ok then return v end
  return nil
end

---------------------------------------------------------------------------
-- Debug log (/gem debug): last 50 sends and receives
---------------------------------------------------------------------------
local function log(dir, kind, who, size)
  local db = ns.db
  if not db then return end
  db.commLog = db.commLog or {}
  table.insert(db.commLog, 1, { t = U.Timestamp(), dir = dir, kind = kind, who = who, size = size })
  while #db.commLog > 50 do table.remove(db.commLog) end
  if ns.debug then U.Print(("|cff9fb4c8%s %s %s (%d B)|r"):format(dir, kind, tostring(who), size or 0)) end
end

---------------------------------------------------------------------------
-- Sending
---------------------------------------------------------------------------
local sender = CreateFrame("Frame")
sender:Hide()
-- The client lets an addon send about 10 messages at once and then about one
-- per second; everything above is dropped silently. So: a bucket of 8, one
-- new message per 1.1 s, and a message the client refuses is sent again later.
local nextAt, tokens, lastFill = 0, 8, 0
local MAX_TOKENS, REFILL = 8, 1.1
sender:SetScript("OnUpdate", function(self)
  local now = GetTime()
  if lastFill == 0 then lastFill = now end
  if now - lastFill >= REFILL then
    local add = math.floor((now - lastFill) / REFILL)
    tokens = math.min(MAX_TOKENS, tokens + add)
    lastFill = lastFill + add * REFILL
  end
  if now < nextAt or tokens < 1 then return end
  local m = queue[1]
  if not m then self:Hide(); return end
  local fn = (C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage
  local ok, res = pcall(fn, C.PREFIX, m.text, m.dist, m.target)
  if not ok then
    ns.LogError("comm", res)
    table.remove(queue, 1)
  elseif type(res) == "number" and res ~= 0 then
    -- refused (throttled, channel busy ...): keep it and wait
    nextAt = now + 2
    tokens = 0
    return
  else
    table.remove(queue, 1)
  end
  tokens = tokens - 1
  nextAt = now + 0.1
end)

function C.QueueLength() return #queue end

local midCounter = 0
-- 1.1.2: time-critical kinds (contest scores and ends, alerts, war drums, the
-- claims of a bounty kill) go past a long sync in the queue – in the order they
-- were sent among themselves. Before, a score could wait a minute behind a
-- ledger sync.
C.URGENT = { SCORE = true, CEND = true, CREP = true, CRES = true, ALERT = true, DRUM = true, DRUMARR = true, BNTYHIT = true }
local function enqueue(text, dist, target, urgent)
  local m = { text = text, dist = dist, target = target, urgent = urgent or nil }
  if urgent then
    local at = 1
    while queue[at] and queue[at].urgent do at = at + 1 end
    table.insert(queue, at, m)
  else
    queue[#queue + 1] = m
  end
  sender:Show()
end

-- Allowed to talk? Only with guild, activated, and not switched off
function C.CanSend()
  if ns.demo then return false end
  return G.InGuild() and G.IsActivated() and not (ns.db and ns.db.silent)
end

-- kind: short tag ("PROF", "EVT", ...), data: table
function C.Send(kind, data, dist, target)
  dist = dist or "GUILD"
  if ns.demo then return false end
  if G.viewRank then   -- "view as rank": only a look, nothing goes out
    if not C.viewWarned then C.viewWarned = true; U.Print(ns.L.VIEW_NOSEND) end
    return false
  end
  if (dist == "GUILD" or dist == "OFFICER") and not C.CanSend() then return false end
  data = data or {}
  -- local test events (/gem debug teams) never leave this client
  if type(data.e) == "table" and data.e.test then return false end
  if data.ev and ns.Events and ns.Events.Get(data.ev) and ns.Events.Get(data.ev).test then return false end
  data._id = data._id or U.NewId()
  seen[G.MyKey() .. ":" .. data._id] = GetTime()
  local body = kind .. "\t" .. ser(data)
  log("->", kind, dist, #body)
  local urgent = C.URGENT[kind]
  if #body <= MAXLEN then
    enqueue("S" .. body, dist, target, urgent)
  else
    midCounter = (midCounter + 1) % 1000
    local mid = string.format("%x%03d", U.Now() % 65536, midCounter)
    local size = MAXLEN - 20
    local total = math.ceil(#body / size)
    for i = 1, total do
      enqueue(("C%s:%d:%d:"):format(mid, i, total) .. body:sub((i - 1) * size + 1, i * size), dist, target, urgent)
    end
  end
  return true
end

-- Officer channel: reaches only the ranks that may read the officer chat
-- (guild rank setting). For internal things, e.g. requests to the guild master.
function C.SendOfficer(kind, data) return C.Send(kind, data, "OFFICER") end

-- Several handlers per kind (core and modules may both listen, e.g. to HELLO)
function C.On(kind, fn)
  handlers[kind] = handlers[kind] or {}
  table.insert(handlers[kind], fn)
end

---------------------------------------------------------------------------
-- Receiving
---------------------------------------------------------------------------
local function dispatch(body, senderName, dist)
  local kind, payload = body:match("^([%w_:]+)\t(.*)$")
  if not kind then return end
  local data = C.Deserialize(payload)
  if type(data) ~= "table" then return end
  local key = G.Resolve(senderName)
  -- 1.1.1: duplicates are told apart per sender (ids of two players may meet)
  if data._id and key then
    local sk = key .. ":" .. tostring(data._id)
    if seen[sk] then return end
    seen[sk] = GetTime()
  end
  log("<-", kind, senderName, #body)
  -- only guild members count: a message from outside the roster (a whisper, a
  -- party or raid message from a stranger) is ignored on every channel
  if not key then return end
  for _, fn in ipairs(handlers[kind] or {}) do
    ns.SafeCall("comm:" .. kind, fn, data, key, dist)
  end
end

function C.OnMessage(prefix, text, dist, senderName)
  -- 1.4.1: chat arguments checked for secret and type before any comparison
  local sec = U.IsSecret
  if sec(prefix) or sec(text) or sec(dist) or sec(senderName) then return end
  if prefix ~= C.PREFIX or type(text) ~= "string" or type(senderName) ~= "string" then return end
  ns.Perf.Count("comm in")
  if not G.IsActivated() then return end     -- guild master has not activated the addon
  if ns.demo then return end                 -- demo data must not mix with real messages
  if (G.Resolve(senderName) or G.Key(senderName)) == G.MyKey() and (dist == "GUILD" or dist == "OFFICER") then return end -- own echo
  local t = text:sub(1, 1)
  if t == "S" then
    dispatch(text:sub(2), senderName, dist)
  elseif t == "C" then
    local mid, i, total, part = text:match("^C(%x+):(%d+):(%d+):(.*)$")
    i, total = tonumber(i), tonumber(total)
    if not mid or not i or not total then return end
    local k = senderName .. mid
    local p = partial[k] or { total = total, parts = {}, count = 0, t = GetTime() }
    partial[k] = p
    if not p.parts[i] then p.parts[i] = part; p.count = p.count + 1 end
    if p.count == p.total then
      partial[k] = nil
      dispatch(table.concat(p.parts), senderName, dist)
    end
  end
  -- forget unfinished messages after 60 s (looked at every 10 s, 1.0.1)
  local now = GetTime()
  if now - (C.partialAt or 0) > 10 then
    C.partialAt = now
    for k, p in pairs(partial) do if now - p.t > 60 then partial[k] = nil end end
  end
  -- 1.1.1: handled ids are kept for an hour (looked at every 5 minutes)
  if now - (C.seenAt or 0) > 300 then
    C.seenAt = now
    for k, t in pairs(seen) do if type(t) ~= "number" or now - t > 3600 then seen[k] = nil end end
  end
end

function C.Init()
  if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
    C_ChatInfo.RegisterAddonMessagePrefix(C.PREFIX)
  elseif RegisterAddonMessagePrefix then
    RegisterAddonMessagePrefix(C.PREFIX)
  end
end
