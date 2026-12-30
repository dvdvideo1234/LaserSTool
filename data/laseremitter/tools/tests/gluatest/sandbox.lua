--[[
 * Functions shared by the other tests. Creates laser elements and props in
 * an empty place on the map. Outside of the game every entity is a box
 * This is not a test file. GLuaTest ignores files without cases
]]
local S = {Ents = {}, Model = "models/hunter/blocks/cube05x05x05.mdl", Len = 400}
S.Glass, S.Mirror = "phoenix_storms/glass", "debug/env_cubemap_model"
S.Wood = "models/gibs/woodgibs/woodgibs01" -- Stops the beam

function S.Clean() -- Removes everything that is created by the tests
  for _, oE in ipairs(S.Ents) do if(IsValid(oE)) then oE:Remove() end end; S.Ents = {}
  for _, oE in ipairs(ents.FindByClass("gmod_laser_piece")) do oE:Remove() end
end
function S.Center() -- Middle of an empty space having enough room for the beams
  if(S.Pos ~= nil) then return S.Pos or nil end
  if(not game.GetWorld()) then S.Pos = Vector(); return S.Pos end -- Not in the game
  local oS = ents.FindByClass("info_player_start")[1]
  local vS = (IsValid(oS) and oS:GetPos() or Vector()); S.Pos = false
  for nZ = 500, 4000, 250 do local vP, bE = vS + Vector(0, 0, nZ), util.IsInWorld(vS + Vector(0, 0, nZ))
    for _, vD in ipairs({Vector(1, 0, 0), Vector(-1, 0, 0), Vector(0, 1, 0), Vector(0, -1, 0)}) do
      bE = bE and not util.TraceLine({start = vP, endpos = vP + vD * 2 * S.Len, mask = MASK_ALL}).Hit end
    if(bE) then S.Pos = vP; return vP end
  end
end
S.Ready = (S.Center() ~= nil) -- The cases which create entities are skipped without a place for them
function S.Entity(sClass, vPos, aAng) -- Position is relative to the center
  local oE = ents.Create(sClass); table.insert(S.Ents, oE)
  oE:SetModel(S.Model); oE:SetPos(S.Center() + vPos); oE:SetAngles(aAng or Angle())
  oE:Spawn(); local oP = oE:GetPhysicsObject()
  if(IsValid(oP)) then oP:EnableMotion(false) end; return oE
end
function S.Prop(sMat, vPos, aAng)
  local oE = S.Entity("prop_physics", vPos, aAng); oE:SetMaterial(sMat); return oE
end
function S.Laser(vPos, vDir, tSet) -- Working laser having width 4, damage 10 and force 100
  local oE, tSet = S.Entity("gmod_laser", vPos), (tSet or {})
  oE:SetBeamTransform({0, Vector(), vDir}); oE:SetBeamLength(tSet.Length or S.Len)
  oE:SetBeamWidth(tSet.Width or 4); oE:SetBeamDamage(tSet.Damage or 10); oE:SetBeamForce(tSet.Force or 100)
  oE:SetBeamMaterial("trails/laser"); oE:SetDissolveType("core"); oE:SetBeamColorRGBA(tSet.Color or Color(255, 255, 255))
  oE:SetReflectRatio(tobool(tSet.Ratio)); oE:SetRefractRatio(tobool(tSet.Ratio))
  oE:SetBeamCutting(tSet.Cutting)
  oE:SetBeamDisperse(tSet.Disperse); oE:SetBeamFresnel(tSet.Fresnel); oE:SetOn(true); return oE
end
function S.Unit(sClass, vPos, aAng) -- Laser element with its default local vectors
  local oE = S.Entity(sClass, vPos, aAng)
  if(oE.SetBeamTransform) then oE:SetBeamTransform({0}) end; return oE -- Angle is used by the emitter
end
function S.Run(oE) -- Trace the beam of a laser and return its final state
  oE:UpdateInit(); return oE:DoBeam()
end
function S.Nodes(oB) local t = {} -- Beam node locations
  for iD = 1, oB.TvPoints.Size do table.insert(t, oB.TvPoints[iD][1]) end; return t
end
function S.Angle(vA, vB) -- Angle between two vectors in degrees
  local nD = vA:GetNormalized():Dot(vB:GetNormalized())
  return math.deg(math.acos(math.max(-1, math.min(1, nD))))
end
function S.Beam(nW, nD, nF, nL) -- Beam without a source
  local oB = LaserLib.Beam(Vector(), Vector(0, 0, -1), nL or 100)
  oB:SetWidth(nW or 4); oB:SetDamage(nD or 10); oB:SetForce(nF or 100); return oB:SetBounces()
end
function S.Fake(sClass, tFnc) -- Imitation of an entity
  local oE = {IsValid = function() return true end, GetClass = function() return sClass end}
  for _, sN in ipairs({"IsPlayer", "IsNPC", "IsVehicle", "IsWorld"}) do oE[sN] = function() return false end end
  for sN, vF in pairs(tFnc or {}) do oE[sN] = vF end; return oE
end
return S
