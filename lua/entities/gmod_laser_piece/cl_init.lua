include("shared.lua")

local gtMODEL = {} -- Visual mesh of every model being cut
local gtFILL  = {} -- Materials used to fill the cut
local gnDENS  = 1 / 64 -- Texture change for one unit when the model does not provide it

--[[
 * Returns a material having the same texture which is not translucent and
 * hides what is behind it. The light is applied before drawing via its color
]]
local function GetFill(nam)
  if(gtFILL[nam]) then return gtFILL[nam] end
  local mat = Material(nam); local tex = (not mat:IsError()) and mat:GetTexture("$basetexture")
  local bas = tex and tex:GetName() or "color/white"
  gtFILL[nam] = CreateMaterial("laseremitter_fill_"..util.CRC(nam), "UnlitGeneric", {
    ["$basetexture"] = bas, ["$color"] = "[1 1 1]", ["$model"] = 1, ["$nocull"] = 1})
  return gtFILL[nam]
end

--[[
 * Finds the texture area used by the biggest flat side of the model
 * The cut is filled with it, because there is nothing drawn for the inside
 * Returns the material, the middle, the size and the density of the area
]]
local function GetSide(msh)
  local set, top = {}, nil
  for idx = 1, #msh do local tri = msh[idx].triangles
    for cnt = 1, #tri - 2, 3 do local a, b, c = tri[cnt], tri[cnt + 1], tri[cnt + 2]
      local nor = (b.pos - a.pos):Cross(c.pos - a.pos); local are = nor:Length(); nor:Normalize()
      if(are > 0 and a.u and b.u and c.u) then
        local key = ("%d %.1f %.1f %.1f %.0f"):format(idx, nor.x, nor.y, nor.z, nor:Dot(a.pos))
        local dat = set[key]; if(not dat) then
          dat = {Are = 0, Max = 0, Mat = msh[idx].material, U = {a.u, a.u}, V = {a.v, a.v}}; set[key] = dat end
        for _, ver in ipairs({a, b, c}) do
          dat.U[1], dat.U[2] = math.min(dat.U[1], ver.u), math.max(dat.U[2], ver.u)
          dat.V[1], dat.V[2] = math.min(dat.V[1], ver.v), math.max(dat.V[2], ver.v) end
        if(are > dat.Max) then dat.Max, dat.Tri = are, {a, b, c} end
        dat.Are = dat.Are + are; if(not top or dat.Are > top.Are) then top = dat end
      end
    end
  end; if(not top) then return nil end
  local a, b, c = top.Tri[1], top.Tri[2], top.Tri[3]
  local e1, e2, u1, v1, u2, v2 = b.pos - a.pos, c.pos - a.pos, b.u - a.u, b.v - a.v, c.u - a.u, c.v - a.v
  local det = u1 * v2 - u2 * v1; if(math.abs(det) < 1e-9) then return nil end
  return {Mat = top.Mat, -- Texture change for one unit
    U = (top.U[1] + top.U[2]) / 2, SU = top.U[2] - top.U[1], DU = math.abs(det) / (e1 * v2 - e2 * v1):Length(),
    V = (top.V[1] + top.V[2]) / 2, SV = top.V[2] - top.V[1], DV = math.abs(det) / (e2 * u1 - e1 * u2):Length()}
end

local function GetModel(ent)
  local mod, ski = ent:GetModel(), (ent:GetSkin() or 0)
  local key = mod.."|"..ski; if(gtMODEL[key]) then return gtMODEL[key] end
  local msh, dat = (util.GetModelMeshes(mod, 0, 0, ski) or {}), {Tri = {}}
  for idx = 1, #msh do local tri = msh[idx].triangles
    for cnt = 1, #tri do table.insert(dat.Tri, tri[cnt].pos) end end
  dat.Side = GetSide(msh); gtMODEL[key] = dat; return dat
end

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
  for _, cap in ipairs(self.meCap or {}) do cap.Mesh:Destroy() end; self.meCap = nil
end

--[[
 * Returns the polygons closing the hole left by the plane. The visual model is used, because the
 * physics one is simpler and does not reach its edges. When the visual model is hollow
 * or not closed the physics is used, otherwise the inside will be visible
]]
function ENT:GetCapPolygons(mod, idx)
  local pln, cen = self.mePlanes, self:GetShapeCenter(); local nor, dis = pln[idx][1], pln[idx][2]
  local phy = LaserLib.CutSection(self.meShape, nor, dis)
  local vis, out = LaserLib.CutMesh(mod.Tri, nor, dis + nor:Dot(cen)), {}
  if(not vis) then return phy end
  for cnt = 1, #vis do local pol = vis[cnt]
    for num = 1, #pol do pol[num] = pol[num] - cen end
    for num = 1, #pln do if(num ~= idx) then pol = LaserLib.CutPolygon(pol, pln[num][1], pln[num][2]) end end
    if(#pol > 0) then table.insert(out, pol) end
  end
  if(LaserLib.GetPolygonArea(out) < LaserLib.GetPolygonArea(phy) / 2) then return phy end
  return out
end

--[[
 * Closes the holes left by the cuts and applies the texture of the model
]]
function ENT:UpdateCap()
  self:OnRemove(); self.meCap = {}
  local mod = GetModel(self); local sid = mod.Side; self.meSide = sid
  for idx = 1, #self.mePlanes do local nor, tri = self.mePlanes[idx][1] * -1, {}
    local vx, vy = LaserLib.GetPlaneAxes(nor); local xmi, xma, ymi, yma
    local set = self:GetCapPolygons(mod, idx)
    for _, pol in ipairs(set) do for _, pos in ipairs(pol) do local x, y = pos:Dot(vx), pos:Dot(vy)
      xmi, xma = math.min(xmi or x, x), math.max(xma or x, x)
      ymi, yma = math.min(ymi or y, y), math.max(yma or y, y) end end
    if(xmi) then local ku, kv, xmd, ymd = gnDENS, gnDENS, (xmi + xma) / 2, (ymi + yma) / 2
      if(sid) then -- Keep the density of the model unless the texture area is too small
        local rat = math.min(1, sid.SU / (sid.DU * (xma - xmi)), sid.SV / (sid.DV * (yma - ymi)))
        ku, kv = sid.DU * rat, sid.DV * rat
      end
      local function Add(pos) table.insert(tri, {pos = pos, normal = nor,
        u = (sid and sid.U or 0) + ku * (pos:Dot(vx) - xmd),
        v = (sid and sid.V or 0) + kv * (pos:Dot(vy) - ymd)}) end
      for _, pol in ipairs(set) do
        for cnt = 2, #pol - 1 do Add(pol[1]); Add(pol[cnt]); Add(pol[cnt + 1]) end end
      local cap = {Mesh = Mesh(), Pos = vx * xmd + vy * ymd + self.mePlanes[idx][1] * self.mePlanes[idx][2], Nor = nor}
      cap.Mesh:BuildFromTriangles(tri); table.insert(self.meCap, cap)
    end
  end; return self
end

--[[
 * Material may be changed by the player at any time
]]
function ENT:GetCapMaterial()
  local nam = self:GetMaterial()
  if(nam == "") then nam = (self.meSide and self.meSide.Mat or self:GetMaterials()[1] or "") end
  if(self.meCapName ~= nam) then self.meCapName, self.meCapMat = nam, GetFill(nam) end
  return self.meCapMat
end

--[[
 * Returns the light received by the cut. The entity color is also applied
]]
function ENT:GetCapLight(cap)
  local tim = CurTime(); if(tim < (cap.Time or 0)) then return cap.Light end
  local pos = self:LocalToWorld(cap.Pos + cap.Nor)
  local vec, col = render.ComputeLighting(pos, self:LocalToWorld(cap.Pos + cap.Nor * 2) - pos), self:GetColor()
  local function Get(val, tin) return (math.Clamp(val, 0.01, 1) ^ (1 / 2.2)) * tin / 255 end
  cap.Light = Vector(Get(vec.x, col.r), Get(vec.y, col.g), Get(vec.z, col.b))
  cap.Time = tim + 0.1; return cap.Light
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
  local mat = self:GetCapMaterial()
  cam.PushModelMatrix(self:GetWorldTransformMatrix())
  for _, cap in ipairs(self.meCap) do
    mat:SetVector("$color", self:GetCapLight(cap))
    render.SetMaterial(mat); cap.Mesh:Draw()
  end; cam.PopModelMatrix()
end
