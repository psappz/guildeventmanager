local ADDON, ns = ...
-- /gem debug tex (1.4.x): which of the game's textures this client really has.
-- Shows candidates for the new look (parchment, ledger, stone, dividers,
-- frames, icons) side by side with a number; a black or green tile means the
-- file is missing. A screenshot of this window decides what the design uses.
local W = ns.W
local TP = {}
ns.TexProbe = TP

local F = "file"
local A = "atlas"
TP.LIST = {
  -- paper / parchment
  { F, "Interface\\QuestFrame\\QuestBG", "quest parchment" },
  { F, "Interface\\QuestFrame\\QuestBackgroundParchment", "quest parchment 2" },
  { F, "Interface\\Stationery\\StationeryTest1", "letter paper" },
  { F, "Interface\\Stationery\\Stationery_ill1", "letter illuminated" },
  { F, "Interface\\Stationery\\Stationery_OG1", "letter Orgrimmar" },
  { F, "Interface\\Stationery\\Stationery_UC1", "letter Undercity" },
  { F, "Interface\\Spellbook\\Spellbook-Page-1", "spellbook page L" },
  { F, "Interface\\Spellbook\\Spellbook-Page-2", "spellbook page R" },
  { F, "Interface\\ItemTextFrame\\ItemText-Stone-TopLeft", "book stone" },
  { F, "Interface\\ItemTextFrame\\ItemText-Marble-TopLeft", "book marble" },
  { F, "Interface\\ItemTextFrame\\ItemText-Bronze-TopLeft", "book bronze" },
  { F, "Interface\\ItemTextFrame\\ItemText-Silver-TopLeft", "book silver" },
  { F, "Interface\\ACHIEVEMENTFRAME\\UI-Achievement-Parchment-Horizontal", "achievement parchment" },
  { F, "Interface\\ACHIEVEMENTFRAME\\UI-Achievement-StatsBackground", "achievement stats" },
  { F, "Interface\\ACHIEVEMENTFRAME\\UI-GuildAchievement-Parchment-Horizontal", "guild ach parchment" },
  { A, "QuestBG-Parchment", "atlas quest parchment" },
  { A, "parchmentpopup-background", "atlas parchment popup" },
  { A, "UI-Frame-Parchment-Background", "atlas parchment frame" },
  { A, "Professions-Recipe-Background", "atlas recipe background" },
  { A, "StoryHeader-BG", "atlas story header" },
  -- stone / wood / leather
  { F, "Interface\\FrameGeneral\\UI-Background-Rock", "rock" },
  { F, "Interface\\FrameGeneral\\UI-Background-Marble", "marble" },
  { F, "Interface\\ACHIEVEMENTFRAME\\UI-Achievement-WoodBorder", "wood border" },
  { F, "Interface\\ACHIEVEMENTFRAME\\UI-Achievement-MetalBorder", "metal border" },
  { F, "Interface\\GuildFrame\\GuildFrame", "guild frame" },
  { F, "Interface\\Collections\\CollectionsBackgroundTile", "collections tile" },
  { F, "Interface\\BankFrame\\Bank-Background", "bank background" },
  { F, "Interface\\TalentFrame\\TalentFrame-Parchment", "talent parchment" },
  { A, "collections-background-tile", "atlas collections tile" },
  { A, "UI-Achievement-Guild-Flag", "atlas guild flag" },
  -- dividers / lines
  { F, "Interface\\QuestFrame\\UI-HorizontalBreak", "quest break" },
  { F, "Interface\\DialogFrame\\UI-DialogBox-Divider", "dialog divider" },
  { F, "Interface\\Common\\UI-TooltipDivider-Transparent", "tooltip divider" },
  { F, "Interface\\MailFrame\\MailPopup-Divider", "mail divider" },
  { F, "Interface\\FriendsFrame\\UI-FriendsFrame-OnlineDivider", "friends divider" },
  { F, "Interface\\ACHIEVEMENTFRAME\\UI-Achievement-Header", "achievement header" },
  { A, "Campaign-QuestLog-LoreDivider", "atlas lore divider" },
  { A, "Options_HorizontalDivider", "atlas options divider" },
  { A, "UI-Character-Info-Line-Bounce", "atlas info line" },
  -- frames / borders
  { F, "Interface\\DialogFrame\\UI-DialogBox-Gold-Border", "gold border" },
  { F, "Interface\\DialogFrame\\UI-DialogBox-Border", "dialog border" },
  { F, "Interface\\Tooltips\\UI-Tooltip-Border", "tooltip border" },
  { F, "Interface\\ACHIEVEMENTFRAME\\UI-Achievement-IconFrame", "achievement icon frame" },
  { F, "Interface\\ACHIEVEMENTFRAME\\UI-Achievement-Shields", "achievement shields" },
  { F, "Interface\\ACHIEVEMENTFRAME\\UI-Achievement-TinyShield", "tiny shield" },
  { F, "Interface\\Buttons\\UI-Quickslot2", "slot" },
  { F, "Interface\\PaperDoll\\UI-Backpack-EmptySlot", "empty slot" },
  -- emblems / icons
  { F, "Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES", "class icons" },
  { F, "Interface\\PvPRankBadges\\PvPRank05", "pvp rank 5" },
  { F, "Interface\\PvPRankBadges\\PvPRank10", "pvp rank 10" },
  { F, "Interface\\TargetingFrame\\UI-TargetingFrame-Skull", "skull" },
  { F, "Interface\\WorldStateFrame\\HordeIcon", "horde icon" },
  { F, "Interface\\WorldStateFrame\\AllianceIcon", "alliance icon" },
  { F, "Interface\\Timer\\Horde-Logo", "horde logo" },
  { F, "Interface\\Timer\\Alliance-Logo", "alliance logo" },
  { F, "Interface\\Icons\\INV_Misc_Book_09", "icon book" },
  { F, "Interface\\Icons\\INV_Scroll_03", "icon scroll" },
  { F, "Interface\\Icons\\INV_Feather_05", "icon quill" },
  { F, "Interface\\Icons\\INV_Misc_Coin_02", "icon coin" },
  { F, "Interface\\Icons\\INV_Sword_04", "icon sword" },
  { F, "Interface\\Icons\\INV_Misc_Cup_02", "icon chalice" },
  { F, "Interface\\Icons\\Achievement_GuildPerk_EverybodysFriend", "icon guild perk" },
  { F, "Interface\\Icons\\INV_BannerPVP_01", "icon banner" },
  { A, "honorsystem-icon-prestige-1", "atlas prestige" },
  { A, "Quest-Campaign-Available", "atlas campaign" },
  -- 1.4.x: more letter papers (city stationery of both factions?)
  { F, "Interface\\Stationery\\Stationery_TB1", "letter Thunder Bluff" },
  { F, "Interface\\Stationery\\Stationery_Chr1", "letter Winter Veil" },
  { F, "Interface\\Stationery\\Stationery_Val1", "letter Valentine" },
  { F, "Interface\\Stationery\\Stationery_SW1", "letter Stormwind" },
  { F, "Interface\\Stationery\\Stationery_IF1", "letter Ironforge" },
  { F, "Interface\\Stationery\\Stationery_DN1", "letter Darnassus" },
  { F, "Interface\\Stationery\\Stationery_Darn1", "letter Darnassus 2" },
  { F, "Interface\\Stationery\\Stationery_Darnassus1", "letter Darnassus 3" },
  { F, "Interface\\Stationery\\Stationery_Storm1", "letter Stormwind 2" },
  { F, "Interface\\Stationery\\Stationery_Iron1", "letter Ironforge 2" },
  { F, "Interface\\Stationery\\Stationery_Org1", "letter Orgrimmar 2" },
  { F, "Interface\\Stationery\\Stationery_UND1", "letter Undercity 2" },
  { F, "Interface\\Stationery\\Stationery_SM1", "letter Silvermoon" },
  { F, "Interface\\Stationery\\Stationery_EX1", "letter Exodar" },
  { F, "Interface\\Stationery\\Stationery_Ally1", "letter Alliance" },
  { F, "Interface\\Stationery\\Stationery_Horde1", "letter Horde" },
  { F, "Interface\\Stationery\\Stationery_Gn1", "letter Gnomeregan" },
  { F, "Interface\\Stationery\\Stationery_ill21", "letter illuminated 2" },
  { F, "Interface\\Stationery\\Stationery_OG2", "letter Orgrimmar part 2" },
  { F, "Interface\\Stationery\\Stationery_UC2", "letter Undercity part 2" },
  { F, "Interface\\Stationery\\StationeryTest2", "letter paper part 2" },
}

local FONTS = {
  { "Fonts\\MORPHEUS.TTF", "Morpheus – Ehrenbuch der Gilde 1234" },
  { "Fonts\\FRIZQT__.TTF", "Friz Quadrata – Ehrenbuch der Gilde 1234" },
  { "Fonts\\SKURRI.TTF", "Skurri – Ehrenbuch der Gilde 1234" },
  { "Fonts\\ARIALN.TTF", "Arial Narrow – Ehrenbuch der Gilde 1234" },
}

local frame
local function build()
  local f = CreateFrame("Frame", "GuildEventManagerTexProbe", UIParent, "BackdropTemplate")
  f:SetSize(980, 640); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG")
  f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
  f:SetBackdropColor(0.12, 0.1, 0.09, 0.97); f:SetBackdropBorderColor(0.5, 0.42, 0.3, 1)
  f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOPLEFT", 10, -8); title:SetText("GEM texture test – please send a screenshot (scroll for more)")
  local close = CreateFrame("Button", nil, f, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", 0, 0)
  local sf = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", 8, -28); sf:SetPoint("BOTTOMRIGHT", -28, 8)
  local c = CreateFrame("Frame", nil, sf); c:SetSize(930, 10); sf:SetScrollChild(c)
  -- fonts
  local y = -4
  for _, x in ipairs(FONTS) do
    local fs = c:CreateFontString(nil, "OVERLAY")
    local ok = fs:SetFont(x[1], 16, "")
    if not ok then fs:SetFontObject(GameFontNormal) end
    fs:SetPoint("TOPLEFT", 4, y); fs:SetTextColor(0.95, 0.85, 0.6)
    fs:SetText((ok and "" or "[missing] ") .. x[2])
    y = y - 24
  end
  -- tiles
  local COLS, TW, TH = 6, 150, 118
  for i, x in ipairs(TP.LIST) do
    local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
    local t = CreateFrame("Button", nil, c, "BackdropTemplate")
    t:SetScript("OnClick", function() TP.Preview(i) end)
    t:SetSize(TW, TH); t:SetPoint("TOPLEFT", 4 + col * (TW + 4), y - 6 - row * (TH + 4))
    t:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    t:SetBackdropColor(0, 0.25, 0, 1); t:SetBackdropBorderColor(0.35, 0.3, 0.25, 1)
    local tex = t:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("TOPLEFT", 3, -3); tex:SetPoint("BOTTOMRIGHT", -3, 24)
    local missing = false
    if x[1] == A then
      local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(x[2])
      if info then tex:SetAtlas(x[2]) else missing = true end
    else
      local ok, res = pcall(tex.SetTexture, tex, x[2])
      if not ok or res == false then missing = true end
    end
    local lab = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lab:SetPoint("BOTTOMLEFT", 4, 4); lab:SetPoint("RIGHT", -4, 0); lab:SetJustifyH("LEFT"); lab:SetWordWrap(false)
    lab:SetText(i .. ". " .. x[3] .. (missing and " |cffff6060(missing)|r" or ""))
  end
  local rows = math.ceil(#TP.LIST / COLS)
  c:SetHeight(-y + 10 + rows * (TH + 4))
  return f
end

-- one texture large, as a page with sample text from the honour book (/gem debug tex 13 or a click on a tile)
local pv
function TP.Preview(i)
  local x = TP.LIST[tonumber(i) or 0]
  if not x then return end
  if not pv then
    pv = CreateFrame("Frame", "GuildEventManagerTexPreview", UIParent, "BackdropTemplate")
    pv:SetSize(900, 520); pv:SetPoint("CENTER"); pv:SetFrameStrata("FULLSCREEN_DIALOG")
    pv:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    pv:SetBackdropColor(0.08, 0.06, 0.05, 1); pv:SetBackdropBorderColor(0.6, 0.5, 0.3, 1)
    pv:EnableMouse(true); pv:SetMovable(true); pv:RegisterForDrag("LeftButton")
    pv:SetScript("OnDragStart", pv.StartMoving); pv:SetScript("OnDragStop", pv.StopMovingOrSizing)
    local close = CreateFrame("Button", nil, pv, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", 0, 0)
    pv.title = pv:CreateFontString(nil, "OVERLAY", "GameFontNormal"); pv.title:SetPoint("TOPLEFT", 10, -8)
    -- the texture as it is (left) and stretched to a page with text (right)
    pv.raw = pv:CreateTexture(nil, "ARTWORK"); pv.raw:SetPoint("TOPLEFT", 10, -32); pv.raw:SetSize(230, 230)
    pv.rawL = pv:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); pv.rawL:SetPoint("TOPLEFT", pv.raw, "BOTTOMLEFT", 0, -4)
    pv.rawL:SetText("as it is (square)")
    pv.page = pv:CreateTexture(nil, "ARTWORK"); pv.page:SetPoint("TOPLEFT", 252, -32); pv.page:SetPoint("BOTTOMRIGHT", -10, 10)
    local function fs(font, size, r, g, b)
      local s = pv:CreateFontString(nil, "OVERLAY"); s:SetFont(font, size, ""); s:SetTextColor(r, g, b); s:SetJustifyH("LEFT")
      return s
    end
    pv.h = fs("Fonts\\MORPHEUS.TTF", 24, 0.32, 0.1, 0.04); pv.h:SetPoint("TOPLEFT", pv.page, "TOPLEFT", 28, -24)
    pv.h:SetText("Dienstag, der 8. Dezember")
    pv.line = pv:CreateTexture(nil, "OVERLAY"); pv.line:SetColorTexture(0.45, 0.3, 0.15, 0.8); pv.line:SetHeight(1)
    pv.line:SetPoint("TOPLEFT", pv.h, "BOTTOMLEFT", 0, -6); pv.line:SetPoint("RIGHT", pv.page, "RIGHT", -28, 0)
    -- entries as rows of their own: time in the margin, deed icon, class icon,
    -- name in the class colour, the deed; a fine line and a faint band every other row
    local ROWS = {
      { "07:35", "Interface\\Icons\\INV_Sword_04", "PALADIN", "Pala Tschinkn", "erschlug Zerg Zergovich (50) im Sumpfland" },
      { "04:16", "Interface\\Icons\\INV_Misc_Coin_02", "MAGE", "Monaco Stenz", "setzte ein Kopfgeld auf Blumen Bärbel aus" },
      { "02:02", "Interface\\Icons\\INV_Misc_Book_09", "ROGUE", "Cillian Ósuile", "erreichte Stufe 60 – der erste Schurke auf 60" },
      { "01:40", "Interface\\Icons\\INV_Misc_Ribbon_01", "WARLOCK", "Evil Eyliz", "errang \"Viele Gesichter\"" },
      { "00:12", "Interface\\Icons\\INV_Sword_04", "WARRIOR", "Denz Peek", "erschlug Kayla Margot (58) in den Vorgebirgen" },
    }
    -- darker class colours for parchment (the game's are made for dark backgrounds)
    -- (1.4.x: darker and more saturated, the first ones were too pale)
    local INK = { PALADIN = { 0.48, 0.05, 0.28 }, MAGE = { 0.02, 0.24, 0.48 }, ROGUE = { 0.4, 0.3, 0.0 }, WARLOCK = { 0.28, 0.1, 0.48 },
      WARRIOR = { 0.38, 0.2, 0.05 } }
    -- ink on parchment: a light shadow below lifts the letters off the paper
    local function ink(s) s:SetShadowColor(1, 0.95, 0.8, 0.35); s:SetShadowOffset(1, -1) end
    local RH = 32
    for n, r in ipairs(ROWS) do
      local y = -10 - (n - 1) * RH
      local row = CreateFrame("Frame", nil, pv); row:SetHeight(RH)
      row:SetPoint("TOPLEFT", pv.line, "BOTTOMLEFT", 0, y); row:SetPoint("RIGHT", pv.page, "RIGHT", -28, 0)
      if n % 2 == 0 then
        local band = row:CreateTexture(nil, "BACKGROUND", nil, 1); band:SetAllPoints(); band:SetColorTexture(0.45, 0.28, 0.08, 0.08)
      end
      local sep = row:CreateTexture(nil, "ARTWORK"); sep:SetColorTexture(0.42, 0.27, 0.12, 0.45); sep:SetHeight(1)
      sep:SetPoint("BOTTOMLEFT"); sep:SetPoint("BOTTOMRIGHT")
      local tm = row:CreateFontString(nil, "OVERLAY"); tm:SetFont("Fonts\\FRIZQT__.TTF", 11, ""); tm:SetTextColor(0.36, 0.24, 0.12)
      tm:SetPoint("LEFT", row, "LEFT", 0, 0); tm:SetWidth(38); tm:SetJustifyH("LEFT"); tm:SetText(r[1]); ink(tm)
      local ic = row:CreateTexture(nil, "ARTWORK"); ic:SetSize(20, 20); ic:SetPoint("LEFT", 42, 0); ic:SetTexture(r[2]); ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      local cl = row:CreateTexture(nil, "ARTWORK"); cl:SetSize(16, 16); cl:SetPoint("LEFT", ic, "RIGHT", 6, 0)
      -- the class icon: the game's atlas (the old sheet has another layout on this client)
      local atlas = "classicon-" .. r[3]:lower()
      if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then cl:SetAtlas(atlas)
      else
        cl:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        local tc = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[r[3]]
        if tc then cl:SetTexCoord(unpack(tc)) end
      end
      local c = INK[r[3]] or { 0.3, 0.15, 0.05 }
      local nm = row:CreateFontString(nil, "OVERLAY"); nm:SetFont("Fonts\\FRIZQT__.TTF", 14, ""); nm:SetTextColor(c[1], c[2], c[3])
      nm:SetPoint("LEFT", cl, "RIGHT", 7, 0); nm:SetText(r[4]); ink(nm)
      local tx = row:CreateFontString(nil, "OVERLAY"); tx:SetFont("Fonts\\FRIZQT__.TTF", 14, ""); tx:SetTextColor(0.1, 0.06, 0.02)
      tx:SetPoint("LEFT", nm, "RIGHT", 6, 0); ink(tx)
      tx:SetPoint("RIGHT", row, "RIGHT", -2, 0); tx:SetWordWrap(false); tx:SetText(r[5])
    end
    pv.rawText = fs("Fonts\\MORPHEUS.TTF", 13, 0.35, 0.16, 0.08); pv.rawText:SetPoint("CENTER", pv.raw, "CENTER", 0, 0); pv.rawText:SetText("Ehrenbuch")
  end
  local missing
  for _, tex in ipairs({ pv.raw, pv.page }) do
    if x[1] == A then
      if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(x[2]) then tex:SetAtlas(x[2]) else missing = true end
    else
      tex:SetTexture(x[2]); tex:SetTexCoord(0, 1, 0, 1)
    end
  end
  pv.title:SetText(i .. ". " .. x[3] .. "  –  " .. x[2] .. (missing and "  (missing)" or ""))
  pv:Show()
end

function TP.Show()
  frame = frame or build()
  frame:Show()
end

ns.DebugExt = ns.DebugExt or {}
ns.DebugExt.tex = function(rest)
  local n = tonumber((rest or ""):match("%d+"))
  if n then TP.Preview(n) else TP.Show() end
end

---------------------------------------------------------------------------
-- /gem debug frames (1.4.x): window frames of the game for the main window.
-- Nine-slice layouts (the game's own frames: wood, metal, faction frames) and
-- classic border files, each on a small sample window with a number.
---------------------------------------------------------------------------
TP.FRAMES = {
  { "ns", "BFAMissionHorde" }, { "ns", "BFAMissionAlliance" }, { "ns", "BFAMissionNeutral" },
  { "ns", "WoodenNeutralFrameTemplate" }, { "ns", "GenericMetal" }, { "ns", "Dialog" },
  { "ns", "PortraitFrameTemplate" }, { "ns", "ButtonFrameTemplateNoPortrait" }, { "ns", "InsetFrameTemplate" },
  { "ns", "CharacterCreateDropdown" }, { "ns", "ChatBubble" }, { "ns", "TooltipDefaultLayout" },
  { "ns", "CovenantMissionFrame" }, { "ns", "Runeforge" }, { "ns", "ThreeSliceVerticalLayout" },
  { "bd", "Interface\\DialogFrame\\UI-DialogBox-Gold-Border", 32 }, { "bd", "Interface\\DialogFrame\\UI-DialogBox-Border", 32 },
  { "bd", "Interface\\Tooltips\\UI-Tooltip-Border", 16 }, { "bd", "Interface\\FriendsFrame\\UI-Toast-Border", 12 },
  { "bd", "Interface\\ACHIEVEMENTFRAME\\UI-Achievement-WoodBorder", 32 }, { "bd", "Interface\\ACHIEVEMENTFRAME\\UI-Achievement-MetalBorder", 32 },
  { "bd", "Interface\\LFGFrame\\LFGBorder", 16 }, { "bd", "Interface\\GLUES\\COMMON\\TextPanel-Border", 32 },
}

local fr
function TP.Frames()
  if fr then fr:Show(); return end
  fr = CreateFrame("Frame", "GuildEventManagerFrameProbe", UIParent, "BackdropTemplate")
  fr:SetSize(1000, 640); fr:SetPoint("CENTER"); fr:SetFrameStrata("DIALOG")
  fr:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
  fr:SetBackdropColor(0.1, 0.09, 0.08, 0.98); fr:SetBackdropBorderColor(0.5, 0.42, 0.3, 1)
  fr:EnableMouse(true); fr:SetMovable(true); fr:RegisterForDrag("LeftButton")
  fr:SetScript("OnDragStart", fr.StartMoving); fr:SetScript("OnDragStop", fr.StopMovingOrSizing)
  local t = fr:CreateFontString(nil, "OVERLAY", "GameFontNormal"); t:SetPoint("TOPLEFT", 10, -8)
  t:SetText("GEM window frames – please send a screenshot")
  local close = CreateFrame("Button", nil, fr, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", 0, 0)
  local COLS, TW, TH = 5, 186, 112
  for i, x in ipairs(TP.FRAMES) do
    local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
    local s = CreateFrame("Frame", nil, fr, "BackdropTemplate")
    s:SetSize(TW - 20, TH - 26); s:SetPoint("TOPLEFT", 20 + col * (TW + 10), -44 - row * (TH + 18))
    local bg = s:CreateTexture(nil, "BACKGROUND", nil, -8); bg:SetAllPoints(); bg:SetColorTexture(0.25, 0.2, 0.17, 1)
    local ok = false
    if x[1] == "ns" then
      if NineSliceUtil and NineSliceLayouts and NineSliceLayouts[x[2]] then
        ok = pcall(NineSliceUtil.ApplyLayoutByName, s, x[2])
      end
    else
      ok = pcall(s.SetBackdrop, s, { edgeFile = x[2], edgeSize = x[3], insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    end
    local lab = fr:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lab:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 0, -4); lab:SetWidth(TW); lab:SetJustifyH("LEFT"); lab:SetWordWrap(false)
    local name = x[2]:match("([^\\]+)$")
    lab:SetText(i .. ". " .. name .. (ok and "" or " |cffff6060(missing)|r"))
  end
  fr:Show()
end
ns.DebugExt.frames = function() TP.Frames() end

---------------------------------------------------------------------------
-- /gem debug views (1.4.x): pictures of the capitals for the banner page –
-- loading screens and the painted city maps, whatever this client has.
---------------------------------------------------------------------------
local LS = "Interface\\Glues\\LoadingScreens\\"
TP.VIEWS = {
  { F, LS .. "LoadScreenOrgrimmar", "Orgrimmar" }, { F, LS .. "LoadScreenOrgrimmar2", "Orgrimmar 2" },
  { F, LS .. "LoadingScreen_Orgrimmar", "Orgrimmar 3" }, { F, LS .. "LoadScreenOrgrimmarRaid", "Siege of Orgrimmar" },
  { F, LS .. "LoadScreenSiegeOfOrgrimmar", "Siege of Orgrimmar 2" }, { F, LS .. "LoadScreenOrgrimmarCataclysm", "Orgrimmar (Cata)" },
  { F, LS .. "LoadScreenDurotar", "Durotar" }, { F, LS .. "LoadScreenKalimdor", "Kalimdor" }, { F, LS .. "LoadScreenKalimdor1", "Kalimdor 1" },
  { F, LS .. "LoadScreenKalimdor2", "Kalimdor 2" }, { F, LS .. "LoadScreenUndercity", "Undercity" }, { F, LS .. "LoadScreenThunderBluff", "Thunder Bluff" },
  { F, LS .. "LoadScreenStormwind", "Stormwind" }, { F, LS .. "LoadScreenStormwind2", "Stormwind 2" }, { F, LS .. "LoadScreenStormwindRaid", "Stormwind raid" },
  { F, LS .. "LoadScreenIronforge", "Ironforge" }, { F, LS .. "LoadScreenDarnassus", "Darnassus" },
  { F, LS .. "LoadScreenEasternKingdom", "Eastern Kingdoms" }, { F, LS .. "LoadScreenEasternKingdom1", "Eastern Kingdoms 1" },
  { F, LS .. "LoadScreenEasternKingdom2", "Eastern Kingdoms 2" },
  { F, "Interface\\WorldMap\\Orgrimmar\\Orgrimmar1", "Orgrimmar map 1" }, { F, "Interface\\WorldMap\\Orgrimmar\\Orgrimmar6", "Orgrimmar map 6" },
  { F, "Interface\\WorldMap\\Stormwind\\Stormwind1", "Stormwind map 1" }, { F, "Interface\\WorldMap\\Stormwind\\Stormwind6", "Stormwind map 6" },
}
local vw
function TP.Views()
  if vw then vw:Show(); return end
  vw = CreateFrame("Frame", "GuildEventManagerViewProbe", UIParent, "BackdropTemplate")
  vw:SetSize(1000, 660); vw:SetPoint("CENTER"); vw:SetFrameStrata("DIALOG")
  vw:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
  vw:SetBackdropColor(0.1, 0.09, 0.08, 0.98); vw:SetBackdropBorderColor(0.5, 0.42, 0.3, 1)
  vw:EnableMouse(true); vw:SetMovable(true); vw:RegisterForDrag("LeftButton")
  vw:SetScript("OnDragStart", vw.StartMoving); vw:SetScript("OnDragStop", vw.StopMovingOrSizing)
  local t = vw:CreateFontString(nil, "OVERLAY", "GameFontNormal"); t:SetPoint("TOPLEFT", 10, -8)
  t:SetText("GEM city views – please send a screenshot (scroll for more)")
  local close = CreateFrame("Button", nil, vw, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", 0, 0)
  local sf = CreateFrame("ScrollFrame", nil, vw, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", 8, -28); sf:SetPoint("BOTTOMRIGHT", -28, 8)
  local c = CreateFrame("Frame", nil, sf); c:SetSize(950, 10); sf:SetScrollChild(c)
  local COLS, TW, TH = 4, 230, 150
  for i, x in ipairs(TP.VIEWS) do
    local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
    local tile = CreateFrame("Frame", nil, c, "BackdropTemplate")
    tile:SetSize(TW, TH); tile:SetPoint("TOPLEFT", 4 + col * (TW + 8), -4 - row * (TH + 26))
    tile:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" }); tile:SetBackdropColor(0, 0.25, 0, 1)
    local tex = tile:CreateTexture(nil, "ARTWORK"); tex:SetAllPoints()
    local ok, res = pcall(tex.SetTexture, tex, x[2])
    local lab = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lab:SetPoint("TOPLEFT", tile, "BOTTOMLEFT", 0, -3)
    lab:SetText(i .. ". " .. x[3] .. ((not ok or res == false) and " |cffff6060(missing)|r" or ""))
  end
  c:SetHeight(math.ceil(#TP.VIEWS / COLS) * (TH + 26) + 10)
  vw:Show()
end
ns.DebugExt.views = function() TP.Views() end
