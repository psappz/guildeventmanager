local ADDON, K = ...
-- Sidebar entry "Marketplace": professions (search, overview, gaps, rare) and guild stock
local API = K.API
if not API then return end
local L, W, MOD = K.L, API.Widgets, K.MOD

local function age(v)
  if not v then return "–" end
  local d = math.floor((API.Now() - v) / 86400)
  if d <= 0 then return L.MK_TODAY end
  return L.MK_DAYS_AGO:format(d)
end

local function line(parent)
  local r = CreateFrame("Button", nil, parent); r:SetHeight(20)
  r:SetScript("OnClick", function(self) if self.onClick then self.onClick() end end)
  -- tooltip of the item / enchant (28.11.)
  r:SetScript("OnEnter", function(self) if self.tok then K.ShowTooltip(self, self.tok) end end)
  r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  r.a = W.Text(r, 11, "title"); r.a:SetPoint("LEFT", 4, 0); r.a:SetWidth(220); r.a:SetWordWrap(false)
  r.b = W.Text(r, 11, "text"); r.b:SetPoint("LEFT", r.a, "RIGHT", 8, 0); r.b:SetPoint("RIGHT", -4, 0); r.b:SetWordWrap(false)
  return r
end

local function searchBox(p, y, hint)
  local e = W.Edit(p, 260, 22); e:SetPoint("TOPLEFT", 0, y)
  e:SetScript("OnTextChanged", function(self, user) if user then p.query = self:GetText(); API.Schedule("gemMkQ", 0.3, API.Refresh) end end)
  local h = W.Text(p, 10, "muted"); h:SetPoint("LEFT", e, "RIGHT", 8, 0); h:SetText(hint)
  return e
end

---------------------------------------------------------------------------
-- Professions
---------------------------------------------------------------------------
local function buildProfs(p)
  p.head = API.Section(p, L.MK_P_PROFS); p.head:SetPoint("TOPLEFT", 0, -4)
  p.box = searchBox(p, -28, L.MK_SEARCH_HINT)
  p.scroll = W.Scroll(p); p.scroll:SetPoint("TOPLEFT", 0, -58); p.scroll:SetPoint("BOTTOMRIGHT", 0, 0)
  p.rows = W.Pool(p.scroll.content, line)
  p.heads = W.Pool(p.scroll.content, function(parent) local s = API.Section(parent, ""); return s end)
end

local function refreshProfs(p)
  local y, ri, hi = 0, 0, 0
  local function head(text)
    hi = hi + 1
    local s = p.heads:Get(hi)
    s:ClearAllPoints(); s:SetPoint("TOPLEFT", 0, -y)
    if s.text then s.text:SetText(text) elseif s.SetText then s:SetText(text) end
    y = y + 26
  end
  local function add(a, b, onClick, tok)
    ri = ri + 1
    local r = p.rows:Get(ri)
    r.onClick = onClick
    r.tok = tok
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", p.scroll.content, "RIGHT", 0, 0)
    r.a:SetText(a); r.b:SetText(b or "")
    -- a line without second column uses the whole width
    r.a:SetWidth(b and 220 or math.max(220, (p.scroll.content:GetWidth() or 600) - 10))
    r.b:SetShown(b ~= nil)
    y = y + 20
  end
  local q = p.query or ""
  p.shown = nil
  if p.lastQ ~= q then p.sel = nil; p.lastQ = q end
  if #q >= 2 then
    head(L.MK_H_RESULTS:format(q))
    local res = K.Search(q)
    local lastProf
    for i, x in ipairs(res) do
      if i > 60 then break end
      local who = API.DisplayName(x.char) .. (x.online and ("  |cff6fbf73" .. L.MK_ONLINE .. "|r") or "")
      local picked = p.sel == x.tok
      local tok = x.tok
      if x.profName ~= lastProf then lastProf = x.profName; add("|cff9a8f80" .. x.profName .. "|r") end
      add("   " .. (picked and "|cffd4af37» " or "") .. x.name .. (picked and "|r" or ""), who .. (x.rank and ("  |cff9a8f80" .. x.rank .. "|r") or ""),
        function() p.sel = (p.sel ~= tok) and tok or nil; API.Refresh() end, tok)
      -- the materials right under the picked recipe (once, under its first line)
      if picked and not p.shown then
        p.shown = true
        local mv = K.MatsView(tok)
        if mv then
          for _, m in ipairs(mv) do
            add("        " .. m.n .. "× " .. m.name, "|cff9a8f80" .. L.MK_IN_STOCK:format(m.stock) .. "|r", nil, m.id)
          end
          if #mv == 0 then add("      |cff9a8f80" .. L.MK_NO_MATS .. "|r") end
        else
          local t = K.MatsAsked(tok)
          if t and API.Now() - t >= 8 then add("      |cff9a8f80" .. L.MK_MATS_NONE .. "|r")
          else
            add("      |cff9a8f80" .. L.MK_MATS_ASKED .. "|r")
            API.Schedule("gemMkMatsWait", 9, API.Refresh)
          end
        end
      end
    end
    if #res > 0 and not p.sel then add("|cff9a8f80" .. L.MK_CLICK_HINT .. "|r") end
    if #res == 0 then add("|cff9a8f80" .. L.MK_NOBODY .. "|r") end
    if (K.unresolved or 0) > 0 then add("|cff9a8f80" .. L.MK_LOADING:format(K.unresolved) .. "|r") end
    y = y + 8
  end
  local list, missing = K.Overview()
  head(L.MK_H_OVERVIEW)
  for _, x in ipairs(list) do
    local names = {}
    for i, c in ipairs(x.chars) do if i > 6 then names[#names + 1] = "…"; break end; names[#names + 1] = API.DisplayName(c.char) .. " " .. c.r end
    add(x.name .. "  |cff9a8f80(" .. x.n .. ")|r", table.concat(names, ", "))
  end
  if #list == 0 then add("|cff9a8f80" .. L.MK_EMPTY .. "|r") end
  if #missing > 0 then
    y = y + 8; head(L.MK_H_GAPS)
    add("|cffff805c" .. table.concat(missing, ", ") .. "|r")
  end
  local rare = K.Rare()
  if #rare > 0 then
    y = y + 8; head(L.MK_H_RARE:format(#rare))
    local lastProf
    for _, x in ipairs(rare) do
      if x.profName ~= lastProf then lastProf = x.profName; add("|cff9a8f80" .. x.profName .. "|r") end
      add("   " .. x.name, API.DisplayName(x.char), nil, x.tok)
    end
  end
  p.rows:HideFrom(ri + 1); p.heads:HideFrom(hi + 1)
  p.scroll:SetContentHeight(y)
end

---------------------------------------------------------------------------
-- Guild stock
---------------------------------------------------------------------------
local function buildStock(p)
  p.head = API.Section(p, L.MK_P_STOCK); p.head:SetPoint("TOPLEFT", 0, -4)
  p.box = searchBox(p, -28, L.MK_STOCK_HINT)
  p.src = W.Text(p, 10, "muted"); p.src:SetPoint("TOPLEFT", 0, -56); p.src:SetPoint("RIGHT", 0, 0)
  p.scroll = W.Scroll(p); p.scroll:SetPoint("TOPLEFT", 0, -76); p.scroll:SetPoint("BOTTOMRIGHT", 0, 0)
  p.rows = W.Pool(p.scroll.content, line)
end

local function refreshStock(p)
  local srcs = {}
  for _, s in ipairs(K.Sources()) do srcs[#srcs + 1] = s.label .. " (" .. age(s.v) .. ")" end
  p.src:SetText(#srcs > 0 and (L.MK_SOURCES .. " " .. table.concat(srcs, " · ")) or L.MK_NO_STOCK)
  local list = K.Stock(p.query or "")
  local y = 0
  for i, x in ipairs(list) do
    if i > 200 then break end
    local r = p.rows:Get(i)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", p.scroll.content, "RIGHT", 0, 0)
    r.tok = x.id   -- tooltip (28.11.)
    local where = {}
    for _, w in ipairs(x.where) do where[#where + 1] = w.label .. " " .. w.n end
    r.a:SetText(x.name .. "  |cffd4af37×" .. x.total .. "|r"); r.b:SetText("|cff9a8f80" .. table.concat(where, ", ") .. "|r")
    y = y + 20
  end
  p.rows:HideFrom(math.min(#list, 200) + 1)
  p.scroll:SetContentHeight(y)
end

API.AddModule(MOD, {
  label = function() return L.MK_MOD end,
  icon = "Interface\\Icons\\INV_Misc_Coin_02",
  category = "module",
  order = 21,
  tabs = {
    { id = "mk_profs", label = function() return L.MK_TAB_PROFS end, build = buildProfs, refresh = refreshProfs },
    { id = "mk_stock", label = function() return L.MK_TAB_STOCK end, build = buildStock, refresh = refreshStock },
  },
})

-- /gem market <text>: who can make it (chat)
-- /gem debug market: what the client gives for professions (1.0; was /gem market probe)
if API.AddDebugCommand then
  API.AddDebugCommand("market", function() for _, x in ipairs(K.Probe()) do API.Print(x[1] .. ": " .. x[2]) end end)
end
API.AddCommand("market", function(args)
  local res = K.Search(args or "")
  API.Print(L.MK_H_RESULTS:format(args or ""))
  for i, x in ipairs(res) do if i > 10 then break end; API.Print("  " .. x.name .. " – " .. API.DisplayName(x.char) .. " (" .. K.ProfName(x.prof) .. ")") end
  if #res == 0 then API.Print("  " .. L.MK_NOBODY) end
end)

API.AddHelp("mk_profs", function() return L.MK_HELP_T1, L.MK_HELP_X1 end)
API.AddHelp("mk_stock", function() return L.MK_HELP_T2, L.MK_HELP_X2 end)
