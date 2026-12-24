-- Snipe for Monsters :: ZoneDress (v18): dresses the 18 zones of the lane with the props of Shared/PropKit.
-- Decor calls ZoneDress.Dress(folder, b, info) once per zone (contract: research/look/world_plan.md) and adds no props of its own when
-- it returns true. All heights come from info.ledges.
--   * each side of a zone gets one hand-made composition (COMP): a landmark, two medium groups, small things around them, empty
--     stretches in between; the skyline (tier 5) is always block-built. PLAN says which composition stands where.
--   * themed ground patches under the bigger props, stepped blocks around the tunnel frames, low props at the foot of the walls
--     between two tunnels, and a soft change of colour and plants at every zone border.
-- Free by construction: nothing stands on |x| < laneHalf - EDGE, nothing in or in front of an opening, nothing taller than FLOOR_H on the
-- lane floor, nothing leans over the lane. No part collides, is touched or is hit by rays. tests/props checks all of it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local PropKit = require(Shared:WaitForChild("PropKit"))
local Art = require(script.Parent.WorldArt)

local ZoneDress = {}
local V3, CN = Vector3.new, CFrame.new
local EDGE = 2.9 -- lane floor props stay this close to the wall
local FLOOR_H = 2.1
ZoneDress.Edge, ZoneDress.FloorH = EDGE, FLOOR_H
-- the steps are tall: props grow with the tier and size they stand on
local GROW = { L = { 1, 1, 1.18, 1.05, 1 }, M = { 1, 1.22, 1.2, 1.1, 1 }, S = { 1.25, 1.45, 1.45, 1, 1 } }
local REACH = { L = 640, M = 420, S = 250, F = 330 } -- hide distances (Client/DetailLod); F = frames, patches

-- slots: L landmark, M / N medium, a / b / c small (the order in PropKit.List)
local SLOT = { L = 1, M = 2, N = 3, a = 4, b = 5, c = 6 }
-- { tier, studs from the zone's near end, how far back on the ledge 0..1, slot, scale, extra turn in degrees }
local COMP: { [string]: { { any } } } = {
	-- landmark in front, answer on the hill behind
	A = {
		{ 3, 26, 0.34, "L", 1.15 }, { 3, 39, 0.2, "a", 1.35, 30 }, { 3, 14, 0.22, "b", 1.3, -20 }, { 3, 42.5, 0.42, "c", 1.2 },
		{ 2, 29, 0.4, "c", 1.05 }, { 2, 24.5, 0.3, "a", 0.9, 60 },
		{ 2, 66, 0.45, "N", 0.95 }, { 2, 74, 0.3, "a", 1.05 }, { 2, 58.5, 0.35, "b", 0.95, 40 },
		{ 3, 88, 0.36, "M", 1.25, -12 }, { 3, 98, 0.24, "c", 1.35 }, { 3, 79, 0.45, "a", 1.4, 80 },
		{ 1, 20, 0.5, "c", 0.95 }, { 1, 24, 0.5, "a", 0.75, 50 }, { 1, 61, 0.5, "b", 0.95 }, { 1, 88, 0.5, "a", 0.95 }, { 1, 92, 0.5, "c", 0.7, 90 },
		{ 4, 58, 0.26, "L", 1.3, 25 }, { 4, 76, 0.24, "N", 1.45 }, { 4, 10, 0.24, "M", 1.5 },
		{ 5, 34, 0.25, "L", 1.6, 60 }, { 5, 90, 0.25, "L", 1.4, -40 }, { 5, 62, 0.2, "M", 1.9 },
	},
	-- two medium groups lead to a landmark at the far end
	B = {
		{ 3, 84, 0.34, "L", 1.2, -10 }, { 3, 97, 0.22, "a", 1.4 }, { 3, 71, 0.2, "c", 1.3, 45 }, { 3, 68, 0.45, "b", 1.35 },
		{ 2, 86, 0.4, "b", 1.1 }, { 2, 81.5, 0.3, "c", 0.85, 35 },
		{ 2, 18, 0.45, "M", 0.9, 10 }, { 2, 27, 0.35, "c", 1.05 }, { 2, 10, 0.3, "a", 0.95, -30 },
		{ 3, 40, 0.34, "N", 1.3 }, { 3, 50.5, 0.25, "b", 1.35, 20 }, { 3, 30, 0.4, "a", 1.2, 70 },
		{ 1, 33, 0.5, "a", 0.9 }, { 1, 48, 0.5, "c", 0.95, 25 }, { 1, 52, 0.5, "b", 0.7 }, { 1, 77, 0.5, "b", 0.95 }, { 1, 104, 0.5, "a", 0.85, 60 },
		{ 4, 22, 0.26, "L", 1.3, 40 }, { 4, 58, 0.24, "M", 1.5, -20 }, { 4, 100, 0.24, "N", 1.4 },
		{ 5, 12, 0.22, "M", 1.9 }, { 5, 48, 0.25, "L", 1.6, 20 }, { 5, 80, 0.25, "L", 1.45, 70 },
	},
	-- landmark in the middle, dense left of it, open right of it
	C = {
		{ 3, 54, 0.34, "L", 1.25, 6 }, { 3, 41, 0.24, "M", 1.15, -15 }, { 3, 31.5, 0.22, "a", 1.4 }, { 3, 28, 0.42, "c", 1.3, 60 }, { 3, 67, 0.2, "b", 1.3 },
		{ 2, 48, 0.4, "a", 1.1, 30 }, { 2, 53, 0.3, "b", 0.85 },
		{ 2, 92, 0.45, "N", 0.95, -8 }, { 2, 100.5, 0.35, "c", 1.05 }, { 2, 84, 0.3, "b", 0.95, 75 },
		{ 3, 95, 0.4, "a", 1.5, -35 }, { 3, 10, 0.34, "N", 1.2 },
		{ 1, 21.5, 0.5, "b", 0.95 }, { 1, 50, 0.5, "a", 0.95 }, { 1, 54, 0.5, "c", 0.7, 40 }, { 1, 76.5, 0.5, "c", 0.9 }, { 1, 105, 0.5, "b", 0.8 },
		{ 4, 88, 0.26, "L", 1.35, -30 }, { 4, 70, 0.22, "M", 1.4 }, { 4, 28, 0.24, "N", 1.5, 15 },
		{ 5, 20, 0.25, "L", 1.5, -25 }, { 5, 66, 0.25, "L", 1.7, 45 }, { 5, 100, 0.2, "M", 1.8 },
	},
	-- no landmark on the steps: groups of two mediums; the landmarks stand high
	D = {
		{ 3, 20, 0.3, "M", 1.35, 12 }, { 3, 30.5, 0.4, "N", 1.15, -20 }, { 3, 38.5, 0.22, "b", 1.35 }, { 3, 11, 0.22, "c", 1.3, 35 },
		{ 2, 44, 0.45, "M", 0.85 }, { 2, 52, 0.32, "b", 1.05, 55 }, { 2, 36.5, 0.35, "a", 0.95 },
		{ 3, 74, 0.32, "N", 1.35, 8 }, { 3, 85.5, 0.26, "M", 1.1 }, { 3, 94.5, 0.4, "a", 1.5, 20 }, { 3, 64.5, 0.24, "a", 1.25 },
		{ 2, 78, 0.35, "c", 1.1 }, { 2, 98, 0.4, "a", 1.1, -45 }, { 2, 103, 0.3, "b", 0.85 },
		{ 1, 22, 0.5, "a", 0.9 }, { 1, 60, 0.5, "c", 0.95 }, { 1, 63.5, 0.5, "a", 0.65, 30 }, { 1, 79, 0.5, "b", 0.95, 80 }, { 1, 90, 0.5, "a", 0.8 },
		{ 4, 44, 0.26, "L", 1.45, -12 }, { 4, 96, 0.26, "L", 1.25, 50 }, { 4, 66, 0.22, "N", 1.4 },
		{ 5, 28, 0.2, "M", 1.9 }, { 5, 72, 0.25, "L", 1.65, 30 },
	},
}
-- left and right composition of every zone (never the same pair twice in a row) + things only this zone has
local PLAN: { { any } } = {
	{ "B", "A" }, { "C", "D" }, { "A", "B" }, { "D", "C" }, { "A", "C" }, { "B", "D" },
	{ "C", "A" }, { "D", "B" }, { "A", "D" }, { "C", "B" }, { "D", "A" }, { "B", "C" },
	{ "A", "B" }, { "C", "D" }, { "B", "A" }, { "D", "C" }, { "A", "C" }, { "C", "B" },
}
-- { studs from the near end, slot, scale } at the foot of the walls, always between two openings
local FOOT = {
	{ { 28, "a", 0.8 }, { 31.5, "c", 0.6 }, { 54, "b", 0.8 }, { 81, "c", 0.8 }, { 84.5, "a", 0.6 } },
	{ { 26, "c", 0.8 }, { 53, "a", 0.8 }, { 56.5, "b", 0.6 }, { 83, "b", 0.8 }, { 105, "a", 0.7 } },
}
-- ground patches (palette colours) and the stepped tunnel frames { block, keystone }
local GROUND = { { "m", "m+" }, { "g-", "t" }, { "g", "l-" }, { "l-", "d" }, { "w", "p" }, { "s+", "s" }, { "w", "i" }, { "s+", "w" }, { "r", "k" }, { "r", "v" },
	{ "y", "r" }, { "m", "g" }, { "d", "b" }, { "p", "g" }, { "m", "s" }, { "w", "b" }, { "l", "g" }, { "r", "d" } }
local FRAME = { { "s", "m" }, { "t", "c" }, { "t", "j" }, { "s", "l" }, { "w", "r" }, { "s", "q" }, { "i", "w" }, { "s+", "c" }, { "r+", "g" }, { "r", "c" },
	{ "b", "y" }, { "s", "o" }, { "b", "l" }, { "k", "r" }, { "m", "c" }, { "m", "g" }, { "s", "c" }, { "r", "v" } }
local SPOT = { [8] = "spot_water", [13] = "spot_lava", [15] = "spot_neon" } -- sounds (Client/Audio) at the first landmark
local LIGHT = { [9] = "g", [10] = "c", [13] = "l", [15] = "c", [18] = "v" }
local TREES = { [1] = true, [2] = true, [3] = true, [4] = true, [7] = true, [12] = true, [14] = true } -- birds sit there, leaves fall (Client/Ambience)

local looks: { [number]: any } = {}

-- folders per stretch of lane, so that Client/DetailLod can hide them piece by piece
-- clamp that takes the middle when there is no room (lo > hi is an error in math.clamp and stopped a whole zone)
local function within(v: number, lo: number, hi: number): number
	local m = (lo + hi) / 2
	return math.clamp(v, math.min(lo, m), math.max(hi, m))
end

local function bins(folder: Instance, side: number, info: any, half: number)
	local made: { [string]: Instance } = {}
	return function(kind: string, z: number): Instance
		local len = if kind == "L" then 55 else 27.5
		local k = math.clamp(math.floor((info.near - z) / len), 0, math.floor(110 / len) - 1)
		local key = kind .. k
		if not made[key] then
			made[key] = Art.Detail(folder, V3(side * (half + 14), 18, info.near - (k + 0.5) * len), REACH[kind])
		end
		return made[key]
	end
end

local function slab(par: Instance, x: number, top: number, z: number, w: number, d: number, col: Color3)
	Art.B(par, w, 0.6, d, CN(x, top - 0.3, z), col, Art.Small)
end

-- one side of one zone
local function dressSide(folder: Instance, b: number, side: number, info: any, comp: { { any } }, stats: any)
	local half = info.laneHalf
	local bin = bins(folder, side, info, half)
	local list = PropKit.List[b]
	local byTier: { [number]: { any } } = {}
	for _, L in ipairs(info.ledges) do
		if L.side == side then
			byTier[L.tier] = byTier[L.tier] or {}
			table.insert(byTier[L.tier], L)
		end
	end
	local taken: { any } = {}
	local spotDone = false
	for _, e in ipairs(comp) do
		local tier, u, v, slot, s = e[1], e[2], e[3], e[4], e[5]
		local d = list[SLOT[slot]]
		s *= GROW[d.kind][tier]
		local hw = math.max(d.w, d.d) / 2 * s
		-- the ledge of this tier around the wanted place that is long enough; the prop is pushed inside its ends
		local want, best, bz, bd = info.near - u, nil :: any, 0, 1e9
		for _, L in ipairs(byTier[tier] or {}) do
			if L.za - L.zb >= hw * 1.7 then
				local z = math.clamp(want, L.zb + hw * 0.85, L.za - hw * 0.85)
				if math.abs(z - want) < bd then
					best, bz, bd = L, z, math.abs(z - want)
				end
			end
		end
		local depth = if best then math.abs(best.x1 - best.x0) else 0
		local hd = d.d / 2 * s
		if best and bd < 16 and depth > hd * 1.5 then
			local front = if tier == 1 then hd + 0.4 else hd * 0.85 + 0.5
			local x = best.x0 + side * math.clamp(v * depth, front, math.max(front, depth - hd * 0.8))
			local free = true
			for _, q in ipairs(taken) do
				if q[4] == tier and math.sqrt((q[1] - x) ^ 2 + (q[2] - bz) ^ 2) < (q[3] + hw) * 0.62 then
					free = false
					break
				end
			end
			if free then
				table.insert(taken, { x, bz, hw, tier })
				local at = V3(x, best.top - 0.05, bz)
				-- turned to the lane and a little towards the shooters
				local cf = CFrame.lookAt(at, at + V3(-side, 0, 0.6)) * CFrame.Angles(0, math.rad(e[6] or 0) * 0.6, 0)
				local kind = d.kind
				-- the skyline stays in view from everywhere: always blocks, never hidden
				local par = if tier == 5 then folder else bin(kind, bz)
				local _, part = PropKit.Make(b, d.name, par, cf, s, tier == 5)
				stats[kind] = (stats[kind] or 0) + 1
				if part then
					if slot == "L" and TREES[b] and tier <= 4 then
						Art.Tag(part, "AmbTree")
					end
					if slot == "L" and not spotDone and tier <= 4 then
						spotDone = true
						if SPOT[b] then
							Art.Tag(part, "SFMAudioSpot", { SFMSound = SPOT[b] })
						end
						if LIGHT[b] then
							local l = Instance.new("PointLight")
							l.Color, l.Range, l.Brightness, l.Shadows = PropKit.Step(b, LIGHT[b]), 22, 1.4, false
							l.Parent = part
						end
					end
				end
				if kind ~= "S" and tier <= 4 then
					local g = GROUND[b]
					local pw, pd = math.min(best.za - best.zb - 0.6, hw * 2.5), math.min(depth - 0.8, hd * 2.6)
					local px = best.x0 + side * within(math.abs(x - best.x0), pd / 2 + 0.4, depth - pd / 2 - 0.3)
					local pz = within(bz, best.zb + pw / 2 + 0.3, best.za - pw / 2 - 0.3)
					local pf = bin("F", bz)
					slab(pf, px, best.top + 0.1, pz, pd * 0.72, pw, PropKit.Step(b, g[1]))
					slab(pf, px, best.top + 0.16, pz - pw * 0.08, pd, pw * 0.62, PropKit.Step(b, g[1]))
					if kind == "L" then
						slab(pf, px, best.top + 0.22, pz + pw * 0.12, pd * 0.5, pw * 0.4, PropKit.Step(b, g[2]))
					end
				end
			else
				stats.skipped = (stats.skipped or 0) + 1
			end
		else
			stats.skipped = (stats.skipped or 0) + 1
		end
	end

	-- foot of the wall, between two openings
	for _, e in ipairs(FOOT[if (b + (side + 1) // 2) % 2 == 0 then 1 else 2]) do
		local d = list[SLOT[e[2]]]
		local h = d.h or 3.4
		local s = math.min(e[3], FLOOR_H / h, (EDGE - 0.3) / math.max(d.w, d.d))
		local at = V3(side * (half - 0.2 - math.max(d.w, d.d) / 2 * s), 0.05, info.near - e[1])
		PropKit.Make(b, d.name, bin("S", at.Z), CFrame.lookAt(at, at + V3(-side, 0, 0.8)), s)
		stats.S = (stats.S or 0) + 1
	end

	-- stepped blocks round the openings: feet, shoulders, keystone. Flat on the wall, outside the clear width
	local tun = Config.Tunnel
	local f = FRAME[b]
	local x = side * (half - 0.25)
	local rim = Color3.fromHex("6cc6ff"):Lerp(info.look.outline or Color3.fromHex("9fdcff"), 0.15) -- = Decor's rim colour
	local rim2 = rim:Lerp(Color3.new(1, 1, 1), 0.18)
	for k = 1, Config.TunnelRows do
		local z = Config.CaveRowZ(b, k)
		local par = bin("F", z)
		local c1, key = PropKit.Step(b, f[1]), PropKit.Step(b, f[2])
		for _, q in ipairs({ -1, 1 }) do
			local tall = if q * side > 0 then 1 else 0 -- one side a block higher: looks built by hand
			-- themed foot stones, then the light rim climbs in steps round the corner of the arch
			Art.B(par, 1.7, 2.2 + tall, 2.2, CN(x, (2.2 + tall) / 2, z + q * (tun.width / 2 + 1.9)), c1)
			Art.B(par, 1.3, 4.2 - tall, 1.4, CN(x, tun.height - 1.3 + tall * 0.6, z + q * (tun.width / 2 + 1.7)), rim)
			Art.B(par, 1.3, 1.3, 3.2, CN(x, tun.height + 2, z + q * (tun.width / 2 - 2.6)), rim2)
		end
		Art.B(par, 1.8, 2.6, 3, CN(x, tun.height + 1.5, z), key)
	end
	return bin, byTier
end

-- soft border to the zone before: its floor colour fades over in rows, some of its plants grow on this side and ours on that one
local function border(folder: Instance, b: number, info: any)
	local prev = looks[b - 1]
	if not prev then
		return
	end
	local half = info.laneHalf
	local par = Art.Detail(folder, V3(0, 0, info.near), REACH.F)
	-- the floors fade into each other in full-width rows, like a LEGO colour ramp: no loose squares when seen from close by
	for i = 1, 5 do
		slab(par, 0, 0.14, info.near + (3 - i) * 3, half * 2, 3, prev.floor:Lerp(info.look.floor, i / 6))
	end
	for _, side in ipairs({ -1, 1 }) do
		for _, L in ipairs(info.ledges) do
			-- the first ledge of every step at the border: a tongue of the other zone's grass and two of its small plants
			if L.side == side and L.tier <= 4 and math.abs(L.za - info.near) < 1 and L.za - L.zb > 9 then
				local depth = math.abs(L.x1 - L.x0)
				slab(par, L.x0 + side * (depth * 0.3 + 0.2), L.top + 0.08, L.za - 2.2, depth * 0.55, 4.4, prev.topCol:Lerp(info.look.topCol, 0.4))
				slab(par, L.x0 + side * depth * 0.72, L.top + 0.12, L.za - 1.3, depth * 0.45, 2.6, prev.topCol:Lerp(info.look.topCol, 0.25))
				if L.tier <= 3 then
					local d = PropKit.List[b - 1][4 + (L.tier + (side + 1) // 2) % 3]
					local s = if L.tier == 3 then 1.25 else 0.85
					local at = V3(L.x0 + side * math.max(d.d / 2 * s + 0.5, depth * 0.3), L.top - 0.05, L.za - 3.4)
					PropKit.Make(b - 1, d.name, par, CFrame.lookAt(at, at + V3(-side, 0, 0.6)), s)
				end
			end
		end
	end
end

ZoneDress.Stats = {} :: any
function ZoneDress.Dress(folder: Instance, b: number, info: any): boolean
	looks[b] = info.look
	if not PropKit.List[b] or #PropKit.List[b] < 6 or #info.ledges == 0 then
		return false
	end
	local stats: any = {}
	ZoneDress.Stats[b] = stats
	for i, side in ipairs({ -1, 1 }) do
		dressSide(folder, b, side, info, COMP[PLAN[b][i]], stats)
	end
	border(folder, b, info)
	return true
end

return ZoneDress
