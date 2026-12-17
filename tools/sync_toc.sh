#!/bin/sh
# The WoW Forever client of some players only lists addons with a NAME_Camelot.toc.
# Keeps one next to GuildEventManager.toc and next to every module's TOC (run before every release).
cd "$(dirname "$0")/.." || exit 1
for toc in GuildEventManager.toc GuildEventManager_*/GuildEventManager_*.toc; do
  case "$toc" in *_Camelot.toc) continue ;; esac
  cp "$toc" "${toc%.toc}_Camelot.toc" && echo "synced ${toc%.toc}_Camelot.toc"
done
