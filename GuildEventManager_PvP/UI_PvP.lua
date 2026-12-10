local ADDON, P = ...
-- PvP tab: war drums, own blood debts, honor roll of the guild, and (for
-- guild event managers) the honor rules.
local core = P.core
if not core then return end
local U, G, T, W, UI, Pts = core.U, core.Guild, core.Theme, core.W, core.UI, core.Points
local L = P.L
local V = {}

local RULES = { "kill", "perVictim", "dailyCap", "debt", "debtDays", "coldMin", "drum", "drumWindow", "drumRadius", "revengeChat", "revengeChatMin",
  "makgora", "makgoraWitnessRank", "makgoraDays", "makgoraPerDay", "makgoraPerMember", "oath1", "oath2", "oath3", "oathDays", "oathWitnesses", "bountyMin", "bountyMax", "bountyDays", "bountyOpen", "bountyGap", "bountyPause", "guildBountyWeek", "foeMembers", "foeBounty", "bonusKills", "bonusMin", "bonus", "seasonGoal" }

local function build(p)
  local th = T.Current()
  ---------------------------------------------------------------- left: drums
  local left = CreateFrame("Frame", nil, p)
  left:SetPoint("TOPLEFT", 0, 0); left:SetPoint("BOTTOMRIGHT", p, "BOTTOM", -12, 0)
  p.drumHead = UI.Section(left, "")
  p.drumHead:SetPoint("TOPLEFT", 0, 0)
  p.drumText = W.Edit(left, 10, 22)
  p.drumText:SetPoint("TOPLEFT", 0, -24); p.drumText:SetPoint("RIGHT", 0, 0)
  p.drumText:SetMaxLetters(80)
  p.drumHint = W.Text(left, 10, "muted")
  p.drumHint:SetPoint("TOPLEFT", p.drumText, "BOTTOMLEFT", 0, -4)
  p.drumHint:SetText(L.PVP_DRUM_TEXT_HINT)
  p.drumBtns = {}
  local prev
  for _, lvl in ipairs(P.LEVELS) do
    local b = W.Button(left, P.LevelName(lvl), lvl ~= "help", 24)
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 6, 0) else b:SetPoint("TOPLEFT", p.drumHint, "BOTTOMLEFT", 0, -8) end
    b:SetScript("OnClick", function()
      P.Drum(lvl, p.drumText:GetText())
      p.drumText:SetText(""); p.drumText:ClearFocus()
    end)
    b.tip = { P.LevelName(lvl), L["PVP_LVL_" .. lvl .. "_TIP"] }
    b.lvl = lvl
    p.drumBtns[#p.drumBtns + 1] = b
    prev = b
  end
  p.drumList = UI.Paper(W.Box(left, 10, 96, "panel2"))
  p.drumList:SetPoint("TOPLEFT", p.drumBtns[1], "BOTTOMLEFT", 0, -10); p.drumList:SetPoint("RIGHT", 0, 0)
  p.drumRows = W.Pool(p.drumList, function(parent)
    local r = CreateFrame("Button", nil, parent)
    r:SetHeight(18)
    r.text = W.Text(r, 10, "text")
    r.text:SetPoint("LEFT", 6, 0); r.text:SetPoint("RIGHT", -60, 0); r.text:SetWordWrap(false)
    r.way = W.Button(r, L.PVP_WAYPOINT, false, 16)
    r.way:SetPoint("RIGHT", -4, 0)
    return r
  end)
  p.drumEmpty = W.Text(p.drumList, 10, "muted")
  p.drumEmpty:SetPoint("TOPLEFT", 8, -8); p.drumEmpty:SetPoint("RIGHT", -8, 0)
  p.drumEmpty:SetSpacing(2)

  -- own debts
  p.debtHead = UI.Section(left, "")
  p.debtHead:SetPoint("TOPLEFT", p.drumList, "BOTTOMLEFT", 0, -14)
  p.debtBox = UI.Paper(W.Box(left, 10, 10, "panel2"))
  p.debtBox:SetPoint("TOPLEFT", p.debtHead, "BOTTOMLEFT", 0, -8); p.debtBox:SetPoint("BOTTOMRIGHT", 0, 48)
  p.debtRows = W.Pool(p.debtBox, function(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:SetHeight(18)
    r.name = W.Text(r, 11, "text"); r.name:SetPoint("LEFT", 6, 0)
    r.info = W.Text(r, 10, "muted"); r.info:SetPoint("RIGHT", -6, 0); r.info:SetJustifyH("RIGHT")
    return r
  end)
  p.debtEmpty = W.Text(p.debtBox, 10, "muted")
  p.debtEmpty:SetPoint("TOPLEFT", 8, -8); p.debtEmpty:SetPoint("RIGHT", -8, 0)
  p.debtEmpty:SetSpacing(2)
  p.today = W.Text(left, 10, "muted")
  p.today:SetPoint("BOTTOMLEFT", 0, 4)
  -- personal: how revenges of guild members are shown
  p.revenge = W.Dropdown(left, 110, function()
    return { { "chat", L.PVP_NOTIFY_chat }, { "banner", L.PVP_NOTIFY_banner }, { "off", L.PVP_NOTIFY_off } }
  end, function() return (core.db and core.db.pvpRevenge) or "chat" end, function(v) core.db.pvpRevenge = v end)
  p.revenge:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", 0, 0)
  p.revengeLabel = W.Text(left, 10, "muted")
  p.revengeLabel:SetPoint("RIGHT", p.revenge, "LEFT", -6, 0)
  p.revengeLabel:SetText(L.PVP_NOTIFY_LABEL)
  p.postOwn = W.Check(left, L.PVP_CHAT_POST, function(_, on) core.db.pvpNoGuildChat = not on end)
  p.postOwn:SetPoint("BOTTOMLEFT", 0, 28)
  p.hideOthers = W.Check(left, L.PVP_CHAT_HIDE, function(_, on) core.db.pvpHideGuildChat = on end)
  p.hideOthers:SetPoint("LEFT", p.postOwn, "LEFT", 210, 0)

  ---------------------------------------------------------------- right: honor roll / rules
  local right = CreateFrame("Frame", nil, p)
  right:SetPoint("TOPLEFT", p, "TOP", 12, 0); right:SetPoint("BOTTOMRIGHT", 0, 0)
  p.right = right
  p.rollHead = UI.Section(right, L.PVP_ROLL)
  p.rollHead:SetPoint("TOPLEFT", 0, 0)
  p.rulesBtn = W.Button(right, L.PVP_RULES, false, 20)
  p.rulesBtn:SetPoint("TOPRIGHT", 0, 2)
  p.rulesBtn:SetScript("OnClick", function() UI.Show("pvprules") end)
  p.rollHead.line:SetPoint("RIGHT", p.rulesBtn, "LEFT", -8, 0)

  p.roll = UI.Paper(W.Box(right, 10, 10, "panel2"))
  p.roll:SetPoint("TOPLEFT", 0, -24); p.roll:SetPoint("BOTTOMRIGHT", 0, 0)
  p.rollScroll = W.Scroll(p.roll)
  p.rollScroll:SetPoint("TOPLEFT", 6, -6); p.rollScroll:SetPoint("BOTTOMRIGHT", -6, 6)
  p.rollRows = W.Pool(p.rollScroll.content, function(parent)
    local r = CreateFrame("Button", nil, parent)
    r:SetHeight(20)
    r:RegisterForClicks("RightButtonUp")
    -- 1.4.x: a ruled line under every entry of the honour roll
    r.sep = r:CreateTexture(nil, "ARTWORK"); r.sep:SetHeight(1); r.sep:SetPoint("BOTTOMLEFT"); r.sep:SetPoint("BOTTOMRIGHT")
    r.sep:SetColorTexture(0.42, 0.27, 0.12, 0.35)
    r.when = W.Text(r, 10, "muted"); r.when:SetPoint("RIGHT", -2, 0); r.when:SetJustifyH("RIGHT")
    r.pts = W.Text(r, 11, "title"); r.pts:SetPoint("RIGHT", r.when, "LEFT", -10, 0); r.pts:SetJustifyH("RIGHT"); r.pts:SetWidth(56)
    r.text = W.Text(r, 11, "text"); r.text:SetPoint("LEFT", 2, 0); r.text:SetPoint("RIGHT", r.pts, "LEFT", -8, 0); r.text:SetWordWrap(false)
    r:SetScript("OnClick", function(self)
      if not G.IsManager() or not self.entry then return end
      UI.StrikeMenu(self, self.entry)
    end)
    return r
  end)
  p.rollEmpty = W.Text(p.rollScroll.content, 10, "muted")
  p.rollEmpty:SetPoint("TOPLEFT", 2, -4); p.rollEmpty:SetPoint("RIGHT", p.rollScroll.content, "RIGHT", -2, 0)
  p.rollEmpty:SetText(L.PVP_ROLL_EMPTY)

end

-- rules form (managers edit, everyone can read): a page in the settings
local function buildRules(p)
  local parent = p
  p.head = UI.Section(p, L.PVP_RULES)
  p.head:SetPoint("TOPLEFT", 0, 0)
  -- rules form (managers edit, everyone can read)
  p.rules = UI.Paper(W.Box(parent, 10, 10, "panel2"))
  p.rules:SetPoint("TOPLEFT", 0, -24); p.rules:SetPoint("BOTTOMRIGHT", 0, 0)
  p.ruleEdits = {}
  -- built-in rules plus rules of PvP extension modules (GuildEventManagerAPI.PvP.AddRule)
  local keys = {}
  for _, k in ipairs(RULES) do keys[#keys + 1] = { key = k, label = L["PVP_R_" .. k] } end
  for _, r in ipairs(P.extraRules or {}) do keys[#keys + 1] = { key = r.key, label = r.label or (r.labelKey and L[r.labelKey]) or r.key } end
  p.ruleKeys = keys
  p.rulesScroll = W.Scroll(p.rules)
  p.rulesScroll:SetPoint("TOPLEFT", 0, 0); p.rulesScroll:SetPoint("BOTTOMRIGHT", 0, 40)
  local rc = p.rulesScroll.content
  for i, k in ipairs(keys) do
    local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
    local l = W.Text(rc, 10, "muted")
    l:SetPoint("TOPLEFT", 10 + col * 136, -10 - row * 50)
    l:SetWidth(128); l:SetWordWrap(false)
    l:SetText(k.label)
    local e
    if k.key == "makgoraWitnessRank" then
      -- guild rank as a dropdown; behaves like the number fields for refresh and save
      e = W.Dropdown(rc, 128, function()
        local o = { { 9, L.PVP_RANK_ANY } }
        for ri = 0, 9 do
          if G.rankNames and G.rankNames[ri] then o[#o + 1] = { ri, L.PVP_RANK_MIN:format(G.rankNames[ri]) } end
        end
        return o
      end, function() return e and e.value end, function(v) e.value = v; e.dirty = true end)
      function e:GetText() return tostring(self.value or "") end
      function e:SetText(t) self.value = tonumber(t); self:Refresh() end
      function e:HasFocus() return self.dirty end
    else
      e = W.Edit(rc, 90, 22)
    end
    e:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -3)
    p.ruleEdits[k.key] = e
  end
  local rows = math.ceil(#keys / 3)
  p.rulesHint = W.Text(rc, 10, "muted")
  p.rulesHint:SetPoint("TOPLEFT", 10, -14 - rows * 50); p.rulesHint:SetPoint("RIGHT", rc, "RIGHT", -10, 0)
  p.rulesScroll:SetContentHeight(rows * 50 + 80)
  p.rulesHint:SetSpacing(2)
  p.rulesHint:SetText(L.PVP_RULES_HINT)
  p.rulesSave = W.Button(p.rules, core.L.SAVE, true, 22)
  p.rulesSave:SetPoint("BOTTOMRIGHT", -10, 10)
  p.rulesSave:SetScript("OnClick", function()
    core.Profile.Update(function(pr)
      pr.pvp = pr.pvp or {}
      for _, k in ipairs(p.ruleKeys) do
        local v = tonumber((string.gsub(p.ruleEdits[k.key]:GetText() or "", ",", ".")))
        if v and v >= 0 then pr.pvp[k.key] = v end
        p.ruleEdits[k.key].dirty = nil
      end
    end)
    U.Print(core.L.SAVED)
  end)
  p.rulesDefault = W.Button(p.rules, core.L.RESET_ACHS, false, 22)
  p.rulesDefault:SetPoint("RIGHT", p.rulesSave, "LEFT", -6, 0)
  p.rulesDefault:SetScript("OnClick", function()
    core.Profile.Update(function(pr) pr.pvp = U.Copy(P.DEFAULTS) end)
  end)
end

local function refreshRules(p)
  local manager = G.IsManager()
  local r = P.Rules()
  for _, k in ipairs(p.ruleKeys) do
    local e = p.ruleEdits[k.key]
    if not e:HasFocus() then e:SetText(tostring(r[k.key] or "")) end
    e:SetEnabled(manager)
  end
  p.rulesSave:SetShown(manager); p.rulesDefault:SetShown(manager)
end

local WHY = { kill = "PVP_DEED_KILL", debt = "PVP_DEED_DEBT", drum = "PVP_DEED_DRUM", revert = "PVP_DEED_REVERT",
  makgora = "PVP_DEED_MAKGORA", oath = "PVP_DEED_OATH" }

-- how an honor entry reads ("defeated Name", "won a bounty on Name" ...)
function P.DeedText(e)
  local deed = P.DeedLabel and P.DeedLabel(e)
  -- older versions stored "an enemy" when the name was unknown
  if e.note and P.OLD_UNKNOWN[e.note] then e = setmetatable({ note = L.PVP_UNKNOWN_NAME }, { __index = e }) end
  if not deed then
    deed = L[WHY[e.why] or "PVP_DEED_OTHER"]
    if e.why == "makgora" then deed = deed:format(e.note and G.Display(e.note) or "?")
    elseif deed:find("%%s") then deed = deed:format(e.note or "?") end
  end
  -- 1.4: the enemy's level behind his name: stored with the kill, else what this client saw of him
  if (e.why == "kill" or e.why == "debt") and e.note and not P.OLD_UNKNOWN[e.note] and e.note ~= L.PVP_UNKNOWN_NAME then
    local lv = tonumber(e.lv)
    if not lv and P.SeenInfo then local s = P.SeenInfo(e.note); lv = s and tonumber(s.lv) end
    if lv then
      local tag = " (" .. (lv > 0 and lv or "??") .. ")"
      local s, en = deed:find(e.note, 1, true)
      deed = s and (deed:sub(1, en) .. tag .. deed:sub(en + 1)) or (deed .. tag)
    end
  end
  if e.why == "debt" then deed = deed .. " (" .. T.Word("DEBT") .. ")" end
  if e.why == "bounty" then
    local flag = tostring(e.flag or ""):gsub("%+$", "")
    local key = ({ set = "PVP_DEED_BNT_SET", won = "PVP_DEED_BNT_WON", back = "PVP_DEED_BNT_BACK", exp = "PVP_DEED_BNT_BACK",
      addback = "PVP_DEED_BNT_BACK", add = "PVP_DEED_BNT_ADD", triple = "PVP_DEED_BNT_TRIPLE" })[flag] or "PVP_DEED_BNT_FIX"
    deed = L[key]:format(e.note or "?")
    if flag == "won" and (tonumber(e.n) or 1) > 1 then deed = deed .. " " .. L.PVP_DEED_BNT_GROUP:format(e.n) end
  end
  return deed
end

local function refresh(p)
  local th = T.Current()
  local manager = G.IsManager()
  local r = P.Rules()

  -- drums
  p.drumHead:SetText(T.Word("DRUM"))
  for _, b in ipairs(p.drumBtns) do b:SetEnabled(P.CanDrum(b.lvl)) end
  local drums = P.ActiveDrums()
  for i, d in ipairs(drums) do
    if i > 4 then break end
    local row = p.drumRows:Get(i)
    row:ClearAllPoints(); row:SetPoint("TOPLEFT", 0, -4 - (i - 1) * 22); row:SetPoint("RIGHT", p.drumList, "RIGHT", 0, 0)
    local state = d.mine and L.PVP_DRUM_MINE or (d.arrived and L.PVP_DRUM_DONE or U.FormatSpan(r.drumWindow * 60 - (U.Now() - d.ts)))
    row.text:SetText(P.DrumText(d) .. U.Color(T.Hex(th.muted), "  · " .. state))
    row.way:SetShown(not d.mine)
    row.way:SetScript("OnClick", function() P.SetWaypoint(d) end)
  end
  p.drumRows:HideFrom(math.min(#drums, 4) + 1)
  p.drumEmpty:SetShown(#drums == 0)
  p.drumEmpty:SetText(L.PVP_DRUM_NONE:format(r.drum, r.drumWindow))

  -- debts
  local debts = P.OpenDebts()
  p.debtHead:SetText(T.Word("DEBTS") .. " (" .. #debts .. ")")
  local maxAge = (r.debtDays or 7) * 86400
  for i, d in ipairs(debts) do
    if i > 8 then break end
    local row = p.debtRows:Get(i)
    row:ClearAllPoints(); row:SetPoint("TOPLEFT", 0, -4 - (i - 1) * 20); row:SetPoint("RIGHT", p.debtBox, "RIGHT", 0, 0)
    row.name:SetText(d.name)
    row.info:SetText((d.zone or "") .. " · " .. L.PVP_DEBT_LEFT:format(U.FormatSpan(maxAge - (U.Now() - d.t))))
  end
  p.debtRows:HideFrom(math.min(#debts, 8) + 1)
  p.debtEmpty:SetShown(#debts == 0)
  p.debtEmpty:SetText(L.PVP_DEBT_NONE:format(T.Word("DEBT"), r.debtDays, r.debt))
  local k = P.KillsToday()
  p.today:SetText(L.PVP_TODAY:format(k.honor or 0, r.dailyCap))
  p.revenge:Refresh()
  local chatOn = tonumber(r.revengeChat) == 1
  p.postOwn:SetChecked(not (core.db and core.db.pvpNoGuildChat))
  p.hideOthers:SetChecked(core.db and core.db.pvpHideGuildChat)
  p.postOwn:SetShown(chatOn); p.hideOthers:SetShown(chatOn)

  -- right side
  -- 1.4.x: strikes are no deeds of their own; deleted entries are gone
  local list = Pts.Entries(function(e) return e.pot == "honor" and e.why ~= "revert" and not Pts.IsPurged(e) end)
  local n = 0
  for _, e in ipairs(list) do
    n = n + 1
    if n > 60 then break end
    local row = p.rollRows:Get(n)
    row.entry = e
    row:ClearAllPoints(); row:SetPoint("TOPLEFT", 0, -(n - 1) * 20); row:SetPoint("RIGHT", p.rollScroll.content, "RIGHT", 0, 0)
    local deed = P.DeedText(e)
    local txt = G.Display(e.who) .. U.Color(T.Hex(th.muted), " · " .. deed .. ((e.zone and e.zone ~= "") and (" · " .. e.zone) or ""))
    if e.reverted then txt = txt .. U.Color("ff801410", " · " .. L.PVP_REVERTED) end
    row.text:SetText(txt)
    row.pts:SetText((e.amt > 0 and "+" or "") .. e.amt .. " " .. U.Dot())
    row.when:SetText(date("%d.%m.", e.ts))
  end
  p.rollRows:HideFrom(math.min(n, 60) + 1)
  p.rollEmpty:SetShown(n == 0)
  p.rollScroll:SetContentHeight(math.min(n, 60) * 20)
end

UI.AddModule("pvp", {
  label = function() return L.TAB_PVP end,
  icon = core.W.Icon("pvp"),
  category = "module",
  order = 10,
  badge = function()
    local n = 0
    for _ in ipairs(P.OpenBounties and P.OpenBounties() or {}) do n = n + 1 end
    return n > 0 and tostring(n) or nil
  end,
  tabs = { { id = "pvp", label = function() return core.L.TAB_HOME end, build = build, refresh = refresh } },
})

-- help ("?" in the header): the PvP entry and its tabs
if UI.AddHelp then UI.AddHelp("pvp", function() return core.L.HELP_T_pvp, core.L.HELP_X_pvp end) end

UI.AddSettingsPage("pvprules", {
  group = "pvp",
  label = function() return L.PVP_RULES end,
  build = buildRules,
  refresh = refreshRules,
})

-- honor entries in the guild's honor book
if core.Ledger then
  core.Ledger.AddFormat("pvp", {
    label = function() return L.TAB_PVP end,
    match = function(e) return e.pot == "honor" end,
    text = function(e) return P.DeedText(e) end,
  })
end

-- the drum list counts down: refresh the open tab every few seconds
local function pulse()
  core.Schedule("gemPvpPulse", 5, pulse)
  local f = UI.Frame()
  if f and f:IsShown() and f.current == "pvp" then UI.Refresh() end
end
core.Schedule("gemPvpPulse", 5, pulse)
