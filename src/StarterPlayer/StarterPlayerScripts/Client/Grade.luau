-- Snipe for Monsters :: Grade — client colour grading (the game's colour script, LIVING_WORLD.md section c).
--
-- Owns (client-side only, no instances created/destroyed at runtime after Init):
--   * the server's Lighting effects (Server/Atmosphere.luau names them SFM_Atmosphere / SFM_CC / SFM_Bloom /
--     SFM_SunRays): their properties are driven here every 1/30 s, but only written when they change. Lighting
--     changes made by a LocalScript only affect this player.
--   * v18: Lighting.Brightness / ExposureCompensation / Ambient / OutdoorAmbient / ColorShift_Top (sun and shade)
--   * base grade: LOBBY while on the plots; while sniping, the per-biome grade at the scope camera's z, cross-faded
--     over 30 studs at each biome boundary (+ denser, closer fog so biomes behind the target fall off).
--   * beats on top: Grade.Push(name) / Grade.Pop(name) (held), Grade.Flash(name) (auto-release). Names and
--     values: GradeData.Beats (target, shot, hit, catch, dice, hatch, reveal, lucky).
--   * one target Highlight (Grade.SetTarget(model?)) and one reveal spotlight (Grade.Spotlight(model?, color?)).
--   * figure-ground pass: voxel monsters whose colour matches their floor (green Blobbit on a green floor) get a
--     +12% value lift and a darker feet/belly band, client-side, once per model.
-- Mode is detected by itself (ModeController.GetMode() == "snipe" + ModeController.ScopeCamPos()), so the biome
-- grade works with no hooks; Grade.Push("scope") forces scope mode for other cameras (e.g. a bullet cam).
-- Budget: one Heartbeat callback, ~0.02 ms (a few dozen number ops, property writes only on change).
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GradeData = require(script.Parent:WaitForChild("GradeData"))

local Config: any = nil
pcall(function()
	Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
end)

local Grade = {}

local TICK = 1 / 30
local BASE_TAU = 0.35 -- seconds: base grade follows its goal (biome crossing ~0.8 s to 90 %)

local atm: Atmosphere? = nil
local cc: ColorCorrectionEffect? = nil
local bloom: BloomEffect? = nil
local rays: SunRaysEffect? = nil

-- beats: count = Push depth, w = current weight, holdUntil = auto release time (Flash)
type Beat = { count: number, w: number, holdUntil: number? }
local beats: { [string]: Beat } = {}
local cur: GradeData.G? = nil -- smoothed base grade
local forced = 0 -- Push("scope") depth
local MC: any = nil
local mcTried = false
local acc = 0
local lastWritten: { [string]: any } = {}
local rewriteAt = 0

local function C3(a: { number }): Color3
	return Color3.new(a[1], a[2], a[3])
end

----------------------------------------------------------------------------
-- instances
----------------------------------------------------------------------------
local LOCAL_ATTR = "SFMLocal" -- marks fallbacks made by this client (replaced when the server's effect replicates)
local function findEffects()
	local function get(name: string, class: string): any
		local o = Lighting:FindFirstChild(name)
		if o and o:IsA(class) then
			return o
		end
		return Lighting:FindFirstChildOfClass(class)
	end
	atm = get("SFM_Atmosphere", "Atmosphere")
	cc = get("SFM_CC", "ColorCorrectionEffect")
	bloom = get("SFM_Bloom", "BloomEffect")
	rays = get("SFM_SunRays", "SunRaysEffect")
	-- server effects missing (old place / Studio without the server script): make local ones once
	if not atm then
		local a = Instance.new("Atmosphere")
		a.Name = "SFM_Atmosphere"
		a:SetAttribute(LOCAL_ATTR, true)
		a.Parent = Lighting
		atm = a
	end
	if not cc then
		local c = Instance.new("ColorCorrectionEffect")
		c.Name = "SFM_CC"
		c:SetAttribute(LOCAL_ATTR, true)
		c.Parent = Lighting
		cc = c
	end
	if not bloom then
		local b = Instance.new("BloomEffect")
		b.Name = "SFM_Bloom"
		b:SetAttribute(LOCAL_ATTR, true)
		b.Parent = Lighting
		bloom = b
	end
end

local function set(obj: any, key: string, prop: string, v: any, eps: number?)
	if not obj then
		return
	end
	local last = lastWritten[key]
	if last ~= nil then
		if type(v) == "number" then
			if math.abs(v - last) < (eps or 0.002) then
				return
			end
		elseif typeof(v) == "Color3" then
			if math.abs(v.R - last.R) + math.abs(v.G - last.G) + math.abs(v.B - last.B) < 0.006 then
				return
			end
		end
	end
	lastWritten[key] = v
	pcall(function()
		obj[prop] = v
	end)
end

local function write(g: GradeData.G)
	if not (atm and atm.Parent) or not (cc and cc.Parent) then
		findEffects()
		table.clear(lastWritten)
	end
	set(Lighting, "liSun", "Brightness", g.sun, 0.01)
	set(Lighting, "liExp", "ExposureCompensation", g.exposure, 0.005)
	set(Lighting, "liAmb", "Ambient", C3(g.ambient))
	set(Lighting, "liOut", "OutdoorAmbient", C3(g.outdoor))
	set(Lighting, "liTop", "ColorShift_Top", C3(g.shift))
	set(cc, "ccTint", "TintColor", C3(g.tint))
	set(cc, "ccSat", "Saturation", g.sat)
	set(cc, "ccCon", "Contrast", g.contrast)
	set(cc, "ccBri", "Brightness", g.bright)
	set(bloom, "blInt", "Intensity", g.bloom)
	set(bloom, "blSize", "Size", g.bloomSize, 0.5)
	set(bloom, "blThr", "Threshold", g.bloomThreshold, 0.01)
	set(rays, "rays", "Intensity", g.rays, 0.002)
	set(atm, "atCol", "Color", C3(g.atmColor))
	set(atm, "atDec", "Decay", C3(g.atmDecay))
	set(atm, "atDen", "Density", g.density)
	set(atm, "atOff", "Offset", g.offset)
	set(atm, "atHaze", "Haze", g.haze, 0.01)
	set(atm, "atGlare", "Glare", g.glare, 0.01)
	set(atm, "atStart", "StartDistance", g.start, 0.5) -- newer engine property; pcall'd in set()
end

----------------------------------------------------------------------------
-- mode
----------------------------------------------------------------------------
local function modeController(): any
	if MC or mcTried then
		return MC
	end
	local inst = script.Parent:FindFirstChild("ModeController")
	if inst then
		mcTried = true
		local ok, m = pcall(require, inst)
		if ok and type(m) == "table" then
			MC = m
		end
	end
	return MC
end

local function laneParams(): (number, number)
	local L = Config and Config.Layout
	if type(L) == "table" then
		return tonumber(L.LaneStart) or GradeData.LaneStart, tonumber(L.BiomeLen) or GradeData.BiomeLen
	end
	return GradeData.LaneStart, GradeData.BiomeLen
end

-- "scope" + camera z, or "lobby"
local preview: number? = nil -- LookTune: show this zone's look without scoping
local function currentMode(): (string, number?)
	if preview then
		local z0, len = laneParams()
		return "scope", z0 - (preview - 0.5) * len
	end
	local mc = modeController()
	if mc then
		local ok, pos = pcall(function()
			if mc.GetMode and mc.GetMode() == "snipe" and mc.ScopeCamPos then
				return mc.ScopeCamPos()
			end
			return nil
		end)
		if ok and typeof(pos) == "Vector3" then
			return "scope", pos.Z
		end
	end
	if forced > 0 then
		local cam = workspace.CurrentCamera
		if cam then
			return "scope", math.min(cam.CFrame.Position.Z, -1)
		end
	end
	return "lobby", nil
end

----------------------------------------------------------------------------
-- tick
----------------------------------------------------------------------------
local function step(dt: number)
	local now = os.clock()
	if now >= rewriteAt then -- a late server value (Atmosphere.Apply after we joined) must not stay
		rewriteAt = now + 5
		table.clear(lastWritten)
	end
	-- beat weights
	local weights: { [string]: number } = {}
	for name, b in pairs(beats) do
		local def = GradeData.Beats[name]
		if b.holdUntil and now >= b.holdUntil then
			b.holdUntil = nil
			b.count = 0
		end
		local on = b.count > 0
		local T = if on then (def and def.inT or 0.3) else (def and def.outT or 0.4)
		local goal = if on then 1 else 0
		local k = math.min(1, dt / math.max(T, 0.01))
		if goal > b.w then
			b.w = math.min(goal, b.w + k)
		else
			b.w = math.max(goal, b.w - k)
		end
		if b.w <= 0 and not on then
			beats[name] = nil
		else
			-- ease (sine in/out) so flashes don't look linear
			weights[name] = 0.5 - 0.5 * math.cos(math.pi * b.w)
		end
	end
	-- base grade toward its goal
	local mode, z = currentMode()
	local z0, len = laneParams()
	local goal = GradeData.Compute(mode, z, nil, z0, len)
	if not cur then
		cur = goal
	else
		cur = GradeData.Mix(cur :: GradeData.G, goal, 1 - math.exp(-dt / BASE_TAU))
	end
	write(GradeData.ApplyBeats(cur :: GradeData.G, weights))
end

----------------------------------------------------------------------------
-- LookTune (admins): show the look of zone b, nil = normal
function Grade.Preview(b: number?)
	preview = b
end

----------------------------------------------------------------------------
-- public API (hooks for ModeController / Cinematic / EggShow / UI.Dice / Ambience)
----------------------------------------------------------------------------
-- hold a beat on (stackable; every Push needs a Pop)
function Grade.Push(name: string)
	local b = beats[name]
	if not b then
		b = { count = 0, w = 0 }
		beats[name] = b
	end
	b.count += 1
	if name == "scope" then
		forced += 1
	end
end

function Grade.Pop(name: string)
	local b = beats[name]
	if b and b.count > 0 then
		b.count -= 1
	end
	if name == "scope" then
		forced = math.max(0, forced - 1)
	end
end

-- release every hold of a beat (e.g. on leaving a mode early)
function Grade.Clear(name: string)
	local b = beats[name]
	if b then
		b.count = 0
		b.holdUntil = nil
	end
	if name == "scope" then
		forced = 0
	end
end

-- one-shot: rises over inT, holds for `hold` (or the beat's own hold, default 0.12 s), falls over outT
function Grade.Flash(name: string, hold: number?)
	local def = GradeData.Beats[name]
	local b = beats[name]
	if not b then
		b = { count = 0, w = 0 }
		beats[name] = b
	end
	b.count = math.max(b.count, 1)
	b.holdUntil = os.clock() + (def and def.inT or 0.03) + (hold or (def and def.hold) or 0.12)
end

----------------------------------------------------------------------------
-- target Highlight (one, moved by Adornee) + reveal spotlight (one Highlight + one PointLight host)
----------------------------------------------------------------------------
local fxFolder: Folder? = nil
local targetHL: Highlight? = nil
local spotHL: Highlight? = nil
local spotHost: Part? = nil
local spotLight: PointLight? = nil
local spotModel: Model? = nil

local function ensureFx()
	if fxFolder and fxFolder.Parent then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "SFM_GradeFX"
	-- Highlights: Adornee is always set while Enabled (an unset Adornee would highlight the empty folder)
	local h = Instance.new("Highlight")
	h.Name = "TargetRim"
	h.Enabled = false
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.FillTransparency = 1
	h.OutlineColor = Color3.fromHex("1B2034")
	h.OutlineTransparency = 0.35
	h.Parent = f
	targetHL = h
	local s = Instance.new("Highlight")
	s.Name = "RevealRim"
	s.Enabled = false
	s.DepthMode = Enum.HighlightDepthMode.Occluded
	s.FillColor = Color3.new(1, 1, 1)
	s.FillTransparency = 0.88
	s.OutlineTransparency = 0.15
	s.Parent = f
	spotHL = s
	local p = Instance.new("Part")
	p.Name = "SpotHost"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(0, -500, 0)
	p.Parent = f
	spotHost = p
	local l = Instance.new("PointLight")
	l.Enabled = false
	l.Shadows = false
	l.Range = 12
	l.Brightness = 1.5
	l.Parent = p
	spotLight = l
	f.Parent = workspace
	fxFolder = f
end

-- navy rim on the wild under the crosshair (nil = off). Changing Adornee is cheap; nothing is created.
function Grade.SetTarget(model: Instance?)
	ensureFx()
	local h = targetHL :: Highlight
	if model and model.Parent then
		h.Adornee = model
		h.Enabled = true
	else
		h.Enabled = false
		h.Adornee = nil
	end
end

-- reveal spotlight: rarity-coloured rim + soft white fill + a PointLight above the monster (nil = off).
-- Pair with Grade.Push("reveal") for Legendary+ (the world dims around it).
function Grade.Spotlight(model: Model?, color: Color3?)
	ensureFx()
	local h = spotHL :: Highlight
	local l = spotLight :: PointLight
	spotModel = model
	if model and model.Parent then
		local col = color or Color3.new(1, 1, 1)
		h.OutlineColor = col
		h.Adornee = model
		h.Enabled = true
		local ok, cf, size = pcall(function()
			return model:GetBoundingBox()
		end)
		if ok then
			(spotHost :: Part).CFrame = CFrame.new(cf.Position + Vector3.new(0, size.Y * 0.5 + 3, 0))
			l.Range = math.clamp(size.Magnitude * 1.2, 10, 20)
		end
		l.Color = col:Lerp(Color3.new(1, 1, 1), 0.35)
		l.Enabled = true
	else
		h.Enabled = false
		h.Adornee = nil
		l.Enabled = false
	end
end

----------------------------------------------------------------------------
-- figure-ground pass (monsters that melt into their floor)
----------------------------------------------------------------------------
local floorCache: { [string]: { number } } = {}
local function hsvOf(c: Color3): { number }
	local h, s, v = c:ToHSV()
	return { h, s, v }
end
local function vivid(c: Color3): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, math.min(1, s * 1.08), math.min(1, v * 1.04))
end

-- HSV of the lane floor of biome b (mirrors Server/Decor.luau look().floor)
local function laneFloorHSV(b: number): { number }?
	local key = "b" .. b
	if floorCache[key] then
		return floorCache[key]
	end
	local biome = Config and Config.Biomes and Config.Biomes[b]
	if not biome then
		return nil
	end
	if type(biome.floor) == "string" then -- v18: the zone names its floor itself
		local okF, f = pcall(Color3.fromHex, biome.floor)
		if okF then
			floorCache[key] = hsvOf(f)
			return floorCache[key]
		end
	end
	local okG, g = pcall(Color3.fromHex, biome.ground or "5ec43c")
	if not okG then
		return nil
	end
	local h, s, v = vivid(g):ToHSV()
	s *= GradeData.FloorS
	v *= GradeData.FloorV
	-- Decor darkens the floor one more step when a species of the biome matches it
	for _, hex in ipairs(biome.palette or {}) do
		local ok, c = pcall(Color3.fromHex, hex)
		if ok then
			local q = hsvOf(c)
			if GradeData.Matches(q[1], q[2], q[3], h, s, v) then
				v = math.max(0, v - GradeData.FloorMatchV)
				break
			end
		end
	end
	local out = { h, s, v }
	floorCache[key] = out
	return out
end

local PLOT_GRASS_HSV = hsvOf(Color3.fromHex("5bab40")) -- PlotService GRASS (pen pets stand on it): keep in step

local function separate(model: Instance, floor: { number }?)
	if not model:IsA("Model") or model:GetAttribute("SFM_FG") ~= nil then
		return
	end
	model:SetAttribute("SFM_FG", false)
	if not floor or model:GetAttribute("IsMesh") == true then
		return -- textured meshes keep their texture colours (MonsterBuilder rule handles them, see report)
	end
	local s = tonumber(model:GetAttribute("Species"))
	local sp = s and Config and Config.Species and Config.Species[s]
	if not sp or typeof(sp.color) ~= "Color3" then
		return
	end
	local q = hsvOf(sp.color)
	if not GradeData.Matches(q[1], q[2], q[3], floor[1], floor[2], floor[3]) then
		return
	end
	model:SetAttribute("SFM_FG", true)
	-- bottom 28 % of the body = feet / belly band (darker), the rest = value lift (+0.12, or saturation +0.15 when
	-- the colour is already at full value)
	local ok, cf, size = pcall(function()
		return (model :: Model):GetBoundingBox()
	end)
	local yCut = if ok then cf.Position.Y - size.Y * 0.5 + size.Y * 0.28 else -math.huge
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.5 and d.Material ~= Enum.Material.Neon
			and d.Material ~= Enum.Material.ForceField and d:GetAttribute("HueOffset") == nil and d.Name ~= "Root"
			and d.Name ~= "Aura" then
			local h, sat, v = d.Color:ToHSV()
			local isLow = d.Position.Y < yCut or string.find(d.Name, "Leg") ~= nil or string.find(d.Name, "Foot") ~= nil
			if isLow then
				d.Color = Color3.fromHSV(h, math.min(1, sat * 1.05), v * 0.72)
			elseif v < 0.9 then
				d.Color = Color3.fromHSV(h, sat, math.min(1, v + 0.12))
			else
				d.Color = Color3.fromHSV(h, math.min(1, sat + 0.15), v)
			end
		end
	end
end

local function hookWilds()
	local function onWild(m: Instance)
		if not m:IsA("Model") then
			return
		end
		task.defer(function() -- after WildRenderer finished building / scaling it
			local s = tonumber(m:GetAttribute("Species"))
			local sp = s and Config and Config.Species and Config.Species[s]
			if sp and sp.biome then
				separate(m, laneFloorHSV(sp.biome))
			end
		end)
	end
	local function watch(folder: Instance)
		for _, m in ipairs(folder:GetChildren()) do
			onWild(m)
		end
		folder.ChildAdded:Connect(onWild)
	end
	task.spawn(function()
		local f = workspace:WaitForChild("ClientWild", 60)
		if f then
			watch(f)
		end
	end)
	-- pen pets on the plots stand on the bright plot grass
	task.spawn(function()
		local plots = workspace:WaitForChild("Plots", 60)
		if not plots then
			return
		end
		local function onPet(d: Instance)
			if d:IsA("Model") and d:GetAttribute("Species") ~= nil then
				task.defer(separate, d, PLOT_GRASS_HSV)
			end
		end
		for _, d in ipairs(plots:GetDescendants()) do
			onPet(d)
		end
		plots.DescendantAdded:Connect(onPet)
	end)
end

----------------------------------------------------------------------------
-- a server effect arrived after we made a local fallback: drop the fallback, else both would stack
local function onServerEffect(o: Instance)
	if string.sub(o.Name, 1, 4) ~= "SFM_" or o:GetAttribute(LOCAL_ATTR) then
		return
	end
	for _, c in ipairs(Lighting:GetChildren()) do
		if c ~= o and c.Name == o.Name and c:GetAttribute(LOCAL_ATTR) then
			c:Destroy()
		end
	end
	findEffects()
	table.clear(lastWritten)
end

function Grade.Init()
	findEffects()
	Lighting.ChildAdded:Connect(function(o)
		task.defer(onServerEffect, o)
	end)
	ensureFx()
	if Config and Config.Layout then
		GradeData.LaneStart, GradeData.BiomeLen = laneParams()
	end
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < TICK then
			return
		end
		local d = acc
		acc = 0
		local ok, err = pcall(step, d)
		if not ok then
			warn("[Grade]", err)
		end
	end)
	pcall(hookWilds)
	-- keep the spotlight on a revealed monster that moves (it hops onto the pedestal)
	task.spawn(function()
		while true do
			task.wait(0.2)
			if spotModel and spotModel.Parent and spotLight and spotLight.Enabled then
				pcall(function()
					local cf, size = (spotModel :: Model):GetBoundingBox();
					(spotHost :: Part).CFrame = CFrame.new(cf.Position + Vector3.new(0, size.Y * 0.5 + 3, 0))
				end)
			elseif spotLight and spotLight.Enabled and not (spotModel and spotModel.Parent) then
				Grade.Spotlight(nil)
			end
		end
	end)
end

Grade.Data = GradeData
return Grade
