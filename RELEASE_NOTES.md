# GuildEventManager 1.1.0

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
