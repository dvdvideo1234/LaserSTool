--[[
 * Cuts props into two separate objects by using the laser beam
 * The beam is a line, so the cutting plane is defined by its movement
 * It contains the lines where the beam enters and leaves the object
 * All the shapes are lists of convex point clouds in entity local space
]]
local gnGAP = 0.5  -- Half of the gap between the pieces
local gnMIN = 1    -- Convex parts thinner than this are removed
local gnEPS = 0.01 -- Distance used to compare points and planes
local gnOUT = 0.5  -- Forget the beam when it is missing for this long

--[[
 * Orders the corners of a flat convex polygon. Removes the inner points
 * set > List of points located on the plane
 * nor > Plane normal vector
]]
local function GetPolygon(set, nor)
  if(#set < 3) then return {} end
  local vx = (math.abs(nor.z) < 0.9) and Vector(0,0,1) or Vector(1,0,0)
        vx = vx:Cross(nor); vx:Normalize()
  local vy, tab = nor:Cross(vx), {}
  for idx = 1, #set do local pos = set[idx]
    tab[idx] = {pos:Dot(vx), pos:Dot(vy), pos} end
  table.sort(tab, function(a, b)
    if(math.abs(a[1] - b[1]) > gnEPS) then return a[1] < b[1] end
    return a[2] < b[2] end)
  local out = {} -- Monotone chain. First go forward then backwards
  local function Chain(sta, fin, stp) local bot = #out
    for idx = sta, fin, stp do local new = tab[idx]
      while(#out - bot >= 2) do local a, b = out[#out - 1], out[#out]
        local are = (b[1] - a[1]) * (new[2] - a[2]) - (b[2] - a[2]) * (new[1] - a[1])
        if(are > gnEPS * gnEPS) then break end; table.remove(out)
      end; table.insert(out, new)
    end; table.remove(out) -- The last point belongs to the other chain
  end; Chain(1, #tab, 1); Chain(#tab, 1, -1)
  if(#out < 3) then return {} end
  for idx = 1, #out do out[idx] = out[idx][3] end; return out
end

--[[
 * Returns the polygon where the plane crosses a convex
 * con > List of points defining the convex
 * nor > Plane normal vector
 * dis > Plane distance from the origin
]]
local function GetSection(con, nor, dis)
  local cro = {} -- Every pair is checked so there is no need of edges
  for i = 1, #con do local a = con[i]; local da = nor:Dot(a) - dis
    if(math.abs(da) <= gnEPS) then table.insert(cro, a) end
    for j = i + 1, #con do local b = con[j]; local db = nor:Dot(b) - dis
      if((da > gnEPS and db < -gnEPS) or (da < -gnEPS and db > gnEPS)) then
        table.insert(cro, a + (b - a) * (da / (da - db))) end
    end
  end; return GetPolygon(cro, nor)
end

--[[
 * Returns only the part of the shape which is in front of the plane
 * shp > Shape being processed. It is not changed
]]
function LaserLib.CutShape(shp, nor, dis)
  local out = {}
  for idx = 1, #shp do local con, new, top = shp[idx], {}, 0
    for cnt = 1, #con do local len = nor:Dot(con[cnt]) - dis
      if(len > gnEPS) then table.insert(new, con[cnt]); top = math.max(top, len) end
    end
    if(top >= gnMIN) then local sec = GetSection(con, nor, dis)
      for cnt = 1, #sec do table.insert(new, sec[cnt]) end
      if(#new >= 4) then table.insert(out, new) end
    end
  end; return out
end

--[[
 * Returns the polygons where the plane crosses the shape
]]
function LaserLib.CutSection(shp, nor, dis)
  local out = {}
  for idx = 1, #shp do local sec = GetSection(shp[idx], nor, dis)
    if(#sec > 0) then table.insert(out, sec) end
  end; return out
end

--[[
 * Reads the shape from the entity physics. Repeated points are removed
 * Returns nothing when the physics object is missing or it is a sphere
]]
function LaserLib.GetShape(ent)
  local phy = ent:GetPhysicsObject()
  if(not LaserLib.IsValid(phy)) then return nil end
  local msh = phy:GetMeshConvexes()
  if(not msh) then return nil end
  local out = {}
  for idx = 1, #msh do local con, key = {}, {}
    for cnt = 1, #msh[idx] do local pos = msh[idx][cnt].pos
      local nam = ("%.2f %.2f %.2f"):format(pos.x, pos.y, pos.z)
      if(not key[nam]) then key[nam] = true; table.insert(con, Vector(pos)) end
    end; if(#con >= 4) then table.insert(out, con) end
  end; return out
end

--[[
 * Planes are stored as text so they can be networked and duplicated
 * The piece is located in front of every plane
]]
function LaserLib.AddPlane(str, nor, dis)
  local new = ("%.5f %.5f %.5f %.4f"):format(nor.x, nor.y, nor.z, dis)
  return ((str ~= "") and (str.." "..new) or new)
end

function LaserLib.GetPlanes(str)
  local out, num = {}, {}
  for val in tostring(str):gmatch("%S+") do table.insert(num, (tonumber(val) or 0)) end
  for idx = 1, #num - 3, 4 do local nor = Vector(num[idx], num[idx + 1], num[idx + 2])
    if(nor:Length() > gnEPS) then nor:Normalize()
      table.insert(out, {nor, num[idx + 3]}) end
  end; return out
end

if(CLIENT) then return end

local gsCLASS  = "gmod_laser_piece"
local cvMAXCUT = LaserLib.GetData("MAXPCUTS")

--[[
 * Checks whenever the entity can be cut by the player
]]
function LaserLib.CanCut(ent, ply)
  if(not LaserLib.IsValid(ent)) then return false end
  local cas, cnt = ent:GetClass(), 0
  if(cas == gsCLASS) then cnt = #LaserLib.GetPlanes(ent:GetPlanes())
  elseif(cas ~= "prop_physics") then return false end
  if(cnt >= cvMAXCUT:GetInt()) then return false end
  if(ent.CPPICanTool) then -- Prop protection is installed
    if(not LaserLib.IsValid(ply)) then return false end
    if(not ent:CPPICanTool(ply, LaserLib.GetTool())) then return false end
  end; return (hook.Run("LaserCanCut", ent, ply) ~= false)
end

--[[
 * Replaces the entity with two pieces. When something
 * is not right the original entity is not changed
 * nor > Local plane normal vector
 * dis > Local plane distance from the entity origin
 * ply > Player owning the laser
 * Returns the two pieces
]]
function LaserLib.CutEntity(ent, nor, dis, ply)
  if(not LaserLib.CanCut(ent, ply)) then return end
  local phy, shp = ent:GetPhysicsObject(), LaserLib.GetShape(ent)
  if(not shp) then return end
  local own = LaserLib.IsValid(ply) and ply:IsPlayer()
  if(own and not ply:CheckLimit("props")) then return end
  local str = (ent.GetPlanes and ent:GetPlanes() or "")
  local set = {{Vector(nor), dis + gnGAP}, {nor * -1, gnGAP - dis}}
  for idx = 1, 2 do local pln = set[idx] -- Both sides must have something left
    if(#LaserLib.CutShape(shp, pln[1], pln[2]) == 0) then return end end
  local pie, vol, bas = {}, {}, (ent.GetBaseShape and ent:GetBaseShape() or shp)
  local cen = (ent.GetShapeCenter and ent:GetShapeCenter() or Vector()) -- Entity to model space
  for idx = 1, 2 do local new, pln = ents.Create(gsCLASS), set[idx]
    local sta = LaserLib.IsValid(new)
    if(sta) then pie[idx] = new
      new:SetModel(ent:GetModel()); new:SetPos(ent:GetPos()); new:SetAngles(ent:GetAngles())
      new:SetPlanes(LaserLib.AddPlane(str, pln[1], pln[2] + pln[1]:Dot(cen)))
      new.meBaseShape = bas; new:Spawn()
    end
    if(not (sta and new.meShape)) then -- Creating the physics has failed
      for cnt = 1, idx do if(LaserLib.IsValid(pie[cnt])) then pie[cnt]:Remove() end end
      return nil
    end; new:SetPos(ent:LocalToWorld(new:GetShapeCenter() - cen)) -- Middle of the piece
    vol[idx] = math.max(new:GetPhysicsObject():GetVolume() or 0, gnEPS)
  end
  for idx = 1, 2 do local new = pie[idx]; local pho = new:GetPhysicsObject()
    new:SetMaterial(ent:GetMaterial()); new:SetColor(ent:GetColor()); new:SetSkin(ent:GetSkin() or 0)
    new:SetRenderMode(ent:GetRenderMode()); new:SetCollisionGroup(ent:GetCollisionGroup())
    pho:SetMass(math.max(phy:GetMass() * vol[idx] / (vol[1] + vol[2]), 1))
    pho:EnableMotion(phy:IsMotionEnabled()); pho:Wake()
    pho:SetVelocity(phy:GetVelocity()); pho:AddAngleVelocity(phy:GetAngleVelocity())
    if(own) then new:SetCreator(ply); LaserLib.SetPlayer(new, ply)
      if(new.CPPISetOwner) then new:CPPISetOwner(ply) end
      ply:AddCount("props", new); ply:AddCleanup("props", new)
    end
  end
  if(own) then undo.Create("Laser cut")
    undo.AddEntity(pie[1]); undo.AddEntity(pie[2]); undo.SetPlayer(ply); undo.Finish() end
  ent:SetNotSolid(true); ent:Remove() -- Removed at the end of the tick
  hook.Run("LaserOnCut", pie[1], pie[2], ply); return pie[1], pie[2]
end

--[[
 * Remembers where the beam hits the target. Called on every tick
 * laser  > Entity which owns the beam
 * target > Entity being hit
 * origin > World position where the beam hits
 * direct > World direction of the last beam segment
]]
function LaserLib.CutSample(laser, target, origin, direct, ply)
  if(not LaserLib.CanCut(target, ply)) then return end
  local set = laser.meCuts or {}; laser.meCuts = set
  local pos = target:WorldToLocal(origin)
  local aim = target:WorldToLocal(origin + direct) - pos; aim:Normalize()
  local smp = set[target]
  if(not smp) then -- Beam enters the target
    set[target] = {Org = pos, Dir = aim, Pos = pos, Aim = aim, Step = 0, Hit = true, Time = CurTime(), Ply = ply}
  else -- Store the biggest beam movement across its direction
    local mov = pos - smp.Pos; mov = mov - aim * mov:Dot(aim)
    smp.Step = math.max(smp.Step, mov:Length())
    smp.Pos, smp.Aim, smp.Hit, smp.Time, smp.Ply = pos, aim, true, CurTime(), ply
  end
end

--[[
 * Finds the plane which contains the first and the last beam
 * Returns nothing when the beam did not pass through the whole object
]]
function LaserLib.CutFind(shp, smp)
  local aim, mov = (smp.Dir + smp.Aim), (smp.Pos - smp.Org); aim:Normalize()
  mov = mov - aim * mov:Dot(aim); if(mov:Length() < gnMIN) then return end
  local nor = aim:Cross(mov); nor:Normalize()
  local dis = nor:Dot(smp.Org + smp.Pos) / 2
  local sec = LaserLib.CutSection(shp, nor, dis); if(#sec == 0) then return end
  -- The real edges are between two ticks so use the step as tolerance
  local mar = math.Clamp(2 * smp.Step, 1, 8)
  local ufr, uto = nor:Cross(smp.Dir), nor:Cross(smp.Aim)
  for idx = 1, #sec do for cnt = 1, #sec[idx] do local pos = sec[idx][cnt]
    if((pos - smp.Org):Dot(ufr) < -mar) then return end -- Before the first beam
    if((pos - smp.Pos):Dot(uto) >  mar) then return end -- After the last beam
  end end; return nor, dis
end

--[[
 * Cuts the targets which the beam has just left
 * laser > Entity which owns the beam
]]
function LaserLib.CutUpdate(laser)
  local set = laser.meCuts; if(not set) then return end
  for target, smp in pairs(set) do
    if(smp.Hit) then smp.Hit = false else -- Not hit in the last tick
      set[target] = nil
      if(LaserLib.IsValid(target) and (CurTime() - smp.Time) < gnOUT) then
        local shp = LaserLib.GetShape(target)
        local nor, dis = nil, nil; if(shp) then nor, dis = LaserLib.CutFind(shp, smp) end
        if(nor) then LaserLib.CutEntity(target, nor, dis, smp.Ply) end
      end
    end
  end
end
