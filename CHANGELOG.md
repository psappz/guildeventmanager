# GuildEventManager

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

## 0.8.4 (2026-11-22)

### Fixed
- **Fishing recorder:** error "attempt to get length of local 's' (a secret string value)" during the tournament. Hidden chat and unit values are now written as "<secret>"; after a /reload the recorder goes on with the same log.

## 0.8.3 (2026-11-22)

### New (test tool)
- **Fishing recorder** for the Stranglethorn Fishing Extravaganza: `/gem probe fish` notes what the game tells addons during the tournament (announcements, fishing loot, turn-ins, honor kills, enemies fishing). It starts by itself on Sundays 13:30–17:30 server time in Stranglethorn Vale and stops after four hours; `/gem probe fish off` stops it. The record is in `/gem export` ("Fishing recorder"). Used to build the fishing plugin.

## 0.8.2 (2026-11-21)

### Fixed
- **PvP module in battlegrounds:** the PvP module error "attempt to compare local 'isMe' (a secret boolean value)". The game hides some information about players there; the module now treats hidden values as unknown instead of failing.

## 0.8.1 (2026-11-20)

### Fixed
- **PvP alarm:** clicking the target button could bring up the game's message "*** ForceTaint_Strong *** has been blocked". The button now only targets the enemy ("Target"); the skull mark is gone, as it cannot be put on players anyway.
- **Invitation popup:** "Open GuildEventManager" gave an error ("UI_Events.lua:1305: attempt to call a nil value") instead of the short glow around your sign-up.

## 0.8.0 (2026-11-18)

### Added
- **Invitation reminder:** every member who has not answered an event yet gets a notice under the bell and a line in the chat after login. In the week before the event a popup asks for an answer: "Open GuildEventManager" leads straight to the own sign-up (with a short glow around it), "Later" asks again after three hours. The popup never comes during combat or while the window is open; Escape counts as "Later". Answering yes, no or anything else ends the reminders.
- **Help:** a "?" next to the bell explains the page you are on. While the guild has not switched the addon on, it carries a red 1: members learn that the guild master has to do it, the guild master gets a step-by-step guide on the settings page (copy the code, paste it, check – with live status).
- **Preview for members:** while the guild master has not switched the addon on – or when you are not in a guild – the window shows the sample guild with a big hint on top instead of an empty page. "Tell the guild master" opens a whisper to him with a ready text (you send it yourself). Nothing is sent or saved; the preview ends by itself once the guild is switched on.
- **Switch off:** link "Switch off GuildEventManager" at the bottom right of the settings (guild master): a guide to remove the code again. Nobody has to uninstall the addon; points, events and settings are kept.
- **API:** `API.AddHelp(id, fn)` – help text for a module's views.
- **Remind to sign up:** checkbox in the event editor, ticked by default for raids, off for the other types. The popup comes a few seconds after every login and /reload ("Later" only holds for the session) and right after a fight if it was held back.
- **Raids: early sign-up below level 60** (raid settings, on by default): from level 45 a character may sign up if there are at least (60 − own level) ÷ levels a day days left (rounded down; levels a day set in the raid settings, default 1). Below that only declining works; the sign-up box says why. Optional bonus: early sign-ups who take part get the points for taking part × levels a day. Reminders only go to level 60 characters.
- **Questions in the event editor:** up to 5 own questions per event (yes/no, choice, number, text), optionally required. Members answer them when signing up; the answers appear in the list of sign-ups.
- **Raids: assignments** (new tab): blessings per class and an aura per paladin, a totem per element per shaman, curse and bane per warlock, fear ward per priest on a tank – only what Forever offers (no Salvation, no Blessing of Light, no Curse of Shadow; banes as their own kind). Names in the client language from the game. Gaps in yellow (class without a blessing, curse twice, melee group without Windfury). "Distribute automatically" makes a start, "Into the raid chat" posts it, "Your task" on top for everyone. Per boss setup single values can differ from the standard (e.g. Fire Resistance Aura at one boss; marked with a dot), and the raid night list shows your own task for the chosen boss.
- **Raids: boss order** (settings → Raid bosses): the guild puts the bosses in its own order by drag & drop or arrows; boss setups and dropdowns follow it.
- **Raids: Raid-Helper compositions** can be imported: players are placed in their groups (field names are read tolerantly; please send us a comp JSON if something is missing).
- `/gem probe` shows what the client knows about raid bosses (encounter journal, current instance, lockouts) – for boss names in the client language later.
- **Level of an event:** the editor has a field "From level" (empty = all levels). Only characters of that level are reminded; the detail page shows the level. Raids use the highest player level by default. Event types can set `minLevel`.

### Changed
- Raids: the planned raids are a dropdown (weekday, date, time, name, own answer) instead of a row of buttons – guilds plan weeks ahead. Long dropdowns scroll.
- Members who are online when the guild master pastes the activation code switch on by themselves within about two minutes (before: only after `/reload`).
- New guide for guild masters: `docs/GUILD_MASTER.md`.
- Overview: "still without an answer" counts only the events you are asked to answer (declined ones and events above your level no longer count).

### Fixed
- PvP target alarm: the game blocked showing, hiding and resizing the alarm in combat (because of the protected target button inside it). The window now works in combat; the target button is placed after the fight.
- Opening an event from a notice right after login showed the event list instead of the event.
- Addon messages from players outside the guild are now ignored on every channel. Before, a stranger could whisper sign-ups or points to a member.

## 0.7.0 – 2026-11-16 (beta test)

### Added
- **New window layout:** a side bar with the guild's areas (Overview, Events, Honor book, My achievements, Banner) and the modules (Raids, PvP), each module with its sub tabs. The gear opens the settings – with the rule pages of the modules (PvP rules, target alarm, raids) as sub tabs –, the bell shows notices (new events, raid groups, sightings), the guild crest opens the banner. Core API 5: `API.AddModule(id, { label, icon, order, badge, tabs })`, `API.AddSettingsPage`, `API.AddNotice`; `API.AddTab` with `parent` puts a tab into a module entry.
- **Overview:** banner progress, the next event (a click opens its sign-up), your own sign-ups, the newest bookings of all modules and the notices.
- **Honor book:** every booking of every module in one list with the module as a tag and a filter chip per module; event managers strike entries with a right-click. Modules say how their entries read with `API.AddLedgerFormat`.
- **Sign-up per event:** a click on an event opens its page with "Your sign-up": Yes, Tentative, Late, Bench or No, a comment (60 characters) and the event's own questions. The list of sign-ups is grouped by state and shows the answers. The event list shows "you: Yes" and so on. Tentative and bench are not counted as taking part and are not invited.
- **Sign-up fields (API 5):** event types ask their own questions with `signupFields` (`auto` read from the game, `choice`, `multi`, `number`, `check`, `text`; required, default, check, hidden, lead-only). The answers travel with the sign-up; members without the module can still sign up.
- **Invite all** on every event (event page, raid night): invites everyone signed up with Yes or Late who is online, turns the party into a raid when needed. Needs group lead or assistant.
- **Raids – new module GuildEventManager_PvE, part of the package** (entry "Raids"):
  - Raid events for The Barrow Deeps (10, 2 groups, 8 bosses), Hyjal Summit (20, 4 groups, 13 bosses) and Onyxia's Lair (40, 8 groups, Drakefire Amulet). Raids are data, more can be added.
  - Who may create and lead raids: the event managers plus every rank down to the one set in the settings (default: the rank below the guild master). Raid leads below the event-manager rank plan, invite and sort; honor for a raid is booked by an event manager when closing it.
  - Sign-up with role (main tank, 2nd tank, melee, range, healer) and second role, only the roles the class can play (no range paladins, no tank priests). A sign-up without a role stays "role open" instead of being guessed; the raid lead sets roles per raid with a right-click in the line-up.
  - Specs ("My specs"): on WoW Forever every class has one talent tree with the classic trees side by side. The main spec is "Automatic" – the tree with the most points, following the talents – or chosen by hand; the second spec comes from the second talent group or is chosen by hand. The talent points are shown (e.g. Discipline 17 · Holy 0 · Shadow 15). Specs are sent to the guild; the raid lead may correct them.
  - Overview of the sign-ups by role with the wanted numbers per raid (settings), tentative and bench below.
  - Line-up: groups with drag & drop – into another group moves, onto a player of another group swaps, inside a group reorders; click and click the target works too. Tanks always stand on top of their group. Role icons (shield, healing, sword, bow) on every slot. "Fill groups" spreads tanks and healers.
  - Boss setups: per boss a member can play his second role (right-click); the boss list switches the line-up.
  - Buffs, debuffs and utility of the line-up, raid-wide and per group with hints ("melee without Windfury"); cure poison and cure disease are separate (priests remove disease, not poison). A click on an entry highlights everyone who brings it. Boss needs for Onyxia (fear protection, Tremor Totem in every group, fire resistance to be filled in after the first tries).
  - Raid night: invite all, sort the raid into the planned groups, readiness per member (online, addon, lockout of this week, Drakefire Amulet, bench count), text for Discord.
  - Raid-Helper import: paste the event JSON; Discord names are matched to characters once and remembered per Discord ID, the class comes from the spec name. A sign-up made in the addon always wins.
  - `/gem raid` opens the raids, `/gem raid an|vorläufig|spät|bank|ab` signs up for the next raid, `/gem raid import`.
- **PvP target alarm** (like RareScanner): an enemy player with a bounty, your blood debt, an oath naming him, or on your watch list comes into sight (nameplate, target, mouseover, target of a group member). A window shows why, with a protected button "Target and mark with skull" (prepared out of combat only) and "Call the guild", which sends the sighting with position; others get a notice with a waypoint. At most one alarm per enemy and minute, off in capitals, inns and battlegrounds (settings), closes after 30 s. `/gem watch <name>` keeps your own watch list.
- **`/gem probe`** checks what this client gives addons (talent groups, lockouts, amulet, invite and raid sorting, waypoints, protected buttons, size of the paste box) and adds the result to `/gem export`. Modules add checks with `API.AddProbe`.
- **Bounties** (new tab "Bounties", `/gem bounty <enemy> <honor>`): a member puts honor on the head of an enemy player – at least 5 more than a normal kill gives (8 with the default rules), at most 50. The bounty only pays when the addon is sure the kill was yours: the enemy died in your target (or the honor line names him); an enemy seen dying only by his nameplate may be somebody else's kill and gives a hint instead. The honor is taken from him right away; whoever of the guild kills that player first gets it. After 7 days, or when withdrawn, the poster gets it back. Rules for the guild master and event managers: smallest and largest bounty, run time, open bounties per member. The guild is told when a bounty is set and collected; an enemy with a bounty in the target frame gives a "Wanted" notice. Two members claiming at the same moment: the earlier one gets it, the other books it back. Core API 4: `Pts.SELF_NEG`, members may book a minus for themselves for bounties. PvP API 4: `PvP.OpenBounties`, `PvP.WonBounties`, `PvP.BountyOn`, `PvP.PostBounty`, callbacks `PVP_BOUNTY_NEW`, `PVP_BOUNTY_WON`.

### Changed
- **Guild banner from the guild tabard:** the banner is painted per faction (Horde: dark wood, leather, iron and tusks; Alliance: pale wood, steel and gold) and grows with the level – 1 pennant, 2 full banner with the guild emblem, 3 trim and tassels, 4 finial and sheen. The levels have names per faction: Horde Forged · Tempered · Feared · Legendary, Alliance Armed · Proven · Celebrated · Legendary. The cloth takes the tabard's background colour, the hem its border colour, and the emblem is drawn by the game exactly as on the tabard. `/gem tabard` shows a test drawing, `/gem probe` the tabard data.
- **Guild emblem in the window header:** the guild's own emblem on a shield in the tabard colour (the faction crest when the guild has no tabard). Choice buttons are capsules like in the mockup.
- **New look:** own icons for the side bar, bell (with a red count), gear and close; the guild crest per faction and the guild name as the window title; coloured tags for modules (PvP red, Raids gold) and sign-up states; date tiles in the event list and on the event page; check and cross as icons; role symbols (shield, cross, sword, bow) and two-line slots with spec and second role in the raid line-up; buffs per group as coloured capsules.
- **Achievements are now "My achievements":** they are earned by you alone and bring honor to you. Guild achievements, won together for the banner, and trophies follow in 0.9.0.
- The PvP tabs are sub tabs of "PvP" (Overview, Kills, Duels & Oaths, Bounties); the PvP rules moved to the settings.
- The guild roster now remembers the class of every member (for raids).
- **Names in the PvP kill log:** a kill whose name the addon could not see no longer says "defeated an enemy". It takes the enemy you last had in your target during the fight (within 2 minutes); only if there is none it says "(name unknown)". Older entries with "an enemy" are shown the same way.
- **Feign Death:** a hunter playing dead looks dead and drops out of the target. An enemy that "dies" in your target but is gone from it half a second later is treated as feigning: his name is never used for a kill, a bounty or a blood debt. An enemy seen dead and then alive again is taken off the list. `/gem pvpcheck` shows how many feigns were caught.
- **Duels of honor need a named witness.** The challenger names the opponent, a witness (a guild member who does not fight) and an optional stake – three labelled fields in the tab, or `/gem duel <opponent> <witness> [stake]`. Only that witness can confirm the winner, after a confirmation dialog; buttons, the prompt after the duel and votes of anyone else are gone or ignored. The witness is told when they are named and when the duel starts. Duels sent by 0.6.0 clients have no named witness and can no longer be confirmed from this version – take them back and challenge again. The rule "Witnesses (duel)" is no longer shown. PvP API 4: `PvP.Challenge(name, witness, stake)`.
- **Challenge, answer and duel can be days apart.** The opponent has a day to answer (was 30 minutes); after that the duelists meet the witness whenever it suits them, within the new rule "Days to fight an accepted duel of honor" (default 3, was 2 hours). The witness keeps the duel over relogs and takes over an acceptance they missed while offline. When the witness opens the addon window, it asks who won (winner A / winner B / Later), then asks to confirm; `/gem witness` without a name asks as well. Core API 4: callback `WINDOW_OPENED`.
- **Minimum rank for duel witnesses:** new rule "Witness: minimum rank" (a dropdown with the guild's ranks, default every rank). A challenge with a witness below that rank is refused with a message; the tab shows the required rank.
- **Daily limits for duels of honor,** so duels cannot make up for missing world PvP: new rules "Duels of honor per day" for the whole guild (default 5) and "per member and day" (default 1, 0 = no limit), set by the guild master and event managers like the honor per duel. A day ends at the game's daily reset. Open, fought and booked duels count; declined and taken-back ones don't. The tab shows today's count.
- **Painted clan / order banner:** hand-painted art for all four stages of both factions (cloth, sigil with an own emblem per faction, trophies, braziers with flickering flames), a leather (Horde) or parchment (Alliance) card background, and the stages as small pictures below the banner.

### Fixed
- **Victim names missing although the enemy was in the target.** During a fight the game's kill counter is often unreadable, so the kill is counted after the fight – when the target is long gone. The PvP module now remembers every enemy player it sees die (target and nameplates, also when the name was only readable before the fight) and gives those names to the kills counted later. `/gem pvpcheck` and `/gem export` show what was seen at the last kills.

## 0.6.0 (beta)

### Changed
- **"Mak'gora" is now "Duel of Honor" everywhere** (both factions, all languages). In WoW Hardcore, Mak'gora means a duel to the death; ours is a normal duel. The challenge dialog and the tab now say so: nobody dies, no character is lost. The command is `/gem duel` (German `/gem duell`); `/gem makgora` is gone. The tab is called "Duels & Oaths". Existing duels and achievements are kept.
- **New event editor** in four steps on one page:
  - *What?* – event types as tiles with icon and description.
  - *When?* – today, tomorrow and the next weekdays as buttons (or any date), time from lists in 15-minute steps, duration as buttons (1 h, 2 h, 3 h, open end, days, weeks, season). Start and end are worked out from that – no date format to learn.
  - *Who?* – group size as buttons (everyone, group, raid 10/25/40, teams) that fill in min./max. players; the points field shows the default.
  - *Goals* – a list with "+ Add goal" and a delete button per goal; the defaults of the event type are filled in.
  - A live preview shows the event as members will see it. Errors (date in the past, min. above max.) appear before anything is sent.
- **Take back a challenge:** a duel of honor that was sent or accepted can be taken back by either duelist (button in the tab, `/gem duel cancel`) as long as no winner is booked.
- **The clan / order banner now grows with its level:** cloth in the guild colours (1), the faction sigil on it (2), trophies at its foot (3), flickering flames beside it (4). Click a stage below the banner to preview it.
- **Data export for support:** `/gem export` shows everything the addon knows on this client – character, guild state, own points and the last entries, PvP counts, game statistics, last death recap and error messages – as text to copy and send (`/gem export full` with all entries). No passwords or account data.
- **"Use as template"** on every event: copies it as a new event on the same weekday and time, the next date ahead.

### Fixed
- **Guild looked "not activated" for a while after a reconnect.** Right after login or a reconnect the game returns an empty guild info text; the addon took that as "activation code removed". It now keeps the known state, reads again later and rides out a short "no guild" during loading screens.
- **Kills were lost** while the guild state was unknown: they are now kept for 15 minutes and booked as soon as the guild is active again. The kill counter is also checked after every fight and every 20 seconds, in case the game's counter could not be read during the fight or the session counter restarted after a disconnect.
- **"Today" higher than the season count in PvP Kills.** "Today" comes from the game, the other columns are the module's own counts, and kills the module missed (older versions, reconnects, crashes) never reached them. The module now compares its count of the day with the game's and adds what it missed.
- **PvP Kills counters dropped after a crash or disconnect.** The game saves addon data only on logout or /reload, so a disconnect loses the counts of that session. Other members now give a member back what the guild knew of him when he logs in, and their copies never go down.

### Module API
- API 3 / PvP API 3: `API.AddExport(id, fn)` for an own section in the export.
- Deprecated: callbacks `MAKGORA`, `MAKGORA_NEW` → `HONORDUEL`, `HONORDUEL_NEW`; `PvP.ActiveMakgoras()`, `PvP.MakgoraRecord()` → `PvP.ActiveDuels()`, `PvP.DuelRecord()`. The old names still work (removed in 1.2 at the earliest).
- Event types: `gmin`/`gmax` defaults are used by the editor; `icon` and `descKey` are shown on the type tiles.

## 0.5.0 (core and PvP module)

### New
- **Languages:** French, Spanish (also Mexican Spanish), Italian and Brazilian Portuguese for the core and the PvP module.
- **Mak'gora / duel of honor** (PvP): challenge a guild member with a stake (`/gem makgora <name> [stake]` or the new tab). The challenged one accepts, a guild member watches as witness and confirms the winner; the winner gets 10 honor. Once a week per pair. If the game's duel message is readable, the witness is asked directly.
- **Oaths** (PvP): swear a small, great or mighty oath (10 / 25 / 40 honor, `/gem oath`). Two witnesses confirm it was kept within 14 days.
- **Season results** (PvP): Season Podium (places 1–3 of guild honor), Champion of the Clan / Order (place 1, honor name "Champion" for the next season), Unstoppable (the guild reaches 5000 honor in a season – everyone who helped earns it). Shown in the new tab with the last three seasons and the progress towards the goal.
- New achievements: Mak'gora / Duel of Honor (bronze, silver, gold with honor name), Challenger, Unbeaten, Oathkeeper, Sword of the Clan / Order (meta achievement).
- All new values are in the honor rules and can be changed by event managers.
- Module API 2 / PvP API 2 (both still accept modules written for version 1): computed, repeatable and meta achievements (`compute`, `repeatable`, `progress`, `meta`, `honorPrio`); `PvP.Challenge`, `PvP.Swear`, `PvP.SeasonResults`, new callbacks `MAKGORA`, `MAKGORA_NEW`, `OATH_FULFILLED`; `debt.how` in `DEBT_PAID`. See docs/MODULES.md, section 6 (API changes), which also states the compatibility promise for 1.0.

### Fixed
- **The guild profile was sent again and again.** It held full copies of all achievements (about 5 KB), and the game drops addon messages once a client sends too fast, so parts never arrived. The profile now keeps only what event managers changed (about 0.5 KB), and all messages leave through a queue that keeps to the game's limit.

## PvP module 0.4.1

### New
- **Revenge in the guild chat** (guild setting, off by default): the avenger's client posts "[GEM] Revenge taken on X (zone) – blood debt settled!" so members without the addon see it too. Out of combat only, several revenges in one line, at most one post every 2 minutes per member (adjustable in the honor rules).
- Personal options in the PvP tab: don't post my own revenges; hide these lines of others in the guild chat.

## PvP module 0.4.0

### New
- **Revenge near you:** a debtor who dies near you (visible nameplate) while you fight settles the blood debt, as in your target.
- **Guild message:** every member sees when someone takes revenge ("Monaco Stenz took revenge on X · zone · +20 honor", "Served cold! ..."). Several revenges within seconds become one line. Personal choice in the PvP tab: chat, chat + banner, off.
- `/gem revenge` shows all blood-debt messages once with sample names.

## PvP module 0.3.2

### Fixed
- Blood debts are redeemed when the debtor dies in your target while you are fighting, also without an honorable kill (grey enemies, diminished honor). Before, a debt was only redeemed through a kill with a readable victim name, which the client never delivered.

## PvP module 0.3.1

### Fixed
- Kills now carry the victim's name when the client does not deliver a readable honor message: the dead enemy player in the target (or under the mouse) is used. Needed for the per-enemy daily limit and for redeeming blood debts.
- `/gem pvpcheck` shows the last honor message the client delivered.

## 0.4.2

### Fixed
- Demo data follows the addon language (Settings → Personal → Language), not the client language, so screenshots can be taken in English on a German client.
- Old achievement "H_ACH_BLADE" from 0.1 no longer shows up.
- Achievement settings show their labels only when an achievement is selected.
- Banner thresholds field and the rank column of PvP Kills are wide enough.

## 0.4.1

### Fixed
- `/gem demo` failed with "attempt to call a nil value": the WoW client has no `math.randomseed`; the demo uses its own generator now.

## 0.4.0 (PvP module 0.3.0)

### New
- **Module API v1** (`GuildEventManagerAPI`): register modules with event types, point pots, achievements, rules and strings; own and awarded points; events; callbacks (event started/ended/cancelled/updated, points added, achievement earned, activated, profile changed); guild messages with a module namespace; own tabs, widgets, commands.
- **PvP extension API** (`GuildEventManagerAPI.PvP`): PvP modules register deeds that give guild honor (with honor value and daily cap in the honor rules), extra rules, and react to kills, deaths, blood debts and war drums.
- Developer guide `docs/MODULES.md` and two example modules in `examples/`.
- The honor rules form shows the rules of PvP modules.

## 0.3.0 (PvP module 0.2.0)

### New
- **PvP Kills** tab: honorable kills of every member in the open world and in battlegrounds, this season and in total, plus the game's own statistics (lifetime honorable and dishonorable kills, today, this week, PvP rank with progress, highest rank). Sortable by every column. Each member sends only his own numbers.
- **Demo mode** for screenshots: `/gem demo` fills the window with sample data for the guild Neocortex and invented names. Nothing is sent or saved; `/gem demo off` or `/reload` ends it.

### Changed
- Several modules can now listen to the same guild message.

## 0.2.2

### Fixed
- No more "ADDON_ACTION_BLOCKED" messages in combat: the guild info (activation code) is read only out of combat, once per session, and kept per guild.

## 0.2.1

### Fixed
- The PvP module no longer registers for the combat log, which the Forever client (Midnight engine) closes to addons. Kills now come from the honorable-kill counter, blood debts from the enemy who last targeted you.
- Blocked or forbidden calls are written to the error log (`/gem errors`).

## 0.2.0

### New
- **PvP module** (GuildEventManager_PvP, separate folder): guild honor for open world kills, blood debts (Alliance: debts of honor), war drums (Alliance: storm bells) with waypoint and arrival honor, honor roll, honor rules, event types *Warband* and *Defense*, 12 PvP achievements.
- **Event goals** for every event type: tick them off on the event page, each reached goal gives points to all participants.
- Hidden and tiered (bronze/silver/gold) achievements; modules bring their own achievements and tabs.
- Own icon for the addon list, minimap button and addon compartment.

### Fixed
- Your own character is found in the guild roster (Forever returns first and last name separately).

## 0.1.0

- First version: events with run types, groups, sign-ups and reminders; event points and guild total; clan/order banner with member ranking; guild achievements with WotLK-style plaques; guild profile with event manager rank; sync over the guild addon channel after activation by the guild master; Horde and Alliance themes.
