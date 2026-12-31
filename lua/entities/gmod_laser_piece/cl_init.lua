include("shared.lua")

local gtMODEL = {} -- Visual mesh of every model being cut
local gtFILL  = {} -- Materials used to fill the cut
local gnDENS  = 1 / 64 -- Texture change for one unit when the model does not provide it
local gnVERT  = 65535  -- The biggest number of points in a mesh. Contains only whole triangles
local cvMESH  = LaserLib.GetData("CUTSMESH")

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
  local msh, dat = (util.GetModelMeshes(mod, 0, 0, ski) or {}), {Tri = {}, Side = nil, Turn = 0}
  for idx = 1, #msh do local tri = msh[idx].triangles
    for cnt = 1, #tri do table.insert(dat.Tri, tri[cnt].pos) end
    for cnt = 1, #tri - 2, 3 do local a, b, c = tri[cnt], tri[cnt + 1], tri[cnt + 2]
      if(a.normal) then dat.Turn = dat.Turn + (b.pos - a.pos):Cross(c.pos - a.pos):Dot(a.normal) end end
  end; dat.Msh = msh -- The points order defines which side of the triangle is visible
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
  for _, dat in ipairs(self.meBody or {}) do dat.Mesh:Destroy() end; self.meBody = nil
end

--[[
 * Returns the part of the triangles which is in front of the plane. The
 * texture and the light data are calculated for the new points
]]
local function MixData(a, b, rat)
  local out = {pos = a.pos + (b.pos - a.pos) * rat}
  for _, key in ipairs({"normal", "tangent", "binormal"}) do
    if(a[key] and b[key]) then out[key] = a[key] + (b[key] - a[key]) * rat; out[key]:Normalize() end end
  for _, key in ipairs({"u", "v"}) do
    if(a[key] and b[key]) then out[key] = a[key] + (b[key] - a[key]) * rat end end
  if(a.userdata and b.userdata) then out.userdata = {}
    for idx = 1, 3 do out.userdata[idx] = a.userdata[idx] + (b.userdata[idx] - a.userdata[idx]) * rat end
    out.userdata[4] = a.userdata[4]
  end; out.color = a.color; return out
end

local function CutTriangles(tri, nor, dis)
  local out = {}
  for idx = 1, #tri - 2, 3 do local pol, len = {}, {}
    for cnt = 1, 3 do len[cnt] = nor:Dot(tri[idx + cnt - 1].pos) - dis end
    for cnt = 1, 3 do local nxt = cnt % 3 + 1
      local a, b, da, db = tri[idx + cnt - 1], tri[idx + nxt - 1], len[cnt], len[nxt]
      if(da >= 0) then table.insert(pol, a) end
      if((da >= 0) ~= (db >= 0)) then table.insert(pol, MixData(a, b, da / (da - db))) end
    end
    for cnt = 2, #pol - 1 do table.insert(out, pol[1]); table.insert(out, pol[cnt]); table.insert(out, pol[cnt + 1]) end
  end; return out
end

--[[
 * Creates the mesh of the piece by cutting the model. It is located in model space
 * The caps are added to the part using the same material, so the light is the same
]]
function ENT:UpdateBody(mod)
  local set, cen = {}, self:GetShapeCenter(); self.meBody = {}
  local function Get(nam)
    for idx = 1, #set do if(set[idx].Name == nam) then return set[idx].Tri end end
    local tri = {}; table.insert(set, {Name = nam, Tri = tri}); return tri
  end
  for idx = 1, #mod.Msh do local tri = mod.Msh[idx].triangles
    for cnt = 1, #self.mePlanes do local nor, dis = self.mePlanes[cnt][1], self.mePlanes[cnt][2]
      tri = CutTriangles(tri, nor, dis + nor:Dot(cen)) end
    for cnt = 1, #self.meCurves do local new = {}
      for num = 1, #tri - 2, 3 do
        local set = LaserLib.CutCurvePolygon({tri[num], tri[num + 1], tri[num + 2]}, self.meCurves[cnt], MixData)
        for _, pol in ipairs(set) do for ver = 2, #pol - 1 do
          table.insert(new, pol[1]); table.insert(new, pol[ver]); table.insert(new, pol[ver + 1]) end end
      end; tri = new
    end
    if(#tri > 0) then local all = Get(mod.Msh[idx].material); for cnt = 1, #tri do table.insert(all, tri[cnt]) end end
  end; if(#set == 0) then return self end
  local all = Get(mod.Side and mod.Side.Mat or set[1].Name)
  for _, cap in ipairs(self.meCap) do local tan = LaserLib.GetPlaneAxes(cap.Nor)
    for idx = 1, #cap.Tri - 2, 3 do local a, b, c = cap.Tri[idx], cap.Tri[idx + 1], cap.Tri[idx + 2]
      local dir = (b.pos - a.pos):Cross(c.pos - a.pos):Dot(cap.Nor)
      if((dir < 0) ~= (mod.Turn < 0)) then b, c = c, b end
      for _, ver in ipairs({a, b, c}) do table.insert(all, {pos = ver.pos + cen, normal = ver.normal,
        u = ver.u, v = ver.v, tangent = tan, userdata = {tan.x, tan.y, tan.z, 1}}) end
    end
  end
  for _, dat in ipairs(set) do
    for idx = 1, #dat.Tri, gnVERT do local tri = {}
      for cnt = idx, math.min(idx + gnVERT - 1, #dat.Tri) do table.insert(tri, dat.Tri[cnt]) end
      local new = {Mesh = Mesh(), Material = Material(dat.Name), Name = dat.Name}
      new.Mesh:BuildFromTriangles(tri); table.insert(self.meBody, new)
    end
  end; return self
end

--[[
 * Checks whenever the piece has to be drawn with its own mesh
]]
function ENT:IsBody()
  local use = (cvMESH:GetBool() or (self.meCurves ~= nil and #self.meCurves > 0)) -- Clip planes are only straight
  return (use and self.meBody ~= nil and self.meBody[1] ~= nil)
end

--[[
 * The first mesh replaces the model, so the engine applies the lighting to it
 * Returns nothing when the model has to be drawn
]]
function ENT:GetRenderMesh()
  if(not self:IsBody()) then return nil end
  local dat = self.meBody[1]
  return {Mesh = dat.Mesh, Material = self:GetBodyMaterial(dat)}
end

function ENT:GetBodyMaterial(dat)
  local nam = self:GetMaterial(); if(nam == "") then return dat.Material end
  if(self.meBodyName ~= nam) then self.meBodyName, self.meBodyMat = nam, Material(nam) end
  return self.meBodyMat
end

--[[
 * Returns all the flat faces made by the cuts in model space. A curved cut has several
]]
function ENT:GetFaces()
  local out, cen = {}, self:GetShapeCenter()
  for _, pln in ipairs(self.mePlanes) do
    table.insert(out, {Nor = pln[1], Dis = pln[2] + pln[1]:Dot(cen), Lim = {}, Own = pln}) end
  for _, crv in ipairs(self.meCurves) do for _, srp in ipairs(crv.Set) do
    table.insert(out, {Nor = srp.Nor, Dis = srp.Dis, Lim = srp.Lim, Own = crv}) end end
  return out
end

--[[
 * Returns the polygons closing the hole left by the face. The visual model is used, because the
 * physics one is simpler and does not reach its edges. When the visual model is hollow
 * or not closed the physics is used, otherwise the inside will be visible
]]
function ENT:GetCapPolygons(mod, fac)
  local cen = self:GetShapeCenter(); local nor, dis = fac.Nor, fac.Dis
  local function Limit(set, off) local out = {}
    for idx = 1, #set do local pol = set[idx]
      for _, lim in ipairs(fac.Lim) do pol = LaserLib.CutPolygon(pol, lim[1], lim[2] - lim[1]:Dot(off)) end
      if(#pol > 0) then table.insert(out, pol) end
    end; return out
  end
  local phy = Limit(LaserLib.CutSection(self.meShape, nor, dis - nor:Dot(cen)), cen)
  local vis, out = LaserLib.CutMesh(mod.Tri, nor, dis), {}
  if(not vis) then return phy end; vis = Limit(vis, Vector())
  for idx = 1, #vis do local pol = vis[idx]
    for _, pln in ipairs(self.mePlanes) do
      if(pln ~= fac.Own) then pol = LaserLib.CutPolygon(pol, pln[1], pln[2] + pln[1]:Dot(cen)) end end
    if(#pol > 0) then local set = {{}}
      for cnt = 1, #pol do table.insert(set[1], {pos = pol[cnt]}) end
      for _, crv in ipairs(self.meCurves) do
        if(crv ~= fac.Own) then local new = {}
          for cnt = 1, #set do table.Add(new, LaserLib.CutCurvePolygon(set[cnt], crv, MixData)) end; set = new end end
      for cnt = 1, #set do local new = {}
        for num = 1, #set[cnt] do table.insert(new, set[cnt][num].pos - cen) end; table.insert(out, new) end
    end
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
  for idx, fac in ipairs(self:GetFaces()) do local nor, tri = fac.Nor * -1, {}
    LaserLib.CutLog("Mesh: Face %d. Model points %d", idx, #mod.Tri)
    local vx, vy = LaserLib.GetPlaneAxes(nor); local xmi, xma, ymi, yma
    local set = self:GetCapPolygons(mod, fac)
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
      local cap = {Mesh = Mesh(), Tri = tri, Pos = vx * xmd + vy * ymd + fac.Nor * (fac.Dis - fac.Nor:Dot(self:GetShapeCenter())), Nor = nor}
      cap.Mesh:BuildFromTriangles(tri); table.insert(self.meCap, cap)
    end
  end; return self:UpdateBody(mod)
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
  if(self:IsBody()) then self:DrawModel()
    if(#self.meBody > 1) then -- The lighting is already prepared from the first one
      local mat = self:GetWorldTransformMatrix(); mat:Translate(self:GetShapeCenter() * -1)
      cam.PushModelMatrix(mat)
      for idx = 2, #self.meBody do local dat = self.meBody[idx]
        render.SetMaterial(self:GetBodyMaterial(dat)); dat.Mesh:Draw()
      end; cam.PopModelMatrix()
    end; return
  end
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
