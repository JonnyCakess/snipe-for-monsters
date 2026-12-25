-- v14: imported egg meshes (ReplicatedStorage.EggMeshes) and the block eggs in the hatch scene
local EM, ES, Config = MOD("EggModels"), MOD("EggShow"), MOD("Config")
local P, F = 0, 0
local function check(c, w) if c then P += 1 else F += 1 print("FAIL: " .. w) end end
local function visBounds(m)
	local lo, hi = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.99 then
			for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
				local w = p.CFrame * Vector3.new(sx * p.Size.X / 2, sy * p.Size.Y / 2, sz * p.Size.Z / 2)
				lo = Vector3.new(math.min(lo.X, w.X), math.min(lo.Y, w.Y), math.min(lo.Z, w.Z))
				hi = Vector3.new(math.max(hi.X, w.X), math.max(hi.Y, w.Y), math.max(hi.Z, w.Z))
			end end end
		end
	end
	return lo, hi
end
local function scene(kind)
	local f = Instance.new("Folder") f.Parent = workspace
	local s = ES.new({ folder = f, now = 0, center = Vector3.new(5, 12, 7), toCam = Vector3.new(0, 0, 1), scale = 1, rarity = 7, config = Config,
		egg = EM.Build(kind), mode = "nest", nestH = EM.NEST_H, yaw0 = 2, seed = 3 })
	check(math.abs(s.eggH - EM.HEIGHT) < 1.2, kind .. " scene egg height " .. s.eggH)
	local t, i = 0, 1
	local ev = { { 0.8, "Settle" }, { 1.3, "Crack", 1 }, { 1.8, "Crack", 2 }, { 2.3, "Crack", 3 }, { 2.8, "Hatch" } }
	local bits = 0
	while t < 5 do
		t += 1 / 30
		while ev[i] and ev[i][1] <= t do local e = ev[i] if e[3] then s[e[2]](s, e[3], t) else s[e[2]](s, t) end i += 1 if e[2] == "Hatch" then bits = #s.debris for _, q in ipairs(s.shards) do bits += #q.parts end end end
		s:Step(t) s:Camera(t)
	end
	check(bits >= 30, kind .. " bursts into bricks: " .. bits)
	s:Destroy()
	local left = 0 for _, d in ipairs(f:GetDescendants()) do if d:IsA("BasePart") then left += 1 end end
	check(left == 0, kind .. " scene cleaned up: " .. left)
end
for _, k in ipairs(EM.Kinds) do
	local m = EM.Build(k)
	check(not m:GetAttribute("IsMesh"), k .. " block egg without a folder")
	local lo, hi = visBounds(m) check(hi.Y - lo.Y > 4.8 and hi.Y < 6.6 and math.abs(lo.Y) < 0.35, k .. " size") scene(k)
end
local dir = Instance.new("Folder") dir._p.Name = "EggMeshes" dir.Parent = RS
local function asset(name, parent) local p = Instance.new("MeshPart") p._p.Name = name p.Size = Vector3.new(1, 2, 0.8) p.CFrame = CFrame.new(30, 9, -4) * CFrame.Angles(0, 0.4, 0) p.Parent = parent return p end
local a = asset("monster_egg", dir)
local deep = Instance.new("Folder") deep._p.Name = "Pack" deep.Parent = dir
local mod = Instance.new("Model") mod._p.Name = "RainbowEgg" mod.Parent = deep
local base = asset("base", mod) local sub = asset("sub", base) sub.CFrame = CFrame.new(30, 10.4, -4) sub.Size = Vector3.new(0.4, 0.8, 0.4)
a:SetAttribute("Yaw", 90)
for _, k in ipairs(EM.Kinds) do
	local m = EM.Build(k)
	check(m:GetAttribute("IsMesh") == true, k .. " uses the mesh")
	local lo, hi = visBounds(m)
	check(math.abs(lo.Y) < 1e-3 and math.abs(hi.Y - EM.HEIGHT) < 1e-3, k .. " mesh height " .. hi.Y)
	check(math.abs(lo.X + hi.X) < 1e-3 and math.abs(lo.Z + hi.Z) < 1e-3, k .. " centred")
	m:PivotTo(CFrame.new(100, 12, 0)) check(math.abs(m:GetPivot().p.Y - 12) < 1e-6, "pivot at the bottom")
	scene(k)
end
check(a.CFrame.p.X == 30 and a._parent == dir, "the asset itself is untouched")
EM.Clear() a.Transparency = 1 check(not EM.Build("Scaled"):GetAttribute("IsMesh"), "invisible asset: block egg kept")
print(("egg mesh test: %d passed, %d failed"):format(P, F))
if F > 0 then error("failed") end
