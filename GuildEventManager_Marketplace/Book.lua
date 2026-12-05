local ADDON, K = ...
-- Professions page (5.12.): everything in the main window, few graphics.
-- Left the professions (and the overview), in the middle the recipes of the
-- chosen profession (or the search over all professions), right the chosen
-- recipe (materials, who can make it, where it comes from), at the bottom
-- the selection that adds up the materials.
local API = K.API
if not API then return end
local L, W = K.L, API.Widgets
local REDHEX, GOODHEX, MUTEDHEX = "|cffd98a74", "|cff9fcf8a", "|cff9a8f80"
local function num(v, d) v = tonumber(v); return v or d end
local function safe(fn, ...) if type(fn) ~= "function" then return nil end local ok, a, b = pcall(fn, ...); if ok then return a, b end end

local B = { prof = "over", filter = "all", sel = {}, selOpen = true, openRare = {} }
K.BookState = B

local function qualityHex(e)
  local q = e.product and safe(C_Item and C_Item.GetItemQualityByID, e.product)
  local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
  if c and c.hex then return c.hex end
  if c and c.r then return string.format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255) end
  return "|cffffffff"
end
local function keyOf(e) return K.EntryTok(e) or tostring(e) end
local function stockMap()
  local s = {}
  for _, rec in pairs(K.Data().stock or {}) do for id, n in pairs(rec.items or {}) do s[id] = (s[id] or 0) + n end end
  return s
end
local function whisper(char)
  local i = API.MemberInfo(char)
  local open = ChatFrame_OpenChat or (ChatFrameUtil and ChatFrameUtil.OpenChat)
  if open and i and i.name then pcall(open, "/w " .. i.name .. " ") end
end
local function toggleSel(e)
  local k = keyOf(e)
  if B.sel[k] then B.sel[k] = nil else B.sel[k] = { e = e, n = 1 } end
  API.Refresh()
end
local function vendor(e) return e.src and type(e.src.vendors) == "table" and #e.src.vendors > 0 end

---------------------------------------------------------------------------
-- small parts: text link, plain rows
---------------------------------------------------------------------------
local function link(parent, text, color)
  local b = CreateFrame("Button", nil, parent); b:SetHeight(16)
  b.t = W.Text(b, 11, color or "title"); b.t:SetPoint("LEFT", 0, 0); b.t:SetWordWrap(false)
  function b:SetLabel(s) self.t:SetText(s or ""); self:SetWidth(num(self.t:GetStringWidth(), 20) + 2) end
  b:SetLabel(text)
  b:SetScript("OnClick", function(self) if self.act then self.act() end end)
  b:SetScript("OnEnter", function(self)
    self.t:SetAlpha(0.7)
    if self.tip and GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(self.tip, 1, 1, 1, 1, true); GameTooltip:Show() end
  end)
  b:SetScript("OnLeave", function(self) self.t:SetAlpha(1); if GameTooltip then GameTooltip:Hide() end end)
  b:SetScript("OnDisable", function(self) self:SetAlpha(0.4) end)
  b:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
  return b
end

local function navRow(parent)
  local th = W.C()
  local r = CreateFrame("Button", nil, parent, "BackdropTemplate"); r:SetHeight(22)
  W.Paint(r, { 0, 0, 0, 0 }, { 0, 0, 0, 0 })
  r.bar = r:CreateTexture(nil, "ARTWORK"); r.bar:SetWidth(2); r.bar:SetPoint("TOPLEFT"); r.bar:SetPoint("BOTTOMLEFT")
  r.bar:SetColorTexture(th.title[1], th.title[2], th.title[3], 1)
  r.meta = W.Text(r, 10, "muted"); r.meta:SetPoint("RIGHT", -6, 0); r.meta:SetJustifyH("RIGHT")
  r.name = W.Text(r, 12, "text"); r.name:SetPoint("LEFT", 10, 0); r.name:SetPoint("RIGHT", r.meta, "LEFT", -4, 0); r.name:SetWordWrap(false)
  r:SetScript("OnClick", function(self) if self.act then self.act() end end)
  r:SetScript("OnEnter", function(self) if not self.on then self:SetBackdropColor(1, 1, 1, 0.05) end end)
  r:SetScript("OnLeave", function(self) self:Mark(self.on) end)
  function r:Mark(on)
    self.on = on
    self.bar:SetShown(on)
    if on then self:SetBackdropColor(0, 0, 0, 0.18) else self:SetBackdropColor(0, 0, 0, 0) end
  end
  return r
end

local function recipeRow(parent)
  local th = W.C()
  local r = CreateFrame("Button", nil, parent, "BackdropTemplate"); r:SetHeight(18)
  W.Paint(r, { 0, 0, 0, 0 }, { 0, 0, 0, 0 })
  r.cb = CreateFrame("Button", nil, r, "BackdropTemplate"); r.cb:SetSize(12, 12); r.cb:SetPoint("LEFT", 4, 0)
  W.Paint(r.cb, { 0, 0, 0, 0 }, th.line)
  r.cb.mark = r.cb:CreateTexture(nil, "OVERLAY"); r.cb.mark:SetPoint("TOPLEFT", 3, -3); r.cb.mark:SetPoint("BOTTOMRIGHT", -3, 3)
  r.cb.mark:SetColorTexture(th.title[1], th.title[2], th.title[3], 1); r.cb.mark:Hide()
  r.sk = W.Text(r, 10, "muted"); r.sk:SetPoint("RIGHT", -4, 0); r.sk:SetWidth(26); r.sk:SetJustifyH("RIGHT")
  r.tag = W.Text(r, 9, "muted"); r.tag:SetPoint("RIGHT", r.sk, "LEFT", -4, 0); r.tag:SetJustifyH("RIGHT")
  r.name = W.Text(r, 11, "text"); r.name:SetPoint("LEFT", r.cb, "RIGHT", 6, 0); r.name:SetPoint("RIGHT", r.tag, "LEFT", -4, 0); r.name:SetWordWrap(false)
  r:SetScript("OnClick", function(self) if self.act then self.act() end end)
  r.cb:SetScript("OnClick", function() if r.check then r.check() end end)
  r:SetScript("OnEnter", function(self) if not self.on then self:SetBackdropColor(1, 1, 1, 0.05) end; if self.tok then K.ShowTooltip(self, self.tok) end end)
  r:SetScript("OnLeave", function(self) self:Mark(self.on); if GameTooltip then GameTooltip:Hide() end end)
  function r:Mark(on)
    self.on = on
    if on then self:SetBackdropColor(0, 0, 0, 0.18); self:SetBackdropBorderColor(th.line[1], th.line[2], th.line[3], 1)
    else self:SetBackdropColor(0, 0, 0, 0); self:SetBackdropBorderColor(0, 0, 0, 0) end
  end
  return r
end

-- "left text ............ right text [link]"
local function kvRow(parent)
  local r = CreateFrame("Button", nil, parent); r:SetHeight(18)
  r.l = link(r, "", "title"); r.l:SetPoint("RIGHT", 0, 0)
  r.b = W.Text(r, 11, "muted"); r.b:SetJustifyH("RIGHT"); r.b:SetWordWrap(false)
  r.a = W.Text(r, 11, "text"); r.a:SetPoint("LEFT", 0, 0); r.a:SetWordWrap(false)
  r:SetScript("OnEnter", function(self) if self.tok then K.ShowTooltip(self, self.tok) end end)
  r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  function r:Set(a, b, linkText, act, tok)
    self.tok = tok
    self.a:SetText(a or ""); self.b:SetText(b or "")
    self.l:SetShown(linkText ~= nil); self.l.act = act
    if linkText then self.l:SetLabel(linkText) end
    self.b:ClearAllPoints()
    if linkText then self.b:SetPoint("RIGHT", self.l, "LEFT", -10, 0) else self.b:SetPoint("RIGHT", 0, 0) end
    self.a:SetPoint("RIGHT", self.b, "LEFT", -8, 0)
  end
  return r
end

local function note(parent)
  local t = W.Text(parent, 11, "text"); t:SetWordWrap(true); t:SetJustifyH("LEFT")
  return t
end

---------------------------------------------------------------------------
-- build
---------------------------------------------------------------------------
function K.BuildProfs(p)
  K.profsPage = p   -- for the tests
  p.box = W.Edit(p, 260, 22); p.box:SetPoint("TOPRIGHT", 0, -2)
  p.box:SetScript("OnTextChanged", function(self, user) if user then p.query = self:GetText(); API.Schedule("gemMkQ", 0.3, API.Refresh) end end)
  p.boxHint = W.Text(p.box, 10, "muted"); p.boxHint:SetPoint("LEFT", 6, 0); p.boxHint:SetText(L.MK_BOOK_SEARCH_ALL)
  -- columns
  p.nav = CreateFrame("Frame", nil, p)
  -- the professions scroll; members and data stay below them (5.12.: the list ran into the selection)
  p.navList = W.Scroll(p.nav); p.navList:SetPoint("TOPLEFT", 0, 0); p.navList:SetPoint("BOTTOMRIGHT", 0, 84)
  p.navRows = W.Pool(p.navList.content, navRow)
  p.navLine = p:CreateTexture(nil, "ARTWORK"); p.navLine:SetWidth(1)
  local c = W.C().line; p.navLine:SetColorTexture(c[1], c[2], c[3], 0.7)
  p.users = W.Text(p.nav, 10, "muted"); p.users:SetWordWrap(true)
  p.data = CreateFrame("Button", nil, p.nav); p.data:SetHeight(40)
  p.data.t = W.Text(p.data, 10, "muted"); p.data.t:SetAllPoints(); p.data.t:SetWordWrap(true); p.data.t:SetJustifyV("TOP")
  p.data:SetScript("OnEnter", function(self) if self.tip and GameTooltip then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(self.tip, 1, 1, 1, 1, true); GameTooltip:Show() end end)
  p.data:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

  p.mid = CreateFrame("Frame", nil, p)
  p.midHead = API.Section(p.mid, ""); p.midHead:SetPoint("TOPLEFT", 0, 0)
  p.midMeta = W.Text(p.mid, 10, "muted"); p.midMeta:SetPoint("TOPLEFT", 0, -20); p.midMeta:SetPoint("RIGHT", 0, 0); p.midMeta:SetWordWrap(false)
  p.filters = {}
  for i, k in ipairs({ "all", "have", "miss", "buy" }) do
    local l = link(p.mid, "", "muted"); l.key = k
    l.act = function() B.filter = k; API.Refresh() end
    p.filters[i] = l
  end
  p.list = W.Scroll(p.mid); p.list:SetPoint("TOPLEFT", 0, -58); p.list:SetPoint("BOTTOMRIGHT", 0, 0)
  p.rows = W.Pool(p.list.content, recipeRow)
  p.groupLbl = W.Pool(p.list.content, function(par) local t = W.Text(par, 9, "muted"); return t end)
  p.midNote = note(p.list.content); p.midNote:SetPoint("TOPLEFT", 4, -4); W.Color(p.midNote, "muted")

  p.detLine = p:CreateTexture(nil, "ARTWORK"); p.detLine:SetWidth(1); p.detLine:SetColorTexture(c[1], c[2], c[3], 0.7)
  p.det = W.Scroll(p)
  local d = p.det.content
  p.dName = W.Text(d, 14, "text"); p.dName:SetPoint("TOPLEFT", 0, 0); p.dName:SetPoint("RIGHT", 0, 0); p.dName:SetWordWrap(false)
  p.dSub = W.Text(d, 10, "muted"); p.dSub:SetPoint("TOPLEFT", 0, -20); p.dSub:SetPoint("RIGHT", 0, 0); p.dSub:SetWordWrap(false)
  p.dHeads = W.Pool(d, function(par) return API.Section(par, "") end)
  p.dRows = W.Pool(d, kvRow)
  p.dNotes = W.Pool(d, note)
  p.dPick = W.Button(d, L.MK_BOOK_ADD, false, 20)
  p.dPick:SetScript("OnClick", function(self) if self.e then toggleSel(self.e) end end)

  -- selection
  p.selLine = p:CreateTexture(nil, "ARTWORK"); p.selLine:SetHeight(1); p.selLine:SetColorTexture(c[1], c[2], c[3], 0.7)
  p.sel = CreateFrame("Frame", nil, p)
  p.selHead = link(p.sel, "", "title"); p.selHead:SetPoint("TOPLEFT", 0, -6)
  p.selHead.act = function() B.selOpen = not B.selOpen; API.Refresh() end
  p.selInfo = W.Text(p.sel, 11, "muted"); p.selInfo:SetPoint("LEFT", p.selHead, "RIGHT", 10, 0); p.selInfo:SetWordWrap(false)
  p.sShop = link(p.sel, L.MK_BOOK_SHOP_SHORT, "muted"); p.sShop:SetPoint("TOPRIGHT", 0, -6)
  p.sShop.act = function() K.ShopSelection() end
  p.sPost = link(p.sel, L.MK_BOOK_POST_SHORT, "muted"); p.sPost:SetPoint("RIGHT", p.sShop, "LEFT", -14, 0)
  p.sPost.act = function() K.PostSelection() end
  p.sClear = link(p.sel, L.MK_BOOK_CLEAR, "muted"); p.sClear:SetPoint("RIGHT", p.sPost, "LEFT", -14, 0)
  p.sClear.act = function() B.sel = {}; API.Refresh() end
  p.selInfo:SetPoint("RIGHT", p.sClear, "LEFT", -10, 0)
  p.sRows = W.Pool(p.sel, function(par)
    local r = CreateFrame("Frame", nil, par); r:SetHeight(18)
    -- the amount can be typed (Enter or leaving the field takes it; 0 removes the line)
    r.n = W.Edit(r, 38, 16); r.n:SetPoint("LEFT", 0, 0); r.n:SetJustifyH("RIGHT")
    if r.n.SetNumeric then r.n:SetNumeric(true) end
    if r.n.SetMaxLetters then r.n:SetMaxLetters(4) end
    local function take(self)
      local s2 = r.key and B.sel[r.key]
      if not s2 then return end
      local v = tonumber(self:GetText())
      if v == nil then self:SetText(s2.n); return end
      if v <= 0 then B.sel[r.key] = nil else s2.n = math.floor(v) end
      API.Refresh()
    end
    r.n:SetScript("OnEnterPressed", function(self) take(self); self:ClearFocus() end)
    r.n:SetScript("OnEditFocusLost", take)
    r.del = W.IconButton(r, "close", 16, L.MK_BOOK_REMOVE); r.del:SetPoint("RIGHT", 0, 0)
    r.del:SetScript("OnClick", function(self) if self.act then self.act() end end)
    r.plus = link(r, "+", "title"); r.plus:SetPoint("RIGHT", r.del, "LEFT", -12, 0)
    r.minus = link(r, "−", "title"); r.minus:SetPoint("RIGHT", r.plus, "LEFT", -8, 0)
    r.a = W.Text(r, 11, "text"); r.a:SetPoint("LEFT", r.n, "RIGHT", 6, 0); r.a:SetPoint("RIGHT", r.minus, "LEFT", -8, 0); r.a:SetWordWrap(false)
    return r
  end)
  p.nRows = W.Pool(p.sel, kvRow)
end

---------------------------------------------------------------------------
-- data for the page
---------------------------------------------------------------------------
local function professions()
  local list = K.Overview()
  local have, out = {}, {}
  for _, x in ipairs(list) do have[x.prof] = x end
  local keys = {}
  for _, k in ipairs(K.PROF_KEYS) do keys[#keys + 1] = k end
  for _, x in ipairs(list) do local known = false; for _, k in ipairs(K.PROF_KEYS) do if k == x.prof then known = true end end; if not known then keys[#keys + 1] = x.prof end end
  for _, k in ipairs(keys) do
    local x = have[k]
    out[#out + 1] = { key = k, name = K.ProfName(k), n = x and x.n or 0, best = x and x.best or 0, gap = x == nil }
  end
  table.sort(out, function(a, b) if a.gap ~= b.gap then return not a.gap end; return a.name < b.name end)
  return out
end

local function matches(e, q)
  if K.EntryName(e):lower():find(q, 1, true) then return true end
  for _, m in ipairs(K.EntryMats(e) or {}) do
    if K.NameOf("i" .. m[1]):lower():find(q, 1, true) then return true end
  end
  return false
end

local function filterOK(e)
  if B.filter == "have" then return e.who ~= nil end
  if B.filter == "miss" then return e.who == nil end
  if B.filter == "buy" then return vendor(e) or K.AuctionOf(e) ~= nil end
  return true
end

local function dataLine()
  local s = K.Sources()
  local found = {}
  if s.atlas then found[#found + 1] = "AtlasLoot" end
  if s.questie then found[#found + 1] = "QuestieDB" end
  if s.rmAny then found[#found + 1] = "RecipeManager" end
  if s.auct then found[#found + 1] = "Auctionator" end
  local h = {}
  if not s.atlas and not s.questie and not s.rmAny then h[#h + 1] = L.MK_BOOK_NODATA
  else
    if not s.atlas then h[#h + 1] = L.MK_BOOK_NO_ATLAS end
    if not s.questie then h[#h + 1] = L.MK_BOOK_NO_QUESTIE end
    if not s.rmAny then h[#h + 1] = L.MK_BOOK_NO_RM elseif not s.rm then h[#h + 1] = L.MK_BOOK_RM_WAIT end
  end
  if not s.auct then h[#h + 1] = L.MK_BOOK_NO_AUCT end
  local text = L.MK_BOOK_DATA .. " " .. (#found > 0 and table.concat(found, ", ") or "–")
  return text, (#h > 0 and table.concat(h, "\n") or nil)
end

---------------------------------------------------------------------------
-- refresh
---------------------------------------------------------------------------
local function layout(p)
  local w, h = num(p:GetWidth(), 0), num(p:GetHeight(), 0)
  if w < 500 then w = 860 end
  if h < 300 then h = 520 end
  local selH = (B.selOpen and next(B.sel)) and 130 or 26
  local top = 32
  local bodyH = h - top - selH - 6
  p.nav:ClearAllPoints(); p.nav:SetPoint("TOPLEFT", 0, -top); p.nav:SetSize(170, bodyH)
  p.navLine:ClearAllPoints(); p.navLine:SetPoint("TOPLEFT", 178, -top); p.navLine:SetHeight(bodyH)
  p.mid:ClearAllPoints(); p.mid:SetPoint("TOPLEFT", 190, -top)
  p.selLine:ClearAllPoints(); p.selLine:SetPoint("BOTTOMLEFT", 0, selH); p.selLine:SetPoint("RIGHT", p, "RIGHT", 0, 0)
  p.sel:ClearAllPoints(); p.sel:SetPoint("BOTTOMLEFT", 0, 0); p.sel:SetSize(w, selH)
  return w, h, top, bodyH, selH
end

local function refreshNav(p, profs, bodyH)
  local y = 0
  local items = { { key = "over", name = L.MK_BOOK_OVERVIEW, meta = "" } }
  for _, x in ipairs(profs) do items[#items + 1] = { key = x.key, name = x.name, meta = x.gap and "–" or (x.n .. " · " .. x.best), gap = x.gap } end
  for i, it in ipairs(items) do
    local r = p.navRows:Get(i)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", p.navList.content, "RIGHT", 0, 0)
    r.name:SetText(it.gap and (REDHEX .. it.name .. "|r") or it.name)
    r.meta:SetText(it.meta)
    r:Mark(B.prof == it.key and not (p.query and #p.query >= 2))
    local key = it.key
    r.act = function() B.prof = key; B.cur = nil; p.query = ""; p.box:SetText(""); API.Refresh() end
    y = y + 22
  end
  p.navRows:HideFrom(#items + 1)
  p.navList:SetContentHeight(y)
  -- members who report, data sources
  local reporting, persons = {}, {}
  for char in pairs(K.Data().book) do if API.MemberInfo(char) then reporting[API.MainOf(char) or char] = true end end
  for _, key in ipairs(API.Members()) do persons[API.MainOf(key) or key] = true end
  local nr, np = 0, 0
  for _ in pairs(reporting) do nr = nr + 1 end
  for _ in pairs(persons) do np = np + 1 end
  np = math.max(np, nr)
  local text, tip = dataLine()
  p.data.t:SetText(text .. (tip and ("  " .. REDHEX .. "(?)|r") or ""))
  p.data.tip = tip
  p.data:ClearAllPoints(); p.data:SetPoint("BOTTOMLEFT", 8, 0); p.data:SetWidth(160)
  p.users:ClearAllPoints(); p.users:SetPoint("BOTTOMLEFT", p.data, "TOPLEFT", 0, 6); p.users:SetWidth(160)
  p.users:SetText(L.MK_BOOK_USERS:format(nr, np))
end

local function refreshOverview(p, profs, w, bodyH)
  -- the overview uses the middle and the right column
  p.det:Hide(); p.detLine:Hide()
  p.mid:SetSize(w - 190, bodyH)
  p.list:ClearAllPoints(); p.list:SetPoint("TOPLEFT", 0, -26); p.list:SetPoint("BOTTOMRIGHT", 0, 0)
  p.midHead:SetText(L.MK_BOOK_OVERVIEW); p.midMeta:Hide()
  for _, l in ipairs(p.filters) do l:Hide() end
  local c = p.list.content
  local y, ri, gi = 0, 0, 0
  local missing = {}
  for _, x in ipairs(profs) do if x.gap then missing[#missing + 1] = REDHEX .. x.name .. "|r" end end
  p.midNote:Show(); p.midNote:SetWidth(w - 200)
  W.Color(p.midNote, "text")
  p.midNote:SetText(L.MK_BOOK_COVER:format(#profs - #missing, #profs) .. (#missing > 0 and (" " .. L.MK_BOOK_COVER_MISS:format(table.concat(missing, ", "))) or ""))
  y = math.max(18, num(p.midNote:GetStringHeight(), 14)) + 14
  local rare = K.Rare()
  gi = gi + 1
  local g = p.groupLbl:Get(gi)
  g:ClearAllPoints(); g:SetPoint("TOPLEFT", 0, -y); g:SetText((L.MK_H_ONE .. " · " .. #rare):upper())
  y = y + 18
  local by, order = {}, {}
  for _, x in ipairs(rare) do
    -- the character that has the profession, not the main (5.12.): the twink is the one to ask
    local m = x.char
    if not by[m] then by[m] = {}; order[#order + 1] = m end
    table.insert(by[m], x)
  end
  table.sort(order, function(a, b) return #by[a] > #by[b] end)
  for _, m in ipairs(order) do
    ri = ri + 1
    local r = p.rows:Get(ri)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", c, "RIGHT", 0, 0)
    r.cb:Hide(); r.tok = nil
    local open = B.openRare[m]
    r.name:SetText((open and "−  " or "+  ") .. API.DisplayName(m))
    r.tag:SetText(""); r.sk:SetWidth(90); r.sk:SetText(L.MK_BOOK_N_RECIPES:format(#by[m]))
    r:Mark(false)
    local key = m
    r.act = function() B.openRare[key] = not B.openRare[key]; API.Refresh() end
    r.check = nil
    y = y + 18
    if open then
      for _, x in ipairs(by[m]) do
        ri = ri + 1
        local s = p.rows:Get(ri)
        s:ClearAllPoints(); s:SetPoint("TOPLEFT", 18, -y); s:SetPoint("RIGHT", c, "RIGHT", 0, 0)
        s.cb:Hide(); s.tok = x.tok
        s.name:SetText(x.name); s.tag:SetText(""); s.sk:SetWidth(120); s.sk:SetText(x.profName)
        s:Mark(false); s.act = nil; s.check = nil
        y = y + 18
      end
    end
  end
  if #rare == 0 then
    gi = gi + 1
    local t = p.groupLbl:Get(gi); t:ClearAllPoints(); t:SetPoint("TOPLEFT", 0, -y); t:SetText(L.MK_ALL_TWO); y = y + 18
  end
  p.rows:HideFrom(ri + 1); p.groupLbl:HideFrom(gi + 1)
  p.list:SetContentHeight(y + 6)
end

local function fillDetail(p, e, stock, dw)
  local y = 0
  local hi, ri, ni = 0, 0, 0
  local function head(text)
    hi = hi + 1
    local s = p.dHeads:Get(hi)
    s:ClearAllPoints(); s:SetPoint("TOPLEFT", 0, -y); s:SetText(text)
    if s.line then s.line:Show() end
    y = y + 22
  end
  local function row(a, b, lt, act, tok)
    ri = ri + 1
    local r = p.dRows:Get(ri)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetWidth(dw)
    r:Set(a, b, lt, act, tok)
    y = y + 18
  end
  local function text(t, color)
    ni = ni + 1
    local f = p.dNotes:Get(ni)
    f:ClearAllPoints(); f:SetPoint("TOPLEFT", 0, -y); f:SetWidth(dw)
    W.Color(f, color or "muted"); f:SetText(t)
    y = y + math.max(16, num(f:GetStringHeight(), 14) + 4)
  end
  if not e then
    p.dName:SetText(""); p.dSub:SetText(""); p.dPick:Hide()
    y = 0; text(L.MK_BOOK_PICK)
  else
    p.dName:SetText(qualityHex(e) .. K.EntryName(e) .. "|r")
    local sub = K.ProfName(e.bookProf or (B.prof ~= "over" and B.prof) or "")
    if e.skill then sub = sub .. " · " .. L.MK_BOOK_SKILL:format(e.skill) end
    if e.made and e.made > 1 then sub = sub .. " · " .. L.MK_BOOK_MADE:format(e.made) end
    p.dSub:SetText(sub)
    y = 40
    head(L.MK_MATS)
    local mats = K.EntryMats(e)
    if mats and #mats > 0 then
      for _, m in ipairs(mats) do
        local have = stock[m[1]] or 0
        row(m[2] .. "× " .. K.NameOf("i" .. m[1]), (have >= m[2] and GOODHEX or REDHEX) .. L.MK_IN_STOCK:format(have) .. "|r", nil, nil, m[1])
      end
    elseif mats then text(L.MK_NO_MATS)
    else
      local tok = K.EntryTok(e)
      local t = tok and K.MatsAsked(tok)
      if e.who and not (t and API.Now() - t >= 8) then text(L.MK_MATS_ASKED); API.Schedule("gemMkMatsWait", 9, API.Refresh)
      else text(L.MK_BOOK_MATS_NONE) end
    end
    y = y + 6
    head(L.MK_BOOK_IN_GUILD)
    if e.who then
      for i, w in ipairs(e.who) do
        if i > 8 then text(L.MK_AND_MORE:format(#e.who - 8)); break end
        local info = API.MemberInfo(w.char)
        local on = info and info.online
        row(API.DisplayName(w.char) .. "  " .. MUTEDHEX .. "· " .. (on and L.MK_ONLINE or L.MK_OFFLINE) .. " · " .. w.r .. "|r", nil, L.MK_WHISPER, function() whisper(w.char) end)
      end
    else
      text(L.MK_BOOK_NOBODY_SHORT, { 0.85, 0.54, 0.45 })
    end
    y = y + 6
    head(L.MK_BOOK_FROM_SHORT)
    local srcs = K.SourcesOf(e)
    if #srcs == 0 then text(e.who and L.MK_BOOK_FROM_GUILD or L.MK_SRC_UNKNOWN) end
    for _, x in ipairs(srcs) do
      local kind = L["MK_TAG_" .. x.kind:upper()] or x.kind
      row(MUTEDHEX .. kind .. ":|r " .. x.text .. ((x.extra and x.extra ~= "") and ("  " .. MUTEDHEX .. "· " .. x.extra .. "|r") or ""), nil, x.actLabel, x.act)
    end
    y = y + 10
    p.dPick:Show(); p.dPick.e = e
    W.SetLabel(p.dPick, B.sel[keyOf(e)] and L.MK_BOOK_ADDED or L.MK_BOOK_ADD)
    p.dPick:ClearAllPoints(); p.dPick:SetPoint("TOPLEFT", 0, -y)
    y = y + 28
  end
  p.dHeads:HideFrom(hi + 1); p.dRows:HideFrom(ri + 1); p.dNotes:HideFrom(ni + 1)
  -- a section's line is its own texture: hide it with the heading
  for i = hi + 1, #p.dHeads.items do local s = p.dHeads.items[i]; if s.line then s.line:Hide() end end
  p.det:SetContentHeight(y)
end

local function refreshSelection(p, stock, w, selH)
  local keys = {}
  for k in pairs(B.sel) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return K.EntryName(B.sel[a].e) < K.EntryName(B.sel[b].e) end)
  local total, items = {}, 0
  for _, k in ipairs(keys) do
    local x = B.sel[k]; items = items + x.n
    for _, m in ipairs(K.EntryMats(x.e) or {}) do total[m[1]] = (total[m[1]] or 0) + m[2] * x.n end
  end
  local ids, need = {}, {}
  for id in pairs(total) do ids[#ids + 1] = id end
  table.sort(ids, function(a, b) return K.NameOf("i" .. a) < K.NameOf("i" .. b) end)
  for _, id in ipairs(ids) do local miss = math.max(0, total[id] - (stock[id] or 0)); if miss > 0 then need[#need + 1] = { id, miss } end end
  local open = B.selOpen and #keys > 0
  p.selHead:SetLabel((open and "−  " or "+  ") .. L.MK_BOOK_SEL)
  if #keys == 0 then p.selInfo:SetText(L.MK_BOOK_SEL_EMPTY_SHORT)
  else
    local miss = #need == 0 and L.MK_BOOK_ALL_THERE or (#need == 1 and L.MK_BOOK_MISS1 or L.MK_BOOK_MISSN:format(#need))
    p.selInfo:SetText(L.MK_BOOK_SEL_INFO2:format(#keys, items, miss))
  end
  p.sClear:SetEnabled(#keys > 0); p.sPost:SetEnabled(#keys > 0)
  local s = K.Sources()
  p.sShop:SetEnabled(#need > 0 and s.auct)
  p.sShop.tip = not s.auct and L.MK_BOOK_NO_AUCT or nil
  local ri, ni = 0, 0
  if open then
    local y = 28
    for _, k in ipairs(keys) do
      if y > selH - 18 then break end
      ri = ri + 1
      local r = p.sRows:Get(ri)
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetWidth(300)
      local x = B.sel[k]
      r.key = k
      if not (r.n.HasFocus and r.n:HasFocus()) then r.n:SetText(x.n) end
      r.a:SetText("× " .. qualityHex(x.e) .. K.EntryName(x.e) .. "|r")
      local key = k
      r.del.act = function() B.sel[key] = nil; API.Refresh() end
      r.minus.act = function() local s2 = B.sel[key]; if s2 then s2.n = s2.n - 1; if s2.n <= 0 then B.sel[key] = nil end end; API.Refresh() end
      r.plus.act = function() local s2 = B.sel[key]; if s2 then s2.n = s2.n + 1 end; API.Refresh() end
      y = y + 18
    end
    local cw = math.floor((w - 330 - 20) / 2)
    for i, id in ipairs(ids) do
      local col, line = (i - 1) % 2, math.floor((i - 1) / 2)
      if 28 + line * 16 > selH - 16 then break end
      ni = ni + 1
      local r = p.nRows:Get(ni)
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", 330 + col * (cw + 20), -(28 + line * 16)); r:SetWidth(cw)
      local miss = math.max(0, total[id] - (stock[id] or 0))
      r:Set(total[id] .. "× " .. K.NameOf("i" .. id), miss > 0 and (REDHEX .. L.MK_BOOK_MISS_N:format(miss) .. "|r") or (GOODHEX .. L.MK_BOOK_THERE .. "|r"), nil, nil, id)
    end
  end
  p.sRows:HideFrom(ri + 1); p.nRows:HideFrom(ni + 1)
  B.need, B.keys = need, keys
end

function K.RefreshProfs(p)
  local w, h, top, bodyH, selH = layout(p)
  p.boxHint:SetShown((p.query or "") == "")
  local profs = professions()
  refreshNav(p, profs, bodyH)
  local stock = stockMap()
  local q = (p.query or ""):lower()
  p.midNote:Hide()
  if #q < 2 and B.prof == "over" then
    refreshOverview(p, profs, w, bodyH)
  else
    -- recipes: one profession, or the search over all of them
    p.mid:SetSize(300, bodyH)
    p.detLine:Show(); p.detLine:ClearAllPoints(); p.detLine:SetPoint("TOPLEFT", 502, -top); p.detLine:SetHeight(bodyH)
    p.det:Show(); p.det:ClearAllPoints(); p.det:SetPoint("TOPLEFT", 516, -top); p.det:SetSize(w - 516, bodyH)
    p.list:ClearAllPoints(); p.list:SetPoint("TOPLEFT", 0, -58); p.list:SetPoint("BOTTOMRIGHT", 0, 0)
    p.midMeta:Show()
    local groups = {}
    local ready = true
    local function onReady() API.Refresh() end
    if #q >= 2 then
      p.midHead:SetText(L.MK_H_RESULTS:format(p.query))
      p.midMeta:SetText(L.MK_BOOK_SEARCH_META)
      for _, x in ipairs(profs) do
        local book = K.BookOf(x.key, onReady)
        ready = ready and book.ready
        local g = { title = x.name, list = {} }
        for _, e in ipairs(book.list) do if filterOK(e) and matches(e, q) then e.bookProf = x.key; g.list[#g.list + 1] = e end end
        if #g.list > 0 then groups[#groups + 1] = g end
      end
    else
      local x
      for _, y in ipairs(profs) do if y.key == B.prof then x = y end end
      local book = K.BookOf(B.prof, onReady)
      ready = book.ready
      p.midHead:SetText(K.ProfName(B.prof))
      p.midMeta:SetText(x and not x.gap and (x.n == 1 and L.MK_BOOK_SUB1:format(x.best) or L.MK_BOOK_SUB:format(x.n, x.best)) or L.MK_BOOK_SUB0)
      local cnt = { all = 0, have = 0, miss = 0, buy = 0 }
      local have, miss = { title = L.MK_BOOK_G_HAVE, list = {} }, { title = L.MK_BOOK_G_MISS, list = {} }
      for _, e in ipairs(book.list) do
        cnt.all = cnt.all + 1
        if e.who then cnt.have = cnt.have + 1 else cnt.miss = cnt.miss + 1 end
        if vendor(e) or K.AuctionOf(e) then cnt.buy = cnt.buy + 1 end
        if filterOK(e) then e.bookProf = B.prof; table.insert(e.who and have.list or miss.list, e) end
      end
      if #have.list > 0 then groups[#groups + 1] = have end
      if #miss.list > 0 then groups[#groups + 1] = miss end
      local LBL = { all = L.MK_F_ALL, have = L.MK_F_GUILD, miss = L.MK_F_MISS, buy = L.MK_F_BUY }
      local fx = 0
      for _, l in ipairs(p.filters) do
        l:Show(); l:SetLabel(LBL[l.key] .. " " .. cnt[l.key])
        W.Color(l.t, B.filter == l.key and "title" or "muted")
        l:ClearAllPoints(); l:SetPoint("TOPLEFT", fx, -36); fx = fx + num(l:GetWidth(), 40) + 12
      end
    end
    if #q >= 2 then for _, l in ipairs(p.filters) do l:Hide() end; p.list:ClearAllPoints(); p.list:SetPoint("TOPLEFT", 0, -38); p.list:SetPoint("BOTTOMRIGHT", 0, 0) end
    local c = p.list.content
    local y, ri, gi = 0, 0, 0
    local found = false
    for _, g in ipairs(groups) do
      table.sort(g.list, function(a, b)
        local sa, sb = a.skill or 0, b.skill or 0
        if sa ~= sb then return sa < sb end
        return K.EntryName(a) < K.EntryName(b)
      end)
      gi = gi + 1
      local t = p.groupLbl:Get(gi)
      t:ClearAllPoints(); t:SetPoint("TOPLEFT", 4, -(y + 4)); t:SetText((g.title .. " · " .. #g.list):upper())
      y = y + 18
      for i, e in ipairs(g.list) do
        if ri >= 300 then break end
        ri = ri + 1
        local r = p.rows:Get(ri)
        r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", c, "RIGHT", 0, 0)
        r.cb:Show()
        local key = keyOf(e)
        r.cb.mark:SetShown(B.sel[key] ~= nil)
        r.name:SetText(qualityHex(e) .. K.EntryName(e) .. "|r")
        local tags = {}
        if vendor(e) then tags[#tags + 1] = L.MK_TAGS_VENDOR end
        if K.AuctionOf(e) then tags[#tags + 1] = L.MK_TAG_AH end
        r.tag:SetText(table.concat(tags, " "))
        r.sk:SetWidth(26); r.sk:SetText(e.skill or "")
        r.tok = K.EntryTok(e)
        r:Mark(B.cur == e); if B.cur == e then found = true end
        r.act = function() B.cur = e; API.Refresh() end
        r.check = function() toggleSel(e) end
        y = y + 18
      end
      y = y + 4
    end
    p.rows:HideFrom(ri + 1); p.groupLbl:HideFrom(gi + 1)
    if ri == 0 then
      p.midNote:Show(); p.midNote:SetWidth(290); W.Color(p.midNote, "muted")
      p.midNote:SetText(not ready and L.MK_BOOK_LOADING or (#q >= 2 and L.MK_NOBODY or L.MK_BOOK_EMPTY))
      y = 30
    end
    p.list:SetContentHeight(y + 6)
    if not found then B.cur = nil end
    fillDetail(p, B.cur, stock, w - 520)
  end
  refreshSelection(p, stock, w, selH)
end

---------------------------------------------------------------------------
-- selection: guild chat and Auctionator
---------------------------------------------------------------------------
function K.PostSelection()
  if not B.keys or #B.keys == 0 then return end
  local parts = {}
  for _, k in ipairs(B.keys) do local x = B.sel[k]; parts[#parts + 1] = x.n .. "× " .. K.EntryName(x.e) end
  local miss = {}
  for _, m in ipairs(B.need or {}) do miss[#miss + 1] = m[2] .. "× " .. K.NameOf("i" .. m[1]) end
  local lines = {}
  local function push(prefix, list)
    local cur = prefix
    for _, s in ipairs(list) do
      if #cur + #s + 2 > 240 then lines[#lines + 1] = cur; cur = "… " .. s
      else cur = (cur == prefix) and (cur .. s) or (cur .. ", " .. s) end
    end
    lines[#lines + 1] = cur
  end
  push(L.MK_BOOK_POST_WANT, parts)
  if #miss > 0 then push(L.MK_BOOK_POST_MISS, miss) end
  for i, l in ipairs(lines) do
    if i > 4 then break end
    if SendChatMessage then pcall(SendChatMessage, l, "GUILD") end
  end
end

function K.ShopSelection()
  if not B.need or #B.need == 0 then return end
  local name = L.MK_BOOK_SHOP_NAME:format(B.prof ~= "over" and K.ProfName(B.prof) or L.MK_MOD)
  local ok = K.ShoppingList(name, B.need)
  API.Print(ok and L.MK_BOOK_SHOP_DONE:format(name) or L.MK_BOOK_NO_AUCT)
end
