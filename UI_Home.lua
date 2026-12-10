local ADDON, ns = ...
-- Overview: banner progress, the next event with the own sign-up, the newest
-- bookings of all modules and the notices.
local U, G, T, W, UI, Pts, E, Lg = ns.U, ns.Guild, ns.Theme, ns.W, ns.UI, ns.Points, ns.Events, ns.Ledger
local L = ns.L

-- 1.4.x: the three blocks as plaques – dark with a double border and brass rivets
local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local function card(parent, w)
  local th = T.Current()
  local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
  W.Paint(b, { 0.20, 0.14, 0.11, 1 }, { 0.42, 0.32, 0.21, 1 })
  b:SetHeight(76)
  b.wood = b:CreateTexture(nil, "BACKGROUND", nil, 0); b.wood:SetPoint("TOPLEFT", 1, -1); b.wood:SetPoint("BOTTOMRIGHT", -1, 1); UI.Material(b.wood, "woodplain", "plaque")
  b.bg = b:CreateTexture(nil, "BACKGROUND", nil, 1); b.bg:SetPoint("TOPLEFT", 1, -1); b.bg:SetPoint("BOTTOMRIGHT", -1, 1); b.bg:SetColorTexture(1, 1, 1, 1)
  UI.Grad(b.bg, "VERTICAL", { 0, 0, 0, 0.45 }, { 1, 0.85, 0.6, 0.05 })
  b.inner = CreateFrame("Frame", nil, b, "BackdropTemplate"); b.inner:SetPoint("TOPLEFT", 3, -3); b.inner:SetPoint("BOTTOMRIGHT", -3, 3)
  W.Paint(b.inner, { 0, 0, 0, 0 }, { 0.30, 0.22, 0.15, 1 })
  for _, pt in ipairs({ { "TOPLEFT", 8, -8 }, { "TOPRIGHT", -8, -8 }, { "BOTTOMLEFT", 8, 8 }, { "BOTTOMRIGHT", -8, 8 } }) do
    local r = b:CreateTexture(nil, "OVERLAY"); r:SetTexture(CIRCLE); r:SetSize(6, 6); r:SetPoint(pt[1], pt[2], pt[3])
    r:SetVertexColor(0.86, 0.72, 0.38)
  end
  b.label = W.Text(b, 12); W.SetFont(b.label, "Fonts\\MORPHEUS.TTF", 13, ""); b.label:SetPoint("TOPLEFT", 14, -10)
  b.label:SetTextColor(0.84, 0.68, 0.30)
  b.value = W.Text(b, 16); b.value:SetPoint("TOPLEFT", b.label, "BOTTOMLEFT", 0, -5); b.value:SetPoint("RIGHT", -14, 0)
  b.value:SetWordWrap(false); b.value:SetTextColor(0.96, 0.90, 0.78)
  b.bar = W.Bar(b, 5); b.bar:SetPoint("TOPLEFT", b.value, "BOTTOMLEFT", 0, -6); b.bar:SetPoint("RIGHT", -14, 0)
  b.bar:SetStatusBarColor(0.86, 0.68, 0.28); b.bar:Hide()
  b.info = W.Text(b, 10); b.info:SetPoint("TOPLEFT", b.value, "BOTTOMLEFT", 0, -6); b.info:SetPoint("RIGHT", -14, 0)
  b.info:SetWordWrap(false); b.info:SetTextColor(0.74, 0.66, 0.52)
  UI.Round(b, 9, th.panel, { 0.42, 0.32, 0.21 })
  b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(0.86, 0.68, 0.30, 1) end)
  b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(0.42, 0.32, 0.21, 1) end)
  return b
end

UI.Plaque = card

local function nextEvent()
  local best
  for _, e in ipairs(E.List(function(e) return E.IsOpen(e) and e.kind ~= "season" and ns.Profile.IsTypeActive(e.type) end)) do
    if not best then best = e end
  end
  return best
end

local function build(p)
  p.cards = {}
  for i = 1, 3 do
    local c = card(p)
    if i == 1 then c:SetPoint("TOPLEFT", 0, 0) else c:SetPoint("LEFT", p.cards[i - 1], "RIGHT", 10, 0) end
    p.cards[i] = c
  end
  p.cards[1]:SetScript("OnClick", function() UI.Show("banner") end)
  p.cards[2]:SetScript("OnClick", function(self) if self.ev then UI.Show("events"); ns.UIEvents.OpenDetail(self.ev) end end)
  p.cards[3]:SetScript("OnClick", function() UI.Show("events") end)

  local left = CreateFrame("Frame", nil, p)
  left:SetPoint("TOPLEFT", 0, -92); left:SetPoint("BOTTOMRIGHT", p, "BOTTOM", -6, 0)
  p.ledHead = UI.Section(left, L.HOME_LEDGER)
  p.ledHead:SetPoint("TOPLEFT", 0, 0)
  p.ledAll = W.Button(left, L.HOME_ALL, false, 20)
  p.ledAll:SetPoint("TOPRIGHT", 0, 2)
  p.ledAll:SetScript("OnClick", function() UI.Show("ledger") end)
  p.ledHead.line:SetPoint("RIGHT", p.ledAll, "LEFT", -8, 0)
  -- 1.4.x: on parchment, the rows like in the honour book
  p.ledBox = CreateFrame("Frame", nil, left)
  p.ledBox:SetPoint("TOPLEFT", 0, -26); p.ledBox:SetPoint("BOTTOMRIGHT", 0, 0)
  p.ledBox.paper = p.ledBox:CreateTexture(nil, "BACKGROUND"); p.ledBox.paper:SetAllPoints(); UI.SetPaper(p.ledBox.paper)
  UI.Round(p.ledBox, 9, T.Current().panel)
  p.ledRows = W.Pool(p.ledBox, function(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetHeight(24)
    r.band = r:CreateTexture(nil, "BACKGROUND", nil, 1); r.band:SetAllPoints(); r.band:SetColorTexture(0.45, 0.28, 0.08, 0.08)
    r.sep = r:CreateTexture(nil, "ARTWORK"); r.sep:SetColorTexture(0.42, 0.27, 0.12, 0.4); r.sep:SetHeight(1)
    r.sep:SetPoint("BOTTOMLEFT"); r.sep:SetPoint("BOTTOMRIGHT")
    r.when = W.Text(r, 10); r.when:SetPoint("LEFT", 2, 0); r.when:SetWidth(38); UI.Ink(r.when, UI.INK_MUTED)
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(16, 16); r.icon:SetPoint("LEFT", 40, 0); r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.cls = r:CreateTexture(nil, "ARTWORK"); r.cls:SetSize(13, 13); r.cls:SetPoint("LEFT", r.icon, "RIGHT", 4, 0)
    r.text = W.Text(r, 12); r.text:SetPoint("LEFT", 78, 0); r.text:SetPoint("RIGHT", -4, 0); r.text:SetWordWrap(false); UI.Ink(r.text, UI.INK_TEXT)
    return r
  end)
  p.ledEmpty = W.Text(p.ledBox, 12); p.ledEmpty:SetPoint("TOPLEFT", 14, -12); p.ledEmpty:SetText(L.LEDGER_EMPTY); UI.Ink(p.ledEmpty, UI.INK_MUTED)

  local right = CreateFrame("Frame", nil, p)
  right:SetPoint("TOPLEFT", p, "TOP", 6, -92); right:SetPoint("BOTTOMRIGHT", 0, 0)
  p.notHead = UI.Section(right, L.NOTICES)
  p.notHead:SetPoint("TOPLEFT", 0, 0)
  -- 1.4.x: a notice board – planks of wood, notes of parchment with a red pin
  p.notBox = CreateFrame("Frame", nil, right, "BackdropTemplate")
  p.notBox:SetPoint("TOPLEFT", 0, -26); p.notBox:SetPoint("BOTTOMRIGHT", 0, 0)
  W.Paint(p.notBox, { 0.33, 0.23, 0.16, 1 }, { 0.14, 0.09, 0.06, 1 })
  p.notBox.wood = p.notBox:CreateTexture(nil, "BACKGROUND", nil, 0); p.notBox.wood:SetPoint("TOPLEFT", 1, -1); p.notBox.wood:SetPoint("BOTTOMRIGHT", -1, 1)
  UI.Material(p.notBox.wood, "planks", "board")
  UI.Round(p.notBox, 9, T.Current().panel, { 0.14, 0.09, 0.06 })
  p.notBox.planks = {}
  for i = 1, 6 do
    local pl = p.notBox:CreateTexture(nil, "BORDER"); pl:SetWidth(1); pl:SetColorTexture(0.18, 0.12, 0.08, 0.8)
    p.notBox.planks[i] = pl
  end
  for _, pl in ipairs(p.notBox.planks) do pl:Hide() end
  p.notBox.shade = p.notBox:CreateTexture(nil, "BACKGROUND", nil, 1); p.notBox.shade:SetPoint("TOPLEFT", 1, -1); p.notBox.shade:SetPoint("BOTTOMRIGHT", -1, 1)
  p.notBox.shade:SetColorTexture(1, 1, 1, 1); UI.Grad(p.notBox.shade, "VERTICAL", { 0, 0, 0, 0.3 }, { 0, 0, 0, 0 })
  local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
  p.notRows = W.Pool(p.notBox, function(parent)
    local r = CreateFrame("Button", nil, parent)
    r:SetHeight(44)
    r.paper = r:CreateTexture(nil, "BACKGROUND"); r.paper:SetAllPoints(); UI.SetPaper(r.paper)
    r.shadow = r:CreateTexture(nil, "BACKGROUND", nil, -1); r.shadow:SetPoint("TOPLEFT", 3, -3); r.shadow:SetPoint("BOTTOMRIGHT", 3, -3)
    r.shadow:SetColorTexture(0, 0, 0, 0.45)
    r.pin = r:CreateTexture(nil, "OVERLAY"); r.pin:SetTexture(CIRCLE); r.pin:SetSize(11, 11); r.pin:SetPoint("TOP", 0, 5)
    r.pin:SetVertexColor(0.72, 0.1, 0.08)
    r.group = W.Text(r, 10); r.group:SetPoint("TOPLEFT", 10, -8); UI.Ink(r.group, UI.INK_MUTED)
    r.text = W.Text(r, 13); r.text:SetPoint("TOPLEFT", r.group, "BOTTOMLEFT", 0, -3); r.text:SetPoint("RIGHT", -10, 0)
    r.text:SetWordWrap(false); UI.Ink(r.text, UI.INK_TEXT)
    r:SetScript("OnClick", function(self) if self.n then ns.Notices.Open(self.n) end end)
    return r
  end)
  p.notEmpty = W.Text(p.notBox, 11); p.notEmpty:SetPoint("TOPLEFT", 12, -12); p.notEmpty:SetText(L.NOTICES_NONE); p.notEmpty:SetTextColor(0.85, 0.76, 0.6)
  UI.EmptyNote(p.notEmpty, p.notBox, -30, 220)
end

local function refresh(p)
  local th = T.Current()
  local w = (p:GetWidth() > 0 and p:GetWidth() or 840)
  for _, c in ipairs(p.cards) do c:SetWidth((w - 20) / 3) end

  local b = Pts.Banner()
  local c1 = p.cards[1]
  c1.label:SetText(L.HOME_BANNER)
  -- "Stufe 1 · 50 GP" -> "Stufe 1 · 50 (coin) GP"
  c1.value:SetText((L.HOME_BANNER_VAL:format(b.level, b.value):gsub("(%d+) (%S+)$", "%1 " .. U.Coin(true) .. " %2")))
  c1.info:SetText(b.warn and U.Color(U.WARN, L.BANNER_WARN_SHORT:format(math.max(1, math.ceil(b.left / 86400)), math.ceil(b.warn), T.Tier(4)))
    or (b.nextAt and L.HOME_BANNER_NEXT:format(math.ceil(b.nextAt - b.value), b.level + 1) or L.HOME_BANNER_MAX))
  -- the banner's progress as a gold bar, the text below it
  c1.bar:Show(); c1.bar:SetValue(b.nextAt and math.min(1, (b.value - b.from) / math.max(1, b.nextAt - b.from)) or 1)
  c1.info:ClearAllPoints(); c1.info:SetPoint("TOPLEFT", c1.bar, "BOTTOMLEFT", 0, -4); c1.info:SetPoint("RIGHT", -14, 0)

  local e = nextEvent()
  local c2 = p.cards[2]
  c2.ev = e
  c2.label:SetText(L.HOME_NEXT)
  if e then
    c2.value:SetText(e.name)
    local st = E.Status(e)
    c2.info:SetText(U.FormatTime(e.start) .. " · " .. L.SIGNED_N:format(E.SignCount(e)) .. " · " .. (st and L["ST_" .. st] or L.HOME_NOT_SIGNED))
  else
    c2.value:SetText(L.HOME_NONE)
    c2.info:SetText("")
  end

  local open, signed, ask = 0, 0, 0
  for _, ev in ipairs(E.List(function(x) return E.IsOpen(x) and ns.Profile.IsTypeActive(x.type) end)) do
    open = open + 1
    local st = E.Status(ev)
    if st and st ~= "out" then signed = signed + 1 end
    if E.Unanswered(ev) then ask = ask + 1 end
  end
  local c3 = p.cards[3]
  c3.label:SetText(L.HOME_MINE)
  c3.value:SetText(L.HOME_MINE_VAL:format(signed, open))
  c3.info:SetText(ask > 0 and L.HOME_MINE_OPEN:format(ask) or "")

  -- 1.4.x: struck entries and the strikes themselves are no news
  local list = Pts.Entries(function(e) return not Pts.IsLaterDing(e) and e.why ~= "revert" and not e.reverted and not Pts.IsPurged(e) end)
  local n = 0
  for _, x in ipairs(list) do
    n = n + 1
    if n > 10 then break end
    local r = p.ledRows:Get(n)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 10, -8 - (n - 1) * 24); r:SetPoint("RIGHT", p.ledBox, "RIGHT", -10, 0)
    r.band:SetShown(n % 2 == 0)
    -- 1.4: like the honour book, the story without points (those are on the guild points page)
    local text, cls = UI.LedgerLine({ e = x, res = Pts.MarkerResult(x), ts = x.ts })
    r.text:SetText(text)
    r.icon:SetTexture(UI.DeedIcon(x)); UI.ClassIcon(r.cls, cls)
    r.text:ClearAllPoints(); r.text:SetPoint("LEFT", r.cls:IsShown() and 78 or 62, 0); r.text:SetPoint("RIGHT", -4, 0)
    r.when:SetText(date("%d.%m.", x.ts or 0))
  end
  p.ledRows:HideFrom(math.min(n, 10) + 1)
  p.ledEmpty:SetShown(n == 0)

  local notes = ns.Notices.List()
  for i, nn in ipairs(notes) do
    if i > 8 then break end
    local r = p.notRows:Get(i)
    r.n = nn
    -- notes a little apart and alternately offset, like pinned by hand
    local off = (i % 2 == 0) and 14 or 4
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 8 + off, -14 - (i - 1) * 54); r:SetPoint("RIGHT", p.notBox, "RIGHT", -22 + off, 0)
    r.group:SetText(ns.Notices.Group(nn) .. "  ·  " .. date("%d.%m. %H:%M", nn.at or U.Now()))
    r.text:SetText(ns.Notices.Text(nn))
  end
  p.notRows:HideFrom(math.min(#notes, 8) + 1)
  p.notEmpty:SetShown(#notes == 0)
end

UI.RegisterView("home", {
  label = function() return L.TAB_HOME end,
  build = build,
  refresh = refresh,
})
