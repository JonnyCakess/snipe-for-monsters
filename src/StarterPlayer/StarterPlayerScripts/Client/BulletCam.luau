-- Snipe for Monsters :: v12 BULLET CAM ("kill cam"): on a shot that hits a wild monster the camera leaves the
-- scope and chases a chunky LEGO bullet all the way to the monster, then either hands the camera over to the catch
-- cinematic (vortex) without a cut, or flies back into the scope (TOO SLOW / TOO FAR / cooldown / error / timeout).
--
-- Driven by ModeController (shoot path) and Cinematic (TakeHandoff in the "start" stage). No ModeController require
-- (Cinematic requires ModeController, ModeController requires this): everything mode-related comes in as callbacks.
--
-- Timeline (all client side; the Shoot RF is invoked IN PARALLEL by ModeController at the moment of the shot):
--   flight   T = clamp(0.45 + dist * 0.0033, 0.5, 1.2) s. v28: the camera holds its breath for LAUNCH s (the view tightens
--            while the bullet is already gone), then is torn after it, falls behind and catches up. The last 22-30 studs are
--            in slow motion (SLOW_K x speed): wide view -> narrow one, the camera drops to the bullet's side and looks
--            along it at the monster. Only the bullet + camera slow down. The last ~45 % of the path bends onto the
--            monster's CURRENT hit point (it walks on), so the bullet never misses visually.
--   impact   hit stop FREEZE s: monster and camera stand still, the view punches in, Vfx.Impact draws the star.
--   hold     the monster is thrown back off its feet and rocks (KNOCK, drawn over WildRenderer's pose), the camera recoils on
--            a damped spring and follows it until ModeController resolves the result
--            (ReadyForResult() = 0.3 s after the impact). Resolve(true) = catch: wait for Cinematic's
--            TakeHandoff() (max 2.5 s, else fly back). Resolve(false) = linger 0.4 s on the feedback text,
--            then fly back into the scope in 0.45 s (live scope pose from opts.getReturn()).
-- Skip: Skip() (click / tap / Space / SHOOT button via ModeController) during the flight jumps to the impact.
-- Every end (returned / handoff / aborted / safety timeout) runs cleanup(): render step unbound, bullet + overlay
-- destroyed, whoosh loop faded, the held wild released, the mouse icon restored, then opts.onFinish(reason)
-- exactly once. Abort() is called by ModeController on every mode exit (leave / Q / death / respawn / ReturnToPlot).
--
-- v12 WILD HOLD: the server removes the wild the moment our catch succeeds and broadcasts WildRemove, which would
-- pop the monster in the middle of the flight. While a bullet is in the air its id is HELD: WildRenderer.Remove
-- (looked up through the module table by WildRenderer's own WildRemove handler) is wrapped once so a removal of a
-- held id is deferred until Resolve()/cleanup, where it runs with the requested burst. Any other id is untouched.
--
-- API: Start(opts) -> token?, Active(), IsToken(token), Phase(), ReadyForResult(), ImpactPos(), ImpactGround(),
--      GroundOf(wildEntry), Skip(), Resolve(ok), TakeHandoff() -> (CFrame?, number?), Abort()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local WildPath = require(Shared:WaitForChild("WildPath"))
local Client = script.Parent
local Effects = require(Client:WaitForChild("Effects"))
local WildRenderer = require(Client:WaitForChild("WildRenderer"))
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

local player = Players.LocalPlayer

local BulletCam = {}

----------------------------------------------------------------------------
-- tuning
----------------------------------------------------------------------------
local RENDER_NAME = "SFM_BulletCam"
local T_BASE, T_PER_STUD, T_MIN, T_MAX = 0.45, 0.0033, 0.5, 1.2
local SLOW_FROM, SLOW_K, SLOW_RAMP = 0.72, 0.22, 0.05 -- v28: slow motion speed, and the path share in which it is reached
local SLOW_STUDS = 24 -- length of the slow part (a share of 14 .. 34 % of the path)
local HOME_FROM = 0.55 -- from this path fraction on, the aim point bends onto the monster's current hit point
local LAUNCH = 0.05 -- the camera stays in the scope this long after the shot
local BLEND_IN = 0.2 -- scope -> chase camera blend (starts after LAUNCH)
local FOV_ADD = 15 -- FOV widening during the fast part
local FOV_SLOW = -9 -- and the narrow view of the slow motion
local FOV_HOLD = 4 -- after the impact
local FREEZE = 0.09 -- impact hit stop
local KNOCK_T = 0.75 -- the monster is back on its path after this long
local IMPACT_BEAT = 0.3 -- after the impact before the result is shown
local FAIL_LINGER = 0.4 -- after a failed result before flying back
local RETURN_TIME = 0.45 -- fly back into the scope
local HANDOFF_WAIT = 2.5 -- catch: max wait for Cinematic.TakeHandoff before flying back
local MAX_SESSION = 15 -- hard safety cap for one bullet cam
local SKIP_GRACE = 0.1 -- the click that fired the shot never skips
local MIN_DIST = 3 -- closer than this: no bullet cam (ModeController falls back to the plain bullet)
local LANE_HALF = (Config.Layout and tonumber(Config.Layout.LaneHalf)) or 40

local BRASS = Color3.fromRGB(214, 168, 62)
local BRASS_DARK = Color3.fromRGB(150, 104, 34)
local TIP = Color3.fromRGB(255, 236, 150)
local HOOPS = 6 -- drawn hoops left behind on the fast part of the path

-- sounds (added to Effects' bank; Config.SoundIds overrides still apply). Built-in client files only.
pcall(function()
	local bank = (Effects :: any).SoundBank
	if type(bank) == "table" then
		if bank.bullet_whoosh == nil then
			bank.bullet_whoosh = { id = "rbxasset://sounds/action_falling.ogg", pitch = 1.1, volume = 0.5, loop = true }
		end
		if bank.bullet_impact == nil then
			bank.bullet_impact = { id = "rbxasset://sounds/action_jump_land.mp3", pitch = 1.25, volume = 0.75,
				also = { "boom_tiny", "tick_ding" }, gap = 0.1 }
		end
	end
end)

local function smooth01(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- speed along the path for a slow part that starts at `from`
local function speedMul(u: number, from: number?): number
	return 1 + (SLOW_K - 1) * smooth01((u - (from or SLOW_FROM)) / SLOW_RAMP)
end

-- normalised path time: integral of du / speedMul(u) over 0..1
local function pathTime(from: number?): number
	local n, sum = 120, 0
	for i = 1, n do
		sum += (1 / n) / speedMul((i - 0.5) / n, from)
	end
	return sum
end

local function reducedMotion(): boolean
	local ok, on = pcall(function()
		return (game:GetService("GuiService") :: any).ReducedMotionEnabled
	end)
	return ok and on == true
end

----------------------------------------------------------------------------
-- wild hold (see header)
----------------------------------------------------------------------------
local held: { [any]: { pending: boolean, burst: boolean } } = {}
local origRemove: ((any, boolean?) -> ())? = nil

local function installHold()
	if origRemove then
		return
	end
	local orig = (WildRenderer :: any).Remove
	if type(orig) ~= "function" then
		return
	end
	origRemove = orig
	;(WildRenderer :: any).Remove = function(id, burst: boolean?)
		local h = if id ~= nil then held[id] else nil
		if h then
			h.pending = true
			h.burst = h.burst or burst == true
			return
		end
		return orig(id, burst)
	end
end

local function hold(id)
	if id == nil then
		return
	end
	installHold()
	if origRemove and not held[id] then
		held[id] = { pending = false, burst = false }
	end
end

-- stop holding; a removal that arrived meanwhile happens now (with its burst)
local function release(id)
	if id == nil then
		return
	end
	local h = held[id]
	held[id] = nil
	if h and h.pending and origRemove then
		local f = origRemove
		pcall(f, id, h.burst)
	end
end

----------------------------------------------------------------------------
-- helpers
----------------------------------------------------------------------------
local function yawOf(dir: Vector3): number
	return math.atan2(-dir.X, -dir.Z)
end

-- frame of the wild's feet now (WildPath is a pure function of time; same as WildRenderer draws it)
local function wildFrame(w): CFrame?
	if type(w) ~= "table" then
		return nil
	end
	local ok, pos, dir = pcall(WildPath.At, w, workspace:GetServerTimeNow())
	if not ok or typeof(pos) ~= "Vector3" or typeof(dir) ~= "Vector3" then
		return nil
	end
	local yaw = if not w.removed and type(w.yaw) == "number" then w.yaw else yawOf(dir)
	return CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
end

-- frame of the wild as currently DRAWN (what the scope raycast hit), falling back to the path
local function drawnFrame(w): CFrame?
	if type(w) == "table" and typeof(w.pos) == "Vector3" and type(w.yaw) == "number" then
		return CFrame.new(w.pos) * CFrame.Angles(0, w.yaw, 0)
	end
	return wildFrame(w)
end

function BulletCam.GroundOf(w): Vector3?
	local f = wildFrame(w)
	return f and f.Position or nil
end

----------------------------------------------------------------------------
-- v28 KNOCK: hit stop and knock-back of the monster that was hit. WildRenderer poses it every Heartbeat; we lay our own
-- movement over that pose right before the frame is drawn. A part that WildRenderer has not written since our last
-- write still carries our offset, so its clean pose is remembered (base) and always used as the start.
----------------------------------------------------------------------------
local function near(a: CFrame, b: CFrame): boolean
	return (a.Position - b.Position).Magnitude < 1e-3 and (a.LookVector - b.LookVector).Magnitude < 1e-3
end

local function knockStart(s, w, ground: Vector3?, dir: Vector3, tall: number, calm: boolean)
	local model = type(w) == "table" and w.model or nil
	if not ground or typeof(model) ~= "Instance" or not model.Parent then
		return
	end
	local parts, base, wrote = {}, {}, {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			table.insert(base, d.CFrame)
		end
	end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else Vector3.new(0, 0, -1)
	s.knock = {
		parts = parts, base = base, wrote = wrote, stop = table.clone(base), foot = ground,
		dir = flat, look = CFrame.lookAt(Vector3.zero, flat),
		-- big ones hardly move, small ones fly
		push = math.clamp(3.4 - tall * 0.09, 1.2, 3) * (if calm then 0.5 else 1),
		hop = math.clamp(2.2 - tall * 0.06, 0.6, 1.9) * (if calm then 0.4 else 1),
		lean = math.rad(math.clamp(38 - tall * 0.9, 14, 34)) * (if calm then 0.4 else 1),
	}
end

-- how far it is thrown at time t after the hit stop: along the shot, up, and tipped over backwards
local function knockAt(k, t: number): (Vector3, number)
	local out = 1 - (1 - math.clamp(t / 0.16, 0, 1)) ^ 3
	local back = 1 - smooth01((t - 0.3) / (KNOCK_T - 0.3))
	local up = if t < 0.24 then math.sin(t / 0.24 * math.pi) elseif t < 0.36 then 0.22 * math.sin((t - 0.24) / 0.12 * math.pi) else 0
	local lean = math.exp(-t * 5.5) * math.sin(t * 13) * 1.55 * back -- tips over, swings back past upright, settles
	return k.dir * (k.push * out * back) + Vector3.new(0, k.hop * up, 0), k.lean * lean
end

local function knockStep(s, t: number) -- t < 0: hit stop
	local k = s.knock
	if not k then
		return
	end
	local w = s.wild
	if s.resolved == "ok" or t >= KNOCK_T or w.removed or not w.model or not w.model.Parent then
		if not w.removed and s.resolved ~= "ok" then -- leave it exactly as WildRenderer had it
			for i, p in ipairs(k.parts) do
				if k.wrote[i] and near(p.CFrame, k.wrote[i]) then
					p.CFrame = k.base[i]
				end
			end
		end
		s.knock = nil
		return
	end
	local move, lean = Vector3.zero, 0
	if t >= 0 then
		move, lean = knockAt(k, t)
	end
	local f = wildFrame(w)
	local foot = f and f.Position or k.foot
	local K = CFrame.new(foot + move) * k.look * CFrame.Angles(-lean, 0, 0) * k.look:Inverse() * CFrame.new(-foot)
	local cfs = table.create(#k.parts)
	for i, p in ipairs(k.parts) do
		local cur = p.CFrame
		if not (k.wrote[i] and near(cur, k.wrote[i])) then
			k.base[i] = cur
		end
		cfs[i] = if t < 0 then k.stop[i] else K * k.base[i]
	end
	local ok = pcall(function()
		workspace:BulkMoveTo(k.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end)
	k.wrote = if ok then cfs else {}
	k.move = Vector3.new(move.X, 0, move.Z)
end

local function newPart(name: string, color: Color3, material: Enum.Material, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- LEGO bullet: a studded brass case, a darker rim at the back and a stepped nose in the gun's colour, with one short clean
-- streak behind it (v28: the long black trail hid the monster and the bullet from the camera behind it).
-- Front = -Z (CFrame.lookAt). Returns { folder, parts = {Part}, offs = {CFrame}, light, tail }
local function buildBullet(color: Color3?, gun: any)
	local folder = Instance.new("Folder")
	folder.Name = "ClientBulletCam"
	local look = vfx("GunLook", gun)
	local paint = (look and look.a) or color or TIP
	local body = newPart("Body", BRASS, Enum.Material.Plastic, folder)
	body.Size = Vector3.new(0.75, 0.75, 1.9)
	body.Reflectance = 0.15
	for _, face in ipairs({ "TopSurface", "BottomSurface", "LeftSurface", "RightSurface", "BackSurface" }) do
		(body :: any)[face] = Enum.SurfaceType.Studs
	end
	local rim = newPart("Rim", BRASS_DARK, Enum.Material.Plastic, folder)
	rim.Size = Vector3.new(0.96, 0.96, 0.26)
	rim.BackSurface = Enum.SurfaceType.Studs
	local nose = newPart("Nose", paint, Enum.Material.Plastic, folder)
	nose.Size = Vector3.new(0.62, 0.62, 0.6)
	local tip = newPart("Tip", paint:Lerp(Color3.new(1, 1, 1), 0.4), Enum.Material.Plastic, folder)
	tip.Size = Vector3.new(0.34, 0.34, 0.45)
	local light = Instance.new("PointLight")
	light.Color = TIP
	light.Brightness = 0.8 -- only so the brass reads in dark zones
	light.Range = 6
	light.Parent = body
	-- the streak has a fixed length (a Trail at this speed would reach past the camera and hide everything)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.CFrame = CFrame.new(0, 0, 1.1) * CFrame.Angles(0, -math.pi / 2, 0)
	a1.CFrame = CFrame.new(0, 0, 4) * CFrame.Angles(0, -math.pi / 2, 0)
	a0.Parent, a1.Parent = body, body
	local tail = Instance.new("Beam")
	tail.Attachment0, tail.Attachment1 = a0, a1
	tail.FaceCamera = true
	tail.LightEmission, tail.LightInfluence = 0, 0
	tail.Color = ColorSequence.new(paint:Lerp(Color3.new(1, 1, 1), 0.45))
	tail.Transparency = NumberSequence.new(0)
	tail.Width0, tail.Width1 = 0.62, 0
	tail.CurveSize0, tail.CurveSize1 = 0, 0
	tail.Segments = 1
	tail.Enabled = true
	tail.Parent = body
	return {
		folder = folder,
		parts = { body, rim, nose, tip },
		offs = { CFrame.identity, CFrame.new(0, 0, 0.95), CFrame.new(0, 0, -1.2), CFrame.new(0, 0, -1.7) },
		light = light,
		tail = tail,
		tailEnd = a1,
	}
end

local function placeBullet(b, cf: CFrame)
	local cfs = table.create(#b.parts)
	for i, off in ipairs(b.offs) do
		cfs[i] = cf * off
	end
	local ok = pcall(function()
		workspace:BulkMoveTo(b.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end)
	if not ok then
		for i, p in ipairs(b.parts) do
			p.CFrame = cfs[i]
		end
	end
end

local function hideBullet(b)
	for _, p in ipairs(b.parts) do
		p.Transparency = 1
	end
	b.light.Enabled = false
	b.tail.Enabled = false
end

-- letterbox bars + skip hint (below the game UI: DisplayOrder 3 < 4/5)
local function buildOverlay()
	local pg = player and player:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return nil
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "SFM_BulletCam"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 3
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local function bar(name: string, y: number, anchorY: number): Frame
		local f = Instance.new("Frame")
		f.Name = name
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.new(0, 0, 0)
		f.BackgroundTransparency = 0.05
		f.AnchorPoint = Vector2.new(0, anchorY)
		f.Position = UDim2.fromScale(0, y)
		f.Size = UDim2.fromScale(1, 0)
		f.Parent = gui
		return f
	end
	local top = bar("Top", 0, 0)
	local bottom = bar("Bottom", 1, 1)
	local hint = Instance.new("TextLabel")
	hint.Name = "Skip"
	hint.BackgroundTransparency = 1
	hint.AnchorPoint = Vector2.new(1, 0.5)
	hint.Position = UDim2.new(1, -16, 0.5, 0)
	hint.Size = UDim2.new(0.4, 0, 0.6, 0)
	hint.Font = Enum.Font.FredokaOne
	hint.TextScaled = true
	hint.TextXAlignment = Enum.TextXAlignment.Right
	hint.TextColor3 = Color3.new(1, 1, 1)
	hint.TextTransparency = 0.35
	local touchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	hint.Text = if touchOnly then "TAP TO SKIP" else "CLICK TO SKIP"
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = 22
	cap.Parent = hint
	hint.Parent = bottom
	gui.Parent = pg
	local info = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(top, info, { Size = UDim2.fromScale(1, 0.075) }):Play()
	TweenService:Create(bottom, info, { Size = UDim2.fromScale(1, 0.075) }):Play()
	return { gui = gui, top = top, bottom = bottom, hint = hint }
end

local function overlayBars(ov, on: boolean, time: number)
	if not ov then
		return
	end
	pcall(function()
		local info = TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		local h = if on then 0.075 else 0
		TweenService:Create(ov.top, info, { Size = UDim2.fromScale(1, h) }):Play()
		TweenService:Create(ov.bottom, info, { Size = UDim2.fromScale(1, h) }):Play()
	end)
end

----------------------------------------------------------------------------
-- session
----------------------------------------------------------------------------
local session = nil
local tokenCounter = 0

local cleanup: (reason: string) -> ()

-- chase camera. Fast part: straight behind the bullet, which first runs away from it and is then caught up with (lag 1 -> 0).
-- Slow part: down to the bullet's side, so the bullet is big in front and the monster stands behind it.
local function chaseCF(pos: Vector3, dir: Vector3, u: number, s): CFrame
	local right = dir:Cross(Vector3.yAxis)
	if right.Magnitude < 0.05 then
		right = Vector3.xAxis
	else
		right = right.Unit
	end
	local upv = right:Cross(dir).Unit
	local slow = smooth01((u - s.slowFrom) / math.max(0.05, 1 - s.slowFrom))
	local lag = (1 - smooth01(u / (s.slowFrom * 0.8)))
	local phi = 1.15 - 1.0 * smooth01(u / s.slowFrom) + 0.35 * slow -- above -> beside it
	local r = 2.3 + 0.9 * slow
	local back = 5.5 + 6 * lag + (s.stand - 5.5) * slow -- and far enough away for a big monster
	local side = s.side
	local p = pos - dir * back + (right * (math.cos(phi) * side) + upv * math.sin(phi)) * r
	-- never under the floor / inside the canyon walls
	if p.Y < 1.2 then
		p = Vector3.new(p.X, 1.2, p.Z)
	end
	if math.abs(pos.X) < LANE_HALF - 1 and math.abs(p.X) > LANE_HALF - 1 then
		p = Vector3.new(math.sign(p.X) * (LANE_HALF - 1), p.Y, p.Z)
	end
	local look = pos + dir * (12 - 6 * u)
	local roll = math.rad((-9 + 15 * smooth01(u / s.slowFrom) - 4 * slow) * side) * s.calmK
	return CFrame.lookAt(p, look) * CFrame.Angles(0, 0, roll)
end

local function currentTarget(s): Vector3
	if s.localHit then
		local f = wildFrame(s.wild)
		if f then
			return f * s.localHit
		end
	end
	return s.hit0
end

local function doImpact(s, now: number, target: Vector3, dir: Vector3, camCF: CFrame)
	s.phase = "impact"
	s.tImpact = now
	s.impactPos = target
	s.impactDir = dir
	local f = wildFrame(s.wild)
	s.impactGround = f and f.Position or nil
	s.impactCam = camCF
	s.camOff = camCF.Position - target
	-- look point on the impact camera's own line of sight (same distance as the target): no turn after the freeze
	s.lookOff = (camCF.Position + camCF.LookVector * s.camOff.Magnitude) - target
	s.followPos = camCF.Position
	local up = CFrame.lookAt(camCF.Position, camCF.Position + camCF.LookVector)
	local rel = up:ToObjectSpace(camCF)
	s.impactRoll = math.atan2(rel.RightVector.Y, rel.RightVector.X) -- faded out during the hold
	s.fovHit = workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView or s.fov0
	if s.bullet then
		placeBullet(s.bullet, CFrame.lookAt(target, target + dir))
		hideBullet(s.bullet)
	end
	Effects.Loop("bullet_whoosh", 0, 1.7, 14)
	Effects.Sound("bullet_impact")
	grade("Flash", "hit")
	-- v13: the world reacts where the bullet lands (critters flee, leaves fall, nearby monsters flinch)
	local pos, id = s.impactPos, s.id
	task.spawn(function()
		local m = Client:FindFirstChild("Ambience")
		local okA, amb = pcall(function()
			return if m then require(m) :: any else nil
		end)
		if okA and type(amb) == "table" and type(amb.OnShot) == "function" and pos then
			pcall(amb.OnShot, pos, { wildId = id })
		end
	end)
	local sp = type(s.wild) == "table" and Config.Species[s.wild.s] or nil
	local model = type(s.wild) == "table" and s.wild.model or nil
	local tall = s.tall
	knockStart(s, s.wild, s.impactGround, dir, s.tall, s.calmK < 1)
	vfx("FlightLines", false)
	vfx("Impact", target - dir * 0.6, { height = tall, color = sp and sp.color, color2 = sp and sp.color2, gun = s.gun, model = model,
		ground = s.impactGround and s.impactGround.Y or nil, dir = dir })
	if s.overlay then
		s.overlay.hint.Visible = false
	end
end

local function startReturn(s, now: number)
	local cam = workspace.CurrentCamera
	s.phase = "return"
	s.tRet = now
	s.retFrom = cam and cam.CFrame or s.impactCam
	s.retFov = cam and cam.FieldOfView or s.fov0
	overlayBars(s.overlay, false, RETURN_TIME)
end

local function step(dt: number)
	local s = session
	if not s then
		return
	end
	local now = os.clock()
	local okA, alive = pcall(s.alive)
	if not okA or not alive then
		cleanup("aborted")
		return
	end
	if now - s.t0 > MAX_SESSION then
		cleanup("timeout")
		return
	end
	if s.hidMouse and UserInputService.MouseIconEnabled then
		UserInputService.MouseIconEnabled = false -- ModeController.SetCinematic(true) frees (and shows) the cursor
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Scriptable
	end
	local sdt = math.min(dt, 1 / 20) -- a frame hitch slows the bullet down instead of teleporting it

	if s.phase == "flight" then
		if s.skip then
			s.u = 1
		else
			s.u = math.min(1, s.u + s.v * speedMul(s.u, s.slowFrom) * sdt)
		end
		local u = s.u
		local target = currentTarget(s)
		local aim = s.hit0:Lerp(target, smooth01((u - HOME_FROM) / (1 - HOME_FROM)))
		local d = aim - s.from
		local dir = if d.Magnitude > 1e-3 then d.Unit else s.dir0
		local pos = s.from + d * u
		s.spin += sdt * 18 * speedMul(u, s.slowFrom)
		if s.bullet then
			placeBullet(s.bullet, CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, s.spin))
		end
		local t = now - s.t0
		local chase = chaseCF(pos, dir, u, s)
		local k = math.clamp((t - LAUNCH) / BLEND_IN, 0, 1)
		local cf = s.cam0:Lerp(chase, if u >= 1 then 1 else k * k * k * (k * (k * 6 - 15) + 10)) -- held, then torn after it
		local slow = smooth01((u - s.slowFrom) / 0.12)
		if s.bullet then
			s.bullet.tailEnd.CFrame = CFrame.new(0, 0, 4 - 1.9 * slow) * CFrame.Angles(0, -math.pi / 2, 0)
		end
		cam.CFrame = cf
		local wide = smooth01((t - LAUNCH) / 0.16)
		cam.FieldOfView = s.fov0 - 3 * smooth01(t / LAUNCH) * (1 - wide) + (FOV_ADD * wide * (1 - slow) + FOV_SLOW * slow) * s.calmK
		-- the whoosh climbs with the speed and sinks away in the slow motion
		Effects.Loop("bullet_whoosh", 1 - 0.45 * slow, (0.9 + 0.8 * math.min(1, u / s.slowFrom)) * (1 - 0.55 * slow), 14)
		-- drawn hoops on the fast part, speed lines at the edges of the screen; both gone in the slow motion
		vfx("FlightLines", u > 0.06 and u < s.slowFrom, s.color)
		local nth = math.floor(u / s.slowFrom * HOOPS)
		if nth > s.hoop and nth <= HOOPS and not s.skip then
			s.hoop = nth
			vfx("Hoop", pos + dir * 2, dir, s.gun)
		end
		if u >= 1 then
			doImpact(s, now, target, dir, cf)
		end
		return
	end

	-- after the impact: follow the monster (it keeps walking), small pull-back, wobble + decaying shake
	local since = now - (s.tImpact or now)
	local target = currentTarget(s)
	knockStep(s, since - FREEZE)
	local base: CFrame
	if since < FREEZE then
		base = s.impactCam -- hit stop
	else
		local a = since - FREEZE
		-- recoil: thrown back along the line of sight, over the end point and back onto it
		local pull = (3.2 * (1 - math.exp(-a * 9) * (math.cos(a * 15) + 0.3 * math.sin(a * 15)))) * smooth01(a / 0.12) + 0.8 * smooth01(a / 1.2)
		local off = s.camOff + (if s.camOff.Magnitude > 0.1 then s.camOff.Unit * pull else Vector3.zero)
		local want = target + off
		s.followPos = s.followPos:Lerp(want, 1 - math.exp(-sdt * 14))
		-- the view eases from the impact line of sight onto the monster's hit point
		local lk = 1 - smooth01(a / 1.0)
		-- one clean jolt that dies away (up, and a lean to the side), no random jitter
		local jolt = math.exp(-a * 9) * s.calmK
		base = CFrame.lookAt(s.followPos, target + s.lookOff * lk)
			* CFrame.Angles(math.rad(1.4) * math.sin(a * 31) * jolt, 0,
				(s.impactRoll or 0) * lk + math.rad(2.6) * s.side * math.sin(a * 23) * jolt + math.sin(now * 2.6) * 0.012 * (1 - lk) * s.calmK)
	end

	if s.phase == "impact" and since >= FREEZE then
		s.phase = "hold"
	end
	if s.phase == "hold" then
		if s.resolved == "fail" and now - s.tResolved >= FAIL_LINGER then
			startReturn(s, now)
		elseif s.resolved == "ok" and now - s.tResolved >= HANDOFF_WAIT then
			startReturn(s, now) -- Cinematic never asked for the camera: give it back to the scope
		end
	end
	if s.phase == "return" then
		local k = math.clamp((now - s.tRet) / RETURN_TIME, 0, 1)
		local e = k * k * k * (k * (k * 6 - 15) + 10) -- smootherstep
		local okR, retCF, retFov = pcall(s.getReturn)
		if not okR or typeof(retCF) ~= "CFrame" then
			retCF, retFov = s.cam0, s.fov0
		end
		local fovT = tonumber(retFov) or s.fov0
		cam.CFrame = s.retFrom:Lerp(retCF, e)
		cam.FieldOfView = s.retFov + (fovT - s.retFov) * e
		if k >= 1 then
			cleanup("returned")
		end
		return
	end
	cam.CFrame = base
	-- zoom punch: snaps in during the hit stop, springs out past the end value
	local goal = s.fov0 + FOV_HOLD
	local punch = s.fovHit - 7 * s.calmK
	if since < FREEZE then
		cam.FieldOfView = s.fovHit + (punch - s.fovHit) * (1 - (1 - since / FREEZE) ^ 3)
	else
		local a = since - FREEZE
		cam.FieldOfView = goal + (punch - goal) * math.exp(-a * 8) * math.cos(a * 11)
	end
end

cleanup = function(reason: string)
	local s = session
	if not s then
		return
	end
	session = nil
	pcall(function()
		RunService:UnbindFromRenderStep(RENDER_NAME)
	end)
	Effects.Loop("bullet_whoosh", 0, nil, 14)
	vfx("FlightLines", false)
	pcall(knockStep, s, KNOCK_T) -- (a monster that stays gets its own pose back)
	release(s.id)
	if s.bullet then
		pcall(function()
			s.bullet.folder:Destroy()
		end)
		s.bullet = nil
	end
	if s.overlay then
		pcall(function()
			s.overlay.gui:Destroy()
		end)
		s.overlay = nil
	end
	if s.hidMouse then
		pcall(function()
			UserInputService.MouseIconEnabled = true
		end)
	end
	if s.onFinish then
		local ok, err = pcall(s.onFinish, reason)
		if not ok then
			warn("[BulletCam] onFinish error:", err)
		end
	end
end

----------------------------------------------------------------------------
-- public
----------------------------------------------------------------------------
-- opts = { from: Vector3 (muzzle), hit: Vector3 (raycast hit on the wild), wild = WildRenderer entry?, id = wild id?,
--   camCF: CFrame (scope camera now), fov: number, color: Color3?, gun: number? (its Vfx look), alive: () -> boolean (false = abort),
--   getReturn: () -> (CFrame, number) (live scope camera pose / FOV), onFinish: (reason: string) -> () }
-- reason: "returned" | "handoff" | "aborted" | "timeout". Returns a token, or nil when no bullet cam was started.
function BulletCam.Start(opts): number?
	if session then
		cleanup("aborted")
	end
	if type(opts) ~= "table" or typeof(opts.from) ~= "Vector3" or typeof(opts.hit) ~= "Vector3"
		or typeof(opts.camCF) ~= "CFrame" or type(opts.alive) ~= "function" or type(opts.getReturn) ~= "function" then
		return nil
	end
	local d = opts.hit - opts.from
	local dist = d.Magnitude
	if dist < MIN_DIST or dist ~= dist then
		return nil
	end
	tokenCounter += 1
	local T = math.clamp(T_BASE + dist * T_PER_STUD, T_MIN, T_MAX)
	local slowFrom = 1 - math.clamp(SLOW_STUDS / dist, 0.14, 0.34)
	local tall = 6
	pcall(function()
		tall = opts.wild.model:GetExtentsSize().Y
	end)
	local s = {
		slowFrom = slowFrom,
		tall = tall,
		stand = math.clamp(4.5 + tall * 0.4, 6, 12.5), -- camera distance at the hit
		-- the camera passes on the side of the middle of the lane (never between the monster and a wall)
		side = if d:Cross(Vector3.yAxis).X * opts.hit.X > 0 then -1 else 1,
		calmK = if reducedMotion() then 0.3 else 1,
		knock = nil :: any,
		fovHit = tonumber(opts.fov) or 70,
		token = tokenCounter,
		phase = "flight",
		t0 = os.clock(),
		T = T,
		v = pathTime(slowFrom) / T,
		u = 0,
		spin = 0,
		skip = false,
		from = opts.from,
		hit0 = opts.hit,
		dir0 = d.Unit,
		color = opts.color,
		wild = opts.wild,
		gun = opts.gun,
		hoop = 0,
		id = opts.id,
		localHit = nil :: Vector3?,
		cam0 = opts.camCF,
		fov0 = tonumber(opts.fov) or 70,
		alive = opts.alive,
		getReturn = opts.getReturn,
		onFinish = opts.onFinish,
		resolved = nil :: string?,
		tResolved = 0,
		hidMouse = false,
	}
	local f0 = drawnFrame(opts.wild)
	if f0 then
		s.localHit = f0:PointToObjectSpace(opts.hit)
	end
	session = s
	hold(opts.id)
	local okB, b = pcall(buildBullet, opts.color, opts.gun)
	if okB and b then
		s.bullet = b
		placeBullet(b, CFrame.lookAt(opts.from, opts.from + s.dir0))
		b.folder.Parent = workspace
	end
	local okO, ov = pcall(buildOverlay)
	if okO then
		s.overlay = ov
	end
	if UserInputService.MouseEnabled then
		pcall(function()
			UserInputService.MouseIconEnabled = false
		end)
		s.hidMouse = true
	end
	vfx("Muzzle", opts.from + s.dir0 * 6, s.dir0, opts.gun) -- ahead of the gun: the chasing camera flies through it
	pcall(function()
		RunService:UnbindFromRenderStep(RENDER_NAME)
	end)
	RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 3, function(dt)
		local ok, err = pcall(step, dt)
		if not ok then
			warn("[BulletCam] render error:", err)
			local cur = session
			if cur then
				-- never get stuck: put the scope camera back on the next ModeController frame
				cleanup("aborted")
			end
		end
	end)
	return s.token
end

function BulletCam.Active(): boolean
	return session ~= nil
end

function BulletCam.IsToken(token: number?): boolean
	return session ~= nil and token ~= nil and session.token == token
end

function BulletCam.Phase(): string?
	return session and session.phase or nil
end

-- the impact has happened and the short impact beat is over: show the result now
function BulletCam.ReadyForResult(): boolean
	local s = session
	return s ~= nil and s.phase ~= "flight" and s.tImpact ~= nil and os.clock() - s.tImpact >= IMPACT_BEAT
end

function BulletCam.ImpactPos(): Vector3?
	return session and session.impactPos or nil
end

-- WORLD ground point under the monster that was hit (vortex centre)
function BulletCam.ImpactGround(): Vector3?
	local s = session
	if not s or not s.impactGround then
		return nil
	end
	local f = wildFrame(s.wild)
	if not (s.knock and s.knock.move and f) then
		return s.impactGround
	end
	return f.Position + s.knock.move -- where it is drawn now: the catch scene's stand-in appears on the same spot
end

function BulletCam.Skip()
	local s = session
	if not s then
		return
	end
	if s.phase == "flight" then
		if os.clock() - s.t0 >= SKIP_GRACE then
			s.skip = true
		end
	elseif s.phase == "hold" and s.resolved == "fail" then
		s.tResolved = os.clock() - FAIL_LINGER -- fly back now
	elseif s.phase == "return" then
		s.tRet = os.clock() - RETURN_TIME -- finish the fly-back on the next frame
	end
end

-- ok = catch (camera waits for Cinematic.TakeHandoff); false = feedback, then back into the scope.
-- Releases the held wild (a pending removal pops it now).
function BulletCam.Resolve(ok: boolean)
	local s = session
	if not s or s.resolved then
		return
	end
	s.resolved = if ok then "ok" else "fail"
	s.tResolved = os.clock()
	release(s.id)
	if not ok and s.impactPos then
		-- (ModeController draws TOO FAR / TOO SLOW at the impact point)
	end
end

-- Cinematic "start": take over the camera. Returns the current camera pose (CFrame, FOV) when this was a successful
-- shot (glide from it, no cut), else nil. Ends any bullet cam either way (the cinematic owns the camera now).
function BulletCam.TakeHandoff(): (CFrame?, number?)
	local s = session
	if not s then
		return nil, nil
	end
	local cf, fov = nil, nil
	local cam = workspace.CurrentCamera
	if s.resolved == "ok" and cam then
		cf, fov = cam.CFrame, cam.FieldOfView
	end
	cleanup("handoff")
	return cf, fov
end

-- leave / Q / death / respawn / ReturnToPlot: drop everything now (the caller restores the camera)
function BulletCam.Abort()
	if session then
		cleanup("aborted")
	end
end

-- for tests / tuning: flight time for a distance
function BulletCam.FlightTime(dist: number): number
	return math.clamp(T_BASE + dist * T_PER_STUD, T_MIN, T_MAX)
end

BulletCam._speedMul = speedMul
BulletCam._knockAt = knockAt

return BulletCam
