-- Snipe for Monsters :: in-world catch cinematic (like the real game: vortex at the hit monster -> voxel egg
-- with light rays -> white flash -> the caught monster revealed in the world with confetti).
-- Driven by the UI: UI.Bind("RollStage", fn(stage, result)) with stages "start", "egg", "settle", "crack1".."crack3",
-- "hatch", "reveal", "done" (UI/Dice owns the clock: it waits EggShow.PoopLeft() after "egg", then "settle", "grow2" ..
-- "grow8" (one per size the egg has), "paint" (mutation), three cracks, "hatch", all at the times of EggShow.GrowPlan;
-- "jump" = the player tapped, "fast" / "slow" = the player holds; UI/Card sends "reveal"; init.luau sends "done").
-- v19: nothing before the hits shows the final size: vortex, stand-in, egg and pedestal are always built at size Normal.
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
-- v18: drawn effects (Client/Vfx.luau). Optional: every call is a silent no-op without it.
local vfxMod: any = nil
local vfxTried = false
local function vfx(fn: string, ...: any): any
	if not vfxTried then
		vfxTried = true
		local ok, m = pcall(function()
			return require(Client:WaitForChild("Vfx", 5))
		end)
		if ok and type(m) == "table" then
			vfxMod = m
		end
	end
	if vfxMod and type(vfxMod[fn]) == "function" then
		local ok, r = pcall(vfxMod[fn], ...)
		return if ok then r else nil
	end
	return nil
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
local sizeScale = 1 -- final size of the monster: used by the reveal (and the simple egg) only, it would be a spoiler before
local camGoal: CFrame? = nil
local fovGoal = 55
local camSpeed = 6
local t0 = 0

local vortex: any = nil -- Vfx.Swirl handle
local rays: any = nil -- Vfx.Rays handle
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

-- how much of the egg show this device gets (see research/EGG_GROWTH_DESIGN.md, section 9)
local function eggFx(): any
	local tier, calm, phone = "FULL", false, false
	pcall(function()
		tier = (require(Client:WaitForChild("FxTier", 1)) :: any).Get()
	end)
	pcall(function()
		calm = (game:GetService("GuiService") :: any).ReducedMotionEnabled == true
	end)
	pcall(function()
		local uis = game:GetService("UserInputService")
		phone = uis.TouchEnabled and not uis.MouseEnabled
	end)
	if tier == "OFF" then
		return { over = 0.5, shake = 0, chips = 0, rays = 0, calm = calm }
	elseif tier == "LITE" then
		return { over = 1, shake = 0.5, chips = 3, rays = 8, calm = calm }
	end
	return { over = 1, shake = 1, chips = if phone then 6 else 10, rays = if phone then 10 else 14, calm = calm }
end

-- wild monsters that walk between the camera and the egg are hidden on this client while the show runs
local shy: { [BasePart]: number } = {}
local shyGui: { [BillboardGui]: boolean } = {}
local shyModels: { [Instance]: boolean } = {}
local shyAt = 0
local function clearView(now: number, camDir: Vector3)
	if now - shyAt < 0.15 then
		return
	end
	shyAt = now
	local wild = workspace:FindFirstChild("ClientWild")
	for _, m in ipairs(if wild then wild:GetChildren() else {}) do
		if m:IsA("Model") then
			if not shyModels[m] then
				local d = m:GetPivot().Position - center
				local along = math.clamp(d.X * camDir.X + d.Z * camDir.Z, -3, 20)
				if (Vector3.new(d.X, 0, d.Z) - camDir * along).Magnitude < 9 then
					shyModels[m] = true
				end
			end
			if shyModels[m] then
				for _, p in ipairs(m:GetDescendants()) do
					if p:IsA("BasePart") and p.LocalTransparencyModifier ~= 1 then
						shy[p] = p.LocalTransparencyModifier or 0
						p.LocalTransparencyModifier = 1
					elseif p:IsA("BillboardGui") and p.Enabled then
						shyGui[p] = true
						p.Enabled = false
					end
				end
			end
		end
	end
end
local function showWild()
	for p, x in pairs(shy) do
		pcall(function()
			p.LocalTransparencyModifier = x
		end)
	end
	for g in pairs(shyGui) do
		pcall(function()
			g.Enabled = true
		end)
	end
	shy, shyGui, shyModels = {}, {}, {}
end

local function destroyModel(rec)
	if rec and rec.model then
		rec.model:Destroy()
	end
end

----------------------------------------------------------------------------
-- camera
----------------------------------------------------------------------------
local function frameShot(height: number, scale: number?)
	local d = 10 + 6 * (scale or sizeScale)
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
-- ink hoops round the monster in its own colours; more of them the rarer its species is (that is known since the scope)
local function buildVortex(s: number)
	local sp = Config.Species[s]
	vortex = vfx("Swirl", center, { rarity = sp and sp.rarity, color = sp and sp.color, color2 = sp and sp.color2, scale = 1 })
end

local function clearVortex()
	Effects.Loop("vortex", 0, 0.7, 4)
	if vortex then
		vortex:Stop()
	end
	vortex = nil
end

-- flat sunburst behind the revealed monster in its rarity colour
local function buildRays(height: number, yOff: number?, rarity: number?)
	if rays then
		return
	end
	local rar = Config.Rarities[rarity or 1]
	rays = vfx("Rays", center + Vector3.new(0, (tonumber(yOff) or 0) + height * 0.5, 0), { rarity = rarity, color = rar and rar.color, r = math.max(height * 1.6, 9 * sizeScale) })
end

local function clearRays()
	if rays then
		rays:Stop()
	end
	rays = nil
end

local function clearAll()
	showWild()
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
local function setRevealMood(model: Model?, rarity: number?, dimOnly: boolean?)
	if model and (rarity or 0) >= LEGENDARY then
		local r = Config.Rarities[rarity :: number]
		if not revealOn then
			revealOn = true
			grade("Push", "reveal")
			Effects.Stinger()
		end
		if not dimOnly then
			grade("Spotlight", model, (r and (r.stroke or r.color)) or nil)
		end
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
		show:Step(show:Now())
		if not show.hatched then
			clearView(now, show.camDir)
		end
	end
	if cam then
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		local goal, fov, shake, speed = camGoal, fovGoal, nil, camSpeed
		if show then
			goal, fov, shake, speed = show:Camera(show:Now())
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
			local a = 1 - math.exp(-dt * speed)
			local base = (camBase or cam.CFrame):Lerp(goal, a)
			camBase = base
			cam.FieldOfView += (fov - cam.FieldOfView) * a
			cam.CFrame = if shake then base * shake else base
		end
	end

	if standIn and standIn.model.Parent then
		-- it digs in first (the heavy ones and the stalkers longest), then the vortex has it: up, tipped over, faster and faster
		local f = standIn.fight or 0.3
		local pull = math.clamp((t - f) / 0.8, 0, 1)
		pull = pull * pull * (3 - 2 * pull)
		local brace = math.clamp(t / 0.1, 0, 1) * (1 - pull)
		local spin = 0.5 * t + 3.4 * math.max(0, t - f) + 1.6 * math.max(0, t - f) ^ 2
		if standIn.calm then
			spin, pull, brace = t * 2.5, 0, 0
		end
		local hh = standIn.h or 6
		local at = standIn.base * CFrame.new(0, 0.16 * hh * pull, 0) * CFrame.Angles(0, spin, 0) * CFrame.new(0, 0.5 * hh, 0)
			* CFrame.Angles(0.42 * pull + 0.16 * brace, 0, 0.1 * brace * math.sin(t * 34) + 0.12 * pull * math.sin(t * 9)) * CFrame.new(0, -0.5 * hh, 0)
		standIn.model:PivotTo(at * standIn.rel)
		if standIn.bones then
			standIn.Rig.Flail(standIn.bones, standIn.motion, now, 0.25 + 0.75 * pull)
		end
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
		local camPos = center - back * (14) + side * (7) + Vector3.new(0, 6, 0)
		local lookAt = center + back * (8) + Vector3.new(0, 2.5, 0)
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

		buildVortex(speciesOf(result))
		-- stand-in of the hit monster spinning inside the portal
		local s = speciesOf(result)
		local m = buildMonster(s, 1)
		local h = 6
		if m then
			sanitize(m)
			m.Parent = getFolder()
			local ok, base, rel, size = pcall(placeOnGround, m, center, faceDir)
			if ok then
				standIn = { model = m, base = base, rel = rel, calm = eggFx().calm }
				if typeof(size) == "Vector3" then
					h = size.Y
				end
				standIn.h = h
				pcall(function()
					local Motion = require(Client:WaitForChild("MonsterMotion", 1)) :: any
					local g = Motion.GaitOf(s, nil, h)
					standIn.fight = if g == "S" then 0.5 elseif g == "K" or g == "L" then 0.4 elseif g == "C" or g == "F" then 0.2 else 0.3
					standIn.Rig = require(Client:WaitForChild("CreatureRig", 1)) :: any
					standIn.bones, standIn.motion = standIn.Rig.Of(m)
				end)
			else
				m:Destroy()
			end
		end
		local sp = Config.Species[s]
		vfx("Catch", center + Vector3.new(0, h * 0.5, 0), { rarity = sp and sp.rarity, color = sp and sp.color, color2 = sp and sp.color2, height = h, ground = center.Y, model = standIn and standIn.model })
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
		frameShot(6, 1)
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
		if x.biome == b and i ~= s and not x.event then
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
	local model = buildEgg(s, 1)
	sanitize(model)
	model.Parent = getFolder()
	local ok, base, rel, size = pcall(placeOnGround, model, center, faceDir)
	if not ok then
		model:Destroy()
		return
	end
	egg = { model = model, base = base, rel = rel, born = os.clock() }
	local h = (typeof(size) == "Vector3" and size.Y) or 6.4
	camSpeed = math.max(camSpeed, 3)
	frameShot(h, 1.6)
	Effects.Sound("land")
end

-- the egg of a species without sparkles and lights: during the growth only the egg itself changes
local function plainEgg(s: number, mut: number): Model
	local m = buildEgg(s, mut)
	sanitize(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("PointLight") then
			d:Destroy()
		end
	end
	return m
end

-- a repainted part of a Rainbow egg joins the moving rainbow like a built one
local function paintPart(part: BasePart, src: BasePart)
	local off = src:GetAttribute("HueOffset")
	if off ~= nil then
		part:SetAttribute("HueOffset", off)
		game:GetService("CollectionService"):AddTag(part, "Rainbow")
	end
end

local function stageEgg(result)
	lastStageAt = os.clock()
	clearVortex()
	if standIn then
		Effects.Flash(center + Vector3.new(0, 3, 0), 6)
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
		local o: any = {
			folder = getFolder(), now = os.clock(), center = center, toCam = faceDir, config = Config, rarity = (sp and sp.rarity) or 1,
			z = petField(result, "z", 1), m = mut, fx = eggFx(), eye = if sp and sp.rarity >= 7 then Color3.fromRGB(255, 38, 38) else nil,
			sound = Effects.Sound, burst = Effects.Burst, vfx = vfx,
		}
		if nestCF then
			-- the very egg that stood in the pen: same model, same size, same place
			local em = require(Shared:WaitForChild("EggModels"))
			local look = CFrame.lookAt(center, center + faceDir):VectorToObjectSpace(nestCF.LookVector)
			o.egg, o.mode, o.nestH, o.yaw0 = em.Build(result.eggKind), "nest", em.NEST_H, math.atan2(-look.X, -look.Z)
			return EggShow.new(o)
		end
		o.egg = plainEgg(s, 1) -- Normal size, no mutation: both come later, on the egg
		o.paint = if mut > 1 then plainEgg(s, mut) else nil
		o.paintPart = paintPart
		o.monster = scaledMonster(if fromShot then s else motherSpecies(s), 1, 1)
		o.mode = if fromShot then "drop" else "walk"
		return EggShow.new(o)
	end)
	if ok and res then
		show = res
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
		show:Settle(show:Now())
	end
	setDark(false) -- the egg grows in plain daylight
end

local function stageGrow(k: number)
	lastStageAt = os.clock()
	if show then
		show:Grow(k, show:Now())
	elseif egg and egg.model then -- the simple egg just steps up
		local from, to = Config.Sizes[egg.k or 1], Config.Sizes[k]
		if from and to then
			egg.k = k
			local g = to.scale / from.scale
			scaleModel(egg.model, g)
			local r = egg.rel
			egg.rel = CFrame.new(r.Position * g) * (r - r.Position)
		end
	end
	if k >= 8 then
		pcall(function()
			(require(Client:WaitForChild("Audio", 1)) :: any).Duck("egg")
		end)
	end
end

local function stageCrack(n: number)
	lastStageAt = os.clock()
	if show then
		show:Crack(n, show:Now())
	end
end

local function stageHatch(result)
	lastStageAt = os.clock()
	grade("Flash", "hatch")
	if show then
		show:SetRate(1)
		-- a rare or huge one: its black shape already stands in the ball of light
		local s = speciesOf(result)
		local z = petField(result, "z", 1)
		local pre = nil
		if select(2, EggShow.HatchTiming(show.rarity, z)) > 0 then
			pre = scaledMonster(s, petField(result, "m", 1), sizeScale)
		end
		show:Hatch(show:Now(), pre)
		showWild()
		setDark(pre ~= nil) -- (darker round the ball of light)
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
		stageHatch(result)
	end
	clearVortex()
	destroyModel(reveal)
	reveal = nil
	local s = speciesOf(result)
	local mut = petField(result, "m", 1)
	local model = (show and show.pre) or scaledMonster(s, mut, sizeScale)
	if not model then
		return
	end
	if show then
		show:Reveal(model, show:Now())
		setDark(false)
		local rarity = Config.Species[s] and Config.Species[s].rarity
		setRevealMood(model, rarity, true) -- the world goes dark at once, its own light comes on when it lands
		local h = show:RevealHeight()
		local sp = Config.Species[s]
		local pedTop = show:_pedTop(show:Now())
		if not show.rays then
			buildRays(h, pedTop, sp and sp.rarity)
		end
		local mid, floorY = center + Vector3.new(0, pedTop + h * 0.5, 0), center.Y
		local was = show
		task.delay(show.revT.land, function() -- the monster has landed on the pedestal
			if active and show and show == was then
				setRevealMood(model, rarity)
				vfx("Reveal", mid, { height = h, rarity = sp and sp.rarity, color = sp and sp.color, color2 = sp and sp.color2, z = petField(result, "z", 1), m = mut, ground = floorY })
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
	local sp = Config.Species[s]
	buildRays(h, 0, sp and sp.rarity)
	camSpeed = 5
	frameShot(h)
	vfx("Reveal", center + Vector3.new(0, h * 0.5, 0), { height = h, rarity = sp and sp.rarity, color = sp and sp.color, color2 = sp and sp.color2, z = petField(result, "z", 1), m = mut, ground = center.Y })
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
	elseif string.sub(stage, 1, 4) == "grow" then
		stageGrow(tonumber(string.sub(stage, 5)) or 1)
	elseif stage == "paint" then
		lastStageAt = os.clock() -- (EggShow paints by itself, at the same time)
	elseif stage == "jump" then
		lastStageAt = os.clock()
		if show then
			show:Jump(show:Now())
		end
	elseif stage == "fast" or stage == "slow" then
		if show then
			show:SetRate(if stage == "fast" then 2.5 else 1)
		end
	elseif stage == "crack1" or stage == "crack2" or stage == "crack3" then
		stageCrack(tonumber(string.sub(stage, 6)) or 1)
	elseif stage == "hatch" then
		stageHatch(result)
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
