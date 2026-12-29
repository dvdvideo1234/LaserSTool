--[[
 * Functions which are shared between the laser elements
 * Executed by GLuaTest and by data/laseremitter/tools/tests/run.lua
]]
local S = include("tests/laseremitter/sandbox.lua")
local tClass = {"gmod_laser", "gmod_laser_crystal", "gmod_laser_reflector", "gmod_laser_splitter",
  "gmod_laser_divider", "gmod_laser_sensor", "gmod_laser_dimmer", "gmod_laser_splitterm", "gmod_laser_portal",
  "gmod_laser_parallel", "gmod_laser_filter", "gmod_laser_refractor"}

local function Power(oE, nA, bLin) local nR = math.rad(nA) -- Hits the top at this angle
  return oE:GetHitPower(Vector(0, 0, 1), {HitNormal = Vector(0, 0, 1)},
    {VrDirect = Vector(math.sin(nR), 0, -math.cos(nR))}, bLin) end
local function Count(oE, ...) -- Every argument is a beam coming from that source
  oE.crSorsID = 0; for _, v in ipairs({...}) do oE:SetArrays(v) end
  oE:UpdateArrays(); return oE.crSorsID, #oE.maSetup[1].Data end

return {
  groupName = "Laser elements",
  beforeEach = function(state) state.Unit = S.Unit("gmod_laser_divider", Vector()) end,
  afterEach = S.Clean,
  cases = {
    { name = "Laser elements are created without errors", when = S.Ready,
      func = function()
        for iD, sC in ipairs(tClass) do local oE = S.Unit(sC, Vector(0, 0, 100))
          expect(IsValid(oE)).to.equal(true); expect(LaserLib.IsUnit(oE)).to.equal(true)
          if(oE.Think) then oE:Think() end; expect(IsValid(oE)).to.equal(true); oE:Remove() end
      end },
    { name = "Hit power is the cosine of the angle", when = S.Ready,
      func = function(state)
        for nA = 0, 90, 15 do local bH, nP = Power(state.Unit, nA)
          expect(bH).to.equal(true); expect(nP).to.aboutEqual(math.cos(math.rad(nA)), 0.0001) end
      end },
    { name = "Linear hit power goes from one to zero", when = S.Ready,
      func = function(state)
        for nA = 0, 90, 15 do local _, nP = Power(state.Unit, nA, true)
          expect(nP).to.aboutEqual(1 - nA / 90, 0.001) end
      end },
    { name = "Linear hit power is a number for not normalized beams", when = S.Ready,
      func = function(state)
        local _, nP = state.Unit:GetHitPower(Vector(0, 0, 1), {HitNormal = Vector(0, 0, 1)}, {VrDirect = Vector(0, 0, -1.001)}, true)
        expect(nP).to.equal(1)
      end },
    { name = "Only the surface of the normal is accepted", when = S.Ready,
      func = function(state) local oE = state.Unit
        for _, tN in ipairs({{Vector(0, 0, 1), true}, {Vector(0, 0, -1), true}, {Vector(1, 0, 0), false}}) do
          expect((oE:GetHitPower(Vector(0, 0, 1), {HitNormal = tN[1]}))).to.equal(tN[2]) end
      end },
    { name = "Surface normal is rotated with the entity", when = S.Ready,
      func = function() local oE = S.Unit("gmod_laser_divider", Vector(0, 0, 100), Angle(90, 0, 0))
        expect((oE:GetHitPower(Vector(0, 0, 1), {HitNormal = Vector(1, 0, 0)}))).to.equal(true)
        expect((oE:GetHitPower(Vector(0, 0, 1), {HitNormal = Vector(0, 0, 1)}))).to.equal(false)
      end },
    { name = "Sources are registered only once", when = S.Ready,
      func = function(state) local oE = state.Unit
        for _, tC in ipairs({{1, "A", "A"}, {2, "A", "B", "B"}, {3, "A", "A", "B", "B", "C"}, {2, "A", "B", "A", "B"}}) do
          local nC, nD = Count(oE, unpack(tC, 2)); expect(nC).to.equal(tC[1]); expect(nD).to.equal(tC[1]) end
      end },
    { name = "Old sources are removed from the list", when = S.Ready,
      func = function(state) local oE = state.Unit
        Count(oE, "A", "B", "C"); local nC, nD = Count(oE, "B")
        expect(nC).to.equal(1); expect(nD).to.equal(1); expect(oE.maSetup[1].Data[1]).to.equal("B")
      end },
    { name = "Restore override does not replace the removal", when = S.Ready,
      func = function(state) local oE, sHit = state.Unit, ""
        local fRem = function() sHit = sHit.."remove " end
        oE.OverrideOnRemove, oE.OverrideOnRestore = fRem, function() sHit = sHit.."restore " end
        LaserLib.Configure(oE); oE:OnRestore(); oE:OnRemove(); expect(sHit).to.equal("restore remove ")
      end },
    { name = "Settings are stored for the duplicator", when = S.Ready,
      func = function() local oL = S.Laser(Vector(0, 0, 100), Vector(1, 0, 0))
        oL:Setup(3, 200, 5, "trails/laser", "core", "", "", "", true, false, 50, true, {0}, true, true,
          false, false, false, false, Color(10, 20, 30, 40), false)
        local tC = oL:GetTable().rayColor
        expect(table.concat(tC, " ")).to.equal("10 20 30 40"); expect(oL:GetTable().width).to.equal(3)
      end }
  }
}
