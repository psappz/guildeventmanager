local ADDON, R = ...
-- Raid vs raid (beta): the small window in the raid and the "Race" tab.
local core = R.core
if not core then return end
local API = GuildEventManagerAPI
local U, G, T, W, UI, E = core.U, core.Guild, core.Theme, core.W, core.UI, core.Events
local L = R.L
local RC = R.Race
if not RC then return end

local MUTED, GOOD, BAD = "ff9a8f80", "ff6cc47a", "ffe89a3c"

local function mmss(s)
  s = math.max(0, math.floor(tonumber(s) or 0))
  if s >= 3600 then return ("%d:%02d:%02d"):format(math.floor(s / 3600), math.floor(s / 60) % 60, s % 60) end
  return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end
RC.MMSS = mmss
local function k(v)
  if not v then return "–" end
  local s = v >= 1000 and ("%.1f k"):format(v / 1000) or tostring(math.floor(v + 0.5))
  if GetLocale and GetLocale() == "deDE" then s = s:gsub("%.", ",") end
  return s
end
RC.K = k
local function delta(d)
  if not d then return U.Color(MUTED, "–") end
  if d <= 0 then return U.Color(GOOD, L.RACE_AHEAD:format(mmss(-d))) end
  return U.Color(BAD, L.RACE_BEHIND:format(mmss(d)))
end
RC.DeltaText = delta
local function tplOf(e) return e and R.TemplateOf(e) end

---------------------------------------------------------------------------
-- Overlay
---------------------------------------------------------------------------
local O = {}
local ROWS, STATS = 4, 5
local function build()
  if O.win then return O.win end
  local win = API.FloatingWindow("race", { title = L.RACE_TITLE, width = 330, height = 120, point = { "TOPRIGHT", -240, -180 },
    onClose = function() O.closedFor = O.eid end })
  O.win = win
  local c = win.content
  O.status = W.Text(c, 11, "text"); O.status:SetPoint("TOPLEFT", 0, 0); O.status:SetPoint("RIGHT", -70, 0); O.status:SetJustifyH("LEFT"); O.status:SetWordWrap(false)
  O.clock = W.Text(c, 14, "title"); O.clock:SetPoint("TOPRIGHT", 0, 1)
  O.rows = {}
  for i = 1, ROWS do
    local r = CreateFrame("Frame", nil, c)
    r:SetHeight(15)
    r:SetPoint("TOPLEFT", 0, -18 - (i - 1) * 16); r:SetPoint("RIGHT", 0, 0)
    r.sq = r:CreateTexture(nil, "OVERLAY"); r.sq:SetSize(8, 8); r.sq:SetPoint("LEFT", 0, 0)
    r.l = W.Text(r, 11, "text"); r.l:SetPoint("LEFT", 13, 0); r.l:SetPoint("RIGHT", -90, 0); r.l:SetJustifyH("LEFT"); r.l:SetWordWrap(false)
    r.r = W.Text(r, 11, "text"); r.r:SetPoint("RIGHT", 0, 0); r.r:SetJustifyH("RIGHT")
    O.rows[i] = r
  end
  O.sep = c:CreateTexture(nil, "ARTWORK"); O.sep:SetHeight(1); O.sep:SetColorTexture(1, 1, 1, 0.12)
  O.st = {}
  for i = 0, STATS do
    local r = CreateFrame("Frame", nil, c)
    r:SetHeight(14)
    r.l = W.Text(r, 10, i == 0 and "muted" or "muted"); r.l:SetPoint("LEFT", 0, 0); r.l:SetWidth(128); r.l:SetJustifyH("LEFT"); r.l:SetWordWrap(false)
    r.a = W.Text(r, 10, "text"); r.a:SetPoint("LEFT", 130, 0); r.a:SetWidth(90); r.a:SetJustifyH("LEFT"); r.a:SetWordWrap(false)
    r.b = W.Text(r, 10, "text"); r.b:SetPoint("LEFT", 222, 0); r.b:SetWidth(90); r.b:SetJustifyH("LEFT"); r.b:SetWordWrap(false)
    O.st[i] = r
  end
  return win
end

local function setSq(r, hex)
  local n = tonumber(hex:sub(3), 16) or 0xffffff
  r.sq:SetColorTexture(math.floor(n / 65536) / 255, (math.floor(n / 256) % 256) / 255, (n % 256) / 255, 1)
end

-- the rival shown in the statistics: most bosses, then fastest
local function mainRival(rivals)
  local best
  for _, x in ipairs(rivals) do
    if x.run and x.run.s then
      local nb, bb = RC.Killed(x.run), best and RC.Killed(best.run) or -1
      if nb > bb then best = x end
    end
  end
  return best
end

local function statRows(mine, other, myNick, otherNick)
  local a, b = RC.Stats(mine), RC.Stats(other)
  local function cmp(x, y) if not x or not y then return x and "a" or (y and "b" or nil) end return x >= y and "a" or "b" end
  -- the boss as the n-th kill of that raid
  local function boss(run, key)
    if not (run and key and run.b[key]) then return "" end
    local k, n = run.b[key].k or 0, 0
    for _, x in pairs(run.b) do if (x.k or 0) <= k then n = n + 1 end end
    return " (" .. n .. ")"
  end
  local rows = {
    { L.RACE_S_BEST, a.bestDps and (k(a.bestDps) .. boss(mine, a.bestBoss)), b.bestDps and (k(b.bestDps) .. boss(other, b.bestBoss)), cmp(a.bestDps, b.bestDps) },
    { L.RACE_S_LAST, k(a.lastDps), k(b.lastDps), cmp(a.lastDps, b.lastDps) },
    { L.RACE_S_ALL, k(a.allDps), k(b.allDps), cmp(a.allDps, b.allDps) },
    { L.RACE_S_TOP1, a.topOne and (a.topOne[1] .. " " .. k(a.topOne[2])), b.topOne and (b.topOne[1] .. " " .. k(b.topOne[2])), cmp(a.topOne and a.topOne[2], b.topOne and b.topOne[2]) },
    { L.RACE_S_TOPALL, a.topAll and (a.topAll[1] .. " " .. k(a.topAll[2])), b.topAll and (b.topAll[1] .. " " .. k(b.topAll[2])), cmp(a.topAll and a.topAll[2], b.topAll and b.topAll[2]) },
  }
  return rows
end

local ticker
local function clockText()
  local e = O.eid and E.Get(O.eid)
  if not e then return "" end
  local enc = RC.cur.enc
  if enc then return mmss(GetTime() - (enc.gt or GetTime())) end
  local run = RC.Run(e.id, RC.WeekStart(e.start))
  if run and run.s then return mmss((run.fin or U.Now()) - run.s) end
  return "0:00"
end
local function tick() if O.win and O.win:IsShown() then O.clock:SetText(clockText()); O.status:SetText(O.statusText and O.statusText() or "") end end

function RC.UpdateOverlay()
  local opt = RC.Opt()
  local e = RC.MyEvent()
  local show = opt.overlay and e ~= nil
  local rivals = e and RC.Rivals(e) or {}
  local t = tplOf(e)
  local ghost
  if show and t then
    local any = false
    for _, x in ipairs(rivals) do if x.run and x.run.s or x.e then any = true end end
    ghost = RC.Ghost(e)
    if not any and not ghost then show = false end
  end
  if show and O.closedFor == e.id then show = false end
  if not show then
    if O.win then O.win:Hide() end
    if ticker then ticker:Cancel(); ticker = nil end
    return
  end
  local win = build()
  O.eid = e.id
  local ws = RC.WeekStart(e.start)
  local mine = RC.Run(e.id, ws)
  local nick = RC.Nick(e)
  win:SetTitle(R.TplName(t):gsub("%s*%(%d+%)", "") .. " · " .. U.Color(RC.ColorOf(e), nick) .. "  " .. U.Color(MUTED, L.RACE_BETA))
  local nb = #t.bosses
  O.statusText = function()
    local enc = RC.cur.enc
    if enc then return L.RACE_O_FIGHT:format(enc.name, mine and mine.tr[enc.key] or 1) end
    return L.RACE_O_RAID:format(mine and RC.Killed(mine) or 0, nb)
  end
  -- rows: own raid first, then the rivals (or last week's best)
  local list = { { nick = nick, color = RC.ColorOf(e), run = mine, me = true } }
  for _, x in ipairs(rivals) do list[#list + 1] = x end
  if #list == 1 and ghost then list[2] = { nick = (ghost.nick or "?") .. " · " .. L.RACE_LASTWEEK, color = MUTED, run = ghost } end
  local n = 0
  for i, x in ipairs(list) do
    if i > ROWS then break end
    n = i
    local r = O.rows[i]
    r:Show(); setSq(r, x.color)
    local got = x.run and RC.Killed(x.run) or 0
    local state
    if not (x.run and x.run.s) then state = x.e and L.RACE_PLANNED:format(RC.Day(x.e.start or 0)) or "–"
    elseif x.run.fin then state = L.RACE_DONE:format(mmss(x.run.fin - x.run.s))
    else state = (x.live and L.RACE_LIVE or "") .. got .. "/" .. nb end
    r.l:SetText((x.me and U.Color("ffffffff", x.nick) or x.nick) .. "  " .. U.Color(MUTED, state))
    r.r:SetText(x.me and "" or delta(RC.Delta(mine, x.run)))
  end
  for i = n + 1, ROWS do O.rows[i]:Hide() end
  local y = -18 - n * 16 - 4
  local rival = mainRival(rivals) or (ghost and { run = ghost, nick = ghost.nick or "?" })
  local compact = opt.compact or not rival
  O.sep:SetShown(not compact)
  for i = 0, STATS do O.st[i]:SetShown(not compact) end
  local h = 28 + 18 + n * 16 + 8
  if not compact then
    O.sep:ClearAllPoints(); O.sep:SetPoint("TOPLEFT", 0, y); O.sep:SetPoint("RIGHT", 0, 0)
    local rows = statRows(mine, rival.run, nick, rival.nick)
    O.st[0].l:SetText(""); O.st[0].a:SetText(U.Color(RC.ColorOf(e), nick)); O.st[0].b:SetText(U.Color(rival.color or MUTED, rival.nick))
    for i = 0, STATS do
      local r = O.st[i]
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, y - 4 - i * 15); r:SetPoint("RIGHT", 0, 0)
      if i > 0 then
        local x = rows[i]
        r.l:SetText(x[1])
        r.a:SetText(x[4] == "a" and U.Color(GOOD, x[2] or "–") or (x[2] or "–"))
        r.b:SetText(x[4] == "b" and U.Color(GOOD, x[3] or "–") or (x[3] or "–"))
      end
    end
    h = h + 8 + (STATS + 1) * 15
  end
  win:Resize(330, h)
  if not win:IsShown() then win:Open() end
  if InCombatLockdown and InCombatLockdown() and opt.dim then win:SetAlpha(0.6) end
  tick()
  if not ticker and C_Timer and C_Timer.NewTicker then ticker = C_Timer.NewTicker(1, tick) end
end

function RC.Dim(inCombat)
  if not O.win then return end
  O.win:SetAlpha((inCombat and RC.Opt().dim) and 0.6 or 1)
end

-- a short message after a boss (own raid, or a rival of the own raid)
function RC.Toast(e, run, rec, remote)
  if not (RC.Opt().toast and e and run and rec) then return end
  local mine = RC.MyEvent()
  if not mine then return end
  local t = tplOf(mine)
  if not t or run.tpl ~= t.id or run.ws ~= RC.WeekStart(mine.start) then return end
  if remote and e.id == mine.id then return end   -- own raid: shown when read here
  if not remote and e.id ~= mine.id then return end
  local rivals = RC.Rivals(mine)
  if #rivals == 0 then return end
  local text
  if e.id == mine.id then
    local r = mainRival(rivals)
    local d = r and RC.Delta(run, r.run)
    text = L.RACE_TOAST_OWN:format(rec.n, rec.t or 1) .. (d and ("  " .. (d <= 0 and L.RACE_AHEAD or L.RACE_BEHIND):format(mmss(math.abs(d))) .. " · " .. r.nick) or "")
  else
    text = L.RACE_TOAST_RIVAL:format(RC.Nick(e), rec.n)
  end
  API.Alert(text, { sound = false, seconds = 4 })
end

---------------------------------------------------------------------------
-- The "Race" tab
---------------------------------------------------------------------------
local WCOLS = { { "raid", 150 }, { "day", 90 }, { "mode", 70 }, { "state", 80 }, { "time", 70 }, { "dps", 80 }, { "wipes", 50 }, { "deaths", 50 } }
local BCOLS = { { "boss", 150 }, { "app", 60 }, { "fight", 60 }, { "tries", 55 }, { "deaths", 45 }, { "dps", 70 }, { "top", 130 }, { "cmp", 70 }, { "diff", 90 } }

local function table_(p, cols, y, h)
  local box = UI.Paper(W.Box(p, 10, 10, "panel2"))   -- 1.4.x: parchment
  box:SetPoint("TOPLEFT", 0, y); box:SetPoint("RIGHT", 0, 0)
  if h then box:SetHeight(h) end
  local x = 8
  box.heads = {}
  for _, col in ipairs(cols) do
    local fs = W.Text(box, 10, "muted"); fs:SetPoint("TOPLEFT", x, -7); fs:SetWidth(col[2] - 4); fs:SetJustifyH("LEFT"); fs:SetWordWrap(false)
    box.heads[col[1]] = fs
    x = x + col[2]
  end
  box.scroll = W.Scroll(box)
  box.scroll:SetPoint("TOPLEFT", 6, -22); box.scroll:SetPoint("BOTTOMRIGHT", -6, 6)
  box.rows = W.Pool(box.scroll.content, function(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetHeight(18)
    r.cells = {}
    local cx = 2
    for _, col in ipairs(cols) do
      local fs = W.Text(r, 11, "text"); fs:SetPoint("LEFT", cx, 0); fs:SetWidth(col[2] - 6); fs:SetJustifyH("LEFT"); fs:SetWordWrap(false)
      r.cells[col[1]] = fs
      cx = cx + col[2]
    end
    return r
  end)
  return box
end

local V = { cmp = nil }
local function lastKillTime(run)
  local t
  for _, x in pairs(run.b or {}) do if x.k and (not t or x.k > t) then t = x.k end end
  return t
end
local function day(ts)
  return (core.L["WD_" .. (tonumber(date("%w", ts)) + 1)] or "") .. " " .. date("%d.%m. %H:%M", ts)
end
RC.Day = day

local function buildRace(p)
  p.chips = R.RaidChips(p)
  p.beta = W.Text(p, 10, "muted"); p.beta:SetPoint("LEFT", p.chips, "RIGHT", 10, 0); p.beta:SetPoint("RIGHT", 0, 0); p.beta:SetJustifyH("LEFT")
  -- short name
  p.nickL = W.Text(p, 11, "text"); p.nickL:SetPoint("TOPLEFT", 0, -34); p.nickL:SetText(L.RACE_NICK)
  p.nick = W.Edit(p, 130, 22); p.nick:SetPoint("LEFT", p.nickL, "RIGHT", 8, 0)
  p.nick:SetScript("OnEnterPressed", function(self)
    self:ClearFocus()
    local e = R.Current(); if not e then return end
    local ok, why = RC.SetNick(e, self:GetText())
    if not ok and why then U.Print(why) end
    UI.Refresh()
  end)
  p.roll = W.Button(p, L.RACE_ROLL, false, 22); p.roll:SetPoint("LEFT", p.nick, "RIGHT", 6, 0)
  p.roll:SetScript("OnClick", function() local e = R.Current(); if e then RC.RollNick(e); UI.Refresh() end end)
  -- player options
  local opt = RC.Opt()
  local function check(label, key, anchor, dx)
    local c = W.Check(p, label, function(_, on) RC.Opt()[key] = on; if key == "overlay" then O.closedFor = nil end; RC.UpdateOverlay() end)
    if anchor then c:SetPoint("LEFT", anchor, "RIGHT", dx, 0) else c:SetPoint("TOPLEFT", 0, -96) end
    return c
  end
  p.cOver = check(L.RACE_OPT_OVERLAY, "overlay")
  p.cComp = check(L.RACE_OPT_COMPACT, "compact", p.cOver.text, 14)
  p.cDim = check(L.RACE_OPT_DIM, "dim", p.cComp.text, 14)
  p.cToast = check(L.RACE_OPT_TOAST, "toast", p.cDim.text, 14)
  -- raid lead
  local prev
  p.btns = {}
  local function btn(key, fn, primary)
    local b = W.Button(p, L[key], primary, 22)
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 6, 0) else b:SetPoint("TOPLEFT", 0, -64) end
    b:SetScript("OnClick", function() local e = R.Current(); if e then fn(e); UI.Refresh() end end)
    prev = b
    p.btns[#p.btns + 1] = b
    return b
  end
  p.bReady = btn("RACE_READY", function(e) local run = RC.Run(e.id, RC.WeekStart(e.start)); RC.SetReady(e, not (run and run.rd and run.rd.r and run.rd.by == G.MyKey())) end)
  p.bPull = btn("RACE_PULL", function(e) RC.PullAll(e, 10) end, true)
  p.bCancel = btn("RACE_CANCEL", function(e) RC.PullAll(e, 0) end)
  p.bReset = btn("RACE_RESET", function(e) RC.ResetStart(e) end)
  p.bTest = W.Button(p, L.RACE_TEST_BTN, false, 22); p.bTest:SetPoint("TOPRIGHT", 0, -64)
  p.bTest:SetScript("OnClick", function() RC.ShowReport() end)
  p.lead = W.Text(p, 10, "muted"); p.lead:SetPoint("TOPLEFT", 0, -118); p.lead:SetPoint("RIGHT", 0, 0); p.lead:SetJustifyH("LEFT"); p.lead:SetWordWrap(false)
  -- the week
  p.week = table_(p, WCOLS, -134, 102)
  for id, fs in pairs(p.week.heads) do fs:SetText(L["RACE_C_" .. id]) end
  -- bosses
  p.recs = W.Text(p, 10, "text"); p.recs:SetPoint("TOPLEFT", 0, -242); p.recs:SetPoint("RIGHT", 0, 0); p.recs:SetJustifyH("LEFT"); p.recs:SetWordWrap(false)
  p.cmpL = W.Text(p, 11, "text"); p.cmpL:SetPoint("TOPLEFT", 0, -264); p.cmpL:SetText(L.RACE_CMP)
  p.cmp = W.Dropdown(p, 220, function()
    local e = R.Current(); local o = {}
    if e then for _, x in ipairs(RC.Rivals(e)) do if x.e then o[#o + 1] = { x.e.id, x.nick } end end end
    if #o == 0 then o[1] = { "none", "–" } end
    return o
  end, function() return V.cmp or "none" end, function(v) V.cmp = v ~= "none" and v or nil; UI.Refresh() end)
  p.cmp:SetPoint("LEFT", p.cmpL, "RIGHT", 8, 0)
  p.bosses = table_(p, BCOLS, -288, nil)
  p.bosses:SetPoint("BOTTOM", 0, 18)
  p.hint = W.Text(p, 9, "muted"); p.hint:SetPoint("BOTTOMLEFT", 0, 0); p.hint:SetPoint("RIGHT", 0, 0); p.hint:SetJustifyH("LEFT"); p.hint:SetText(L.RACE_HINT)
end

local function refreshRace(p)
  p.chips:Refresh(); p.cmp:Refresh()
  local e = R.Current()
  local opt = RC.Opt()
  p.cOver:SetChecked(opt.overlay); p.cComp:SetChecked(opt.compact); p.cDim:SetChecked(opt.dim); p.cToast:SetChecked(opt.toast)
  p.beta:SetText(L.RACE_BETA_LINE)
  local has = e ~= nil
  for _, x in ipairs({ p.nickL, p.nick, p.roll, p.week, p.bosses, p.cmpL, p.cmp, p.recs, p.bTest }) do x:SetShown(has or x == p.bTest) end
  for _, b in ipairs(p.btns) do b:SetShown(has) end
  if not has then p.lead:SetText(L.RAID_NONE); return end
  local edit = R.CanEdit(e)
  if not p.nick:HasFocus() then p.nick:SetText(RC.Nick(e)) end
  p.nick:EnableMouse(edit); p.roll:SetEnabled(edit)
  for _, b in ipairs({ p.bPull, p.bCancel, p.bReset }) do b:SetEnabled(edit) end
  local t = tplOf(e)
  local ws = RC.WeekStart(e.start)
  local mine = RC.Run(e.id, ws)
  local rivals = RC.Rivals(e)
  -- readiness line
  local rd = {}
  for _, x in ipairs({ { nick = RC.Nick(e), run = mine }, unpack(rivals) }) do
    local r = x.run and x.run.rd
    rd[#rd + 1] = x.nick .. ": " .. (r and r.r and U.Color(GOOD, L.RACE_IS_READY .. " (" .. r.bm .. ")") or U.Color(MUTED, L.RACE_NOT_READY))
  end
  p.lead:SetText(L.RACE_LEAD_LINE .. "  " .. table.concat(rd, " · "))
  -- records of the guild for this raid
  local rec = RC.Records(t.id)
  local parts = {}
  if rec.time then parts[#parts + 1] = L.RACE_REC_TIME:format(mmss(rec.time.v), rec.time.nick) end
  if rec.all then parts[#parts + 1] = L.RACE_REC_ALL:format(k(rec.all.v), rec.all.nick) end
  if rec.boss then parts[#parts + 1] = L.RACE_REC_BOSS:format(k(rec.boss.v), rec.boss.nick) end
  if rec.top then parts[#parts + 1] = L.RACE_REC_TOP:format(tostring(rec.top.who), k(rec.top.v)) end
  p.recs:SetText(U.Color(T.Hex(T.Current().title), L.RACE_RECORDS) .. "  " .. (#parts > 0 and table.concat(parts, " · ") or U.Color(MUTED, L.RACE_REC_NONE)))
  local lead = RC.Best(t.id, ws, nil, true)
  -- week table
  local rows = { { e = e, run = mine, nick = RC.Nick(e), color = RC.ColorOf(e), me = true } }
  for _, x in ipairs(rivals) do rows[#rows + 1] = x end
  for i, x in ipairs(rows) do
    local r = p.week.rows:Get(i)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -(i - 1) * 19); r:SetPoint("RIGHT", p.week.scroll.content, "RIGHT", 0, 0)
    local c, run = r.cells, x.run
    local st = RC.Stats(run)
    local star = (lead and run and lead == run) and U.Color("ffe0b84f", "★ ") or ""
    c.raid:SetText(star .. U.Color(x.color or MUTED, x.nick) .. (x.me and U.Color(MUTED, " · " .. L.RACE_YOU) or ""))
    c.day:SetText(x.e and day(x.e.start) or "–")
    c.mode:SetText(x.me and "" or (x.live and L.RACE_MODE_LIVE or L.RACE_MODE_CHAL))
    c.state:SetText(run and run.s and ((run.fin and L.RACE_FINISHED or L.RACE_RUNNING) .. " " .. st.bosses .. "/" .. #t.bosses) or U.Color(MUTED, L.RACE_NOT_STARTED))
    c.time:SetText(run and run.s and mmss((run.fin or (x.me and U.Now()) or lastKillTime(run) or run.s) - run.s) or "–")
    c.dps:SetText(k(st.allDps))
    c.wipes:SetText(run and tostring(run.w or 0) or "–")
    c.deaths:SetText(run and run.s and tostring(st.deaths) or "–")
  end
  p.week.rows:HideFrom(#rows + 1)
  p.week.scroll:SetContentHeight(#rows * 19)
  -- boss table: own raid against the chosen rival
  local other
  for _, x in ipairs(rivals) do if x.e and x.e.id == V.cmp then other = x end end
  if not other then other = rivals[1]; V.cmp = other and other.e and other.e.id or nil end
  p.bosses.heads.cmp:SetText(other and other.nick or "–")
  for id, fs in pairs(p.bosses.heads) do if id ~= "cmp" then fs:SetText(L["RACE_B_" .. id]) end end
  -- the bosses both raids met, in the order of the own kills (then the other's)
  local keys, seen = {}, {}
  local function add(run)
    for key, x in pairs(run and run.b or {}) do if not seen[key] then seen[key] = true; keys[#keys + 1] = key end end
    for key in pairs(run and run.tr or {}) do if not seen[key] then seen[key] = true; keys[#keys + 1] = key end end
  end
  add(mine); add(other and other.run)
  local function at(key)
    local a = mine and mine.b[key]
    if a and a.k then return a.k - (mine.s or 0) end
    local b = other and other.run and other.run.b[key]
    if b and b.k then return 1e6 + b.k - (other.run.s or 0) end
    return 2e6
  end
  table.sort(keys, function(x, y) return at(x) < at(y) end)
  local n = 0
  for _, key in ipairs(keys) do
    local a = mine and mine.b[key]
    local b = other and other.run and other.run.b[key]
    n = n + 1
    local r = p.bosses.rows:Get(n)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -(n - 1) * 19); r:SetPoint("RIGHT", p.bosses.scroll.content, "RIGHT", 0, 0)
    local c = r.cells
    local tries = mine and mine.tr[key]
    c.boss:SetText((a and a.n) or (b and b.n) or (RC.cur.enc and RC.cur.enc.key == key and RC.cur.enc.name) or key)
    c.app:SetText(a and mmss(a.a) or "–"); c.fight:SetText(a and mmss(a.f) or "–")
    c.tries:SetText(a and tostring(a.t or 1) or (tries and U.Color(MUTED, tostring(tries)) or "–"))
    c.deaths:SetText(a and a.d and tostring(a.d) or "–"); c.dps:SetText(a and k(a.dps) or "–")
    c.top:SetText(a and a.top and a.top[1] and (a.top[1][1] .. " " .. k(a.top[1][2])) or "–")
    c.cmp:SetText(b and other.run.s and b.k and U.Color(MUTED, mmss(b.k - other.run.s)) or "–")
    local d
    if a and b and a.k and b.k and mine.s and other.run.s then d = (a.k - mine.s) - (b.k - other.run.s) end
    c.diff:SetText(d and delta(d) or "–")
  end
  if n == 0 then
    n = 1
    local r = p.bosses.rows:Get(1)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, 0); r:SetPoint("RIGHT", p.bosses.scroll.content, "RIGHT", 0, 0)
    for id, fs in pairs(r.cells) do fs:SetText(id == "boss" and U.Color(MUTED, L.RACE_NO_BOSSES) or "") end
  end
  p.bosses.rows:HideFrom(n + 1)
  p.bosses.scroll:SetContentHeight(n * 19)
end

R.BuildRace, R.RefreshRace = buildRace, refreshRace

---------------------------------------------------------------------------
-- Raid settings > Race (beta): rules of the guild
---------------------------------------------------------------------------
local function buildRules(p)
  p.head = UI.Section(p, L.RACE_SET_HEAD); p.head:SetPoint("TOPLEFT", 0, 0)
  p.intro = W.Text(p, 10, "muted"); p.intro:SetPoint("TOPLEFT", 0, -26); p.intro:SetPoint("RIGHT", 0, 0); p.intro:SetJustifyH("LEFT"); p.intro:SetSpacing(2)
  p.intro:SetText(L.RACE_BETA_LINE)
  local function row(y, label, opts, key)
    local l = W.Text(p, 11, "text"); l:SetPoint("TOPLEFT", 0, y - 4); l:SetWidth(230); l:SetText(label)
    local d = W.Dropdown(p, 260, function() return opts end, function() return RC.Rules()[key] end, function(v) RC.SetRule(key, v); UI.Refresh() end)
    d:SetPoint("TOPLEFT", 240, y)
    return d
  end
  p.first = row(-66, L.RACE_SET_FIRST, { { "best", L.RACE_SET_FIRST_BEST }, { "none", L.RACE_SET_FIRST_NONE } }, "first")
  p.best = row(-98, L.RACE_SET_BEST, { { "time", L.RACE_SET_BEST_TIME }, { "dps", L.RACE_SET_BEST_DPS } }, "best")
  p.gpL = W.Text(p, 11, "text"); p.gpL:SetPoint("TOPLEFT", 0, -134); p.gpL:SetWidth(230); p.gpL:SetText(L.RACE_SET_GP)
  p.gp = W.Edit(p, 60, 22); p.gp:SetNumeric(true); p.gp:SetMaxLetters(4); p.gp:SetPoint("TOPLEFT", 240, -130)
  p.gp:SetScript("OnEnterPressed", function(self) RC.SetRule("gp", tonumber(self:GetText()) or 0); self:ClearFocus(); U.Print(core.L.SAVED) end)
  p.gpHint = W.Text(p, 10, "muted"); p.gpHint:SetPoint("LEFT", p.gp, "RIGHT", 10, 0); p.gpHint:SetPoint("RIGHT", 0, 0); p.gpHint:SetJustifyH("LEFT"); p.gpHint:SetText(L.RACE_SET_GP_HINT)
  p.sug = W.Check(p, L.RACE_SET_SUGGEST, function(_, on) RC.SetRule("suggest", on); RC.CheckSuggest() end)
  p.sug:SetPoint("TOPLEFT", 0, -170)
  p.note = W.Text(p, 10, "muted"); p.note:SetPoint("TOPLEFT", 0, -200); p.note:SetPoint("RIGHT", 0, 0); p.note:SetJustifyH("LEFT"); p.note:SetSpacing(2)
  p.note:SetText(L.RACE_SET_NOTE)
end
local function refreshRules(p)
  local r = RC.Rules()
  local mgr = G.IsManager()
  p.first:Refresh(); p.best:Refresh()
  p.first:SetEnabled(mgr); p.best:SetEnabled(mgr); p.gp:EnableMouse(mgr)
  if not p.gp:HasFocus() then p.gp:SetText(tostring(r.gp)) end
  p.sug:SetChecked(r.suggest); p.sug:SetEnabled(mgr)
end
UI.AddSettingsPage("racesettings", {
  group = "raids",
  label = function() return L.RACE_TAB end,
  build = buildRules,
  refresh = refreshRules,
})
