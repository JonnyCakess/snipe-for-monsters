-- Roblox mock runtime for the v12 mesh tests (from the v9 WildRenderer test runtime): math types, Instance tree,
-- weld solver, ScaleTo, PivotTo, Clone, MeshPart, BulkMoveTo, GetBoundingBox.
-- minimal Roblox mocks
local V = {}
V.__index = function(t, k)
	if k == "Magnitude" then return math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z) end
	if k == "Unit" then local m = math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z); return Vector3.new(t.X/m,t.Y/m,t.Z/m) end
	return V[k]
end
function V.__add(a,b) return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__mul(a,b) if type(a)=="number" then a,b=b,a end if type(b)=="number" then return Vector3.new(a.X*b,a.Y*b,a.Z*b) end return Vector3.new(a.X*b.X,a.Y*b.Y,a.Z*b.Z) end
function V.__div(a,b) return Vector3.new(a.X/b,a.Y/b,a.Z/b) end
function V.__unm(a) return Vector3.new(-a.X,-a.Y,-a.Z) end
function V.Cross(a,b) return Vector3.new(a.Y*b.Z-a.Z*b.Y, a.Z*b.X-a.X*b.Z, a.X*b.Y-a.Y*b.X) end
function V.Dot(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
function V.Lerp(a,b,t) return a+(b-a)*t end
Vector3 = {new=function(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0,__t="Vector3"},V) end}
Vector3.zero = Vector3.new(0,0,0)
-- CFrame: columns r0 (X), r1 (Y), r2 (Z) as Vector3, p position
local C = {}
local function mkC(p,x,y,z) return setmetatable({p=p,x=x,y=y,z=z,__t="CFrame"},C) end
C.__index = function(t,k)
	if k=="Position" then return t.p end
	if k=="X" then return t.p.X end if k=="Y" then return t.p.Y end if k=="Z" then return t.p.Z end
	if k=="LookVector" then return -t.z end if k=="RightVector" then return t.x end if k=="UpVector" then return t.y end
	return C[k]
end
local function rot(c,v) return c.x*v.X + c.y*v.Y + c.z*v.Z end
C.__mul = function(a,b)
	if getmetatable(b)==V then return a.p + rot(a,b) end
	return mkC(a.p + rot(a,b.p), rot(a,b.x), rot(a,b.y), rot(a,b.z))
end
C.__add = function(a,v) return mkC(a.p+v,a.x,a.y,a.z) end
CFrame = {}
CFrame.new = function(x,y,z) if type(x)=="table" then return mkC(x,Vector3.new(1,0,0),Vector3.new(0,1,0),Vector3.new(0,0,1)) end return mkC(Vector3.new(x or 0,y or 0,z or 0),Vector3.new(1,0,0),Vector3.new(0,1,0),Vector3.new(0,0,1)) end
CFrame.identity = CFrame.new()
CFrame.fromMatrix = function(p,x,y,z) z = z or x:Cross(y).Unit return mkC(p,x,y,z) end
CFrame.lookAt = function(p,t)
	local f = (t-p).Unit
	local x = f:Cross(Vector3.new(0,1,0)).Unit
	local y = x:Cross(f)
	return mkC(p,x,y,-f)
end
CFrame.Angles = function(a,b,c)
	local function rx(t) return mkC(Vector3.zero,Vector3.new(1,0,0),Vector3.new(0,math.cos(t),math.sin(t)),Vector3.new(0,-math.sin(t),math.cos(t))) end
	local function ry(t) return mkC(Vector3.zero,Vector3.new(math.cos(t),0,-math.sin(t)),Vector3.new(0,1,0),Vector3.new(math.sin(t),0,math.cos(t))) end
	local function rz(t) return mkC(Vector3.zero,Vector3.new(math.cos(t),math.sin(t),0),Vector3.new(-math.sin(t),math.cos(t),0),Vector3.new(0,0,1)) end
	return rx(a)*ry(b)*rz(c)
end
do
  local Cm = getmetatable(CFrame.new())
  Cm.Inverse = function(c)
    local x, y, z = c.x, c.y, c.z
    local nx = Vector3.new(x.X, y.X, z.X)
    local ny = Vector3.new(x.Y, y.Y, z.Y)
    local nz = Vector3.new(x.Z, y.Z, z.Z)
    local p = c.p
    local np = -(nx * p.X + ny * p.Y + nz * p.Z)
    return CFrame.fromMatrix(np, nx, ny, nz)
  end
  Cm.ToWorldSpace = function(a, b) return a * b end
  Cm.ToObjectSpace = function(a, b) return a:Inverse() * b end
  Cm.PointToWorldSpace = function(a, v) return a * v end
  Cm.PointToObjectSpace = function(a, v) return a:Inverse() * v end
  Cm.VectorToWorldSpace = function(a, v) return a.x * v.X + a.y * v.Y + a.z * v.Z end
  Cm.VectorToObjectSpace = function(a, v) return Vector3.new(a.x:Dot(v), a.y:Dot(v), a.z:Dot(v)) end
  Cm.Lerp = function(a, b, t) return b end
  local old = Cm.__index
  Cm.__index = function(t, k) if k == "Rotation" then return CFrame.fromMatrix(Vector3.zero, t.x, t.y, t.z) end return old(t, k) end
  local oldadd = Cm.__add
end
local Col = {} Col.__index = Col
function Col.ToHSV(c) local r,g,b=c.R,c.G,c.B local mx,mn=math.max(r,g,b),math.min(r,g,b) local h=0 local d=mx-mn
	if d>0 then if mx==r then h=((g-b)/d)%6 elseif mx==g then h=(b-r)/d+2 else h=(r-g)/d+4 end h=h/6 end
	return h, (mx>0 and d/mx or 0), mx end
function Col.Lerp(a,b,t) return Color3.new(a.R+(b.R-a.R)*t,a.G+(b.G-a.G)*t,a.B+(b.B-a.B)*t) end
Color3 = {new=function(r,g,b) return setmetatable({R=r,G=g,B=b,__t="Color3"},Col) end}
Color3.fromHex = function(h) h=h:gsub("#","") assert(#h==6,"bad hex "..h) return Color3.new(tonumber(h:sub(1,2),16)/255,tonumber(h:sub(3,4),16)/255,tonumber(h:sub(5,6),16)/255) end
Color3.fromRGB = function(r,g,b) return Color3.new(r/255,g/255,b/255) end
Color3.fromHSV = function(h,s,v) local i=math.floor(h*6) local f=h*6-i local p=v*(1-s) local q=v*(1-f*s) local t=v*(1-(1-f)*s) i=i%6
	local r,g,b if i==0 then r,g,b=v,t,p elseif i==1 then r,g,b=q,v,p elseif i==2 then r,g,b=p,v,t elseif i==3 then r,g,b=p,q,v elseif i==4 then r,g,b=t,p,v else r,g,b=v,p,q end return Color3.new(r,g,b) end
local realtypeof = typeof
typeof = function(v) if type(v)=="table" and rawget(v, "__t") then return v.__t end if type(v)=="table" and rawget(v, "_inst") then return "Instance" end return realtypeof(v) end
Enum = setmetatable({}, {__index=function(_,k) return setmetatable({}, {__index=function(_,k2) return k.."."..k2 end}) end})
UDim2 = {new=function(...) return {...} end, fromScale=function(...) return {...} end, fromOffset=function(...) return {...} end}
UDim = {new=function(...) return {...} end}
Vector2 = {new=function(x,y) return {X=x,Y=y} end}
NumberRange = {new=function(...) return {...} end}
NumberSequence = {new=function(...) return {...} end}
NumberSequenceKeypoint = {new=function(...) return {...} end}
ColorSequence = {new=function(...) return {...} end}
ColorSequenceKeypoint = {new=function(...) return {...} end}
task = {wait=function() end, spawn=function(f,...) f(...) end, delay=function() end}
local Sig = {Connect=function(self, f) return {Disconnect=function() end} end}

-- ===== Instances =====
local PARTCLS = {Part=true, WedgePart=true, CornerWedgePart=true, MeshPart=true}
local JOINT = {Weld=true, Motor6D=true}
local I = {}
local function isA(o, c)
  local cn = o.ClassName
  if cn == c or c == "Instance" then return true end
  if c == "BasePart" then return PARTCLS[cn] == true end
  if c == "JointInstance" then return JOINT[cn] == true end
  return false
end
local methods = {}
function methods.IsA(o, c) return isA(o, c) end
function methods.GetChildren(o) local t = {} for _, c in ipairs(o._children) do table.insert(t, c) end return t end
function methods.GetDescendants(o)
  local t = {}
  local function rec(n) for _, c in ipairs(n._children) do table.insert(t, c) rec(c) end end
  rec(o) return t
end
function methods.FindFirstChild(o, n, rec) for _, c in ipairs(if rec then methods.GetDescendants(o) else o._children) do if c._p.Name == n then return c end end return nil end
function methods.WaitForChild(o, n) return methods.FindFirstChild(o, n) end
function methods.FindFirstChildOfClass(o, cn) for _, c in ipairs(o._children) do if c.ClassName == cn then return c end end return nil end
function methods.SetAttribute(o, k, v) o._attr[k] = v end
function methods.GetAttribute(o, k) return o._attr[k] end
function methods.Destroy(o) o.Parent = nil o._destroyed = true end
function methods.IsDescendantOf(o, a) local n = o._parent while n do if n == a then return true end n = n._parent end return false end
-- BasePart pivot
function methods.GetPivot(o)
  if o.ClassName == "Model" then
    local pp = o._p.PrimaryPart
    if pp then return pp._p.CFrame * (pp._p.PivotOffset or CFrame.new()) end
    return o._p.WorldPivot or CFrame.new()
  end
  return o._p.CFrame * (o._p.PivotOffset or CFrame.new())
end
function methods.PivotTo(o, cf)
  if o.ClassName == "Model" then
    local delta = cf * methods.GetPivot(o):Inverse()
    for _, d in ipairs(methods.GetDescendants(o)) do
      if isA(d, "BasePart") then d._p.CFrame = delta * d._p.CFrame end
    end
    if not o._p.PrimaryPart and o._p.WorldPivot then o._p.WorldPivot = delta * o._p.WorldPivot end
  else
    o.CFrame = cf * (o._p.PivotOffset or CFrame.new()):Inverse()
  end
end
function methods.GetScale(o) return o._scale or 1 end
function methods.ScaleTo(o, s)
  local k = s / (o._scale or 1)
  o._scale = s
  local pv = methods.GetPivot(o)
  for _, d in ipairs(methods.GetDescendants(o)) do
    if isA(d, "BasePart") then
      local rel = pv:Inverse() * d._p.CFrame
      d._p.CFrame = pv * (CFrame.new(rel.p * k) * rel.Rotation)
      d._p.Size = d._p.Size * k
      if d._p.PivotOffset then local po = d._p.PivotOffset d._p.PivotOffset = CFrame.new(po.p * k) * po.Rotation end
    elseif isA(d, "JointInstance") then
      local c0, c1 = d._p.C0 or CFrame.new(), d._p.C1 or CFrame.new()
      d._p.C0 = CFrame.new(c0.p * k) * c0.Rotation
      d._p.C1 = CFrame.new(c1.p * k) * c1.Rotation
    elseif d.ClassName == "WeldConstraint" then
      if d._off then d._off = CFrame.new(d._off.p * k) * d._off.Rotation end
    end
  end
end
function methods.GetBoundingBoxMinMax(o, visibleOnly)
  local mn = Vector3.new(1e9, 1e9, 1e9) local mx = Vector3.new(-1e9, -1e9, -1e9)
  for _, d in ipairs(methods.GetDescendants(o)) do
    if isA(d, "BasePart") and (not visibleOnly or (d._p.Transparency or 0) < 0.99) then
      local cf, s = d._p.CFrame, d._p.Size
      for _, sx in ipairs({-1,1}) do for _, sy in ipairs({-1,1}) do for _, sz in ipairs({-1,1}) do
        local w = cf * Vector3.new(sx*s.X/2, sy*s.Y/2, sz*s.Z/2)
        mn = Vector3.new(math.min(mn.X,w.X), math.min(mn.Y,w.Y), math.min(mn.Z,w.Z))
        mx = Vector3.new(math.max(mx.X,w.X), math.max(mx.Y,w.Y), math.max(mx.Z,w.Z))
      end end end
    end
  end
  return mn, mx
end
function methods.GetExtentsSize(o)
  local mn, mx = methods.GetBoundingBoxMinMax(o, false)
  -- real GetExtentsSize is in the pivot (primary part) frame; models are only queried at identity rotation
  return mx - mn
end

local function inWorkspace(o) local n = o while n do if n == workspace then return true end n = n._parent end return false end
WC_MODE = "creation" -- "creation": WeldConstraint offset recorded at creation; "activate": re-recorded when entering workspace
local function recordWC(o)
  local a, b = o._p.Part0, o._p.Part1
  if a and b and a._p.CFrame and b._p.CFrame then o._off = a._p.CFrame:Inverse() * b._p.CFrame end
end

I.__index = function(o, k)
  if k == "Parent" then return o._parent end
  if k == "Position" and o._p.CFrame then return o._p.CFrame.p end
  if k == "Orientation" then return nil end
  local v = o._p[k]
  if v ~= nil then return v end
  if methods[k] then return methods[k] end
  return nil
end
I.__newindex = function(o, k, v)
  if k == "Parent" then
    local old = o._parent
    if old then for i, c in ipairs(old._children) do if c == o then table.remove(old._children, i) break end end end
    local wasIn = old and inWorkspace(old)
    o._parent = v
    if v then table.insert(v._children, o) end
    if WC_MODE == "activate" and v and inWorkspace(v) and not wasIn then
      for _, d in ipairs(methods.GetDescendants(o)) do if d.ClassName == "WeldConstraint" then recordWC(d) end end
      if o.ClassName == "WeldConstraint" then recordWC(o) end
    end
    if v and inWorkspace(v) then SOLVE_FROM(o) end
    return
  end
  if k == "CFrame" and o._p.CFrame ~= nil and inWorkspace(o) then
    o._p.CFrame = v
    SOLVE_FROM(o) -- moving a part in workspace drags its welded assembly (anchored root)
    return
  end
  o._p[k] = v
  if (k == "C0" or k == "C1") and JOINT[o.ClassName] and inWorkspace(o) then SOLVE_FROM(o) end
  if (k == "Part1" or k == "Part0") and o.ClassName == "WeldConstraint" then recordWC(o) end
end
local JOINTS = {} -- all joint instances
Instance = {new = function(cn)
  local o = setmetatable({ClassName = cn, _p = {Name = cn}, _children = {}, _attr = {}, _inst = true}, I)
  if PARTCLS[cn] then o._p.CFrame = CFrame.new() o._p.Size = Vector3.new(4,1,2) o._p.Transparency = 0 o._p.PivotOffset = CFrame.new() o._p.Anchored = false end
  if JOINT[cn] then o._p.C0 = CFrame.new() o._p.C1 = CFrame.new() end
  if JOINT[cn] or cn == "WeldConstraint" then table.insert(JOINTS, o) end
  return o
end}
-- C0 assignment while in workspace re-solves (renderer animates welds)
-- simple solver: rebuild the assembly containing part p, starting from the anchored part(s)
function SOLVE_FROM(o)
  -- find the model root: walk up to topmost Model
  local m = o
  while m._parent and m._parent ~= workspace and m._parent.ClassName ~= "Folder" do m = m._parent end
  local parts = {}
  if isA(m, "BasePart") then parts = {m} end
  for _, d in ipairs(methods.GetDescendants(m)) do if isA(d, "BasePart") then table.insert(parts, d) end end
  local set = {} for _, p in ipairs(parts) do set[p] = true end
  local adj = {}
  for _, j in ipairs(JOINTS) do
    if j._parent and not j._destroyed and set[j._p.Part0 or false] and set[j._p.Part1 or false] and inWorkspace(j) then
      local a, b = j._p.Part0, j._p.Part1
      adj[a] = adj[a] or {} adj[b] = adj[b] or {}
      table.insert(adj[a], {j, b, true}) table.insert(adj[b], {j, a, false})
    end
  end
  local done = {}
  local queue = {}
  for _, p in ipairs(parts) do if p._p.Anchored then done[p] = true table.insert(queue, p) end end
  local qi = 1
  while qi <= #queue do
    local a = queue[qi] qi += 1
    for _, e in ipairs(adj[a] or {}) do
      local j, b, fwd = e[1], e[2], e[3]
      if not done[b] then
        local rel
        if j.ClassName == "WeldConstraint" then rel = j._off or CFrame.new() else rel = j._p.C0 * j._p.C1:Inverse() end
        if fwd then b._p.CFrame = a._p.CFrame * rel else b._p.CFrame = a._p.CFrame * rel:Inverse() end
        done[b] = true table.insert(queue, b)
      end
    end
  end
end

-- ===== v12 extensions =====
I.__tostring = function(o) return tostring(o._p.Name) end
function methods.GetFullName(o) local t = {} local n = o while n do table.insert(t, 1, tostring(n._p.Name)) n = n._parent end return table.concat(t, ".") end
function methods.FindFirstChildWhichIsA(o, c, rec)
  local list = if rec then methods.GetDescendants(o) else o._children
  for _, d in ipairs(list) do if isA(d, c) then return d end end
  return nil
end
function methods.GetBoundingBox(o)
  local mn, mx = methods.GetBoundingBoxMinMax(o, false)
  return CFrame.new((mn + mx) * 0.5), mx - mn
end
function methods.Clone(o)
  local map = {}
  local function cl(src, parent)
    local c = Instance.new(src.ClassName)
    for k, v in pairs(src._p) do c._p[k] = v end
    for k, v in pairs(src._attr) do c._attr[k] = v end
    c._scale = src._scale
    c._off = src._off
    map[src] = c
    for _, ch in ipairs(src._children) do cl(ch, c) end
    if parent then c.Parent = parent end
    return c
  end
  local root = cl(o, nil)
  for src, c in pairs(map) do
    for k, v in pairs(c._p) do
      if type(v) == "table" and rawget(v, "_inst") and map[v] then c._p[k] = map[v] end
    end
  end
  return root
end
local function mk(cn, name) local o = Instance.new(cn) o._p.Name = name return o end
game = mk("DataModel", "game")
workspace = mk("Workspace", "Workspace")
workspace.Parent = game
SERVER_TIME = 0
workspace._p.GetServerTimeNow = function() return SERVER_TIME end
local RR = {} RR.__index = RR
function RR.NextNumber(r,a,b) r.s = (r.s*1103515245+12345)%2147483648 local u=r.s/2147483648 if a then return a+u*(b-a) end return u end
function RR.NextInteger(r,a,b) return a + math.floor(r:NextNumber()*(b-a+1)) end
Random = {new=function(s) return setmetatable({s=(s or 1)%2147483648},RR) end}
warn = function(...) print("WARN", ...) end
