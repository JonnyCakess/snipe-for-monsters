-- Snipe for Monsters :: v12 BULLET CAM ("kill cam"): on a shot that hits a wild monster the camera leaves the
-- scope and chases a chunky LEGO bullet all the way to the monster, then either hands the camera over to the catch
-- cinematic (vortex) without a cut, or flies back into the scope (TOO SLOW / TOO FAR / cooldown / error / timeout).
--
-- Driven by ModeController (shoot path) and Cinematic (TakeHandoff in the "start" stage). No ModeController require
-- (Cinematic requires ModeController, ModeController requires this): everything mode-related comes in as callbacks.
--
-- Timeline (all client side; the Shoot RF is invoked IN PARALLEL by ModeController at the moment of the shot):
--   flight   T = clamp(0.45 + dist * 0.0033, 0.5, 1.2) s. Fast for the first ~72 % of the distance, then a smooth
--            drop to 0.3x speed (slow motion) for the last part. Only the bullet + camera slow down; the world
--            keeps its normal speed. The last ~45 % of the path bends onto the monster's CURRENT hit point (it walks
--            on), so the bullet never misses visually. Camera: blends out of the scope in 0.2 s into a chase
--            position behind / beside the bullet that slowly spirals round it (slight roll), FOV +12.
--   impact   freeze-frame 0.08 s, drawn impact star by monster size + bricks (Vfx.Impact), impact thud, camera shake.
--   hold     the camera follows the monster (small pull-back + wobble) until ModeController resolves the result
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
local SLOW_FROM, SLOW_TO, SLOW_K = 0.72, 0.8, 0.3 -- speed ramps from 1 to SLOW_K between these path fractions
local HOME_FROM = 0.55 -- from this path fraction on, the aim point bends onto the monster's current hit point
local BLEND_IN = 0.2 -- scope -> chase camera blend
local FOV_ADD = 12 -- FOV widening during the fast part (half of it left during the slow motion)
local FREEZE = 0.08 -- impact freeze-frame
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
local INK = Color3.fromRGB(17, 12, 26)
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

-- normalised path time: integral of du / speedMul(u) over 0..1 (constant, computed once)
local function smooth01(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function speedMul(u: number): number
	return 1 + (SLOW_K - 1) * smooth01((u - SLOW_FROM) / (SLOW_TO - SLOW_FROM))
end

local PATH_TIME = 0
do
	local n = 400
	for i = 1, n do
		PATH_TIME += (1 / n) / speedMul((i - 0.5) / n)
	end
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

-- LEGO bullet: brass 1x1 "brick" body with a stud on top, a darker rim at the back and a glowing neon tip.
-- Front = -Z (CFrame.lookAt). Returns { folder, parts = {Part}, offs = {CFrame}, light, trail }
local function buildBullet(color: Color3?, gun: any)
	local folder = Instance.new("Folder")
	folder.Name = "ClientBulletCam"
	local body = newPart("Body", BRASS, Enum.Material.SmoothPlastic, folder)
	body.Size = Vector3.new(0.65, 0.65, 1.3)
	body.Reflectance = 0.25
	local stud = newPart("Stud", BRASS, Enum.Material.SmoothPlastic, folder)
	stud.Shape = Enum.PartType.Cylinder
	stud.Size = Vector3.new(0.15, 0.4, 0.4) -- cylinder axis = X: rotated upright below
	stud.Reflectance = 0.25
	local rim = newPart("Rim", BRASS_DARK, Enum.Material.SmoothPlastic, folder)
	rim.Size = Vector3.new(0.76, 0.76, 0.2)
	local tip = newPart("Tip", (color or TIP):Lerp(Color3.new(1, 1, 1), 0.45), Enum.Material.Neon, folder)
	tip.Shape = Enum.PartType.Ball
	tip.Size = Vector3.new(0.62, 0.62, 0.62)
	local light = Instance.new("PointLight")
	light.Color = TIP
	local look = vfx("GunLook", gun)
	light.Brightness = 0.8 -- only so the brass reads in dark zones
	light.Range = 6
	light.Parent = tip
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.42, 0.6)
	a0.Parent = body
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.42, 0.6)
	a1.Parent = body
	-- two flat trails: the ink edge, and the gun's colour inside it
	local trails = {}
	for i = 1, 2 do
		local p0, p1 = a0, a1
		if i == 2 then
			p0, p1 = Instance.new("Attachment"), Instance.new("Attachment")
			p0.Position, p1.Position = Vector3.new(0, 0.24, 0.5), Vector3.new(0, -0.24, 0.5)
			p0.Parent, p1.Parent = body, body
		end
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = p0, p1
		tr.FaceCamera = true
		tr.LightEmission, tr.LightInfluence = 0, 0
		tr.Lifetime = 0.2
		tr.MinLength = 0
		tr.Color = ColorSequence.new(if i == 1 then INK else (look and look.a) or color or Color3.fromRGB(255, 196, 60))
		tr.Transparency = NumberSequence.new(0)
		tr.WidthScale = NumberSequence.new(1, 0)
		tr.Parent = body
		trails[i] = tr
	end
	return {
		folder = folder,
		parts = { body, stud, rim, tip },
		offs = {
			CFrame.identity,
			CFrame.new(0, 0.4, 0.2) * CFrame.Angles(0, 0, math.pi / 2),
			CFrame.new(0, 0, 0.65),
			CFrame.new(0, 0, -0.68),
		},
		light = light,
		trail = trails[2],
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

-- chase camera behind / beside the bullet, spiralling slowly round the flight line
local function chaseCF(pos: Vector3, dir: Vector3, u: number): CFrame
	local right = dir:Cross(Vector3.yAxis)
	if right.Magnitude < 0.05 then
		right = Vector3.xAxis
	else
		right = right.Unit
	end
	local upv = right:Cross(dir).Unit
	local phi = 0.55 + 1.7 * u -- right-above -> left-above
	local slow = smooth01((u - SLOW_FROM) / (1 - SLOW_FROM))
	local r = 2.6 - 0.6 * u
	local back = 6.5 + 3.5 * slow -- pulls back in the slow motion so the monster fits the frame
	local p = pos - dir * back + (right * math.cos(phi) + upv * math.sin(phi)) * r
	-- never under the floor / inside the canyon walls
	if p.Y < 1.2 then
		p = Vector3.new(p.X, 1.2, p.Z)
	end
	if math.abs(pos.X) < LANE_HALF - 1 and math.abs(p.X) > LANE_HALF - 1 then
		p = Vector3.new(math.sign(p.X) * (LANE_HALF - 1), p.Y, p.Z)
	end
	local look = pos + dir * (12 - 6 * u)
	local roll = math.rad(-7 + 14 * u)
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
	s.shake = 1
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
	local tall = 6
	pcall(function()
		tall = model:GetExtentsSize().Y
	end)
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
			s.u = math.min(1, s.u + s.v * speedMul(s.u) * sdt)
		end
		local u = s.u
		local target = currentTarget(s)
		local aim = s.hit0:Lerp(target, smooth01((u - HOME_FROM) / (1 - HOME_FROM)))
		local d = aim - s.from
		local dir = if d.Magnitude > 1e-3 then d.Unit else s.dir0
		local pos = s.from + d * u
		s.spin += sdt * 18 * speedMul(u)
		if s.bullet then
			placeBullet(s.bullet, CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, s.spin))
		end
		local t = now - s.t0
		local chase = chaseCF(pos, dir, u)
		local cf = s.cam0:Lerp(chase, smooth01(t / BLEND_IN))
		local slow = smooth01((u - SLOW_FROM) / (SLOW_TO - SLOW_FROM))
		cam.CFrame = cf
		cam.FieldOfView = s.fov0 + FOV_ADD * smooth01(t / 0.25) * (1 - 0.5 * slow)
		Effects.Loop("bullet_whoosh", 1, 0.8 + 0.9 * u, 10)
		-- drawn hoops on the fast part, speed lines at the edges of the screen; both gone in the slow motion
		vfx("FlightLines", u > 0.06 and u < SLOW_FROM, s.color)
		local nth = math.floor(u / SLOW_FROM * HOOPS)
		if nth > s.hoop and nth < HOOPS and not s.skip then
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
	local base: CFrame
	if since < FREEZE then
		base = s.impactCam -- freeze-frame
	else
		s.shake *= math.exp(-sdt * 9)
		local pull = smooth01((since - FREEZE) / 1.2) * 3
		local off = s.camOff + (if s.camOff.Magnitude > 0.1 then s.camOff.Unit * pull else Vector3.zero)
		local want = target + off
		s.followPos = s.followPos:Lerp(want, 1 - math.exp(-sdt * 10))
		-- the view eases from the impact line of sight onto the monster's hit point
		local lk = 1 - smooth01((since - FREEZE) / 1.0)
		base = CFrame.lookAt(s.followPos, target + s.lookOff * lk)
			* CFrame.Angles(0, 0, (s.impactRoll or 0) * lk + math.sin(now * 2.6) * 0.012 * (1 - lk))
		if s.shake > 0.01 then
			local a = s.shake * 0.03
			base *= CFrame.Angles(s.rng:NextNumber(-a, a), s.rng:NextNumber(-a, a), s.rng:NextNumber(-a, a) * 0.5)
		end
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
	cam.FieldOfView += ((s.fov0 + FOV_ADD * 0.5) - cam.FieldOfView) * (1 - math.exp(-sdt * 4))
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
	local s = {
		token = tokenCounter,
		phase = "flight",
		t0 = os.clock(),
		T = T,
		v = PATH_TIME / T,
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
		rng = Random.new(),
		shake = 0,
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

-- WORLD ground point under the monster at the moment of the impact (vortex centre)
function BulletCam.ImpactGround(): Vector3?
	return session and session.impactGround or nil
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
BulletCam._PATH_TIME = PATH_TIME

return BulletCam
