-- Snipe for Monsters :: modes (base / snipe / train), camera, aiming input (touch + mouse + gamepad),
-- shooting, training auto-fire and plot ProximityPrompts.
-- Modes are entered by walking onto the yellow SHOOT STRIP at the lane head (Config.ShootStrip, shared, anyone) /
-- into the white TrainZone of your own plot; LEAVE (UI Bind "Mode" "base") exits and steps the character back
-- out of the zone. A zone only re-triggers after the character has been clearly outside it (+ a short cooldown).
-- API: Init(), SetMode(mode), GetMode(), LastHit() -> {pos, hit, s, id, t}? (WORLD positions),
-- SetCinematic(on), IsCinematic()
-- v7b: NO snipe pads. Anyone (any plot, or none yet) whose root is inside Config.ShootStrip's x/z bounds and
-- roughly at its height enters snipe mode EXACTLY where they stand (anchored there facing -Z, no teleport);
-- several players can share the strip, no ownership checks. LEAVE steps them ~6 studs +Z off the strip. While
-- scoped the camera rides the lane (see v6 below).
-- Training stays plot-local; keep using CFrame maths (origin * localVec, origin:VectorToWorldSpace(dir)).
-- PC sniping: mouse aims directly (MouseBehavior.LockCenter), left click shoots, hold Left Alt / right mouse to
-- free the cursor, Q leaves. While sniping/training the character cannot move (WalkSpeed/Jump 0, controls
-- disabled, HRP anchored, WASD/arrows sunk via ContextActionService) and ProximityPrompts are hidden.
-- v6 (SPEC6, like Snipe For Animals): ZOOM = a camera DOLLY down the lane (Config.ScopeTravel), not a telephoto.
-- Travel fraction 0 = camera low over the lane start (0, height0, startZ) looking straight down the lane;
-- 1 = (0, height1, farZ(max reachable biome) + ahead), just before the MAX RANGE marker. W/S held move the
-- fraction at ScopeTravel.speed/s, wheel/keycaps/pinch step it, the HUD slider sets it; the camera glides there
-- with a critically damped spring. FOV ~constant (ScopeTravel.fov, tightening toward gunFovMin at full travel
-- for better guns). Yaw/pitch are relative to straight down the lane (-Z). ModeController.ScopeCamPos() gives the
-- current scope camera position (Cinematic uses it).
-- v12 BULLET CAM: a shot that hits a wild starts BulletCam (the camera chases a LEGO bullet to the monster) while the
-- Shoot RF runs in parallel; cinematic = true (bulletCine) hides the scope HUD / frees the mouse during it. The
-- result is handled after the impact: catch -> ShowRoll (Cinematic "start" takes the camera over from the bullet
-- cam), anything else -> feedback + fly back into the scope. Any click / tap / Space / SHOOT during the flight skips
-- to the impact; every mode exit (leaveMode) aborts it. Misses keep the plain tracer (no camera move).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ContextActionService = game:GetService("ContextActionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(Shared:WaitForChild("Net"))
local Client = script.Parent
local Store = require(Client:WaitForChild("Store"))
local Effects = require(Client:WaitForChild("Effects"))
local WildRenderer = require(Client:WaitForChild("WildRenderer"))
-- v12: bullet cam (camera chases the bullet to the monster); optional, the plain bullet is used without it
local BulletCam: any = nil
do
	local ok, mod = pcall(function()
		return require(Client:WaitForChild("BulletCam", 10))
	end)
	if ok and type(mod) == "table" then
		BulletCam = mod
	else
		warn("[ModeController] BulletCam unavailable:", mod)
	end
end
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
local aimModel: Instance? = nil -- wild model carrying the target rim
local function setAimModel(m: Instance?)
	if m == aimModel then
		return
	end
	if (m == nil) ~= (aimModel == nil) then
		grade(if m then "Push" else "Clear", "target")
	end
	aimModel = m
	grade("SetTarget", m)
end

local UI = {}
do
	local ok, mod = pcall(function()
		return require(Client:WaitForChild("UI", 15))
	end)
	if ok and type(mod) == "table" then
		UI = mod
	else
		warn("[ModeController] UI module unavailable:", mod)
	end
end

local player = Players.LocalPlayer
local Layout = Config.Layout

local ModeController = {}

----------------------------------------------------------------------------
-- constants
----------------------------------------------------------------------------
local RED = Color3.fromRGB(255, 70, 70)
local TRAIN_RED = Color3.fromRGB(255, 60, 60)
local GREEN = Color3.fromRGB(90, 235, 110)
local GREY = Color3.fromRGB(220, 220, 220)

-- v6: yaw/pitch are OFFSETS from straight down the lane (-Z, level)
local YAW_MAX = math.rad(65)
local PITCH_MIN = math.rad(-60)
local PITCH_MAX = math.rad(45) -- v25.1 (user: "let me aim more up"; it was 15)
local START_PITCH = math.rad(-3)
local LANE_DIR = Vector3.new(0, 0, -1) -- v7: everyone faces straight down the lane while sniping
local TAP_PX = 10
local TAP_TIME = 0.35
local MOUSE_SENS = 0.0035 -- radians per pixel at FOV 70 (scaled by FOV / 70)
local TOUCH_SENS = 0.0042
local STICK_SPEED = 2.2 -- radians per second at FOV 70
local TRAIN_MIN_GAP = 0.11
local RAY_LEN = 4000
local RENDER_NAME = "SFM_ModeCamera"
-- v6 scope travel (Config.ScopeTravel is the contract; local fallbacks if it is missing)
local TRAVEL_DEFAULTS = { startZ = -3, height0 = 13, height1 = 11, ahead = 70, fov = 62, gunFovMin = 48, speed = 0.55 }
local WHEEL_STEP = 0.08 -- travel fraction per mouse-wheel notch
local PAD_STEP = 0.15 -- travel fraction per D-pad press
local PINCH_GAIN = 1.6 -- travel fraction per screen-height of pinch spread
local SPRING_W = 4.5 -- critically damped camera glide (rad/s); ~1 s to settle
local STEP_BACK = 8
local BLOCK_ACTION = "SFMBlockMove"
local BLOCK_KEYS = {
	Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
	Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right,
	Enum.KeyCode.Space, Enum.KeyCode.ButtonA, Enum.KeyCode.Thumbstick1, -- jump + gamepad move
}

----------------------------------------------------------------------------
-- state
----------------------------------------------------------------------------
local mode = "base"
local started = false

local yaw, pitch, tYaw, tPitch = 0, START_PITCH, 0, START_PITCH
local yawLo, yawHi = -YAW_MAX, YAW_MAX
-- v6 travel: tTravel = target fraction 0..1 (slider), cam* = spring-smoothed camera position along the lane
local tTravel = 0
local camZ, camVz, camY, camVy = -3, 0, 13, 0
local camFov = 62
local lastBiomeShown: number? = -1
-- v28 gun feel (see "gun feel" below): t = time of the shot, w = weight of the gun 0..1, side = lean of the last shot
local feel = { t = -10, w = 0, side = 1, pitch = 0, roll = 0, zoom = 1, turn = 0, turnV = 0, lastYaw = 0, open = -10, calm = false, train = 0, trainV = 0, trainSide = 1, combo = 0, lean = 0, body = nil :: any }
local lastScope: boolean? = nil
local lastGun = 0
local armed = { snipe = true, train = true } -- zone may trigger only after being outside it
local cinematic = false -- Cinematic module owns the camera while true
local bulletCine = false -- v12: cinematic = true was set by the bullet cam (released on its end unless handed off)
local lastHit = nil -- { pos = ground point under the monster, hit = ray hit point, s, id, t }
local aimTimer = 0
local equipTimer = 0
local lastRenderWarn = -100

local lastShot = -100
local lastBossShot = -100
local CRIT = Color3.fromRGB(255, 205, 60)
local shootPending = false
local pendingSince = 0
local lastTrain = -100

local touches = {} -- [InputObject] = { last = Vector2, t = number, moved = number, pinch = boolean }
local touchCount = 0
local pinchDist: number? = nil
local mouseDrag = nil -- train mode click-to-fire: { kind = UserInputType, t = number, moved = number }
local mouseLocked = false -- PC snipe: MouseBehavior.LockCenter currently applied by us
local savedMove = nil -- { hum = Humanoid, ws, jp, jh, ujp } saved on mode entry, restored on leave
local moveBlocked = false
local promptsSaved: boolean? = nil -- ProximityPromptService.Enabled before entering a mode
local stick = Vector2.zero

local hidden = {} -- parts/decals whose LocalTransparencyModifier we force to 1
local hideConn: RBXScriptConnection? = nil
local diedConn: RBXScriptConnection? = nil
local equipToken = 0
local flashTween: Tween? = nil

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.IgnoreWater = true

local ShootRF = Net.Get("Shoot")
local TrainHitRE = Net.Get("TrainHit")
local ActionRF = Net.Get("Action")

----------------------------------------------------------------------------
-- helpers
----------------------------------------------------------------------------
local function uiCall(name: string, ...)
	local f = UI[name]
	if type(f) ~= "function" then
		return nil
	end
	local ok, res = pcall(f, ...)
	if not ok then
		warn("[ModeController] UI." .. name .. " error:", res)
		return nil
	end
	return res
end

local function v3(v: any, default: Vector3): Vector3
	if typeof(v) == "Vector3" then
		return v
	end
	return default
end

local function uiBusy(): boolean
	return uiCall("IsBusy") == true
end

local function notifyMode(m: string)
	uiCall("SetMode", m)
	pcall(WildRenderer.SetMode, m)
end

local function getPlot(): number?
	local i = player:GetAttribute("PlotIndex")
	if type(i) == "number" then
		return i
	end
	return nil
end

local function plotOrigin(): CFrame?
	local i = getPlot()
	if i then
		return Config.PlotOrigin(i)
	end
	return nil
end

-- v7b: the shared shooting strip at the lane head (WORLD). Defaults mirror Config.ShootStrip.
local STRIP_TOL = 0.5 -- inside: within the bounds + this
local STRIP_EXIT = 1.5 -- re-armed only once beyond the bounds + this
local SNIPE_COOLDOWN = 1.0 -- seconds after leaving snipe before the strip may trigger again
local snipeLeftAt = -100
local function shootStrip(): (number, number, number, number, number)
	local st = (Config :: any).ShootStrip
	local function n(k: string, d: number): number
		return (type(st) == "table" and tonumber(st[k])) or d
	end
	return n("xMin", -40), n("xMax", 40), n("zMin", 0), n("zMax", 8), n("y", 12)
end

-- returns (inside, clearlyOutside) for a root position
local function inStrip(pos: Vector3): (boolean, boolean)
	local x0, x1, z0, z1, y = shootStrip()
	local dy = pos.Y - y
	local vertOk = dy > -3 and dy < 9
	local inside = vertOk and pos.X >= x0 - STRIP_TOL and pos.X <= x1 + STRIP_TOL
		and pos.Z >= z0 - STRIP_TOL and pos.Z <= z1 + STRIP_TOL
	local outside = not vertOk or pos.X < x0 - STRIP_EXIT or pos.X > x1 + STRIP_EXIT
		or pos.Z < z0 - STRIP_EXIT or pos.Z > z1 + STRIP_EXIT
	return inside, outside
end

local function getChar()
	local char = player.Character
	if not char then
		return nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp or hum.Health <= 0 then
		return nil
	end
	return char, hum, hrp
end

local function gunIndex(): number
	local s = Store.Get()
	local g = s and s.gun or 1
	if not Config.Guns[g] then
		g = 1
	end
	return g
end

local function gunColor(): Color3
	return Config.Guns[gunIndex()].color
end

local function gunHasScope(g: number?): boolean
	local gun = Config.Guns[g or gunIndex()]
	if not gun then
		return false
	end
	if gun.scope ~= nil then
		return gun.scope == true
	end
	return (tonumber(gun.zoom) or 3) > 3 -- legacy data without the flag
end

----------------------------------------------------------------------------
-- v6 scope travel geometry
----------------------------------------------------------------------------
local function travelCfg(key: string): number
	local st = (Config :: any).ScopeTravel
	local v = type(st) == "table" and tonumber(st[key]) or nil
	return v or TRAVEL_DEFAULTS[key]
end

-- highest biome b with range >= Config.RangeNeeded(b) (same rule as the server's Shoot check), at least 1
local function maxBiome(): number
	local snap = Store.Get()
	local range = (snap and tonumber(snap.range)) or 0
	local best = 1
	for b = 1, #Config.Biomes do
		local ok, need = pcall(Config.RangeNeeded, b)
		need = if ok and type(need) == "number" then need else (Config.Biomes[b].range or 0)
		if range >= need then
			best = b
		else
			break
		end
	end
	return best
end

-- WORLD z of the MAX RANGE point (far edge of the max reachable biome)
local function maxRangeZ(): number
	local ok, _, far = pcall(Config.BiomeZ, maxBiome())
	if ok and type(far) == "number" then
		return far
	end
	return (tonumber(Layout.LaneStart) or 0) - (tonumber(Layout.BiomeLen) or 110)
end

-- z of the camera at travel 0 / 1
local function travelEnds(): (number, number)
	local z0 = travelCfg("startZ")
	local z1 = math.min(maxRangeZ() + travelCfg("ahead"), z0 - 1) -- never travel backwards
	return z0, z1
end

-- v17: travel fraction that puts the camera just before the furthest biome the player's Range reaches
local function autoTravel(): number
	local st = (Config :: any).ScopeTravel
	if type(st) == "table" and st.auto == false then
		return 0
	end
	local ok, near = pcall(Config.BiomeZ, maxBiome())
	if not ok or type(near) ~= "number" then
		return 0
	end
	local z0, z1 = travelEnds()
	local back = (type(st) == "table" and tonumber(st.autoBack)) or 14
	return math.clamp((near + back - z0) / (z1 - z0), 0, 1)
end

-- camera target (z, y) for a travel fraction 0..1
local function travelTarget(frac: number): (number, number)
	local z0, z1 = travelEnds()
	local f = math.clamp(frac, 0, 1)
	local y = travelCfg("height0") + (travelCfg("height1") - travelCfg("height0")) * f
	return z0 + (z1 - z0) * f, y
end

-- FOV at full travel for the equipped gun: ScopeTravel.fov for the weakest zoom stat, gunFovMin for the best
local function gunFullFov(): number
	local fov0, fovMin = travelCfg("fov"), travelCfg("gunFovMin")
	local lo, hi = math.huge, -math.huge
	for _, g in ipairs(Config.Guns) do
		local z = tonumber(g.zoom)
		if z then
			lo = math.min(lo, z)
			hi = math.max(hi, z)
		end
	end
	local gun = Config.Guns[gunIndex()]
	local z = gun and tonumber(gun.zoom)
	if not z or hi <= lo then
		return fov0
	end
	local k = math.clamp((z - lo) / (hi - lo), 0, 1)
	return fov0 + (fovMin - fov0) * k
end

-- FOV follows where the CAMERA actually is along its travel (not the slider target)
local function scopeFov(): number
	local z0, z1 = travelEnds()
	local f = math.clamp((camZ - z0) / (z1 - z0), 0, 1)
	return travelCfg("fov") + (gunFullFov() - travelCfg("fov")) * f
end

-- critically damped spring step (implicit, stable for any dt)
local function spring(x: number, v: number, target: number, w: number, dt: number): (number, number)
	local f = 1 + 2 * dt * w
	local oo = w * w
	local hoo = dt * oo
	local hhoo = dt * hoo
	local inv = 1 / (f + hhoo)
	local nx = (f * x + dt * v + hhoo * target) * inv
	local nv = (v + hoo * (target - x)) * inv
	return nx, nv
end

local controlsObj = nil
local function getControls()
	if controlsObj then
		return controlsObj
	end
	local ok, res = pcall(function()
		local ps = player:WaitForChild("PlayerScripts", 10)
		local pm = ps and ps:WaitForChild("PlayerModule", 10)
		if not pm then
			return nil
		end
		return require(pm):GetControls()
	end)
	if ok and res then
		controlsObj = res
	end
	return controlsObj
end

local function setControls(on: boolean)
	local c = getControls()
	if c then
		pcall(function()
			if on then
				c:Enable()
			else
				c:Disable()
			end
		end)
	end
end

----------------------------------------------------------------------------
-- movement lock (snipe / train): WalkSpeed + jump 0, WASD/arrows sunk. W/S/Up/Down zoom reads
-- UserInputService:IsKeyDown, which reports the raw key state and is not affected by the CAS sink.
----------------------------------------------------------------------------
local tapShoot: () -> () -- forward declaration (defined in the shooting section)
local function sinkMove(_name: string, state: Enum.UserInputState, input: InputObject)
	-- Space is sunk here (no jump) but still fires the blaster: onInputBegan skips it while moveBlocked, so it
	-- fires exactly once whether or not the sink marks the UIS event as processed
	if input and input.KeyCode == Enum.KeyCode.Space and state == Enum.UserInputState.Begin
		and mode ~= "base" and not UserInputService:GetFocusedTextBox() then
		task.spawn(tapShoot)
	end
	return Enum.ContextActionResult.Sink
end

local function blockMovement(hum: Humanoid)
	if not savedMove or savedMove.hum ~= hum then
		savedMove = {
			hum = hum,
			ws = hum.WalkSpeed,
			jp = hum.JumpPower,
			jh = hum.JumpHeight,
		}
	end
	pcall(function()
		hum.WalkSpeed = 0
		hum.JumpPower = 0
		hum.JumpHeight = 0
		hum.Jump = false
	end)
	if not moveBlocked then
		moveBlocked = true
		pcall(function()
			ContextActionService:BindActionAtPriority(BLOCK_ACTION, sinkMove, false,
				Enum.ContextActionPriority.High.Value + 100, table.unpack(BLOCK_KEYS))
		end)
	end
end

local function unblockMovement()
	if moveBlocked then
		moveBlocked = false
		pcall(function()
			ContextActionService:UnbindAction(BLOCK_ACTION)
		end)
	end
	local sv = savedMove
	savedMove = nil
	-- restore the exact saved values on the SAME humanoid (a respawned one already has fresh defaults)
	if sv and sv.hum and sv.hum.Parent then
		-- a saved 0 (captured while some other freeze was active) falls back to the StarterPlayer defaults
		local sp = game:GetService("StarterPlayer")
		pcall(function()
			sv.hum.WalkSpeed = if (tonumber(sv.ws) or 0) > 0 then sv.ws else sp.CharacterWalkSpeed
			sv.hum.JumpPower = if (tonumber(sv.jp) or 0) > 0 then sv.jp else sp.CharacterJumpPower
			sv.hum.JumpHeight = if (tonumber(sv.jh) or 0) > 0 then sv.jh else sp.CharacterJumpHeight
		end)
	end
end

-- hide every ProximityPrompt locally while sniping/training
local function hidePrompts()
	if promptsSaved == nil then
		promptsSaved = ProximityPromptService.Enabled
	end
	pcall(function()
		ProximityPromptService.Enabled = false
	end)
end

local function restorePrompts()
	if promptsSaved ~= nil then
		local was = promptsSaved
		promptsSaved = nil
		pcall(function()
			ProximityPromptService.Enabled = was
		end)
	end
end

----------------------------------------------------------------------------
-- PC mouse aim (snipe): LockCenter + hidden icon unless a cinematic / centred window / free-cursor key
----------------------------------------------------------------------------
local function lastInputIsTouch(): boolean
	return UserInputService:GetLastInputType() == Enum.UserInputType.Touch
end

local function freeCursorHeld(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt)
		or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
end

local function wantMouseLock(): boolean
	return mode == "snipe"
		and not cinematic
		and UserInputService.MouseEnabled
		and not lastInputIsTouch()
		and not freeCursorHeld()
		and not uiBusy()
end

local function setMouseLock(on: boolean)
	if on then
		-- re-asserted every frame (the camera scripts may reset MouseBehavior)
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
		mouseLocked = true
	elseif mouseLocked then
		mouseLocked = false
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end
end

-- unconditional restore (leave / death / cinematic)
local function releaseMouse()
	mouseLocked = false
	pcall(function()
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end)
end

----------------------------------------------------------------------------
-- body hiding (snipe)
----------------------------------------------------------------------------
local function isHideable(d: Instance): boolean
	return d:IsA("BasePart") or d:IsA("Decal")
end

local function unhideBody()
	if hideConn then
		hideConn:Disconnect()
		hideConn = nil
	end
	for _, p in ipairs(hidden) do
		pcall(function()
			p.LocalTransparencyModifier = 0
		end)
	end
	table.clear(hidden)
end

local function hideBody(char: Model)
	unhideBody()
	for _, d in ipairs(char:GetDescendants()) do
		if isHideable(d) then
			table.insert(hidden, d)
		end
	end
	hideConn = char.DescendantAdded:Connect(function(d)
		if isHideable(d) then
			table.insert(hidden, d)
		end
	end)
end

local function applyHidden()
	for _, p in ipairs(hidden) do
		p.LocalTransparencyModifier = 1
	end
end

----------------------------------------------------------------------------
-- blaster
----------------------------------------------------------------------------
local function tryEquip(): boolean
	local char, hum = getChar()
	if not char then
		return false
	end
	if char:FindFirstChild("Blaster") then
		return true
	end
	local bp = player:FindFirstChildOfClass("Backpack")
	local tool = bp and bp:FindFirstChild("Blaster")
	if tool and tool:IsA("Tool") then
		pcall(function()
			hum:EquipTool(tool)
		end)
	end
	return false
end

local function equipBlaster()
	equipToken += 1
	local my = equipToken
	task.spawn(function()
		for _ = 1, 40 do
			if my ~= equipToken or mode == "base" then
				return
			end
			if tryEquip() then
				return
			end
			task.wait(0.25)
		end
	end)
end

local function muzzlePos(cam: Camera): Vector3
	local char = player.Character
	local tool = char and char:FindFirstChild("Blaster")
	local handle = tool and tool:FindFirstChild("Handle")
	local att = handle and handle:FindFirstChild("Muzzle")
	if att and att:IsA("Attachment") then
		local p = att.WorldPosition
		-- in snipe the camera sits in front of the (hidden) body: only use the muzzle if it is in view
		if mode ~= "snipe" or (p - cam.CFrame.Position):Dot(cam.CFrame.LookVector) > 1 then
			return p
		end
	end
	return (cam.CFrame * CFrame.new(1.1, -1.3, -2.5)).Position
end

----------------------------------------------------------------------------
-- teleport
----------------------------------------------------------------------------
local function standCF(hum: Humanoid, hrp: BasePart, groundPos: Vector3, lookDir: Vector3): CFrame
	local up = 3
	if hum.RigType == Enum.HumanoidRigType.R15 then
		up = hum.HipHeight + hrp.Size.Y / 2
	end
	local p = groundPos + Vector3.new(0, up + 0.05, 0)
	return CFrame.lookAt(p, p + lookDir)
end

local function placeAt(char: Model, hum: Humanoid, hrp: BasePart, groundPos: Vector3, lookDir: Vector3)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	hrp.Anchored = true
	char:PivotTo(standCF(hum, hrp, groundPos, lookDir))
end

----------------------------------------------------------------------------
-- zoom
----------------------------------------------------------------------------
local function refreshScope()
	local scoped = mode == "snipe" and gunHasScope()
	if scoped ~= lastScope then
		lastScope = scoped
		uiCall("SetScope", scoped)
	end
end

-- v6: set the target travel fraction (0 = lane start .. 1 = just before MAX RANGE) and refresh the slider
local function setTravel(f: number, force: boolean?)
	if f ~= f then
		return
	end
	f = math.clamp(f, 0, 1)
	if f == tTravel and not force then
		return
	end
	tTravel = f
	uiCall("SetZoom", f)
end

local function rotate(delta: Vector2, sens: number)
	local k = sens * (camFov / 70) -- v6: sensitivity follows the FOV ratio (no big zoom divisor)
	tYaw = math.clamp(tYaw - delta.X * k, yawLo, yawHi)
	tPitch = math.clamp(tPitch - delta.Y * k, PITCH_MIN, PITCH_MAX)
end

----------------------------------------------------------------------------
-- raycasting / aim
----------------------------------------------------------------------------
-- v21 practice (Client/Tutorial, REPLAY): while the shown step asks for this action it is played but never sent to the
-- server, so nothing of the player's changes. practice(name) -> true = taken care of. name: "Shoot" | "Train" | "Chest"
local practice: ((string, any?) -> boolean)? = nil
local function practised(name: string, arg: any?): boolean
	if not practice then
		return false
	end
	local ok, r = pcall(practice, name, arg)
	return ok and r == true
end

local function wildIdFrom(inst: Instance?)
	local folder = WildRenderer.GetFolder()
	while inst and inst ~= folder and inst ~= workspace do
		local id = inst:GetAttribute("WildId")
		if id ~= nil then
			return id
		end
		inst = inst.Parent
	end
	return nil
end

-- v23: the weekly boss (Client/BossShow), nil while there is no fight
local bossMod: any = nil
local function boss(): any
	if bossMod == nil then
		local ok, m = pcall(function()
			return require(Client:WaitForChild("BossShow", 5))
		end)
		bossMod = if ok and type(m) == "table" then m else false
	end
	return if bossMod and bossMod.Active() then bossMod else nil
end

local function castCenter(cam: Camera)
	local vp = cam.ViewportSize
	local ray = cam:ViewportPointToRay(vp.X / 2, vp.Y / 2)
	rayParams.FilterDescendantsInstances = { WildRenderer.GetFolder() }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * RAY_LEN, rayParams)
	-- v25.1: a plain table. Asking a real RaycastResult for .boss is an error (it swallowed shots that hit a monster exactly)
	local res: any = if hit then { Instance = hit.Instance, Position = hit.Position } else nil
	-- v20.6: no exact hit, but close enough to a monster counts too (the red rim uses the same test, so what lights up is hit)
	local easy = Config.HitEasy
	-- v24.1: a monster of a zone he cannot reach yet never takes the shot while one he can catch is under the crosshair too
	-- (the next zone's monsters walk right behind the last open zone)
	local maxB = maxBiome()
	local exact = if res and res.Instance then wildIdFrom(res.Instance) else nil
	local we = if exact ~= nil then WildRenderer.Get(exact) else nil
	local locked = we ~= nil and (we.b or 1) > maxB
	if easy and WildRenderer.NearRay and (exact == nil or locked) then
		local px = if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then easy.touchPx else easy.px
		local perStud = 2 * math.tan(math.rad(cam.FieldOfView) / 2) * px / math.max(vp.Y, 1)
		local bo = boss()
		if bo and exact == nil then
			local model, at = bo.Hit(ray.Origin, ray.Direction.Unit, perStud * 0.5)
			if model then return { Instance = model, Position = at, boss = true }, ray end
		end
		local e, point = WildRenderer.NearRay(ray.Origin, ray.Direction.Unit, easy.grow, perStud, maxB)
		if not e and not locked then
			e, point = WildRenderer.NearRay(ray.Origin, ray.Direction.Unit, easy.grow, perStud) -- (only a locked one: "too far")
		end
		if e and point then
			res = { Instance = e.model, Position = point }
		end
	end
	return res, ray
end

local function updateAim(cam: Camera)
	local res = castCenter(cam)
	local info = nil
	local aimed: Instance? = nil
	if res then
		local id = if res.boss then nil else wildIdFrom(res.Instance)
		local w = id ~= nil and WildRenderer.Get(id) or nil
		if res.boss then
			aimed = res.Instance
		elseif w then
			aimed = w.model
			local sp = Config.Species[w.s]
			local bi = Config.Biomes[w.b]
			if sp and bi then
				local snap = Store.Get()
				local range = snap and snap.range or 0
				local tooFar = range < (bi.range or 0)
				info = {
					name = sp.name,
					rarity = sp.rarity,
					tooFar = tooFar,
					locked = tooFar, -- legacy field
					need = bi.range,
				}
			end
		end
	end
	setAimModel(aimed)
	uiCall("SetAim", info)
end

----------------------------------------------------------------------------
-- shooting
----------------------------------------------------------------------------
-- v18: drawn effects (Client/Vfx.luau). Optional: every call is a silent no-op without it.
local vfxMod: any = nil
local vfxTried = false
local function vfx(fn: string, ...: any): any
	if not vfxTried then
		vfxTried = true
		local ok, m = pcall(function()
			return require(script.Parent:WaitForChild("Vfx", 5))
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

----------------------------------------------------------------------------
-- v28 gun feel. The scope camera gets a kick, a lean and a zoom punch, all pure functions of the time since the shot.
-- The shot itself is cast BEFORE any of it starts, and everything that moves the crosshair off its line (the kick) is
-- exactly 0 again after FEEL_KICK s, before Config.ShotCooldown lets the next shot out. What stays longer (the lean) turns
-- round the crosshair and cannot move it.
----------------------------------------------------------------------------
local FEEL_TENSE, FEEL_KICK, FEEL_ROLL = 0.026, 0.33, 0.7

local function reducedMotion(): boolean
	local ok, on = pcall(function()
		return (game:GetService("GuiService") :: any).ReducedMotionEnabled
	end)
	return ok and on == true
end

local function gunWeight(g: number): number
	return math.clamp((g - 1) / math.max(1, #Config.Guns - 1), 0, 1)
end

local function feelShot()
	feel.t, feel.w, feel.side = os.clock(), gunWeight(gunIndex()), -feel.side
	feel.calm = reducedMotion()
end

-- 0 -> a hair the other way (tension) -> 1 -> springs back through 0 -> 0 for good at `stop`
local function recoilCurve(t: number, w: number, stop: number): number
	if t < 0 or t >= stop then
		return 0
	elseif t < FEEL_TENSE then
		return -0.14 * t / FEEL_TENSE
	end
	local a = t - FEEL_TENSE
	local up = 0.035 + 0.02 * w -- a heavy gun takes longer to climb
	if a < up then
		local k = 1 - (1 - a / up) ^ 3
		return -0.14 + 1.14 * k
	end
	a -= up
	local out = math.clamp((stop - t) / (0.35 * stop), 0, 1)
	return math.exp(-a * (12 - 3 * w)) * math.cos(a * (21 - 4 * w)) * out * out * (3 - 2 * out)
end

local function feelScope(dt: number)
	local now = os.clock()
	local t, w, k = now - feel.t, feel.w, if feel.calm then 0.3 else 1
	local c = recoilCurve(t, w, FEEL_KICK)
	feel.pitch = math.rad(1.5 + 2.3 * w) * (camFov / 70) * c * k
	feel.zoom = 1 + (0.045 + 0.055 * w) * c * k
	-- sweeping the scope leans it into the turn; it settles with a little swing
	local v = if dt > 0 then (yaw - feel.lastYaw) / dt else 0
	feel.lastYaw = yaw
	local want = math.clamp(v * 0.03, -0.035, 0.035) * k
	local h = math.min(dt, 0.05)
	feel.turnV += ((want - feel.turn) * 120 - feel.turnV * 13) * h
	feel.turn += feel.turnV * h
	feel.roll = feel.side * math.rad(1 + 2.2 * w) * recoilCurve(t * 0.62, w, FEEL_ROLL * 0.62) * k + feel.turn
	-- the scope opens: from wide to its own view, a hair too far, and back
	local a = now - feel.open
	if a < 0.45 and not feel.calm then
		feel.zoom *= 1 + 0.3 * math.exp(-a * 11) * math.cos(a * 13) * (1 - math.clamp((a - 0.3) / 0.15, 0, 1))
	end
end

-- training: every hit pushes the camera; a combo leans it in, a pause lets go
local function feelTrain(dt: number)
	local h = math.min(dt, 0.05) / 2
	for _ = 1, 2 do
		feel.trainV += (-feel.train * 420 - feel.trainV * 17) * h
		feel.train += feel.trainV * h
	end
	local going = if os.clock() - lastTrain < 1.1 then math.clamp((feel.combo - 2) / 14, 0, 1) else 0
	feel.lean += (going - feel.lean) * (1 - math.exp(-dt * (if going > feel.lean then 5 else 2.5)))
end

local function bulletTime(from: Vector3, to: Vector3): number
	return math.clamp(0.12 + (to - from).Magnitude / 8000, 0.12, 0.25)
end

-- where a missed shot is DRAWN to land: the shot ray only sees monsters, so the lane floor (y = 0) and the two canyon walls
-- are worked out here. Returns the point and the ground colour of that zone, or nil (shot into the sky).
local function missPoint(o: Vector3, d: Vector3): (Vector3?, Color3?)
	local t = if d.Y < -1e-3 then -o.Y / d.Y else math.huge
	local half = tonumber(Layout.LaneHalf) or 40
	if math.abs(o.X) < half and math.abs(d.X) > 1e-3 then
		t = math.min(t, ((if d.X > 0 then half else -half) - o.X) / d.X)
	end
	if t <= 1 or t > 900 then
		return nil, nil
	end
	local p = o + d * t
	local bi = Config.Biomes[Config.BiomeAt(p.Z)]
	local ok, c = pcall(Color3.fromHex, tostring(bi and (bi.floor or bi.ground)))
	return p, if ok then c else nil
end

-- a miss that went past a monster by a hair: it jumps, two strokes mark the spot, "SO CLOSE!"
local function nearMiss(ray: any, from: Vector3, land: Vector3, dur: number)
	local easy = Config.HitEasy
	if not easy or type(WildRenderer.NearRay) ~= "function" then
		return
	end
	local d = ray.Direction.Unit
	local cam = workspace.CurrentCamera
	local px = 1.45 * (if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then easy.touchPx else easy.px)
	local perStud = 2 * math.tan(math.rad(cam.FieldOfView) / 2) * px / math.max(cam.ViewportSize.Y, 1)
	local ok, e, point = pcall(WildRenderer.NearRay, ray.Origin, d, easy.grow + 1.2, perStud, maxBiome())
	local whole = (land - from).Magnitude
	if not ok or not e or not point or (point - ray.Origin):Dot(d) > whole + 6 then
		return
	end
	task.delay(dur * math.clamp((point - from).Magnitude / math.max(whole, 1), 0, 1), function()
		if e.removed then
			return
		end
		if type(WildRenderer.Flinch) == "function" then
			pcall(WildRenderer.Flinch, e.id, 1)
		end
		vfx("NearMiss", point, d, gunIndex())
		uiCall("Float", point, "SO CLOSE!", CRIT)
	end)
end

local function handleShootResult(r, id, w, hitPos: Vector3, groundAtShot: Vector3?)
	if type(r) ~= "table" then
		uiCall("Toast", "Connection hiccup - try again!", RED)
		return
	end
	if r.ok then
		-- WORLD ground point under the monster, captured when the shot was fired (the WildRemove broadcast for
		-- our own catch may already have removed the model)
		local ground = groundAtShot or hitPos
		lastHit = { pos = ground, hit = hitPos, s = (w and w.s) or r.s, id = id, t = os.clock() }
		setAimModel(nil)
		WildRenderer.Remove(id, true)
		Effects.Sound("hit")
		uiCall("HitMarker")
		-- v7b: once the whole catch flow (cinematic, dice/egg reveal, card) is done, the UI calls this back:
		-- leave snipe mode and go back to our own plot. Misses / failures never get here.
		uiCall("ShowRoll", r, function()
			ModeController.ReturnToPlot()
		end)
	elseif r.reason == "MAX_RANGE" then
		local need = r.need
		if need == nil and w and Config.Biomes[w.b] then
			need = Config.Biomes[w.b].range
		end
		uiCall("Toast", "TOO FAR! NEED " .. Config.Format(need or 0) .. " RANGE", RED)
		uiCall("Float", hitPos, "TOO FAR!", RED)
		vfx("TooFar", hitPos)
		Effects.Sound("too_far")
	elseif r.reason == "GONE" then
		-- someone else on the server caught it first
		WildRenderer.Remove(id, false)
		uiCall("Float", hitPos, "TOO SLOW!", GREY)
		vfx("TooSlow", hitPos)
		uiCall("Toast", "TOO SLOW! SOMEONE ELSE GOT IT", GREY)
		Effects.Sound("too_slow")
	end
	-- COOLDOWN: silently ignored
end

local BULLET_HOLD_TIMEOUT = 3 -- v12: bullet landed, no server answer after this long -> back to the scope

-- v12: current scope camera pose (what onRender draws), for the bullet cam's fly-back
local function scopeCamCF(): (CFrame, number)
	return CFrame.new(0, camY, camZ)
		* CFrame.Angles(0, yaw, 0)
		* CFrame.Angles(math.clamp(pitch, PITCH_MIN, PITCH_MAX + math.rad(3)), 0, 0), camFov
end

-- v12: the bullet cam set cinematic = true; give the camera / HUD / mouse back to snipe mode (no-op if not ours)
local function releaseBulletCine()
	if not bulletCine then
		return
	end
	bulletCine = false
	if cinematic then
		ModeController.SetCinematic(false)
	end
end

-- v12: start the bullet cam for a hit on wild `id`; returns its token or nil (then the plain bullet is used)
local function startBulletCam(cam: Camera, from: Vector3, hitPos: Vector3, w: any, id: any, color: Color3): number?
	if not BulletCam or cinematic or mode ~= "snipe" then
		return nil
	end
	local ok, token = pcall(BulletCam.Start, {
		from = from,
		hit = hitPos,
		wild = w,
		id = id,
		camCF = cam.CFrame,
		fov = cam.FieldOfView,
		color = color,
		gun = gunIndex(),
		alive = function()
			return mode == "snipe" and cinematic and bulletCine
		end,
		getReturn = scopeCamCF,
		onFinish = function(reason: string)
			if reason == "handoff" then
				bulletCine = false -- the catch cinematic owns cinematic = true now
			else
				releaseBulletCine()
			end
		end,
	})
	if not ok then
		warn("[ModeController] bullet cam failed:", token)
		return nil
	end
	if type(token) ~= "number" then
		return nil
	end
	-- hide the scope / HUD, free the mouse, pause the scope camera (bulletCine marks it as ours)
	bulletCine = true
	ModeController.SetCinematic(true)
	return token
end

local function snipeShoot()
	local now = os.clock()
	if shootPending and now - pendingSince > 6 then
		shootPending = false -- server never answered; don't lock shooting forever
	end
	if shootPending or uiBusy() then
		return
	end
	if now - lastShot < Config.ShotCooldown then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local res, ray = castCenter(cam)
	if res and res.boss and now - lastBossShot < Config.Boss.gap then
		return -- (reloading)
	end
	lastShot = now

	local hitPos = res and res.Position or (ray.Origin + ray.Direction * 900)
	local from = muzzlePos(cam)
	local color = gunColor()
	local dur = bulletTime(from, hitPos)
	Effects.Sound("shoot")
	grade("Flash", "shot")
	feelShot()

	if res and res.boss then
		-- v23: no bullet cam and no dice, the player stays in the scope and shoots on
		lastBossShot = now
		vfx("Muzzle", from, ray.Direction, gunIndex())
		Effects.Bullet(from, hitPos, color, dur)
		local bo = boss()
		if bo then
			bo.Shot(hitPos, dur, function(pos: Vector3, dmg: number, crit: boolean)
				vfx("Impact", pos, { height = if crit then 12 else 6, gun = gunIndex(), dir = ray.Direction })
				Effects.Sound("hit", if crit then 1.25 else 1)
				uiCall("HitMarker")
				uiCall("Float", pos, if crit then "CRITICAL! -" .. dmg else "-" .. dmg, if crit then CRIT else RED)
			end)
		end
		return
	end
	local id = res and wildIdFrom(res.Instance) or nil
	if id == nil then
		nearMiss(ray, from, missPoint(ray.Origin, ray.Direction) or hitPos, dur)
		task.spawn(function()
			local land, ground = missPoint(ray.Origin, ray.Direction)
			vfx("Muzzle", from, ray.Direction, gunIndex())
			Effects.Bullet(from, land or hitPos, color, dur)
			if land then
				vfx("Miss", land, ground, ray.Direction)
			end
			Effects.Sound("miss")
		end)
		return
	end
	local w = WildRenderer.Get(id)
	local groundAtShot: Vector3? = nil
	if w then
		if typeof(w.pos) == "Vector3" then
			groundAtShot = w.pos
		elseif w.model then
			pcall(function()
				groundAtShot = w.model:GetPivot().Position
			end)
		end
	end
	if practised("Shoot", id) then
		vfx("Muzzle", from, ray.Direction, gunIndex())
		Effects.Bullet(from, hitPos, color, dur)
		local sp = w and Config.Species[w.s]
		task.delay(dur, function()
			vfx("Impact", hitPos, { color = sp and sp.color, color2 = sp and sp.color2, gun = gunIndex(), dir = ray.Direction, ground = groundAtShot and groundAtShot.Y or nil })
			Effects.Sound("hit")
			uiCall("HitMarker")
		end)
		return
	end
	shootPending = true
	pendingSince = now
	local myShot = pendingSince
	-- ask the server right away (in parallel with the bullet); the answer is shown once the bullet has landed
	local rf = { done = false, ok = false, r = nil :: any }
	task.spawn(function()
		rf.ok, rf.r = pcall(function()
			return ShootRF:InvokeServer(id)
		end)
		rf.done = true
	end)
	-- v12: bullet cam (the camera chases the bullet to the monster)
	local token = startBulletCam(cam, from, hitPos, w, id, color)
	task.spawn(function()
		if token then
			while BulletCam.IsToken(token) and not BulletCam.ReadyForResult() do
				task.wait()
			end
			local t1 = os.clock()
			while BulletCam.IsToken(token) and not rf.done and os.clock() - t1 < BULLET_HOLD_TIMEOUT do
				task.wait() -- hold on the impact until the server answers
			end
			if BulletCam.IsToken(token) then
				if rf.done then
					local r = if rf.ok then rf.r else nil
					local good = type(r) == "table" and r.ok == true
					local impact = BulletCam.ImpactPos() or hitPos
					local ground = BulletCam.ImpactGround() or groundAtShot
					if pendingSince == myShot then
						shootPending = false
					end
					-- Resolve first: releases the held wild (our own WildRemove pops it now), then the usual
					-- result handling (ok -> ShowRoll -> Cinematic "start" takes the camera over from here)
					BulletCam.Resolve(good)
					handleShootResult(r, id, w, impact, ground)
					return
				end
				BulletCam.Resolve(false) -- no answer yet: back to the scope; a late answer is still handled below
			end
		else
			vfx("Muzzle", from, ray.Direction, gunIndex())
			Effects.Bullet(from, hitPos, color, dur)
			local sp = w and Config.Species[w.s]
			vfx("Impact", hitPos, { color = sp and sp.color, color2 = sp and sp.color2, gun = gunIndex(), dir = ray.Direction, ground = groundAtShot and groundAtShot.Y or nil })
		end
		-- plain bullet / bullet cam ended early (leave, death) or timed out: wait for the answer like before
		local t0 = os.clock()
		while not rf.done and os.clock() - t0 < 6 do
			task.wait()
		end
		if pendingSince == myShot then
			shootPending = false
		end
		if not rf.done then
			return -- timed out; pending flag already released
		end
		local ground = groundAtShot
		if token and BulletCam then
			ground = BulletCam.GroundOf(w) or groundAtShot -- the monster walked on meanwhile
		end
		handleShootResult(if rf.ok then rf.r else nil, id, w, hitPos, ground)
	end)
end

local function flashDummy(dummy: Instance)
	pcall(function()
		local h = dummy:FindFirstChild("SFMFlash")
		if not h then
			h = Instance.new("Highlight")
			h.Name = "SFMFlash"
			h.FillColor = Color3.new(1, 1, 1)
			h.OutlineColor = Color3.new(1, 1, 1)
			h.OutlineTransparency = 1
			h.FillTransparency = 1
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.Adornee = dummy
			h.Parent = dummy
		end
		if flashTween then
			flashTween:Cancel()
		end
		h.FillTransparency = 0.3
		flashTween = TweenService:Create(h, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FillTransparency = 1 })
		flashTween:Play()
	end)
end

local function trainFire(manual: boolean)
	if mode ~= "train" or cinematic or uiBusy() then
		return
	end
	local now = os.clock()
	local gap = manual and TRAIN_MIN_GAP or Config.TrainAutoGap
	if now - lastTrain < gap then
		return
	end
	local plot = getPlot()
	if not plot then
		return
	end
	local plots = workspace:FindFirstChild("Plots")
	local plotModel = plots and plots:FindFirstChild("Plot" .. plot)
	local dummy = plotModel and plotModel:FindFirstChild("Dummy")
	if not dummy then
		return
	end
	lastTrain = now

	local target = dummy:FindFirstChild("Target", true)
	local pos: Vector3
	if target and target:IsA("Attachment") then
		pos = target.WorldPosition
	elseif dummy:IsA("Model") or dummy:IsA("BasePart") then
		pos = (dummy :: any):GetPivot().Position + Vector3.new(0, 4, 0)
	else
		return
	end

	local snap = Store.Get()
	local d = Config.Dummies[snap and snap.dum or 1] or Config.Dummies[1]
	local gain = d.gain * ((snap and snap.rangeMul) or 1)
	if not practised("Train") then
		TrainHitRE:FireServer()
		Store.AddRange(gain)
	end

	local cam = workspace.CurrentCamera
	if cam then
		local from = muzzlePos(cam)
		vfx("Muzzle", from, (pos - from).Unit, gunIndex(), { size = 0.1 })
		Effects.Tracer(from, pos, gunColor())
	end
	local count = vfx("TrainHit", pos, snap and snap.dum or 1, manual)
	local n = if type(count) == "number" then count else 0
	local step = n == 5 or n == 15 or n == 30
	-- the combo climbs in pitch and pushes the dummy harder; auto fire only nudges it
	Effects.Sound("train", if manual then 1.05 + 0.014 * math.min(n, 30) else 1)
	local power = if manual then 1 + 0.6 * math.min(n, 30) / 30 + (if step then 0.7 else 0) else 0.45
	local flatDir = (pos - (if cam then muzzlePos(cam) else pos + Vector3.new(0, 0, 1)))
	vfx("DummyHit", dummy, flatDir, power)
	if feel.body then
		pcall(feel.body, player.Character, power)
	end
	if count == 5 or count == 15 or count == 30 then
		uiCall("Float", pos + Vector3.new(0, 2.5, 0), "COMBO x" .. count .. "!", Color3.fromRGB(255, 214, 64))
	end
	uiCall("Float", pos, "+" .. Config.Format(gain), TRAIN_RED)
	task.delay(0.08, Effects.Sound, "pop") -- number pop
	flashDummy(dummy)
	feel.combo, feel.trainSide = (if manual then n else feel.combo), -feel.trainSide
	feel.trainV += (if manual then 26 + 0.3 * math.min(n, 30) + (if step then 26 else 0) else 9) * (if feel.calm then 0.3 else 1)
end

function tapShoot()
	if BulletCam and BulletCam.Active() then
		BulletCam.Skip() -- v12: Space / SHOOT button / gamepad / tap during the bullet cam skips to the impact
		return
	end
	if cinematic then
		return
	end
	if mode == "snipe" then
		snipeShoot()
	elseif mode == "train" then
		trainFire(true)
	end
end

----------------------------------------------------------------------------
-- per-frame camera
----------------------------------------------------------------------------
local function onRender(dt: number)
	local cam = workspace.CurrentCamera
	if not cam or mode == "base" then
		return
	end
	if cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Scriptable
	end
	if cinematic then
		-- Cinematic drives the camera; free the mouse, keep the body hidden in snipe and do nothing else
		setMouseLock(false)
		if mode == "snipe" then
			applyHidden()
		end
		return
	end
	-- PC mouse aim: locked + hidden cursor in snipe (unless Alt/RMB held or a window is open); free in train
	local lockWanted = wantMouseLock()
	setMouseLock(lockWanted)
	if mode == "snipe" and not lockWanted then
		-- cursor freed (Alt / RMB / window): keep it free even if a default script re-locks it
		if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
		if not UserInputService.MouseIconEnabled then
			UserInputService.MouseIconEnabled = true
		end
	end
	-- keep the character frozen (other scripts may reset these)
	if savedMove and savedMove.hum and savedMove.hum.Parent then
		local h = savedMove.hum
		if h.WalkSpeed ~= 0 then h.WalkSpeed = 0 end
		if h.JumpPower ~= 0 then h.JumpPower = 0 end
		if h.JumpHeight ~= 0 then h.JumpHeight = 0 end
	end

	equipTimer += dt
	if equipTimer >= 1 then
		equipTimer = 0
		tryEquip() -- re-equip after gun upgrades replace the tool
	end

	if mode == "snipe" then
		if stick.Magnitude > 0.15 then
			local k = STICK_SPEED * dt * (camFov / 70)
			tYaw = math.clamp(tYaw - stick.X * k, yawLo, yawHi)
			tPitch = math.clamp(tPitch + stick.Y * k, PITCH_MIN, PITCH_MAX)
		end
		local g = gunIndex()
		if g ~= lastGun then
			lastGun = g
			refreshScope()
		end
		if not UserInputService:GetFocusedTextBox() then
			local dir = 0
			if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then
				dir += 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then
				dir -= 1
			end
			if dir ~= 0 then
				setTravel(tTravel + dir * dt * travelCfg("speed"))
			end
		end
		local a = 1 - math.exp(-dt * 22)
		yaw += (tYaw - yaw) * a
		pitch += (tPitch - pitch) * a

		-- dolly: glide the camera toward the slider's point on the lane (target re-evaluated every frame, so a
		-- range change mid-snipe moves the far end smoothly)
		local tz, ty = travelTarget(tTravel)
		local sdt = math.min(dt, 0.1)
		camZ, camVz = spring(camZ, camVz, tz, SPRING_W, sdt)
		camY, camVy = spring(camY, camVy, ty, SPRING_W, sdt)
		-- scope travel whoosh: louder / higher while the camera glides, silent when still
		local spd = math.abs(camVz)
		local lvl = math.clamp((spd - 3) / 110, 0, 1)
		Effects.Loop("travel", lvl, 0.75 + 0.55 * lvl, 8)
		camFov = scopeFov()
		feelScope(dt)
		cam.FieldOfView = camFov * feel.zoom
		cam.CFrame = CFrame.new(0, camY, camZ)
			* CFrame.Angles(0, yaw, 0)
			* CFrame.Angles(math.clamp(pitch + feel.pitch, PITCH_MIN, PITCH_MAX + math.rad(3)), 0, 0)
			* CFrame.Angles(0, 0, feel.roll) -- (round the crosshair)
		applyHidden()

		-- biome pill: the biome the camera is over
		local b = Config.BiomeAt(camZ)
		if b ~= lastBiomeShown then
			lastBiomeShown = b
			uiCall("SetBiome", b)
			Effects.Ambient(b) -- quiet per-biome ambience loop
		end

		aimTimer += dt
		if aimTimer >= 0.1 then
			aimTimer = 0
			updateAim(cam)
		end
	elseif mode == "train" then
		local origin = plotOrigin()
		if not origin then
			return
		end
		feelTrain(dt)
		cam.FieldOfView = 63 - feel.train * 2.2 - (if feel.calm then 4 else 15) * feel.lean
		local camL = v3(Layout.TrainCam, Vector3.new(72, 34, 68))
		local lookL = v3(Layout.TrainLook, Vector3.new(45, 17, 40))
		local camW = origin * camL
		if math.abs(camW.X) > (tonumber(Layout.RowHalf) or 400) - 6 then
			-- v8: the last plot's training camera would sit inside the row-end cliff: mirror it to the pen side
			camW = origin * Vector3.new(2 * lookL.X - camL.X, camL.Y, camL.Z)
		end
		cam.CFrame = CFrame.lookAt(camW, origin * lookL) * CFrame.Angles(math.rad(0.35) * feel.train, 0, math.rad(0.3) * feel.train * feel.trainSide)
		if os.clock() - lastTrain >= Config.TrainAutoGap then
			trainFire(false)
		end
	end
end

local function bindRender()
	pcall(function()
		RunService:UnbindFromRenderStep(RENDER_NAME)
	end)
	RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 1, function(dt)
		local ok, err = pcall(onRender, dt)
		if not ok and os.clock() - lastRenderWarn > 5 then
			lastRenderWarn = os.clock()
			warn("[ModeController] render error:", err)
		end
	end)
end

local function unbindRender()
	pcall(function()
		RunService:UnbindFromRenderStep(RENDER_NAME)
	end)
end

local function clearInputs()
	table.clear(touches)
	touchCount = 0
	pinchDist = nil
	mouseDrag = nil
	stick = Vector2.zero
end

----------------------------------------------------------------------------
-- modes
----------------------------------------------------------------------------
-- TRAIN zone info in WORLD space: centre (ground), radius, a point the player faces (plot-local origin * localVec).
-- (snipe uses the shared strip, see inStrip)
local function zoneInfo(_kind: string, origin: CFrame): (Vector3?, number, Vector3)
	local c = v3(Layout.TrainZone, v3(Layout.TrainPad, Vector3.new(45, 12, 54)))
	local r = tonumber(Layout.TrainZoneRadius) or tonumber(Layout.TrainRadius) or 5
	local dummyLocal = v3(Layout.Dummy, c + Vector3.new(0, 0, -20))
	return origin * c, r, origin * dummyLocal
end

-- returns (inside, clearlyOutside)
local function inZone(kind: string, origin: CFrame, hrpPos: Vector3): (boolean, boolean)
	local c, r = zoneInfo(kind, origin)
	if not c then
		return false, true
	end
	local dx, dz = hrpPos.X - c.X, hrpPos.Z - c.Z
	local d = math.sqrt(dx * dx + dz * dz)
	local dy = hrpPos.Y - c.Y
	local vertOk = dy > -3 and dy < 9
	return (d <= r and vertOk), (d > r + 0.5 or not vertOk)
end

-- move the (now unanchored) character a few studs back out of the zone it was in
local function stepOut(kind: string)
	local char, hum, hrp = getChar()
	if not char then
		return
	end
	if kind == "snipe" then
		-- v7b: step ~6 studs +Z (back toward the plot row), at least past the strip's re-arm edge
		local _, _, _, z1, y = shootStrip()
		local pos = hrp.Position
		local up = 3
		if hum.RigType == Enum.HumanoidRigType.R15 then
			up = hum.HipHeight + hrp.Size.Y / 2
		end
		local z = math.max(pos.Z + 6, z1 + STRIP_EXIT + 1)
		local p = Vector3.new(pos.X, y + up + 0.1, z)
		pcall(function()
			hrp.Anchored = false
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			char:PivotTo(CFrame.lookAt(p, p + Vector3.new(0, 0, 1)))
		end)
		return
	end
	local origin = plotOrigin()
	if not origin then
		return
	end
	local c, r, look = zoneInfo(kind, origin)
	if not c then
		return
	end
	local back = Vector3.new(c.X - look.X, 0, c.Z - look.Z)
	if back.Magnitude < 0.01 then
		-- degenerate: step toward plot-local +Z (back onto the plot, away from the ledge edge)
		back = origin:VectorToWorldSpace(Vector3.new(0, 0, 1))
	end
	back = back.Unit
	local up = 3
	if hum.RigType == Enum.HumanoidRigType.R15 then
		up = hum.HipHeight + hrp.Size.Y / 2
	end
	local g = c + back * math.max(STEP_BACK, r + 2)
	local p = g + Vector3.new(0, up + 0.1, 0)
	pcall(function()
		hrp.Anchored = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		char:PivotTo(CFrame.lookAt(p, p + back))
	end)
end

----------------------------------------------------------------------------
-- v16 GUN DROP intro (strip entry, mode "drop", 0.7-1.6 s): Client/GunDrop.luau plays it on the character and holds the
-- aiming pose afterwards; we run its camera and open the scope when it is done. Q / LEAVE / death during the drop
-- cancel it. Without the module the scope opens at once.
----------------------------------------------------------------------------
local DROP_RENDER = "SFM_GunDrop"
local DROP_LIMIT = 2.2 -- the scope opens by now whatever happens
local GunDrop: any = nil
do
	local ok, mod = pcall(function()
		return require(Client:WaitForChild("GunDrop", 10))
	end)
	if ok and type(mod) == "table" then
		GunDrop = mod
		feel.body = mod.Kick -- the player's own arm and gun jump with every training shot
	else
		warn("[ModeController] GunDrop unavailable:", mod)
	end
end
local dropToken = 0

local function endDrop()
	dropToken += 1
	pcall(function()
		RunService:UnbindFromRenderStep(DROP_RENDER)
	end)
end

local function leaveMode(stepBack: boolean?)
	if mode == "base" then
		return
	end
	-- v12: an in-flight bullet cam ends here (bullet, overlay, held wild, render step); camera / HUD back to us
	if BulletCam then
		pcall(BulletCam.Abort)
	end
	releaseBulletCine()
	local was = mode
	mode = "base"
	equipToken += 1
	endDrop()
	if GunDrop and not stepBack then
		pcall(GunDrop.Cancel) -- (stepping back throws the gun away instead, below)
	end
	unbindRender()
	unhideBody()
	clearInputs()
	lastScope = nil
	setAimModel(nil)
	if was == "drop" then
		was = "snipe" -- the drop is the start of sniping (strip re-entry rules, step-out)
	end
	armed[was] = false
	Effects.Loop("travel", 0, nil, 10)
	Effects.Ambient(nil)
	if stepBack then
		-- player left on purpose (LEAVE / Q); after a catch ReturnToPlot plays "teleport" instead
		if was == "snipe" then
			Effects.Sound("scope_out")
			Effects.Sound("strip_off")
		else
			Effects.Sound("close")
		end
	end
	if was == "snipe" then
		snipeLeftAt = os.clock()
		-- the held blaster goes away with the scope
		local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if h then
			pcall(function()
				h:UnequipTools()
			end)
		end
	end

	local cam = workspace.CurrentCamera
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = 70
		if stepBack and was == "snipe" and not reducedMotion() then
			cam.FieldOfView = 56 -- the eye comes off the scope
			TweenService:Create(cam, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { FieldOfView = 70 }):Play()
		end
		if hum then
			cam.CameraSubject = hum
		end
	end
	releaseMouse()
	unblockMovement()
	restorePrompts()
	if hrp and hrp:IsA("BasePart") then
		hrp.Anchored = false
	end
	if stepBack then
		stepOut(was)
		if GunDrop and was == "snipe" then
			local ok, err = pcall(GunDrop.Leave, char, hum, hrp)
			if not ok then
				warn("[ModeController] gun throw failed:", err)
				pcall(GunDrop.Cancel)
			end
		end
	end
	setControls(true)
	uiCall("SetScope", false)
	uiCall("SetAim", nil)
	uiCall("SetBiome", nil)
	lastBiomeShown = -1
	notifyMode("base")
end

local function enterSnipe(): boolean
	local char, hum, hrp = getChar()
	if not char then
		return false
	end
	local here = hrp.Position
	local inside = inStrip(here)
	if not inside then
		uiCall("Toast", "Walk onto the yellow strip to shoot!", RED)
		Effects.Sound("err")
		return false
	end
	local _, _, _, _, stripY = shootStrip()
	mode = "snipe"
	armed.snipe = false
	-- v7b: anchored exactly where they stand on the strip, facing straight down the lane (-Z)
	placeAt(char, hum, hrp, Vector3.new(here.X, stripY, here.Z), LANE_DIR)
	setControls(false)
	blockMovement(hum)
	hidePrompts()
	equipBlaster()
	hideBody(char)

	-- v6: start at slider 0 = low over the lane start, looking straight down the lane (snap, no glide)
	yaw, pitch, tYaw, tPitch = 0, START_PITCH, 0, START_PITCH
	tTravel = 0
	camZ, camY = travelTarget(0)
	camVz, camVy = 0, 0
	camFov = scopeFov()
	lastBiomeShown = -1
	feel.t, feel.turn, feel.turnV, feel.lastYaw = -10, 0, 0, 0
	feel.open, feel.calm = os.clock(), reducedMotion()
	aimTimer = 0
	lastScope = nil
	lastGun = gunIndex()
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = camFov
		cam.CFrame = CFrame.new(0, camY, camZ) * CFrame.Angles(pitch, 0, 0)
	end
	bindRender()
	notifyMode("snipe")
	Effects.Sound("scope_in")
	local bo = boss()
	local snap = Store.Get()
	if snap and snap.tutorial == 1 then bo = nil end -- (his very first shot belongs to a monster in the lane)
	if bo then
		-- v23: a boss fight is on: stay at the head of the lane and look up at it (the wheel still flies out to the zones)
		local p, y = bo.Look(Vector3.new(0, camY, camZ))
		tPitch, tYaw = math.clamp(p, PITCH_MIN, PITCH_MAX), y
	end
	setTravel(if bo then 0 else autoTravel(), true) -- v17: glides out from the lane head by itself; wheel / W S / slider take over any time
	refreshScope()
	uiCall("SetAim", nil)
	return true
end

local function finishDrop(my: number)
	if my ~= dropToken or mode ~= "drop" then
		return
	end
	endDrop()
	local ok, res = pcall(enterSnipe)
	if not ok then
		warn("[ModeController] enter snipe failed:", res)
	end
	if not ok or not res then
		if mode ~= "base" then
			leaveMode(true)
		else
			notifyMode("base")
		end
		return
	end
	-- scope_in is played by enterSnipe
end

local function startDrop(): boolean
	local char, hum, hrp = getChar()
	if not char then
		return false
	end
	local here = hrp.Position
	if not inStrip(here) then
		uiCall("Toast", "Walk onto the yellow strip to shoot!", RED)
		Effects.Sound("err")
		return false
	end
	local _, _, _, _, stripY = shootStrip()
	endDrop()
	mode = "drop"
	armed.snipe = false
	local my = dropToken
	local ground = Vector3.new(here.X, stripY, here.Z)
	local started = nil
	if GunDrop then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.Anchored = true
		local ok, res = pcall(GunDrop.Start, {
			char = char, hum = hum, root = hrp,
			rootCF = standCF(hum, hrp, ground, LANE_DIR), -- GunDrop turns the character there
			gun = gunIndex,
			onDone = function()
				finishDrop(my)
			end,
		})
		if ok then
			started = res
		else
			warn("[ModeController] gun drop failed:", res)
			pcall(GunDrop.Cancel)
		end
	end
	setControls(false)
	blockMovement(hum)
	hidePrompts()
	equipBlaster() -- (hidden by GunDrop until the copy has landed; other players' clients react to it)
	if started then
		local cam = workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		local t0 = os.clock()
		RunService:BindToRenderStep(DROP_RENDER, Enum.RenderPriority.Camera.Value + 1, function()
			local c = workspace.CurrentCamera
			local ok, cf, fov = pcall(GunDrop.Camera)
			if c and ok and cf then
				c.CameraType = Enum.CameraType.Scriptable
				c.CFrame = cf
				c.FieldOfView = fov
			end
			if os.clock() - t0 > DROP_LIMIT then
				task.defer(finishDrop, my) -- never get stuck
			end
		end)
	else
		placeAt(char, hum, hrp, ground, LANE_DIR)
		task.defer(finishDrop, my)
	end
	notifyMode("drop") -- UI shows LEAVE (cancel); unknown to other code paths = not sniping
	return true
end

local function enterTrain(): boolean
	local char, hum, hrp = getChar()
	if not char then
		return false
	end
	local origin = plotOrigin()
	if not origin then
		uiCall("Toast", "Loading your plot...", RED)
		return false
	end
	mode = "train"
	armed.train = false
	local padPos = origin * v3(Layout.TrainPad, v3(Layout.TrainZone, Vector3.new(45, 12, 54)))
	local dummyPos = origin * v3(Layout.Dummy, Vector3.new(45, 12, 28))
	local look = Vector3.new(dummyPos.X - padPos.X, 0, dummyPos.Z - padPos.Z)
	if look.Magnitude < 0.01 then
		look = origin:VectorToWorldSpace(Vector3.new(0, 0, -1))
	end
	placeAt(char, hum, hrp, padPos, look.Unit)
	setControls(false)
	blockMovement(hum)
	hidePrompts()
	equipBlaster()
	feel.train, feel.trainV, feel.combo, feel.lean = 0, 0, 0, 0
	feel.calm = reducedMotion()
	lastTrain = os.clock() - Config.TrainAutoGap + 0.3 -- first auto shot shortly after arriving
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 70
	end
	bindRender()
	lastScope = nil
	notifyMode("train")
	uiCall("SetScope", false)
	uiCall("SetAim", nil)
	return true
end

function ModeController.LastHit()
	return lastHit
end

function ModeController.IsCinematic(): boolean
	return cinematic
end

-- Pause (on) / resume (off) the mode camera while the in-world catch cinematic runs.
function ModeController.SetCinematic(on: boolean)
	on = on == true
	if on == cinematic then
		return
	end
	cinematic = on
	clearInputs()
	if on then
		releaseMouse()
	end
	uiCall("SetCinematic", on)
	if on then
		Effects.Loop("travel", 0, nil, 10)
	end
	pcall(WildRenderer.SetMode, on and "cinematic" or mode) -- hides MAX RANGE / crosshair labels
	if on then
		uiCall("SetScope", false)
		uiCall("SetAim", nil)
		setAimModel(nil) -- updateAim is paused meanwhile: never keep the rim / "target" beat on a removed wild
	else
		lastScope = nil
		if mode == "snipe" then
			refreshScope()
			uiCall("SetZoom", tTravel)
			lastBiomeShown = -1 -- re-send the biome pill
		end
	end
end

-- v6: WORLD position of the scope camera while sniping (it dollies down the lane), else nil
function ModeController.ScopeCamPos(): Vector3?
	if mode ~= "snipe" then
		return nil
	end
	return Vector3.new(0, camY, camZ)
end

-- v7b: after a successful catch: leave the current mode (full normal restore, no step-out) and put the character
-- at Config.PlotFrontCFrame(myPlot) (front of the plot), camera back on the character. Without a plot index we only leave the mode.
function ModeController.ReturnToPlot()
	if cinematic then
		ModeController.SetCinematic(false)
	end
	if mode ~= "base" then
		leaveMode(false) -- arms the strip re-entry cooldown and requires being off the strip again
	end
	local i = getPlot()
	local char, hum, hrp = getChar()
	if not i or not char then
		return
	end
	local ok, cf = pcall(function()
		-- v9: after a catch the player lands at the FRONT of their plot (user request), not at the back spawn
		local f = (Config :: any).PlotFrontCFrame
		if type(f) == "function" then
			return f(i)
		end
		return Config.PlotOrigin(i) * CFrame.new(0, Layout.RimY + 3.5, -6) * CFrame.Angles(0, math.pi, 0)
	end)
	if not ok or typeof(cf) ~= "CFrame" then
		return
	end
	pcall(function()
		hrp.Anchored = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		char:PivotTo(cf)
	end)
	Effects.Sound("teleport")
	pcall(function()
		Effects.Burst(cf.Position, Color3.fromRGB(255, 255, 255), 0.8)
	end)
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		cam.CameraSubject = hum
		cam.FieldOfView = 70
		-- snap behind the character (it faces the lane) so the Custom camera doesn't sweep across the map
		local back = cf:VectorToWorldSpace(Vector3.new(0, 0, 1))
		local p = cf.Position
		cam.CFrame = CFrame.lookAt(p + back * 14 + Vector3.new(0, 6, 0), p + Vector3.new(0, 1.5, 0))
	end
	armed.snipe = false -- re-armed by the zone check once we are clearly off the strip (we are: on the plot)
end

function ModeController.GetMode(): string
	return mode
end

-- "base" (LEAVE button / Q) exits the current mode and steps the character out of the zone.
function ModeController.SetMode(m: string)
	if m ~= "snipe" and m ~= "train" then
		m = "base"
	end
	if m == mode or (m == "snipe" and mode == "drop") then
		notifyMode(mode)
		return
	end
	if mode ~= "base" then
		leaveMode(true)
	end
	if m == "base" then
		notifyMode("base")
		return
	end
	local ok, res = pcall(function()
		if m == "snipe" then
			return startDrop() -- v7c: gun-drop intro, then enterSnipe (finishDrop)
		end
		return enterTrain()
	end)
	if not ok then
		warn("[ModeController] enter " .. m .. " failed:", res)
	end
	if not ok or not res then
		-- roll back whatever was half-applied
		if mode ~= "base" then
			leaveMode(false)
		else
			notifyMode("base")
		end
		return
	end
	Effects.Sound(if m == "snipe" then "strip_on" else "open")
end

----------------------------------------------------------------------------
-- zone entry (Heartbeat, base mode only)
----------------------------------------------------------------------------
local ZONE_KINDS = { "snipe", "train" }

local function zoneCheck()
	if mode ~= "base" or cinematic then
		return
	end
	local char, _, hrp = getChar()
	if not char then
		return
	end
	local origin = plotOrigin()
	local pos = hrp.Position
	for _, kind in ipairs(ZONE_KINDS) do
		local inside, outside
		if kind == "snipe" then
			-- v7b: shared strip, no plot needed; short cooldown after leaving
			inside, outside = inStrip(pos)
			if os.clock() - snipeLeftAt < SNIPE_COOLDOWN then
				inside = false
			end
		elseif origin then
			inside, outside = inZone(kind, origin, pos)
		else
			inside, outside = false, false
		end
		if outside then
			armed[kind] = true
		elseif inside and armed[kind] and not uiBusy() then
			armed[kind] = false
			ModeController.SetMode(kind)
			return
		end
	end
end

----------------------------------------------------------------------------
-- input
----------------------------------------------------------------------------
local function twoTouchDistance(): number?
	local a, b = nil, nil
	for _, rec in pairs(touches) do
		if not a then
			a = rec.last
		elseif not b then
			b = rec.last
			break
		end
	end
	if a and b then
		return (a - b).Magnitude
	end
	return nil
end

local function onInputBegan(input: InputObject, gpe: boolean)
	local t = input.UserInputType
	local key = input.KeyCode

	if t == Enum.UserInputType.Touch then
		if gpe or mode == "base" then
			return
		end
		local pos = Vector2.new(input.Position.X, input.Position.Y)
		touches[input] = { last = pos, t = os.clock(), moved = 0, pinch = false }
		touchCount += 1
		if touchCount >= 2 then
			for _, rec in pairs(touches) do
				rec.pinch = true
			end
			pinchDist = twoTouchDistance()
		end
		return
	end

	if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseButton2 then
		if mode == "snipe" then
			-- PC snipe: a single left click shoots while the mouse is locked to the centre (the click lands on
			-- the crosshair, which may sit over a non-interactive HUD frame, so gpe is ignored here). With the
			-- cursor freed (Alt / RMB held, window open) clicks belong to the UI. RMB only frees the cursor.
			if t == Enum.UserInputType.MouseButton1 and BulletCam and BulletCam.Active() then
				BulletCam.Skip() -- v12: click during the bullet cam skips to the impact
			elseif t == Enum.UserInputType.MouseButton1 and mouseLocked and not cinematic and not freeCursorHeld() then
				tapShoot()
			end
			return
		end
		if gpe or mode == "base" then
			return
		end
		if t == Enum.UserInputType.MouseButton1 and not mouseDrag then
			mouseDrag = { kind = t, t = os.clock(), moved = 0 } -- train: click to fire
		end
		return
	end

	if t == Enum.UserInputType.Keyboard or t.Name:sub(1, 7) == "Gamepad" then
		if gpe or UserInputService:GetFocusedTextBox() then
			return
		end
		if (key == Enum.KeyCode.Space and not moveBlocked) or key == Enum.KeyCode.ButtonR2 or key == Enum.KeyCode.ButtonR1 then
			if mode ~= "base" then
				tapShoot()
			end
		elseif key == Enum.KeyCode.Q or key == Enum.KeyCode.ButtonB then
			if mode ~= "base" then
				ModeController.SetMode("base")
			end
		elseif mode == "snipe" then
			if key == Enum.KeyCode.ButtonL2 then
				setTravel(tTravel >= 0.5 and 0 or 1)
			elseif key == Enum.KeyCode.DPadUp then
				setTravel(tTravel + PAD_STEP)
			elseif key == Enum.KeyCode.DPadDown then
				setTravel(tTravel - PAD_STEP)
			end
		end
	end
end

local function onInputChanged(input: InputObject, gpe: boolean)
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseMovement then
		-- PC snipe: every mouse movement aims while the mouse is locked (no button needed); sensitivity
		-- scales with the FOV (rotate)
		if mode == "snipe" and mouseLocked and not cinematic then
			local d = Vector2.new(input.Delta.X, input.Delta.Y)
			if d.Magnitude > 0 then
				rotate(d, MOUSE_SENS)
			end
		elseif mouseDrag then
			mouseDrag.moved += Vector2.new(input.Delta.X, input.Delta.Y).Magnitude
		end
	elseif t == Enum.UserInputType.MouseWheel then
		if not gpe and mode == "snipe" and not cinematic then
			setTravel(tTravel + WHEEL_STEP * input.Position.Z)
		end
	elseif t == Enum.UserInputType.Touch then
		local rec = touches[input]
		if not rec then
			return
		end
		local pos = Vector2.new(input.Position.X, input.Position.Y)
		local delta = pos - rec.last
		rec.last = pos
		rec.moved += delta.Magnitude
		if touchCount >= 2 then
			if mode == "snipe" and not cinematic then
				local dist = twoTouchDistance()
				if dist and pinchDist and pinchDist > 1 then
					local cam = workspace.CurrentCamera
					local h = cam and math.max(cam.ViewportSize.Y, 100) or 600
					setTravel(tTravel + (dist - pinchDist) / h * PINCH_GAIN)
				end
				pinchDist = dist
			end
		elseif mode == "snipe" and not cinematic then
			rotate(delta, TOUCH_SENS)
		end
	elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
		stick = Vector2.new(input.Position.X, input.Position.Y)
	end
end

local function onInputEnded(input: InputObject, _gpe: boolean)
	local t = input.UserInputType
	if t == Enum.UserInputType.Touch then
		local rec = touches[input]
		if not rec then
			return
		end
		touches[input] = nil
		touchCount = math.max(0, touchCount - 1)
		if touchCount < 2 then
			pinchDist = nil
		end
		if not rec.pinch and rec.moved < TAP_PX and os.clock() - rec.t < TAP_TIME then
			tapShoot()
		end
	elseif t == Enum.UserInputType.MouseButton1 then
		local rec = mouseDrag
		if rec and rec.kind == t then
			mouseDrag = nil
			if mode == "train" and rec.moved < TAP_PX * 4 then
				tapShoot()
			end
		end
	elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
		stick = Vector2.zero
	end
end

----------------------------------------------------------------------------
-- prompts
----------------------------------------------------------------------------
local function promptPosition(prompt: ProximityPrompt): Vector3?
	local p = prompt.Parent
	if p and p:IsA("Attachment") then
		return p.WorldPosition
	elseif p and p:IsA("BasePart") then
		return p.Position
	elseif p and p:IsA("Model") then
		return p:GetPivot().Position
	end
	return nil
end

-- prompt Action -> UI panel name
local PANEL_ACTIONS = {
	Shop = "Shop",
	Sell = "Sell",
	Index = "Index",
	Guns = "Guns",
	Quests = "Quests",
	Animals = "Animals",
	Bag = "Animals",
	Help = "Help",
	Lucky = "Lucky",
}
-- prompt Action -> server Action (same name), via UI.Action (shows msg toast)
local SERVER_ACTIONS = {
	BuyDummySign = true,
	BuyCapSign = true,
	Train2x = true,
}

local function serverAction(name: string)
	if type(UI.Action) == "function" then
		uiCall("Action", name)
		return
	end
	task.spawn(function()
		local ok, r = pcall(function()
			return ActionRF:InvokeServer(name)
		end)
		if not ok or type(r) ~= "table" then
			uiCall("Toast", "Connection hiccup - try again!", RED)
			return
		end
		if r.msg then
			uiCall("Toast", r.msg, r.ok and GREEN or RED)
		end
		Effects.Sound(r.ok and "upgrade" or "err")
	end)
end

local function onPrompt(prompt: ProximityPrompt, plr: Player)
	if plr ~= player then
		return
	end
	local action = prompt:GetAttribute("Action")
	if type(action) ~= "string" then
		return
	end
	local pIdx = prompt:GetAttribute("PlotIndex")
	-- PlotIndex 0 = shared (e.g. the Bounty Hunter on the ledge between plots 3 and 4): usable by everyone
	if pIdx ~= nil and pIdx ~= 0 and pIdx ~= getPlot() then
		uiCall("Toast", "That's not your plot!", RED)
		Effects.Sound("err")
		return
	end
	if uiBusy() and action ~= "Train" then
		return
	end
	Effects.Sound("click")

	if PANEL_ACTIONS[action] then
		uiCall("OpenPanel", PANEL_ACTIONS[action])
	elseif action == "Train" then
		ModeController.SetMode("train")
	elseif SERVER_ACTIONS[action] then
		serverAction(action)
	elseif action == "Chest" then
		local pos = promptPosition(prompt)
		if practised("Chest") then
			Effects.Sound("claim")
			if pos then
				Effects.Burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 210, 60), 1.5)
			end
			return
		end
		task.spawn(function()
			local ok, r = pcall(function()
				return ActionRF:InvokeServer("Chest")
			end)
			if not ok or type(r) ~= "table" then
				uiCall("Toast", "Connection hiccup - try again!", RED)
				return
			end
			if r.msg then
				uiCall("Toast", r.msg, r.ok and GREEN or RED)
			end
			if r.ok then
				Effects.Sound("claim")
				if pos then
					Effects.Burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 210, 60), 1.5)
				end
			else
				Effects.Sound("err")
			end
		end)
	elseif action == "OpenEgg" then
		-- v14: a bought egg standing in our own pen (own plot + not busy: checked above, the server checks again)
		uiCall("OpenEgg", pIdx, prompt:GetAttribute("Slot"))
	elseif action == "Pen" then
		local slot = prompt:GetAttribute("Slot")
		local snap = Store.Get()
		local pen = snap and snap.pen
		if type(slot) ~= "number" or not pen then
			uiCall("OpenPanel", "Animals")
		elseif pen[slot] == nil then
			uiCall("Toast", "LOCKED SLOT! UPGRADE YOUR PEN AT THE PAW SIGN.", RED)
			Effects.Sound("err")
		elseif pen[slot] then
			uiCall("OpenPanel", "Pet", slot)
		else
			uiCall("OpenPanel", "Animals")
		end
	end
end

----------------------------------------------------------------------------
-- character lifecycle
----------------------------------------------------------------------------
local function onCharacter(char: Model)
	if diedConn then
		diedConn:Disconnect()
		diedConn = nil
	end
	if mode ~= "base" then
		leaveMode(false)
	end
	armed.snipe, armed.train = true, true
	local hum = char:WaitForChild("Humanoid", 10)
	if hum and hum:IsA("Humanoid") and player.Character == char then
		diedConn = hum.Died:Connect(function()
			if mode ~= "base" then
				leaveMode(false)
			end
		end)
	end
end

----------------------------------------------------------------------------
-- tutorial objective arrow (base mode) + wild arrows (snipe mode)
----------------------------------------------------------------------------
local OBJ_PARTS = {
	snipe = "ObjSnipe",
	dummySign = "ObjDummySign",
	gunShop = "ObjGunShop",
	train = "ObjTrain",
	pen = "ObjPen",
	chest = "ObjChest",
	hunter = "ObjHunter",
}
local tutFolder: Folder? = nil
local tutAnchor: Part? = nil
local tutArrow: BillboardGui? = nil
local tutTarget: Instance? = nil
local tutTargetName: string? = nil
local tutLookup = 0
local lastTutWarn = -100

local function objectiveTarget(): (string?, boolean)
	local snap = Store.Get()
	local obj = snap and snap.objective
	if type(obj) ~= "table" then
		return nil, false
	end
	local target = obj.target
	if type(target) ~= "string" or target == "" then
		target = nil
	end
	local shoot = target == "snipe"
		or (target == nil and type(obj.text) == "string" and string.find(string.upper(obj.text), "SHOOT", 1, true) ~= nil)
	return target, shoot
end

local function objPartName(target: string): string
	return OBJ_PARTS[target] or ("Obj" .. string.upper(string.sub(target, 1, 1)) .. string.sub(target, 2))
end

local function findObjTarget(name: string): Instance?
	local plot = getPlot()
	local plots = workspace:FindFirstChild("Plots")
	local plotModel = plot and plots and plots:FindFirstChild("Plot" .. plot)
	if not plotModel then
		return nil
	end
	return plotModel:FindFirstChild(name) or plotModel:FindFirstChild(name, true)
end

local function targetTop(inst: Instance): Vector3?
	if inst:IsA("BasePart") then
		return inst.Position + Vector3.new(0, inst.Size.Y / 2, 0)
	elseif inst:IsA("Model") then
		local cf, size = inst:GetBoundingBox()
		return cf.Position + Vector3.new(0, size.Y / 2, 0)
	elseif inst:IsA("Attachment") then
		return inst.WorldPosition
	end
	return nil
end

local function ensureTutArrow()
	if tutArrow and tutArrow.Parent and tutAnchor and tutAnchor.Parent then
		return
	end
	if tutFolder then
		tutFolder:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "ClientTutorial"
	f.Parent = workspace
	tutFolder = f
	local a = Instance.new("Part")
	a.Name = "ArrowAnchor"
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.CastShadow = false
	a.Transparency = 1
	a.Size = Vector3.new(0.2, 0.2, 0.2)
	a.CFrame = CFrame.new(0, -500, 0)
	a.Parent = f
	tutAnchor = a
	-- world-sized (studs) with a pixel minimum so it stays readable from across the plot
	local bb = Effects.DownArrow(UDim2.new(4, 26, 5, 32), true)
	bb.Name = "ObjectiveArrow"
	bb.Adornee = a
	bb.SizeOffset = Vector2.new(0, 0.5) -- arrow tip sits on the anchor
	bb.Enabled = false
	bb.Parent = a
	tutArrow = bb
end

local guideArrow = true
-- v21: Client/Tutorial draws the way itself while it is awake; without it (module missing, goals) these arrows are used
function ModeController.SetGuideArrow(on: boolean)
	guideArrow = on ~= false
end

function ModeController.SetPractice(fn: ((string, any?) -> boolean)?)
	practice = fn
end

-- the wild model in the crosshair right now (what the target rim shows), nil = none
function ModeController.Aimed(): Instance?
	return if mode == "snipe" and not cinematic then aimModel else nil
end

local function updateTutorial()
	local target, shoot = objectiveTarget()
	if not guideArrow then
		target, shoot = nil, false
	end
	pcall(WildRenderer.SetTutorialArrows, shoot and mode == "snipe" and not cinematic)

	local show = target ~= nil and mode == "base" and not cinematic and not uiBusy()
	if not show then
		if tutArrow then
			tutArrow.Enabled = false
		end
		return
	end
	ensureTutArrow()
	local name = objPartName(target :: string)
	local now = os.clock()
	if name ~= tutTargetName or not tutTarget or not tutTarget.Parent or now - tutLookup > 2 then
		tutTargetName = name
		tutLookup = now
		tutTarget = findObjTarget(name)
	end
	local top = tutTarget and targetTop(tutTarget)
	if target == "snipe" and not top then
		-- v7b: no ObjSnipe anchor (yet / no plot): point at the shooting strip centre
		local x0, x1, z0, z1, y = shootStrip()
		top = Vector3.new((x0 + x1) / 2, y + 6, (z0 + z1) / 2)
	end
	if not top then
		if tutArrow then
			tutArrow.Enabled = false
		end
		return
	end
	local bounce = math.abs(math.sin(now * 4)) * 2
	if tutAnchor then
		tutAnchor.CFrame = CFrame.new(top + Vector3.new(0, 1.5 + bounce, 0))
	end
	if tutArrow then
		tutArrow.Enabled = true
	end
end

----------------------------------------------------------------------------
-- init
----------------------------------------------------------------------------
function ModeController.Init()
	if started then
		return
	end
	started = true

	-- The HUD owns the (custom) hotbar and keeps the CoreGui Backpack disabled; we only EquipTool the Blaster.
	task.spawn(getControls)
	if GunDrop then
		pcall(GunDrop.Init, { inStrip = inStrip }) -- other players' gun drops
	end

	uiCall("Bind", "Shoot", function()
		tapShoot()
	end)
	-- v6: "Zoom" = travel step (+ in / - out), "ZoomSet" = absolute travel fraction 0..1 (slider drag)
	uiCall("Bind", "Zoom", function(step)
		if mode == "snipe" and type(step) == "number" then
			setTravel(tTravel + step)
		end
	end)
	uiCall("Bind", "ZoomSet", function(f)
		if mode == "snipe" and type(f) == "number" then
			setTravel(f)
		end
	end)
	uiCall("Bind", "Mode", function(m)
		ModeController.SetMode(m)
	end)
	notifyMode("base")

	UserInputService.InputBegan:Connect(onInputBegan)
	UserInputService.InputChanged:Connect(onInputChanged)
	UserInputService.InputEnded:Connect(onInputEnded)
	ProximityPromptService.PromptTriggered:Connect(onPrompt)
	-- v9c: the upgrade signs are clicked / tapped instead of a floating "press E" prompt. v9d fix: Roblox does NOT
	-- fire ClickDetector clicks while the player holds a Tool (the blaster is usually equipped), so the click is done
	-- by our own raycast from the camera through the click / tap point against the sign panels (the parts that carry
	-- a ClickDetector with an Action attribute; the ClickDetector itself is kept only for the hover cursor and as the
	-- attribute holder). Only in the lobby (base mode), within the detector's MaxActivationDistance (0 = maxed/off).
	local signPanels: { BasePart } = {}
	local signDetector: { [BasePart]: ClickDetector } = {}
	local function hookClick(cd: Instance)
		if not cd:IsA("ClickDetector") or cd:GetAttribute("Action") == nil then
			return
		end
		local part = cd.Parent
		if not (part and part:IsA("BasePart")) or signDetector[part] then
			return
		end
		signDetector[part] = cd :: ClickDetector
		table.insert(signPanels, part)
		part.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				signDetector[part] = nil
				local i = table.find(signPanels, part)
				if i then
					table.remove(signPanels, i)
				end
			end
		end)
	end
	for _, d in ipairs(workspace:GetDescendants()) do
		hookClick(d)
	end
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("ClickDetector") then
			task.defer(hookClick, d) -- attributes are set before parenting, defer is just a safety net
		end
	end)
	local signParams = RaycastParams.new()
	signParams.FilterType = Enum.RaycastFilterType.Include
	local lastSignClick = 0
	local function trySignClick(sx: number, sy: number): boolean
		if mode ~= "base" or #signPanels == 0 or os.clock() - lastSignClick < 0.3 then
			return false
		end
		local cam = workspace.CurrentCamera
		if not cam then
			return false
		end
		local ray = cam:ScreenPointToRay(sx, sy)
		signParams.FilterDescendantsInstances = signPanels
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, signParams)
		if not hit then
			return false
		end
		local cd = signDetector[hit.Instance :: BasePart]
		if not cd or cd.MaxActivationDistance <= 0 then
			return false
		end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp and (hrp.Position - hit.Position).Magnitude > cd.MaxActivationDistance + 4 then
			uiCall("Toast", "Walk closer to the sign!", RED)
			return true
		end
		lastSignClick = os.clock()
		onPrompt(cd :: any, player)
		return true
	end
	UserInputService.InputBegan:Connect(function(input: InputObject, gpe: boolean)
		if gpe or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		trySignClick(input.Position.X, input.Position.Y)
	end)
	UserInputService.TouchTap:Connect(function(positions: { Vector2 }, gpe: boolean)
		if gpe or not positions[1] then
			return
		end
		trySignClick(positions[1].X, positions[1].Y)
	end)
	local lastZoneWarn = -100
	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(zoneCheck)
		if not ok and os.clock() - lastZoneWarn > 5 then
			lastZoneWarn = os.clock()
			warn("[ModeController] zone check error:", err)
		end
	end)

	RunService.RenderStepped:Connect(function()
		local ok, err = pcall(updateTutorial)
		if not ok and os.clock() - lastTutWarn > 5 then
			lastTutWarn = os.clock()
			warn("[ModeController] tutorial arrow error:", err)
		end
	end)

	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

return ModeController
