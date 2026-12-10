local ADDON, ns = ...
-- Guild points (1.4): the account of one person – balance, rank, the pots and
-- every credit and debit with a running balance, achievements included (they
-- are worked out, not booked, and were not to be seen anywhere as lines).
-- The honour book tells what happened; this page counts.
-- 1.4.x look: an account card and a ledger on the game's parchment – ruled
-- lines, a red margin, ink lines between the columns, the balance underlined
-- twice, the rank as a wax seal.
local U, G, T, W, UI, Pts, Lg, A = ns.U, ns.Guild, ns.Theme, ns.W, ns.UI, ns.Points, ns.Ledger, ns.Achievements
local L = ns.L
local V = { period = "season" }
local MAX = 200
local ROW = 36   -- 1.4.x: two lines for "what for"
local MEDIA = "Interface\\AddOns\\GuildEventManager\\Media\\"
local GREEN, REDI = { 0.16, 0.34, 0.08 }, { 0.52, 0.08, 0.04 }
local RULE = { 0.30, 0.36, 0.55, 0.30 }
local INKL = { 0.42, 0.27, 0.12, 0.40 }

local function me() return ns.Persons.MainOf(G.MyKey()) or G.MyKey() end
local function ink(fs, c) UI.Ink(fs, c) end

local I = "Interface\\Icons\\"
local POT_ICON = { event = I .. "INV_Scroll_03", honor = I .. "INV_Sword_04", ach = I .. "INV_Misc_Ribbon_01", deed = I .. "INV_Misc_Book_09",
  raid = I .. "INV_Misc_Head_Dragon_01" }
local function potIcon(id, e)
  if e and e.why == "bounty" then return I .. "INV_Misc_Coin_02" end
  return POT_ICON[id] or I .. "INV_Feather_05"
end

-- columns of the ledger (x, width); the red margin at 40
local COL = { date = { 46, 80 }, icon = { 128, 18 }, char = { 152, 118 }, why = { 276 } }
local AMT_W, BAL_W = 54, 62

local function line(parent, layer, c, w, h)
  local t = parent:CreateTexture(nil, layer or "ARTWORK")
  t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
  if w then t:SetWidth(w) end
  if h then t:SetHeight(h) end
  return t
end

local function paperBox(parent)
  local f = CreateFrame("Frame", nil, parent)
  f.paper = f:CreateTexture(nil, "BACKGROUND"); f.paper:SetAllPoints(); UI.SetPaper(f.paper)
  UI.Round(f, 9, T.Current().panel)
  return f
end

local function build(p)
  p.head = UI.Section(p, L.TAB_GP)
  p.head:SetPoint("TOPLEFT", 0, 0)
  -- whose account, which period (top right, like the honour book's "Today")
  p.per = UI.ChipRow(p, function() return { { "season", L.GP_SEASON }, { "all", L.GP_ALL } } end,
    function() return V.period end, function(v) V.period = v; UI.Refresh() end)
  p.per:SetPoint("TOPRIGHT", 0, 2); p.per:SetWidth(150)
  p.who = W.Dropdown(p, 190, function()
    local o, seen = { { me(), L.GP_ME:format(G.Display(me())) } }, { [me()] = true }
    for _, r in ipairs(Pts.Ranking(V.period)) do
      if not seen[r.key] then seen[r.key] = true; o[#o + 1] = { r.key, G.Display(r.key) } end
    end
    return o
  end, function() return V.who or me() end, function(v) V.who = v; UI.Refresh() end)
  p.who:SetPoint("RIGHT", p.per, "LEFT", -10, 0)
  p.whoL = W.Text(p, 10, "muted"); p.whoL:SetText(L.GP_OF); p.whoL:SetPoint("RIGHT", p.who, "LEFT", -6, 0)
  p.head.line:SetPoint("RIGHT", p.whoL, "LEFT", -8, 0)

  -- left: the account card and the pots
  p.card = paperBox(p)
  p.card:SetPoint("TOPLEFT", 0, -30); p.card:SetSize(214, 172)
  p.card.l = W.Text(p.card, 11); p.card.l:SetPoint("TOPLEFT", 14, -14); ink(p.card.l, UI.INK_MUTED); p.card.l:SetText(L.GP_OF)
  p.card.name = W.Text(p.card, 16); W.SetFont(p.card.name, "Fonts\\MORPHEUS.TTF", 17, ""); p.card.name:SetPoint("TOPLEFT", 14, -30)
  p.card.name:SetPoint("RIGHT", -12, 0); p.card.name:SetWordWrap(false); ink(p.card.name, UI.INK_TEXT)
  p.card.bl = W.Text(p.card, 11); p.card.bl:SetPoint("TOPLEFT", 14, -62); ink(p.card.bl, UI.INK_MUTED); p.card.bl:SetText(L.GP_BALANCE)
  p.card.bal = W.Text(p.card, 30); W.SetFont(p.card.bal, "Fonts\\MORPHEUS.TTF", 34, ""); p.card.bal:SetPoint("TOPLEFT", 14, -76); ink(p.card.bal, UI.INK_TEXT)
  -- the balance underlined twice, as in a ledger
  p.card.u1 = line(p.card, "ARTWORK", { 0.1, 0.06, 0.02, 0.9 }, nil, 1)
  p.card.u2 = line(p.card, "ARTWORK", { 0.1, 0.06, 0.02, 0.9 }, nil, 1)
  -- the rank as a wax seal
  p.card.seal = p.card:CreateTexture(nil, "ARTWORK"); p.card.seal:SetSize(92, 92); p.card.seal:SetPoint("TOPRIGHT", -4, -46)
  p.card.seal:SetTexture(MEDIA .. "seal"); p.card.seal:SetVertexColor(0.72, 0.13, 0.09); p.card.seal:SetRotation(math.rad(-8))
  p.card.rank = W.Text(p.card, 16); W.SetFont(p.card.rank, "Fonts\\MORPHEUS.TTF", 26, ""); p.card.rank:SetPoint("CENTER", p.card.seal, "CENTER", 0, 7)
  p.card.rank:SetTextColor(0.98, 0.88, 0.7); p.card.rank:SetShadowColor(0.25, 0, 0, 0.9); p.card.rank:SetShadowOffset(1, -1)
  p.card.of = W.Text(p.card, 11); p.card.of:SetPoint("TOP", p.card.rank, "BOTTOM", 0, -1); p.card.of:SetTextColor(0.98, 0.88, 0.7)
  p.card.by = W.Text(p.card, 11); p.card.by:SetPoint("BOTTOMLEFT", 14, 12); p.card.by:SetPoint("RIGHT", -12, 0)
  p.card.by:SetWordWrap(true); ink(p.card.by, UI.INK_MUTED)

  p.potBox = paperBox(p)
  p.potBox:SetPoint("TOPLEFT", p.card, "BOTTOMLEFT", 0, -10); p.potBox:SetPoint("BOTTOMRIGHT", p, "BOTTOMLEFT", 214, 18)
  p.potBox.h = W.Text(p.potBox, 11); p.potBox.h:SetPoint("TOPLEFT", 14, -12); ink(p.potBox.h, UI.INK_MUTED)
  p.potRows = W.Pool(p.potBox, function(parent)
    local r = CreateFrame("Frame", nil, parent); r:SetHeight(24)
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(16, 16); r.icon:SetPoint("LEFT", 0, 0); r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.n = W.Text(r, 13); r.n:SetPoint("LEFT", 22, 0); ink(r.n, UI.INK_TEXT)
    r.v = W.Text(r, 13); r.v:SetPoint("RIGHT", 0, 0); ink(r.v, UI.INK_TEXT)
    r.dots = line(r, "ARTWORK", { 0.42, 0.27, 0.12, 0.35 }, nil, 1); r.dots:SetPoint("BOTTOMLEFT"); r.dots:SetPoint("BOTTOMRIGHT")
    return r
  end)

  -- right: the ledger
  p.book = paperBox(p)
  p.book:SetPoint("TOPLEFT", p.card, "TOPRIGHT", 14, 0); p.book:SetPoint("BOTTOMRIGHT", 0, 18)
  p.book.title = W.Text(p.book, 18); W.SetFont(p.book.title, "Fonts\\MORPHEUS.TTF", 19, ""); p.book.title:SetPoint("TOPLEFT", 46, -14)
  ink(p.book.title, { 0.32, 0.10, 0.04 }); p.book.title:SetText(L.GP_LEDGER_TITLE)
  p.book.month = W.Text(p.book, 11); p.book.month:SetPoint("TOPRIGHT", -18, -20); ink(p.book.month, UI.INK_MUTED)
  -- the red margin over the whole page
  p.book.margin = line(p.book, "BORDER", { 0.62, 0.14, 0.10, 0.55 }, 1)
  p.book.margin:SetPoint("TOPLEFT", 40, 0); p.book.margin:SetPoint("BOTTOMLEFT", 40, 0)
  -- column heads
  local hd = CreateFrame("Frame", nil, p.book); hd:SetHeight(20); hd:SetPoint("TOPLEFT", 0, -42); hd:SetPoint("RIGHT", -14, 0)
  local function head(text, x, w, right)
    local t = W.Text(hd, 10); ink(t, { 0.32, 0.10, 0.04 }); t:SetText(text:upper())
    if right then t:SetPoint("RIGHT", hd, "RIGHT", x, 0); t:SetJustifyH("RIGHT") else t:SetPoint("LEFT", x, 0) end
    if w then t:SetWidth(w) end
  end
  head(L.GP_C_DATE, COL.date[1], COL.date[2]); head(L.GP_C_CHAR, COL.char[1], COL.char[2]); head(L.GP_C_WHY, COL.why[1])
  head(L.GP_C_BAL, -4, BAL_W, true); head(L.GP_C_AMT, -(BAL_W + 10), AMT_W, true)
  hd.rule = line(hd, "ARTWORK", { 0.32, 0.10, 0.04, 0.8 }, nil, 1); hd.rule:SetPoint("BOTTOMLEFT"); hd.rule:SetPoint("BOTTOMRIGHT")
  p.scroll = W.Scroll(p.book)
  p.scroll:SetPoint("TOPLEFT", 0, -64); p.scroll:SetPoint("BOTTOMRIGHT", -14, 12)
  p.rows = W.Pool(p.scroll.content, function(parent)
    local r = CreateFrame("Frame", nil, parent); r:SetHeight(ROW)
    r.rule = line(r, "ARTWORK", RULE, nil, 1); r.rule:SetPoint("BOTTOMLEFT", 0, 0); r.rule:SetPoint("BOTTOMRIGHT", 0, 0)
    -- ink lines between the columns
    r.v1 = line(r, "ARTWORK", INKL, 1); r.v1:SetPoint("TOPLEFT", COL.char[1] - 6, 0); r.v1:SetPoint("BOTTOMLEFT", COL.char[1] - 6, 0)
    r.v2 = line(r, "ARTWORK", INKL, 1); r.v2:SetPoint("TOPLEFT", COL.why[1] - 6, 0); r.v2:SetPoint("BOTTOMLEFT", COL.why[1] - 6, 0)
    r.v3 = line(r, "ARTWORK", INKL, 1); r.v3:SetPoint("TOPRIGHT", -(BAL_W + 6), 0); r.v3:SetPoint("BOTTOMRIGHT", -(BAL_W + 6), 0)
    r.v4 = line(r, "ARTWORK", INKL, 1); r.v4:SetPoint("TOPRIGHT", -(BAL_W + AMT_W + 16), 0); r.v4:SetPoint("BOTTOMRIGHT", -(BAL_W + AMT_W + 16), 0)
    r.d = W.Text(r, 11); r.d:SetPoint("LEFT", COL.date[1], 0); r.d:SetWidth(COL.date[2]); ink(r.d, UI.INK_MUTED)
    r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(16, 16); r.icon:SetPoint("LEFT", COL.icon[1], 0); r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.char = W.Text(r, 12); r.char:SetPoint("LEFT", COL.char[1], 0); r.char:SetWidth(COL.char[2]); r.char:SetWordWrap(false); r.char:SetJustifyH("LEFT")
    r.bal = W.Text(r, 12); r.bal:SetPoint("RIGHT", -4, 0); r.bal:SetWidth(BAL_W); r.bal:SetJustifyH("RIGHT"); ink(r.bal, UI.INK_TEXT)
    r.amt = W.Text(r, 12); r.amt:SetPoint("RIGHT", -(BAL_W + 10), 0); r.amt:SetWidth(AMT_W); r.amt:SetJustifyH("RIGHT")
    r.text = W.Text(r, 12); r.text:SetPoint("LEFT", COL.why[1], 0); r.text:SetPoint("RIGHT", r, "RIGHT", -(BAL_W + AMT_W + 22), 0)
    r.text:SetWordWrap(true); r.text:SetSpacing(2); r.text:SetHeight(ROW - 4); r.text:SetJustifyV("MIDDLE")
    if r.text.SetMaxLines then r.text:SetMaxLines(2) end
    ink(r.text, UI.INK_TEXT)
    r:EnableMouse(true)
    r:SetScript("OnEnter", function(self)
      if not self.full then return end
      GameTooltip:SetOwner(self, "ANCHOR_CURSOR"); GameTooltip:SetText(self.full, 1, 1, 1, 1, true); GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return r
  end)
  p.empty = W.Text(p.scroll.content, 13); p.empty:SetPoint("TOPLEFT", COL.date[1], -8); p.empty:SetText(L.LEDGER_EMPTY); ink(p.empty, UI.INK_MUTED)
  p.hint = W.Text(p, 10, "muted"); p.hint:SetPoint("BOTTOMLEFT", 0, 0); p.hint:SetText(L.GP_HINT)
end

local function potName(id)
  for _, x in ipairs(ns.Modules.pots) do
    if x.id == id then return x.name or (x.nameKey and L[x.nameKey]) or id end
  end
  return id
end

local function refresh(p)
  local who = V.who or me()
  p.who:Refresh(); p.per:Refresh()
  local since = Pts.PeriodStart(V.period)
  local totals = Pts.Totals(V.period)
  local tot = totals[who]
  local bal = tot and tot.total or 0
  local rank, n = nil, 0
  for i, r in ipairs(Pts.Ranking(V.period)) do n = i; if r.key == who then rank = i end end

  -- the card
  p.card.name:SetText(G.Display(who))
  local b = math.floor(bal + 0.5)
  p.card.bal:SetText(b)
  local bw = math.max(30, (p.card.bal:GetStringWidth() or 30) + 6)
  p.card.u1:ClearAllPoints(); p.card.u1:SetPoint("TOPLEFT", p.card.bal, "BOTTOMLEFT", 0, -3); p.card.u1:SetWidth(bw)
  p.card.u2:ClearAllPoints(); p.card.u2:SetPoint("TOPLEFT", p.card.bal, "BOTTOMLEFT", 0, -6); p.card.u2:SetWidth(bw)
  p.card.seal:SetShown(rank ~= nil); p.card.rank:SetText(rank and (rank .. ".") or ""); p.card.of:SetText(rank and L.GP_OF_N:format(n) or "")
  -- the numbers fit the seal up to big guilds ("1000." of 1000)
  local dr, dn = #tostring(rank or ""), #tostring(n)
  W.SetFont(p.card.rank, "Fonts\\MORPHEUS.TTF", dr <= 2 and 26 or (dr == 3 and 21 or 17), "")
  W.SetFont(p.card.of, "Fonts\\FRIZQT__.TTF", dn <= 2 and 11 or (dn == 3 and 10 or 9), "")

  -- the account: ledger entries with GP and the achievements, newest first
  local list, chars = {}, {}
  for _, e in ipairs(Pts.Entries(function(e)
    return (tonumber(e.amt) or 0) ~= 0 and (e.ts or 0) >= since and (ns.Persons.MainOf(e.who) or e.who) == who
      and not (Pts.IsPurged and Pts.IsPurged(e))   -- 1.4.x: deleted completely: gone from the account (with its strike)
  end)) do
    local text = Lg.Text(e) .. ((e.zone and e.zone ~= "") and (" · " .. e.zone) or "") .. (e.reverted and ("  " .. L.LEDGER_REVERTED) or "")
    list[#list + 1] = { ts = e.ts or 0, amt = e.amt, w = e.amt * ns.Profile.Weight(e.pot), icon = potIcon(e.pot, e), char = e.who, text = text }
    if e.who then chars[e.who] = true end
  end
  for _, a in ipairs((A.Earned() or {})[who] or {}) do
    if (a.ts or 0) >= since and (a.pts or 0) ~= 0 then
      list[#list + 1] = { ts = a.ts or 0, amt = a.pts, w = a.pts * ns.Profile.Weight("ach"), icon = potIcon("ach"), char = who,
        text = L.GP_ACH:format(A.Name(a.def)) }
    end
  end
  table.sort(list, function(x, y) return x.ts > y.ts end)

  -- "paid in by Monaco Stenz and Pala Tschinkn"
  local names = {}
  for k in pairs(chars) do names[#names + 1] = G.Display(k) end
  table.sort(names)
  if #names > 1 then
    p.card.by:SetText(L.GP_PAID_BY:format(table.concat(names, ", ", 1, #names - 1) .. " " .. L.LEDGER_S_AND .. " " .. names[#names]))
  else p.card.by:SetText("") end

  -- pots: every pot the guild has
  p.potBox.h:SetText(V.period == "season" and L.GP_POTS_SEASON or L.GP_POTS_ALL)
  local i = 0
  for _, x in ipairs(ns.Modules.pots) do
    i = i + 1
    local r = p.potRows:Get(i)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 14, -30 - (i - 1) * 25); r:SetPoint("RIGHT", p.potBox, "RIGHT", -14, 0)
    r.icon:SetTexture(potIcon(x.id)); r.n:SetText(potName(x.id))
    r.v:SetText(math.floor((tot and tot.pots[x.id] or 0) + 0.5))
  end
  p.potRows:HideFrom(i + 1)

  -- the ledger page
  local names2 = CALENDAR_FULLDATE_MONTH_NAMES
  local t = date("*t", U.Now())
  p.book.month:SetText(V.period == "season" and (((type(names2) == "table" and names2[t.month]) or date("%B")) .. " " .. t.year) or L.GP_ALL)
  local run = bal
  local shown = math.min(#list, MAX)
  for k = 1, shown do
    local x = list[k]
    local r = p.rows:Get(k)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -(k - 1) * ROW); r:SetPoint("RIGHT", p.scroll.content, "RIGHT", 0, 0)
    r.d:SetText(date("%d.%m. %H:%M", x.ts))
    r.icon:SetTexture(x.icon)
    local cls = x.char and G.roster[x.char] and G.roster[x.char].class
    r.char:SetText(x.char and G.Display(x.char) or "–"); ink(r.char, (cls and UI.INK[cls]) or UI.INK_MUTED)
    r.text:SetText(x.text); r.full = x.text
    r.amt:SetText((x.amt > 0 and "+" or "") .. x.amt); ink(r.amt, x.amt > 0 and GREEN or REDI)
    r.bal:SetText(math.floor(run + 0.5))
    run = run - x.w
  end
  p.rows:HideFrom(shown + 1)
  p.empty:SetShown(shown == 0)
  p.scroll:SetContentHeight(shown * ROW + 4)
end

UI.RegisterView("gp", {
  label = function() return L.TAB_GP end,
  build = build,
  refresh = refresh,
})
