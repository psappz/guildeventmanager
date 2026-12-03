# GuildEventManager 1.1.2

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
