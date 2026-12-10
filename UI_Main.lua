local ADDON, ns = ...
-- Main window: header (crest, guild, bell, settings), sidebar with the guild's
-- own areas and one entry per module, sub-tabs inside an entry, and the family
-- bar at the bottom like in the other Manager addons.
--
-- Entries (sidebar) hold one or more views (tabs). Modules add an entry with
-- UI.AddModule; UI.AddTab stays as the short form (one entry with one view, or
-- one more view in an existing entry with def.parent).
local U, G, T, W = ns.U, ns.Guild, ns.Theme, ns.W
local UI = {}
ns.UI = UI

UI.views = {}      -- view id -> { label = fn, build = fn(parent), refresh = fn(panel) }
UI.entries = {}    -- entry id -> { id, label = fn, icon, group, order, tabs = { view ids }, badge = fn, hidden }
UI.entryOf = {}    -- view id -> entry id
local win

local W_WIDTH, W_HEIGHT, SIDE = 1080, 620, 184
local PREVIEW_H = 86   -- the hint above the sample guild (window grows by this)

-- the guild's own areas, in this order
local CORE = { "home", "events", "ledger", "gp", "ach", "banner" }
local CORE_ICONS = {
  home = "home", events = "events", ledger = "ledger", ach = "ach", banner = "banner",
}
for k, v in pairs(CORE_ICONS) do CORE_ICONS[k] = ns.W.Icon(v) end
CORE_ICONS.gp = "Interface\\Icons\\INV_Misc_Coin_02"
-- 1.4: "Glory" holds what the guild achieved and earned: honour book,
-- guild points, achievements, banner. Members and the org chart stay in "Guild".
local CORE_GROUP = { home = "guild", events = "guild", ledger = "glory", gp = "glory", ach = "glory", banner = "glory" }
-- sidebar groups in this order; modules pick one with def.category
UI.GROUPS = { "guild", "glory", "module", "holiday" }

local function addEntry(id, def)
  local e = UI.entries[id] or { id = id, tabs = {} }
  e.label = def.label or e.label
  e.icon = def.icon or e.icon
  e.group = def.category or def.group or e.group or "module"
  e.order = def.order or e.order or 100
  e.badge = def.badge or e.badge
  e.hidden = def.hidden or e.hidden
  UI.entries[id] = e
  if win then win.navDirty = true end
  return e
end

local function addView(entry, vid, def, pos)
  UI.views[vid] = def
  UI.entryOf[vid] = entry.id
  for _, v in ipairs(entry.tabs) do if v == vid then return end end
  if pos then table.insert(entry.tabs, math.min(pos, #entry.tabs + 1), vid) else entry.tabs[#entry.tabs + 1] = vid end
  if win then win.navDirty = true end
end

-- Core views: each its own entry (settings is reached by the gear in the header)
function UI.RegisterView(id, def)
  for i, c in ipairs(CORE) do
    if c == id then
      local e = addEntry(id, { label = def.label, icon = CORE_ICONS[id], group = CORE_GROUP[id] or "guild", order = i })
      addView(e, id, def, 1)
      return
    end
  end
  if id == "settings" then
    local e = addEntry("settings", { label = def.label, group = "guild", hidden = true, order = 99 })
    addView(e, id, def, 1)
    return
  end
  UI.views[id] = def
end

-- A sidebar entry for a module: def = { label = fn, icon, category = "module"|"holiday",
-- order, badge = fn() -> text, tabs = { { id, label = fn, build, refresh }, ... } }
function UI.AddModule(id, def)
  local e = addEntry(id, def)
  for _, t in ipairs(def.tabs or {}) do addView(e, t.id, t) end
  return e
end

-- Short form: def.parent adds a view to an existing entry, otherwise the view
-- gets an entry of its own (API 1 behaviour)
function UI.AddTab(id, def)
  if def.parent then
    local e = UI.entries[def.parent] or addEntry(def.parent, { label = def.parentLabel or def.label })
    addView(e, id, def, def.pos)
  else
    local e = addEntry(id, { label = def.label, icon = def.icon, category = def.category, order = def.order })
    addView(e, id, def, 1)
  end
end

-- One more page in the settings (rules of a module and the like)
-- def.group: "guild" | "personal" | the id of a module's sidebar entry ("raids", "pvp");
-- without one the page goes to "more". The settings menu groups by it (0.9).
local SETTINGS_GROUP = { settings = "guild", modules = "guild", struct = "guild", ranks = "guild", persons = "personal" }
function UI.AddSettingsPage(id, def)
  local e = addEntry("settings", { group = "guild", hidden = true, order = 99 })
  def.group = def.group or SETTINGS_GROUP[id]
  addView(e, id, def)
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- 1.4.x look: wood header with a gold inlay, leather sidebar with a seam,
-- group headings between ornament lines, the active entry with a gold edge,
-- round brass-rimmed buttons, a dark footer with a gold line.
---------------------------------------------------------------------------
local GOLD, GOLD_D = { 0.84, 0.68, 0.30 }, { 0.48, 0.35, 0.12 }
local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local function grad(tex, dir, a, b)
  if CreateColor and tex.SetGradient then tex:SetGradient(dir, CreateColor(a[1], a[2], a[3], a[4] or 1), CreateColor(b[1], b[2], b[3], b[4] or 1))
  else tex:SetColorTexture(a[1], a[2], a[3], a[4] or 1) end
end
UI.Grad = grad
-- a gold line with a diamond in the middle (header bottom, dividers)
function UI.GoldInlay(parent, h)
  local l = parent:CreateTexture(nil, "OVERLAY"); l:SetColorTexture(1, 1, 1, 1); l:SetHeight(h or 3)
  grad(l, "VERTICAL", GOLD_D, GOLD)
  local d = parent:CreateTexture(nil, "OVERLAY", nil, 2); d:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1); d:SetSize(10, 10)
  d:SetPoint("CENTER", l, "CENTER", 0, 0); if d.SetRotation then d:SetRotation(math.rad(45)) end
  local o = parent:CreateTexture(nil, "OVERLAY", nil, 1); o:SetColorTexture(0.12, 0.07, 0.05, 1); o:SetSize(14, 14)
  o:SetPoint("CENTER", d, "CENTER"); if o.SetRotation then o:SetRotation(math.rad(45)) end
  return l
end
-- 1.4.x: own tiling textures (Media: wood, woodplain, leather – grey, tinted per faction)
local MEDIA = "Interface\\AddOns\\GuildEventManager\\Media\\"
local TINT = {
  horde = { stone = { 0.62, 0.55, 0.50 }, header = { 0.66, 0.40, 0.30 }, side = { 0.66, 0.50, 0.40 }, plaque = { 0.46, 0.33, 0.25 }, board = { 0.86, 0.64, 0.46 }, foot = { 0.34, 0.24, 0.19 } },
  alliance = { stone = { 0.52, 0.55, 0.62 }, header = { 0.36, 0.44, 0.66 }, side = { 0.30, 0.34, 0.46 }, plaque = { 0.40, 0.33, 0.27 }, board = { 0.86, 0.64, 0.46 }, foot = { 0.22, 0.24, 0.32 } },
}
-- tiling: the region of `tex` is covered with 256 px tiles of the file (the
-- last row and column cropped). Done with pieces, as REPEAT did not take on
-- every surface (1.4.x: the sidebar and the notice board stayed plain).
local retile
local function later(tex)
  -- (1.4.x) the size of a frame placed only by anchors is known once it is shown: try again shortly.
  -- One pending retry per texture with a fixed callback (WoW Forever allows 500 timers per addon).
  if tex.retryPending or not (C_Timer and C_Timer.After) then return end
  tex.tries = (tex.tries or 0) + 1
  if tex.tries > 20 then return end
  tex.retryFn = tex.retryFn or function() tex.retryPending = nil; retile(tex) end
  tex.retryPending = true
  C_Timer.After(0.25, tex.retryFn)
end
retile = function(tex)
  local w, h = tex:GetWidth() or 0, tex:GetHeight() or 0
  local parent = tex.tileParent
  if not parent then return end
  if w <= 1 or h <= 1 then later(tex); return end
  tex.tries = 0
  local layer, sub = tex:GetDrawLayer()
  tex.pieces = tex.pieces or {}
  local n = 0
  local y = 0
  while y < h do
    local x = 0
    local ph = math.min(256, h - y)
    while x < w do
      local pw = math.min(256, w - x)
      n = n + 1
      local p = tex.pieces[n]
      if not p then p = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0); tex.pieces[n] = p end
      p:SetTexture(tex.file)
      p:SetVertexColor(tex.tint[1], tex.tint[2], tex.tint[3], 1)
      p:ClearAllPoints(); p:SetPoint("TOPLEFT", tex, "TOPLEFT", x, -y); p:SetSize(pw, ph)
      p:SetTexCoord(0, pw / 256, 0, ph / 256)
      p:Show()
      x = x + 256
    end
    y = y + 256
  end
  for i = n + 1, #tex.pieces do tex.pieces[i]:Hide() end
end
function UI.Material(tex, file, kind)
  tex.file = MEDIA .. file
  tex.tint = (TINT[T.Current().key] or TINT.horde)[kind] or { 0.5, 0.4, 0.3 }
  tex:SetColorTexture(0, 0, 0, 0)          -- only marks the region
  local parent = tex.GetParent and tex:GetParent()
  if not parent then return end
  tex.tileParent = parent
  parent.tiles = parent.tiles or {}
  table.insert(parent.tiles, tex)
  if not parent.tileHooked and parent.HookScript then
    parent.tileHooked = true
    -- 1.4.x: tile now and once more a moment later – right after a size change or a
    -- show the region may still report an old (small) size, which left only one
    -- small piece (the Horde notice board went plain after loading)
    -- At most one pending pass per delay and frame (fixed callbacks, no new timer per event).
    local function pass(self) for _, x in ipairs(self.tiles) do retile(x) end end
    parent.tileSoon = function() parent.tileSoonPending = nil; pass(parent) end
    parent.tileLate = function() parent.tileLatePending = nil; pass(parent) end
    local function all(self)
      pass(self)
      if not (C_Timer and C_Timer.After) then return end
      if not self.tileSoonPending then self.tileSoonPending = true; C_Timer.After(0.1, self.tileSoon) end
      if not self.tileLatePending then self.tileLatePending = true; C_Timer.After(1, self.tileLate) end
    end
    parent:HookScript("OnSizeChanged", all)
    parent:HookScript("OnShow", all)
  end
  retile(tex)
end

-- 1.4.x: a box of parchment (light backdrop: texts on it turn to ink by themselves)
function UI.Paper(f, r)
  W.Paint(f, { 0.86, 0.79, 0.63, 1 }, { 0, 0, 0, 0 })
  local t = f:CreateTexture(nil, "BACKGROUND", nil, 1); t:SetAllPoints(); UI.SetPaper(t)
  local l = f:CreateTexture(nil, "BACKGROUND", nil, 2); l:SetAllPoints(); l:SetColorTexture(1, 0.97, 0.88, 0.18)
  -- darker, slightly burnt edges give the sheet depth (1.4.x: it looked flat)
  local E = { 0.36, 0.22, 0.08 }
  for _, s in ipairs({ { "TOP", "HORIZONTAL" }, { "BOTTOM", "HORIZONTAL" }, { "LEFT", "VERTICAL" }, { "RIGHT", "VERTICAL" } }) do
    local e = f:CreateTexture(nil, "BACKGROUND", nil, 3); e:SetColorTexture(1, 1, 1, 1)
    if s[2] == "HORIZONTAL" then
      e:SetHeight(26); e:SetPoint(s[1] .. "LEFT"); e:SetPoint(s[1] .. "RIGHT")
      if s[1] == "TOP" then grad(e, "VERTICAL", { E[1], E[2], E[3], 0 }, { E[1], E[2], E[3], 0.32 }) else grad(e, "VERTICAL", { E[1], E[2], E[3], 0.32 }, { E[1], E[2], E[3], 0 }) end
    else
      e:SetWidth(26); e:SetPoint("TOP" .. s[1]); e:SetPoint("BOTTOM" .. s[1])
      if s[1] == "LEFT" then grad(e, "HORIZONTAL", { E[1], E[2], E[3], 0.32 }, { E[1], E[2], E[3], 0 }) else grad(e, "HORIZONTAL", { E[1], E[2], E[3], 0 }, { E[1], E[2], E[3], 0.32 }) end
    end
  end
  UI.Round(f, r or 9, T.Current().panel)
  return f
end

-- 1.4.x: a notice board of wooden planks (texts on it stay light)
function UI.Board(f, r)
  W.Paint(f, { 0.30, 0.21, 0.15, 1 }, { 0.14, 0.09, 0.06, 1 })
  f.wood = f:CreateTexture(nil, "BACKGROUND", nil, 0); f.wood:SetPoint("TOPLEFT", 1, -1); f.wood:SetPoint("BOTTOMRIGHT", -1, 1)
  UI.Material(f.wood, "planks", "board")
  f.shade = f:CreateTexture(nil, "BACKGROUND", nil, 1); f.shade:SetPoint("TOPLEFT", 1, -1); f.shade:SetPoint("BOTTOMRIGHT", -1, 1)
  f.shade:SetColorTexture(1, 1, 1, 1); grad(f.shade, "VERTICAL", { 0, 0, 0, 0.25 }, { 1, 0.9, 0.7, 0.05 })
  UI.Round(f, r or 9, T.Current().panel, { 0.14, 0.09, 0.06 })
  return f
end

-- 1.4.x: turns a small box into a plaque of dark wood with brass rivets (stat cards);
-- texts on it stay light. rivets = false leaves the rivets off (very small boxes)
function UI.Plate(f, rivets)
  W.Paint(f, { 0.20, 0.14, 0.11, 1 }, { 0.42, 0.32, 0.21, 1 })
  f.wood = f:CreateTexture(nil, "BACKGROUND", nil, 0); f.wood:SetPoint("TOPLEFT", 1, -1); f.wood:SetPoint("BOTTOMRIGHT", -1, 1); UI.Material(f.wood, "woodplain", "plaque")
  f.sheen = f:CreateTexture(nil, "BACKGROUND", nil, 1); f.sheen:SetPoint("TOPLEFT", 1, -1); f.sheen:SetPoint("BOTTOMRIGHT", -1, 1); f.sheen:SetColorTexture(1, 1, 1, 1)
  grad(f.sheen, "VERTICAL", { 0, 0, 0, 0.45 }, { 1, 0.85, 0.6, 0.05 })
  if rivets ~= false then
    for _, pt in ipairs({ { "TOPLEFT", 5, -5 }, { "TOPRIGHT", -5, -5 }, { "BOTTOMLEFT", 5, 5 }, { "BOTTOMRIGHT", -5, 5 } }) do
      local r = f:CreateTexture(nil, "OVERLAY"); r:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask"); r:SetSize(4, 4); r:SetPoint(pt[1], pt[2], pt[3])
      r:SetVertexColor(0.86, 0.72, 0.38)
    end
  end
  UI.Round(f, 7, T.Current().panel, { 0.42, 0.32, 0.21 })
  return f
end

-- 1.4.x: an empty board shows one pinned note instead of bare text. fs: the
-- "nothing here" text; it moves onto the note, which follows its Show/Hide.
function UI.EmptyNote(fs, anchor, y, w)
  w = w or 260
  local par = (fs.GetParent and fs:GetParent()) or anchor
  local n = UI.Paper(CreateFrame("Frame", nil, par, "BackdropTemplate"), 3)
  n:SetSize(w, 60); n:SetPoint("TOP", anchor, "TOP", 0, y or -24); n:SetFrameLevel((par:GetFrameLevel() or 1) + 5)
  n.sh = n:CreateTexture(nil, "BACKGROUND", nil, -8); n.sh:SetColorTexture(0, 0, 0, 0.35)
  n.sh:SetPoint("TOPLEFT", 4, -5); n.sh:SetPoint("BOTTOMRIGHT", 4, -5)
  n.pin = n:CreateTexture(nil, "OVERLAY", nil, 6); n.pin:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
  n.pin:SetSize(11, 11); n.pin:SetPoint("TOP", 0, 5); n.pin:SetVertexColor(0.72, 0.1, 0.08)
  fs:SetParent(n); fs:ClearAllPoints(); fs:SetPoint("CENTER", 0, -2); fs:SetWidth(w - 28); fs:SetJustifyH("CENTER")
  fs:SetTextColor(0.36, 0.25, 0.14)
  local setText, show, hide, setShown = fs.SetText, fs.Show, fs.Hide, fs.SetShown
  fs.SetPoint = function() end; fs.ClearAllPoints = function() end   -- the note is placed, not the text
  fs.SetText = function(self, t) setText(self, t); n:SetHeight(math.max(48, (self:GetStringHeight() or 14) + 30)) end
  fs.Show = function(self) show(self); n:Show() end
  fs.Hide = function(self) hide(self); n:Hide() end
  fs.SetShown = function(self, on) setShown(self, on); n:SetShown(on and true or false) end
  fs.note = n
  return n
end

-- 1.4.x: a wax seal pressed onto the page (a booking was made) with the coin sound
function UI.Stamp(parent, point, rel, relPoint, x, y)
  local st = parent.gemStamp
  if not st then
    st = CreateFrame("Frame", nil, parent); st:SetSize(64, 64); st:SetFrameLevel(parent:GetFrameLevel() + 30)
    st.t = st:CreateTexture(nil, "OVERLAY"); st.t:SetAllPoints(); st.t:SetTexture(MEDIA .. "seal"); st.t:SetRotation(math.rad(-12))
    local ag = st:CreateAnimationGroup()
    local a1 = ag:CreateAnimation("Alpha"); a1:SetFromAlpha(0); a1:SetToAlpha(1); a1:SetDuration(0.12); a1:SetOrder(1)
    local s1 = ag:CreateAnimation("Scale"); if s1.SetScaleFrom then s1:SetScaleFrom(1.8, 1.8); s1:SetScaleTo(1, 1) else s1:SetFromScale(1.8, 1.8); s1:SetToScale(1, 1) end
    s1:SetDuration(0.16); s1:SetOrder(1)
    local a2 = ag:CreateAnimation("Alpha"); a2:SetFromAlpha(1); a2:SetToAlpha(0); a2:SetStartDelay(1.4); a2:SetDuration(0.6); a2:SetOrder(2)
    ag:SetScript("OnFinished", function() st:Hide() end)
    st.ag = ag
    parent.gemStamp = st
  end
  st:ClearAllPoints(); st:SetPoint(point or "CENTER", rel or parent, relPoint or point or "CENTER", x or 0, y or 0)
  st:Show(); st.ag:Stop(); st.ag:Play()
  if PlaySound and SOUNDKIT and SOUNDKIT.LOOT_WINDOW_COIN_SOUND then pcall(PlaySound, SOUNDKIT.LOOT_WINDOW_COIN_SOUND) end
end

-- 1.4.x: an iron nail head (posters on the board)
function UI.Nail(parent, size)
  local n = parent:CreateTexture(nil, "OVERLAY", nil, 6); n:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
  n:SetSize(size or 12, size or 12); n:SetVertexColor(0.30, 0.28, 0.26)
  local hi = parent:CreateTexture(nil, "OVERLAY", nil, 7); hi:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
  hi:SetSize((size or 12) * 0.45, (size or 12) * 0.45); hi:SetPoint("CENTER", n, "CENTER", -1, 1); hi:SetVertexColor(0.75, 0.72, 0.68, 0.8)
  n.hi = hi
  return n
end

-- rounded corners: a quarter of the background colour over each corner (and an
-- arc in the border colour). bg: the colour behind the box; r: radius in px
function UI.Round(frame, r, bg, border)
  r = r or 8
  local o = frame.rounder
  if not o then
    o = CreateFrame("Frame", nil, frame); o:SetAllPoints(); o:SetFrameLevel(frame:GetFrameLevel() + 25); o:EnableMouse(false)
    o.c = {}
    local SPOTS = { { "TOPLEFT", 0, 1, 0, 1 }, { "TOPRIGHT", 1, 0, 0, 1 }, { "BOTTOMLEFT", 0, 1, 1, 0 }, { "BOTTOMRIGHT", 1, 0, 1, 0 } }
    for i, s in ipairs(SPOTS) do
      local fill = o:CreateTexture(nil, "OVERLAY", nil, 1); fill:SetTexture(MEDIA .. "corner_fill"); fill:SetTexCoord(s[2], s[3], s[4], s[5])
      local ring = o:CreateTexture(nil, "OVERLAY", nil, 2); ring:SetTexture(MEDIA .. "corner_ring"); ring:SetTexCoord(s[2], s[3], s[4], s[5])
      fill:SetPoint(s[1]); ring:SetPoint(s[1])
      o.c[i] = { fill, ring }
    end
    frame.rounder = o
  end
  for _, p in ipairs(o.c) do
    p[1]:SetSize(r, r); p[2]:SetSize(r, r)
    p[1]:SetVertexColor(bg[1], bg[2], bg[3], 1)
    p[2]:SetShown(border ~= nil)
    if border then p[2]:SetVertexColor(border[1], border[2], border[3], border[4] or 1) end
  end
  return o
end

-- round brass-rimmed backing for an icon button
local function brass(b)
  local r = b:CreateTexture(nil, "BACKGROUND", nil, -2); r:SetTexture(CIRCLE); r:SetAllPoints(); r:SetVertexColor(GOLD_D[1] * 1.3, GOLD_D[2] * 1.3, GOLD_D[3] * 1.3)
  local i = b:CreateTexture(nil, "BACKGROUND", nil, -1); i:SetTexture(CIRCLE); i:SetPoint("TOPLEFT", 2, -2); i:SetPoint("BOTTOMRIGHT", -2, 2)
  i:SetVertexColor(0.17, 0.11, 0.08)
  b:SetBackdropColor(0, 0, 0, 0)
  b:HookScript("OnEnter", function(self) self:SetBackdropColor(0, 0, 0, 0); r:SetVertexColor(GOLD[1], GOLD[2], GOLD[3]) end)
  -- 1.4.x: the symbol is light gold in both factions (the theme's muted grey was too dark on the brass)
  local function rest() if b.icon then b.icon:SetVertexColor(0.95, 0.84, 0.58) end end
  b:HookScript("OnLeave", function() r:SetVertexColor(GOLD_D[1] * 1.3, GOLD_D[2] * 1.3, GOLD_D[3] * 1.3); rest() end)
  b:HookScript("OnEnter", function() if b.icon then b.icon:SetVertexColor(1, 0.95, 0.78) end end)
  rest()
end

-- 1.4.x: the menu shows game icons instead of drawn line icons ({ horde, alliance } where it differs)
local NAV_GAME_ICON = {
  home = { "Spell_Arcane_TeleportOrgrimmar", "Spell_Arcane_TeleportStormWind" },
  events = "INV_Scroll_03", ledger = "INV_Misc_Book_09", gp = "INV_Misc_Coin_02",
  ach = "Achievement_General", banner = { "INV_BannerPVP_01", "INV_BannerPVP_02" },
  members = "INV_Misc_GroupNeedMore", org = "INV_Crown_01",
  raids = "INV_Misc_Head_Dragon_01", pvp = "Ability_DualWield",
}
UI.NAV_GAME_ICON = NAV_GAME_ICON

local function navButton(parent)
  local th = T.Current()
  local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
  b:SetHeight(25)
  W.Paint(b, { 0, 0, 0, 0 }, { 0, 0, 0, 0 })
  -- 1.4.x: game icons in a small gold-rimmed socket
  b.sock = b:CreateTexture(nil, "ARTWORK", nil, 0); b.sock:SetSize(21, 21); b.sock:SetPoint("LEFT", 8, 0)
  b.sock:SetColorTexture(1, 1, 1, 1); grad(b.sock, "VERTICAL", GOLD_D, { 0.96, 0.84, 0.48 })
  b.sockIn = b:CreateTexture(nil, "ARTWORK", nil, 1); b.sockIn:SetSize(19, 19); b.sockIn:SetPoint("CENTER", b.sock); b.sockIn:SetColorTexture(0.05, 0.04, 0.03, 1)
  b.sock:Hide(); b.sockIn:Hide()   -- shown only for game icons (the back arrow and settings rows keep none)
  b.icon = b:CreateTexture(nil, "ARTWORK", nil, 2)
  b.icon:SetSize(19, 19); b.icon:SetPoint("CENTER", b.sock)
  b.text = W.Text(b, 12, "nav")
  b.text:SetPoint("LEFT", b.icon, "RIGHT", 8, 0)
  b.badgeBg = CreateFrame("Frame", nil, b, "BackdropTemplate")
  b.badgeBg:SetHeight(16)
  b.badgeBg:SetPoint("RIGHT", -6, 0)
  W.Paint(b.badgeBg, { th.htitle[1] * 0.3, th.htitle[2] * 0.3, th.htitle[3] * 0.3, 1 }, { th.htitle[1] * 0.55, th.htitle[2] * 0.55, th.htitle[3] * 0.55, 1 })
  b.badge = W.Text(b.badgeBg, 9, "htitle")
  b.badge:SetPoint("CENTER", 0, 0)
  b.text:SetPoint("RIGHT", b.badgeBg, "LEFT", -4, 0)
  b.text:SetWordWrap(false)
  b.glow = b:CreateTexture(nil, "BACKGROUND", nil, 1); b.glow:SetAllPoints(); b.glow:SetColorTexture(1, 1, 1, 1)
  grad(b.glow, "HORIZONTAL", { GOLD[1], GOLD[2], GOLD[3], 0.28 }, { GOLD[1], GOLD[2], GOLD[3], 0 }); b.glow:Hide()
  b.edge = b:CreateTexture(nil, "ARTWORK", nil, 2); b.edge:SetWidth(4); b.edge:SetPoint("TOPLEFT", 0, -2); b.edge:SetPoint("BOTTOMLEFT", 0, 2)
  b.edge:SetColorTexture(1, 1, 1, 1); grad(b.edge, "VERTICAL", GOLD_D, { 0.96, 0.84, 0.48 }); b.edge:Hide()
  b:SetScript("OnEnter", function(self) if not self.active then self.text:SetTextColor(1, 0.96, 0.86) end end)
  b:SetScript("OnLeave", function(self) if not self.active then self.text:SetTextColor(th.nav[1], th.nav[2], th.nav[3]) end end)
  b:SetScript("OnClick", function(self) UI.Show(self.entry) end)
  return b
end

local function groupLabel(parent)
  local th = T.Current()
  local h = CreateFrame("Frame", nil, parent); h:SetHeight(16)
  h.t = W.Text(h, 12, "htitle"); W.SetFont(h.t, "Fonts\\MORPHEUS.TTF", 13, ""); h.t:SetPoint("CENTER", 0, 0)
  h.l = h:CreateTexture(nil, "ARTWORK"); h.l:SetHeight(1); h.l:SetColorTexture(1, 1, 1, 1)
  h.l:SetPoint("LEFT", 0, 0); h.l:SetPoint("RIGHT", h.t, "LEFT", -6, 0); grad(h.l, "HORIZONTAL", { GOLD_D[1], GOLD_D[2], GOLD_D[3], 0 }, { GOLD[1], GOLD[2], GOLD[3], 0.9 })
  h.r = h:CreateTexture(nil, "ARTWORK"); h.r:SetHeight(1); h.r:SetColorTexture(1, 1, 1, 1)
  h.r:SetPoint("LEFT", h.t, "RIGHT", 6, 0); h.r:SetPoint("RIGHT", 0, 0); grad(h.r, "HORIZONTAL", { GOLD[1], GOLD[2], GOLD[3], 0.9 }, { GOLD_D[1], GOLD_D[2], GOLD_D[3], 0 })
  function h:SetText(s) self.t:SetText(s) end
  return h
end

-- 1.0: the menu scrolls above the calendar (fixed 200 px at the bottom)
local function navArea()
  if win.navScroll then return win.navScroll.content end
  local s = W.Scroll(win.side)
  s:SetPoint("TOPLEFT", 0, 0); s:SetPoint("TOPRIGHT", 0, 0)
  s:SetPoint("BOTTOM", win.side, "BOTTOM", 0, (ns.Calendar and (ns.Calendar.HEIGHT + ns.Calendar.HANDLE_H) or 200) + 8)
  win.navScroll = s
  return s.content
end

local function buildNav()
  local side = navArea()
  win.navDirty = false
  win.navBtns = win.navBtns or {}
  win.navHeads = win.navHeads or {}
  for _, b in pairs(win.navBtns) do b:Hide() end
  for _, h in pairs(win.navHeads) do h:Hide() end
  local y, nb, nh = -10, 0, 0
  for _, grp in ipairs(UI.GROUPS) do
    local list = {}
    for _, e in pairs(UI.entries) do
      if e.group == grp and not e.hidden and #e.tabs > 0 and not (ns.Part and ns.Part.HidesEntry(e.id)) then list[#list + 1] = e end
    end
    table.sort(list, function(a, b) if a.order ~= b.order then return a.order < b.order end return a.id < b.id end)
    if #list > 0 then
      nh = nh + 1
      local h = win.navHeads[nh] or groupLabel(side)
      win.navHeads[nh] = h
      h:ClearAllPoints(); h:SetPoint("TOPLEFT", 10, y - 4); h:SetPoint("RIGHT", side, "RIGHT", -14, 0)
      h:SetText(ns.L["NAV_" .. grp:upper()] or grp)
      h:Show()
      y = y - 22
      for _, e in ipairs(list) do
        nb = nb + 1
        local b = win.navBtns[nb] or navButton(side)
        win.navBtns[nb] = b
        b.entry = e.id
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", 6, y); b:SetPoint("RIGHT", side, "RIGHT", -6, 0)
        local gi = NAV_GAME_ICON[e.id]
        if type(gi) == "table" then gi = (T.Current().key == "alliance") and gi[2] or gi[1] end
        local ic = (gi and "Interface\\Icons\\" .. gi) or e.icon or W.Icon("chevron")
        b.icon:SetTexture(ic)
        b.ownIcon = W.IsOwnIcon(ic) or not ic
        if b.ownIcon then b.icon:SetTexCoord(0, 1, 0, 1) else b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); b.icon:SetVertexColor(1, 1, 1) end
        b.sock:SetShown(not b.ownIcon); b.sockIn:SetShown(not b.ownIcon)
        b:Show()
        y = y - 26
      end
      y = y - 6
    end
  end
  win.navCount, win.headCount = nb, nh
  -- (0.9: no "Settings" entry at the foot any more – the gear in the header opens them)
  win.navBottom = y
  if win.navScroll then win.navScroll:SetContentHeight(-y + 4) end
end

---------------------------------------------------------------------------
-- Settings menu (0.9): in the settings the side bar lists their pages,
-- grouped (Guild, Personal, one group per module). Groups fold in when the
-- list is taller than the side bar; a click on a group folds it out.
---------------------------------------------------------------------------
local function settingsGroups()
  local e = UI.entries.settings
  local groups, order = {}, {}
  local function add(g, vid)
    if not groups[g] then groups[g] = {}; order[#order + 1] = g end
    table.insert(groups[g], vid)
  end
  for _, vid in ipairs(e and e.tabs or {}) do
    local v = UI.views[vid]
    local ok, on = true, true
    if v and v.shown then ok, on = pcall(v.shown) end
    if v and (not ok or on) then
      local g = v.group or SETTINGS_GROUP[vid] or "more"
      if g ~= "guild" and g ~= "personal" and not UI.entries[g] then g = "more" end
      add(g, vid)
    end
  end
  local rank = function(g)
    if g == "guild" then return 0 elseif g == "personal" then return 1 elseif g == "more" then return 999 end
    return 10 + ((UI.entries[g] and UI.entries[g].order) or 100)
  end
  table.sort(order, function(a, b) return rank(a) < rank(b) end)
  local PRIO = { settings = 1, modules = 2, struct = 3, ranks = 4 }
  for _, list in pairs(groups) do
    local pos = {}
    for i, v in ipairs(list) do pos[v] = i end
    table.sort(list, function(a, b) return (PRIO[a] or 10 + pos[a]) < (PRIO[b] or 10 + pos[b]) end)
  end
  return order, groups
end

local function groupName(g)
  if g == "guild" then return ns.L.SET_G_GUILD end
  if g == "personal" then return ns.L.SET_G_PERSONAL end
  if g == "more" then return ns.L.SET_G_MORE end
  local e = UI.entries[g]
  return e and e.label and e.label() or g
end

local function buildSettingsNav()
  local side = win.side
  local th = T.Current()
  local f = win.setNav
  if not f then
    f = CreateFrame("Frame", nil, side)
    f:SetAllPoints()
    f.back = navButton(f)
    f.back:SetPoint("TOPLEFT", 6, -8); f.back:SetPoint("RIGHT", f, "RIGHT", -6, 0)
    f.back.icon:SetTexture(W.Icon("back")); f.back.ownIcon = true
    f.back:SetScript("OnClick", function() UI.Show(win.lastMain or "home") end)
    f.heads, f.items = {}, {}
    f.open = {}
    win.setNav = f
  end
  f.back.text:SetText(ns.L.SET_BACK)
  f.back.icon:SetVertexColor(th.htitle[1], th.htitle[2], th.htitle[3])
  f.back.text:SetTextColor(th.htitle[1], th.htitle[2], th.htitle[3])
  local order, groups = settingsGroups()
  -- does everything fit?
  local need = 40
  for _, g in ipairs(order) do need = need + 22 + #groups[g] * 26 + 6 end
  local avail = (side:GetHeight() or 500) - 10
  local fold = need > avail
  local curGroup
  for _, g in ipairs(order) do for _, vid in ipairs(groups[g]) do if vid == win.current then curGroup = g end end end
  if fold and f.open[curGroup] == nil and curGroup then f.open[curGroup] = true end
  local y, nh, ni = -42, 0, 0
  for _, g in ipairs(order) do
    nh = nh + 1
    local h = f.heads[nh]
    if not h then
      h = CreateFrame("Button", nil, f)
      h:SetHeight(20)
      h.t = W.Text(h, 10, "muted"); h.t:SetPoint("LEFT", 8, 0)
      h.pm = W.Text(h, 11, "title"); h.pm:SetPoint("RIGHT", -8, 0)
      h:SetScript("OnClick", function(self) if self.fold then f.open[self.g] = not f.open[self.g]; UI.Refresh() end end)
      f.heads[nh] = h
    end
    h.g, h.fold = g, fold
    h:ClearAllPoints(); h:SetPoint("TOPLEFT", 6, y); h:SetPoint("RIGHT", f, "RIGHT", -6, 0)
    h.t:SetText(groupName(g))
    local open = not fold or f.open[g]
    h.pm:SetText(fold and (open and "-" or "+") or "")
    h:Show()
    y = y - 22
    if open then
      for _, vid in ipairs(groups[g]) do
        ni = ni + 1
        local b = f.items[ni]
        if not b then
          b = navButton(f)
          b.icon:Hide()
          b.text:ClearAllPoints(); b.text:SetPoint("LEFT", 16, 0); b.text:SetPoint("RIGHT", -6, 0)
          b:SetScript("OnClick", function(self) UI.Show(self.view) end)
          f.items[ni] = b
        end
        b.view = vid
        b:SetHeight(24)
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", 6, y); b:SetPoint("RIGHT", f, "RIGHT", -6, 0)
        local v = UI.views[vid]
        b.text:SetText(v and v.label and v.label() or vid)
        b.badgeBg:Hide()
        local active = vid == win.current
        if active then
          b:SetBackdropColor(th.accent[1], th.accent[2], th.accent[3], 1); b.text:SetTextColor(1, 0.95, 0.85)
        else
          b:SetBackdropColor(0, 0, 0, 0); b.text:SetTextColor(th.nav[1], th.nav[2], th.nav[3])
        end
        b:Show()
        y = y - 26
      end
    end
    y = y - 6
  end
  for i = nh + 1, #f.heads do f.heads[i]:Hide() end
  for i = ni + 1, #f.items do f.items[i]:Hide() end
  f:Show()
end

local function buildWindow()
  local th = T.Current()
  local f = W.Box(UIParent, W_WIDTH, W_HEIGHT, "bg")
  f:SetBackdropBorderColor(th.border[1], th.border[2], th.border[3], 1)
  f:SetPoint("CENTER")
  f:SetFrameStrata("HIGH")
  f:SetToplevel(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    ns.db.window = { p, rp, x, y }
  end)
  f:Hide()
  _G.GuildEventManagerFrame = f
  tinsert(UISpecialFrames, "GuildEventManagerFrame")
  if ns.db.window then
    local w = ns.db.window
    f:ClearAllPoints()
    f:SetPoint(w[1] or "CENTER", UIParent, w[2] or "CENTER", w[3] or 0, w[4] or 0)
  end

  -- header: crest (opens the banner), guild, bell, settings
  local head = CreateFrame("Frame", nil, f)
  head:SetPoint("TOPLEFT", 1, -1); head:SetPoint("TOPRIGHT", -1, -1); head:SetHeight(56)
  local hbg = head:CreateTexture(nil, "BACKGROUND")
  hbg:SetAllPoints()
  hbg:SetColorTexture(1, 1, 1, 1)
  -- dark wood in the faction's colour, lighter at the top
  local c = th.banner
  grad(hbg, "VERTICAL", { c[1] * 0.35 + 0.06, c[2] * 0.35 + 0.04, c[3] * 0.35 + 0.03 }, { c[1] * 0.75 + 0.08, c[2] * 0.6 + 0.06, c[3] * 0.6 + 0.05 })
  local hw = head:CreateTexture(nil, "BACKGROUND", nil, -1); hw:SetAllPoints(); UI.Material(hw, "woodplain", "header")
  hbg:SetDrawLayer("BACKGROUND", 1); grad(hbg, "VERTICAL", { 0, 0, 0, 0.45 }, { 1, 0.85, 0.6, 0.06 })
  local hl = head:CreateTexture(nil, "BORDER"); hl:SetHeight(1); hl:SetPoint("TOPLEFT"); hl:SetPoint("TOPRIGHT"); hl:SetColorTexture(1, 0.86, 0.6, 0.15)
  local crestBtn = CreateFrame("Button", nil, head)
  crestBtn:SetSize(54, 54); crestBtn:SetPoint("LEFT", 12, -9)   -- 1.4.x: bigger, hanging over the inlay
  crestBtn:SetFrameLevel(head:GetFrameLevel() + 20)
  local crest = crestBtn:CreateTexture(nil, "ARTWORK")
  crest:SetAllPoints()
  crest:SetTexture(W.Icon("crest_" .. th.key))
  -- the guild's own emblem on a shield in the tabard colour (when the guild has a tabard)
  crestBtn.fill = crestBtn:CreateTexture(nil, "ARTWORK", nil, 1); crestBtn.fill:SetAllPoints(); crestBtn.fill:SetTexture(W.Icon("shield_fill"))
  crestBtn.emblem = crestBtn:CreateTexture(nil, "ARTWORK", nil, 2); crestBtn.emblem:SetSize(28, 28); crestBtn.emblem:SetPoint("CENTER", 0, 1)
  crestBtn.rim = crestBtn:CreateTexture(nil, "ARTWORK", nil, 3); crestBtn.rim:SetAllPoints(); crestBtn.rim:SetTexture(W.Icon("shield_rim"))
  crestBtn.hidden = CreateFrame("Frame", nil, crestBtn); crestBtn.hidden:Hide()
  crestBtn.dBg = crestBtn.hidden:CreateTexture(); crestBtn.dBo = crestBtn.hidden:CreateTexture()
  crestBtn.crest = crest
  function crestBtn:Update()
    local t = ns.Tabard and ns.Tabard.Read()
    local ok = false
    if t and t.bg and SetLargeGuildTabardTextures then
      ok = pcall(SetLargeGuildTabardTextures, "player", self.emblem, self.dBg, self.dBo)
      local c = t.bg
      -- a little lighter than the cloth so a dark tabard still shows on the dark header
      self.fill:SetVertexColor(math.min(1, c[1] * 1.3 + 0.08), math.min(1, c[2] * 1.3 + 0.08), math.min(1, c[3] * 1.3 + 0.08))
    end
    self.fill:SetShown(ok); self.emblem:SetShown(ok); self.rim:SetShown(ok)
    self.crest:SetShown(not ok)
  end
  f.crestBtn = crestBtn
  crestBtn:SetScript("OnClick", function() UI.Show("banner") end)
  crestBtn.tip = { ns.L.TAB_BANNER }
  f.title = W.Text(head, 19, "htitle")
  ns.W.SetFont(f.title, "Fonts\\MORPHEUS.TTF", 21, "")
  f.title:SetPoint("TOPLEFT", crestBtn, "TOPRIGHT", 10, -2)
  f.title:SetText("GuildEventManager")
  f.sub = W.Text(head, 11, { 0.85, 0.80, 0.72 })
  f.sub:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -4)
  -- trophies of the guild (0.9): small count next to the guild name, opens the banner page
  f.trophies = CreateFrame("Button", nil, head, "BackdropTemplate")
  f.trophies:SetHeight(18)
  W.Paint(f.trophies, { 0.16, 0.12, 0.06, 0.9 }, { 0.54, 0.43, 0.13, 1 })
  f.trophies.t = W.Text(f.trophies, 10, { 0.96, 0.89, 0.66 }); f.trophies.t:SetPoint("CENTER")
  f.trophies:SetPoint("LEFT", f.title, "RIGHT", 10, 0)
  f.trophies:SetScript("OnClick", function() UI.Show("banner") end)
  f.trophies:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM"); GameTooltip:SetText(ns.L.GA_TROPHIES, 1, 0.82, 0)
    GameTooltip:AddLine(ns.L.GA_TROPHIES_TIP, 1, 1, 1, true); GameTooltip:Show()
  end)
  f.trophies:SetScript("OnLeave", function() GameTooltip:Hide() end)
  f.trophies:Hide()
  local line = UI.GoldInlay(head, 3)
  line:SetPoint("BOTTOMLEFT", 0, -1); line:SetPoint("BOTTOMRIGHT", 0, -1)
  local close = W.Close(f)
  close:ClearAllPoints(); close:SetPoint("RIGHT", head, "RIGHT", -12, 0)
  f.gear = W.IconButton(head, "settings", 30, ns.L.TAB_SETTINGS)
  f.gear:SetPoint("RIGHT", close, "LEFT", -8, 0)
  f.gear:SetScript("OnClick", function()
    if UI.entryOf[win.current] == "settings" then UI.Show(win.lastMain or "home") else UI.Show("settings") end
  end)
  f.bell = W.IconButton(head, "bell", 30, ns.L.NOTICES)
  f.bell:SetPoint("RIGHT", f.gear, "LEFT", -4, 0)
  f.bell:SetScript("OnClick", function() UI.ToggleNotices() end)
  f.help = W.IconButton(head, "help", 30, ns.L.HELP)
  f.help:SetPoint("RIGHT", f.bell, "LEFT", -4, 0)
  -- "view as rank" (guild master): how the interface looks for a rank
  f.viewAs = W.Dropdown(head, 170, function()
    local o = { { -1, ns.L.VIEW_OWN } }
    for i = 0, 20 do local n = G.rankNames[i]; if n then o[#o + 1] = { i, ns.L.VIEW_AS:format(n) } end end
    return o
  end, function() return G.viewRank or -1 end, function(v)
    ns.Comm.viewWarned = nil
    G.SetViewRank(v >= 0 and v or nil)
  end)
  f.viewAs:SetPoint("RIGHT", f.help, "LEFT", -10, 0)
  f.help:SetScript("OnClick", function() UI.ToggleHelp() end)
  for _, b in ipairs({ f.help, f.bell, f.gear }) do brass(b) end

  -- sidebar
  f.side = CreateFrame("Frame", nil, f, "BackdropTemplate")
  f.side:SetPoint("TOPLEFT", 1, -60); f.side:SetPoint("BOTTOMLEFT", 1, 29)
  f.side:SetWidth(SIDE)
  W.Paint(f.side, { th.bg[1] * 0.85, th.bg[2] * 0.85, th.bg[3] * 0.85, 1 }, { 0, 0, 0, 0 })
  -- leather: lighter towards the top left, a dark edge and a stitched seam on the right
  local lt = f.side:CreateTexture(nil, "BACKGROUND", nil, 0); lt:SetAllPoints(); UI.Material(lt, "leather", "side")
  local lb = f.side:CreateTexture(nil, "BACKGROUND", nil, 1); lb:SetAllPoints(); lb:SetColorTexture(1, 1, 1, 1)
  grad(lb, "VERTICAL", { 0, 0, 0, 0.18 }, { 1, 0.85, 0.6, 0.04 })
  local edge = f.side:CreateTexture(nil, "BORDER"); edge:SetWidth(1); edge:SetPoint("TOPRIGHT"); edge:SetPoint("BOTTOMRIGHT"); edge:SetColorTexture(0.05, 0.03, 0.02, 1)
  local edge2 = f.side:CreateTexture(nil, "BORDER"); edge2:SetWidth(1); edge2:SetPoint("TOPRIGHT", -1, 0); edge2:SetPoint("BOTTOMRIGHT", -1, 0)
  edge2:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.8)
  f.seam = {}
  for i = 0, 120 do
    local s = f.side:CreateTexture(nil, "BORDER"); s:SetSize(1, 4); s:SetPoint("TOPRIGHT", -7, -10 - i * 8)
    s:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.35)
    f.seam[i + 1] = s
  end
  local function seam()
    local h = f.side:GetHeight() or 0
    for i, s in ipairs(f.seam) do s:SetShown(10 + (i - 1) * 8 + 4 < h - 8) end
  end
  f.side:HookScript("OnSizeChanged", seam); seam()
  f.navDirty = true

  -- content with optional sub-tabs
  f.body = W.Box(f, 10, 10, "panel")
  f.body:SetBackdropBorderColor(th.border[1], th.border[2], th.border[3], 1)
  f.body:SetPoint("TOPLEFT", SIDE + 10, -66)
  f.body:SetPoint("BOTTOMRIGHT", -12, 36)
  f.panels = {}
  f.subtabs = {}

  -- preview: big hint above the sample guild
  local pb = W.Box(f, 10, PREVIEW_H - 8, "panel2")
  pb:SetPoint("TOPLEFT", SIDE + 10, -66); pb:SetPoint("RIGHT", -12, 0)
  pb:SetBackdropBorderColor(th.title[1], th.title[2], th.title[3], 1)
  pb.icon = W.IconTex(pb, "help", 30, "title")
  pb.icon:SetPoint("TOPLEFT", 16, -14)
  pb.head = W.Text(pb, 16, "title")
  ns.W.SetFont(pb.head, "Fonts\\MORPHEUS.TTF", 18, "")
  pb.head:SetPoint("TOPLEFT", pb.icon, "TOPRIGHT", 12, 2)
  pb.text = W.Text(pb, 11, "text")
  pb.text:SetPoint("TOPLEFT", pb.head, "BOTTOMLEFT", 0, -5)
  pb.text:SetPoint("RIGHT", pb, "RIGHT", -230, 0)
  pb.text:SetSpacing(2)
  pb.how = W.Button(pb, ns.L.PREVIEW_HOW, false, 26)
  pb.how:SetWidth(100)
  pb.how:SetPoint("RIGHT", -14, 0)
  pb.how:SetScript("OnClick", function() UI.ToggleHelp() end)
  pb.tell = W.Button(pb, ns.L.PREVIEW_TELL, true, 26)
  pb.tell:SetWidth(200)
  pb.tell:SetPoint("BOTTOMRIGHT", pb.how, "TOPRIGHT", 0, 6)
  pb.tell:SetScript("OnClick", function() if ns.Demo then ns.Demo.TellGuildMaster() end end)
  pb:Hide()
  f.previewBar = pb

  -- not activated / no guild
  f.notice = W.Text(f.body, 13, "text")
  f.notice:SetPoint("TOPLEFT", 24, -24); f.notice:SetPoint("RIGHT", -24, 0)
  f.notice:SetSpacing(4)

  -- notices (bell)
  f.noticeBox = W.Box(f, 340, 40, "panel2")
  f.noticeBox:SetPoint("TOPRIGHT", f.bell, "BOTTOMRIGHT", 0, -6)
  f.noticeBox:SetFrameLevel(f:GetFrameLevel() + 30)
  f.noticeBox:EnableMouse(true)
  f.noticeBox:Hide()
  f.noticeRows = W.Pool(f.noticeBox, function(parent)
    local r = CreateFrame("Button", nil, parent, "BackdropTemplate")
    r:SetHeight(36)
    W.Paint(r, th.panel, th.line)
    r.group = W.Text(r, 9, "title"); r.group:SetPoint("TOPLEFT", 8, -5)
    r.text = W.Text(r, 10, "text"); r.text:SetPoint("TOPLEFT", r.group, "BOTTOMLEFT", 0, -3); r.text:SetPoint("RIGHT", -8, 0)
    r.text:SetWordWrap(false)
    r:SetScript("OnClick", function(self)
      f.noticeBox:Hide()
      if self.n then ns.Notices.Open(self.n) end
    end)
    return r
  end)
  f.noticeEmpty = W.Text(f.noticeBox, 10, "muted")
  f.noticeEmpty:SetPoint("TOPLEFT", 10, -12)
  f.noticeEmpty:SetText(ns.L.NOTICES_NONE)

  -- footer: family bar in the family look (dark blue)
  local foot = CreateFrame("Frame", nil, f, "BackdropTemplate")
  foot:SetPoint("BOTTOMLEFT", 1, 1); foot:SetPoint("BOTTOMRIGHT", -1, 1); foot:SetHeight(28)
  W.Paint(foot, { 0.11, 0.07, 0.055, 1 }, { 0, 0, 0, 0 })
  local fw = foot:CreateTexture(nil, "BACKGROUND", nil, 1); fw:SetPoint("TOPLEFT", 1, -1); fw:SetPoint("BOTTOMRIGHT", -1, 1); UI.Material(fw, "woodplain", "foot")
  local fl = foot:CreateTexture(nil, "ARTWORK"); fl:SetHeight(2); fl:SetPoint("TOPLEFT"); fl:SetPoint("TOPRIGHT"); fl:SetColorTexture(1, 1, 1, 1)
  grad(fl, "VERTICAL", GOLD_D, GOLD)
  f.family = ns.Family.Bar(foot, ns.L.FAMILY)
  f.family:SetPoint("LEFT", 12, 0)
  local ver = foot:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  ver:SetPoint("RIGHT", -12, 0)
  ver:SetText("v" .. (ns.VERSION or "?") .. " · /gem")
  return f
end

function UI.Frame() return win end

-- Notices list under the bell
function UI.ToggleNotices()
  if not win then return end
  local box = win.noticeBox
  if box:IsShown() then box:Hide(); return end
  if win.helpBox then win.helpBox:Hide() end
  local list = ns.Notices and ns.Notices.List() or {}
  local th = T.Current()
  for i, n in ipairs(list) do
    if i > 8 then break end
    local r = win.noticeRows:Get(i)
    r.n = n
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 40); r:SetPoint("RIGHT", box, "RIGHT", -6, 0)
    r.group:SetText(ns.Notices.Group(n) .. "  " .. U.Color(T.Hex(th.muted), date("%d.%m. %H:%M", n.at or U.Now())))
    r.text:SetText(ns.Notices.Text(n))
  end
  local shown = math.min(#list, 8)
  win.noticeRows:HideFrom(shown + 1)
  win.noticeEmpty:SetShown(shown == 0)
  box:SetHeight(math.max(40, shown * 40 + 12))
  box:Show()
  if ns.Notices then ns.Notices.MarkRead() end
  UI.Refresh()
end

-- id: a view id or an entry id (opens the entry's last view)
-- preview on/off: the window grows by the hint so the pages keep their size
local function applyPreview()
  local on = ns.preview and true or false
  local pb = win.previewBar
  if on then
    local guild = G.RealInGuild()
    pb.head:SetText(guild and ns.L.PREVIEW_HEAD or ns.L.PREVIEW_HEAD_NOGUILD)
    pb.text:SetText(guild and ns.L.PREVIEW_TEXT or ns.L.PREVIEW_TEXT_NOGUILD)
    pb.tell:SetShown(guild)
    pb.how:ClearAllPoints()
    if guild then pb.how:SetPoint("BOTTOMRIGHT", -14, 14) else pb.how:SetPoint("RIGHT", -14, 0) end
  end
  if win.previewOn == on then return end
  win.previewOn = on
  win:SetHeight(W_HEIGHT + (on and PREVIEW_H or 0))
  win.body:ClearAllPoints()
  win.body:SetPoint("TOPLEFT", SIDE + 10, -66 - (on and PREVIEW_H or 0))
  win.body:SetPoint("BOTTOMRIGHT", -12, 36)
  pb:SetShown(on)
  for _, p in pairs(win.panels) do p:SetAlpha(on and 0.8 or 1) end
end

-- 1.4.3: the menu is laid out again (taking part changed)
function UI.MarkNav() if win then win.navDirty = true end end

function UI.Show(id)
  if ns.Demo then ns.Demo.SyncPreview(true) end
  win = win or buildWindow()
  if win.navDirty then buildNav() end
  local entry = id and UI.entries[id]
  if entry and UI.views[id] == nil then id = entry.last or entry.tabs[1] end
  id = id or win.current or "home"
  if not UI.views[id] then id = "home" end
  if ns.Part and UI.entryOf[id] and ns.Part.HidesEntry(UI.entryOf[id]) then id = "home" end
  win.current = id
  local eid = UI.entryOf[id]
  if win.guide and eid ~= "settings" then win.guide:Hide() end
  if win.helpBox then win.helpBox:Hide() end
  if eid and UI.entries[eid] then UI.entries[eid].last = id end
  for vid, p in pairs(win.panels) do p:SetShown(vid == id) end
  win.noticeBox:Hide()
  local opened = not win:IsShown()
  win:Show()
  UI.Refresh()
  if opened then ns.Fire("WINDOW_OPENED") end
end

function UI.Toggle(id)
  if win and win:IsShown() and (not id or id == win.current) then win:Hide() else UI.Show(id) end
end

-- What may be shown: settings always (the guild master activates there),
-- everything else only in an activated guild
local function blockedText()
  if ns.preview then return nil end   -- members see the sample guild with a hint
  if not G.InGuild() then return ns.L.NO_GUILD end
  if not G.IsActivated() then
    return G.IsLeader() and ns.L.NOT_ACTIVE_GM or ns.L.NOT_ACTIVE_MEMBER
  end
end

-- 1.1.2: the menu badges (open raids, bounties, promotions …) cost a pass over
-- members, events or the ledger each. A refresh reuses a badge worked out in the
-- last 3 seconds; a badge that was reused is worked out again 3 seconds later
-- (only the badges, not the page), so it is never more than 3 seconds behind.
local BADGE_TTL = 3
local badgeCache = {}
local badgesAgain
local function badgeOf(e, force)
  if not e.badge then return nil end
  local c, now = badgeCache[e.id], GetTime()
  if c and not force and now - c.at < BADGE_TTL then
    c.reused = true
    if not ns.Pending("gemUIBadges") then ns.Schedule("gemUIBadges", BADGE_TTL, badgesAgain) end
    return c.v
  end
  local t0 = ns.Perf.Start()
  local ok, v = pcall(e.badge)
  ns.Perf.Stop("badge " .. e.id, t0)
  if not ok then v = nil end
  badgeCache[e.id] = { v = v, at = now }
  return v
end
local function setBadge(b, badge)
  b.badge:SetText(badge or "")
  b.badgeBg:SetShown(badge ~= nil and badge ~= "")
  b.badgeBg:SetWidth(math.max(16, b.badge:GetStringWidth() + 10))
end
badgesAgain = function()
  if not (win and win:IsShown()) then return end
  local again = false
  for _, c in pairs(badgeCache) do if c.reused then again = true end end
  if not again then return end
  for _, b in ipairs(win.navBtns or {}) do
    local e = b:IsShown() and UI.entries[b.entry]
    if e and e.badge then setBadge(b, badgeOf(e, true)) end
  end
end

local function refreshChrome()
  local th = T.Current()
  if win.navDirty then buildNav() end
  local cur = UI.entryOf[win.current]
  local inSet = cur == "settings"
  if not inSet then win.lastMain = win.current end
  for i, b in ipairs(win.navBtns or {}) do b:SetShown(not inSet and i <= (win.navCount or 0)) end
  if win.navScroll then win.navScroll:SetShown(not inSet) end
  for i, h in ipairs(win.navHeads or {}) do h:SetShown(not inSet and i <= (win.headCount or 0)) end
  if win.setBtn then
    win.setBtn:SetShown(not inSet)
    win.setBtn.text:SetText(ns.L.TAB_SETTINGS)
    win.setBtn.text:SetTextColor(th.nav[1], th.nav[2], th.nav[3])
    win.setBtn.icon:SetVertexColor(th.navMuted[1], th.navMuted[2], th.navMuted[3])
    win.setBtn.badgeBg:Hide()
  end
  if inSet then buildSettingsNav() elseif win.setNav then win.setNav:Hide() end
  for _, b in ipairs(win.navBtns or {}) do
    if b:IsShown() then
      local e = UI.entries[b.entry]
      local active = b.entry == cur
      b.active = active
      b.text:SetText(e.label and e.label() or e.id)
      setBadge(b, badgeOf(e))
      b:SetBackdropColor(0, 0, 0, 0)
      b.active = active
      if b.edge then b.edge:SetShown(active); b.glow:SetShown(active) end
      if active then
        b.text:SetTextColor(1, 0.95, 0.85)
        if b.ownIcon then b.icon:SetVertexColor(GOLD[1] * 1.15, GOLD[2] * 1.15, GOLD[3] * 1.15) else b.icon:SetVertexColor(1, 1, 1) end
      else
        b.text:SetTextColor(th.nav[1], th.nav[2], th.nav[3])
        if b.ownIcon then b.icon:SetVertexColor(GOLD[1] * 0.85, GOLD[2] * 0.85, GOLD[3] * 0.85) else b.icon:SetVertexColor(0.78, 0.78, 0.78) end
      end
    end
  end
  -- sub-tabs of the open entry
  local e = cur and UI.entries[cur]
  -- a view may hide its tab (def.shown = function() -> bool), e.g. for rights
  local vis = {}
  for _, vid in ipairs(e and e.tabs or {}) do
    local v = UI.views[vid]
    local ok, on = true, true
    if v and v.shown then ok, on = pcall(v.shown) end
    if not ok or on then vis[#vis + 1] = vid end
  end
  local tabs = (#vis > 1 and not inSet) and vis or {}
  local prev
  for i, vid in ipairs(tabs) do
    local b = win.subtabs[i]
    if not b then
      b = W.Button(win.body, "", false, 24)
      b:SetScript("OnClick", function(self) UI.Show(self.view) end)
      -- 1.4.x: tabs are small wooden plaques; the open one has a gold rim and a gold bar below
      UI.Plate(b, false)
      W.SetFont(b.label, "Fonts\\MORPHEUS.TTF", 13, "")
      b.under = b:CreateTexture(nil, "OVERLAY"); b.under:SetHeight(2); b.under:SetPoint("BOTTOMLEFT", 6, 2); b.under:SetPoint("BOTTOMRIGHT", -6, 2)
      b.under:SetColorTexture(1, 1, 1, 1); grad(b.under, "HORIZONTAL", { GOLD[1], GOLD[2], GOLD[3], 0.2 }, { 0.98, 0.86, 0.5, 1 })
      b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(0.86, 0.68, 0.30, 1) end)
      b:SetScript("OnLeave", function(self) local on = self.view == win.current; self:SetBackdropBorderColor(on and 0.86 or 0.42, on and 0.68 or 0.32, on and 0.30 or 0.21, 1) end)
      win.subtabs[i] = b
    end
    b.view = vid
    local v = UI.views[vid]
    W.SetLabel(b, v and v.label and v.label() or vid)
    b:SetWidth(math.max(60, (b.label:GetStringWidth() or 40) + 26))
    local active = vid == win.current
    b:SetBackdropBorderColor(active and 0.86 or 0.42, active and 0.68 or 0.32, active and 0.30 or 0.21, 1)
    b.under:SetShown(active)
    b.label:SetTextColor(unpack(active and { 0.98, 0.86, 0.50 } or { 0.80, 0.72, 0.60 }))
    b:ClearAllPoints()
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 4, 0) else b:SetPoint("TOPLEFT", 12, -10) end
    b:Show()
    prev = b
  end
  for i = #tabs + 1, #win.subtabs do win.subtabs[i]:Hide() end
  win.hasTabs = #tabs > 0
  -- bell: unread count
  local unread = ns.Notices and ns.Notices.Unread() or 0
  win.bell:SetCount(unread)
  if ns.Calendar then ns.SafeCall("calendar", ns.Calendar.Refresh) end
  -- help: a red 1 while the guild master still has to switch the addon on
  win.help:SetCount((ns.UIHelp and ns.UIHelp.NeedsActivation()) and 1 or 0)
end

local doRefresh
-- 1.0.1: one job function (no closure per call), timed for /gem debug perf
local function refreshJob()
  if not win:IsShown() then return end
  local t0 = ns.Perf.Start()
  doRefresh()
  ns.Perf.Stop("ui refresh", t0)
end

function UI.Refresh()
  if not win or not win:IsShown() then return end
  ns.Schedule("gemUIRefresh", 0.05, refreshJob)
end

doRefresh = function()
    local season = date("%d.%m.", ns.Points.SeasonStart()) .. " – " .. date("%d.%m.", ns.Points.SeasonEnd() - 1)
    applyPreview()
    win.title:SetText(G.InGuild() and ((G.Name() or "?") .. (ns.preview and ("  " .. U.Color(U.WARN, ns.L.PREVIEW_TAG)) or "")) or "GuildEventManager")
    if win.crestBtn then win.crestBtn:Update() end
    if win.trophies then
      local n = (G.InGuild() and ns.GuildAch) and ns.GuildAch.Count() or 0
      win.trophies.t:SetText("|TInterface\\Icons\\INV_Misc_Ribbon_01:12:12:0:0:64:64:6:58:6:58|t " .. n)
      win.trophies:SetWidth(win.trophies.t:GetStringWidth() + 14)
      win.trophies:SetShown(n > 0)
    end
    win.sub:SetText((ns.preview and ns.L.PREVIEW_SUB or G.InGuild()
      and ns.L.HEADER_SUB2:format(T.Word("GUILD"), season)
      or ns.L.NO_GUILD_SHORT)
      .. (G.viewRank and ("  " .. U.Color("ffff805c", ns.L.VIEW_ACTIVE:format(G.rankNames[G.viewRank] or "?"))) or ""))
    win.viewAs:SetShown(G.IsRealLeader() and not ns.demo)
    win.viewAs:Refresh()
    win.family:Refresh()
    refreshChrome()
    local id = win.current
    local blocked = blockedText()
    if blocked and UI.entryOf[id] ~= "settings" then
      for _, p in pairs(win.panels) do p:Hide() end
      win.notice:SetText(blocked)
      win.notice:Show()
      return
    end
    win.notice:Hide()
    local v = UI.views[id]
    if not v then return end
    local p = win.panels[id]
    local top = win.hasTabs and -44 or -12
    -- 1.4.x: settings pages are written on one sheet of parchment, sealed at the top
    -- (the guild's statute); the page sits inside it, so its texts ink by themselves
    local isSet = UI.entryOf[id] == "settings"
    if isSet and not win.statute then
      local st = CreateFrame("Frame", nil, win.body, "BackdropTemplate")
      UI.Paper(st, 10)
      st.seal = st:CreateTexture(nil, "OVERLAY", nil, 6); st.seal:SetTexture(MEDIA .. "seal"); st.seal:SetSize(46, 46)
      st.seal:SetPoint("TOPRIGHT", -8, 10); st.seal:SetRotation(math.rad(10))
      win.statute = st
    end
    local host = isSet and win.statute or win.body
    if win.statute then
      win.statute:SetShown(isSet)
      if isSet then win.statute:ClearAllPoints(); win.statute:SetPoint("TOPLEFT", 4, top + 6); win.statute:SetPoint("BOTTOMRIGHT", -4, 4) end
    end
    local inset = isSet and 16 or 12
    if not p then
      p = CreateFrame("Frame", nil, host)
      win.panels[id] = p
      p:SetPoint("TOPLEFT", host, "TOPLEFT", inset, isSet and -14 or top); p:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -inset, isSet and 10 or 12)
      v.build(p)
      p:SetAlpha(win.previewOn and 0.8 or 1)
    else
      p:ClearAllPoints()
      p:SetPoint("TOPLEFT", host, "TOPLEFT", inset, isSet and -14 or top); p:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -inset, isSet and 10 or 12)
    end
    p:Show()
    -- 1.4.x: a new page fades in softly (not on every refresh of the same page)
    if win.fadedId ~= id then
      win.fadedId = id
      if not p.gemFade then
        local ag = p:CreateAnimationGroup()
        local a = ag:CreateAnimation("Alpha"); a:SetFromAlpha(0); a:SetToAlpha(1); a:SetDuration(0.18)
        p.gemFade = ag
      end
      p.gemFade:Stop(); p.gemFade:Play()
    end
    -- 1.1.2: the page's own part, per page (/gem debug perf: "page <id>")
    local tp = ns.Perf.Start()
    v.refresh(p)
    ns.Perf.Stop("page " .. tostring(id), tp)
end

-- Section heading with a thin line
function UI.Section(parent, text)
  local fs = W.Text(parent, 12, "title")
  W.SetFont(fs, "Fonts\\MORPHEUS.TTF", 14, "")   -- 1.4.x: headings in the book hand
  fs:SetText(text)
  local l = parent:CreateTexture(nil, "ARTWORK")
  local c = T.Current().line
  l:SetColorTexture(c[1], c[2], c[3], 0.7)
  l:SetHeight(1)
  l:SetPoint("LEFT", fs, "RIGHT", 8, 0)
  l:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
  fs.line = l
  return fs
end

-- Small coloured label ("pill")
-- colours for module tags and sign-up states
UI.COLORS = {
  events = { 0.85, 0.70, 0.32 }, pvp = { 0.86, 0.33, 0.27 }, pve = { 0.90, 0.72, 0.30 }, holiday = { 0.35, 0.75, 0.68 },
  ["in"] = { 0.40, 0.75, 0.52 }, late = { 0.40, 0.75, 0.52 }, tent = { 0.90, 0.72, 0.30 }, bench = { 0.50, 0.62, 0.85 },
  out = { 0.86, 0.40, 0.33 }, none = { 0.55, 0.50, 0.46 },
}

function UI.Pill(parent)
  local b = W.Box(parent, 40, 18, "panel2")
  b.text = W.Text(b, 10, "muted")
  b.text:SetPoint("CENTER")
  -- color = { r, g, b }: a tinted tag (module or state)
  function b:Set(text, live, color)
    self.text:SetText(text or "")
    local th = T.Current()
    if color then
      self:SetBackdropColor(color[1] * 0.32, color[2] * 0.32, color[3] * 0.32, 1)
      self:SetBackdropBorderColor(color[1] * 0.6, color[2] * 0.6, color[3] * 0.6, 1)
      self.text:SetTextColor(math.min(1, color[1] * 1.15), math.min(1, color[2] * 1.15), math.min(1, color[3] * 1.15))
    elseif live then
      self:SetBackdropColor(th.accent[1], th.accent[2], th.accent[3], 1)
      self:SetBackdropBorderColor(th.line[1], th.line[2], th.line[3], 1)
      self.text:SetTextColor(1, 0.95, 0.85)
    else
      self:SetBackdropColor(th.panel2[1], th.panel2[2], th.panel2[3], 1)
      self:SetBackdropBorderColor(th.line[1], th.line[2], th.line[3], 1)
      self.text:SetTextColor(th.muted[1], th.muted[2], th.muted[3])
    end
    self:SetWidth(self.text:GetStringWidth() + 14)
    self:SetShown(text ~= nil and text ~= "")
  end
  return b
end

-- tag of an event type's module: label, color (nil for the core's own types)
function UI.ModuleTag(typeId)
  local t = typeId and ns.Modules.Type(typeId)
  local mod = t and t.module and ns.Modules.modules[t.module]
  if not mod or not mod.tag then return nil end
  local label = mod.tag.key and ns.L[mod.tag.key] or mod.tag.label
  return label, mod.tag.color or UI.COLORS[t.module]
end

-- a sign-up state as tag: text, color
function UI.StateTag(st)
  if not st then return ns.L.HOME_NOT_SIGNED, UI.COLORS.none end
  return ns.L.YOU_ST:format(ns.L["ST_" .. st]), UI.COLORS[st]
end

-- date tile: weekday small, day and month big
function UI.DateTile(parent, w, h)
  local th = T.Current()
  local d = W.Box(parent, w or 40, h or 36, "panel")
  d.wd = W.Text(d, 9, "muted"); d.wd:SetPoint("TOP", 0, -4)
  d.day = W.Text(d, 13, "title"); d.day:SetPoint("BOTTOM", 0, 5)
  ns.W.SetFont(d.day, "Fonts\\MORPHEUS.TTF", 14, "")
  function d:Set(ts)
    if not ts then self:Hide(); return end
    local wd = tonumber(date("%w", ts)) + 1
    self.wd:SetText(ns.L["WD_" .. wd] or date("%a", ts))
    self.day:SetText(date("%d.%m.", ts))
    self:Show()
  end
  return d
end

-- Row of chips to pick one value: opts = { { value, label }, ... }
function UI.ChipRow(parent, getOpts, getValue, onPick, w)
  local row = CreateFrame("Frame", nil, parent)
  row:SetHeight(24)
  row.chips = {}
  function row:Refresh()
    local opts = getOpts()
    local prev
    for i, o in ipairs(opts) do
      local c = self.chips[i]
      if not c then
        c = W.Chip(self, "", w, 22)
        c:SetScript("OnClick", function(b) onPick(b.value) end)
        self.chips[i] = c
      end
      c.value = o[1]
      W.SetLabel(c, o[2])
      if not w then c:SetWidth(c.label:GetStringWidth() + 24) end
      c:SetSelected(getValue() == o[1])
      c:ClearAllPoints()
      if prev then c:SetPoint("LEFT", prev, "RIGHT", 4, 0) else c:SetPoint("LEFT", 0, 0) end
      c:Show()
      prev = c
    end
    for i = #opts + 1, #self.chips do self.chips[i]:Hide() end
  end
  return row
end
