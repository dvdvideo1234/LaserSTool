--[[
 * Quick check outside of the game. Needs only LuaJIT
 * The main tests are in the gluatest folder and are executed by GLuaTest
 * on a real server. Here is tested only the source code and translations
 * Usage from the repository root folder:
 *   luajit data/laseremitter/tools/tests/run.lua [name]
 *   name > Run only the test files containing that name
 * The GLuaTest files are also executed here with an imitation of the game
]]
local sDir = arg[0]:gsub("\\", "/"):match("^(.*)/") or "."
local sRoot, nRoot = sDir:gsub("/?data/laseremitter/tools/tests$", "")
if(nRoot == 0) then sRoot = sDir.."/../../../.." elseif(sRoot == "") then sRoot = "." end
package.path = sDir.."/?.lua;"..package.path

local T = {Root = sRoot.."/", GMod = require("gmod")}
local sTest = "data/laseremitter/tools/tests/gluatest/"
local nPass, nFail, nSkip = 0, 0, 0

function T.Read(sN) -- Read a repository file
  local f = assert(io.open(T.Root..sN, "rb"), "Missing "..sN)
  local s = f:read("*a"); f:close(); return (s:gsub("\r\n", "\n"))
end
T.GMod.Read = T.Read
-- Loads a new copy of the library together with the entities
function T.Library()
  CLIENT, SERVER, LaserLib = false, true, nil
  table.Empty(T.GMod.Ents); table.Empty(T.GMod.Class)
  include = function(n) if(n:find("cutter.lua", 1, true)) then
    assert(loadstring(T.Read("lua/"..n), "@"..n))() end end
  assert(loadstring(T.Read("lua/autorun/laserlib.lua"), "@laserlib.lua"))()
  return LaserLib
end
function T.Equal(a, b, s) if(a ~= b) then
  error((s or "value")..": expected "..tostring(b)..", got "..tostring(a), 2) end end
function T.True(v, s) if(not v) then error(s or "expected true", 2) end end
function T.Test(sN, fT)
  local bS, vE = xpcall(fT, function(e) return tostring(e) end)
  if(bS) then nPass = nPass + 1; print("  ok    "..sN)
  else nFail = nFail + 1; print("  FAIL  "..sN.."\n          "..vE) end
end
function T.Skip(sN, sW) nSkip = nSkip + 1; print("  skip  "..sN.." ( "..sW.." )") end

-- Minimal version of the GLuaTest expectations which are being used
local function expect(v) local function Check(b, s, c) if(not b) then
    error("expected "..tostring(v).." to "..s.." "..tostring(c), 3) end end
  return {to = {
    equal         = function(c) Check(v == c, "equal", c) end,
    aboutEqual    = function(c, t) Check(math.abs(v - c) <= (t or 0.00001), "about equal", c) end,
    beLessThan    = function(c) Check(v < c, "be less than", c) end,
    beGreaterThan = function(c) Check(v > c, "be greater than", c) end,
    beNil         = function() Check(v == nil, "be", nil) end,
    exist         = function() Check(v ~= nil, "exist", "") end
  }}
end
function T.Group(sN) -- Run a file in GLuaTest format
  T.Library()
  local fOld = include; include = function(n)
    return assert(loadstring(T.Read(sTest..n:match("[^/]*$")), "@"..n))() end
  local bS, tG = pcall(include, sN..".lua"); if(not bS) then include = fOld; error(tG, 0) end
  for _, tC in ipairs(tG.cases) do local state = {}
    setfenv(tC.func, setmetatable({expect = expect}, {__index = _G}))
    if(tG.beforeEach) then tG.beforeEach(state) end
    if(tC.when == false) then T.Skip(tC.name, "Not available") else
      T.Test(tC.name, function() tC.func(state) end) end
    if(tG.afterEach) then tG.afterEach(state) end
  end; include = fOld
end

for _, sN in ipairs({"refract", "beam", "material", "unit", "trace", "cutter"}) do
  if(not arg[1] or sN:find(arg[1], 1, true)) then print(sN.." ( GLuaTest )")
    local bS, vE = pcall(T.Group, sN)
    if(not bS) then nFail = nFail + 1; print("  FAIL  "..tostring(vE)) end
  end
end
for _, sN in ipairs({"source", "language"}) do
  if(not arg[1] or sN:find(arg[1], 1, true)) then print(sN)
    local bS, vE = pcall(function() assert(loadfile(sDir.."/test_"..sN..".lua"))(T) end)
    if(not bS) then nFail = nFail + 1; print("  FAIL  "..tostring(vE)) end
  end
end
print(("\npassed %d, failed %d, skipped %d"):format(nPass, nFail, nSkip))
os.exit(nFail == 0 and 0 or 1)
