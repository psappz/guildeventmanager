local ADDON, ns = ...
-- Notices behind the bell in the window header: new events, a duel that waits
-- for its witness, a new bounty, a raid line-up ... Kept per character for 7
-- days, at most 30. Modules add their own with API.AddNotice.
local U = ns.U
local N = {}
ns.Notices = N

local KEEP, MAX = 7 * 86400, 30

local function store()
  if not ns.db then return {} end
  ns.db.notices = ns.db.notices or {}
  return ns.db.notices
end

local function prune()
  local list, now = store(), U.Now()
  for i = #list, 1, -1 do
    if now - (list[i].at or 0) > KEEP then table.remove(list, i) end
  end
  while #list > MAX do table.remove(list, 1) end
end

-- n = { key, group, text, view = "events" | open = function, ev = event id }
-- key: one notice per key (a newer one replaces the older)
-- 1.0: a notice may keep its text as a locale key with arguments (fmt, args,
-- gkey); it is then built when shown, in the language set at that moment.
-- An argument is a value, or { k = "LOCALE_KEY" }, { t = time }, { mod = id },
-- { mods = { id, ... } }, { ga = id, tier = n } (guild achievement).
local function arg(a)
  if type(a) ~= "table" then return a end
  local L = ns.L
  if a.k then return L[a.k] or a.k end
  if a.t then return U.FormatTime(a.t) end
  if a.mod then
    local def = ns.Modules.modules[a.mod]
    local info = ns.Catalog and ns.Catalog.Info(a.mod)
    return (def and (def.name or (def.nameKey and L[def.nameKey]))) or (info and info.name) or a.mod
  end
  if a.mods then
    local out = {}
    for _, id in ipairs(a.mods) do out[#out + 1] = arg({ mod = id }) end
    return table.concat(out, ", ")
  end
  if a.ga and ns.GuildAch then
    local def = ns.GuildAch.Def(a.ga)
    return (def and ns.GuildAch.Name(def) or a.ga) .. (a.tier and (" · " .. ns.GuildAch.TierName(a.tier)) or "")
  end
  return ""
end

function N.Text(n)
  if n.fmt and ns.L[n.fmt] and ns.L[n.fmt] ~= n.fmt then
    local args = {}
    for i, a in ipairs(n.args or {}) do args[i] = arg(a) end
    local ok, t = pcall(string.format, ns.L[n.fmt], unpack(args))
    if ok then
      -- a module notice says live whether the module is missing here
      if n.mod and ns.Modules and not ns.Modules.Installed(n.mod) and not (ns.Catalog and ns.Catalog.IsCore(n.mod)) then
        t = t .. "  " .. U.Color(U.WARN, ns.L.MOD_NOT_INSTALLED)
      end
      return t
    end
  end
  return n.text or ""
end

function N.Group(n)
  if n.gkey and ns.L[n.gkey] then return ns.L[n.gkey] end
  return n.group or ""
end

function N.Add(n)
  if type(n) ~= "table" or not (n.text or n.fmt) then return end
  local list = store()
  if n.key then
    for i = #list, 1, -1 do if list[i].key == n.key then table.remove(list, i) end end
  end
  list[#list + 1] = { key = n.key, group = n.group, gkey = n.gkey, fmt = n.fmt, args = n.args, text = n.text or N.Text(n),
    view = n.view, ev = n.ev, mod = n.mod, at = n.at or U.Now(), read = false }
  if n.open then N.handlers = N.handlers or {}; N.handlers[n.key or n.text] = n.open end
  prune()
  ns.Fire("NOTICE", n)
  if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
end

function N.Remove(key)
  local list = store()
  for i = #list, 1, -1 do if list[i].key == key then table.remove(list, i) end end
  if ns.UI and ns.UI.Refresh then ns.UI.Refresh() end
end

-- newest first
function N.List()
  prune()
  local out = {}
  local list = store()
  for i = #list, 1, -1 do out[#out + 1] = list[i] end
  return out
end

function N.Unread()
  local n = 0
  for _, x in ipairs(store()) do if not x.read then n = n + 1 end end
  return n
end

function N.MarkRead()
  for _, x in ipairs(store()) do x.read = true end
  if ns.Minimap and ns.Minimap.UpdateDot then ns.SafeCall("minimapDot", ns.Minimap.UpdateDot) end
end

function N.Open(n)
  local fn = N.handlers and N.handlers[n.key or n.text]
  if fn then return ns.SafeCall("notice", fn) end
  if n.mod and ns.ModuleUI then return ns.ModuleUI.Show(n.mod) end   -- a new module of the guild
  if n.ev and ns.Events.Get(n.ev) and ns.UIEvents then
    ns.UI.Show("events")
    ns.UIEvents.OpenDetail(ns.Events.Get(n.ev))
    return
  end
  if n.view then ns.UI.Show(n.view) end
end
