---@meta
-- GuildEventManager public API – editor support (Lua Language Server, e.g. VS Code "Lua" by sumneko).
-- Generated from API.lua by tools/annotations/gen.py – do not edit by hand. Full guide: docs/MODULES.md.

---@class GEM.Event
---@field id string
---@field type string event type id
---@field name string
---@field leader string member key
---@field start number realm time
---@field finish number?
---@field status "planned"|"running"|"done"|"cancelled"
---@field signups table<string, GEM.Signup>
---@field scores table<string, {v:number, at:number}>?
---@field set table? event settings (see API.EventSettings)

---@class GEM.Signup
---@field on boolean
---@field st "in"|"tent"|"late"|"bench"|"out"
---@field c string? comment
---@field f table? answers
---@field t number time

---@alias GEM.Callback "EVENT_STARTED"|"EVENT_ENDED"|"EVENT_CANCELLED"|"EVENT_UPDATED"|"EVENT_INVITED"|"EVENT_RESULTS"|"SIGNUP_CHANGED"|"POINTS_ADDED"|"POINTS_REQUEST"|"ACHIEVEMENT_EARNED"|"GUILD_ACHIEVEMENT_EARNED"|"ACTIVATED"|"PROFILE_CHANGED"|"WINDOW_OPENED"|"CONTEST_SCORE"|"CONTEST_END"|"CONTEST_REPORT"|"CONTEST_RESUME"|"TEAMS_CHANGED"|"PERSONS_CHANGED"|"ROSTER_READ"|"NOTICE"|"MODULE_NEW"|"NEWER_VERSION"|"INTEREST_CHANGED"|"DEMO_START"|"DEMO_STOP"

---@class GuildEventManagerAPI
---@field version integer API version (see docs/MODULES.md, section 6)
---@field coreVersion string
---@field L table<string, string> locale strings
---@field Widgets table themed widgets (Widgets.lua)
GuildEventManagerAPI = {}
local API = GuildEventManagerAPI

--- Modules
--- def = {
--- id = "pve", name = "PvE" | nameKey = "MOD_PVE", version = 1,
--- requires = { api = 1, pvp = 1 },          -- optional minimum versions
--- eventTypes = { { id, name|nameKey, desc|descKey, kind, group, icon, goalKeys|goals, color, open } },
--- pots = { { id, name|nameKey } },
--- achievements = { { id, name|nameKey, stat, why, flag, evtype, n, pts, scope, honor, honorScope, hidden, tier, icon, descKey } },
--- rules = { key = default, ... },           -- guild-wide settings, see GetRules
--- locales = { enUS = { KEY = "..." }, deDE = { ... } },
--- addon = "GuildEventManager_Fishing",      -- API 7: folder name, for the version check
--- about = { descKey, points = { keys }, get = "CurseForge: ..." },  -- API 7: info card for the guild
--- areas = { "pvp", "pve" },                 -- 0.9: event types with `area = "pvp"` stay locked until
--- the guild master unlocks the area (Settings > Modules)
--- Returns true, or false and a reason.
---@param def table
function API.RegisterModule(def) end

---@param id string
function API.IsModuleLoaded(id) end

--- Strings: API.AddLocale("deDE", { MY_KEY = "..." }); API.L.MY_KEY
---@param code string
---@param tbl table
function API.AddLocale(code, tbl) end

--- Guild and player
function API.IsActivated() end

--- 0.9 ("view as rank" counts)
function API.IsGuildMaster() end

---@param name string?
function API.IsManager(name) end

---@param name string?
function API.IsGuildMember(name) end

function API.PlayerKey() end

--- any spelling -> member key (nil if not in the guild)
---@param name string?
function API.MemberKey(name) end

---@param key string
function API.DisplayName(key) end

function API.GuildName() end

function API.Members() end

--- Person instead of character (API 7, 0.9): a member's main and twinks are one person.
--- Count per person with API.MainOf(key); API.Person(key) -> { main, chars = { main, twink, ... }, source = "self"|"lead"|nil }
---@param key string
function API.MainOf(key) end

---@param key string
function API.Person(key) end

--- "horde" | "alliance"
function API.Faction() end

--- H_<key> or A_<key> from the locale
---@param key string
function API.Word(key) end

function API.Theme() end

function API.IsDemo() end

function API.SeasonStart() end

function API.SeasonEnd() end

--- Rules: guild-wide settings of a module, kept in the guild profile.
--- Defaults come from def.rules; managers change them with SetRules.
---@param id string
function API.GetRules(id) end

--- fn(rules) changes the table; the profile is versioned and sent to the guild
---@param id string
---@param fn function
function API.SetRules(id, fn) end

--- Points
--- Own deeds in a module pot (not "event" / "ach"): every member reports only
--- what he did himself. reason becomes entry.why (use it in achievements).
--- extra: { note = "shown in lists", zone = "...", flag = "for achievements" }
---@param pot string
---@param amount number
---@param reason string?
---@param extra table?
function API.ReportOwn(pot, amount, reason, extra) end

--- Points for a member, any pot (event managers only)
---@param name string?
---@param pot string
---@param amount number
---@param reason string?
---@param eventId string?
function API.AwardPoints(name, pot, amount, reason, eventId) end

--- { [memberKey] = { total, pots = { pot = n } } }; period "week" | "month" | "season" | "all"
---@param period string?
function API.GetTotals(period) end

---@param filter table?
function API.GetEntries(filter) end

--- Events
---@param filter table?
function API.GetEvents(filter) end

---@param id string
function API.GetEvent(id) end

---@param e GEM.Event
---@param name string?
function API.IsSigned(e, name) end

--- Callbacks: API.On(name, fn)
--- EVENT_STARTED (event, startedHere)   EVENT_ENDED (event, attended)
--- EVENT_CANCELLED (event)              EVENT_UPDATED (event, isNew)
--- POINTS_ADDED (entry)                 ACHIEVEMENT_EARNED (def, time)
--- ACTIVATED ()                         PROFILE_CHANGED ()
--- PERSONS_CHANGED ()                   (a main/twink link changed; API 7)
---@param name GEM.Callback
---@param fn function
function API.On(name, fn) end

--- Guild messages of a module. Sent only in an activated guild, throttled,
--- split when long; received only from guild members. kind: letters/digits.
--- API.Send("pve", "CATCH", { fish = 6358 })
--- API.Listen("pve", "CATCH", function(data, senderKey) end)
---@param id string
---@param kind string
---@param data table?
function API.Send(id, kind, data) end

--- only to the ranks that may read the officer chat (API 7)
---@param id string
---@param kind string
---@param data table?
function API.SendOfficer(id, kind, data) end

---@param id string
---@param kind string
---@param fn function
function API.Listen(id, kind, fn) end

function API.CanSend() end

--- UI
--- Own tab in the main window (before Settings). def = { label = fn, build = fn(panel), refresh = fn(panel) }
---@param id string
---@param def table
function API.AddTab(id, def) end

--- API 5: a side bar entry with sub tabs, settings pages, notices, honor book texts
---@param id string
---@param def table
function API.AddModule(id, def) end

---@param id string
---@param def table
function API.AddSettingsPage(id, def) end

--- help for a view or entry: fn() -> title, text
---@param id string
---@param fn function
function API.AddHelp(id, fn) end

--- { key, group, text, view | ev | open = fn }
---@param n table
function API.AddNotice(n) end

---@param key string
function API.RemoveNotice(key) end

--- { label = fn, match = fn(e), text = fn(e) }
---@param id string
---@param def table
function API.AddLedgerFormat(id, def) end

--- API 5: sign-ups with state, comment and the fields of the event type
---@param e GEM.Event
---@param name string?
function API.SignupStatus(e, name) end

--- { { key, st, c, f, t } }, by time
---@param e GEM.Event
function API.GetSignups(e) end

--- { st = "in"|"tent"|"late"|"bench"|"out", c, f }
---@param e GEM.Event
---@param opts table?
function API.SetSignup(e, opts) end

---@param e GEM.Event
function API.InviteAll(e) end

---@param typeId string
---@param name string?
function API.CanCreate(typeId, name) end

---@param e GEM.Event
---@param name string?
function API.CanManage(e, name) end

--- API 7: modules of the guild. A module is part of the guild once the guild
--- master or an event manager has it installed (catalogue in the guild profile).
---@param id string
function API.ModuleKnown(id) end

--- player has not said "not interested"
---@param id string
function API.IsInterested(id) end

--- API 7: contests. The event type declares `contest = { rank = "high"|"low",
--- ties = "shared"|"first", places = fn(e) -> { p1, p2, p3 }, target = n|fn(e),
--- window = fn(e) -> from, to, format = fn(value, e) -> text }`.
--- 0.9: counting right now?
---@param e GEM.Event
function API.ContestRunning(e) end

--- 0.9: time counting ended, or nil
---@param e GEM.Event
function API.ContestEnded(e) end

--- own score
---@param e GEM.Event
---@param value number
function API.SetScore(e, value) end

---@param e GEM.Event
---@param delta number
function API.AddScore(e, delta) end

--- { { key, value, at, place, bonus } }
---@param e GEM.Event
function API.Standings(e) end

--- stop counting now (told to everyone)
---@param e GEM.Event
---@param reason string?
function API.EndContest(e, reason) end

---@param e GEM.Event
---@param name string?
---@param points number
---@param reasonKey string?
function API.SuggestBonus(e, name, points, reasonKey) end

---@param e GEM.Event
function API.ShowStandings(e) end

--- big message in the middle of the screen (like a raid warning, but none)
---@param text string
---@param opts table?
function API.Alert(text, opts) end

--- everyone in the guild
---@param text string
---@param opts table?
function API.AlertGuild(text, opts) end

--- those signed up
---@param e GEM.Event
---@param text string
---@param opts table?
function API.AlertEvent(e, text, opts) end

--- API 7: settings of the event leader (type's `settings`), defaults filled in
---@param e GEM.Event
function API.EventSettings(e) end

---@param fields table?
function API.CreateEvent(fields) end

---@param e GEM.Event
function API.SaveEvent(e) end

---@param tab string?
function API.Open(tab) end

--- 0.9: open an event's detail page (tab: "info" | "teams"), or the editor for a new
--- event of a type (only for members who may create it)
---@param e GEM.Event
---@param tab string?
function API.OpenEvent(e, tab) end

--- fields: preset, e.g. { start, finish, name }
---@param typeId string
---@param fields table?
function API.NewEvent(typeId, fields) end

function API.Refresh() end

---@param parent table
---@param text string
function API.Section(parent, text) end

---@param parent table
function API.Pill(parent) end

---@param name string?
---@param sub string?
---@param points number
---@param icon string|number?
function API.ShowPlaque(name, sub, points, icon) end

---@param msg string
function API.Print(msg) end

--- /gem <command> [args]
---@param cmd string
---@param fn function
function API.AddCommand(cmd, fn) end

--- 1.0 (API 8): a test or diagnosis command under /gem debug <cmd> (not shown to players)
---@param cmd string
---@param fn function
function API.AddDebugCommand(cmd, fn) end

--- Own section in the support export (/gem errors export): fn(full) returns a list of text lines
---@param id string
---@param fn function
function API.AddExport(id, fn) end

--- API 5: a check for /gem debug probe; fn() returns { { label, value }, ... }
---@param id string
---@param fn function
function API.AddProbe(id, fn) end

--- Helpers
--- Timer without timer objects (Forever limits an addon to 500 timers); same name replaces
---@param name string?
---@param delay number
---@param fn function
function API.Schedule(name, delay, fn) end

--- Errors go to the error log (/gem errors) instead of interrupting the game
---@param where string
---@param fn function
---@param ... any
function API.SafeCall(where, fn, ...) end

function API.Now() end

--- A table of the module that the core saves: per account, or per character.
--- Call it when you need it (also fine in the module's main chunk).
---@param id string
function API.Storage(id) end

---@param id string
function API.CharStorage(id) end

--- Small movable window in the guild's colours; the same id gives the same window.
--- opts = { title, width, height, strata, point = { "CENTER", x, y }, onClose = fn(win), noClose, lockable }
--- win.content is the area to fill; win:Open(), win:Close(), win:SetTitle(t), win:Resize(w, h)
--- Teams (0.9): e.teams of events with group "teams"
--- API.Teams(e) -> { size, list = { { lead = key, m = { keys } } }, pub } or nil
--- API.TeamOf(e, name) -> index, team ; API.TeamStandings(e) -> { { team, lead, value, place, members } }
---@param e GEM.Event
function API.Teams(e) end

---@param e GEM.Event
---@param name string?
function API.TeamOf(e, name) end

---@param e GEM.Event
function API.TeamStandings(e) end

---@param e GEM.Event
function API.ShowTeams(e) end

--- Shared goal (0.9)
---@param e GEM.Event
function API.ContestTotal(e) end

---@param e GEM.Event
function API.ContestGroups(e) end

---@param e GEM.Event
function API.GoalReached(e) end

--- Guild achievements and trophies (0.9)
--- API.GuildAchievements() -> { { def, have, tier, next, tierTs, top, mine, seasons } }
--- API.GuildProgress(id) -> the same for one; API.Trophies() -> { { def, tier, ts, season } }
--- Modules: def.guildAchievements = { { id, nameKey, descKey, icon, tiers, scope, stat, ... } }
function API.GuildAchievements() end

---@param id string
function API.GuildProgress(id) end

function API.Trophies() end

--- Report end (0.9): a participant reports an end his client may have missed;
--- the event leader confirms (ConfirmEnd) or lets counting go on (ResumeContest)
---@param e GEM.Event
---@param reason string?
function API.ReportEnd(e, reason) end

---@param e GEM.Event
function API.EndPending(e) end

---@param e GEM.Event
function API.ConfirmEnd(e) end

---@param e GEM.Event
function API.ResumeContest(e) end

--- Game watcher (0.9): API.OnGame(kind, fn) -> handle, API.OffGame(handle)
--- kinds: fishloot, loot, itemcount, questdone, npcsay, system, pvpkill, zone, spellcast (0.9: own successful cast with the target name)
---@param kind string
---@param fn function
---@param modId string?
function API.OnGame(kind, fn, modId) end

---@param handle any
function API.OffGame(handle) end

---@param itemId number
---@param on boolean
function API.WatchItem(itemId, on) end

---@param itemId number
function API.ItemCount(itemId) end

---@param x string|number
function API.ZoneIs(x) end

function API.MapID() end

---@param id string
---@param opts table?
function API.FloatingWindow(id, opts) end

--- Level of a guild member (from the roster); the own level for the player.
---@param name string?
function API.MemberLevel(name) end

--- Server clock: weekday (1 = Sunday), hour, minute of the realm.
function API.ServerClock() end

--- Next point in time (timestamp) at weekday (1 = Sunday … 7 = Saturday) and
--- "HH:MM" realm time. Today counts if the time is still ahead.
---@param weekday number
---@param hhmm string
function API.NextServerTime(weekday, hhmm) end

--- Time in the player's language. style: "datetime" (default), "date", "time", "weekday"
---@param ts number
---@param style string?
function API.FormatTime(ts, style) end

--- Areas and holidays (0.9)
--- Has the guild master unlocked this area of the module? (types without area: always)
---@param moduleId string
---@param area string
function API.AreaUnlocked(moduleId, area) end

--- { { id, name } } of the module
---@param moduleId string
function API.Areas(moduleId) end

--- only the guild master; the change goes to the guild with the profile
---@param moduleId string
---@param area string
---@param on boolean
function API.SetAreaUnlocked(moduleId, area, on) end

--- may an event of this type be created right now? (area unlocked, holiday open; rights: API.CanCreate)
---@param typeId string
function API.TypeOpen(typeId) end

--- def = { id, nameKey, from = { month, day }, to = { month, day }, lead = days, icon }
--- (realm time; `to` may lie in the next year). Event types with `holiday = id`
--- can be created from `lead` days (default 14) before the start until its end.
---@param def table
function API.AddHoliday(def) end

--- { id, name, start, finish, active, soon, days, moved } of the current or next occurrence
---@param id string
function API.Holiday(id) end

---@param id string
function API.HolidayActive(id) end

--- the guild leadership moves a holiday for its guild (managers); nil, nil = back to the module's dates
---@param id string
---@param from string
---@param to string
function API.SetHolidayDates(id, from, to) end

--- timestamp of a realm date and time
---@param y number
---@param m number
---@param d number
---@param h number
---@param mi number
function API.RealmTime(y, m, d, h, mi) end

--- Members (0.9, for guild management modules)
--- { name, rank, rankIndex, level, class, online, offDays } of a member (nil if not in the guild)
---@param name string?
function API.MemberInfo(name) end

--- rank index -> name (0 = guild master)
function API.RankNames() end

--- guild leadership: the guild master and the ranks of the function "lead"
---@param name string?
function API.IsLeadership(name) end

--- bank character of the guild (Settings > guild structure, or a rank of the function "bank")
---@param name string?
function API.IsBankChar(name) end

--- open Blizzard's guild window with the member selected (addons cannot set ranks on Forever)
---@param name string?
function API.OpenInGuild(name) end

