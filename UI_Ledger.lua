local ADDON, ns = ...
-- Honor book (1.4): the story of the guild – deeds, kills, bounties, events and
-- achievements, grouped by day, with the module as a tag and a filter per
-- module. No points here: they are on the guild points page. A marker says what
-- came of it ("level 60 (Rogue) → First rogue at 60"). Managers strike entries
-- with a right-click.
local U, G, T, W, UI, Pts, Lg, A = ns.U, ns.Guild, ns.Theme, ns.W, ns.UI, ns.Points, ns.Ledger, ns.Achievements
local L = ns.L
local V = { filter = "all" }
local MAX = 150
local ROW = 21

local function build(p)
  local th = T.Current()
  p.head = UI.Section(p, L.TAB_LEDGER)
  p.head:SetPoint("TOPLEFT", 0, 0)
  p.chips = UI.ChipRow(p, function()
    local o = { { "all", L.LEDGER_ALL } }
    for _, id in ipairs(Lg.order) do
      local f = Lg.formats[id]
      o[#o + 1] = { id, f.label and f.label() or id }
    end
    o[#o + 1] = { "ach", L.LEDGER_F_ACH }
    return o
  end, function() return V.filter end, function(v) V.filter = v; UI.Refresh() end)
  p.chips:SetPoint("TOPLEFT", 0, -22); p.chips:SetPoint("RIGHT", 0, 0)
  p.box = W.Box(p, 10, 10, "panel2")
  p.box:SetPoint("TOPLEFT", 0, -52); p.box:SetPoint("BOTTOMRIGHT", 0, 18)
  p.scroll = W.Scroll(p.box)
  p.scroll:SetPoint("TOPLEFT", 6, -6); p.scroll:SetPoint("BOTTOMRIGHT", -6, 6)
  p.days = W.Pool(p.scroll.content, function(parent) local t = W.Text(parent, 9, "muted"); return t end)
  p.rows = W.Pool(p.scroll.content, function(parent)
    local r = CreateFrame("Button", nil, parent)
    r:SetHeight(20)
    r:RegisterForClicks("RightButtonUp")
    r.tag = UI.Pill(r); r.tag:SetPoint("LEFT", 0, 0)
    r.when = W.Text(r, 9, "muted"); r.when:SetPoint("RIGHT", -2, 0); r.when:SetJustifyH("RIGHT"); r.when:SetWidth(40)
    r.text = W.Text(r, 10, "text"); r.text:SetPoint("LEFT", 84, 0); r.text:SetPoint("RIGHT", r.when, "LEFT", -10, 0); r.text:SetWordWrap(false)
    r:SetScript("OnClick", function(self)
      if not G.IsManager() or not self.entry or self.entry.reverted then return end
      W.OpenMenu(self, function(_, root)
        root:CreateTitle(G.Display(self.entry.who))
        root:CreateButton(L.LEDGER_REVERT_ACT, function() Pts.Revert(self.entry.id) end)
      end)
    end)
    return r
  end)
  p.empty = W.Text(p.scroll.content, 10, "muted")
  p.empty:SetPoint("TOPLEFT", 2, -4)
  p.empty:SetText(L.LEDGER_EMPTY)
  p.hint = W.Text(p, 10, "muted")
  p.hint:SetPoint("BOTTOMLEFT", 0, 0)
end

-- "08.12. · TODAY", "07.12. · YESTERDAY", "05.12. · FRIDAY"
local function dayLabel(ts)
  local d = date("*t", ts)
  local now = date("*t", U.Now())
  local key = date("%d.%m.", ts)
  local today = (d.year == now.year and d.yday == now.yday)
  local yday = (d.year == now.year and d.yday == now.yday - 1)
  local word = today and L.LEDGER_TODAY or (yday and L.LEDGER_YESTERDAY or (CALENDAR_WEEKDAY_NAMES and CALENDAR_WEEKDAY_NAMES[d.wday] or ""))
  return (key .. (word ~= "" and (" · " .. word) or "")):upper()
end

local function refresh(p)
  local th = T.Current()
  p.chips:Refresh()
  local items, markerAt = {}, {}
  if V.filter ~= "ach" then
    for _, e in ipairs(Pts.Entries(function(e)
      if Pts.IsLaterDing(e) then return false end
      if V.filter == "all" then return true end
      return (Lg.FormatOf(e)) == V.filter
    end)) do
      local res = Pts.MarkerResult(e)
      if res then markerAt[(ns.Persons.MainOf(e.who) or e.who) .. "|" .. (e.ts or 0)] = true end
      items[#items + 1] = { ts = e.ts or 0, e = e, res = res }
    end
  end
  -- achievements as lines of their own (the ones a marker already names are not repeated)
  if V.filter == "all" or V.filter == "ach" then
    if V.filter == "ach" then
      for _, e in ipairs(Pts.Entries(function(e) return Pts.MARKERS[e.why] and not Pts.IsLaterDing(e) end)) do
        markerAt[(ns.Persons.MainOf(e.who) or e.who) .. "|" .. (e.ts or 0)] = nil
      end
    end
    for who, list in pairs(A.Earned() or {}) do
      for _, a in ipairs(list) do
        if V.filter == "ach" or not markerAt[who .. "|" .. (a.ts or 0)] then
          items[#items + 1] = { ts = a.ts or 0, ach = a, who = who }
        end
      end
    end
  end
  table.sort(items, function(a, b) return a.ts > b.ts end)
  local y, n, nd, lastDay = 0, 0, 0, nil
  local achTag = L.LEDGER_F_ACH
  for _, x in ipairs(items) do
    if n >= MAX then break end
    local day = date("%Y%m%d", x.ts)
    if day ~= lastDay then
      lastDay = day
      nd = nd + 1
      local h = p.days:Get(nd)
      h:ClearAllPoints(); h:SetPoint("TOPLEFT", 2, -(y + 6)); h:SetText(dayLabel(x.ts))
      y = y + 22
    end
    n = n + 1
    local row = p.rows:Get(n)
    row:ClearAllPoints(); row:SetPoint("TOPLEFT", 0, -y); row:SetPoint("RIGHT", p.scroll.content, "RIGHT", 0, 0)
    if x.e then
      local e = x.e
      row.entry = e
      local _, tag, tcol = Lg.Tag(e)
      row.tag:Set(tag, false, tcol)
      local deed = Lg.Text(e)
      local txt = G.Display(e.who) .. U.Color(T.Hex(th.muted), " · " .. deed .. ((e.zone and e.zone ~= "") and (" · " .. e.zone) or ""))
      if x.res then txt = txt .. U.Color(T.Hex(th.title), "  → " .. x.res) end
      if e.reverted then txt = U.Color("ff808080", G.Display(e.who) .. " · " .. deed .. " · " .. L.LEDGER_REVERTED) end
      row.text:SetText(txt)
    else
      row.entry = nil
      row.tag:Set(achTag, false, UI.COLORS.events)
      row.text:SetText(G.Display(x.who) .. U.Color(T.Hex(th.muted), " · ") .. U.Color(T.Hex(th.title), L.LEDGER_EARNED:format(A.Name(x.ach.def))))
    end
    row.when:SetText(date("%H:%M", x.ts))
    y = y + ROW
  end
  p.rows:HideFrom(n + 1); p.days:HideFrom(nd + 1)
  p.empty:SetShown(n == 0)
  p.scroll:SetContentHeight(y)
  p.hint:SetText(G.IsManager() and L.LEDGER_HINT2_MGR or L.LEDGER_HINT2)
end

UI.RegisterView("ledger", {
  label = function() return L.TAB_LEDGER end,
  build = build,
  refresh = refresh,
})
