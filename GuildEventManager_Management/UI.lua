local ADDON, M = ...
-- Sidebar entry "Management": members (activity and files), promotions, my details
local API = M.API
if not API then return end
local L, W, MOD, DAY = M.L, API.Widgets, M.MOD, M.DAY

local function fmtDate(ts) return ts and date("%d.%m.%Y", ts) or "" end
local function parseDate(s)
  local d, m, y = tostring(s or ""):match("^%s*(%d+)%.(%d+)%.(%d+)%s*$")
  d, m, y = tonumber(d), tonumber(m), tonumber(y)
  if not d then return nil end
  if y < 100 then y = y + 2000 end
  if m < 1 or m > 12 or d < 1 or d > 31 then return nil end
  return time({ year = y, month = m, day = d, hour = 12 })
end
M.FmtDate, M.ParseDate = fmtDate, parseDate

local function offText(r)
  if r.online then return "|cff6fbf73" .. L.MG_ONLINE .. "|r" end
  if not r.off then return "–" end
  if r.off == 0 then return L.MG_TODAY end
  local t = L.MG_DAYS:format(r.off)
  if r.off >= 30 then return "|cffff805c" .. t .. "|r" elseif r.off >= 14 then return "|cfff0b45a" .. t .. "|r" end
  return t
end

local function joinedText(f)
  if not f then return "–" end
  if f.joined then
    local s = fmtDate(f.joined)
    if f.trial and f.trial > API.Now() then s = s .. "  |cfff0b45a" .. L.MG_TRIAL_UNTIL:format(fmtDate(f.trial)) .. "|r" end
    return s
  end
  return f.before and ("|cff9a8f80" .. L.MG_BEFORE .. "|r") or "–"
end

---------------------------------------------------------------------------
-- Tab "Members": activity list (everybody), file (leadership)
---------------------------------------------------------------------------
local COLS = { { "name", 150 }, { "rank", 110 }, { "off", 80 }, { "events", 60 }, { "raids", 55 }, { "gp", 60 }, { "joined", 190 } }

local function row(parent)
  local th = API.Theme()
  local r = CreateFrame("Button", nil, parent, "BackdropTemplate")
  r:SetHeight(20)
  W.Paint(r, { th.panel[1], th.panel[2], th.panel[3], 0.35 }, nil)
  r.cells = {}
  local x = 4
  for i, c in ipairs(COLS) do
    local t = W.Text(r, 11, i == 1 and "title" or "text")
    t:SetPoint("LEFT", x, 0); t:SetWidth(c[2] - 6); t:SetWordWrap(false); t:SetJustifyH(i >= 4 and i <= 6 and "RIGHT" or "LEFT")
    r.cells[c[1]] = t
    x = x + c[2]
  end
  r:SetScript("OnClick", function(self) if self.onPick then self.onPick(self.key) end end)
  return r
end

local function buildMembers(p)
  p.head = API.Section(p, L.MG_P_MEMBERS); p.head:SetPoint("TOPLEFT", 0, -4)
  p.hint = W.Text(p, 10, "muted"); p.hint:SetPoint("TOPLEFT", 0, -26); p.hint:SetPoint("RIGHT", 0, 0)
  p.sort = "name"
  p.hdr = CreateFrame("Frame", nil, p); p.hdr:SetHeight(18); p.hdr:SetPoint("TOPLEFT", 0, -44); p.hdr:SetPoint("RIGHT", 0, 0)
  local x = 4
  for _, c in ipairs(COLS) do
    local b = CreateFrame("Button", nil, p.hdr)
    b:SetSize(c[2], 18); b:SetPoint("LEFT", x, 0)
    b.t = W.Text(b, 10, "muted"); b.t:SetPoint("LEFT", 0, 0); b.t:SetText(L["MG_COL_" .. c[1]:upper()])
    if c[1] == "joined" then p.joinedHdr = b.t end
    b:SetScript("OnClick", function() p.sort = c[1]; API.Refresh() end)
    x = x + c[2]
  end
  p.scroll = W.Scroll(p)
  p.scroll:SetPoint("TOPLEFT", 0, -64); p.scroll:SetPoint("BOTTOMRIGHT", 0, 150)
  p.rows = W.Pool(p.scroll.content, row)
  -- the file of the picked member (leadership)
  p.file = (GuildEventManagerAPI.core.UI.Paper or function(x) return x end)(W.Box(p, 10, 140, "panel2"))
  p.file:SetPoint("BOTTOMLEFT", 0, 0); p.file:SetPoint("BOTTOMRIGHT", 0, 0)
  local fb = p.file
  fb.title = W.Text(fb, 12, "title"); fb.title:SetPoint("TOPLEFT", 10, -8)
  fb.selfInfo = W.Text(fb, 10, "muted"); fb.selfInfo:SetPoint("TOPLEFT", fb.title, "BOTTOMLEFT", 0, -4); fb.selfInfo:SetPoint("RIGHT", -10, 0)
  local function lab(text, x, y) local t = W.Text(fb, 10, "muted"); t:SetPoint("TOPLEFT", x, y); t:SetText(text); return t end
  lab(L.MG_F_JOINED, 10, -46); fb.joined = W.Edit(fb, 100, 20); fb.joined:SetPoint("TOPLEFT", 10, -60)
  lab(L.MG_F_TRIAL, 120, -46); fb.trial = W.Edit(fb, 100, 20); fb.trial:SetPoint("TOPLEFT", 120, -60)
  lab(L.MG_F_BY, 230, -46); fb.by = W.Edit(fb, 140, 20); fb.by:SetPoint("TOPLEFT", 230, -60)
  lab(L.MG_F_NOTE, 10, -86); fb.note = W.Edit(fb, 360, 20); fb.note:SetPoint("TOPLEFT", 10, -100); fb.note:SetMaxLetters(300)
  fb.save = W.Button(fb, L.MG_SAVE, true, 22); fb.save:SetWidth(100); fb.save:SetPoint("BOTTOMRIGHT", -10, 10)
  fb.guild = W.Button(fb, L.MG_IN_GUILD, false, 22); fb.guild:SetWidth(150); fb.guild:SetPoint("RIGHT", fb.save, "LEFT", -8, 0)
  fb.guild:SetScript("OnClick", function() if p.pick then API.OpenInGuild(p.pick) end end)
  fb.save:SetScript("OnClick", function()
    if not p.pick then return end
    local j, t = parseDate(fb.joined:GetText()), parseDate(fb.trial:GetText())
    if (fb.joined:GetText() ~= "" and not j) or (fb.trial:GetText() ~= "" and not t) then API.Print(L.MG_BAD_DATE); return end
    M.EditFile(p.pick, function(r)
      r.joined = j; if j then r.before = nil end
      r.trial = t
      local by = fb.by:GetText(); r.by = by ~= "" and (API.MemberKey(by) or by) or nil
      r.note = fb.note:GetText()
    end)
  end)
  p.onPick = function(key)
    p.pick = key
    local f = M.File(key) or {}
    fb.joined:SetText(fmtDate(f.joined)); fb.trial:SetText(fmtDate(f.trial))
    fb.by:SetText(f.by and API.DisplayName(f.by) or ""); fb.note:SetText(f.note or "")
    API.Refresh()
  end
end

local SORT = {
  name = function(a, b) return a.name < b.name end,
  rank = function(a, b) return (a.rankIndex or 99) < (b.rankIndex or 99) end,
  off = function(a, b) return (a.online and -1 or a.off or 9999) > (b.online and -1 or b.off or 9999) end,
  events = function(a, b) return a.events > b.events end,
  raids = function(a, b) return a.raids > b.raids end,
  gp = function(a, b) return a.gp > b.gp end,
  joined = function(a, b) return ((a.file and a.file.joined) or 0) > ((b.file and b.file.joined) or 0) end,
}

local function refreshMembers(p)
  local lead = M.IsLead()
  p.hint:SetText(lead and L.MG_P_MEMBERS_HINT_LEAD or L.MG_P_MEMBERS_HINT)
  if p.joinedHdr then p.joinedHdr:SetText(lead and L.MG_COL_JOINED or L.MG_COL_SELF) end
  local list = M.Activity()
  local cmp = SORT[p.sort] or SORT.name
  table.sort(list, function(a, b) if cmp(a, b) ~= cmp(b, a) then return cmp(a, b) end return a.name < b.name end)
  local y = 0
  for i, r in ipairs(list) do
    local w = p.rows:Get(i)
    w:ClearAllPoints(); w:SetPoint("TOPLEFT", 0, -y); w:SetPoint("RIGHT", p.scroll.content, "RIGHT", 0, 0)
    w.key, w.onPick = r.key, lead and p.onPick or nil
    local nm = r.name
    if r.key == p.pick then nm = "|cffd4af37» " .. nm .. "|r" end
    w.cells.name:SetText(nm)
    w.cells.rank:SetText(r.rank or "–")
    w.cells.off:SetText(offText(r))
    w.cells.events:SetText(r.events); w.cells.raids:SetText(r.raids); w.cells.gp:SetText(r.gp)
    if lead then w.cells.joined:SetText(joinedText(r.file))
    else
      local s = r.self
      w.cells.joined:SetText(s and table.concat({ s.role or "", s.days or "", s.discord or "" }, "  "):gsub("^%s+", "") or "")
    end
    y = y + 22
  end
  p.rows:HideFrom(#list + 1)
  p.scroll:SetContentHeight(y)
  local fb = p.file
  fb:SetShown(lead and p.pick ~= nil)
  if lead and p.pick then
    fb.title:SetText(L.MG_FILE_OF:format(API.DisplayName(p.pick)))
    local s = M.Self(p.pick)
    local parts = {}
    for _, k in ipairs({ "role", "days", "times", "discord" }) do if s and s[k] then parts[#parts + 1] = L["MG_S_" .. k:upper()] .. ": " .. s[k] end end
    local f = M.File(p.pick)
    if f and f.who then parts[#parts + 1] = L.MG_LAST_EDIT:format(API.DisplayName(f.who), fmtDate(f.v)) end
    fb.selfInfo:SetText(#parts > 0 and table.concat(parts, "  ·  ") or L.MG_NO_SELF)
  end
end

---------------------------------------------------------------------------
-- Tab "Promotions": rules (guild master), suggestions (leadership)
---------------------------------------------------------------------------
local function rankOptions()
  local out = {}
  for i, n in pairs(API.RankNames()) do out[#out + 1] = { i, n } end
  table.sort(out, function(a, b) return a[1] < b[1] end)
  return out
end

local function buildPromote(p)
  p.head = API.Section(p, L.MG_P_RULES); p.head:SetPoint("TOPLEFT", 0, -4)
  p.hint = W.Text(p, 10, "muted"); p.hint:SetPoint("TOPLEFT", 0, -26); p.hint:SetPoint("RIGHT", 0, 0); p.hint:SetText(L.MG_P_RULES_HINT)
  p.rules = {}
  for i = 1, 3 do
    local r = CreateFrame("Frame", nil, p); r:SetHeight(26); r:SetPoint("TOPLEFT", 0, -44 - (i - 1) * 30); r:SetPoint("RIGHT", 0, 0)
    r.draft = {}
    r.from = W.Dropdown(r, 120, rankOptions, function() return r.draft.from end, function(v) r.draft.from = v; r.dirty = true end); r.from:SetPoint("LEFT", 0, 0)
    r.arrow = W.Text(r, 12, "text"); r.arrow:SetPoint("LEFT", r.from, "RIGHT", 6, 0); r.arrow:SetText("»")
    r.to = W.Dropdown(r, 120, rankOptions, function() return r.draft.to end, function(v) r.draft.to = v; r.dirty = true end); r.to:SetPoint("LEFT", r.arrow, "RIGHT", 6, 0)
    r.dl = W.Text(r, 10, "muted"); r.dl:SetPoint("LEFT", r.to, "RIGHT", 10, 0); r.dl:SetText(L.MG_R_DAYS)
    r.days = W.Edit(r, 40, 20); r.days:SetNumeric(true); r.days:SetPoint("LEFT", r.dl, "RIGHT", 4, 0)
    r.el = W.Text(r, 10, "muted"); r.el:SetPoint("LEFT", r.days, "RIGHT", 10, 0); r.el:SetText(L.MG_R_EVENTS)
    r.events = W.Edit(r, 40, 20); r.events:SetNumeric(true); r.events:SetPoint("LEFT", r.el, "RIGHT", 4, 0)
    r.trial = W.Check(r, L.MG_R_TRIAL, function(_, on) r.draft.trial = on or nil; r.dirty = true end); r.trial:SetPoint("LEFT", r.events, "RIGHT", 10, 0)
    r.save = W.Button(r, L.MG_SAVE, false, 20); r.save:SetWidth(80); r.save:SetPoint("RIGHT", 0, 0)
    for _, e in ipairs({ r.days, r.events }) do e:SetScript("OnTextChanged", function(_, user) if user then r.dirty = true end end) end
    r.save:SetScript("OnClick", function()
      r.dirty = nil
      local d = r.draft
      if d.from == nil or d.to == nil then M.SetRule(i, nil); return end
      M.SetRule(i, { from = d.from, to = d.to, days = tonumber(r.days:GetText()) or 0, events = tonumber(r.events:GetText()) or 0, trial = d.trial or nil })
    end)
    p.rules[i] = r
  end
  p.sug = API.Section(p, L.MG_P_SUGG); p.sug:SetPoint("TOPLEFT", 0, -140)
  p.scroll = W.Scroll(p); p.scroll:SetPoint("TOPLEFT", 0, -164); p.scroll:SetPoint("BOTTOMRIGHT", 0, 0)
  p.rows = W.Pool(p.scroll.content, function(parent)
    local r = CreateFrame("Frame", nil, parent); r:SetHeight(24)
    r.text = W.Text(r, 11, "text"); r.text:SetPoint("LEFT", 4, 0)
    r.btn = W.Button(r, L.MG_IN_GUILD, true, 20); r.btn:SetWidth(150); r.btn:SetPoint("RIGHT", 0, 0)
    r.btn:SetScript("OnClick", function(self) if self.key then API.OpenInGuild(self.key) end end)
    r.text:SetPoint("RIGHT", r.btn, "LEFT", -8, 0); r.text:SetWordWrap(false)
    return r
  end)
  p.none = W.Text(p.scroll.content, 11, "muted"); p.none:SetPoint("TOPLEFT", 4, -4)
end

local function refreshPromote(p)
  local gm, lead = API.IsGuildMaster(), M.IsLead()
  local rules = M.Rules()
  local names = API.RankNames()
  for i, r in ipairs(p.rules) do
    local rule = rules[i]
    if not r.dirty then
      r.draft = rule and { from = tonumber(rule.from), to = tonumber(rule.to), trial = rule.trial } or {}
      r.days:SetText(rule and tostring(rule.days or 0) or ""); r.events:SetText(rule and tostring(rule.events or 0) or "")
      r.trial:SetChecked(rule and rule.trial or false)
    end
    if r.from.Refresh then r.from:Refresh() end
    if r.to.Refresh then r.to:Refresh() end
    r:SetShown(gm or rule ~= nil)
    r.save:SetShown(gm)
  end
  local list = lead and M.Suggestions() or {}
  local y = 0
  for i, x in ipairs(list) do
    local w = p.rows:Get(i)
    w:ClearAllPoints(); w:SetPoint("TOPLEFT", 0, -y); w:SetPoint("RIGHT", p.scroll.content, "RIGHT", 0, 0)
    w.text:SetText(L.MG_SUGG_ROW:format(x.row.name, names[tonumber(x.rule.from)] or "?", names[tonumber(x.rule.to)] or "?", x.row.events, x.days >= 9999 and L.MG_BEFORE or x.days))
    w.btn.key = x.row.key
    y = y + 26
  end
  p.rows:HideFrom(#list + 1)
  p.none:SetShown(#list == 0)
  p.none:SetText(lead and (#rules == 0 and L.MG_SUGG_NORULES or L.MG_SUGG_NONE) or L.MG_ONLY_LEAD)
  p.scroll:SetContentHeight(math.max(y, 24))
end

---------------------------------------------------------------------------
-- Tab "My details" (every member, visible to the guild)
---------------------------------------------------------------------------
local SELF_FIELDS = { { "role", 200 }, { "days", 300 }, { "times", 300 }, { "discord", 200 } }

local function buildMe(p)
  p.head = API.Section(p, L.MG_P_ME); p.head:SetPoint("TOPLEFT", 0, -4)
  p.hint = W.Text(p, 10, "muted"); p.hint:SetPoint("TOPLEFT", 0, -26); p.hint:SetPoint("RIGHT", 0, 0); p.hint:SetText(L.MG_P_ME_HINT)
  p.edits = {}
  for i, f in ipairs(SELF_FIELDS) do
    local t = W.Text(p, 11, "text"); t:SetPoint("TOPLEFT", 4, -56 - (i - 1) * 32); t:SetText(L["MG_S_" .. f[1]:upper()])
    local e = W.Edit(p, f[2], 22); e:SetPoint("TOPLEFT", 160, -52 - (i - 1) * 32)
    local ex = W.Text(p, 10, "muted"); ex:SetPoint("LEFT", e, "RIGHT", 8, 0); ex:SetText(L["MG_S_" .. f[1]:upper() .. "_EX"])
    p.edits[f[1]] = e
  end
  p.save = W.Button(p, L.MG_SAVE, true, 22); p.save:SetWidth(120); p.save:SetPoint("TOPLEFT", 160, -56 - #SELF_FIELDS * 32)
  p.save:SetScript("OnClick", function()
    M.SetSelf(function(r) for k, e in pairs(p.edits) do r[k] = e:GetText() end end)
    API.Print(L.MG_SAVED)
  end)
  p.loaded = false
end

local function refreshMe(p)
  if p.loaded then return end
  local s = M.Self(API.PlayerKey()) or {}
  for k, e in pairs(p.edits) do e:SetText(s[k] or "") end
  p.loaded = true
end

API.AddModule(MOD, {
  label = function() return L.MG_MOD end,
  icon = "Interface\\Icons\\INV_Misc_Book_11",
  category = "module",
  order = 20,
  badge = function()
    if not M.IsLead() then return nil end
    if #M.Rules() == 0 then return nil end      -- 1.1.2: no rules, no promotions (and no pass over the members)
    local n = #M.Suggestions()
    return n > 0 and tostring(n) or nil
  end,
  tabs = {
    { id = "mg_members", label = function() return L.MG_TAB_MEMBERS end, build = buildMembers, refresh = refreshMembers },
    { id = "mg_promote", label = function() return L.MG_TAB_PROMOTE end, build = buildPromote, refresh = refreshPromote },
    { id = "mg_me", label = function() return L.MG_TAB_ME end, build = buildMe, refresh = refreshMe },
  },
})

API.AddHelp("mg_members", function() return L.MG_HELP_T1, L.MG_HELP_X1 end)
API.AddHelp("mg_promote", function() return L.MG_HELP_T2, L.MG_HELP_X2 end)
API.AddHelp("mg_me", function() return L.MG_HELP_T3, L.MG_HELP_X3 end)
