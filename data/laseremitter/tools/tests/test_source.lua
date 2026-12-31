-- Syntax and names which are used, but never defined
local T = ...
local bc = require("jit.bc")
local tFile = {"lua/autorun/laserlib.lua", "lua/laseremitter/cutter.lua", "lua/weapons/gmod_laser_rifle.lua",
  "lua/weapons/gmod_tool/stools/laseremitter.lua", "lua/entities/gmod_wire_expression2/core/custom/cl_laserbeam.lua"}
for _, sN in ipairs({"", "_crystal", "_dimmer", "_divider", "_filter", "_parallel", "_piece", "_portal", "_reflector",
  "_refractor", "_research", "_sensor", "_splitter", "_splitterm"}) do
  for _, sF in ipairs({"init", "cl_init", "shared"}) do
    table.insert(tFile, "lua/entities/gmod_laser"..sN.."/"..sF..".lua") end end
-- Provided by the game or by other addons. Add a name here only when it really exists there
local tKnow = {}
for s in ([[CLIENT SERVER ENT SWEP TOOL LaserLib WireLib E2Helper CPPI
  StarGate SeamlessPortals GWEN TOP IN_ATTACK CreateMaterial DermaMenu IsMounted LocalPlayer Material Matrix Mesh NumModelSkins PrintTable
  RunConsoleCommand SetClipboardText cam controlpanel spawnmenu]]):gmatch("%S+") do tKnow[s] = true end
local function Globals(sN) -- Returns the global names being read and written
  local fN = assert(loadstring(T.Read(sN), "@"..sN)); local tR, tW, tO = {}, {}, {}
  bc.dump(fN, {write = function(_, ...) for _, s in ipairs({...}) do table.insert(tO, s) end end,
    flush = function() end, close = function() end}, true)
  for sL in table.concat(tO):gmatch("[^\n]+") do
    local sO, sG = sL:match("%s(G[GS]ET)%s.-;%s\"([%w_]+)\"")
    if(sO == "GGET") then tR[sG] = true elseif(sO == "GSET") then tW[sG] = true end
  end; return tR, tW
end
for _, sN in ipairs(tFile) do
  T.Test(sN, function() local tR, tW = Globals(sN); local tB = {}
    for sG in pairs(tR) do
      if(not (tW[sG] or tKnow[sG] or _G[sG] ~= nil)) then table.insert(tB, sG) end
    end; table.sort(tB); T.Equal(table.concat(tB, ", "), "", "undefined")
  end)
end
