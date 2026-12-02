# GuildEventManager 1.1.1

### Fixed
- **Guild achievements are announced again:** when the guild reached a new tier (plaque, chat line, notice), 1.1.0 often stayed silent – the check looked at the result from before the new entries.
- **Only the guild master switches modules on or off:** an officer's profile could change the switches, and in guilds from 1.0 removing a module from the guild's module list switched it off for everyone. Guilds from 1.0 now get their switches written down once by the guild master.
- **No more mixed-up entries between players with similar names:** two players whose names start with the same four letters (e.g. "Monaco" and "Monalisa") could get the same id for an entry in the same second – one entry overwrote the other, or a message was dropped as a duplicate. Ids now contain a mark of the whole character, and duplicates are told apart per sender.
- Handled message ids are forgotten after an hour (the list grew all session long).
