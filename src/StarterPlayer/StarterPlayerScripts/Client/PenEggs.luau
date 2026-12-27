-- Snipe for Monsters :: placed eggs in the pens (v14, client visuals). The server keeps one invisible part per egg
-- (PlotService.RenderEggs, tag "SFMPenEgg", attributes EggKind / Slot / PlotIndex / Fresh / Gone + the "Open"
-- prompt); this module builds the egg (Shared/EggModels) on its nest for everyone and brings it to life:
--   idle wobble + small hops; excited (big hops, brighter glow, rattle) while the plot's owner stands next to it;
--   Monster Egg: pulsing cracks, blinking eyes, green mist. Rainbow Egg: flowing ribbons, orbiting stars, sparkles,
--   rainbow ring on the ground. Drop-in with squash + dust when just placed, shell burst when someone else opens one.
-- Cost: the egg is one anchored root with welded parts (one CFrame per frame); effects only near the camera and by
-- FxTier: FULL (110 studs) everything, LITE (70 studs) motion + light, OFF / far = a still egg.
-- API: Init(), Spot(plot, slot) -> ground CFrame (front -Z), SceneStart(plot, slot) (hatch scene takes over: the real
-- egg and the plot's pen pets are hidden, the nest stays), SceneEnd().
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local EggModels = require(Shared:WaitForChild("EggModels"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local FxTier = require(script.Parent:WaitForChild("FxTier"))

local PenEggs = {}

local TAG = "SFMPenEgg"
local TAU = math.pi * 2
local NEAR_OWNER = 13
local DROP_T, DROP_H = 0.42, 13
local HOP_T = 0.36

local player = Players.LocalPlayer
local recs: { [Instance]: any } = {}
local bits: { any } = {} -- flying shell pieces
local scene: any = nil -- { nest, pets, petsParent }
local folder: Folder? = nil
local started = false

local function getFolder(): Folder
	if not folder or not folder.Parent then
		local f = Instance.new("Folder")
		f.Name = "ClientEggs"
		f.Parent = workspace
		folder = f
	end
	return folder :: Folder
end

function PenEggs.Spot(plot: number, slot: number): CFrame
	local s: Vector3 = Config.EggSpots[slot] or Config.EggSpots[1]
	-- the face looks out over the front fence, turned a little toward the walk-in opening
	return Config.PlotOrigin(plot) * CFrame.lookAt(s, Vector3.new(s.X * 0.45, s.Y, s.Z - 20))
end

local function isOwn(plot: any): boolean
	return plot ~= nil and plot == player:GetAttribute("PlotIndex")
end

local function plotModel(plot: number): Instance?
	local plots = workspace:FindFirstChild("Plots")
	return plots and plots:FindFirstChild("Plot" .. plot)
end

----------------------------------------------------------------------------
-- building
----------------------------------------------------------------------------
local function fxPart(name: string, size: Vector3, cf: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Size = size
	p.CFrame = cf
	p.Color = color
	return p
end

local function emitter(parent: Instance, name: string, texture: string, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = "rbxasset://textures/particles/" .. texture
	e.Enabled = false
	for k, v in pairs(props) do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

local function label(root: BasePart, kind: string)
	local g = Instance.new("BillboardGui")
	g.Name = "EggName"
	g.Size = UDim2.fromScale(5.5, 0.85)
	g.StudsOffsetWorldSpace = Vector3.new(0, EggModels.HEIGHT + 1.35, 0)
	g.MaxDistance = 70
	g.LightInfluence = 0
	g.ResetOnSpawn = false
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = Config.Eggs[kind].name
	t.TextColor3 = Color3.new(1, 1, 1)
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Color = Color3.fromRGB(20, 18, 30)
	s.Parent = t
	local gr = Instance.new("UIGradient")
	gr.Color = if kind == "Rainbow" then ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("ff7a7a")), ColorSequenceKeypoint.new(0.3, Color3.fromHex("ffe066")),
			ColorSequenceKeypoint.new(0.6, Color3.fromHex("72e8a0")), ColorSequenceKeypoint.new(1, Color3.fromHex("9ab8ff")) })
		else ColorSequence.new(Color3.fromHex("d8ff7a"), Color3.fromHex("5fe05a"))
	gr.Parent = t
	t.Parent = g
	g.Adornee = root
	g.Parent = root
end

local function build(holder: BasePart): any
	local kind = holder:GetAttribute("EggKind")
	local slot, plot = holder:GetAttribute("Slot"), holder:GetAttribute("PlotIndex")
	if type(kind) ~= "string" or not Config.Eggs[kind] or type(slot) ~= "number" or type(plot) ~= "number" then
		return nil
	end
	local ground = PenEggs.Spot(plot, slot)
	local base = ground * CFrame.new(0, EggModels.NEST_H, 0)
	local rec: any = {
		holder = holder, kind = kind, slot = slot, plot = plot, ground = ground, base = base,
		level = -1, checkAt = 0, colorAt = 0, excite = 0, exciteGoal = 0, ph = slot * 1.7 + plot * 0.9, hopAt = -10,
		nextHop = os.clock() + 1 + slot * 0.8, blinkAt = os.clock() + 2, eyesOpen = true, squashed = false,
		welds = {}, cracks = {}, eyes = {}, ribbons = {}, ring = {}, stars = {}, emitters = {},
	}
	local nest = EggModels.BuildNest(kind)
	nest:PivotTo(ground)
	nest.Parent = getFolder()
	rec.nest = nest

	local model = EggModels.Build(kind)
	model:PivotTo(base)
	local root = model.PrimaryPart :: BasePart
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p ~= root then
			local w = Instance.new("Weld")
			w.Part0 = root
			w.Part1 = p
			w.C0 = root.CFrame:ToObjectSpace(p.CFrame)
			w.Parent = p
			p.Massless = true
			p.Anchored = false
			table.insert(rec.welds, { w = w, p = p, c0 = w.C0, size = p.Size })
			if p.Name == "Crack" then
				table.insert(rec.cracks, p)
			elseif p.Name == "Eye" or p.Name == "Pupil" then
				table.insert(rec.eyes, p)
			elseif p.Name == "Ribbon" then
				table.insert(rec.ribbons, p)
			end
		end
	end
	rec.model, rec.root = model, root
	rec.rootRel = base:ToObjectSpace(root.CFrame)

	local mid = Instance.new("Attachment")
	mid.Position = Vector3.new(0, EggModels.HEIGHT * 0.5, 0)
	mid.Parent = root
	local light = Instance.new("PointLight")
	light.Color = EggModels.Glow[kind]
	light.Range = 11
	light.Brightness = 0
	light.Shadows = false
	light.Enabled = false
	light.Parent = mid
	rec.light = light
	rec.dust = emitter(root, "Dust", "smoke_main.dds", {
		Rate = 0, Color = ColorSequence.new(Color3.fromRGB(235, 230, 215)), Size = NumberSequence.new(0.8, 2.2), Transparency = NumberSequence.new(0.35, 1),
		Lifetime = NumberRange.new(0.4, 0.75), Speed = NumberRange.new(6, 10), SpreadAngle = Vector2.new(85, 85), Drag = 5,
	})
	label(root, kind)

	local fx = Instance.new("Folder")
	fx.Name = "Fx"
	if kind == "Rainbow" then
		table.insert(rec.emitters, emitter(mid, "Sparkles", "sparkles_main.dds", {
			Rate = 5, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("ffd6fa")), LightEmission = 1, Size = NumberSequence.new(0.45, 0),
			Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(2.5, 4), SpreadAngle = Vector2.new(180, 180), Drag = 1.5,
		}))
		local N, rr = 14, EggModels.NEST_R + 0.45
		for k = 1, N do
			local p = fxPart("Ring", Vector3.new(TAU * rr / N * 0.9, 0.12, 0.42), ground * CFrame.Angles(0, k / N * TAU, 0) * CFrame.new(0, 0.07, -rr),
				Color3.fromHSV(k / N, 0.7, 1))
			p.Parent = fx
			table.insert(rec.ring, p)
		end
		for k = 1, 4 do
			local p = fxPart("Star", Vector3.new(0.34, 0.34, 0.34), base, Color3.fromHSV(k / 4, 0.45, 1))
			table.insert(rec.stars, p)
		end
	else
		local mist = fxPart("Mist", Vector3.new(4.6, 0.2, 4.6), ground * CFrame.new(0, 0.3, 0), Color3.new(1, 1, 1))
		mist.Transparency = 1
		mist.Parent = fx
		table.insert(rec.emitters, emitter(mist, "MistFx", "smoke_main.dds", {
			Rate = 6, Color = ColorSequence.new(Color3.fromHex("8dff6a"), Color3.fromHex("2f9a4a")), LightEmission = 0.35, Size = NumberSequence.new(1.2, 2.6),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.72), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(1.6, 2.6), Speed = NumberRange.new(0.3, 0.9), RotSpeed = NumberRange.new(-25, 25), SpreadAngle = Vector2.new(50, 50),
		}))
	end
	fx.Parent = getFolder()
	rec.fx = fx
	if holder:GetAttribute("Fresh") == true then
		rec.dropAt = os.clock()
		root.CFrame = base * CFrame.new(0, DROP_H, 0) * rec.rootRel
	end
	model.Parent = getFolder()
	return rec
end

local function destroyRec(rec: any, keepNest: boolean?)
	if recs[rec.holder] == rec then
		recs[rec.holder] = nil
	end
	if rec.conn then
		rec.conn:Disconnect()
	end
	rec.dead = true
	rec.model:Destroy()
	rec.fx:Destroy()
	for _, p in ipairs(rec.stars) do
		p:Destroy()
	end
	if not keepNest then
		rec.nest:Destroy()
	end
end

-- shell pieces in the egg's own colours (someone else's egg hatched)
local function burst(rec: any)
	local at = rec.base.Position + Vector3.new(0, EggModels.HEIGHT * 0.5, 0)
	Effects.PlayAt("egg_hatch", at, 1, 0.7)
	if rec.level < 1 then
		return
	end
	Effects.Burst(at, EggModels.Glow[rec.kind], 1.1)
	local src = {}
	for _, w in ipairs(rec.welds) do
		if w.p.Transparency < 0.9 then
			table.insert(src, w.p)
		end
	end
	for _ = 1, if rec.level >= 2 then 14 else 7 do
		local s = src[math.random(1, math.max(1, #src))]
		local a = math.random() * TAU
		local p = fxPart("Piece", Vector3.new(0.8, 0.6, 0.3), CFrame.new(at), if s then s.Color else EggModels.Glow[rec.kind])
		p.Material = Enum.Material.Plastic
		for _, f in ipairs({ "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }) do
			(p :: any)[f] = Enum.SurfaceType.Studs -- LEGO bricks
		end
		p.Parent = getFolder()
		table.insert(bits, { p = p, o = at, v = Vector3.new(math.cos(a) * 9, 9 + math.random() * 8, math.sin(a) * 9), t0 = os.clock(), spin = math.random() * 8 + 3,
			floor = rec.ground.Position.Y + 0.3 })
	end
end

----------------------------------------------------------------------------
-- animation
----------------------------------------------------------------------------
-- squash (q > 0) / stretch about the ground, for the short moments after a landing
local function squash(rec: any, q: number)
	local still = math.abs(q) < 0.004
	if still and not rec.squashed then
		return
	end
	rec.squashed = not still
	local sy, sx = 1 - q, 1 + q * 0.7
	if still then
		sy, sx = 1, 1
	end
	for _, e in ipairs(rec.welds) do
		local c: CFrame, z: Vector3 = e.c0, e.size
		local X, Y, Z = c.RightVector, c.UpVector, c.LookVector
		local pos = c.Position
		e.w.C0 = CFrame.new(pos.X * sx, pos.Y * sy, pos.Z * sx) * c.Rotation
		e.p.Size = Vector3.new(z.X * (sx + (sy - sx) * X.Y * X.Y), z.Y * (sx + (sy - sx) * Y.Y * Y.Y), z.Z * (sx + (sy - sx) * Z.Y * Z.Y))
	end
end

local function ownerNear(rec: any): boolean
	local m = plotModel(rec.plot)
	local uid = m and m:GetAttribute("OwnerUserId")
	local plr = if type(uid) == "number" then Players:GetPlayerByUserId(uid) else nil
	local hrp = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	return hrp ~= nil and hrp:IsA("BasePart") and (hrp.Position - rec.base.Position).Magnitude < NEAR_OWNER
end

local function setLevel(rec: any, level: number)
	if rec.level == level then
		return
	end
	rec.level = level
	rec.light.Enabled = level >= 1
	for _, e in ipairs(rec.emitters) do
		e.Enabled = level >= 2
	end
	for _, p in ipairs(rec.stars) do
		p.Parent = if level >= 2 then rec.fx else nil
	end
	if level == 0 then
		-- a still egg: rest pose, eyes open
		squash(rec, 0)
		rec.root.CFrame = rec.base * rec.rootRel
		for _, p in ipairs(rec.eyes) do
			p.Transparency = 0
		end
	end
end

local function stepRec(rec: any, now: number, dt: number, camPos: Vector3?)
	if now >= rec.checkAt then
		rec.checkAt = now + 0.25
		local pr = rec.holder:FindFirstChildOfClass("ProximityPrompt")
		if pr then
			pr.Enabled = isOwn(rec.plot) -- only the owner sees "Open" (the server checks again)
		end
		local dist = if camPos then (camPos - rec.base.Position).Magnitude else 0
		local tier = FxTier.Get()
		setLevel(rec, if tier == "FULL" and dist < 110 then 2 elseif tier ~= "OFF" and dist < 70 then 1 else 0)
		rec.exciteGoal = if rec.level > 0 and ownerNear(rec) then 1 else 0
	end
	-- drop-in (also played on LITE / OFF: it is the feedback for PLACE)
	if rec.dropAt then
		local a = now - rec.dropAt
		if a < DROP_T then
			local u = a / DROP_T
			rec.root.CFrame = rec.base * CFrame.new(0, DROP_H * (1 - u * u), 0) * CFrame.Angles(0, (1 - u) * 2.5, 0) * rec.rootRel
			return
		end
		if not rec.landed then
			rec.landed = true
			rec.root.CFrame = rec.base * rec.rootRel
			local g = rec.ground.Position
			Effects.PlayAt("egg_plop", g, 1, 0.9)
			if rec.level > 0 then
				rec.dust:Emit(if rec.level >= 2 then 18 else 8)
				Effects.Burst(g + Vector3.new(0, 1, 0), EggModels.Glow[rec.kind], 0.9)
			end
		end
		a -= DROP_T
		if a < 0.7 then
			squash(rec, 0.34 * math.exp(-a / 0.14) * math.cos(a * 24))
			return
		end
		squash(rec, 0)
		rec.dropAt = nil
	end
	if rec.level < 1 then
		return
	end
	rec.excite += (rec.exciteGoal - rec.excite) * math.min(1, dt * 5)
	local e = rec.excite
	-- wobble + hops
	if now >= rec.nextHop then
		rec.hopAt = now
		rec.nextHop = now + (if e > 0.5 then 0.85 + math.random() * 0.4 else 4 + math.random() * 3)
		rec.hopH = 0.12 + 0.55 * e
		if e > 0.5 and isOwn(rec.plot) then
			Effects.PlayAt("egg_wiggle", rec.base.Position, 0.9, 0.55)
		end
	end
	local t = now + rec.ph
	local y = 0
	local hu = (now - rec.hopAt) / HOP_T
	if hu < 1 then
		y = 4 * (rec.hopH or 0) * hu * (1 - hu)
	end
	local roll = 0.035 * math.sin(t * 2.1) + 0.075 * e * math.sin(t * 13)
	local pitch = 0.02 * math.sin(t * 1.6 + 1) + 0.03 * e * math.sin(t * 9)
	local turn = 0
	if rec.kind == "Rainbow" then -- light as a balloon: it floats and turns
		y += 0.16 + 0.1 * math.sin(t * 1.5)
		turn = 0.35 * math.sin(t * 0.55) + 0.12 * e * math.sin(t * 5)
		roll *= 0.7
	else -- something knocks against the shell from inside: two blows, a pause, then another
		local k = (t % 5.2) / 0.16
		for _, at in ipairs({ 0, 1.9, 5.6 }) do
			local q = k - at
			if q > 0 and q < 3 then
				local b = math.exp(-1.7 * q) * math.sin(q * 5) * (0.5 + 0.5 * e)
				roll += 0.11 * b * (if at == 1.9 then -1 else 1)
				pitch += 0.05 * b
			end
		end
	end
	rec.root.CFrame = rec.base * CFrame.new(0, y, 0) * CFrame.Angles(pitch, turn, roll) * rec.rootRel
	local pulse = 0.5 + 0.5 * math.sin(t * (2.4 + 4 * e))
	rec.light.Brightness = 0.5 + 0.7 * pulse + 1.4 * e
	-- colours at a low rate
	if now >= rec.colorAt then
		rec.colorAt = now + (if rec.level >= 2 then 0.08 else 0.25)
		if #rec.cracks > 0 then
			local g = EggModels.Glow[rec.kind]
			local c = if e > 0.05 then g:Lerp(Color3.new(1, 1, 1), 0.45 * pulse * e) else g
			c = Color3.fromRGB(28, 120, 40):Lerp(c, math.min(1, 0.35 + 0.65 * pulse + 0.5 * e))
			for _, p in ipairs(rec.cracks) do
				p.Color = c
			end
		end
		for _, p in ipairs(rec.ribbons) do
			p.Color = EggModels.RibbonColor(p:GetAttribute("Hue") or 0, now * (1 + e))
		end
		for k, p in ipairs(rec.ring) do
			p.Color = Color3.fromHSV((k / #rec.ring + now * 0.12) % 1, 0.7, 1)
		end
	end
	-- eyes: look out for a while, blink, hide for a moment
	if #rec.eyes > 0 and now >= rec.blinkAt then
		rec.eyesOpen = not rec.eyesOpen
		rec.blinkAt = now + (if rec.eyesOpen then 1.2 + math.random() * 3 elseif math.random() < 0.3 and e < 0.5 then 1.8 else 0.13)
		for _, p in ipairs(rec.eyes) do
			p.Transparency = if rec.eyesOpen then 0 else 1
		end
	end
	if rec.level >= 2 then
		for k, p in ipairs(rec.stars) do
			local a = now * (1.1 + e) + k / #rec.stars * TAU
			p.CFrame = rec.ground * CFrame.new(math.cos(a) * 2.9, 3 + math.sin(now * 1.7 + k * 2) * 0.9, math.sin(a) * 2.9)
				* CFrame.Angles(math.pi / 4 + a, now * 3 + k, math.pi / 4)
		end
	end
end

local function step(dt: number)
	local now = os.clock()
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	for _, rec in pairs(recs) do
		if not rec.held then
			local ok, err = pcall(stepRec, rec, now, dt, camPos)
			if not ok then
				warn("[PenEggs]", err)
				rec.held = true
			end
		end
	end
	for i = #bits, 1, -1 do
		local b = bits[i]
		local a = now - b.t0
		if a > 1.1 then
			b.p:Destroy()
			table.remove(bits, i)
		else
			local pos = b.o + b.v * a - Vector3.new(0, 24 * a * a, 0)
			b.p.CFrame = CFrame.new(pos.X, math.max(b.floor, pos.Y), pos.Z) * CFrame.Angles(a * b.spin, a * b.spin * 0.7, 0)
			b.p.Transparency = math.clamp((a - 0.7) / 0.4, 0, 1)
		end
	end
end

----------------------------------------------------------------------------
-- tracking + hatch scene
----------------------------------------------------------------------------
local function onGone(rec: any)
	if rec.dead or rec.held then
		return
	end
	local pr = rec.holder:FindFirstChildOfClass("ProximityPrompt")
	if pr then
		pr.Enabled = false
	end
	if isOwn(rec.plot) then
		rec.held = true -- our own egg: it stands still until the hatch scene takes over (or the part goes away)
		squash(rec, 0)
	else
		burst(rec)
		destroyRec(rec)
	end
end

local function add(inst: Instance)
	if recs[inst] or not inst:IsA("BasePart") or not inst:IsDescendantOf(workspace) or inst:GetAttribute("Gone") then
		return
	end
	local ok, rec = pcall(build, inst)
	if not ok or not rec then
		warn("[PenEggs] could not build an egg:", rec)
		return
	end
	recs[inst] = rec
	rec.conn = inst:GetAttributeChangedSignal("Gone"):Connect(function()
		onGone(rec)
	end)
end

local function remove(inst: Instance)
	local rec = recs[inst]
	if rec then
		destroyRec(rec)
	end
end

function PenEggs.SceneEnd()
	local s = scene
	if not s then
		return
	end
	scene = nil
	if s.nest then
		s.nest:Destroy()
	end
	if s.pets and s.petsParent and s.petsParent.Parent then
		s.pets.Parent = s.petsParent
	end
end

function PenEggs.SceneStart(plot: number, slot: number, kind: string?)
	PenEggs.SceneEnd()
	local s: any = {}
	scene = s
	-- prefer the egg that is just hatching (a new one may already stand in the same spot)
	local found = nil
	for _, rec in pairs(recs) do
		if rec.plot == plot and rec.slot == slot and (not found or rec.held) then
			found = rec
		end
	end
	if found then
		s.nest = found.nest
		destroyRec(found, true)
	else
		s.nest = EggModels.BuildNest(kind or "Scaled")
		s.nest:PivotTo(PenEggs.Spot(plot, slot))
		s.nest.Parent = getFolder()
	end
	-- the pen's pets step out of the picture on this client (the new one is already among them: no spoiler)
	local m = plotModel(plot)
	local pets = m and m:FindFirstChild("PenMonsters")
	if pets then
		s.pets, s.petsParent = pets, m
		pets.Parent = nil
	end
end

function PenEggs.Init()
	if started then
		return
	end
	started = true
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	for _, inst in ipairs(CollectionService:GetTagged(TAG)) do
		task.spawn(add, inst)
	end
	RunService.Heartbeat:Connect(step)
end

-- (tests)
PenEggs._Recs = recs
PenEggs._Step = step

return PenEggs
