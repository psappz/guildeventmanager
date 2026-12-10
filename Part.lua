local ADDON, ns = ...
-- 1.4.3: taking part. Each character says for PvP and for PvE (raids):
--   "on"    – as before
--   "quiet" – no messages, posters, sounds, alarms or reminders; own points still count
--   "off"   – does not take part: no PvP points (kills, debts, drums, bounties),
--             the PvP or Raids entry is hidden, raid events are not shown
-- Kept per character (ns.char.part). Shared with the guild so the leadership
-- sees it in the member list and raid leads don't plan with somebody who is out.
-- Guild store: s.part[key] = { pvp, pve, v }
local U, G, C = ns.U, ns.Guild, ns.Comm
local P = {}
ns.Part = P
P.AREAS = { "pvp", "pve" }
P.LEVELS = { "on", "quiet", "off" }
local VALID = { on = true, quiet = true, off = true }

local function guildStore()
  local s = ns.Store and ns.Store()
  if not s then return nil end
  s.part = s.part or {}
  return s.part
end

local function mine()
  if not ns.char then return nil end
  ns.char.part = ns.char.part or {}
  return ns.char.part
end

-- own level of an area ("on" in the demo and before the saved variables are there)
function P.Mine(area)
  if ns.demo then return "on" end
  local m = mine()
  local v = m and m[area]
  return VALID[v] and v or "on"
end
function P.Quiet(area) return P.Mine(area) ~= "on" end
function P.Off(area) return P.Mine(area) == "off" end

-- level of any member (own character: the local value)
function P.Of(key, area)
  if not key then return "on" end
  if key == G.MyKey() then return P.Mine(area) end
  local s = guildStore()
  local r = s and s[key]
  local v = r and r[area]
  return VALID[v] and v or "on"
end
function P.IsOff(key, area) return P.Of(key, area) == "off" end

-- area of an event: PvP module types are "pvp", raid types "pve"
function P.AreaOfEvent(e)
  if not e then return nil end
  local typeId = type(e) == "table" and e.type or e
  if ns.Events and ns.Events.IsRaid and ns.Events.IsRaid(typeId) then return "pve" end
  local mod = ns.Catalog and ns.Catalog.ModuleOf and ns.Catalog.ModuleOf(e)
  if mod == "pvp" or mod == "pve" then return mod end
  return nil
end
-- no popups, reminders or chat lines for this event
function P.QuietEvent(e) local a = P.AreaOfEvent(e); return a ~= nil and P.Quiet(a) end
-- not shown at all (unless the player signed up already)
function P.HiddenEvent(e) local a = P.AreaOfEvent(e); return a ~= nil and P.Off(a) end

-- sidebar entries of the modules
local ENTRY = { pvp = "pvp", raids = "pve" }
function P.HidesEntry(id) local a = ENTRY[id]; return a ~= nil and P.Off(a) end

local function record()
  local m = mine() or {}
  return { pvp = P.Mine("pvp"), pve = P.Mine("pve"), v = m.v or 0 }
end

local function store(key, data)
  local s = guildStore()
  if not s or type(key) ~= "string" or type(data) ~= "table" then return false end
  local v = tonumber(data.v) or 0
  local cur = s[key]
  if cur and (cur.v or 0) >= v then return false end
  local pvp = VALID[data.pvp] and data.pvp or "on"
  local pve = VALID[data.pve] and data.pve or "on"
  if pvp == "on" and pve == "on" then
    s[key] = { pvp = "on", pve = "on", v = v }
  else
    s[key] = { pvp = pvp, pve = pve, v = v }
  end
  return true
end

function P.Set(area, level)
  if ns.demo or not VALID[level] or (area ~= "pvp" and area ~= "pve") then return end
  local m = mine()
  if not m then return end
  if m[area] == level or (m[area] == nil and level == "on") then return end
  m[area] = level ~= "on" and level or nil
  m.v = math.max(U.Now(), (m.v or 0) + 1)
  m.asked = true
  local r = record()
  store(G.MyKey(), r)
  if C.CanSend() then C.Send("PART", r) end
  if ns.UI then
    if ns.UI.MarkNav then ns.UI.MarkNav() end
    if ns.UI.Refresh then ns.UI.Refresh() end
  end
  if ns.Events and ns.Events.CheckInvites then ns.SafeCall("invites", ns.Events.CheckInvites) end
  ns.Fire("PART_CHANGED", area, level)
end

-- newest change this client knows (for the HELLO sync)
function P.MaxV()
  local s = guildStore()
  local m = 0
  for _, r in pairs(s or {}) do m = math.max(m, tonumber(r.v) or 0) end
  return m
end
function P.Own() local m = mine(); if m and m.v then return record() end end

C.On("PART", function(data, from)
  if type(data) ~= "table" or from == G.MyKey() then return end
  if store(from, data) then
    ns.Fire("PART_CHANGED")
    if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
  end
end)

-- relay by the leadership for members who were offline
C.On("PARTR", function(data, from)
  if type(data) ~= "table" or type(data.k) ~= "string" or not G.IsLead(from) or data.k == G.MyKey() then return end
  if store(data.k, data) then ns.Fire("PART_CHANGED") end
end)

C.On("HELLO", function(data, from)
  if type(data) ~= "table" or from == G.MyKey() then return end
  if type(data.pa) == "table" and store(from, data.pa) then ns.Fire("PART_CHANGED") end
  if not G.IsLead() then return end
  local since = tonumber(data.pt) or 0
  local s = guildStore()
  if not s then return end
  ns.Schedule("gemPartAnswer" .. tostring(from), 4 + math.random() * 5, function()
    local n = 0
    for k, r in pairs(s) do
      if (r.v or 0) > since and k ~= from and (r.pvp ~= "on" or r.pve ~= "on") and n < 40 then
        n = n + 1
        C.Send("PARTR", { k = k, pvp = r.pvp, pve = r.pve, v = r.v })
      end
    end
  end)
end)

-- once per character: a notice under the bell that the choice exists
ns.On("ACTIVATED", function()
  ns.Schedule("gemPartAsk", 20, function()
    local m = mine()
    if ns.demo or not m or m.asked or not ns.Notices then return end
    if not (ns.Modules.Installed("pvp") or ns.Modules.Installed("pve")) then return end
    m.asked = true
    ns.Notices.Add({ key = "part:ask", gkey = "SET_PERSONAL", fmt = "PART_NOTICE", args = {}, view = "settings" })
  end)
end)

-- badges for the member list ("PvP off", "Raids quiet" ...)
function P.Badges(key)
  local out = {}
  for _, a in ipairs(P.AREAS) do
    local lv = P.Of(key, a)
    if lv ~= "on" then
      out[#out + 1] = { text = ns.L["PART_BADGE_" .. a:upper() .. "_" .. lv:upper()], col = lv == "off" and "c8704a" or "a89878", part = a }
    end
  end
  return out
end
