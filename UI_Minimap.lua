local ADDON, ns = ...
-- Minimap button (LibDBIcon) and Blizzard addon compartment.
local U, G, T = ns.U, ns.Guild, ns.Theme
local MM = {}
ns.Minimap = MM

local NAME = "GuildEventManager"
local ICON = "Interface\\AddOns\\GuildEventManager\\Media\\gem_banner"   -- the guild banner (logo)
local ICON_DOT = "Interface\\AddOns\\GuildEventManager\\Media\\gem_banner_dot"   -- with a red dot: unread notices (1.0)

function MM.StatusLines()
  local L = ns.L
  local lines = {}
  if not G.InGuild() then
    lines[#lines + 1] = { L.NO_GUILD_SHORT, 0.62, 0.71, 0.78 }
    return lines
  end
  if not G.IsActivated() then
    lines[#lines + 1] = { L.STATUS_INACTIVE, 0.94, 0.71, 0.35 }
    return lines
  end
  local running, planned, nextE = 0, 0, nil
  for _, e in ipairs(ns.Events.List()) do
    if e.status == "running" then running = running + 1
    elseif e.status == "planned" then
      planned = planned + 1
      if not nextE or (e.start or 0) < (nextE.start or 0) then nextE = e end
    end
  end
  lines[#lines + 1] = { L.STATUS_EVENTS:format(running, planned), 1, 1, 1 }
  if nextE then lines[#lines + 1] = { L.STATUS_NEXT:format(nextE.name, U.FormatTime(nextE.start)), 1, 0.82, 0 } end
  local b = ns.Points.Banner()
  lines[#lines + 1] = { L.BANNER_LEVEL:format(T.Word("BANNER"), b.level, T.Tier(b.level)), 0.9, 0.73, 0.36 }
  local me = ns.Points.Totals("season")[G.MyKey()]
  lines[#lines + 1] = { L.STATUS_ME:format(me and math.floor(me.total) or 0), 0.56, 0.89, 0.62 }
  return lines
end

local function fillTooltip(tt)
  tt:AddLine("GuildEventManager", 0.83, 0.69, 0.22)
  for _, l in ipairs(MM.StatusLines()) do tt:AddLine(l[1], l[2], l[3], l[4], true) end
  local unread = ns.Notices and ns.Notices.Unread() or 0
  if unread > 0 then tt:AddLine(ns.L.MINIMAP_UNREAD:format(unread), 1, 0.45, 0.35, true) end
  tt:AddLine(" ")
  tt:AddLine(ns.L.MINIMAP_TIP, 0.62, 0.71, 0.78, true)
end

local function click(button)
  if button == "RightButton" then ns.UI.Toggle("banner")
  elseif button == "MiddleButton" then ns.UI.Toggle("settings")
  else ns.UI.Toggle() end
end

function MM.Create()
  if MM.created then return end
  local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
  local DBI = LibStub and LibStub("LibDBIcon-1.0", true)
  if not (LDB and DBI) then return end
  MM.created = true
  local obj = LDB:NewDataObject(NAME, {
    type = "launcher", label = NAME, icon = ICON,
    OnClick = function(_, button) ns.SafeCall("minimapClick", click, button) end,
    OnTooltipShow = function(tt) ns.SafeCall("minimapTip", fillTooltip, tt) end,
  })
  local m = ns.db.minimap
  m.minimapPos = m.minimapPos or 215
  DBI:Register(NAME, obj, m)
  MM.icon = DBI
  MM.obj = obj
  MM.UpdateDot()
  MM.UpdateCrest()
end

-- 1.4.x: the button shows the guild's own emblem on a small shield (as in the
-- window header); without a tabard it keeps the addon's banner logo
function MM.UpdateCrest()
  local DBI = MM.icon
  local btn = DBI and DBI.GetMinimapButton and DBI:GetMinimapButton(NAME)
  if not btn or not btn.icon then return end
  if not btn.gemFill then
    local W = ns.W
    btn.gemFill = btn:CreateTexture(nil, "ARTWORK", nil, 1); btn.gemFill:SetTexture(W.Icon("shield_fill"))
    btn.gemEmblem = btn:CreateTexture(nil, "ARTWORK", nil, 2)
    btn.gemRim = btn:CreateTexture(nil, "ARTWORK", nil, 3); btn.gemRim:SetTexture(W.Icon("shield_rim"))
    btn.gemFill:SetSize(20, 20); btn.gemRim:SetSize(20, 20); btn.gemEmblem:SetSize(11, 11)
    for _, t in ipairs({ btn.gemFill, btn.gemRim }) do t:SetPoint("CENTER", btn.icon, "CENTER", 0, 0) end
    btn.gemEmblem:SetPoint("CENTER", btn.icon, "CENTER", 0, 0.5)
    btn.gemDot = btn:CreateTexture(nil, "OVERLAY", nil, 7); btn.gemDot:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    btn.gemDot:SetSize(7, 7); btn.gemDot:SetPoint("CENTER", btn.icon, "TOPRIGHT", -2, -2); btn.gemDot:SetVertexColor(0.9, 0.12, 0.08)
    local hide = CreateFrame("Frame", nil, btn); hide:Hide()
    btn.gemBg = hide:CreateTexture(); btn.gemBo = hide:CreateTexture()
  end
  local t = G.InGuild() and ns.Tabard and ns.Tabard.Read()
  local ok = false
  if t and t.bg and SetLargeGuildTabardTextures then
    ok = pcall(SetLargeGuildTabardTextures, "player", btn.gemEmblem, btn.gemBg, btn.gemBo)
    local c = t.bg
    btn.gemFill:SetVertexColor(math.min(1, c[1] * 1.3 + 0.08), math.min(1, c[2] * 1.3 + 0.08), math.min(1, c[3] * 1.3 + 0.08))
  end
  MM.crestOn = ok
  btn.gemFill:SetShown(ok); btn.gemEmblem:SetShown(ok); btn.gemRim:SetShown(ok)
  btn.icon:SetAlpha(ok and 0 or 1)
  btn.gemDot:SetShown(ok and (ns.Notices and ns.Notices.Unread() or 0) > 0)
end
do
  local ev = CreateFrame("Frame")
  ev:RegisterEvent("PLAYER_GUILD_UPDATE"); ev:RegisterEvent("PLAYER_ENTERING_WORLD")
  ev:SetScript("OnEvent", function() if MM.created then ns.Schedule("gemMinimapCrest", 2, function() ns.SafeCall("minimapCrest", MM.UpdateCrest) end) end end)
end

-- red dot on the minimap button while notices are unread (1.0)
function MM.UpdateDot()
  if not MM.obj then return end
  local want = (ns.Notices and ns.Notices.Unread() or 0) > 0 and ICON_DOT or ICON
  if MM.obj.icon ~= want then MM.obj.icon = want end
  if MM.crestOn then MM.UpdateCrest() end
end
ns.On("NOTICE", function() ns.SafeCall("minimapDot", MM.UpdateDot) end)
ns.On("WINDOW_OPENED", function() ns.Schedule("gemMinimapDot", 1, function() ns.SafeCall("minimapDot", MM.UpdateDot) end) end)

function MM.ToggleShown()
  if not MM.icon then return end
  local m = ns.db.minimap
  m.hide = not m.hide
  if m.hide then MM.icon:Hide(NAME); U.Print(ns.L.MINIMAP_HIDDEN)
  else MM.icon:Show(NAME); U.Print(ns.L.MINIMAP_SHOWN) end
end

function GuildEventManager_OnAddonCompartmentClick(_, button) ns.SafeCall("compartment", click, button) end
function GuildEventManager_OnAddonCompartmentEnter(_, frame)
  GameTooltip:SetOwner(frame, "ANCHOR_LEFT")
  ns.SafeCall("compartmentTip", fillTooltip, GameTooltip)
  GameTooltip:Show()
end
function GuildEventManager_OnAddonCompartmentLeave() GameTooltip:Hide() end
