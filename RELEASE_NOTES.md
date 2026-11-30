# GuildEventManager 1.0.0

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
