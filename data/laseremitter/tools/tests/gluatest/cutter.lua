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
local function Mode(bV) GetConVar("laseremitter_cutsmesh"):SetString(bV and "1" or "0") end
local bMode = GetConVar("laseremitter_cutsmesh"):GetBool()
local function Speed(nV) GetConVar("laseremitter_cutspeed"):SetString(tostring(nV)) end
local nSpeed = GetConVar("laseremitter_cutspeed"):GetFloat()
local function Scene(tSet) Speed(0); Mode(true); local tS = {Cutting = true}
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
    local oL, oM, oP = Scene(); local nM = oP:GetPhysicsObject():GetMass()
    local nA, nB = Range(LaserLib.GetShape(oP), Vector(0, 0, 1)); local nH = nB - nA -- Bounding box is bigger in the game
    Sweep(oL, oM, oP, tR[1], tR[2])
    local tP = Pieces(); expect(#tP).to.equal(2); local nS, tH = 0, {}
    for iD, oE in ipairs(tP) do local oH = oE:GetPhysicsObject(); expect(IsValid(oH)).to.equal(true)
      nS = nS + oH:GetMass(); local nA, nB = Range(oE.meShape, Vector(0, 0, 1)); tH[iD] = nB - nA
      expect(oE:LocalToWorld(oE:GetShapeCenter() * -1):Distance(oP:GetPos())).to.beLessThan(0.01); expect(oE:GetMaterial()).to.equal(S.Wood) end
    expect(nS).to.aboutEqual(nM, 0.5) -- The beam is horizontal so the pieces are above each other
    expect(tH[1] + tH[2]).to.aboutEqual(nH - 4, 0.1) -- Beam width is 4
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
Test("Cutting takes time", function()
  local function Pass(oL, oP, nD, nT, nZ, bB) -- Beam along the X axis moving along Y for nT seconds
    for nI = 0, 40 do local nY = (bB and -1 or 1) * (nI - 20) * 0.65
      local tS = oL.meCuts and oL.meCuts[oP]; if(tS) then tS.Time = CurTime() - nT / 40 end
      LaserLib.CutSample(oL, oP, oP:LocalToWorld(Vector(-12, nY, nZ)), Vector(1, 0, 0), nil, 1, nD) end
    LaserLib.CutUpdate(oL); LaserLib.CutUpdate(oL); return #Pieces() end
  local oP = S.Prop(S.Wood, Vector()); local vA, vB = oP:OBBMins(), oP:OBBMaxs()
  local nT, oL = (vB.x - vA.x) * (vB.y - vA.y) / (50 * 10), {}; Speed(50) -- Time needed for damage 10
  expect(Pass(oL, oP, 10, nT * 0.6, 0)).to.equal(0) -- Too fast
  expect(Pass(oL, oP, 10, nT * 0.6, 8)).to.equal(0) -- Another place
  expect(Pass(oL, oP, 10, nT * 0.6, 8, true)).to.equal(2) -- Continues in the opposite direction
  S.Clean(); oP = S.Prop(S.Wood, Vector()); expect(Pass(oL, oP, 10, nT * 1.1, 0)).to.equal(2)
  S.Clean(); oP = S.Prop(S.Wood, Vector()); expect(Pass(oL, oP, 20, nT * 0.6, 0)).to.equal(2) -- Bigger damage is faster
  S.Clean(); oP = S.Prop(S.Wood, Vector()); expect(Pass(oL, oP, 10, nT * 0.6, 0)).to.equal(0)
  oP.meCutWork.Time = CurTime() - 6; expect(Pass(oL, oP, 10, nT * 0.6, 0)).to.equal(0) end) -- Forgotten
local function Follow(oP, tP, nW) -- Beam along the X axis following the points {y, z} in entity space
  if(tP.Mesh ~= false) then Mode(true) end
  local oL = {}; for iD = 1, #tP - 1 do local vA, vB = tP[iD], tP[iD + 1]
    for nI = 0, 20 do local nR = nI / 20
      local vP = Vector(-12, vA[1] + (vB[1] - vA[1]) * nR, vA[2] + (vB[2] - vA[2]) * nR)
      LaserLib.CutSample(oL, oP, oP:LocalToWorld(vP), oP:LocalToWorld(Vector(1, 0, 0)) - oP:GetPos(), nil, nW or 1, 10) end end
  LaserLib.CutUpdate(oL); LaserLib.CutUpdate(oL); return Pieces() end
Test("Prop is cut along the beam path", function() Speed(0)
  for _, bR in ipairs({false, true}) do S.Clean()
    local tP = {{-13, 4}, {0, 4}, {0, -4}, {13, -4}}; if(bR) then tP = {tP[4], tP[3], tP[2], tP[1]} end
    local oP = S.Prop(S.Wood, Vector(5, 6, 7), Angle(10, 20, 30))
    local _, nH = Range(LaserLib.GetShape(oP), Vector(0, 0, 1)) -- Bounding box is bigger in the game
    local tE = Follow(oP, tP, 2); expect(#tE).to.equal(2); local tH = {}
    for _, oE in ipairs(tE) do local vC, vZ, vY = oE:GetShapeCenter(), Vector(0, 0, 1), Vector(0, 1, 0)
      expect(oE:LocalToWorld(vC * -1):Distance(oP:GetPos())).to.beLessThan(0.05) -- Nothing has moved
      for iS, nS in ipairs({-1, 1}) do -- Height of the piece on both sides of the step
        local nA, nB = Range(LaserLib.CutShape(oE.meShape, vY * nS, 3 - vC.y * nS), vZ)
        table.insert(tH, {iS, nA + vC.z, nB + vC.z}) end end
    table.sort(tH, function(a, b) if(a[1] ~= b[1]) then return a[1] < b[1] end; return a[2] < b[2] end)
    for iD, tV in ipairs({{-nH, 3}, {5, nH}, {-nH, -5}, {-3, nH}}) do -- Beam width is 2
      expect(tH[iD][2]).to.aboutEqual(tV[1], 0.2); expect(tH[iD][3]).to.aboutEqual(tV[2], 0.2) end end end)
Test("Hot trail shows the finished work", function() Speed(50)
  local oP, oL = S.Prop(S.Wood, Vector(3, 4, 5), Angle(10, 20, 30)), {}; local vA, vB = Vector(0, 0, 0), Vector(0, 0, 0)
  for _, sK in ipairs({"x", "y", "z"}) do local vK = Vector(); vK[sK] = 1; vA[sK], vB[sK] = Range(LaserLib.GetShape(oP), vK) end
  local nA = (vB.x - vA.x) * (vB.y - vA.y); local vD = oP:LocalToWorld(Vector(1, 0, 0)) - oP:GetPos()
  for nI = 0, 40 do local nY = vA.y + 0.1 + (vB.y - vA.y - 0.2) * nI / 40
    local tS = oL.meCuts and oL.meCuts[oP]; if(tS) then tS.Time = CurTime() - nA / (50 * 10) / 80 end -- Two times faster
    LaserLib.CutSample(oL, oP, oP:LocalToWorld(Vector(vA.x, nY, 0)), vD, nil, 2, 10) end
  local tS = oL.meCuts[oP]; local tM = tS.Mark; expect(#tM).to.beGreaterThan(10)
  for _, tV in ipairs(tM) do -- Both ends are on the surface and look outside
    expect(tV[1].x).to.aboutEqual(vA.x, 0.5); expect(tV[2].x).to.aboutEqual(vB.x, 0.5)
    expect(tV[3].x).to.aboutEqual(-1, 0.01); expect(tV[4].x).to.aboutEqual(1, 0.01) end
  expect(LaserLib.CutRatio(oP, tS)).to.aboutEqual(0.5, 0.05)
  LaserLib.CutUpdate(oL); LaserLib.CutUpdate(oL); expect(#Pieces()).to.equal(0); expect(tS.Sent).to.equal(#tM)
  Speed(0); expect(LaserLib.CutRatio(oP, tS)).to.equal(1) end)
Test("Prop is cut with a plane when the mesh is disabled", function() Speed(0); Mode(false)
  local oP = S.Prop(S.Wood, Vector()); local tE = Follow(oP, {{-13, 4}, {0, 4}, {0, -4}, {13, -4}, Mesh = false})
  expect(#tE).to.equal(2); for _, oE in ipairs(tE) do local tP, tC = LaserLib.GetPlanes(oE:GetCuts())
    expect(#tP).to.equal(1); expect(#tC).to.equal(0); expect(#oE.meShape).to.equal(1)
    expect(math.abs(tP[1][1].z)).to.aboutEqual(13 / math.sqrt(13 * 13 + 4 * 4), 0.02) end end) -- From the first to the last beam
Test("Piece having a curved cut is cut again", function() Speed(0)
  local oP = S.Prop(S.Wood, Vector()); local vA = Follow(oP, {{-13, 4}, {0, 4}, {0, -4}, {13, -4}})[1]
  local sC = vA:GetCuts(); expect(#select(2, LaserLib.GetPlanes(sC))).to.equal(1)
  local vB = LaserLib.CutEntity(vA, Vector(1, 0, 0), 0); expect(IsValid(vB)).to.equal(true)
  local tP, tC = LaserLib.GetPlanes(vB:GetCuts()); expect(#tP).to.equal(1); expect(#tC).to.equal(1)
  expect(LaserLib.CanCut(vB)).to.equal(GetConVar("laseremitter_maxpcuts"):GetInt() > 2) end)
Test("Beam path is made simple", function() Speed(0)
  local tB = {Box(Vector(-12, -12, -12), Vector(12, 12, 12))}
  local function Path(tP) local tO = {}; for iD = 1, #tP - 1 do for nI = 0, 20 do local nR = nI / 20
    table.insert(tO, {Vector(-12, tP[iD][1] + (tP[iD + 1][1] - tP[iD][1]) * nR, tP[iD][2] + (tP[iD + 1][2] - tP[iD][2]) * nR), Vector(1, 0, 0)}) end end
    return LaserLib.GetCurve(tB, {Path = tO, Step = 1}) end
  local cC, tP = Path({{-12, 0}, {0, 0.3}, {12, 0}}); expect(cC ~= nil).to.equal(true); expect(#tP).to.equal(2) -- Straight
  cC, tP = Path({{-12, 4}, {0, 4}, {-6, 4}, {0, 4}, {0, -4}, {12, -4}}); expect(#tP).to.equal(4) -- Moved back
  cC, tP = Path({{-12, 0}, {5, 0}, {5, 7}, {0, 7}, {0, -7}, {12, -7}}); expect(#tP).to.equal(4) -- Has a loop
  cC = Path({{-12, 4}, {0, 4}, {0, -4}}); expect(cC).to.beNil() end) -- Stops inside
Test("Round shape does not get too many points", function() -- The game was frozen by this
  local tC, tP = {}, {}; for iD = 0, 7 do local nR = iD * math.pi / 4
    for _, tR in ipairs({{0, 13}, {1, 14.2}, {44, 14.2}, {45, 13}}) do
      table.insert(tC, Vector(tR[2] * math.cos(nR), tR[2] * math.sin(nR), tR[1])) end end
  for nI = 0, 120 do local nY = -14.3 + 28.6 * nI / 120 -- Goes up and then down
    table.insert(tP, {Vector(-20, nY, 14 + 12 * math.exp(-((nY + 4) / 4) ^ 2) + 0.1 * math.sin(nI * 7)), Vector(1, 0, 0)}) end
  local cC = LaserLib.GetCurve({tC}, {Path = tP, Step = 0.5}); expect(cC ~= nil).to.equal(true)
  for _, bR in ipairs({false, true}) do
    local tS = LaserLib.CutCurve({tC}, LaserLib.SetCurve(LaserLib.MoveCurve(cC, 2, bR))); expect(#tS).to.beGreaterThan(0)
    for _, tV in ipairs(tS) do expect(#tV).to.beLessThan(64) end end end)
Test("Cutting is stopped when a loop has too many cycles", function()
  local oP, tC, sE = S.Prop(S.Wood, Vector()), {}, nil; local fE = _G.ErrorNoHaltWithStack
  for iD = 1, 1000 do tC[iD] = Vector(iD % 10, math.floor(iD / 10) % 10, math.floor(iD / 100) + 1) end
  local tS, nR = {Nor = Vector(0, 0, 1), Dis = 50, Lim = {{Vector(1, 0, 0), 0}, {Vector(-1, 0, 0), 0}}}, 0
  _G.ErrorNoHaltWithStack = function(sM) sE = tostring(sM) end -- It is expected so do not show it
  local bS = LaserLib.CutGuard(oP, "Test", function() while(nR < 100) do nR = nR + 1; LaserLib.CutStrip({tC}, tS) end end)
  _G.ErrorNoHaltWithStack = fE; expect(bS).to.equal(false); expect(nR).to.beLessThan(100)
  expect(sE ~= nil and sE:find("Too many cycles", 1, true) ~= nil).to.equal(true)
  local bV, nA, nB = LaserLib.CutGuard(oP, "Test", function(a, b) return b, a end, 1, 2) -- Works again after that
  expect(bV).to.equal(true); expect(nA).to.equal(2); expect(nB).to.equal(1) end)
local function Links(oE, sT) local t = {} -- Constraints of the given type
  for _, c in pairs(constraint.GetTable(oE)) do if(c.Type == sT) then table.insert(t, c) end end; return t end
Test("Constraints are moved to the closest piece", function() Speed(0)
  local function Same(vA, vB) expect(vA:Distance(vB)).to.beLessThan(0.1) end
  for _, bC in ipairs({false, true}) do S.Clean(); local oP = S.Prop(S.Wood, Vector(50, 60, 70), Angle(10, 20, 30))
    local function W(...) return oP:LocalToWorld(Vector(...)) end
    local oU, oD = S.Prop(S.Wood, W(0, 0, 40) - S.Center(), Angle(10, 20, 30)), S.Prop(S.Wood, W(0, 0, -40) - S.Center(), Angle(10, 20, 30))
    constraint.Weld(oP, oU, 0, 0, 0, false, false); constraint.Weld(oD, oP, 0, 0, 0, false, false)
    constraint.Rope(oP, oU, 0, 0, Vector(5, 0, 10), Vector(), 30, 0, 0, 1, "cable/rope", false)
    constraint.Rope(game.GetWorld(), oP, 0, 0, W(0, 0, -50), Vector(5, 0, -10), 40, 0, 0, 1, "cable/rope", false)
    constraint.Axis(oP, oD, 0, 0, Vector(0, 0, -10), Vector(0, 0, 9), 0, 0, 0, 0)
    constraint.NoCollide(oP, oU, 0, 0)
    local vA, vB; if(bC) then local tE = Follow(oP, {{-13, 2}, {0, 2}, {0, -2}, {13, -2}}); vA, vB = tE[1], tE[2]
    else vA, vB = LaserLib.CutEntity(oP, Vector(0, 0, 1), 0) end; expect(IsValid(vA) and IsValid(vB)).to.equal(true)
    if(vA:WorldToLocal(vB:GetPos()).z > 0) then vA, vB = vB, vA end -- First is the upper one
    expect(#Links(vA, "Weld")).to.equal(1); expect(Links(vA, "Weld")[1].Ent2 == oU).to.equal(true)
    expect(#Links(vB, "Weld")).to.equal(1); expect(Links(vB, "Weld")[1].Ent1 == oD).to.equal(true)
    expect(#Links(vA, "Rope")).to.equal(1); expect(#Links(vB, "Rope")).to.equal(1)
    Same(vA:LocalToWorld(Links(vA, "Rope")[1].LPos1), W(5, 0, 10)); Same(vB:LocalToWorld(Links(vB, "Rope")[1].LPos2), W(5, 0, -10))
    expect(Links(vB, "Rope")[1].Ent1:IsWorld()).to.equal(true); expect(Links(vB, "Rope")[1].length).to.equal(40)
    expect(#Links(vA, "Axis")).to.equal(0); local tX = Links(vB, "Axis"); expect(#tX).to.equal(1)
    Same(vB:LocalToWorld(tX[1].LPos1), W(0, 0, -10)); Same(vB:LocalToWorld(tX[1].LocalAxis), oD:LocalToWorld(Vector(0, 0, 9)))
    expect(#Links(vA, "NoCollide")).to.equal(1); expect(#Links(vB, "NoCollide")).to.equal(1) end end)
Test("Rope attached to the same prop connects the pieces", function()
  local oP = S.Prop(S.Wood, Vector()); constraint.Rope(oP, oP, 0, 0, Vector(12, 0, 8), Vector(12, 0, -8), 16, 0, 0, 1, "cable/rope", false)
  local vA, vB = LaserLib.CutEntity(oP, Vector(0, 0, 1), 0); local tR = Links(vA, "Rope"); expect(#tR).to.equal(1)
  expect(tR[1].Ent1 == vA and tR[1].Ent2 == vB).to.equal(true) end)
Test("Long text is stored in several variables", function()
  local oP = LaserLib.CutEntity(S.Prop(S.Wood, Vector()), Vector(0, 0, 1), 0); local sT = ("0 0 1 -20.123 "):rep(100)
  oP:SetCuts(sT); expect(oP:GetCuts()).to.equal(sT); expect(#oP:GetPlanes()).to.beLessThan(512) end)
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

return {groupName = "Laser cutting", cases = tCase, afterEach = function() S.Clean(); Speed(nSpeed); Mode(bMode) end}
