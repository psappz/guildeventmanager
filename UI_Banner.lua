local ADDON, ns = ...
-- Banner tab: clan banner (Horde) / order banner (Alliance), guild totals and
-- the member ranking. Managers can award or correct points from here.
local U, G, T, W, UI = ns.U, ns.Guild, ns.Theme, ns.W, ns.UI
local Pts = ns.Points
local L = ns.L
local V = { period = "season" }

local ROW_H = 22

local function cols()
  local c = { { id = "#", w = 30 }, { id = "name", w = 0 } }
  for _, pot in ipairs(ns.Modules.pots) do c[#c + 1] = { id = pot.id, w = 70, pot = pot } end
  c[#c + 1] = { id = "total", w = 80 }
  return c
end

local function awardDialog(key)
  W.Dialog({ text = L.AWARD_TEXT:format(G.Display(key)), edit = true, editText = "10", onAccept = function(txt)
    local amt, note = (txt or ""):match("^%s*(%-?%d+)%s*(.-)%s*$")
    amt = tonumber(amt)
    if not amt or amt == 0 then U.Print(L.AWARD_BAD); return end
    if Pts.Add(key, "event", amt, "manual", nil, note ~= "" and note or nil) then
      U.Print(L.AWARD_DONE:format(amt, G.Display(key)))
    end
  end })
end

local function build(p)
  local th = T.Current()
  -- banner card
  local card = W.Box(p, 280, 10, "panel2")
  card:SetPoint("TOPLEFT", 0, 0); card:SetPoint("BOTTOMLEFT", 0, 0)
  p.card = card
  -- the banner itself grows with the level (UI_GuildBanner.lua)
  card.stone = card:CreateTexture(nil, "BACKGROUND", nil, 2); card.stone:SetPoint("TOPLEFT", 1, -1); card.stone:SetPoint("BOTTOMRIGHT", -1, 1)
  -- 1.4.x: a view of the capital (an in-game shot of Orgrimmar, players removed);
  -- a faction without a picture yet gets the stone wall of the guild hall
  local VIEW = { horde = "view_horde", alliance = "view_alliance" }   -- Orgrimmar, Stormwind gate
  local view = VIEW[T.Faction()]
  if view then
    card.stone:SetTexture("Interface\\AddOns\\GuildEventManager\\Media\\" .. view)
  else
    UI.Material(card.stone, "stone", "stone")
  end
  -- the card is dark behind the picture: texts keep their light colours (the light
  -- Alliance theme would darken them), and a dark band carries the texts below
  card:SetBackdropColor(0.06, 0.05, 0.05, 1)
  card.band = card:CreateTexture(nil, "BACKGROUND", nil, 4); card.band:SetPoint("BOTTOMLEFT", 1, 1); card.band:SetPoint("BOTTOMRIGHT", -1, 1)
  card.band:SetHeight(300); card.band:SetColorTexture(1, 1, 1, 1)
  UI.Grad(card.band, "VERTICAL", { 0.03, 0.02, 0.02, 0.86 }, { 0.03, 0.02, 0.02, 0 })
  card.band2 = card:CreateTexture(nil, "BACKGROUND", nil, 4); card.band2:SetPoint("BOTTOMLEFT", 1, 1); card.band2:SetPoint("BOTTOMRIGHT", -1, 1)
  card.band2:SetHeight(230); card.band2:SetColorTexture(0.03, 0.02, 0.02, 0.45)
  card.dark = card:CreateTexture(nil, "BACKGROUND", nil, 3); card.dark:SetPoint("TOPLEFT", 1, -1); card.dark:SetPoint("BOTTOMRIGHT", -1, 1)
  card.dark:SetColorTexture(1, 1, 1, 1)
  -- darker where the texts are (bottom), lighter behind the banner
  if view then UI.Grad(card.dark, "VERTICAL", { 0, 0, 0, 0.78 }, { 0, 0, 0, 0.22 })
  else UI.Grad(card.dark, "VERTICAL", { 0, 0, 0, 0.7 }, { 0, 0, 0, 0.15 }) end
  UI.Round(card, 10, th.panel)
  local scene = CreateFrame("Frame", nil, card)
  scene:SetSize(250, 232); scene:SetPoint("TOP", 0, -2)
  card.scene = scene
  -- the guild banner from the tabard (UI_GuildBanner.lua)
  scene.gb = UI.GuildBanner(card, 282, true)
  scene.gb:SetPoint("TOP", card, "TOP", 0, -4)
  scene.preview = W.Text(card, 9, "muted")
  scene.preview:SetPoint("TOPRIGHT", card, "TOPRIGHT", -8, -6)

  card.guild = W.Text(card, 16); W.SetFont(card.guild, "Fonts\\MORPHEUS.TTF", 20, ""); card.guild:SetTextColor(0.96, 0.86, 0.6)
  card.guild:SetShadowColor(0, 0, 0, 1); card.guild:SetShadowOffset(1, -1)
  card.guild:SetPoint("TOP", card, "TOP", 0, -292)   -- below the guild banner (282 px from -4)
  card.guild:SetJustifyH("CENTER")
  card.level = W.Text(card, 13); card.level:SetTextColor(0.86, 0.70, 0.34); card.level:SetShadowColor(0, 0, 0, 1); card.level:SetShadowOffset(1, -1)
  card.level:SetPoint("TOP", card.guild, "BOTTOM", 0, -8)
  card.level:SetJustifyH("CENTER")
  -- the four stages; a click shows that stage on the banner (preview), a second click ends it
  card.tiers = {}
  for i = 1, 4 do
    local t = CreateFrame("Button", nil, card)
    t:SetSize(56, 62)
    t:SetPoint("TOPLEFT", card, "TOPLEFT", 14 + (i - 1) * 64, -352)
    t.icon = t:CreateTexture(nil, "ARTWORK")
    t.icon:SetPoint("TOP"); t.icon:SetSize(44, 44)
    t.ring = t:CreateTexture(nil, "OVERLAY")
    t.ring:SetPoint("CENTER", t.icon, "CENTER"); t.ring:SetSize(52, 52)
    t.ring:SetTexture("Interface\\Buttons\\UI-ActionButton-Border"); t.ring:SetBlendMode("ADD")
    t.ring:Hide()
    t.name = W.Text(t, 10); t.name:SetShadowColor(0, 0, 0, 1); t.name:SetShadowOffset(1, -1)
    t.name:SetPoint("TOP", t.icon, "BOTTOM", 0, -4)
    t.name:SetJustifyH("CENTER")
    t.level = i
    t:SetScript("OnClick", function(self)
      V.preview = (V.preview ~= self.level) and self.level or nil
      UI.Refresh()
    end)
    t:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(T.Tier(self.level), 1, 0.82, 0)
      GameTooltip:AddLine(L["TIER_" .. self.level .. "_DESC"], 1, 1, 1, true)
      GameTooltip:AddLine(L.BANNER_PREVIEW_TIP, 0.7, 0.7, 0.7, true)
      GameTooltip:Show()
    end)
    t:SetScript("OnLeave", function() GameTooltip:Hide() end)
    card.tiers[i] = t
  end
  card.bar = W.Bar(card, 8)
  card.bar:SetPoint("TOPLEFT", 16, -424); card.bar:SetPoint("RIGHT", -16, 0)
  -- gold on a dark groove with a thin gold edge, the same for both factions
  card.bar:SetStatusBarColor(0.93, 0.75, 0.32)
  card.barBg = card:CreateTexture(nil, "ARTWORK", nil, -1); card.barBg:SetPoint("TOPLEFT", card.bar, "TOPLEFT", -2, 2)
  card.barBg:SetPoint("BOTTOMRIGHT", card.bar, "BOTTOMRIGHT", 2, -2); card.barBg:SetColorTexture(0.62, 0.48, 0.2, 1)
  card.barIn = card:CreateTexture(nil, "ARTWORK", nil, 0); card.barIn:SetPoint("TOPLEFT", card.bar, "TOPLEFT", -1, 1)
  card.barIn:SetPoint("BOTTOMRIGHT", card.bar, "BOTTOMRIGHT", 1, -1); card.barIn:SetColorTexture(0.04, 0.03, 0.02, 1)
  card.next = W.Text(card, 10); card.next:SetTextColor(0.88, 0.82, 0.70); card.next:SetShadowColor(0, 0, 0, 1); card.next:SetShadowOffset(1, -1)
  card.next:SetPoint("TOPLEFT", card.bar, "BOTTOMLEFT", 0, -6); card.next:SetPoint("RIGHT", card, "RIGHT", -16, 0)
  card.next:SetJustifyH("CENTER")
  card.next:SetSpacing(2)
  -- 1.4: leadership only: projection and the goal of the next season (change it here)
  -- leadership: projection and goals behind a small button at the top left of the
  -- card (1.4.x: as text below the bar it ran out of the card); a click offers the changes
  card.leadTip = CreateFrame("Button", nil, card)
  card.leadTip:SetSize(90, 18); card.leadTip:SetPoint("TOPLEFT", 8, -6); card.leadTip:SetFrameLevel(card:GetFrameLevel() + 30)
  card.lead = W.Text(card.leadTip, 10); card.lead:SetPoint("LEFT", 0, 0); card.lead:SetTextColor(0.96, 0.80, 0.40)
  card.lead:SetShadowColor(0, 0, 0, 1); card.lead:SetShadowOffset(1, -1)
  card.leadTip:SetScript("OnEnter", function(self)
    if not self.lines then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.BANNER_LEAD, 1, 0.82, 0)
    for _, l in ipairs(self.lines) do GameTooltip:AddLine(l, 1, 1, 1, true) end
    if G.IsManager() then GameTooltip:AddLine(L.BANNER_LEAD_CLICK, 0.6, 0.8, 1, true) end
    GameTooltip:Show()
  end)
  card.leadTip:SetScript("OnLeave", function() GameTooltip:Hide() end)
  -- change the goals of this or the next season ("3500" or "500 / 1700 / 3500")
  local function edit(st, cur)
    W.Dialog({ text = L.BANNER_GOAL_ASK:format(date("%d.%m.%Y", st)), edit = true,
      editText = table.concat(cur, " / "), alt = L.BANNER_NEXT_AUTO_BTN,
      onAlt = function() Pts.SetThresholds(st, nil) end,
      onAccept = function(text)
        local th = {}
        for v in tostring(text or ""):gmatch("%d+") do th[#th + 1] = tonumber(v) end
        if #th == 1 then th = Pts.FromTop(th[1]) end
        if #th == 3 and th[1] < th[2] and th[2] < th[3] then Pts.SetThresholds(st, th)
        else U.Print(L.SET_BANNER_BAD) end
      end })
  end
  card.leadTip:SetScript("OnClick", function(self)
    if not G.IsManager() then return end
    GameTooltip:Hide()
    W.OpenMenu(self, function(_, root)
      root:CreateButton(L.BANNER_NOW_EDIT, function() local b = Pts.Banner(); edit(b.st, b.th) end)
      root:CreateButton(L.BANNER_NEXT_EDIT, function() local b = Pts.Banner(); edit(b.nextSt, b.nextTh) end)
    end)
  end)

  -- stats
  local right = CreateFrame("Frame", nil, p)
  right:SetPoint("TOPLEFT", card, "TOPRIGHT", 14, 0); right:SetPoint("BOTTOMRIGHT", 0, 0)
  p.stats = {}
  for i = 1, 3 do
    local s = UI.Plaque(right); s:SetHeight(56); s:EnableMouse(false)
    s.info:Hide()
    p.stats[i] = s
  end
  p.stats[1]:SetPoint("TOPLEFT", 0, 0)
  p.stats[1]:SetPoint("RIGHT", right, "LEFT", 180, 0)
  p.stats[2]:SetPoint("TOPLEFT", p.stats[1], "TOPRIGHT", 8, 0); p.stats[2]:SetWidth(172)
  p.stats[3]:SetPoint("TOPLEFT", p.stats[2], "TOPRIGHT", 8, 0); p.stats[3]:SetPoint("RIGHT", right, "RIGHT", 0, 0)

  -- trophy wall of the guild achievements (0.9)
  p.wall = ns.UITrophies.Wall(right)
  p.wall:SetPoint("TOPLEFT", 0, -66); p.wall:SetPoint("RIGHT", right, "RIGHT", 0, 0)
  local Y = 120   -- the ranking below the wall

  local head = UI.Section(right, L.RANKING)
  head:SetPoint("TOPLEFT", 0, -66 - Y)
  p.periods = {}
  local prev
  for _, per in ipairs({ "all", "season", "week" }) do
    local b = W.Button(right, L["PERIOD_" .. per], false, 20)
    if prev then b:SetPoint("RIGHT", prev, "LEFT", -4, 0) else b:SetPoint("TOPRIGHT", right, "TOPRIGHT", 0, -62 - Y) end
    b:SetScript("OnClick", function() V.period = per; UI.Refresh() end)
    b.per = per
    p.periods[#p.periods + 1] = b
    prev = b
  end
  head.line:SetPoint("RIGHT", prev, "LEFT", -8, 0)

  p.rankPaper = CreateFrame("Frame", nil, right)
  p.rankPaper:SetPoint("TOPLEFT", 0, -86 - Y); p.rankPaper:SetPoint("BOTTOMRIGHT", 0, 0)
  p.rankPaper.t = p.rankPaper:CreateTexture(nil, "BACKGROUND"); p.rankPaper.t:SetAllPoints(); UI.SetPaper(p.rankPaper.t)
  UI.Round(p.rankPaper, 9, th.panel)
  p.colHead = CreateFrame("Frame", nil, right)
  p.colHead:SetPoint("TOPLEFT", 10, -92 - Y); p.colHead:SetPoint("RIGHT", right, "RIGHT", -10, 0); p.colHead:SetHeight(16)
  p.colHead.cells = {}

  p.scroll = W.Scroll(right)
  p.scroll:SetPoint("TOPLEFT", 10, -110 - Y); p.scroll:SetPoint("BOTTOMRIGHT", -10, 8)
  p.rows = W.Pool(p.scroll.content, function(parent)
    local r = CreateFrame("Button", nil, parent)
    r:SetHeight(ROW_H)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.hl = r:CreateTexture(nil, "BACKGROUND")
    r.hl:SetAllPoints()
    r.cells = {}
    r:SetScript("OnClick", function(self, button)
      if button == "RightButton" and G.IsManager() then
        W.OpenMenu(self, function(_, root)
          root:CreateTitle(G.Display(self.key))
          root:CreateButton(L.AWARD, function() awardDialog(self.key) end)
        end)
      end
    end)
    r:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(G.Display(self.key), 1, 0.82, 0)
      local h = ns.Achievements.HonorName(self.key)
      if h then GameTooltip:AddLine(L.HONOR_PREFIX:format(h), 1, 1, 1) end
      if G.IsManager() then GameTooltip:AddLine(L.RIGHTCLICK_AWARD, 0.7, 0.7, 0.7) end
      GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return r
  end)
  p.empty = W.Text(p.scroll.content, 11, "muted")
  p.empty:SetPoint("TOPLEFT", 4, -6); p.empty:SetPoint("RIGHT", p.scroll.content, "RIGHT", -4, 0)
  p.empty:SetText(L.NO_POINTS)
end

local function layoutCells(owner, list, cells, size, color)
  local x = 0
  local width = owner:GetWidth()
  local fixed = 0
  for _, c in ipairs(list) do fixed = fixed + c.w end
  for i, c in ipairs(list) do
    local fs = cells[i]
    if not fs then fs = W.Text(owner, size, color); cells[i] = fs end
    local w = (c.w > 0) and c.w or math.max(60, width - fixed - 8)
    fs:ClearAllPoints()
    fs:SetPoint("LEFT", x + 4, 0)
    fs:SetWidth(w - 6)
    fs:SetWordWrap(false)
    fs:SetJustifyH((c.id == "name") and "LEFT" or (c.id == "#" and "LEFT" or "RIGHT"))
    fs:Show()
    x = x + w
  end
  for i = #list + 1, #cells do cells[i]:Hide() end
end

local function refresh(p)
  local th = T.Current()
  local b = Pts.Banner()
  if p.wall then p.wall:Refresh() end
  p.card.guild:SetText(G.Name() or "")
  p.card.level:SetText(L.BANNER_LEVEL:format(T.Word("BANNER"), b.level, T.Tier(b.level)))
  -- banner picture: the reached level, or the stage the manager clicked (preview)
  local lvl = V.preview or b.level
  local sc = p.card.scene
  sc.gb:Set(lvl, T.Faction())
  sc.preview:SetText(V.preview and L.BANNER_PREVIEW:format(T.Tier(V.preview)) or "")
  for i, t in ipairs(p.card.tiers) do
    t.name:SetText(T.Tier(i))
    if not t.mini then
      t.mini = UI.GuildBanner(t, 54)
      t.mini:SetPoint("CENTER", t.icon, "CENTER", 0, 0)
    end
    t.mini:Set(i, T.Faction())
    t.icon:SetTexture(nil)
    local reached = i <= b.level
    t.mini:SetAlpha(reached and 1 or 0.6)
    if reached then t.name:SetTextColor(0.96, 0.80, 0.40) else t.name:SetTextColor(0.66, 0.62, 0.56) end
    t.ring:SetShown(V.preview == i)
  end
  local how = L.BANNER_HOW_SEASON:format(math.floor(b.value), date("%d.%m.", b.en - 1))
  local warn = b.warn and ("\n" .. U.Color(U.WARN, L.BANNER_WARN_SHORT:format(math.max(1, math.ceil(b.left / 86400)), math.ceil(b.warn), T.Tier(4)))) or ""
  if b.nextAt then
    p.card.bar:SetValue(math.min(1, (b.value - b.from) / math.max(1, b.nextAt - b.from)))
    p.card.next:SetText(L.BANNER_NEXT:format(math.ceil(b.nextAt - b.value), T.Tier((b.level + 1))) .. "\n" .. how .. warn)
  else
    p.card.bar:SetValue(1)
    p.card.next:SetText(L.BANNER_MAX .. "\n" .. how)
  end
  -- leadership: projection and next season
  local lead = G.IsLead() or G.IsManager()
  p.card.leadTip:SetShown(lead)
  if lead then
    local nxt = L["BANNER_NEXT_" .. b.nextHow:upper()]:format(date("%d.%m.", b.nextSt), T.Tier(4), b.nextTh[3])
    p.card.lead:SetText(L.BANNER_LEAD_SHORT .. " (?)")
    p.card.leadTip:SetWidth(math.max(60, (p.card.lead:GetStringWidth() or 60) + 4))
    p.card.leadTip.lines = { L.BANNER_PROJ:format(math.floor(b.proj), b.th[3]), nxt }
  end

  local coin = " " .. U.Coin(true)
  p.stats[1].label:SetText(L.STAT_SEASON); p.stats[1].value:SetText((BreakUpLargeNumbers and BreakUpLargeNumbers(math.floor(Pts.GuildTotal("season"))) or math.floor(Pts.GuildTotal("season"))) .. coin)
  p.stats[2].label:SetText(L.STAT_WEEK); p.stats[2].value:SetText("+" .. math.floor(Pts.GuildTotal("week")) .. coin)
  local me = Pts.Totals("season")[G.MyKey()]
  p.stats[3].label:SetText(L.STAT_ME); p.stats[3].value:SetText((me and math.floor(me.total) or 0) .. coin)

  for _, btn in ipairs(p.periods) do
    local active = btn.per == V.period
    btn:SetBackdropColor(unpack(active and th.accent or th.panel2))
    btn.label:SetTextColor(unpack(active and { 1, 0.95, 0.85 } or th.text))
  end

  local c = cols()
  layoutCells(p.colHead, c, p.colHead.cells, 10, "muted")
  for i, col in ipairs(c) do
    local t = col.id == "#" and "#" or col.id == "name" and L.COL_MEMBER or col.id == "total" and L.COL_TOTAL
      or (col.pot.name or L[col.pot.nameKey])
    p.colHead.cells[i]:SetText(t); UI.Ink(p.colHead.cells[i], { 0.32, 0.10, 0.04 })
  end

  local list = Pts.Ranking(V.period)
  local my = G.MyKey()
  local n = 0
  for i, r in ipairs(list) do
    if math.abs(r.total) > 0 or next(r.pots) then
      n = n + 1
      local row = p.rows:Get(n)
      row.key = r.key
      row:ClearAllPoints()
      row:SetPoint("TOPLEFT", 0, -(n - 1) * ROW_H); row:SetPoint("RIGHT", p.scroll.content, "RIGHT", 0, 0)
      row:SetWidth(p.scroll.content:GetWidth())
      if r.key == my then row.hl:SetColorTexture(0.70, 0.45, 0.10, 0.22)
      elseif n % 2 == 0 then row.hl:SetColorTexture(0.45, 0.28, 0.08, 0.08)
      else row.hl:SetColorTexture(0, 0, 0, 0) end
      layoutCells(row, c, row.cells, 11, "text")
      for j, col in ipairs(c) do
        local fs = row.cells[j]
        if col.id == "#" then fs:SetText(n .. "."); UI.Ink(fs, { 0.52, 0.08, 0.04 })
        elseif col.id == "name" then
          local h = ns.Achievements.HonorName(r.key)
          local tw = (r.alts and #r.alts > 0) and U.Color("ff6a5030", "  " .. L.PS_ALTS:format(#r.alts)) or ""
          fs:SetText(G.Display(r.key) .. (h and U.Color("ff6a5030", " · " .. h) or "") .. tw)
          UI.Ink(fs, UI.INK[(G.roster[r.key] and G.roster[r.key].class) or ""] or UI.INK_TEXT)
        elseif col.id == "total" then fs:SetText(math.floor(r.total) .. " " .. U.Dot()); UI.Ink(fs, { 0.52, 0.08, 0.04 })
        else fs:SetText(r.pots[col.id] and math.floor(r.pots[col.id]) or "–"); UI.Ink(fs, UI.INK_TEXT) end
      end
    end
  end
  p.rows:HideFrom(n + 1)
  p.empty:SetShown(n == 0)
  p.scroll:SetContentHeight(n * ROW_H)
end

UI.RegisterView("banner", {
  label = function() return T.Word("BANNER") end,
  build = build,
  refresh = refresh,
})
