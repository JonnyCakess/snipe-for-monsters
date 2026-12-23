-- records effect moments for strip.py (runs after bullet/mock_client.luau). Globals: SCENE, ARG, OLD (true = the v17 effects)
do -- timed tweens (the client mock applies them at once) and Debris, so that the old effects look right too
	local tw = {}
	local EASE = { Linear = function(x) return x end, Quad = function(x) return x * x end, Back = function(x) return x * x * (2.7 * x - 1.7) end }
	SERVICES.TweenService.Create = function(_, inst, info, goal)
		local T, st, di = info[1] or 1, info[2] and info[2].Name or "Quad", info[3] and info[3].Name or "Out"
		return { Completed = NEW_SIGNAL(), Cancel = function() end, Play = function(self)
			local from = {}
			for k in pairs(goal) do from[k] = inst[k] end
			table.insert(tw, { i = inst, t0 = FAKE_T, T = T, f = EASE[st] or EASE.Quad, out = di == "Out", from = from, goal = goal, done = self.Completed })
		end }
	end
	SERVICES.RunService.Heartbeat:Connect(function()
		for n = #tw, 1, -1 do
			local w = tw[n]
			local u = math.min(1, (FAKE_T - w.t0) / w.T)
			local e = if w.out then 1 - w.f(1 - u) else w.f(u)
			for k, g in pairs(w.goal) do
				local a = w.from[k]
				w.i[k] = if type(g) == "number" then a + (g - a) * e elseif g.__t == "UDim2" then g else a:Lerp(g, e)
			end
			if u >= 1 then table.remove(tw, n) w.done:Fire() end
		end
	end)
	SERVICES.Debris.AddItem = function(_, i, t) task.delay(t, function() i:Destroy() end) end
	function Color3.fromHSV(h, s, v)
		local i, f = math.floor(h * 6), h * 6 % 1
		local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
		local r = ({ { v, t, p }, { q, v, p }, { p, v, t }, { p, q, v }, { t, p, v }, { v, p, q } })[i % 6 + 1]
		return Color3.new(r[1], r[2], r[3])
	end
	getmetatable(Color3.new()).ToHSV = function(c)
		local mx, mn = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
		local h, d = 0, mx - mn
		if d > 0 then h = (if mx == c.R then ((c.G - c.B) / d) % 6 elseif mx == c.G then (c.B - c.R) / d + 2 else (c.R - c.G) / d + 4) / 6 end
		return h, if mx > 0 then d / mx else 0, mx
	end
end
local Client = Instance.new("Folder")
Client.Name = "Client"
MODULE(SHARED, "Config", "Config")
STUB(Client, "Audio", setmetatable({ SoundBank = {} }, { __index = function() return function() end end }))
if not OLD then MODULE(Client, "FxTier", "FxTier") MODULE(Client, "Vfx", "Vfx") end
MODULE(Client, "Effects", "Effects")
local Config = require(SHARED.Config)
local Effects = require(Client.Effects)
local Vfx = if OLD then nil else require(Client.Vfx)
if Vfx and TIER then require(Client.FxTier).Set(TIER) end
local cam = workspace.CurrentCamera
local V, rad = Vector3.new, math.rad
local function f(x) return string.format("%.4f", x or 0) end
local function v3s(v) return f(v.X) .. "," .. f(v.Y) .. "," .. f(v.Z) end
local function cfs(c) return table.concat({ v3s(c.p), v3s(c.x), v3s(c.y), v3s(c.z) }, ",") end
local function col(c) return if c then v3s(V(c.R, c.G, c.B)) else "0.64,0.64,0.65" end
local MON = {} -- { s, pos, yaw, scale, m, tag }
local function dump(name, label)
	print("F|" .. name .. "|" .. cfs(cam.CFrame) .. "|" .. f(cam.FieldOfView) .. "|" .. label)
	local fill = nil
	for _, o in ipairs(workspace:GetDescendants()) do
		if o.ClassName == "Highlight" and (o.FillTransparency or 0) < 0.95 then fill = o end
		if o.ClassName == "Beam" and o.Enabled then
			local a, b = o.Attachment0.CFrame, o.Attachment1.CFrame
			local h0, h1 = o.CurveSize0 or 0, o.CurveSize1 or 0
			print(table.concat({ "B", name, v3s(a.p), v3s(a.p + a.x * h0), v3s(b.p - b.x * h1), v3s(b.p), f(o.Width0), f(o.Width1), col(o.Color[1]), f(o.Transparency[1]), tostring(o.Segments or 10) }, "|"))
		elseif o:IsA("BasePart") and (o.Transparency or 0) < 0.98 and o.CFrame.p.Y < 3000 then
			local s = function(k) return tostring(o[k] or "") end
			print(table.concat({ "X", name, o.ClassName, s("Shape"), cfs(o.CFrame), v3s(o.Size), col(o.Color), f(o.Transparency), s("Material"), s("TopSurface") }, "|"))
		end
	end
	for _, m in ipairs(MON) do
		if not m.gone then
			print(table.concat({ "M", name, tostring(m.s), v3s(m.pos), f(m.yaw or 0), f(m.scale or 1), tostring(m.m or 1), if fill then col(fill.FillColor) .. "," .. f(1 - (fill.FillTransparency or 0)) else "" }, "|"))
		end
	end
end
local n = 0
local function play(label, fn, times)
	n += 1
	local t0 = FAKE_T
	fn()
	local i = 1
	while times[i] do
		FRAME(1 / 60)
		if FAKE_T - t0 >= times[i] - 1e-6 then
			dump(string.format("%02d_%02d", n, i), label .. string.format("  %.2f", FAKE_T - t0))
			i += 1
		end
	end
	RUN(3)
end
local function spec(r) -- first species of a rarity
	for i, s in ipairs(Config.Species) do if s.rarity == r and i % 8 ~= 0 then return i end end
	return 1
end
local GZ = -60 -- the lane floor is y = 0
local target = Instance.new("Model") target.Parent = workspace
local S = {}
function S.muzzle()
	for _, g in ipairs(ARG) do
		cam.CFrame = CFrame.lookAt(V(0, 9, -5), V(0, 4, -70))
		cam.FieldOfView = 60
		local from = (cam.CFrame * CFrame.new(1.1, -1.0, -3)).Position
		local d = cam.CFrame.LookVector
		play(Config.Guns[g].name, function()
			if OLD then Effects.Flash(from, 0.8) else Vfx.Muzzle(from, d, g) end
		end, { 0.034, 0.1, 0.2 })
	end
end
local function monView(s, h)
	local sp = Config.Species[s]
	MON = { { s = s, pos = V(0, 0, GZ), yaw = 0.5 } }
	cam.FieldOfView = 62
	cam.CFrame = CFrame.lookAt(V(4, h * 0.8 + 1.5, GZ + 7 + h * 1.1), V(-0.6, h * 0.45, GZ))
	return sp, V(0.4, h * 0.55, GZ + h * 0.2)
end
function S.impact()
	for _, a in ipairs(ARG) do -- { species, height }
		local sp, p = monView(a[1], a[2])
		play(sp.name, function()
			if OLD then Effects.Flash(p, 3.5) Effects.Burst(p, Color3.fromRGB(214, 168, 62), 0.9)
			else Vfx.Impact(p, { height = a[2], color = sp.color, color2 = sp.color2, gun = a[3] or 1, model = target, ground = 0, dir = V(0, 0, -1) }) end
		end, { 0.034, 0.084, 0.15, 0.25, 0.4 })
	end
end
function S.miss()
	for k, name in ipairs({ "miss", "too far", "too slow" }) do
		local sp, p = monView(1, 5)
		if k ~= 2 then MON = {} end
		if k == 1 then cam.CFrame = CFrame.lookAt(V(0, 9, GZ + 34), V(0, 1, GZ)) p = V(0, 0, GZ) end
		play(name, function()
			if OLD then
				if k == 1 then Effects.Flash(p, 6) else Effects.Burst(p, Color3.fromRGB(225, 225, 225), 0.6) end
			elseif k == 1 then Vfx.Miss(p, Color3.fromHex(Config.Biomes[1].ground)) elseif k == 2 then Vfx.TooFar(p) else Vfx.TooSlow(p) end
		end, { 0.034, 0.1, 0.2, 0.32, 0.45 })
	end
end
function S.catch()
	for _, r in ipairs(ARG) do
		local s = spec(r)
		local sp, p = monView(s, 5.5)
		local sw
		play(Config.Rarities[r].name .. ": " .. sp.name, function()
			if OLD then
				Effects.Burst(V(0, 3, GZ), sp.color, 1.2)
				-- the old vortex: 36 floating bars
				local t0 = FAKE_T
				local parts = {}
				local RG = { { 0.6, 0.12, 3.2, 3.6 }, { 2.6, -0.18, -2.4, 5 }, { 4.6, 0.1, 1.8, 6.2 } }
				for i, q in ipairs(RG) do for k = 1, 12 do
					local w = (k + i) % 2 == 0
					local b = Instance.new("Part") b.Material = Enum.Material.Neon b.Color = if w then Color3.fromRGB(245, 240, 255) else Color3.fromRGB(70, 25, 120)
					b.Transparency = if w then 0.35 else 0.25 b.Size = V(2 * math.pi * q[4] / 12 * 0.72, 0.35, 0.7) b.Parent = workspace
					table.insert(parts, { b, q, k / 12 * math.pi * 2 })
				end end
				local c = SERVICES.RunService.Heartbeat:Connect(function()
					for _, e in ipairs(parts) do local q = e[2]
						e[1].CFrame = CFrame.new(0, q[1], GZ) * CFrame.Angles(q[2], 0, 0) * CFrame.Angles(0, (FAKE_T - t0) * q[3] + e[3], 0) * CFrame.new(0, 0, -q[4]) end
				end)
				task.delay(1.3, function() c.Disconnect() for _, e in ipairs(parts) do e[1]:Destroy() end end)
			else
				Vfx.Catch(p, { rarity = r, color = sp.color, color2 = sp.color2, height = 5.5, ground = 0, model = target })
				sw = Vfx.Swirl(V(0, 0, GZ), { rarity = r, color = sp.color, color2 = sp.color2, scale = 1 })
				task.delay(1.3, function() sw:Stop() end)
			end
		end, { 0.05, 0.134, 0.25, 0.42, 0.65, 0.95 })
	end
end
function S.reveal()
	for _, a in ipairs(ARG) do -- { label, rarity, size, mutation }
		local s = spec(a[2])
		local sc = Config.Sizes[a[3]].scale
		local h = 5.5 * sc
		local sp = monView(s, h)
		MON[1].scale, MON[1].m = sc, a[4]
		local rar = Config.Rarities[a[2]]
		local mid = V(0, h * 0.5, GZ)
		local rays = if OLD then nil else Vfx.Rays(mid, { rarity = a[2], color = rar.color, r = h * 1.6 })
		RUN(0.4)
		play(a[1], function()
			if OLD then Effects.Burst(V(0, h * 0.8, GZ), Config.Mutations[a[4]].color, 1.3)
			else Vfx.Reveal(mid, { height = h, rarity = a[2], color = sp.color, color2 = sp.color2, z = a[3], m = a[4], ground = 0 })
				task.delay(1.5, function() rays:Stop() end) end
		end, { 0.05, 0.134, 0.3, 0.45, 0.6, 0.9 })
	end
end
function S.egg()
	cam.FieldOfView = 55
	cam.CFrame = CFrame.lookAt(V(3, 5.5, GZ + 14), V(0, 3, GZ))
	local egg = Instance.new("Part") egg.Name = "Egg" egg.Shape = "EGG" egg.Size = V(4.4, 5.6, 4.4) egg.CFrame = CFrame.new(0, 2.8, GZ) egg.Color = Color3.fromRGB(238, 226, 204) egg.Parent = workspace
	local c = Config.Rarities[4].color
	for k = 1, 3 do
		play("crack " .. k, function()
			if not OLD then Vfx.EggCrack(V(0, 2.8, GZ), k, 2.4, c) end
		end, { 0.05, 0.117, 0.2, 0.3 })
	end
	play("hatch", function()
		egg:Destroy()
		if OLD then Effects.Flash(V(0, 2.8, GZ), 17, Color3.new(1, 1, 1)) Effects.Burst(V(0, 2.8, GZ), c, 1.5) else Effects.Flash(V(0, 2.8, GZ), 16, c) Effects.Burst(V(0, 2.8, GZ), c, 1.5) end
	end, { 0.05, 0.117, 0.2, 0.3 })
end
function S.train()
	cam.FieldOfView = 70
	cam.CFrame = CFrame.lookAt(V(18, 13, GZ + 19), V(-2, 3, GZ))
	for _, a in ipairs(ARG) do -- { dummy, taps already done }
		local d = Config.Dummies[a[1]]
		local b = {}
		for _, q in ipairs({ { V(2.4, 3, 1.4), V(0, 3.4, GZ) }, { V(1.6, 1.6, 1.6), V(0, 5.8, GZ) }, { V(5, 0.7, 0.7), V(0, 4.2, GZ) }, { V(0.8, 2, 0.8), V(0, 1, GZ) } }) do
			local p = Instance.new("Part") p.Size = q[1] p.CFrame = CFrame.new(q[2]) p.Color = d.color p.TopSurface = Enum.SurfaceType.Studs p.Material = Enum.Material.Plastic p.Parent = workspace table.insert(b, p)
		end
		local p = V(0, 4.4, GZ + 0.8)
		if not OLD then for _ = 1, a[2] do Vfx.TrainHit(p, a[1], true) FRAME(0.12) end end
		play(d.name .. (if a[2] > 0 then " tap " .. a[2] + 1 else ""), function()
			local from = V(6, 5, GZ + 11)
			if OLD then Effects.Tracer(from, p, Color3.fromRGB(58, 160, 255)) Effects.Burst(p, d.color, 0.4)
			else Vfx.Muzzle(from, (p - from).Unit, 1, { size = 0.1 }) Effects.Tracer(from, p, Color3.fromRGB(58, 160, 255)) Vfx.TrainHit(p, a[1], true) end
		end, { 0.034, 0.084, 0.15, 0.25, 0.4 })
		for _, x in ipairs(b) do x:Destroy() end
	end
end
function S.big()
	cam.FieldOfView = 70
	cam.CFrame = CFrame.lookAt(V(-14, 46, -14), V(-14, 12, 34))
	play("pen upgrade", function() if not OLD then Vfx.PenUpgrade(CFrame.new(ARG.x or 0, 12.4, 36), V(71, 1, 40)) end end, { 0.05, 0.12, 0.3, 0.6, 0.85 })
	cam.CFrame = CFrame.lookAt(V(0, 12, 0), V(0, 6, -60))
	local b = Config.Biomes[2]
	play("zone unlocked", function() if not OLD then Vfx.ZoneUnlocked(Color3.fromHex(b.ground), Color3.fromHex(b.path)) end end, { 0.05, 0.12, 0.3, 0.6, 0.85 })
end
S[SCENE]()
