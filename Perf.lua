local ADDON, ns = ...
-- 1.0.1: performance counters for /gem debug perf (technical output, English).
-- Counts and times (debugprofilestop, ms) of the expensive paths and the
-- number of events per name. Always on: a counter is a table write.
local U = ns.U
local PF = { c = {}, ms = {}, max = {}, ev = {}, since = GetTime and GetTime() or 0 }
ns.Perf = PF

local clock = debugprofilestop or function() return (GetTime and GetTime() or 0) * 1000 end
PF.Clock = clock

-- local t0 = PF.Start(); ... PF.Stop("name", t0)
function PF.Start() return clock() end
function PF.Stop(name, t0)
  local d = clock() - t0
  PF.c[name] = (PF.c[name] or 0) + 1
  PF.ms[name] = (PF.ms[name] or 0) + d
  if d > (PF.max[name] or 0) then PF.max[name] = d end
end
function PF.Count(name) PF.c[name] = (PF.c[name] or 0) + 1 end
function PF.Event(name) PF.ev[name] = (PF.ev[name] or 0) + 1 end

function PF.Reset()
  wipe(PF.c); wipe(PF.ms); wipe(PF.max); wipe(PF.ev)
  PF.since = GetTime and GetTime() or 0
end

local function sortedKeys(t)
  local k = {}
  for n in pairs(t) do k[#k + 1] = n end
  table.sort(k)
  return k
end

function PF.Lines()
  local out = {}
  local secs = (GetTime and GetTime() or 0) - PF.since
  out[#out + 1] = ("GEM perf over %.0f s"):format(secs)
  for _, n in ipairs(sortedKeys(PF.c)) do
    local ms = PF.ms[n]
    if ms then
      out[#out + 1] = ("  %-22s %6d x  %8.2f ms  avg %6.3f  max %6.2f"):format(n, PF.c[n], ms, ms / PF.c[n], PF.max[n] or 0)
    else
      out[#out + 1] = ("  %-22s %6d x"):format(n, PF.c[n])
    end
  end
  local evs = sortedKeys(PF.ev)
  if #evs > 0 then
    out[#out + 1] = "  events:"
    for _, n in ipairs(evs) do out[#out + 1] = ("    %-28s %6d"):format(n, PF.ev[n]) end
  end
  return out
end

ns.DebugExt = ns.DebugExt or {}
ns.DebugExt.perf = function(rest)
  if (rest or ""):lower():find("^reset") then PF.Reset(); U.Print("GEM perf: counters reset"); return end
  for _, l in ipairs(PF.Lines()) do print(l) end
end
