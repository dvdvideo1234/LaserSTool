ENT.Type           = "anim"
ENT.Base           = "base_anim"
ENT.Category       = LaserLib.GetData("CATG")
ENT.PrintName      = "Piece"
ENT.Information    = ENT.Category.." "..ENT.PrintName
ENT.Author         = "DVD"
ENT.Contact        = "dvdvideo123@gmail.com"
ENT.Spawnable      = false
ENT.AdminSpawnable = false
ENT.RenderGroup    = RENDERGROUP_OPAQUE -- Draw once before the beams, otherwise it covers them

function ENT:SetupDataTables()
  self:NetworkVar("String", 0, "Planes") -- Normal and distance of every cut
  self:NetworkVar("String", 1, "Planes2") -- The text continues here when it is too long
  self:NetworkVar("String", 2, "Planes3")
  self:NetworkVar("String", 3, "Planes4")
end

--[[
 * All the cuts as text. One network variable has up to 511 symbols
]]
function ENT:GetCuts()
  return self:GetPlanes()..self:GetPlanes2()..self:GetPlanes3()..self:GetPlanes4()
end

function ENT:SetCuts(str)
  self:SetPlanes(str:sub(1, 500)); self:SetPlanes2(str:sub(501, 1000))
  self:SetPlanes3(str:sub(1001, 1500)); self:SetPlanes4(str:sub(1501, 2000))
end

function ENT:GetBaseShape()
  return self.meBaseShape
end

--[[
 * Returns the middle of the piece in model space. The entity is located there.
 * The model origin may be far away from the piece or even inside the ground
]]
function ENT:GetShapeCenter()
  return Vector(self.meCenter or Vector())
end

--[[
 * Applies all the cuts to the base shape. Returns the shape, planes and paths
]]
local function CutBase(shp, str)
  local pln, crv = LaserLib.GetPlanes(str)
  for idx = 1, #pln do shp = LaserLib.CutShape(shp, pln[idx][1], pln[idx][2]) end
  for idx = 1, #crv do shp = LaserLib.CutCurve(shp, crv[idx]) end
  return {shp, pln, crv}
end

--[[
 * Creates the physics of the piece. The server and the client use the same
 * planes and model. The beam is traced on both of them so they must match
]]
function ENT:UpdateShape()
  local str = self:GetCuts()
  if(self.meStored == str) then return self end
  self.meStored, self.meShape = str, nil
  local pho, mov = self:GetPhysicsObject(), true
  if(LaserLib.IsValid(pho)) then mov = pho:IsMotionEnabled() end
  self:PhysicsInit(SOLID_VPHYSICS); pho = self:GetPhysicsObject()
  if(not LaserLib.IsValid(pho)) then return self end
  if(not self.meBaseShape) then self.meBaseShape = LaserLib.GetShape(self) end
  if(not self.meBaseShape) then return self end
  local suc, res = LaserLib.CutGuard(self, "Shape", CutBase, self.meBaseShape, str)
  if(not suc) then return self end; local shp, pln, crv = res[1], res[2], res[3]
  local mas, vol, mat = pho:GetMass(), pho:GetVolume(), pho:GetMaterial()
  if(#shp == 0) then return self end
  local vmi, vma = Vector(shp[1][1]), Vector(shp[1][1])
  for idx = 1, #shp do for cnt = 1, #shp[idx] do local pos = shp[idx][cnt]
    for _, key in ipairs({"x", "y", "z"}) do
      vmi[key] = math.min(vmi[key], pos[key]); vma[key] = math.max(vma[key], pos[key]) end
  end end -- Planes and base shape use model space. Convert everything else to entity space
  local cen, new = (vmi + vma) / 2, {}
  for idx = 1, #shp do local con = {}; table.insert(new, con)
    for cnt = 1, #shp[idx] do table.insert(con, shp[idx][cnt] - cen) end end
  for idx = 1, #pln do pln[idx][2] = pln[idx][2] - pln[idx][1]:Dot(cen) end; shp = new
  self:SetSolid(SOLID_VPHYSICS)
  LaserLib.Log("Cutter: Physics: Start. Convexes %d with up to %d points", LaserLib.GetShapeInfo(shp))
  if(not self:PhysicsInitMultiConvex(shp, mat)) then return self end
  LaserLib.Log("Cutter: Physics: Done")
  self:SetMoveType(MOVETYPE_VPHYSICS)
  self:EnableCustomCollisions(true) -- Traces must hit the new shape
  self:SetCollisionBounds(vmi - cen, vma - cen)
  pho = self:GetPhysicsObject(); if(not LaserLib.IsValid(pho)) then return self end
  self.mePlanes, self.meCurves, self.meShape, self.meCenter = pln, crv, shp, cen
  if(SERVER) then
    if((vol or 0) > 0) then pho:SetMass(math.max(mas * (pho:GetVolume() or vol) / vol, 1)) end
    pho:EnableMotion(mov); pho:Wake()
  else pho:EnableMotion(false); self:UpdateRender()
    LaserLib.CutGuard(self, "Mesh", self.UpdateCap, self) end
  return self
end
