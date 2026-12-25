s=open('/home/claude/sfm/src/ServerScriptService/Server/PlotService.luau').read()
i=s.index('local ANIM_DT = 1 / 15'); j=s.index('	animAcc = 0\n',i); a=s[i:s.index('----',j)]
b=s[s.index('local function penBounds'):s.index('local SIZE_COLORS')]
o='''local Config = MOD("Config") local MB = MOD("MonsterBuilder") MB.Build(1, 1)
local V3, ANG, CN = Vector3.new, CFrame.Angles, CFrame.new
local BY = Config.Layout.RimY local FIELD_HALF = 37 local PEN_X1, PEN_X2, PEN_Z1, PEN_Z2 = -35.5, 35.5, 16, 56
local penClock = 0 local penRng = Random.new(SEED or 31337) local PlotService = {} type PenEntry = any type Plot = any
local plots = {}
''' + b + a + '''
local plot = { origin = Config.PlotOrigin(3), eggs = {}, penSlots = {} } plots[1] = plot
local PF = Instance.new("Folder") PF.Name = "Plots" PF.Parent = workspace
local P3 = Instance.new("Model") P3.Name = "Plot3" P3.Parent = PF
local pen = Instance.new("Folder") pen.Name = "PenMonsters" pen.Parent = P3
for i, r in ipairs(PETS) do
  local m = MB.Build(r[1], 1, true)
  if r[2] ~= 1 then MB.Scale(m, r[2]) end
  m.Name = "Pen" .. i
  local _, bb = m:GetBoundingBox()
  local rad = math.clamp(math.max(bb.X, bb.Z) / 2, 1.5, 9)
  m:PivotTo(plot.origin * CN(r[3], BY, r[4]) * ANG(0, r[5] or 0, 0))
  for _, p in ipairs(m:GetDescendants()) do if p.Name == "Aura" then p:Destroy() end end
  local root = m.PrimaryPart
  local base = plot.origin * CN(r[3], BY, r[4]) * ANG(0, r[5] or 0, 0)
  m.Parent = pen
  plot.penSlots[i] = { model = m, root = root, rel = base:ToObjectSpace(root.CFrame), phase = i * 0.73 + 3, x = r[3], z = r[4], yaw = r[5] or 0, tx = r[3], tz = r[4], walking = false,
    waitUntil = 0.5 + penRng:NextNumber() * 3, speed = math.clamp(6.5 - rad * 0.5, 4, 6), rad = rad, gait = 0, mesh = m:GetAttribute("IsMesh") == true, hx = bb.X / 2, hz = bb.Z / 2 }
end
local lp = Instance.new("Player") SVC.Players.LocalPlayer = lp
local char = Instance.new("Model") local hrp = Instance.new("Part") hrp.Name = "HumanoidRootPart" hrp.Parent = char hrp._p.CFrame = CFrame.new(0, 500, 0) lp._p.Character = char
SERVER_TIME = 3000
local cam = workspace.CurrentCamera cam._p.FieldOfView = FOV cam._p.ViewportSize = Vector2.new(1280, 720)
local hb SVC.RunService.Heartbeat = { Connect = function(_, f) hb = f end }
local PL if not NOLIFE then PL = MOD("PenLod") PL.Init() end
for f = -60, NF - 1 do
  local t = f / FPS
  cam._p.CFrame = CAM(t)
  local h = HERO and HERO(t) if h then hrp._p.CFrame = CFrame.new(h) end
  for _ = 1, 2 do SERVER_TIME += 1 / 60 animate(1 / 60) if hb then hb(1 / 60) end end
  if f >= 0 then
    print("F " .. fcf(cam.CFrame))
    for i, e in pairs(plot.penSlots) do
      local b = e.model:FindFirstChild("Body")
      print(string.format("M %d %s %.4f %.4f %.4f 0", PETS[i][1], fcf(b.CFrame), b.Size.X, b.Size.Y, b.Size.Z))
    end
    if h then
      local g = CFrame.lookAt(Vector3.new(h.X, 12, h.Z), Vector3.new(h.X, 12, h.Z) + (HLOOK or Vector3.new(0, 0, 1)))
      local w = math.sin(t * 9) * (HMOVE and HMOVE(t) or 0) * 0.6
      for _, q in ipairs({ { -0.5, 1, 0, 0.98, 2, 0.98, ".29 .59 .29", w }, { 0.5, 1, 0, 0.98, 2, 0.98, ".29 .59 .29", -w }, { 0, 3, 0, 2, 2, 1, ".05 .41 .67", 0 }, { -1.5, 3, 0, 0.98, 2, 0.98, ".96 .8 .19", -w }, { 1.5, 3, 0, 0.98, 2, 0.98, ".96 .8 .19", w }, { 0, 4.6, 0, 1.2, 1.2, 1.2, ".96 .8 .19", 0 } }) do
        local top = CFrame.new(q[1], q[2] + (if q[8] ~= 0 then 1 else 0), q[3]) * CFrame.Angles(q[8], 0, 0) * CFrame.new(0, if q[8] ~= 0 then -1 else 0, 0)
        print("B " .. fcf(g * top) .. string.format(" %.2f %.2f %.2f %s", q[4], q[5], q[6], q[7]))
      end
    end
  end
end
'''
open('pen.luau','w').write(o)
