local TQ = {}
task = { spawn = function(f, ...) local co = coroutine.create(f) coroutine.resume(co, ...) if coroutine.status(co) ~= "dead" then table.insert(TQ, co) end end, wait = function() coroutine.yield() end, delay = function() end, defer = function(f) f() end }
local function tq() local q = TQ TQ = {} for _, co in ipairs(q) do coroutine.resume(co) if coroutine.status(co) ~= "dead" then table.insert(TQ, co) end end end
local Config = MOD("Config")
MOD("MonsterBuilder").Build(1, 1)
SOLVE_FROM = function() end
workspace._p.BulkMoveTo = function(_, parts, cfs) for i, p in ipairs(parts) do p._p.CFrame = cfs[i] end end
local WR, WP = MOD("WildRenderer"), MOD("WildPath")
WR.Init()
SERVER_TIME = 5000 + (T0 or 0)
local list = {}
for i, s in ipairs(CASTL) do local b = 1 + (i - 1) // 8 table.insert(list, { id = i, s = s, b = b, seed = (i - 1) % 8 + 8 * (i * 37 % 1000), t0 = -100 }) end
SPAWN_CB(list)
local cam = workspace.CurrentCamera
cam._p.ViewportSize = Vector2.new(1280, 720)
cam._p.FieldOfView = FOV
local bodies = {}
cam._p.CFrame = CAM(0)
for _ = 1, 60 do SERVER_TIME += 1 / 60 HB(1 / 60) end
local folder = WR.GetFolder()
for f = 0, NF - 1 do
  for _ = 1, 2 do
    SERVER_TIME += 1 / 60
    cam._p.CFrame = CAM(f / FPS)
    STEPBOUND(1 / 60) tq() HB(1 / 60)
  end
  if EVENTS[f] then EVENTS[f](WR, list) end
  print("F " .. fcf(cam.CFrame))
  for _, m in ipairs(folder:GetChildren()) do
    if m:GetAttribute("WildId") then
      local b = m:FindFirstChild("Body")
      if b then outBody(list[m:GetAttribute("WildId")].s, b) end
    end
  end
end
