# GuildEventManager

**Play together, even when you play alone.** GuildEventManager is an addon for WoW Forever that brings your guild together. It turns what every member does into something the whole guild shares – and gives guild leaders the tools to run events, raids and the guild itself.

No website, no Discord bot, no server: everything happens inside the game, for Horde and Alliance.

---

## What is it?

Most of what we do in WoW, we do alone: levelling, fishing, gathering gold, fighting in the open world. GuildEventManager notices it, shares it with your guild and compares it with your guildmates. **Every solo activity becomes a guild activity.**

- You earn **guild points (GP)** for taking part, organising and winning – and for your own deeds, like reaching level 60 or bringing gold to the guild bank.
- Rankings show who did the most this season. The **guild banner** grows with what the whole guild achieved.
- **Guild achievements** in bronze, silver, gold and legendary are unlocked together – every step puts a trophy on the guild's trophy wall.

---

## For PvP guilds: the open world is your battlefield

On PvP realms, guilds coordinate their open-world PvP with GuildEventManager.

- **Blood debt:** a guildmate was killed? His killer owes the guild – take revenge within 7 days and earn GP for it.
- **Bounties and WANTED posters:** put a price on an enemy's head – paid from the GP you earned yourself. Whoever in the guild takes him down collects it.
- **War drum / storm bell:** call the guild to your position with one click – everyone gets a waypoint.
- **Duels of honour and oaths** with witnesses, a PvP season with a podium and kill statistics.

---

## Every holiday becomes a contest among friends

Winter Veil, Lunar Festival, Love is in the Air: GuildEventManager turns each seasonal holiday into a competition with your own guild. Hand out gifts, play Secret Santa, fight snowball battles and duels, hunt the Greench – with live standings and points for the winners. *(Holidays module)*

The same goes for the **Sunday fishing tournament**: your guild runs its own ranking alongside the official one. *(Fishing module)*

---

## Run events and raids – and see how they went

- **Events:** sign-ups with yes / tentative / late / bench / no, reminders with checklists, recurring events and a calendar.
- **Raids:** templates for Barrow Deeps, Hyjal Summit and Onyxia's Lair · roles and dual spec · lineup by drag & drop · buffs, debuffs and assignments at a glance · invite and sort the raid with one click · Raid-Helper import.
- **Contests:** live standings for everyone, teams up to 40, the event leader as referee – and when it ends, everyone sees the result at once.
- **Measure performance:** who took part, who led, who won – everything lands in the guild's honour book and in the rankings.

---

## Keep your guild organised

- Members list with **mains and twinks** – the leadership decides who is who.
- **Organisation chart** with functions such as raid lead, class leads, guild bank.
- **Rank care:** GuildEventManager suggests ranks for twinks and inactive members – you click them through in Blizzard's guild window.

---

## Start in 3 steps

1. **Install** GuildEventManager – every member who wants to take part.
2. **Guild master:** type `/gem`. A guided setup walks you through activation, event rights, points, PvP and raids – and gives you a ready-made message and Discord post for your guild.
3. **Done.** Members' addons switch on by themselves. The "?" at the top explains every page.

*Why an activation code?* Nothing is sent until the guild master puts a short code into the guild information. Only he can do that – so the guild leadership decides whether the guild uses GuildEventManager.

---

## Modules – add only what your guild wants

<p><a href="https://www.curseforge.com/wow/addons/guildeventmanager-fishing"><img src="https://raw.githubusercontent.com/psappz/GuildEventManager_Fishing/main/docs/media/logo.png" width="64" style="vertical-align:middle"></a>&nbsp;&nbsp;<strong><a href="https://www.curseforge.com/wow/addons/guildeventmanager-fishing">GuildEventManager Fishing</a></strong> – guild scoring at the Sunday fishing tournament, your own fishing contests, fishing PvP and Anglergeddon.</p>
<p><a href="https://www.curseforge.com/wow/addons/guildeventmanager-holidays"><img src="https://raw.githubusercontent.com/psappz/GuildEventManager_Holidays/main/docs/media/logo.png" width="64" style="vertical-align:middle"></a>&nbsp;&nbsp;<strong><a href="https://www.curseforge.com/wow/addons/guildeventmanager-holidays">GuildEventManager Holidays</a></strong> – Winter Veil (gift giving, Secret Santa, snowball fights and duels, Greench hunt), Lunar Festival, Love is in the Air.</p>
<p><a href="https://www.curseforge.com/wow/addons/guildeventmanager-management"><img src="https://raw.githubusercontent.com/psappz/GuildEventManager_Management/main/docs/media/logo.png" width="64" style="vertical-align:middle"></a>&nbsp;&nbsp;<strong><a href="https://www.curseforge.com/wow/addons/guildeventmanager-management">GuildEventManager Management</a></strong> – member files for the leadership, activity of the last four weeks, promotion suggestions.</p>
<p><a href="https://www.curseforge.com/wow/addons/guildeventmanager-marketplace"><img src="https://raw.githubusercontent.com/psappz/GuildEventManager_Marketplace/main/docs/media/logo.png" width="64" style="vertical-align:middle"></a>&nbsp;&nbsp;<strong><a href="https://www.curseforge.com/wow/addons/guildeventmanager-marketplace">GuildEventManager Marketplace</a></strong> – "Who can make it?" with materials, gaps of the guild, guild stock from guild bank and bank characters.</p>

When the guild master installs a module, it is switched on for the whole guild.

## Build your own module

Your guild has its own traditions? **Write a module for them.** The four modules above use only the public API – the same one your module gets: event types, contests with live standings, GP and achievements, your own page and settings, messages to the guild.

👉 **[Developer guide: building modules](https://github.com/psappz/guildeventmanager/blob/main/docs/MODULES.md)** – step by step, with examples, a test checklist and autocomplete for your editor.

---

## New in 1.0

- **Guided setup** for guild masters, with a guild chat line and a Discord post with all download links
- **Live window for contests** – the leader ends counting in one click, everyone sees the final standings
- **Four modules** as separate downloads: Fishing, Holidays, Management, Marketplace
- **The leadership decides** who is main and who is twink
- **Introduction for officers** and a new look: the guild banner as icon, clearer Alliance colours

---

## Good to know

- **Does everyone need it?** Everyone who wants to sign up and collect GP. Members without the addon can still join events in the game.
- **Is anything sent outside the game?** No. The addon talks only over the guild's addon channel.
- **Built for WoW Forever.** It uses no combat log and stays out of the way in combat.
- **Languages:** English, Deutsch, Français, Español, Italiano, Português.

## Commands

| Command | What it does |
|---|---|
| `/gem` | open the main window |
| `/gem events` · `/gem ach` · `/gem banner` · `/gem ledger` | open a page directly |
| `/gem raid` | raid overview (PvE) |
| `/gem raid yes` · `tentative` · `late` · `bench` · `no` | answer for the next raid |
| `/gem raid import` | import a Raid-Helper sign-up |
| `/gem pvp` | PvP page |
| `/gem drum help` · `rally` · `attack` [text] | war drum / storm bell for the guild |
| `/gem bounty [name] [GP]` | put a bounty on an enemy |
| `/gem watch [name]` | put an enemy on your watch list (or take him off) |
| `/gem duel [opponent] [witness] [stake]` · `/gem witness` | duel of honour |
| `/gem oath [1-3] [text]` | swear an oath |
| `/gem market [item]` | Marketplace module: who in the guild can make it? |
| `/gem minimap` | show or hide the minimap button |
| `/gem errors` | error log – please add it to bug reports |

---

Part of the **Manager family** with ConfigManager, LegacyManager, RecipeManager and DungeonManager.
Questions and bugs: GitHub (link "Source" on this page).
