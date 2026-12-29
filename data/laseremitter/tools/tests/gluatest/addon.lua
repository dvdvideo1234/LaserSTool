--[[
 * Checks whether the addon is loaded in the game correctly
 * Executed only by GLuaTest as it needs a real server
]]
local S = include("tests/laseremitter/sandbox.lua")
local tClass = {"gmod_laser", "gmod_laser_crystal", "gmod_laser_reflector", "gmod_laser_splitter",
  "gmod_laser_divider", "gmod_laser_sensor", "gmod_laser_dimmer", "gmod_laser_splitterm", "gmod_laser_portal",
  "gmod_laser_parallel", "gmod_laser_filter", "gmod_laser_refractor"}

return {
  groupName = "Laser addon",
  afterEach = S.Clean,
  cases = {
    { name = "Library is loaded",
      func = function()
        expect(LaserLib).to.exist(); expect(LaserLib.IsInit()).to.equal(true)
      end },
    { name = "Tool is registered in the tool gun",
      func = function() local tGun = weapons.GetStored("gmod_tool")
        expect(tGun).to.exist(); expect(tGun.Tool["laseremitter"]).to.exist()
      end },
    { name = "Laser elements are registered",
      func = function()
        for iD, sC in ipairs(tClass) do
          expect(scripted_ents.GetStored(sC)).to.exist(); expect(LaserLib.GetClass(iD)).to.equal(sC) end
      end },
    { name = "There is an empty place for the other tests",
      func = function()
        expect(util.IsValidModel(S.Model)).to.equal(true); expect(S.Ready).to.equal(true)
      end },
    { name = "Laser elements are created without errors", when = S.Ready,
      func = function()
        for iD, sC in ipairs(tClass) do local oE = S.Unit(sC, Vector())
          expect(IsValid(oE)).to.equal(true); expect(LaserLib.IsUnit(oE)).to.equal(true)
          if(oE.Think) then oE:Think() end; expect(IsValid(oE)).to.equal(true); S.Clean() end
      end }
  }
}
