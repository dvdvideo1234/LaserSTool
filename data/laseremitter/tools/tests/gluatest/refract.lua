--[[
 * Directions and power of reflected and refracted beams
 * Executed by GLuaTest and by data/laseremitter/tools/tests/run.lua
 * The tolerance is chosen for the single precision vectors in the game
]]
local S = include("tests/laseremitter/sandbox.lua")
local tMedium = {{1, 1.5}, {1.5, 1}, {1, 1.333}, {1.333, 1.521}, {1, -1.5}, {-1.5, 1}}

-- Beam going down in the XZ plane. The angle is relative to the surface normal
local function Ray(nA) local nR = math.rad(nA); return Vector(math.sin(nR), 0, -math.cos(nR)) end
local function Refract(nA, nS, nD, nN) return LaserLib.GetRefracted(Ray(nA), Vector(0, 0, nN or 1), nS, nD) end
local function Tilt(vD) return math.deg(math.atan2(vD.x, -vD.z)) end

return {
  groupName = "Laser refraction",
  cases = {
    { name = "Refracted angle follows the law of Snell",
      func = function()
        for _, tM in ipairs(tMedium) do for nA = 0, 85, 5 do
          local nS = tM[1] / tM[2] * math.sin(math.rad(nA))
          if(math.abs(nS) < 0.999) then local vD, bN, bS = Refract(nA, tM[1], tM[2])
            expect(Tilt(vD)).to.aboutEqual(math.deg(math.asin(nS)), 0.05)
            expect(bN).to.equal(true); expect(bS).to.equal(false) end
        end end
      end },
    { name = "Beam bends towards the normal in a denser medium",
      func = function()
        expect(Tilt((Refract(45, 1, 1.5)))).to.beLessThan(45)
        expect(Tilt((Refract(30, 1.5, 1)))).to.beGreaterThan(30)
      end },
    { name = "Both sides of the surface normal give the same result",
      func = function()
        for _, tM in ipairs(tMedium) do for _, nA in ipairs({0, 20, 40, 80}) do
          local vA, vB = Refract(nA, tM[1], tM[2], 1), Refract(nA, tM[1], tM[2], -1)
          expect(vA:Distance(vB)).to.beLessThan(0.0001) end end
      end },
    { name = "Refraction in the opposite direction restores the beam",
      func = function()
        for nA = 0, 80, 10 do
          local vD = LaserLib.GetRefracted((Refract(nA, 1, 1.5)), Vector(0, 0, 1), 1.5, 1)
          expect(vD:Distance(Ray(nA))).to.beLessThan(0.001) end
      end },
    { name = "Beam is fully reflected above the critical angle",
      func = function() local nC = LaserLib.GetRefractAngle(1.5, 1, true)
        expect(nC).to.aboutEqual(41.8103, 0.001)
        expect((select(2, Refract(nC - 0.5, 1.5, 1)))).to.equal(true)
        local vD, bN = Refract(nC + 0.5, 1.5, 1); expect(bN).to.equal(false)
        expect(vD:Distance(LaserLib.GetReflected(Ray(nC + 0.5), Vector(0, 0, 1)))).to.beLessThan(0.0001)
      end },
    { name = "Same medium does not change the direction",
      func = function() local vD, bN, bS = Refract(40, 1.5, 1.5)
        expect(vD:Distance(Ray(40))).to.beLessThan(0.0001)
        expect(bN).to.equal(true); expect(bS).to.equal(true)
      end },
    { name = "Arguments are not changed",
      func = function() local vD, vN = Vector(3, 0, -4), Vector(0, 0, 2)
        LaserLib.GetRefracted(vD, vN, 1, 1.5); LaserLib.GetReflected(vD, vN)
        expect(vD == Vector(3, 0, -4)).to.equal(true); expect(vN == Vector(0, 0, 2)).to.equal(true)
      end },
    { name = "Reflected angle is equal to the incident one",
      func = function()
        for nA = 0, 85, 5 do for _, nN in ipairs({1, -1}) do
          local vD = LaserLib.GetReflected(Ray(nA), Vector(0, 0, nN))
          expect(vD.x).to.aboutEqual( Ray(nA).x, 0.0001)
          expect(vD.z).to.aboutEqual(-Ray(nA).z, 0.0001) end end
      end },
    { name = "Fresnel reflection grows with the angle",
      func = function() local oB, nP = S.Beam(), 0
        expect(oB:GetRatioSchlick(1, 1.5, 1)).to.aboutEqual(0.04, 0.0001)
        expect(oB:GetRatioSchlick(1, 1, 0.5)).to.equal(0)
        for nA = 10, 90, 10 do local nR = oB:GetRatioSchlick(1, 1.5, math.cos(math.rad(nA)))
          expect(nR).to.beGreaterThan(nP); nP = nR end
        expect(nP).to.aboutEqual(1, 0.0001)
      end },
    { name = "Exact Fresnel ratios match a perpendicular beam",
      func = function() local nS, nP = S.Beam():GetRatioFresnel(1, 1.5, 1)
        expect(nS + nP).to.aboutEqual(0.04, 0.0001)
      end }
  }
}
