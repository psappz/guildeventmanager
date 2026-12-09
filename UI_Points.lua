local ADDON, ns = ...
-- Guild points (1.4): the account of one person – balance, rank, the pots and
-- every credit and debit with a running balance, achievements included (they
-- are worked out, not booked, and were not to be seen anywhere as lines).
-- The honour book tells what happened; this page counts.
local U, G, T, W, UI, Pts, Lg, A = ns.U, ns.Guild, ns.Theme, ns.W, ns.UI, ns.Points, ns.Ledger, ns.Achievements
local L = ns.L
local V = { period = "season" }
local MAX = 200

local function me() return ns.Persons.MainOf(G.MyKey()) or G.MyKey() end

local function build(p)
  local th = T.Current()
  p.head = UI.Section(p, L.TAB_GP)
  p.head:SetPoint("TOPLEFT", 0, 0)
  -- whose account, which period
  p.whoL = W.Text(p, 10, "muted"); p.whoL:SetText(L.GP_OF)
  p.who = W.Dropdown(p, 190, function()
    local o, seen = { { me(), L.GP_ME:format(G.Display(me())) } }, { [me()] = true }
    for _, r in ipairs(Pts.Ranking(V.period)) do
      if not seen[r.key] then seen[r.key] = true; o[#o + 1] = { r.key, G.Display(r.key) } end
    end
    return o
  end, function() return V.who or me() end, function(v) V.who = v; UI.Refresh() end)
  p.per = UI.ChipRow(p, function() return { { "season", L.GP_SEASON }, { "all", L.GP_ALL } } end,
    function() return V.period end, function(v) V.period = v; UI.Refresh() end)
  p.per:SetPoint("TOPRIGHT", 0, 2); p.per:SetWidth(150)
  p.who:SetPoint("RIGHT", p.per, "LEFT", -10, 0)
  p.whoL:SetPoint("RIGHT", p.who, "LEFT", -6, 0)
  p.head.line:SetPoint("RIGHT", p.whoL, "LEFT", -8, 0)
  -- balance and pots
  p.bal = W.Box(p, 200, 64, "panel2"); p.bal:SetPoint("TOPLEFT", 0, -30)
  p.bal.l = W.Text(p.bal, 10, "muted"); p.bal.l:SetPoint("TOPLEFT", 10, -8); p.bal.l:SetText(L.GP_BALANCE)
  p.bal.v = W.Text(p.bal, 20, "title"); p.bal.v:SetPoint("TOPLEFT", 10, -22)
  p.bal.r = W.Text(p.bal, 10, "muted"); p.bal.r:SetPoint("TOPLEFT", 10, -46)
  p.pots = W.Box(p, 10, 64, "panel2"); p.pots:SetPoint("TOPLEFT", 210, -30); p.pots:SetPoint("RIGHT", 0, 0)
  p.potCells = W.Pool(p.pots, function(parent)
    local c = CreateFrame("Frame", nil, parent); c:SetSize(100, 48)
    c.n = W.Text(c, 10, "muted"); c.n:SetPoint("TOPLEFT", 0, 0); c.n:SetPoint("RIGHT", 0, 0); c.n:SetWordWrap(false)
    c.v = W.Text(c, 14, "text"); c.v:SetPoint("TOPLEFT", 0, -14)
    c.bar = W.Bar(c, 5); c.bar:SetPoint("TOPLEFT", 0, -36); c.bar:SetPoint("RIGHT", -8, 0)
    return c
  end)
  -- the account
  p.box = W.Box(p, 10, 10, "panel2")
  p.box:SetPoint("TOPLEFT", 0, -102); p.box:SetPoint("BOTTOMRIGHT", 0, 18)
  local hd = CreateFrame("Frame", nil, p.box); hd:SetHeight(18); hd:SetPoint("TOPLEFT", 6, -4); hd:SetPoint("RIGHT", -6, 0)
  local function col(text, x, w, right)
    local t = W.Text(hd, 9, "muted"); t:SetText(text:upper())
    if right then t:SetPoint("RIGHT", hd, "RIGHT", x, 0); t:SetJustifyH("RIGHT") else t:SetPoint("LEFT", x, 0) end
    if w then t:SetWidth(w) end
    return t
  end
  col(L.GP_C_DATE, 0, 80); col(L.GP_C_POT, 84, 70); col(L.GP_C_CHAR, 164, 120); col(L.GP_C_WHY, 290)
  col(L.GP_C_BAL, -4, 70, true); col(L.GP_C_AMT, -84, 60, true)
  p.scroll = W.Scroll(p.box)
  p.scroll:SetPoint("TOPLEFT", 6, -24); p.scroll:SetPoint("BOTTOMRIGHT", -6, 6)
  p.rows = W.Pool(p.scroll.content, function(parent)
    local r = CreateFrame("Frame", nil, parent); r:SetHeight(20)
    r.d = W.Text(r, 9, "muted"); r.d:SetPoint("LEFT", 0, 0); r.d:SetWidth(80)
    r.tag = UI.Pill(r); r.tag:SetPoint("LEFT", 84, 0)
    r.bal = W.Text(r, 10, "muted"); r.bal:SetPoint("RIGHT", -4, 0); r.bal:SetWidth(70); r.bal:SetJustifyH("RIGHT")
    r.amt = W.Text(r, 11, "title"); r.amt:SetPoint("RIGHT", r.bal, "LEFT", -10, 0); r.amt:SetWidth(60); r.amt:SetJustifyH("RIGHT")
    -- 1.4: the character that earned it (members pay into one account with several characters)
    r.char = W.Text(r, 10, "muted"); r.char:SetPoint("LEFT", 164, 0); r.char:SetWidth(120); r.char:SetWordWrap(false); r.char:SetJustifyH("LEFT")
    r.text = W.Text(r, 10, "text"); r.text:SetPoint("LEFT", 290, 0); r.text:SetPoint("RIGHT", r.amt, "LEFT", -8, 0); r.text:SetWordWrap(false)
    return r
  end)
  p.empty = W.Text(p.scroll.content, 10, "muted"); p.empty:SetPoint("TOPLEFT", 2, -4); p.empty:SetText(L.LEDGER_EMPTY)
  p.hint = W.Text(p, 10, "muted"); p.hint:SetPoint("BOTTOMLEFT", 0, 0); p.hint:SetText(L.GP_HINT)
end

local POT_NAME = {}
local function potName(id)
  for _, x in ipairs(ns.Modules.pots) do
    if x.id == id then return x.name or (x.nameKey and L[x.nameKey]) or id end
  end
  return id
end

local function refresh(p)
  local th = T.Current()
  local who = V.who or me()
  p.who:Refresh(); p.per:Refresh()
  local since = Pts.PeriodStart(V.period)
  local totals = Pts.Totals(V.period)
  local tot = totals[who]
  local bal = tot and tot.total or 0
  local rank, n = nil, 0
  for i, r in ipairs(Pts.Ranking(V.period)) do n = i; if r.key == who then rank = i end end
  p.bal.v:SetText(math.floor(bal + 0.5) .. " " .. U.Dot())
  p.bal.r:SetText(rank and L.GP_RANK:format(rank, n) or "")
  -- pots: every pot the guild has, biggest share as the full bar
  local ids, mx = {}, 1
  for _, x in ipairs(ns.Modules.pots) do ids[#ids + 1] = x.id; mx = math.max(mx, math.abs(tot and tot.pots[x.id] or 0)) end
  local cw = math.floor((math.max(300, p.pots:GetWidth() or 600) - 20) / math.max(1, #ids))
  for i, id in ipairs(ids) do
    local c = p.potCells:Get(i)
    c:ClearAllPoints(); c:SetPoint("TOPLEFT", 10 + (i - 1) * cw, -8); c:SetWidth(cw)
    local v = tot and tot.pots[id] or 0
    c.n:SetText(potName(id)); c.v:SetText(math.floor(v + 0.5)); c.bar:SetValue(math.max(0, v) / mx)
  end
  p.potCells:HideFrom(#ids + 1)
  -- the account: ledger entries with GP and the achievements, newest first
  local list = {}
  for _, e in ipairs(Pts.Entries(function(e)
    return (tonumber(e.amt) or 0) ~= 0 and (e.ts or 0) >= since and (ns.Persons.MainOf(e.who) or e.who) == who
  end)) do
    local _, tag, tcol = Lg.Tag(e)
    list[#list + 1] = { ts = e.ts or 0, amt = e.amt, w = e.amt * ns.Profile.Weight(e.pot), tag = tag, tcol = tcol, char = e.who,
      text = Lg.Text(e) .. ((e.zone and e.zone ~= "") and (" · " .. e.zone) or "") .. (e.reverted and ("  " .. L.LEDGER_REVERTED) or "") }
  end
  for _, a in ipairs((A.Earned() or {})[who] or {}) do
    if (a.ts or 0) >= since and (a.pts or 0) ~= 0 then
      list[#list + 1] = { ts = a.ts or 0, amt = a.pts, w = a.pts * ns.Profile.Weight("ach"), tag = potName("ach"), tcol = UI.COLORS.events,
        text = L.GP_ACH:format(A.Name(a.def)) }
    end
  end
  table.sort(list, function(a, b) return a.ts > b.ts end)
  local run = bal
  local shown = math.min(#list, MAX)
  for i = 1, shown do
    local x = list[i]
    local r = p.rows:Get(i)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -(i - 1) * 21); r:SetPoint("RIGHT", p.scroll.content, "RIGHT", 0, 0)
    r.d:SetText(date("%d.%m. %H:%M", x.ts))
    r.tag:Set(x.tag, false, x.tcol)
    r.text:SetText(x.text)
    local main = x.char and (ns.Persons.MainOf(x.char) or x.char)
    r.char:SetText(x.char and (x.char ~= main and U.Color(T.Hex(th.title), G.Display(x.char)) or G.Display(x.char)) or "–")
    r.amt:SetText(x.amt > 0 and ("|cff9fcf8a+" .. x.amt .. "|r") or ("|cffe07060" .. x.amt .. "|r"))
    r.bal:SetText(math.floor(run + 0.5))
    run = run - x.w
  end
  p.rows:HideFrom(shown + 1)
  p.empty:SetShown(shown == 0)
  p.scroll:SetContentHeight(shown * 21)
end

UI.RegisterView("gp", {
  label = function() return L.TAB_GP end,
  build = build,
  refresh = refresh,
})
