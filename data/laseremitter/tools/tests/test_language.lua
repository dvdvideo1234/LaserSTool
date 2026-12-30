-- Every translation must have the same keys as the English one
local T = ...
local tLang = {"bg"}
local function Load(sL)
  local t, d = {}, {}
  for sR in T.Read("resource/localization/"..sL.."/laseremitter.properties"):gsub("^\239\187\191", ""):gmatch("[^\n]+") do
    local k, v = sR:match("^([^=#][^=]*)=(.*)$")
    if(k) then if(t[k]) then table.insert(d, k) end; t[k] = v end
  end; return t, d
end
local function List(t) table.sort(t); return table.concat(t, ", ") end
local tEn = Load("en")
T.Test("en has all the control panel texts", function() local m = {}
  local s = T.Read("lua/weapons/gmod_tool/stools/laseremitter.lua")
  for _, sF in ipairs({"NumSlider%s*", "CheckBox%s*", "ComboBoxString%s*"}) do
    for k in s:gmatch("LaserLib%."..sF.."%(cPanel%s*,%s*\"([%w_]+)\"") do
      for _, e in ipairs({"", "_con"}) do local n = "tool.laseremitter."..k..e
        if(not tEn[n]) then table.insert(m, n) end end end end
  T.Equal(List(m), "", "missing")
end)
for _, sL in ipairs(tLang) do
  T.Test(sL.." has the same keys", function()
    local t, d = Load(sL); local m, x = {}, {}
    for k in pairs(tEn) do if(not t[k]) then table.insert(m, k) end end
    for k in pairs(t) do if(not tEn[k]) then table.insert(x, k) end end
    T.Equal(List(m), "", "missing"); T.Equal(List(x), "", "extra"); T.Equal(List(d), "", "repeated")
  end)
end
