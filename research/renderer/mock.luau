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
typeof = function(v) if type(v)=="table" and v.__t then return v.__t end if type(v)=="table" and v.ClassName then return "Instance" end return realtypeof(v) end
Enum = setmetatable({}, {__index=function(_,k) return setmetatable({}, {__index=function(_,k2) return k.."."..k2 end}) end})
UDim2 = {new=function(...) return {...} end, fromScale=function(...) return {...} end, fromOffset=function(...) return {...} end}
UDim = {new=function(...) return {...} end}
NumberSequenceKeypoint = {new=function(t,v) return {Time=t,Value=v} end}
NumberSequence = {new=function(kp) assert(#kp<=20,"NumberSequence >20 kps: "..#kp) for i=2,#kp do assert(kp[i].Time>=kp[i-1].Time,"kp order") end return {kp=kp} end}
COUNTS = {parts=0, byFolder={}, all={}, gui=0}
local Inst = {}
Inst.__index = function(t,k) if Inst[k] then return Inst[k] end local pr = rawget(t,"_props") if k=="Position" and pr.Position == nil and pr.CFrame then return pr.CFrame.p end return pr[k] end
Inst.__newindex = function(t,k,v)
	if k=="Parent" then rawset(t,"_parent",v) end
	rawget(t,"_props")[k]=v
end
function Inst.SetAttribute(t,k,v) local a = rawget(t,"_attrs") if not a then a = {} rawset(t,"_attrs",a) end a[k] = v end
function Inst.GetAttribute(t,k) local a = rawget(t,"_attrs") return a and a[k] end
function Inst.Destroy() end
function Inst.FindFirstChild() return nil end
local PARTS = {Part=true,WedgePart=true,CornerWedgePart=true,SpawnLocation=true}
Instance = {new=function(cn)
	local o = setmetatable({ClassName=cn,_props={Name=cn}},Inst)
	if PARTS[cn] then COUNTS.parts += 1 table.insert(COUNTS.all,o) end
	if cn=="Frame" or cn=="UIGradient" then COUNTS.gui += 1 end
	return o
end}
task = {wait=function() end, spawn=function(f,...) f(...) end}
warn = function(...) print("WARN", ...) end
local R = {} R.__index = R
function R.NextNumber(r,a,b) r.s = (r.s*1103515245+12345)%2147483648 local u=r.s/2147483648 if a then return a+u*(b-a) end return u end
function R.NextInteger(r,a,b) return a + math.floor(r:NextNumber()*(b-a+1)) end
Random = {new=function(s) return setmetatable({s=(s or 1)%2147483648},R) end}
