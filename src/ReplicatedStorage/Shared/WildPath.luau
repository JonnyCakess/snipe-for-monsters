-- Snipe for Monsters :: deterministic wild-monster movement (v9, SFA-style TUNNEL crossing, 2 wilds per row).
-- The server only sends { id, s, b, seed, t0 } for each wild. Every client calls
-- WildPath.At(w, workspace:GetServerTimeNow()) and gets the SAME position, so all players see the same
-- monster in the same place without replicating any parts. Pure function of (seed, biome, t0, half, halfW, time).
--
-- Movement: biome b has Config.TunnelRows tunnel rows (z = Config.CaveRowZ(b, k)), each with an opening in BOTH
-- lane walls (x = +-LaneHalf). TWO wilds share a row:
--   row  k    = seed % TunnelRows + 1
--   slot      = (seed // TunnelRows) % 2  -> +z lane (slot 0) / -z lane (slot 1) of the row centre
-- (i.e. seed % (2 * TunnelRows) is the wild's (row, slot) code; the server picks a free one -> wire format unchanged).
-- A wild starts deep inside one tunnel, walks out, across the lane and into the opposite tunnel, waits there in the
-- dark (1.5-4 s), turns round and comes back. The two wilds of a row run on ONE shared row clock as MIRROR images
-- (slot 0 starts on the -x side, slot 1 on the +x side) and v9: with the SAME pause / leg duration (row-level), so
-- they always pass each other near the lane centre.
-- v9 lane offset (fixes partners walking THROUGH each other and wide bodies clipping the tunnel jambs):
--   offMid = max(LANE_OFF, halfW + 0.25)        in the open lane: the two bodies never touch when they pass
--   offEnd = clamp(CLEAR_HALF - 0.2 - halfW, 0, offMid)  at the openings: the body fits the 11.2 clear opening
-- with a smoothstep between them over the RAMP before the body's nose reaches the jamb face; the facing follows
-- the path slope (never more than ~27 deg off the x axis), so the head always points where the body moves.
-- Small z wobble only in the open lane and only OUTWARD (away from the partner). While fully hidden in a tunnel a
-- wild walks faster (nobody sees it) so ~70-80 % of the cycle is in the lane.
-- Spawn gate: a wild spawned (t0) while its row clock has it out in the lane waits hidden in the tunnel it is
-- heading for until that leg is over, so new wilds never pop up in the open; it then follows the row clock.
-- w.half (studs, half of the model's larger horizontal extent) keeps big monsters' end points hidden;
-- w.halfW (half of the model's visible width = its z extent while walking along x) sets the lane offsets.
local Config = require(script.Parent:WaitForChild("Config"))

local WildPath = {}

local LANE_OFF = 2.6      -- minimum z offset of each of the two lanes of a row from the row centre
local CLEAR_HALF = 5.6    -- half of the clear tunnel opening width (11.2 between the jambs) along z
local PART_GAP = 0.25     -- each body keeps this far off the row centre line in the open lane
local JAMB_IN = 1         -- offset must be offEnd once the body's nose is this close to the wall plane
local RAMP_MIN = 8        -- shortest lane-offset transition (studs along x)
local RAMP_SLOPE = 3      -- transition length per stud of z change (smoothstep max slope 1.5 / 3 -> <= 27 deg)
local WOBBLE = 0.8        -- studs of OUTWARD z wobble while walking in the open lane
local DEFAULT_HALF = 3    -- assumed half length when the caller doesn't know the model size
local DEFAULT_HALFW = 2.4 -- assumed half width when the caller doesn't know it
local END_GAP = 3         -- tunnel end point: centre this far before the tunnel's back (small models)
local HIDDEN_FAST = 3     -- speed factor while the body is fully inside a tunnel (out of sight)
local PAUSE_MIN, PAUSE_MAX = 1.5, 4 -- wait 1.5-4 s inside each tunnel
local SPEED_MIN, SPEED_SPAN = 8, 1.5 -- nominal row walking speed (studs/s) for a DEFAULT_HALF body

-- tiny deterministic PRNG (same numbers on every machine; no Random object per call)
local TWO32 = 4294967296
local function mul32(a: number, b: number): number
	local lo, hi = a % 65536, a // 65536
	return (lo * b + ((hi * b) % 65536) * 65536) % TWO32
end
local function hash01(seed: number, k: number): number
	local h = bit32.bxor(math.floor(seed) % TWO32, mul32(k, 0x9E3779B9))
	h = bit32.bxor(h, bit32.rshift(h, 16))
	h = mul32(h, 0x85EBCA6B)
	h = bit32.bxor(h, bit32.rshift(h, 13))
	h = mul32(h, 0xC2B2AE35)
	h = bit32.bxor(h, bit32.rshift(h, 16))
	return h / TWO32
end

local function tunnelRows(): number
	return math.max(1, math.floor(Config.TunnelRows or 4))
end

-- (row 1..TunnelRows, slot 0/1) a seed walks on
function WildPath.RowOf(seed: number): (number, number)
	local n = tunnelRows()
	local s = math.floor(seed or 1)
	return (s % n) + 1, (s // n) % 2
end

-- number of distinct (row, slot) codes per biome: code = seed % SlotCount() (for the server's spreadSeed)
function WildPath.SlotCount(): number
	return 2 * tunnelRows()
end

-- v9: the two lane offsets for a body of half width halfW (nil = default): offMid in the open lane (clears the
-- partner), offEnd at the tunnel openings (fits the clear opening). WildRenderer uses it to size wilds to fit.
function WildPath.LaneOffsets(halfW: number?): (number, number)
	local hw = if type(halfW) == "number" then math.max(0, halfW) else DEFAULT_HALFW
	local offMid = math.max(LANE_OFF, hw + PART_GAP)
	return offMid, math.clamp(CLEAR_HALF - 0.2 - hw, 0, offMid)
end

-- per-wild cached parameters, keyed by the wild table itself (weak) -> no allocation on the per-frame path
local cache = setmetatable({}, { __mode = "k" })

local function params(w)
	local seed = w.seed or 1
	local b = w.b or 1
	local half = w.half or DEFAULT_HALF
	local halfW = w.halfW
	local t0 = w.t0 or 0
	local p = cache[w]
	if p and p.seed == seed and p.b == b and p.half == half and p.halfW == halfW and p.t0 == t0 then
		return p
	end
	local k, slot = WildPath.RowOf(seed)
	local rowKey = b * 64 + k -- shared by both wilds of the row
	local zc = Config.CaveRowZ(b, k)
	local side = if slot == 0 then 1 else -1 -- +z lane / -z lane
	local offMid, offEnd = WildPath.LaneOffsets(halfW)
	local wall = Config.LaneHalfAt(zc)
	local tun = Config.Tunnel or { depth = 16 }
	local depth = tun.depth or 16
	local function ends(hh: number): (number, number, number)
		-- end point deep in the tunnel; big models go further (through the dark back) so they vanish completely
		local xe = wall + math.max(depth - math.max(END_GAP, hh), hh + 0.5)
		local xh = math.min(xe, wall + hh + 0.5) -- beyond this the whole body is behind the wall plane
		return xe, xh, xe - xh
	end
	local xEnd, xHide, hz = ends(half)
	-- ROW clock: half period H (one wait + one leg), shared by both wilds of the row; v9: the leg duration walkT
	-- (and so the pause) is ROW-level too, so the partners are exact mirrors in time and cross near x = 0
	local H = 12 + hash01(rowKey, 11) * 1.5
	local rowOff = hash01(rowKey, 12) * 2 * H
	local _, nh, nz = ends(DEFAULT_HALF)
	local dNom = 2 * nz / HIDDEN_FAST + 2 * nh
	local walkT = math.clamp(dNom / (SPEED_MIN + hash01(rowKey, 2) * SPEED_SPAN), H - PAUSE_MAX, H - PAUSE_MIN)
	local speed = (2 * hz / HIDDEN_FAST + 2 * xHide) / walkT -- this body's speed so its leg takes walkT
	local edge = wall - JAMB_IN - half -- |x| from which the lane offset is offEnd (nose at the jamb face)
	local ramp = math.max(RAMP_MIN, RAMP_SLOPE * (offMid - offEnd + WOBBLE))
	p = {
		seed = seed, b = b, half = half, halfW = halfW, t0 = t0,
		row = k, slot = slot, side = side,
		z = zc + side * offMid, zc = zc, offMid = offMid, offEnd = offEnd,
		wall = wall, xEnd = xEnd, xHide = xHide, speed = speed,
		hz = hz, tF = hz / (speed * HIDDEN_FAST), tN = 2 * xHide / speed, walkT = walkT,
		H = H, pause = H - walkT, rowOff = rowOff,
		dir0 = side, -- slot 0 starts on the -x side walking +x, slot 1 is the mirror image
		wob = hash01(seed, 6) * 6.283,
		wobK = 0.12 + hash01(seed, 7) * 0.08, -- wobble cycles per stud walked
		edge = edge, ramp = ramp,
		gateEnd = -math.huge,
		gateDir = side,
	}
	-- spawn gate: if t0 falls inside a walk leg, stay hidden at that leg's destination until the leg ends
	local el0 = t0 + rowOff
	local c0 = el0 % (2 * H)
	if c0 >= p.pause and c0 < H then
		p.gateEnd, p.gateDir = el0 - c0 + H, side
	elseif c0 >= H + p.pause then
		p.gateEnd, p.gateDir = el0 - c0 + 2 * H, -side
	end
	cache[w] = p
	return p
end

-- distance along a leg after t seconds of walking (fast at both hidden ends)
local function legDist(p, t: number): number
	local tF, tN = p.tF, p.tN
	local fast = p.speed * HIDDEN_FAST
	if t < tF then
		return t * fast
	elseif t < tF + tN then
		return p.hz + (t - tF) * p.speed
	end
	return p.hz + 2 * p.xHide + math.min(t - tF - tN, tF) * fast
end

-- w = { seed, b = biome, t0 = server time it spawned, half = optional half length, halfW = optional half width }
-- returns: position (Vector3, y = 0), facing direction (unit Vector3, never zero), moving (bool),
--          walked (studs walked so far, use for leg-swing phase)
function WildPath.At(w, now: number): (Vector3, Vector3, boolean, number)
	local p = params(w)
	local el = now + p.rowOff
	local period = 2 * p.H
	local loops = math.floor(el / period)
	local tt = el - loops * period
	local xEnd = p.xEnd
	local legLen = 2 * xEnd
	-- (loops wrapped so the number stays small; the wrap happens at a cycle start = while waiting in a tunnel)
	local walked = (loops % 4096) * 2 * legLen
	local walkT, pause, d0 = p.walkT, p.pause, p.dir0
	if el < p.gateEnd then
		-- just spawned while the row clock is mid-leg: wait (hidden) in the tunnel that leg ends in
		local d = p.gateDir
		return Vector3.new(d * xEnd, 0, p.z), Vector3.new(d, 0, 0), false, walked
	end
	-- timeline: [wait in tunnel -d0 : pause] [walk to +d0 : walkT] [wait in tunnel +d0 : pause] [walk back : walkT]
	local x, sx, moving
	if tt < pause then
		-- inside the start tunnel: first 40% still facing in (arrived), then turned round toward the lane
		x = -d0 * xEnd
		sx = if tt < pause * 0.4 then -d0 else d0
		moving = false
	elseif tt < pause + walkT then
		local s = legDist(p, tt - pause)
		x = -d0 * xEnd + d0 * s
		sx = d0
		moving = true
		walked += s
	elseif tt < 2 * pause + walkT then
		x = d0 * xEnd
		local k = tt - pause - walkT
		sx = if k < pause * 0.4 then d0 else -d0
		moving = false
		walked += legLen
	else
		local s = legDist(p, tt - 2 * pause - walkT)
		x = d0 * xEnd - d0 * s
		sx = -d0
		moving = true
		walked += legLen + s
	end
	-- lane offset: offMid in the open lane (+ small OUTWARD wobble, away from the partner), smoothstep down to
	-- offEnd before the nose reaches the jamb face, so the body enters the opening straight and inside it
	local ax = math.abs(x)
	local sm, dsm = 1, 0 -- smoothstep weight (1 = open lane) and d sm / d|x|
	local e0 = p.edge
	if ax >= e0 then
		sm = 0
	elseif ax > e0 - p.ramp then
		local u = (e0 - ax) / p.ramp
		sm = u * u * (3 - 2 * u)
		dsm = -6 * u * (1 - u) / p.ramp
	end
	local ph = walked * p.wobK + p.wob
	local g = 0.5 - 0.5 * math.cos(ph) -- 0..1
	local span = p.offMid - p.offEnd
	local z = p.zc + p.side * (p.offEnd + (span + WOBBLE * g) * sm)
	local fx, fz = sx, 0
	if moving and (sm > 0) then
		-- heading follows the path slope: d|x| / d walked = sign(x) * sx
		local dax = (if x >= 0 then 1 else -1) * sx
		fz = p.side * ((span + WOBBLE * g) * dsm * dax + WOBBLE * sm * 0.5 * p.wobK * math.sin(ph))
		local m = math.sqrt(1 + fz * fz)
		fx, fz = sx / m, fz / m
	end
	return Vector3.new(x, 0, z), Vector3.new(fx, 0, fz), moving, walked
end

-- convenience: CFrame at feet, facing the walking direction (monster front = -Z = LookVector)
function WildPath.CFrameAt(w, now: number): CFrame
	local pos, dir = WildPath.At(w, now)
	return CFrame.lookAt(pos, pos + Vector3.new(dir.X, 0, dir.Z))
end

-- the open-lane z (row centre +- offMid), the end-point |x| (inside the tunnels), the tunnel row and the slot of a wild
function WildPath.Row(w): (number, number, number, number)
	local p = params(w)
	return p.z, p.xEnd, p.row, p.slot
end

-- Nobody can see a wild while its whole body is behind the wall plane. Returns the server time until which that lasts
-- and how long it has then been walking (nil = it is out, or partly out, right now). WildRenderer sleeps on it.
function WildPath.HiddenUntil(w, now: number): (number?, number)
	local p = params(w)
	local el = now + p.rowOff
	local out = p.pause + p.tF -- time into each half period at which the nose reaches the wall plane
	if el < p.gateEnd then
		return p.gateEnd + out - p.rowOff, p.tF
	end
	local c = el % p.H
	if c < out then
		return now + out - c, p.tF
	elseif c >= out + p.tN then
		return now + p.H - c + out, p.tF
	end
	return nil, p.tF
end

-- true when a wild at world position pos is past a lane wall plane (inside a tunnel: hidden, not targetable)
function WildPath.InTunnel(pos: Vector3): boolean
	return math.abs(pos.X) > Config.LaneHalfAt(pos.Z)
end

return WildPath
