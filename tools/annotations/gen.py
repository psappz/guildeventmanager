#!/usr/bin/env python3
"""Builds docs/annotations/GuildEventManagerAPI.lua (Lua Language Server meta file)
from API.lua. Run from the addon folder: python3 tools/annotations/gen.py"""
import re, os
src = open("API.lua", encoding="utf-8").read().split("\n")
TYPES = {"e": "GEM.Event", "name": "string?", "key": "string", "id": "string", "fn": "function", "def": "table", "opts": "table?",
  "typeId": "string", "pot": "string", "amount": "number", "amt": "number", "value": "number", "delta": "number", "points": "number",
  "ts": "number", "cmd": "string", "kind": "string", "data": "table?", "text": "string", "reason": "string?", "reasonKey": "string?",
  "tab": "string?", "filter": "table?", "period": "string?", "eventId": "string?", "fields": "table?", "tbl": "table", "code": "string",
  "msg": "string", "where": "string", "delay": "number", "itemId": "number", "on": "boolean", "x": "string|number", "handle": "any",
  "modId": "string?", "moduleId": "string", "area": "string", "from": "string", "to": "string", "weekday": "number", "hhmm": "string",
  "style": "string?", "y": "number", "m": "number", "d": "number", "h": "number", "mi": "number", "parent": "table", "sub": "string?",
  "icon": "string|number?", "n": "table", "req": "table", "extra": "table?"}
CALLBACKS = ["EVENT_STARTED", "EVENT_ENDED", "EVENT_CANCELLED", "EVENT_UPDATED", "EVENT_INVITED", "EVENT_RESULTS", "SIGNUP_CHANGED",
  "POINTS_ADDED", "POINTS_REQUEST", "ACHIEVEMENT_EARNED", "GUILD_ACHIEVEMENT_EARNED", "ACTIVATED", "PROFILE_CHANGED", "WINDOW_OPENED",
  "CONTEST_SCORE", "CONTEST_END", "CONTEST_REPORT", "CONTEST_RESUME", "TEAMS_CHANGED", "PERSONS_CHANGED", "ROSTER_READ", "NOTICE",
  "MODULE_NEW", "NEWER_VERSION", "INTEREST_CHANGED", "DEMO_START", "DEMO_STOP"]
out = ["---@meta", "-- GuildEventManager public API – editor support (Lua Language Server, e.g. VS Code \"Lua\" by sumneko).",
  "-- Generated from API.lua by tools/annotations/gen.py – do not edit by hand. Full guide: docs/MODULES.md.", "",
  "---@class GEM.Event", "---@field id string", "---@field type string event type id", "---@field name string",
  "---@field leader string member key", "---@field start number realm time", "---@field finish number?",
  "---@field status \"planned\"|\"running\"|\"done\"|\"cancelled\"", "---@field signups table<string, GEM.Signup>",
  "---@field scores table<string, {v:number, at:number}>?", "---@field set table? event settings (see API.EventSettings)", "",
  "---@class GEM.Signup", "---@field on boolean", "---@field st \"in\"|\"tent\"|\"late\"|\"bench\"|\"out\"", "---@field c string? comment",
  "---@field f table? answers", "---@field t number time", "",
  "---@alias GEM.Callback " + "|".join('"%s"' % c for c in CALLBACKS), "",
  "---@class GuildEventManagerAPI", "---@field version integer API version (see docs/MODULES.md, section 6)",
  "---@field coreVersion string", "---@field L table<string, string> locale strings", "---@field Widgets table themed widgets (Widgets.lua)",
  "GuildEventManagerAPI = {}", "local API = GuildEventManagerAPI", ""]
pending = []
for i, line in enumerate(src):
    s = line.strip()
    if s.startswith("--") and not s.startswith("---"):
        pending.append(s.lstrip("- ").rstrip()); continue
    m = re.match(r"function API\.(\w+)\(([^)]*)\)(.*)", s)
    if m:
        name, params, rest = m.groups()
        tail = re.search(r"--\s*(.+)$", rest)
        doc = [p for p in pending if p and not re.fullmatch(r"[-=}{)( ]*", p)][-25:]
        if tail: doc.append(tail.group(1).strip())
        for d in doc: out.append("--- " + d)
        for p in [p.strip() for p in params.split(",") if p.strip()]:
            if p == "...": out.append("---@param ... any")
            elif name == "On" and p == "name": out.append("---@param name GEM.Callback")
            else: out.append("---@param %s %s" % (p, TYPES.get(p, "any")))
        out.append("function API.%s(%s) end" % (name, params)); out.append("")
    if not s.startswith("--"): pending = []
os.makedirs("docs/annotations", exist_ok=True)
open("docs/annotations/GuildEventManagerAPI.lua", "w", encoding="utf-8").write("\n".join(out) + "\n")
print("functions:", sum(1 for l in out if l.startswith("function API.")))
