# v14 exclusive eggs close-up (Shared/EggModels on their nests): python3 eggs_closeup.py -> research/renders/v14_eggs_<name>.png
import sys, os, re, subprocess
sys.path.insert(0, '/home/claude/sfm/research/renderer')
import render as R
D = '/home/claude/sfm/research/renderer'; S = '/home/claude/sfm/src/'
rd = lambda p: open(p).read()
src = re.sub(r'game:GetService\("(\w+)"\)', r'SVC.\1', rd(S + 'ReplicatedStorage/Shared/EggModels.luau'))
b = '\n'.join([rd(D + '/mock.luau'), rd(D + '/extra.luau'), rd(D + '/prelude.luau'), 'SVC.ReplicatedStorage.FindFirstChild = function() end',
  'local EM = (function()\n%s\nend)()' % src, '''
local g = Instance.new("Part") g.Size = Vector3.new(200, 1, 200) g.CFrame = CFrame.new(0, -0.5, 0) g.Color = Color3.fromHex("62b53e") g.Material = Enum.Material.Plastic g.TopSurface = Enum.SurfaceType.Studs
for i, k in ipairs({ "Scaled", "Rainbow", "Scaled", "Rainbow" }) do
	local n = EM.BuildNest(k) local e = EM.Build(k)
	local x = (2.5 - i) * 8
	local yaw = math.pi + (if i > 2 then 2.4 else 0.25)
	n:PivotTo(CFrame.new(x, 0, 0) * CFrame.Angles(0, yaw, 0)) e:PivotTo(CFrame.new(x, EM.NEST_H, 0) * CFrame.Angles(0, yaw, 0))
	print("#N", k, #n:GetDescendants(), #e:GetDescendants())
end
local function f(x) return string.format("%.3f", x or 0) end
for id, o in ipairs(COUNTS.all) do
	local pr = rawget(o, "_props") local cf, c = pr.CFrame, pr.Color
	if cf and (pr.Transparency or 0) < 0.99 then
	local st = function(k) return tostring(pr[k] or "") end
	print(table.concat({ "P", id, 0, o.ClassName, tostring(pr.Shape or ""), table.concat({ f(cf.p.X), f(cf.p.Y), f(cf.p.Z), f(cf.x.X), f(cf.x.Y), f(cf.x.Z), f(cf.y.X), f(cf.y.Y), f(cf.y.Z), f(cf.z.X), f(cf.z.Y), f(cf.z.Z) }, ","), f(pr.Size.X), f(pr.Size.Y), f(pr.Size.Z), f(c.R) .. "," .. f(c.G) .. "," .. f(c.B), f(pr.Transparency), st("Material"), st("TopSurface"), st("FrontSurface"), pr.Name, st("BottomSurface"), st("BackSurface"), st("LeftSurface"), st("RightSurface") }, "|"))
	end
end
'''])
open('/tmp/eggs_closeup.luau', 'w').write(b)
r = subprocess.run(['/tmp/luau/luau', '/tmp/eggs_closeup.luau'], capture_output=True, text=True)
print('\n'.join(l for l in r.stdout.splitlines() if l[:2] in ('#N', 'WA')), r.stderr[-1500:])
open('/tmp/eggs_closeup.txt', 'w').write(r.stdout)
parts, guis, bbs, els, grads, children, parent, cls = R.parse('/tmp/eggs_closeup.txt')
R.TRIS = []
for p in parts.values(): R.add_part(p)
for nm, eye, at, fov in [('closeup', (3, 6, 21), (0, 2.6, 0), 46), ('closeup_monster', (12.9, 4.3, 8.6), (12, 2.75, 0), 42), ('closeup_rainbow', (4.9, 4.3, 8.6), (4, 2.75, 0), 42)]:
    R.render(nm, R.look(eye, at, fov), parts, guis, bbs, els, grads, children, parent, W=960, H=540, ss=2, prefix='v14_eggs')
