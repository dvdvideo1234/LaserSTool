--[[
 * Cutting props by moving the beam with a mirror
 * Executed by GLuaTest and by data/laseremitter/tools/tests/run.lua
]]
local S = include("tests/laseremitter/sandbox.lua")
local tCase = {}
local function Test(sN, fT) table.insert(tCase, {name = sN, when = S.Ready, func = fT}) end
local function Box(vA, vB) local t = {}
  for iD = 0, 7 do t[iD + 1] = Vector(iD % 2 < 1 and vA.x or vB.x,
    math.floor(iD / 2) % 2 < 1 and vA.y or vB.y, iD < 4 and vA.z or vB.z) end; return t end
local function Range(tS, vN) local nA, nB = math.huge, -math.huge -- Shape size along a direction
  for _, tC in ipairs(tS) do for _, vP in ipairs(tC) do
    nA, nB = math.min(nA, vN:Dot(vP)), math.max(nB, vN:Dot(vP)) end end; return nA, nB end
local function Pieces() local t = {}
  for _, oE in ipairs(ents.FindByClass("gmod_laser_piece")) do
    if(not (oE.IsMarkedForDeletion and oE:IsMarkedForDeletion())) then table.insert(t, oE) end end; return t end
-- The laser is not moved. The mirror reflects the beam to the prop and rotates by half of the beam angle
local function Hit(oL, oP) local tR = oL:DoBeam():GetTarget(); return tR ~= nil and tR.Entity == oP end
local function Sweep(oL, oM, oP, nA, nB) local nS, bH = (nA < nB) and 0.25 or -0.25, false
  for nR = nA, nB, nS do oM:SetAngles(Angle(0, 135 + nR, 0)); oL:Think(); bH = Hit(oL, oP) or bH end
  if(not bH) then error("The beam does not reach the prop") end end
local function Scene(tSet) local tS = {Cutting = true}
  for k, v in pairs(tSet or {}) do tS[k] = v end
  local oL, oM = S.Laser(Vector(0, 6, 0), Vector(1, 0, 0), tS), S.Prop(S.Mirror, Vector(100, 0, 0))
  return oL, oM, S.Prop(S.Wood, Vector(90, 100, 0)) end

Test("Shape is divided in two parts", function()
  local tS, vN = {Box(Vector(-20, -20, 0), Vector(20, 20, 5)), Box(Vector(-5, -5, 5), Vector(5, 5, 60))}, Vector(0, 0, 1)
  local tA, tB = LaserLib.CutShape(tS, vN, 30), LaserLib.CutShape(tS, vN * -1, -30)
  expect(#tA).to.equal(1); expect(#tB).to.equal(2)
  local nA, nB = Range(tA, vN); expect(nA).to.aboutEqual(30, 0.01); expect(nB).to.aboutEqual(60, 0.01)
  nA, nB = Range(tB, vN); expect(nA).to.aboutEqual(0, 0.01); expect(nB).to.aboutEqual(30, 0.01)
  expect(#LaserLib.CutShape(tS, vN, 100)).to.equal(0) end)
Test("Section has only the corners", function()
  local tS = {Box(Vector(-10, -10, -10), Vector(10, 10, 10))}
  expect(#LaserLib.CutSection(tS, Vector(0, 0, 1), 3)[1]).to.equal(4)
  expect(#LaserLib.CutSection(tS, Vector(1, 1, 1):GetNormalized(), 0)[1]).to.equal(6)
  expect(#LaserLib.CutSection(tS, Vector(0, 0, 1), 20)).to.equal(0) end)
local function Tris(vA, vB, bI) local t, b = {}, Box(vA, vB) -- Closed box made of triangles
  for _, f in ipairs({{1,3,4,2}, {5,6,8,7}, {1,2,6,5}, {3,7,8,4}, {1,5,7,3}, {2,4,8,6}}) do
    for _, i in ipairs(bI and {1,3,2, 1,4,3} or {1,2,3, 1,3,4}) do table.insert(t, b[f[i]]) end end; return t end
local function Join(tA, tB) for _, v in ipairs(tB) do table.insert(tA, v) end; return tA end
Test("Visual mesh is filled where it is cut", function()
  local function Area(tM, vN, nD) return LaserLib.GetPolygonArea(LaserLib.CutMesh(tM, vN, nD)) end
  local vZ, tM = Vector(0, 0, 1), Tris(Vector(-10, -10, -10), Vector(10, 10, 10))
  expect(Area(tM, vZ, 3)).to.aboutEqual(400, 0.1); expect(Area(tM, vZ * -1, 3)).to.aboutEqual(400, 0.1)
  expect(Area(tM, Vector(1, 1, 0):GetNormalized(), 0)).to.aboutEqual(20 * 20 * math.sqrt(2), 0.5)
  for _, tP in ipairs(LaserLib.CutMesh(tM, vZ, 3)) do for _, vP in ipairs(tP) do expect(vP.z).to.aboutEqual(3, 0.001) end end
  expect(Area(Join(Tris(Vector(-10, -10, -10), Vector(10, 10, 10)), Tris(Vector(20, 0, 0), Vector(25, 5, 5))), vZ, 3)).to.aboutEqual(425, 0.1)
  expect(Area(Join(Tris(Vector(-10, -10, -10), Vector(10, 10, 10)), Tris(Vector(5, 0, 0), Vector(15, 5, 5))), vZ, 3)).to.aboutEqual(425, 0.1)
  expect(Area(Join(Tris(Vector(-10, -10, -10), Vector(10, 10, 10)), Tris(Vector(-5, -5, -5), Vector(5, 5, 5), true)), vZ, 3)).to.aboutEqual(300, 0.1)
  for _ = 1, 18 do table.remove(tM) end; expect(LaserLib.CutMesh(tM, vZ, 3)).to.beNil() -- Sides are missing
  expect(LaserLib.CutMesh(tM, vZ, 30)).to.beNil() end)
Test("Polygon is limited by the other planes", function()
  local tP = {Vector(0, 0, 0), Vector(10, 0, 0), Vector(10, 10, 0), Vector(0, 10, 0)}
  expect(LaserLib.GetPolygonArea({LaserLib.CutPolygon(tP, Vector(1, 0, 0), 4)})).to.aboutEqual(60, 0.01)
  expect(LaserLib.GetPolygonArea({LaserLib.CutPolygon(tP, Vector(1, 1, 0):GetNormalized(), math.sqrt(50))})).to.aboutEqual(50, 0.01)
  expect(#LaserLib.CutPolygon(tP, Vector(1, 0, 0), 11)).to.equal(0) end)
Test("Planes are stored as text", function()
  local sP = LaserLib.AddPlane(LaserLib.AddPlane("", Vector(0, 0, 1), 2.5), Vector(0, -1, 0), -7)
  local tP = LaserLib.GetPlanes(sP); expect(#tP).to.equal(2); expect(tP[1][2]).to.equal(2.5)
  expect(tP[2][2]).to.equal(-7)
  expect(tP[2][1]:Distance(Vector(0, -1, 0))).to.beLessThan(0.0001) -- Normalizing is not exact in the game
  expect(#LaserLib.GetPlanes("")).to.equal(0) end)
Test("Rotating a mirror cuts the prop in two", function()
  for _, tR in ipairs({{-8, 14}, {14, -8}}) do S.Clean()
    local oL, oM, oP = Scene(); local nM = oP:GetPhysicsObject():GetMass(); Sweep(oL, oM, oP, tR[1], tR[2])
    local tP = Pieces(); expect(#tP).to.equal(2); local nS, tH = 0, {}
    for iD, oE in ipairs(tP) do local oH = oE:GetPhysicsObject(); expect(IsValid(oH)).to.equal(true)
      nS = nS + oH:GetMass(); local nA, nB = Range(oE.meShape, Vector(0, 0, 1)); tH[iD] = nB - nA
      expect(oE:LocalToWorld(oE:GetShapeCenter() * -1):Distance(oP:GetPos())).to.beLessThan(0.01); expect(oE:GetMaterial()).to.equal(S.Wood) end
    expect(nS).to.aboutEqual(nM, 0.5) -- The beam is horizontal so the pieces are above each other
    expect(tH[1] + tH[2]).to.aboutEqual(oP:OBBMaxs().z - oP:OBBMins().z - 4, 0.5) -- Beam width is 4
    oM:SetAngles(Angle(0, 135, 0)) -- The gap must be wide enough for the beam
    for _, oE in ipairs(tP) do expect(Hit(oL, oE)).to.equal(false) end end end)
Test("Gap is as wide as the beam", function()
  for _, tW in ipairs({{0.2, 1}, {1, 1}, {3, 3}, {6, 6}}) do S.Clean()
    local oL, oM, oP = Scene({Width = tW[1]}); Sweep(oL, oM, oP, -8, 14)
    local tP, tR = Pieces(), {}; expect(#tP).to.equal(2)
    for iD, oE in ipairs(tP) do local nA, nB = Range(oE.meShape, Vector(0, 0, 1)); local nZ = oE:GetPos().z
      tR[iD] = {nZ + nA, nZ + nB} end; table.sort(tR, function(a, b) return a[1] < b[1] end)
    expect(tR[2][1] - tR[1][2]).to.aboutEqual(tW[2], 0.05) end
  local oP = S.Prop(S.Wood, Vector()); expect(IsValid(LaserLib.CutEntity(oP, Vector(0, 0, 1), 0, nil, 500))).to.equal(true) end) -- Wider than the prop
Test("Prop is not cut when the beam passes trough a part of it", function()
  for _, tR in ipairs({{-8, 0}, {0, 14}, {-1, 1}}) do S.Clean(); local oL, oM, oP = Scene(); Sweep(oL, oM, oP, tR[1], tR[2])
    oL:SetOn(false); oL:Think(); oL:SetOn(true); oM:SetAngles(Angle(0, 135 + 30, 0)); oL:Think(); oL:Think()
    expect(#Pieces()).to.equal(0) end end)
Test("Prop is not cut when the option is disabled", function()
  local oL, oM, oP = Scene({Cutting = false}); Sweep(oL, oM, oP, -8, 14); expect(#Pieces()).to.equal(0) end)
Test("Beam without damage does not cut", function()
  local oL, oM, oP = Scene({Damage = 0}); Sweep(oL, oM, oP, -8, 14); expect(#Pieces()).to.equal(0) end)
Test("Number of cuts is limited", function()
  local oP = S.Prop(S.Wood, Vector()); local nX = GetConVar("laseremitter_maxpcuts"):GetInt()
  for iD = 1, nX do oP = LaserLib.CutEntity(oP, Vector(0, 0, 1), -6 + 3 * iD); expect(IsValid(oP)).to.equal(true) end
  expect(#oP.meShape).to.equal(1); expect(#LaserLib.GetPlanes(oP:GetPlanes())).to.equal(nX)
  expect(LaserLib.CutEntity(oP, Vector(1, 0, 0), 0)).to.beNil(); expect(IsValid(oP)).to.equal(true) end)
Test("Piece position is in its middle", function()
  local oP = S.Prop(S.Wood, Vector(10, 20, 30)); oP:SetAngles(Angle(20, 30, 40)); local vP = oP:GetPos()
  local vA, vB = LaserLib.CutEntity(oP, Vector(0, 0, 1), -3)
  local vF = vA:LocalToWorld(Vector(0, 0, 1)); local vC = LaserLib.CutEntity(vA, Vector(0, 0, 1), 0.5) -- Gap is added
  expect(IsValid(vC)).to.equal(true)
  for _, oE in ipairs({vA, vB, vC}) do
    for _, vN in ipairs({Vector(1, 0, 0), Vector(0, 1, 0), Vector(0, 0, 1)}) do
      local nA, nB = Range(oE.meShape, vN); expect(nA + nB).to.aboutEqual(0, 0.01) end
    expect(oE:LocalToWorld(oE:GetShapeCenter() * -1):Distance(vP)).to.beLessThan(0.05) end -- Nothing has moved
  local tP = LaserLib.GetPlanes(vC:GetPlanes()); local vW = oP:LocalToWorld(tP[1][1] * tP[1][2]) -- Same planes after the second cut
  expect(vC:WorldToLocal(vW):Dot(tP[1][1])).to.aboutEqual(vC.mePlanes[1][2], 0.05)
  local nA = Range(vC.meShape, Vector(0, 0, 1)); expect(nA).to.aboutEqual(vC.mePlanes[2][2], 0.05)
  expect(vC:WorldToLocal(vF).z).to.aboutEqual(nA, 0.05) end) -- Second cut is where it was requested
Test("Plane outside of the prop leaves it unchanged", function()
  local oP = S.Prop(S.Wood, Vector()); expect(LaserLib.CutEntity(oP, Vector(0, 0, 1), 50)).to.beNil()
  expect(IsValid(oP)).to.equal(true); expect(#Pieces()).to.equal(0) end)
Test("Laser elements can not be cut", function()
  expect(LaserLib.CanCut(S.Unit("gmod_laser_reflector", Vector()))).to.equal(false) end)

return {groupName = "Laser cutting", cases = tCase, afterEach = S.Clean}
