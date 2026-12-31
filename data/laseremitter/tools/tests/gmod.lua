--[[
 * Minimal Garry's Mod environment for running the addon outside of the game
 * Only what the tested functions need is present. Everything else does nothing
 * Every entity is an oriented box, which is enough for tracing a laser beam
]]
local M = {Ents = {}, Class = {}} -- Created entities and loaded classes
local type = type -- The original one. The game has its own types

---------------- VECTOR ----------------
local V = {}; V.__index = V
local gF = require("ffi").new("float[1]") -- The game stores vectors and angles in single precision
local function flt(n) gF[0] = n; return tonumber(gF[0]) end
local function isv(v) return getmetatable(v) == V end
function Vector(x, y, z)
  if(isv(x)) then x, y, z = x.x, x.y, x.z end
  return setmetatable({x = flt(x or 0), y = flt(y or 0), z = flt(z or 0)}, V)
end
V.__add = function(a, b) return Vector(a.x + b.x, a.y + b.y, a.z + b.z) end
V.__sub = function(a, b) return Vector(a.x - b.x, a.y - b.y, a.z - b.z) end
V.__unm = function(a) return Vector(-a.x, -a.y, -a.z) end
V.__mul = function(a, b) if(not isv(a)) then a, b = b, a end
  return Vector(a.x * b, a.y * b, a.z * b) end
V.__div = function(a, n) return Vector(a.x / n, a.y / n, a.z / n) end
V.__eq = function(a, b) return a.x == b.x and a.y == b.y and a.z == b.z end
function V:Unpack() return self.x, self.y, self.z end
function V:SetUnpacked(x, y, z) self.x, self.y, self.z = flt(x), flt(y), flt(z) end
function V:Set(b) self:SetUnpacked(b.x, b.y, b.z) end
function V:Add(b) self:Set(self + b) end
function V:Sub(b) self:Set(self - b) end
function V:Mul(n) self:Set(self * n) end
function V:Div(n) self:Set(self / n) end
function V:Negate() self:Mul(-1) end
function V:Zero() self:Mul(0) end
function V:Dot(b) return self.x * b.x + self.y * b.y + self.z * b.z end
function V:Cross(b) return Vector(self.y * b.z - self.z * b.y,
  self.z * b.x - self.x * b.z, self.x * b.y - self.y * b.x) end
function V:LengthSqr() return self:Dot(self) end
function V:Length() return math.sqrt(self:LengthSqr()) end
function V:DistToSqr(b) return (self - b):LengthSqr() end
function V:Distance(b) return (self - b):Length() end
function V:Normalize() local n = self:Length(); self:Mul(n > 0 and 1 / n or 0); return n end
function V:GetNormalized() local v = Vector(self); v:Normalize(); return v end

---------------- ANGLE ----------------
local A = {}; A.__index = A
local function isa(a) return getmetatable(a) == A end
function Angle(p, y, r)
  if(isa(p)) then p, y, r = p.p, p.y, p.r end
  return setmetatable({p = flt(p or 0), y = flt(y or 0), r = flt(r or 0)}, A)
end
local function basis(a)
  local p, y, r = math.rad(a.p), math.rad(a.y), math.rad(a.r)
  local sp, cp, sy, cy = math.sin(p), math.cos(p), math.sin(y), math.cos(y)
  local sr, cr = math.sin(r), math.cos(r)
  return Vector(cp * cy, cp * sy, -sp),
         Vector(-sr * sp * cy + cr * sy, -sr * sp * sy - cr * cy, -sr * cp),
         Vector(cr * sp * cy + sr * sy, cr * sp * sy - sr * cy, cr * cp)
end
local function euler(f, g, u) -- Forward, right and up
  local n = math.sqrt(f.x * f.x + f.y * f.y)
  if(n > 1e-9) then
    return math.deg(math.atan2(-f.z, n)), math.deg(math.atan2(f.y, f.x)), math.deg(math.atan2(-g.z, u.z))
  end; return math.deg(math.atan2(-f.z, n)), math.deg(math.atan2(g.x, -g.y)), 0
end
function A:Forward() return (basis(self)) end
function A:Right() return (select(2, basis(self))) end
function A:Up() return (select(3, basis(self))) end
function A:Unpack() return self.p, self.y, self.r end
function A:SetUnpacked(p, y, r) self.p, self.y, self.r = flt(p), flt(y), flt(r) end
function A:Set(b) self:SetUnpacked(b.p, b.y, b.r) end
function A:Zero() self:SetUnpacked(0, 0, 0) end
local function turn(v, k, d) local c, s = math.cos(math.rad(d)), math.sin(math.rad(d))
  return v * c + k:Cross(v) * s + k * (k:Dot(v) * (1 - c)) end
function A:RotateAroundAxis(k, d) local f, g, u = basis(self)
  self:SetUnpacked(euler(turn(f, k, d), turn(g, k, d), turn(u, k, d))) end
function V:AngleEx(up) local f = self:GetNormalized()
  local g = f:Cross(up); if(g:Length() < 1e-9) then
    g = f:Cross(math.abs(f.z) < 0.9 and Vector(0, 0, 1) or Vector(-1, 0, 0)) end
  g:Normalize(); return Angle(euler(f, g, g:Cross(f))) end
function V:Angle() if(self:Length() == 0) then return Angle() end
  return self:AngleEx(Vector(0, 0, 1)) end
function V:Rotate(a) local f, g, u = basis(a); self:Set(f * self.x - g * self.y + u * self.z) end

function V:IsZero() return self.x == 0 and self.y == 0 and self.z == 0 end
function V:WithinAABox(a, b) for _, k in ipairs({"x", "y", "z"}) do
  if(self[k] < math.min(a[k], b[k]) or self[k] > math.max(a[k], b[k])) then return false end end; return true end
function A:Normalize() for _, k in ipairs({"p", "y", "r"}) do self[k] = (self[k] + 180) % 360 - 180 end end

---------------- ENUMERATORS ----------------
for k, v in pairs({
  CONTENTS_EMPTY = 0, CONTENTS_SOLID = 1, CONTENTS_WINDOW = 2, CONTENTS_SLIME = 16, CONTENTS_WATER = 32,
  CONTENTS_TRANSLUCENT = 268435456, MASK_ALL = 4294967295, MASK_SOLID_BRUSHONLY = 16395, MASK_SOLID = 33570827, SURF_WARP = 8, SURF_TRANS = 16,
  MAT_SNOW = 74, MAT_SLOSH = 83, MAT_GRATE = 71, MAT_CLIP = 73, MAT_METAL = 77, MAT_VENT = 86, MAT_GLASS = 89,
  MAT_WARPSHIELD = 90, MAT_WOOD = 87, FCVAR_ARCHIVE = 128, FCVAR_NOTIFY = 256, FCVAR_PRINTABLEONLY = 1024,
  FCVAR_REPLICATED = 8192, COLLISION_GROUP_NONE = 0, SOLID_VPHYSICS = 6, MOVETYPE_VPHYSICS = 6, DMG_ENERGYBEAM = 1024,
  DMG_DISSOLVE = 67108864, RENDERGROUP_OPAQUE = 7, RENDERGROUP_BOTH = 9, IN_USE = 32, IN_DUCK = 4, IN_SPEED = 131072, TEXT_ALIGN_CENTER = 1,
}) do _G[k] = v end

---------------- TYPES ----------------
local function none() end
local function istype(s) return function(v) return type(v) == s end end
isbool, isnumber, isstring, isfunction = istype("boolean"), istype("number"), istype("string"), istype("function")
isvector, isangle = isv, isa
local E = {} -- Entity
function isentity(v) return type(v) == "table" and rawget(v, "__entity") == true end
function istable(v) return type(v) == "table" and not (isv(v) or isa(v) or isentity(v)) end
function _G.type(v) return isv(v) and "Vector" or isa(v) and "Angle" or isentity(v) and "Entity" or type(v) end
function tobool(v) return not (v == nil or v == false or v == 0 or v == "0" or v == "false") end
function IsValid(v) return (v ~= nil and v ~= false and v.IsValid ~= nil and v:IsValid()) end
function Color(r, g, b, a) return {r = r, g = g, b = b, a = a or 255} end
function HSVToColor(h, s, v) local function f(n) local k = (n + h / 60) % 6
  return 255 * (v - v * s * math.max(0, math.min(k, 4 - k, 1))) end; return Color(f(5), f(3), f(1)) end
function ColorToHSV(c) local x, n = math.max(c.r, c.g, c.b), math.min(c.r, c.g, c.b); local d, h = x - n, 0
  if(d > 0) then if(x == c.r) then h = ((c.g - c.b) / d) % 6 elseif(x == c.g) then h = (c.b - c.r) / d + 2
    else h = (c.r - c.g) / d + 4 end end; return h * 60, (x > 0 and d / x or 0), x / 255 end
function ErrorNoHaltWithStack(s) error(tostring(s), 0) end -- The game continues, but the test must fail
function IsUselessModel() return false end
function Sound(s) return s end
function Model(s) return s end
local nTime = 1; function CurTime() return nTime end
function M.Wait(n) nTime = nTime + n end
SysTime = os.clock

---------------- EXTENSIONS ----------------
function string.Trim(s) return s:match("^%s*(.-)%s*$") end
function string.Explode(p, s) local r = {}; for v in (s..p):gmatch("(.-)"..p:gsub("%p", "%%%0")) do table.insert(r, v) end; return r end
function table.Empty(t) for k in pairs(t) do t[k] = nil end end
function table.IsEmpty(t) return next(t) == nil end
function table.GetKeys(t) local r = {}; for k in pairs(t) do table.insert(r, k) end; return r end
function table.Merge(a, b) for k, v in pairs(b) do
  if(istable(v) and istable(a[k])) then table.Merge(a[k], v) else a[k] = v end end; return a end
function table.Copy(t) local r = setmetatable({}, getmetatable(t)); for k, v in pairs(t) do
  r[k] = (isv(v) and Vector(v)) or (isa(v) and Angle(v)) or (istable(v) and table.Copy(v)) or v end; return r end
function math.Clamp(x, a, b) return math.max(a, math.min(b, x)) end
function math.Remap(x, a, b, c, d) return c + (d - c) * (x - a) / (b - a) end
function math.Round(x, d) local m = 10 ^ (d or 0); return math.floor(x * m + 0.5) / m end

---------------- CONSOLE ----------------
local tVar = {}
function CreateConVar(n, d) local o = {}; tVar[n] = tVar[n] or o; o = tVar[n]; o.v = tostring(d)
  function o:GetString() return o.v end
  function o:GetFloat() return tonumber(o.v) or 0 end
  function o:GetInt() return math.floor(o:GetFloat()) end
  function o:GetBool() return o:GetFloat() ~= 0 end
  function o:GetName() return n end
  function o:GetDefault() return tostring(d) end
  function o:SetString(s) o.v = tostring(s) end
  return o end
function GetConVar(n) return tVar[n] end

---------------- ENTITY ----------------
local tSize = 23.725 -- Size of `models/hunter/blocks/cube05x05x05.mdl`
E.IsValid = function(s) return M.Ents[s.__id] == s end
E.EntIndex = function(s) return s.__id end
E.GetClass = function(s) return s.__class end
E.GetTable = function(s) return s end
E.GetPos = function(s) return Vector(s.__pos) end
E.SetPos = function(s, v) s.__pos = Vector(v) end
E.GetAngles = function(s) return Angle(s.__ang) end
E.SetAngles = function(s, a) s.__ang = Angle(a) end
E.GetForward = function(s) return s.__ang:Forward() end
E.GetModel = function(s) return s.__model end
E.SetModel = function(s, m) s.__model = m end
E.GetMaterial = function(s) return s.__mat or "" end
E.SetMaterial = function(s, m) s.__mat = m end
E.GetMaterials = function(s) return {s.__model} end
E.OBBMins = function(s) return Vector(s.__min or Vector(-tSize / 2, -tSize / 2, -tSize / 2)) end
E.OBBMaxs = function(s) return Vector(s.__max or Vector(tSize / 2, tSize / 2, tSize / 2)) end
E.SetCollisionBounds = function(s, a, b) s.__min, s.__max = Vector(a), Vector(b) end
-- Physics object. Only the shape and the values being copied are present
local function physics(e, t, m) local o, v = {}, {mass = 10, motion = true, vel = Vector(), ang = Vector()}
  local mn, mx = Vector(math.huge, math.huge, math.huge), Vector(-math.huge, -math.huge, -math.huge)
  for _, c in ipairs(t) do for _, p in ipairs(c) do for _, k in ipairs({"x", "y", "z"}) do
    mn[k], mx[k] = math.min(mn[k], p[k]), math.max(mx[k], p[k]) end end end; local d = mx - mn
  o.IsValid = function() return e.__phys == o end
  o.GetVolume = function() return d.x * d.y * d.z end -- Correct only for boxes
  o.GetMaterial = function() return m or "wood" end
  o.GetMeshConvexes = function() local r = {}; for i, c in ipairs(t) do r[i] = {}
    for _, p in ipairs(c) do table.insert(r[i], {pos = Vector(p)}) end end; return r end
  for k, n in pairs({Mass = "mass", Velocity = "vel"}) do
    o["Get"..k] = function() return v[n] end; o["Set"..k] = function(_, x) v[n] = x end end
  o.GetAngleVelocity = function() return v.ang end; o.AddAngleVelocity = function(_, x) v.ang = v.ang + x end
  o.IsMotionEnabled = function() return v.motion end; o.EnableMotion = function(_, b) v.motion = b end
  o.Wake, o.ApplyForceCenter, o.ApplyForceOffset = none, none, none
  return o end
E.PhysicsInit = function(s) local c, h = {}, tSize / 2
  for i = 0, 7 do c[i + 1] = Vector(i % 2 < 1 and -h or h, math.floor(i / 2) % 2 < 1 and -h or h, i < 4 and -h or h) end
  s.__phys = physics(s, {c}) end
E.PhysicsInitMultiConvex = function(s, t, m) s.__phys = physics(s, t, m); return true end
E.GetColor = function() return Color(255, 255, 255) end
E.GetSkin, E.GetRenderMode, E.GetCollisionGroup = function() return 0 end, function() return 0 end, function() return 0 end
E.NetworkVar = function(s, _, _, k) s["__"..k] = ""
  s["Get"..k] = function(o) return o["__"..k] end; s["Set"..k] = function(o, v) o["__"..k] = v end end
E.SetLightingOriginEntity = function() end
E.OBBCenter = function() return Vector() end
E.BoundingRadius = function() return tSize * math.sqrt(3) / 2 end
E.LocalToWorld = function(s, v) local r = Vector(v); r:Rotate(s.__ang); r:Add(s.__pos); return r end
E.WorldToLocal = function(s, v) local d, f, g, u = v - s.__pos, basis(s.__ang)
  return Vector(d:Dot(f), -d:Dot(g), d:Dot(u)) end
E.GetCreator, E.GetOwner, E.DeleteOnRemove, E.DontDeleteOnRemove = none, none, none, none
E.GetPhysicsObject = function(s) return s.__phys end
E.Health, E.TakeDamageInfo, E.IsOnFire = function() return 100 end, none, function() return false end
E.Spawn = function(s) if(s.Initialize) then s:Initialize() else s:PhysicsInit() end end
E.Remove = function(s) M.Ents[s.__id] = nil end
for _, n in ipairs({"IsPlayer", "IsNPC", "IsWorld", "IsWeapon", "IsVehicle", "IsWidget", "IsRagdoll", "IsDormant"}) do
  E[n] = function() return false end end
for _, n in ipairs({"SetSolid", "SetMoveType", "EnableCustomCollisions", "SetSkin", "SetRenderMode", "NextThink", "EmitSound", "SetColor", "SetCreator",
  "SetNWVector", "SetNWFloat", "SetNWBool", "SetNWInt", "SetNWEntity", "Activate", "PhysWake", "SetCollisionGroup",
  "SetNotSolid", "CallOnRemove", "DrawModel", "DrawShadow"}) do E[n] = none end
for _, n in ipairs({"Vector", "Float", "Bool", "Int", "Entity"}) do -- Always return the default
  E["GetNW"..n] = function(_, _, d) return d end end
-- Replacements for the `wrapper` sub-module. The wire inputs are written in `WireIn`
for _, n in ipairs({"Vector", "VectorColor", "Bool", "Float", "Int", "FloatCombo", "IntCombo", "StringCombo",
  "StringGeneric"}) do E["EditableSet"..n] = function(s, k)
  local d = 0; if(n == "Bool") then d = false elseif(n:find("Vector")) then d = Vector() elseif(n:find("String")) then d = "" end
  s["__"..k] = d -- Every type has its own empty value
  s["Get"..k] = function(o) local v = o["__"..k]; return isv(v) and Vector(v) or v end
  s["Set"..k] = function(o, v) if(n == "Bool") then v = tobool(v) elseif(n:find("String")) then v = tostring(v)
    elseif(not n:find("Vector")) then v = tonumber(v) or 0 else v = Vector(v) end; o["__"..k] = v end
  return s end end
E.EditableSetRead, E.EditableRemoveOrder = none, none
E.WireRead = function(s, k) return s.WireIn[k] end
E.WireWrite = function(s, k, v) s.WireOut[k] = v; return s end
E.WireIsConnected = function(s, k) return s.WireIn[k] ~= nil end
E.WireCreateInputs = function(s) return s end
E.WireCreateOutputs = function(s) return s end

function M.Load(sClass) -- Load a scripted entity class from the repository
  if(M.Class[sClass]) then return M.Class[sClass] end
  local t = {Folder = "entities/"..sClass}; local sD = "lua/entities/"..sClass.."/"
  local sOld, fOld = ENT, include; ENT = t
  include = function(n) if(not n:find("wrapper/", 1, true)) then
    assert(loadstring(M.Read(sD..n), "@"..sD..n))() end end
  local bS, vE = pcall(include, SERVER and "init.lua" or "cl_init.lua"); ENT, include = sOld, fOld
  if(not bS) then error(vE, 0) end; M.Class[sClass] = t
  if(t.Base and t.Base:find("^gmod_laser")) then setmetatable(t, {__index = M.Load(t.Base)}) end
  return t
end
local nID = 0
ents = {
  Create = function(sClass) nID = nID + 1
    local tC = (sClass:find("^gmod_laser") and M.Load(sClass) or {})
    local o = {__entity = true, __id = nID, __class = sClass, __pos = Vector(), __ang = Angle(),
      WireIn = {}, WireOut = {}}
    setmetatable(o, {__index = function(_, k) local v = tC[k]; if(v == nil) then v = E[k] end; return v end})
    M.Ents[nID] = o; if(o.SetupDataTables) then o:SetupDataTables() end; return o end,
  GetByIndex = function(i) return M.Ents[i] end,
  FindByClass = function(c) local r = {}
    for _, e in pairs(M.Ents) do if(e:GetClass() == c) then table.insert(r, e) end end; return r end
}
scripted_ents = {GetStored = function(s) return {t = M.Load(s)} end}

---------------- TRACES ----------------
-- Intersects a box expanded with the hull size. Returns enter and exit distance and the enter normal
local function box(o, d, p, a, mn, mx, h)
  local f, g, u = basis(a); local r, t0, t1, n = o - p, -math.huge, math.huge, nil
  for _, q in ipairs({{f, "x", 1}, {g, "y", -1}, {u, "z", 1}}) do
    local e = (math.abs(q[1].x) + math.abs(q[1].y) + math.abs(q[1].z)) * (h or 0)
    local ro, rd, lo, hi = r:Dot(q[1]) * q[3], d:Dot(q[1]) * q[3], mn[q[2]] - e, mx[q[2]] + e
    if(math.abs(rd) < 1e-9) then if(ro < lo or ro > hi) then return nil end else
      local ta, tb, s = (lo - ro) / rd, (hi - ro) / rd, -1
      if(ta > tb) then ta, tb, s = tb, ta, 1 end
      if(ta > t0) then t0, n = ta, q[1] * (s * q[3]) end; t1 = math.min(t1, tb) end
  end; if(t0 > t1) then return nil end; return t0, t1, n
end
local function pass(e, f) -- Checks whether the trace must hit the entity
  if(f == nil) then return true elseif(type(f) == "function") then return tobool(f(e)) end
  if(isentity(f)) then return e ~= f end
  for _, v in pairs(f) do if(v == e) then return false end end; return true end
local function trace(t, h)
  local o, r = t.output or {}, t.endpos - t.start; local l = r:Length(); local d = r:GetNormalized()
  local best, ent, nor, sol = l, nil, Vector(), false
  for _, e in pairs(M.Ents) do if(pass(e, t.filter)) then
    local a, b, n = box(t.start, d, e.__pos, e.__ang, e:OBBMins(), e:OBBMaxs(), h)
    if(a and b > 0.01 and a < best) then -- The box behind the start is ignored
      best, ent, sol = math.max(a, 0), e, a < -0.01; nor = (sol and Vector() or n) end
  end end
  o.Entity, o.Hit, o.HitNonWorld, o.HitWorld = ent or NULL, ent ~= nil, ent ~= nil, false
  o.Fraction, o.FractionLeftSolid = (l > 0 and best / l or 1), 0
  o.StartPos, o.Normal, o.HitNormal, o.HitPos = Vector(t.start), d, Vector(nor), t.start + d * best
  o.StartSolid, o.AllSolid, o.Contents = sol, false, (ent and CONTENTS_SOLID or CONTENTS_EMPTY)
  o.HitTexture, o.MatType, o.SurfaceFlags, o.SurfaceProps = "**studio**", MAT_WOOD, 0, 0
  o.HitSky, o.HitNoDraw, o.HitBox, o.HitGroup, o.PhysicsBone, o.DispFlags = false, false, 0, 0, 0, 0
  return o
end
NULL = {IsValid = function() return false end}
system = {IsLinux = function() return true end, IsWindows = function() return false end}
util = {
  TraceLine = function(t) return trace(t, 0) end,
  TraceHull = function(t) return trace(t, t.maxs.x) end,
  PointContents = function() return CONTENTS_EMPTY end,
  GetSurfaceData = function(i) if(i == 1) then return {name = "flesh", material = MAT_FLESH} end; return {name = "wood", material = MAT_WOOD} end,
  GetSurfaceIndex = function(n) return (n == "flesh") and 1 or 0 end,
  IntersectRayWithOBB = function(o, r, p, a, mn, mx) local d, l = r:GetNormalized(), r:Length()
    local t0, t1, n = box(o, d, p, a, mn, mx); if(not t0 or t1 < 0 or t0 > l) then return nil end
    return o + d * math.max(t0, 0), n or Vector(), math.max(t0, 0) / l end,
  IntersectRayWithPlane = function(o, d, p, n) local c = d:Dot(n); if(math.abs(c) < 1e-9) then return nil end
    local t = (p - o):Dot(n) / c; if(t < 0) then return nil end; return o + d * t end,
  AddNetworkString = none, Effect = none, IsInWorld = function() return true end
}

---------------- EVERYTHING ELSE ----------------
for _, n in ipairs({"game", "draw", "vgui", "undo", "timer", "render", "surface", "construct", "constraint", "duplicator",
  "hook", "net", "resource", "killicon", "numpad", "cvars", "concommand", "language", "cleanup", "sound", "file"}) do
  _G[n] = setmetatable({}, {__index = function() return none end}) end
local oWorld = setmetatable({__id = 0, __class = "worldspawn", __pos = Vector(), __ang = Angle()}, {__index = E})
oWorld.IsWorld, oWorld.IsValid = function() return true end, function() return false end
game.GetWorld = function() return oWorld end
-- Constraints only store their data. Names and arguments are the same as in the game
duplicator.ConstraintType = {}
for n, a in pairs({Weld = "Ent1 Ent2 Bone1 Bone2 forcelimit nocollide deleteonbreak", NoCollide = "Ent1 Ent2 Bone1 Bone2 disableOnRemove",
  Rope = "Ent1 Ent2 Bone1 Bone2 LPos1 LPos2 length addlength forcelimit width material rigid color",
  Axis = "Ent1 Ent2 Bone1 Bone2 LPos1 LPos2 forcelimit torquelimit friction nocollide LocalAxis DontAddTable",
  Ballsocket = "Ent1 Ent2 Bone1 Bone2 LPos forcelimit torquelimit nocollide"}) do
  local tA = {}; for k in a:gmatch("%S+") do table.insert(tA, k) end
  constraint[n] = function(...) local c, v = ents.Create("phys_constraint"), {...}; c.__con = {Type = n}
    for i, k in ipairs(tA) do c.__con[k] = v[i] end
    if(n == "Axis" and not c.__con.LocalAxis) then
      c.__con.LocalAxis = c.__con.Ent1:WorldToLocal(c.__con.Ent2:LocalToWorld(c.__con.LPos2)) end
    for _, e in ipairs(c.__con.Ent1 == c.__con.Ent2 and {c.__con.Ent1} or {c.__con.Ent1, c.__con.Ent2}) do
      e.Constraints = e.Constraints or {}; table.insert(e.Constraints, c) end; return c end
  duplicator.ConstraintType[n] = {Func = constraint[n], Args = tA}
end
constraint.GetTable = function(e) local r = {}; for _, c in ipairs(e.Constraints or {}) do local t = {Constraint = c}
  for k, v in pairs(c.__con) do t[k] = v end; table.insert(r, t) end; return r end
local tFile = {} -- Files are kept in the memory
file.Append = function(n, s) tFile[n] = (tFile[n] or "")..s end
file.Read = function(n) return tFile[n] end
for _, n in ipairs({"include", "AddCSLuaFile", "DamageInfo", "EffectData"}) do _G[n] = none end
local tList = {}
list = {Set = function(n, k, v) tList[n] = tList[n] or {}; tList[n][k] = v end,
  GetForEdit = function(n) tList[n] = tList[n] or {}; return tList[n] end,
  Get = function(n) return table.Copy(tList[n] or {}) end}
bit = require("bit")
return M
