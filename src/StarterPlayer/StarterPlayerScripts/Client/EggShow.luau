-- Snipe for Monsters :: EggShow — the in-world egg "plop" + hatch scene used by Cinematic.luau (client only).
--
-- POOP (stage "egg"): a monster stand-in (the caught species after a shot, or a "mother" from the egg's biome
-- walking in from the side for egg rewards) faces the camera, wiggles, squats (squash), pops (stretch), turns its
-- back to the camera, hops and -- PLOP -- a voxel egg pops out from behind it with a cartoon smoke ring and a few
-- LEGO bits; the egg bounces twice toward the camera and settles; the monster does a happy hop, turns back and
-- poofs away. A small glowing rarity-coloured pedestal then rises under the egg.
-- HATCH: anticipation wobble growing in strength / frequency, 3 crack stages (stage "crack1".."crack3": dark voxel
-- crack lines + flying chips + rotating Neon light spokes leaking out), camera push-in + shake, a final rumble,
-- then stage "hatch": flash, the egg bursts into its LEGO bricks (gravity + fade), shockwave ring, confetti
-- (Rare+). Stage "reveal": the monster pops up spinning 360 deg with a scale overshoot and lands on the pedestal.
-- Intensity scales with rarity (Intensity 0..3).
--
-- Pure scene module: no services, no requires. Every pose is a function of absolute time (os.clock() in the
-- game), so a frame can be rendered for any time t. Models are built by the caller (MonsterBuilder) and handed in.
-- All parts live in opts.folder (Anchored, CanCollide / CanQuery / CanTouch false) and are removed by :Destroy().
--
-- NEST (v14, mode "nest"): a bought egg opened in the pen: no monster and no pedestal, the egg already stands on its
-- nest (opts.nestH high), turns to the camera and goes straight to the cracks.
-- API: EggShow.new(opts) -> show; show:Step(now); show:Camera(now) -> (goal CFrame, fov, shake CFrame);
--      show:Settle(now) (skip to the settled egg); show:Crack(n, now); show:Hatch(now); show:Reveal(model, now);
--      show:Destroy(). EggShow.PoopTotal(mode), EggShow.PoopLeft(), EggShow.HatchTiming(rarity),
--      EggShow.Intensity(rarity), EggShow.Current (the live show; UI/Dice reads PoopLeft from it).
local EggShow = {}
EggShow.__index = EggShow
EggShow.Current = nil :: any

local UP = Vector3.new(0, 1, 0)
local TAU = math.pi * 2

-- poop timeline (seconds)
local DROP_T, WALK_T = 0.3, 0.5 -- intro: stand-in drops out of the vortex | mother walks in from the side
local WIGGLE_T, SQUAT_T, POP_T, TURN_T, HOP_T = 0.36, 0.22, 0.1, 0.2, 0.24
local ARC_T = { 0.28, 0.2, 0.14 } -- egg flight + 2 bounces
local ARC_H = { 1.5, 0.7, 0.28 } -- arc heights (studs * scale)
local ARC_F = { 0.55, 0.85, 1 } -- landing points along rear -> centre
local ARC_S = { 0.35, 0.62, 0.86, 1 } -- egg scale at the start of each arc / after the last one
local ARC_SUM = ARC_T[1] + ARC_T[2] + ARC_T[3]
local PED_T = 0.22 -- pedestal rise
local NEST_T = 0.75 -- nest mode: the camera glides in, the egg turns to it
local HAPPY_AT, HAPPY_T, BACK_T, SCRUNCH_T = 0.06, 0.26, 0.2, 0.06 -- after the plop
local REVEAL_AIR = 0.55

local CRACK_DARK = Color3.fromRGB(30, 22, 40)
local SMOKE = Color3.fromRGB(246, 246, 250)
local CONFETTI = { "ff4d5e", "ffe066", "72e86d", "63c8ff", "c58bff", "ff9de2", "ffffff" }

----------------------------------------------------------------------------
-- timing API (shared with UI/Dice)
----------------------------------------------------------------------------
function EggShow.Intensity(rarity: number?): number
	local r = tonumber(rarity) or 1
	if r <= 2 then
		return 0
	elseif r <= 4 then
		return 1
	elseif r <= 6 then
		return 2
	end
	return 3
end

-- seconds between the cracks, and from the last crack to the burst
function EggShow.HatchTiming(rarity: number?): (number, number)
	local I = EggShow.Intensity(rarity)
	return ({ 0.5, 0.52, 0.56, 0.62 })[I + 1], ({ 0.35, 0.4, 0.48, 0.6 })[I + 1]
end

function EggShow.PoopTotal(mode: string?): number
	if mode == "nest" then
		return NEST_T
	end
	local intro = if mode == "walk" then WALK_T else DROP_T
	return intro + WIGGLE_T + SQUAT_T + POP_T + TURN_T + HOP_T + ARC_SUM + PED_T
end

-- seconds until the live show's egg has settled on its pedestal (0 when there is none / already settled)
function EggShow.PoopLeft(): number
	local s = EggShow.Current
	if type(s) ~= "table" or s.dead or s.settled then
		return 0
	end
	return math.max(0, s.t0 + s.poopTotal - os.clock())
end

----------------------------------------------------------------------------
-- math helpers
----------------------------------------------------------------------------
local function clamp01(x: number): number
	return if x < 0 then 0 elseif x > 1 then 1 else x
end
local function outQuad(u: number): number
	return 1 - (1 - u) * (1 - u)
end
local function inOut(u: number): number
	return u * u * (3 - 2 * u)
end
local function outCubic(u: number): number
	return 1 - (1 - u) ^ 3
end
local function outBack(u: number): number
	local c1 = 1.70158
	return 1 + (c1 + 1) * (u - 1) ^ 3 + c1 * (u - 1) ^ 2
end
-- damped cosine "boing" (squash amount) a seconds after an impact
local function boing(a: number, amp: number, tau: number, w: number): number
	if a < 0 then
		return 0
	end
	return amp * math.exp(-a / tau) * math.cos(w * a)
end
local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	if f.Magnitude < 1e-3 then
		return Vector3.new(0, 0, -1)
	end
	return f.Unit
end
-- rotate a vector about world Y (same as CFrame.Angles(0, a, 0) * v)
local function rotY(v: Vector3, a: number): Vector3
	local c, s = math.cos(a), math.sin(a)
	return Vector3.new(v.X * c + v.Z * s, v.Y, -v.X * s + v.Z * c)
end
local function squash(q: number, k: number?): Vector3
	local u = k or 1
	return Vector3.new(u * (1 + q * 0.8), u * (1 - q), u * (1 + q * 0.8))
end
-- analytic projectile with up to 3 floor bounces (deterministic for any t)
local function ballistic(p0: Vector3, v0: Vector3, t: number, g: number, floorY: number, rest: number): Vector3
	local px, py, pz = p0.X, math.max(p0.Y, floorY), p0.Z
	local vx, vy, vz = v0.X, v0.Y, v0.Z
	for _ = 1, 4 do
		local c = py - floorY
		local th = (vy + math.sqrt(math.max(0, vy * vy + 2 * g * c))) / g
		if t <= th then
			return Vector3.new(px + vx * t, py + vy * t - 0.5 * g * t * t, pz + vz * t)
		end
		px += vx * th
		pz += vz * th
		py = floorY
		vy = -(vy - g * th) * rest
		vx *= 0.55
		vz *= 0.55
		t -= th
		if vy < 1.2 then
			-- resting: slide a little, then stop
			local s = math.min(t, 0.15)
			return Vector3.new(px + vx * s, floorY, pz + vz * s)
		end
	end
	return Vector3.new(px, floorY, pz)
end

----------------------------------------------------------------------------
-- parts + rigs
----------------------------------------------------------------------------
local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }

local function moveParts(parts: { BasePart }, cfs: { CFrame })
	if #parts == 0 then
		return
	end
	local ok = pcall(function()
		(workspace :: any):BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end)
	if not ok then
		for i, p in ipairs(parts) do
			p.CFrame = cfs[i]
		end
	end
end

-- Anchor every part, drop the joints (welds would drag parts along) and remember each part relative to the
-- model pivot so the model can be posed with a non-uniform squash-and-stretch scale.
local function makeRig(model: Model)
	local pivot = model:GetPivot()
	local rig = {
		model = model,
		parts = {},
		rels = {},
		sizes = {},
		S = Vector3.new(1, 1, 1),
		lo = Vector3.new(-1, 0, -1),
		hi = Vector3.new(1, 2, 1),
	}
	local joints = {}
	local lo, hi = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local p = d :: BasePart
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			local r = pivot:ToObjectSpace(p.CFrame)
			table.insert(rig.parts, p)
			table.insert(rig.rels, r)
			table.insert(rig.sizes, p.Size)
			if p.Transparency < 0.99 then
				local X, Y, Z = r.RightVector, r.UpVector, -r.LookVector
				local h = p.Size * 0.5
				local e = Vector3.new(
					math.abs(X.X) * h.X + math.abs(Y.X) * h.Y + math.abs(Z.X) * h.Z,
					math.abs(X.Y) * h.X + math.abs(Y.Y) * h.Y + math.abs(Z.Y) * h.Z,
					math.abs(X.Z) * h.X + math.abs(Y.Z) * h.Y + math.abs(Z.Z) * h.Z
				)
				local c = r.Position
				lo = Vector3.new(math.min(lo.X, c.X - e.X), math.min(lo.Y, c.Y - e.Y), math.min(lo.Z, c.Z - e.Z))
				hi = Vector3.new(math.max(hi.X, c.X + e.X), math.max(hi.Y, c.Y + e.Y), math.max(hi.Z, c.Z + e.Z))
			end
		elseif d:IsA("JointInstance") or d:IsA("WeldConstraint") then
			table.insert(joints, d)
		end
	end
	for _, j in ipairs(joints) do
		j:Destroy()
	end
	if lo.X <= hi.X then
		rig.lo, rig.hi = lo, hi
	end
	return rig
end

-- shift the rig so its lowest visible point sits on the pivot plane (always for the egg; for monsters only when
-- something hangs below the feet, so floating monsters keep floating)
local function groundRig(rig, always: boolean)
	local dy = rig.lo.Y
	if (always or dy < -0.05) and math.abs(dy) > 1e-3 then
		local shift = CFrame.new(0, -dy, 0)
		for i, r in ipairs(rig.rels) do
			rig.rels[i] = shift * r
		end
		rig.lo = rig.lo - Vector3.new(0, dy, 0)
		rig.hi = rig.hi - Vector3.new(0, dy, 0)
	end
end

local function addToRig(rig, part: BasePart, rel: CFrame)
	table.insert(rig.parts, part)
	table.insert(rig.rels, rel)
	table.insert(rig.sizes, part.Size)
end

-- pose: pivot frame cf, scale S in model axes (X side, Y up, Z depth) about the pivot
local function poseRig(rig, cf: CFrame, S: Vector3)
	local resize = math.abs(S.X - rig.S.X) + math.abs(S.Y - rig.S.Y) + math.abs(S.Z - rig.S.Z) > 1e-4
	local cfs = table.create(#rig.parts)
	for i, p in ipairs(rig.parts) do
		local r: CFrame = rig.rels[i]
		local pos = r.Position
		local X, Y, Z = r.RightVector, r.UpVector, -r.LookVector
		cfs[i] = cf * CFrame.fromMatrix(Vector3.new(pos.X * S.X, pos.Y * S.Y, pos.Z * S.Z), X, Y, Z)
		if resize then
			local sz: Vector3 = rig.sizes[i]
			p.Size = Vector3.new(
				math.max(0.02, sz.X * (X.X * X.X * S.X + X.Y * X.Y * S.Y + X.Z * X.Z * S.Z)),
				math.max(0.02, sz.Y * (Y.X * Y.X * S.X + Y.Y * Y.Y * S.Y + Y.Z * Y.Z * S.Z)),
				math.max(0.02, sz.Z * (Z.X * Z.X * S.X + Z.Y * Z.Y * S.Y + Z.Z * Z.Z * S.Z))
			)
		end
	end
	rig.S = S
	moveParts(rig.parts, cfs)
end

function EggShow:_part(name: string, size: Vector3, cf: CFrame, color: Color3, material: any?, transparency: number?, studs: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Transparency = transparency or 0
	for _, f in ipairs(FACES) do
		(p :: any)[f] = if studs then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
	end
	p.Parent = self.folder
	return p
end

----------------------------------------------------------------------------
-- construction
----------------------------------------------------------------------------
-- opts: folder, now, center (ground point), toCam (horizontal dir toward the camera side), scale, rarity,
--       config (Config: Rarities), monster (Model?, built + scaled, feet pivot facing -Z), egg (Model, bottom pivot),
--       mode "drop" | "walk", sound(name, pitch?, vol?), flash(pos, dia, color?), burst(pos, color?, scale?), seed
function EggShow.new(o: any)
	local self = setmetatable({}, EggShow)
	self.folder = o.folder
	self.sound = o.sound or function() end
	self.flash = o.flash or function() end
	self.burst = o.burst or function() end
	self.cfg = o.config
	self.rng = Random.new(tonumber(o.seed) or math.floor((os.clock() * 1000) % 1e6))
	self.center = o.center :: Vector3
	self.toCam = flat(o.toCam or Vector3.new(0, 0, 1))
	self.side = self.toCam:Cross(UP).Unit
	self.sc = math.max(0.3, tonumber(o.scale) or 1)
	self.rarity = tonumber(o.rarity) or 1
	self.I = EggShow.Intensity(self.rarity)
	self.gap, self.final = EggShow.HatchTiming(self.rarity)
	self.mode = if o.mode == "walk" or o.mode == "nest" then o.mode else "drop"
	self.nest = self.mode == "nest"
	self.yaw0 = tonumber(o.yaw0) or 0 -- nest: starting yaw of the egg relative to the camera direction
	local now = tonumber(o.now) or os.clock()
	self.t0 = now
	self.intro = if self.mode == "walk" then WALK_T else DROP_T
	self.poopTotal = EggShow.PoopTotal(self.mode)
	local a0 = now + self.intro
	self.a0 = a0
	self.squatAt = a0 + WIGGLE_T
	self.popAt = self.squatAt + SQUAT_T
	self.turnAt = self.popAt + POP_T
	self.hopAt = self.turnAt + TURN_T
	self.plopAt = self.hopAt + HOP_T
	self.settleAt = self.plopAt + ARC_SUM
	if self.nest then
		self.settleAt = now + NEST_T - PED_T
		self.plopAt = self.settleAt - ARC_SUM
	end
	self.poofAt = self.plopAt + HAPPY_AT + HAPPY_T + BACK_T + SCRUNCH_T
	self.events = {}
	self.debris = {}
	self.puffs = {}
	self.rings = {}
	self.cracks = {} -- [n] = { parts }
	self.crackAt = {}
	self.crackBlocks = {} -- { part, local pos (unscaled egg space), dir }
	self.spokes = {}
	self.dead = false
	self.settled = false
	self.pedH = if self.nest then (tonumber(o.nestH) or 0.5) else 1.0 * self.sc
	self.ped = nil

	local sc = self.sc
	-- egg (hidden until the plop)
	local egg = o.egg :: Model
	self.egg = makeRig(egg)
	groundRig(self.egg, true)
	egg.Parent = nil
	self.eggH = math.max(1, self.egg.hi.Y)
	self.eggR = math.max(0.6, self.egg.hi.X, self.egg.hi.Z, -self.egg.lo.X, -self.egg.lo.Z)
	self.shells = {}
	self.eggColors = {}
	for i, p in ipairs(self.egg.parts) do
		local r: CFrame = self.egg.rels[i]
		if p.Transparency < 0.99 or p:GetAttribute("ShellProxy") then -- (proxy: hidden layers of an egg mesh)
			table.insert(self.eggColors, p.Color)
			if math.abs(r.Position.X) < 0.3 * sc and math.abs(r.Position.Z) < 0.3 * sc and math.max(p.Size.X, p.Size.Z) > 0.9 * sc then
				table.insert(self.shells, i)
			end
		end
	end
	if #self.eggColors == 0 then
		self.eggColors = { Color3.new(1, 1, 1) }
	end

	-- monster stand-in
	local Hm, backZ = 5 * sc, 1.5 * sc
	if o.monster then
		local m = o.monster :: Model
		m.Parent = self.folder
		self.mon = makeRig(m)
		groundRig(self.mon, false)
		Hm = math.max(1, self.mon.hi.Y)
		backZ = math.max(0.5, self.mon.hi.Z)
	end
	self.Hm = Hm
	local c = self.center
	-- the monster stands behind the egg spot, shifted toward the side the poop camera looks from, so the egg
	-- flying / bouncing toward the camera does not hide it
	local D = backZ + 3.4 * sc + self.eggR * 0.5
	local camSide = if rotY(self.toCam, math.rad(22)):Dot(self.side) >= 0 then 1 else -1
	self.M = c - self.toCam * D + self.side * (camSide * 0.45 * D)
	self.R = self.M + self.toCam * (backZ * 0.9) + UP * (Hm * 0.3) -- where the egg pops out
	self.walkFrom = self.M + self.side * ((9 + 2 * sc) * (if self.rng:NextNumber() < 0.5 then -1 else 1))
	do
		local d = flat(self.M - self.walkFrom)
		-- yaw relative to the camera-facing frame (yaw 0 = facing the camera)
		local b = CFrame.lookAt(self.M, self.M + self.toCam)
		local l = b:VectorToObjectSpace(d)
		self.walkYaw = math.atan2(-l.X, -l.Z)
	end
	-- egg path
	local eggStartY = math.max(c.Y, self.R.Y - self.eggH * ARC_S[1] * 0.5)
	local rg = Vector3.new(self.R.X, c.Y, self.R.Z)
	self.path = { Vector3.new(self.R.X, eggStartY, self.R.Z) }
	for k = 1, 3 do
		self.path[k + 1] = rg:Lerp(c, ARC_F[k])
	end

	if self.nest then
		egg.Parent = self.folder
		self:_at(now + NEST_T, function(s)
			s:_onSettled()
		end, true)
	else
		self:_schedule()
	end
	EggShow.Current = self
	self:Step(now)
	return self
end

function EggShow:_at(t: number, fn: (any, number) -> (), keep: boolean?)
	table.insert(self.events, { t = t, fn = fn, keep = keep == true, done = false })
end

function EggShow:_schedule()
	local sc = self.sc
	if self.mode == "drop" then
		self:_at(self.a0, function(s, t)
			s.sound("egg_land")
			s:_dust(s.M + UP * 0.2, 8, 2.4 * sc, t)
		end)
	else
		for k = 1, 4 do
			self:_at(self.t0 + self.intro * k / 4, function(s)
				s.sound("egg_step", 1 + k * 0.04)
			end)
		end
	end
	self:_at(self.a0 + 0.02, function(s)
		s.sound("egg_wiggle")
	end)
	self:_at(self.squatAt, function(s)
		s.sound("egg_strain")
	end)
	self:_at(self.hopAt, function(s)
		s.sound("egg_hop")
	end)
	self:_at(self.plopAt, function(s, t)
		s:_plop(t)
	end) -- skipped on Settle (Settle parents the egg itself, no plop smoke / sound)
	local tl = self.plopAt
	for k = 1, 3 do
		tl += ARC_T[k]
		self:_at(tl, function(s, t)
			s.sound("egg_bounce", 0.95 + k * 0.15, 1.1 - k * 0.22)
			if k == 1 then
				s:_dust(s.path[k + 1] + UP * 0.15, 5, 1.2 * sc, t)
			end
		end)
	end
	self:_at(self.plopAt + HAPPY_AT, function(s)
		s.sound("egg_hop", 1.25)
	end)
	self:_at(self.poofAt, function(s, t)
		s:_poof(t)
	end, true)
	self:_at(self.settleAt, function(s, t)
		s:_buildPedestal(t)
		s.sound("egg_pedestal")
	end, true)
	self:_at(self.settleAt + PED_T, function(s)
		s:_onSettled()
	end, true)
end

----------------------------------------------------------------------------
-- small effects (smoke puffs, bits, rings) — all posed in Step from their spawn time
----------------------------------------------------------------------------
function EggShow:_puff(origin: Vector3, dir: Vector3, dist: number, t0: number, life: number, s0: number, s1: number, color: Color3?)
	local p = self:_part("Puff", Vector3.one * s0, CFrame.new(origin), color or SMOKE, Enum.Material.SmoothPlastic, 0.1)
	local r = self.rng
	table.insert(self.puffs, {
		part = p, o = origin, d = dir, dist = dist, t0 = t0, life = life, s0 = s0, s1 = s1,
		rot = CFrame.Angles(r:NextNumber(0, 6.28), r:NextNumber(0, 6.28), r:NextNumber(0, 6.28)),
		spin = Vector3.new(r:NextNumber(-3, 3), r:NextNumber(-3, 3), r:NextNumber(-3, 3)),
	})
end

function EggShow:_dust(at: Vector3, n: number, dist: number, t0: number)
	local sc = self.sc
	for k = 1, n do
		local a = (k / n) * TAU + self.rng:NextNumber(-0.3, 0.3)
		local d = Vector3.new(math.cos(a), 0.15, math.sin(a))
		self:_puff(at, d.Unit, dist, t0, 0.42, 0.45 * sc, 1.0 * sc, Color3.fromRGB(232, 228, 220))
	end
end

-- ballistic brick / chip / confetti piece
function EggShow:_bit(size: Vector3, cf: CFrame, color: Color3, v0: Vector3, t0: number, life: number, opts: any?)
	local o = opts or {}
	local p = self:_part(o.name or "Bit", size, cf, color, o.material or Enum.Material.Plastic, 0, o.studs ~= false)
	local r = self.rng
	table.insert(self.debris, {
		part = p, p0 = cf.Position, rot = cf - cf.Position, v0 = v0, t0 = t0, life = life, size = size,
		g = o.g or 50, floor = o.floor or self.center.Y, rest = o.rest or 0.35, fade = o.fade or 0.55,
		spin = Vector3.new(r:NextNumber(-9, 9), r:NextNumber(-9, 9), r:NextNumber(-9, 9)) * (o.spinMul or 1),
		flutter = o.flutter, ph = r:NextNumber(0, 6.28),
	})
	return p
end

function EggShow:_ring(y: number, r0: number, r1: number, t0: number, life: number, color: Color3, n: number)
	local parts = {}
	for _ = 1, n do
		table.insert(parts, self:_part("Shockwave", Vector3.new(0.5, 0.3, 0.5), CFrame.new(self.center), color, Enum.Material.Neon, 0.2))
	end
	table.insert(self.rings, { parts = parts, y = y, r0 = r0, r1 = r1, t0 = t0, life = life })
end

function EggShow:_glow(now: number): Color3
	local rar = self.cfg and self.cfg.Rarities and self.cfg.Rarities[self.rarity]
	local c: Color3 = (rar and rar.color) or Color3.new(1, 1, 1)
	if rar and rar.rainbow then
		return Color3.fromHSV((now * 0.35) % 1, 0.7, 1)
	end
	if rar and typeof(rar.color2) == "Color3" then
		return c:Lerp(rar.color2, 0.5 + 0.5 * math.sin(now * 3))
	end
	local _, _, v = c:ToHSV()
	if v < 0.25 then
		return Color3.fromRGB(255, 60, 70) -- Secret (black): glowing red like its eyes
	end
	return c
end

----------------------------------------------------------------------------
-- poop events
----------------------------------------------------------------------------
function EggShow:_plop(t: number)
	local sc = self.sc
	if self.egg and self.egg.model then
		self.egg.model.Parent = self.folder
	end
	self.sound("egg_plop")
	-- cartoon smoke ring in the plane facing the camera + a few puffs toward the camera
	local R = self.R + self.toCam * (0.6 * sc)
	for k = 1, 9 do
		local a = (k / 9) * TAU
		local d = self.side * math.cos(a) + UP * math.sin(a)
		self:_puff(R, d, 2.2 * sc, t, 0.42, 0.55 * sc, 1.05 * sc)
	end
	for _ = 1, 2 do
		local d = (self.toCam + self.side * self.rng:NextNumber(-0.6, 0.6) + UP * self.rng:NextNumber(0, 0.5)).Unit
		self:_puff(R, d, 1.8 * sc, t, 0.4, 0.5 * sc, 1.0 * sc)
	end
	-- a few bouncing LEGO bits in the egg colours
	for _ = 1, 5 do
		local col = self.eggColors[self.rng:NextInteger(1, #self.eggColors)]
		local v = self.toCam * self.rng:NextNumber(2, 5) + self.side * self.rng:NextNumber(-4, 4) + UP * self.rng:NextNumber(6, 10)
		self:_bit(Vector3.new(0.6, 0.36, 0.4) * sc, CFrame.new(R), col, v * math.sqrt(sc), t, 0.95, { rest = 0.45 })
	end
end

function EggShow:_poof(t: number)
	if not self.mon then
		return
	end
	local sc = self.sc
	local p = self.M + UP * (self.Hm * 0.5)
	local k = math.sqrt(self.Hm / 5)
	for _ = 1, 14 do
		local d = Vector3.new(self.rng:NextNumber(-1, 1), self.rng:NextNumber(-0.3, 1), self.rng:NextNumber(-1, 1))
		if d.Magnitude < 0.05 then
			d = UP
		end
		self:_puff(p, d.Unit, self.rng:NextNumber(1.5, 3) * sc * k, t, 0.55, 0.8 * sc * k, 1.8 * sc * k)
	end
	pcall(self.burst, p, Color3.new(1, 1, 1), 0.9 * k)
	self.sound("egg_poof")
	if self.mon.model then
		self.mon.model:Destroy()
	end
	self.mon = nil
end

-- pedestal: two crossed studded stone slabs + a glowing band and a glowing floor ring (rarity colour)
function EggShow:_buildPedestal(t: number)
	if self.ped then
		return
	end
	local sc, h = self.sc, self.pedH
	local Rp = self.eggR + 0.8 * sc
	local w = Rp * 2
	local stone, stoneHi = Color3.fromRGB(78, 82, 98), Color3.fromRGB(116, 121, 140)
	local glow = self:_glow(t)
	local ped = { parts = {}, rels = {}, ring = {}, glowParts = {}, t0 = t, Rp = Rp }
	local function add(name, size, rel, col, mat, studs)
		local p = self:_part(name, size, CFrame.new(self.center), col, mat, 0, studs)
		table.insert(ped.parts, p)
		table.insert(ped.rels, rel)
		return p
	end
	add("PedBase", Vector3.new(w, h * 0.55, w * 0.72), CFrame.new(0, -h * 0.725, 0), stone, Enum.Material.Plastic, true)
	add("PedBase", Vector3.new(w * 0.72, h * 0.55, w), CFrame.new(0, -h * 0.725, 0), stone, Enum.Material.Plastic, true)
	local band1 = add("PedGlow", Vector3.new(w * 0.9, 0.14 * sc, w * 0.66), CFrame.new(0, -h * 0.44, 0), glow, Enum.Material.Neon, false)
	local band2 = add("PedGlow", Vector3.new(w * 0.66, 0.14 * sc, w * 0.9), CFrame.new(0, -h * 0.44, 0), glow, Enum.Material.Neon, false)
	add("PedTop", Vector3.new(w * 0.86, h * 0.45, w * 0.62), CFrame.new(0, -h * 0.225, 0), stoneHi, Enum.Material.Plastic, true)
	add("PedTop", Vector3.new(w * 0.62, h * 0.45, w * 0.86), CFrame.new(0, -h * 0.225, 0), stoneHi, Enum.Material.Plastic, true)
	table.insert(ped.glowParts, band1)
	table.insert(ped.glowParts, band2)
	local n = 20
	local rr = Rp * 1.32
	for _ = 1, n do
		local p = self:_part("PedRing", Vector3.new(TAU * rr / n * 0.7, 0.18 * sc, 0.5 * sc), CFrame.new(self.center), glow, Enum.Material.Neon, 0.1)
		table.insert(ped.ring, p)
		table.insert(ped.glowParts, p)
	end
	ped.ringR = rr
	local light = Instance.new("PointLight")
	light.Color = glow
	light.Brightness = 1.5
	light.Range = 10 * sc
	light.Parent = band1
	ped.light = light
	self.ped = ped
end

function EggShow:_onSettled()
	self.settled = true
	if self.egg and #self.egg.parts > 0 and not self.eggLight then
		-- inner glow from the part nearest the egg's middle
		local best, bd = self.egg.parts[1], math.huge
		for i, p in ipairs(self.egg.parts) do
			local d = math.abs(self.egg.rels[i].Position.Y - self.eggH * 0.5)
			if d < bd then
				best, bd = p, d
			end
		end
		local l = Instance.new("PointLight")
		l.Color = self:_glow(os.clock())
		l.Brightness = 0
		l.Range = 9 * self.sc
		l.Parent = best
		self.eggLight = l
	end
end

----------------------------------------------------------------------------
-- skip / cracks / hatch / reveal
----------------------------------------------------------------------------
-- jump straight to the settled egg on its pedestal (click / tap during the plop, or the normal end of it)
function EggShow:Settle(now: number)
	if self.dead or self.settled then
		return
	end
	local endT = self.t0 + self.poopTotal
	local d = endT - now
	if d > 0 then
		-- shift the whole timeline back so `now` is the end of the poop
		for _, k in ipairs({ "t0", "a0", "squatAt", "popAt", "turnAt", "hopAt", "plopAt", "settleAt", "poofAt" }) do
			self[k] -= d
		end
		for _, e in ipairs(self.events) do
			e.t -= d
		end
	end
	if self.egg and self.egg.model and not self.egg.model.Parent then
		self.egg.model.Parent = self.folder
	end
	for _, e in ipairs(self.events) do
		if not e.done then
			e.done = true
			if e.keep then
				local ok, err = pcall(e.fn, self, math.min(e.t, now))
				if not ok then
					warn("[EggShow] event failed:", err)
				end
			end
		end
	end
	self.settled = true
	self:Step(now)
end

-- crack line n (1..3): dark voxel blocks in a zig-zag on the camera side of the egg + chips + light spokes
local CRACK_PATHS = {
	{ { -55, 0.55, -18, 0.55 } },
	{ { -18, 0.55, 18, 0.55 }, { -5, 0.58, -5, 0.76 } },
	{ { 18, 0.55, 58, 0.55 }, { 32, 0.53, 32, 0.38 }, { -40, 0.57, -40, 0.72 } },
}

function EggShow:_surface(y: number, d: Vector3): number
	local best = 0
	for _, i in ipairs(self.shells) do
		local r: CFrame = self.egg.rels[i]
		local sz: Vector3 = self.egg.sizes[i]
		if math.abs(y - r.Position.Y) <= sz.Y * 0.5 + 0.02 then
			local lx = math.abs(d:Dot(r.RightVector))
			local lz = math.abs(d:Dot(r.LookVector))
			local t = math.min(sz.X * 0.5 / math.max(lx, 1e-3), sz.Z * 0.5 / math.max(lz, 1e-3))
			best = math.max(best, t)
		end
	end
	if best <= 0 then
		best = self.eggR * 0.8
	end
	return best
end

function EggShow:Crack(n: number, now: number)
	if self.dead or not self.egg or self.hatched then
		return
	end
	if not self.settled then
		self:Settle(now)
	end
	n = math.clamp(math.floor(n), 1, 3)
	for k = 1, n - 1 do
		if not self.crackAt[k] then
			self:Crack(k, now)
		end
	end
	if self.crackAt[n] then
		return
	end
	self.crackAt[n] = now
	local sc = self.sc
	local H = self.eggH
	local step = 0.42 * sc
	local blk = 0.46 * sc
	local zig = { 0, 1, 1, 0, -1, -1 }
	local made = {}
	for _, seg in ipairs(CRACK_PATHS[n]) do
		local th0, y0, th1, y1 = math.rad(seg[1]), seg[2] * H, math.rad(seg[3]), seg[4] * H
		local arc = math.abs(th1 - th0) * self.eggR + math.abs(y1 - y0)
		local cnt = math.max(2, math.floor(arc / step + 0.5))
		local vertical = math.abs(y1 - y0) > math.abs(th1 - th0) * self.eggR
		for j = 0, cnt do
			local u = j / cnt
			local th = th0 + (th1 - th0) * u
			local y = y0 + (y1 - y0) * u
			local z = zig[(j % #zig) + 1] * 0.24 * sc
			if vertical then
				th += z / self.eggR
			else
				y += z
			end
			local d = Vector3.new(math.sin(th), 0, -math.cos(th))
			local dist = self:_surface(y, d)
			local lp = Vector3.new(0, y, 0) + d * (dist - 0.1 * sc)
			local p = self:_part("Crack", Vector3.new(blk, blk, blk), CFrame.new(self.center), CRACK_DARK, Enum.Material.Plastic, 0, true)
			addToRig(self.egg, p, CFrame.new(lp))
			table.insert(made, { part = p, lp = lp, d = d })
			table.insert(self.crackBlocks, { part = p, lp = lp, d = d })
		end
	end
	self.cracks[n] = made
	-- light leaks: some earlier crack blocks start to glow
	for i, b in ipairs(self.crackBlocks) do
		if i % 3 == n % 3 and n >= 2 then
			b.part.Material = Enum.Material.Neon
			b.part.Color = self:_glow(now):Lerp(Color3.new(1, 1, 1), 0.35)
			b.glow = true
		end
	end
	-- spokes
	local cnt = 1 + math.floor((self.I + n) / 3) + (if self.I == 3 and n == 3 then 1 else 0)
	for _ = 1, cnt do
		local b = made[self.rng:NextInteger(1, #made)]
		local base = (b.d + UP * self.rng:NextNumber(0.05, 0.55)).Unit
		local u = base:Cross(UP).Unit
		local v = u:Cross(base).Unit
		local sp = self:_part("Spoke", Vector3.new(0.3, 0.3, 1), CFrame.new(self.center), self:_glow(now), Enum.Material.Neon, 0.35, false)
		table.insert(self.spokes, {
			part = sp, root = b.lp, b = base, u = u, v = v, born = now, n = n,
			w = (if self.rng:NextNumber() < 0.5 then -1 else 1) * self.rng:NextNumber(1.6, 2.6),
			ph = self.rng:NextNumber(0, 6.28),
			L = (2.2 + 0.8 * n + 0.6 * self.I) * sc * self.rng:NextNumber(0.8, 1.15),
		})
	end
	-- chips
	local eggCF = self.eggCF or CFrame.new(self.center)
	local S = self.egg.S
	for _ = 1, 3 + self.I do
		local b = made[self.rng:NextInteger(1, #made)]
		local wp = eggCF * Vector3.new(b.lp.X * S.X, b.lp.Y * S.Y, b.lp.Z * S.Z)
		local wd = eggCF:VectorToWorldSpace(b.d)
		local v = wd * self.rng:NextNumber(4, 7) + UP * self.rng:NextNumber(5, 9) + self.side * self.rng:NextNumber(-2, 2)
		local col = self.eggColors[self.rng:NextInteger(1, #self.eggColors)]
		local s = self.rng:NextNumber(0.25, 0.4) * sc
		self:_bit(Vector3.new(s, s * 0.8, s), CFrame.new(wp), col, v * math.sqrt(sc), now, 0.75,
			{ floor = self.center.Y + self.pedH, rest = 0.35, g = 45 })
	end
end

function EggShow:Hatch(now: number)
	if self.dead or self.hatched then
		return
	end
	if not self.settled then
		self:Settle(now)
	end
	self.hatched = now
	local sc, I = self.sc, self.I
	local glow = self:_glow(now)
	local eggCF = self.eggCF or CFrame.lookAt(self.center + UP * self.pedH, self.center + UP * self.pedH + self.toCam)
	local S = self.egg and self.egg.S or Vector3.one
	local mid = eggCF * Vector3.new(0, self.eggH * 0.5 * S.Y, 0)
	self.hatchPos = mid
	pcall(self.flash, mid, (10 + 7 * I) * sc, Color3.new(1, 1, 1))
	if I >= 2 then
		pcall(self.flash, mid, (16 + 8 * I) * sc, glow)
		self.sound("egg_burst")
	end
	-- the egg bursts into its LEGO bricks: perimeter bricks per shell layer
	if self.egg then
		local layers = {}
		for _, i in ipairs(self.shells) do
			local r: CFrame = self.egg.rels[i]
			local key = math.floor(r.Position.Y * 10 + 0.5)
			if not layers[key] then
				layers[key] = { y = r.Position.Y, h = self.egg.sizes[i].Y, col = self.egg.parts[i].Color }
			end
		end
		local per = 5 + I
		local floorY = self.center.Y
		for _, L in pairs(layers) do
			for k = 1, per do
				local th = (k + self.rng:NextNumber(-0.3, 0.3)) / per * TAU
				local d = Vector3.new(math.sin(th), 0, -math.cos(th))
				local dist = self:_surface(L.y, d)
				local lp = Vector3.new(0, L.y, 0) + d * math.max(0, dist - 0.3 * sc)
				local wp = eggCF * Vector3.new(lp.X * S.X, lp.Y * S.Y, lp.Z * S.Z)
				local wd = eggCF:VectorToWorldSpace(d)
				local v = wd * self.rng:NextNumber(6, 10) * (1 + 0.2 * I) + UP * self.rng:NextNumber(5, 12) * (1 + 0.1 * I)
				local col = L.col
				if self.rng:NextNumber() < (if self.nest then 0.6 else 0.25) then -- (scales, ribbons, crown fly too)
					col = self.eggColors[self.rng:NextInteger(1, #self.eggColors)]
				end
				self:_bit(Vector3.new(1.0 * sc, math.max(0.3 * sc, L.h * S.Y), 0.7 * sc), CFrame.lookAt(wp, wp + wd), col,
					v * math.sqrt(sc), now, self.rng:NextNumber(0.9, 1.3) + 0.1 * I, { floor = floorY, rest = 0.35, g = 55 })
			end
		end
		-- crack blocks fly too
		for _, b in ipairs(self.crackBlocks) do
			local wp = eggCF * Vector3.new(b.lp.X * S.X, b.lp.Y * S.Y, b.lp.Z * S.Z)
			local wd = eggCF:VectorToWorldSpace(b.d)
			local v = wd * self.rng:NextNumber(7, 12) + UP * self.rng:NextNumber(6, 12)
			self:_bit(b.part.Size, CFrame.new(wp), b.part.Color, v * math.sqrt(sc), now, 0.8,
				{ floor = floorY, studs = b.part.Material ~= Enum.Material.Neon, material = b.part.Material })
		end
		self.crackBlocks = {}
		for _, sp in ipairs(self.spokes) do
			sp.part:Destroy()
		end
		self.spokes = {}
		self.eggLight = nil
		if self.egg.model then
			self.egg.model:Destroy()
		end
		-- crack parts were parented to the folder (not the egg model)
		for _, list in pairs(self.cracks) do
			for _, b in ipairs(list) do
				b.part:Destroy()
			end
		end
		self.cracks = {}
		self.egg = nil
	end
	-- shockwave(s) on the floor
	local y = self.center.Y + 0.2 * sc
	self:_ring(y, self.eggR * 0.8, (7 + 3 * I) * sc, now, 0.5, glow, 22)
	if I >= 2 then
		self:_ring(y + 0.1, self.eggR * 0.6, (9 + 4 * I) * sc, now + 0.1, 0.55, Color3.new(1, 1, 1), 26)
	end
	-- confetti (Rare+)
	if self.rarity >= 3 then
		for _ = 1, 16 + 14 * I do
			local col = Color3.fromHex(CONFETTI[self.rng:NextInteger(1, #CONFETTI)])
			local a = self.rng:NextNumber(0, TAU)
			local v = Vector3.new(math.cos(a), 0, math.sin(a)) * self.rng:NextNumber(2, 7) + UP * self.rng:NextNumber(10, 18)
			self:_bit(Vector3.new(0.5, 0.06, 0.34) * sc, CFrame.new(mid), col, v * math.sqrt(sc), now, 1.8,
				{ g = 16, rest = 0, fade = 0.7, studs = false, material = Enum.Material.SmoothPlastic, flutter = 0.6 * sc, name = "Confetti" })
		end
		for k = 0, I - 1 do
			local off = if k == 0 then Vector3.zero else Vector3.new(self.rng:NextNumber(-2, 2), self.rng:NextNumber(0, 2), self.rng:NextNumber(-2, 2)) * sc
			pcall(self.burst, mid + off, glow, 1.2 + 0.3 * I)
		end
	end
	if self.ped and self.ped.light then
		self.ped.light.Brightness = 6
	end
end

-- the revealed monster pops out spinning and lands on the pedestal
function EggShow:Reveal(model: Model, now: number)
	if self.dead then
		model:Destroy()
		return
	end
	if not self.hatched then
		self:Hatch(now)
	end
	if self.rev and self.rev.model then
		self.rev.model:Destroy()
	end
	model.Parent = self.folder
	self.rev = makeRig(model)
	self.revAt = now
	self.revLanded = false
	self:Step(now)
end

function EggShow:RevealHeight(): number
	return if self.rev then math.max(1, self.rev.hi.Y) else 6 * self.sc
end

----------------------------------------------------------------------------
-- per-frame pose
----------------------------------------------------------------------------
function EggShow:_monsterPose(now: number)
	local mon = self.mon
	if not mon or not mon.model then
		return
	end
	local sc = self.sc
	local pos = self.M
	local yaw, roll, q = 0, 0, 0
	local t = now - self.t0
	if t < self.intro then
		local u = clamp01(t / self.intro)
		if self.mode == "drop" then
			pos = self.M + UP * (8 * sc * (1 - u * u))
			yaw = (1 - u) * math.pi * 0.8
			q = -0.15 * (1 - u) -- stretched while falling
		else
			pos = self.walkFrom:Lerp(self.M, outQuad(u)) + UP * (math.abs(math.sin(u * math.pi * 4)) * 0.5 * sc)
			yaw = self.walkYaw
			roll = math.sin(u * math.pi * 4) * 0.12
		end
	elseif now < self.squatAt then
		-- face the camera, wiggle
		local w = clamp01((now - self.a0) / WIGGLE_T)
		local env = math.sin(math.pi * w)
		yaw = 0.28 * math.sin(TAU * 3 * w) * env
		roll = 0.12 * math.sin(TAU * 3 * w + 1) * env
		if self.mode == "walk" then
			yaw += self.walkYaw * (1 - inOut(clamp01((now - self.a0) / 0.14)))
		else
			q = boing(now - self.a0, 0.24, 0.08, 30)
		end
	elseif now < self.popAt then
		local s = clamp01((now - self.squatAt) / SQUAT_T)
		q = 0.3 * outQuad(s) + 0.025 * math.sin(70 * now) * s -- strain
	elseif now < self.turnAt then
		local u = clamp01((now - self.popAt) / POP_T)
		q = 0.3 + (-0.2 - 0.3) * outQuad(u)
		pos += UP * (0.3 * sc * math.sin(math.pi * u))
	elseif now < self.hopAt then
		local u = clamp01((now - self.turnAt) / TURN_T)
		yaw = math.pi * inOut(u)
		q = -0.2 * (1 - u)
		pos += UP * (0.35 * sc * math.sin(math.pi * u))
	elseif now < self.plopAt then
		local u = clamp01((now - self.hopAt) / HOP_T)
		yaw = math.pi
		pos += UP * (4 * 1.3 * sc * u * (1 - u))
		q = -0.14 * math.sin(math.pi * u)
	else
		local a = now - self.plopAt
		yaw = math.pi
		q = boing(a, 0.32, 0.1, 26)
		local hs = HAPPY_AT
		if a >= hs and a < hs + HAPPY_T then
			local u = (a - hs) / HAPPY_T
			pos += UP * (4 * 0.9 * sc * u * (1 - u))
			q += -0.1 * math.sin(math.pi * u)
		end
		q += boing(a - hs - HAPPY_T, 0.18, 0.08, 30)
		local bs = hs + HAPPY_T
		if a >= bs then
			yaw = math.pi + math.pi * inOut(clamp01((a - bs) / BACK_T))
		end
		if a >= bs + BACK_T then
			q = 0.22 * clamp01((a - bs - BACK_T) / SCRUNCH_T) -- scrunch before the poof
		end
	end
	local cf = CFrame.lookAt(pos, pos + self.toCam) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, roll)
	poseRig(mon, cf, squash(q))
end

function EggShow:_pedOffset(now: number): number
	if self.nest then
		return 0
	elseif not self.ped then
		return -self.pedH
	end
	local u = clamp01((now - self.ped.t0) / PED_T)
	return -self.pedH * (1 - outBack(u))
end

function EggShow:_eggPose(now: number)
	local egg = self.egg
	if not egg or not egg.model or not egg.model.Parent then
		return
	end
	local sc = self.sc
	local c = self.center
	local pos = c
	local tilt, roll, q, es = 0, 0, 0, 1
	local a = now - self.plopAt
	if not self.nest and not self.settled and a < ARC_SUM then
		-- flight + bounces toward the camera
		local acc = 0
		for k = 1, 3 do
			if a < acc + ARC_T[k] or k == 3 then
				local u = clamp01((a - acc) / ARC_T[k])
				pos = self.path[k]:Lerp(self.path[k + 1], u) + UP * (4 * ARC_H[k] * sc * u * (1 - u))
				tilt = -0.2 * math.sin(math.pi * u) * (ARC_H[k] / ARC_H[1])
				es = ARC_S[k] + (ARC_S[k + 1] - ARC_S[k]) * u
				break
			end
			acc += ARC_T[k]
		end
	end
	-- landing boings
	local tl = self.plopAt
	for k = 1, if self.nest then 0 else 3 do
		tl += ARC_T[k]
		q += boing(now - tl, ({ 0.3, 0.2, 0.14 })[k], 0.07, 32)
	end
	local off = self:_pedOffset(now)
	if a >= ARC_SUM or self.settled or self.nest then
		pos = c + UP * (self.pedH + off)
	end
	-- anticipation: wobble growing in strength + frequency, crack hops, final rumble
	local sAt = self.settleAt + PED_T
	if now > sAt and not self.hatched then
		local b = now - sAt
		local T = 3 * self.gap + self.final
		local p = clamp01(b / T)
		local ncr = 0
		for k = 1, 3 do
			local ct = self.crackAt[k]
			if ct then
				ncr = k
				local ca = now - ct
				pos += UP * (0.35 * sc * math.sin(math.pi * clamp01(ca / 0.18)))
				es += 0.07 * math.exp(-ca / 0.1)
			end
		end
		local phase = TAU * (1.6 * b + b * b / T) * (1 + 0.15 * self.I)
		local amp = 0.04 + 0.05 * ncr + 0.1 * p
		roll = amp * math.sin(phase)
		tilt += amp * 0.35 * math.sin(phase * 0.5 + 0.7)
		local c3 = self.crackAt[3]
		if c3 then
			local r = clamp01((now - c3 - 0.1) / math.max(0.1, self.final))
			pos += self.side * (0.07 * sc * r * math.sin(now * 83)) + self.toCam * (0.05 * sc * r * math.sin(now * 71))
			es += 0.08 * r + 0.02 * r * math.sin(now * 40)
		end
		if self.eggLight then
			self.eggLight.Brightness = 0.3 + 1.2 * ncr + (if c3 then 2 * clamp01((now - c3) / 0.4) else 0)
			self.eggLight.Color = self:_glow(now)
		end
	end
	local cf = CFrame.lookAt(pos, pos + self.toCam) * CFrame.Angles(tilt, 0, roll)
	if self.nest and self.yaw0 ~= 0 then
		cf *= CFrame.Angles(0, self.yaw0 * (1 - inOut(clamp01((now - self.t0) / (NEST_T * 0.8)))), 0)
	end
	self.eggCF = cf
	poseRig(egg, cf, squash(q, es))
	-- light spokes leaking out of the cracks, sweeping around their crack normal
	if #self.spokes > 0 then
		local S = egg.S
		local parts, cfs = {}, {}
		for _, sp in ipairs(self.spokes) do
			local grow = outQuad(clamp01((now - sp.born) / 0.2))
			local L = math.max(0.05, sp.L * grow)
			local ang = sp.w * now + sp.ph
			local dir = (sp.b * math.cos(0.32) + (sp.u * math.cos(ang) + sp.v * math.sin(ang)) * math.sin(0.32)).Unit
			local root = Vector3.new(sp.root.X * S.X, sp.root.Y * S.Y, sp.root.Z * S.Z)
			local w = (0.3 + 0.08 * self.I) * self.sc * (0.85 + 0.15 * math.sin(now * 13 + sp.ph))
			sp.part.Size = Vector3.new(w, w, L)
			sp.part.Transparency = math.clamp(0.3 + 0.18 * math.sin(now * 9 + sp.ph), 0.1, 0.6)
			sp.part.Color = self:_glow(now):Lerp(Color3.new(1, 1, 1), 0.25)
			table.insert(parts, sp.part)
			table.insert(cfs, cf * (CFrame.lookAt(root, root + dir) * CFrame.new(0, 0, -L / 2)))
		end
		moveParts(parts, cfs)
	end
	-- crack blocks glow + pulse in the final rumble
	local c3 = self.crackAt[3]
	if c3 then
		local r = clamp01((now - c3) / math.max(0.1, self.final))
		local g = self:_glow(now):Lerp(Color3.new(1, 1, 1), 0.3 + 0.3 * math.sin(now * 25))
		for i, b in ipairs(self.crackBlocks) do
			if b.glow or (i / #self.crackBlocks) < r then
				b.part.Material = Enum.Material.Neon
				b.part.Color = g
				b.glow = true
			end
		end
	end
end

function EggShow:_pedPose(now: number)
	local ped = self.ped
	if not ped then
		return
	end
	local top = self.center + UP * (self.pedH + self:_pedOffset(now))
	local base = CFrame.lookAt(top, top + self.toCam)
	local parts, cfs = {}, {}
	for i, p in ipairs(ped.parts) do
		table.insert(parts, p)
		table.insert(cfs, base * ped.rels[i])
	end
	local n = #ped.ring
	local spin = now * 0.6
	local y = top.Y - self.pedH + 0.1 * self.sc
	for k, p in ipairs(ped.ring) do
		table.insert(parts, p)
		table.insert(cfs, CFrame.new(Vector3.new(top.X, y, top.Z)) * CFrame.Angles(0, (k / n) * TAU + spin, 0) * CFrame.new(0, 0, -ped.ringR))
	end
	moveParts(parts, cfs)
	local glow = self:_glow(now)
	local pulse = 0.5 + 0.5 * math.sin(now * 4)
	for _, p in ipairs(ped.glowParts) do
		p.Color = glow
	end
	for _, p in ipairs(ped.ring) do
		p.Transparency = 0.05 + 0.25 * pulse
	end
	if ped.light then
		ped.light.Color = glow
		ped.light.Brightness = math.max(1.5, ped.light.Brightness - 0.15)
	end
end

function EggShow:_revealPose(now: number)
	local rev = self.rev
	if not rev or not rev.model then
		return
	end
	local sc = self.sc
	local a = now - self.revAt
	local u = clamp01(a / REVEAL_AIR)
	local hp = (1.8 + 0.4 * self.I) * sc
	local top = self.center + UP * (self.pedH + self:_pedOffset(now))
	local y = 4 * hp * u * (1 - u)
	local k = if a < 0.32 then 0.3 + 0.7 * outBack(clamp01(a / 0.32)) else 1
	local yaw = TAU * outCubic(u) - TAU
	local q
	if a >= REVEAL_AIR then
		q = boing(a - REVEAL_AIR, 0.22, 0.09, 26)
		if not self.revLanded then
			self.revLanded = true
			self.sound("egg_land", 1.15)
			self:_dust(top + UP * 0.15, 8, 2.6 * sc, now)
		end
	else
		q = -0.1 * math.sin(math.pi * u)
	end
	local x = a - 1.6
	if x > 0 then
		yaw += 0.7 * (if x < 0.6 then x * x / 1.2 else x - 0.3)
	end
	local pos = top + UP * y
	poseRig(rev, CFrame.lookAt(pos, pos + self.toCam) * CFrame.Angles(0, yaw, 0), squash(q, k))
end

function EggShow:_fxPose(now: number)
	-- puffs
	local parts, cfs = {}, {}
	for i = #self.puffs, 1, -1 do
		local f = self.puffs[i]
		local a = now - f.t0
		if a >= f.life then
			f.part:Destroy()
			table.remove(self.puffs, i)
		elseif a >= 0 then
			local u = a / f.life
			local s = f.s0 + (f.s1 - f.s0) * outQuad(u)
			f.part.Size = Vector3.new(s, s, s)
			f.part.Transparency = 0.15 + 0.85 * u
			table.insert(parts, f.part)
			table.insert(cfs, CFrame.new(f.o + f.d * (f.dist * outCubic(u)) + UP * (0.6 * a)) * f.rot * CFrame.Angles(f.spin.X * a, f.spin.Y * a, f.spin.Z * a))
		end
	end
	-- ballistic bits
	for i = #self.debris, 1, -1 do
		local b = self.debris[i]
		local a = now - b.t0
		if a >= b.life then
			b.part:Destroy()
			table.remove(self.debris, i)
		elseif a >= 0 then
			local p = ballistic(b.p0, b.v0, a, b.g, b.floor + b.size.Y * 0.5, b.rest)
			if b.flutter then
				p += self.side * (b.flutter * math.sin(a * 8 + b.ph)) + self.toCam * (b.flutter * 0.6 * math.cos(a * 7 + b.ph))
			end
			local u = a / b.life
			if u > b.fade then
				local f = (u - b.fade) / (1 - b.fade)
				b.part.Transparency = f
				b.part.Size = b.size * (1 - 0.5 * f)
			end
			table.insert(parts, b.part)
			table.insert(cfs, CFrame.new(p) * b.rot * CFrame.Angles(b.spin.X * a, b.spin.Y * a, b.spin.Z * a))
		end
	end
	-- shockwave rings
	for i = #self.rings, 1, -1 do
		local R = self.rings[i]
		local a = now - R.t0
		if a >= R.life then
			for _, p in ipairs(R.parts) do
				p:Destroy()
			end
			table.remove(self.rings, i)
		else
			local u = clamp01(a / R.life)
			local r = R.r0 + (R.r1 - R.r0) * outQuad(u)
			local n = #R.parts
			local c = Vector3.new(self.center.X, R.y, self.center.Z)
			for k, p in ipairs(R.parts) do
				p.Size = Vector3.new(math.max(0.1, TAU * r / n * 0.78), math.max(0.05, 0.4 * self.sc * (1 - u)), 0.7 * self.sc)
				p.Transparency = if a < 0 then 1 else 0.15 + 0.85 * u
				table.insert(parts, p)
				table.insert(cfs, CFrame.new(c) * CFrame.Angles(0, (k / n) * TAU, 0) * CFrame.new(0, 0, -r))
			end
		end
	end
	moveParts(parts, cfs)
end

function EggShow:Step(now: number)
	if self.dead then
		return
	end
	for _, e in ipairs(self.events) do
		if not e.done and e.t <= now then
			e.done = true
			local ok, err = pcall(e.fn, self, e.t)
			if not ok then
				warn("[EggShow] event failed:", err)
			end
		end
	end
	self:_monsterPose(now)
	self:_pedPose(now)
	self:_eggPose(now)
	self:_revealPose(now)
	self:_fxPose(now)
end

----------------------------------------------------------------------------
-- camera: goal frame, field of view, shake offset (applied in camera space)
----------------------------------------------------------------------------
function EggShow:Camera(now: number): (CFrame, number, CFrame)
	local sc = self.sc
	local c = self.center
	local goal: CFrame
	local fov = 55
	local amp = 0
	local sAt = self.settleAt + PED_T
	if self.rev then
		local Hr = self:RevealHeight()
		local look = c + UP * (self.pedH + Hr * 0.45)
		local dir = rotY(self.toCam, math.rad(24))
		local d = 7 + 1.15 * math.max(Hr, (self.rev.hi.X - self.rev.lo.X), 4 * sc)
		goal = CFrame.lookAt(look + dir * d + UP * (Hr * 0.3 + 1.5), look)
	elseif self.settled or self.nest or now >= self.settleAt then
		local look = c + UP * (self.pedH + self.eggH * 0.5)
		local dir = rotY(self.toCam, math.rad(14))
		local p = clamp01((now - sAt) / (3 * self.gap + self.final))
		if self.hatched then
			p = 1
		end
		local d = (6.5 + self.eggH * 1.15) * (1 - 0.18 * p)
		goal = CFrame.lookAt(look + dir * d + UP * (self.eggH * 0.22), look)
		fov = 52
	else
		local dir = rotY(self.toCam, math.rad(22))
		if now < self.plopAt - 0.15 then
			-- close on the monster: land / walk in, wiggle, squat, turn, hop
			local look = self.M + UP * (self.Hm * 0.45)
			local wide = 0
			if self.mon then
				wide = math.max(self.mon.hi.X - self.mon.lo.X, self.mon.hi.Z - self.mon.lo.Z)
			end
			local d = 4 + 1.5 * math.max(self.Hm, wide * 0.8, 3 * sc)
			goal = CFrame.lookAt(look + dir * d + UP * (self.Hm * 0.3 + 1.2), look)
		else
			-- pull back: the egg flies / bounces toward the camera, the monster hops and poofs behind it
			local span = math.max(self.Hm, (c - self.M).Magnitude)
			local look = (c + self.M) * 0.5 + UP * (math.max(self.Hm, self.eggH) * 0.4)
			local d = 3 + 0.75 * span + 0.55 * self.eggH
			goal = CFrame.lookAt(look + dir * d + UP * (self.Hm * 0.3 + 1.5), look)
		end
	end
	-- shake
	if self.mode == "drop" then
		amp += 0.12 * math.exp(-math.max(0, now - self.a0) / 0.12) * (if now >= self.a0 then 1 else 0)
	end
	if now >= self.plopAt and not self.nest then
		amp += 0.08 * math.exp(-(now - self.plopAt) / 0.12)
	end
	if now > sAt and not self.hatched then
		local p = clamp01((now - sAt) / (3 * self.gap + self.final))
		amp += 0.02 * p
		for k = 1, 3 do
			local ct = self.crackAt[k]
			if ct then
				amp += 0.1 * (1 + 0.3 * k) * math.exp(-(now - ct) / 0.12)
			end
		end
		local c3 = self.crackAt[3]
		if c3 then
			amp += 0.18 * (1 + 0.3 * self.I) * clamp01((now - c3) / math.max(0.1, self.final))
		end
	end
	if self.hatched then
		amp += 0.5 * (1 + 0.5 * self.I) * math.exp(-(now - self.hatched) / 0.25)
	end
	local shake = CFrame.identity
	if amp > 1e-3 then
		shake = CFrame.new(amp * 0.35 * math.sin(now * 53), amp * 0.35 * math.sin(now * 47 + 1.1), 0)
			* CFrame.Angles(amp * 0.025 * math.sin(now * 41 + 0.3), amp * 0.025 * math.sin(now * 37 + 2), amp * 0.04 * math.sin(now * 31))
	end
	return goal, fov, shake
end

function EggShow:Destroy()
	if self.dead then
		return
	end
	self.dead = true
	if EggShow.Current == self then
		EggShow.Current = nil
	end
	local function kill(x: Instance?)
		if x then
			pcall(function()
				x:Destroy()
			end)
		end
	end
	if self.mon then
		kill(self.mon.model)
	end
	if self.egg then
		kill(self.egg.model)
	end
	if self.rev then
		kill(self.rev.model)
	end
	for _, list in pairs(self.cracks) do
		for _, b in ipairs(list) do
			kill(b.part)
		end
	end
	for _, sp in ipairs(self.spokes) do
		kill(sp.part)
	end
	for _, f in ipairs(self.puffs) do
		kill(f.part)
	end
	for _, b in ipairs(self.debris) do
		kill(b.part)
	end
	for _, R in ipairs(self.rings) do
		for _, p in ipairs(R.parts) do
			kill(p)
		end
	end
	if self.ped then
		for _, p in ipairs(self.ped.parts) do
			kill(p)
		end
		for _, p in ipairs(self.ped.ring) do
			kill(p)
		end
	end
	self.mon, self.egg, self.rev, self.ped = nil, nil, nil, nil
	self.puffs, self.debris, self.rings, self.spokes, self.cracks, self.crackBlocks = {}, {}, {}, {}, {}, {}
end

return EggShow
