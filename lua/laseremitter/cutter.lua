--[[
 * Cuts props into two separate objects by using the laser beam
 * The beam is a line, so the cutting plane is defined by its movement
 * It contains the lines where the beam enters and leaves the object
 * All the shapes are lists of convex point clouds in entity local space
]]
local gnGAP = 0.5  -- Smallest half of the gap between the pieces
local gnMIN = 1    -- Convex parts thinner than this are removed
local gnEPS = 0.01 -- Distance used to compare points and planes
local gnSEG = 2000 -- Do not fill models having too many faces at the cut
local gnOUT = 0.5  -- Forget the beam when it is missing for this long

--[[
 * Returns the axes of the plane having the given normal vector
]]
function LaserLib.GetPlaneAxes(nor)
  local vx = (math.abs(nor.z) < 0.9) and Vector(0,0,1) or Vector(1,0,0)
        vx = vx:Cross(nor); vx:Normalize(); return vx, nor:Cross(vx)
end

--[[
 * Orders the corners of a flat convex polygon. Removes the inner points
 * set > List of points located on the plane
 * nor > Plane normal vector
]]
local function GetPolygon(set, nor)
  if(#set < 3) then return {} end
  local vx, vy = LaserLib.GetPlaneAxes(nor); local tab = {}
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
 * Fills the place where the plane crosses a triangle mesh. The mesh may be concave
 * or have several parts. The area is split to flat strips and the faces are counted
 * in every one of them to find what is inside. Returns nothing for an open mesh
 * tri > List of points. Every three of them are a triangle
]]
function LaserLib.CutMesh(tri, nor, dis)
  local vx, vy = LaserLib.GetPlaneAxes(nor)
  local seg, lev, out = {}, {}, {}
  local function Cross(a, b, da, db) -- Same order gives the same result for neighbors
    if(da < db) then a, b, da, db = b, a, db, da end
    local pos = a + (b - a) * (da / (da - db)); return {pos:Dot(vx), pos:Dot(vy)}
  end
  for idx = 1, #tri - 2, 3 do local len, one = {}, nil
    for cnt = 1, 3 do len[cnt] = nor:Dot(tri[idx + cnt - 1]) - dis end
    for cnt = 1, 3 do local nxt, prv = cnt % 3 + 1, (cnt + 1) % 3 + 1 -- Corner alone on its side
      if((len[cnt] >= 0) ~= (len[nxt] >= 0) and (len[cnt] >= 0) ~= (len[prv] >= 0)) then one = {cnt, nxt, prv} end end
    if(one) then local a, b, c = one[1], one[2], one[3]
      local va, vb, vc = tri[idx + a - 1], tri[idx + b - 1], tri[idx + c - 1]
      local sta, fin = Cross(va, vb, len[a], len[b]), Cross(va, vc, len[a], len[c])
      if(len[a] < 0) then sta, fin = fin, sta end
      if(sta[2] ~= fin[2]) then local dir = (sta[2] < fin[2]) and 1 or -1
        if(dir < 0) then sta, fin = fin, sta end
        table.insert(seg, {sta, fin, dir}); table.insert(lev, sta[2]); table.insert(lev, fin[2])
      end
    end
  end
  if(#seg == 0 or #seg > gnSEG) then return nil end; table.sort(lev)
  local function Point(x, y) return vx * x + vy * y + nor * dis end
  local bot = lev[1]
  for idx = 2, #lev do local top = lev[idx]
    if(top - bot > gnEPS) then local mid, row = (bot + top) / 2, {}
      for cnt = 1, #seg do local a, b = seg[cnt][1], seg[cnt][2]
        if(a[2] < mid and b[2] > mid) then local rat = (b[1] - a[1]) / (b[2] - a[2])
          local function Side(y) return a[1] + rat * (math.Clamp(y, a[2], b[2]) - a[2]) end
          table.insert(row, {Side(mid), Side(bot), Side(top), seg[cnt][3]})
        end
      end; table.sort(row, function(a, b) return a[1] < b[1] end)
      local sum, sta = 0, nil
      for cnt = 1, #row do local new = row[cnt]
        if(sum == 0) then sta = new end; sum = sum + new[4]
        if(sum == 0) then table.insert(out, {Point(sta[2], bot),
          Point(new[2], bot), Point(new[3], top), Point(sta[3], top)}) end
      end; if(sum ~= 0) then return nil end; bot = top
    end
  end; return out
end

--[[
 * Returns only the part of a flat polygon which is in front of the plane
]]
function LaserLib.CutPolygon(pol, nor, dis)
  local out = {}
  for idx = 1, #pol do local a, b = pol[idx], pol[idx % #pol + 1]
    local da, db = nor:Dot(a) - dis, nor:Dot(b) - dis
    if(da >= 0) then table.insert(out, a) end
    if((da >= 0) ~= (db >= 0)) then table.insert(out, a + (b - a) * (da / (da - db))) end
  end; return ((#out >= 3) and out or {})
end

--[[
 * Returns the total area of a list of flat polygons
]]
function LaserLib.GetPolygonArea(set)
  local sum = 0
  for idx = 1, #set do local pol, vec = set[idx], Vector()
    for cnt = 2, #pol - 1 do vec = vec + (pol[cnt] - pol[1]):Cross(pol[cnt + 1] - pol[1]) end
    sum = sum + vec:Length() / 2
  end; return sum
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
 * wid > Beam width. The gap between the pieces is the same
 * Returns the two pieces
]]
function LaserLib.CutEntity(ent, nor, dis, ply, wid)
  if(not LaserLib.CanCut(ent, ply)) then return end
  local phy, shp = ent:GetPhysicsObject(), LaserLib.GetShape(ent)
  if(not shp) then return end
  local own = LaserLib.IsValid(ply) and ply:IsPlayer()
  if(own and not ply:CheckLimit("props")) then return end
  local str = (ent.GetPlanes and ent:GetPlanes() or "")
  local gap, set = math.max((wid or 0) / 2, gnGAP), nil
  while(not set) do set = {{Vector(nor), dis + gap}, {nor * -1, gap - dis}}
    for idx = 1, 2 do local pln = set[idx] -- Both sides must have something left
      if(#LaserLib.CutShape(shp, pln[1], pln[2]) == 0) then
        if(gap <= gnGAP) then return end; set = nil; break end end
    if(not set) then gap = math.max(gap / 2, gnGAP) end -- Beam is too wide for this prop
  end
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
 * width  > Beam width where the target is hit
]]
function LaserLib.CutSample(laser, target, origin, direct, ply, width)
  if(not LaserLib.CanCut(target, ply)) then return end
  local set = laser.meCuts or {}; laser.meCuts = set
  local pos = target:WorldToLocal(origin)
  local aim = target:WorldToLocal(origin + direct) - pos; aim:Normalize()
  local smp = set[target]
  if(not smp) then -- Beam enters the target
    set[target] = {Org = pos, Dir = aim, Pos = pos, Aim = aim, Step = 0, Hit = true, Time = CurTime(), Ply = ply, Wid = width}
  else -- Store the biggest beam movement across its direction
    local mov = pos - smp.Pos; mov = mov - aim * mov:Dot(aim)
    smp.Step = math.max(smp.Step, mov:Length())
    smp.Pos, smp.Aim, smp.Hit, smp.Time, smp.Ply, smp.Wid = pos, aim, true, CurTime(), ply, width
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
        if(nor) then LaserLib.CutEntity(target, nor, dis, smp.Ply, smp.Wid) end
      end
    end
  end
end
