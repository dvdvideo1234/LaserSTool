--[[
 * Cuts props into two separate objects by using the laser beam
 * The beam is a line, so the cutting plane is defined by its movement
 * It contains the lines where the beam enters and leaves the object
 * All the shapes are lists of convex point clouds in entity local space
]]
local gnGAP = 0.5  -- Smallest half of the gap between the pieces
local gnMIN = 1    -- Convex parts thinner than this are removed
local gnEPS = 0.01 -- Distance used to compare points and planes
local gnCOR = 0.05 -- Corners closer than this to each other or to the line between their neighbors are removed
local gnSEG = 2000 -- Do not fill models having too many faces at the cut
local gnTOL = 0.75 -- Beam path may be moved this much to make it simple
local gnPTS = 12   -- Maximum points of the beam path
local gnFAR = 4096 -- The path is extended this much outside of the object
local gnTHN = 0.1  -- Same as above but for the parts of a curved cut
local gnANG = 0.98 -- Beams having smaller cosine are different cuts
local gnSAM = 4    -- Biggest distance between beams making the same cut
local gnPTH = 2000 -- Maximum beams remembered while cutting
local gnTXT = 2000 -- The biggest text which can be stored in the piece
local gnRES = 5    -- Unfinished cut is forgotten after this many seconds
local gnOFF = 0.2  -- Distance to the surface, so the hot trail is not hidden by it
local gnMRK = 1    -- Distance between the points of the hot trail
local gnSND = 0.1  -- Send the hot trail to the players after this many seconds
local gsMARK = "laseremitter_cutmark" -- Network message for the hot trail
local gnTCH = 8    -- Biggest distance to the world when finding where the object touches it
local gnOUT = 0.5  -- Forget the beam when it is missing for this long

local gnMAX = 10000000 -- Maximum loop cycles for one cut. Reaching it raises an error
local gnCNT = nil      -- The remaining loop cycles. They are not counted when missing

--[[
 * Counts the loop cycles and raises an error when there are too many of them
 * This way a wrong loop stops the current cut and not the whole game
 * nam > Loop name shown in the error
 * num > How many cycles are being used
]]
local function Count(nam, num)
  if(not gnCNT) then return end; gnCNT = gnCNT - (num or 1)
  if(gnCNT < 0) then error("Too many cycles in ["..nam.."]", 2) end
end

--[[
 * Runs a function having limited loop cycles. When there is an error it is shown
 * in the console and the game continues. Returns success and the function results
 * ent > The entity being cut
 * nam > Operation name shown in the error
]]
function LaserLib.CutGuard(ent, nam, fnc, ...)
  local old = gnCNT; gnCNT = gnMAX
  local res = {pcall(fnc, ...)}
  local use = gnMAX - gnCNT; gnCNT = old
  LaserLib.Log("Cutter: %s: %s. Used %d cycles", nam, (res[1] and "Done" or "ERROR"), use)
  if(not res[1]) then
    LaserLib.Log("Cutter: %s", tostring(res[2]))
    ErrorNoHaltWithStack(("LaserLib cutting: [%s] [%s] %s"):format(nam, tostring(ent:GetModel()), tostring(res[2])))
  end; return unpack(res, 1, 3)
end

--[[
 * Returns the number of convex parts and the points in the biggest one
]]
function LaserLib.GetShapeInfo(shp)
  local top = 0; for idx = 1, #shp do top = math.max(top, #shp[idx]) end; return #shp, top
end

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
    if(a[1] ~= b[1]) then return a[1] < b[1] end -- Must be exact or the order is wrong
    return a[2] < b[2] end)
  local out = {} -- Monotone chain. First go forward then backwards
  local function Chain(sta, fin, stp) local bot = #out
    for idx = sta, fin, stp do local new = tab[idx]; Count("Chain")
      while(#out - bot >= 2) do local a, b = out[#out - 1], out[#out]
        local are = (b[1] - a[1]) * (new[2] - a[2]) - (b[2] - a[2]) * (new[1] - a[1])
        if(are > 0) then break end; table.remove(out)
      end; table.insert(out, new)
    end; table.remove(out) -- The last point belongs to the other chain
  end; Chain(1, #tab, 1); Chain(#tab, 1, -1)
  -- Many points are on the same edge and due to rounding they look like corners
  -- They must be removed, otherwise their number grows many times with every cut
  local idx, cnt = 1, 0
  while(#out >= 3 and cnt < #out) do Count("Corners")
    local a, b, c = out[(idx - 2) % #out + 1], out[idx], out[idx % #out + 1]
    local dx, dy, ex, ey = c[1] - a[1], c[2] - a[2], b[1] - a[1], b[2] - a[2]
    local len, are = math.sqrt(dx * dx + dy * dy), math.abs(dx * ey - dy * ex)
    if(ex * ex + ey * ey < gnCOR * gnCOR or are < gnCOR * len) then
      table.remove(out, idx); idx, cnt = (idx - 2) % #out + 1, math.max(cnt - 2, 0)
    else idx, cnt = idx % #out + 1, cnt + 1 end
  end
  if(#out < 3) then return {} end
  for num = 1, #out do out[num] = out[num][3] end; return out
end

--[[
 * Returns the polygon where the plane crosses a convex
 * con > List of points defining the convex
 * nor > Plane normal vector
 * dis > Plane distance from the origin
]]
local function GetSection(con, nor, dis)
  local cro, len = {}, {} -- Every pair is checked so there is no need of edges
  Count("Section", #con * #con); for i = 1, #con do len[i] = nor:Dot(con[i]) - dis end
  for i = 1, #con do local a, da = con[i], len[i]
    if(math.abs(da) <= gnEPS) then table.insert(cro, a) end
    for j = i + 1, #con do local b, db = con[j], len[j]
      if((da > gnEPS and db < -gnEPS) or (da < -gnEPS and db > gnEPS)) then
        table.insert(cro, a + (b - a) * (da / (da - db))) end
    end
  end; return GetPolygon(cro, nor)
end

--[[
 * Returns only the part of the shape which is in front of the plane
 * shp > Shape being processed. It is not changed
 * thn > Remove the parts thinner than this
]]
function LaserLib.CutShape(shp, nor, dis, thn)
  local out = {}
  for idx = 1, #shp do local con, new, top = shp[idx], {}, 0
    for cnt = 1, #con do local len = nor:Dot(con[cnt]) - dis
      if(len > gnEPS) then table.insert(new, con[cnt]); top = math.max(top, len) end
    end
    if(top >= (thn or gnMIN)) then local sec = GetSection(con, nor, dis)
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
  Count("Mesh faces", #tri)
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
    if(top - bot > gnEPS) then local mid, row = (bot + top) / 2, {}; Count("Mesh rows", #seg)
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
 * Returns the planes and the curved paths. See below
]]
function LaserLib.AddPlane(str, nor, dis)
  local new = ("%.5f %.5f %.5f %.4f"):format(nor.x, nor.y, nor.z, dis)
  return ((str ~= "") and (str.." "..new) or new)
end

function LaserLib.GetPlanes(str)
  local out, crv, num, idx = {}, {}, {}, 1
  for val in tostring(str):gmatch("%S+") do table.insert(num, tonumber(val) or val) end
  local function Get(cnt) return tonumber(num[idx + cnt]) or 0 end
  while(num[idx + 3]) do local cur = (num[idx] == "c"); if(cur) then idx = idx + 1 end
    local nor, dis = Vector(Get(0), Get(1), Get(2)), Get(3); idx = idx + 4
    local sta = (nor:Length() > gnEPS); if(sta) then nor:Normalize() end
    if(cur) then local pts, cnt = {}, Get(0); idx = idx + 1
      for _ = 1, math.min(cnt, 1000) do table.insert(pts, {Get(0), Get(1), Get(2), Get(3)}); idx = idx + 4 end
      if(sta and #pts > 2) then table.insert(crv, LaserLib.SetCurve({Dir = nor, Dep = dis, Pts = pts})) end
    elseif(sta) then table.insert(out, {nor, dis}) end
  end; return out, crv
end

--[[
 * The beam path is stored as a list of beams. All of them are nearly parallel to
 * one direction, so every beam is a point in the plane perpendicular to it. The
 * last two values are the point movement for one unit of depth. Structure is:
 * Dir > The common direction. Dep > Depth where the points are located
 * Pts > List of points {x, y, dx, dy}. The piece is on the left side of them
 * The first and the last points are far outside of the object
]]
local function GetDist(px, py, a, b) -- Squared distance to segment and position on it
  local dx, dy = b[1] - a[1], b[2] - a[2]; local len = dx * dx + dy * dy
  local rat = (len > 0) and math.Clamp(((px - a[1]) * dx + (py - a[2]) * dy) / len, 0, 1) or 0
  local ex, ey = a[1] + rat * dx - px, a[2] + rat * dy - py; return ex * ex + ey * ey, rat
end

local function GetMix(a, b, rat)
  local out = {}; for idx = 1, 4 do out[idx] = a[idx] + (b[idx] - a[idx]) * rat end; return out
end

--[[
 * Removes the loops made when the path crosses itself
]]
local function ClearLoops(pts)
  local idx = 1
  while(idx < #pts - 2) do local a, b, hit = pts[idx], pts[idx + 1], nil; Count("Path loops", #pts)
    for cnt = #pts - 1, idx + 2, -1 do local c, d = pts[cnt], pts[cnt + 1]
      if(not (idx == 1 and cnt == #pts - 1)) then -- The outer sides are allowed to cross far away
        local rx, ry, sx, sy = b[1] - a[1], b[2] - a[2], d[1] - c[1], d[2] - c[2]
        local det = rx * sy - ry * sx
        if(math.abs(det) > 1e-9) then
          local t = ((c[1] - a[1]) * sy - (c[2] - a[2]) * sx) / det
          local u = ((c[1] - a[1]) * ry - (c[2] - a[2]) * rx) / det
          if(t >= 0 and t <= 1 and u >= 0 and u <= 1) then hit = {cnt, GetMix(a, b, t)}; break end
        end
      end
    end
    if(hit) then local out = {}
      for cnt = 1, idx do table.insert(out, pts[cnt]) end; table.insert(out, hit[2])
      for cnt = hit[1] + 1, #pts do table.insert(out, pts[cnt]) end; pts = out
    end; idx = idx + 1
  end; return pts
end

--[[
 * Adds a point to the path. When the beam returns to a place where
 * it has already been, then everything after that place is removed
]]
local function AddPath(pts, new)
  local len = 0; Count("Path", #pts)
  for idx = #pts, 1, -1 do local nxt = pts[idx + 1]
    if(nxt) then
      if(len > 3 * gnTOL) then local dis, rat = GetDist(new[1], new[2], pts[idx], nxt)
        if(dis < gnTOL * gnTOL) then local mid = GetMix(pts[idx], nxt, rat)
          while(#pts > idx) do table.remove(pts) end; table.insert(pts, mid); return end
      end
      len = len + math.sqrt((nxt[1] - pts[idx][1]) ^ 2 + (nxt[2] - pts[idx][2]) ^ 2)
    else len = math.sqrt((new[1] - pts[idx][1]) ^ 2 + (new[2] - pts[idx][2]) ^ 2) end
  end; table.insert(pts, new)
end

--[[
 * Leaves only the points needed to follow the path with the given tolerance
 * hdp > Half of the object depth. The path must match at both ends
]]
local function Simplify(pts, tol, hdp)
  local use = {[1] = true, [#pts] = true}
  local function Move(p, d) return {p[1] + d * p[3], p[2] + d * p[4]} end
  local function Check(sta, fin) local top, pos = tol * tol, nil; Count("Path simplify", fin - sta)
    for _, dep in ipairs({-hdp, hdp}) do local a, b = Move(pts[sta], dep), Move(pts[fin], dep)
      for idx = sta + 1, fin - 1 do local p = Move(pts[idx], dep)
        local dis = GetDist(p[1], p[2], a, b); if(dis > top) then top, pos = dis, idx end end
    end; if(pos) then use[pos] = true; Check(sta, pos); Check(pos, fin) end
  end; Check(1, #pts); local out = {}
  for idx = 1, #pts do if(use[idx]) then table.insert(out, pts[idx]) end end; return out
end

--[[
 * Finds the shortest way out of the object from the place where the beam is
 * Returns nothing when the beam is too deep inside, so the path is not complete
 * wx, wy > Preferred direction
]]
local function GetExit(shp, crv, pnt, mar, wx, wy)
  local vx, vy = LaserLib.GetPlaneAxes(crv.Dir); local hul = {}
  for idx = 1, #shp do local set = {} -- Look at the object along the beam
    for cnt = 1, #shp[idx] do local pos = shp[idx][cnt]; local dep = pos:Dot(crv.Dir) - crv.Dep
      table.insert(set, vx * (pos:Dot(vx) - pnt[1] - dep * pnt[3]) + vy * (pos:Dot(vy) - pnt[2] - dep * pnt[4])) end
    local pol = GetPolygon(set, crv.Dir); if(#pol > 0) then table.insert(hul, pol) end
  end
  local cos, ox, oy
  for idx = 0, 32 do local ang = math.atan2(wy, wx) + idx * math.pi / 16
    local dx, dy, far = math.cos(ang), math.sin(ang), 0
    for cnt = 1, #hul do local pol = hul[cnt]
      for num = 1, #pol do local a, b = pol[num], pol[num % #pol + 1]
        local ax, ay, bx, by = a:Dot(vx), a:Dot(vy), b:Dot(vx), b:Dot(vy)
        local da, db = ay * dx - ax * dy, by * dx - bx * dy
        if((da >= 0) ~= (db >= 0)) then local rat = da / (da - db)
          far = math.max(far, (ax + (bx - ax) * rat) * dx + (ay + (by - ay) * rat) * dy) end
      end
    end
    local new = far + (1 - math.cos(idx * math.pi / 16)) / 2 -- Continue forward when possible
    if(far <= mar and (not cos or new < cos)) then cos, ox, oy = new, dx, dy end
  end; return ox, oy
end

--[[
 * Converts the beam movement to a path. All values are in entity space
 * Returns the path and the points where the beam was. When it does not pass
 * the whole object only the points are returned. Straight path has two points
]]
function LaserLib.GetCurve(shp, smp)
  local dir, vmi, vma = Vector(), math.huge, -math.huge
  for idx = 1, #smp.Path do dir = dir + smp.Path[idx][2] end
  if(dir:Length() < gnEPS) then return nil, nil end; dir:Normalize()
  for idx = 1, #shp do for cnt = 1, #shp[idx] do local dep = dir:Dot(shp[idx][cnt])
    vmi, vma = math.min(vmi, dep), math.max(vma, dep) end end
  local crv, vx, vy = {Dir = dir, Dep = (vmi + vma) / 2, Pts = {}}, LaserLib.GetPlaneAxes(dir)
  for idx = 1, #smp.Path do local pos, aim = smp.Path[idx][1], smp.Path[idx][2]
    local cos = aim:Dot(dir); if(cos < 0.5) then return nil, nil end -- Direction is changed too much
    aim = aim / cos; pos = pos + aim * (crv.Dep - pos:Dot(dir))
    AddPath(crv.Pts, {pos:Dot(vx), pos:Dot(vy), aim:Dot(vx), aim:Dot(vy)})
  end; if(#crv.Pts < 2) then return nil, nil end
  local tol, pts = gnTOL, crv.Pts
  repeat Count("Path tolerance"); crv.Pts = ClearLoops(Simplify(pts, tol, (vma - vmi) / 2)); tol = tol * 1.5
  until(#crv.Pts <= gnPTS); pts = crv.Pts; if(#pts < 2) then return nil, nil end
  local out, mar = {}, math.Clamp(2 * smp.Step, 1, 8)
  for idx = 1, #pts do table.insert(out, vx * pts[idx][1] + vy * pts[idx][2] + dir * crv.Dep) end
  for _, idx in ipairs({1, #pts}) do local p, q = pts[idx], pts[(idx == 1) and 2 or (#pts - 1)]
    local dx, dy = GetExit(shp, crv, p, mar, p[1] - q[1], p[2] - q[2])
    if(not dx) then return nil, out end
    if(idx == 1) then crv.Sta = {p[1] + dx * gnFAR, p[2] + dy * gnFAR, p[3], p[4]}
    else crv.Fin = {p[1] + dx * gnFAR, p[2] + dy * gnFAR, p[3], p[4]} end
  end; table.insert(pts, 1, crv.Sta); table.insert(pts, crv.Fin)
  crv.Pts, crv.Sta, crv.Fin = ClearLoops(pts), nil, nil; return crv, out
end

--[[
 * Moves the path to its left side. This makes the gap between the pieces
 * rev > Use the other side of the path
]]
function LaserLib.MoveCurve(crv, gap, rev)
  local pts, out = {}, {}
  for idx = 1, #crv.Pts do table.insert(pts, crv.Pts[rev and (#crv.Pts - idx + 1) or idx]) end
  local function Left(a, b) local dx, dy = b[1] - a[1], b[2] - a[2]
    local len = math.sqrt(dx * dx + dy * dy); return -dy / len, dx / len end
  for idx = 1, #pts do local p, ax, ay, bx, by = pts[idx], nil, nil, nil, nil
    if(idx > 1) then ax, ay = Left(pts[idx - 1], p) end
    if(idx < #pts) then bx, by = Left(p, pts[idx + 1]) end
    ax, ay, bx, by = ax or bx, ay or by, bx or ax, by or ay
    local div = math.max(1 + ax * bx + ay * by, 0.2) -- Do not make long spikes
    table.insert(out, {p[1] + gap * (ax + bx) / div, p[2] + gap * (ay + by) / div, p[3], p[4]})
  end; return {Dir = crv.Dir, Dep = crv.Dep, Pts = ClearLoops(out)}
end

--[[
 * Path is stored as text after the planes. Values are relative to
 * the model, so the vector is the difference from the entity to it
]]
function LaserLib.AddCurve(str, crv, cen)
  local vx, vy = LaserLib.GetPlaneAxes(crv.Dir)
  local out = {("c %.6f %.6f %.6f %.3f %d"):format(crv.Dir.x, crv.Dir.y, crv.Dir.z, crv.Dep + crv.Dir:Dot(cen), #crv.Pts)}
  for idx = 1, #crv.Pts do local p = crv.Pts[idx]
    table.insert(out, ("%.2f %.2f %.4f %.4f"):format(p[1] + vx:Dot(cen), p[2] + vy:Dot(cen), p[3], p[4])) end
  if(str ~= "") then table.insert(out, 1, str) end; return table.concat(out, " ")
end

--[[
 * Prepares the path for cutting. Every two beams next to each other define a
 * strip. It has a plane with normal to the piece and two sides along the beams
]]
function LaserLib.SetCurve(crv)
  local dir, pts, vx, vy = crv.Dir, crv.Pts, LaserLib.GetPlaneAxes(crv.Dir)
  crv.Vx, crv.Vy, crv.Set, crv.Arc = vx, vy, {}, {}
  local function Get(p) return vx * p[1] + vy * p[2] + dir * crv.Dep, dir + vx * p[3] + vy * p[4] end
  for idx = 1, #pts - 1 do local pa, da = Get(pts[idx]); local pb, db = Get(pts[idx + 1])
    local nor = (da + db):Cross(pb - pa); nor:Normalize()
    if(nor:Length() > 0.5) then local ea, eb = da:Cross(nor), nor:Cross(db)
      ea:Normalize(); eb:Normalize(); if(ea:Dot(pb - pa) < 0) then ea = ea * -1 end
      if(eb:Dot(pa - pb) < 0) then eb = eb * -1 end
      table.insert(crv.Set, {Nor = nor, Dis = nor:Dot(pa + pb) / 2, Lim = {{ea, ea:Dot(pa)}, {eb, eb:Dot(pb)}}})
    end
  end -- Close the path far away from the object on its left side
  local a, b, cx, cy = pts[1], pts[#pts], 0, 0
  for idx = 2, #pts - 1 do cx, cy = cx + pts[idx][1] / (#pts - 2), cy + pts[idx][2] / (#pts - 2) end
  local sta, fin = math.atan2(b[2] - cy, b[1] - cx), math.atan2(a[2] - cy, a[1] - cx)
  local all = (fin - sta) % (2 * math.pi); local num = math.ceil(all / 0.4)
  for idx = 0, num do local ang = sta + all * idx / num
    table.insert(crv.Arc, {cx + 2 * gnFAR * math.cos(ang), cy + 2 * gnFAR * math.sin(ang)}) end
  return crv
end

--[[
 * Checks whenever the position is on the side of the piece
]]
function LaserLib.IsCurveSide(crv, pos)
  local x, y, dep = pos:Dot(crv.Vx), pos:Dot(crv.Vy), pos:Dot(crv.Dir) - crv.Dep
  local pts, arc, sta = crv.Pts, crv.Arc, false
  local px, py = arc[#arc][1], arc[#arc][2]
  local function Pass(qx, qy)
    if((py > y) ~= (qy > y) and x < px + (qx - px) * (y - py) / (qy - py)) then sta = not sta end
    px, py = qx, qy
  end
  for idx = 1, #pts do local p = pts[idx]; Pass(p[1] + dep * p[3], p[2] + dep * p[4]) end
  for idx = 1, #arc do Pass(arc[idx][1], arc[idx][2]) end; return sta
end

--[[
 * Returns the polygons where the strip crosses the shape
]]
function LaserLib.CutStrip(shp, srp)
  local out = {}
  for idx = 1, #shp do local pol = GetSection(shp[idx], srp.Nor, srp.Dis)
    for cnt = 1, 2 do if(#pol > 0) then pol = LaserLib.CutPolygon(pol, srp.Lim[cnt][1], srp.Lim[cnt][2]) end end
    if(#pol > 0) then table.insert(out, pol) end
  end; return out
end

--[[
 * Returns only the part of the shape which is on the side of the piece. Every convex
 * is divided by the strips passing trough it until there is nothing left to divide
]]
function LaserLib.CutCurve(shp, crv)
  local out = {}
  local function Divide(con, idx)
    while(crv.Set[idx]) do local srp = crv.Set[idx]; Count("Divide shape")
      if(LaserLib.GetPolygonArea(LaserLib.CutStrip({con}, srp)) > gnEPS) then
        for sgn = 1, -1, -2 do local new = LaserLib.CutShape({con}, srp.Nor * sgn, srp.Dis * sgn, gnTHN)
          if(new[1]) then Divide(new[1], idx + 1) end end; return
      end; idx = idx + 1
    end; local mid = Vector()
    for cnt = 1, #con do mid = mid + con[cnt] / #con end
    if(LaserLib.IsCurveSide(crv, mid)) then table.insert(out, con) end
  end; for idx = 1, #shp do Divide(shp[idx], 1) end; return out
end

--[[
 * Same as above but for a flat convex polygon. Returns a list of polygons
 * pol > List of tables having position. They may also have other data
 * mix > Function returning a point between two others
]]
function LaserLib.CutCurvePolygon(pol, crv, mix)
  local out = {}
  local function Divide(pol, idx)
    while(crv.Set[idx]) do local srp = crv.Set[idx]; Count("Divide polygon", #pol); local nor, dis, len, pos, neg = srp.Nor, srp.Dis, {}, false, false
      for cnt = 1, #pol do len[cnt] = nor:Dot(pol[cnt].pos) - dis
        if(len[cnt] > gnEPS) then pos = true elseif(len[cnt] < -gnEPS) then neg = true end end
      if(pos and neg) then local fro, bac, cro = {}, {}, {}
        for cnt = 1, #pol do local nxt = cnt % #pol + 1; local da, db = len[cnt], len[nxt]
          if(da >= 0) then table.insert(fro, pol[cnt]) else table.insert(bac, pol[cnt]) end
          if((da >= 0) ~= (db >= 0)) then local new = mix(pol[cnt], pol[nxt], da / (da - db))
            table.insert(fro, new); table.insert(bac, new); table.insert(cro, new.pos) end
        end
        if(cro[2]) then local sta, fin = 0, 1 -- Part of the line which belongs to the strip
          for cnt = 1, 2 do local lim = srp.Lim[cnt]
            local da, db = lim[1]:Dot(cro[1]) - lim[2], lim[1]:Dot(cro[2]) - lim[2]
            if(da < 0 and db < 0) then fin = -1
            elseif(da < 0) then sta = math.max(sta, da / (da - db))
            elseif(db < 0) then fin = math.min(fin, da / (da - db)) end
          end
          if((fin - sta) * cro[1]:Distance(cro[2]) > gnEPS) then
            if(#fro > 2) then Divide(fro, idx + 1) end
            if(#bac > 2) then Divide(bac, idx + 1) end; return
          end
        end
      end; idx = idx + 1
    end; local mid = Vector()
    for cnt = 1, #pol do mid = mid + pol[cnt].pos / #pol end
    if(LaserLib.IsCurveSide(crv, mid)) then table.insert(out, pol) end
  end; Divide(pol, 1); return out
end

if(CLIENT) then
  local gtMARK = {} -- The latest trail for every object
  local cvMARK = LaserLib.GetData("CUTSMARK")
  local gcBURN, gcHEAT = Color(0, 0, 0, 200), Color(255, 255, 255, 255)

  net.Receive(gsMARK, function()
    local ent, idx, wid = net.ReadEntity(), net.ReadUInt(12), net.ReadFloat()
    local rat, num, new = net.ReadUInt(8) / 255, net.ReadUInt(8), {}
    for cnt = 1, num do new[cnt] = {net.ReadVector(), net.ReadVector(), net.ReadNormal(), net.ReadNormal()} end
    if(not LaserLib.IsValid(ent)) then return end
    local mrk = gtMARK[ent]; if(not mrk or idx == 1) then mrk = {Pts = {}}; gtMARK[ent] = mrk end
    for cnt = 1, num do mrk.Pts[idx + cnt - 1] = new[cnt] end
    mrk.Wid, mrk.Rat, mrk.Time = wid, rat, CurTime()
  end)

  -- The trail is a flat strip lying on the surface. It is visible from both sides
  local function DrawTrail(ent, pts, num, wid, col) local va, vb
    for idx = 1, #pts do local pos, nor = pts[idx][num], pts[idx][num + 2]
      local sid = (pts[math.min(idx + 1, #pts)][num] - pts[math.max(idx - 1, 1)][num]):Cross(nor)
      sid:Normalize(); sid:Mul(wid / 2)
      local na, nb = ent:LocalToWorld(pos + sid), ent:LocalToWorld(pos - sid)
      if(va) then render.DrawQuad(va, na, nb, vb, col); render.DrawQuad(vb, nb, na, va, col) end
      va, vb = na, nb
    end
  end

  hook.Add("PostDrawTranslucentRenderables", gsMARK, function(dep, sky)
    if(dep or sky or not next(gtMARK) or not cvMARK:GetBool()) then return end
    render.SetColorMaterial()
    for ent, mrk in pairs(gtMARK) do local tim = CurTime() - mrk.Time
      if(not LaserLib.IsValid(ent) or tim > gnRES) then gtMARK[ent] = nil
      elseif(#mrk.Pts > 1 and not ent:IsDormant()) then
        local fad = math.min(1, 1.2 * (1 - tim / gnRES)) -- Unfinished cut is getting cold
        gcBURN.a, gcHEAT.a = 200 * fad, 255 * fad -- From dark red to bright yellow
        gcHEAT.r, gcHEAT.g, gcHEAT.b = 110 + 145 * mrk.Rat, 15 + 205 * mrk.Rat ^ 2, 100 * mrk.Rat ^ 4
        for num = 1, 2 do -- Both sides of the object
          DrawTrail(ent, mrk.Pts, num, mrk.Wid, gcBURN)
          DrawTrail(ent, mrk.Pts, num, mrk.Wid * 0.6, gcHEAT)
        end
      end
    end
  end); return
end

util.AddNetworkString(gsMARK)

local gsCLASS  = "gmod_laser_piece"
local cvMAXCUT = LaserLib.GetData("MAXPCUTS")
local cvSPEED  = LaserLib.GetData("CUTSPEED")
local cvMESH   = LaserLib.GetData("CUTSMESH")

--[[
 * Checks whenever the entity can be cut by the player
]]
function LaserLib.CanCut(ent, ply)
  if(not LaserLib.IsValid(ent)) then return false end
  local cas, cnt = ent:GetClass(), 0
  if(cas == gsCLASS) then local pln, crv = LaserLib.GetPlanes(ent:GetCuts()); cnt = #pln + #crv
  elseif(cas ~= "prop_physics") then return false end
  if(cnt >= cvMAXCUT:GetInt()) then return false end
  if(ent.CPPICanTool) then -- Prop protection is installed
    if(not LaserLib.IsValid(ply)) then return false end
    if(not ent:CPPICanTool(ply, LaserLib.GetTool())) then return false end
  end; return (hook.Run("LaserCanCut", ent, ply) ~= false)
end

-- Constraints which are moved to the pieces. True adds the constraint to both of them
local gtLINK = {Rope = false, Elastic = false, Slider = false, Axis = false, Motor = false, Weld = false,
  Ballsocket = false, AdvBallsocket = false, Pulley = false, Winch = false, Hydraulic = false,
  Muscle = false, NoCollide = true, Keepupright = true}

--[[
 * Returns the place where the entity touches the world. This is needed for
 * the constraints which do not remember their position, like the weld
]]
local function GetTouch(ent, shp)
  local cen, low, all = ent:LocalToWorld(ent:OBBCenter()), math.huge, {}
  for idx = 1, #shp do for cnt = 1, #shp[idx] do local pos = ent:LocalToWorld(shp[idx][cnt])
    local dir = pos - cen; local len = dir:Length(); dir:Normalize()
    local tra = util.TraceLine({start = cen, endpos = pos + dir * gnTCH, mask = MASK_SOLID_BRUSHONLY})
    if(tra.Hit and not tra.StartSolid) then local gap = tra.HitPos:Distance(cen) - len
      low = math.min(low, gap); table.insert(all, {pos, gap}) end
  end end
  local mid, num = Vector(), 0 -- Use the middle of the closest points
  for idx = 1, #all do if(all[idx][2] < low + 1) then mid, num = mid + all[idx][1], num + 1 end end
  if(num > 0) then return mid / num end
end

--[[
 * Returns the place where the constraint is attached to the entity
 * con > Constraint data
 * idx > Index of the entity in the constraint
]]
local function GetAttach(ent, shp, con, idx)
  local pos = con["LPos"..idx]; if(pos) then return ent:LocalToWorld(pos) end
  local oth = con[(idx == 1) and "Ent2" or "Ent1"]
  if(con.LPos and con.Ent2 and (con.Ent2:IsWorld() or LaserLib.IsValid(con.Ent2))) then
    return con.Ent2:LocalToWorld(con.LPos) end -- Ball socket uses the second entity
  if(not oth) then return nil end; if(oth:IsWorld()) then return GetTouch(ent, shp) end
  if(not LaserLib.IsValid(oth)) then return nil end -- The closest point from the other entity
  local vec, vmi, vma = oth:WorldToLocal(ent:LocalToWorld(ent:OBBCenter())), oth:OBBMins(), oth:OBBMaxs()
  return oth:LocalToWorld(Vector(math.Clamp(vec.x, vmi.x, vma.x),
    math.Clamp(vec.y, vmi.y, vma.y), math.Clamp(vec.z, vmi.z, vma.z)))
end

--[[
 * Creates the constraint again and replaces the entity being cut with its piece
 * The entity is not moved, so all the positions in the world are the same
 * pie > The piece for every end of the constraint
]]
local function MoveLink(ent, con, pie, ply)
  local fac, arg = duplicator.ConstraintType[con.Type], {}
  local function Get(pos, new) return new:WorldToLocal(ent:LocalToWorld(pos)) end
  for idx = 1, #fac.Args do local key = fac.Args[idx]; local val = con[key]
    local cnt = tonumber(key:match("^Ent(%d)$")); if(cnt and pie[cnt]) then val = pie[cnt] end
    cnt = tonumber(key:match("^LPos(%d)$")); if(cnt and pie[cnt] and val) then val = Get(val, pie[cnt]) end
    if(key == "LPos" and pie[2] and val) then val = Get(val, pie[2]) end
    if(key == "LocalAxis" and pie[1] and val) then val = Get(val, pie[1]) end
    if(key == "pl" and not LaserLib.IsValid(val)) then val = ply end
    if(val == nil) then val = false end; arg[idx] = val -- The same as the duplicator
  end
  local new = fac.Func(unpack(arg, 1, #fac.Args)); if(not LaserLib.IsValid(new)) then return nil end
  if(LaserLib.IsValid(con.Constraint)) then -- Undo and clean up must remove the new one
    undo.ReplaceEntity(con.Constraint, new); cleanup.ReplaceEntity(con.Constraint, new)
    for idx = 1, 2 do local anc = con["Ent"..idx] -- World slider uses an anchor. Keep it
      if(LaserLib.IsValid(anc) and anc:GetClass() == "gmod_anchor") then
        con.Constraint:DontDeleteOnRemove(anc); new:DeleteOnRemove(anc) end end
  end
  local own = ent:GetCreator(); if(not LaserLib.IsValid(own)) then own = ply end
  if(LaserLib.IsValid(own) and own:IsPlayer()) then
    own:AddCount((new:GetClass() == "keyframe_rope") and "ropeconstraints" or "constraints", new) end
  return new
end

--[[
 * Moves the constraints to the pieces. Every end goes to the piece
 * which is on the same side of the cut as the attached position
 * ent  > The entity being cut. It must be still available
 * shp  > Shape of the entity
 * pie  > The two pieces
 * side > Function returning the piece index for a position in entity space
 * ply  > Player owning the laser
]]
function LaserLib.CutLinks(ent, shp, pie, side, ply)
  local all = constraint.GetTable(ent) or {}
  for _, con in pairs(all) do local bot = gtLINK[con.Type]
    if(bot == nil or not duplicator.ConstraintType[con.Type]) then
      LaserLib.Log("Cutter: Link %s: Not supported", tostring(con.Type))
    else
      if(con.deleteonbreak and con.Ent2 == ent and LaserLib.IsValid(con.Ent1)) then
        ent:DontDeleteOnRemove(con.Ent1) end -- The other entity must stay
      for num = 1, (bot and 2 or 1) do local new, txt = {}, ""
        for idx = 1, 4 do if(con["Ent"..idx] == ent) then local cur = num
          if(not bot) then local pos = GetAttach(ent, shp, con, idx)
            if(pos) then cur = side(ent:WorldToLocal(pos)) else -- Use the heavier one
              cur = (pie[1]:GetPhysicsObject():GetMass() < pie[2]:GetPhysicsObject():GetMass()) and 2 or 1 end
          end; new[idx] = pie[cur]; txt = txt.." "..idx..">"..cur
        end end
        local suc, res = pcall(MoveLink, ent, con, new, ply)
        LaserLib.Log("Cutter: Link %s:%s. %s", con.Type, txt, (suc and (res and "Done" or "Not created") or tostring(res)))
        if(not suc) then ErrorNoHaltWithStack("LaserLib cutting: ["..con.Type.."] "..tostring(res)) end
      end
    end
  end
end

--[[
 * Replaces the entity with two pieces. When something
 * is not right the original entity is not changed
 * nor > Local plane normal vector
 * dis > Local plane distance from the entity origin
 * ply > Player owning the laser
 * wid > Beam width. The gap between the pieces is the same
 * crv > Beam path in entity space. When available the plane is not used
 * Returns the two pieces
]]
function LaserLib.CutEntity(ent, nor, dis, ply, wid, crv)
  if(not LaserLib.CanCut(ent, ply)) then return end
  local phy, shp = ent:GetPhysicsObject(), LaserLib.GetShape(ent)
  if(not shp) then return end
  local own = LaserLib.IsValid(ply) and ply:IsPlayer()
  if(own and not ply:CheckLimit("props")) then return end
  local str = (ent.GetCuts and ent:GetCuts() or "")
  local cen = (ent.GetShapeCenter and ent:GetShapeCenter() or Vector()) -- Entity to model space
  local gap, set = math.max((wid or 0) / 2, gnGAP), nil
  while(not set) do set = {}; Count("Gap")
    for idx = 1, 2 do local new -- Both sides must have something left
      if(crv) then local cur = LaserLib.SetCurve(LaserLib.MoveCurve(crv, gap, idx == 2))
        set[idx], new = LaserLib.AddCurve(str, cur, cen), LaserLib.CutCurve(shp, cur)
      else local sgn = (idx == 1) and 1 or -1; local vec, len = nor * sgn, gap + dis * sgn
        set[idx], new = LaserLib.AddPlane(str, vec, len + vec:Dot(cen)), LaserLib.CutShape(shp, vec, len)
      end
      LaserLib.Log("Cutter: Side %d: Gap %.2f. Text %d. Convexes %d with up to %d points", idx, gap, #set[idx], LaserLib.GetShapeInfo(new))
      if(#set[idx] > gnTXT) then return end
      if(#new == 0) then if(gap <= gnGAP) then return end; set = nil; break end
    end
    if(not set) then gap = math.max(gap / 2, gnGAP) end -- Beam is too wide for this prop
  end
  local pie, vol, bas = {}, {}, (ent.GetBaseShape and ent:GetBaseShape() or shp)
  for idx = 1, 2 do local new = ents.Create(gsCLASS)
    local sta = LaserLib.IsValid(new)
    if(sta) then pie[idx] = new
      new:SetModel(ent:GetModel()); new:SetPos(ent:GetPos()); new:SetAngles(ent:GetAngles())
      new:SetCuts(set[idx])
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
  if(crv) then crv = LaserLib.SetCurve(LaserLib.MoveCurve(crv, 0)) end
  LaserLib.CutLinks(ent, shp, pie, function(pos)
    if(crv) then return LaserLib.IsCurveSide(crv, pos) and 1 or 2 end
    return (nor:Dot(pos) >= dis) and 1 or 2 end, ply)
  ent:SetNotSolid(true); ent:Remove() -- Removed at the end of the tick
  hook.Run("LaserOnCut", pie[1], pie[2], ply); return pie[1], pie[2]
end

--[[
 * Sends the new part of the hot trail to the players which can see it
 * rat > How much of the needed work is done from zero to one
]]
function LaserLib.CutSend(target, smp, rat)
  local mrk = smp.Mark; smp.Next = CurTime() + gnSND
  while(true) do local num = math.min(#mrk - smp.Sent + 1, 200)
    net.Start(gsMARK)
      net.WriteEntity(target)
      net.WriteUInt(smp.Sent, 12)
      net.WriteFloat(math.max(smp.Wid or 0, 2 * gnGAP))
      net.WriteUInt(math.floor(255 * math.Clamp(rat, 0, 1)), 8)
      net.WriteUInt(num, 8)
      for idx = smp.Sent, smp.Sent + num - 1 do
        net.WriteVector(mrk[idx][1]); net.WriteVector(mrk[idx][2])
        net.WriteNormal(mrk[idx][3]); net.WriteNormal(mrk[idx][4]) end
    net.SendPVS(target:GetPos())
    smp.Sent = smp.Sent + num - 1; if(smp.Sent >= #mrk) then return end -- The last one may still move
  end
end

--[[
 * Creates the hot trail where the beam enters and leaves the target
 * The work needed so far is the area which the beam has passed
]]
function LaserLib.CutMark(target, smp, origin, direct, normal)
  local dir = direct:GetNormalized()
  local len = (target:OBBMaxs() - target:OBBMins()):Length() + 1
  local tra = util.TraceLine({start = origin + dir * len, endpos = origin, mask = MASK_ALL,
    ignoreworld = true, filter = function(ent) return (ent == target) end})
  local out = tra.HitPos -- The beam leaves the target here
  local mrk = smp.Mark
  local function Get(pos, nor, alt) -- Position and surface direction in entity space
    if(not nor or nor:Length() < 0.5) then nor = alt end
    local org = target:WorldToLocal(pos); local vec = target:WorldToLocal(pos + nor) - org
    vec:Normalize(); return org + vec * gnOFF, vec
  end
  local pa, na = Get(origin, normal, dir * -1); local pb, nb = Get(out, tra.HitNormal, dir)
  local new = {pa, pb, na, nb, Len = out:Distance(origin), Area = 0}
  if(not mrk) then smp.Mark, smp.Sent, smp.Need, smp.Next = {new, new}, 1, 0, 0
  else local num = #mrk; local pre = mrk[num - 1]
    local mov = (new[1] - pre[1]):Cross(smp.Aim):Length()
    new.Area = mov * (new.Len + pre.Len) / 2; mrk[num] = new
    if(mov >= gnMRK and num < gnPTH) then smp.Need = smp.Need + new.Area
      table.insert(mrk, {pa, pb, na, nb, Len = new.Len, Area = 0}) end
  end
  if(CurTime() >= smp.Next) then
    LaserLib.CutSend(target, smp, LaserLib.CutRatio(target, smp)) end
end

--[[
 * Returns how much of the needed work is done. When continuing an unfinished
 * cut, then the work before is also used while the beam is at the same place
]]
function LaserLib.CutRatio(ent, smp)
  local spd = cvSPEED:GetFloat(); if(spd <= 0) then return 1 end
  local old, wrk, are = ent.meCutWork, smp.Work, smp.Need + smp.Mark[#smp.Mark].Area
  if(old and not smp.Away and (CurTime() - old.Time) < gnRES) then local top, aim = math.huge, smp.Aim
    for idx = 1, #old.Pts - 1 do local sta, dir = old.Pts[idx], old.Pts[idx + 1] - old.Pts[idx]
      local vec = smp.Pos - sta; vec = vec - aim * vec:Dot(aim); dir = dir - aim * dir:Dot(aim)
      local rat = math.Clamp(vec:Dot(dir) / math.max(dir:LengthSqr(), gnEPS), 0, 1)
      top = math.min(top, (vec - dir * rat):Length())
    end; if(top > gnSAM) then smp.Away = true else wrk, are = wrk + old.Work, math.max(are, old.Area) end
  end; return math.min(wrk * spd / math.max(are, 1), 1)
end

--[[
 * Remembers where the beam hits the target. Called on every tick
 * laser  > Entity which owns the beam
 * target > Entity being hit
 * origin > World position where the beam hits
 * direct > World direction of the last beam segment
 * width  > Beam width where the target is hit
 * damage > Beam damage. Bigger damage cuts faster
 * normal > Surface normal where the beam hits
]]
function LaserLib.CutSample(laser, target, origin, direct, ply, width, damage, normal)
  if(not LaserLib.CanCut(target, ply)) then return end
  local set = laser.meCuts or {}; laser.meCuts = set
  local pos = target:WorldToLocal(origin)
  local aim = target:WorldToLocal(origin + direct) - pos; aim:Normalize()
  local smp = set[target]
  if(not smp) then -- Beam enters the target
    set[target] = {Org = pos, Dir = aim, Pos = pos, Aim = aim, Step = 0, Hit = true, Time = CurTime(), Ply = ply, Wid = width, Work = 0, Path = {{pos, aim}}}
  else -- Store the biggest beam movement across its direction
    local mov = pos - smp.Pos; mov = mov - aim * mov:Dot(aim)
    smp.Step = math.max(smp.Step, mov:Length())
    smp.Work = smp.Work + (damage or 0) * math.Clamp(CurTime() - smp.Time, 0, gnOUT)
    local old = smp.Path[#smp.Path][1] -- Remember only when it is moved
    if(#smp.Path < gnPTH and (pos - old):Cross(aim):Length() > gnGAP / 2) then table.insert(smp.Path, {pos, aim}) end
    smp.Pos, smp.Aim, smp.Hit, smp.Time, smp.Ply, smp.Wid = pos, aim, true, CurTime(), ply, width
  end; LaserLib.CutMark(target, set[target], origin, direct, normal)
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
 * Checks whenever the beam has worked long enough to cut the whole section
 * When it is moved too fast the cut is not finished. Moving the beam again at
 * the same place continues it. The bigger the section the more time is needed
 * pts > List of points where the beam was
 * are > Area of the section
]]
function LaserLib.CutFinish(ent, smp, pts, are)
  local spd = cvSPEED:GetFloat(); if(spd <= 0) then return true end
  local old, tim, wrk = ent.meCutWork, CurTime(), smp.Work
  local function Near(set, com) -- Every point must be close to the other path
    for idx = 1, #set do local top = math.huge
      for cnt = 1, #com - 1 do local sta, dir = com[cnt], com[cnt + 1] - com[cnt]
        local rat = math.Clamp((set[idx] - sta):Dot(dir) / math.max(dir:LengthSqr(), gnEPS), 0, 1)
        top = math.min(top, (sta + dir * rat):Distance(set[idx]))
      end; if(top > gnSAM) then return false end
    end; return true
  end
  if(old and (tim - old.Time) < gnRES and math.abs(old.Aim:Dot(smp.Aim)) > gnANG
    and Near(pts, old.Pts) and Near(old.Pts, pts)) then wrk = wrk + old.Work end
  if(wrk * spd >= are) then ent.meCutWork = nil; return true end
  ent.meCutWork = {Pts = pts, Aim = smp.Aim, Work = wrk, Time = tim, Area = are}
  LaserLib.CutSend(ent, smp, math.min(wrk * spd / are, 0.9)); return false
end

--[[
 * Finds the path which the beam has passed through the target
 * Cuts the target only when the beam has worked long enough
 * target > Entity which the beam has just left
 * smp    > Information collected while the beam was on the target
]]
local function CutTarget(target, smp)
  local shp = LaserLib.GetShape(target); if(not shp) then return end
  LaserLib.Log("Cutter: Start %s: Beams %d. Convexes %d with up to %d points", target:GetModel(), #smp.Path, LaserLib.GetShapeInfo(shp))
  local nor, dis, are; table.insert(smp.Path, {smp.Pos, smp.Aim})
  local crv, pts = LaserLib.GetCurve(shp, smp)
  LaserLib.Log("Cutter: Path: Points %d. %s", (pts and #pts or 0), (crv and "Passes trough" or "Stops inside"))
  if(not cvMESH:GetBool()) then crv = nil -- Use only the first and the last beam
    pts = pts and {pts[1], pts[#pts]} or {smp.Org, smp.Pos} end
  if(pts and #pts == 2) then nor, dis = LaserLib.CutFind(shp, smp) end
  if(nor) then crv, are = nil, LaserLib.GetPolygonArea(LaserLib.CutSection(shp, nor, dis))
  elseif(crv) then are = 0; LaserLib.SetCurve(crv)
    for idx = 1, #crv.Set do are = are + LaserLib.GetPolygonArea(LaserLib.CutStrip(shp, crv.Set[idx])) end end
  if(not are) then return end; LaserLib.Log("Cutter: Area %.1f. Work %.1f. Using %s", are, smp.Work, (crv and "path" or "plane"))
  if(LaserLib.CutFinish(target, smp, pts, are)) then
    LaserLib.CutEntity(target, nor, dis, smp.Ply, smp.Wid, crv) end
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
        LaserLib.CutGuard(target, "Cut", CutTarget, target, smp)
      end
    end
  end
end
