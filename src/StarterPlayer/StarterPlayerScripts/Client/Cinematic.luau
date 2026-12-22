-- Snipe for Monsters :: in-world catch cinematic (like the real game: vortex at the hit monster -> voxel egg
-- with light rays -> white flash -> the caught monster revealed in the world with confetti).
-- Driven by the UI: UI.Bind("RollStage", fn(stage, result)) with stages "start", "egg", "settle", "crack1".."crack3",
-- "hatch", "reveal", "done" (UI/Dice owns the clock: it waits EggShow.PoopLeft() after "egg", then "settle",
-- three cracks EggShow.HatchTiming(rarity) apart, then "hatch"; UI/Card sends "reveal"; init.luau sends "done").
-- v9 egg: the scene itself (monster plops the egg out, pedestal, cracks, burst, pop-up reveal) lives in EggShow.
-- Every exit path (done, error, death / respawn, ModeController.ReturnToPlot, watchdog) runs Stop() -> clearAll().
-- v12: "start" first takes the camera over from the bullet cam (BulletCam.TakeHandoff): after a successful shot the
-- vortex shot glides in from the bullet cam's last pose instead of cutting; any other running bullet cam just ends.
-- API: Init(), Active(), Stop()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Client = script.Parent
local Effects = require(Client:WaitForChild("Effects"))
local ModeController = require(Client:WaitForChild("ModeController"))
local EggShow = require(Client:WaitForChild("EggShow"))
-- v13: colour grade beats / target rim (Client/Grade.luau). Optional and loaded on first use (Grade reads
-- ModeController lazily, so there is no require cycle); every call is a silent no-op without it.
local gradeMod: any = nil
local gradeTried = false
local function grade(fn: string, ...: any)
	if not gradeTried then
		gradeTried = true
		local ok, m = pcall(function()
			return require(Client:WaitForChild("Grade", 5))
		end)
		if ok and type(m) == "table" then
			gradeMod = m
		end
	end
	if gradeMod and type(gradeMod[fn]) == "function" then
		pcall(gradeMod[fn], ...)
	end
end
-- v12: the bullet cam hands its camera over to the vortex shot (no jump cut); optional
local BulletCam: any = nil
do
	local ok, mod = pcall(function()
		return require(Client:WaitForChild("BulletCam", 10))
	end)
	if ok and type(mod) == "table" then
		BulletCam = mod
	end
end

local UI = {}
do
	local ok, mod = pcall(function()
		return require(Client:WaitForChild("UI", 15))
	end)
	if ok and type(mod) == "table" then
		UI = mod
	end
end

local player = Players.LocalPlayer

local Cinematic = {}

local RENDER_NAME = "SFM_Cinematic"
local WATCHDOG = 40 -- seconds without a stage change before we clean up on our own
local RARE_FLY_ODDS = 1e5
local VORTEX_WHITE = Color3.fromRGB(245, 240, 255)
local VORTEX_DARK = Color3.fromRGB(70, 25, 120)
local RAY_COLOR = Color3.fromRGB(255, 250, 225)

----------------------------------------------------------------------------
-- state
----------------------------------------------------------------------------
local started = false
local active = false
local lastStageAt = 0
local folder: Folder? = nil

local saved = nil -- { type, subject, cframe, fov }
local center = Vector3.zero -- ground point of the action
local faceDir = Vector3.new(0, 0, 1) -- horizontal direction from the point toward the camera side
local sizeScale = 1
local camGoal: CFrame? = nil
local fovGoal = 55
local camSpeed = 6
local t0 = 0

local vortex = nil -- { segs = { {part, local} }, rings = { {h, tilt, speed, r} }, emitterPart }
local rays = nil -- { parts = {Part}, len, y }
local egg = nil -- { model, base, rel, born }
local standIn = nil -- { model, base, rel }
local reveal = nil -- { model, base, rel }
local show = nil -- EggShow scene (egg stage .. done)
local nestCF: CFrame? = nil -- v14: the egg hatches on its nest in the pen (ground frame)
local fromShot = true -- the catch came from a shot at a wild (vortex + stand-in) vs an egg reward (mother monster)
local camBase: CFrame? = nil -- camera frame before the shake offset
local aborted = false -- stopped by death / respawn / ReturnToPlot / error: ignore stages until the next "start"
local cinSeen = false -- ModeController reported cinematic = true at least once since begin()
local diedConn: RBXScriptConnection? = nil
-- v12 bullet cam hand-off: the camera ORBITS round the hit monster from the bullet cam's last pose to the vortex
-- shot (a straight glide would fly through the monster: the vortex shot looks back up the valley).
-- { t0, dur, c (orbit centre), a0, da (angle round c), r0, r1 (horizontal radius), h0, h1 (height over c),
--   l0, l1 (look points), roll (bullet cam roll, faded out), f0, f1 (FOV) }
local handOrbit: any = nil
local HAND_ORBIT_TIME = 1.1
local HAND_ORBIT_RARE = 1.8

----------------------------------------------------------------------------
-- helpers
----------------------------------------------------------------------------
local function getFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "ClientCinematic"
	f.Parent = workspace
	folder = f
	return f
end

local function fxPart(name: string, color: Color3, transparency: number): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = getFolder()
	return p
end

local function sanitize(model: Model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
end

local function groundBelow(p: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, n in ipairs({ "ClientWild", "ClientFX", "ClientRange", "ClientCinematic" }) do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(ex, f)
		end
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(ex, plr.Character)
		end
	end
	params.FilterDescendantsInstances = ex
	params.IgnoreWater = true
	local res = workspace:Raycast(p + Vector3.new(0, 40, 0), Vector3.new(0, -160, 0), params)
	-- v9: the clickable upgrade sign panels are CanQuery (ClickDetector): never stage the scene on top of one
	if res and not res.Instance:FindFirstChildOfClass("ClickDetector") then
		return res.Position
	end
	return p
end

local function speciesOf(result): number
	local pet = type(result) == "table" and result.pet or nil
	local s = (type(pet) == "table" and tonumber(pet.s)) or (type(result) == "table" and tonumber(result.s)) or 1
	if not Config.Species[s] then
		s = 1
	end
	return s
end

local function petField(result, key: string, default: number): number
	local pet = type(result) == "table" and result.pet or nil
	local v = type(pet) == "table" and tonumber(pet[key]) or nil
	return v or default
end

-- v14: a bought egg opened in the pen: result.eggPlot / eggSlot say where it stood. Returns its ground frame.
local PenEggs = nil
local function penEggs(): any
	if PenEggs == nil then
		local ok, mod = pcall(function()
			return require(Client:WaitForChild("PenEggs", 5))
		end)
		PenEggs = if ok and type(mod) == "table" then mod else false
	end
	return PenEggs or nil
end
local function nestOf(result): CFrame?
	if type(result) ~= "table" or type(result.eggSlot) ~= "number" or type(result.eggPlot) ~= "number" or not penEggs() then
		return nil
	end
	local ok, cf = pcall(PenEggs.Spot, result.eggPlot, result.eggSlot)
	return if ok and typeof(cf) == "CFrame" then cf else nil
end

-- place a model with its bounding-box bottom on `ground`, facing `dir`; returns (bottom frame, relative, size)
local function placeOnGround(model: Model, ground: Vector3, dir: Vector3)
	local bottom = CFrame.lookAt(ground, ground + dir)
	model:PivotTo(bottom)
	local cf, size = model:GetBoundingBox()
	local off = Vector3.new(ground.X - cf.Position.X, ground.Y - (cf.Position.Y - size.Y / 2), ground.Z - cf.Position.Z)
	model:PivotTo(model:GetPivot() + off)
	return bottom, bottom:ToObjectSpace(model:GetPivot()), size
end

local function scaleModel(model: Model, f: number)
	if math.abs(f - 1) < 1e-3 then
		return
	end
	pcall(function()
		model:ScaleTo(model:GetScale() * f)
	end)
end

local MonsterBuilder = nil
local function builder()
	if MonsterBuilder == nil then
		local ok, mod = pcall(function()
			return require(Shared:WaitForChild("MonsterBuilder", 10))
		end)
		MonsterBuilder = (ok and type(mod) == "table") and mod or false
	end
	return MonsterBuilder or nil
end

local function buildMonster(s: number, m: number): Model?
	local mb = builder()
	if mb and type(mb.Build) == "function" then
		local ok, model = pcall(mb.Build, s, m)
		if ok and typeof(model) == "Instance" and model:IsA("Model") then
			return model
		end
	end
	return nil
end

-- stacked-blocks voxel egg in the species colours (fallback when MonsterBuilder.BuildEgg is missing)
local function fallbackEgg(s: number): Model
	local sp = Config.Species[s] or {}
	local c1: Color3 = typeof(sp.color) == "Color3" and sp.color or Color3.new(1, 1, 1)
	local c2: Color3 = typeof(sp.color2) == "Color3" and sp.color2 or c1:Lerp(Color3.new(0, 0, 0), 0.45)
	local m = Instance.new("Model")
	m.Name = "Egg"
	local H, R, n = 6.4, 2.5, 12
	local h = H / n
	local root = nil
	for i = 1, n do
		local t = (i - 0.5) / n
		local u = t - 0.42
		local den = u > 0 and 0.58 or 0.42
		local r = R * math.sqrt(math.max(0.04, 1 - (u / den) ^ 2))
		for k = 0, 1 do
			local p = Instance.new("Part")
			p.Name = "EggLayer"
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Material = Enum.Material.Plastic -- v8 LEGO: studs on every face
			for _, f in ipairs({ "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }) do
				(p :: any)[f] = Enum.SurfaceType.Studs
			end
			p.Size = Vector3.new(r * 2 * (k == 1 and 0.93 or 1), h, r * 2 * (k == 1 and 0.93 or 1))
			p.CFrame = CFrame.new(0, (i - 0.5) * h, 0) * CFrame.Angles(0, k == 1 and math.rad(45) or 0, 0)
			local patch = (k == 1 and i % 4 == 2) or (k == 0 and i % 5 == 3)
			p.Color = patch and c2 or c1
			p.Parent = m
			if not root then
				root = p
			end
		end
	end
	if root then
		m.PrimaryPart = root
	end
	return m
end

local function buildEgg(s: number, mut: number): Model
	local mb = builder()
	if mb and type(mb.BuildEgg) == "function" then
		local ok, model = pcall(mb.BuildEgg, s, mut)
		if ok and typeof(model) == "Instance" and model:IsA("Model") then
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			return model
		end
	end
	return fallbackEgg(s)
end

local function sparkleEmitter(parent: BasePart, color: Color3, rate: number, size: number)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0, 1)
	pe.Lifetime = NumberRange.new(0.6, 1.2)
	pe.Speed = NumberRange.new(2, 6)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Rate = rate
	pe.Parent = parent
	return pe
end

local function destroyModel(rec)
	if rec and rec.model then
		rec.model:Destroy()
	end
end

----------------------------------------------------------------------------
-- camera
----------------------------------------------------------------------------
local function frameShot(height: number)
	local d = 10 + 6 * sizeScale
	local dir = (CFrame.Angles(0, math.rad(32), 0) * faceDir).Unit
	local look = center + Vector3.new(0, height * 0.45, 0)
	local pos = center + dir * d + Vector3.new(0, height * 0.35 + 2.5, 0)
	camGoal = CFrame.lookAt(pos, look)
end

local function saveCamera()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	saved = {
		type = cam.CameraType,
		subject = cam.CameraSubject,
		cframe = cam.CFrame,
		fov = cam.FieldOfView,
	}
end

local function restoreCamera()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if ModeController.GetMode() ~= "base" then
		return -- ModeController takes the camera back on its next frame
	end
	cam.CameraType = Enum.CameraType.Custom
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		cam.CameraSubject = hum
	elseif saved and saved.subject then
		cam.CameraSubject = saved.subject
	end
	cam.FieldOfView = 70
end

----------------------------------------------------------------------------
-- pieces
----------------------------------------------------------------------------
local function buildVortex()
	local segs = {}
	local rings = {
		{ h = 0.6, tilt = 0.12, speed = 3.2, r = 3.6 },
		{ h = 2.6, tilt = -0.18, speed = -2.4, r = 5.0 },
		{ h = 4.6, tilt = 0.1, speed = 1.8, r = 6.2 },
	}
	local nSeg = 12
	for ri, ring in ipairs(rings) do
		local R = ring.r * sizeScale
		local segLen = 2 * math.pi * R / nSeg * 0.72
		for k = 1, nSeg do
			local a = (k / nSeg) * math.pi * 2
			local white = (k + ri) % 2 == 0
			local p = fxPart("Vortex", white and VORTEX_WHITE or VORTEX_DARK, white and 0.35 or 0.25)
			p.Size = Vector3.new(segLen, 0.35 * sizeScale, 0.7 * sizeScale)
			table.insert(segs, { part = p, ring = ri, loc = CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -R) })
		end
	end
	local holder = fxPart("VortexSparkles", VORTEX_WHITE, 1)
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = CFrame.new(center + Vector3.new(0, 3 * sizeScale, 0))
	sparkleEmitter(holder, Color3.fromRGB(170, 120, 255), 35, 1.2 * sizeScale)
	vortex = { segs = segs, rings = rings, holder = holder }
end

local function clearVortex()
	Effects.Loop("vortex", 0, 0.7, 4)
	if not vortex then
		return
	end
	for _, sg in ipairs(vortex.segs) do
		sg.part:Destroy()
	end
	if vortex.holder then
		vortex.holder:Destroy()
	end
	vortex = nil
end

local function buildRays(height: number, yOff: number?)
	if rays then
		return
	end
	local y0 = tonumber(yOff) or 0
	local parts = {}
	local n = 10
	local len = 9 * sizeScale
	for i = 1, n do
		local p = fxPart("LightRay", RAY_COLOR, 0.55)
		p.Size = Vector3.new((i % 2 == 0) and 1.6 * sizeScale or 0.9 * sizeScale, len, 0.05)
		table.insert(parts, p)
	end
	local holder = fxPart("RaySparkles", RAY_COLOR, 1)
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = CFrame.new(center + Vector3.new(0, y0 + height * 0.5, 0))
	sparkleEmitter(holder, Color3.fromRGB(255, 240, 160), 18, 1.4 * sizeScale)
	rays = { parts = parts, len = len, y = y0 + height * 0.5, holder = holder }
end

local function clearRays()
	if not rays then
		return
	end
	for _, p in ipairs(rays.parts) do
		p:Destroy()
	end
	if rays.holder then
		rays.holder:Destroy()
	end
	rays = nil
end

local function clearAll()
	clearVortex()
	clearRays()
	if show then
		pcall(function()
			show:Destroy()
		end)
		show = nil
	end
	destroyModel(egg)
	destroyModel(standIn)
	destroyModel(reveal)
	egg, standIn, reveal = nil, nil, nil
	if folder then
		folder:Destroy()
		folder = nil
	end
end

-- v13: the catch mood is a Grade beat (one ColorCorrection for the whole game, no second effect stacked on it)
local darkOn = false
local function setDark(on: boolean)
	if on == darkOn then
		return
	end
	darkOn = on
	grade(if on then "Push" else "Pop", "catch")
end

-- v13: Legendary+ reveal: the world dims, the monster gets a rarity rim + light, and the stinger plays
local LEGENDARY = 5
local revealOn = false
local function setRevealMood(model: Model?, rarity: number?)
	if model and (rarity or 0) >= LEGENDARY then
		local r = Config.Rarities[rarity :: number]
		if not revealOn then
			revealOn = true
			grade("Push", "reveal")
			Effects.Stinger()
		end
		grade("Spotlight", model, (r and (r.stroke or r.color)) or nil)
	elseif revealOn then
		revealOn = false
		grade("Pop", "reveal")
		grade("Spotlight", nil)
	end
end

----------------------------------------------------------------------------
-- per-frame animation
----------------------------------------------------------------------------
local function onRender(dt: number)
	local cam = workspace.CurrentCamera
	local now = os.clock()
	local t = now - t0
	if now - lastStageAt > WATCHDOG then
		Cinematic.Stop()
		return
	end
	-- someone else ended the cinematic (ModeController.ReturnToPlot / leaving the mode): clean up now
	local okC, cinOn = pcall(ModeController.IsCinematic)
	if okC then
		if cinOn then
			cinSeen = true
		elseif cinSeen then
			aborted = true
			Cinematic.Stop()
			return
		end
	end
	if show then
		show:Step(now)
	end
	if cam then
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		local goal, fov, shake = camGoal, fovGoal, nil
		if show then
			goal, fov, shake = show:Camera(now)
		end
		if handOrbit and show then
			handOrbit = nil -- the egg scene takes over: glide on from wherever the orbit is
			camBase = cam.CFrame
		end
		if handOrbit then
			local o = handOrbit
			local k = math.clamp((now - o.t0) / o.dur, 0, 1)
			local e = k * k * k * (k * (k * 6 - 15) + 10) -- smootherstep: starts and ends at rest
			local ang = o.a0 + o.da * e
			local r = o.r0 + (o.r1 - o.r0) * e
			local pos = o.c + Vector3.new(math.sin(ang) * r, o.h0 + (o.h1 - o.h0) * e, math.cos(ang) * r)
			local base = CFrame.lookAt(pos, o.l0:Lerp(o.l1, e)) * CFrame.Angles(0, 0, o.roll * (1 - e))
			camBase = base
			cam.CFrame = base
			cam.FieldOfView = o.f0 + (o.f1 - o.f0) * e
			if k >= 1 then
				handOrbit = nil
			end
		elseif goal then
			local a = 1 - math.exp(-dt * camSpeed)
			local base = (camBase or cam.CFrame):Lerp(goal, a)
			camBase = base
			cam.FieldOfView += (fov - cam.FieldOfView) * a
			cam.CFrame = if shake then base * shake else base
		end
	end

	if vortex then
		for _, sg in ipairs(vortex.segs) do
			local ring = vortex.rings[sg.ring]
			local pulse = 1 + 0.08 * math.sin(t * 5 + sg.ring)
			local rc = CFrame.new(center + Vector3.new(0, ring.h * sizeScale, 0))
				* CFrame.Angles(ring.tilt, 0, 0)
				* CFrame.Angles(0, t * ring.speed, 0)
			local loc = sg.loc
			sg.part.CFrame = rc * CFrame.new(loc.Position * pulse) * loc.Rotation
		end
	end

	if rays and cam then
		local c = center + Vector3.new(0, rays.y, 0)
		local toCam = cam.CFrame.Position - c
		if toCam.Magnitude > 0.1 then
			local plane = CFrame.lookAt(c, c + toCam)
			local n = #rays.parts
			for i, p in ipairs(rays.parts) do
				local ang = (i / n) * math.pi * 2 + t * 0.6
				p.CFrame = plane * CFrame.new(0, 0, 2.5 * sizeScale) * CFrame.Angles(0, 0, ang) * CFrame.new(0, rays.len / 2 + 1, 0)
			end
		end
	end

	if standIn and standIn.model.Parent then
		local spin = t * 2.5
		standIn.model:PivotTo(standIn.base * CFrame.Angles(0, spin, 0) * standIn.rel)
	end

	if egg and egg.model.Parent then
		local et = now - egg.born
		local amp = math.min(0.05 + et * 0.06, 0.28)
		local wob = math.sin(et * 11) * amp
		egg.model:PivotTo(egg.base * CFrame.Angles(0, 0, wob) * egg.rel)
	end

	if reveal and reveal.model.Parent then
		local rt = now - reveal.born
		reveal.model:PivotTo(reveal.base * CFrame.Angles(0, rt * 0.7, 0) * reveal.rel)
	end
end

----------------------------------------------------------------------------
-- stages
----------------------------------------------------------------------------
-- WORLD reference point the vortex shot looks back toward, or nil:
-- v6: while sniping the scope camera dollies down the lane -> ModeController.ScopeCamPos();
-- v7: otherwise the player's own character (they stand on their own plot in a row in front of the lane);
-- last resort the pre-scope cam of their own plot pad (Config.SnipeSpot(i)).
local function snipeCamWorld(): Vector3?
	local okS, scopePos = pcall(function()
		return (ModeController :: any).ScopeCamPos and (ModeController :: any).ScopeCamPos() or nil
	end)
	if okS and typeof(scopePos) == "Vector3" then
		return scopePos
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp.Position + Vector3.new(0, 4, 0)
	end
	local idx = player:GetAttribute("PlotIndex")
	if type(idx) ~= "number" then
		return nil
	end
	local ok, _, cam = pcall(Config.SnipeSpot, idx)
	if ok and typeof(cam) == "Vector3" then
		return cam
	end
	return nil
end

-- returns (ground point, came from a shot?)
local function pickCenter(result): (Vector3, boolean)
	local hit = ModeController.LastHit()
	local wid = type(result) == "table" and result.wildId or nil
	local hasDice = type(result) == "table" and type(result.dice) == "table" and #result.dice > 0
	local isEgg = type(result) == "table" and result.egg == true
	if hit and not isEgg and ((wid ~= nil and hit.id == wid) or (wid == nil and hasDice and os.clock() - hit.t < 5)) then
		return groundBelow(hit.pos), true
	end
	-- no shot (quest/egg reward): on the lane floor in front of the scope camera (v6: it travels down the lane,
	-- looking along it; WORLD) while sniping, or in front of the character
	local camW = snipeCamWorld()
	if ModeController.GetMode() == "snipe" and camW then
		local d = Vector3.new(0, 0, -1)
		local c = workspace.CurrentCamera
		if c then
			local lv = c.CFrame.LookVector
			local flat = Vector3.new(lv.X, 0, lv.Z)
			if flat.Magnitude > 0.1 then
				d = flat.Unit
			end
		end
		local p = camW + d * 34
		return groundBelow(Vector3.new(p.X, 0, p.Z)), false
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		local look = hrp.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude < 0.01 then
			flat = Vector3.new(0, 0, -1)
		end
		-- world parts are CanQuery = false (groundBelow usually misses): start from the character's FEET so the
		-- egg / monster stands on the plateau instead of floating at hip height
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local up = 3
		if hum and hum.RigType == Enum.HumanoidRigType.R15 then
			up = hum.HipHeight + hrp.Size.Y / 2
		end
		return groundBelow(hrp.Position - Vector3.new(0, up, 0) + flat.Unit * 14), false
	end
	local cam = workspace.CurrentCamera
	if cam then
		return groundBelow(cam.CFrame.Position + cam.CFrame.LookVector * 20), false
	end
	return Vector3.zero, false
end

local function endNest()
	nestCF = nil
	if PenEggs then
		pcall(PenEggs.SceneEnd)
	end
end

-- camera side for the nest scene: from inside the pen (the stalls stand in front of it), turned away from the player's
-- own character when it would stand in the picture
local function nestFacing(cf: CFrame, plot: number): Vector3
	local o = Config.PlotOrigin(plot)
	local lx = o:PointToObjectSpace(cf.Position).X
	local want = -math.sign(lx) * 0.25 -- a little toward the middle of the pen
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		local d = o:VectorToObjectSpace(hrp.Position - cf.Position)
		local ang = math.atan2(d.X, d.Z)
		local shot = want + math.rad(19) -- EggShow looks 14..24 degrees beside toCam
		if math.abs(ang) < math.pi / 2 and math.abs(ang - want) < 0.75 then
			want = if ang > shot then ang - 0.95 else ang + 0.35
			want = math.clamp(want, -0.9, 0.9)
		end
	end
	return o:VectorToWorldSpace(Vector3.new(math.sin(want), 0, math.cos(want)))
end

local function begin(result)
	if active then
		setRevealMood(nil)
		clearAll()
		endNest()
	end
	-- v12: end the bullet cam (if any) BEFORE touching the camera; its last pose when the shot caught something
	local handCF, handFov = nil, nil
	if BulletCam then
		local okH, cf, fov = pcall(BulletCam.TakeHandoff)
		if okH and typeof(cf) == "CFrame" then
			handCF, handFov = cf, tonumber(fov)
		end
	end
	active = true
	aborted = false
	cinSeen = false
	camBase = nil
	handOrbit = nil
	lastStageAt = os.clock()
	t0 = os.clock()
	pcall(ModeController.SetCinematic, true)

	local cam = workspace.CurrentCamera
	if not saved then
		saveCamera()
	end
	nestCF = nestOf(result)
	if nestCF then
		center, fromShot = nestCF.Position, false
	else
		center, fromShot = pickCenter(result)
	end
	local z = petField(result, "z", 1)
	sizeScale = (Config.Sizes[z] and Config.Sizes[z].scale) or 1

	if fromShot then
		-- vortex shot (like the real game): camera low beside / past the monster, looking back up the valley
		-- toward the player's own plot, the vortex filling the left-centre of the frame. All WORLD coords.
		local back = Vector3.new(0, 0, 1) -- the lane runs toward -Z, the plot row is at +Z
		local camW = snipeCamWorld()
		if camW then
			local toBase = Vector3.new(camW.X - center.X, 0, camW.Z - center.Z)
			if toBase.Magnitude > 1 then
				back = toBase.Unit
			end
		end
		local side = Vector3.new(back.Z, 0, -back.X) -- perpendicular; pick the one toward the valley centre x = 0
		if side.X * (0 - center.X) < 0 then
			side = -side
		end
		local camPos = center - back * (9 + 5 * sizeScale) + side * (4 + 3 * sizeScale) + Vector3.new(0, 3 + 3 * sizeScale, 0)
		local lookAt = center + back * (6 + 2 * sizeScale) + Vector3.new(0, 2.5 * sizeScale, 0)
		local flat = Vector3.new(camPos.X - center.X, 0, camPos.Z - center.Z)
		faceDir = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, -1)

		fovGoal = 60
		camSpeed = 5
		camGoal = CFrame.lookAt(camPos, lookAt)
		local odds = type(result) == "table" and tonumber(result.odds) or nil
		if cam and handCF then
			-- v12: seamless hand-off from the bullet cam (it ended right at the monster): orbit from its last pose
			-- round the monster into the vortex shot (a rare catch orbits slower, like the swoop below)
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = handCF
			cam.FieldOfView = handFov or cam.FieldOfView
			camBase = handCF
			local p0 = handCF.Position
			local rel0 = Vector3.new(p0.X - center.X, 0, p0.Z - center.Z)
			local rel1 = Vector3.new(camPos.X - center.X, 0, camPos.Z - center.Z)
			local a0 = math.atan2(rel0.X, rel0.Z)
			local a1 = math.atan2(rel1.X, rel1.Z)
			local l0 = p0 + handCF.LookVector * math.max(4, (lookAt - p0).Magnitude)
			-- the bullet cam's roll relative to an upright frame with the same look direction (faded out)
			local rel = CFrame.lookAt(p0, l0):ToObjectSpace(handCF)
			handOrbit = {
				t0 = os.clock(),
				dur = if odds and odds >= RARE_FLY_ODDS then HAND_ORBIT_RARE else HAND_ORBIT_TIME,
				c = center,
				a0 = a0,
				da = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi, -- the short way round
				r0 = math.max(rel0.Magnitude, 2),
				r1 = rel1.Magnitude,
				h0 = p0.Y - center.Y,
				h1 = camPos.Y - center.Y,
				l0 = l0,
				l1 = lookAt,
				roll = math.atan2(rel.RightVector.Y, rel.RightVector.X),
				f0 = cam.FieldOfView,
				f1 = fovGoal,
			}
		elseif cam and odds and odds >= RARE_FLY_ODDS then
			-- rare catch: swoop down from high above the scope cam (or the player) toward the monster (world)
			local start = center + Vector3.new(0, 45, 140)
			if camW then
				start = camW + Vector3.new(0, 18, 0)
			end
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = CFrame.lookAt(start, center)
			cam.FieldOfView = 70
			camSpeed = 1.6
		elseif cam and camGoal then
			-- hard cut straight to the vortex shot (no fly-through from the scope)
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = camGoal
			cam.FieldOfView = fovGoal
		end

		buildVortex()
		-- stand-in of the hit monster spinning inside the portal
		local s = speciesOf(result)
		local m = buildMonster(s, 1)
		if m then
			sanitize(m)
			m.Parent = getFolder()
			local ok, base, rel = pcall(placeOnGround, m, center, faceDir)
			if ok then
				standIn = { model = m, base = base, rel = rel }
			else
				m:Destroy()
			end
		end
		Effects.Sound("vortex_hit")
		Effects.Loop("vortex", 1, 1, 3) -- swirling wind while the vortex spins (faded out in clearVortex)
	elseif nestCF then
		-- v14: the camera glides from where it is to the egg on its nest
		faceDir = nestFacing(nestCF, result.eggPlot)
		fovGoal = 55
		camSpeed = 5
		if cam then
			cam.CameraType = Enum.CameraType.Scriptable
			camBase = cam.CFrame
		end
		pcall(PenEggs.SceneStart, result.eggPlot, result.eggSlot, result.eggKind)
	else
		-- egg reward (quest / Robux egg): no vortex and no spoiler stand-in; a "mother" monster brings the egg.
		-- The scene faces the current view.
		faceDir = Vector3.new(0, 0, 1)
		if cam then
			local f = cam.CFrame.Position - center
			f = Vector3.new(f.X, 0, f.Z)
			if f.Magnitude > 0.1 then
				faceDir = f.Unit
			end
		end
		fovGoal = 55
		camSpeed = 4
		frameShot(6 * sizeScale)
		if cam and camGoal then
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = camGoal
			cam.FieldOfView = fovGoal
		end
	end
	setDark(true)

	pcall(function()
		RunService:UnbindFromRenderStep(RENDER_NAME)
	end)
	RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 2, function(dt)
		local ok, err = pcall(onRender, dt)
		if not ok then
			warn("[Cinematic] render error:", err)
			aborted = true
			Cinematic.Stop()
		end
	end)
end

-- "mother" for egg rewards: a random OTHER species of the egg's biome (= the player's highest unlocked biome)
local function motherSpecies(s: number): number
	local sp = Config.Species[s]
	local b = sp and sp.biome
	local list = {}
	for i, x in ipairs(Config.Species) do
		if x.biome == b and i ~= s then
			table.insert(list, i)
		end
	end
	if #list == 0 then
		return s
	end
	return list[math.random(1, #list)]
end

local function scaledMonster(s: number, m: number, f: number): Model?
	local model = buildMonster(s, m)
	if not model then
		return nil
	end
	sanitize(model)
	if math.abs(f - 1) > 1e-3 then
		local mb = builder()
		local ok = mb and type(mb.Scale) == "function" and pcall(mb.Scale, model, f)
		if not ok then
			scaleModel(model, f)
		end
	end
	return model
end

-- legacy egg (only when EggShow could not be created): wobbling egg on the ground
local function legacyEgg(result)
	local s = speciesOf(result)
	local mut = petField(result, "m", 1)
	local model = buildEgg(s, mut)
	sanitize(model)
	scaleModel(model, sizeScale)
	model.Parent = getFolder()
	local ok, base, rel, size = pcall(placeOnGround, model, center, faceDir)
	if not ok then
		model:Destroy()
		return
	end
	egg = { model = model, base = base, rel = rel, born = os.clock() }
	local h = (typeof(size) == "Vector3" and size.Y) or 6.4 * sizeScale
	buildRays(h)
	camSpeed = math.max(camSpeed, 3)
	frameShot(h)
	Effects.Sound("land")
end

local function stageEgg(result)
	lastStageAt = os.clock()
	clearVortex()
	if standIn then
		Effects.Flash(center + Vector3.new(0, 3 * sizeScale, 0), 6 * sizeScale)
		destroyModel(standIn)
		standIn = nil
	end
	if show then
		show:Destroy()
		show = nil
	end
	destroyModel(egg)
	egg = nil
	local s = speciesOf(result)
	local mut = petField(result, "m", 1)
	local sp = Config.Species[s]
	local ok, res = pcall(function()
		if nestCF then
			-- the very egg that stood in the pen: same model, same size, same place
			local em = require(Shared:WaitForChild("EggModels"))
			local look = CFrame.lookAt(center, center + faceDir):VectorToObjectSpace(nestCF.LookVector)
			return EggShow.new({
				folder = getFolder(), now = os.clock(), center = center, toCam = faceDir, scale = 1, rarity = (sp and sp.rarity) or 1,
				config = Config, egg = em.Build(result.eggKind), mode = "nest", nestH = em.NEST_H, yaw0 = math.atan2(-look.X, -look.Z),
				sound = Effects.Sound, flash = Effects.Flash, burst = Effects.Burst,
			})
		end
		local eggModel = buildEgg(s, mut)
		sanitize(eggModel)
		scaleModel(eggModel, sizeScale)
		local momS = if fromShot then s else motherSpecies(s)
		local mom = scaledMonster(momS, 1, sizeScale)
		return EggShow.new({
			folder = getFolder(),
			now = os.clock(),
			center = center,
			toCam = faceDir,
			scale = sizeScale,
			rarity = (sp and sp.rarity) or 1,
			config = Config,
			monster = mom,
			egg = eggModel,
			mode = if fromShot then "drop" else "walk",
			sound = function(name, pitch, vol)
				Effects.Sound(name, pitch, vol)
			end,
			flash = function(pos, dia, col)
				Effects.Flash(pos, dia, col)
			end,
			burst = function(pos, col, sc)
				Effects.Burst(pos, col, sc)
			end,
		})
	end)
	if ok and res then
		show = res
		camSpeed = 4
		fovGoal = 55
	else
		warn("[Cinematic] egg show failed, using the simple egg:", res)
		local cur = EggShow.Current
		if cur then
			pcall(function()
				cur:Destroy()
			end)
		end
		legacyEgg(result)
	end
end

local function stageSettle()
	lastStageAt = os.clock()
	if show then
		show:Settle(os.clock())
	end
end

local function stageCrack(n: number)
	lastStageAt = os.clock()
	if show then
		show:Crack(n, os.clock())
	end
end

local function stageHatch()
	lastStageAt = os.clock()
	grade("Flash", "hatch")
	if show then
		show:Hatch(os.clock())
		camSpeed = 5
		setDark(false)
		return
	end
	local h = 6.4 * sizeScale
	if egg and egg.model then
		pcall(function()
			local _, size = egg.model:GetBoundingBox()
			h = size.Y
		end)
	end
	local p = center + Vector3.new(0, h * 0.5, 0)
	Effects.Flash(p, 16 * sizeScale)
	Effects.Burst(p, Color3.new(1, 1, 1), 1.4)
	-- hatch sound is played by Dice (egg_hatch) together with the "hatch" stage
	destroyModel(egg)
	egg = nil
	setDark(false)
end

local function stageReveal(result)
	lastStageAt = os.clock()
	if egg or (show and not show.hatched) then
		stageHatch()
	end
	clearVortex()
	destroyModel(reveal)
	reveal = nil
	local s = speciesOf(result)
	local mut = petField(result, "m", 1)
	local model = scaledMonster(s, mut, sizeScale)
	if not model then
		return
	end
	if show then
		show:Reveal(model, os.clock())
		setRevealMood(model, Config.Species[s] and Config.Species[s].rarity)
		local h = show:RevealHeight()
		buildRays(h, show.pedH)
		camSpeed = 4
		local mcol = Config.Mutations[mut] and Config.Mutations[mut].color or nil
		local top = center + Vector3.new(0, show.pedH + h * 0.8, 0)
		task.delay(0.5, function()
			if active and show then
				Effects.Burst(top, mcol, 1.3)
			end
		end)
		return
	end
	model.Parent = getFolder()
	local ok, base, rel, size = pcall(placeOnGround, model, center, faceDir)
	if not ok then
		model:Destroy()
		return
	end
	reveal = { model = model, base = base, rel = rel, born = os.clock() }
	setRevealMood(model, Config.Species[s] and Config.Species[s].rarity)
	local h = (typeof(size) == "Vector3" and size.Y) or 7 * sizeScale
	buildRays(h)
	camSpeed = 5
	frameShot(h)
	local mcol = Config.Mutations[mut] and Config.Mutations[mut].color or nil
	local top = center + Vector3.new(0, h * 0.8, 0)
	Effects.Burst(top, mcol, 1.6)
	task.delay(0.25, function()
		if active then
			Effects.Burst(top + Vector3.new(0, 1, 0), nil, 1.3)
		end
	end)
end

function Cinematic.Stop()
	if not active and not saved then
		return
	end
	active = false
	pcall(function()
		RunService:UnbindFromRenderStep(RENDER_NAME)
	end)
	setRevealMood(nil)
	clearAll()
	endNest()
	setDark(false)
	pcall(ModeController.SetCinematic, false)
	pcall(restoreCamera)
	saved = nil
	camGoal = nil
	camBase = nil
	handOrbit = nil
	cinSeen = false
end

function Cinematic.Active(): boolean
	return active
end

local function abort()
	if active then
		aborted = true
		Cinematic.Stop()
	end
end

local function onStage(stage: string, result)
	if stage == "start" then
		begin(result)
		return
	end
	if stage == "done" then
		aborted = false
		Cinematic.Stop()
		return
	end
	if not active then
		if aborted then
			return -- died / returned to the plot mid-catch: don't rebuild the scene for the rest of this roll
		end
		begin(result) -- a stage arrived without "start": set up anyway
	end
	if stage == "egg" then
		stageEgg(result)
	elseif stage == "settle" then
		stageSettle()
	elseif stage == "crack1" or stage == "crack2" or stage == "crack3" then
		stageCrack(tonumber(string.sub(stage, 6)) or 1)
	elseif stage == "hatch" then
		stageHatch()
	elseif stage == "reveal" then
		stageReveal(result)
	end
end

local function hookCharacter(char: Model)
	if diedConn then
		diedConn:Disconnect()
		diedConn = nil
	end
	task.spawn(function()
		local hum = char:WaitForChild("Humanoid", 10)
		if hum and hum:IsA("Humanoid") and player.Character == char then
			diedConn = hum.Died:Connect(abort)
		end
	end)
end

function Cinematic.Init()
	if started then
		return
	end
	started = true
	task.spawn(builder)
	if type(UI.Bind) == "function" then
		UI.Bind("RollStage", function(stage, result)
			local ok, err = pcall(onStage, stage, result)
			if not ok then
				warn("[Cinematic] stage " .. tostring(stage) .. " failed:", err)
				aborted = true
				pcall(Cinematic.Stop)
			end
		end)
	else
		warn("[Cinematic] UI.Bind unavailable; in-world catch cinematic disabled")
	end
	player.CharacterAdded:Connect(function(char)
		abort()
		hookCharacter(char)
	end)
	if player.Character then
		hookCharacter(player.Character)
	end
end

return Cinematic
