local ADDON, K = ...
-- GuildEventManager Marketplace (0.1), part 1 – built only on the public API.
--
--  * Book of professions: every client reads its own professions (skill) and
--    recipes when the profession window opens and tells the guild: only item
--    or spell ids, only when something changed. Search "who can make X?"
--    with online state, gaps of the guild, recipes only one person knows.
--  * Guild stock: the guild bank (read when a member opens it) and bank
--    characters (bags and bank, when they are logged in), with the date.
-- Nothing is traded by the addon: goods and gold change hands in the trade window.
local API = GuildEventManagerAPI
if not API then return end
K.API, K.L, K.MOD = API, API.L, "market"
local L, MOD = API.L, "market"

---------------------------------------------------------------------------
-- Storage (per account, per guild)
---------------------------------------------------------------------------
function K.Data()
  if K.demo and API.IsDemo() then return K.demo end
  local s = API.Storage(MOD)
  local g = API.GuildName() or "?"
  s.guilds = s.guilds or {}
  s.guilds[g] = s.guilds[g] or { book = {}, stock = {} }
  return s.guilds[g]
end

-- book[charKey] = { v, profs = { [prof] = { r = rank, m = max, ids = { "i123", "s456" } } } }
-- stock[source] = { v, by, kind = "gbank"|"char", name, items = { [itemId] = count } }

local function safe(fn, ...)
  if type(fn) ~= "function" then return nil end
  local r = { pcall(fn, ...) }
  if not r[1] then return nil end
  return unpack(r, 2)
end
K.Safe = safe

local function itemIdOf(link) return link and tonumber(tostring(link):match("item:(%d+)")) or nil end

---------------------------------------------------------------------------
-- Names (from the client, any language)
---------------------------------------------------------------------------
-- Item names come from the server: an item this client has not seen yet has
-- no name. They are asked for and kept in a cache (per account), so the
-- search finds them from then on. K.pending counts names still on their way.
-- per client language (28.11.): a cache filled under another game language
-- gave mixed names (English and German in one list)
K.asked, K.failed = {}, {}     -- item id -> time asked / true (1.1.2)
local function names()
  local s = API.Storage(MOD)
  s.names = nil   -- old cache without language
  local loc = (GetLocale and GetLocale()) or "enUS"
  s.namesL = s.namesL or {}
  s.namesL[loc] = s.namesL[loc] or {}
  return s.namesL[loc]
end
K.Names = names

function K.NameOf(tok)
  tok = tostring(tok)
  local cache = names()
  if cache[tok] then return cache[tok], true end
  local kind, id = tok:match("^(%a)(%d+)$")
  id = tonumber(id)
  if not id then return tok, true end
  local n
  if kind == "i" then
    n = safe(C_Item and C_Item.GetItemNameByID, id) or safe(GetItemInfo, id)
    if not n then
      -- 1.1.2: each item is asked for once (again after 30 s at the earliest); one
      -- the server cannot load is not asked for again this session
      local now = GetTime()
      if not K.failed[id] and (not K.asked[id] or now - K.asked[id] > 30) then
        K.asked[id] = now
        if C_Item and C_Item.RequestLoadItemDataByID then safe(C_Item.RequestLoadItemDataByID, id) end
      end
      K.pending = (K.pending or 0) + 1
    end
  else
    n = safe(C_Spell and C_Spell.GetSpellName, id) or safe(GetSpellInfo, id)
  end
  if type(n) == "string" and n ~= "" then cache[tok] = n; return n, true end
  return "#" .. id, false
end

---------------------------------------------------------------------------
-- Own professions and recipes
---------------------------------------------------------------------------
local function mine()
  local d = K.Data()
  local me = API.PlayerKey()
  d.book[me] = d.book[me] or { v = 0, profs = {} }
  if not K.normalized then
    K.normalized = true
    for _, b in pairs(d.book) do K.Normalize(b) end
  end
  return d.book[me]
end

-- skill of every profession (also those without a window, e.g. fishing)
local function readSkills()
  local out = {}
  if GetNumSkillLines and GetSkillLineInfo then
    for i = 1, (safe(GetNumSkillLines) or 0) do
      local name, header, _, rank, _, _, max = safe(GetSkillLineInfo, i)
      if name and not header and tonumber(rank) and tonumber(max) and tonumber(max) >= 75 and K.IsProfession(name) then
        out[K.ProfKey(name)] = { r = tonumber(rank), m = tonumber(max) }
      end
    end
  end
  if next(out) == nil and GetProfessions and GetProfessionInfo then
    for _, idx in ipairs({ safe(GetProfessions) }) do
      if idx then
        local name, _, rank, max = safe(GetProfessionInfo, idx)
        if name then out[K.ProfKey(name) or name] = { r = tonumber(rank), m = tonumber(max) } end
      end
    end
  end
  return out
end

-- Professions are kept under a key that does not depend on the language
-- (27.11.: a client or addon language change gave every profession twice).
-- The names of all six client languages lead to the key; the page shows the
-- name in the addon language.
K.PROF_KEYS = { "MK_P_ALCH", "MK_P_BS", "MK_P_ENCH", "MK_P_ENG", "MK_P_HERB", "MK_P_LW", "MK_P_MINE", "MK_P_SKIN", "MK_P_TAIL", "MK_P_COOK", "MK_P_FA", "MK_P_FISH" }
local NAMES = {
  MK_P_ALCH = { "Alchemy", "Alchemie", "Alchimie", "Alquimia", "Alchimia" },
  MK_P_BS = { "Blacksmithing", "Schmiedekunst", "Forge", "Herrería", "Forgiatura", "Ferraria" },
  MK_P_ENCH = { "Enchanting", "Verzauberkunst", "Enchantement", "Encantamiento", "Incantamento", "Encantamento" },
  MK_P_ENG = { "Engineering", "Ingenieurskunst", "Ingénierie", "Ingeniería", "Ingegneria", "Engenharia" },
  MK_P_HERB = { "Herbalism", "Kräuterkunde", "Herboristerie", "Herboristería", "Erbalismo", "Herborismo" },
  MK_P_LW = { "Leatherworking", "Lederverarbeitung", "Travail du cuir", "Peletería", "Conciatura", "Couraria" },
  MK_P_MINE = { "Mining", "Bergbau", "Minage", "Minería", "Estrazione", "Mineração" },
  MK_P_SKIN = { "Skinning", "Kürschnerei", "Dépeçage", "Desuello", "Scuoiatura", "Esfolamento" },
  MK_P_TAIL = { "Tailoring", "Schneiderei", "Couture", "Sastrería", "Sartoria", "Alfaiataria" },
  MK_P_COOK = { "Cooking", "Kochkunst", "Cuisine", "Cocina", "Cucina", "Culinária" },
  MK_P_FA = { "First Aid", "Erste Hilfe", "Secourisme", "Primeros auxilios", "Primo Soccorso", "Primeiros Socorros" },
  MK_P_FISH = { "Fishing", "Angeln", "Pêche", "Pesca" },
  -- 5.12.: poisons (rogues) were kept under the name of the client that sent them ("Gifte" in an English client);
  -- not in PROF_KEYS: nobody is missing a class skill
  MK_P_POISON = { "Poisons", "Gifte", "Venenos", "Veleni" },
}
local byName = {}
for key, list in pairs(NAMES) do for _, n in ipairs(list) do byName[n:lower()] = key end end

-- key of a profession name in any language (a key stays a key); nil if unknown
function K.ProfKey(name)
  if type(name) ~= "string" or name == "" then return nil end
  if NAMES[name] then return name end
  return byName[name:lower()] or (L.MK_P_ALCH and (function()
    for _, k in ipairs(K.PROF_KEYS) do if L[k] == name then return k end end
  end)()) or nil
end
-- name in the addon language
function K.ProfName(key) return (NAMES[key] and L[key]) or tostring(key) end
function K.IsProfession(name) return K.ProfKey(name) ~= nil end

-- merge a book: every profession under its key (also data saved before 27.11.)
function K.Normalize(b)
  if type(b) ~= "table" or type(b.profs) ~= "table" then return end
  local out = {}
  for name, p in pairs(b.profs) do
    local key = K.ProfKey(name) or name
    local x = out[key]
    if not x then out[key] = p
    else
      if #(p.ids or {}) > #(x.ids or {}) then x.ids = p.ids end
      x.r = math.max(tonumber(x.r) or 0, tonumber(p.r) or 0)
      x.m = math.max(tonumber(x.m) or 0, tonumber(p.m) or 0)
    end
  end
  b.profs = out
end

-- recipes of the open window. Three ways, whichever this client offers:
-- the classic trade skill and craft functions, or C_TradeSkillUI (new engine).
-- The name in the window is kept in the name cache right away.
local function remember(tok, name)
  if tok and type(name) == "string" and name ~= "" then names()[tok] = names()[tok] or name end
end

-- materials of a recipe: { { itemId, count } }, kept per account (game data, the same for every guild)
local function mats()
  local s = API.Storage(MOD)
  s.mats = s.mats or {}
  return s.mats
end
K.MatsStore = mats

local function keepMats(tok, list)
  if tok and #list > 0 then mats()[tok] = list end
end

local function readModern()
  local T = C_TradeSkillUI
  if not (T and T.GetAllRecipeIDs) then return nil end
  -- 6.12.: a linked profession (chat link, guild roster, guild crafting) shows
  -- another player's recipes: never read it into the own book
  if safe(T.IsTradeSkillLinked) or safe(T.IsTradeSkillGuild) or safe(T.IsTradeSkillGuildMember) or safe(T.IsNPCCrafting) then return nil end
  local prof, rank, max
  local info = safe(T.GetBaseProfessionInfo) or safe(T.GetChildProfessionInfo)
  if type(info) == "table" then
    prof = info.professionName or info.parentProfessionName
    rank, max = tonumber(info.skillLevel), tonumber(info.maxSkillLevel)
  end
  if type(prof) ~= "string" or prof == "" or prof == "UNKNOWN" then return nil end
  local ids = {}
  for _, rid in ipairs(safe(T.GetAllRecipeIDs) or {}) do
    local r = safe(T.GetRecipeInfo, rid)
    if type(r) == "table" and r.learned ~= false and r.type ~= "header" and r.type ~= "subheader" then
      local item
      local out = safe(T.GetRecipeOutputItemData, rid)
      if type(out) == "table" then item = tonumber(out.itemID) end
      if not item then item = itemIdOf(safe(T.GetRecipeItemLink, rid)) end
      local tok = item and ("i" .. item) or ("s" .. rid)
      ids[#ids + 1] = tok
      remember(tok, r.name)
      -- materials from the recipe's schematic (basic reagents)
      local sch = safe(T.GetRecipeSchematic, rid, false)
      local list = {}
      for _, slot in ipairs(type(sch) == "table" and type(sch.reagentSlotSchematics) == "table" and sch.reagentSlotSchematics or {}) do
        local re = type(slot.reagents) == "table" and slot.reagents[1]
        local id = re and tonumber(re.itemID)
        if id and tonumber(slot.quantityRequired) and (slot.reagentType == nil or slot.reagentType == 1) then
          list[#list + 1] = { id, tonumber(slot.quantityRequired) }
        end
      end
      keepMats(tok, list)
    end
  end
  return prof, rank, max, ids
end

-- 1.1.2: WoW Forever has only C_TradeSkillUI (/gem debug market: no classic
-- trade skill and no craft API); the classic paths are gone
local function readWindow()
  local prof, rank, max, ids = readModern()
  if prof and ids and #ids > 0 then return prof, rank, max, ids end
end
K.ReadWindowRaw = readWindow

local function same(a, b)
  if #a ~= #b then return false end
  local set = {}
  for _, x in ipairs(a) do set[x] = true end
  for _, x in ipairs(b) do if not set[x] then return false end end
  return true
end

-- keys of the own professions, for the receivers to drop the others
local function ownKeys(b)
  local out = {}
  for k in pairs(b.profs) do out[#out + 1] = k end
  table.sort(out)
  return out
end

local function send(prof)
  local b = mine()
  local p = b.profs[prof]
  if not p or not API.CanSend() then return end
  API.Send(MOD, "PROF", { p = prof, r = p.r, m = p.m, ids = p.ids, v = b.v, all = ownKeys(b) })
end

function K.ReadSkills()
  local b, changed = mine(), false
  local skills = readSkills()
  for name, x in pairs(skills) do
    local p = b.profs[name] or { ids = {} }
    if p.r ~= x.r or p.m ~= x.m then p.r, p.m = x.r, x.m; b.profs[name] = p; changed = true; K.dirty = K.dirty or {}; K.dirty[name] = true end
  end
  -- 6.12.: a profession the player does not have (stored from another
  -- player's window, or unlearned) leaves the book; only when the skill list was read
  if next(skills) then
    for name in pairs(b.profs) do
      if not skills[name] then
        b.profs[name] = nil; changed = true
        K.dirty = K.dirty or {}
        local any = next(b.profs)
        if any then K.dirty[any] = true else K.dropAll = true end
      end
    end
  end
  if changed then b.v = API.Now() end
end

function K.ReadWindow()
  local prof, rank, max, ids = readWindow()
  if not prof then return end
  prof = K.ProfKey(prof) or prof
  local own = readSkills()
  if next(own) and not own[prof] then return end
  local b = mine()
  local p = b.profs[prof] or { ids = {} }
  if p.r ~= rank or p.m ~= max or not same(p.ids or {}, ids) then
    p.r, p.m, p.ids = rank, max, ids
    b.profs[prof] = p
    b.v = API.Now()
    API.Schedule("gemMkSend" .. prof, 3, function() send(prof) end)
    API.Refresh()
  end
end

-- after login: tell the guild what changed since the last time
local function sendChanged()
  for prof in pairs(K.dirty or {}) do send(prof) end
  K.dirty = nil
  if K.dropAll and API.CanSend() then API.Send(MOD, "PROF", { none = true, v = mine().v, all = {} }); K.dropAll = nil end
end

API.Listen(MOD, "PROF", function(data, from)
  if type(data) ~= "table" or not from or from == API.PlayerKey() then return end
  local d = K.Data()
  local b = d.book[from] or { v = 0, profs = {} }
  -- 6.12.: the sender's own professions; every other one is gone
  if type(data.all) == "table" then
    local keep = {}
    for _, k in ipairs(data.all) do if type(k) == "string" then keep[K.ProfKey(k) or k] = true end end
    if type(data.p) == "string" then keep[K.ProfKey(data.p) or data.p] = true end
    for k in pairs(b.profs) do if not keep[k] then b.profs[k] = nil end end
  end
  if type(data.p) ~= "string" then d.book[from] = b; API.Refresh(); return end
  local ids = {}
  for _, x in ipairs(type(data.ids) == "table" and data.ids or {}) do
    if type(x) == "string" and x:match("^[is]%d+$") and #ids < 600 then ids[#ids + 1] = x end
  end
  local key = K.ProfKey(data.p) or data.p:sub(1, 40)
  local old = b.profs[key]
  if old and #(old.ids or {}) > #ids and #ids == 0 then ids = old.ids end   -- a skill-only update keeps the recipes
  b.profs[key] = { r = tonumber(data.r), m = tonumber(data.m), ids = ids }
  b.v = math.max(b.v or 0, tonumber(data.v) or 0)
  d.book[from] = b
  API.Refresh()
end)

-- somebody new asks for everything (once per session, answered with a delay)
API.Listen(MOD, "BOOKQ", function(data, from)
  if not from or from == API.PlayerKey() then return end
  API.Schedule("gemMkAns", 3 + math.random() * 10, function() for prof in pairs(mine().profs) do send(prof) end end)
end)

---------------------------------------------------------------------------
-- Materials on request: a client that does not know them asks the guild;
-- one client that knows them answers (the others hear the answer and keep it)
---------------------------------------------------------------------------
local asked = {}
-- list or nil (then it is asked for; K.Mats is called again on the answer)
function K.Mats(tok)
  if K.demoMats and API.IsDemo() and K.demoMats[tok] then return K.demoMats[tok] end
  local m = mats()[tok]
  if m then return m end
  local now = API.Now()
  if API.CanSend() and (not asked[tok] or now - asked[tok] > 60) then
    asked[tok] = now
    API.Send(MOD, "MATQ", { t = tok })
  end
  return nil
end
function K.MatsAsked(tok) return asked[tok] end

local function cleanMats(r)
  local out = {}
  for _, x in ipairs(type(r) == "table" and r or {}) do
    if type(x) == "table" and tonumber(x[1]) and tonumber(x[2]) and #out < 12 then out[#out + 1] = { tonumber(x[1]), math.floor(tonumber(x[2])) } end
  end
  return out
end

API.Listen(MOD, "MATQ", function(data, from)
  if type(data) ~= "table" or type(data.t) ~= "string" or from == API.PlayerKey() then return end
  local m = mats()[data.t]
  if not m then return end
  API.Schedule("gemMkMats" .. data.t, 1 + math.random() * 4, function()
    if K.answered and K.answered[data.t] and API.Now() - K.answered[data.t] < 30 then return end
    API.Send(MOD, "MATS", { t = data.t, r = m })
  end)
end)

API.Listen(MOD, "MATS", function(data, from)
  if type(data) ~= "table" or type(data.t) ~= "string" or not data.t:match("^[is]%d+$") then return end
  K.answered = K.answered or {}
  K.answered[data.t] = API.Now()
  local list = cleanMats(data.r)
  if #list > 0 and not mats()[data.t] then
    mats()[data.t] = list
    API.Refresh()
  end
end)

-- materials with names and what the guild stock holds: { { id, n, name, stock } }
function K.MatsView(tok)
  local m = K.Mats(tok)
  if not m then return nil end
  local stock = {}
  for _, rec in pairs(K.Data().stock) do for id, n in pairs(rec.items or {}) do stock[id] = (stock[id] or 0) + n end end
  local out = {}
  for _, x in ipairs(m) do
    local name = K.NameOf("i" .. x[1])
    out[#out + 1] = { id = x[1], n = x[2], name = name, stock = stock[x[1]] or 0 }
  end
  return out
end

---------------------------------------------------------------------------
-- Search and overview
---------------------------------------------------------------------------
-- { { key, char, prof, rank, tok, name, online } } for a text (any part of the name)
function K.Search(text)
  text = tostring(text or ""):lower()
  mine()   -- books saved before 27.11. are merged once
  K.unresolved = 0
  if #text < 2 then return {} end
  local out = {}
  for char, b in pairs(K.Data().book) do
    if API.MemberInfo(char) then
      for prof, p in pairs(b.profs or {}) do
        for _, tok in ipairs(p.ids or {}) do
          local n, known = K.NameOf(tok)
          if not known then K.unresolved = K.unresolved + 1 end
          if n:lower():find(text, 1, true) then
            local info = API.MemberInfo(char)
            out[#out + 1] = { key = API.MainOf(char) or char, char = char, prof = prof, rank = p.r, tok = tok, name = n, online = info and info.online }
          end
        end
      end
    end
  end
  for _, x in ipairs(out) do x.profName = K.ProfName(x.prof) end
  table.sort(out, function(a, b)
    if a.profName ~= b.profName then return a.profName < b.profName end   -- by profession (28.11.)
    if a.name ~= b.name then return a.name < b.name end
    if (a.online and 1 or 0) ~= (b.online and 1 or 0) then return a.online and true or false end
    return (a.rank or 0) > (b.rank or 0)
  end)
  return out
end

-- per profession: { prof, n = persons, best = rank, chars = { {char, r} } } and the professions nobody has
function K.Overview()
  mine()   -- books saved before 27.11. are merged once
  local by, persons = {}, {}
  for char, b in pairs(K.Data().book) do
    if API.MemberInfo(char) then
      for prof, p in pairs(b.profs or {}) do
        local x = by[prof] or { prof = prof, n = 0, best = 0, chars = {}, seen = {} }
        by[prof] = x
        local who = API.MainOf(char) or char
        if not x.seen[who] then x.seen[who] = true; x.n = x.n + 1 end
        x.best = math.max(x.best, tonumber(p.r) or 0)
        x.chars[#x.chars + 1] = { char = char, r = tonumber(p.r) or 0 }
      end
    end
  end
  local list, missing = {}, {}
  for _, x in pairs(by) do table.sort(x.chars, function(a, b) return a.r > b.r end); x.name = K.ProfName(x.prof); list[#list + 1] = x end
  table.sort(list, function(a, b) return a.name < b.name end)
  for _, k in ipairs(K.PROF_KEYS) do if not by[k] then missing[#missing + 1] = L[k] end end
  return list, missing
end

-- recipes only one person of the guild knows: { { tok, name, char } }
function K.Rare()
  mine()   -- books saved before 27.11. are merged once
  local who = {}
  for char, b in pairs(K.Data().book) do
    if API.MemberInfo(char) then
      local p0 = API.MainOf(char) or char
      for prof, p in pairs(b.profs or {}) do
        for _, tok in ipairs(p.ids or {}) do
          who[tok] = who[tok] or {}
          who[tok][p0] = { char = char, prof = prof }
        end
      end
    end
  end
  local out = {}
  for tok, set in pairs(who) do
    local n, one = 0, nil
    for _, c in pairs(set) do n = n + 1; one = c end
    if n == 1 then out[#out + 1] = { tok = tok, name = K.NameOf(tok), char = one.char, prof = one.prof, profName = K.ProfName(one.prof) } end
  end
  -- by profession, then by name (28.11.)
  table.sort(out, function(a, b)
    if a.profName ~= b.profName then return a.profName < b.profName end
    return a.name < b.name
  end)
  return out
end

---------------------------------------------------------------------------
-- Guild stock: guild bank and bank characters
---------------------------------------------------------------------------
local function addItem(items, link, count)
  local id = itemIdOf(link)
  if id then items[id] = (items[id] or 0) + (tonumber(count) or 1) end
end

-- 1.1.2: read per tab. A tab that reads empty right after opening may just
-- not have arrived yet: it keeps what we knew for 4 seconds; after that an
-- empty tab (or an empty bank) counts as empty. Before, an empty bank never
-- replaced the old stock, and a half-loaded read replaced it.
function K.ReadGuildBank()
  if not (GetNumGuildBankTabs and GetGuildBankItemLink) then return end
  local tabs = safe(GetNumGuildBankTabs) or 0
  local old = K.Data().stock.gbank
  local oldTabs = old and old.tabs or {}
  local settled = GetTime() - (K.gbOpenAt or 0) >= 4
  local perTab, items = {}, {}
  for tab = 1, tabs do
    local _, _, viewable = safe(GetGuildBankTabInfo, tab)
    if viewable then
      local t = {}
      for slot = 1, 98 do
        local link = safe(GetGuildBankItemLink, tab, slot)
        if link then local _, count = safe(GetGuildBankItemInfo, tab, slot); addItem(t, link, count) end
      end
      if not next(t) and not settled and oldTabs[tab] then t = oldTabs[tab] end
      perTab[tab] = t
      for id, n in pairs(t) do items[id] = (items[id] or 0) + n end
    end
  end
  if not next(items) and not settled then return end
  local rec = { v = API.Now(), by = API.PlayerKey(), kind = "gbank", items = items, tabs = perTab }
  K.Data().stock.gbank = rec
  API.Schedule("gemMkGb", 5, function() if API.CanSend() then API.Send(MOD, "STOCK", { s = "gbank", r = { v = rec.v, by = rec.by, kind = "gbank", items = rec.items } }) end end)
  API.Refresh()
end

local function containerItems(bags, items)
  local C = C_Container
  local num = (C and C.GetContainerNumSlots) or GetContainerNumSlots
  for _, bag in ipairs(bags) do
    for slot = 1, (safe(num, bag) or 0) do
      if C and C.GetContainerItemInfo then
        local info = safe(C.GetContainerItemInfo, bag, slot)
        if type(info) == "table" and info.hyperlink then addItem(items, info.hyperlink, info.stackCount) end
      elseif GetContainerItemLink then
        local link = safe(GetContainerItemLink, bag, slot)
        if link then local _, count = safe(GetContainerItemInfo, bag, slot); addItem(items, link, count) end
      end
    end
  end
end

-- bag ids of the bank (the client's constants when it has them)
local function bankBags()
  local out = { (Enum and Enum.BagIndex and Enum.BagIndex.Bank) or BANK_CONTAINER or -1 }
  local first = (NUM_BAG_SLOTS or 4) + 1
  for i = 0, (NUM_BANKBAGSLOTS or 7) - 1 do out[#out + 1] = first + i end
  return out
end
local function sigOf(items)
  local t = {}
  for id, n in pairs(items) do t[#t + 1] = id .. ":" .. n end
  table.sort(t)
  return table.concat(t, ",")
end

-- a bank character publishes its bags (and the bank while it is open)
-- 1.1.2: while the bank is open it is read as well (items moved from the bank
-- to the bags counted twice before); the bank bags are read once; the stock
-- goes to the guild only when it changed
function K.ReadBankChar(withBank)
  if not API.IsBankChar() then return end
  withBank = withBank or K.bankOpen
  local d = K.Data()
  local me = API.PlayerKey()
  local items = {}
  containerItems({ 0, 1, 2, 3, 4 }, items)
  local old = d.stock[me]
  local bank
  if withBank then bank = {}; containerItems(bankBags(), bank)
  elseif old and old.bank then bank = old.bank end
  for id, n in pairs(bank or {}) do items[id] = (items[id] or 0) + n end
  local rec = { v = API.Now(), by = me, kind = "char", name = API.DisplayName(me), items = items, bank = bank }
  d.stock[me] = rec
  local sig = sigOf(items)
  if sig ~= K.sentSig then
    API.Schedule("gemMkBc", 5, function()
      if API.CanSend() then API.Send(MOD, "STOCK", { s = me, r = { v = rec.v, by = me, kind = "char", name = rec.name, items = rec.items } }); K.sentSig = sig end
    end)
  end
  API.Refresh()
end

API.Listen(MOD, "STOCK", function(data, from)
  if type(data) ~= "table" or type(data.s) ~= "string" or type(data.r) ~= "table" or not from then return end
  -- the guild bank from any member, a bank character only about itself
  if data.s ~= "gbank" and data.s ~= from then return end
  if data.s ~= "gbank" and not API.IsBankChar(from) then return end
  local d = K.Data()
  local old = d.stock[data.s]
  local v = tonumber(data.r.v) or 0
  if old and (old.v or 0) >= v then return end
  local items = {}
  for id, n in pairs(type(data.r.items) == "table" and data.r.items or {}) do
    if tonumber(id) and tonumber(n) then items[tonumber(id)] = math.floor(tonumber(n)) end
  end
  d.stock[data.s] = { v = v, by = from, kind = data.s == "gbank" and "gbank" or "char", name = data.s ~= "gbank" and API.DisplayName(from) or nil, items = items }
  API.Refresh()
end)

-- { { id, name, total, where = { { label, n, v } } } } for a text ("" = all)
function K.Stock(text)
  text = tostring(text or ""):lower()
  local by = {}
  for src, rec in pairs(K.Data().stock) do
    local label = rec.kind == "gbank" and L.MK_GBANK or (rec.name or API.DisplayName(src))
    for id, n in pairs(rec.items or {}) do
      local x = by[id]
      if not x then x = { id = id, name = K.NameOf("i" .. id), total = 0, where = {} }; by[id] = x end
      x.total = x.total + n
      x.where[#x.where + 1] = { label = label, n = n, v = rec.v }
    end
  end
  local out = {}
  for _, x in pairs(by) do if text == "" or x.name:lower():find(text, 1, true) then out[#out + 1] = x end end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

-- sources with their age: { { label, v, n } }
function K.Sources()
  local out = {}
  for src, rec in pairs(K.Data().stock) do
    local n = 0
    for _ in pairs(rec.items or {}) do n = n + 1 end
    out[#out + 1] = { label = rec.kind == "gbank" and L.MK_GBANK or (rec.name or API.DisplayName(src)), v = rec.v, n = n }
  end
  table.sort(out, function(a, b) return a.label < b.label end)
  return out
end

---------------------------------------------------------------------------
-- What this client offers (also in /gem debug probe)
---------------------------------------------------------------------------
function K.Probe()
  local out = {}
  local function has(x) return x and "yes" or "no" end
  out[#out + 1] = { "C_TradeSkillUI", has(C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs) }
  local p, r, m, ids = readWindow()
  out[#out + 1] = { "open window", p and (p .. " " .. tostring(r) .. "/" .. tostring(m) .. ", " .. #ids .. " recipes") or "(none open)" }
  for prof, x in pairs(mine().profs) do out[#out + 1] = { "saved: " .. K.ProfName(prof), tostring(x.r) .. ", " .. #(x.ids or {}) .. " recipes" } end
  local n = 0
  for _ in pairs(names()) do n = n + 1 end
  out[#out + 1] = { "known names", tostring(n) }
  return out
end
API.AddProbe("market", K.Probe)

---------------------------------------------------------------------------
API.RegisterModule({
  id = MOD, nameKey = "MK_MOD", version = 1, addon = "GuildEventManager_Marketplace",
  requires = { api = 7 },
  about = { descKey = "MK_ABOUT", points = { "MK_ABOUT_1", "MK_ABOUT_2", "MK_ABOUT_3" }, get = "CurseForge: GuildEventManager Marketplace" },
})

local f = CreateFrame("Frame")
for _, ev in ipairs({ "PLAYER_LOGIN", "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED",
  "SKILL_LINES_CHANGED", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT",
  "GUILDBANKFRAME_OPENED", "GUILDBANKBAGSLOTS_CHANGED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "BAG_UPDATE_DELAYED" }) do pcall(f.RegisterEvent, f, ev) end
local function onEvent(_, ev, a1, a2)
  if ev == "PLAYER_LOGIN" then
    API.Schedule("gemMkLogin", 25, function()
      API.SafeCall("mkSkills", K.ReadSkills)
      sendChanged()
      -- 1.1.2: once per session (it was stored for good, so books changed while
      -- this member was offline never came)
      if not K.askedBooks and API.CanSend() then API.Send(MOD, "BOOKQ", {}); K.askedBooks = true end
      API.SafeCall("mkBankChar", K.ReadBankChar, false)
    end)
  elseif ev == "GET_ITEM_INFO_RECEIVED" or ev == "ITEM_DATA_LOAD_RESULT" then
    -- a name we asked for arrived: search again shortly (one refresh for many
    -- names). 1.1.2: items of other addons do not refresh our page; a failed
    -- load is remembered (before, it could refresh the page again and again)
    local id = tonumber(a1)
    if id and K.asked[id] then
      K.asked[id] = nil
      if a2 == false then K.failed[id] = true end
      K.pending = 0
      if not API.Pending or not API.Pending("gemMkNames") then API.Schedule("gemMkNames", 0.5, API.Refresh) end
    end
  elseif ev == "TRADE_SKILL_SHOW" or ev == "TRADE_SKILL_UPDATE" or ev == "TRADE_SKILL_LIST_UPDATE" or ev == "TRADE_SKILL_DATA_SOURCE_CHANGED" then
    API.Schedule("gemMkWin", 1, function() API.SafeCall("mkWindow", K.ReadWindow) end)
  elseif ev == "SKILL_LINES_CHANGED" then
    API.Schedule("gemMkSkill", 2, function() API.SafeCall("mkSkills", K.ReadSkills); sendChanged() end)
  elseif ev == "GUILDBANKFRAME_OPENED" or ev == "GUILDBANKBAGSLOTS_CHANGED" then
    if ev == "GUILDBANKFRAME_OPENED" then K.gbOpenAt = GetTime() end
    if ev == "GUILDBANKFRAME_OPENED" and QueryGuildBankTab and GetNumGuildBankTabs then
      for tab = 1, (safe(GetNumGuildBankTabs) or 0) do safe(QueryGuildBankTab, tab) end
    end
    API.Schedule("gemMkGbRead", 2, function() API.SafeCall("mkGbank", K.ReadGuildBank) end)
  elseif ev == "BANKFRAME_OPENED" then
    K.bankOpen = true
    API.Schedule("gemMkBank", 1, function() API.SafeCall("mkBankChar", K.ReadBankChar, true) end)
  elseif ev == "BANKFRAME_CLOSED" then
    K.bankOpen = nil
  elseif ev == "BAG_UPDATE_DELAYED" then
    if API.IsBankChar() then API.Schedule("gemMkBags", 10, function() API.SafeCall("mkBankChar", K.ReadBankChar, false) end) end
  end
end
f:SetScript("OnEvent", onEvent)
-- 1.1: loaded later by the core (switched on by the guild master): log in now
if IsLoggedIn and IsLoggedIn() then onEvent(f, "PLAYER_LOGIN") end

---------------------------------------------------------------------------
-- Demo for screenshots (/gem debug demo): sample book and stock, memory only
-- (classic items; the client shows their names in its own language)
---------------------------------------------------------------------------
local DEMO_MATS = {
  i13446 = { { 13464, 2 }, { 13465, 1 }, { 8925, 1 } },               -- Major Healing Potion
  i13510 = { { 8846, 30 }, { 13423, 10 }, { 13468, 1 }, { 8925, 1 } }, -- Flask of the Titans
  i13457 = { { 7068, 1 }, { 13463, 1 }, { 8925, 1 } },                -- Greater Fire Protection Potion
  i12784 = { { 12360, 20 }, { 12810, 6 } },                            -- Arcanite Reaper
  i14046 = { { 14047, 5 }, { 8170, 2 }, { 14341, 2 } },                -- Runecloth Bag
  i15993 = { { 12359, 3 }, { 14047, 3 }, { 15992, 3 } },               -- Thorium Grenade
  s20034 = { { 14344, 4 }, { 12811, 2 } },                             -- Enchant Weapon – Crusader
  i12360 = { { 12359, 1 }, { 12363, 1 } },                             -- Arcanite Bar
}
API.On("DEMO_START", function(info)
  local m, now = info.members, info.now
  local book = {}
  local function add(i, prof, ids)
    local k = m[i]
    if not k then return end
    book[k] = book[k] or { v = now - i, profs = {} }
    book[k].profs[prof] = { r = 300, m = 300, ids = ids }
  end
  add(1, "MK_P_ALCH", { "i13446", "i13510", "i13457", "i12360" }); add(1, "MK_P_HERB", {})
  add(2, "MK_P_BS", { "i12784" }); add(2, "MK_P_MINE", {})
  add(4, "MK_P_ENCH", { "s20034" }); add(4, "MK_P_TAIL", { "i14046" })
  add(6, "MK_P_ENG", { "i15993" }); add(6, "MK_P_MINE", {})
  add(7, "MK_P_ALCH", { "i13446", "i13457" }); add(9, "MK_P_TAIL", { "i14046" })
  local stock = {
    gbank = { v = now - 3600, by = m[1], kind = "gbank", name = API.GuildName(),
      items = { [13464] = 18, [13465] = 7, [8925] = 40, [8846] = 64, [13423] = 12, [14047] = 160, [12359] = 45, [7068] = 9 } },
    [m[12] or "bank"] = { v = now - 7200, by = m[12], kind = "char", name = m[12] and API.DisplayName(m[12]) or "Bank",
      items = { [12360] = 6, [12810] = 4, [14341] = 10, [8170] = 30, [13463] = 14, [14344] = 5, [12811] = 3, [13446] = 20 } },
  }
  K.demo = { book = book, stock = stock }
  K.demoMats = DEMO_MATS
end)
API.On("DEMO_STOP", function() K.demo = nil; K.demoMats = nil end)

-- Tooltip of a recipe result or material (28.11.): "i123" item, "s456" enchant/spell, or a number (item)
function K.ShowTooltip(owner, tok)
  if not tok or not GameTooltip then return end
  local kind, id = tostring(tok):match("^(%a?)(%d+)$")
  id = tonumber(id)
  if not id then return end
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  local ok = false
  if kind == "s" then
    ok = pcall(GameTooltip.SetHyperlink, GameTooltip, "enchant:" .. id) and GameTooltip:NumLines() > 0
    if not ok then ok = pcall(GameTooltip.SetHyperlink, GameTooltip, "spell:" .. id) end
  else
    ok = pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. id)
  end
  if ok then GameTooltip:Show() else GameTooltip:Hide() end
end

-- 1.4: a renamed character the leadership merged: its old book and stock go
API.On("CHAR_MERGED", function(old)
  local d = K.Data()
  if d.book[old] or d.stock[old] then
    d.book[old] = nil; d.stock[old] = nil
    if K.Dirty then K.Dirty() end
  end
end)
