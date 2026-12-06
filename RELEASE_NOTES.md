# GuildEventManager 1.3.1

### Fixes
- **Marketplace: wrong professions.** Opening another player's profession (a link in chat, the guild roster) stored their recipes as your own, so members showed up as crafters of a profession they do not have. Such windows are no longer read, and a window is only stored for a profession you have. At login, professions you do not have leave your book, and the guild drops them too (needs this version on both sides).
