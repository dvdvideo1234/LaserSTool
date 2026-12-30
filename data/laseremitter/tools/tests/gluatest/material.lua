--[[
 * Reflection and refraction database and reading the surface material
 * Executed by GLuaTest and by data/laseremitter/tools/tests/run.lua
]]
local S = include("tests/laseremitter/sandbox.lua")
local tSet = {Reflect = LaserLib.DataReflect("*"), Refract = LaserLib.DataRefract("*")}

local function Miss(nMat, nSurf) -- Material of a surface without a texture
  return S.Beam():GetMaterialMiss("", {MatType = nMat, SurfaceFlags = nSurf or 0, HitTexture = "**studio**"}) end
local function Rows(tS) local t = {} -- Material entries only
  for sK, tR in pairs(tS) do if(isstring(sK) and istable(tR) and isnumber(tR[1])) then t[sK] = tR end end; return t end

return {
  groupName = "Laser materials",
  cases = {
    { name = "Default materials are present",
      func = function()
        for _, tS in pairs(tSet) do expect(tS[tS["#"]]).to.exist() end
      end },
    { name = "Search keys have entries",
      func = function()
        for _, tS in pairs(tSet) do
          for iD = 1, tS.Size do expect(tS[iD]).to.exist(); expect(tS[tS[iD]]).to.exist() end end
      end },
    { name = "Power ratios are between zero and one",
      func = function() local sW = ""
        for sK, tR in pairs(Rows(tSet.Reflect)) do if(tR[1] <= 0 or tR[1] > 1) then sW = sW..sK.." " end end
        for sK, tR in pairs(Rows(tSet.Refract)) do if(tR[2] <= 0 or tR[2] > 1) then sW = sW..sK.." " end end
        expect(sW).to.equal("")
      end },
    { name = "Refractive index is not less than the one of air",
      func = function() local sW = ""
        for sK, tR in pairs(Rows(tSet.Refract)) do if(tR[1] < 1) then sW = sW..sK.." " end end
        expect(sW).to.equal("")
      end },
    { name = "Missing material is found by its type",
      func = function()
        expect(Miss(MAT_GLASS)).to.equal("glass"); expect(Miss(MAT_METAL)).to.equal("metal")
        expect(Miss(MAT_SLOSH)).to.equal("water")
      end },
    { name = "Missing material is found by its surface flags",
      func = function()
        expect(Miss(0, SURF_WARP)).to.equal("water"); expect(Miss(0, SURF_TRANS)).to.equal("translucent")
        expect(Miss(0, 0)).to.beNil()
      end },
    { name = "Watermelon is not mistaken for water", when = S.Ready,
      func = function()
        for sM, bP in pairs({["watermelon"] = false, ["models/props_junk/watermelon01"] = false,
          ["glassbottle"] = true, ["water"] = true}) do
          local oP, oW = S.Prop(sM, Vector()), S.Prop(S.Wood, Vector(150, 0, 0))
          local oB = S.Run(S.Laser(Vector(-100, 0, 0), Vector(1, 0, 0)))
          expect(oB:GetTarget().Entity == (bP and oW or oP)).to.equal(true); S.Clean() end
      end },
    { name = "Studio and empty textures are not materials",
      func = function() local oB = S.Beam()
        for _, sM in ipairs({"", "**studio**", "**empty**", "**displacement**"}) do
          expect(oB:IsMaterial(sM)).to.equal(false) end
        expect(oB:IsMaterial("models/shiny")).to.equal(true)
      end }
  }
}
