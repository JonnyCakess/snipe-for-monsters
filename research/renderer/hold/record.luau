-- poses for hold.py: real HoldPet on the simulated rigs of tests/gundrop. REC = { { kind, species, size, mutation, x, z, yaw, w, h, d, time }, ... }
local function f(x) return string.format("%.3f", x or 0) end
local function v3s(v) return f(v.X) .. "," .. f(v.Y) .. "," .. f(v.Z) end
local function cfs(c) return table.concat({ v3s(c.p), v3s(c.x), v3s(c.y), v3s(c.z) }, ",") end
local function col(c) return if c then f(c.R) .. "," .. f(c.G) .. "," .. f(c.B) else "0.64,0.64,0.65" end
local MB = require(SHARED.MonsterBuilder)
local real = MB.Build
local DIM = {}
for _, r in ipairs(REC) do DIM[r[2]] = r[8] and { r[8], r[9], r[10] } or nil end
MB.Build = function(s, m, far) -- the imported mesh as one box of its size (hold.py draws the Blender model into it)
	local d = DIM[s]
	if not d then return real(s, m, far) end
	local model = Instance.new("Model")
	local root, body = Instance.new("Part"), Instance.new("Part")
	root.Name, root.Size, root.Transparency, root.CFrame = "Root", Vector3.new(1, d[2], 1), 1, CFrame.new(0, d[2] / 2, 0)
	body.Name, body.Size, body.CFrame = "GLB" .. s .. "_" .. m, Vector3.new(d[1], d[2], d[3]), CFrame.new(0, d[2] / 2, 0)
	root.Parent, body.Parent, model.PrimaryPart = model, model, root
	model.GetPivot = nil
	rawset(model, "_feet", true)
	return model
end
local Inst = getmetatable(Instance.new("Folder"))
local gp = Inst.GetPivot
function Inst:GetPivot() if rawget(self, "_feet") then return CFrame.new() end return gp(self) end
HP.Init()
workspace.CurrentCamera.CFrame = CFrame.new(REC[1][5], 18, REC[1][6] + 20)
for i, r in ipairs(REC) do
	local p = if i == 1 then LOCAL_PLAYER else ADD_PLAYER("P" .. i)
	local char, hum, root = SPAWN(p, r[1], if i % 2 == 0 and r[1] == "R15" then "constraint" else "motor", CFrame.new())
	local up = if r[1] == "R15" then hum.HipHeight + root.Size.Y / 2 else 3
	root.CFrame = CFrame.new(r[5], 12 + up, r[6]) * CFrame.Angles(0, math.rad(r[7]), 0)
	local head = rawget(char, "_parts").Head
	for _, e in ipairs({ { -0.25, 0.12, 0.16, 0.3 }, { 0.25, 0.12, 0.16, 0.3 }, { 0, -0.25, 0.5, 0.1 } }) do
		local q = Instance.new("Part")
		q.Name, q.Size, q.Color, q.Parent = "Face", Vector3.new(e[3], e[4], 0.06), Color3.new(0.08, 0.08, 0.08), head
		rawset(q, "_face", CFrame.new(e[1], e[2], -0.62))
	end
	rawset(char, "_char", i)
end
SWING = 0
RUN(0.2)
local T = 0
for i, r in ipairs(REC) do rawset(REC, "t" .. i, 1.6 - (r[11] or 1.6)) end
for _ = 1, 96 do
	for i, r in ipairs(REC) do
		if not r.on and T >= REC["t" .. i] - 1e-6 then
			r.on = true
			HOLD(if i == 1 then LOCAL_PLAYER else SERVICES.Players:GetPlayers()[i], r[2], r[3], r[4], i)
		end
	end
	T += 1 / 60
	FRAME(1 / 60)
end
for i, p in ipairs(SERVICES.Players:GetPlayers()) do
	local char = p.Character
	for _, d in ipairs(char.Head:GetChildren()) do if rawget(d, "_face") then d.CFrame = d.Parent.CFrame * rawget(d, "_face") end end
	local s = HP._test.sessions[p]
	local tag = s.tag
	print("T|" .. i .. "|" .. v3s(tag.Adornee.CFrame.p + tag.StudsOffsetWorldSpace) .. "|" .. (if s.over then 0 else 14) + 50 + (if s.pet.z > 1 or s.pet.m > 1 then 18 else 0))
end
local list = {}
for _, p in ipairs(SERVICES.Players:GetPlayers()) do for _, d in ipairs(p.Character:GetDescendants()) do table.insert(list, d) end end
for _, d in ipairs(workspace.ClientHeld:GetDescendants()) do table.insert(list, d) end
for _, d in ipairs(list) do
	if d:IsA("BasePart") and (d.Transparency or 0) < 1 then
		local s = function(k) return tostring(d[k] or "") end
		print(table.concat({ "X", d.ClassName, s("Shape"), cfs(d.CFrame), v3s(d.Size), col(d.Color), f(d.Transparency), s("Material"), s("TopSurface"), s("FrontSurface"), d.Name, s("BottomSurface"),
			s("BackSurface"), s("LeftSurface"), s("RightSurface") }, "|"))
	end
end
