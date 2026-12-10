local ADDON, ns = ...
-- Settings tab. Guild settings (activation, event rights, points, season,
-- event types) are the guild profile: only managers change them, and the
-- event rights only the guild master. Personal settings sit at the bottom right.
local U, G, T, W, UI, P = ns.U, ns.Guild, ns.Theme, ns.W, ns.UI, ns.Profile
local L = ns.L
local V = {}

local LANGS = { { "auto", "Auto" }, { "enUS", "English" }, { "deDE", "Deutsch" }, { "frFR", "Français" },
  { "esES", "Español" }, { "itIT", "Italiano" }, { "ptBR", "Português" } }

local function num(e, fallback)
  local v = tonumber((string.gsub(e:GetText() or "", ",", ".")))
  return v or fallback
end

local function build(p)
  local th = T.Current()
  -- left column
  local left = CreateFrame("Frame", nil, p)
  left:SetPoint("TOPLEFT", 0, 0); left:SetPoint("BOTTOMRIGHT", p, "BOTTOM", -12, 0)
  local s1 = UI.Section(left, L.SET_ACTIVATION); s1:SetPoint("TOPLEFT", 0, 0)
  p.act = W.Box(left, 10, 64, "panel2")
  W.Paint(p.act, { 1, 0.97, 0.88, 0.14 }, { 0.36, 0.24, 0.12, 0.55 })   -- 1.4.x: a ruled frame on the statute sheet
  p.act:SetPoint("TOPLEFT", 0, -22); p.act:SetPoint("RIGHT", 0, 0)
  p.actText = W.Text(p.act, 11, "text")
  p.actText:SetPoint("TOPLEFT", 10, -8); p.actText:SetPoint("RIGHT", -10, 0)
  p.actText:SetSpacing(2)
  p.mkMarker = W.Button(left, L.SET_MARKER_BTN, true, 22)
  p.mkMarker:SetPoint("TOPLEFT", p.act, "BOTTOMLEFT", 0, -6)
  p.mkMarker:SetScript("OnClick", function()
    local m = G.Marker() or G.NewMarker()
    W.Dialog({ text = L.SET_MARKER_TEXT, edit = true, editText = m, noCancel = true, accept = CLOSE or "OK" })
  end)
  p.recheck = W.Button(left, L.SET_RECHECK, false, 22)
  p.recheck:SetPoint("LEFT", p.mkMarker, "RIGHT", 6, 0)
  p.recheck:SetScript("OnClick", function() G.markerRead = nil; G.RequestRoster(); ns.Schedule("gemRecheck", 1.5, ns.CheckActivation) end)
  -- 1.0: the guided setup, by hand
  p.setupBtn = W.Button(left, L.SU_RESTART, false, 18)
  p.setupBtn:SetPoint("BOTTOMRIGHT", p.act, "TOPRIGHT", 0, 3)
  p.setupBtn:SetFrameLevel(p.act:GetFrameLevel() + 2)
  p.setupBtn:SetScript("OnClick", function() if ns.Setup then ns.Setup.Open(true) end end)

  local s2 = UI.Section(left, L.SET_RIGHTS); s2:SetPoint("TOPLEFT", p.mkMarker, "BOTTOMLEFT", 0, -16)
  local lr = W.Text(left, 10, "muted"); lr:SetPoint("TOPLEFT", s2, "BOTTOMLEFT", 0, -8); lr:SetText(L.SET_RANK)
  p.rank = W.Dropdown(left, 220, function()
    local o = { { -1, L.SET_RANK_NONE } }
    for i = 1, 9 do if G.rankNames[i] then o[#o + 1] = { i, i .. " · " .. G.rankNames[i] } end end
    return o
  end, function() return P.Get().managerRank or -1 end, function(v)
    P.Update(function(pr)
      pr.managerRank = (v >= 0) and v or nil
      pr.managerRankName = (v >= 0) and G.rankNames[v] or nil
    end)
  end)
  p.rank:SetPoint("TOPLEFT", lr, "BOTTOMLEFT", 0, -3)
  p.higher = W.Check(left, L.SET_HIGHER, function(self, on) P.Update(function(pr) pr.managerHigher = on end) end)
  p.higher:SetPoint("LEFT", p.rank, "RIGHT", 12, 0)
  p.rightsHint = W.Text(left, 10, "muted")
  p.rightsHint:SetPoint("TOPLEFT", p.rank, "BOTTOMLEFT", 0, -6); p.rightsHint:SetPoint("RIGHT", left, "RIGHT", 0, 0)

  local s3 = UI.Section(left, L.SET_POINTS); s3:SetPoint("TOPLEFT", p.rightsHint, "BOTTOMLEFT", 0, -14)
  p.fields = {}
  local function field(key, x, y, anchor)
    local l = W.Text(left, 10, "muted"); l:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x, y); l:SetText(L["SET_" .. key])
    local e = W.Edit(left, 90, 22); e:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -3)
    p.fields[key] = e
    return e
  end
  field("W_EVENT", 0, -8, s3); field("W_HONOR", 104, -8, s3); field("W_ACH", 208, -8, s3)
  field("P_PART", 0, -54, s3); field("P_LEAD", 104, -54, s3); field("P_LEADMIN", 208, -54, s3)
  -- 1.4: PvP emphasis (preset for the PvP weight and the cap per person and season)
  local lm = W.Text(left, 10, "muted"); lm:SetPoint("TOPLEFT", s3, "BOTTOMLEFT", 0, -100); lm:SetText(L.SET_PVP_MODE)
  p.pvpMode = W.Dropdown(left, 194, function()
    return { { "pve", L.PVP_MODE_pve }, { "balanced", L.PVP_MODE_balanced }, { "pvp", L.PVP_MODE_pvp }, { "custom", L.PVP_MODE_custom } }
  end, function() return P.Get().pvpMode or "balanced" end, function(v)
    P.Update(function(pr)
      pr.pvpMode = v
      local m = P.PVP_MODES[v]
      if m then pr.weights.honor = m.w; pr.pvpCap = m.cap end
    end)
  end)
  p.pvpMode:SetPoint("TOPLEFT", lm, "BOTTOMLEFT", 0, -3)
  field("PVP_CAP", 208, -100, s3)
  local ls = W.Text(left, 10, "muted"); ls:SetPoint("TOPLEFT", s3, "BOTTOMLEFT", 0, -146); ls:SetText(L.SET_SEASON)
  p.season = W.Dropdown(left, 194, function()
    return { { "month", L.SEASON_month }, { "quarter", L.SEASON_quarter }, { "date", L.SEASON_date } }
  end, function() local s = P.Get().season; return (s == "2weeks") and "month" or s end, function(v)
    if v == "date" then
      p.seasonDate:Show(); p.seasonDate:SetFocus(); U.Print(L.SET_SEASON_DATE_HINT)
      return
    end
    P.Update(function(pr) pr.season = v; pr.seasonFrom = nil; pr.seasonUntil = nil end)
  end)
  p.season:SetPoint("TOPLEFT", ls, "BOTTOMLEFT", 0, -3)
  local lb = W.Text(left, 10, "muted"); lb:SetPoint("TOPLEFT", s3, "BOTTOMLEFT", 208, -146); lb:SetText(L.SET_BANNER)
  p.bannerTh = W.Edit(left, 170, 22); p.bannerTh:SetPoint("TOPLEFT", lb, "BOTTOMLEFT", 0, -3)
  -- season up to a date (dd.mm.yyyy)
  p.seasonDate = W.Edit(left, 194, 22); p.seasonDate:SetPoint("TOPLEFT", p.season, "BOTTOMLEFT", 0, -6)
  p.applyPts = W.Button(left, L.SAVE, true, 22)
  p.applyPts:SetPoint("TOPLEFT", p.seasonDate, "BOTTOMLEFT", 0, -10)
  p.applyPts:SetScript("OnClick", function()
    local f = p.fields
    P.Update(function(pr)
      pr.weights.event = num(f.W_EVENT, pr.weights.event)
      pr.weights.honor = num(f.W_HONOR, pr.weights.honor)
      pr.pvpCap = math.max(0, math.floor(num(f.PVP_CAP, pr.pvpCap or 0)))
      local m = P.PVP_MODES[pr.pvpMode or "balanced"]
      if m and (m.w ~= pr.weights.honor or m.cap ~= pr.pvpCap) then pr.pvpMode = "custom" end
      -- season up to a date
      local d, mo, y = (p.seasonDate:GetText() or ""):match("(%d+)%.(%d+)%.(%d+)")
      if p.seasonDate:IsShown() and d then
        y = tonumber(y); if y < 100 then y = 2000 + y end
        local to = time({ year = y, month = tonumber(mo), day = tonumber(d), hour = 0 })
        if to and to > U.Now() + 86400 then
          if pr.season ~= "date" or not pr.seasonFrom or U.Now() >= (tonumber(pr.seasonUntil) or 0) then
            pr.seasonFrom = ns.Points.SeasonStart(U.Now())
          end
          pr.season = "date"; pr.seasonUntil = to
        else U.Print(L.SET_SEASON_DATE_BAD) end
      end
      pr.weights.ach = num(f.W_ACH, pr.weights.ach)
      pr.pts.participate = math.max(0, math.floor(num(f.P_PART, pr.pts.participate)))
      pr.pts.lead = math.max(0, math.floor(num(f.P_LEAD, pr.pts.lead)))
      pr.pts.leadMin = math.max(1, math.floor(num(f.P_LEADMIN, pr.pts.leadMin)))
      local th3 = {}
      for v in (p.bannerTh:GetText() or ""):gmatch("%d+") do th3[#th3 + 1] = tonumber(v) end
      if #th3 == 3 and th3[1] < th3[2] and th3[2] < th3[3] then pr.banner = th3
      else U.Print(L.SET_BANNER_BAD) end
    end)
    U.Print(L.SAVED)
  end)

  -- right column
  local right = CreateFrame("Frame", nil, p)
  right:SetPoint("TOPLEFT", p, "TOP", 12, 0); right:SetPoint("BOTTOMRIGHT", 0, 0)
  local s4 = UI.Section(right, L.SET_TYPES); s4:SetPoint("TOPLEFT", 0, 0)
  p.typesBox = W.Box(right, 10, 170, "panel2")
  W.Paint(p.typesBox, { 1, 0.97, 0.88, 0.14 }, { 0.36, 0.24, 0.12, 0.55 })   -- 1.4.x: a ruled frame on the statute sheet
  p.typesBox:SetPoint("TOPLEFT", 0, -22); p.typesBox:SetPoint("RIGHT", 0, 0)
  p.typesScroll = W.Scroll(p.typesBox)
  p.typesScroll:SetPoint("TOPLEFT", 8, -8); p.typesScroll:SetPoint("BOTTOMRIGHT", -8, 8)
  p.types = W.Pool(p.typesScroll.content, function(parent)
    local c = W.Check(parent, "")
    c.mod = W.Text(parent, 10, "muted")
    c.mod:SetPoint("RIGHT", parent, "RIGHT", -4, 0)
    c.mod:SetPoint("TOP", c, "TOP", 0, 0)
    c:HookScript("OnHide", function(self) self.mod:Hide() end)
    c:HookScript("OnShow", function(self) self.mod:Show() end)
    return c
  end)
  p.typesHint = W.Text(right, 10, "muted")
  p.typesHint:SetPoint("TOPLEFT", p.typesBox, "BOTTOMLEFT", 0, -6); p.typesHint:SetPoint("RIGHT", 0, 0)
  p.typesHint:SetText(L.SET_TYPES_HINT)
  p.resetBtn = W.Button(right, L.SET_RESET, false, 22)
  p.resetBtn:SetPoint("TOPLEFT", p.typesHint, "BOTTOMLEFT", 0, -10)
  p.resetBtn:SetScript("OnClick", function()
    W.Dialog({ text = L.SET_RESET_CONFIRM, onAccept = P.ResetDefaults })
  end)
  p.sendBtn = W.Button(right, L.SET_SEND, true, 22)
  p.sendBtn:SetPoint("LEFT", p.resetBtn, "RIGHT", 6, 0)
  p.sendBtn:SetScript("OnClick", function() P.Broadcast(); U.Print(L.SET_SENT) end)

  local s5 = UI.Section(right, L.SET_PERSONAL); s5:SetPoint("TOPLEFT", p.resetBtn, "BOTTOMLEFT", 0, -18)
  local ll = W.Text(right, 10, "muted"); ll:SetPoint("TOPLEFT", s5, "BOTTOMLEFT", 0, -8); ll:SetText(L.SET_LANGUAGE)
  p.lang = W.Dropdown(right, 160, function() return LANGS end, function() return ns.db.language or "auto" end, function(v)
    ns.db.language = v
    U.Print(L.SET_LANGUAGE_RELOAD)
  end)
  p.lang:SetPoint("TOPLEFT", ll, "BOTTOMLEFT", 0, -3)
  p.minimap = W.Check(right, L.SET_MINIMAP, function(self, on)
    if (not ns.db.minimap.hide) ~= on then ns.Minimap.ToggleShown() end
  end)
  p.minimap:SetPoint("TOPLEFT", p.lang, "BOTTOMLEFT", 0, -10)
  p.silent = W.Check(right, L.SET_SILENT, function(self, on) ns.db.silent = on end)
  p.silent:SetPoint("TOPLEFT", p.minimap, "BOTTOMLEFT", 0, -8)
  p.notify = W.Check(right, L.SET_NOTIFY, function(self, on) ns.db.notify = on end)
  p.notify:SetPoint("TOPLEFT", p.silent, "BOTTOMLEFT", 0, -8)
  -- 1.4.3: taking part in PvP and raids (per character)
  local function partOpts() return { { "on", L.PART_ON }, { "quiet", L.PART_QUIET }, { "off", L.PART_OFF } } end
  local function partRow(area, label, anchor)
    local l = W.Text(right, 10, "muted"); l:SetText(label)
    l:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -18)
    local d = W.Dropdown(right, 110, partOpts, function() return ns.Part.Mine(area) end, function(v) ns.Part.Set(area, v) end)
    d:SetPoint("LEFT", l, "LEFT", 96, 0)
    local h = W.Text(right, 9, "muted"); h:SetPoint("LEFT", d, "RIGHT", 8, 0); h:SetPoint("RIGHT", right, "RIGHT", -4, 0)
    h:SetJustifyH("LEFT"); h:SetWordWrap(true); if h.SetMaxLines then h:SetMaxLines(2) end
    return { l = l, d = d, h = h, area = area }
  end
  p.partPvp = partRow("pvp", L.PART_PVP, p.notify)
  p.partPve = partRow("pve", L.PART_PVE, p.partPvp.l)

  -- bottom right: switch the addon off (guild master, while active)
  p.offLink = CreateFrame("Button", nil, p)
  p.offLink:SetPoint("BOTTOMRIGHT", 0, 0)
  p.offLink.text = W.Text(p.offLink, 10, "muted")
  p.offLink.text:SetPoint("RIGHT", 0, 0)
  p.offLink.text:SetText(L.GUIDE_OFF_LINK)
  p.offLink:SetSize(p.offLink.text:GetStringWidth() + 4, 18)
  p.offLink:SetScript("OnEnter", function(self) local c = th.title; self.text:SetTextColor(c[1], c[2], c[3]) end)
  p.offLink:SetScript("OnLeave", function(self) local c = th.muted; self.text:SetTextColor(c[1], c[2], c[3]) end)
  p.offLink:SetScript("OnClick", function() if ns.UIHelp then ns.UIHelp.ShowGuide("off") end end)
end

local function refresh(p)
  local th = T.Current()
  local pr = P.Get()
  local manager = G.IsManager()
  local leader = G.IsLeader()

  -- activation
  local marker = G.Marker()
  if not G.InGuild() or (ns.preview and not G.RealInGuild()) then
    p.actText:SetText(L.NO_GUILD)
    p.act:SetBackdropBorderColor(unpack(th.line))
  elseif marker then
    p.actText:SetText(L.SET_ACTIVE:format(G.Name(), marker))
    p.act:SetBackdropBorderColor(th.good[1], th.good[2], th.good[3], 1)
  else
    p.actText:SetText(leader and L.NOT_ACTIVE_GM or L.NOT_ACTIVE_MEMBER)
    p.act:SetBackdropBorderColor(th.accent[1], th.accent[2], th.accent[3], 1)
  end
  p.act:SetHeight(p.actText:GetStringHeight() + 18)
  p.mkMarker:SetShown(leader)
  p.offLink:SetShown(leader and marker ~= nil)
  p.recheck:ClearAllPoints()
  if leader then p.recheck:SetPoint("LEFT", p.mkMarker, "RIGHT", 6, 0) else p.recheck:SetPoint("TOPLEFT", p.act, "BOTTOMLEFT", 0, -6) end
  p.setupBtn:SetShown(leader and G.RealIsLeader() and not ns.demo)

  -- rights
  p.rank:Refresh()
  p.rank:SetEnabled(leader)
  p.higher:SetChecked(pr.managerHigher)
  p.higher:SetEnabled(leader)
  local who = pr.managerRank and (pr.managerRank .. " · " .. (G.rankNames[pr.managerRank] or pr.managerRankName or "?")) or L.SET_RANK_NONE
  p.rightsHint:SetText((manager and L.SET_YOU_MANAGER or L.SET_YOU_MEMBER) .. "  " .. L.SET_RIGHTS_NOW:format(who))

  -- points (do not overwrite while typing)
  local f = p.fields
  local function set(e, v) if not e:HasFocus() then e:SetText(tostring(v)) end end
  set(f.W_EVENT, pr.weights.event); set(f.W_HONOR, pr.weights.honor); set(f.W_ACH, pr.weights.ach)
  set(f.PVP_CAP, pr.pvpCap or 0)
  p.pvpMode:Refresh(); p.pvpMode:SetEnabled(manager)
  local isDate = pr.season == "date" and pr.seasonUntil
  if isDate and not p.seasonDate:HasFocus() then p.seasonDate:SetText(date("%d.%m.%Y", pr.seasonUntil)) end
  if not isDate and not p.seasonDate:HasFocus() then p.seasonDate:SetText(""); p.seasonDate:Hide() elseif isDate then p.seasonDate:Show() end
  p.seasonDate:SetEnabled(manager)
  set(f.P_PART, pr.pts.participate); set(f.P_LEAD, pr.pts.lead); set(f.P_LEADMIN, pr.pts.leadMin)
  set(p.bannerTh, table.concat(pr.banner or {}, " / "))
  for _, e in pairs(f) do e:SetEnabled(manager) end
  p.bannerTh:SetEnabled(manager)
  p.season:Refresh(); p.season:SetEnabled(manager)
  p.applyPts:SetShown(manager)

  -- event types
  local list = ns.Modules.AllTypes()
  for i, t in ipairs(list) do
    local c = p.types:Get(i)
    c:ClearAllPoints(); c:SetPoint("TOPLEFT", 2, -(i - 1) * 22 - 2)
    c.text:SetText(ns.Modules.TypeName(t.id) .. (t.missing and ("  " .. U.Color(U.WARN, L.MODULE_MISSING)) or ""))
    local mod = ns.Modules.modules[t.module]
    c.mod:SetText(mod and (mod.name or L[mod.nameKey]) or tostring(t.module or ""))
    c:SetChecked(P.IsTypeActive(t.id))
    c:SetEnabled(manager)
    c.typeId = t.id
    c:SetScript("OnClick", function(self)
      if not G.IsManager() then return end
      local on = not P.IsTypeActive(self.typeId)
      P.Update(function(pp) pp.activeTypes[self.typeId] = on end)
    end)
  end
  p.types:HideFrom(#list + 1)
  p.typesScroll:SetContentHeight(#list * 22 + 4)
  p.resetBtn:SetShown(manager)
  p.sendBtn:SetShown(manager)

  -- personal
  p.lang:Refresh()
  p.minimap:SetChecked(not ns.db.minimap.hide)
  p.silent:SetChecked(ns.db.silent)
  p.notify:SetChecked(ns.db.notify ~= false)
  for _, row in ipairs({ p.partPvp, p.partPve }) do
    local has = ns.Modules.Installed(row.area) and not ns.demo
    row.l:SetShown(has); row.d:SetShown(has); row.h:SetShown(has)
    if has then
      row.d:Refresh()
      row.h:SetText(L["PART_HINT_" .. row.area:upper() .. "_" .. ns.Part.Mine(row.area):upper()] or "")
    end
  end
end

UI.RegisterView("settings", {
  label = function() return L.SET_GENERAL end,
  group = "guild",
  build = build,
  refresh = refresh,
})
