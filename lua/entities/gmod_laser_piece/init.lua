AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:Initialize()
  self:UpdateShape()
end

function ENT:Think()
  self:UpdateShape() -- The duplicator applies the planes after the entity is spawned
  self:NextThink(CurTime() + 0.1)
  return true
end
