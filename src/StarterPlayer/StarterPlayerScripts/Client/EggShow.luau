-- Snipe for Monsters :: EggShow — the in-world egg scene used by Cinematic.luau (client only).
--
-- PLOP (stage "egg"): a monster stand-in (the caught species after a shot, or a "mother" from the egg's biome for egg
-- rewards) faces the camera, squats, turns, hops and -- PLOP -- a voxel egg pops out from behind it, bounces three times
-- toward the camera, bigger every time, and sits down on a stone pedestal. The monster hops to the side and stays there
-- as the ruler until the hatch.
-- GROWTH (v19, stages "grow2".."grow8"): every egg arrives plain at NORMAL size. Then it takes one hit per size it really
-- has. A hit jumps to a peak in 0.08 s and sinks slowly to a rest that is bigger than the one before. The camera is locked
-- from landing to hatch, so all change on the screen is in the egg. EggShow.GrowPlan(z, quick, m) is the one table with
-- all times (this file and UI/Dice both read it), EggShow.ScaleAt(plan, t) the one curve. Nothing here decides anything:
-- z and m come from the server, no size above z is ever shown, a crouch always ends in a hit, the times never differ.
-- One idea per size, each stays: studs pop out (Big), the pedestal bends (Large), the shell strains and the pedestal
-- splits (Huge), the pedestal is crushed and the floor cracks (Massive), the monster is shoved aside (Gigantic), the lens
-- is knocked (Colossal), an eye looks out (Titanic). A mutation is painted on after the last size.
-- HATCH (v27, after the big egg games, see research/EGG_HATCH_VIDEOS.md): soft light rays stand behind the egg from the
-- moment it sits. 3 cracks that glow and leak light, a hop each; the egg swells, turns white hot, sucks itself in and the
-- screen goes white (UI/Dice draws the white under the words). A rare or huge one first becomes a ball of light that
-- swells with three heartbeats, then the second white. REVEAL: the monster pops up spinning in front of the rays.
--
-- Pure scene module: no services, no requires. Every pose is a function of time, so a frame can be rendered for any t.
-- Models are built by the caller (MonsterBuilder) and handed in. All parts live in opts.folder (Anchored, CanCollide /
-- CanQuery / CanTouch false) and are removed by :Destroy().
--
-- NEST (v14, mode "nest"): a bought egg opened in the pen: no monster and no pedestal, the egg already stands on its
-- nest (opts.nestH high), turns to the camera and takes the same hits.
-- CLOCK: all times handed in are show time = show:Now(); it equals os.clock() until show:SetRate(r) (player holds: 2.5).
-- API: EggShow.new(opts) -> show; show:Now(); show:SetRate(r); show:Step(now);
--      show:Camera(now) -> (goal CFrame, fov, shake CFrame, follow speed); show:Settle(now) (skip to the settled egg);
--      show:Grow(k, now) (hits up to k; happens by itself at its time); show:Jump(now) (tap: the true size in one hit);
--      show:Crack(n, now); show:Hatch(now); show:Reveal(model, now); show:Destroy().
--      EggShow.GrowPlan(z, quick, m), EggShow.ScaleAt(plan, t, over), EggShow.PoopTotal(mode, quick), EggShow.PoopLeft(),
--      EggShow.HatchTiming(), EggShow.Intensity(rarity), EggShow.Current (the live show, read by UI/Dice).
local EggShow = {}
EggShow.__index = EggShow
EggShow.Current = nil :: any

local UP = Vector3.new(0, 1, 0)
local TAU = math.pi * 2

-- plop timeline (seconds), 1.3 in all
local DROP_T, WALK_T = 0.15, 0.3 -- intro: stand-in drops out of the vortex | mother walks in from the side (no wiggle)
local WIGGLE_T, SQUAT_T, POP_T, TURN_T, HOP_T = 0.15, 0.2, 0.08, 0.12, 0.2
local ARC_T = { 0.17, 0.13, 0.1 } -- egg flight + 2 bounces
local ARC_H = { 1.5, 0.8, 0.3 } -- arc heights (studs)
local ARC_F = { 0.38, 0.86, 1 } -- landing points along rear -> centre: floor, pedestal, middle of the pedestal
local ARC_S = { 0.42, 0.62, 0.82, 1 } -- egg scale at the start of each arc / after the last one
local ARC_SUM = ARC_T[1] + ARC_T[2] + ARC_T[3]
local PED_AT, PED_T = 0.08, 0.12 -- the pedestal comes up under the egg's second bounce
local NEST_T = 0.75 -- nest mode: the camera glides in, the egg turns to it
local QUICK_PLOP = 0.7 / 1.3
local HAPPY_AT = 0.05 -- after the plop the monster hops to the side
local REVEAL_AIR = 0.55

-- locked camera: studs from the egg axis, studs over the ground, look up, field of view. EGG_H = the egg it is made for
local CAM_D, CAM_Y, CAM_UP, CAM_FOV, EGG_H = 18.9, 3.2, math.rad(15), 50, 6.55
local CAM_SIDE = math.rad(14)
local SPIN = math.rad(12) -- the egg turns slowly while it grows
local MON_SIDE, MON_BACK = 7, 1 -- where the small monster stands beside the egg

local CRACK_DARK = Color3.fromRGB(17, 12, 26)
local SMOKE = Color3.fromRGB(246, 246, 250)
local STONE, STONE_HI, STONE_LO = Color3.fromRGB(78, 82, 98), Color3.fromRGB(116, 121, 140), Color3.fromRGB(58, 61, 74)
local HOT = Color3.fromRGB(255, 252, 240)
local CORE_T = 1.15 -- how long the ball of light of a rare one swells
local CONFETTI = { "ff4d5e", "ffe066", "72e86d", "63c8ff", "c58bff", "ff9de2", "ffffff" }

----------------------------------------------------------------------------
-- growth plan (shared with UI/Dice). t = 0 is the moment the egg has settled.
----------------------------------------------------------------------------
-- index = Config.Sizes index; at = hit time, the same for every catch.
-- Scales = how big the EGG rests: close to Config.Sizes[z].scale (at most 7 % off), but spread evenly so that every size is
-- about 7 % of the screen height taller than the last (41 .. 90 %). The monster that hatches uses Config.Sizes exactly.
EggShow.Scales = { 1.00, 1.19, 1.38, 1.55, 1.73, 1.90, 2.06, 2.20 }
local PEAK = { 1.18, 2.02, 2.15, 2.29, 2.39, 2.61, 2.89, 3.27 } -- peak scale of a hit, before the stretch
local HIT_AT = { 0, 0.65, 1.45, 2.15, 2.81, 3.47, 4.17, 5.02 }
local RISE = 0.08
-- pitch of the note (luck, climbs) and of the thud (weight, falls)
EggShow.Note = { 1, 1.00, 1.12, 1.26, 1.50, 1.68, 2.00, 2.24 }
EggShow.Thud = { 1, 0.95, 0.88, 0.80, 0.72, 0.65, 0.58, 0.50 }

local function planTail(p: any, t: number, z: number, m: number, gap: number, burst: number)
	if m > 1 then
		p.paint = t
		t += p.paintT
	end
	if z >= 8 and p.eye then
		p.eye = t
		t += 0.8
	else
		p.eye = nil
	end
	p.cracks = { t, t + gap, t + 2 * gap }
	p.burst = t + burst
	return p
end

-- quick = the short run for a small size seen often. m = mutation index: painted on after the last hit
function EggShow.GrowPlan(z: number?, quick: boolean?, m: number?): any
	local n = math.clamp(math.floor(tonumber(z) or 1), 1, #PEAK)
	local q = quick == true and n <= 4
	local k = if q then 0.6 else 1
	local p: any = { z = n, m = m or 1, quick = q, s0 = 1, hits = {}, beats = {}, tau = if q then 0.17 else 0.23, settle = if q then 0.7 else 1.2, paintT = if q then 0.25 else 0.45, eye = true }
	if not q then -- every egg has the same first heartbeat; the others announce a hit that does come
		table.insert(p.beats, { at = HIT_AT[2] - 0.4, amp = 0.18, tau = 0.16 })
	end
	for i = 2, n do
		table.insert(p.hits, { k = i, at = HIT_AT[i] * k, s = EggShow.Scales[i], peak = PEAK[i] })
		if i > 2 and not q then
			table.insert(p.beats, { at = HIT_AT[i] - 0.28, amp = 0.1, tau = 0.12 })
		end
	end
	p.last = HIT_AT[n] * k
	local rest = p.last + (if n == 1 then (if q then 0.2 else 0.8) else p.settle)
	return planTail(p, rest, n, p.m, if q then 0.15 else 0.26, if q then 0.5 else 0.95)
end

-- a tap at time t with the egg at scale s0: the true size in one full hit, at rest after 0.45 s
function EggShow.JumpPlan(z: number?, t: number, s0: number, m: number?): any
	local n = math.clamp(math.floor(tonumber(z) or 1), 1, #PEAK)
	local p: any = { z = n, m = m or 1, quick = true, jump = true, s0 = s0, hits = {}, beats = {}, tau = 0.12, settle = 0.45, paintT = 0, last = t }
	if n > 1 then
		table.insert(p.hits, { k = n, at = t, s = EggShow.Scales[n], peak = PEAK[n] })
	end
	return planTail(p, t + (if n > 1 then 0.45 else 0.25), n, p.m, 0.14, 0.5)
end

local function hitCurve(p: any, h: any, a: number, s0: number, over: number): number
	if over <= 0 then -- reduced motion: one short, even step
		local u = math.clamp(a / 0.25, 0, 1)
		return s0 + (h.s - s0) * (1 - (1 - u) * (1 - u))
	end
	local e = (h.peak / h.s - 1) * over
	if a < RISE then
		local u = a / RISE
		return s0 + (h.s * (1 + e) - s0) * (1 - (1 - u) * (1 - u))
	end
	local w = math.clamp((p.settle - a) / 0.35, 0, 1) -- the last bit is blended so that the rest is exact
	return h.s * (1 + e * math.exp(-(a - RISE) / p.tau) * w * w * (3 - 2 * w))
end

local STRETCH = { { 0, 0.94 }, { 0.03, 1.05 }, { RISE, 1.08 }, { 0.18, 0.95 }, { 0.27, 1.02 }, { 0.35, 1 } }
local TILT = { { 0, 0 }, { RISE, 1 }, { 0.35, -0.5 }, { 0.6, 0 } }
local function keyed(keys: any, a: number): number
	for i = 2, #keys do
		local k0, k1 = keys[i - 1], keys[i]
		if a < k1[1] then
			local u = math.clamp((a - k0[1]) / (k1[1] - k0[1]), 0, 1)
			return k0[2] + (k1[2] - k0[2]) * u * u * (3 - 2 * u)
		end
	end
	return keys[#keys][2]
end

-- scale (even), height stretch (keep the volume: x = z = 1 / sqrt), tilt -1..1, size index reached. over = overshoot 1 | 0.5 | 0
function EggShow.ScaleAt(p: any, t: number, over: number?): (number, number, number, number)
	local o = over or 1
	local s, y, tilt, k, from = p.s0, 1, 0, 1, -math.huge
	if t < 0 then
		return s, 1, 0, 1
	end
	local function beats(v: number, from_: number, to: number): number
		if o > 0 then
			for _, b in ipairs(p.beats) do
				local a = to - b.at
				if b.at >= from_ and a >= 0 then
					local u = math.clamp(a / 0.06, 0, 1)
					v *= 1 + b.amp * o * (if a < 0.06 then u * (2 - u) else math.exp(-(a - 0.06) / b.tau))
				end
			end
		end
		return v
	end
	local cur: any = nil
	for _, h in ipairs(p.hits) do
		if h.at > t then
			if o > 0 and h.at - t < 0.18 and not p.jump then -- the crouch
				local u = 1 - (h.at - t) / 0.18
				y = 1 - 0.06 * u * u * (3 - 2 * u)
			end
			break
		end
		h.s0 = beats(if cur then hitCurve(p, cur, h.at - cur.at, 0, o) else p.s0, from, h.at)
		cur, from = h, h.at
	end
	if cur then
		local a = t - cur.at
		k = cur.k
		s = hitCurve(p, cur, a, cur.s0, o)
		if o > 0 then
			if a < 0.35 then
				y = keyed(STRETCH, a)
			end
			tilt = keyed(TILT, a) * (if k % 2 == 0 then 1 else -1) * (0.5 + k / 14)
		end
	end
	return beats(s, from, t), y, tilt, k
end

-- the quick run: sizes up to Huge that this player has watched ten times this session
EggShow.Seen = {} :: { [number]: number }
function EggShow.WantQuick(z: number): boolean
	return z <= 4 and (EggShow.Seen[z] or 0) >= 10
end

----------------------------------------------------------------------------
-- timing API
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

-- seconds from the burst (first white) to the reveal, and how much of that is the ball of light (0 = none)
function EggShow.HatchTiming(rarity: number?, z: number?): (number, number)
	if (tonumber(rarity) or 1) >= 5 or (tonumber(z) or 1) >= 5 then
		return CORE_T + 0.1, CORE_T
	end
	return 0.1, 0
end

function EggShow.PoopTotal(mode: string?, quick: boolean?): number
	if mode == "nest" then
		return NEST_T
	end
	local intro = if mode == "walk" then WALK_T else DROP_T + WIGGLE_T
	return (intro + SQUAT_T + POP_T + TURN_T + HOP_T + ARC_SUM) * (if quick then QUICK_PLOP else 1)
end

-- show seconds until the live show's egg has settled (0 when there is none / already settled)
function EggShow.PoopLeft(): number
	local s = EggShow.Current
	if type(s) ~= "table" or s.dead or s.settled then
		return 0
	end
	return math.max(0, s.t0 + s.poopTotal - s:Now())
end

function EggShow:Now(): number
	return self.clockS + (os.clock() - self.clockR) * self.rate
end

function EggShow:SetRate(r: number)
	self.clockS, self.clockR = self:Now(), os.clock()
	self.rate = math.clamp(r, 0.1, 4)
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
-- squash q (+ flat, - tall); the volume stays the same
local function squash(q: number, k: number?): Vector3
	local u = k or 1
	local w = u / math.sqrt(math.max(0.2, 1 - q))
	return Vector3.new(w, u * (1 - q), w)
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
	local resize = math.abs(S.X - rig.S.X) + math.abs(S.Y - rig.S.Y) + math.abs(S.Z - rig.S.Z) > 1e-4 or rig.dirty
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
	rig.dirty = false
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
----------------------------------------------------------------------------
-- construction
----------------------------------------------------------------------------
-- opts: folder, now, center (ground point), toCam (horizontal dir toward the camera side), z (size index), m (mutation),
--       rarity, config (Config: Rarities, Sizes), monster (Model?, built, feet pivot facing -Z), egg (Model, bottom
--       pivot, NORMAL size, no mutation), paint (Model?, the same egg in its mutation colours; only read),
--       paintPart(part, source)?, eye (Color3?), mode "drop" | "walk" | "nest", quick?, fx = { over, shake, chips, calm },
--       sound(name, pitch?, vol?), vfx(name, ...) (Client/Vfx functions), burst(pos, color?, scale?), seed
function EggShow.new(o: any)
	local self = setmetatable({}, EggShow)
	self.folder = o.folder
	self.sound = o.sound or function() end
	self.vfx = o.vfx or function() end
	self.burst = o.burst or function() end
	self.cfg = o.config
	self.rng = Random.new(tonumber(o.seed) or math.floor((os.clock() * 1000) % 1e6))
	self.center = o.center :: Vector3
	self.toCam = flat(o.toCam or Vector3.new(0, 0, 1))
	self.camDir = rotY(self.toCam, CAM_SIDE)
	self.side = self.toCam:Cross(UP).Unit
	self.right = (-self.camDir):Cross(UP).Unit -- to the right on the screen
	self.sc = 1 -- becomes the real scale at the burst
	self.rarity = tonumber(o.rarity) or 1
	self.I = EggShow.Intensity(self.rarity)
	self.mode = if o.mode == "walk" or o.mode == "nest" then o.mode else "drop"
	self.nest = self.mode == "nest"
	self.yaw0 = tonumber(o.yaw0) or 0 -- nest: starting yaw of the egg relative to the camera direction
	local fx = o.fx or {}
	self.over = if fx.calm then 0 else tonumber(fx.over) or 1
	self.shake = if fx.calm then 0 else tonumber(fx.shake) or 1
	self.chips = if fx.calm then 0 else tonumber(fx.chips) or 10
	self.calm = fx.calm == true
	self.nRays = tonumber(fx.rays) or 14
	self.leaks = {} -- light out of the cracks
	local now = tonumber(o.now) or os.clock()
	self.clockS, self.clockR, self.rate = now, os.clock(), 1
	self.z = math.clamp(math.floor(tonumber(o.z) or 1), 1, #PEAK)
	self.m = tonumber(o.m) or 1
	self.eyeColor = o.eye or Color3.fromRGB(255, 190, 40)
	self.paintPart = o.paintPart
	self.quick = if o.quick ~= nil then o.quick == true else EggShow.WantQuick(self.z)
	EggShow.Seen[self.z] = (EggShow.Seen[self.z] or 0) + 1
	self.plan = EggShow.GrowPlan(self.z, self.quick, self.m)
	self.k = 1 -- size reached so far
	self.S = 1 -- scale right now (before squash)
	self.hitAt = {} -- [k] = show time of that hit
	-- times
	local f = if self.quick then QUICK_PLOP else 1
	self.tf = f
	self.t0 = now
	self.intro = (if self.mode == "walk" then WALK_T else DROP_T) * f
	self.poopTotal = EggShow.PoopTotal(self.mode, self.quick)
	self.a0 = now + self.intro
	self.squatAt = self.a0 + (if self.mode == "walk" then 0 else WIGGLE_T * f)
	self.popAt = self.squatAt + SQUAT_T * f
	self.turnAt = self.popAt + POP_T * f
	self.hopAt = self.turnAt + TURN_T * f
	self.plopAt = self.hopAt + HOP_T * f
	self.settleAt = self.plopAt + ARC_SUM * f
	if self.nest then
		self.settleAt = now + NEST_T
		self.plopAt = self.settleAt - ARC_SUM * f
	end
	self.events = {}
	self.debris = {}
	self.puffs = {}
	self.cracks = {} -- [n] = { parts }
	self.crackAt = {}
	self.crackBlocks = {} -- { part, lp (unscaled egg space), d }
	self.held = {} -- Vfx handles that stay (floor cracks)
	self.studs = {} -- pop-out studs of the Big hit { part, i, p, d }
	self.dead = false
	self.settled = false
	self.pedH = if self.nest then (tonumber(o.nestH) or 0.5) else 1
	self.ped = nil

	-- egg (hidden until the plop)
	local egg = o.egg :: Model
	self.egg = makeRig(egg)
	groundRig(self.egg, true)
	egg.Parent = nil
	self.eggH = math.max(1, self.egg.hi.Y)
	self.eggR = math.max(0.6, self.egg.hi.X, self.egg.hi.Z, -self.egg.lo.X, -self.egg.lo.Z)
	self.camK = math.clamp(self.eggH / EGG_H, 0.6, 1.7)
	self.shells = {}
	self.eggColors = {}
	for i, p in ipairs(self.egg.parts) do
		local r: CFrame = self.egg.rels[i]
		if p.Transparency < 0.99 or p:GetAttribute("ShellProxy") then -- (proxy: hidden layers of an egg mesh)
			table.insert(self.eggColors, p.Color)
			if math.abs(r.Position.X) < 0.3 and math.abs(r.Position.Z) < 0.3 and math.max(p.Size.X, p.Size.Z) > 0.9 then
				table.insert(self.shells, i)
			end
		end
	end
	if #self.eggColors == 0 then
		self.eggColors = { Color3.new(1, 1, 1) }
	end
	if o.paint and self.m > 1 then
		local list = {}
		for _, d in ipairs((o.paint :: Model):GetDescendants()) do
			if d:IsA("BasePart") then
				table.insert(list, d)
			end
		end
		if #list == #self.egg.parts then -- same builder, same order
			self.paint = list
		end
		self.paintModel = o.paint
	end

	-- monster stand-in
	local Hm, backZ, halfW = 5, 1.5, 1.8
	if o.monster then
		local m = o.monster :: Model
		m.Parent = self.folder
		self.mon = makeRig(m)
		groundRig(self.mon, false)
		Hm = math.max(1, self.mon.hi.Y)
		backZ = math.max(0.5, self.mon.hi.Z)
		halfW = math.max(self.mon.hi.X, -self.mon.lo.X, 0.5)
	end
	self.Hm = Hm
	local c = self.center
	local D = backZ + 4.6 + self.eggR * 0.5
	self.M = c - self.camDir * D - self.right * (0.15 * D)
	self.R = self.M + self.camDir * (backZ * 0.9) + UP * (Hm * 0.3) -- where the egg pops out
	self.walkFrom = self.M - self.right * 11
	-- the place beside the egg; wide ones stand further out and further back
	local far = math.max(0, halfW - 2.4)
	self.P = c - self.right * (MON_SIDE + far) - self.camDir * (MON_BACK + far)
	do
		local b = CFrame.lookAt(self.M, self.M + self.camDir) -- yaw 0 = facing the camera
		local l = b:VectorToObjectSpace(self.right)
		self.walkYaw = math.atan2(-l.X, -l.Z)
		local toEgg = b:VectorToObjectSpace(flat(c - self.P))
		self.lookYaw = math.atan2(-toEgg.X, -toEgg.Z) * 0.45 -- half toward the camera, half toward the egg
	end
	-- egg path
	local eggStartY = math.max(c.Y, self.R.Y - self.eggH * ARC_S[1] * 0.5)
	local rg = Vector3.new(self.R.X, c.Y, self.R.Z)
	self.path = { Vector3.new(self.R.X, eggStartY, self.R.Z) }
	for k = 1, 3 do
		self.path[k + 1] = rg:Lerp(c, ARC_F[k]) + UP * (if k > 1 then self.pedH else 0)
	end

	if self.nest then
		egg.Parent = self.folder
	else
		self:_schedule()
	end
	EggShow.Current = self
	self:Step(now)
	return self
end

-- time since the egg settled, on the plan's scale
function EggShow:T(now: number): number
	return now - self.t0 - self.poopTotal
end

function EggShow:_at(t: number, fn: (any, number) -> (), keep: boolean?)
	table.insert(self.events, { t = t, fn = fn, keep = keep == true, done = false })
end

function EggShow:_schedule()
	if self.mode == "drop" then
		self:_at(self.a0, function(s, t)
			s.sound("egg_land")
			s:_dust(s.M + UP * 0.2, 6, 2.4, t)
		end)
	else
		for k = 1, 3 do
			self:_at(self.t0 + self.intro * k / 3, function(s)
				s.sound("egg_step", 1 + k * 0.04)
			end)
		end
	end
	self:_at(self.squatAt, function(s)
		s.sound("egg_strain")
	end)
	self:_at(self.hopAt, function(s)
		s.sound("egg_hop")
	end)
	self:_at(self.plopAt, function(s, t)
		s:_plop(t)
	end) -- skipped on Settle (Settle parents the egg itself, no plop smoke / sound)
	self:_at(self.plopAt + PED_AT * self.tf, function(s, t)
		s:_buildPedestal(t)
		s.sound("egg_pedestal")
	end, true)
	local tl = self.plopAt
	for k = 1, 3 do
		tl += ARC_T[k] * self.tf
		self:_at(tl, function(s, t)
			s.sound("egg_bounce", 1.45 - k * 0.15, 0.7 + k * 0.15) -- heavier with every bounce: it is growing already
			if k == 1 then
				s:_dust(s.path[k + 1] + UP * 0.15, 5, 1.2, t)
			end
		end)
	end
	self:_at(self.plopAt + HAPPY_AT, function(s)
		s.sound("egg_hop", 1.25)
	end)
	-- the egg clicks into its seat: four studs are pressed in, four dry clicks
	for k = 1, 4 do
		self:_at(self.settleAt + (k - 1) * 0.05, function(s, t)
			s.sound("egg_step", 1.5 + 0.1 * k, 0.9)
			if s.ped and s.ped.seat[k] then
				s.ped.seat[k].at = t
			end
		end)
	end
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
	local sc = 1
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
-- light: soft rays behind the egg, light out of the cracks, the ball of light
----------------------------------------------------------------------------
local function fade(k: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1 - 0.55 * k), NumberSequenceKeypoint.new(0.2, 1 - k), NumberSequenceKeypoint.new(1, 1),
	})
end

function EggShow:_beam(host: Part, color: Color3): any
	local a0, a1, b = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	a0.Parent, a1.Parent = host, host
	b.Attachment0, b.Attachment1 = a0, a1
	b.FaceCamera = true
	b.Segments = 6
	b.Width0, b.Width1 = 0, 0
	a0.CFrame, a1.CFrame = CFrame.identity, CFrame.identity
	b.LightEmission, b.LightInfluence = 0.35, 0
	b.Color = ColorSequence.new(color)
	b.Transparency = fade(0)
	b.Parent = host
	return { b = b, a0 = a0, a1 = a1 }
end

function EggShow:_rayPose(now: number)
	if self.nRays <= 0 or not self.settled then
		return
	end
	local rays = self.rays
	if not rays then
		rays = { t0 = now, list = {}, L = 0, k = 0 }
		rays.host = self:_part("RayHost", Vector3.new(0.2, 0.2, 0.2), CFrame.new(self.center), HOT, nil, 1)
		for i = 1, self.nRays do
			rays.list[i] = self:_beam(rays.host, Color3.new(1, 1, 1))
		end
		self.rays = rays
	end
	-- how bright, how long, how far behind
	local top = self:_pedTop(now)
	local on = outQuad(clamp01((now - rays.t0) / 0.5))
	local k, L, mid, back, dir = 0.34 * on, 0, 0, 0, self.camDir
	if self.rev then
		local a = now - self.revAt
		local h = self:RevealHeight()
		dir = rotY(self.toCam, math.rad(24))
		k = 0.62 + 0.3 * math.exp(-a / 0.35)
		L = (h * 0.6 + 9) * (1 + 0.8 * math.exp(-a / 0.3))
		mid, back = h * 0.5, math.max(self.rev.hi.X - self.rev.lo.X, self.rev.hi.Z - self.rev.lo.Z) * 0.5 + 1.5
	else
		local h = self.eggH * self.S
		mid, back = h * 0.52, self.eggR * self.S * 1.2 + 1
		L = h * 0.5 + 5.5
		local hit = self.hitAt[self.k]
		if hit then
			k += 0.2 * math.exp(-(now - hit) / 0.2)
		end
		local c1 = self.crackAt[1]
		if self.hatched then
			local a = now - self.hatched
			k, L = 0.95, L * (1.9 + 1.6 * outCubic(clamp01(a / 0.15)))
			if self.core then
				k = 0.6 + 0.3 * self.corePulse
				L = h * 0.5 + 7 + 7 * clamp01(a / CORE_T) + 3 * self.corePulse
			end
		elseif c1 then
			local u = clamp01((now - c1) / math.max(0.1, self.plan.burst - self.plan.cracks[1]))
			k += (0.9 - k) * u
			L *= 1 + 0.9 * u * u
		end
	end
	local spin = 0.22 * (now - rays.t0)
	if self.hatched and self.core and not self.calm then
		self.raySpin = (self.raySpin or 0) + 1.6 * math.min(0.1, now - (self.rayNow or now))
	end
	self.rayNow = now
	if self.calm then
		spin = 0
	end
	local pos = self.center + UP * (top + mid) - dir * back
	rays.host.CFrame = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, spin + (self.raySpin or 0))
	if math.abs(L - rays.L) > 0.015 * L then
		rays.L = L
		local n = #rays.list
		for i, r in ipairs(rays.list) do
			local an = i / n * TAU
			local v = Vector3.new(math.cos(an), math.sin(an), 0)
			local l = L * (if i % 2 == 0 then 1 else 0.78)
			r.a0.CFrame, r.a1.CFrame = CFrame.new(v * 0.5), CFrame.new(v * l)
			r.b.Width0, r.b.Width1 = 0.15, TAU / n * (if i % 2 == 0 then 0.6 else 0.42) * l
		end
	end
	k = math.floor(k * 25 + 0.5) / 25
	if k ~= rays.k then
		rays.k = k
		local seq = fade(k)
		for _, r in ipairs(rays.list) do
			r.b.Transparency = seq
		end
	end
	if self.hatched and not rays.tinted then
		rays.tinted = true
		local c = ColorSequence.new(self:_glow(now):Lerp(Color3.new(1, 1, 1), if self.I >= 2 then 0.25 else 0.5))
		for i, r in ipairs(rays.list) do
			if i % 2 == 0 then
				r.b.Color = c
			end
		end
	end
end

-- light that shoots out of a crack block
function EggShow:_leak(b: any, now: number, n: number)
	if not self.leakHost then
		self.leakHost = self:_part("RayHost", Vector3.new(0.2, 0.2, 0.2), CFrame.new(self.center), HOT, nil, 1)
	end
	local e = self:_beam(self.leakHost, HOT:Lerp(self:_glow(now), 0.3))
	e.lp, e.d, e.t0, e.len = b.lp, b.d, now, self.rng:NextNumber(3.6, 5) + 0.7 * n
	e.b.Transparency = fade(0.85)
	table.insert(self.leaks, e)
end

function EggShow:_leakPose(now: number)
	if #self.leaks == 0 or not self.egg then
		return
	end
	local cf, S = self.eggCF, self.egg.S
	local mid = cf * Vector3.new(0, self.eggH * 0.5 * S.Y, 0)
	local burst = self.t0 + self.poopTotal + self.plan.burst
	for _, e in ipairs(self.leaks) do
		local wp = cf * Vector3.new(e.lp.X * S.X, e.lp.Y * S.Y, e.lp.Z * S.Z)
		-- away from the middle of the egg as the camera sees it, so that every beam is seen from the side
		local o = wp - mid
		local flatO = o - self.camDir * o:Dot(self.camDir)
		local d = (if flatO.Magnitude > 0.05 then flatO.Unit else UP) + self.camDir * 0.35
		local g = outBack(clamp01((now - e.t0) / 0.16)) * (1 + 0.6 * clamp01(1 - (burst - now) / 0.4))
		local l = e.len * self.S * g
		local base = self.center
		e.a0.CFrame, e.a1.CFrame = CFrame.new(wp - base), CFrame.new(wp + d.Unit * l - base)
		e.b.Width0, e.b.Width1 = 0.22 * self.S, 0.34 * l
	end
end

function EggShow:_dropLight(all: boolean?)
	if self.leakHost then
		self.leakHost:Destroy()
	end
	self.leakHost, self.leaks = nil, {}
	if self.core then
		for _, q in ipairs(self.core.list) do
			q.p:Destroy()
		end
		self.core = nil
	end
	if all and self.rays then
		self.rays.host:Destroy()
		self.rays = nil
	end
end

-- a rare or huge one: the shell is gone and a ball of light hangs there. It swells with three heartbeats.
function EggShow:_coreStart(now: number)
	local c = self:_glow(now)
	local core = { t0 = now, at = self.hatchPos, r = self.eggH * 0.5 * self.S, list = {}, beat = 0 }
	local function add(name: string, kind: string, color: Color3, tr: number): any
		local p = self:_part(name, Vector3.one, CFrame.new(core.at), color, Enum.Material.Neon, tr)
		p.Shape = if kind == "ball" then Enum.PartType.Ball else Enum.PartType.Block
		local q = { p = p, kind = kind, i = #core.list, a = self.rng:NextNumber(0, TAU), y = self.rng:NextNumber(-0.8, 0.8) }
		table.insert(core.list, q)
		return q
	end
	add("Core", "ball", HOT, 0).mid = true
	core.n = if self.nRays >= 14 then 10 else 7
	for i = 1, core.n do
		add("CoreCloud", "ball", if i % 2 == 0 then c:Lerp(HOT, 0.45) else c, 0.3).a = i / core.n * TAU
	end
	add("CoreHalo", "ball", c, 0.8).halo = true
	if not self.calm then
		for i = 1, if self.nRays >= 14 then 18 else 9 do
			add("Spark", "spark", if i % 2 == 0 then HOT else c:Lerp(HOT, 0.3), 0)
		end
	end
	self.core, self.corePulse = core, 0
end

function EggShow:_corePose(now: number)
	local core = self.core
	if not core then
		return
	end
	local a = now - core.t0
	local u = clamp01(a / CORE_T)
	local pulse = 0
	for i, at in ipairs({ 0.12, 0.46, 0.78 }) do
		if a >= at then
			pulse = math.exp(-(a - at) / 0.13)
			if core.beat < i then
				core.beat = i
				self.sound("egg_strain", 0.9 + 0.35 * i, 1.4)
				self.sound("egg_bounce", 0.5 + 0.1 * i, 1.3)
			end
		end
	end
	self.corePulse = pulse
	local R = core.r * (0.42 + 0.62 * u * u) * (1 + (if self.calm then 0 else 0.2) * pulse)
	if u > 0.93 then
		R *= 1 - 0.45 * (u - 0.93) / 0.07 -- sucks itself in, then the white
	end
	local jit = if self.calm then Vector3.zero else (self.right * math.sin(now * 71) + UP * math.sin(now * 59)) * (0.05 + 0.16 * u)
	local parts, cfs = {}, {}
	for _, q in ipairs(core.list) do
		local size, pos
		if q.mid then
			size, pos = 1.35 * R, core.at + self.camDir * (0.6 * R)
		elseif q.halo then
			size, pos = 3.3 * R, core.at - self.camDir * R
		elseif q.kind == "ball" then
			local an = q.a + now * 0.9
			size = R * (0.85 + 0.22 * math.sin(now * 8 + q.i * 2.3))
			pos = core.at + (self.right * math.cos(an) + UP * math.sin(an)) * (R * (0.62 + 0.1 * math.sin(now * 6 + q.i * 1.7)))
		else -- sparks fall into it on a spiral
			local v = (a * 1.7 + q.i * 0.137) % 1
			local an = q.a + 3 * v
			size = 0.5 * self.S * (1 - 0.6 * v) * math.min(1, v * 6)
			pos = core.at + (self.right * math.cos(an) + UP * math.sin(an)) * (R + core.r * 2.6 * (1 - v) * (1 - v)) + self.camDir * (q.y * R)
		end
		q.p.Size = Vector3.one * math.max(0.05, size)
		table.insert(parts, q.p)
		table.insert(cfs, CFrame.new(pos + jit) * CFrame.Angles(0, 0, if q.kind == "spark" then now * 5 + q.a else 0))
	end
	moveParts(parts, cfs)
end

-- the shell turns white hot just before the burst (h 0..1)
function EggShow:_heat(h: number)
	h = math.floor(h * 6 + 0.5) / 6
	if h == (self.heat or 0) or not self.egg then
		return
	end
	self.heat = h
	self.cold = self.cold or {}
	for i, p in ipairs(self.egg.parts) do
		if p.Name ~= "CrackLight" and p.Transparency < 0.9 then
			self.cold[i] = self.cold[i] or p.Color
			p.Color = self.cold[i]:Lerp(HOT, 0.92 * h)
			if h > 0.6 then
				p.Material = Enum.Material.Neon
			end
		end
	end
end

----------------------------------------------------------------------------
-- poop events
----------------------------------------------------------------------------
function EggShow:_plop(t: number)
	if self.egg and self.egg.model then
		self.egg.model.Parent = self.folder
	end
	self.sound("egg_plop")
	-- cartoon smoke ring in the plane facing the camera
	local R = self.R + self.camDir * 0.6
	for k = 1, 9 do
		local a = (k / 9) * TAU
		self:_puff(R, self.right * math.cos(a) + UP * math.sin(a), 2.2, t, 0.36, 0.55, 1.05)
	end
	-- a few bouncing LEGO bits in the egg colours
	for _ = 1, 5 do
		local col = self.eggColors[self.rng:NextInteger(1, #self.eggColors)]
		local v = self.camDir * self.rng:NextNumber(2, 5) + self.right * self.rng:NextNumber(-4, 4) + UP * self.rng:NextNumber(6, 10)
		self:_bit(Vector3.new(0.6, 0.36, 0.4), CFrame.new(R), col, v, t, 0.8, { rest = 0.45 })
	end
end

function EggShow:_poof(t: number)
	if not self.mon then
		return
	end
	local p = self.monPos + UP * (self.Hm * 0.5)
	local k = math.sqrt(self.Hm / 5)
	for _ = 1, 10 do
		local d = Vector3.new(self.rng:NextNumber(-1, 1), self.rng:NextNumber(-0.3, 1), self.rng:NextNumber(-1, 1))
		if d.Magnitude < 0.05 then
			d = UP
		end
		self:_puff(p, d.Unit, self.rng:NextNumber(1.5, 3) * k, t, 0.5, 0.8 * k, 1.8 * k)
	end
	self.sound("egg_poof")
	if self.mon.model then
		self.mon.model:Destroy()
	end
	self.mon = nil
end

-- pedestal, always built for a Normal egg: two stone halves, a band in the rarity colour, four corner plates on top with
-- one stud each that the egg presses in. Nothing glows.
function EggShow:_buildPedestal(t: number)
	if self.ped then
		return
	end
	local band = self:_glow(t)
	local ped = { t0 = t, list = {}, seat = {} }
	local function add(name: string, size: Vector3, pos: Vector3, col: Color3, half: number, corner: any?): any
		local p = self:_part(name, size, CFrame.new(self.center), col, Enum.Material.Plastic, 0, true)
		local e = { part = p, size = size, pos = pos, half = half, corner = corner }
		table.insert(ped.list, e)
		return e
	end
	for _, s in ipairs({ -1, 1 }) do
		add("PedBase", Vector3.new(3.2, 0.5, 6.4), Vector3.new(s * 1.6, 0.25, 0), STONE, s)
		add("PedBand", Vector3.new(2.95, 0.14, 5.9), Vector3.new(s * 1.475, 0.57, 0), band, s)
		for _, k in ipairs({ -1, 1 }) do
			add("PedTop", Vector3.new(2.8, 0.36, 2.8), Vector3.new(s * 1.4, 0.82, k * 1.4), if s * k > 0 then STONE_HI else STONE_HI:Lerp(STONE, 0.25), s, { x = s, z = k })
		end
	end
	for i, q in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		ped.seat[i] = add("PedSeat", Vector3.new(0.7, 0.4, 0.7), Vector3.new(q[1] * 2.2, 1.12, q[2] * 2.2), STONE_LO, q[1], { x = q[1], z = q[2] })
	end
	self.ped = ped
end

----------------------------------------------------------------------------
-- growth: what a hit does besides the scale (that is EggShow.ScaleAt)
----------------------------------------------------------------------------
local function shade(c: Color3, f: number): Color3
	return if f >= 0 then c:Lerp(Color3.new(1, 1, 1), f) else c:Lerp(Color3.new(0, 0, 0), -f)
end

-- egg space direction from the axis toward the camera
function EggShow:_camTheta(): number
	local cf = self.eggCF
	if not cf then
		return 0
	end
	local l = cf:VectorToObjectSpace(self.camDir)
	return math.atan2(l.X, -l.Z)
end

function EggShow:_shellColor(y: number): Color3
	for _, i in ipairs(self.shells) do
		if math.abs(self.egg.rels[i].Position.Y - y) <= self.egg.sizes[i].Y * 0.5 + 0.02 then
			return self.egg.parts[i].Color
		end
	end
	return self.eggColors[1]
end

-- one part in the egg's own space; posed with the shell
function EggShow:_eggPart(name: string, size: Vector3, rel: CFrame, color: Color3): number
	local p = self:_part(name, size, CFrame.new(self.center), color, Enum.Material.Plastic, 0, true)
	addToRig(self.egg, p, rel)
	self.egg.dirty = true
	return #self.egg.parts
end

local STUDS = { { -72, 0.13 }, { 28, 0.17 }, { -30, 0.27 }, { 78, 0.33 }, { -62, 0.47 }, { 44, 0.55 }, { -20, 0.66 }, { 62, 0.76 } }
function EggShow:_popStuds(t: number)
	local th0 = self:_camTheta()
	for i, q in ipairs(STUDS) do
		local th, y = th0 + math.rad(q[1]), q[2] * self.eggH
		local d = Vector3.new(math.sin(th), 0, -math.cos(th))
		local p = Vector3.new(0, y, 0) + d * (self:_surface(y, d) - 0.12)
		local col = shade(self:_shellColor(y), if i % 2 == 0 then 0.3 else -0.25)
		local at = self:_eggPart("PopStud", Vector3.new(0.7, 0.5, 0.7), CFrame.lookAt(p, p + d), col)
		table.insert(self.studs, { i = at, p = p, d = d, t0 = t + 0.02 * i })
	end
end

-- the bands above the lower third get thinner: dark gaps show between them
function EggShow:_strain(t: number)
	self.strainAt = t
	self.bands = {}
	local seen = {}
	local top = 0
	for _, i in ipairs(self.shells) do
		local y, sz = self.egg.rels[i].Position.Y, self.egg.sizes[i]
		top = math.max(top, y)
		if y > self.eggH * 0.3 and self.egg.parts[i].Transparency < 0.5 then
			table.insert(self.bands, { i = i, h = sz.Y })
			local key = math.floor(y * 10 + 0.5)
			local e = seen[key] or { y = y, h = sz.Y, r = 0 }
			e.r = math.max(e.r, sz.X * 0.5, sz.Z * 0.5)
			seen[key] = e
		end
	end
	local n = 0
	for _, e in pairs(seen) do
		if e.y < top - 0.01 and n < 7 then
			n += 1
			for k = 0, 1 do
				local w = Vector3.new(e.r * 1.88, 0.3, e.r * 1.28)
				self:_eggPart("Core", if k == 0 then w else Vector3.new(w.Z, 0.3, w.X), CFrame.new(0, e.y + e.h * 0.5, 0), CRACK_DARK)
			end
		end
	end
end

function EggShow:_openEye(t: number)
	local th = self:_camTheta()
	local y = 0.56 * self.eggH
	local d = Vector3.new(math.sin(th), 0, -math.cos(th))
	local p = Vector3.new(0, y, 0) + d * (self:_surface(y, d) - 0.05)
	local cf = CFrame.lookAt(p, p + d)
	local lid = shade(self:_shellColor(y), 0.12)
	local e = { t0 = t, cf = cf, parts = {} }
	local function add(name: string, size: Vector3, z: number, col: Color3)
		local i = self:_eggPart(name, size, cf * CFrame.new(0, 0, -z), col)
		e.parts[name] = { i = i, size = size, z = z }
	end
	add("Socket", Vector3.new(2.1, 1.5, 0.3), 0.06, CRACK_DARK)
	add("White", Vector3.new(1.7, 1.1, 0.24), 0.16, Color3.fromRGB(240, 236, 222))
	add("Iris", Vector3.new(0.72, 0.9, 0.2), 0.24, self.eyeColor)
	add("Pupil", Vector3.new(0.26, 0.7, 0.16), 0.32, CRACK_DARK)
	add("LidUp", Vector3.new(2.3, 0.86, 0.3), 0.34, lid)
	add("LidDown", Vector3.new(2.3, 0.86, 0.3), 0.34, shade(lid, -0.2))
	self.eye = e
	self.sound("egg_strain", 0.6)
end

-- the real size's own marks. quiet = the state only (a tap jumped over it)
function EggShow:_mark(k: number, t: number, quiet: boolean)
	local ped = self.ped
	if k == 2 then
		self:_popStuds(t)
		if not quiet then
			for i = 1, 4 do
				self:_at(t + 0.02 * i, function(s)
					s.sound("egg_step", 1.3 + 0.12 * i, 0.8)
				end)
			end
		end
	elseif k == 3 then
		if ped then
			ped.bendAt = t
		end
		if not quiet then
			self.sound("egg_pedestal", 0.9)
		end
	elseif k == 4 then
		self:_strain(t)
		if ped then
			ped.splitAt = t
		end
		if not quiet then
			self.sound("egg_crack", 0.6, 0.6)
		end
	elseif k == 5 then
		if ped then
			ped.crushAt = t
			table.insert(self.held, self.vfx("FloorCracks", self.center, 9) or nil)
			if self.chips > 0 then
				for i = 1, if quiet then 0 else 6 do
					local a = i / 6 * TAU + 0.4
					local d = Vector3.new(math.cos(a), 0, math.sin(a))
					self:_bit(Vector3.new(0.9, 0.6, 0.7), CFrame.new(self.center + d * 3 + UP * 0.5), if i % 2 == 0 then STONE else STONE_HI,
						d * self.rng:NextNumber(5, 8) + UP * self.rng:NextNumber(7, 11), t, 1.2, { rest = 0.3, fade = 0.8 })
				end
			end
		end
		if not quiet then
			self.sound("egg_burst", 0.8)
		end
	elseif k == 6 then
		self.shoveAt = t
		if not quiet and self.mon then
			self.sound("egg_hop", 0.7)
		end
	elseif k == 7 then
		if not quiet then
			self.knockAt = if self.z == 7 and self.shake > 0 then t else nil
			if self.knockAt then
				self.vfx("LensHit")
			end
			self.sound("dice_void", 1)
		end
	elseif k == 8 and not quiet then
		self.sound("egg_burst", 0.6)
	end
end

-- all hits up to size k (they happen by themselves in Step; calling this again does nothing)
function EggShow:Grow(k: number, now: number)
	if self.dead or self.hatched or not self.egg then
		return
	end
	if not self.settled then
		self:Settle(now)
	end
	k = math.min(math.floor(k), self.z)
	while self.k < k do
		local n = self.k + 1
		local quiet = self.plan.jump == true and n < k
		self.k = n
		self.hitAt[n] = now
		self:_mark(n, now, quiet)
		if not quiet then
			local top = self.center + UP * self:_pedTop(now)
			local r = self.eggH * 0.5 * PEAK[n] * math.min(1, 0.6 + 0.4 * self.over)
			self.vfx("EggGrow", top + UP * r * 0.95, r, n, { ground = self.center.Y, chips = self.chips, colors = self.eggColors, last = n == self.z })
			self.sound("egg_bounce", 0.6 * EggShow.Thud[n], 1.3)
			self:_at(now + 0.18, function(s)
				s.sound("egg_land", EggShow.Thud[n], 1 + 0.06 * n)
			end)
		end
	end
	self:_eggPose(now) -- new parts of the shell go to their place at once
end

-- a tap: the true size right now, with one full hit
function EggShow:Jump(now: number)
	if self.dead or self.hatched or not self.egg then
		return
	end
	if not self.settled then
		self:Settle(now)
	end
	local t = self:T(now)
	if self.plan.jump or (t >= self.plan.last and self.k >= self.z) then
		return
	end
	self.plan = EggShow.JumpPlan(self.z, t, self.S, self.m)
	self:Grow(self.z, now)
	self:_paintAll(now)
	self:Step(now)
end

-- the mutation: its colours run up the shell from the foot
function EggShow:_paintAll(t: number)
	if self.m > 1 and not self.paintAt then
		self.paintAt = t
		self.vfx("EggPaint", self.center + UP * (self:_pedTop(t) + self.eggH * self.S * 0.5), self.eggR * self.S)
		self.sound("dice_gold", 1.1)
	end
end

function EggShow:_paintStep(now: number)
	local egg = self.egg
	if not self.paintAt or self.paintDone or not egg then
		return
	end
	local u = clamp01((now - self.paintAt) / 0.25)
	local line = u * self.eggH * 1.05
	self.painted = self.painted or {}
	if self.paint then
		for i, src in ipairs(self.paint) do
			local p = egg.parts[i]
			if not self.painted[i] and p and egg.rels[i].Position.Y <= line then
				self.painted[i] = true
				p.Color, p.Material, p.Transparency, p.Reflectance = src.Color, src.Material, src.Transparency, src.Reflectance
				if self.paintPart then
					pcall(self.paintPart, p, src)
				end
			end
		end
	end
	if u >= 1 then
		self.paintDone = true
		if self.paint then
			self.eggColors = {}
			for _, i in ipairs(self.shells) do
				table.insert(self.eggColors, egg.parts[i].Color)
			end
			for n, q in ipairs(self.studs) do
				egg.parts[q.i].Color = shade(self:_shellColor(q.p.Y), if n % 2 == 0 then 0.3 else -0.25)
			end
		end
	end
end

----------------------------------------------------------------------------
-- skip / cracks / hatch / reveal
----------------------------------------------------------------------------
-- jump straight to the settled Normal egg on its pedestal
function EggShow:Settle(now: number)
	if self.dead or self.settled then
		return
	end
	local endT = self.t0 + self.poopTotal
	local d = endT - now
	if d > 0 then
		-- shift the whole timeline back so `now` is the end of the poop
		for _, k in ipairs({ "t0", "a0", "squatAt", "popAt", "turnAt", "hopAt", "plopAt", "settleAt" }) do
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
		if not e.done and e.t < self.settleAt - 1e-3 then -- (the clicks of the seat come after this)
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
	self.path = nil
	self:Step(now)
end

-- crack line n (1..3): dark blocks in a zig-zag on the camera side of the egg + chips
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
	if self.k < self.z or not self.settled then
		self:Jump(now) -- never crack an egg that has not reached its size
	end
	self:_paintAll(now)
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
	local th00 = self:_camTheta()
	local H = self.eggH
	local step, blk = 0.42, 0.46
	local zig = { 0, 1, 1, 0, -1, -1 }
	local light = HOT:Lerp(self:_glow(now), 0.35)
	local made = {}
	for _, seg in ipairs(CRACK_PATHS[n]) do
		local th0, y0, th1, y1 = math.rad(seg[1]), seg[2] * H, math.rad(seg[3]), seg[4] * H
		local arc = math.abs(th1 - th0) * self.eggR + math.abs(y1 - y0)
		local cnt = math.max(2, math.floor(arc / step + 0.5))
		local vertical = math.abs(y1 - y0) > math.abs(th1 - th0) * self.eggR
		for j = 0, cnt do
			local u = j / cnt
			local th = th00 + th0 + (th1 - th0) * u
			local y = y0 + (y1 - y0) * u
			local z = zig[(j % #zig) + 1] * 0.24
			if vertical then
				th += z / self.eggR
			else
				y += z
			end
			local d = Vector3.new(math.sin(th), 0, -math.cos(th))
			local lp = Vector3.new(0, y, 0) + d * (self:_surface(y, d) - 0.1)
			local i = self:_eggPart("Crack", Vector3.new(blk, blk, blk), CFrame.new(lp), CRACK_DARK)
			table.insert(made, { part = self.egg.parts[i], lp = lp, d = d })
			-- the light inside
			local q = self:_eggPart("CrackLight", Vector3.new(blk, blk, blk) * 0.72, CFrame.new(lp + d * 0.13), light)
			self.egg.parts[q].Material = Enum.Material.Neon
			table.insert(self.crackBlocks, made[#made])
		end
	end
	self.cracks[n] = made
	for j = 1, if self.nRays >= 14 then 3 elseif self.nRays > 0 then 2 else 0 do
		self:_leak(made[math.clamp(math.floor((j - 0.5) / 3 * #made) + 1, 1, #made)], now, n)
	end
	local mid = self.center + UP * (self:_pedTop(now) + H * self.S * 0.55)
	self.vfx("EggCrack", mid, n, H * self.S * 0.42, self:_glow(now))
	-- chips
	local eggCF = self.eggCF or CFrame.new(self.center)
	local S = self.egg.S
	local g = self.S
	for _ = 1, math.min(3 + self.I, math.ceil(self.chips * 0.6)) do
		local b = made[self.rng:NextInteger(1, #made)]
		local wp = eggCF * Vector3.new(b.lp.X * S.X, b.lp.Y * S.Y, b.lp.Z * S.Z)
		local wd = eggCF:VectorToWorldSpace(b.d)
		local v = wd * self.rng:NextNumber(4, 7) + UP * self.rng:NextNumber(5, 9) + self.right * self.rng:NextNumber(-2, 2)
		local col = self.eggColors[self.rng:NextInteger(1, #self.eggColors)]
		local s = self.rng:NextNumber(0.3, 0.5) * g
		self:_bit(Vector3.new(s, s * 0.8, s), CFrame.new(wp), col, v * math.sqrt(g), now, 0.75,
			{ floor = self.center.Y + self:_pedTop(now), rest = 0.35, g = 45 })
	end
	self:_eggPose(now)
	self:_leakPose(now)
end

function EggShow:Hatch(now: number)
	if self.dead or self.hatched then
		return
	end
	if self.egg and (self.k < self.z or not self.settled) then
		self:Jump(now)
	end
	self:_paintAll(now)
	self.paintAt = self.paintAt and now - 1
	self:_paintStep(now)
	self.hatched = now
	local I = self.I
	local sc = self.S -- the burst is as big as the egg is right now
	local glow = self:_glow(now)
	local top = self:_pedTop(now)
	local eggCF = self.eggCF or CFrame.lookAt(self.center + UP * top, self.center + UP * top + self.toCam)
	local S = self.egg and self.egg.S or Vector3.one
	local mid = eggCF * Vector3.new(0, self.eggH * 0.5 * S.Y, 0)
	self.hatchPos = mid
	self.vfx("EggBurst", mid, self.eggH * 0.5 * sc, { color = glow, colors = self.eggColors, level = I, z = self.z, ground = self.center.Y, soft = true })
	if I >= 2 then
		self.sound("egg_burst")
	end
	-- the egg bursts into its LEGO bricks: perimeter bricks per shell layer
	if self.egg then
		local layers = {}
		for _, i in ipairs(self.shells) do
			local r: CFrame = self.egg.rels[i]
			local key = math.floor(r.Position.Y + 0.5) -- (one row of bricks per stud of height)
			if not layers[key] then
				layers[key] = { y = r.Position.Y, h = math.max(0.6, self.egg.sizes[i].Y), col = self.cold and self.cold[i] or self.egg.parts[i].Color }
			end
		end
		local per = if self.chips <= 3 then 4 else 5 + I
		local floorY = self.center.Y
		for _, L in pairs(layers) do
			for k = 1, per do
				local th = (k + self.rng:NextNumber(-0.3, 0.3)) / per * TAU
				local d = Vector3.new(math.sin(th), 0, -math.cos(th))
				local lp = Vector3.new(0, L.y, 0) + d * math.max(0, self:_surface(L.y, d) - 0.3)
				local wp = eggCF * Vector3.new(lp.X * S.X, lp.Y * S.Y, lp.Z * S.Z)
				local wd = eggCF:VectorToWorldSpace(d)
				local v = wd * self.rng:NextNumber(11, 19) * (1 + 0.15 * I) + UP * self.rng:NextNumber(7, 15) * (1 + 0.1 * I)
				v -= self.camDir * (0.85 * math.max(0, v:Dot(self.camDir))) -- (not into the lens)
				local col = L.col
				if self.rng:NextNumber() < (if self.nest then 0.6 else 0.25) then -- (scales, ribbons, crown fly too)
					col = self.eggColors[self.rng:NextInteger(1, #self.eggColors)]
				end
				self:_bit(Vector3.new(1.0 * sc, math.max(0.3 * sc, L.h * S.Y), 0.7 * sc), CFrame.lookAt(wp, wp + wd), col,
					v * math.sqrt(sc), now, self.rng:NextNumber(0.9, 1.3) + 0.1 * I, { floor = floorY, rest = 0.35, g = 55 })
			end
		end
		-- crack blocks fly too
		for i, b in ipairs(self.crackBlocks) do
			if i % 2 == 0 then
				local wp = eggCF * Vector3.new(b.lp.X * S.X, b.lp.Y * S.Y, b.lp.Z * S.Z)
				local wd = eggCF:VectorToWorldSpace(b.d)
				local v = wd * self.rng:NextNumber(7, 12) + UP * self.rng:NextNumber(6, 12)
				self:_bit(b.part.Size, CFrame.new(wp), b.part.Color, v * math.sqrt(sc), now, 0.8, { floor = floorY })
			end
		end
		self:_dropEgg()
	end
	self:_dropLight()
	self:_poof(now)
	local size = self.cfg and self.cfg.Sizes and self.cfg.Sizes[self.z]
	self.sc = (size and tonumber(size.scale)) or EggShow.Scales[self.z] -- from here on: the monster's scale
	if select(2, EggShow.HatchTiming(self.rarity, self.z)) > 0 then
		self:_coreStart(now)
	end
	self:Step(now)
end

function EggShow:_confetti(now: number, mid: Vector3)
	local I, sc = self.I, self.sc
	if self.rarity >= 3 and self.chips > 0 then
		for _ = 1, 16 + 14 * I do
			local col = Color3.fromHex(CONFETTI[self.rng:NextInteger(1, #CONFETTI)])
			local a = self.rng:NextNumber(0, TAU)
			local v = Vector3.new(math.cos(a), 0, math.sin(a)) * self.rng:NextNumber(3, 10) + UP * self.rng:NextNumber(11, 20)
			self:_bit(Vector3.new(0.5, 0.06, 0.34) * sc, CFrame.new(mid), col, v * math.sqrt(sc), now, 1.8,
				{ g = 16, rest = 0, fade = 0.7, studs = false, material = Enum.Material.SmoothPlastic, flutter = 0.6 * sc, name = "Confetti" })
		end
	end
end

-- the egg, everything that was put on it, and the unused mutation model
function EggShow:_dropEgg()
	if self.egg then
		for _, p in ipairs(self.egg.parts) do
			p:Destroy()
		end
		if self.egg.model then
			self.egg.model:Destroy()
		end
	end
	if self.paintModel then
		self.paintModel:Destroy()
	end
	self.egg, self.eye, self.bands, self.paint, self.paintModel = nil, nil, nil, nil, nil
	self.studs, self.cracks, self.crackBlocks = {}, {}, {}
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
	self:_dropLight()
	self.rev = makeRig(model)
	self.revAt = now
	self:_confetti(now, self.center + UP * (self:_pedTop(now) + self:RevealHeight() * 0.5))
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
	local pos = self.M
	local yaw, roll, q, look = 0, 0, 0, 0
	local f = self.tf
	local t = now - self.t0
	if t < self.intro then
		local u = clamp01(t / self.intro)
		if self.mode == "drop" then
			pos = self.M + UP * (8 * (1 - u * u))
			yaw = (1 - u) * math.pi * 0.5
			q = -0.15 * (1 - u) -- stretched while falling
		else
			pos = self.walkFrom:Lerp(self.M, outQuad(u)) + UP * (math.abs(math.sin(u * math.pi * 3)) * 0.5)
			yaw = self.walkYaw * (1 - inOut(clamp01((u - 0.6) / 0.4)))
			roll = math.sin(u * math.pi * 3) * 0.12
		end
	elseif now < self.squatAt then
		-- lands, faces the camera, wiggles
		local w = clamp01((now - self.a0) / (WIGGLE_T * f))
		roll = 0.1 * math.sin(TAU * 2 * w) * math.sin(math.pi * w)
		q = boing(now - self.a0, 0.24, 0.08, 30)
	elseif now < self.popAt then
		local s = clamp01((now - self.squatAt) / (SQUAT_T * f))
		q = 0.3 * outQuad(s) + 0.025 * math.sin(70 * now) * s -- strain
	elseif now < self.turnAt then
		local u = clamp01((now - self.popAt) / (POP_T * f))
		q = 0.3 + (-0.2 - 0.3) * outQuad(u)
		pos += UP * (0.3 * math.sin(math.pi * u))
	elseif now < self.hopAt then
		local u = clamp01((now - self.turnAt) / (TURN_T * f))
		yaw = math.pi * inOut(u)
		q = -0.2 * (1 - u)
		pos += UP * (0.35 * math.sin(math.pi * u))
	elseif now < self.plopAt then
		local u = clamp01((now - self.hopAt) / (HOP_T * f))
		yaw = math.pi
		pos += UP * (4 * 1.3 * u * (1 - u))
		q = -0.14 * math.sin(math.pi * u)
	else
		-- two hops to its place beside the egg, turning to look at it
		local dur = ARC_SUM * f - HAPPY_AT * f
		local a = now - self.plopAt - HAPPY_AT * f
		local u = clamp01(a / dur)
		local v = (u * 2) % 1
		pos = self.M:Lerp(self.P, u) + UP * (if u > 0 and u < 1 then 4 * 1.1 * v * (1 - v) else 0)
		yaw = math.pi + (self.lookYaw - math.pi) * inOut(u)
		q = if a < 0 then boing(a + HAPPY_AT, 0.32, 0.1, 26) elseif u < 1 then -0.12 * math.sin(math.pi * v) else boing(a - dur, 0.24, 0.09, 28)
		-- every hit makes it duck; it looks up as the egg gets bigger than itself
		local h = self.hitAt[self.k]
		if h then
			q += boing(now - h, 0.1 + 0.02 * self.k, 0.12, 24)
			look = math.min(0.3, 0.06 * (self.k - 1))
		end
		if self.shoveAt then -- Gigantic: the shell pushes it aside, two hops
			local s = clamp01((now - self.shoveAt - 0.03) / 0.36)
			local w = (s * 2) % 1
			pos += -self.right * (3 * outQuad(s)) + UP * (if s > 0 and s < 1 then 4 * 0.9 * w * (1 - w) else 0)
			roll = -0.16 * math.sin(math.pi * s)
		end
	end
	self.monPos = pos
	local cf = CFrame.lookAt(pos, pos + self.camDir) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(look, 0, roll)
	poseRig(mon, cf, squash(q))
end

-- height of the pedestal's top over the ground right now
function EggShow:_pedTop(now: number): number
	if self.nest then
		return self.pedH
	elseif not self.ped then
		return 0
	end
	local ped = self.ped
	local h = self.pedH * outBack(clamp01((now - ped.t0) / PED_T))
	if ped.crushAt then
		h += (0.25 - h) * inOut(clamp01((now - ped.crushAt) / 0.08))
	end
	return h
end

function EggShow:_eggPose(now: number)
	local egg = self.egg
	if not egg or not egg.model or not egg.model.Parent then
		return
	end
	local c = self.center
	local pos, tilt, roll, S
	local a = now - self.plopAt
	local spin = 0
	if not self.settled and not self.nest then
		-- flight + bounces toward the camera, bigger with every landing
		pos, tilt, roll = c, 0, 0
		local es, q, acc = 1, 0, 0
		for k = 1, 3 do
			local T = ARC_T[k] * self.tf
			if a < acc + T or k == 3 then
				local u = clamp01((a - acc) / T)
				pos = self.path[k]:Lerp(self.path[k + 1], u) + UP * (4 * ARC_H[k] * u * (1 - u))
				tilt = 0.2 * math.sin(math.pi * u) * (ARC_H[k] / ARC_H[1])
				es = ARC_S[k] + (ARC_S[k + 1] - ARC_S[k]) * u
				if k > 1 then
					q = 0.22 * math.max(0, 1 - u * 5)
				end
				break
			end
			acc += T
		end
		self.S = es
		S = squash(if self.calm then 0 else q, es)
	else
		local t = self:T(now)
		local s, y, ti = EggShow.ScaleAt(self.plan, t, self.over)
		if self.nest and t < 0 then
			s = 1
		end
		self.S = s
		tilt = 0
		roll = math.rad(ti * 6)
		pos = c + UP * self:_pedTop(now)
		if not self.calm and not self.nest and t < 0.35 and self.k == 1 then
			y *= 1 - boing(t, 0.1, 0.07, 32) -- it sits down
		end
		if not self.nest then
			local stop = if self.eye then self.eye.t0 else math.huge
			spin = SPIN * math.min(math.max(0, t), (self.crackAt[1] or math.huge) - self.t0 - self.poopTotal, stop - self.t0 - self.poopTotal)
		end
		-- it never stands quite still: a slow rock from foot to foot
		if not self.calm and t > 0 then
			roll += math.rad(3.5) * math.sin(t * 5.2) * clamp01(t / 0.4)
		end
		-- cracks: a hop each, then it swells, shakes, turns white hot, sucks itself in
		local c1, c3 = self.crackAt[1], self.crackAt[3]
		if c1 then
			local n = 0
			for k = 1, 3 do
				local ct = self.crackAt[k]
				if ct and now >= ct then
					n = k
					s *= 1 + 0.05 * math.exp(-(now - ct) / 0.08)
					if not self.calm then
						local v = clamp01((now - ct) / 0.2)
						pos += UP * (4 * (0.3 + 0.18 * k) * s * v * (1 - v))
						roll += math.rad(9 + 2 * k) * (if k % 2 == 0 then -1 else 1) * math.sin(math.pi * v) * (1 - 0.3 * v)
						y *= 1 - boing(now - ct - 0.2, 0.09, 0.06, 34)
					end
				end
			end
			if c3 then
				local left = self.plan.burst - t
				local u = clamp01((now - c3) / math.max(0.05, self.plan.burst - self.plan.cracks[3]))
				s *= 1 + 0.17 * u * u
				if not self.calm then
					pos += (self.right * math.sin(now * 83) + UP * (0.6 * math.abs(math.sin(now * 67)))) * ((0.05 + 0.13 * u) * s)
					roll += (0.02 + 0.03 * u) * math.sin((now - c1) * 46)
				end
				if left < 0.07 then
					s *= 1 - 0.2 * clamp01(1 - left / 0.07)
				end
				self:_heat(clamp01(1 - (left - 0.04) / 0.26))
			end
		end
		local w = s / math.sqrt(y)
		S = Vector3.new(w, s * y, w)
	end
	local cf = CFrame.lookAt(pos, pos + self.camDir) * CFrame.Angles(tilt, 0, roll) * CFrame.Angles(0, spin - CAM_SIDE, 0)
	if self.nest and self.yaw0 ~= 0 then
		cf *= CFrame.Angles(0, self.yaw0 * (1 - inOut(clamp01((now - self.t0) / (NEST_T * 0.8)))), 0)
	end
	self.eggCF = cf
	-- the parts that live on the shell
	for _, q in ipairs(self.studs) do
		local u = clamp01((now - q.t0) / 0.14)
		if u < 1 or not q.done then
			q.done = u >= 1
			egg.rels[q.i] = CFrame.lookAt(q.p, q.p + q.d) + q.d * (-0.3 + 0.4 * (if u <= 0 then 0 else outBack(u)))
		end
	end
	if self.bands and not self.bandsDone then
		local u = clamp01((now - self.strainAt) / 0.12)
		for _, b in ipairs(self.bands) do
			local z = egg.sizes[b.i]
			egg.sizes[b.i] = Vector3.new(z.X, b.h * (1 - 0.2 * outQuad(u)), z.Z)
		end
		self.bandsDone = u >= 1
		egg.dirty = true
	end
	if self.eye then
		self:_eyePose(now, egg)
	end
	poseRig(egg, cf, S)
end

function EggShow:_eyePose(now: number, egg: any)
	local e = self.eye
	local a = now - e.t0
	-- 0 shut .. 1 open: slides open, a blink, slides shut
	local open = inOut(clamp01(a / 0.12)) * (1 - inOut(clamp01((a - 0.66) / 0.12)))
	if a > 0.4 and a < 0.52 then
		open *= math.abs((a - 0.46) / 0.06)
	end
	local gaze = if a < 0.24 then -0.42 else -0.42 * (1 - inOut(clamp01((a - 0.24) / 0.06)))
	if a > 0.79 then -- shut again: the plate is shell like the rest
		if not e.gone then
			e.gone = true
			for _, q in pairs(e.parts) do
				egg.parts[q.i].Transparency = 1
			end
		end
		return
	end
	for name, q in pairs(e.parts) do
		local x, y = 0, 0
		if name == "Iris" or name == "Pupil" then
			x = gaze
		elseif name == "LidUp" then
			y = 0.4 + 0.66 * open
		elseif name == "LidDown" then
			y = -0.4 - 0.6 * open
		end
		egg.rels[q.i] = e.cf * CFrame.new(-x, y, -q.z)
	end
end

function EggShow:_pedPose(now: number)
	local ped = self.ped
	if not ped then
		return
	end
	local h = self:_pedTop(now) / self.pedH -- 1 = whole, 0.25 = crushed; everything is squeezed by it
	local bend = 0
	if ped.bendAt and not self.calm then
		local a = now - ped.bendAt
		bend = math.rad(if a < 0.1 then 9 * outQuad(clamp01(a / 0.1)) else 7 + 2 * math.exp(-(a - 0.1) / 0.1))
	elseif ped.bendAt then
		bend = math.rad(7)
	end
	local split = if ped.splitAt then 0.32 * outBack(clamp01((now - ped.splitAt) / 0.12)) else 0
	local flatK = clamp01((h - 0.25) / 0.75)
	bend *= flatK
	local base = CFrame.lookAt(self.center, self.center + self.camDir)
	local parts, cfs = {}, {}
	for _, e in ipairs(ped.list) do
		local size, p = e.size, e.pos
		local y = p.Y
		if e.at then
			y -= 0.22 * outQuad(clamp01((now - e.at) / 0.04)) -- pressed in
		end
		local cf = CFrame.new(p.X + e.half * split, y * h, p.Z)
		if e.corner and bend > 0 then
			-- the plate tips round the middle of the pedestal: its outer corner goes down
			local phi = math.atan2(e.corner.x, e.corner.z)
			local drop = Vector3.new(p.X, 0, p.Z).Magnitude * math.sin(bend)
			cf = CFrame.new(p.X + e.half * split, y * h - drop * 0.55, p.Z) * CFrame.Angles(0, phi, 0) * CFrame.Angles(bend, 0, 0) * CFrame.Angles(0, -phi, 0)
		end
		if h ~= ped.h then
			e.part.Size = Vector3.new(size.X, math.max(0.05, size.Y * h), size.Z)
		end
		table.insert(parts, e.part)
		table.insert(cfs, base * cf)
	end
	ped.h = h
	moveParts(parts, cfs)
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
	local top = self.center + UP * self:_pedTop(now)
	local y = 4 * hp * u * (1 - u)
	local k = if a < 0.32 then 0.3 + 0.7 * outBack(clamp01(a / 0.32)) else 1
	local front = self.rarity >= 5 and self.z < 5 -- the camera is on its face: it shows it at once
	local yaw = (if front then 1.1 else TAU) * (outCubic(u) - 1)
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
	self.revY = y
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
	moveParts(parts, cfs)
end

function EggShow:Step(now: number)
	if self.dead then
		return
	end
	local t = self:T(now)
	if not self.settled and t >= 0 then
		self:Settle(now) -- (steps by itself)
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
	if self.settled and self.egg and not self.hatched then
		self:_growStep(now, t)
	end
	self:_monsterPose(now)
	self:_pedPose(now)
	self:_eggPose(now)
	self:_paintStep(now)
	self:_revealPose(now)
	self:_leakPose(now)
	self:_corePose(now)
	self:_rayPose(now)
	self:_fxPose(now)
end

-- what the plan has due: heartbeats, crouches, hits, the mutation, the eye
function EggShow:_growStep(now: number, t: number)
	local p = self.plan
	for _, b in ipairs(p.beats) do
		if not b.done and t >= b.at then
			b.done = true
			self.sound("egg_bounce", 0.7, 0.5)
		end
	end
	for _, h in ipairs(p.hits) do
		if not h.crouch and not p.jump and t >= h.at - 0.18 then
			h.crouch = true
			if t < h.at then
				self.sound("egg_strain", EggShow.Note[h.k])
				self.vfx("EggCrouch", self.center + UP * (self:_pedTop(now) + 0.1), self.eggR * self.S)
			end
		end
		if self.k < h.k and t >= h.at then
			self:Grow(h.k, now)
		end
	end
	if p.paint and t >= p.paint then
		self:_paintAll(now)
	end
	if p.eye and not self.eye and t >= p.eye and not self.nest then
		self:_openEye(now)
	end
end

----------------------------------------------------------------------------
-- camera: goal frame, field of view, shake offset (applied in camera space), follow speed (1 / s)
----------------------------------------------------------------------------
-- the locked pose: low and close, looking up; the foot of the egg stays near the lower edge, so it can only grow upward
function EggShow:_lockedCamera(d: number): CFrame
	local k = self.camK
	local pos = self.center + self.camDir * (d * k) + UP * (CAM_Y * k)
	return CFrame.lookAt(pos, pos - self.camDir * math.cos(CAM_UP) + UP * math.sin(CAM_UP))
end

function EggShow:Camera(now: number): (CFrame, number, CFrame, number)
	local c = self.center
	local goal: CFrame
	local fov, speed = CAM_FOV, 9
	local amp, turn = 0, false
	if self.rev then
		fov, speed = 55, 5
		local Hr = self:RevealHeight()
		local a = now - self.revAt
		local look = c + UP * (self:_pedTop(now) + Hr * 0.45)
		if self.z >= 5 and a < 0.6 and not self.calm then
			-- Massive and up: first the whole place with the monster in it, high and wide
			speed = 14
			local dir = rotY(self.toCam, math.rad(20))
			goal = CFrame.lookAt(c + dir * 34 + UP * 21, look)
		else
			local dir = rotY(self.toCam, math.rad(24))
			local d = 7 + 1.15 * math.max(Hr, (self.rev.hi.X - self.rev.lo.X), 4 * self.sc)
			if self.calm or self.z >= 5 then
				d += 0
			elseif self.rarity >= 5 then -- a rare one: its face first, then back
				local u = inOut(clamp01((a - 0.55) / 0.5))
				d *= 0.66 + 0.34 * u
				look += UP * ((self.revY or 0) * 0.9 + Hr * 0.04 * (1 - u))
				speed = 40
			else
				d *= 1 + 0.22 * (1 - outCubic(clamp01(a / 0.6)))
				speed = 16
			end
			if a < 0.05 then
				speed = 1000 -- the cut happens under the white
			end
			goal = CFrame.lookAt(look + dir * d + UP * (Hr * 0.3 + 1.5), look)
		end
	elseif self.settled then
		local d = CAM_D
		if self.knockAt then -- Colossal hits the lens
			local a = now - self.knockAt
			d += 0.6 * self.shake * (if a < 0.08 then clamp01(a / 0.08) else (1 - clamp01((a - 0.08) / 0.42)) ^ 2)
		end
		-- it leans in with every crack (less for the giants, they fill the screen already)
		if self.crackAt[1] and not self.calm then
			local z = 0
			for k = 1, 3 do
				if self.crackAt[k] then
					z += 1.7 * outCubic(clamp01((now - self.crackAt[k]) / 0.25))
				end
			end
			if self.hatched then
				z += 2 * clamp01((now - self.hatched) / CORE_T)
			end
			fov -= z * (if self.z >= 5 then 0.3 else 1)
		end
		goal = self:_lockedCamera(d)
		speed = 1000 -- exactly there: from here on only the egg moves
	elseif self.nest then
		goal = self:_lockedCamera(CAM_D)
	elseif now < self.plopAt then
		-- nearer to the monster, on the same line: one straight pull-back follows
		goal = self:_lockedCamera(math.min(CAM_D, 12 + 0.5 * math.max(0, self.Hm - 5)))
	else
		goal = self:_lockedCamera(CAM_D)
		speed = 13 / self.tf
	end
	-- shake
	if self.shake > 0 then
		local function kick(at: number?, size: number, tau: number)
			if at and now >= at then
				amp += size * math.exp(-(now - at) / tau)
			end
		end
		if self.mode == "drop" then
			kick(self.a0, 0.1, 0.12)
		end
		if not self.nest then
			kick(self.plopAt, 0.06, 0.1)
		end
		local h = self.hitAt[self.k]
		if h and self.k > 1 then
			kick(h, 0.1 + 0.03 * (self.k - 2), 0.12)
		end
		for k = 1, 3 do
			kick(self.crackAt[k], 0.06 + 0.02 * k, 0.1)
		end
		if self.hatched then
			kick(self.hatched, 0.4 * (1 + 0.5 * self.I), 0.22)
			if self.core then
				amp += 0.08 + 0.16 * clamp01((now - self.hatched) / CORE_T)
			end
			turn = true
		end
		amp *= self.shake
	end
	local shake = CFrame.identity
	if amp > 1e-3 then
		shake = CFrame.new(amp * 0.7 * math.sin(now * 53), amp * 0.7 * math.sin(now * 47 + 1.1), 0)
		if turn then
			shake *= CFrame.Angles(amp * 0.02 * math.sin(now * 41 + 0.3), amp * 0.02 * math.sin(now * 37 + 2), 0)
		end
	end
	return goal, fov, shake, speed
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
	self:_dropEgg()
	self:_dropLight(true)
	if self.mon then
		kill(self.mon.model)
	end
	if self.rev then
		kill(self.rev.model)
	end
	for _, f in ipairs(self.puffs) do
		kill(f.part)
	end
	for _, b in ipairs(self.debris) do
		kill(b.part)
	end
	if self.ped then
		for _, e in ipairs(self.ped.list) do
			kill(e.part)
		end
	end
	for _, h in ipairs(self.held) do
		pcall(h.Stop, h)
	end
	self.mon, self.rev, self.ped = nil, nil, nil
	self.puffs, self.debris, self.held = {}, {}, {}
end

return EggShow
