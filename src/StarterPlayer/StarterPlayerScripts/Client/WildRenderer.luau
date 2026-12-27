-- Snipe for Monsters :: client-side renderer for the SHARED server herd (v4) + global Rainbow hue cycler.
-- The server sends { id, s, b, seed, t0 } per wild (WORLD space, one valley for everybody); every frame the
-- position comes from WildPath.At(w, workspace:GetServerTimeNow()) so all players see the same monster in the
-- same place. v7: wilds walk ACROSS the lane between the tunnel openings in the two lane walls (WildPath; TWO
-- wilds per tunnel row in opposite directions, Config.TunnelRows rows x 2 = Config.WildPerBiome per biome); while
-- inside a tunnel (|x| > LaneHalf) they are hidden by the dark tunnel and never get a label / tutorial arrow.
-- Only ONE small rarity word (CAPS, rarity colour) is shown: on the wild nearest the screen centre (<= LABEL_PX px,
-- <= LABEL_STUDS from the camera) while sniping.
-- v7 herd = 18 biomes x 8 = 144 wilds: models are built LAZILY from a queue (BUILDS_PER_FRAME per frame), only for
-- wilds whose row is within BUILD_DIST of the camera (nearest first); the rest wait until the camera comes near.
-- Also the red crosshair + "MAX RANGE" tag at the far edge of the last unlocked biome (x = 0), and tutorial
-- down-arrows over the nearest reachable wilds. Wilds further than CULL_DIST from the camera are not animated.
-- v9 walking fixes: facing = yaw only from WildPath's direction (head = Root LookVector, see MonsterBuilder), set
-- with the gait state on the very first placement (lazy build); turn rate on path time; stride-matched gait with
-- the body riding on the lowest foot (no sinking feet), rig back to rest when not animated; lane offsets from the
-- VISIBLE half width (partners never overlap); wilds too big for the tunnel openings are shown slightly smaller.
-- v9b (played in Roblox: monsters "in pieces" + "walking backwards"): wild models are fully ANCHORED with NO joints;
-- every part is placed each frame from its bone (Root / Body / each Leg) with one workspace:BulkMoveTo, so parking
-- outside the workspace can no longer leave stale WeldConstraint offsets. Gait: planted feet stay on the ground,
-- the recovery step lifts the foot (no moonwalk). No rarity Aura disc under wilds (user request).
-- v12 STATIC 3D MESHES (MonsterBuilder model with IsMesh = true: one Body mesh, no legs): procedural walk =
-- hop / bob synced to the distance walked + forward lean + side waddle + squash on landing / stretch in the air
-- (scale about the feet, volume kept), floaters hover; idle = breathing + look-around yaw wiggle. The body is lifted
-- by the exact lowest corner of its tilted (and squashed) footprint, so feet never go below the floor; the yaw
-- wiggle fades out while walking, so the head always looks along the travel direction. Same anchored rig /
-- BulkMoveTo / LOD / parking as the voxel monsters; squash writes Size only on animated wilds and only on change.
-- v16 PERFORMANCE (numbers and tests: README "Performance", tests/perf):
--   * A wild on screen is moved as soon as it would be STEP_PX off, so near ones every frame, far ones every 2nd - 4th.
--     Anything the crosshair ray could touch is moved EVERY frame at any distance: the hit raycast always meets the
--     exact pose.
--   * Off screen: the path is read 20 times a second, the parts follow every DRIFT studs or DRIFT_YAW degrees. If the camera turns, whatever comes into
--     view is posed in the render step BEFORE that frame is drawn (catchUp).
--   * Deep in a tunnel a wild sleeps until WildPath says its nose comes out.
--   * Models are prepared once per species and cloned. Those further down the lane are built early, one at a time,
--     kept outside the workspace and shown while in a tunnel or off screen (at BUILD_DIST at the latest).
--   * Small on screen: the low-triangle version if the pack has one (MonsterMeshes "Far"), no shadow, no particles.
-- v28 REAL GAITS (Client/MonsterMotion): the monster you SEE stomps, hops, darts, stalks, snakes or drifts by species, ducks and
--   panics when a bullet lands close, and is thrown back when it is shot. The body the shot ray MEETS stays exactly what it was:
--   an unseen copy of the mesh ("Hit") in the old v12 pose, only moved and only solid while the crosshair ray could touch it.
--   What is drawn never leaves the box in which NearRay (Config.HitEasy) gives the hit anyway (tests/perf checks it).
-- API: Init(), Stats(), GetFolder(), Remove(id, burst?), Get(id) -> { s, b, model, ... }?, SetMode(m),
-- SetTutorialArrows(on)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(Shared:WaitForChild("Net"))
local WildPath = require(Shared:WaitForChild("WildPath"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local Store = require(script.Parent:WaitForChild("Store"))
local Motion = require(script.Parent:WaitForChild("MonsterMotion")) :: any
local boneFrame = 0
local Footfall: any = nil
pcall(function()
	Footfall = require(script.Parent:FindFirstChild("Footfall") :: ModuleScript)
end)
local Rig = require(script.Parent:WaitForChild("CreatureRig")) :: any

local _player = Players.LocalPlayer

local WildRenderer = {}

local BUILDS_PER_FRAME = 4
local BUILD_DIST = 600 -- only build models for wilds whose tunnel row is this close to the camera (lazy, see processQueue)
local QUEUE_SCAN_EVERY = 0.2 -- seconds between scans of the waiting queue when nothing is in build range
local BUILD_TIME = 0.004 -- seconds of building per frame (at least one model)
local EARLY_DIST = 800 -- built wilds this close are shown early if nobody can see it happen
local EARLY_BIOMES = 6 -- build ahead up to this many biomes past the last unlocked one (= as far as you can see)
local EARLY_EVERY = 0.1 -- seconds between two early builds
-- v9 gait: legs swing about the hip's model-X axis (MonsterBuilder convention: head = -Z = LookVector, so
-- model X is the lateral axis); the stride matches the walking speed (no foot sliding) and the body rides on the
-- lowest foot, so feet never sink into the floor and the body bobs naturally (lowest at full stride).
local LEG_SWING_BIPED = 0.45 -- swing amplitude (rad) for two-legged monsters (short stubby legs: small steps)
local LEG_SWING_MULTI = 0.55 -- four / six legs
local GAIT_K_MIN, GAIT_K_MAX = 0.9, 3.2 -- clamp of the leg-phase radians per stud walked
local FOOT_LIFT_K = 0.22 -- recovery step raises the leg by this fraction of the hip height
local HOVER_BOB = 0.18 -- legless (floating) monsters: hover bob amplitude while moving
local FIT_HALFW = 5.3 -- v9: widest visible half width allowed (clear opening 11.2 between the jambs, see WildPath)
local TURN_SPEED = math.rad(400) -- max yaw rate (rad/s) when turning round at a wall
local CULL_DIST = 450 -- beyond this: no animation
local STEP_PX = 1 -- a visible wild may be at most this far (px) behind its path
local STEP_MAX = 0.06 -- ... and at most this many seconds (its head must not lag in a bend)
local WALK_SPEED = 9 -- studs/s in the open lane (WildPath), for STEP_PX
local VIEW_PAD = 8 -- studs around a wild that still count as "on screen" (its shadow, its walk since the last look)
local OFF_EVERY = 0.05 -- seconds between two looks at the path of a wild that is off screen
local DRIFT = 4 -- studs its parts may be left behind while off screen (less than VIEW_PAD)
local DRIFT_YAW = math.rad(3) -- ... and turned away from their path: the head always leads, on screen or not
local FAR_ON, FAR_OFF = 0.036, 0.04 -- part of the screen height below / above which the low-triangle version shows
local SHADOW_ON, SHADOW_OFF = 240, 260 -- studs
local FX_ON, FX_OFF = 180, 200 -- studs: particles and lights
local BURST_VIS_DIST = 900 -- WildRemove bursts only when the wild is on screen and within this distance
-- v12 static-mesh gait (per gait kind): roll = side waddle (rad), lean = forward lean (rad), squash on landing /
-- stretch in the air (fraction of the height)
local MESH_GAIT = {
	hop = { roll = 0.06, lean = 0.06, leanOsc = 0.04, squash = 0.12, stretch = 0.07 },
	waddle = { roll = 0.13, lean = 0.03, leanOsc = 0.02, squash = 0.05, stretch = 0.02 },
	float = { roll = 0.04, lean = 0.05, leanOsc = 0, squash = 0, stretch = 0 },
}
local MESH_BREATH = 0.03 -- idle breathing (scale Y)
local MESH_LOOK = 0.22 -- idle look-around yaw wiggle amplitude (rad)
local WALL_CALM = 7 -- studs before a tunnel in which the walk gets smaller, so that nobody swings into the door posts
local WALL_AMP = 0.45 -- ... down to this part of it
local LANE_SLACK = 1.3 -- studs a monster may be drawn ahead of / behind its place
local MESH_SQUASH_SCREEN = 0.04 -- squash / stretch (Size writes) only when the monster is >= 4 % of the screen height

local folder: Folder? = nil
local entries = {} -- id -> entry
local queue = {} -- array of spawn data waiting to be built
local queuedLatest = {} -- id -> latest data table queued for that id
local rng = Random.new()
local started = false
local lastWarn = -100
local nextQueueScan = 0
local LANE_HALF = (Config.Layout and Config.Layout.LaneHalf) or 40

-- inside a tunnel (past the lane wall plane): hidden in the dark, not targetable
local function inTunnel(pos: Vector3): boolean
	return math.abs(pos.X) > LANE_HALF
end

-- Wilds whose WHOLE body is inside a tunnel are PARKED: their model is moved to this folder outside workspace,
-- so it costs no rendering and the scope raycast (Include = ClientWild folder only, walls are not in the list)
-- cannot hit a monster hidden in the wall. It goes back into ClientWild as soon as it pokes out again.
local parkFolder = Instance.new("Folder")
parkFolder.Name = "ClientWildParked"
local function isParked(pos: Vector3, half: number?): boolean
	return math.abs(pos.X) - (half or 3) > LANE_HALF + 0.25
end

local rainbow = {} -- BasePart -> hue offset

-- the single targeted rarity label
local LABEL_PX = 90 -- max screen distance (px) from the screen centre
local LABEL_STUDS = 250 -- max distance from the camera
local labelTimer = 0
local labelOn = nil -- entry whose label is currently shown

-- MAX RANGE marker
local RANGE_RED = Color3.fromRGB(255, 45, 45)
local rangeFolder: Folder? = nil
local rangeLine: Part? = nil -- invisible anchor part for the MAX RANGE tag
local rangeZ: number? = nil

local MonsterBuilder = nil -- nil = not tried, false = failed
local function getBuilder()
	if MonsterBuilder == nil then
		local ok, mod = pcall(function()
			return require(Shared:WaitForChild("MonsterBuilder", 15))
		end)
		if ok and type(mod) == "table" then
			MonsterBuilder = mod
		else
			MonsterBuilder = false
			warn("[WildRenderer] MonsterBuilder unavailable, using fallback models:", mod)
		end
	end
	return MonsterBuilder or nil
end

function WildRenderer.GetFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = workspace:FindFirstChild("ClientWild")
	if not f then
		f = Instance.new("Folder")
		f.Name = "ClientWild"
		f.Parent = workspace
	end
	folder = f :: Folder
	return folder :: Folder
end

----------------------------------------------------------------------------
-- model building
----------------------------------------------------------------------------
local function fallbackModel(s: number): Model
	local sp = Config.Species[s]
	local m = Instance.new("Model")
	m.Name = sp and sp.name or "Monster"
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(4, 0.2, 4)
	root.CFrame = CFrame.new(0, 0.1, 0)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = true
	root.Parent = m
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.new(5, 5, 5)
	body.CFrame = CFrame.new(0, 3, 0)
	body.Color = sp and sp.color or Color3.new(1, 1, 1)
	body.Anchored = false
	body.CanCollide = false
	body.CanTouch = false
	body.CanQuery = true
	body.Massless = true
	body.Parent = m
	local w = Instance.new("Weld")
	w.Name = "BodyWeld"
	w.Part0 = root
	w.Part1 = body
	w.C0 = root.CFrame:ToObjectSpace(body.CFrame)
	w.Parent = body
	m.PrimaryPart = root
	return m
end

-- bounds of the VISIBLE body in the model's own frame (pivot = feet centre, head along -Z): the invisible Root
-- and the flat Aura disc are left out. Returns min Y, max Y, max |x| (half width), max |z|.
local function visibleBounds(model: Model): (number, number, number, number)
	local pivot = model:GetPivot()
	local minY, maxY, mx, mz = math.huge, -math.huge, 0, 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.99 and d.Name ~= "Aura" then
			local cf = pivot:ToObjectSpace(d.CFrame)
			local hx, hy, hz = d.Size.X / 2, d.Size.Y / 2, d.Size.Z / 2
			for _, sx in ipairs({ -1, 1 }) do
				for _, sy in ipairs({ -1, 1 }) do
					for _, sz in ipairs({ -1, 1 }) do
						local c = cf * Vector3.new(sx * hx, sy * hy, sz * hz)
						minY = math.min(minY, c.Y)
						maxY = math.max(maxY, c.Y)
						mx = math.max(mx, math.abs(c.X))
						mz = math.max(mz, math.abs(c.Z))
					end
				end
			end
		end
	end
	if minY > maxY then
		return 0, 0, 0, 0
	end
	return minY, maxY, mx, mz
end

-- largest scale <= 1 at which the body passes the tunnel opening at WildPath's end offset: every visible point
-- (lateral |x|, height y + the highest walking lift) must satisfy offEnd + |x| <= CLEAR (5.6 - 0.15) and
-- y <= ARCH_TOP (13), or y <= 11.8 where it is under the arch corner blocks (|dz| > 4.4), with a 0.1 margin
local ARCH_TOP, ARCH_CORNER_Y, ARCH_CORNER_DZ, CLEAR = 12.9, 11.7, 4.4, 5.45
local function fitScale(model: Model, lift: number): number
	local pivot = model:GetPivot()
	local pts = {}
	local maxX = 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.99 and d.Name ~= "Aura" then
			local cf = pivot:ToObjectSpace(d.CFrame)
			local hx, hy, hz = d.Size.X / 2, d.Size.Y / 2, d.Size.Z / 2
			for _, sx in ipairs({ -1, 1 }) do
				for _, sy in ipairs({ -1, 1 }) do
					for _, sz in ipairs({ -1, 1 }) do
						local c = cf * Vector3.new(sx * hx, sy * hy, sz * hz)
						if sy > 0 then
							table.insert(pts, math.abs(c.X))
							table.insert(pts, c.Y)
						end
						maxX = math.max(maxX, math.abs(c.X))
					end
				end
			end
		end
	end
	local k = math.min(1, FIT_HALFW / math.max(maxX, 1e-3))
	while k > 0.5 do
		local hw = math.ceil(maxX * k * 10 - 1e-6) / 10 -- = modelHalfW after scaling
		local _, offEnd = WildPath.LaneOffsets(hw)
		local ok = true
		for i = 1, #pts, 2 do
			local x, y = pts[i] * k, (pts[i + 1] + lift) * k
			local dz = offEnd + x
			if dz > CLEAR or y > ARCH_TOP or (dz > ARCH_CORNER_DZ and y > ARCH_CORNER_Y) then
				ok = false
				break
			end
		end
		if ok then
			return k
		end
		k -= 0.01
	end
	return k
end

local function buildModel(s: number): Model
	local mb = getBuilder()
	if mb and mb.Build then
		local ok, model = pcall(mb.Build, s, 1, true)
		if ok and typeof(model) == "Instance" and model:IsA("Model") then
			return model
		end
		warn("[WildRenderer] MonsterBuilder.Build failed for", s, model)
	end
	return fallbackModel(s)
end

-- v9 rig + gait. Legs: LegWeld (Part0 = Body, Part1 = Leg; feet / hooves WeldConstraint'ed to the Leg). For each
-- leg we keep its hip height and the bottom corners of the leg + feet in the HIP frame, so a swing angle a gives
-- the exact lowest point (y' = y cos a - z sin a, rotation about the hip's X axis) -> the body is lifted / lowered
-- so the lowest foot stays on the floor. Phase: left / right alternate, four legs move in diagonal pairs, six legs
-- in tripods. Cadence: one half cycle (pi of phase) per 2 L sin(A) studs walked = the stride of a planted foot.
local function collectRig(model: Model)
	local legs = {}
	local body = nil
	local pivot = model:GetPivot()
	local attached = {} -- Leg -> { parts WeldConstraint'ed to it }
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("WeldConstraint") and d.Part0 and d.Part1 then
			local t = attached[d.Part0]
			if not t then
				t = {}
				attached[d.Part0] = t
			end
			table.insert(t, d.Part1)
		end
	end
	local hipSum, restMin = 0, math.huge
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("JointInstance") then
			if d.Name == "LegWeld" then
				local leg = d.Part1
				local p0 = d.Part0
				if leg and leg:IsA("BasePart") and p0 and p0:IsA("BasePart") then
					local hip = pivot:ToObjectSpace(p0.CFrame * d.C0) -- joint frame in model space
					local lp = pivot:PointToObjectSpace(leg.Position)
					local left = lp.X < 0
					local front = lp.Z < 0
					local sign = (left ~= front) and 1 or -1
					-- MonsterBuilder's own gait phase (0 / 1: biped alternate, quad diagonal pairs, six-leg tripods)
					local ph = d:GetAttribute("Phase")
					if type(ph) == "number" then
						sign = if ph % 2 == 0 then 1 else -1
					end
					-- bottom corners of the leg + its feet in the hip frame
					local pts = {}
					local lowY = math.huge
					local list = { leg }
					for _, ex in ipairs(attached[leg] or {}) do
						table.insert(list, ex)
					end
					local raw = {}
					for _, part in ipairs(list) do
						local cf = hip:ToObjectSpace(pivot:ToObjectSpace(part.CFrame))
						local hx, hy, hz = part.Size.X / 2, part.Size.Y / 2, part.Size.Z / 2
						for _, sx in ipairs({ -1, 1 }) do
							for _, sy in ipairs({ -1, 1 }) do
								for _, sz in ipairs({ -1, 1 }) do
									local c = cf * Vector3.new(sx * hx, sy * hy, sz * hz)
									table.insert(raw, c)
									lowY = math.min(lowY, c.Y)
								end
							end
						end
					end
					for _, c in ipairs(raw) do
						if c.Y <= lowY + 0.8 then
							table.insert(pts, c.Y)
							table.insert(pts, c.Z)
						end
					end
					hipSum += hip.Y
					restMin = math.min(restMin, hip.Y + lowY)
					table.insert(legs, { part = leg, hip = hip, hipInv = hip:Inverse(), phase = (sign > 0) and 0 or math.pi, hipY = hip.Y, pts = pts })
				end
			elseif d.Name == "BodyWeld" and not body then
				body = d.Part1
			end
		end
	end
	local gait = { swing = 0, k = 1.5, restMin = 0, footLift = 0 }
	if #legs > 0 then
		local A = if #legs == 2 then LEG_SWING_BIPED else LEG_SWING_MULTI
		local L = math.max(0.3, hipSum / #legs - restMin) -- hip height above the floor
		gait.swing = A
		gait.k = math.clamp(math.pi / (2 * L * math.sin(A)), GAIT_K_MIN, GAIT_K_MAX)
		gait.restMin = restMin
		gait.footLift = FOOT_LIFT_K * L
	end
	return legs, body, gait
end

-- Gait of one leg at stride phase ph (advances with distance walked): swing angle a = sin(ph) * A about the hip's
-- X axis (a > 0 moves the foot toward the head, -Z). While a INCREASES (cos ph > 0) the foot travels forward
-- relative to the body = the recovery step: the leg is raised by up to footLift. While a DECREASES the foot is
-- planted: it moves backward relative to the body exactly as fast as the body moves forward (cadence k), so it is
-- still on the ground -> no moonwalking.
local function legPose(ph: number, A: number, footLift: number): (number, number)
	return math.sin(ph) * A, math.max(0, math.cos(ph)) * footLift
end

-- lowest point of all legs (model space) for stride phase `phase`, swing amplitude A, foot lift h
local function legsLowest(legs, phase: number, A: number, h: number?): number
	local low = math.huge
	for _, leg in ipairs(legs) do
		local a, up = legPose(phase + leg.phase, A, h or 0)
		local c, sn = math.cos(a), math.sin(a)
		local pts = leg.pts
		local m = math.huge
		for i = 1, #pts, 2 do
			local y = pts[i] * c - pts[i + 1] * sn
			if y < m then
				m = y
			end
		end
		low = math.min(low, leg.hipY + up + m)
	end
	return low
end

-- highest body lift the gait needs (toe compensation), sampled over one stride at full swing
local function maxLift(legs, gait): number
	if #legs == 0 or not gait then
		return HOVER_BOB + 0.12 -- hover bob + idle breathing
	end
	local m = 0
	for i = 0, 63 do
		m = math.max(m, gait.restMin - legsLowest(legs, i * math.pi / 32, gait.swing, gait.footLift))
	end
	return m
end

-- v12 static mesh: gait parameters from the model (MonsterMeshes attributes + its visible bounds)
local function meshParams(model: Model)
	local _, maxY, hw, hd = visibleBounds(model)
	local h = math.max(0.5, maxY)
	local gait = model:GetAttribute("MeshGait")
	if not MESH_GAIT[gait] then
		gait = "hop"
	end
	return {
		gait = gait,
		g = MESH_GAIT[gait],
		h = h,
		hw = hw,
		hd = hd,
		hopH = if gait == "hop" then math.clamp(0.1 * h, 0.15, 1.1) elseif gait == "waddle" then math.clamp(0.05 * h, 0.08, 0.5) else 0,
		stride = math.clamp(0.55 * h, 1.6, 8), -- studs per hop
		hover = if gait == "float" then math.clamp(0.06 * h, 0.2, 0.8) else 0, -- floaters hover this high
	}
end

-- highest lift a static mesh needs (hop + tilt compensation + hover), for the tunnel fit
local function meshMaxLift(mg): number
	local g = mg.g
	local comp = mg.hw * math.sin(g.roll) + mg.hd * math.sin(g.lean + g.leanOsc)
	return mg.hopH + comp + (if mg.gait == "float" then mg.hover + 2 * HOVER_BOB + 0.12 else 0)
end

-- v28: what is drawn (all numbers from MonsterMotion): 0, tilt (with the lift and the small shift in it), squash
local function drawPose(e, walked: number, clock: number, squash: boolean): (number, CFrame, number)
	local m = e.motion
	local amp = e.amp
	local lift, side, surge, pitch, yaw, roll, sy
	if amp > 0.01 then
		lift, side, surge, pitch, yaw, roll, sy = Motion.Pose(m, walked, clock)
		-- calm beside the walls
		local room = (LANE_HALF - (e.half or 3) - math.abs(e.pos.X)) / WALL_CALM
		local a = amp * (if room >= 1 then 1 elseif room <= 0 then WALL_AMP else WALL_AMP + (1 - WALL_AMP) * room)
		if a < 0.999 then
			lift, side, surge, pitch, yaw, roll, sy = lift * a, side * a, surge * a, pitch * a, yaw * a, roll * a, 1 + (sy - 1) * a
		end
	else
		lift, side, surge, pitch, yaw, roll, sy = Motion.Idle(m, clock, nil, true)
	end
	local scare, air = 0, 0
	if e.flinchAt then
		local t = clock - e.flinchAt
		if t >= Motion.PANIC_T then
			e.flinchAt = nil
		else
			local a1, a2, a3, a4, a5, a6, a7 = Motion.Panic(m, t, e.flinchAmt, e.flinchDir)
			lift += a1
			side += a2
			surge += a3
			pitch += a4
			yaw += a5
			roll += a6
			sy = math.max(0.74, sy + a7 - 1)
			scare, air = math.clamp(1.3 * (1 - t / Motion.PANIC_T), 0, 1) * e.flinchAmt, a1
		end
	end
	if e.bones then -- PROJECT TITAN: legs that step
		if e.low or not squash then
			if e.boned then
				e.boned = false
				Rig.Rest(e.bones)
			end
			sy = 1
		else
			e.bones.skip = e.boned and e.half2 == true and (boneFrame + (tonumber(e.id) or 0)) % 2 == 0
			e.boned = true
			return 0, Rig.Pose(e.bones, m, walked, clock, amp, lift, side, surge, pitch, yaw, roll, sy, scare, air), 1
		end
	end
	if not squash then
		sy = 1
	end
	-- it tips over the edge of its feet, never into the floor
	local sxz = 1 / math.sqrt(sy)
	lift += sxz * Motion.Stand(m, pitch, roll)
	return 0, CFrame.new(side, lift, -surge) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll), sy
end

-- v12 static-mesh pose (v28: only the body the shot ray meets): returns body lift (feet stay >= 0), tilt (rotation about the feet centre, model frame)
-- and the squash factor sy (scale Y about the feet; X / Z = 1 / sqrt(sy), volume kept)
local function meshPose(e, walked: number, clock: number, squash: boolean): (number, CFrame, number)
	local mg = e.mg
	local g = mg.g
	local amp = e.amp
	local idle = 1 - amp
	local u = walked / mg.stride
	local hp = u % 1
	local sn = math.sin(math.pi * hp) -- 0 at each landing, 1 at the top of the hop
	local lift, pitch, sy
	if mg.gait == "float" then
		-- hover above the floor (the mesh's own bottom is on it) with a slow bob, never below
		lift = mg.hover + (math.sin(walked * 0.9) * 0.5 + 0.5) * 2 * HOVER_BOB * amp + (math.sin(clock * 2.2 + e.off) * 0.5 + 0.5) * 0.12 * idle
		pitch = -g.lean * amp
		sy = 1
	else
		local contact = math.max(0, 1 - sn / 0.3)
		contact *= contact
		lift = mg.hopH * sn * amp
		pitch = -(g.lean + g.leanOsc * math.cos(2 * math.pi * hp)) * amp
		sy = 1 + (g.stretch * sn - g.squash * contact) * amp
	end
	sy += MESH_BREATH * math.sin(clock * 2.2 + e.off) * idle
	if not squash then
		sy = 1
	end
	local roll = g.roll * math.sin(math.pi * u) * amp -- leans to alternate sides on every hop
	local look = MESH_LOOK * math.sin(clock * 0.55 + e.off) * math.sin(clock * 0.21 + e.off * 1.7) * idle
	local tilt = CFrame.Angles(pitch, look, roll)
	-- lowest corner of the (squashed) footprint after the tilt: y = Rx.Y * x + Rz.Y * z over x = +-hw, z = +-hd
	local sxz = 1 / math.sqrt(sy)
	lift += sxz * (mg.hw * math.abs(tilt.RightVector.Y) + mg.hd * math.abs(tilt.LookVector.Y))
	return lift, tilt, sy
end

-- v9b ANCHORED MANUAL RIG. Roblox joints are not reliable for client-moved models: while a wild is parked outside
-- the workspace only the Root moves, and on re-entry WeldConstraints keep the stale offsets -> monsters in pieces /
-- bodies facing backwards. So every part of a wild is ANCHORED, all joints are removed, and each frame every part
-- is placed from its bone: Root bone (Root), Body bone (Body + everything WeldConstraint'ed to it) and one
-- bone per leg (leg + feet). part CFrame = bone CFrame * rest offset (model space, pivot = feet centre).
local function bakeRig(model: Model, legs)
	local pivot = model:GetPivot()
	local root = model.PrimaryPart
	local adj = {}
	local joints = {}
	local bodyPart = nil
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("WeldConstraint") then
			table.insert(joints, d)
			local a, b = d.Part0, d.Part1
			if a and b then
				adj[a] = adj[a] or {}
				adj[b] = adj[b] or {}
				table.insert(adj[a], b)
				table.insert(adj[b], a)
			end
		elseif d:IsA("JointInstance") then
			table.insert(joints, d)
			if d.Name == "BodyWeld" then
				bodyPart = d.Part1
			end
		end
	end
	local boneOf = {}
	local function flood(seed: BasePart?, bone: number)
		if not seed or boneOf[seed] ~= nil then
			return
		end
		boneOf[seed] = bone
		local q = { seed }
		local i = 1
		while q[i] do
			for _, n in ipairs(adj[q[i]] or {}) do
				if boneOf[n] == nil then
					boneOf[n] = bone
					table.insert(q, n)
				end
			end
			i += 1
		end
	end
	for i, leg in ipairs(legs) do
		flood(leg.part, i)
	end
	flood(root, 0)
	flood(bodyPart, -1)
	local rig = { parts = {}, rest = {}, bone = {}, n = 0 }
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			rig.n += 1
			rig.parts[rig.n] = d
			rig.rest[rig.n] = pivot:ToObjectSpace(d.CFrame)
			rig.bone[rig.n] = boneOf[d] or (if bodyPart then -1 else 0)
		end
	end
	for _, j in ipairs(joints) do
		j:Destroy()
	end
	for _, p in ipairs(rig.parts) do
		p.Anchored = true
	end
	-- v12 static meshes: per body-bone part the rest position / rotation (squash scales the position about the
	-- feet) and its size + the squared Y component of each local axis (size factor per axis under the squash)
	if model:GetAttribute("IsMesh") == true then
		rig.restPos, rig.restRot, rig.size0, rig.ry2 = {}, {}, {}, {}
		for j = 1, rig.n do
			local r: CFrame = rig.rest[j]
			rig.restPos[j] = r.Position
			rig.restRot[j] = r.Rotation
			rig.size0[j] = rig.parts[j].Size
			local x, y, z = r.RightVector.Y, r.UpVector.Y, r.LookVector.Y
			rig.ry2[j] = Vector3.new(x * x, y * y, z * z)
		end
	end
	return rig
end

-- v12 static meshes: squash / stretch by part Size (only when it changed; sy = 1 restores the rest sizes)
local function meshSizes(e, sy: number)
	local cur = e.curSy or 1
	if math.abs(sy - cur) < 0.002 and (sy ~= 1 or cur == 1) then
		return
	end
	e.curSy = sy
	local rig = e.rig
	local s2, y2 = 1 / sy, sy * sy
	for j = 1, rig.n do
		if rig.bone[j] == -1 and not (rig.far and rig.far[j]) and not (rig.hit and rig.hit[j]) then
			local r = rig.ry2[j]
			rig.parts[j].Size = rig.size0[j] * Vector3.new(
				math.sqrt((1 - r.X) * s2 + r.X * y2),
				math.sqrt((1 - r.Y) * s2 + r.Y * y2),
				math.sqrt((1 - r.Z) * s2 + r.Z * y2)
			)
		end
	end
end

-- pose of every part: P = model frame (feet centre, yaw), lift = body lift, phase / A / h = stride (A = 0: rest).
-- Appends to the out arrays (for one workspace:BulkMoveTo per frame) or, without them, writes CFrames directly.
local legT = {}
local function poseRig(e, P: CFrame, lift: number, phase: number, A: number, h: number, outParts, outCFs, tilt: CFrame?, sy: number?)
	local rig = e.rig
	local Tb = if lift ~= 0 then P * CFrame.new(0, lift, 0) else P
	if tilt then
		Tb *= tilt -- v12 static mesh: lean / waddle / look-around about the feet centre
	end
	local sq: Vector3? = nil
	if sy and sy ~= 1 and rig.restPos then
		local sxz = 1 / math.sqrt(sy)
		sq = Vector3.new(sxz, sy, sxz)
	end
	for i, leg in ipairs(e.legs) do
		if A ~= 0 or h ~= 0 then
			local a, up = legPose(phase + leg.phase, A, h)
			local base = if up ~= 0 then Tb * CFrame.new(0, up, 0) else Tb
			legT[i] = base * leg.hip * CFrame.Angles(a, 0, 0) * leg.hipInv
		else
			legT[i] = Tb
		end
	end
	local parts, rest, bone = rig.parts, rig.rest, rig.bone
	local hit = rig.hit
	local skip = if e.low then nil else rig.far -- (the hidden low-triangle version stays where it is)
	local n = if outParts then #outParts else 0
	local hats, head = nil, nil
	if e.boned then
		hats, head = e.bones.hats, e.bones.headCF
	end
	for j = 1, rig.n do
		if skip and skip[j] or hit and hit[j] then
			continue
		end
		local b = bone[j]
		local T = if b == 0 then P elseif b == -1 then Tb else legT[b]
		if head and hats[j] then
			T *= head
		end
		local cf = if sq and b == -1 then T * CFrame.new(rig.restPos[j] * sq) * rig.restRot[j] else T * rest[j]
		if outParts then
			n += 1
			outParts[n] = parts[j]
			outCFs[n] = cf
		else
			parts[j].CFrame = cf
		end
	end
end

-- v28: the unseen body for the shot ray, in the v12 pose. on = false: nothing can meet it until it is posed again
local function hitBody(e, P: CFrame?, lift: number, tilt: CFrame?, sy: number, outParts, outCFs)
	local rig = e.rig
	local on = P ~= nil
	local turned = on ~= e.hitOn
	e.hitOn = on
	if not P then
		if turned then
			for _, j in ipairs(rig.hits) do
				rig.parts[j].CanQuery = false
			end
		end
		return
	end
	local Tb = P * CFrame.new(0, lift, 0)
	if tilt then
		Tb *= tilt
	end
	local s2, y2 = 1 / sy, sy * sy
	local sxz = math.sqrt(s2)
	local sq = Vector3.new(sxz, sy, sxz)
	local resize = sy ~= e.hitSy
	for _, j in ipairs(rig.hits) do
		local p = rig.parts[j]
		if resize then
			local r = rig.ry2[j]
			p.Size = rig.size0[j] * Vector3.new(math.sqrt((1 - r.X) * s2 + r.X * y2), math.sqrt((1 - r.Y) * s2 + r.Y * y2), math.sqrt((1 - r.Z) * s2 + r.Z * y2))
		end
		local cf = Tb * CFrame.new(rig.restPos[j] * sq) * rig.restRot[j]
		if outParts then
			table.insert(outParts, p)
			table.insert(outCFs, cf)
		else
			p.CFrame = cf
		end
		if turned then
			p.CanQuery = true
		end
	end
	if resize then
		e.hitSy = sy
	end
end

local function destroyEntry(e)
	e.removed = true
	if e.model then
		e.model:Destroy()
	end
end

local FONT = Enum.Font.FredokaOne
local LABEL_H = 18 -- px (small, like SFA)
local ARROW_PX = 26 -- px

local function tagText(parent: Instance, name: string, text: string, color: Color3, color2: Color3?, y: number, h: number)
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, h, 0)
	t.Position = UDim2.new(0, 0, y, 0)
	t.Font = FONT
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color
	if color2 then
		t.TextColor3 = Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(color, color2)
		g.Parent = t
	end
	local st = Instance.new("UIStroke")
	st.Thickness = 2
	st.Color = Color3.fromRGB(20, 20, 28)
	st.Parent = t
	t.Parent = parent
	return t
end

local function modelHeight(model: Model): number
	local h = 7
	local ok, size = pcall(function()
		return model:GetExtentsSize()
	end)
	if ok and typeof(size) == "Vector3" then
		h = math.clamp(size.Y, 2, 40)
	end
	return h
end

-- small rarity word in CAPS in the rarity colour ("EPIC"), only shown near the crosshair / close by
local function addLabel(e, model: Model, s: number)
	local sp = Config.Species[s]
	if not sp then
		return
	end
	local r = Config.Rarities[sp.rarity] or Config.Rarities[1]
	local root = model.PrimaryPart or model:FindFirstChild("Root")
	if not root or not root:IsA("BasePart") then
		return
	end
	local h = e.h or modelHeight(model)
	e.h = h
	local bb = Instance.new("BillboardGui")
	bb.Name = "WildTag"
	bb.Adornee = root
	bb.Size = UDim2.fromOffset(100, LABEL_H)
	bb.SizeOffset = Vector2.new(0, 0.5)
	bb.StudsOffsetWorldSpace = Vector3.new(0, h + 0.6, 0)
	bb.LightInfluence = 0
	bb.AlwaysOnTop = true
	bb.MaxDistance = LABEL_STUDS + 50
	bb.ClipsDescendants = false
	bb.Enabled = false
	local rname = string.upper(tostring(r and r.name or "Common"))
	local rcol = (r and r.color) or Color3.new(1, 1, 1)
	local rcol2 = r and r.color2 or nil
	if typeof(rcol2) ~= "Color3" then
		rcol2 = nil
	end
	local rt = tagText(bb, "Rarity", rname, rcol, rcol2, 0, 1)
	if r and typeof(r.stroke) == "Color3" then -- e.g. Secret: black text needs a light outline
		local st = rt:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = r.stroke
		end
	end
	bb.Parent = model
	e.label = bb
	e.tag = { text = rt, rname = rname, color = rt.TextColor3, locked = false }
end

-- v24.1: a monster of a zone that is not open yet says what it needs instead of its rarity
local function labelLock(e, locked: boolean)
	local t = e.tag
	if not t or t.locked == locked then
		return
	end
	t.locked = locked
	t.text.Text = if locked then "NEED " .. Config.Format(Config.Biomes[e.b].range) .. " RANGE" else t.rname
	t.text.TextColor3 = if locked then RANGE_RED else t.color
	local g = t.text:FindFirstChildOfClass("UIGradient")
	if g then
		g.Enabled = not locked
	end
	e.label.Size = UDim2.fromOffset(if locked then 230 else 100, LABEL_H)
end

----------------------------------------------------------------------------
-- label visibility + tutorial arrows (driven by ModeController via SetMode / SetTutorialArrows)
----------------------------------------------------------------------------
local curMode = "base"
local tutorialOn = false
local arrows = {} -- array of { bb = BillboardGui, e = entry? }
local ARROW_COUNT = 3

local function unlockedBiomes(): number
	local snap = Store.Get()
	local range = (snap and tonumber(snap.range)) or 0
	local unlocked = 0
	for b = 1, #Config.Biomes do
		if range >= (Config.Biomes[b].range or 0) then
			unlocked = b
		else
			break
		end
	end
	return unlocked
end

local function updateLabels(dt: number)
	labelTimer += dt
	if labelTimer < 0.05 then
		return
	end
	labelTimer = 0
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local vp = cam.ViewportSize
	local cx, cy = vp.X / 2, vp.Y / 2
	local tanHalf = math.tan(math.rad(cam.FieldOfView) / 2)
	local sniping = curMode == "snipe"

	-- tutorial: nearest few reachable wilds
	local want = {}
	if tutorialOn and sniping then
		local maxB = unlockedBiomes()
		local best = {}
		-- v5: prefer wilds the crosshair can actually reach from the ledge: within ~40 deg (the snipe yaw limit)
		-- of the camera -> Config.ValleyFocus direction (all WORLD)
		local focus = typeof(Config.ValleyFocus) == "Vector3" and Config.ValleyFocus or Vector3.new(0, 0, -700)
		local fd = Vector3.new(focus.X - camPos.X, 0, focus.Z - camPos.Z)
		fd = if fd.Magnitude > 0.1 then fd.Unit else Vector3.new(0, 0, -1)
		local cosMax = math.cos(math.rad(40))
		local any = {}
		for _, e in pairs(entries) do
			if not e.removed and not e.hidden and e.model and e.model.Parent and e.b <= maxB and not inTunnel(e.pos) then
				local rel = e.pos - camPos
				local d = rel.Magnitude
				table.insert(any, { e = e, d = d })
				local flat = Vector3.new(rel.X, 0, rel.Z)
				if flat.Magnitude > 0.1 and flat.Unit:Dot(fd) >= cosMax then
					table.insert(best, { e = e, d = d })
				end
			end
		end
		if #best == 0 then
			best = any
		end
		table.sort(best, function(x, y)
			return x.d < y.d
		end)
		for i = 1, math.min(ARROW_COUNT, #best) do
			want[i] = best[i].e
		end
	end
	for i = 1, ARROW_COUNT do
		local rec = arrows[i]
		local e = want[i]
		if e then
			if not rec or not rec.bb.Parent then
				local bb = Effects.DownArrow(UDim2.fromOffset(ARROW_PX, ARROW_PX), false)
				bb.Name = "WildTutorialArrow"
				bb.Parent = WildRenderer.GetFolder()
				rec = { bb = bb, e = nil }
				arrows[i] = rec
			end
			if rec.e ~= e then
				rec.e = e
				local root = e.model.PrimaryPart or e.model:FindFirstChild("Root")
				rec.bb.Adornee = root
				rec.bb.StudsOffsetWorldSpace = Vector3.new(0, (e.h or 7) + 0.6, 0)
			end
			rec.bb.Enabled = true
		elseif rec then
			rec.e = nil
			rec.bb.Enabled = false
			rec.bb.Adornee = nil
		end
	end

	-- ONE label: the wild closest to the screen centre (scope only), within LABEL_PX px and LABEL_STUDS studs
	local pick, pickD = nil, math.huge
	if sniping then
		local look = cam.CFrame.LookVector
		for _, e in pairs(entries) do
			if not e.removed and not e.hidden and e.model and not inTunnel(e.pos) then
				local mid = e.pos + Vector3.new(0, (e.h or 7) * 0.5, 0)
				local rel = mid - camPos
				local dist = rel.Magnitude
				if dist <= LABEL_STUDS and rel:Dot(look) > 0 then
					local sp, onScreen = cam:WorldToViewportPoint(mid)
					if onScreen then
						local dx, dy = sp.X - cx, sp.Y - cy
						-- a big/close model under the crosshair counts even if its centre is a bit further out
						local rPx = (e.h or 7) * 0.5 * vp.Y / (2 * math.max(sp.Z, 0.1) * tanHalf)
						local d = math.max(0, math.sqrt(dx * dx + dy * dy) - rPx * 0.6)
						if d <= LABEL_PX and d < pickD then
							pick, pickD = e, d
						end
					end
				end
			end
		end
	end
	if labelOn ~= pick then
		if labelOn and labelOn.label then
			labelOn.label.Enabled = false
		end
		labelOn = pick
		if pick and pick.label == nil then
			pick.label = false
			pcall(addLabel, pick, pick.model, pick.s)
		end
		if pick and pick.label then
			pick.label.Enabled = true
		end
	end
	if pick and pick.label then
		labelLock(pick, (pick.b or 1) > math.max(1, unlockedBiomes()))
	end
end

local function bounceArrows()
	local t = os.clock()
	for i, rec in ipairs(arrows) do
		if rec.e and rec.bb.Parent then
			local lift = (rec.e.label and rec.e.label.Enabled) and (LABEL_H / ARROW_PX) or 0
			rec.bb.SizeOffset = Vector2.new(0, 0.6 + lift + 0.35 * math.abs(math.sin(t * 5 + i)))
		end
	end
end

----------------------------------------------------------------------------
-- MAX RANGE marker: red crosshair glyph + "MAX RANGE" ~10 studs over the lane at the range limit (lobby + scope)
----------------------------------------------------------------------------
local rangeTag: BillboardGui? = nil

local function crosshairIcon(parent: Instance, px: number)
	local f = Instance.new("Frame")
	f.Name = "Crosshair"
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(px, px)
	f.AnchorPoint = Vector2.new(0, 0.5)
	f.Position = UDim2.new(0, 0, 0.5, 0)
	f.Parent = parent
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.BackgroundColor3 = Color3.new(1, 1, 1)
	ring.BackgroundTransparency = 0
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromScale(0.68, 0.68)
	ring.ZIndex = 2
	ring.Parent = f
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = ring
	local st = Instance.new("UIStroke")
	st.Color = RANGE_RED
	st.Thickness = math.max(2, math.floor(px * 0.14))
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = ring
	local dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.BorderSizePixel = 0
	dot.BackgroundColor3 = RANGE_RED
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromScale(0.2, 0.2)
	dot.ZIndex = 3
	dot.Parent = ring
	local dc = Instance.new("UICorner")
	dc.CornerRadius = UDim.new(1, 0)
	dc.Parent = dot
	-- four ticks crossing the ring
	local ticks = {
		{ UDim2.fromScale(0.5, 0), UDim2.fromScale(0.16, 0.3) },
		{ UDim2.fromScale(0.5, 1), UDim2.fromScale(0.16, 0.3) },
		{ UDim2.fromScale(0, 0.5), UDim2.fromScale(0.3, 0.16) },
		{ UDim2.fromScale(1, 0.5), UDim2.fromScale(0.3, 0.16) },
	}
	for i, tk in ipairs(ticks) do
		local t = Instance.new("Frame")
		t.Name = "Tick" .. i
		t.BorderSizePixel = 0
		t.BackgroundColor3 = RANGE_RED
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = tk[1]
		t.Size = tk[2]
		t.ZIndex = 4
		t.Parent = f
	end
end

local function ensureRangeMarker()
	if rangeFolder and rangeFolder.Parent and rangeLine and rangeLine.Parent and rangeTag and rangeTag.Parent then
		return
	end
	if rangeFolder then
		rangeFolder:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "ClientRange"
	f.Parent = workspace
	rangeFolder = f
	-- invisible anchor in the middle of the lane
	local anchor = Instance.new("Part")
	anchor.Name = "MaxRangeAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(0, -500, 0)
	anchor.Parent = f
	rangeLine = anchor

	local bb = Instance.new("BillboardGui")
	bb.Name = "MaxRangeTag"
	bb.Adornee = anchor
	bb.Size = UDim2.fromOffset(220, 40)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 10, 0)
	bb.LightInfluence = 0
	bb.AlwaysOnTop = true
	bb.MaxDistance = 100000
	bb.ClipsDescendants = false
	bb.Enabled = false
	crosshairIcon(bb, 36)
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(42, 0)
	t.Size = UDim2.new(1, -42, 1, 0)
	t.Font = FONT
	t.TextSize = 30
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Text = "MAX RANGE"
	t.TextColor3 = RANGE_RED
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = Color3.fromRGB(25, 10, 10)
	st.Parent = t
	t.Parent = bb
	bb.Parent = anchor
	rangeTag = bb
	rangeZ = nil
end

local function setRangeVisible(on: boolean)
	if rangeTag then
		rangeTag.Enabled = on and curMode ~= "train"
	end
	if not on then
		rangeZ = nil
		if rangeLine then
			rangeLine.CFrame = CFrame.new(0, -500, 0)
		end
	end
end

local function updateRangeMarker()
	ensureRangeMarker()
	local unlocked = unlockedBiomes()
	local n = #Config.Biomes
	if unlocked < 1 or unlocked >= n then
		setRangeVisible(false)
		return
	end
	local _, far = Config.BiomeZ(unlocked)
	if rangeZ ~= far then
		rangeZ = far
		if rangeLine then
			rangeLine.CFrame = CFrame.new(0, 0.5, far) -- WORLD: valley centre line, far edge of the biome
		end
	end
	setRangeVisible(true)
end

-- stable fallback seed for payloads without one (never expected from the v4 server)
local function idSeed(id): number
	local str = tostring(id)
	local h = 7
	for k = 1, #str do
		h = (h * 31 + string.byte(str, k)) % 2147483647
	end
	return h
end

-- normalise a WildSpawn record into { id, s, b, seed, t0 }; nil if unusable
local function normalise(d)
	if type(d) ~= "table" or d.id == nil then
		return nil
	end
	local s = tonumber(d.s)
	local sp = s and Config.Species[s]
	if not sp then
		return nil
	end
	local b = tonumber(d.b)
	if not b or not Config.Biomes[b] then
		b = sp.biome
	end
	if not b or not Config.Biomes[b] then
		return nil
	end
	return {
		id = d.id,
		s = s,
		b = b,
		seed = tonumber(d.seed) or idSeed(d.id),
		t0 = tonumber(d.t0) or workspace:GetServerTimeNow(),
	}
end

local function sameWild(e, d): boolean
	return e.s == d.s and e.b == d.b and e.seed == d.seed and e.t0 == d.t0
end

-- yaw (radians) whose CFrame.lookAt-style LookVector is (dx, 0, dz): look = (-sin y, 0, -cos y)
local function yawOf(dx: number, dz: number): number
	return math.atan2(-dx, -dz)
end

-- first placement (lazy build): position AND facing AND gait state from the path before the model is parented,
-- so a wild built while it is walking appears already walking the right way (no idle glide / sway, no turn)
local function placeModel(e, now: number)
	local pos, dir, moving, walked = WildPath.At(e, now)
	e.pos, e.moving, e.walked = pos, moving, walked
	e.yaw = yawOf(dir.X, dir.Z)
	e.amp = if moving then 1 else 0
	-- rest pose, written part by part (the model is not in the workspace yet)
	poseRig(e, CFrame.new(pos) * CFrame.Angles(0, e.yaw, 0), 0, 0, 0, 0, nil, nil)
end

-- half LENGTH of the model (its walking axis is model Z, but use the larger horizontal extent to be safe);
-- passed to WildPath as w.half so big monsters stay inside the canyon walls. Rounded so every client that
-- builds the same species gets the same path.
local function modelHalf(model: Model): number
	local ok, size = pcall(function()
		return model:GetExtentsSize()
	end)
	if ok and typeof(size) == "Vector3" then
		return math.floor(math.clamp(math.max(size.X, size.Z) / 2, 1.5, 14) * 2 + 0.5) / 2
	end
	return 3
end

-- half WIDTH of the model (its x extent: monsters are built facing -Z, and walk sideways so this is their z extent
-- in the lane); WildPath sets the two lane offsets from it (partners clear each other, bodies fit the openings).
-- v9: VISIBLE half width only (no invisible Root, no flat Aura disc - those inflated it and pushed the two lanes of
-- a row together so partners walked through each other). Rounded up to 0.1 like the same on every client.
local function modelHalfW(model: Model): number?
	local ok, _, _, hw = pcall(visibleBounds, model)
	if ok and type(hw) == "number" and hw > 0 then
		return math.ceil(math.clamp(hw, 0.5, 14) * 10 - 1e-6) / 10
	end
	return nil
end

-- everything the wilds of one species share: the model fitted to the tunnels, anchored, without joints, + its rig
local function prepare(s: number): any
	local model = buildModel(s)
	-- v9b: no rarity "shadow" disc under wild monsters (user request); MonsterBuilder keeps it for other uses
	local auraPart = model:FindFirstChild("Aura")
	if auraPart then
		auraPart:Destroy()
	end
	local legs, body, gait = collectRig(model)
	-- v9: a wild must fit the tunnel openings it walks through (11.2 wide, 13 high, incl. its walking bob): the
	-- few very tall / very wide (winged) high-rarity species are shown slightly smaller in the wild (same factor
	-- on every client); the rig is re-read after scaling
	local mb = getBuilder()
	local isMesh = model:GetAttribute("IsMesh") == true
	local k = fitScale(model, if isMesh then meshMaxLift(meshParams(model)) else maxLift(legs, gait))
	if k < 0.999 and mb and mb.Scale and pcall(mb.Scale, model, k) then
		legs, body, gait = collectRig(model)
	end
	-- v12 static mesh: hop / waddle / float parameters from the (possibly shrunk) model
	local mg = if isMesh then meshParams(model) else nil
	-- v28: the shot ray meets an unseen copy of the mesh, the mesh itself is free to move
	local hits = {}
	if isMesh then
		for _, d in ipairs(model:GetChildren()) do
			if d:IsA("BasePart") and d ~= model.PrimaryPart and d.CanQuery ~= false then
				local c = d:Clone()
				for _, x in ipairs(c:GetChildren()) do
					if not x:IsA("DataModelMesh") then
						x:Destroy()
					end
				end
				c.Name = "Hit"
				c.Transparency = 1
				c.CastShadow = false
				c:SetAttribute("MeshSkin", nil)
				d.CanQuery = false
				hits[c] = d
			end
		end
		for c in pairs(hits) do
			c.Parent = model
		end
	end
	-- v9b: anchor everything, drop the joints, keep per-part rest offsets per bone (see bakeRig)
	local rig = bakeRig(model, legs)
	for j, part in ipairs(rig.parts) do
		if hits[part] then
			rig.hit = rig.hit or {}
			rig.hits = rig.hits or {}
			rig.hit[j] = true
			table.insert(rig.hits, j)
			rig.bone[j] = -1
			part.CanQuery = false
		end
	end
	local p: any = { model = model, isMesh = isMesh, rig = rig, legs = legs, gait = gait, mg = mg, casters = {},
		half = modelHalf(model), halfW = modelHalfW(model), h = modelHeight(model) }
	for j, part in ipairs(rig.parts) do
		part:SetAttribute("Rig", j)
		if part == body then
			p.body = j
		end
		if part.CastShadow and part.Transparency < 0.99 then
			table.insert(p.casters, j)
		end
		if part:GetAttribute("FarT") ~= nil then
			rig.far = rig.far or {}
			rig.far[j] = true
		end
	end
	return p
end

-- species -> prepared 3D mesh. (Block models are 40-90 parts: those are built per wild, a spare copy of each species
-- would cost more memory than it saves.)
local prepared: { [number]: any } = {}
local wanted: { Instance } = {} -- meshes whose picture and shape should be downloaded before they are seen
local loading = false
local function preload(model: Instance)
	table.insert(wanted, model)
	if loading then
		return
	end
	loading = true
	task.spawn(function()
		while #wanted > 0 do
			local m = table.remove(wanted, 1)
			pcall(function()
				game:GetService("ContentProvider"):PreloadAsync({ m })
			end)
		end
		loading = false
	end)
end

local function newModel(s: number): (any, Model, { BasePart }, BasePart?)
	local mb = getBuilder()
	local p = prepared[s]
	if p and mb and mb.HasMesh and not mb.HasMesh(s) then
		p.model:Destroy() -- (3D models switched off)
		prepared[s] = nil
		p = nil
	end
	if not p then
		p = prepare(s)
		if not p.isMesh then
			return p, p.model, p.rig.parts, if p.body then p.rig.parts[p.body] else nil
		end
		prepared[s] = p
		preload(p.model)
	end
	local model = p.model:Clone()
	local parts = table.create(p.rig.n)
	for _, d in ipairs(model:GetDescendants()) do
		local j = if d:IsA("BasePart") then d:GetAttribute("Rig") else nil
		if j then
			parts[j] = d
		end
	end
	model.PrimaryPart = model:FindFirstChild("Root") :: BasePart
	return p, model, parts, if p.body then parts[p.body] else nil
end

local function laneDistance(camPos: Vector3, x: number, z: number): number
	-- measured ALONG the lane: x only counts when the camera is inside the lane (from the plot row at |x| up to 340
	-- the lobby view of the lane must still fill in)
	local dx, dz = x - camPos.X, z - camPos.Z
	return if math.abs(camPos.X) < 60 then math.sqrt(dz * dz + dx * dx) else math.abs(dz)
end

local function buildEntry(d, early: boolean?)
	local id = d.id
	local old = entries[id]
	if old then
		if sameWild(old, d) and old.model and old.model.Parent then
			return -- duplicate (join list + single broadcast): keep the existing copy
		end
		entries[id] = nil
		destroyEntry(old)
	end

	local p, model, parts, body = newModel(d.s)
	model:SetAttribute("WildId", id)
	model.Name = "Wild_" .. tostring(id)
	local rig = table.clone(p.rig)
	rig.parts = parts
	local legs, gait, mg = p.legs, p.gait, p.mg

	local e = {
		id = id,
		s = d.s,
		b = d.b,
		seed = d.seed,
		t0 = d.t0,
		model = model,
		legs = legs,
		body = body, -- Body part (nil for a fallback model without one)
		rig = rig,
		gait = gait,
		mg = mg, -- v12 static-mesh gait (nil = voxel rig)
		motion = Motion.New(d.s, Config.Species[d.s].feat, d.seed, if mg then mg.h else p.h, if mg then mg.hw else p.halfW or 3, if mg then mg.hd else p.half, LANE_SLACK),
		hitOn = false, -- v28: the unseen body is in place and solid
		hitSy = 1,
		curSy = 1,
		lastNow = nil :: number?,
		pos = Vector3.zero,
		yaw = 0,
		half = p.half,
		halfW = p.halfW, -- half width (lane offset fit, see modelHalfW)
		h = p.h,
		reach = math.sqrt(2 * p.half * p.half + p.h * p.h / 4) + 2, -- radius of a ball around the whole walking model
		moving = false,
		walked = 0,
		amp = 0,
		off = rng:NextNumber(0, math.pi * 2),
		removed = false,
		parked = false, -- model parked outside workspace while fully inside a tunnel (see isParked)
		hidden = early == true, -- built early, not shown yet
		wake = 0, -- parked: server time its nose comes out of the tunnel
		slept = 0,
		drawn = Vector3.zero, -- where its parts are
		drawnYaw = 0,
		stale = false, -- off screen: the parts are not where the path is
		casters = p.casters,
		shadow = true,
		low = false, -- the low-triangle version is showing
		farRig = nil :: any,
		fx = nil :: any,
		fxOn = true,
	}
	if mg and body and p.body then
		e.bones = Rig.From(body, rig.rest[p.body], d.s)
		if e.bones then
			Rig.Tune(e.bones, e.motion)
			for j, part in ipairs(rig.parts) do
				if string.sub(part.Name, 1, 5) == "Crown" or part.Name == "Halo" then
					e.bones.hats[j] = true
				end
			end
		end
	end
	if rig.far then
		local mm = require(Shared:WaitForChild("MonsterMeshes")) :: any
		e.farRig = mm.FarRig(model)
		e.showFar = mm.ShowFar
	end
	for _, x in ipairs(model:GetDescendants()) do
		if x:IsA("ParticleEmitter") or x:IsA("Light") then
			e.fx = e.fx or {}
			table.insert(e.fx, x)
		end
	end
	placeModel(e, workspace:GetServerTimeNow())
	e.parked = e.hidden or isParked(e.pos, e.half)
	model.Parent = if e.parked then parkFolder else WildRenderer.GetFolder()
	entries[id] = e
end

local function enqueue(raw)
	local d = normalise(raw)
	if not d then
		return
	end
	local q = queuedLatest[d.id]
	if q and sameWild(q, d) then
		return -- already waiting to be built
	end
	local e = entries[d.id]
	if not q and e and not e.removed and sameWild(e, d) then
		return -- already built: ignore the duplicate
	end
	queuedLatest[d.id] = d
	table.insert(queue, d)
end

local function onSpawn(payload)
	if type(payload) ~= "table" then
		return
	end
	if payload.id ~= nil then
		enqueue(payload) -- single wild sent without wrapping array
		return
	end
	-- build the reachable (near) biomes first
	local list = {}
	for _, d in ipairs(payload) do
		table.insert(list, d)
	end
	table.sort(list, function(x, y)
		local bx = type(x) == "table" and tonumber(x.b) or 99
		local by = type(y) == "table" and tonumber(y.b) or 99
		return bx < by
	end)
	for _, d in ipairs(list) do
		enqueue(d)
	end
end

----------------------------------------------------------------------------
-- public
----------------------------------------------------------------------------
function WildRenderer.Get(id)
	local e = entries[id]
	if e and not e.removed then
		return e
	end
	return nil
end

-- v13 hooks for Ambience: every live wild (tunnel eyes) and a small startled hop when a shot lands nearby
-- v20.6 bigger hit boxes: the visible monster the ray (origin, unit dir) passes closest to, if it passes inside the enlarged
-- body. pxStuds = studs that the extra screen pixels cover per stud of distance. -> entry, point on its body
-- maxB (v24.1): only monsters of the zones 1..maxB
function WildRenderer.NearRay(origin: Vector3, dir: Vector3, grow: number, pxStuds: number, maxB: number?): (any, Vector3?)
	local best, bestScore, bestPoint = nil, 1, nil
	for _, e in pairs(entries) do
		if not e.removed and not e.hidden and not e.parked and e.model and e.model.Parent and not inTunnel(e.pos) and not (maxB and (e.b or 1) > maxB) then
			local hh = (e.h or 7) / 2
			local mid = e.pos + Vector3.new(0, hh, 0)
			local along = (mid - origin):Dot(dir)
			if along > 1 then
				local off = origin + dir * along - mid
				local hw = math.max(e.half or 3, e.halfW or 3)
				local extra = along * pxStuds
				local side = math.sqrt(off.X * off.X + off.Z * off.Z)
				local score = math.max(side / (hw * grow + extra), math.abs(off.Y) / (hh * grow + extra))
				if score < bestScore then
					best, bestScore = e, score
					local k = math.min(1, hw * 0.5 / math.max(side, 1e-3))
					bestPoint = mid + Vector3.new(off.X * k, math.clamp(off.Y, -hh * 0.6, hh * 0.6), off.Z * k)
				end
			end
		end
	end
	return best, bestPoint
end

function WildRenderer.All()
	return entries
end

local FLINCH_T, FLINCH_H = 0.24, 1.1 -- seconds, studs at amount 1 (the unseen body and the block monsters)
-- a bullet landed close by: ducks, leaps aside, runs scared (MonsterMotion.Panic)
function WildRenderer.Flinch(id, amount: number?)
	local e = entries[id]
	if e and not e.removed then
		e.flinchDir = if e.flinchAt then -(e.flinchDir or 1) else e.motion.left
		e.flinchAt = os.clock()
		e.flinchAmt = math.clamp(tonumber(amount) or 1, 0, 1)
	end
end

local function isVisible(pos: Vector3): boolean
	local cam = workspace.CurrentCamera
	if not cam then
		return false
	end
	if (pos - cam.CFrame.Position).Magnitude > BURST_VIS_DIST * 70 / math.max(cam.FieldOfView, 1) then
		return false
	end
	local _, onScreen = cam:WorldToViewportPoint(pos)
	return onScreen
end

-- v28: shot. The model leaves the lane's list at once (no ray meets it, no label), takes the blow for Motion.HIT_T s, then it is gone.
local shot: { any } = {}
local function takeHit(e)
	local cam = workspace.CurrentCamera
	local away = if cam then e.drawn - cam.CFrame.Position else -Vector3.zAxis
	away = Vector3.new(away.X, 0, away.Z)
	e.away = if away.Magnitude > 0.1 then away.Unit else -Vector3.zAxis
	e.shotAt = os.clock()
	for _, x in ipairs(e.fx or {}) do
		x.Enabled = false
	end
	for j, p in ipairs(e.rig.parts) do
		if p.CanQuery then
			p.CanQuery = false
		end
		if e.rig.hit and e.rig.hit[j] then
			p.Parent = nil
		end
	end
	table.insert(shot, e)
end

-- Unknown / already-removed ids are a silent no-op (the shooter gets ok=true AND the WildRemove broadcast).
function WildRenderer.Remove(id, burst: boolean?)
	if id == nil then
		return
	end
	queuedLatest[id] = nil
	local e = entries[id]
	if not e then
		return
	end
	entries[id] = nil
	e.removed = true
	if labelOn == e then
		labelOn = nil
	end
	for _, rec in ipairs(arrows) do
		if rec.e == e then
			rec.e = nil
			rec.bb.Enabled = false
			rec.bb.Adornee = nil
		end
	end
	local model = e.model
	if not model then
		return
	end
	if burst then
		local ok, pivot = pcall(function()
			return model:GetPivot()
		end)
		if ok then
			local sp = Config.Species[e.s]
			Effects.Burst(pivot.Position + Vector3.new(0, 3, 0), sp and sp.color or nil, 1.2, 1)
		end
		if e.mg and e.rig.restPos and model.Parent == WildRenderer.GetFolder() then
			takeHit(e)
			return
		end
		-- (block monsters) quick squash-pop before vanishing
		task.spawn(function()
			pcall(function()
				local s0 = model:GetScale()
				for i = 1, 5 do
					if not model.Parent then
						break
					end
					model:ScaleTo(math.max(0.05, s0 * (1 - i * 0.18)))
					task.wait()
				end
			end)
			model:Destroy()
		end)
	else
		model:Destroy()
	end
end

----------------------------------------------------------------------------
-- per-frame update
----------------------------------------------------------------------------
-- v7 lazy building, nearest row first: up to BUILDS_PER_FRAME / BUILD_TIME per frame for rows within BUILD_DIST of the
-- camera; when those are done one more every EARLY_EVERY s from the rows beyond (hidden until needed). Stale entries
-- (superseded / removed) are dropped. When nothing is left to do the queue is rescanned every QUEUE_SCAN_EVERY s.
local nextEarly = 0
local function processQueue()
	if #queue == 0 then
		return
	end
	local clock = os.clock()
	if clock < nextQueueScan then
		return
	end
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position or Vector3.zero
	local keep = table.create(#queue)
	local cand = {}
	local early, earlyD = nil, math.huge
	local maxB = unlockedBiomes() + EARLY_BIOMES
	for _, d in ipairs(queue) do
		if queuedLatest[d.id] == d then
			local ok, rz = pcall(WildPath.Row, d)
			local dist = laneDistance(camPos, 0, if ok and type(rz) == "number" then rz else camPos.Z)
			if dist <= BUILD_DIST then
				table.insert(cand, { d = d, dist = dist })
			elseif dist < earlyD and d.b <= maxB then
				early, earlyD = d, dist
			end
			table.insert(keep, d)
		end
	end
	local isEarly = #cand == 0
	if isEarly then
		if not early or clock < nextEarly then
			queue = keep
			nextQueueScan = if early then nextEarly else clock + QUEUE_SCAN_EVERY
			return
		end
		nextEarly = clock + EARLY_EVERY
		cand[1] = { d = early, dist = earlyD }
	elseif #cand > 1 then
		table.sort(cand, function(x, y)
			return x.dist < y.dist
		end)
	end
	local done = {}
	for i = 1, math.min(BUILDS_PER_FRAME, #cand) do
		if i > 1 and os.clock() - clock > BUILD_TIME then
			break
		end
		local d = cand[i].d
		done[d] = true
		queuedLatest[d.id] = nil
		local ok, err = pcall(buildEntry, d, isEarly)
		if not ok then
			warn("[WildRenderer] build failed:", err)
		end
	end
	-- rebuild the waiting list (buildEntry never enqueues, so nothing is lost)
	local rest = table.create(#keep)
	for _, d in ipairs(keep) do
		if not done[d] then
			table.insert(rest, d)
		end
	end
	queue = rest
end

local TWO_PI = math.pi * 2
local bulkParts: { BasePart } = {}
local bulkCFs: { CFrame } = {}

-- the camera of this update
local vCF, vFov = CFrame.identity, 0
local vStill = false -- it has not moved since the last look
local vPos, vLook, vRight, vUp = Vector3.zero, Vector3.zAxis, Vector3.xAxis, Vector3.yAxis
local vTanV, vTanH, vSecV, vSecH, vStep = 0.7, 1.2, 1.2, 1.6, 0
local function setView(): boolean
	local cam = workspace.CurrentCamera
	if not cam then
		return false
	end
	vStill = cam.CFrame == vCF and cam.FieldOfView == vFov
	vCF, vFov = cam.CFrame, cam.FieldOfView
	vPos, vLook, vRight, vUp = vCF.Position, vCF.LookVector, vCF.RightVector, vCF.UpVector
	local vp = cam.ViewportSize
	vTanV = math.tan(math.rad(vFov) / 2)
	vTanH = vTanV * vp.X / math.max(vp.Y, 1)
	vSecV, vSecH = math.sqrt(1 + vTanV * vTanV), math.sqrt(1 + vTanH * vTanH)
	vStep = 2 * vTanV / math.max(vp.Y, 800) * STEP_PX / WALK_SPEED -- seconds a wild 1 stud away may wait
	return true
end

-- is any part of the wild (or its shadow) on screen? Second result: could the ray through the screen centre touch it?
local function onScreen(e): (boolean, boolean)
	local rel = e.pos + Vector3.new(0, (e.h or 7) / 2, 0) - vPos
	local r = e.reach + VIEW_PAD
	local ahead = rel:Dot(vLook)
	if ahead < -r then
		return false, false
	end
	local a = math.max(ahead, 0)
	local x, y = math.abs(rel:Dot(vRight)), math.abs(rel:Dot(vUp))
	if x > a * vTanH + r * vSecH or y > a * vTanV + r * vSecV then
		return false, false
	end
	local near = e.reach + 1 + 0.005 * a
	return true, x * x + y * y <= near * near
end

local stats = { updates = 0, posed = 0, seen = 0, ms = 0 }

-- move one wild to where it is now. seen = on screen (else only its state is kept up to date)
local function updateOne(e, now: number, clock: number, dt: number, seen: boolean, aimed: boolean)
	stats.updates += 1
	-- v9: path time since THIS wild was last updated (LOD skips frames), so turn rate / gait blend follow the
	-- same clock as WildPath (a turn always finishes during the wait in the tunnel)
	local dtE = math.clamp(if e.lastNow then now - e.lastNow else dt, 0, 0.5)
	e.lastNow = now
	local pos, dir, moving, walked = WildPath.At(e, now)
	e.pos, e.moving, e.walked = pos, moving, walked
	local rel = pos - vPos
	local dist = rel.Magnitude
	local far = laneDistance(vPos, pos.X, pos.Z) > CULL_DIST
	local want = yawOf(dir.X, dir.Z)
	if e.wake > 0 then
		-- it slept in the tunnel: it has turned round, and its walk has been fading in since it set off
		e.wake = 0
		e.yaw = want
		e.amp = if moving then 1 - math.exp(-e.wakeWalk * 10) else 0
	elseif far or not seen then
		e.yaw = want
		e.amp = if moving then 1 else 0
	else
		-- turn toward the travel direction at a capped rate, always the SHORT way (<= 180 deg). The turn
		-- only happens while waiting deep inside a tunnel (WildPath flips the facing there); a full 180
		-- goes through yaw +-pi (facing +Z) so its direction is stable from frame to frame.
		local d = (want - e.yaw + math.pi) % TWO_PI - math.pi
		if math.abs(d) > math.pi - 0.05 then
			d = if e.yaw < 0 then -math.abs(d) else math.abs(d)
		end
		local maxTurn = TURN_SPEED * dtE
		local y = e.yaw + math.clamp(d, -maxTurn, maxTurn)
		e.yaw = (y + math.pi) % TWO_PI - math.pi
		e.amp += ((moving and 1 or 0) - e.amp) * (1 - math.exp(-dtE * 10))
	end

	local parked = isParked(pos, e.half)
	if parked then
		if not e.parked then
			e.parked = true
			e.model.Parent = parkFolder
		end
		-- hidden: nothing to write (the full pose is written right before it comes out again) and nothing to do until
		-- then. Looked at again after 2 s at the latest, in case the server clock was corrected.
		local wake, walk = WildPath.HiddenUntil(e, now)
		e.wake = if wake then math.min(wake, now + 2) else 0
		e.wakeWalk = if wake and wake <= now + 2 then walk else 0
		e.slept = now
		return
	end
	if not seen and not e.parked and (pos - e.drawn).Magnitude < DRIFT and math.abs((want - e.drawnYaw + math.pi) % TWO_PI - math.pi) < DRIFT_YAW then
		e.stale = true -- off screen: catchUp poses it when the camera turns to it
		return
	end

	-- model frame: feet centre, yaw only (the model never pitches / rolls; head = -Z = LookVector)
	local P = CFrame.new(pos) * CFrame.Angles(0, e.yaw, 0)
	local idle = 1 - e.amp
	-- stride: only when near, in front of the camera, out in the lane and big enough on screen; otherwise
	-- the rest pose (every part is still placed exactly, nothing is left mid-stride)
	local animate = false
	local screenFrac = 0
	if seen and rel:Dot(vLook) > 0 then
		screenFrac = (e.h or 7) / (2 * dist * vTanV + 1e-3)
		animate = not far and screenFrac > 0.012 and math.abs(pos.X) - (e.half or 3) < LANE_HALF
	end
	local lift, phase, A, h = 0, 0, 0, 0
	local tilt: CFrame?, sy = nil, 1
	if e.mg then
		if animate then
			lift, tilt, sy = drawPose(e, walked, clock, screenFrac >= MESH_SQUASH_SCREEN)
		end
	elseif animate then
		local g = e.gait
		if #e.legs > 0 and g then
			if e.amp > 0.01 then
				phase = walked * g.k
				A = g.swing * e.amp
				h = g.footLift * e.amp
				-- the body rides on the lowest (planted) foot: exact floor contact + natural walking bob
				lift = g.restMin - legsLowest(e.legs, phase, A, h)
				tilt = CFrame.Angles(-0.04 * e.amp, 0.06 * math.sin(phase + 0.8) * e.amp, 0.04 * math.sin(phase) * e.amp) -- shoulders against hips
			end
		elseif e.body then
			-- floating monsters: a gentle hover bob while moving, breathing while waiting
			lift = math.sin(walked * 0.9) * HOVER_BOB * e.amp
				+ (math.sin(clock * 2.2 + e.off) * 0.5 + 0.5) * 0.12 * idle
		end
	end

	local hop = 0
	if e.flinchAt and animate then
		local f = (clock - e.flinchAt) / FLINCH_T
		if f < 1 then
			hop = math.sin(f * math.pi) * FLINCH_H * e.flinchAmt -- only ever up: feet never go into the floor
		elseif not e.mg then
			e.flinchAt = nil
		end
	end
	if not e.mg then
		lift += hop
	elseif e.rig.hits then
		if aimed then
			local l, t, y = 0, nil :: CFrame?, 1
			if animate then
				e.half2 = screenFrac < 3 * MESH_SQUASH_SCREEN
				l, t, y = meshPose(e, walked, clock, screenFrac >= MESH_SQUASH_SCREEN)
				if Footfall and seen and e.motion then
					Footfall.Step(e, e.motion, walked, 0, P.Position, e.motion.h, dist)
				end
			end
			if e.parked then
				hitBody(e, P, l + hop, t, y, nil, nil)
			else
				hitBody(e, P, l + hop, t, y, bulkParts, bulkCFs)
			end
		elseif e.hitOn then
			hitBody(e, nil, 0, nil, 1, nil, nil)
		end
	end

	if seen then
		-- cheaper when small on screen; two limits each, so nothing flickers on the border
		if e.farRig then
			local low = screenFrac < (if e.low then FAR_OFF else FAR_ON)
			if low ~= e.low then
				e.low = low
				e.showFar(e.farRig, low)
			end
		end
		local shadow = dist < (if e.shadow then SHADOW_OFF else SHADOW_ON)
		if shadow ~= e.shadow then
			e.shadow = shadow
			for _, j in ipairs(e.casters) do
				e.rig.parts[j].CastShadow = shadow
			end
		end
		local fx = dist < (if e.fxOn then FX_OFF else FX_ON)
		if e.fx and fx ~= e.fxOn then
			e.fxOn = fx
			for _, x in ipairs(e.fx) do
				x.Enabled = fx
			end
		end
	end

	stats.posed += 1
	e.drawn, e.drawnYaw = pos, e.yaw
	e.stale = not seen
	if e.mg then
		meshSizes(e, sy)
	end
	if e.parked then
		-- un-parking: place every part first (directly, the model is outside the workspace), then show it
		poseRig(e, P, lift, phase, A, h, nil, nil, tilt, sy)
		e.parked = false
		e.model.Parent = WildRenderer.GetFolder()
	else
		poseRig(e, P, lift, phase, A, h, bulkParts, bulkCFs, tilt, sy)
	end
end

local function flush()
	if #bulkParts > 0 then
		workspace:BulkMoveTo(bulkParts, bulkCFs, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(bulkParts)
		table.clear(bulkCFs)
	end
end

-- the ones that were just shot: squashed by the blow, thrown back and up, turned over, gone
local function updateShot(clock: number)
	for i = #shot, 1, -1 do
		local e = shot[i]
		local t = clock - e.shotAt
		if t >= Motion.HIT_T or t < 0 or not e.model.Parent then
			table.remove(shot, i)
			e.model:Destroy()
			continue
		end
		local h = e.mg.h
		local up, back, tip, sy, k = Motion.Hit(h, t)
		local to = CFrame.Angles(0, yawOf(e.away.X, e.away.Z), 0) -- turns over away from the shooter, about its middle
		local mid = Vector3.new(0, h * 0.5, 0)
		local T = CFrame.new(e.drawn + e.away * back + Vector3.new(0, up, 0) + mid) * to * CFrame.Angles(-tip, 0, 0) * to:Inverse() * CFrame.new(-mid) * CFrame.Angles(0, e.drawnYaw, 0)
		if e.bones and not e.low then -- its limbs fly; a mesh with bones keeps its size
			sy, k = 1, 1
			Rig.Flail(e.bones, e.motion, clock * 1.3, 1)
		end
		local sxz = 1 / math.sqrt(sy)
		local sq = Vector3.new(sxz, sy, sxz) * math.max(k, 0.02)
		local rig = e.rig
		local s2, y2 = 1 / sy, sy * sy
		for j, p in ipairs(rig.parts) do
			if rig.bone[j] == -1 and not (rig.hit and rig.hit[j]) and (e.low or not (rig.far and rig.far[j])) then
				local r = rig.ry2[j]
				p.Size = rig.size0[j] * math.max(k, 0.02) * Vector3.new(math.sqrt((1 - r.X) * s2 + r.X * y2), math.sqrt((1 - r.Y) * s2 + r.Y * y2), math.sqrt((1 - r.Z) * s2 + r.Z * y2))
				table.insert(bulkParts, p)
				table.insert(bulkCFs, T * CFrame.new(mid + (rig.restPos[j] - mid) * sq) * rig.restRot[j])
			end
		end
	end
end

local lastCamZ: number? = nil
local function updateWilds(dt: number)
	boneFrame += 1
	if not setView() then
		return
	end
	local now = workspace:GetServerTimeNow()
	local clock = os.clock()
	-- gliding down the lane: show the built ones a little further ahead
	local glide = if lastCamZ and dt > 0 then math.abs(vPos.Z - lastCamZ) / dt else 0
	lastCamZ = vPos.Z
	local showDist = BUILD_DIST + math.min(300, glide * 0.4)
	stats.updates, stats.posed, stats.seen = 0, 0, 0

	for _, e in pairs(entries) do
		if e.removed or not e.model or not e.model.Parent then
			continue
		end
		if e.hidden then
			local d = laneDistance(vPos, 0, e.pos.Z)
			if d > showDist then
				if d > EARLY_DIST then
					continue
				end
				e.pos = WildPath.At(e, now)
				if not isParked(e.pos, e.half) and onScreen(e) then
					continue
				end
			end
			e.hidden = false
		elseif e.parked and now < e.wake and now >= e.slept then
			continue
		elseif vStill and e.stale and now - e.lastNow < OFF_EVERY and now >= e.lastNow then
			continue -- off screen, and still so
		end
		local seen, aimed = onScreen(e)
		if e.hitOn and not aimed then
			hitBody(e, nil, 0, nil, 1, nil, nil)
		end
		if seen then
			stats.seen += 1
		end
		if e.lastNow and not aimed and not e.parked then
			local dist = (e.pos - vPos).Magnitude
			local wait = if seen then math.min(dist * vStep, STEP_MAX) - dt else OFF_EVERY -- (- dt: now, not one frame too late)
			local age = now - e.lastNow
			if age < wait and age >= 0 and not (seen and e.stale) then
				e.stale = not seen
				continue
			end
		end
		updateOne(e, now, clock, dt, seen, aimed)
	end
	updateShot(clock)
	flush()
	stats.ms = (os.clock() - clock) * 1000
end

-- render step, after every camera script: the camera may have turned since the last update. Whatever was off screen
-- and is on screen now gets its pose before this frame is drawn.
local function catchUp()
	local cam = workspace.CurrentCamera
	if not cam or (cam.CFrame == vCF and cam.FieldOfView == vFov) or not setView() then
		return
	end
	local now, clock = workspace:GetServerTimeNow(), os.clock()
	for _, e in pairs(entries) do
		if e.stale and not e.removed and not e.parked then
			local seen, aimed = onScreen(e)
			if seen then
				updateOne(e, now, clock, 0, true, aimed)
			end
		end
	end
	flush()
end
WildRenderer._CatchUp = catchUp -- (headless tests)

-- for the performance readout and the tests
function WildRenderer.Stats()
	local out = { total = 0, waiting = #queue, early = 0, tunnel = 0, low = 0, seen = stats.seen, updates = stats.updates, posed = stats.posed, ms = stats.ms }
	for _, e in pairs(entries) do
		out.total += 1
		if e.hidden then
			out.early += 1
		elseif e.parked then
			out.tunnel += 1
		elseif e.low then
			out.low += 1
		end
	end
	return out
end

local function addRainbow(inst: Instance)
	if inst:IsA("BasePart") or inst:IsA("SurfaceAppearance") then -- (mesh monsters: the tint of their texture)
		local off = inst:GetAttribute("HueOffset")
		rainbow[inst] = (type(off) == "number") and off or rng:NextNumber()
	end
end

local RAINBOW_EVERY = 1 / 15 -- the hue moves 1.7 % per step
local nextRainbow = 0
local function updateRainbow()
	local t = os.clock()
	if t < nextRainbow or next(rainbow) == nil then
		return
	end
	nextRainbow = t + RAINBOW_EVERY
	for part, off in pairs(rainbow) do
		if part:IsDescendantOf(workspace) then
			-- a tint multiplies the texture: keep it lighter so the studs and the face stay readable
			(part :: any).Color = Color3.fromHSV((t * 0.25 + off) % 1, if part:IsA("BasePart") then 0.85 else 0.55, 1)
		end
	end
end

-- ModeController tells us the mode ("base"/"snipe"/"train"): crosshair labels + MAX RANGE only while sniping.
function WildRenderer.SetMode(m: string)
	curMode = m
	pcall(updateRangeMarker)
end

-- v21 (read only, Client/Tutorial): the wild to aim at = the one that needs the smallest turn of the scope among those the
-- player can catch and see (not in a tunnel, not hidden). `keep` = the last answer: it stays while it is still good.
function WildRenderer.TutorialTarget(keep: any): any
	local cam = workspace.CurrentCamera
	if not cam then
		return nil
	end
	local cf, maxB = cam.CFrame, unlockedBiomes()
	local function good(e): boolean
		return not e.removed and not e.hidden and e.model ~= nil and e.model.Parent ~= nil and e.b <= maxB and math.abs(e.pos.X) < LANE_HALF - 3
			and e.pos.Z < cf.Position.Z - 8
	end
	if keep and good(keep) then
		return keep
	end
	local best, bestD = nil, math.huge
	for _, e in pairs(entries) do
		if good(e) then
			local rel = e.pos + Vector3.new(0, (e.h or 7) * 0.5, 0) - cf.Position
			-- the turn, and a little for the distance; one that is about to walk into its tunnel counts for less
			local d = math.acos(math.clamp(rel.Unit:Dot(cf.LookVector), -1, 1)) + rel.Magnitude / 400 + math.abs(e.pos.X) / LANE_HALF * 0.15
			if d < bestD then
				best, bestD = e, d
			end
		end
	end
	return best
end

-- Tutorial: small yellow down-arrows over the nearest few reachable wilds while sniping.
function WildRenderer.SetTutorialArrows(on: boolean)
	tutorialOn = on == true
end

function WildRenderer.Init()
	if started then
		return
	end
	started = true
	WildRenderer.GetFolder()

	Store.Changed:Connect(function()
		local ok, err = pcall(updateRangeMarker)
		if not ok then
			warn("[WildRenderer] range marker error:", err)
		end
	end)
	pcall(updateRangeMarker)

	-- warm the builder require off the main init path
	task.spawn(getBuilder)

	Net.Get("WildSpawn").OnClientEvent:Connect(function(payload)
		local ok, err = pcall(onSpawn, payload)
		if not ok then
			warn("[WildRenderer] WildSpawn error:", err)
		end
	end)
	-- someone (anyone on the server) captured it: pop it with a small burst if we can see it
	Net.Get("WildRemove").OnClientEvent:Connect(function(payload)
		pcall(function()
			local ids = if type(payload) == "table" then payload else { payload }
			for _, id in ipairs(ids) do
				local e = entries[id]
				if e and not e.removed then
					WildRenderer.Remove(id, not e.parked and isVisible(e.pos + Vector3.new(0, 2, 0)))
				else
					-- not built yet (still queued): cancel the pending build so no ghost appears later
					WildRenderer.Remove(id, false)
				end
			end
		end)
	end)

	for _, inst in ipairs(CollectionService:GetTagged("Rainbow")) do
		addRainbow(inst)
	end
	CollectionService:GetInstanceAddedSignal("Rainbow"):Connect(addRainbow)
	CollectionService:GetInstanceRemovedSignal("Rainbow"):Connect(function(inst)
		rainbow[inst] = nil
	end)

	pcall(function()
		RunService:BindToRenderStep("SFMWildCatchUp", Enum.RenderPriority.Camera.Value + 6, function()
			pcall(catchUp)
		end)
	end)
	RunService.Heartbeat:Connect(function(dt)
		local ok, err = pcall(function()
			processQueue()
			updateWilds(dt)
			updateLabels(dt)
			bounceArrows()
			updateRainbow()
		end)
		if not ok then
			local now = os.clock()
			if now - lastWarn > 5 then
				lastWarn = now
				warn("[WildRenderer] update error:", err)
			end
		end
	end)
end

return WildRenderer
