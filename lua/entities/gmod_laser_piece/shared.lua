ENT.Type           = "anim"
ENT.Base           = "base_anim"
ENT.Category       = LaserLib.GetData("CATG")
ENT.PrintName      = "Piece"
ENT.Information    = ENT.Category.." "..ENT.PrintName
ENT.Author         = "DVD"
ENT.Contact        = "dvdvideo123@gmail.com"
ENT.Spawnable      = false
ENT.AdminSpawnable = false
ENT.RenderGroup    = RENDERGROUP_BOTH

function ENT:SetupDataTables()
  self:NetworkVar("String", 0, "Planes") -- Normal and distance of every cut
end

function ENT:GetBaseShape()
  return self.meBaseShape
end

--[[
 * Creates the physics of the piece. The server and the client use the same
 * planes and model. The beam is traced on both of them so they must match
]]
function ENT:UpdateShape()
  local str = self:GetPlanes()
  if(self.meStored == str) then return self end
  self.meStored, self.meShape = str, nil
  local pho, mov = self:GetPhysicsObject(), true
  if(LaserLib.IsValid(pho)) then mov = pho:IsMotionEnabled() end
  self:PhysicsInit(SOLID_VPHYSICS); pho = self:GetPhysicsObject()
  if(not LaserLib.IsValid(pho)) then return self end
  if(not self.meBaseShape) then self.meBaseShape = LaserLib.GetShape(self) end
  local shp, pln = self.meBaseShape, LaserLib.GetPlanes(str)
  if(not shp) then return self end
  local mas, vol, mat = pho:GetMass(), pho:GetVolume(), pho:GetMaterial()
  for idx = 1, #pln do shp = LaserLib.CutShape(shp, pln[idx][1], pln[idx][2]) end
  if(#shp == 0) then return self end
  self:SetSolid(SOLID_VPHYSICS)
  if(not self:PhysicsInitMultiConvex(shp, mat)) then return self end
  self:SetMoveType(MOVETYPE_VPHYSICS)
  self:EnableCustomCollisions(true) -- Traces must hit the new shape
  local vmi, vma = Vector(shp[1][1]), Vector(shp[1][1])
  for idx = 1, #shp do for cnt = 1, #shp[idx] do local pos = shp[idx][cnt]
    for _, key in ipairs({"x", "y", "z"}) do
      vmi[key] = math.min(vmi[key], pos[key]); vma[key] = math.max(vma[key], pos[key]) end
  end end; self:SetCollisionBounds(vmi, vma)
  pho = self:GetPhysicsObject(); if(not LaserLib.IsValid(pho)) then return self end
  self.mePlanes, self.meShape = pln, shp
  if(SERVER) then
    if((vol or 0) > 0) then pho:SetMass(math.max(mas * (pho:GetVolume() or vol) / vol, 1)) end
    pho:EnableMotion(mov); pho:Wake()
  else pho:EnableMotion(false); self:UpdateCap() end
  return self
end
