# GuildEventManager

Plan and run guild events in WoW Forever: event points, guild honor, guild achievements with WotLK-style plaques and one total score for the whole guild. Works for Horde (clan, Orgrimmar look) and Alliance (order, Stormwind look).

The guild master activates it for the guild by pasting an activation code into the guild info. Until then the addon sends nothing. Event rights go to the guild master and a rank he chooses.

- Slash command: `/gem`
- Modules: `GuildEventManager_PvP` (guild honor, blood debts, war drums, warbands, duels of honor, oaths, bounties with Most Wanted, target alarm, season results) and `GuildEventManager_PvE` (raids: roles, dual spec, line-up with drag & drop, buffs, raid night, Raid-Helper import, raid vs raid (beta) with a window in the raid and pull for all raids) are always on. Since 1.1 `GuildEventManager_Fishing`, `GuildEventManager_Holidays`, `GuildEventManager_Management` and `GuildEventManager_Marketplace` ship in the same package too; the guild master switches them on, and switched-off modules are not loaded (LoadOnDemand)
- Diagnostics: `/gem errors` and `/gem debug perf` (how often the expensive parts ran and how long they took) – please add both to bug reports
- Languages: English, Deutsch, Français, Español, Italiano, Português
- Changes: [CHANGELOG.md](CHANGELOG.md)
- License: [MIT](LICENSE)

## Modules

GuildEventManager is modular. The core and all modules by psappz (PvP, PvE, Fishing, Holidays, Management, Marketplace) ship in one package; modules by other authors are separate addons that depend on the core. PvP modules can extend the PvP module (own PvP event types, deeds that give guild honor, honor rules, reactions to kills, deaths and war drums).

**Guild masters:** [docs/GUILD_MASTER.md](docs/GUILD_MASTER.md) – how to switch the addon on for your guild (English and German).

**Write your own module:** [docs/MODULES.md](docs/MODULES.md) – API reference, rules for the Forever client, testing checklist, API changes and compatibility promise. Working examples: [examples/GuildEventManager_Example](examples/GuildEventManager_Example) (event module) and [examples/GuildEventManager_PvPDuels](examples/GuildEventManager_PvPDuels) (PvP module).

## Repository layout

- Root: the core addon `GuildEventManager`
- `GuildEventManager_PvP/`: the PvP module, moved to its own addon folder when packaged (see `.pkgmeta`)
- `GuildEventManager_PvE/`: the PvE module (raids), moved to its own addon folder when packaged
- `GuildEventManager_Fishing/`, `GuildEventManager_Holidays/`, `GuildEventManager_Management/`, `GuildEventManager_Marketplace/`: modules switched on by the guild master (LoadOnDemand), moved to their own addon folders when packaged
- `docs/`: module guide, logo and CurseForge texts, not packaged
- `examples/`: example modules, not packaged

## Releasing

CurseForge packages every push through the repository webhook (`.pkgmeta`). Tags become release files.
