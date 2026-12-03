# GuildEventManager 1.2.0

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

