local ADDON, ns = ...
-- Honor book (1.4): the story of the guild – deeds, kills, bounties, events and
-- achievements, grouped by day. No points here: they are on the guild points
-- page. A marker says what came of it ("level 60 (Rogue) – First rogue at 60").
-- Managers strike entries with a right-click.
-- 1.4.x look: an open book. Two pages of the game's parchment (chosen with
-- /gem debug tex), bookmarks hanging over the top edge as filters, a heading per
-- day in Morpheus, every entry a row of its own (time in the margin, an icon for
-- the kind of deed, the class icon, the name in the class's ink). Turn the pages
-- with the mouse wheel or the arrows at the bottom.
local U, G, T, W, UI, Pts, Lg, A = ns.U, ns.Guild, ns.Theme, ns.W, ns.UI, ns.Points, ns.Ledger, ns.Achievements
local L = ns.L
local V = { filter = "all", spread = 1 }
local MAX = 300
local HEAD, ROWMIN, GAP = 34, 24, 10

-- parchment: atlas of the game, else the guild achievement parchment
local PAPER = { "parchmentpopup-background", "QuestBG-Parchment" }
local function setPaper(tex)
  for _, a in ipairs(PAPER) do
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(a) then tex:SetAtlas(a); return end
  end
  tex:SetTexture("Interface\\ACHIEVEMENTFRAME\\UI-GuildAchievement-Parchment-Horizontal")
end
UI.SetPaper = setPaper

-- ink on parchment: dark colours (the game's class colours are made for dark backgrounds)
local INK = {
  WARRIOR = { 0.40, 0.22, 0.06 }, PALADIN = { 0.48, 0.05, 0.28 }, HUNTER = { 0.18, 0.34, 0.06 }, ROGUE = { 0.40, 0.30, 0.00 },
  PRIEST = { 0.25, 0.25, 0.25 }, SHAMAN = { 0.00, 0.22, 0.48 }, MAGE = { 0.02, 0.26, 0.48 }, WARLOCK = { 0.28, 0.10, 0.48 },
  DRUID = { 0.50, 0.22, 0.00 }, DEATHKNIGHT = { 0.45, 0.04, 0.10 },
}
local TEXT, MUTED, HEADC = { 0.10, 0.06, 0.02 }, { 0.36, 0.24, 0.12 }, { 0.32, 0.10, 0.04 }
local RED = "ff801410"
UI.INK, UI.INK_TEXT, UI.INK_MUTED = INK, TEXT, MUTED
local function ink(fs, c) fs:SetTextColor(c[1], c[2], c[3]); fs:SetShadowColor(1, 0.95, 0.8, 0.35); fs:SetShadowOffset(1, -1) end
UI.Ink = ink

local I = "Interface\\Icons\\"
local function deedIcon(e)
  if not e then return I .. "INV_Misc_Ribbon_01" end
  if e.why == "bounty" then return I .. "INV_Misc_Coin_02" end
  local id = Lg.FormatOf(e)
  if id == "pvp" then return I .. "INV_Sword_04" end
  if id == "deeds" then return I .. "INV_Misc_Book_09" end
  if id == "core" then return I .. "INV_Scroll_03" end
  return I .. "INV_Feather_05"
end

local function classOf(key) local r = key and G.roster[key]; return r and r.class end
local function classIcon(tex, cls)
  if cls and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("classicon-" .. cls:lower()) then
    tex:SetAtlas("classicon-" .. cls:lower()); tex:Show()
  else tex:Hide() end
end

-- bookmark colours: all, then one per format, achievements last
local RIBBON = { { 0.50, 0.10, 0.07 }, { 0.42, 0.17, 0.10 }, { 0.22, 0.30, 0.14 }, { 0.16, 0.24, 0.40 }, { 0.36, 0.20, 0.38 }, { 0.20, 0.34, 0.34 }, { 0.44, 0.34, 0.08 } }

-- bookmarks hanging over the top edge of a parchment (shared: honour book, achievements)
-- opts() = { { value, label } }; returns an object with :Refresh()
-- 1.4.x: right-click on an entry (managers): strike it (points taken back, the
-- line stays visible – e.g. somebody cheated) or delete it completely (booked
-- by mistake – gone from book, overview, honour roll and account)
function UI.StrikeMenu(owner, e)
  if not e or e.why == "revert" or e.why == "purge" or Pts.IsPurged(e) then return end
  W.OpenMenu(owner, function(_, root)
    root:CreateTitle(G.Display(e.who))
    if not e.reverted then root:CreateButton(L.LEDGER_STRIKE_KEEP, function() Pts.Revert(e.id) end) end
    root:CreateButton(L.LEDGER_PURGE, function()
      W.Dialog({ text = L.LEDGER_PURGE_ASK, accept = L.LEDGER_PURGE, onAccept = function() Pts.Purge(e.id) end })
    end)
  end)
end

function UI.RibbonRow(holder, getOpts, getValue, onPick)
  local o = { holder = holder }
  o.pool = W.Pool(holder, function(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(66, 40); b:SetFrameLevel(parent:GetFrameLevel() + 10)
    b.bg = b:CreateTexture(nil, "BACKGROUND"); b.bg:SetAllPoints(); b.bg:SetTexture("Interface\\AddOns\\GuildEventManager\\Media\\ribbon")
    -- 1.4.x: a plain font string – the ribbon is dark, the light text must not be inked
    -- like the parchment behind it (that made the Alliance tabs dark on dark)
    b.t = b:CreateFontString(nil, "OVERLAY"); W.SetFont(b.t, "Fonts\\FRIZQT__.TTF", 11, ""); b.t:SetPoint("TOP", 0, -11); b.t:SetTextColor(0.98, 0.94, 0.86)
    b.t:SetShadowColor(0, 0, 0, 0.6); b.t:SetShadowOffset(1, -1)
    b:SetScript("OnClick", function(self) onPick(self.id) end)
    return b
  end)
  function o:Refresh()
    local opts, x0 = getOpts(), 24
    for i, op in ipairs(opts) do
      local b = self.pool:Get(i)
      b.id = op[1]; b.t:SetText(op[2])
      local w = math.max(56, (b.t:GetStringWidth() or 40) + 16)
      b:SetWidth(w)
      local on = getValue() == op[1]
      local c = op[3] or { 0.50, 0.10, 0.07 }
      local k = on and 1.25 or 0.75
      b.bg:SetVertexColor(math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k), 1)
      b:SetHeight(on and 46 or 38)
      b:ClearAllPoints(); b:SetPoint("TOPLEFT", self.holder, "TOPLEFT", x0, 10)
      x0 = x0 + w + 4
    end
    self.pool:HideFrom(#opts + 1)
  end
  return o
end

local function newPage(p, side)
  local pg = CreateFrame("Frame", nil, p.box)
  pg.paper = pg:CreateTexture(nil, "BACKGROUND"); pg.paper:SetAllPoints(); setPaper(pg.paper)
  -- shadow towards the spine
  pg.shade = pg:CreateTexture(nil, "BORDER"); pg.shade:SetWidth(36); pg.shade:SetColorTexture(1, 1, 1, 1)
  pg.shade:SetPoint(side == 1 and "TOPRIGHT" or "TOPLEFT"); pg.shade:SetPoint(side == 1 and "BOTTOMRIGHT" or "BOTTOMLEFT")
  if CreateColor and pg.shade.SetGradient then
    local a, b = CreateColor(0.3, 0.18, 0.05, 0), CreateColor(0.3, 0.18, 0.05, 0.45)
    if side == 1 then pg.shade:SetGradient("HORIZONTAL", a, b) else pg.shade:SetGradient("HORIZONTAL", b, a) end
  else
    pg.shade:SetColorTexture(0.3, 0.18, 0.05, 0.15)
  end
  pg.body = CreateFrame("Frame", nil, pg)
  pg.body:SetPoint("TOPLEFT", side == 1 and 24 or 30, -34); pg.body:SetPoint("BOTTOMRIGHT", side == 1 and -30 or -24, 30)
  pg.num = W.Text(pg, 11); pg.num:SetPoint("BOTTOM", 0, 10); ink(pg.num, MUTED)
  pg.days = W.Pool(pg.body, function(parent)
    local d = CreateFrame("Frame", nil, parent); d:SetHeight(HEAD)
    d.t = W.Text(d, 18); W.SetFont(d.t, "Fonts\\MORPHEUS.TTF", 18, ""); d.t:SetPoint("BOTTOMLEFT", 0, 9); ink(d.t, HEADC)
    d.line = d:CreateTexture(nil, "ARTWORK"); d.line:SetColorTexture(0.42, 0.27, 0.12, 0.7); d.line:SetHeight(1)
    d.line:SetPoint("BOTTOMLEFT", 0, 4); d.line:SetPoint("BOTTOMRIGHT", 0, 4)
    return d
  end)
  -- the day's summary with a red initial (today only)
  pg.sums = W.Pool(pg.body, function(parent)
    local s = CreateFrame("Frame", nil, parent)
    s.cap = W.Text(s, 34); W.SetFont(s.cap, "Fonts\\MORPHEUS.TTF", 36, ""); s.cap:SetPoint("TOPLEFT", 0, -2); ink(s.cap, { 0.55, 0.08, 0.04 })
    s.t = W.Text(s, 14); s.t:SetPoint("TOPLEFT", 30, -4); s.t:SetPoint("RIGHT", 0, 0); s.t:SetWordWrap(true); s.t:SetSpacing(3); ink(s.t, TEXT)
    return s
  end)
  pg.rows = W.Pool(pg.body, function(parent)
    local r = CreateFrame("Button", nil, parent)
    r:RegisterForClicks("RightButtonUp")
    r.band = r:CreateTexture(nil, "BACKGROUND", nil, 1); r.band:SetAllPoints(); r.band:SetColorTexture(0.45, 0.28, 0.08, 0.08)
    r.sep = r:CreateTexture(nil, "ARTWORK"); r.sep:SetColorTexture(0.42, 0.27, 0.12, 0.4); r.sep:SetHeight(1)
    r.sep:SetPoint("BOTTOMLEFT"); r.sep:SetPoint("BOTTOMRIGHT")
    r.when = W.Text(r, 10); r.when:SetPoint("TOPLEFT", 0, -7); r.when:SetWidth(36); ink(r.when, MUTED)
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(18, 18); r.icon:SetPoint("TOPLEFT", 36, -4); r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.cls = r:CreateTexture(nil, "ARTWORK"); r.cls:SetSize(15, 15); r.cls:SetPoint("LEFT", r.icon, "RIGHT", 4, 0)
    r.text = W.Text(r, 13); r.text:SetPoint("TOPLEFT", 78, -6); r.text:SetPoint("RIGHT", -2, 0); r.text:SetWordWrap(true); r.text:SetSpacing(2); ink(r.text, TEXT)
    r:SetScript("OnClick", function(self)
      if not G.IsManager() or not self.entry then return end
      UI.StrikeMenu(self, self.entry)
    end)
    r:SetScript("OnEnter", function(self)
      if not self.tag then return end
      GameTooltip:SetOwner(self, "ANCHOR_CURSOR"); GameTooltip:SetText(self.tag, 1, 0.82, 0); GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return r
  end)
  return pg
end

local function build(p)
  local th = T.Current()
  p.head = UI.Section(p, L.TAB_LEDGER)
  p.head:SetPoint("TOPLEFT", 0, 0)
  p.box = CreateFrame("Frame", nil, p)
  p.box:SetPoint("TOPLEFT", 0, -34); p.box:SetPoint("BOTTOMRIGHT", 0, 18)
  p.pages = { newPage(p, 1), newPage(p, 2) }
  UI.Round(p.box, 10, T.Current().panel)
  p.spine = p.box:CreateTexture(nil, "ARTWORK"); p.spine:SetWidth(6); p.spine:SetColorTexture(0.29, 0.18, 0.08, 1)
  p.spine:SetPoint("TOP"); p.spine:SetPoint("BOTTOM")
  p.pages[1]:SetPoint("TOPLEFT"); p.pages[1]:SetPoint("BOTTOMRIGHT", p.spine, "BOTTOMLEFT")
  p.pages[2]:SetPoint("TOPLEFT", p.spine, "TOPRIGHT"); p.pages[2]:SetPoint("BOTTOMRIGHT")
  -- bookmarks over the top edge of the left page
  p.ribbons = W.Pool(p.box, function(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(66, 40); b:SetFrameLevel(parent:GetFrameLevel() + 10)
    -- a silk bookmark with a swallowtail (Media\\ribbon: white, tinted per filter)
    b.bg = b:CreateTexture(nil, "BACKGROUND"); b.bg:SetAllPoints(); b.bg:SetTexture("Interface\\AddOns\\GuildEventManager\\Media\\ribbon")
    -- 1.4.x: a plain font string – the ribbon is dark, the light text must not be inked
    -- like the parchment behind it (that made the Alliance tabs dark on dark)
    b.t = b:CreateFontString(nil, "OVERLAY"); W.SetFont(b.t, "Fonts\\FRIZQT__.TTF", 11, ""); b.t:SetPoint("TOP", 0, -11); b.t:SetTextColor(0.98, 0.94, 0.86)
    b.t:SetShadowColor(0, 0, 0, 0.6); b.t:SetShadowOffset(1, -1)
    b:SetScript("OnClick", function(self) V.filter = self.id; V.spread = 1; UI.Refresh() end)
    return b
  end)
  -- turning the pages
  p.prev = W.Button(p.box, "<", false, 20); p.prev:SetWidth(26); p.prev:SetPoint("BOTTOMLEFT", 6, 6)
  p.next = W.Button(p.box, ">", false, 20); p.next:SetWidth(26); p.next:SetPoint("BOTTOMRIGHT", -6, 6)
  for _, b in ipairs({ p.prev, p.next }) do b:SetFrameLevel(p.box:GetFrameLevel() + 10) end
  -- the turning leaf: a page of parchment that folds to the spine and opens on the other side
  p.flip = CreateFrame("Frame", nil, p.box)
  p.flip:SetFrameLevel(p.box:GetFrameLevel() + 8); p.flip:Hide()
  p.flip.paper = p.flip:CreateTexture(nil, "ARTWORK"); p.flip.paper:SetAllPoints(); setPaper(p.flip.paper)
  p.flip.shade = p.flip:CreateTexture(nil, "OVERLAY"); p.flip.shade:SetAllPoints(); p.flip.shade:SetColorTexture(0.25, 0.14, 0.04, 0)
  p.flip.edge = p.flip:CreateTexture(nil, "OVERLAY", nil, 1); p.flip.edge:SetWidth(2); p.flip.edge:SetColorTexture(0.35, 0.22, 0.1, 0.8)
  local function turn(to)
    local spreads = p.spreads or 1
    to = math.max(1, math.min(spreads, to))
    if to == V.spread then return end
    local dir = (to > V.spread) and 1 or -1
    V.spread = to
    UI.Refresh()
    p.Flip(dir)
  end
  p.prev:SetScript("OnClick", function() turn(V.spread - 1) end)
  p.next:SetScript("OnClick", function() turn(V.spread + 1) end)
  p.box:EnableMouseWheel(true)
  p.box:SetScript("OnMouseWheel", function(_, d) turn(V.spread - d) end)
  function p.Flip(dir)
    local f = p.flip
    local W0 = p.pages[1]:GetWidth() or 0
    if W0 < 50 then return end
    local from = (dir > 0) and 2 or 1          -- forward: the right page turns over to the left
    local land = (dir > 0) and 1 or 2
    local lp = p.pages[land]
    lp.body:SetAlpha(0); lp.num:SetAlpha(0)
    if PlaySound and SOUNDKIT and SOUNDKIT.IG_ABILITY_PAGE_TURN then pcall(PlaySound, SOUNDKIT.IG_ABILITY_PAGE_TURN) end
    local D = 0.17
    local function place(side, w, shade)
      f:ClearAllPoints()
      if side == 2 then f:SetPoint("TOPLEFT", p.spine, "TOPRIGHT"); f:SetPoint("BOTTOMLEFT", p.spine, "BOTTOMRIGHT")
      else f:SetPoint("TOPRIGHT", p.spine, "TOPLEFT"); f:SetPoint("BOTTOMRIGHT", p.spine, "BOTTOMLEFT") end
      f:SetWidth(math.max(1, w))
      f.shade:SetColorTexture(0.25, 0.14, 0.04, shade)
      f.edge:ClearAllPoints()
      f.edge:SetPoint(side == 2 and "TOPRIGHT" or "TOPLEFT"); f.edge:SetPoint(side == 2 and "BOTTOMRIGHT" or "BOTTOMLEFT")
    end
    f.t = 0
    place(from, W0, 0)
    f:Show()
    f:SetScript("OnUpdate", function(self, el)
      self.t = self.t + el
      if self.t < D then
        local k = self.t / D; k = k * k                       -- folds faster towards the spine
        place(from, W0 * (1 - k), 0.45 * k)
      elseif self.t < 2 * D then
        local k = (self.t - D) / D; k = 1 - (1 - k) * (1 - k) -- opens fast, settles slowly
        place(land, W0 * k, 0.45 * (1 - k))
      else
        self:Hide(); self:SetScript("OnUpdate", nil)
        lp.body:SetAlpha(1); lp.num:SetAlpha(1)
      end
    end)
  end
  -- "Today" at the top right of the book
  p.today = W.Button(p, L.LEDGER_TODAY_BTN, false, 20)
  p.today:SetPoint("TOPRIGHT", 0, 2)
  p.head.line:SetPoint("RIGHT", p.today, "LEFT", -8, 0)
  p.today:SetScript("OnClick", function() p.GoTo(U.Now()) end)
  -- a day (from the calendar): the spread with that day, or the nearest older one
  function p.GoTo(ts)
    local key = date("%Y%m%d", ts)
    local best
    for _, d in ipairs(p.dayList or {}) do
      if d.key <= key then best = d; break end
    end
    best = best or (p.dayList and p.dayList[#p.dayList])
    if not best then return end
    turn(math.ceil(best.page / 2))
  end
  UI.LedgerGoTo = function(ts) p.GoTo(ts) end
  p.meas = W.Text(p.pages[1].body, 13); p.meas:SetWordWrap(true); p.meas:SetSpacing(2); p.meas:Hide()
  p.measSum = W.Text(p.pages[1].body, 14); p.measSum:SetWordWrap(true); p.measSum:SetSpacing(3); p.measSum:Hide()
  p.empty = W.Text(p.pages[1].body, 13); p.empty:SetPoint("TOPLEFT", 2, -8); p.empty:SetText(L.LEDGER_EMPTY); ink(p.empty, MUTED)
  p.hint = W.Text(p, 10, "muted")
  p.hint:SetPoint("BOTTOMLEFT", 0, 0)
end

-- "Tuesday, 8 December · today"
local function dayLabel(ts, cont)
  local d = date("*t", ts)
  local now = date("*t", U.Now())
  local today = (d.year == now.year and d.yday == now.yday)
  local yday = (d.year == now.year and d.yday == now.yday - 1)
  local wd = CALENDAR_WEEKDAY_NAMES and CALENDAR_WEEKDAY_NAMES[d.wday] or ""
  local mn = CALENDAR_FULLDATE_MONTH_NAMES and CALENDAR_FULLDATE_MONTH_NAMES[d.month] or date("%B", ts)
  local s = L.LEDGER_DAY:format(wd, d.day, mn)
  if cont then return s .. "  (" .. L.LEDGER_CONT .. ")" end
  if today then s = s .. "  ·  " .. L.LEDGER_TODAY elseif yday then s = s .. "  ·  " .. L.LEDGER_YESTERDAY end
  return s
end

local function hexOf(c) return T.Hex(c) end

-- one entry as a line of text: name in its class's ink, the deed, what came of it
local function lineOf(x)
  local who = x.e and x.e.who or x.who
  local cls = classOf(who)
  local name = U.Color(hexOf(INK[cls or ""] or TEXT), G.Display(who))
  if x.e then
    local e = x.e
    local deed = Lg.Text(e) .. ((e.zone and e.zone ~= "") and (" · " .. e.zone) or "")
    -- 1.4.x: a struck line stays readable (darker grey-brown ink, "struck" in red) instead of fading out
    -- 1.4.x: a struck line is written like any other, with "struck" in red behind it
    if e.reverted then return name .. " " .. deed .. " · " .. U.Color(RED, L.LEDGER_REVERTED), cls end
    return name .. " " .. deed .. (x.res and (" – " .. U.Color(RED, x.res)) or ""), cls
  end
  return name .. " " .. U.Color(RED, L.LEDGER_EARNED:format(A.Name(x.ach.def))), cls
end

-- today's summary: "Today the guild defeated four enemies, set two bounties and earned three achievements."
local function summary(list)
  local n = { kill = 0, bounty = 0, ach = 0, deed = 0, ev = 0 }
  local evs = {}
  for _, x in ipairs(list) do
    local e = x.e
    if not e then n.ach = n.ach + 1
    elseif not e.reverted then
      local id = Lg.FormatOf(e)
      if e.why == "kill" then n.kill = n.kill + 1
      elseif e.why == "bounty" and tostring(e.flag or ""):find("^set") then n.bounty = n.bounty + 1
      elseif id == "deeds" then n.deed = n.deed + 1
      elseif id == "core" and e.ev and not evs[e.ev] then evs[e.ev] = true; n.ev = n.ev + 1 end
    end
  end
  local parts = {}
  local function add(k, key)
    local c = n[k]
    if c <= 0 then return end
    local word = (L.LEDGER_NUM and L.LEDGER_NUM[c]) or tostring(c)
    parts[#parts + 1] = (c == 1) and L[key .. "1"] or L[key]:format(word)
  end
  add("kill", "LEDGER_S_KILL"); add("bounty", "LEDGER_S_BOUNTY"); add("deed", "LEDGER_S_DEED"); add("ev", "LEDGER_S_EV"); add("ach", "LEDGER_S_ACH")
  if #parts == 0 then return nil end
  local s = parts[1]
  if #parts > 1 then s = table.concat(parts, ", ", 1, #parts - 1) .. " " .. L.LEDGER_S_AND .. " " .. parts[#parts] end
  return L.LEDGER_S:format(s)
end

UI.DeedIcon, UI.ClassIcon, UI.ClassOf, UI.LedgerLine = deedIcon, classIcon, classOf, lineOf

local function collect()
  local items, markerAt = {}, {}
  if V.filter ~= "ach" then
    for _, e in ipairs(Pts.Entries(function(e)
      if Pts.IsLaterDing(e) then return false end
      if e.why == "revert" or Pts.IsPurged(e) then return false end   -- 1.4.x: deleted entries are gone   -- 1.4.x: the strike itself is no story (it's in the audit); the struck line shows it
      if V.filter == "all" then return true end
      return (Lg.FormatOf(e)) == V.filter
    end)) do
      local res = Pts.MarkerResult(e)
      if res then markerAt[(ns.Persons.MainOf(e.who) or e.who) .. "|" .. (e.ts or 0)] = true end
      items[#items + 1] = { ts = e.ts or 0, e = e, res = res }
    end
  end
  if V.filter == "all" or V.filter == "ach" then
    if V.filter == "ach" then markerAt = {} end
    for who, list in pairs(A.Earned() or {}) do
      for _, a in ipairs(list) do
        if not markerAt[who .. "|" .. (a.ts or 0)] then items[#items + 1] = { ts = a.ts or 0, ach = a, who = who } end
      end
    end
  end
  table.sort(items, function(a, b) return a.ts > b.ts end)
  while #items > MAX do table.remove(items) end
  return items
end

local function refresh(p)
  -- bookmarks
  local opts = { { "all", L.LEDGER_ALL } }
  for _, id in ipairs(Lg.order) do local f = Lg.formats[id]; opts[#opts + 1] = { id, f.label and f.label() or id } end
  opts[#opts + 1] = { "ach", L.LEDGER_F_ACH }
  local x0 = 24
  for i, o in ipairs(opts) do
    local b = p.ribbons:Get(i)
    b.id = o[1]; b.t:SetText(o[2])
    local w = math.max(56, (b.t:GetStringWidth() or 40) + 16)
    b:SetWidth(w)
    local on = V.filter == o[1]
    local c = RIBBON[((i - 1) % #RIBBON) + 1]
    local k = on and 1.25 or 0.75
    b.bg:SetVertexColor(math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k), 1)
    b:SetHeight(on and 46 or 38)
    b:ClearAllPoints(); b:SetPoint("TOPLEFT", p.box, "TOPLEFT", x0, 10)
    x0 = x0 + w + 4
  end
  p.ribbons:HideFrom(#opts + 1)

  -- lay the entries out on pages
  local bodyH = (p.pages[1].body:GetHeight() or 0)
  if bodyH < 100 then bodyH = 380 end
  local bodyW = (p.pages[1].body:GetWidth() or 0)
  if bodyW < 100 then bodyW = 330 end
  local todayKey = date("%Y%m%d", U.Now())
  -- 1.4.1: the layout (texts, heights, pages) is kept until the book's data, the
  -- filter, the size, the day or the language change – turning a page reuses it
  local lkey = table.concat({ Pts.ver or 0, tostring(Pts.LedgerRef and Pts.LedgerRef()), tostring(A.Earned()), V.filter,
    ns.Persons.ver or 0, bodyW, bodyH, todayKey, tostring(ns.db and ns.db.language) }, "|")
  local pages
  if p.layoutKey == lkey and p.layoutPages then
    pages = p.layoutPages
  else
    local items = collect()
    p.meas:SetWidth(bodyW - 80)
    local cur, used, lastDay = nil, 0, nil
    pages = {}
    local function newP() cur = {}; pages[#pages + 1] = cur; used = 0 end
    newP()
    local todayList = {}
    for _, x in ipairs(items) do if date("%Y%m%d", x.ts) == todayKey then todayList[#todayList + 1] = x end end
    local sumText = summary(todayList)
    p.measSum:SetWidth(bodyW - 30)
    p.dayList = {}
    for _, x in ipairs(items) do
      local text, cls = lineOf(x)
      p.meas:SetText(text)
      local h = math.max(ROWMIN, math.ceil((p.meas:GetStringHeight() or 13) + GAP))
      local day = date("%Y%m%d", x.ts)
      if day ~= lastDay then
        if used > 0 and used + HEAD + h > bodyH then newP() end
        cur[#cur + 1] = { day = x.ts }; used = used + HEAD
        lastDay = day
        p.dayList[#p.dayList + 1] = { key = day, page = #pages }
        if day == todayKey and sumText then
          p.measSum:SetText(sumText)
          local sh = math.max(40, math.ceil((p.measSum:GetStringHeight() or 16) + 12))
          cur[#cur + 1] = { sum = sumText, h = sh }; used = used + sh
        end
      elseif used + h > bodyH then
        newP(); cur[#cur + 1] = { day = x.ts, cont = true }; used = used + HEAD
      end
      cur[#cur + 1] = { x = x, text = text, cls = cls, h = h }; used = used + h
    end
    p.layoutKey, p.layoutPages, p.layoutCount = lkey, pages, #items
  end
  local spreads = math.max(1, math.ceil(#pages / 2))
  p.spreads = spreads
  V.spread = math.min(V.spread, spreads)
  for side = 1, 2 do
    local pg = p.pages[side]
    local idx = (V.spread - 1) * 2 + side
    local list = pages[idx] or {}
    local y, nr, nd, inDay, ns_ = 0, 0, 0, 0, 0
    for _, it in ipairs(list) do
      if it.sum then
        ns_ = ns_ + 1
        local s = pg.sums:Get(ns_)
        s:ClearAllPoints(); s:SetPoint("TOPLEFT", 0, -y); s:SetPoint("RIGHT", pg.body, "RIGHT", 0, 0); s:SetHeight(it.h)
        -- the first letter as a red initial, the rest beside it
        local first, rest = it.sum:match("^([%z\1-\127\194-\244][\128-\191]*)(.*)$")
        s.cap:SetText(first or ""); s.t:SetText(rest or it.sum)
        s.t:ClearAllPoints(); s.t:SetPoint("TOPLEFT", math.ceil((s.cap:GetStringWidth() or 24) + 3), -6); s.t:SetPoint("RIGHT", 0, 0)
        y = y + it.h
      elseif it.day then
        nd = nd + 1; inDay = 0
        local d = pg.days:Get(nd)
        d:ClearAllPoints(); d:SetPoint("TOPLEFT", 0, -y); d:SetPoint("RIGHT", pg.body, "RIGHT", 0, 0)
        d.t:SetText(dayLabel(it.day, it.cont))
        y = y + HEAD
      else
        nr = nr + 1; inDay = inDay + 1
        local r = pg.rows:Get(nr)
        r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", pg.body, "RIGHT", 0, 0); r:SetHeight(it.h)
        r.band:SetShown(inDay % 2 == 0)
        r.entry = it.x.e
        r.tag = it.x.e and select(2, Lg.Tag(it.x.e)) or L.LEDGER_F_ACH
        r:SetAlpha(1)
        r.when:SetText(date("%H:%M", it.x.ts))
        r.icon:SetTexture(deedIcon(it.x.e))
        classIcon(r.cls, it.cls)
        r.text:ClearAllPoints()
        r.text:SetPoint("TOPLEFT", r.cls:IsShown() and 78 or 60, -6); r.text:SetPoint("RIGHT", -2, 0)
        r.text:SetText(it.text)
        y = y + it.h
      end
    end
    pg.rows:HideFrom(nr + 1); pg.days:HideFrom(nd + 1); pg.sums:HideFrom(ns_ + 1)
    pg.num:SetText(pages[idx] and (p.layoutCount or 0) > 0 and ("– " .. L.LEDGER_PAGE:format(idx) .. " –") or "")
  end
  p.empty:SetShown((p.layoutCount or 0) == 0)
  p.prev:SetEnabled(V.spread > 1); p.next:SetEnabled(V.spread < spreads)
  p.hint:SetText(G.IsManager() and L.LEDGER_HINT3_MGR or L.LEDGER_HINT3)
end

UI.RegisterView("ledger", {
  label = function() return L.TAB_LEDGER end,
  build = build,
  refresh = refresh,
})
