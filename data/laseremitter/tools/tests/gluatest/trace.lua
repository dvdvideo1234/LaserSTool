--[[
 * Complete beams traced trough real props and laser elements
 * Executed by GLuaTest and by data/laseremitter/tools/tests/run.lua
 * Every laser is 100 units away from the center and its beam goes forward
]]
local S = include("tests/laseremitter/sandbox.lua")
local vF, vL = Vector(1, 0, 0), Vector(-100, 0, 0)
local tCase = {}
local function Test(sN, fT) table.insert(tCase, {name = sN, when = S.Ready, func = fT}) end
local function Last(oB) local tN = S.Nodes(oB); return tN[#tN] - tN[#tN - 1] end -- Final direction

Test("Beam ends at the target and its range is measured", function()
  local oL, oP = S.Laser(vL, vF), S.Prop(S.Wood, Vector())
  local oB = S.Run(oL); local tR = oB:GetTarget()
  expect(tR.Entity == oP).to.equal(true)
  local nS = oL:OBBMaxs().x + oP:OBBMaxs().x -- The beam is measured between the surfaces
  expect(oB.RaLength).to.aboutEqual(100 - nS, 1); expect(oB.NvLength).to.aboutEqual(S.Len - 100 + nS, 1) end)
Test("Beam inside a glass prop follows the law of Snell", function()
  for _, nA in ipairs({10, 20, 30, 40}) do S.Clean()
    S.Prop(S.Glass, Vector(), Angle(0, nA, 0)); local oB = S.Run(S.Laser(vL, vF)); local tN = S.Nodes(oB)
    local nI = math.deg(math.asin(math.sin(math.rad(nA)) / 1.521))
    expect(S.Angle(tN[#tN - 1] - tN[#tN - 2], vF)).to.aboutEqual(nA - nI, 1.5) end end)
Test("Beam leaves a glass prop parallel to itself", function()
  for _, nA in ipairs({0, 10, 25, 40}) do S.Clean()
    S.Prop(S.Glass, Vector(), Angle(0, nA, 0))
    expect(S.Angle(Last(S.Run(S.Laser(vL, vF))), vF)).to.beLessThan(0.1) end end)
Test("Refraction power ratio is optional", function()
  local tR = LaserLib.DataRefract("models/dog/eyeglass")
  S.Prop("models/dog/eyeglass", Vector())
  expect(S.Run(S.Laser(vL, vF)):GetDamage()).to.aboutEqual(10, 0.001); S.Clean()
  S.Prop("models/dog/eyeglass", Vector())
  expect(S.Run(S.Laser(vL, vF, {Ratio = true})):GetDamage()).to.aboutEqual(10 * tR[2] ^ 2, 0.001) end)
Test("Beam which starts inside a prop passes only when it is transparent", function()
  for _, tP in ipairs({{"", false}, {S.Wood, false}, {S.Glass, true}}) do S.Clean()
    local oL = S.Laser(Vector(), vF); local nS = oL:OBBMaxs().x
    local oP = S.Prop(tP[1], Vector(1.7 * nS, 0, 0)) -- The beam exit is inside the prop
    local oW = S.Prop(S.Wood, Vector(150, 0, 0)); local oB = S.Run(oL)
    expect(oB:GetTarget().Entity == (tP[2] and oW or oP)).to.equal(true) end end)
Test("Solid material containing `air` in its name is not air", function()
  for _, sM in ipairs({"models/alyx/alyx_faceandhair", "models/props_c17/furniturechair001a"}) do S.Clean()
    local oL, oP = S.Laser(vL, vF), S.Prop(sM, Vector())
    for _ = 1, 3 do expect(S.Run(oL):GetTarget().Entity == oP).to.equal(true) end end end) -- The result is cached after the first beam
Test("Character is transparent only when its material is changed", function()
  local function Hit(oE, bN) local oB = LaserLib.Beam(vL, vF, 100); oB.BmNoover = bN
    return oB:GetMaterialID({Hit = true, Entity = oE, HitTexture = "**studio**", SurfaceProps = util.GetSurfaceIndex("flesh"), MatType = MAT_FLESH}) end
  for _, sF in ipairs({"IsRagdoll", "IsNPC", "IsPlayer"}) do local sM = ""
    local oE = S.Fake("prop_ragdoll", {IsRagdoll = function() return false end, GetMaterials = function() return {"models/dog/eyeglass"} end,
      GetMaterial = function() return sM end}); expect(Hit(oE, true)).to.equal("models/dog/eyeglass") -- Regular prop
    oE[sF] = function() return true end; expect(Hit(oE, true)).to.equal("flesh"); expect(Hit(oE, false)).to.equal("flesh")
    sM = S.Glass; expect(Hit(oE, true)).to.equal(S.Glass); expect(Hit(oE, false)).to.equal(S.Glass) end end) -- Material tool
Test("Water around a solid prop does not make it transparent", function()
  local oL = S.Laser(Vector(), vF); local nS = oL:OBBMaxs().x
  local oP, fC = S.Prop("", Vector(1.7 * nS, 0, 0)), util.PointContents
  util.PointContents = function() return CONTENTS_WATER end -- Everything is under water
  local bS, oB = pcall(S.Run, oL); util.PointContents = fC
  expect(bS).to.equal(true); expect(oB:GetTarget().Entity == oP).to.equal(true) end)
Test("Mirror prop reflects the beam", function()
  S.Prop(S.Mirror, Vector(), Angle(0, 30, 0))
  expect(S.Angle(Last(S.Run(S.Laser(vL, vF))), vF)).to.aboutEqual(120, 0.1) end)
Test("Reflector uses its own ratio", function()
  local oR = S.Unit("gmod_laser_reflector", Vector(), Angle(0, 30, 0))
  oR:SetMaterial(S.Mirror); oR:SetReflectRatio(0.25)
  expect(S.Run(S.Laser(vL, vF, {Ratio = true})):GetDamage()).to.aboutEqual(2.5, 0.001) end)
Test("Refractor surface mode bends the beam only once", function()
  local oR = S.Unit("gmod_laser_refractor", Vector(), Angle(0, 30, 0))
  oR:SetMaterial(S.Glass); oR:SetRefractIndex(2); oR:SetHitSurfaceMode(true)
  expect(S.Angle(Last(S.Run(S.Laser(vL, vF))), vF)).to.aboutEqual(30 - math.deg(math.asin(0.25)), 0.1) end)
Test("Dimmer reduces the power by the cosine and linearly", function()
  local oD = S.Unit("gmod_laser_dimmer", Vector(), Angle(-90, 30, 0))
  local oB = S.Run(S.Laser(vL, vF)); expect(oB:GetDamage()).to.aboutEqual(10 * math.cos(math.rad(30)), 0.01)
  expect(S.Angle(Last(oB), vF)).to.beLessThan(0.1); oD:SetLinearMapping(true)
  expect(S.Run(S.Laser(vL, vF)):GetDamage()).to.aboutEqual(10 * 2 / 3, 0.01) end)
Test("Filter subtracts and clamps the beam", function()
  local oF = S.Unit("gmod_laser_filter", Vector()); oF:SetInBeamWidth(1); oF:SetInBeamDamage(4)
  local oB = S.Run(S.Laser(vL, vF)); expect(oB:GetWidth()).to.equal(3); expect(oB:GetDamage()).to.equal(6)
  oF:SetBeamPowerClamp(true)
  oB = S.Run(S.Laser(vL, vF)); expect(oB:GetWidth()).to.equal(1); expect(oB:GetDamage()).to.equal(4) end)
Test("Parallel outputs a beam perpendicular to its surface", function()
  for _, nA in ipairs({0, 15, 25, -25}) do S.Clean(); S.Unit("gmod_laser_parallel", Vector(), Angle(-90, nA, 0))
    expect(S.Angle(Last(S.Run(S.Laser(vL, vF))), Angle(0, nA, 0):Forward())).to.beLessThan(0.1) end end)
Test("Divider makes two beams with half of the power", function()
  local oD = S.Unit("gmod_laser_divider", Vector(), Angle(-90, 30, 0)); local oL = S.Laser(vL, vF)
  S.Prop(S.Wood, Vector(150, 0, 0)); oL:Think(); oD:Think()
  local oB = oD:GetHitReport(1); expect(oB).to.exist()
  expect(oB:GetDamage()).to.equal(5); expect(oB:GetWidth()).to.equal(2); expect(oD.crSorsID).to.equal(1) end)
Test("Crystal sums the beams and uses the longest one", function()
  local oC = S.Unit("gmod_laser_crystal", Vector())
  local oA = S.Laser(vL, vF, {Width = 4, Damage = 10, Length = 200})
  local oB = S.Laser(Vector(100, 0, 0), Vector(-1, 0, 0), {Width = 2, Damage = 30, Length = 300})
  oA:Think(); oB:Think(); oC:Think()
  expect(oC:GetOn()).to.equal(true); expect(oC:GetBeamWidth()).to.equal(6); expect(oC:GetBeamDamage()).to.equal(40)
  expect(oC:GetBeamLength()).to.aboutEqual(oB:GetHitReport(1).NvLength, 0.01); expect(oC.crDoment == oB).to.equal(true)
  oA:SetOn(false); oB:SetOn(false); oC:Think(); expect(oC:GetOn()).to.equal(false) end)
Test("Multi splitter keeps the flags of the source", function()
  local oM = S.Unit("gmod_laser_splitterm", Vector(), Angle(-90, 0, 0)); oM:SetBeamCount(2); oM:UpdateInternals()
  local oB = S.Run(S.Laser(vL, vF, {Disperse = true, Fresnel = true}))
  local oS = oM:DoBeam(oB:GetSource(), S.Center(), vF, oB, 1); local bN, bD, bF = oS:GetFgTexture()
  expect(bN).to.equal(false); expect(bD).to.equal(true); expect(bF).to.equal(true)
  expect(oS:GetDamage()).to.equal(5) end)
Test("Portal moves the beam to the same side of its exit", function()
  local oA, oB = S.Unit("gmod_laser_portal", Vector()), S.Unit("gmod_laser_portal", Vector(0, 100, 0))
  oA:SetEntityExitID(tostring(oB:EntIndex())); local oL = S.Laser(vL, vF)
  for _, tP in ipairs({{0, 180}, {90, 90}, {180, 0}}) do oB:SetAngles(Angle(0, tP[1], 0))
    local oR = S.Run(oL); local tN = S.Nodes(oR); expect(S.Angle(Last(oR), vF)).to.aboutEqual(tP[2], 0.1)
    expect(tN[#tN - 1]:Distance(oB:GetPos())).to.aboutEqual(oB:OBBMaxs().x, 0.5) end
  oA:SetEntityExitID("0"); expect(S.Run(S.Laser(vL, vF)):GetTarget().Entity == oA).to.equal(true) end)
Test("Sensor is turned on by a strong enough beam", function()
  local oS, oL = S.Unit("gmod_laser_sensor", Vector(), Angle(-90, 0, 0)), S.Laser(vL, vF)
  for _, tD in ipairs({{0, true}, {10, true}, {11, false}}) do oS:SetInBeamDamage(tD[1])
    oL:Think(); oS:Think(); expect(oS:GetOn()).to.equal(tD[2]) end end)
Test("Sensor origin is local and limits how far the beam starts", function()
  for _, aS in ipairs({Angle(-90, 0, 0), Angle(90, 0, 0)}) do S.Clean()
    local oS, oL = S.Unit("gmod_laser_sensor", Vector(), aS), S.Laser(vL, vF)
    for _, tP in ipairs({ -- Point relative to the center, length limit and expected state
      {vL, 50, true}, {Vector(0, 200, 0), 50, false}, {Vector(0, 200, 0), 250, true}, {Vector(0, 200, 0), 0, true}}) do
      oS:SetOriginLocal(oS:WorldToLocal(S.Center() + tP[1])); oS:SetInBeamLength(tP[2])
      oL:Think(); oS:Think(); expect(oS:GetOn()).to.equal(tP[3]) end
    oS:SetOriginLocal(Vector()); oS:SetInBeamLength(50); oS:Think(); expect(oS:GetOn()).to.equal(true) end end)
Test("Sensor writes only the beam values to its outputs", function()
  local oS, tW = S.Unit("gmod_laser_sensor", Vector(), Angle(-90, 0, 0)), {}
  oS:SetInBeamWidth(1); oS:SetInBeamLength(1); oS:SetInBeamDamage(1); oS:SetInBeamForce(1)
  S.Laser(vL, vF):Think(); oS.WireWrite = function(oE, sN, vD) -- Store everything being written
    tW[sN] = tW[sN] or {}; table.insert(tW[sN], isvector(vD) and Vector(vD) or vD); return oE end; oS:Think()
  for sN, vD in pairs({Width = 4, Damage = 10, Force = 100}) do
    expect(#tW[sN]).to.equal(1); expect(tW[sN][1]).to.equal(vD) end
  for _, sN in ipairs({"Length", "Origin", "Direct", "On"}) do expect(#tW[sN]).to.equal(1) end
  expect(S.Angle(tW.Direct[1], vF)).to.beLessThan(0.1); expect(oS:GetOn()).to.equal(true) end)
Test("Dispersion splits white light into components", function()
  S.Prop(S.Glass, Vector(), Angle(0, 30, 0))
  expect(S.Run(S.Laser(vL, vF)):GetBranch().Size).to.equal(0); S.Clean(); S.Prop(S.Glass, Vector(), Angle(0, 30, 0))
  expect(S.Run(S.Laser(vL, vF, {Disperse = true})):GetBranch().Size).to.beGreaterThan(5) end)
Test("Fresnel splits do not add power", function()
  S.Prop(S.Glass, Vector(), Angle(0, 30, 0)); local oB = S.Run(S.Laser(vL, vF, {Fresnel = true}))
  local function Sum(b) local n = b:GetDamage(); for iD = 1, b:GetBranch().Size do n = n + Sum(b:GetBranch(iD)) end; return n end
  expect(oB:GetBranch().Size).to.beGreaterThan(0); expect(oB:GetDamage()).to.beLessThan(10)
  expect(Sum(oB)).to.aboutEqual(10, 0.001) end)
Test("Log is written only when it is enabled", function()
  local cV, sF, sK = GetConVar("laseremitter_ensyslog"), "laseremitter/laserlib_sv.txt", "Test "..SysTime(); local sV = cV:GetString()
  local function Has(sM) return ((file.Read(sF, "DATA") or ""):find(sM, 1, true) ~= nil) end
  cV:SetString("0"); LaserLib.Log("%s off", sK); expect(Has(sK.." off")).to.equal(false)
  cV:SetString("1"); LaserLib.Log("%s on %d", sK, 5); LaserLib.Log(sK.." 100%"); cV:SetString(sV)
  expect(Has(sK.." on 5")).to.equal(true); expect(Has(sK.." 100%")).to.equal(true) end)

return {groupName = "Laser traces", cases = tCase, afterEach = S.Clean}
