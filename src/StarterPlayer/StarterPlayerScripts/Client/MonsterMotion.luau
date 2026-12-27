-- Snipe for Monsters :: how every monster moves (v28). Maths only: no services, no instances, nothing is allocated per call.
-- A monster is one solid mesh, so a gait is made of where the whole body is, how it tips and how it is squashed. Eight ways to
-- move; GAITS names one per species (picked by looking at the 150 models), new species get one from their size and `feat`:
--   S stomper  : slow, tips onto one side, hangs, drops the foot, the whole body gives and rings
--   W walker   : two legs, brisk, shoulders swing against the hips
--   T runner   : four legs, gathers and reaches, back rocks
--   H hopper   : gives on landing, gathers, launches stretched, hangs, comes down nose first
--   K stalker  : freezes and turns its head to you, creeps low, then a short rush
--   C scuttler : darts, stops dead and trembles, darts the other way
--   L slider   : snakes left and right, pushes itself along in pulses
--   F floater  : bobs, drifts, tips into its drift, dips
-- All poses are OFFSETS from the place the server / WildPath says. side and surge never go past `slack` studs.
-- Pose / Idle / Panic / Struggle return: lift, side, surge (studs; surge > 0 = ahead), pitch (> 0 = nose up), yaw, roll (rad), sy (height
-- factor; width follows, so the volume stays).
local Motion = {}

local sin, cos, floor, exp, pi = math.sin, math.cos, math.floor, math.exp, math.pi
local TAU = pi * 2
local clamp, min, max, abs = math.clamp, math.min, math.max, math.abs

-- species 1..150, ten per line
local GAITS = "HHKHTKWFCH"
	.. "WHSSSKLWLH"
	.. "LHCSLTKCHS"
	.. "LSCTHHTTLK"
	.. "CHHKWFTLCW"
	.. "TKHCTSFCLW"
	.. "CLSSHTLWWF"
	.. "KSSWSFLWFS"
	.. "WHCTSWKSFW"
	.. "FKCKLFWCTC"
	.. "KSKSHKTSTF"
	.. "FLCHKTCSKS"
	.. "HTSHFTCSWS"
	.. "HLFSLSKLFT"
	.. "HLLFHWCKWS"

-- turn = how far it leans into a turn, breath = rad/s, look = seconds one look lasts, snap = seconds its head needs for a turn
local TRAIT = {
	S = { stride = 0.62, lo = 2.4, hi = 7.5, breath = 1.35, look = 3.6, snap = 0.55, act = "stomp", turn = 0.5 },
	W = { stride = 0.42, lo = 1.5, hi = 5, breath = 2.1, look = 2.4, snap = 0.22, act = "stomp", turn = 1 },
	T = { stride = 0.95, lo = 3, hi = 8, breath = 2.5, look = 2.2, snap = 0.18, act = "lunge", turn = 1.3 },
	H = { stride = 0.95, lo = 2.6, hi = 7.5, breath = 2.7, look = 2, snap = 0.16, act = "jump", turn = 0.8 },
	K = { stride = 0.5, lo = 1.8, hi = 5, breath = 1.6, look = 3, snap = 0.12, act = "lunge", turn = 0.8 },
	C = { stride = 0.24, lo = 0.9, hi = 2.2, breath = 3.2, look = 1.5, snap = 0.09, act = "lunge", turn = 0.7 },
	L = { stride = 1.35, lo = 4, hi = 11, breath = 1.8, look = 3, snap = 0.5, act = "lunge", turn = 1.2 },
	F = { stride = 1, lo = 3, hi = 9, breath = 1.6, look = 3.2, snap = 0.6, act = "swoop", turn = 1.8 },
}
Motion.Trait = TRAIT
-- PROJECT TITAN: what it does by itself while it stands. Every species has ONE favourite (its signature, Motion.Signature) that it
-- shows most; the others of its kind now and then. In between it only breathes, shifts its weight and looks round
local HABITS = {
	S = { "stomp", "roar", "yawn", "shake" },
	W = { "stomp", "sniff", "scratch", "stretch", "roar" },
	T = { "scratch", "sniff", "stretch", "shake", "lunge" },
	H = { "jump", "sniff", "shake", "rear" },
	K = { "lurk", "lunge", "rear", "roar" },
	C = { "lunge", "shake", "rear", "sniff" },
	L = { "rear", "lunge", "yawn", "shake" },
	F = { "swoop", "spin", "roar", "bow" },
}
Motion.Habits = HABITS

local function ss(a: number, b: number, x: number): number
	x = clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
Motion.Ease = ss

-- the same number for the same n on every client, 0..1
local function hash(n: number): number
	local v = sin(n * 12.9898 + 4.137) * 43758.5453
	return v - floor(v)
end
Motion.Hash = hash

-- keyframes { x1, y1, x2, y2, ... } with a soft in and out at every key
local function keys(k: { number }, x: number): number
	if x <= k[1] then
		return k[2]
	end
	for i = 3, #k, 2 do
		if x < k[i] then
			local f = (x - k[i - 2]) / (k[i] - k[i - 2])
			return k[i - 1] + (k[i + 1] - k[i - 1]) * f * f * (3 - 2 * f)
		end
	end
	return k[#k]
end

-- a blow at time 0: gives fast, then rings out. T = seconds (or phase) until it is quiet
local function ring(t: number, T: number): number
	local q = t / T
	if q <= 0 or q >= 1 then
		return 0
	elseif q < 0.1 then
		return q * 10
	end
	q = (q - 0.1) / 0.9
	return exp(-4.5 * q) * cos(8.5 * q) * (1 - q)
end
Motion.Ring = ring

function Motion.GaitOf(s: number, feat: any, h: number?): string
	local g = string.sub(GAITS, s, s)
	if g ~= "" then
		return g
	end
	local f = if type(feat) == "table" then feat else {}
	local body, legs = tonumber(f.body) or 0, tonumber(f.legs) or 0
	if legs == 2 then
		return if body == 3 or body == 4 then "C" else "F"
	elseif (h or 7) > 9 then
		return "S"
	elseif body == 4 then
		return if (tonumber(f.eyes) or 0) % 2 == 1 then "K" else "T"
	elseif body == 3 then
		return if legs == 1 then "C" else "H"
	elseif body == 2 then
		return if legs == 1 then "L" else "H"
	end
	return if legs == 1 then "T" else "W"
end

-- the one thing this species does most while it stands
function Motion.Signature(s: number, gait: string?): string
	local list = HABITS[gait or Motion.GaitOf(s, nil)]
	return list[1 + floor(hash(s * 1.37 + 2) * #list)]
end

-- one monster. seed: any number that is the same for everybody (wild seed, pet id); h, hw, hd = height, half width, half length
function Motion.New(s: number, feat: any, seed: number, h: number, hw: number, hd: number, slack: number?): any
	local gait = Motion.GaitOf(s, feat, h)
	local t = TRAIT[gait]
	local r1, r2, r3 = hash(seed % 10007 + s), hash(seed % 9973 * 1.7 + 11), hash(seed % 7919 * 0.61 + 5)
	return {
		-- its habits, the signature first; mood: see Motion.Act
		sign = Motion.Signature(s, gait), habits = HABITS[gait], mood = {}, nap = 0,
		gait = gait, t = t, h = h, hw = hw, hd = hd,
		stride = clamp(t.stride * h, t.lo, t.hi) * (0.9 + 0.2 * r1), -- nobody has quite the same step
		u0 = floor(r2 * 64) * 2 + r3 * 2, -- where in its walk it starts
		o = r1 * TAU, n0 = floor(r2 * 5000), k = 0.88 + 0.24 * r3, left = if r3 < 0.5 then -1 else 1,
		kp = min(1, (if gait == "H" or gait == "F" then 0.55 else 0.82) * h / hd), kr = min(1, (if gait == "H" then 0.6 else 1.15) * h / hw), -- long flat bodies tip less (their nose would leave the ground too far)
		slack = min(slack or 1, 0.3 * max(hw, hd)),
		every = 6.5 + 5 * r2, -- seconds between two things it does while standing
		hover = if gait == "F" then clamp(0.075 * h, 0.3, 1) else 0,
	}
end

-- hopper, one hop = 0..1: ground 0..0.4, air 0.4..1
local H_SY = { 0, 0.98, 0.05, 0.8, 0.17, 0.95, 0.32, 0.81, 0.43, 1.15, 0.62, 1.02, 0.9, 1.07, 1, 0.98 }
local H_PITCH = { 0, -0.13, 0.08, -0.05, 0.32, -0.12, 0.46, 0.17, 0.72, 0.03, 0.95, -0.15, 1, -0.13 }

-- walking. walked = studs walked, clock = seconds
local function gaitPose(m: any, walked: number, clock: number): (number, number, number, number, number, number, number)
	local g, h = m.gait, m.h
	local u = walked / m.stride + m.u0
	if g == "S" then
		local n = floor(u)
		local p = u - n
		local s = if n % 2 == 0 then 1 else -1
		local up = if p < 0.64 then ss(0.14, 0.64, p) else 1 - ((p - 0.64) / 0.36) ^ 3 -- up slowly, hangs, drops
		local hit = ring(p, 0.5)
		local go = clamp((ss(0.08, 0.98, p) - p) * m.stride * 0.8, -m.slack, m.slack)
		return 0.022 * h * up, -s * 0.02 * h * up, go, 0.05 * up - 0.035 - 0.085 * hit, 0.13 * sin(pi * u), s * 0.135 * up, 1 + 0.035 * up - 0.155 * hit
	elseif g == "W" then
		local a = pi * u
		local sn = sin(a)
		local up = abs(sn)
		local down = max(0, 1 - up * 2.6)
		return 0.055 * h * up, 0.018 * h * sn, 0, -0.07 - 0.045 * cos(2 * a), 0.1 * sin(a + 0.9), 0.12 * sn, 1 + 0.035 * up - 0.08 * down * down
	elseif g == "H" then
		local n = floor(u)
		local p = u - n
		local air = if p > 0.4 then (p - 0.4) / 0.6 else 0
		local y = 4 * air * (1 - air)
		y = y * (1.35 - 0.35 * y) -- hangs at the top
		local go = clamp(((if p < 0.4 then 0.12 * p else 0.048 + 0.952 * air) - p) * m.stride, -m.slack, m.slack)
		local s = if hash(n % 997 + m.n0) < 0.5 then 1 else -1
		return clamp(0.145 * h, 0.3, 1.6) * y, 0, go, keys(H_PITCH, p), s * 0.07 * sin(pi * air), s * 0.06 * sin(pi * air), keys(H_SY, p)
	elseif g == "T" then
		local a = TAU * u
		local up = 0.5 + 0.5 * sin(a - 0.7)
		return 0.075 * h * up * up, 0, 0.35 * m.slack * sin(a + 0.6), 0.15 * sin(a) - 0.02, 0.05 * sin(pi * u), 0.06 * sin(pi * u + 0.5), 1 + 0.075 * sin(a + 1.1)
	elseif g == "C" then
		-- darts of about 1.5 body heights with a dead stop between them
		local D = clamp(1.5 * h, 6, 11) * m.k
		local c = walked / D + m.u0
		local n = floor(c)
		c -= n
		local q = ss(0.3, 0.97, c)
		local go = clamp((q - c) * D * 0.6, -m.slack, m.slack)
		local run = ss(0.26, 0.4, c) * (1 - ss(0.86, 1, c))
		local v = pi * ((walked + go) / m.stride)
		local s = if (n + m.n0) % 2 == 0 then 1 else -1
		local jit = sin(clock * 47 + m.o) * (1 - run)
		return 0.035 * h * abs(sin(v)) * run, 0, go, -0.11 * run + 0.06 * ss(0, 0.12, c) * (1 - ss(0.26, 0.4, c)), s * 0.17 * sin(pi * c) + 0.035 * sin(v) * run, 0.07 * sin(v) * run + 0.012 * jit,
			0.95 + 0.05 * run - 0.07 * ring(c, 0.3)
	elseif g == "L" then
		local a = TAU * u
		local push = sin(2 * a + 0.6)
		return 0, 0.06 * h * cos(a), 0.6 * m.slack * push, 0.05 * sin(2 * a - 0.8), 0.27 * sin(a), 0.1 * sin(a + 0.5), 1 - 0.095 * push
	elseif g == "F" then
		local t = clock * m.k + m.o
		local b = sin(t * 2.1)
		local dip = max(0, sin(t * 0.83)) ^ 6
		return m.hover + 0.06 * h * (0.5 + 0.5 * b) - 0.7 * m.hover * dip, 0.06 * h * sin(t * 1.15), 0.5 * m.slack * (sin(t * 0.83) * 0.4 + dip), -0.1 - 0.04 * cos(t * 2.1) - 0.06 * dip,
			0.13 * cos(t * 1.15 + 0.4), -0.12 * cos(t * 1.15), 1 + 0.03 * cos(t * 2.1)
	end
	-- K: freeze and look, creep, rush
	local D = clamp(1.7 * h, 9, 15) * m.k
	local c = walked / D + m.u0
	local n = floor(c)
	c -= n
	local rush = ss(0.72, 0.8, c) * (1 - ss(0.93, 1, c))
	local still = 1 - ss(0.2, 0.3, c) + ss(0.97, 1, c)
	local q = if c < 0.24 then 0.25 * c else if c < 0.74 then 0.06 + 1.02 * (c - 0.24) else 0.57 + 0.43 * ss(0, 1, (c - 0.74) / 0.26) ^ 0.8
	local go = clamp((q - c) * D * 0.7, -m.slack, m.slack)
	local v = pi * (walked + go) / m.stride
	local look = ss(0.02, 0.12, c) * (1 - ss(0.2, 0.3, c)) * (0.24 + 0.2 * hash(n % 997 + m.n0)) * (if hash(n % 991 + m.n0 + 7) < 0.5 then 1 else -1)
	local sn = sin(v)
	local w = 1 - still
	return (0.03 + 0.03 * rush) * h * abs(sn) * w, 0.012 * h * sn * w, go, 0.05 * min(still, 1) - 0.1 * w - 0.05 * rush, look + 0.085 * sin(v + 0.7) * w, 0.075 * sn * w, 0.985 - 0.07 * w * (1 - rush) + 0.02 * abs(sn) * w
end

function Motion.Pose(m: any, walked: number, clock: number): (number, number, number, number, number, number, number)
	local lift, side, surge, pitch, yaw, roll, sy = gaitPose(m, walked, clock)
	return lift, side, surge, pitch * m.kp, yaw, roll * m.kr, sy
end

-- studs the body must go up when it tips, so that it turns over the edge of its feet and not into the floor
local FOOT = 0.72 -- the feet stand on this part of the footprint
function Motion.Stand(m: any, pitch: number, roll: number): number
	local a, b = m.hw * abs(sin(roll)), m.hd * abs(sin(pitch))
	return FOOT * (if a > b then a + 0.35 * b else b + 0.35 * a)
end

-- one thing a standing monster does now and then, t seconds after it began: returns the seven + how long it takes
local ACT_T = { stomp = 1.15, jump = 1.05, lunge = 0.95, swoop = 1.5, twitch = 0.45, roar = 1.7, yawn = 2.4, sniff = 2, stretch = 2.6, shake = 0.95, scratch = 1.7, lurk = 2.8, rear = 2.1, spin = 1.7, bow = 1.8 }
Motion.ActTime = ACT_T
local J_SY = { 0, 1, 0.24, 0.78, 0.34, 1.14, 0.5, 1.02, 0.66, 1.06, 0.7, 0.98, 0.76, 0.8, 0.9, 1.03, 1.05, 1 }
function Motion.Act(m: any, name: string, t: number, dir: number): (number, number, number, number, number, number, number)
	local h = m.h
	-- mood: what jaw, head, arms, tail, wings and one foot do with it (CreatureRig; a mesh without bones only moves as a whole)
	local d = m.mood
	d.dir = dir
	if name == "roar" then -- breathes in, throws its head up and open, shakes, closes
		local inn = ss(0, 0.4, t) * (1 - ss(0.45, 0.6, t))
		local out = ss(0.45, 0.62, t) * (1 - ss(1.25, 1.7, t))
		d.jaw, d.headP, d.arm, d.wing, d.tail = 0.75 * out, 0.5 * out - 0.25 * inn, 0.8 * out, 0.8 * out, out
		return 0, 0, 0.03 * h * out, 0.16 * out - 0.12 * inn + 0.02 * out * sin(t * 47), 0, 0.03 * out * sin(t * 61), 1 - 0.05 * inn + 0.05 * out
	elseif name == "yawn" then
		local o = ss(0.2, 0.9, t) * (1 - ss(1.6, 2.1, t))
		local set = ss(2, 2.15, t) * (1 - ss(2.15, 2.4, t))
		d.jaw, d.headP, d.arm = 0.55 * o, 0.28 * o - 0.1 * set, 0.2 * o
		return 0, 0, 0, 0.12 * o - 0.05 * set, 0, 0.06 * dir * o, 1 + 0.06 * o - 0.03 * set
	elseif name == "sniff" then -- nose down, three short breaths, looks up
		local low = ss(0, 0.4, t) * (1 - ss(1.45, 1.9, t))
		d.headP, d.headY, d.tail = -0.5 * low, dir * 0.35 * low * sin(t * 2.6), 0.5 * low
		return 0, 0, 0.03 * h * low, -0.15 * low, dir * 0.2 * low * sin(t * 2.6), 0, 1 + 0.02 * low * sin(t * 17)
	elseif name == "stretch" then -- chest down and forward, long back, then up again
		local a = ss(0, 0.7, t) * (1 - ss(1.4, 1.9, t))
		local up = ss(1.5, 1.95, t) * (1 - ss(2.1, 2.6, t))
		d.headP, d.arm, d.wing, d.tail, d.jaw = 0.35 * a, 0.5 * a, 0.6 * a, 0.4 * a, 0.2 * a
		return 0, 0, (0.05 * a - 0.02 * up) * h, -0.22 * a + 0.1 * up, 0, 0.02 * sin(t * 20) * a, 1 - 0.07 * a + 0.04 * up
	elseif name == "shake" then -- like a wet dog: starts at the head and runs down
		local e = ss(0, 0.12, t) * (1 - ss(0.5, 0.95, t))
		d.headR, d.tail, d.wing, d.arm = 0.35 * e * sin(t * 40), 1.4 * e, 0.4 * e, 0.12 * e
		return 0, 0, 0, 0, 0.09 * e * sin(t * 37), 0.13 * e * sin(t * 40 - 0.9), 1 - 0.03 * e
	elseif name == "scratch" then -- one foot comes up and rakes the ground
		local e = ss(0, 0.25, t) * (1 - ss(1.35, 1.7, t))
		d.paw, d.rake, d.headP = 0.5 * e, e * sin(max(0, t - 0.25) * 13), -0.2 * e
		return 0, -dir * 0.025 * h * e, 0, -0.05 * e, dir * 0.05 * e, dir * 0.05 * e, 1
	elseif name == "lurk" then -- sinks down, dead still, only the head follows something
		local e = ss(0, 0.8, t) * (1 - ss(2.35, 2.8, t))
		d.headY, d.headP, d.tail = dir * 0.5 * e * (ss(0.9, 1.1, t) - 2 * ss(1.6, 1.75, t)), 0.1 * e, -0.7 * e
		return 0, 0, -0.03 * h * e, -0.04 * e, 0, 0, 1 - 0.13 * e
	elseif name == "rear" then -- as tall as it can, sways, comes down
		local e = ss(0, 0.5, t) * (1 - ss(1.5, 1.8, t))
		local hit = ring(t - 1.78, 0.32)
		d.arm, d.headP, d.wing, d.jaw = 0.75 * e, -0.12 * e, 0.7 * e, 0.25 * e
		return 0, 0, -0.02 * h * e, 0.23 * e - 0.07 * hit, 0, 0.08 * e * sin(t * 5), 1 + 0.08 * e - 0.08 * hit
	elseif name == "spin" then -- floaters: once round
		local e = ss(0.1, 1.45, t)
		d.spin = dir * TAU * e
		d.wing, d.arm = sin(pi * e) * 0.8, sin(pi * e) * 0.5
		return 0.08 * h * sin(pi * e), 0, 0, 0, dir * TAU * e, -dir * 0.16 * sin(pi * e), 1
	elseif name == "bow" then
		local e = ss(0, 0.5, t) * (1 - ss(1.1, 1.6, t))
		d.headP, d.arm, d.wing = -0.3 * e, 0.6 * e, 0.4 * e
		return -0.5 * m.hover * e, 0, 0, -0.22 * e, 0, 0, 1
	elseif name == "stomp" then -- rears back onto one side, holds, brings the foot down
		local up = if t < 0.55 then ss(0, 0.48, t) else 1 - min(1, (t - 0.55) / 0.12) ^ 2
		d.paw, d.arm = up, 0.3 * up
		local hit = ring(t - 0.65, 0.5)
		return 0.015 * h * up, -dir * 0.02 * h * up, 0.03 * h * hit, 0.13 * up - 0.12 * hit, dir * 0.12 * up, dir * 0.14 * up, 1 + 0.05 * up - 0.14 * hit
	elseif name == "jump" then
		local a = clamp((t - 0.3) / 0.4, 0, 1)
		return 0.2 * h * 4 * a * (1 - a), 0, 0, -0.09 * ss(0, 0.24, t) * (1 - ss(0.26, 0.36, t)) + 0.1 * sin(pi * a), dir * 0.5 * ss(0.3, 0.7, t) * (1 - ss(0.85, 1.05, t)), 0, keys(J_SY, t)
	elseif name == "lunge" then -- coils back, strikes, holds the bite, draws back
		local coil = ss(0, 0.32, t) * (1 - ss(0.36, 0.43, t))
		local go = ss(0.36, 0.45, t) * (1 - ss(0.58, 0.93, t))
		d.jaw, d.headP, d.arm = 0.5 * ss(0.3, 0.4, t) * (1 - ss(0.44, 0.48, t)) + 0.1 * go, 0.12 * go - 0.12 * coil, 0.45 * go
		return 0.04 * h * go, 0, (0.21 * go - 0.09 * coil) * h, -0.13 * coil + 0.17 * go - 0.12 * ring(t - 0.44, 0.35), 0, dir * 0.08 * go, 1 - 0.17 * coil + 0.08 * go
	elseif name == "swoop" then
		local p = t / 1.5
		local up = sin(TAU * p) * (1 - 0.3 * p)
		return max(-0.6 * m.hover, 0.13 * h * up), dir * 0.08 * h * sin(pi * p), 0.06 * h * sin(pi * p), 0.18 * up, dir * 0.35 * sin(pi * p), -dir * 0.24 * sin(pi * p), 1 + 0.05 * up
	end
	-- twitch
	local e = exp(-t * 7) * (1 - t / 0.45) * min(1, t * 40)
	return 0, 0, 0, 0.03 * e, 0.13 * dir * sin(t * 55) * e, 0.09 * sin(t * 48) * e, 1 - 0.03 * e
end

-- where it looks (rad): holds a direction, then turns its head fast, a little too far and back
local function lookAt(m: any, n: number): number
	local a = hash(n % 4093 + m.n0)
	return if a < 0.3 then 0 else (a - 0.65) * 1.35
end
function Motion.Look(m: any, clock: number): number
	local x = clock / (m.t.look * m.k) + m.o
	local n = floor(x)
	local f = (x - n) * m.t.look * m.k / m.t.snap
	local to = lookAt(m, n)
	if f >= 1.6 then
		return to
	end
	local from = lookAt(m, n - 1)
	local e = if f < 1 then ss(0, 1, f) * 1.09 else 1.09 - 0.09 * ss(1, 1.6, f)
	return from + (to - from) * e
end

-- standing. face = nil or the yaw (from its heading) of something it stares at instead of looking round; calm = no stomps, lunges, twitches
function Motion.Idle(m: any, clock: number, face: number?, calm: boolean?): (number, number, number, number, number, number, number)
	local t, h = m.t, m.h
	table.clear(m.mood)
	-- a nap now and then (only where nobody looks: calm = false); wakes up when somebody comes
	local z = clock / 74 + m.o * 1.7
	local doze = not calm and m.gait ~= "F" and hash(floor(z) % 997 + m.n0) < 0.4 and z % 1 > 0.55 and z % 1 < 0.8
	local dt = clamp(clock - (m.clock or clock), 0, 0.2)
	m.clock = clock
	m.nap = clamp(m.nap + dt * (if doze then 0.7 else -3), 0, 1)
	local nap = ss(0, 1, m.nap)
	local b = sin(clock * t.breath * m.k + m.o)
	if nap > 0 then -- slower and deeper
		b += (1.8 * sin(clock * 1.05 + m.o) - b) * nap
	end
	local shift = sin(clock * 0.47 * m.k + m.o * 2)
	shift *= 1.5 - 0.5 * shift * shift -- rests on one side, then on the other
	local lift, side, surge, pitch, yaw, roll, sy = 0, shift * 0.012 * h, 0, 0.012 * b, face or Motion.Look(m, clock), -shift * 0.03, 1 + 0.026 * b
	if m.gait == "F" then
		local q = clock * m.k + m.o
		lift = m.hover + 0.05 * h * (0.5 + 0.5 * sin(q * 1.9))
		side, roll = 0.05 * h * sin(q * 0.9), -0.07 * cos(q * 0.9)
		pitch = -0.03 * cos(q * 1.9)
	elseif m.gait == "L" then
		yaw += 0.05 * sin(clock * 1.3 + m.o)
	end
	if nap > 0 then
		pitch -= 0.05 * nap
		yaw *= 1 - nap
		sy -= 0.09 * nap
		m.mood.headP, m.mood.headR, m.mood.tail = -0.42 * nap, 0.12 * nap, -0.8 * nap
	end
	if not calm and nap < 0.02 then
		local x = clock / m.every + m.o
		local n = floor(x)
		local at = (x - n) * m.every
		if at < 2.8 then
			local r = hash(n % 4001 + m.n0 + 3)
			local name = if r < 0.34 then m.sign elseif r < 0.56 then m.habits[1 + floor((r - 0.34) / 0.22 * 0.999 * #m.habits)] elseif r < 0.8 then "twitch" else nil
			if name and at < ACT_T[name] then
				local a1, a2, a3, a4, a5, a6, a7 = Motion.Act(m, name, at, if r * 100 % 2 < 1 then 1 else -1)
				lift += a1
				side += a2
				surge += a3
				pitch += a4
				yaw += a5
				roll += a6
				sy += a7 - 1
			end
		end
	end
	return lift, side, surge, pitch, yaw, roll, sy
end

-- a bullet struck close by, t seconds ago: ducks, leaps aside, lands hard, then runs scared for a while
Motion.PANIC_T = 2.4
function Motion.Panic(m: any, t: number, amount: number, dir: number): (number, number, number, number, number, number, number)
	if t < 0 or t >= 2.4 then
		return 0, 0, 0, 0, 0, 0, 1
	end
	local h, k = m.h, 0.5 + 0.5 * amount
	local a = clamp((t - 0.09) / 0.34, 0, 1)
	local air = 4 * a * (1 - a)
	local duck = ss(0, 0.05, t) * (1 - ss(0.07, 0.13, t))
	local hit = ring(t - 0.42, 0.4)
	local fear = ss(0.42, 0.55, t) * (1 - ss(1.3, 2.4, t))
	return 0.17 * h * air * k, 0, 0, (0.13 * air - 0.08 * fear) * k, dir * (0.42 * air + 0.17 * sin(t * 10) * fear) * k, (dir * -0.13 * air + 0.05 * sin(t * 41) * fear) * k,
		1 - (0.2 * duck + 0.17 * hit - 0.07 * air + 0.05 * fear) * k
end

-- shot: seconds since the hit, 0..HIT_T. Returns the seven + spin (rad) + size factor. It is thrown back (surge < 0 = away from the shooter)
Motion.HIT_T = 0.5
function Motion.Hit(h: number, t: number): (number, number, number, number, number)
	local blow = ss(0, 0.05, t)
	local a = clamp((t - 0.05) / 0.45, 0, 1)
	local up = 0.42 * h * a * (2 - a) -- lift
	local away = 0.12 * h * blow + 0.35 * h * a
	local tip = 0.35 * blow + 1.5 * a * a
	local sy = if t < 0.05 then 1 - 0.38 * blow else 0.62 + 0.62 * ss(0.05, 0.16, t) - 0.24 * ss(0.16, 0.34, t)
	return up, away, tip, sy, 1 - ss(0.3, 0.5, t)
end

-- held in two hands: t = seconds since it was picked up. Fights hard, tires, goes still, and starts again now and then
function Motion.Struggle(m: any, t: number, clock: number): (number, number, number, number, number, number)
	local w = 1 - ss(0.9, 2.4, t)
	local every = 5.5 + 2.5 * hash(m.n0)
	local x = max(0, t - 2.4) / every
	local n = floor(x)
	local at = (x - n) * every
	if t > 2.4 and n >= 1 and at < 1.5 then -- first it goes still and pulls itself together, then two or three hard kicks
		w = ss(0.3, 0.36, at) * (1 - ss(0.75, 1.5, at)) * (0.65 + 0.35 * hash(n + m.n0))
	end
	local f = clock * (15 - 4 * min(1, m.h / 12)) + m.o
	local kick = sin(f) * abs(sin(f * 0.37 + 1))
	local still = 1 - w
	local b = sin(clock * m.t.breath * 1.3 + m.o)
	-- lift, side, pitch, yaw, roll, sy
	return 0.03 * m.h * abs(kick) * w, 0.02 * m.h * kick * w, 0.17 * sin(f * 0.81 + 2) * w + 0.015 * b * still, 0.24 * kick * w + 0.5 * Motion.Look(m, clock) * still, 0.2 * sin(f * 0.9) * w, 1 + 0.02 * b * still
end

return Motion
