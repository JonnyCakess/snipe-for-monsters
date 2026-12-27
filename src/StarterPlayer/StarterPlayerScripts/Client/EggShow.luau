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
-- HATCH (v28, after the big egg games, see research/EGG_HATCH_VIDEOS.md): a soft glow with thin shafts of light stands
-- behind the egg from the moment it sits. One jagged crack runs round the shell in 3 bites, wider every time; plates break
-- off and leave holes with light in them; then the top of the shell is pushed open from inside, twice, and the screen goes
-- white (UI/Dice draws the white under the words). The shell flies apart in big curved pieces. A rare or huge one stops
-- there: the pieces hang in the air round a ball of light with the black shape of the monster in it, three heartbeats,
-- then the second white. REVEAL (EggShow.RevealTiming): the monster rises as a black shape in the light, hangs, slams down
-- on the pedestal (the name lands with it, UI/Card), rears back, lunges at the camera with a roar, and then breathes and
-- stares until the card closes. All of it moves the model as one piece: a monster can be a single mesh.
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
--      show:Crack(n, now); show:Hatch(now, model?); show:Reveal(model, now); show:Destroy().
--      EggShow.GrowPlan(z, quick, m), EggShow.ScaleAt(plan, t, over), EggShow.PoopTotal(mode, quick), EggShow.PoopLeft(),
--      EggShow.HatchTiming(), EggShow.RevealTiming(rarity, z, calm), EggShow.Intensity(rarity), EggShow.Current (the live show, read by UI/Dice).
local Rig: any = nil -- (Client/CreatureRig: limbs, for meshes with bones)
local Motion: any = nil -- (Client/MonsterMotion: which kind of walker it is)
pcall(function()
	Motion = require(script.Parent:FindFirstChild("MonsterMotion") :: ModuleScript)
end)
pcall(function()
	Rig = require(script.Parent:FindFirstChild("CreatureRig") :: ModuleScript)
end)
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

-- locked camera: studs from the egg axis, studs over the ground, look up, field of view. EGG_H = the egg it is made for
local CAM_D, CAM_Y, CAM_UP, CAM_FOV, EGG_H = 18.9, 3.2, math.rad(15), 50, 6.55
local CAM_SIDE = math.rad(14)
-- the bigger the egg, the farther back the camera: PULL * size ^ PULL_GROW. Under 1, so it still gets bigger on the screen while
-- everything round it gets small. It waits PULL_WAIT after the hit (the egg slams into the picture), then backs away
local PULL, PULL_GROW, PULL_WAIT, PULL_T = 0.88, 0.62, 0.12, 0.5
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
	return planTail(p, rest, n, p.m, if q then 0.15 else 0.28, if q then 0.55 else 1.1)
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

-- the entrance, seconds after the reveal: up as a black shape, hangs until `drop`, on the ground at `land`, rears back at
-- `rear`, roars from `roar` to `calm`. UI/Card brings its words in on the same times.
local REV_COMMON = { rise = 0.16, drop = 0.3, land = 0.42, rear = 0.6, roar = 0.8, calm = 1.3 }
local REV_RARE = { rise = 0.24, drop = 0.6, land = 0.74, rear = 0.96, roar = 1.24, calm = 2.05 }
local REV_CALM = { rise = 0.12, drop = 0.14, land = 0.3, rear = 0.5, roar = 0.6, calm = 0.7 }
function EggShow.RevealTiming(rarity: number?, z: number?, calm: boolean?): any
	if calm then
		return REV_CALM
	end
	return if select(2, EggShow.HatchTiming(rarity, z)) > 0 then REV_RARE else REV_COMMON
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
-- a thump: 1 at the moment, gone soon after
local function thump(a: number, tau: number): number
	return if a < 0 then 0 else math.exp(-a / tau)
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
	local rig: any = {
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
	if Rig then -- PROJECT TITAN: its limbs move too
		rig.bones, rig.motion = Rig.Of(model)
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
	if rig.bones then -- a mesh with bones only grows evenly; its knees and back do the squashing
		local g = (S.X * S.Y * S.Z) ^ (1 / 3)
		S = Vector3.new(g, g, g)
		if math.abs(g - (rig.g or 1)) > 1e-4 then
			rig.g = g
			Rig.Scale(rig.bones, g)
		end
	end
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

-- stands on its own feet: q = how flat (> 0) or long (< 0) it would be squashed, roar 0..1. Returns where the body goes
local function stand(rig, now: number, q: number, pitch: number, roll: number, roar: number): CFrame
	local T = Rig.Pose(rig.bones, rig.motion, 0, now, 0, 0, 0, 0, pitch, 0, roll, 1 - q, roar)
	return CFrame.new(T.Position * (rig.g or 1)) * T.Rotation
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
	self.shards = {} -- the big pieces of the shell, built hidden while it cracks
	self.shardsMade = {}
	self.segs = {} -- the crack: { dark, light (part numbers), at, w }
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
	self.pull0, self.pull1, self.pullAt = PULL, PULL, -math.huge
	self.pullMax = math.huge
	pcall(function() -- never through a wall behind the camera
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { self.folder }
		rp.RespectCanCollide = true
		local far = CAM_D * self.camK
		local hit = workspace:Raycast(self.center + UP * (CAM_Y * self.camK), self.camDir * (far * 1.6), rp)
		if hit then
			self.pullMax = math.max(1, ((hit.Position - self.center):Dot(self.camDir) - 1.5) / far)
		end
	end)
	self.shells = {}
	self.eggColors = {}
	self.meshEgg = egg:GetAttribute("IsMesh") == true
	for i, p in ipairs(self.egg.parts) do
		local r: CFrame = self.egg.rels[i]
		-- an imported egg is one mesh round hidden layers: line, pieces and colours come from the layers, and its top cannot lift off
		if p:GetAttribute("ShellProxy") or (p.Transparency < 0.99 and not self.meshEgg) then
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
-- how a beam fades along its length, made once for each of 25 brightnesses (nothing is built per frame)
local FADE = {
	glow = { { 0, 0.85 }, { 0.3, 0.6 }, { 0.55, 0.3 }, { 0.8, 0.08 }, { 1, 0 } },
	wide = { { 0, 0.42 }, { 0.45, 0.24 }, { 1, 0 } },
	shaft = { { 0, 1 }, { 0.3, 0.8 }, { 0.7, 0.3 }, { 1, 0 } },
	leak = { { 0, 1 }, { 0.25, 0.6 }, { 1, 0 } },
}
local fades: { [string]: { [number]: NumberSequence } } = { glow = {}, wide = {}, shaft = {}, leak = {} }
local function fade(kind: string, k: number): (NumberSequence, number)
	local q = math.clamp(math.floor(k * 25 + 0.5), 0, 25)
	local seq = fades[kind][q]
	if not seq then
		local keys = {}
		for i, f in ipairs(FADE[kind]) do
			keys[i] = NumberSequenceKeypoint.new(f[1], 1 - f[2] * q / 25)
		end
		seq = NumberSequence.new(keys)
		fades[kind][q] = seq
	end
	return seq, q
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
	b.Transparency = fade("shaft", 0)
	b.Parent = host
	return { b = b, a0 = a0, a1 = a1 }
end

-- three layers: a round glow (triangles side by side, so its edge is soft), a few wide pale wedges, and thin bright shafts of
-- different length that flicker and drift the other way
function EggShow:_makeRays(now: number): any
	local n = self.nRays
	local rays = { t0 = now, list = {}, L = 0 }
	rays.host = self:_part("RayHost", Vector3.new(0.2, 0.2, 0.2), CFrame.new(self.center), HOT, nil, 1)
	rays.host2 = self:_part("RayHost", Vector3.new(0.2, 0.2, 0.2), CFrame.new(self.center), HOT, nil, 1)
	local function add(kind: string, count: number, host: Part)
		for i = 1, count do
			local r = self:_beam(host, if kind == "shaft" then Color3.new(1, 1, 1) else HOT)
			r.kind, r.i, r.n = kind, i, count
			r.an = (i + (if kind == "glow" then 0 else self.rng:NextNumber(-0.3, 0.3))) / count * TAU
			r.len = if kind == "glow" then 1 else self.rng:NextNumber(0.62, 1) * (if i % 3 == 0 then 1.35 else 1)
			r.w = if kind == "glow" then 2 * math.tan(math.pi / count) elseif kind == "wide" then self.rng:NextNumber(0.2, 0.34) else self.rng:NextNumber(0.035, 0.075)
			r.f, r.ph = self.rng:NextNumber(2.2, 5), self.rng:NextNumber(0, TAU)
			if kind == "glow" then
				r.b.LightEmission = 0.6
			end
			table.insert(rays.list, r)
		end
	end
	local big = n >= 14
	add("glow", if big then 8 else 6, rays.host)
	add("wide", if big then 5 else 3, rays.host)
	add("shaft", if big then 9 elseif n >= 10 then 6 else 4, rays.host2)
	if big then
		local l = Instance.new("PointLight") -- throws the light on the ground and the pedestal too
		l.Color, l.Range, l.Brightness, l.Shadows = HOT, 16, 0, false
		l.Parent = rays.host
		rays.light = l
	end
	return rays
end

function EggShow:_rayPose(now: number)
	if self.nRays <= 0 or not self.settled then
		return
	end
	local rays = self.rays
	if not rays then
		rays = self:_makeRays(now)
		self.rays = rays
	end
	-- how bright, how long, how far behind
	local top = self:_pedTop(now)
	local on = outQuad(clamp01((now - rays.t0) / 0.5))
	local k, L, mid, back, dir = 0.36 * on, 0, 0, 0, self.camDir
	if self.rev then
		local a, T = now - self.revAt, self.revT
		local h = self:RevealHeight()
		dir = self.revDir or self.toCam
		-- full on behind the black shape, a kick on the ground, a kick with the roar
		k = 0.42 + 0.55 * (1 - inOut(clamp01((a - T.drop) / 0.35))) + 0.3 * thump(a - T.land, 0.16) + 0.35 * thump(a - T.roar, 0.4)
		L = (h * 0.75 + 7) * (1 + 0.7 * (1 - inOut(clamp01((a - T.drop) / 0.3))) + 0.3 * thump(a - T.roar, 0.35))
		mid, back = h * 0.52 + (self.revY or 0) * 0.6, self.revBack
	elseif self.core then
		local u = clamp01((now - self.hatched) / CORE_T)
		k = 0.62 + 0.38 * self.corePulse
		L = self.core.r * (2.6 + 1.3 * u + 0.9 * self.corePulse)
		mid, back = (self.core.at - self.center).Y - top, 2.2 * self.core.r * (0.42 + 0.5 * u)
	else
		local h = self.eggH * self.S
		mid, back = h * 0.52, self.eggR * self.S * 1.2 + 1
		L = h * 0.62 + 5
		local hit = self.hitAt[self.k]
		if hit then
			k += 0.3 * thump(now - hit, 0.2)
		end
		if self.hatched then
			k, L = 1, L * 2.6
		elseif self.crackAt[1] then
			-- every bite lets more light out
			local g = 0
			for i = 1, 3 do
				if self.crackAt[i] then
					k += 0.13 + 0.3 * thump(now - self.crackAt[i], 0.12)
					g += 0.22 * outCubic(clamp01((now - self.crackAt[i]) / 0.2))
				end
			end
			k += 0.25 * (self.lid or 0)
			L *= 1 + g + 0.5 * (self.lid or 0)
		end
	end
	k = math.min(1, k)
	local t = if self.calm then 0 else now - rays.t0
	local pos = self.center + UP * (top + mid) - dir * back
	local face = CFrame.lookAt(pos, pos + dir)
	rays.host.CFrame = face * CFrame.Angles(0, 0, 0.1 * t)
	rays.host2.CFrame = face * CFrame.new(0, 0, -0.4) * CFrame.Angles(0, 0, -0.17 * t)
	if rays.light then
		rays.light.Brightness = 3 * k
	end
	local grown = math.abs(L - rays.L) > 0.015 * L
	if grown then
		rays.L = L
	end
	for _, r in ipairs(rays.list) do
		if grown then
			local v = Vector3.new(math.cos(r.an), math.sin(r.an), 0)
			local l = L * r.len * (if r.kind == "glow" then 0.8 elseif r.kind == "wide" then 1 else 1.15)
			r.a0.CFrame, r.a1.CFrame = CFrame.identity, CFrame.new(v * l)
			r.b.Width0, r.b.Width1 = if r.kind == "shaft" then 0.05 else 0, r.w * l
		end
		local b = k
		if r.kind == "shaft" then
			b = k * (0.62 + 0.38 * math.sin(t * r.f + r.ph))
		elseif r.kind == "wide" then
			b = k * (0.8 + 0.2 * math.sin(t * 1.3 + r.ph))
		end
		local seq, q = fade(r.kind, b)
		if q ~= r.q then
			r.q = q
			r.b.Transparency = seq
		end
	end
	if self.hatched and not rays.tinted then
		rays.tinted = true
		local c = self:_glow(now)
		local soft = ColorSequence.new(c:Lerp(HOT, if self.I >= 2 then 0.15 elseif self.I == 1 then 0.4 else 0.75))
		local hard = ColorSequence.new(c:Lerp(HOT, if self.I >= 2 then 0.6 else 0.85))
		for _, r in ipairs(rays.list) do
			r.b.Color = if r.kind == "shaft" then hard else soft
		end
	end
end

-- light that shoots out of a crack block
function EggShow:_leak(lp: Vector3, now: number, n: number)
	if not self.leakHost then
		self.leakHost = self:_part("RayHost", Vector3.new(0.2, 0.2, 0.2), CFrame.new(self.center), HOT, nil, 1)
	end
	local len = self.rng:NextNumber(3.6, 5) + 0.7 * n
	for i = 1, if self.nRays >= 14 then 2 else 1 do -- a thin bright one in a wide pale one
		local e = self:_beam(self.leakHost, HOT:Lerp(self:_glow(now), if i == 1 then 0.1 else 0.35))
		e.lp, e.t0, e.len, e.w = lp, now, len * (if i == 1 then 1 else 0.8), if i == 1 then 0.09 else 0.32
		e.b.Transparency = fade("leak", if i == 1 then 0.95 else 0.4)
		table.insert(self.leaks, e)
	end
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
		e.b.Width0, e.b.Width1 = 0.16 * self.S, e.w * l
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
		self.rays.host2:Destroy()
		self.rays = nil
	end
end

-- a rare or huge one: the shell has blown off and stops in the air, round a ball of light that swells with three heartbeats.
-- The black shape of the monster grows in front of the light.
function EggShow:_coreStart(now: number)
	local c = self:_glow(now)
	local core = { t0 = now, at = self.hatchPos, r = self.eggH * 0.5 * self.S, list = {}, beat = 0 }
	local function add(name: string, ball: boolean, color: Color3, tr: number): any
		local p = self:_part(name, Vector3.one, CFrame.new(core.at), color, Enum.Material.Neon, tr)
		p.Shape = if ball then Enum.PartType.Ball else Enum.PartType.Block
		local q = { p = p, name = name, i = #core.list, a = self.rng:NextNumber(0, TAU), y = self.rng:NextNumber(-0.8, 0.8) }
		table.insert(core.list, q)
		return q
	end
	add("Core", true, HOT, 0)
	add("CoreSkin", true, c:Lerp(HOT, 0.35), 0.45)
	add("CoreSkin", true, c, 0.72)
	if not self.calm then
		for i = 1, if self.nRays >= 14 then 16 elseif self.nRays > 0 then 8 else 4 do
			add("Streak", false, if i % 2 == 0 then HOT else c:Lerp(HOT, 0.3), 0)
		end
	end
	self.core, self.corePulse = core, 0
	if self.pre then
		local rig = makeRig(self.pre)
		self.preRig = rig
		self.pre.Parent = self.folder
		self:_silhouette(self.pre, now)
	end
end

-- one flat black fill with a rim in the rarity colour (works on a textured mesh too)
function EggShow:_silhouette(model: Model, now: number)
	if self.sil then
		self.sil:Destroy()
	end
	local h = Instance.new("Highlight")
	h.Name = "EggShape"
	h.FillColor, h.OutlineColor = self:_glow(now):Lerp(Color3.new(0, 0, 0), 0.94), self:_glow(now):Lerp(HOT, 0.4)
	h.FillTransparency, h.OutlineTransparency = 0, 0.15
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = self.folder
	self.sil = h
end

function EggShow:_corePose(now: number)
	local core = self.core
	if not core then
		return
	end
	local a = now - core.t0
	local u = clamp01(a / CORE_T)
	local pulse = 0
	for i, at in ipairs({ 0.14, 0.48, 0.8 }) do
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
	local R = core.r * (0.5 + 0.5 * u * u) * (1 + (if self.calm then 0 else 0.22) * pulse)
	if u > 0.93 then
		R *= 1 - 0.45 * (u - 0.93) / 0.07 -- sucks itself in, then the white
	end
	core.R = R
	local jit = if self.calm then Vector3.zero else (self.right * math.sin(now * 71) + UP * math.sin(now * 59)) * (0.04 + 0.16 * u)
	local at = core.at - self.camDir * (0.8 * R)
	local parts, cfs = {}, {}
	for _, q in ipairs(core.list) do
		local size, cf
		if q.name == "Core" then
			size, cf = Vector3.one * (1.7 * R), CFrame.new(at + jit)
		elseif q.name == "CoreSkin" then
			size, cf = Vector3.one * (R * (1.75 + 0.3 * q.i) * (1 + 0.05 * math.sin(now * 9 + q.i))), CFrame.new(at - self.camDir * (0.3 * R * q.i) + jit)
		else -- streaks of light are pulled in
			local v = (a * 1.9 + q.i * 0.137) % 1
			local an = q.a + 0.8 * v
			local d = self.right * math.cos(an) + UP * math.sin(an)
			local g = core.r * 0.09 * math.min(1, v * 6)
			size = Vector3.new(g, g, core.r * (0.25 + 0.6 * v))
			local p = at + d * (R * 0.8 + core.r * 2.4 * (1 - v) * (1 - v))
			cf = CFrame.lookAt(p, p + d)
		end
		q.p.Size = Vector3.new(math.max(0.05, size.X), math.max(0.05, size.Y), math.max(0.05, size.Z))
		table.insert(parts, q.p)
		table.insert(cfs, cf)
	end
	moveParts(parts, cfs)
	local rig = self.preRig
	if rig and not self.rev then
		-- curled up in the light, bigger with every beat
		local h = math.max(1, rig.hi.Y)
		local wide = math.max(rig.hi.X - rig.lo.X, rig.hi.Z - rig.lo.Z)
		local fit = 1.45 * core.r / math.max(h, wide * 0.8)
		local g = math.max(0.05, fit * (0.42 + 0.5 * u) * (1 + 0.1 * pulse) * outQuad(clamp01(a / 0.18)))
		local p = core.at - UP * (h * 0.5 * g) + jit * 1.5
		local yaw = if self.calm then 0 else 0.5 * math.sin(a * 3.1) + 0.06 * math.sin(now * 50) * pulse
		if rig.bones then
			Rig.Curl(rig.bones, 1.05 - 0.3 * pulse) -- kicks against the shell with every beat
		end
		poseRig(rig, CFrame.lookAt(p, p + self.camDir) * CFrame.Angles(0.14 * pulse, yaw, 0), squash(0.1 - 0.16 * pulse, g))
	end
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
			local c = self.cold[i] or p.Color
			if c then
				self.cold[i] = c
				p.Color = c:Lerp(HOT, 0.92 * h)
			end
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
		self:_puff(p, d.Unit, self.rng:NextNumber(1.5, 3) * k, t, 0.5, 0.8 * k, 1.5 * k)
		local f = self.puffs[#self.puffs]
		f.solid, f.part.Transparency = true, 0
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
		self.pull0, self.pull1, self.pullAt = self:_pull(now), math.min(PULL * EggShow.Scales[n] ^ PULL_GROW, self.pullMax), now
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

-- the crack runs round the shell on one line, bite n of 3 further each time. { angle from the camera (degrees), height over
-- the line (1 = egg height) ... }; the first list of a bite is the line itself, the others are branches that run out
local CRACK_PATHS = {
	{ { -84, -0.01, -70, 0.055, -57, -0.05, -45, 0.05, -31, -0.06, -19, 0.045, -7, -0.045 } },
	{ { -7, -0.045, 5, 0.06, 18, -0.055, 31, 0.05, 42, -0.04 }, { 5, 0.06, -3, 0.14, 8, 0.2, 1, 0.29 } },
	{ { 42, -0.04, 54, 0.055, 67, -0.05, 82, 0.03 }, { -31, -0.06, -24, -0.14, -34, -0.2, -28, -0.28 } },
}
-- a plate that breaks off: { angle, height over the line } of bite 2 and 3
local HOLES = { {}, { { -34, 0.17 } }, { { 34, -0.17 } } }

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
	self:_makeShards(n)
	local th00 = self:_camTheta()
	self.crackTh = self.crackTh or th00
	local H = self.eggH
	local line = self:_lidLine()
	local light = HOT:Lerp(self:_glow(now), 0.3)
	local made = {}
	for li, path in ipairs(CRACK_PATHS[n]) do
		local cnt = #path / 2 - 1
		local total = if li == 1 then 0.13 else 0.1
		local start = if li == 1 then 0 else 0.07
		local function at(j: number): (Vector3, Vector3)
			local th, y = th00 + math.rad(path[j * 2 - 1]), line + path[j * 2] * H
			local d = Vector3.new(math.sin(th), 0, -math.cos(th))
			return Vector3.new(0, y, 0) + d * self:_surface(y, d), d
		end
		for j = 1, cnt do
			local p0, d0 = at(j)
			local p1, d1 = at(j + 1)
			local out = (d0 + d1).Unit
			-- both ends equally far out, never under a step of the shell: one unbroken line
			local r = math.max(p0:Dot(d0), p1:Dot(d1), self:_surface((p0.Y + p1.Y) / 2, out)) + 0.03
			p0, p1 = d0 * r + UP * p0.Y, d1 * r + UP * p1.Y
			local m = (p0 + p1) / 2
			local X = (p1 - p0).Unit
			local Z = (out - X * out:Dot(X)).Unit
			local rel = CFrame.fromMatrix(m, X, Z:Cross(X), Z)
			local w = (if li == 1 then 1 else 0.85 - 0.5 * (j - 1) / cnt) * (H / EGG_H)
			local len = (p1 - p0).Magnitude + 0.2
			local a = self:_eggPart("Crack", Vector3.new(len, 0.3 * w, 0.26), rel, CRACK_DARK)
			local b = self:_eggPart("CrackLight", Vector3.new(len * 0.94, 0.1 * w, 0.36), rel, light)
			local pa, pb = self.egg.parts[a], self.egg.parts[b]
			pb.Material = Enum.Material.Neon
			pa.Transparency, pb.Transparency = 1, 1
			table.insert(self.segs, { a = a, b = b, at = now + start + total * (j - 1) / cnt, n = n, w = w, len = len })
			table.insert(made, { lp = m, d = out })
			table.insert(self.crackBlocks, made[#made])
		end
	end
	self.cracks[n] = made
	for _, q in ipairs(HOLES[n]) do
		self:_hole(th00 + math.rad(q[1]), line + q[2] * H, now, light)
	end
	if #HOLES[n] > 0 and self.holes then
		self:_claws(self.holes[#self.holes], now + 0.1)
	end
	for j = 1, if self.nRays >= 14 then 2 elseif self.nRays > 0 then 1 else 0 do
		self:_leak(made[math.clamp(math.floor((j - 0.3) / 2 * #CRACK_PATHS[n][1] / 2) + 1, 1, #made)].lp, now, n)
	end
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

-- where the shell comes apart: the seam between two of its layers that is nearest to 55 % of its height
function EggShow:_lidLine(): number
	if self.lidY then
		return self.lidY
	end
	local want, best = 0.55 * self.eggH, nil
	for _, i in ipairs(self.shells) do
		local y = self.egg.rels[i].Position.Y + self.egg.sizes[i].Y * 0.5
		if not best or math.abs(y - want) < math.abs(best - want) then
			best = y
		end
	end
	self.lidY = best or want
	return self.lidY
end

-- PROJECT TITAN: three claws come through a hole, hook round its edge and pull. The same dark claws for every egg: they
-- tell nobody what is inside
local CLAW, CLAW_TIP = Color3.fromRGB(38, 32, 44), Color3.fromRGB(214, 203, 180)
function EggShow:_claws(hole: CFrame, t0: number)
	local k = 1.6 * self.eggH / EGG_H
	local hand = { hole = hole, t0 = t0, k = k, f = {} }
	for i = -1, 1 do
		local long = if i == 0 then 1.12 else 0.95
		table.insert(hand.f, {
			x = 0.34 * i, long = long, late = 0.035 * (i + 1),
			a = self:_eggPart("Claw", Vector3.new(0.24, 0.26, 0.62 * long) * k, hole, CLAW),
			b = self:_eggPart("Claw", Vector3.new(0.2, 0.2, 0.5 * long) * k, hole, CLAW),
			c = self:_eggPart("Claw", Vector3.new(0.13, 0.13, 0.42 * long) * k, hole, CLAW_TIP),
		})
	end
	for _, f in ipairs(hand.f) do
		for _, i in ipairs({ f.a, f.b, f.c }) do
			self.egg.parts[i].Transparency = 1
		end
	end
	self.hands = self.hands or {}
	table.insert(self.hands, hand)
end

function EggShow:_clawPose(now: number, egg: any)
	for _, h in ipairs(self.hands) do
		local a = now - h.t0
		if a >= 0 then
			if not h.on then
				h.on = true
				self.sound("egg_crack", 1.7, 0.45)
				for _, f in ipairs(h.f) do
					for _, i in ipairs({ f.a, f.b, f.c }) do
						egg.parts[i].Transparency = 0
					end
				end
			end
			local k = h.k
			for _, f in ipairs(h.f) do
				local out = outBack(clamp01((a - f.late) / 0.13)) -- shoots out
				local hook = inOut(clamp01((a - f.late - 0.1) / 0.12)) -- grips the edge
				local pull = if self.calm then 0 else 0.07 * math.sin(now * 31 + f.x * 5) * hook
				local L1, L2, L3 = 0.62 * f.long * k, 0.5 * f.long * k, 0.42 * f.long * k
				local root = h.hole * CFrame.new(f.x * k * (1 + 0.25 * hook), 0.1 * k, (0.75 - 0.85 * out + 0.4 * hook) * k) * CFrame.Angles(0.35 - 0.3 * hook + pull, -0.18 * f.x, 0)
				local knuckle = root * CFrame.new(0, 0, -L1) * CFrame.Angles(-0.25 - 0.95 * hook - pull, 0, 0)
				local tip = knuckle * CFrame.new(0, 0, -L2) * CFrame.Angles(-0.2 - 0.45 * hook, 0, 0)
				egg.rels[f.a] = root * CFrame.new(0, 0, -L1 / 2)
				egg.rels[f.b] = knuckle * CFrame.new(0, 0, -L2 / 2)
				egg.rels[f.c] = tip * CFrame.new(0, 0, -L3 / 2)
			end
			egg.dirty = true
		end
	end
end

-- a plate of the shell breaks off and leaves a hole with light in it
function EggShow:_hole(th: number, y: number, now: number, light: Color3)
	local d = Vector3.new(math.sin(th), 0, -math.cos(th))
	local k = self.eggH / EGG_H
	local p = Vector3.new(0, y, 0) + d * (self:_surface(y, d) - 0.02)
	local cf = CFrame.lookAt(p, p + d)
	self.holes = self.holes or {}
	table.insert(self.holes, cf)
	-- three bricks are missing, so the hole has a ragged edge
	local side = if y > self:_lidLine() then 1 else -1
	for _, q in ipairs({ { 0, 0, 0.62, 0.5 }, { 0.42, -0.26 * side, 0.42, 0.36 }, { -0.4, 0.24 * side, 0.36, 0.34 } }) do
		local at = cf * CFrame.new(q[1] * k, q[2] * k, 0)
		self:_eggPart("Hole", Vector3.new(q[3] + 0.24, q[4] + 0.24, 0.2) * k, at, CRACK_DARK)
		local i = self:_eggPart("CrackLight", Vector3.new(q[3], q[4], 0.3) * k, at, light)
		self.egg.parts[i].Material = Enum.Material.Neon
	end
	if self.chips <= 0 then
		return
	end
	local S = self.egg.S
	local wp = self.eggCF * Vector3.new(p.X * S.X, p.Y * S.Y, p.Z * S.Z)
	local wd = self.eggCF:VectorToWorldSpace(d)
	local v = wd * 6 + UP * 8 + self.right * (5 * math.sign(wd:Dot(self.right) + 0.01))
	self:_bit(Vector3.new(1.05, 0.85, 0.34) * k * self.S, CFrame.lookAt(wp, wp + wd), self:_shellColor(y), v * math.sqrt(self.S), now, 1.1,
		{ floor = self.center.Y + self:_pedTop(now), rest = 0.4, g = 40, spinMul = 0.8, name = "Plate" })
end

-- the big curved pieces the shell breaks into: 3 rows round the egg, every piece a few studded blocks with a pale inside.
-- A third of them is built with every crack, out of sight.
function EggShow:_makeShards(n: number)
	if self.shardsMade[n] or not self.egg then
		return
	end
	self.shardsMade[n] = true
	local H = self.eggH
	local full = self.chips >= 10
	local cols, steps = if full then 2 else 1, if self.chips > 0 then 3 else 2
	local idx = 0
	for row, q in ipairs({ { 0.03, 0.34, if full then 5 else 4 }, { 0.34, 0.66, if full then 5 else 4 }, { 0.66, 0.96, if full then 4 else 3 } }) do
		local cnt = q[3]
		for j = 1, cnt do
			idx += 1
			if idx % 3 ~= n % 3 then
				continue
			end
			local th0 = (j + row * 0.37) / cnt * TAU
			local half = math.pi / cnt * 0.94
			local d0 = Vector3.new(math.sin(th0), 0, -math.cos(th0))
			local y0, y1 = q[1] * H, q[2] * H
			local ym = (y0 + y1) / 2
			local C = Vector3.new(0, ym, 0) + d0 * (self:_surface(ym, d0) - 0.3)
			local F = CFrame.lookAt(C, C + d0)
			local e = { F = F, d = d0, row = row, parts = {}, rels = {}, sizes = {}, r = 0 }
			local function add(size: Vector3, cf: CFrame, color: Color3, studs: boolean)
				local p = self:_part("ShellPiece", size, CFrame.new(0, 6000, 0), color, Enum.Material.Plastic, 0, studs)
				table.insert(e.parts, p)
				table.insert(e.rels, F:ToObjectSpace(cf))
				table.insert(e.sizes, size)
			end
			local wide, near = 0, math.huge
			for s = 1, steps do
				local y = y0 + (s - 0.5) / steps * (y1 - y0)
				local spot = self.rng:NextNumber() < 0.28 and self.eggColors[self.rng:NextInteger(1, #self.eggColors)] or nil
				for c = 1, cols do
					local th = th0 + (c - (cols + 1) / 2) * 2 * half / cols
					local d = Vector3.new(math.sin(th), 0, -math.cos(th))
					local r = self:_surface(y, d)
					local w = 2 * r * math.sin(half / cols) * 1.12
					wide, near = math.max(wide, 2 * r * math.sin(half)), math.min(near, r * math.cos(half))
					local p = Vector3.new(0, y, 0) + d * (r - 0.24)
					add(Vector3.new(w, (y1 - y0) / steps * 1.03, 0.46), CFrame.lookAt(p, p + d), shade(spot or self:_shellColor(y), if (s + c) % 2 == 0 then 0.05 else -0.07), true)
				end
			end
			local pin = Vector3.new(0, ym, 0) + d0 * (near - 0.5)
			add(Vector3.new(wide * 0.8, (y1 - y0) * 0.86, 0.2), CFrame.lookAt(pin, pin + d0), Color3.fromRGB(255, 240, 214), false)
			e.size = Vector3.new(wide, y1 - y0, 0.6)
			table.insert(self.shards, e)
		end
	end
end

-- hold = the piece stops in the air round the ball of light
function EggShow:_throwShard(e: any, now: number, hold: boolean)
	local cf, S, g = self.eggCF, self.egg.S, self.S
	local C = e.F.Position
	local wp = cf * Vector3.new(C.X * S.X, C.Y * S.Y, C.Z * S.Z)
	for i, r in ipairs(e.rels) do
		e.rels[i] = CFrame.new(r.Position * g) * r.Rotation
		e.sizes[i] *= g
		e.parts[i].Size = e.sizes[i]
	end
	e.size *= g
	local wd = cf:VectorToWorldSpace(e.d)
	e.rot = (cf * e.F).Rotation
	local ax = Vector3.new(self.rng:NextNumber(-1, 1), self.rng:NextNumber(-0.6, 0.6), self.rng:NextNumber(-1, 1))
	e.axis = if ax.Magnitude > 0.1 then ax.Unit else UP
	e.w = self.rng:NextNumber(2.5, 5) * (if self.rng:NextNumber() < 0.5 then -1 else 1)
	e.wd, e.p0, e.t0 = wd, wp, now
	if hold then
		e.mode = "hang"
		local o = wp - self.hatchPos
		-- they hang in a ring round the light, as the camera sees it, so the shape in the middle stays clear
		e.an, e.h = math.atan2(o.Y, o:Dot(self.right)) + self.rng:NextNumber(-0.25, 0.25), o:Dot(self.camDir) * 0.5
		e.far = self.rng:NextNumber(1.55, 2.15) * self.eggH * 0.5 * g
	else
		self:_loose(e, now, wp, wd, 1)
	end
end

function EggShow:_loose(e: any, now: number, p: Vector3, wd: Vector3, k: number)
	local v = wd * self.rng:NextNumber(13, 20) * k + UP * (self.rng:NextNumber(5, 10) + 4 * e.row)
	-- the ones that come at the camera go past it on both sides, like a curtain
	local c = math.max(0, v:Dot(self.camDir))
	v += self.right * (0.7 * c * (if v:Dot(self.right) >= 0 then 1 else -1)) - self.camDir * c
	e.mode, e.p0, e.t0, e.v0 = "fly", p, now, v * math.sqrt(self.S)
	e.life = 1.75 + self.rng:NextNumber(0, 0.35)
	e.a0 = e.ang or 0
	-- when it first touches the ground: it stops turning there
	local fl = self.center.Y + 0.3 * self.S
	local vy, h = e.v0.Y, math.max(0, p.Y - fl)
	e.fl, e.down = fl, (vy + math.sqrt(vy * vy + 2 * 48 * h)) / 48
end

-- time for the pieces: they burst fast, nearly stop in the air, and fall
local function flow(a: number): number
	if a < 0.1 then
		return 1.6 * a
	elseif a < 0.42 then
		return 0.16 + 0.5 * (a - 0.1)
	end
	return 0.32 + 1.15 * (a - 0.42)
end

function EggShow:_shardPose(now: number)
	local parts, cfs = {}, {}
	for i = #self.shards, 1, -1 do
		local e = self.shards[i]
		if not e.mode then
			continue
		end
		local a = now - e.t0
		local pos
		if e.mode == "hang" then
			local core = self.core
			local u = clamp01(a / CORE_T)
			local far = e.far * outCubic(clamp01(a / 0.3)) * (1 - 0.32 * u * u) * (1 + 0.16 * (self.corePulse or 0))
			local an = e.an + (if self.calm then 0 else 0.35 * a + 0.9 * u * u)
			local at = self.hatchPos
			pos = at + self.right * (math.cos(an) * far) + UP * (math.sin(an) * far * 0.9) + self.camDir * e.h
			pos = Vector3.new(pos.X, math.max(pos.Y, self.center.Y + 0.6), pos.Z)
			pos = e.p0:Lerp(pos, outCubic(clamp01(a / 0.2)))
			e.ang = e.w * (0.35 * outCubic(clamp01(a / 0.3)) + 0.18 * a)
			e.pos = pos
			if not core then
				e.mode = "fly" -- (cannot happen: the reveal lets them go)
			end
		else
			if a >= e.life then
				for _, p in ipairs(e.parts) do
					p:Destroy()
				end
				table.remove(self.shards, i)
				continue
			end
			local t = flow(a)
			pos = ballistic(e.p0, e.v0, t, 48, e.fl, 0.3)
			e.ang = e.a0 + e.w * (math.min(t, e.down) + 0.12 * (1 - math.exp(-math.max(0, t - e.down) / 0.12)))
			-- gone in five steps at the end
			local q = math.clamp(math.ceil((e.life - a) / 0.25 * 5), 1, 5)
			if q ~= (e.q or 5) then
				e.q = q
				for n, p in ipairs(e.parts) do
					p.Size = e.sizes[n] * (q / 5)
				end
			end
		end
		local k = (e.q or 5) / 5
		local F = CFrame.new(pos) * CFrame.Angles(e.axis.X * e.ang, e.axis.Y * e.ang, e.axis.Z * e.ang) * e.rot
		for n, p in ipairs(e.parts) do
			local r = e.rels[n]
			table.insert(parts, p)
			table.insert(cfs, F * (if k < 1 then CFrame.new(r.Position * k) * r.Rotation else r))
		end
	end
	moveParts(parts, cfs)
end

-- model = the monster, when the show has a ball of light to put its shape in
function EggShow:Hatch(now: number, model: Model?)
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
	local hold = select(2, EggShow.HatchTiming(self.rarity, self.z)) > 0
	self.pre = if hold then model else nil
	self.vfx("EggBurst", mid, self.eggH * 0.5 * sc, { color = glow, colors = self.eggColors, level = I, z = self.z, ground = self.center.Y, soft = true })
	if I >= 2 then
		self.sound("egg_burst")
	end
	-- the shell flies apart: big curved pieces and a handful of small bits
	if self.egg then
		self.eggCF = eggCF
		for n = 1, 3 do
			self:_makeShards(n)
		end
		for _, e in ipairs(self.shards) do
			self:_throwShard(e, now, hold)
		end
		for _ = 1, if self.chips >= 10 then 16 else 2 * self.chips do
			local th, y = self.rng:NextNumber(0, TAU), self.rng:NextNumber(0.1, 0.9) * self.eggH
			local d = Vector3.new(math.sin(th), 0, -math.cos(th))
			local wp = eggCF * Vector3.new(d.X * self.eggR * 0.8 * S.X, y * S.Y, d.Z * self.eggR * 0.8 * S.Z)
			local wd = eggCF:VectorToWorldSpace(d)
			local v = wd * self.rng:NextNumber(14, 30) + UP * self.rng:NextNumber(4, 20)
			v -= self.camDir * (0.85 * math.max(0, v:Dot(self.camDir)))
			local b = self.rng:NextNumber(0.18, 0.46) * sc
			self:_bit(Vector3.new(b, b * self.rng:NextNumber(0.5, 1), b), CFrame.new(wp), self.eggColors[self.rng:NextInteger(1, #self.eggColors)], v * math.sqrt(sc), now,
				self.rng:NextNumber(0.7, 1.2), { floor = self.center.Y, rest = 0.4, g = 55 })
		end
		self:_dropEgg()
	end
	self:_dropLight()
	self:_poof(now)
	local size = self.cfg and self.cfg.Sizes and self.cfg.Sizes[self.z]
	self.sc = (size and tonumber(size.scale)) or EggShow.Scales[self.z] -- from here on: the monster's scale
	if hold then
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
	self.studs, self.cracks, self.crackBlocks, self.segs, self.lidList = {}, {}, {}, {}, nil
end

-- the monster itself (times: EggShow.RevealTiming)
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
	for _, e in ipairs(self.shards) do -- the pieces that hung in the air fly on
		if e.mode == "hang" then
			self:_loose(e, now, e.pos or e.p0, flat((e.pos or e.p0) - self.hatchPos), 0.9)
		end
	end
	if self.preRig and self.pre == model then
		self.rev = self.preRig
	else
		if self.pre then
			self.pre:Destroy()
		end
		self.rev = makeRig(model)
	end
	self.pre, self.preRig = nil, nil
	self.revAt = now
	self.revT = EggShow.RevealTiming(self.rarity, self.z, self.calm)
	self.revDir = rotY(self.toCam, math.rad(24))
	self.revBack = math.max(self.rev.hi.X - self.rev.lo.X, self.rev.hi.Z - self.rev.lo.Z) * 0.5 + 1.5
	self:_silhouette(model, now)
	self.revLanded, self.revRoared = false, false
	-- how this one enters (see _entrance): by the way it walks
	local s = tonumber(model:GetAttribute("Species")) or self.species
	self.revKind = if s and Motion then Motion.GaitOf(s, nil) else "W"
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
	if mon.bones then
		cf *= stand(mon, now, q, 0, 0, 0)
	end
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
	if self.landAt then -- the monster hits it
		h *= 1 - 0.32 * thump(now - self.landAt, 0.1)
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
				local span = math.max(0.05, self.plan.burst - self.plan.cracks[3])
				local u = clamp01((now - c3) / span)
				s *= 1 + 0.1 * u * u
				-- the top is pushed up: once and it claps shut, then it is forced open
				local lid = 0
				local v = u * span / 0.54
				if v < 0.4 then
					lid = 0.45 * math.sin(math.pi * clamp01((v - 0.12) / 0.26))
				else
					lid = outBack(clamp01((v - 0.42) / 0.3))
				end
				self.lid = math.max(0, lid)
				if not self.calm then
					pos += (self.right * math.sin(now * 83) + UP * (0.6 * math.abs(math.sin(now * 67)))) * ((0.04 + 0.11 * u) * s)
					roll += (0.02 + 0.03 * u) * math.sin((now - c1) * 46)
					if v > 0.38 and v < 0.6 then
						y *= 1 - boing((v - 0.38) * 0.54, 0.1, 0.05, 40)
					end
				end
				if left < 0.06 then
					s *= 1 - 0.14 * clamp01(1 - left / 0.06)
				end
				self:_heat(clamp01(1 - left / 0.09))
			end
			self:_crackPose(now, egg)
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

-- the crack runs on, gapes wider with every bite, and the top of the shell lifts off its line
function EggShow:_crackPose(now: number, egg: any)
	if self.hands then
		self:_clawPose(now, egg)
	end
	local open = 0
	for i = 1, 3 do
		if self.crackAt[i] then
			open += 0.7 * outBack(clamp01((now - self.crackAt[i]) / 0.14))
		end
	end
	local lid = self.lid or 0
	open += 0.5 * lid
	for _, q in ipairs(self.segs) do
		local a = now - q.at
		if a >= 0 then
			if not q.on then
				q.on = true
				egg.parts[q.a].Transparency, egg.parts[q.b].Transparency = 0, 0
			end
			local u = outQuad(clamp01(a / 0.05))
			egg.sizes[q.a] = Vector3.new(q.len * (0.3 + 0.7 * u), (0.2 + 0.1 * open) * q.w, 0.24)
			egg.sizes[q.b] = Vector3.new(q.len * (0.25 + 0.7 * u), (0.05 + 0.085 * open) * q.w, 0.34)
			egg.dirty = true
		end
	end
	if not self.crackAt[3] or self.meshEgg then
		return
	end
	local line = self:_lidLine()
	local th = self.crackTh or 0
	local d = Vector3.new(math.sin(th), 0, -math.cos(th))
	if not self.lidList then
		-- everything above the line belongs to the lid; under it lies the light
		self.lidList = {}
		local k = self.eggH / EGG_H
		for i, r in ipairs(egg.rels) do
			local n = egg.parts[i].Name
			if r.Position.Y > line + 0.05 and egg.parts[i].Transparency < 0.99 and (n ~= "Crack" and n ~= "CrackLight" or r.Position.Y > line + 0.09 * self.eggH) then
				table.insert(self.lidList, { i = i, rel = r })
			end
		end
		local light = HOT:Lerp(self:_glow(now), 0.2)
		local R = self:_surface(line - 0.1, d)
		self.lidLight = {}
		for i = 0, 1 do
			local w = Vector3.new(R * 1.7, 0.3, R * 0.85)
			local n = self:_eggPart("CrackLight", if i == 0 then w else Vector3.new(w.Z, 0.3, w.X), CFrame.new(0, line, 0), light)
			egg.parts[n].Material = Enum.Material.Neon
			table.insert(self.lidLight, n)
		end
		-- teeth: the broken edge is jagged above and below
		for i = 0, 6 do
			local an = th + math.rad(-78 + 26 * i)
			local e = Vector3.new(math.sin(an), 0, -math.cos(an))
			local low = i % 2 == 0
			local y = line + (if low then 0.2 else -0.2) * k
			local r = self:_surface(line + (if low then -0.1 else 0.1), e) - 0.16
			local p = Vector3.new(0, y, 0) + e * r
			local rel = CFrame.lookAt(p, p + e)
			local n = self:_eggPart("Tooth", Vector3.new(0.62, 0.5, 0.36) * k, rel, shade(self:_shellColor(line + (if low then -0.2 else 0.2)), -0.1))
			if not low then
				table.insert(self.lidList, { i = n, rel = rel })
			end
		end
		self.lidR = R
		if self.nRays > 0 then
			for i = -1, 1 do
				local e = th + i * 0.6
				self:_leak(Vector3.new(math.sin(e) * R, line + 0.2, -math.cos(e) * R), now + 0.1 + 0.03 * i, 3)
			end
		end
	end
	local base = Vector3.new(0, line, 0) - d * (self.lidR * 0.75)
	local hinge = CFrame.lookAt(base, base + d)
	local move = hinge * CFrame.new(0, 0.3 * lid, 0) * CFrame.Angles(0.36 * lid, 0, 0) * hinge:Inverse()
	for _, q in ipairs(self.lidList) do
		egg.rels[q.i] = move * q.rel
	end
	for _, n in ipairs(self.lidLight) do
		local z = egg.sizes[n]
		egg.sizes[n] = Vector3.new(z.X, 0.3 + 1.5 * lid, z.Z)
		egg.rels[n] = CFrame.new(0, line + 0.5 * lid, 0)
	end
	egg.dirty = true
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

-- PROJECT TITAN: everybody comes out in his own way, on the same times (the camera and the words of the card hang on them).
-- a = seconds since the reveal, x = since it landed. Adds to y, yaw, pitch, roll, q (flat > 0), fwd, side
function EggShow:_entrance(kind: string, a: number, T: any, H: number, now: number): (number, number, number, number, number, number, number)
	local x = a - T.land
	local up = inOut(clamp01((a - T.rear) / (T.roar - T.rear)))
	local go = outCubic(clamp01((a - T.roar) / 0.09))
	local off = inOut(clamp01((a - T.calm + 0.25) / 0.4))
	local wait = 1 - go -- landed, has not struck yet
	local h = math.min(H, 9)
	if kind == "S" then -- heavy: leans over, one foot up, and the roar is a second stomp
		if x < 0 then
			return 0, 0, 0, 0, 0, 0, 0
		end
		local hit = a - T.roar
		return 0, 0, 0, 0.13 * up * wait, (if hit > 0 then 0.24 * math.exp(-hit / 0.12) * math.cos(17 * hit) else 0), 0, 0
	elseif kind == "T" then -- runner: skids in and digs its claws into the ground
		if x < 0 then
			return 0, 0, 0, 0, 0, -0.3 * h * clamp01(a / T.rise), 0
		end
		local s = 1 - outCubic(clamp01(x / 0.3))
		return 0, 0.35 * s, 0.16 * s, 0, 0, -0.3 * h * s, 0
	elseif kind == "H" then -- hopper: springs at you, and never stands still for long
		if x < 0 then
			return 0, 0, 0, 0, 0, 0, 0
		end
		local b = (a - T.roar) / 0.42
		local y, q = 0, 0
		if b > 0 and b < 1 then
			y, q = 0.3 * h * 4 * b * (1 - b), -0.14 * math.sin(math.pi * b)
		elseif b >= 1 then
			local c = (b - 1) * 0.42
			q = 0.26 * math.exp(-c / 0.1) * math.cos(20 * c)
			local n = ((a - T.calm) % 1.9) / 0.36
			if a > T.calm + 0.3 and n < 1 then
				y, q = y + 0.09 * h * 4 * n * (1 - n), q - 0.06 * math.sin(math.pi * n)
			end
		end
		return y, 0, 0, 0, q + 0.1 * up * wait, 0, 0
	elseif kind == "K" then -- stalker: lands low, stays down, dead still ... and strikes far
		if x < 0 then
			return 0, 0, 0, 0, 0, 0, 0
		end
		local low = outCubic(clamp01(x / 0.12)) * wait
		return 0, 0, -0.26 * up * wait, 0, 0.17 * low, 0.1 * h * go * (1 - off), 0
	elseif kind == "C" then -- scuttler: a dash to one side, a dash to the other
		if x < 0 then
			return 0, 0, 0, 0, 0, 0, 0
		end
		local span = math.max(0.1, T.roar - T.land)
		local u = clamp01(x / span)
		local s = math.sin(TAU * u) * (0.6 + 0.4 * math.sign(math.sin(TAU * u))) * wait
		return 0, 0.45 * math.cos(TAU * u) * wait * u, 0, 0.05 * math.sin(now * 55) * wait * u, 0, 0, 0.16 * h * s
	elseif kind == "L" then -- slime and snake: pours down, wobbles, and rises swaying
		if x < 0 then
			local v = clamp01((a - T.rise) / (T.drop - T.rise))
			return 0, 0, 0, 0.1 * math.sin(v * 7), -0.1 * v, 0, 0
		end
		local sway = up * (1 - 0.6 * go)
		return 0, 0.1 * sway * math.sin(now * 3.1), 0, 0.12 * sway * math.sin(now * 4.4), 0.2 * math.exp(-x / 0.28) * math.cos(13 * x), 0, 0.03 * h * sway * math.sin(now * 4.4)
	elseif kind == "F" then -- flyer: touches down, spreads its wings and is up again; it swoops at you
		if x < 0 then
			return 0, 0, 0, 0.12 * math.sin(a * 9), 0, 0, 0
		end
		local f = inOut(clamp01((x - 0.05) / 0.35))
		local dive = go * (1 - off)
		return f * h * (0.13 + 0.035 * math.sin(now * 2.7) - 0.05 * dive), 0, -0.1 * dive, 0.06 * f * math.sin(now * 1.35), -0.12 * f * math.exp(-x / 0.3), 0, 0.05 * h * f * math.sin(now * 1.35)
	end
	return 0, 0, 0, 0, 0, 0, 0
end

function EggShow:_revealPose(now: number)
	local rev = self.rev
	if not rev or not rev.model then
		return
	end
	local sc, T = self.sc, self.revT
	local a = now - self.revAt
	local H = self:RevealHeight()
	local deep = math.max(1, rev.hi.Z - rev.lo.Z)
	local slow = 1 / math.sqrt(math.max(1, H / 6)) -- big ones move slower
	local y, yaw, pitch, roll, q, k, fwd = 0, 0, 0, 0, 0, 1, 0
	local hp = math.min(0.42 * H + 1.2, 6) * (if self.I >= 2 or self.z >= 5 then 1.15 else 1)
	if self.calm then
		k = 0.8 + 0.2 * outCubic(clamp01(a / T.land))
		yaw = 0.2
		q = 0.02 * math.sin(2.4 * a) -- (reduced motion: it only breathes)
	elseif a < T.land then
		if a < T.drop then
			local u = outCubic(clamp01(a / T.rise))
			local v = clamp01((a - T.rise) / (T.drop - T.rise))
			y = hp * (0.15 + 0.85 * u) + 0.05 * H * math.sin(math.pi * 0.5 * v) -- it hangs, and still creeps up
			q = -0.2 * (1 - u) + 0.16 * inOut(v) -- drawn long on the way up, then it pulls itself together
			k = 0.35 + 0.65 * outBack(clamp01(a / (T.rise * 1.3)))
			pitch = 0.1 * inOut(v)
		else
			local u = clamp01((a - T.drop) / (T.land - T.drop))
			y = (hp + 0.05 * H) * (1 - u * u)
			q = 0.16 - 0.44 * outQuad(u)
			pitch = 0.1 * (1 - u)
		end
		yaw = -2.5 * (1 - outCubic(clamp01(a / (T.land * 0.92))))
	else
		local x = a - T.land
		q = 0.42 * math.exp(-x / 0.11) * math.cos(19 * slow * x) -- flat on impact, back up past its height
		-- rears back, then comes at the camera
		local up = inOut(clamp01((a - T.rear) / (T.roar - T.rear)))
		local go = outCubic(clamp01((a - T.roar) / 0.09))
		local off = inOut(clamp01((a - T.calm + 0.25) / 0.4))
		local lunge = go * (1 - off)
		local rear = up * (1 - go)
		pitch = 0.24 * rear - 0.2 * lunge
		fwd = (-0.12 * rear + (0.2 + 0.05 * self.I) * lunge) * math.min(H, 9)
		k = 1 + 0.12 * lunge
		q += 0.13 * rear - 0.1 * lunge
		yaw = math.rad(24) * (0.45 * up + 0.5 * go * (1 - 0.5 * off))
		if a > T.roar then -- the growl shakes all of it
			local g = lunge * (0.65 + 0.35 * math.sin(a * 23))
			roll += 0.05 * g * math.sin(now * 61)
			yaw += 0.045 * g * math.sin(now * 47)
			pitch += 0.03 * g * math.sin(now * 71)
		end
		-- and then it breathes, shifts its weight, and now and again jerks its head at you
		local b = a - T.calm + 0.15
		if b > 0 then
			local w = inOut(clamp01(b / 0.5))
			q += -0.045 * w * math.sin(3.4 * slow * b)
			roll += 0.032 * w * math.sin(1.55 * slow * b)
			yaw += 0.1 * w * math.sin(0.9 * b)
			local s = (b - 1.05) % 2.3
			if b > 1.05 then
				local j = outCubic(clamp01(s / 0.07)) * (1 - inOut(clamp01((s - 0.3) / 0.3)))
				pitch -= 0.09 * j
				fwd += 0.06 * H * j
				yaw += (0.17 - yaw) * 0.7 * j
			end
		end
	end
	local aside = 0
	if not self.calm then
		local e1, e2, e3, e4, e5, e6, e7 = self:_entrance(self.revKind, a, T, H, now)
		y, yaw, pitch, roll, q, fwd, aside = math.max(0, y + e1), yaw + e2, pitch + e3, roll + e4, q + e5, fwd + e6, e7
	end
	if a >= T.land and not self.revLanded then
		self.revLanded = true
		self.landAt = now
		local top = self.center + UP * self:_pedTop(now)
		local big = self.I >= 2 or self.z >= 5
		self.sound("egg_land", if big then 0.6 else 0.85, 1.3)
		self.sound("egg_burst", if big then 0.6 else 0.9, if big then 1.2 else 0.7)
		if self.chips > 0 then
			local wide = 2.2 + math.max(rev.hi.X, rev.hi.Z) * 0.9
			local n = if self.chips >= 10 then 14 else 7
			for i = 1, n do -- the dust rolls away over the ground
				local an = (i + self.rng:NextNumber(-0.3, 0.3)) / n * TAU
				local d = Vector3.new(math.cos(an), 0.1, math.sin(an))
				local b = self.rng:NextNumber(0.35, 0.8) * math.sqrt(sc)
				self:_puff(top + d * (wide * 0.35) + UP * 0.25, d.Unit, wide * self.rng:NextNumber(0.8, 1.3), now, self.rng:NextNumber(0.4, 0.62), b, b * 1.5, Color3.fromRGB(226, 220, 208))
				local f = self.puffs[#self.puffs]
				f.solid, f.part.Transparency = true, 0
			end
		end
		self.vfx("Shock", top + UP * 0.15, (3.4 + math.max(rev.hi.X, rev.hi.Z)) * 1.4, self:_glow(now), if big then 2 else 1)
		self:_confetti(now, self.center + UP * (self:_pedTop(now) + H * 0.6))
	end
	if a >= T.roar and not self.revRoared and not self.calm then
		self.revRoared = true
		if self.revKind == "S" and self.chips > 0 then -- the second stomp
			self.vfx("Shock", self.center + UP * (self:_pedTop(now) + 0.15), 3 + math.max(rev.hi.X, rev.hi.Z), self:_glow(now), 1)
			self.sound("egg_land", 0.7, 1)
		end
		self.sound("drop_roar", if self.I >= 2 or self.z >= 5 then 0.6 else 0.95, 1.5)
		self.sound("egg_strain", 0.5, 1.4)
	end
	if self.sil then -- black until it drops
		local u = clamp01((a - T.drop) / (T.land - T.drop))
		if u >= 1 then
			self.sil:Destroy()
			self.sil = nil
		else
			self.sil.FillTransparency = u * u
			self.sil.OutlineTransparency = 0.15 + 0.85 * u
		end
	end
	local limbs = CFrame.new()
	if rev.bones then
		if a < T.land and not self.calm then
			-- out of the shell curled up, then arms, legs, wings and tail burst open while it hangs, and reach for the ground
			local open = inOut(clamp01((a - 0.25 * T.rise) / (0.85 * T.rise)))
			local down = inOut(clamp01((a - T.drop) / (T.land - T.drop)))
			Rig.Curl(rev.bones, 1 - 1.4 * open + 0.4 * down)
		else
			-- on its feet: they stay where they landed while the body gives, rears back, roars and comes at you
			local roar = clamp01((a - T.roar) / 0.09) * (1 - inOut(clamp01((a - T.calm + 0.25) / 0.4)))
			limbs = stand(rev, now, math.clamp(q, -0.35, 0.45), pitch, roll, if self.calm then 0 else roar)
			pitch, roll = 0, 0
		end
	end
	y += math.abs(math.sin(pitch)) * deep * 0.3 -- it tips over its edge, not into the pedestal
	local dir = self.toCam
	local pos = self.center + UP * (self:_pedTop(now) + y) + self.revDir * fwd + self.side * aside
	self.revY = y
	poseRig(rev, CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll) * limbs, squash(math.clamp(q, -0.35, 0.45), k))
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
			if f.solid then
				s *= 1 - u * u
				f.part.Size = Vector3.one * math.max(0.05, s)
			else
				f.part.Transparency = 0.15 + 0.85 * u
			end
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
	self:_shardPose(now)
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
function EggShow:_pull(now: number): number
	if self.calm then
		return 1
	end
	return self.pull0 + (self.pull1 - self.pull0) * inOut(clamp01((now - self.pullAt - PULL_WAIT) / PULL_T))
end

function EggShow:_lockedCamera(d: number, now: number): CFrame
	local k = self.camK * self:_pull(now)
	local pos = self.center + self.camDir * (d * k) + UP * (CAM_Y * k)
	return CFrame.lookAt(pos, pos - self.camDir * math.cos(CAM_UP) + UP * math.sin(CAM_UP))
end

function EggShow:Camera(now: number): (CFrame, number, CFrame, number)
	local c = self.center
	local goal: CFrame
	local fov, speed = CAM_FOV, 9
	local amp, turn = 0, false
	if self.rev then
		-- every move is a curve of the show's own time: the camera is always exactly there
		speed = 1000
		local T = self.revT
		local Hr = self:RevealHeight()
		local wide = self.rev.hi.X - self.rev.lo.X
		local a = now - self.revAt
		local top = self:_pedTop(now)
		local rare = T == REV_RARE
		-- so far off that it fills the picture from under the words to the lower edge, whatever its shape (long ones reach forward)
		local front = math.clamp(-self.rev.lo.Z * 0.75, 0.5, 7)
		local d = front + 2.1 * math.max(Hr, wide * 0.62, 3.2)
		fov = 54
		-- low and close, a little under its eyes; it swings round slowly all the time
		local yaw = math.rad(24)
		local eye, aim = Hr * 0.4 + 0.8, math.max(Hr, wide * 0.62) * 0.75
		if self.calm then
			d *= 1.05
		else
			local fall = inOut(clamp01((a - T.drop) / (T.land - T.drop)))
			yaw += math.rad(16) * (1 - outCubic(clamp01(a / T.land))) - math.rad(5) * math.sin(math.max(0, a - T.calm) * 0.45)
			aim += (self.revY or 0) * 0.55 * (1 - fall)
			if self.z >= 5 then
				-- Massive and up: from the ground, looking up at it: it comes down like a tower; then up to its face
				local far = 1 - inOut(clamp01((a - T.land - 0.06) / (T.roar - T.land - 0.06)))
				d *= 0.82 + 0.16 * far
				eye += (1.3 - eye) * far
				aim -= Hr * 0.08 * far
			elseif rare then -- the black shape fills the picture first
				d *= 0.8 + 0.2 * fall
			else
				d *= 0.9 + 0.1 * fall
			end
			fov += 7 * fall * (if a < T.land then 1 else 0) -- it opens while the monster falls and slams shut
				- (4 + 1.5 * self.I) * thump(a - T.land, 0.13)
			-- leans in with the rearing, is thrown back by the roar, creeps closer while it stares
			local up = inOut(clamp01((a - T.rear) / (T.roar - T.rear)))
			local go = outCubic(clamp01((a - T.roar) / 0.12))
			local off = inOut(clamp01((a - T.calm + 0.2) / 0.6))
			d *= 1 + 0.05 * up * (1 - go) - 0.08 * go * (1 - off) - 0.05 * off - 0.05 * clamp01((a - T.calm) / 4)
			fov += 5 * go * (1 - off)
		end
		local dir = rotY(self.toCam, yaw)
		self.revDir = dir
		local foot = c + UP * top
		goal = CFrame.lookAt(foot + dir * d + UP * math.max(eye, 1.6 - top), foot + UP * aim)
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
					z += 3 * outCubic(clamp01((now - self.crackAt[k]) / 0.25))
				end
			end
			if self.hatched then
				z += 2 * clamp01((now - self.hatched) / CORE_T)
			end
			for k = 1, 3 do
				if self.crackAt[k] then
					z += 2.2 * thump(now - self.crackAt[k], 0.07) -- a punch with every bite
				end
			end
			z += 2.5 * (self.lid or 0)
			-- (it stays where it is, the lens narrows and turns to the middle of the egg)
			local w = math.clamp(1.6 - 0.6 * self.S, 0.3, 1)
			fov -= z * w
			goal = self:_lockedCamera(d, now)
			local mid = c + UP * (self:_pedTop(now) + self.eggH * self.S * 0.53)
			goal = goal:Lerp(CFrame.lookAt(goal.Position, mid), math.min(1, z * w / 11))
		else
			goal = self:_lockedCamera(d, now)
		end
		speed = 1000 -- exactly there: from here on only the egg moves
	elseif self.nest then
		goal = self:_lockedCamera(CAM_D, now)
	elseif now < self.plopAt then
		-- nearer to the monster, on the same line: one straight pull-back follows
		goal = self:_lockedCamera(math.min(CAM_D, 12 + 0.5 * math.max(0, self.Hm - 5)), now)
	else
		goal = self:_lockedCamera(CAM_D, now)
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
		if self.rev then
			local T, big = self.revT, if self.I >= 2 or self.z >= 5 then 1.8 else 1
			kick(self.revAt + T.land, 0.42 * big, 0.12)
			if now >= self.revAt + T.roar then -- the roar
				amp += 0.1 * big * (1 - inOut(clamp01((now - self.revAt - T.roar) / (T.calm - T.roar))))
			end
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
	kill(self.sil)
	kill(self.pre)
	for _, e in ipairs(self.shards) do
		for _, p in ipairs(e.parts) do
			kill(p)
		end
	end
	self.shards = {}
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
