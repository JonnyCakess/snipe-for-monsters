# v14: the hatch scene at an egg spot of plot 1 (EggShow mode "nest", pen pets hidden like Client/PenEggs does)
# python3 pen_hatch.py -> research/renders/v14_eggs_hatch_<name>.png
import os, re, subprocess, sys
D = '/home/claude/sfm/research/renderer'; S = '/home/claude/sfm/src/'
sys.path.insert(0, D)
import render as R
os.environ['SFM_PEN_EGGS'] = '1'; os.environ['SFM_NO_VALLEY'] = '1'
subprocess.check_call(['python3', D + '/bundle.py'])
B = open('/tmp/sfm_render_bundle.luau').read().replace('local MODS={}', 'local MODS={} SVC.CollectionService = {AddTag=function() end}', 1)
es = re.sub(r'game:GetService\("(\w+)"\)', r'SVC.\1', open(S + 'StarterPlayer/StarterPlayerScripts/Client/EggShow.luau').read())
hook = '''SVC.CollectionService = SVC.CollectionService or { AddTag = function() end }
MODS.EggShow = (function()
%s
end)()
PENEGGS = function()
  local Cm = getmetatable(CFrame.new())
  Cm.__sub = function(a, v) return CFrame.fromMatrix(a.p - v, a.x, a.y, a.z) end
  Cm.VectorToObjectSpace = function(a, v) return Vector3.new(a.x:Dot(v), a.y:Dot(v), a.z:Dot(v)) end
  Cm.PointToObjectSpace = function(a, v) return a:Inverse() * v end
  Vector3.one = Vector3.new(1, 1, 1)
  getmetatable(Instance.new("Folder")).Destroy = nil
  local function kill(o) for _, p in ipairs(COUNTS.all) do local n = p while n do if n == o then p.Transparency = 1 break end n = rawget(n, "_parent") end end end
  local I = getmetatable(Instance.new("Folder")) local old = I.__index
  I.__index = function(t, k) if k == "Destroy" then return kill end return old(t, k) end
  local C, EM, MB, ES = MODS.Config, MODS.EggModels, MODS.MonsterBuilder, MODS.EggShow
  local KIND, SLOT, SP, Z, T = %s
  local kinds = { "Scaled", "Rainbow", "Scaled" }
  for i, s in ipairs(C.EggSpots) do
    local g = C.PlotOrigin(1) * CFrame.lookAt(s, Vector3.new(s.X * 0.45, s.Y, s.Z - 20))
    EM.BuildNest(kinds[i]):PivotTo(g)
    if i ~= SLOT then EM.Build(kinds[i]):PivotTo(g * CFrame.new(0, EM.NEST_H, 0)) end
  end
  local s = C.EggSpots[SLOT]
  local want = -math.sign(s.X) * 0.25
  local f = Instance.new("Folder")
  local sh = ES.new({ folder = f, now = 0, center = (C.PlotOrigin(1) * CFrame.new(s)).p, toCam = Vector3.new(math.sin(want), 0, math.cos(want)), scale = 1,
    rarity = C.Species[SP].rarity, config = C, egg = EM.Build(KIND), mode = "nest", nestH = EM.NEST_H, yaw0 = math.pi, seed = 5 })
  local P = ES.PoopTotal("nest") local gap, fin = ES.HatchTiming(C.Species[SP].rarity)
  local ev = { { P, function(t) sh:Settle(t) end } }
  local plan = ES.GrowPlan(1) gap = 0.26
  for k = 1, 3 do table.insert(ev, { P + plan.cracks[k], function(t) sh:Crack(k, t) end }) end
  local h = P + plan.burst
  table.insert(ev, { h, function(t) sh:Hatch(t) end })
  table.insert(ev, { h + 0.1 + fin, function(t) local m = MB.Build(SP, if KIND == "Rainbow" then 5 else 1) MB.Scale(m, C.Sizes[Z].scale) sh:Reveal(m, t) end })
  local stop = if T > 10 then h + T - 10 else P + T * gap
  local t, i = 0, 1
  while t < stop do t = math.min(stop, t + 1 / 60) while ev[i] and ev[i][1] <= t do ev[i][2](t) i += 1 end sh:Step(t) end
  local cf, fov = sh:Camera(t)
  local q = cf.p + cf.LookVector * 10
  print(("CAM|%%f,%%f,%%f|%%f,%%f,%%f|%%f"):format(cf.p.X, cf.p.Y, cf.p.Z, q.X, q.Y, q.Z, fov))
end
'''
i = B.index('local PS = MODS.PlotService\nlocal ok, err = pcall(PS.Init)')
for nm, sc in [('start', '"Scaled", 1, 13, 5, -0.2'), ('cracks', '"Scaled", 1, 13, 5, 5.6'), ('burst', '"Rainbow", 2, 12, 5, 10.7'), ('reveal', '"Rainbow", 2, 12, 5, 12.3')]:
    open('/tmp/pen_hatch.luau', 'w').write(B[:i] + hook % (es, sc) + B[i:])
    out = subprocess.run(['/tmp/luau/luau', '/tmp/pen_hatch.luau'], capture_output=True, text=True)
    open('/tmp/pen_hatch.txt', 'w').write(out.stdout)
    cam = [l for l in out.stdout.splitlines() if l.startswith('CAM|')]
    print(nm, [l for l in out.stdout.splitlines() if l.startswith('#PENEGGS')], cam, out.stderr[-500:])
    t = cam[0].split('|')
    R.LIGHT.clear() if hasattr(R.LIGHT, 'clear') else None
    parts, guis, bbs, els, grads, children, parent, cls = R.parse('/tmp/pen_hatch.txt')
    R.TRIS = []
    for p in parts.values(): R.add_part(p)
    for g in guis: R.add_surface_gui(g, parts, els, grads, children)
    R.render(nm, R.look(R.fl(t[1]), R.fl(t[2]), float(t[3])), parts, guis, bbs, els, grads, children, parent, prefix='v14_eggs_hatch')
