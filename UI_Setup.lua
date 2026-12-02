local ADDON, ns = ...
-- 1.0: guided setup for the guild master (9 steps) and a short introduction
-- for officers after a fresh installation.
--
-- * The setup opens by itself when the guild master opens the window in a guild
--   that is not activated yet. Guilds that are already active do not get it
--   (it can be started by hand: Settings » Run setup again).
-- * Progress per guild in ns.db.setup[storeKey] = { step, skip = {}, done }.
-- * Nothing is sent by the setup itself except what the guild master clicks
--   (guild chat, message of the day).
local U, G, T, W, UI = ns.U, ns.Guild, ns.Theme, ns.W, ns.UI
local L = ns.L
local SU = {}
ns.Setup = SU

local STEPS = 9
local PRESETS = { { 5, 10 }, { 10, 15 }, { 15, 25 } }
-- official add-on modules: id, CurseForge slug, emoji for the Discord post
SU.MODULES = {
  { "fishing", "guildeventmanager-fishing", "🎣", "SU_M_FISHING" },
  { "holidays", "guildeventmanager-holidays", "🎄", "SU_M_HOLIDAYS" },
  { "management", "guildeventmanager-management", "📋", "SU_M_MANAGEMENT" },
  { "market", "guildeventmanager-marketplace", "🛒", "SU_M_MARKET" },
}
SU.CF = "https://www.curseforge.com/wow/addons/"

local function state()
  local key = G.StoreKey(true)
  if not key or not ns.db then return nil end
  ns.db.setup = ns.db.setup or {}
  return ns.db.setup[key], key
end

local function newState()
  local _, key = state()
  if not key then return nil end
  ns.db.setup[key] = { step = 1, skip = {} }
  return ns.db.setup[key]
end

-- should the setup open by itself?
function SU.Wanted()
  if ns.demo or not G.RealInGuild() or not G.RealIsLeader() then return false end
  local st = state()
  if st then return not st.done end
  return not G.IsActivated()
end

---------------------------------------------------------------------------
-- Frame: covers side bar and body of the main window
---------------------------------------------------------------------------
local ov
local function btn(parent, text, primary, w)
  local b = W.Button(parent, text, primary, 24)
  if w then b:SetWidth(w) end
  return b
end

local function text(parent, size, color, w)
  local t = W.Text(parent, size or 12, color or "text")
  t:SetJustifyH("LEFT"); t:SetSpacing(3)
  if w then t:SetWidth(w) end
  return t
end

-- a framed box with a text (and an optional button on the right)
local function infoBox(parent, w)
  local b = W.Box(parent, w, 40, "panel2")
  b.text = text(b, 12, "text"); b.text:SetPoint("TOPLEFT", 10, -8); b.text:SetPoint("RIGHT", -10, 0)
  function b:Fit(extra) self:SetHeight(16 + self.text:GetStringHeight() + (extra or 0)) end
  return b
end

local build = {}     -- step -> function(f) building the step's widgets
local refresh = {}   -- step -> function(f)

local function build_ov(win)
  local o = CreateFrame("Frame", nil, win)
  o:SetPoint("TOPLEFT", win.side, "TOPLEFT", 0, 0)
  o:SetPoint("BOTTOMRIGHT", win.body, "BOTTOMRIGHT", 0, 0)
  o:SetFrameLevel(win.body:GetFrameLevel() + 60)
  o:EnableMouse(true)
  local dim = o:CreateTexture(nil, "BACKGROUND")
  dim:SetAllPoints(); dim:SetColorTexture(0, 0, 0, 0.72)
  local th = T.Current()
  local card = W.Box(o, 660, 470, "panel")
  card:SetPoint("CENTER", win.body, "CENTER", 0, 0)
  card:SetBackdropBorderColor(th.title[1], th.title[2], th.title[3], 1)
  o.card = card
  -- progress
  o.dots = {}
  for i = 1, STEPS do
    local d = card:CreateTexture(nil, "ARTWORK")
    d:SetHeight(4)
    local wdt = (660 - 44 - (STEPS - 1) * 4) / STEPS
    d:SetWidth(wdt); d:SetPoint("TOPLEFT", 22 + (i - 1) * (wdt + 4), -16)
    o.dots[i] = d
  end
  o.close = W.Close(card, function() SU.Pause() end)
  o.close:SetPoint("TOPRIGHT", -8, -24)
  o.head = W.Text(card, 20, "title")
  o.head:SetFont("Fonts\\MORPHEUS.TTF", 22, "")
  o.head:SetPoint("TOPLEFT", 22, -30); o.head:SetPoint("RIGHT", -48, 0); o.head:SetJustifyH("LEFT")
  -- step area
  o.area = CreateFrame("Frame", nil, card)
  o.area:SetPoint("TOPLEFT", 22, -64); o.area:SetPoint("BOTTOMRIGHT", -22, 52)
  o.steps = {}
  -- bottom bar
  local line = card:CreateTexture(nil, "ARTWORK")
  line:SetColorTexture(th.line[1], th.line[2], th.line[3], 0.7); line:SetHeight(1)
  line:SetPoint("BOTTOMLEFT", 22, 46); line:SetPoint("BOTTOMRIGHT", -22, 46)
  o.back = btn(card, L.SU_BACK, false, 90); o.back:SetPoint("BOTTOMLEFT", 22, 14)
  o.pos = W.Text(card, 11, "muted"); o.pos:SetPoint("LEFT", o.back, "RIGHT", 10, 0)
  o.next = btn(card, L.SU_NEXT, true, 150); o.next:SetPoint("BOTTOMRIGHT", -22, 14)
  o.skip = btn(card, L.SU_SKIP, false, 110); o.skip:SetPoint("RIGHT", o.next, "LEFT", -8, 0)
  o.back:SetScript("OnClick", function() SU.Go(-1) end)
  o.skip:SetScript("OnClick", function() SU.Skip() end)
  o.next:SetScript("OnClick", function() if o.nextFn then o.nextFn() else SU.Go(1) end end)
  -- the activation step checks the guild info while open
  local acc = 0
  o:SetScript("OnUpdate", function(self, el)
    acc = acc + el
    if acc < 2 then return end
    acc = 0
    local st = state()
    if st and st.step == 2 and not G.IsActivated() then
      self.polls = (self.polls or 0) + 1
      if self.polls % 3 == 0 then G.RequestRoster() end
      G.markerRead = nil
      ns.CheckActivation()
      SU.Refresh()
    end
  end)
  o:Hide()
  win.setup = o
  return o
end

function SU.Refresh()
  local win = UI.Frame()
  local o = win and win.setup
  local st = state()
  if not (o and o:IsShown() and st) then return end
  local th = T.Current()
  local n = st.step
  for i, d in ipairs(o.dots) do
    local c = (i < n) and th.title or (i == n and th.accent or th.line)
    d:SetColorTexture(c[1], c[2], c[3], 1)
  end
  for i, f in pairs(o.steps) do f:SetShown(i == n) end
  local f = o.steps[n]
  if not f then
    f = CreateFrame("Frame", nil, o.area); f:SetAllPoints(o.area)
    build[n](f); o.steps[n] = f
  end
  f:Show()
  o.head:SetText(L["SU_" .. n .. "_T"])
  o.pos:SetText(L.SU_STEP:format(n, STEPS, L["SU_N" .. n]))
  o.back:SetShown(n > 1)
  o.skip:SetShown(n > 2 and n < STEPS)
  o.nextFn = nil
  o.next:Enable()
  if n == 1 then W.SetLabel(o.next, L.SU_START)
  elseif n == 2 then
    local on = G.IsActivated()
    W.SetLabel(o.next, on and L.SU_NEXT or L.SU_WAIT_ACT)
    if not on then o.next:Disable() end
  elseif n == STEPS then
    W.SetLabel(o.next, L.SU_FIRST_EVENT)
    o.nextFn = function() SU.Finish(true) end
  else W.SetLabel(o.next, L.SU_NEXT) end
  if refresh[n] then refresh[n](f) end
end

function SU.Go(d)
  local st = state()
  if not st then return end
  if d > 0 then st.skip[st.step] = nil end
  st.step = math.max(1, math.min(STEPS, st.step + d))
  SU.Refresh()
end

function SU.Skip()
  local st = state()
  if not st then return end
  st.skip[st.step] = true
  st.step = math.min(STEPS, st.step + 1)
  SU.Refresh()
end

function SU.Pause()
  local win = UI.Frame()
  if win and win.setup then win.setup:Hide() end
  local st = state()
  if st and not st.done then U.Print(L.SU_PAUSED:format(st.step)) end
end

function SU.Finish(newEvent)
  local st = state()
  if st then st.done = true end
  local win = UI.Frame()
  if win and win.setup then win.setup:Hide() end
  UI.Show("home")
  if newEvent and ns.EventsUI and ns.EventsUI.OpenEditor then
    ns.Schedule("gemSetupNewEvent", 0.2, function() ns.SafeCall("setupEvent", ns.EventsUI.OpenEditor, nil, nil, {}) end)
  end
end

-- open (force = by hand from the settings: starts at step 1 again)
function SU.Open(force)
  if not G.RealIsLeader() then return end
  local st = state()
  if force or not st or st.done then st = newState() end
  if not st then return end
  if not (UI.Frame() and UI.Frame():IsShown()) then UI.Show("home") end
  local win = UI.Frame()
  local o = win.setup or build_ov(win)
  o:Show()
  SU.Refresh()
end

ns.On("WINDOW_OPENED", function()
  if SU.Wanted() then ns.Schedule("gemSetupOpen", 0.05, function() ns.SafeCall("setup", SU.Open) end) end
  if SU.OfficerWanted() then ns.Schedule("gemIntroOpen", 0.05, function() ns.SafeCall("intro", SU.OpenIntro) end) end
end)

-- a chat line at login for a guild master who has not set up yet
local told
ns.On("ROSTER_READ", function()
  if told or not SU.Wanted() then return end
  told = true
  U.Print(L.SU_LOGIN:format(G.Name() or "?"))
end)

---------------------------------------------------------------------------
-- Step 1: welcome
---------------------------------------------------------------------------
build[1] = function(f)
  f.x = text(f, 13); f.x:SetPoint("TOPLEFT", 0, 0); f.x:SetPoint("RIGHT", 0, 0); f.x:SetText(L.SU_1_X)
  f.a = infoBox(f); f.a:SetPoint("TOPLEFT", f.x, "BOTTOMLEFT", 0, -14); f.a:SetPoint("RIGHT", 0, 0)
  f.a.text:SetText(L.SU_1_A); f.a:Fit()
  f.b = infoBox(f); f.b:SetPoint("TOPLEFT", f.a, "BOTTOMLEFT", 0, -8); f.b:SetPoint("RIGHT", 0, 0)
  f.b.text:SetText(L.SU_1_B); f.b:Fit()
end

---------------------------------------------------------------------------
-- Step 2: activate (why, copy, paste, live check)
---------------------------------------------------------------------------
local function showCode()
  local win = UI.Frame()
  if win and win.setup then win.setup.copied = true end
  W.Dialog({ text = L.SET_MARKER_TEXT, edit = true, editText = G.Marker() or G.NewMarker(), noCancel = true, accept = CLOSE or "OK" })
  SU.Refresh()
end

local function openGuild()
  local ok = false
  if ToggleGuildFrame then ok = pcall(ToggleGuildFrame) end
  if not ok and GuildFrame_Toggle then pcall(GuildFrame_Toggle) end
end

build[2] = function(f)
  f.why = infoBox(f); f.why:SetPoint("TOPLEFT", 0, 0); f.why:SetPoint("RIGHT", 0, 0)
  f.why.text:SetText(U.Color(T.Hex(T.Current().title), L.SU_2_WHY_T) .. "\n" .. L.SU_2_WHY_X); f.why:Fit()
  f.s1 = infoBox(f); f.s1:SetPoint("TOPLEFT", f.why, "BOTTOMLEFT", 0, -8); f.s1:SetPoint("RIGHT", 0, 0)
  f.s1.text:SetPoint("RIGHT", -190, 0)
  f.s1.b = btn(f.s1, L.SU_2_S1_B, false, 170); f.s1.b:SetPoint("TOPRIGHT", -8, -6)
  f.s1.b:SetScript("OnClick", showCode)
  f.s2 = infoBox(f); f.s2:SetPoint("TOPLEFT", f.s1, "BOTTOMLEFT", 0, -8); f.s2:SetPoint("RIGHT", 0, 0)
  f.s2.text:SetPoint("RIGHT", -190, 0)
  f.s2.b = btn(f.s2, L.SU_2_S2_B, false, 170); f.s2.b:SetPoint("TOPRIGHT", -8, -6)
  f.s2.b:SetScript("OnClick", openGuild)
  f.s3 = infoBox(f); f.s3:SetPoint("TOPLEFT", f.s2, "BOTTOMLEFT", 0, -8); f.s3:SetPoint("RIGHT", 0, 0)
end
refresh[2] = function(f)
  local th = T.Current()
  local o = UI.Frame().setup
  local gold = T.Hex(th.title)
  f.s1.text:SetText(U.Color(gold, "1  ") .. L.SU_2_S1 .. ((o.copied or G.IsActivated()) and ("  " .. U.Color(T.Hex(th.good), L.SU_2_COPIED)) or ""))
  f.s1:Fit(); if f.s1:GetHeight() < 36 then f.s1:SetHeight(36) end
  f.s2.text:SetText(U.Color(gold, "2  ") .. L.SU_2_S2 .. "\n" .. L.SU_2_S2_X .. "\n" .. U.Color(U.WARN, L.SU_2_NOT_MOTD))
  f.s2:Fit()
  local s
  if G.IsActivated() then s = U.Color(T.Hex(th.good), L.SU_2_OK)
  elseif G.MarkerInMotd() then s = U.Color(U.WARN, L.SU_2_MOTD)
  else s = U.Color(T.Hex(th.muted), L.SU_2_WAIT) end
  f.s3.text:SetText(U.Color(gold, "3  ") .. s); f.s3:Fit()
end

---------------------------------------------------------------------------
-- Step 3: who may run events
---------------------------------------------------------------------------
build[3] = function(f)
  f.x = text(f, 12); f.x:SetPoint("TOPLEFT", 0, 0); f.x:SetPoint("RIGHT", 0, 0); f.x:SetText(L.SU_3_X)
  local l = text(f, 11, "muted"); l:SetPoint("TOPLEFT", f.x, "BOTTOMLEFT", 0, -16); l:SetText(L.SU_3_RANK)
  f.rank = W.Dropdown(f, 240, function()
    local o = {}
    for i = 0, 9 do if G.rankNames[i] then o[#o + 1] = { i, i .. " · " .. G.rankNames[i] } end end
    return o
  end, function() return ns.Profile.Get().managerRank or 0 end, function(v)
    ns.Profile.Update(function(pr) pr.managerRank = v; pr.managerRankName = G.rankNames[v] end)
  end)
  f.rank:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -4)
  f.higher = W.Check(f, L.SU_3_HIGHER, function(self, on) ns.Profile.Update(function(pr) pr.managerHigher = on end) end)
  f.higher:SetPoint("LEFT", f.rank, "RIGHT", 14, 0)
  f.h = text(f, 11, "muted"); f.h:SetPoint("TOPLEFT", f.rank, "BOTTOMLEFT", 0, -14); f.h:SetPoint("RIGHT", 0, 0); f.h:SetText(L.SU_3_HINT)
end
refresh[3] = function(f)
  local pr = ns.Profile.Get()
  -- a sensible start: rank 1 and above
  if pr.managerRank == nil and G.rankNames[1] then
    ns.Profile.Update(function(p) p.managerRank = 1; p.managerRankName = G.rankNames[1]; p.managerHigher = true end)
  end
  f.rank:Refresh()
  f.higher:SetChecked(ns.Profile.Get().managerHigher)
end

---------------------------------------------------------------------------
-- Step 4: points
---------------------------------------------------------------------------
build[4] = function(f)
  f.x = text(f, 12); f.x:SetPoint("TOPLEFT", 0, 0); f.x:SetPoint("RIGHT", 0, 0); f.x:SetText(L.SU_4_X)
  f.opts = {}
  for i = 1, 3 do
    local b = W.Box(f, 196, 60, "panel2")
    b:SetPoint("TOPLEFT", f.x, "BOTTOMLEFT", (i - 1) * 206, -14)
    b:EnableMouse(true)
    b.t = W.Text(b, 14, "title"); b.t:SetPoint("TOPLEFT", 10, -10); b.t:SetText(L["SU_4_P" .. i])
    b.x = W.Text(b, 11, "muted"); b.x:SetPoint("TOPLEFT", b.t, "BOTTOMLEFT", 0, -6)
    b.x:SetText(L.SU_4_PX:format(PRESETS[i][1], PRESETS[i][2]))
    b:SetScript("OnMouseUp", function()
      ns.Profile.Update(function(pr) pr.pts.participate = PRESETS[i][1]; pr.pts.lead = PRESETS[i][2] end)
      SU.Refresh()
    end)
    f.opts[i] = b
  end
  local l = text(f, 11, "muted"); l:SetPoint("TOPLEFT", f.opts[1], "BOTTOMLEFT", 0, -18); l:SetText(L.SU_4_SEASON)
  f.season = W.Dropdown(f, 194, function()
    return { { "2weeks", L.SEASON_2weeks }, { "month", L.SEASON_month }, { "quarter", L.SEASON_quarter } }
  end, function() return ns.Profile.Get().season end, function(v) ns.Profile.Update(function(pr) pr.season = v end) end)
  f.season:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -4)
  f.sx = text(f, 11, "muted"); f.sx:SetPoint("LEFT", f.season, "RIGHT", 12, 0); f.sx:SetText(L.SU_4_SEASON_X)
end
refresh[4] = function(f)
  local th = T.Current()
  local pts = ns.Profile.Get().pts or {}
  for i, b in ipairs(f.opts) do
    local on = pts.participate == PRESETS[i][1] and pts.lead == PRESETS[i][2]
    local c = on and th.title or th.line
    b:SetBackdropBorderColor(c[1], c[2], c[3], 1)
  end
  f.season:Refresh()
end

---------------------------------------------------------------------------
-- Step 5: areas (PvP, raids)
---------------------------------------------------------------------------
local function areaOn(kind)
  for _, t in ipairs(ns.Modules.AllTypes()) do
    if t.module == kind or t.area == kind then
      if ns.Profile.IsTypeActive(t.id) and (not t.area or ns.Catalog.AreaOn(t.module, t.area)) then return true end
    end
  end
  return false
end

local function setArea(kind, on)
  ns.Profile.Update(function(pr)
    pr.activeTypes = pr.activeTypes or {}
    for _, t in ipairs(ns.Modules.AllTypes()) do
      if t.module == kind or t.area == kind then pr.activeTypes[t.id] = on end
    end
    pr.areas = type(pr.areas) == "table" and pr.areas or {}
    for id in pairs(ns.Modules.modules) do
      for _, a in ipairs(ns.Catalog.Areas(id)) do
        if a.id == kind then
          pr.areas[id] = type(pr.areas[id]) == "table" and pr.areas[id] or {}
          pr.areas[id][kind] = on and true or nil
        end
      end
    end
  end)
end

build[5] = function(f)
  f.x = text(f, 12); f.x:SetPoint("TOPLEFT", 0, 0); f.x:SetPoint("RIGHT", 0, 0); f.x:SetText(L.SU_5_X)
  f.c = {}
  local prev = f.x
  for _, k in ipairs({ "pvp", "pve" }) do
    local b = infoBox(f); b:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, prev == f.x and -14 or -8); b:SetPoint("RIGHT", 0, 0)
    b.text:SetPoint("TOPLEFT", 32, -8)
    b.text:SetText(U.Color(T.Hex(T.Current().title), L["SU_5_" .. k:upper()]) .. "  " .. L["SU_5_" .. k:upper() .. "_X"]); b:Fit()
    b.chk = W.Check(b, "", function(self, on) setArea(k, on); SU.Refresh() end)
    b.chk:SetPoint("TOPLEFT", 10, -9)
    f.c[k] = b; prev = b
  end
  f.h = text(f, 11, "muted"); f.h:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -12); f.h:SetPoint("RIGHT", 0, 0); f.h:SetText(L.SU_5_HINT)
end
refresh[5] = function(f)
  for k, b in pairs(f.c) do b.chk:SetChecked(areaOn(k)) end
end

---------------------------------------------------------------------------
-- Step 6: ranks for twinks, inactive members, bank characters
---------------------------------------------------------------------------
local function funcRank(base)
  local r = ns.Struct.Ranks(base)
  return r[1] or -1
end
local function setFuncRank(base, v)
  ns.Struct.Edit(function(st)
    for _, fn in ipairs(st.funcs or {}) do
      if fn.base == base then fn.ranks = (v >= 0) and { v } or {} end
    end
    for _, r in ipairs(st.ranks or {}) do
      if r.wow == v and (base == "twink" or base == "bank") then r.out = true end
    end
  end)
end

build[6] = function(f)
  f.x = text(f, 12); f.x:SetPoint("TOPLEFT", 0, 0); f.x:SetPoint("RIGHT", 0, 0); f.x:SetText(L.SU_6_X)
  f.d = {}
  local prev = f.x
  for i, base in ipairs({ "twink", "inactive", "bank" }) do
    local l = text(f, 12); l:SetPoint("TOPLEFT", f.x, "BOTTOMLEFT", 0, -20 - (i - 1) * 32); l:SetWidth(190)
    l:SetText(L["SU_6_" .. base:upper()])
    local dd = W.Dropdown(f, 220, function()
      local o = { { -1, L.SU_6_NONE } }
      for r = 1, 9 do if G.rankNames[r] then o[#o + 1] = { r, r .. " · " .. G.rankNames[r] } end end
      return o
    end, function() return funcRank(base) end, function(v) setFuncRank(base, v) end)
    dd:SetPoint("LEFT", l, "LEFT", 200, 0)
    f.d[base] = dd; prev = l
  end
  f.h = text(f, 11, "muted"); f.h:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -22); f.h:SetPoint("RIGHT", 0, 0); f.h:SetText(L.SU_6_HINT)
end
refresh[6] = function(f) for _, dd in pairs(f.d) do dd:Refresh() end end

---------------------------------------------------------------------------
-- Step 7: modules
---------------------------------------------------------------------------
local function modName(m) return L[m[4]] or m[1] end
local function copyLink(url)
  W.Dialog({ text = L.SU_7_COPY, edit = true, editText = url, noCancel = true, accept = CLOSE or "OK" })
end

build[7] = function(f)
  f.x = text(f, 12); f.x:SetPoint("TOPLEFT", 0, 0); f.x:SetPoint("RIGHT", 0, 0); f.x:SetText(L.SU_7_X)
  f.rows = {}
  for i, m in ipairs(SU.MODULES) do
    local r = CreateFrame("Frame", nil, f); r:SetHeight(28)
    r:SetPoint("TOPLEFT", f.x, "BOTTOMLEFT", 0, -14 - (i - 1) * 30); r:SetPoint("RIGHT", 0, 0)
    -- 1.1: every module comes with GuildEventManager; the guild master switches it on
    r.c = W.Check(r, modName(m), function(_, on) ns.Bundled.SetEnabled(m[1], on); SU.Refresh() end)
    r.c:SetPoint("LEFT", 2, 0)
    r.s = W.Text(r, 11, "muted"); r.s:SetPoint("LEFT", 200, 0); r.s:SetPoint("RIGHT", 0, 0); r.s:SetJustifyH("LEFT")
    r.s:SetText(L[m[4] .. "_X"] or "")
    f.rows[i] = r
  end
  f.h = text(f, 11, "muted"); f.h:SetPoint("TOPLEFT", f.x, "BOTTOMLEFT", 0, -14 - #SU.MODULES * 30 - 8); f.h:SetPoint("RIGHT", 0, 0)
  f.h:SetText(L.SU_7_HINT)
end
refresh[7] = function(f)
  for i, m in ipairs(SU.MODULES) do f.rows[i].c:SetChecked(ns.Bundled.Enabled(m[1])) end
end

---------------------------------------------------------------------------
-- Step 8: tell the guild (guild chat, message of the day, Discord post)
---------------------------------------------------------------------------
function SU.DiscordText()
  local guild = G.Name() or "?"
  local out = { L.SU_D_HEAD:format(guild), "", L.SU_D_HOW, L.SU_D_S1:format(SU.CF .. "guildeventmanager") }
  -- 1.1: the modules are part of the download; name the ones the guild uses
  local mods = {}
  for _, m in ipairs(SU.MODULES) do
    if ns.Bundled.Enabled(m[1]) then mods[#mods + 1] = m[3] .. " " .. modName(m) end
  end
  if #mods > 0 then out[#out + 1] = L.SU_D_MODS:format(table.concat(mods, " · ")) end
  out[#out + 1] = L.SU_D_LAST:format(2)
  out[#out + 1] = ""
  out[#out + 1] = L.SU_D_WHAT
  out[#out + 1] = L.SU_D_TAIL:format(G.Display(G.MyKey()) or "?")
  return table.concat(out, "\n")
end

build[8] = function(f)
  f.x = text(f, 12); f.x:SetPoint("TOPLEFT", 0, 0); f.x:SetPoint("RIGHT", 0, 0); f.x:SetText(L.SU_8_X)
  f.tabC = btn(f, L.SU_8_TAB_CHAT, false, 140); f.tabC:SetPoint("TOPLEFT", f.x, "BOTTOMLEFT", 0, -12)
  f.tabD = btn(f, L.SU_8_TAB_DISCORD, false, 140); f.tabD:SetPoint("LEFT", f.tabC, "RIGHT", 6, 0)
  f.tabC:SetScript("OnClick", function() f.tab = "chat"; SU.Refresh() end)
  f.tabD:SetScript("OnClick", function() f.tab = "discord"; SU.Refresh() end)
  -- guild chat
  f.chat = CreateFrame("Frame", nil, f); f.chat:SetPoint("TOPLEFT", f.tabC, "BOTTOMLEFT", 0, -10); f.chat:SetPoint("BOTTOMRIGHT", 0, 0)
  f.msg = infoBox(f.chat); f.msg:SetPoint("TOPLEFT", 0, 0); f.msg:SetPoint("RIGHT", 0, 0)
  f.msg.text:SetText(L.SU_8_CHAT); f.msg:Fit()
  f.send = btn(f.chat, L.SU_8_SEND, true, 200); f.send:SetPoint("TOPLEFT", f.msg, "BOTTOMLEFT", 0, -10)
  f.send:SetScript("OnClick", function()
    if f.sent then return end
    f.sent = true
    pcall(SendChatMessage, L.SU_8_CHAT, "GUILD")
    SU.Refresh()
  end)
  f.motdB = btn(f.chat, L.SU_8_MOTD, false, 200); f.motdB:SetPoint("LEFT", f.send, "RIGHT", 8, 0)
  f.motdB:SetScript("OnClick", function()
    W.Dialog({ text = L.SU_8_MOTD_Q:format(L.SU_8_MOTDTXT), accept = L.SU_8_MOTD, onAccept = function()
      local ok = GuildSetMOTD and pcall(GuildSetMOTD, L.SU_8_MOTDTXT)
      if not ok then copyLink(L.SU_8_MOTDTXT) end
      f.motdSet = ok and true or nil
      SU.Refresh()
    end })
  end)
  f.note = text(f.chat, 11, "muted"); f.note:SetPoint("TOPLEFT", f.send, "BOTTOMLEFT", 0, -10); f.note:SetText(L.SU_8_ONCLICK)
  -- Discord
  f.dc = CreateFrame("Frame", nil, f); f.dc:SetPoint("TOPLEFT", f.tabC, "BOTTOMLEFT", 0, -10); f.dc:SetPoint("BOTTOMRIGHT", 0, 0)
  f.edit = W.Edit(f.dc, 600, 190, true); f.edit:SetPoint("TOPLEFT", 0, 0); f.edit:SetPoint("RIGHT", 0, 0)
  f.edit:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
  f.edit:SetScript("OnTextChanged", function(self, user) if user then self:SetText(SU.DiscordText()); self:HighlightText() end end)
  f.copy = btn(f.dc, L.SU_8_COPY, true, 160); f.copy:SetPoint("TOPLEFT", f.edit, "BOTTOMLEFT", 0, -10)
  f.copy:SetScript("OnClick", function() f.edit:SetFocus(); f.edit:HighlightText() end)
  f.cx = text(f.dc, 11, "muted"); f.cx:SetPoint("LEFT", f.copy, "RIGHT", 10, 0); f.cx:SetText(L.SU_8_COPY_X)
  f.tab = "chat"
end
refresh[8] = function(f)
  local th = T.Current()
  f.chat:SetShown(f.tab == "chat"); f.dc:SetShown(f.tab == "discord")
  for _, x in ipairs({ { f.tabC, "chat" }, { f.tabD, "discord" } }) do
    local c = (f.tab == x[2]) and th.title or th.line
    x[1]:SetBackdropBorderColor(c[1], c[2], c[3], 1)
  end
  W.SetLabel(f.send, f.sent and L.SU_8_SENT or L.SU_8_SEND)
  if f.tab == "discord" and not f.edit:HasFocus() then f.edit:SetText(SU.DiscordText()) end
end

---------------------------------------------------------------------------
-- Step 9: done
---------------------------------------------------------------------------
build[9] = function(f)
  f.x = text(f, 13); f.x:SetPoint("TOPLEFT", 0, 0); f.x:SetPoint("RIGHT", 0, 0); f.x:SetText(L.SU_9_X)
  f.list = infoBox(f); f.list:SetPoint("TOPLEFT", f.x, "BOTTOMLEFT", 0, -12); f.list:SetPoint("RIGHT", 0, 0)
  f.h = text(f, 11, "muted"); f.h:SetPoint("TOPLEFT", f.list, "BOTTOMLEFT", 0, -10); f.h:SetPoint("RIGHT", 0, 0); f.h:SetText(L.SU_9_LATER)
  f.home = btn(f, L.SU_HOME, false, 160); f.home:SetPoint("TOPLEFT", f.h, "BOTTOMLEFT", 0, -12)
  f.home:SetScript("OnClick", function() SU.Finish(false) end)
end
refresh[9] = function(f)
  local th = T.Current()
  local st = state()
  local lines = {}
  for i = 2, STEPS - 1 do
    local mark = st.skip[i] and U.Color(U.WARN, "–  " .. L.SU_9_SKIPPED .. ":") or U.Color(T.Hex(th.good), "✓")
    lines[#lines + 1] = mark .. "  " .. L["SU_N" .. i]
  end
  f.list.text:SetText(table.concat(lines, "\n")); f.list:Fit()
end

---------------------------------------------------------------------------
-- Officers: a short introduction in three cards after a fresh installation
---------------------------------------------------------------------------
function SU.OfficerWanted()
  if ns.demo or not ns.db or not ns.db.introPending then return false end
  if time() - ns.db.introPending > 14 * 86400 then ns.db.introPending = nil; return false end
  return G.IsActivated() and G.IsManager() and not G.RealIsLeader()
end

function SU.OpenIntro()
  local win = UI.Frame()
  if not win then return end
  local o = win.intro
  if not o then
    o = CreateFrame("Frame", nil, win)
    o:SetPoint("TOPLEFT", win.side, "TOPLEFT", 0, 0); o:SetPoint("BOTTOMRIGHT", win.body, "BOTTOMRIGHT", 0, 0)
    o:SetFrameLevel(win.body:GetFrameLevel() + 60); o:EnableMouse(true)
    local dim = o:CreateTexture(nil, "BACKGROUND"); dim:SetAllPoints(); dim:SetColorTexture(0, 0, 0, 0.72)
    local th = T.Current()
    local card = W.Box(o, 520, 300, "panel"); card:SetPoint("CENTER", win.body, "CENTER", 0, 0)
    card:SetBackdropBorderColor(th.title[1], th.title[2], th.title[3], 1)
    o.small = W.Text(card, 11, "muted"); o.small:SetPoint("TOPLEFT", 22, -18); o.small:SetText(L.OI_HEAD)
    o.head = W.Text(card, 20, "title"); o.head:SetFont("Fonts\\MORPHEUS.TTF", 22, "")
    o.head:SetPoint("TOPLEFT", 22, -38); o.head:SetPoint("RIGHT", -22, 0); o.head:SetJustifyH("LEFT")
    o.text = W.Text(card, 13, "text"); o.text:SetPoint("TOPLEFT", o.head, "BOTTOMLEFT", 0, -14); o.text:SetPoint("RIGHT", -22, 0)
    o.text:SetJustifyH("LEFT"); o.text:SetSpacing(4)
    o.pos = W.Text(card, 11, "muted"); o.pos:SetPoint("BOTTOMLEFT", 22, 20)
    o.next = btn(card, L.OI_NEXT, true, 140); o.next:SetPoint("BOTTOMRIGHT", -22, 14)
    o.next:SetScript("OnClick", function()
      if o.n < 3 then o.n = o.n + 1; SU.RefreshIntro() else o:Hide() end
    end)
    win.intro = o
  end
  ns.db.introPending = nil
  o.n = 1
  o:Show()
  SU.RefreshIntro()
end

function SU.RefreshIntro()
  local o = UI.Frame() and UI.Frame().intro
  if not o then return end
  o.head:SetText(L["OI_" .. o.n .. "_T"])
  o.text:SetText(L["OI_" .. o.n .. "_X"])
  o.pos:SetText(o.n .. " / 3")
  W.SetLabel(o.next, o.n < 3 and L.OI_NEXT or L.OI_DONE)
end

---------------------------------------------------------------------------
-- The code disappeared from the guild info: tell the leadership
---------------------------------------------------------------------------
ns.On("MARKER_LOST", function(code)
  if not (G.RealIsLeader() or G.IsLead()) then return end
  U.Print(U.Color(U.WARN, L.MARKER_LOST:format(tostring(code))))
end)
