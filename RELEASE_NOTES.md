# GuildEventManager – Changelog

Newest version first.

## 1.4.8

### WoW Forever addon list
- GuildEventManager and every module now also ship a `_Camelot.toc`. Some Forever clients only list addons that have one, so GuildEventManager or a module could be missing from the in-game addon list.

## 1.4.7

### Kills without names, update notice
- **Kill bursts are no longer booked:** when the kill counter jumps by more than 5 kills at once and the kills have no names (a battleground counted late, for example after a `/reload` inside it), they do not go into the honour book. Kills with a name in such a burst still count. The player reads it in the chat, and the guild leaders get a notice ("X: 33 kills at once without names …"). Up to 1.4.0 such bursts became open-world kills without names – 33 in one second.
- **Update notice without a number:** when a member's client meets a newer version of GuildEventManager or a module, the chat says once "There is a newer version of … – please update via the CurseForge app". The notice under the bell no longer shows version numbers either (a leader's test build is not on CurseForge yet).

## 1.4.6

### Winter Veil: hat hunt and more
- **New holiday event "Hat hunt" (PvE):** who loots the most Red and Green Winter Hats during Winter Veil? Every hat looted while the event runs counts (a won roll too), places 1–3 get GP. Runs until the end of the feast.
- **Gift giving:** the reminder's checklist now says to pick up the new Forever gift under the tree.
- **Probe:** `/gem probe` lists the holidays of the game's calendar (name, start, end), so GEM can take the dates from the game later.
- **Module texts in the guild:** a manager running a newer release now refreshes a module's description in the guild's list. Before, it stayed as the first manager wrote it (the holiday module still promised racer duels).

## 1.4.5

### Snowball stockpile
- **New holiday event "Snowball stockpile":** during Winter Veil the guild collects snowballs, for snowball fights all year (on WoW Forever they stay after the feast). Snowballs from holiday snow and yetis count in full; bought ones count not, half or in full (the leader chooses, default: not). Mail and trade do not count.
- **Guild goal and ranking:** reached the goal (default 5,000), everyone taking part gets the same GP (default 20) and collecting goes on; at the end places 1–3 get GP (30/20/10). The event runs until the end of the feast.
- **Snowball fight and snowball duels all year,** no longer only during Winter Veil (PvP still has to be unlocked by the guild master).
- **Guild achievement "Winter Reserve"** (1,000 / 5,000 / 20,000 snowballs).
- **For module developers:** `contest.goal.keep = true` keeps counting after the goal.

## 1.4.4

### Feast of Winter Veil on WoW Forever
- **Dates as on WoW Forever:** Winter Veil runs from 15 December 06:00 to 2 January 06:00 realm time (the game's calendar). Before, GEM used the Classic dates (16 December to the end of 2 January), so the holiday page showed "starts in 1 day" while the feast was already on.
- **Greench hunt as a group:** the Abominable Greench is a level 36 elite in the Alterac Mountains, so the event is a group, not a raid. The meeting point is filled in (Alterac Mountains, at the Strange Snowman) and the rules say where he roams and from which level.
- **For module developers:** holidays may start and end at an hour (`from = { 12, 15, 6 }`).

## 1.4.3

### Taking part: PvP and raids
- **Every character chooses** in the settings (Personal) whether it takes part in PvP and in raids: **On** (as before), **Quiet** or **Off**.
- **Quiet:** no messages, WANTED posters, sounds, alarms, sightings or reminders for that area. Own kills and points still count.
- **Off:** does not take part. PvP: no kills, blood debts, drums or bounties are booked, no duel challenges, the PvP entry is hidden. Raids: raid events, invitations and reminders are gone, the Raids entry is hidden. Events already signed up for stay visible.
- **The leadership sees it:** the member list shows "PvP off", "Raids quiet" and so on. Group shares of a bounty skip members who don't take part.
- Shared with the guild; members who were offline get it from the leadership. A notice under the bell tells every character once that the choice exists.

## 1.4.2

### Fixes
- **Guild points:** pointing at a long line in the ledger caused a Lua error ("bad argument #5 to 'SetText'"). The full text now shows as a tooltip again.
- **WANTED posters** show the name of your guild.

### For screenshots
- **Demo mode** (`/gem debug demo`, `/gem debug demo alliance`) seen as guild leader: a guild with a random name, 50 members with first and last names, 15 open bounties (one Most Wanted). Switching the faction reloads and starts the demo again. Nothing is sent or saved; `/gem debug demo off` or /reload ends it.

## 1.4.1

### A new look
- **Parchment, wood and leather instead of flat boxes:** side bar of leather with a stitched seam, header of wood with the guild crest, plaques with brass rivets, rounded corners. Texts on parchment are written in ink.
- **Honour book as an open book:** two pages, turn with the arrows or the mouse wheel (with a page-turn effect), bookmarks as filters, a "Today" button, a summary of today ("Today the guild defeated seven enemies …"). A click on a day in the calendar turns to that day.
- **Guild points as a ledger:** account card with a wax seal for the rank, ruled lines, two lines per entry.
- **Menu with game icons**, sub-tabs as small wooden plaques.
- **Banner page** with a view of Orgrimmar (Horde) or the Stormwind gate (Alliance).
- **Events on the guild's notice board** (pinned notes), event details and the event editor on parchment, the preview pinned to the board.
- **Org chart:** posts as metal name plates (brass for the Horde, silver for the Alliance).
- **Bounties:** the WANTED posters hang on the board; PvP statistics as plaques.
- **Settings** written on one sheet of parchment with a seal; input fields as ink lines, check boxes with a brass rim, dropdowns in cream.
- **Small things:** a seal is pressed onto the page when guild points are booked (with a coin sound); pages fade in; an empty board shows a pinned note; menus of dark leather; a thin bar shows where you are in long lists.
- **Minimap button** shows your guild's emblem.
- **The calendar folds away:** a gold line with an arrow at the bottom of the side bar; folded, the menu gets the room. After login or /reload it is open again.
- Achievements: members see who has earned an achievement and when, as a table.

### Honour book: strike or delete
- **Two choices for the leadership** (right-click on a line in the honour book or the honour roll):
  - **Strike** – the points are taken back, the line stays visible with a red "struck" (for someone who cheated).
  - **Delete completely** – for entries booked by mistake: the points are taken back and the entry disappears for the whole guild (honour book, overview, honour roll, account).
- The strike itself is no longer a line of its own ("deed struck"); struck lines are readable; the overview leaves struck entries out.

### PvP fixes
- **Battleground kills are no longer booked as open-world kills.** The kill counter is often hidden during a fight and counted afterwards – after leaving Alterac Valley it was counted in Alterac Mountains and booked with GP. Every honour line now remembers where the kill happened.
- **Names after long fights:** kills counted after a long fight kept only "(name unknown)" (honour lines older than 10 seconds were dropped). All honour lines since the last count now belong to these kills.

### Faster and smaller
- **Download about 30 % smaller:** the old painted banner (replaced earlier by the guild banner) and its pictures are gone, together with unused code and texts.
- **Raids:** the enemy detection rests in dungeons and raids (battlegrounds and arenas unchanged).
- **Honour book:** level-60 entries are checked through an index, the ledger is sorted only when it changed, turning a page no longer lays out the whole book again.
- Fewer timers (textures, blood debt checks) and values from the game checked for hidden ("secret") values before they are used.

### Fixes
- Raids: a cancelled raid showed its internal id ("Donk6b0f…") in the raid list; the current raid now shows with its name.

### Good to know before updating
- **Everybody should update:** older versions still book battleground kills as open-world kills, and they show deleted entries as struck.

## 1.4.0

### Glory: honour book, guild points, achievements
- **New menu group "Glory"** with the honour book, **Guild Points** (new), achievements and the guild banner. "Guild" keeps overview, events, members and the org chart.
- **Guild Points (new page):** the account of one person (yours, or pick any member), season or all time: balance and rank, the pots, and every credit and debit with the running balance – achievements too, which were worked out but never shown as lines. Award GP and the audit moved here.
- **Honour book is the story of the guild:** grouped by day ("08.12. · TODAY"), no points column; achievements earned are lines of their own (filter "Achievements"), a marker says what came of it ("level 60 (Rogue) → First rogue at 60"). The overview shows the newest lines the same way.
- **Guild Points: column "Character"** – which character earned it (a twink in gold: members pay into one account with several characters).
- **Enemy level** behind the name of a defeated enemy (and a blood debt), in the honour book and on the guild points page: "defeated Zerg Zergovich (50)", "(??)" for a skull. New kills store it; older ones show what your client saw of him.
- **Achievements in two tabs:** "My achievements" and "Guild achievements" (the own ones used to come under the guild's). Earned achievements come first, the open ones below.

### Banner per season, PvP cap, goals
- **The banner counts per season:** all GP of the guild in the running season (events, PvP, achievements; bounties left out, they only move GP between members). Every season starts at 0. It used to count PvP and event GP of the last 4 weeks, so last month could still make it legendary.
- **Season length:** month (default), quarter, or up to a date the leadership enters (next patch, raid tier); after the date the seasons are months again. The 2-week season is gone (counts as month).
- **PvP emphasis** in the settings: PvE (PvP ×0.5, cap 300), Balanced (cap 600, default), PvP (no cap) or custom. The cap is per person and season; PvP above it stays in the honour book but gives no more GP.
- **Goals for the next season:** the leadership sees the projection for the season. A season that ends legendary suggests the next goal (projection + 20 %, rounded down to 500; the lower levels in the same ratio). If nobody changes it, it applies from day 1 of the next season; the leadership can change this and the next season on the banner page at any time. Banner thresholds in the settings are per month and grow with longer seasons.
- **Warning in the last week** of a season when legendary is not reached yet: on the banner page, on the overview and once a day in the chat.

### Blood debt: the real killer
- **The blood debt goes to whoever dealt the killing blow**, read from the game's death recap a few seconds after the death. Before, it went to the enemy seen last – with several enemies around that could be the wrong one. A killing blow by an NPC gives no debt. Only when the recap cannot be read (up to 20 s) does the last seen enemy get it, marked in the chat message. `/gem debug pvp` shows the last death: seen last, recap killer.

### Renamed characters
- **Merge a renamed character** (Settings → My characters, leadership): pick the old name, enter the new character, confirm. Points, entries and achievements of the old name go to the new character, the old name is deleted for the whole guild (every client applies it when the settings arrive; late entries under the old name are moved too).

### Honour book
- **Markers show what came of them:** "level 60 (Rogue)", "character at 60, main professions at 300", "the first death" and guild bank gold are markers with 0 GP; their GP come from achievements, which are worked out and were only visible on the achievements page. The line now says it: "level 60 (Rogue) → First rogue at 60"; the GP are on the guild points page.
- **Level 60 only once:** a member who reached 60 could be booked twice (by himself and later by a member who saw it in the guild roster before the honour book had come in). Only the earliest line is shown (achievements counted only that one already), and a member waits 3 minutes after login before reporting someone else's 60.

### Fixes
- **Names in other scripts:** Cyrillic, Korean and Chinese names showed as boxes (honour book, bounties, members …). Every text of GEM now uses a font family like the game does: its own font for Latin letters and the game's fonts for the other alphabets. In texts with a Cyrillic name, the middle dot and the times sign are written as "-" and "x" (the Cyrillic font has neither). Cyrillic names get their Latin spelling in brackets: "Зерг Зергович (Zerg Zergovich)".
- **Guild market:** drop and quest sources no longer say "Drop: Drop: …" / "Quest: Quest: …".

### Good to know before updating
- **The banner starts at 0 every season** – in the running season it drops for everyone once 1.4 is in.
- **PvP cap:** guilds are set to "Balanced" (600 PvP GP per person and season). A PvP guild switches to "PvP" in the settings (no cap).
- **The 2-week season is gone** (counts as month).
- **Everybody should update:** older versions still count the banner over 4 weeks.

## 1.3.1

### Fixes
- **Marketplace: wrong professions.** Opening another player's profession (a link in chat, the guild roster) stored their recipes as your own, so members showed up as crafters of a profession they do not have. Such windows are no longer read, and a window is only stored for a profession you have. At login, professions you do not have leave your book, and the guild drops them too (needs this version on both sides).

## 1.3.0

### Marketplace: new professions page
- **Everything in one page, few graphics:** left the professions of the guild (persons · best skill, missing ones in red) and an overview, in the middle the recipes of the chosen profession, right the chosen recipe, at the bottom the selection.
- **Every recipe of a profession,** also the ones nobody in the guild knows, in two groups ("the guild can make" / "the guild lacks"), with filters all · guild · missing · buyable.
- **The chosen recipe:** materials with the guild stock, who in the guild can make it (online first, Whisper) and where it comes from: trainer, vendor (limited supply, link into RecipeManager), drop, quest, auction house price (search in the AH).
- **Search** finds recipes and materials in every profession.
- **Selection:** tick recipes, type or change the number (the close button removes a line), and the materials are added up with what is missing; post it in guild chat or make an Auctionator shopping list.
- **Overview:** which professions the guild has and lacks, and the recipes only one person knows, per person.
- **Poisons** are kept like every other profession and shown in the language of each client (an English client showed "Gifte").
- **Data from the addons that are there:** AtlasLoot (trainer recipes, materials, skill), QuestieDB (recipe items, vendors, drops, quests), RecipeManager (limited supply, vendor places, link into its recipe page) and Auctionator (prices, shopping list). The page says which are found; the tooltip says what is missing without the others.

### Fixes
- **Renamed or departed mains:** a main that is no longer in the guild (renamed, left) is no person any more. Its characters in the guild form the person, the best rank becomes the main; the own client takes the logged-in character as main. Before, members' lists showed the old name in lower case with the rank of another character of the person.

## 1.2.0 (beta feature)

### New: Raid vs raid (beta)
- **Several raids of the guild in the same raid race each other.** Raids of one ID week (same raid, e.g. two Hyjal raids or four Barrow Deeps raids) are compared: raids that start within 15 minutes of each other race **live**, later raids race against the times of the earlier ones (**challenge**). The first raid of a week races against the best raid of the week before.
- **Raids → Race (beta):** short name for every raid (in the raid event form, or own or rolled here; unique in the week), the raids of the week with bosses, time, raid DPS, wipes and deaths, and the bosses of your raid against another raid: approach, fight, tries, deaths, raid DPS, top DPS and the gap.
- **Window in the raid:** a small movable window with the raid clock (boss fight clock during a boss), the other raids with their bosses and the gap, and five numbers for both raids – raid DPS best boss, last boss, all bosses, top DPS one boss and all bosses. Compact, dim in combat and the message after each boss can be switched off. No sounds.
- **Pull for all raids:** the raid lead starts the usual pull timer in every raid of the race at the same time – the game's countdown, which DBM and BigWigs show as their pull bar, or the boss mod's `/pull`.
- **Guild settings** (gear → Race (beta)): what the first raid of a week sees (best raid of the week before, or nothing), whether "best raid" means the fastest time or the highest raid DPS, GP for every player of the week's winner (booked by the guild master's client after the weekly reset), suggestions on/off.
- **Suggestion to the raid leads** when two or more raids of one raid are planned in an ID week.
- **Guild records** per raid (fastest raid, raid DPS all bosses, raid DPS one boss, top DPS) with a message for a new record, and two guild achievements: "Raid vs raid" and "Neck and neck" (won live).
- Values come from the game's own damage meter after each boss (the combat log is closed to addons on Forever). One client per raid tells the guild: the raid lead at once, others only if nobody did. Members who log in later get the week from the others.

### Test log
- `/gem raidtest` shows the raid test log and how to send it on GitHub (issue form "Raid test"). After a raid evening the addon asks once for it. `/gem raidtest pull` tries a 5-second pull timer (raid lead or assistant), `/gem raidtest clear` empties the log.
- All six languages.

## 1.1.2 (2026-12-02)

### Smoother
- **Menu badges** (open raids, bounties, promotions …) are worked out at most every 3 seconds instead of on every refresh of the window – each one went through members, events or the honour book. Management without promotion rules does no work at all for its badge.
- **Contest scores, alerts and war drums go first:** they no longer wait behind a long sync of the honour book (up to a minute before).

### Fixed
- **Module card:** the points are shown in your own language (they were shown in the language of the officer whose client first described the module), and the outdated "version in the guild" line is gone for the modules in the GuildEventManager download. New module descriptions for the guild are stored in English.
- **Marketplace:**
  - an item the server cannot load no longer refreshes the page again and again; items are asked for once, and items of other addons do not refresh the page.
  - bank characters: items moved from the bank to the bags while the bank is open are counted once; the stock goes to the guild only when it changed.
  - guild bank: a tab that has not arrived yet keeps what was known; an empty guild bank is recorded as empty.
  - the books of the guild are asked for once per session again (it happened only once ever per character, so changes made while you were offline never came).
- **Preview:** members of a guild that has not switched GuildEventManager on no longer load all modules when they open the window.
- Unused texts removed (264 lines in six languages).
- **Marketplace:** only the profession interface WoW Forever has is used (the classic trade skill and craft paths are gone).

### New
- `/gem debug who` lists the members whose GuildEventManager this client has heard of – version and modules – and asks the members online (clients from 1.1.2 on answer).
- `/gem debug perf` also shows the time of each page ("page …") and of each menu badge ("badge …").

## 1.1.1 (2026-12-02)

### Fixed
- **Guild achievements are announced again:** when the guild reached a new tier (plaque, chat line, notice), 1.1.0 often stayed silent – the check looked at the result from before the new entries.
- **Only the guild master switches modules on or off:** an officer's profile could change the switches, and in guilds from 1.0 removing a module from the guild's module list switched it off for everyone. Guilds from 1.0 now get their switches written down once by the guild master.
- **No more mixed-up entries between players with similar names:** two players whose names start with the same four letters (e.g. "Monaco" and "Monalisa") could get the same id for an entry in the same second – one entry overwrote the other, or a message was dropped as a duplicate. Ids now contain a mark of the whole character, and duplicates are told apart per sender.
- Handled message ids are forgotten after an hour (the list grew all session long).

## 1.1.0 (2026-12-02)

### One download
- **All modules are included now:** Fishing, Holidays, Management and Marketplace come with GuildEventManager. The guild master switches on the ones the guild wants (guided setup or Settings » Modules); every member's addon loads them by itself, without /reload. Switched-off modules are not even loaded.
- Guilds that used a module with 1.0 keep it switched on.
- **Installed a module separately?** Uninstall the old single module in the CurseForge app – it is part of GuildEventManager now. Your data stay.
- The Discord post of the guided setup needs only one link now.

### Faster
- **No more stutter from the guild achievements:** new ledger entries (login sync, PvP evenings) no longer make the open window work out all achievements and guild achievements again for every single entry – once per burst is enough, and nothing is worked out again every 30 seconds without a change.
- **Minimap button:** the tooltip reads cached totals instead of going through the whole ledger on every hover.
- **PvP:** health changes of creatures (nameplates, target) leave the kill detection at once – before, every tick in combat built a list of all blood debts. Layer detection keeps one creature per layer instead of every creature seen in the zone. Target changes of raid members create no garbage.
- **Holidays and fishing:** own spell casts and fishing are only listened to for your own character, not for every cast in the raid.
- Smaller things: the scheduler, guild member names and addon messages create less garbage.

### New
- **Most Wanted:** officers and the guild master can put an enemy on the Most Wanted list (tick "Most Wanted" when setting a bounty). The guild pays the reward for **every** kill, the bounty never expires and stays up after it was collected; the poster shows a Most Wanted band and how often he was killed. Between two payouts lies the pause of the bounty rules (default 6 h). Officers can take him off the list.
- **Smoother poster carousel:** the posters glide without rebuilding the whole window, two posters glide too, and the live model of an enemy in sight no longer resets every second.
- `/gem debug perf` shows how often the expensive parts ran and how long they took (`/gem debug perf reset` starts again) – please add it to reports about stutter.
- **Ranks decide main and twink:** a character in a twink rank is never shown as the main of a character in a normal rank – a player's own setting is turned round. Links set by the leadership still win.
- **Org chart:** a character in a twink rank no longer appears as a person of its own in the leadership council, even before anybody linked it.

### Cleaned up
- The fishing recorder (a test tool for the developer) starts by itself on Sundays only for the leader of the guild's fishing event; everyone else can start it with `/gem debug probe fish on`.
- Old test tools are gone (`/gem debug probe model`, `sound`, `layer`), and so is unused code. Old command names (e.g. `/gem probe`) now show the normal help; the commands are under `/gem debug`.

## 1.0.0 (2026-11-30)

### New
- **Guided setup for guild masters:** opens with `/gem` in a guild that is not activated yet – activation (with the reason for the code and a check for the message of the day), event rights, points templates, PvP and raids, ranks, modules, and a ready guild chat line, message of the day and **Discord post** with all download links. Settings → General → "Run setup again".
- **Introduction for officers:** after a fresh installation, members with event rights get three short cards.
- **Live window for contests:** opens for the event leader while a contest runs ("End counting now", then "End & award points"); at the end every participant gets the big announcement with sound and the standings of all participants.
- **The leadership decides about mains and twinks:** links set by the leadership win over the players' own settings; players cannot change them.
- **Level deeds without the addon:** members without GuildEventManager are seen in the roster when they reach level 60. Second (+1 GP) and third (-1 GP) of a class to 60; for members without the addon they are announced in guild chat.
- **Modules of the guild:** a chat line and a dot on the minimap button when the guild uses modules you do not have; several new modules in one notice. Notices are shown in your own language.
- **New look:** the guild banner as addon and minimap icon; clearer Alliance colours (toned background, darker text).
- **Side bar:** the menu scrolls when there are many entries, the calendar stays at the bottom.
- **API 8** for module authors: demo mode callbacks, `API.AddDebugCommand`, all callbacks documented, editor annotations (docs/annotations).

### Changed
- Commands cleaned up: `/gem`, `/gem events`, `ach`, `banner`, `ledger`, `minimap`, `errors` and the module commands. Test and diagnosis commands moved to `/gem debug`.
- The activation code stays the same when it has to be pasted again; the leadership is told when it disappears from the guild information.

### Fixed
- The honour book showed a wrong class name for "first to 60".

## 0.9.0 (2026-11-27)

### New
- **Person instead of character:** main and twinks count as one person – GP, rankings, achievements and the PvP season. Settings → My characters; visibility for the guild, the leadership only, or nobody.
- **Guild organisation:** members list with functions, organisation chart, guild structure (ranks and functions, leadership), rank care (opens Blizzard's guild window), inactive and purge per person, bank characters, "view as rank" for the guild master.
- **Guild achievements and trophies:** 36 guild achievements (core, PvP, raids) in bronze, silver, gold and legendary; trophy wall on the banner page; modules can add their own.
- **Events:** recurring events, calendar in the side bar, event leader settings per event type, "How it works" cards, own reminders with a checklist, several event leaders (officers and the leadership may lead every event).
- **Contests:** live standings, shared places, referee results, big announcements, teams (draw, balanced or by hand), shared goal, "report end".
- **Modules of the guild:** catalogue with info cards, "not interested", notice when the guild runs a newer version. PvP and PvE parts of a module are unlocked by the guild master only.
- **Holidays** (core): modules bring holidays with dates the guild can move; their event types can be created from two weeks before.
- **Bounties:** WANTED posters, carousel on the overview, note up to 200 characters, own sounds.
- **GP:** guild points instead of "honor"; officers can add GP with a cap per entry, requests to the guild master, review page.
- **Deeds (GP like legacy points):** 2–5 characters at level 60 with both main professions at 300, double agent (60 on both factions, PvE realms), gold deposits into the guild bank (10 / 100 / 500 / 1000 / 2500 g, 1 g = 1 GP), "Softcore" on the first death (-1 GP, the guild sees it), first and second of every class to level 60 in the guild (50 / 1 GP).
- **API 7** for module authors (see docs/MODULES.md, section 6).

### New modules (separate downloads, published with 1.0)
- **GuildEventManager Fishing:** guild scoring at the Stranglethorn tournament, own fishing contest, fishing PvP teams, Anglergeddon.
- **GuildEventManager Holidays:** Winter Veil (gift giving, Secret Santa, snowball fight, snowball duels, Greench hunt), Lunar Festival (elder rally, meeting), Love is in the Air (guild ball).
- **GuildEventManager Management:** member files, activity of the last four weeks, promotion suggestions, voluntary details.
- **GuildEventManager Marketplace:** who can make what, gaps of the guild, guild stock from guild bank and bank characters.

### Changed
- Saved data no longer depends on the realm (`Name@EU`); old spellings are merged.
- Settings are grouped in the side bar and open with the gear.

### Fixed
- A score that arrives after a contest ended no longer changes the places.
