include("shared.lua")

local gcCUT = Color(45, 40, 36) -- Burned surface
-- Same as `render.SetColorMaterial`, but it is not translucent. Hides what is behind it
local gmCUT = CreateMaterial("laseremitter_piece_cut", "UnlitGeneric", {
  ["$basetexture"] = "color/white", ["$vertexcolor"] = 1, ["$model"] = 1
})

function ENT:Initialize()
  self:UpdateShape()
end

-- Client side physics objects of server entities must be moved manually
-- https://wiki.facepunch.com/gmod/Entity:PhysicsInitConvex
function ENT:Think()
  self:UpdateShape()
  if(self.meMatrix) then self:EnableMatrix("RenderMultiply", self.meMatrix) end
  local pho = self:GetPhysicsObject()
  if(LaserLib.IsValid(pho)) then
    pho:SetPos(self:GetPos()); pho:SetAngles(self:GetAngles())
  end
end

function ENT:OnRemove()
  if(self.meCap) then self.meCap:Destroy(); self.meCap = nil end
end

--[[
 * Closes the hole left by the cut. Created from the physics
 * model, so it may not match the edges of the visual one
]]
function ENT:UpdateCap()
  self:OnRemove(); local tri = {}
  local function Add(pos, nor) table.insert(tri, {pos = pos, normal = nor, u = 0, v = 0, color = gcCUT}) end
  for _, pln in ipairs(self.mePlanes) do local nor = pln[1] * -1
    for _, sec in ipairs(LaserLib.CutSection(self.meShape, pln[1], pln[2])) do
      for idx = 2, #sec - 1 do -- Triangles are visible from both sides
        Add(sec[1], nor); Add(sec[idx], nor); Add(sec[idx + 1], nor)
        Add(sec[1], nor); Add(sec[idx + 1], nor); Add(sec[idx], nor)
      end
    end
  end; if(#tri == 0) then return self end
  self.meCap = Mesh(); self.meCap:BuildFromTriangles(tri); return self
end

--[[
 * The entity is in the middle of the piece, so the
 * model must be moved back to match the physics
]]
function ENT:UpdateRender()
  local cen = self:GetShapeCenter()
  local vmi, vma = self:GetModelRenderBounds()
  self:SetRenderBounds(vmi - cen, vma - cen)
  self.meMatrix = Matrix(); self.meMatrix:SetTranslation(cen * -1)
  return self
end

function ENT:Draw()
  local pln = self.mePlanes
  if(not pln) then return end
  local old = render.EnableClipping(true)
  for idx = 1, #pln do local nor = Vector(pln[idx][1])
    local pos = self:LocalToWorld(nor * pln[idx][2]); nor:Rotate(self:GetAngles())
    render.PushCustomClipPlane(nor, nor:Dot(pos))
  end; self:DrawModel()
  for idx = 1, #pln do render.PopCustomClipPlane() end
  render.EnableClipping(old)
  if(not self.meCap) then return end
  cam.PushModelMatrix(self:GetWorldTransformMatrix())
  render.SetMaterial(gmCUT); self.meCap:Draw()
  cam.PopModelMatrix()
end
