-- Snipe for Monsters :: v18 nature kit (server): trees, bushes, rocks, dressed cliff faces, ground patches, dirt paths.
-- Block-built, Plastic + Studs on all six faces, 3 tones per surface (dark foot, mid, light top). Used by Decor,
-- DecorExtra, PlotService, PlotSigns and PlotLook. Small detail goes into A.Detail folders (tag SFMDetail, attribute
-- Center): Client/DetailLod.luau shows them by distance and FxTier.
local Build = require(script.Parent.Build)

local V3, CN, ANG = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local A = {}

-- greens run from yellow-green to deep green. The v18 sun shows them about as they are here (70 % in the shade);
-- never above saturation 0.75 with value 0.75 (neon)
A.Grass = { deep = "46923e", mid = "5bab40", light = "78b948", sun = "93c354" }
A.Rock = { dark = "6a4836", mid = "956543", light = "ad7f56" }
A.Dirt = { edge = "7d6347", top = "a68c69" }
A.Stone = { dark = "6d6a70", mid = "8d8a8c", light = "aba79f" }
A.Wood = { dark = "684428", mid = "845530", light = "ab7747", pale = "c89a63" }
A.Bone = { dark = "a98f66", mid = "d6c296", light = "efe2bf" }
local OAK = { dark = "38843a", mid = "52a03c", light = "7dbd4a", trunk = "76492b" }
local PINE = { dark = "2b6954", mid = "39815c", light = "559b63", trunk = "5f3f2c" }
local BIRCH = { dark = "6a9a34", mid = "8ab440", light = "adc957", trunk = "d8cdb4" }
A.Pal = { oak = OAK, pine = PINE, birch = BIRCH }

local CS: any = nil
pcall(function()
	CS = game:GetService("CollectionService")
end)
function A.Tag(p: any, tag: string, attrs: { [string]: any }?)
	for k, v in pairs(attrs or {}) do
		pcall(p.SetAttribute, p, k, v)
	end
	if CS then
		pcall(CS.AddTag, CS, p, tag)
	end
end

local BIG = { studs = "all" }
local SOLID = { studs = "all", collide = true }
local SMALL = { studs = "all", shadow = false }
A.Big, A.Solid, A.Small = BIG, SOLID, SMALL
local function B(par: Instance, x: number, y: number, z: number, cf: CFrame, col: any, o: any?): BasePart
	return Build.part(par, V3(x, y, z), cf, col, M.Plastic, o or SMALL)
end
A.B = B
local function rnd(r: Random, a: number, b: number): number
	return a + r:NextNumber() * (b - a)
end
local function jit(r: Random, a: number): number
	return (r:NextNumber() * 2 - 1) * a
end
A.Rnd, A.Jit = rnd, jit

-- folder for small things around `center` (world position)
function A.Detail(par: Instance, center: Vector3, reach: number?): Folder
	local f = Instance.new("Folder")
	f.Name = "Detail"
	A.Tag(f, "SFMDetail", { Center = center, Reach = reach })
	f.Parent = par
	return f
end

-- 3 tones from one colour (for zones with their own palette): cool dark, warm light
function A.Tones(c: any): any
	local col = Build.color(c)
	return { dark = col:Lerp(Color3.fromHex("1c2c4c"), 0.24), mid = col, light = col:Lerp(Color3.fromHex("ffe9a0"), 0.2) }
end

----------------------------------------------------------------------------
-- trees. cf = ground point. kind "oak" | "pine" | "birch". pal { dark, mid, light, trunk } overrides the colours.
----------------------------------------------------------------------------
-- two crossed boxes = one layer with cut corners
local function layer(par: Instance, cf: CFrame, w: number, h: number, col: any, out: { any }, o: any?)
	table.insert(out, B(par, w, h, w * 0.66, cf, col, o or BIG))
	table.insert(out, B(par, w * 0.66, h - 0.06, w, cf, col, o or BIG))
end

function A.Tree(par: Instance, cf: CFrame, r: Random, s: number, kind: string?, pal: any?, still: boolean?)
	local k = kind or "oak"
	local p = pal or A.Pal[k] or OAK
	cf = cf * ANG(0, r:NextInteger(0, 3) * math.pi / 2, 0)
	local leaves: { any } = {}
	local h: number
	if k == "pine" then
		h = rnd(r, 2.6, 3.6) * s
		B(par, 1.7 * s, h + 1, 1.7 * s, cf * CN(0, h / 2, 0), p.trunk, BIG)
		local y = h
		for i, w in ipairs({ 8.2, 6.8, 5.2, 3.6, 1.8 }) do
			local th = (if i == 5 then 2.2 else 2.5) * s
			local c = if i == 1 or i == 3 then p.dark elseif i == 5 then p.light else p.mid
			table.insert(leaves, B(par, w * s, th, w * s, cf * CN(jit(r, 0.25) * s, y + th / 2, jit(r, 0.25) * s), c, if i < 4 then BIG else SMALL))
			y += th * 0.92
		end
	elseif k == "birch" then
		h = rnd(r, 5, 7) * s
		B(par, 1.4 * s, h, 1.4 * s, cf * CN(0, h / 2, 0), p.trunk, BIG)
		B(par, 1.5 * s, 0.5 * s, 1.5 * s, cf * CN(0, h * 0.35, 0), "4a4038")
		B(par, 1.5 * s, 0.4 * s, 1.5 * s, cf * CN(0, h * 0.66, 0), "4a4038")
		local y = h - 1.2 * s
		for i, e in ipairs({ { 4.8, 2.2 }, { 6, 2.8 }, { 4.6, 2.4 }, { 2.6, 1.8 } }) do
			local th = e[2] * s
			table.insert(leaves, B(par, e[1] * s, th, e[1] * s * 0.9, cf * CN(jit(r, 0.5) * s, y + th / 2, jit(r, 0.5) * s),
				if i == 1 then p.dark elseif i == 4 then p.light else p.mid, BIG))
			y += th * 0.94
		end
		table.insert(leaves, B(par, 2.8 * s, 2 * s, 2.8 * s, cf * CN(3 * s, h + 1.4 * s, 0.8 * s), p.light))
	else
		h = rnd(r, 5.5, 7.5) * s
		local w = rnd(r, 8.4, 10.4) * s
		-- root flare, two trunk pieces (the upper one steps sideways), one branch with its own leaves
		B(par, 4 * s, 0.9 * s, 1.3 * s, cf * CN(0, 0.45 * s, 0), p.trunk)
		B(par, 1.3 * s, 0.8 * s, 4 * s, cf * CN(0, 0.4 * s, 0), p.trunk)
		B(par, 2.4 * s, h * 0.55, 2.4 * s, cf * CN(0, h * 0.275, 0), p.trunk, BIG)
		B(par, 1.8 * s, h * 0.55, 1.8 * s, cf * CN(0.35 * s, h * 0.77, 0), Build.shade(p.trunk, 0.08), BIG)
		B(par, 3 * s, 0.9 * s, 0.9 * s, cf * CN(-1.7 * s, h * 0.66, 0), p.trunk)
		table.insert(leaves, B(par, w * 0.4, 2 * s, w * 0.42, cf * CN(-3.4 * s, h * 0.66 + 1.2 * s, 0), p.mid, BIG))
		local c = cf * CN(0.4 * s, h, 0)
		layer(par, c * CN(0, 0.9 * s, 0), w, 1.9 * s, p.dark, leaves)
		layer(par, c * CN(jit(r, 0.7) * s, 2.9 * s, jit(r, 0.7) * s), w * 0.88, 2.3 * s, p.mid, leaves)
		table.insert(leaves, B(par, w * 0.58, 1.7 * s, w * 0.54, c * CN(jit(r, 0.9) * s, 4.8 * s, jit(r, 0.9) * s), p.light, BIG))
	end
	if not still then
		local pivot = (cf * CN(0, h, 0)).Position
		for i, l in ipairs(leaves) do
			A.Tag(l, "AmbSway", { AmbPivot = pivot })
			if i == 2 then
				A.Tag(l, "AmbTree")
			end
		end
	end
end

-- far silhouette: 4 blocks, no shadow, never animated
function A.FarTree(par: Instance, cf: CFrame, r: Random, s: number, pine: boolean, pal: any?)
	local p = pal or if pine then PINE else OAK
	local w = rnd(r, 8, 10.5) * s
	B(par, 2 * s, 7 * s, 2 * s, cf * CN(0, 3 * s, 0), p.trunk)
	if pine then
		B(par, w, 4 * s, w, cf * CN(0, 6 * s, 0), p.dark)
		B(par, w * 0.68, 4 * s, w * 0.68, cf * CN(0, 9.8 * s, 0), p.mid)
		B(par, w * 0.36, 4 * s, w * 0.36, cf * CN(0, 13.4 * s, 0), p.light)
	else
		B(par, w * 1.15, 3.4 * s, w * 0.95, cf * CN(0, 7.6 * s, 0), p.dark)
		B(par, w * 0.92, 3 * s, w * 0.86, cf * CN(jit(r, 1) * s, 10.6 * s, 0), p.mid)
		B(par, w * 0.5, 2 * s, w * 0.5, cf * CN(jit(r, 1.2) * s, 13 * s, 0), p.light)
	end
end

function A.Bush(par: Instance, cf: CFrame, r: Random, s: number, pal: any?)
	local p = pal or OAK
	cf = cf * ANG(0, r:NextInteger(0, 3) * math.pi / 2, 0)
	B(par, 4.6 * s, 1.8 * s, 3.4 * s, cf * CN(0, 0.9 * s, 0), p.dark)
	B(par, 3.2 * s, 1.7 * s, 2.8 * s, cf * CN(0.5 * s, 2.2 * s, jit(r, 0.4) * s), p.mid)
	B(par, 1.7 * s, 1.1 * s, 1.6 * s, cf * CN(-0.3 * s, 3.4 * s, 0.2 * s), p.light)
end

function A.Boulder(par: Instance, cf: CFrame, r: Random, s: number, pal: any?, moss: any?)
	local p = pal or A.Stone
	cf = cf * ANG(0, r:NextInteger(0, 3) * math.pi / 2, 0)
	local w, h = rnd(r, 3.4, 4.6) * s, rnd(r, 2.2, 3.2) * s
	B(par, w, h * 0.55, w * 0.8, cf * CN(0, h * 0.27, 0), p.dark, if s > 1.2 then BIG else SMALL)
	B(par, w * 0.76, h * 0.7, w * 0.62, cf * CN(jit(r, 0.4) * s, h * 0.66, jit(r, 0.3) * s), p.mid)
	B(par, w * 0.42, h * 0.34, w * 0.4, cf * CN(w * 0.14, h * 1.12, 0), moss or p.light)
end

-- tufts / flowers / pebbles, always as one small cluster
function A.Tuft(par: Instance, cf: CFrame, r: Random, s: number)
	B(par, 0.5 * s, 1.3 * s, 0.5 * s, cf * CN(0, 0.65 * s, 0), A.Grass.sun)
	B(par, 0.5 * s, 0.9 * s, 0.5 * s, cf * CN(0.7 * s, 0.45 * s, 0.3 * s), A.Grass.light)
	B(par, 0.5 * s, 0.8 * s, 0.5 * s, cf * CN(-0.5 * s, 0.4 * s, 0.5 * s), A.Grass.deep)
end
function A.Flowers(par: Instance, cf: CFrame, r: Random, n: number, cols: { string })
	for _ = 1, n do
		local h = rnd(r, 0.8, 1.4)
		local c = cf * CN(jit(r, 1.8), 0, jit(r, 1.5))
		B(par, 0.3, h, 0.3, c * CN(0, h / 2, 0), A.Grass.deep)
		B(par, 0.85, 0.5, 0.85, c * CN(0, h + 0.2, 0), cols[r:NextInteger(1, #cols)])
	end
	A.Tuft(par, cf * CN(jit(r, 1.5), 0, jit(r, 1.5)), r, 0.9)
end
function A.Pebbles(par: Instance, cf: CFrame, r: Random, n: number)
	for _ = 1, n do
		local w = rnd(r, 0.6, 1.5)
		B(par, w, w * 0.5, w * 0.8, cf * CN(jit(r, 1.7), w * 0.22, jit(r, 1.4)), if r:NextNumber() < 0.5 then A.Stone.mid else A.Stone.light)
	end
end

----------------------------------------------------------------------------
-- ground: stepped patch (3 rows side by side, no overlap) and worn dirt path. Frame F: y 0 = ground level.
----------------------------------------------------------------------------
function A.Patch(par: Instance, F: CFrame, x: number, z: number, w: number, d: number, col: any, r: Random, top: number)
	local d1, d2 = d * rnd(r, 0.22, 0.32), d * rnd(r, 0.22, 0.32)
	local d0 = d - d1 - d2
	local z0 = z - d / 2
	for _, e in ipairs({ { d1, rnd(r, 0.5, 0.75) }, { d0, 1 }, { d2, rnd(r, 0.4, 0.7) } }) do
		local ww = w * e[2]
		B(par, ww, 0.2, e[1], F * CN(x + jit(r, (w - ww) / 2), top - 0.1, z0 + e[1] / 2), col)
		z0 += e[1]
	end
end

-- pts = { {x, z}, ... }; every leg runs along x or z. A darker, wider edge lies under the light worn middle.
-- lift (0..0.03) keeps two paths that cross from lying in one plane
function A.Path(par: Instance, F: CFrame, pts: { { number } }, width: number, r: Random, lift: number?)
	local up = lift or 0
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local alongX = math.abs(b[1] - a[1]) > math.abs(b[2] - a[2])
		local t0, t1 = (if alongX then a[1] else a[2]), (if alongX then b[1] else b[2])
		if t0 > t1 then
			t0, t1 = t1, t0
		end
		local c = if alongX then a[2] else a[1]
		local n = math.max(1, math.floor((t1 - t0) / 9 + 0.5))
		local L = (t1 - t0) / n
		for k = 0, n - 1 do
			local m = t0 + (k + 0.5) * L
			local off, w = jit(r, 0.7), width + jit(r, 0.7)
			local function piece(ww: number, len: number, top: number, col: any, o: number, dm: number)
				if alongX then
					B(par, len, 0.2, ww, F * CN(m + dm, top - 0.1, c + o), col)
				else
					B(par, ww, 0.2, len, F * CN(c + o, top - 0.1, m + dm), col)
				end
			end
			piece(w + rnd(r, 1.4, 2.6), L, 0.12 + up, A.Dirt.edge, off + jit(r, 0.4), 0)
			piece(w, L, 0.16 + up, A.Dirt.top, off, 0)
		end
	end
end

----------------------------------------------------------------------------
-- cliff face dressing. F = face frame: X along the face, y world height, -Z points out of the rock.
-- a0..a1 along the face, y0..y1 = visible rock (y1 = under the grass slab). o: grass, grassDark, rock (3 tones),
-- curtain (0..1 share of the edge that hangs over), rocks (count per 20 studs), foot (dark base course), roots
----------------------------------------------------------------------------
function A.Face(par: Instance, F: CFrame, a0: number, a1: number, y0: number, y1: number, r: Random, o: any)
	local H, L = y1 - y0, a1 - a0
	if H < 2 or L < 3 then
		return
	end
	local rock = o.rock or A.Rock
	if o.foot ~= false then
		B(par, L, H * 0.16, 0.9, F * CN((a0 + a1) / 2, y0 + H * 0.08, -0.1), rock.dark)
	end
	-- jagged grass curtain: neighbours differ in depth, some stretches stay bare
	local a = a0 + rnd(r, 0, 2)
	while a < a1 - 2 do
		local w = math.min(rnd(r, 4, 9.5), a1 - a)
		if r:NextNumber() < (o.curtain or 0.75) then
			local dh = math.min(H * 0.5, rnd(r, 1.2, 4.6))
			local dark = r:NextNumber() < 0.35
			B(par, w, dh, 1.2, F * CN(a + w / 2, y1 - dh / 2 + 0.05, if dark then -0.25 else -0.45), if dark then o.grassDark else o.grass)
			if dh > 3 and w > 5.5 then
				local d2 = math.min(H * 0.25, rnd(r, 1, 2.2))
				B(par, w * 0.45, d2, 1, F * CN(a + w * rnd(r, 0.3, 0.7), y1 - dh - d2 / 2 + 0.1, -0.35), o.grassDark)
			end
		end
		a += w
	end
	-- outcrops: a small stair of blocks growing out of the wall (never one big plain slab)
	local mid = Build.color(rock.mid)
	local near = mid:Lerp(Build.color(rock.light), 0.45)
	for _ = 1, math.floor(L / 20 * (o.rocks or 1) + r:NextNumber()) do
		local w, h = rnd(r, 2.8, 4.8), math.min(H * 0.2, rnd(r, 1.4, 2.4))
		local x = rnd(r, a0 + w, math.max(a0 + w + 0.1, a1 - w))
		local y = y0 + H * rnd(r, 0.16, 0.5)
		local s = if r:NextNumber() < 0.5 then -1 else 1
		B(par, w, h, 2, F * CN(x, y, -0.3), near)
		B(par, w * 0.55, h * 0.8, 1.7, F * CN(x + s * w * 0.14, y + h * 0.88, -0.1), rock.light)
		B(par, w * 0.6, h * 0.7, 1.4, F * CN(x - s * w * 0.55, y - h * 0.6, 0), rock.dark)
	end
	if o.roots and L > 14 and H > 6 and r:NextNumber() < o.roots then
		local x = rnd(r, a0 + 3, a1 - 3)
		B(par, 0.7, H * 0.45, 0.7, F * CN(x, y1 - H * 0.22, -0.7), A.Wood.dark)
		B(par, 0.6, H * 0.28, 0.6, F * CN(x + 1.3, y1 - H * 0.14, -0.6), A.Wood.mid)
		B(par, 1.8, 0.6, 0.6, F * CN(x + 0.7, y1 - H * 0.3, -0.65), A.Wood.dark)
	end
end

-- a group: one big tree, one or two smaller ones, undergrowth, a rock. spread along X, depth along Z of cf.
function A.Grove(par: Instance, cf: CFrame, r: Random, s: number, spread: number, depth: number, n: number, still: boolean?)
	local kinds = { "oak", "pine", "birch" }
	local x = r:NextNumber()
	local main = if x < 0.55 then "oak" elseif x < 0.85 then "pine" else "birch"
	for i = 1, n do
		local kind = if i == 1 or r:NextNumber() < 0.6 then main else kinds[r:NextInteger(1, 3)]
		local px = if n == 1 then 0 else ((i - 1) / (n - 1) - 0.5) * spread + jit(r, 1.5)
		A.Tree(par, cf * CN(px, 0, jit(r, depth / 2)), r, s * (if i == 1 then 1.15 else rnd(r, 0.6, 0.95)), kind, nil, still)
	end
	A.Bush(par, cf * CN(spread * 0.5 + 2, 0, -depth * 0.3), r, s * rnd(r, 0.8, 1.1))
	if r:NextNumber() < 0.6 then
		A.Boulder(par, cf * CN(-spread * 0.5 - 2, 0, -depth * 0.25), r, s * rnd(r, 0.7, 1.1), nil, A.Grass.light)
	end
end

return A
