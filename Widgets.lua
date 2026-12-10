local ADDON, ns = ...
-- Themed widgets. Colours come from the faction theme (ns.Theme); the menu
-- keeps a dark background in both themes so its text stays readable.
local T = ns.Theme
local W = {}
ns.W = W

function W.C()
  local th = T.Current()
  th.menuText = { 0.93, 0.89, 0.83 }
  return th
end

local BACKDROP = {
  bgFile = "Interface\\Buttons\\WHITE8x8",
  edgeFile = "Interface\\Buttons\\WHITE8x8",
  edgeSize = 1,
}
W.BACKDROP = BACKDROP

local function paint(f, bg, border)
  f:SetBackdrop(BACKDROP)
  f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
  local b = border or W.C().line
  f:SetBackdropBorderColor(b[1], b[2], b[3], b[4] or 1)
end
W.Paint = paint

-- kind: "bg" (window), "panel" (card), "panel2" (inner card)
function W.Box(parent, w, h, kind)
  local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  f:SetSize(w or 100, h or 24)
  paint(f, W.C()[kind or "panel"])
  return f
end

-- Light theme (Alliance parchment, 27.11.): colours made for dark panels
-- (class colours, gold numbers, tags) are too pale on the light cards. Every
-- text of the addon checks the card behind it; on a light card a light colour
-- is darkened to a readable shade of the same hue. Dark cards (header, menu,
-- buttons, pills) keep the colours as they are.
local function lum(r, g, b) return 0.299 * r + 0.587 * g + 0.114 * b end

local function lightBehind(fs)
  local f = fs:GetParent()
  for _ = 1, 12 do
    if not f then return false end
    if f.GetBackdropColor and not f.gemSeeThrough then   -- 1.4.x: small controls (check boxes) don't count as the card
      local ok, r, g, b, a = pcall(f.GetBackdropColor, f)
      if ok and r and (a or 1) > 0.5 then return lum(r, g, b) > 0.5 end
    end
    f = f.GetParent and f:GetParent() or nil
  end
  return false
end

local function darken(r, g, b)
  local l = lum(r, g, b)
  if l <= 0.4 then return r, g, b end
  local k = 0.15 / l   -- 1.4.x: a stronger ink (0.24 looked faded on parchment)
  return r * k, g * k, b * k
end
W.Darken = darken

local function fixHex(hex)
  local r, g, b = tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
  if lum(r, g, b) <= 0.4 then return hex end
  r, g, b = darken(r, g, b)
  return string.format("%02x%02x%02x", math.floor(r * 255), math.floor(g * 255), math.floor(b * 255))
end

-- 1.3.1: the game picks ONE font of a family for a whole text. A text with a
-- Cyrillic name gets the Cyrillic font, which has no middle dot or times sign
-- ("Pala · defeated Зерг" showed a box). Such texts use plain signs instead.
local CYR = "[\208-\211][\128-\191]"
local PLAIN = { ["\194\183"] = "-", ["\195\151"] = "x" }   -- · ×
function W.Plain(t)
  if type(t) == "string" and t:find(CYR) then t = t:gsub("\194[\183]", PLAIN):gsub("\195[\151]", PLAIN) end
  return t
end

-- 1.3.1: after a Cyrillic name its Latin spelling in brackets, so everybody
-- can read it and type it ("Зерг Зергович (Zerg Zergovich)")
local TR = { "a", "b", "v", "g", "d", "e", "zh", "z", "i", "y", "k", "l", "m", "n", "o", "p",
  "r", "s", "t", "u", "f", "kh", "ts", "ch", "sh", "shch", "", "y", "", "e", "yu", "ya" }   -- а … я
local TRX = { [0x451] = "yo", [0x454] = "ye", [0x456] = "i", [0x457] = "yi", [0x45E] = "u", [0x491] = "g" }
local function trCp(cp)
  local up, l = false, nil
  if cp >= 0x410 and cp <= 0x42F then up, l = true, TR[cp - 0x410 + 1]
  elseif cp >= 0x430 and cp <= 0x44F then l = TR[cp - 0x430 + 1]
  elseif cp >= 0x400 and cp <= 0x40F then up, l = true, TRX[cp + 0x50]
  elseif cp == 0x490 then up, l = true, "g"
  else l = TRX[cp] end
  l = l or ""
  if up and #l > 0 then l = l:sub(1, 1):upper() .. l:sub(2) end
  return l
end
local function isCyr(t, i)
  local b, c = t:byte(i), t:byte(i + 1)
  return b and c and b >= 208 and b <= 211 and c >= 128 and c <= 191
end
function W.Latin(t)
  if type(t) ~= "string" or not t:find(CYR) then return t end
  local out, i, n = {}, 1, #t
  while i <= n do
    if isCyr(t, i) then
      local j, lat = i, {}
      while j <= n do
        if isCyr(t, j) then
          lat[#lat + 1] = trCp((t:byte(j) - 192) * 64 + (t:byte(j + 1) - 128)); j = j + 2
        else
          local c = t:sub(j, j)
          if (c == " " or c == "-" or c == "'") and isCyr(t, j + 1) then lat[#lat + 1] = c; j = j + 1 else break end
        end
      end
      local latin = table.concat(lat)
      out[#out + 1] = t:sub(i, j - 1)
      -- not twice (a text that already has it, e.g. set again from GetText)
      if latin ~= "" and t:sub(j, j + #latin + 2) ~= " (" .. latin .. ")" then out[#out + 1] = " (" .. latin .. ")" end
      i = j
    else
      local k = t:find("[\208-\211]", i + 1) or (n + 1)
      out[#out + 1] = t:sub(i, k - 1); i = k
    end
  end
  return table.concat(out)
end

local function readable(fs)
  local setText, setColor, setFmt = fs.SetText, fs.SetTextColor, fs.SetFormattedText
  -- 1.4.x: for both factions – the Horde has light parchment boxes now too
  local function on() return lightBehind(fs) end
  fs.SetText = function(self, t)
    if type(t) == "string" and t:find("|c", 1, true) and on() then
      t = t:gsub("|c(%x%x)(%x%x%x%x%x%x)", function(a, hex) return "|c" .. a .. fixHex(hex) end)
    end
    return setText(self, W.Plain(W.Latin(t)))
  end
  fs.SetFormattedText = function(self, f, ...) return self:SetText(string.format(f, ...)) end
  fs.SetTextColor = function(self, r, g, b, a)
    if r and g and b and lum(r, g, b) > 0.4 and on() then r, g, b = darken(r, g, b) end
    return setColor(self, r, g, b, a)
  end
  -- the card behind may only be known once the text sits in the window: check again when shown
  return fs
end
W.Readable = readable

---------------------------------------------------------------------------
-- Fonts (1.3.1): a plain SetFont uses one font file, and FRIZQT, MORPHEUS and
-- ARIALN have no Cyrillic, Korean or Chinese letters – such names came out as
-- boxes. Every font goes through a font family: the given file for Latin
-- letters, the game's own fonts for the other alphabets (as the game does).
---------------------------------------------------------------------------
local ALPHA = {
  korean = "Fonts\\2002.TTF", simplifiedchinese = "Fonts\\ARKai_T.ttf", traditionalchinese = "Fonts\\blei00d.TTF",
}
local function russianOf(file)
  local f = tostring(file):upper()
  if f:find("MORPHEUS", 1, true) then return "Fonts\\MORPHEUS_CYR.TTF" end
  if f:find("SKURRI", 1, true) then return "Fonts\\SKURRI_CYR.TTF" end
  return "Fonts\\FRIZQT___CYR.TTF"
end
local families, nFam = {}, 0
function W.SetFont(fs, file, size, flags)
  file, size, flags = file or "Fonts\\FRIZQT__.TTF", size or 11, flags or ""
  local key = file .. "|" .. size .. "|" .. flags
  local fam = families[key]
  if fam == nil and type(CreateFontFamily) == "function" then
    nFam = nFam + 1
    local members = {
      { alphabet = "roman", file = file, height = size, flags = flags },
      { alphabet = "russian", file = russianOf(file), height = size, flags = flags },
      { alphabet = "korean", file = ALPHA.korean, height = size, flags = flags },
      { alphabet = "simplifiedchinese", file = ALPHA.simplifiedchinese, height = size, flags = flags },
      { alphabet = "traditionalchinese", file = ALPHA.traditionalchinese, height = size, flags = flags },
    }
    local ok, made = pcall(CreateFontFamily, "GuildEventManagerFont" .. nFam, members)
    fam = (ok and made) or false
    families[key] = fam
  end
  if fam and fs.SetFontObject and pcall(fs.SetFontObject, fs, fam) then return true end
  return fs:SetFont(file, size, flags)
end

function W.Text(parent, size, color, flags)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  readable(fs)
  W.SetFont(fs, "Fonts\\FRIZQT__.TTF", size or 11, flags or "")
  local c = W.C()[color or "text"] or color
  fs:SetTextColor(c[1], c[2], c[3])
  fs:SetJustifyH("LEFT")
  return fs
end

function W.Color(fs, color)
  local c = type(color) == "table" and color or W.C()[color or "text"]
  fs:SetTextColor(c[1], c[2], c[3])
end

-- Button; primary = accent colour (faction red / blue) with light text
function W.Button(parent, text, primary, h)
  local th = W.C()
  local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
  b:SetHeight(h or 22)
  local bg = primary and th.accent or th.panel2
  local border = primary and th.border or th.line
  paint(b, bg, border)
  local fs = b:CreateFontString(nil, "OVERLAY")
  W.SetFont(fs, "Fonts\\FRIZQT__.TTF", 10, "")
  local tc = primary and { 1, 0.95, 0.85 } or th.text
  fs:SetTextColor(tc[1], tc[2], tc[3])
  fs:SetPoint("CENTER")
  fs:SetText(text or "")
  b.label = fs
  b:SetWidth(math.max(40, fs:GetStringWidth() + 22))
  b:SetScript("OnEnter", function(self)
    if self:IsEnabled() then self:SetBackdropBorderColor(th.title[1], th.title[2], th.title[3], 1) end
    if self.tip then
      GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
      GameTooltip:SetText(self.tip[1], 1, 0.82, 0)
      if self.tip[2] then GameTooltip:AddLine(self.tip[2], 1, 1, 1, true) end
      GameTooltip:Show()
    end
  end)
  b:SetScript("OnLeave", function(self)
    self:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
    GameTooltip:Hide()
  end)
  b:SetScript("OnDisable", function(self) self:SetAlpha(0.45) end)
  b:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
  -- 1.4.x: on parchment a plain button (and every dropdown) is a light cream field
  -- with a brown rim and dark ink – in both factions (the dark Horde boxes had little contrast)
  if not primary then
    local function paper()
      if not lightBehind(b) then return end
      bg = { 0.93, 0.88, 0.76, 1 }; border = { 0.45, 0.32, 0.18, 0.85 }
      b:SetBackdropColor(bg[1], bg[2], bg[3], 1); b:SetBackdropBorderColor(border[1], border[2], border[3], border[4])
      fs:SetTextColor(0.20, 0.12, 0.05)
      b.onPaper = true
    end
    b:HookScript("OnShow", paper)
    if C_Timer and C_Timer.After then C_Timer.After(0, paper) end
  end
  return b
end

-- Choice chip: a small button that can be selected (one of several options)
-- a capsule button (rounded ends, like the mockup): fill + outline, 3-sliced
local function capsule(b)
  local parts = {}
  for _, kind in ipairs({ "pill", "pill_line" }) do
    local layer = kind == "pill" and "BACKGROUND" or "BORDER"
    local L = b:CreateTexture(nil, layer); L:SetTexture(W.ICONS .. kind); L:SetTexCoord(0, 0.25, 0, 1)
    local M = b:CreateTexture(nil, layer); M:SetTexture(W.ICONS .. kind); M:SetTexCoord(0.25, 0.75, 0, 1)
    local R = b:CreateTexture(nil, layer); R:SetTexture(W.ICONS .. kind); R:SetTexCoord(0.75, 1, 0, 1)
    L:SetPoint("TOPLEFT"); L:SetPoint("BOTTOMLEFT")
    R:SetPoint("TOPRIGHT"); R:SetPoint("BOTTOMRIGHT")
    M:SetPoint("TOPLEFT", L, "TOPRIGHT"); M:SetPoint("BOTTOMRIGHT", R, "BOTTOMLEFT")
    parts[kind] = { L, M, R }
  end
  local function size()
    local h = b:GetHeight()
    for _, set in pairs(parts) do set[1]:SetWidth(h / 2); set[3]:SetWidth(h / 2) end
  end
  b:HookScript("OnSizeChanged", size)
  size()
  function b:SetCapsuleColors(fill, line)
    for _, t in ipairs(parts.pill) do t:SetVertexColor(fill[1], fill[2], fill[3], fill[4] or 1) end
    for _, t in ipairs(parts.pill_line) do t:SetVertexColor(line[1], line[2], line[3], line[4] or 1) end
  end
end

function W.Chip(parent, text, w, h)
  local th = W.C()
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w or 60, h or 22)
  capsule(b)
  local fs = b:CreateFontString(nil, "OVERLAY")
  W.SetFont(fs, "Fonts\\FRIZQT__.TTF", 10, "")
  fs:SetPoint("LEFT", 8, 0); fs:SetPoint("RIGHT", -8, 0)
  fs:SetWordWrap(false)
  fs:SetText(text or "")
  b.label = fs
  function b:SetSelected(on)
    self.selected = on and true or false
    local bg = self.selected and th.accent or th.panel2
    local bd = self.selected and th.title or th.line
    self:SetCapsuleColors(bg, bd)
    local tc = self.selected and { 1, 0.95, 0.85 } or th.text
    fs:SetTextColor(tc[1], tc[2], tc[3])
  end
  b:SetScript("OnEnter", function(self)
    self:SetCapsuleColors(self.selected and th.accent or th.panel2, th.title)
    if self.tip then
      GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
      GameTooltip:SetText(self.tip[1], 1, 0.82, 0)
      if self.tip[2] then GameTooltip:AddLine(self.tip[2], 1, 1, 1, true) end
      GameTooltip:Show()
    end
  end)
  b:SetScript("OnLeave", function(self) self:SetSelected(self.selected); GameTooltip:Hide() end)
  b:SetScript("OnDisable", function(self) self:SetAlpha(0.45) end)
  b:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
  b:SetSelected(false)
  return b
end

function W.SetLabel(b, text)
  b.label:SetText(text or "")
  b:SetWidth(math.max(40, b.label:GetStringWidth() + 22))
end

---------------------------------------------------------------------------
-- Icons (Media/Icons, own drawings): white ones are tinted, the coloured
-- ones (check, cross, unknown, dash, role_*) are used as they are.
---------------------------------------------------------------------------
W.ICONS = "Interface\\AddOns\\GuildEventManager\\Media\\Icons\\"
function W.Icon(name) return W.ICONS .. name end
function W.IsOwnIcon(path) return type(path) == "string" and path:sub(1, #W.ICONS) == W.ICONS end
-- an icon inside a text: W.InlineIcon("check", 12)
function W.InlineIcon(name, size)
  size = size or 12
  return "|T" .. W.ICONS .. name .. ":" .. size .. ":" .. size .. "|t"
end
-- yes / no / unknown as an inline icon
function W.Mark(v, size)
  if v == nil then return W.InlineIcon("dash", size) end
  return W.InlineIcon(v and "check" or "cross", size)
end

-- a texture for an icon, tinted with a theme colour key (or { r, g, b })
function W.IconTex(parent, name, size, color, layer)
  local t = parent:CreateTexture(nil, layer or "ARTWORK")
  t:SetSize(size or 16, size or 16)
  t:SetTexture(W.ICONS .. name)
  local c = type(color) == "table" and color or W.C()[color or "muted"]
  if c then t:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end
  return t
end

-- a flat button with an icon; :SetCount(n) shows a red dot with a number
function W.IconButton(parent, name, size, tip)
  local th = W.C()
  size = size or 28
  local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
  b:SetSize(size, size)
  paint(b, { 0, 0, 0, 0 }, { 0, 0, 0, 0 })
  b.icon = W.IconTex(b, name, math.floor(size * 0.68), "muted")
  b.icon:SetPoint("CENTER")
  b:SetScript("OnEnter", function(self)
    self:SetBackdropColor(th.panel2[1], th.panel2[2], th.panel2[3], 0.9)
    self.icon:SetVertexColor(th.htitle[1], th.htitle[2], th.htitle[3])
    if self.tip then
      GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
      GameTooltip:SetText(type(self.tip) == "function" and self.tip() or self.tip)
      GameTooltip:Show()
    end
  end)
  b:SetScript("OnLeave", function(self)
    self:SetBackdropColor(0, 0, 0, 0)
    self.icon:SetVertexColor(th.muted[1], th.muted[2], th.muted[3])
    GameTooltip:Hide()
  end)
  b.tip = tip
  b.dot = b:CreateTexture(nil, "OVERLAY")
  b.dot:SetSize(15, 15); b.dot:SetPoint("TOPRIGHT", 1, 1)
  b.dot:SetTexture(W.ICONS .. "dot"); b.dot:SetVertexColor(0.80, 0.22, 0.16)
  b.count = b:CreateFontString(nil, "OVERLAY")
  W.SetFont(b.count, "Fonts\\ARIALN.TTF", 9, "")
  b.count:SetPoint("CENTER", b.dot, "CENTER", 0, 0)
  b.count:SetTextColor(1, 1, 1)
  function b:SetCount(n)
    n = tonumber(n) or 0
    self.dot:SetShown(n > 0); self.count:SetShown(n > 0)
    self.count:SetText(n > 9 and "9+" or tostring(n))
  end
  b:SetCount(0)
  return b
end

function W.Close(parent, onClick)
  local b = W.IconButton(parent, "close", 22)
  b:SetPoint("TOPRIGHT", -6, -6)
  b:SetScript("OnClick", onClick or function() parent:Hide() end)
  return b
end

function W.Bar(parent, h)
  local th = W.C()
  local bar = CreateFrame("StatusBar", nil, parent)
  bar:SetHeight(h or 6)
  bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
  bar:SetStatusBarColor(th.title[1], th.title[2], th.title[3])
  bar:SetMinMaxValues(0, 1)
  local bg = bar:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, 0.35)
  return bar
end

function W.Edit(parent, w, h, multi)
  local th = W.C()
  local e = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
  paint(e, { 0, 0, 0, 0.25 }, th.line)
  W.SetFont(e, "Fonts\\FRIZQT__.TTF", 11, "")
  e:SetTextColor(th.text[1], th.text[2], th.text[3])
  e:SetTextInsets(6, 6, multi and 4 or 0, multi and 4 or 0)
  e:SetSize(w or 120, h or 22)
  e:SetAutoFocus(false)
  if multi then e:SetMultiLine(true) end
  e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  if not multi then e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end) end
  -- 1.4.x: on parchment a field is written on a line of ink (no grey box)
  e.ink = e:CreateTexture(nil, "BORDER"); e.ink:SetHeight(1); e.ink:SetPoint("BOTTOMLEFT", 2, 1); e.ink:SetPoint("BOTTOMRIGHT", -2, 1)
  e.ink:SetColorTexture(0.30, 0.20, 0.10, 0.75); e.ink:Hide()
  local function paper()
    if not lightBehind(e) then
      e.onPaper = false; e.ink:Hide()
      e:SetBackdropColor(0, 0, 0, 0.25); local l = th.line; e:SetBackdropBorderColor(l[1], l[2], l[3], l[4] or 1)
      e:SetTextColor(th.text[1], th.text[2], th.text[3])
      return
    end
    e.onPaper = true; e.ink:Show()
    e:SetBackdropColor(1, 0.985, 0.93, 0.55)          -- light cream field, a thin brown rim, dark ink
    e:SetBackdropBorderColor(0.45, 0.32, 0.18, 0.55)
    e:SetTextColor(0.18, 0.11, 0.05)
  end
  e:HookScript("OnShow", paper)
  -- a field built on a page that is already open gets no OnShow: check once it sits in its place
  if C_Timer and C_Timer.After then C_Timer.After(0, paper) end
  e:HookScript("OnEditFocusGained", function(self) if self.onPaper then self.ink:SetColorTexture(0.55, 0.30, 0.05, 1); self.ink:SetHeight(2) end end)
  e:HookScript("OnEditFocusLost", function(self) if self.onPaper then self.ink:SetColorTexture(0.30, 0.20, 0.10, 0.75); self.ink:SetHeight(1) end end)
  return e
end

function W.Check(parent, label, onClick)
  local th = W.C()
  local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
  b:SetSize(14, 14)
  -- 1.4.x: a small brass-rimmed box with the game's own check mark
  paint(b, { 0.07, 0.05, 0.04, 0.9 }, { 0.78, 0.62, 0.30, 1 })
  b.gemSeeThrough = true   -- its label inks on parchment like any other text
  b.shine = b:CreateTexture(nil, "ARTWORK"); b.shine:SetPoint("TOPLEFT", 1, -1); b.shine:SetPoint("TOPRIGHT", -1, -1); b.shine:SetHeight(5)
  b.shine:SetColorTexture(1, 0.9, 0.6, 0.12)
  b.mark = b:CreateTexture(nil, "OVERLAY")
  b.mark:SetSize(20, 20); b.mark:SetPoint("CENTER", 1, 1)
  b.mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
  b.text = W.Text(b, 11)
  b.text:SetPoint("LEFT", b, "RIGHT", 6, 0)
  b.text:SetText(label or "")
  function b:SetChecked(on) self.checked = on and true or false; self.mark:SetShown(self.checked) end
  function b:GetChecked() return self.checked end
  b:SetScript("OnClick", function(self)
    self:SetChecked(not self.checked)
    if onClick then onClick(self, self.checked) end
  end)
  b:SetChecked(false)
  return b
end

-- Scroll area: returns the scroll frame; put rows into frame.content
function W.Scroll(parent)
  local s = CreateFrame("ScrollFrame", nil, parent)
  local c = CreateFrame("Frame", nil, s)
  c:SetSize(10, 10)
  s:SetScrollChild(c)
  s.content = c
  s:EnableMouseWheel(true)
  s:SetScript("OnMouseWheel", function(self, delta)
    local max = math.max(0, c:GetHeight() - self:GetHeight())
    local v = math.min(max, math.max(0, self:GetVerticalScroll() - delta * 40))
    self:SetVerticalScroll(v)
  end)
  s:SetScript("OnSizeChanged", function(self, w) c:SetWidth(w); self:UpdateThumb() end)
  -- 1.4.x: a slim leather-brown thumb on the right shows where you are (only when there is more)
  s.thumb = s:CreateTexture(nil, "OVERLAY", nil, 7); s.thumb:SetWidth(3); s.thumb:SetColorTexture(0.78, 0.60, 0.30, 0.55); s.thumb:Hide()
  function s:UpdateThumb()
    local vh, ch = self:GetHeight() or 0, c:GetHeight() or 0
    if vh <= 0 or ch <= vh + 2 then self.thumb:Hide() return end
    local th = math.max(18, vh * vh / ch)
    local pos = (self:GetVerticalScroll() or 0) / (ch - vh)
    self.thumb:SetHeight(th); self.thumb:ClearAllPoints()
    self.thumb:SetPoint("TOPRIGHT", self, "TOPRIGHT", 3, -(vh - th) * math.min(1, math.max(0, pos)))
    self.thumb:Show()
  end
  s:HookScript("OnVerticalScroll", function(self) self:UpdateThumb() end)
  function s:SetContentHeight(h)
    c:SetHeight(math.max(1, h))
    local max = math.max(0, h - (self:GetHeight() or 0))
    if (self:GetVerticalScroll() or 0) > max then self:SetVerticalScroll(max) end
    self:UpdateThumb()
  end
  return s
end

-- Pool of rows inside a parent: W.Pool(parent, create) -> pool:Get(i), pool:HideFrom(n)
function W.Pool(parent, create)
  local pool = { items = {} }
  function pool:Get(i)
    local r = self.items[i]
    if not r then r = create(parent, i); self.items[i] = r end
    r:Show()
    return r
  end
  function pool:HideFrom(n) for i = n, #self.items do self.items[i]:Hide() end end
  return pool
end

-- Dropdown: a button that opens the menu; options = { { value, text } }
function W.Dropdown(parent, width, getOptions, getValue, onSelect)
  local b = W.Button(parent, "", false, 22)
  b:SetWidth(width or 140)
  b.label:ClearAllPoints()
  b.label:SetPoint("LEFT", 8, 0)
  b.label:SetPoint("RIGHT", -18, 0)
  b.label:SetJustifyH("LEFT")
  b.label:SetWordWrap(false)
  local arrow = W.Text(b, 9, "muted")
  arrow:SetPoint("RIGHT", -6, 0)
  arrow:SetText("v")
  b.arrow = arrow
  b:HookScript("OnShow", function() if b.onPaper then arrow:SetTextColor(0.36, 0.24, 0.12) end end)
  if C_Timer and C_Timer.After then C_Timer.After(0.05, function() if b.onPaper then arrow:SetTextColor(0.36, 0.24, 0.12) end end) end
  function b:Refresh()
    local v = getValue()
    for _, o in ipairs(getOptions()) do if o[1] == v then self.label:SetText(o[2]); return end end
    self.label:SetText(v and tostring(v) or "–")
  end
  b:SetScript("OnClick", function(self)
    W.OpenMenu(self, function(_, root)
      local opts = getOptions()
      for _, o in ipairs(opts) do
        root:CreateRadio(o[2], function() return getValue() == o[1] end, function() onSelect(o[1]); self:Refresh() end)
      end
    end)
  end)
  b:Refresh()
  return b
end

---------------------------------------------------------------------------
-- Own dialog: W.Dialog{ text, edit = true, editText, accept, cancel, onAccept = function(text) end, noCancel, alt, onAlt }
---------------------------------------------------------------------------
local dialog
local function buildDialog()
  local d = W.Box(UIParent, 440, 140, "bg")
  d:SetBackdropBorderColor(W.C().border[1], W.C().border[2], W.C().border[3], 1)
  d:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
  d:SetFrameStrata("DIALOG")
  d:SetToplevel(true)
  d:EnableMouse(true)
  d:SetMovable(true)
  d:RegisterForDrag("LeftButton")
  d:SetScript("OnDragStart", d.StartMoving)
  d:SetScript("OnDragStop", d.StopMovingOrSizing)
  d:Hide()
  _G.GuildEventManagerDialog = d
  tinsert(UISpecialFrames, "GuildEventManagerDialog")
  d.text = d:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  d.text:SetPoint("TOPLEFT", 16, -16)
  d.text:SetPoint("TOPRIGHT", -16, -16)
  d.text:SetJustifyH("LEFT")
  d.text:SetSpacing(2)
  local e = CreateFrame("EditBox", nil, d, "BackdropTemplate")
  paint(e, { 0, 0, 0, 0.5 }, W.C().line)
  e:SetFontObject(GameFontHighlightSmall)
  e:SetTextInsets(6, 6, 0, 0)
  e:SetHeight(22)
  e:SetAutoFocus(false)
  e:SetScript("OnEscapePressed", function() d:Hide() end)
  e:SetScript("OnEnterPressed", function() d.ok:Click() end)
  d.edit = e
  d.ok = W.Button(d, OKAY or "OK", true, 24)
  d.cancel = W.Button(d, CANCEL or "Cancel", false, 24)
  d.cancel:SetScript("OnClick", function() d:Hide() end)
  d.alt = W.Button(d, "", true, 24)
  d.alt:SetScript("OnClick", function()
    local fn = d.onAlt
    d:Hide()
    if fn then fn() end
  end)
  d.ok:SetScript("OnClick", function()
    local fn, txt = d.onAccept, d.edit:IsShown() and d.edit:GetText() or nil
    d:Hide()
    if fn then fn(txt) end
  end)
  return d
end

function W.Dialog(opts)
  dialog = dialog or buildDialog()
  local d = dialog
  d.onAccept = opts.onAccept
  d.onAlt = opts.onAlt
  d.text:SetText(opts.text or "")
  W.SetLabel(d.ok, opts.accept or OKAY or "OK")
  W.SetLabel(d.cancel, opts.cancel or CANCEL or "Cancel")
  d.cancel:SetShown(not opts.noCancel)
  local h = 16 + d.text:GetStringHeight() + 14
  if opts.edit then
    d.edit:ClearAllPoints()
    d.edit:SetPoint("TOPLEFT", d.text, "BOTTOMLEFT", 0, -12)
    d.edit:SetPoint("RIGHT", -16, 0)
    d.edit:SetText(opts.editText or "")
    d.edit:Show()
    h = h + 34
  else
    d.edit:Hide()
  end
  d.ok:ClearAllPoints(); d.cancel:ClearAllPoints()
  d.cancel:SetPoint("BOTTOMRIGHT", -16, 14)
  if opts.noCancel then d.ok:SetPoint("BOTTOMRIGHT", -16, 14) else d.ok:SetPoint("RIGHT", d.cancel, "LEFT", -8, 0) end
  -- optional second choice (alt, onAlt) left of the accept button
  d.alt:ClearAllPoints()
  if opts.alt then
    W.SetLabel(d.alt, opts.alt)
    d.alt:SetPoint("RIGHT", d.ok, "LEFT", -8, 0)
    d.alt:Show()
  else
    d.alt:Hide()
  end
  d:SetHeight(h + 24 + 28)
  d:Show()
  if opts.edit then d.edit:SetFocus(); d.edit:HighlightText() end
end

---------------------------------------------------------------------------
-- Own context menu instead of Blizzard's MenuUtil. Same builder calls as MenuUtil:
-- W.OpenMenu(owner, function(owner, root) root:CreateTitle(..) root:CreateRadio(..) root:CreateButton(..) end)
-- A button with entries of its own opens a submenu on the right.
---------------------------------------------------------------------------
local Node = {}
Node.__index = Node
local function newNode(kind, text, fn, isSel) return setmetatable({ kind = kind, text = text, fn = fn, isSel = isSel, items = {} }, Node) end
function Node:CreateTitle(t) table.insert(self.items, newNode("title", t)) end
function Node:CreateDivider() table.insert(self.items, newNode("div")) end
function Node:CreateRadio(t, isSel, fn) local n = newNode("radio", t, fn, isSel); table.insert(self.items, n); return n end
function Node:CreateButton(t, fn) local n = newNode("button", t, fn); table.insert(self.items, n); return n end

local levels, catcher = {}, nil
local ROW_H = 20
local function hideFrom(depth)
  for d = depth, #levels do levels[d]:Hide() end
  if depth <= 1 and catcher then catcher:Hide() end
end

local showLevel
local function getLevel(depth)
  local f = levels[depth]
  if f then return f end
  f = W.Box(UIParent, 160, 40)
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:SetFrameLevel(10 + depth * 5)
  f:SetBackdropColor(0.08, 0.06, 0.05, 0.98)
  -- 1.4.x: dark leather with a gold rim (like the side bar)
  f:SetBackdropBorderColor(0.62, 0.48, 0.24, 1)
  if ns.UI and ns.UI.Material then
    f.leather = f:CreateTexture(nil, "BACKGROUND", nil, 1); f.leather:SetPoint("TOPLEFT", 1, -1); f.leather:SetPoint("BOTTOMRIGHT", -1, 1)
    ns.UI.Material(f.leather, "leather", "side")
    f.dim = f:CreateTexture(nil, "BACKGROUND", nil, 7); f.dim:SetPoint("TOPLEFT", 1, -1); f.dim:SetPoint("BOTTOMRIGHT", -1, 1); f.dim:SetColorTexture(0.05, 0.035, 0.025, 0.45)
  end
  f:EnableMouse(true)
  f.rows = {}
  f:Hide()
  levels[depth] = f
  return f
end

local function getRow(f, i, depth)
  local r = f.rows[i]
  if r then return r end
  r = CreateFrame("Button", nil, f)
  r:SetHeight(ROW_H)
  r.hl = r:CreateTexture(nil, "HIGHLIGHT")
  r.hl:SetColorTexture(W.C().border[1], W.C().border[2], W.C().border[3], 0.25)
  r.hl:SetAllPoints()
  r.mark = r:CreateTexture(nil, "OVERLAY")
  r.mark:SetSize(8, 8)
  r.mark:SetPoint("LEFT", 8, 0)
  r.mark:SetColorTexture(W.C().title[1], W.C().title[2], W.C().title[3], 1)
  r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.text:SetPoint("LEFT", 22, 0)
  r.text:SetJustifyH("LEFT")
  r.arrow = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.arrow:SetPoint("RIGHT", -8, 0)
  r.arrow:SetText(">")
  r.line = r:CreateTexture(nil, "ARTWORK")
  r.line:SetColorTexture(W.C().border[1], W.C().border[2], W.C().border[3], 0.5)
  r.line:SetHeight(1)
  r.line:SetPoint("LEFT", 6, 0)
  r.line:SetPoint("RIGHT", -6, 0)
  r:SetScript("OnEnter", function(self)
    local n = self.node
    if n and #n.items > 0 then showLevel(n, depth + 1, self) else hideFrom(depth + 1) end
  end)
  r:SetScript("OnClick", function(self)
    local n = self.node
    if not n or n.kind == "title" or n.kind == "div" then return end
    if #n.items > 0 then showLevel(n, depth + 1, self) return end
    hideFrom(1)
    if n.fn then n.fn() end
  end)
  f.rows[i] = r
  return r
end

-- long menus (raids planned months ahead) show MENU_MAX rows and scroll with the mouse wheel
local MENU_MAX = 18
showLevel = function(node, depth, anchor)
  hideFrom(depth)
  local f = getLevel(depth)
  local width, y = node.width or 120, -6
  local all = node.items
  local maxOff = math.max(0, #all - MENU_MAX)
  node.off = math.min(maxOff, math.max(0, node.off or 0))
  local items = all
  if #all > MENU_MAX then
    items = {}
    for i = node.off + 1, node.off + MENU_MAX do items[#items + 1] = all[i] end
  end
  f:EnableMouseWheel(#all > MENU_MAX)
  f:SetScript("OnMouseWheel", function(_, delta)
    node.off = node.off - delta * 3
    showLevel(node, depth, anchor)
  end)
  f.more = f.more or W.Text(f, 9, "muted")
  f.more:SetShown(#all > MENU_MAX)
  if #all > MENU_MAX then
    f.more:ClearAllPoints(); f.more:SetPoint("BOTTOMRIGHT", -6, 3)
    f.more:SetText((node.off + 1) .. "–" .. (node.off + #items) .. " / " .. #all)
  end
  for i, n in ipairs(items) do
    local r = getRow(f, i, depth)
    r.node = n
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", 1, y)
    r:SetPoint("RIGHT", -1, 0)
    local isDiv = n.kind == "div"
    r:SetHeight(isDiv and 8 or ROW_H)
    r.line:SetShown(isDiv)
    r.text:SetShown(not isDiv)
    r.text:SetText(n.text or "")
    r.text:SetTextColor(n.kind == "title" and W.C().htitle[1] or W.C().menuText[1], n.kind == "title" and W.C().htitle[2] or W.C().menuText[2], n.kind == "title" and W.C().htitle[3] or W.C().menuText[3])
    r.mark:SetShown(n.kind == "radio" and n.isSel and n.isSel() or false)
    r.arrow:SetShown(#n.items > 0)
    r.hl:SetShown(n.kind ~= "title" and not isDiv)
    r:EnableMouse(n.kind ~= "title" and not isDiv)
    r:Show()
    width = math.max(width, (r.text:GetStringWidth() or 0) + 22 + 28)
    y = y - (isDiv and 8 or ROW_H)
  end
  for i = #items + 1, #f.rows do f.rows[i]:Hide() end
  node.width = width
  f:SetSize(width, -y + 6 + (#all > MENU_MAX and 12 or 0))
  f:ClearAllPoints()
  if depth == 1 then f:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  else f:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 2, 6) end
  f:SetClampedToScreen(true)
  f:Show()
end

function W.OpenMenu(owner, build)
  if not catcher then
    catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:SetFrameLevel(1)
    catcher:RegisterForClicks("AnyUp")
    catcher:SetScript("OnClick", function() hideFrom(1) end)
  end
  if levels[1] and levels[1]:IsShown() and levels[1].owner == owner then hideFrom(1) return end
  local root = newNode("root")
  build(owner, root)
  catcher:Show()
  showLevel(root, 1, owner)
  levels[1].owner = owner
end

-- Name completion for an edit box (0.9): suggests guild members while typing.
-- The rest of the first match is filled in and highlighted (Tab or Enter takes
-- it), a list below shows up to 6 matches to click. getNames() -> { display names }.
function W.NameComplete(edit, getNames, onPick)
  local th = W.C()
  local list = CreateFrame("Frame", nil, edit, "BackdropTemplate")
  paint(list, th.panel, th.line)
  list:SetFrameStrata("DIALOG")
  list:SetPoint("TOPLEFT", edit, "BOTTOMLEFT", 0, -2)
  list:SetWidth(math.max(edit:GetWidth() or 140, 160))
  list:Hide()
  list.rows = {}
  local function pick(name)
    edit:SetText(name)
    edit:SetCursorPosition(#name)
    edit:HighlightText(0, 0)
    list:Hide()
    if onPick then onPick(name) end
  end
  local function matches(text)
    local out, q = {}, tostring(text or ""):lower()
    if q == "" then return out end
    local names = getNames() or {}
    for _, n in ipairs(names) do if n:lower():sub(1, #q) == q then out[#out + 1] = n end end
    if #out < 6 then
      for _, n in ipairs(names) do
        if n:lower():sub(1, #q) ~= q and n:lower():find(q, 1, true) then out[#out + 1] = n end
        if #out >= 6 then break end
      end
    end
    return out
  end
  edit:HookScript("OnTextChanged", function(self, user)
    if not user then return end
    local text = self:GetText() or ""
    local m = matches(text)
    -- inline completion: only when the typed text is a prefix
    local first = m[1]
    if first and first:lower():sub(1, #text) == text:lower() and #first > #text then
      self:SetText(text .. first:sub(#text + 1))
      self:HighlightText(#text, #first)
      self:SetCursorPosition(#text)
    end
    for i = 1, 6 do
      local r = list.rows[i]
      if not r then
        r = CreateFrame("Button", nil, list)
        r:SetHeight(16)
        r:SetPoint("TOPLEFT", 4, -3 - (i - 1) * 16); r:SetPoint("RIGHT", -4, 0)
        r.t = W.Text(r, 11, "text"); r.t:SetPoint("LEFT", 2, 0)
        r.hl = r:CreateTexture(nil, "HIGHLIGHT"); r.hl:SetAllPoints(); r.hl:SetColorTexture(1, 1, 1, 0.08)
        r:SetScript("OnClick", function(b) pick(b.name) end)
        list.rows[i] = r
      end
      r.name = m[i]
      r.t:SetText(m[i] or "")
      r:SetShown(m[i] ~= nil)
    end
    list:SetHeight(math.min(#m, 6) * 16 + 6)
    list:SetShown(#m > 1 or (#m == 1 and m[1]:lower() ~= text:lower() and not (first and first:lower():sub(1, #text) == text:lower())))
  end)
  edit:HookScript("OnTabPressed", function(self)
    local t = self:GetText() or ""
    self:HighlightText(0, 0); self:SetCursorPosition(#t)
    list:Hide()
  end)
  edit:HookScript("OnEnterPressed", function() list:Hide() end)
  edit:HookScript("OnEditFocusLost", function() ns.Schedule("gemCompleteHide", 0.2, function() list:Hide() end) end)
  return list
end

-- Display names of all guild members (for W.NameComplete)
function W.MemberNames()
  local out = {}
  for k in pairs(ns.Guild.roster) do out[#out + 1] = ns.Guild.Display(k) end
  table.sort(out)
  return out
end

-- Badges (0.9): a row of small tags – round capsules (ranks) and square boxes
-- (functions), tinted in their colour. When they do not fit, the font and the
-- padding shrink; at the smallest size they wrap into further lines.
-- bar = W.Badges(parent); h = bar:Set({ { text, col = "rrggbb", round = true }, ... }, width)
local function hexrgb(c)
  c = c or "bdad9c"
  return tonumber(c:sub(1, 2), 16) / 255, tonumber(c:sub(3, 4), 16) / 255, tonumber(c:sub(5, 6), 16) / 255
end

function W.Badges(parent)
  local bar = CreateFrame("Frame", nil, parent)
  bar:SetSize(10, 16)
  bar.items = {}
  local function get(i)
    local b = bar.items[i]
    if b then return b end
    b = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    capsule(b)
    b.t = b:CreateFontString(nil, "OVERLAY")
    b.t:SetPoint("CENTER", 0, 0)
    b.t:SetWordWrap(false)
    bar.items[i] = b
    return b
  end
  local SIZES = { { 10, 16, 6 }, { 9, 14, 5 }, { 8, 13, 4 } }
  function bar:Set(list, width)
    width = width or self:GetWidth() or 200
    local n = #list
    local function measure(sz)
      local total = 0
      for i, it in ipairs(list) do
        local b = get(i)
        W.SetFont(b.t, "Fonts\\FRIZQT__.TTF", sz[1], "")
        b.t:SetText(it.text or "")
        b.w = b.t:GetStringWidth() + sz[3] * 2 + (it.round and 4 or 0)
        total = total + b.w + (i > 1 and 3 or 0)
      end
      return total
    end
    local sz = SIZES[1]
    for _, s in ipairs(SIZES) do sz = s; if measure(s) <= width then break end end
    local x, y, lineH = 0, 0, sz[2]
    for i, it in ipairs(list) do
      local b = get(i)
      if x > 0 and x + b.w > width then x = 0; y = y + lineH + 2 end
      b:ClearAllPoints(); b:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
      b:SetSize(b.w, lineH)
      local r, g, bl = hexrgb(it.col)
      if it.round then
        b:SetBackdrop(nil)
        b:SetCapsuleColors({ r * 0.30, g * 0.30, bl * 0.30, 1 }, { r * 0.75, g * 0.75, bl * 0.75, 1 })
      else
        b:SetCapsuleColors({ 0, 0, 0, 0 }, { 0, 0, 0, 0 })
        b:SetBackdrop(BACKDROP)
        b:SetBackdropColor(r * 0.22, g * 0.22, bl * 0.22, 1)
        b:SetBackdropBorderColor(r * 0.65, g * 0.65, bl * 0.65, 1)
      end
      b.t:SetTextColor(math.min(1, r * 1.05), math.min(1, g * 1.05), math.min(1, bl * 1.05))
      b:Show()
      x = x + b.w + 3
    end
    for i = n + 1, #self.items do self.items[i]:Hide() end
    local h = (n > 0) and (y + lineH) or 0
    self:SetHeight(math.max(1, h))
    return h
  end
  return bar
end
