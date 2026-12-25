EXT = {{7.757,5.813,6.600},{7.258,8.046,7.546},{8.387,5.740,7.792},{7.113,7.671,8.903},{5.852,6.102,9.727},{8.742,7.790,7.055},{8.788,11.670,8.604},{8.427,9.371,5.922},{10.429,5.788,9.439},{8.674,10.028,8.675},{7.980,12.480,6.135},{11.049,8.768,8.253},{12.486,10.239,9.622},{7.219,9.884,12.156},{11.365,11.765,9.341},{8.101,10.716,10.895},{9.060,9.027,8.467},{7.245,11.750,13.274},{9.807,9.384,12.041},{14.544,9.089,8.374},{8.340,12.877,10.906},{10.965,12.148,6.758},{16.022,10.882,10.884},{8.422,10.917,6.944},{10.152,9.531,9.073},{6.832,9.593,12.448},{7.449,8.327,12.086},{12.363,9.232,12.677},{14.374,10.490,13.794},{12.545,12.047,10.033},{11.484,14.911,9.921},{8.131,9.318,11.771},{10.007,8.312,13.601},{5.728,11.810,11.651},{12.792,10.532,5.527},{6.174,12.290,9.804},{8.441,13.974,13.899},{9.386,12.988,15.025},{12.873,13.009,13.015},{9.041,9.021,13.916},{9.874,10.778,13.912},{10.692,11.846,12.662},{14.736,9.223,10.174},{11.155,10.890,11.351},{10.880,14.715,9.443},{14.990,12.413,7.849},{11.302,12.647,16.823},{9.957,12.735,10.576},{15.418,8.842,12.908},{11.464,11.310,11.017},{11.895,12.364,16.805},{14.201,8.837,15.743},{14.960,13.491,15.347},{10.500,14.579,10.646},{16.615,14.173,15.648},{11.028,11.143,8.030},{8.903,12.039,9.282},{11.959,12.200,7.412},{13.288,9.803,11.455},{9.692,10.811,14.972},{12.763,11.505,12.443},{12.290,14.754,10.431},{12.663,11.521,13.101},{9.916,11.523,9.787},{10.696,12.238,14.165},{8.061,9.711,12.003},{10.624,10.684,10.502},{12.627,12.180,10.448},{13.612,12.504,14.496},{17.269,13.217,10.044},{15.938,15.286,17.760},{9.390,12.817,11.379},{11.014,8.105,13.719},{9.311,12.892,13.972},{10.996,10.284,14.574},{17.642,13.697,8.069},{7.916,12.320,14.113},{14.412,14.842,14.566},{12.549,16.463,9.966},{10.566,10.308,13.239},{13.123,11.574,8.797},{12.336,15.713,10.661},{18.879,13.530,12.610},{10.680,19.354,12.389},{12.171,13.229,10.479},{18.342,16.432,11.448},{14.285,20.000,10.888},{10.214,10.766,8.273},{10.659,11.353,13.883},{9.637,11.492,13.038},{13.583,17.972,8.490},{11.544,12.782,10.388},{11.476,13.488,10.381},{12.956,21.173,11.684},{17.009,16.610,10.961},{8.519,13.704,6.504},{9.476,12.556,8.995},{9.867,12.842,10.569},{12.870,12.014,13.502},{13.626,8.830,18.121},{11.285,15.649,9.603},{7.368,15.042,14.494},{15.706,17.015,12.381},{11.713,11.395,7.621},{18.173,13.168,14.316},{10.113,16.391,9.088},{13.298,15.000,12.891},{12.874,13.950,10.641},{10.695,15.967,12.960},{17.190,15.590,8.161},{15.080,18.431,14.780},{11.807,11.091,9.914},{13.579,15.266,12.007},{8.892,11.032,20.645},{7.969,8.414,16.300},{8.474,13.188,13.869},{10.513,11.907,11.120},{15.044,14.604,12.066},{18.405,9.399,17.088},{7.072,9.725,10.733},{15.865,8.998,10.261},{9.347,13.432,20.160},{10.679,14.644,9.769},{16.764,16.590,9.042},{12.140,16.060,8.419},{17.458,15.441,16.451},{15.667,12.669,13.712},{11.194,13.115,6.528},{13.143,7.882,10.449},{15.364,12.211,9.005},{15.819,16.782,8.939},{9.188,14.378,10.893},{12.781,15.175,9.140},{11.231,10.327,17.169},{11.212,24.364,12.432},{10.580,11.541,8.642},{8.919,13.404,7.448},{10.680,7.198,14.921},{13.232,12.340,11.927},{6.611,15.324,12.776},{9.144,13.482,8.941},{15.576,11.278,21.183},{13.010,14.564,17.873},{8.828,16.195,6.360},{9.477,10.416,6.105},{9.170,10.658,2.737},{8.956,9.805,6.781},{7.809,11.498,10.401},{8.534,13.110,5.793},{11.454,12.220,9.858}}

os = setmetatable({ clock = function() return SERVER_TIME end }, { __index = os })
Vector3.yAxis = Vector3.new(0, 1, 0)
local BOUND = {}
SVC.RunService.BindToRenderStep = function(_, n, p, f) BOUND[n] = f end
Enum = setmetatable({ RenderPriority = { Camera = { Value = 200 } } }, { __index = getmetatable(Enum).__index })
SVC.ContentProvider = { PreloadAsync = function() end }
for s = 1, 150 do
  local m = Instance.new("Model") m.Name = string.format("S%03d_x", s) m:SetAttribute("Species", s)
  local b = Instance.new("MeshPart") b.Name = "Body" b.Size = Vector3.new(EXT[s][1], EXT[s][2], EXT[s][3]) b.TextureID = "x" b.Parent = m
  m.Parent = MESHFOLDER
end
function fcf(c) local p, x, y, z = c.Position, c.RightVector, c.UpVector, c.LookVector return string.format("%.4f %.4f %.4f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f", p.X, p.Y, p.Z, x.X, y.X, -z.X, x.Y, y.Y, -z.Y, x.Z, y.Z, -z.Z) end
function outBody(s, p, k) print(string.format("M %d %s %.4f %.4f %.4f %s", s, fcf(p.CFrame), p.Size.X, p.Size.Y, p.Size.Z, k or "0")) end
FPS = 30
function STEPBOUND(dt) for _, f in pairs(BOUND) do f(dt) end end

BOSS = 104 NF = 366
HITS = { [4.7] = { false, 800 }, [7.7] = { true, 280 }, [9] = { true, 0 } }
END = 9.05
CAM = function(t) return CFrame.lookAt(Vector3.new(0, 13, -8), Vector3.new(0, 37, -100)) end

local Config = MOD("Config") MOD("MonsterBuilder").Build(1, 1)
SERVER_TIME = 1000
local St = MOD("Store") St.ServerNow = function() return SERVER_TIME end St.Get = function() return { range = 1, gun = 1 } end
local sig = {} getmetatable(RS).__index = (function(old) return function(o, k) if k == "GetAttributeChangedSignal" then return function(_, n) return { Connect = function(_, f) sig[n] = f return { Disconnect = function() end } end } end end if type(old) == "function" then return old(o, k) end return old[k] end end)(getmetatable(RS).__index)
local HIT, STEP = nil, nil
SVC.RunService.RenderStepped = { Connect = function(_, f) STEP = f return { Disconnect = function() STEP = nil end } end }
MOD("Net").Get = function(n) return { InvokeServer = function() return HIT end, OnClientEvent = { Connect = function() end } } end
task = { spawn = function(f, ...) f(...) end, wait = function() end, delay = function() end, defer = function(f) f() end }
Config.BossSpecies = function() return BOSS end
local BS = MOD("BossShow")
BS.Init()
local hp = 1000
local function set(b) RS:SetAttribute("SFM_BossHp", hp) RS:SetAttribute("SFM_Boss", b) sig.SFM_Boss() end
set("1:1:" .. (SERVER_TIME + 240) .. ":1000")
local cam = workspace.CurrentCamera
local t = 0
for f = 0, NF - 1 do if f == 0 and SKIP then for _ = 1, SKIP * 60 do SERVER_TIME += 1 / 60 t += 1 / 60 if STEP then STEP(1 / 60) end end end
  for _ = 1, 2 do
    SERVER_TIME += 1 / 60
    t += 1 / 60
    for k, h in pairs(HITS) do if t >= k then HITS[k] = nil HIT = { ok = true, dmg = 1, crit = h[1] } hp = h[2] RS:SetAttribute("SFM_BossHp", hp) if BS.Active() then BS.Shot(Vector3.new(0, 30, -90), 0, function() end) end sig.SFM_BossHp() end end
    if END and t >= END then END = nil RS:SetAttribute("SFM_Boss", "") if ESC then SERVER_TIME += 300 end sig.SFM_Boss() end
    if STEP then STEP(1 / 60) end
  end
  print("F " .. fcf(CAM(t)))
  local fo = workspace:FindFirstChild("SFMBoss")
  if fo then
    for _, d in ipairs(fo:GetDescendants()) do
      if d:IsA("BasePart") then
        if d.Name == "Body" then outBody(BOSS, d)
        elseif d.Name == "Rock" then print("B " .. fcf(d.CFrame) .. string.format(" %.3f %.3f %.3f %.3f %.3f %.3f", d.Size.X, d.Size.Y, d.Size.Z, d.Color.R, d.Color.G, d.Color.B)) end
      end
    end
  end
end

