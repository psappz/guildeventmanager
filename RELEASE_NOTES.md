# GuildEventManager 1.4.0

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
