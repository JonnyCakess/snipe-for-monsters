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
