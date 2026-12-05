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

-- Professions: Book.lua (5.12.: recipes of every profession in the page)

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
    { id = "mk_profs", label = function() return L.MK_TAB_PROFS end, build = function(p) K.BuildProfs(p) end, refresh = function(p) K.RefreshProfs(p) end },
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
