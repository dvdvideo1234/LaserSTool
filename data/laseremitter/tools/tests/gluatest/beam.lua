--[[
 * Beam power, flags and the way it affects its target
 * Executed by GLuaTest and by data/laseremitter/tools/tests/run.lua
]]
local S = include("tests/laseremitter/sandbox.lua")

local function Push(bCenter) local sHit -- Returns how a prop is being pushed
  local oP = S.Fake("phys", {ApplyForceCenter = function() sHit = "center" end,
    ApplyForceOffset = function() sHit = "offset" end})
  local oT = S.Fake("prop_physics", {GetPhysicsObject = function() return oP end})
  local oL = S.Fake("gmod_laser", {GetForceCenter = function() return bCenter end})
  for _, sN in ipairs({"GetDissolveType", "GetKillSound", "GetBeamSafety", "GetBeamIgnite"}) do oL[sN] = function() end end
  local oB = S.Beam(4, 0, 100); oB.BmSource, oB.BoSource = oL, oL
  oB.BmTarget = {Hit = true, Entity = oT, HitPos = Vector(), HitNormal = Vector(0, 0, 1)}
  oB:DoDamage(oL); return sHit
end

return {
  groupName = "Laser beam",
  cases = {
    { name = "Power depends on the width and the damage",
      func = function()
        expect(LaserLib.GetPower(4, 10)).to.equal(30)
        expect(S.Beam(2, 5):GetPower()).to.equal(15)
        expect(LaserLib.IsPower(0, 0.05)).to.equal(false)
        expect(LaserLib.IsPower(0, 0.06)).to.equal(true)
      end },
    { name = "Power ratio reduces width, damage and force",
      func = function() local oB = S.Beam(4, 10, 100); oB:RegisterNode(Vector()); oB:SetPowerRatio(0.5)
        expect(oB:GetWidth()).to.equal(2); expect(oB:GetDamage()).to.equal(5); expect(oB:GetForce()).to.equal(50)
        expect(oB.NvLength).to.equal(100); expect(oB.IsTrace).to.equal(true)
      end },
    { name = "Beam without power is stopped",
      func = function() local oB = S.Beam(); oB:RegisterNode(Vector()); oB:SetPowerRatio(0)
        expect(oB.IsTrace).to.equal(false)
      end },
    { name = "Negative values are not accepted",
      func = function() local oB = S.Beam(-1, -1, -1)
        expect(oB:GetWidth() + oB:GetDamage() + oB:GetForce()).to.equal(0)
      end },
    { name = "Missing flags are not changed",
      func = function() local oB = S.Beam():SetFgTexture(true, false, true)
        oB:SetFgTexture(nil, true); local bN, bD, bF = oB:GetFgTexture()
        expect(bN).to.equal(true); expect(bD).to.equal(true); expect(bF).to.equal(true)
      end },
    { name = "Copy does not share its vectors with the beam",
      func = function() local oB = S.Beam(); local oC = oB:GetCopy()
        oB.VrOrigin:Set(Vector(1, 2, 3)); expect(oC.VrOrigin == Vector()).to.equal(true)
        expect(oC:GetPower()).to.equal(oB:GetPower())
      end },
    { name = "Force is applied to the center only when enabled",
      func = function()
        expect(Push(true)).to.equal("center")
        expect(Push(false)).to.equal("offset")
      end },
    { name = "Interval call returns the result",
      func = function()
        expect(LaserLib.Call(-1, function(a, b) return a + b end, 2, 3)).to.equal(5)
        expect(LaserLib.Call(1000, function() return 1 end)).to.beNil()
      end }
  }
}
