local ADDON, K = ...
-- Recipe catalog (5.12.): every recipe of a profession, also the ones nobody
-- in the guild knows. As much as the installed addons give:
--   AtlasLoot (core)   craft spells: product, required skill, materials; trainer recipes
--   QuestieDB          recipe items: vendors, drops, quests, the spell they teach
--   RecipeManager      recipe items: product, materials, limited supply, vendor places, the arrow
--   Auctionator        auction price and age of a recipe item, shopping list
-- Built once per session in slices (no stutter), only when the window opens.
local API = K.API
if not API then return end
local L = K.L

local function safe(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c = pcall(fn, ...)
  if ok then return a, b, c end
end

local AL_PROF = { [1] = "MK_P_FA", [2] = "MK_P_BS", [3] = "MK_P_LW", [4] = "MK_P_ALCH", [6] = "MK_P_COOK", [7] = "MK_P_MINE",
  [8] = "MK_P_TAIL", [9] = "MK_P_ENG", [10] = "MK_P_ENCH", [11] = "MK_P_FISH", [12] = "MK_P_SKIN", [13] = "MK_P_POISON" }
local SKILL_PROF = { [171] = "MK_P_ALCH", [164] = "MK_P_BS", [333] = "MK_P_ENCH", [202] = "MK_P_ENG", [165] = "MK_P_LW",
  [197] = "MK_P_TAIL", [185] = "MK_P_COOK", [129] = "MK_P_FA", [356] = "MK_P_FISH" }
local SUB_SKILL = { [1] = 165, [2] = 197, [3] = 202, [4] = 164, [5] = 185, [6] = 171, [7] = 129, [8] = 333, [9] = 356 }

-- the catalog key of a profession of the book (poisons come as a plain name)
function K.CatKey(prof)
  return K.ProfKey(prof) or prof
end

---------------------------------------------------------------------------
-- Which addons are there
---------------------------------------------------------------------------
local function atlas()
  local A = _G.AtlasLoot
  local P = A and A.Data and A.Data.Profession
  if type(P) == "table" and type(P.GetProfessionData) == "function" then return P, A.Data.Recipe end
end
local function questie()
  local Q = _G.LibQuestieDB
  if type(Q) == "table" and type(Q.Item) == "table" and type(Q.Item.GetAllIds) == "function" then return Q end
end
local function rm()
  local R = _G.RecipeManager
  if type(R) == "table" and type(R.Data) == "table" and type(R.Data.recipes) == "table" then return R end
end
local function auctionator()
  local A = _G.Auctionator
  local v1 = A and A.API and A.API.v1
  if type(v1) == "table" and type(v1.GetAuctionPriceByItemID) == "function" then return v1 end
end
function K.Sources()
  local r = rm()
  return { atlas = atlas() ~= nil, questie = questie() ~= nil, rm = r ~= nil and r.Data.ready and true or false, rmAny = r ~= nil, auct = auctionator() ~= nil }
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------
local cat           -- [prof] = { list = {...}, spell = {}, product = {}, recipe = {} }
local building, waiting = false, {}
K.CATALOG_MAX_SPELL = 60000

local function bucket(prof)
  cat[prof] = cat[prof] or { list = {}, spell = {}, product = {}, recipe = {} }
  return cat[prof]
end
local function add(prof, e)
  local b = bucket(prof)
  e.prof = prof
  b.list[#b.list + 1] = e
  if e.spell then b.spell[e.spell] = e end
  if e.product then b.product[e.product] = e end
  if e.recipe then b.recipe[e.recipe] = e end
  return e
end
local function link(prof, e)   -- index fields filled in later
  local b = bucket(prof)
  if e.spell then b.spell[e.spell] = b.spell[e.spell] or e end
  if e.product then b.product[e.product] = b.product[e.product] or e end
  if e.recipe then b.recipe[e.recipe] = b.recipe[e.recipe] or e end
end

local function fromAtlas(from, to)
  local P, R = atlas()
  if not P then return end
  for spell = from, to do
    local d = P.GetProfessionData(spell)
    if type(d) == "table" and AL_PROF[d[2]] then
      local mats
      if type(d[6]) == "table" then
        mats = {}
        for i, id in ipairs(d[6]) do mats[#mats + 1] = { id, (type(d[7]) == "table" and d[7][i]) or 1 } end
      end
      local skill = tonumber(d[3]) or 0
      if skill <= 0 then skill = tonumber(d[4]) or 0 end
      add(AL_PROF[d[2]], { spell = spell, product = tonumber(d[1]), made = tonumber(d[8]), skill = skill > 0 and skill or nil,
        mats = mats, recipe = R and safe(R.GetRecipeForSpell, spell) or nil, src = {} })
    end
  end
end

local function fromQuestie(ids, from, to)
  local Q = questie()
  if not Q then return end
  local I = Q.Item
  for k = from, to do
    local id = ids[k]
    if id and safe(I.class, id) == 9 then
      local skill = SUB_SKILL[safe(I.subClass, id) or -1]
      local prof = skill and SKILL_PROF[skill]
      if prof then
        local b = bucket(prof)
        local spell = tonumber(safe(I.teachesSpell, id))
        local e = b.recipe[id] or (spell and b.spell[spell])
        if not e then e = add(prof, { recipe = id, src = {} }) end
        e.recipe = e.recipe or id
        e.src.vendors = e.src.vendors or safe(I.vendors, id)
        e.src.drops = e.src.drops or safe(I.npcDrops, id)
        e.src.objects = e.src.objects or safe(I.objectDrops, id)
        e.src.quests = e.src.quests or safe(I.questRewards, id)
        link(prof, e)
      end
    end
  end
end

local function fromRM()
  local R = rm()
  if not (R and R.Data.ready) then return end
  cat.rmDone = true
  for id, rec in pairs(R.Data.recipes) do
    local prof = SKILL_PROF[rec.skillLine]
    if prof then
      local b = bucket(prof)
      local e = b.recipe[id] or (rec.product and b.product[rec.product])
      if not e then e = add(prof, { recipe = id, src = {} }) end
      e.recipe = e.recipe or id
      e.product = e.product or rec.product
      e.src.vendors = e.src.vendors or rec.vendors
      e.src.drops = e.src.drops or rec.drops
      e.src.quests = e.src.quests or rec.quests
      e.src.limited = rec.limited
      e.src.rep = rec.rep
      e.rm = true
      if not e.mats then
        local m = safe(R.Data.Reagents, R.Data, id)
        if type(m) == "table" then
          e.mats = {}
          for rid, n in pairs(m) do e.mats[#e.mats + 1] = { rid, n } end
          table.sort(e.mats, function(a, c) return a[1] < c[1] end)
        end
      end
      link(prof, e)
    end
  end
end

-- the catalog, or nil while it is built (onReady is called when done)
function K.Catalog(onReady)
  if cat then return cat end
  if onReady and #waiting == 0 then waiting[1] = onReady end
  if building then return nil end
  building = true
  local tmp = {}
  cat = nil
  local step, spell, qi = "atlas", 1, 1
  local qids = questie() and (safe(questie().Item.GetAllIds) or {}) or {}
  local function finish()
    building = false
    cat = tmp
    local list = waiting; waiting = {}
    for _, f in ipairs(list) do safe(f) end
    API.Refresh()
  end
  local function tick()
    local save = cat; cat = tmp
    if step == "atlas" then
      local to = math.min(K.CATALOG_MAX_SPELL, spell + 5999)
      if atlas() then fromAtlas(spell, to) end
      spell = to + 1
      if spell > K.CATALOG_MAX_SPELL or not atlas() then step = "questie" end
    elseif step == "questie" then
      local to = math.min(#qids, qi + 399)
      fromQuestie(qids, qi, to)
      qi = to + 1
      if qi > #qids then step = "rm" end
    else
      fromRM()
      step = "done"
    end
    cat = save
    if step == "done" then finish() else API.Schedule("gemMkCat", 0.01, tick) end
  end
  API.Schedule("gemMkCat", 0.01, tick)
  return nil
end
function K.CatalogReset() cat = nil end
-- RecipeManager builds its data after login: build again once it is there
if _G.RecipeManager and (type(_G.RecipeManager.Listen) == "function" or type(_G.RecipeManager.On) == "function") then
  local R = _G.RecipeManager
  safe(R.Listen or R.On, R, "DATA_READY", function() if cat and not cat.rmDone then cat = nil end end)
end

---------------------------------------------------------------------------
-- A profession for the window: catalog + who in the guild knows what
---------------------------------------------------------------------------
local function bare(name)
  if type(name) ~= "string" then return nil end
  return (name:match("^[^:]+:%s*(.+)$") or name):lower()
end

function K.EntryName(e)
  if e.product then local n, ok = K.NameOf("i" .. e.product); if ok then return n end end
  if e.spell then local n, ok = K.NameOf("s" .. e.spell); if ok then return n end end
  if e.tok then return (K.NameOf(e.tok)) end
  if e.recipe then
    local n, ok = K.NameOf("i" .. e.recipe)
    if ok then return n:match("^[^:]+:%s*(.+)$") or n end
  end
  return "…"
end

function K.EntryTok(e)
  if e.tok then return e.tok end
  if e.product then return "i" .. e.product end
  if e.spell then return "s" .. e.spell end
  return e.recipe and ("i" .. e.recipe) or nil
end

-- { list = entries with .who (chars), ready = bool } for a profession key of the book
function K.BookOf(prof, onReady)
  local c = K.Catalog(onReady)
  local ck = K.CatKey(prof)
  local base = c and c[ck] and c[ck].list or {}
  local b = c and c[ck] or { spell = {}, product = {}, recipe = {} }
  local list, seen = {}, {}
  for _, e in ipairs(base) do e.who = nil; list[#list + 1] = e end
  -- by name for entries without product (QuestieDB only)
  local byName
  local function nameIndex()
    if byName then return byName end
    byName = {}
    for _, e in ipairs(base) do
      if not e.product and not e.spell and e.recipe then
        local n, ok = K.NameOf("i" .. e.recipe)
        if ok then byName[bare(n)] = e end
      end
    end
    return byName
  end
  local extra = {}
  for char, bk in pairs(K.Data().book) do
    if API.MemberInfo(char) then
      for key, p in pairs(bk.profs or {}) do
        if key == prof or K.CatKey(key) == ck then
          for _, tok in ipairs(p.ids or {}) do
            local kind, id = tok:match("^(%a)(%d+)$"); id = tonumber(id)
            local e = id and ((kind == "i" and b.product[id]) or (kind == "s" and b.spell[id]))
            if not e then
              local n, ok = K.NameOf(tok)
              if ok then e = nameIndex()[bare(n)] end
            end
            if not e then
              e = extra[tok]
              if not e then e = { tok = tok, product = kind == "i" and id or nil, spell = kind == "s" and id or nil, src = {}, guildOnly = true }; extra[tok] = e; list[#list + 1] = e end
            end
            e.who = e.who or {}
            if not seen[tostring(e) .. char] then seen[tostring(e) .. char] = true; e.who[#e.who + 1] = { char = char, r = tonumber(p.r) or 0 } end
          end
        end
      end
    end
  end
  for _, e in ipairs(list) do
    if e.who then table.sort(e.who, function(a, x) local oa, ox = API.MemberInfo(a.char), API.MemberInfo(x.char)
      oa, ox = oa and oa.online and 1 or 0, ox and ox.online and 1 or 0
      if oa ~= ox then return oa > ox end
      return a.r > x.r end) end
  end
  return { list = list, ready = c ~= nil }
end

-- materials of an entry: { { id, n } } or nil (then asked from the guild if somebody knows it)
function K.EntryMats(e)
  if e.mats and #e.mats > 0 then return e.mats end
  local tok = K.EntryTok(e)
  if tok and e.who then return K.Mats(tok) end
  return tok and K.MatsStore()[tok] or nil
end

---------------------------------------------------------------------------
-- Where a recipe comes from: { { kind, text, extra, act = fn, actLabel } }
---------------------------------------------------------------------------
local function money(c)
  c = tonumber(c)
  if not c then return "" end
  if GetCoinTextureString then return GetCoinTextureString(c) end
  return string.format("%dg %ds %dc", math.floor(c / 10000), math.floor(c / 100) % 100, c % 100)
end
K.Money = money

local function npcName(npc)
  local R = rm()
  local v = R and R.Data.vendors[npc]
  if v and v.name then return v.name end
  local Q = questie()
  return Q and Q.Npc and safe(Q.Npc.name, npc) or ("#" .. npc)
end
local function npcZone(npc)
  local R = rm()
  local v = R and R.Data.vendors[npc]
  local pt = v and v.points and v.points[1]
  if pt and C_Map and C_Map.GetMapInfo then
    local info = safe(C_Map.GetMapInfo, pt[1])
    if info and info.name then return info.name, pt end
  end
  local Q = questie()
  local z = Q and Q.Npc and safe(Q.Npc.zoneID, npc)
  if z and C_Map and C_Map.GetAreaInfo then return safe(C_Map.GetAreaInfo, z), nil end
end

function K.AuctionOf(e)
  local v1 = auctionator()
  if not (v1 and e.recipe) then return nil end
  local price = safe(v1.GetAuctionPriceByItemID, "GuildEventManager", e.recipe)
  if not price then return nil end
  local age = safe(v1.GetAuctionAgeByItemID, "GuildEventManager", e.recipe)
  return price, age
end

function K.SourcesOf(e)
  local out = {}
  local s = e.src or {}
  if e.spell and not e.recipe and not e.guildOnly then out[#out + 1] = { kind = "trainer", text = L.MK_SRC_TRAINER } end
  local R = rm()
  for i, npc in ipairs(type(s.vendors) == "table" and s.vendors or {}) do
    if i > 4 then break end
    local zone, pt = npcZone(npc)
    local extra = {}
    local lim = type(s.limited) == "table" and s.limited[npc]
    if lim then extra[#extra + 1] = L.MK_SRC_LIMITED end
    if s.rep then extra[#extra + 1] = L.MK_SRC_REP end
    local x = { kind = "vendor", text = npcName(npc) .. (zone and (" · " .. zone) or ""), extra = table.concat(extra, " · ") }
    -- 5.12.: a link into RecipeManager (its recipe page shows the vendor, the map and the arrow)
    if R and e.recipe and R.Data.recipes[e.recipe] and R.UI and R.UI.SelectRecipe then
      x.actLabel = L.MK_SRC_RM
      x.act = function() safe(R.UI.SelectRecipe, R.UI, e.recipe, npc, pt) end
    end
    out[#out + 1] = x
  end
  if type(s.drops) == "table" and #s.drops > 0 then
    local names = {}
    for i, npc in ipairs(s.drops) do if i > 3 then names[#names + 1] = "…"; break end; names[#names + 1] = npcName(npc) end
    out[#out + 1] = { kind = "drop", text = L.MK_SRC_DROP:format(table.concat(names, ", ")) }
  elseif type(s.objects) == "table" and #s.objects > 0 then
    out[#out + 1] = { kind = "drop", text = L.MK_SRC_CHEST }
  end
  if type(s.quests) == "table" and #s.quests > 0 then
    local Q = questie()
    local qn = Q and Q.Quest and safe(Q.Quest.name, s.quests[1])
    out[#out + 1] = { kind = "quest", text = L.MK_SRC_QUEST:format(qn or ("#" .. s.quests[1])) }
  end
  local price, age = K.AuctionOf(e)
  if price then
    local v1 = auctionator()
    out[#out + 1] = { kind = "ah", text = age and age > 0 and L.MK_SRC_AH_AGE:format(age) or L.MK_SRC_AH, extra = money(price),
      actLabel = L.MK_SRC_AH_SEARCH, act = function()
        local n = K.NameOf("i" .. e.recipe)
        if AuctionHouseFrame and AuctionHouseFrame:IsShown() or (AuctionFrame and AuctionFrame:IsShown()) then
          safe(v1.MultiSearchExact, "GuildEventManager", { n })
        else
          API.Print(L.MK_SRC_AH_CLOSED)
        end
      end }
  end
  if #out == 0 and e.recipe and not questie() and not rm() then out[#out + 1] = { kind = "unknown", text = L.MK_SRC_UNKNOWN } end
  return out
end

-- a shopping list in Auctionator with the missing materials: list = { { id, n } }
function K.ShoppingList(title, list)
  local v1 = auctionator()
  if not (v1 and v1.CreateShoppingList) then return false end
  local terms = {}
  for _, x in ipairs(list) do
    local n = K.NameOf("i" .. x[1])
    local s = safe(v1.ConvertToSearchString, "GuildEventManager", { searchString = n, isExact = true, quantity = x[2] })
    terms[#terms + 1] = s or ('"' .. n .. '"')
  end
  return safe(v1.CreateShoppingList, "GuildEventManager", title, terms) ~= false
end
