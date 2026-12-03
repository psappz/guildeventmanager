local ADDON, ns = ...
-- 1.1: the modules by the author of GuildEventManager come in the same
-- download (own addon folders, "LoadOnDemand"). The guild master switches
-- them on for the guild (profile, synced); every client then loads the
-- switched-on ones – out of combat, without /reload. Modules of other
-- developers stay separate downloads and are not touched here.
local U, G = ns.U, ns.Guild
local B = {}
ns.Bundled = B

B.LIST = {
  { id = "fishing", addon = "GuildEventManager_Fishing", nameKey = "SU_M_FISHING" },
  { id = "holidays", addon = "GuildEventManager_Holidays", nameKey = "SU_M_HOLIDAYS" },
  { id = "management", addon = "GuildEventManager_Management", nameKey = "SU_M_MANAGEMENT" },
  { id = "market", addon = "GuildEventManager_Marketplace", nameKey = "SU_M_MARKET" },
}
B.BY_ID = {}
for _, m in ipairs(B.LIST) do B.BY_ID[m.id] = m end

local function api(name) return (C_AddOns and C_AddOns[name]) or _G[name] end

function B.Is(id) return B.BY_ID[id] ~= nil end
function B.Name(id) local m = B.BY_ID[id]; return m and (ns.L[m.nameKey] or m.id) or id end

-- is the module's folder there (part of this download)?
function B.OnDisk(id)
  local m = B.BY_ID[id]
  local fn = api("GetAddOnInfo")
  if not (m and fn) then return false end
  local ok, name, _, _, _, reason = pcall(fn, m.addon)
  return ok and name ~= nil and reason ~= "MISSING"
end

function B.Loaded(id)
  local m = B.BY_ID[id]
  local fn = api("IsAddOnLoaded")
  return m ~= nil and fn ~= nil and fn(m.addon) and true or false
end

-- switched on for the guild? Not set yet (guilds from 1.0): on when the guild's
-- module catalogue already knows it (it was installed by a manager then)
local function enabledIn(p, id)
  if type(p.modsOn) == "table" and p.modsOn[id] ~= nil then return p.modsOn[id] and true or false end
  return type(p.mods) == "table" and p.mods[id] ~= nil
end
function B.Enabled(id) return enabledIn(ns.Profile.Get(), id) end

-- 1.1.1: the switched-on modules of a profile as one string ("fishing,market"),
-- so a profile change by somebody else than the guild master can be checked
function B.State(p)
  local on = {}
  for _, m in ipairs(B.LIST) do if enabledIn(p, m.id) then on[#on + 1] = m.id end end
  return table.concat(on, ",")
end

-- 1.1.1: a guild from 1.0 (no switches yet) gets them written down by its guild
-- master, so the officers' module catalogue no longer decides
function B.Freeze()
  if not G.IsLeader() or not G.IsActivated() then return end
  local p = ns.Profile.Get()
  if type(p.modsOn) == "table" then return end
  ns.Profile.Update(function(pr)
    pr.modsOn = {}
    for _, m in ipairs(B.LIST) do pr.modsOn[m.id] = enabledIn(pr, m.id) end
  end)
end

-- guild master only
function B.SetEnabled(id, on)
  if not B.Is(id) then return false end
  if not G.IsLeader() then U.Print(ns.L.AREA_ONLY_GM); return false end
  local ok = ns.Profile.Update(function(p)
    p.modsOn = type(p.modsOn) == "table" and p.modsOn or {}
    p.modsOn[id] = on and true or false
    -- switched off: out of the guild's catalogue as well (no "not installed" notices)
    if not on and p.mods then p.mods[id] = nil end
  end)
  B.Sync()
  -- the guild's catalogue (info cards, notices) follows shortly after loading
  ns.Schedule("gemBundledCat", 2, function() ns.SafeCall("catalogSync", ns.Catalog.Sync) end)
  return ok
end

local told = {}
local pending = false

-- loads the switched-on modules (not in combat: then after the fight)
function B.Sync()
  -- 1.1.2: the preview (members of a guild that is not activated, players
  -- without a guild) loads no modules – addons cannot be unloaded again, so
  -- they kept running after the preview. The demo (/gem debug demo) still does.
  if ns.preview then return end
  if not G.IsActivated() and not ns.demo then return end
  if InCombatLockdown and InCombatLockdown() then pending = true; return end
  pending = false
  local load = api("LoadAddOn")
  if not load then return end
  local loadedNow = {}
  for _, m in ipairs(B.LIST) do
    if (ns.demo or B.Enabled(m.id)) and not B.Loaded(m.id) and B.OnDisk(m.id) then
      local ok, res, reason = pcall(load, m.addon)
      if ok and res then
        loadedNow[#loadedNow + 1] = B.Name(m.id)
      elseif not told[m.id] then
        told[m.id] = true
        U.Print(U.Color(U.WARN, ns.L.BM_FAILED:format(B.Name(m.id), tostring(ok and reason or res))))
      end
    end
  end
  if #loadedNow > 0 and B.announce and not G.IsLeader() then U.Print(ns.L.BM_LOADED:format(table.concat(loadedNow, ", "))) end
  B.announce = true      -- the first loading after login is quiet
end

ns.On("ACTIVATED", function() ns.SafeCall("bundled", B.Sync); ns.Schedule("gemBundledFreeze", 5, B.Freeze) end)
ns.On("PROFILE_CHANGED", function() ns.Schedule("gemBundled", 0.5, B.Sync) end)

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent", function() if pending then ns.SafeCall("bundled", B.Sync) end end)
