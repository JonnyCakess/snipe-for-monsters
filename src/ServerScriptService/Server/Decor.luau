-- Snipe for Monsters :: the shared lane (valley) + front corner hills + world surroundings (server, built once). v8.
-- World units: lane floor top Y = 0, plot plateau top Y = RimY (12). The six plots stand IN A ROW in front of the
-- lane (WORLD-PLOT owns z >= 0, |x| <= RowHalf + their side ends / back cliffs up to z = Layout.FrontGap + PlotDeep).
-- v8 LEGO look: NO checkerboards / SurfaceGui tile overlays / alternating-colour tiles anywhere. Every visible
-- block is ONE solid colour, Material Plastic, Studs on all six faces (see P below); tunnel interiors stay black.
-- Decor.BuildValley(parent):
--   * CORNER HILLS (v7e: TrenchZ = 0, no trench floor): terraced voxel hills from the plateau front face (z = 0)
--     toward -Z for |x| > LaneHalf (first tier top 12 = plateau height, flush with the ledge; then 21 / 27 / 34
--     + 3 highland tiers), out to the side cliff bands.
--   * LANE: x +-LaneHalf from z = LaneStart (0, right under the ledge) to Config.LaneEndZ(), one solid studded
--     floor part per biome (biome colour). Terraced walls on BOTH sides along the whole lane. Step 1 (top S1_TOP =
--     Tunnel.height + 2.5) is a row of TUNNELS: at every Config.CaveRowZ(b, k) a real opening (Tunnel.width x
--     Tunnel.height, nothing across it) in both walls, dark interior Tunnel.depth deep (floor top Y 0 = lane
--     floor), light-blue studded rim. Steps 2..4 rest on the step-1 slab (bottom Y UP_BOT).
--   * HIGHLANDS behind the walls, stepped wall + highlands across the far end of the lane.
-- Decor.BuildWorld(parent): hidden ground, terraced cliff bands behind the plot row (z > ROW_BACK) and beside it
--   (|x| > RowHalf + 24), ring of voxel mountains all around (row, both lane sides, past the lane end).
-- Decor makes NO SurfaceGuis. Build.part sets CanQuery false.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Build = require(script.Parent.Build)
local Extra = require(script.Parent.DecorExtra)
local Art = require(script.Parent.WorldArt)

local Layout = Config.Layout
local M = Enum.Material
local STUDS = Enum.SurfaceType.Studs
-- Build.part + v8 LEGO surfaces: any part asking for studs gets Plastic + Studs on ALL six faces (set here, so a
-- change of Build.part's studs handling can never bring back smooth faces on Decor geometry).
local function P(par: Instance?, size: Vector3, cf: CFrame, color: any, material: Enum.Material?, opts: { [string]: any }?): BasePart
	local p = Build.part(par, size, cf, color, material, opts)
	if opts and opts.studs then
		p.Material = Enum.Material.Plastic
		p.TopSurface = STUDS
		p.BottomSurface = STUDS
		p.FrontSurface = STUDS
		p.BackSurface = STUDS
		p.LeftSurface = STUDS
		p.RightSurface = STUDS
	end
	return p
end
local V3 = Vector3.new
local CN = CFrame.new
local ANG = CFrame.Angles

-- zone props (PROPS, optional): see research/look/world_plan.md for the contract
local ZoneDress: any = nil
do
	local inst = script.Parent:FindFirstChild("ZoneDress")
	if inst then
		local ok, mod = pcall(require, inst)
		if ok and type(mod) == "table" and type(mod.Dress) == "function" then
			ZoneDress = mod
		elseif not ok then
			warn("[Decor] ZoneDress not loaded", mod)
		end
	end
end

local Decor = {}
Decor.Props = Extra.Props
Decor.Small = Extra.Small
Decor.Themes = Extra.Themes

local ST = { studs = "all" }
local SS = { studs = "all", shadow = false }
local NS = { shadow = false }
local COL = { collide = true, studs = "all" }

local function pick(r: Random, t: { any }): any
	return t[r:NextInteger(1, #t)]
end
local function jit(r: Random, a: number): number
	return (r:NextNumber() * 2 - 1) * a
end
local function rnd(r: Random, a: number, b: number): number
	return a + r:NextNumber() * (b - a)
end
local function hexOr(v: any, fallback: string): Color3
	if typeof(v) == "Color3" then
		return v
	end
	if type(v) == "string" then
		local ok, c = pcall(Color3.fromHex, v)
		if ok then
			return c
		end
	end
	return Color3.fromHex(fallback)
end
local function vivid(c: Color3): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, math.min(1, s * 1.08), math.min(1, v * 1.04))
end

----------------------------------------------------------------------------
-- Layout constants (world coords)
----------------------------------------------------------------------------
local LH = Layout.LaneHalf or 40 -- lane floor half width (wall inner faces at |x| = LH)
local RIM = Layout.RimY or 12 -- plot plateau height = trench front first step top
local WT = Layout.WallTop or 34 -- top of the 4th wall step
local TZ = Layout.TrenchZ or -24 -- trench floor z TZ..0; the lane starts here
local RH = Layout.RowHalf or 400 -- plot row / trench half width
local LANE0 = Layout.LaneStart or TZ
local TUN = Config.Tunnel or { width = 12, height = 13, depth = 16 }
local TW, TH, TD = TUN.width, TUN.height, TUN.depth
local NROW = Config.TunnelRows or 4

local TOP_T = 2 -- studded top slab thickness
-- Step 1 of the lane walls carries the tunnels: its top is raised from RimY (12) to Tunnel.height + 2.5 (15.5)
-- so a full-height opening has a 0.5 stud dirt lintel + the 2 stud grass slab above it (the 12-stud step of v6
-- cannot hold a 13-stud hole). Step 1 is a strip S1_IN deep (x LH .. LH + S1_IN) of pillars between the holes.
local S1_TOP = TH + 2.5
local S1_IN = math.max(18, TD + 2)
local UP_BOT = S1_TOP - TOP_T -- bottom of every higher step body over the tunnel strip (rests on the slab)
-- v18: fewer, taller, uneven steps (was 4 even ones of 6 studs: read as stripes) with ledges wide enough for groves
local STEP_OFF = { 0, 8, 20 } -- wall step inner faces (offset from |x| = LH)
local STEP_TOP = { S1_TOP, S1_TOP + 7.5, WT + 2 }
local STEP_OUT = 50 -- wall step bodies reach |x| = LH + STEP_OUT (tucks under the first highland tier)
-- highland tiers behind the walls: inner offset range, top range (all reach |x| = LH + HL_OUT)
local HL = {
	{ off = { 42, 48 }, top = { 48, 54 } },
	{ off = { 72, 86 }, top = { 63, 72 } },
}
local HL_OUT = 290 -- |x| = 330 along the lane (mountain ring starts at 310)
local ROW_SIDE = RH + 24 -- WORLD-PLOT plateau side ends reach |x| = RH + 24 (v9: 328) (= foot of the side cliff bands)
-- corner zone: the corner terraces cover z TZ .. CZ for |x| from the lane walls out to EDGE_X (2 studs INTO the
-- side cliff band body, so there is no slit between the terraces and the cliffs); the lane's own steps 2..4 /
-- highlands begin at CZ.
local CZ = TZ - 120
local EDGE_X = ROW_SIDE + 2
local TRENCH_TIERS = {
	{ off = 0, top = RIM }, -- first step: plateau height, face flush with the plateau front face at z = TZ (= 0)
	{ off = STEP_OFF[2], top = STEP_TOP[2] },
	{ off = STEP_OFF[3], top = STEP_TOP[3] },
	{ off = 45, top = 51 },
	{ off = 78, top = 67 },
}
-- WORLD-PLOT back cliffs / plateau side ends reach this world z (v7b: plots start Layout.FrontGap behind the ledge;
-- v9: PlotService's ROW_BACK = Layout.PlotDeep -> world FrontGap + PlotDeep = 140)
local ROW_BACK = (tonumber(Layout.PlotDeep) or 122) + (tonumber(Layout.FrontGap) or 0)
local DARK = "07070b" -- tunnel interior
local RIM_BLUE = Color3.fromHex("6cc6ff")
Decor.BankTop = STEP_TOP[1]
Decor.StepTops = STEP_TOP

----------------------------------------------------------------------------
-- Prop key resolution (Config.Biomes[b].prop -> theme key)
----------------------------------------------------------------------------
local resolved: { [string]: string } = {}
function Decor.ResolveProp(kind: any): string
	if type(kind) ~= "string" then
		return "tree"
	end
	local hit = resolved[kind]
	if hit then
		return hit
	end
	local key = "tree"
	local low = string.lower(kind)
	if Extra.Themes[kind] then
		key = kind
	elseif Extra.Themes[low] then
		key = low
	else
		for _, a in ipairs(Extra.Aliases) do
			if string.find(low, a[1], 1, true) and Extra.Themes[a[2]] then
				key = a[2]
				break
			end
		end
	end
	resolved[kind] = key
	return key
end

----------------------------------------------------------------------------
-- Legacy API (v1-v3). No gates, no per-plot lanes any more: kept as no-ops so old callers never break.
----------------------------------------------------------------------------
export type Gate = { b: number }
function Decor.SetGate(_g: any, _open: boolean) end
function Decor.BuildGate(_par: Instance, _O: CFrame, _b: number): Gate?
	return nil
end
function Decor.BuildLane(_par: Instance, _O: CFrame, _plotIndex: number, _onGate: any) end
function Decor.BuildLaneEnd(_par: Instance, _O: CFrame, _plotIndex: number) end

----------------------------------------------------------------------------
-- Blocks
----------------------------------------------------------------------------
-- axis-aligned studded block: dirt body from Y = -1 + studded top slab (top Y = top). lip: the slab sticks out
-- 0.3 past the body on the given side ("x+", "x-", "z+", "z-") so the grass edge overhangs.
local function block(par: Instance, x0: number, x1: number, z0: number, z1: number, top: number, dirt: any, grass: any,
	lip: string?, bottom: number?): (BasePart, BasePart)
	local xa, xb = math.min(x0, x1), math.max(x0, x1)
	local za, zb = math.min(z0, z1), math.max(z0, z1)
	local y0 = bottom or -1
	local bodyH = top - TOP_T - y0
	local body = P(par, V3(xb - xa, bodyH, zb - za), CN((xa + xb) / 2, y0 + bodyH / 2, (za + zb) / 2), dirt, M.Plastic, COL)
	local L = 0.8
	if lip == "x+" then
		xb += L
	elseif lip == "x-" then
		xa -= L
	elseif lip == "z+" then
		zb += L
	elseif lip == "z-" then
		za -= L
	end
	local slab = P(par, V3(xb - xa, TOP_T, zb - za), CN((xa + xb) / 2, top - TOP_T / 2, (za + zb) / 2), grass, M.Plastic, COL)
	return body, slab
end

-- random cut points from a to b (a > b, toward -Z) with pieces of length lo..hi
local function cuts(r: Random, a: number, b: number, lo: number, hi: number): { number }
	local out = { a }
	local z = a
	while z - b > hi do
		z -= rnd(r, lo, hi)
		if z - b < lo * 0.6 then
			break
		end
		table.insert(out, z)
	end
	table.insert(out, b)
	return out
end

----------------------------------------------------------------------------
-- Per-biome look
----------------------------------------------------------------------------
type Look = { biome: any, key: string, theme: any, ground: Color3, floor: Color3, topCol: Color3, dirt: Color3, outline: Color3 }
-- v13 WP3 value steps (colour constants): lane floor S/V factors, extra floor darkening on a species match, wall
-- value cap relative to the floor
local FLOOR_S, FLOOR_V, FLOOR_MATCH_V = 0.85, 0.9, 0.08
local WALL_V_MIN, WALL_STEP = 0.55, 0.12
-- v13 WP3 terraces (atmospheric value steps): each terrace tier farther from the plots / higher up shifts toward
-- the sky-green TIER_SKY (7 % per tier, max 45 %) and loses 3 % value; dirt shifts toward TIER_DIRT (6 % per tier).
-- Result: the plot row is the most saturated, brightest green in the lobby (it is the stage).
local TIER_SKY, TIER_DIRT = Color3.fromHex("9fc9a8"), Color3.fromHex("7a6a60")
local function tierGrass(c: Color3, k: number): Color3
	local t = c:Lerp(TIER_SKY, math.min(0.45, 0.07 * k))
	local h, s, v = t:ToHSV()
	return Color3.fromHSV(h, s, v * math.max(0.7, 1 - 0.03 * k))
end
local function tierDirt(c: Color3, k: number): Color3
	return c:Lerp(TIER_DIRT, math.min(0.36, 0.06 * k))
end
local lookCache: { [number]: Look } = {}
local function look(b: number): Look
	local hit = lookCache[b]
	if hit then
		return hit
	end
	local biome = Config.Biomes[b]
	local key = Decor.ResolveProp(biome.prop)
	local theme = Extra.Themes[key] or Extra.Themes.tree
	local ground = vivid(hexOr(biome.ground, "5ec43c"))
	-- v18: a zone may name its floor itself (Config floor: dark zones that still show studs, tinted snow under white
	-- monsters); its ledges then follow that colour too. Grade.luau reads the same field.
	local own: Color3? = if type(biome.floor) == "string" then hexOr(biome.floor, "5cab3c") else nil
	if own then
		ground = own
	end
	local path = vivid(hexOr(biome.path, "8fd65a"))
	-- v13 WP3 figure-ground (LIVING_WORLD.md c): the lane FLOOR is one value step below the monsters (S x0.85,
	-- V x0.9, and V -0.08 more when a species of this biome has the floor's hue + value, e.g. pink on Candy,
	-- white on Frostbite); the WALLS (dirt) are one more step below the floor (V <= max(0.55, floorV - 0.12)).
	-- Mirrored by Client/GradeData.luau (FloorS / FloorV / FloorMatchV / Matches): keep in step.
	local gh, gs, gv = ground:ToHSV()
	local fs, fv = gs * FLOOR_S, gv * FLOOR_V
	for _, hx in ipairs(biome.palette or {}) do
		local pc = hexOr(hx, "ffffff")
		local ph, ps, pv = pc:ToHSV()
		local dh = math.abs(ph - gh)
		dh = math.min(dh, 1 - dh)
		if math.abs(pv - fv) < 0.15 and ((ps < 0.2 and fs < 0.2) or (ps >= 0.2 and fs >= 0.2 and dh < 25 / 360)) then
			fv = math.max(0, fv - FLOOR_MATCH_V)
			break
		end
	end
	if own then
		gh, fs, fv = own:ToHSV()
	end
	local dirt = hexOr(biome.dirt or theme.dirt, "8a5a35")
	local dh_, ds_, dv_ = dirt:ToHSV()
	dirt = Color3.fromHSV(dh_, ds_, math.min(dv_, math.max(WALL_V_MIN, fv - WALL_STEP)))
	-- v13: terrace tops a step softer than the vivid ground (they out-shone the plots and the monsters)
	local th, ts, tv = ground:Lerp(path, 0.12):ToHSV()
	local topCol = Color3.fromHSV(th, ts * 0.82, tv * 0.88)
	if b == 1 then
		topCol = Color3.fromHex(Art.Grass.mid)
	end
	local lk = {
		biome = biome,
		key = key,
		theme = theme,
		ground = ground,
		floor = Color3.fromHSV(gh, fs, fv),
		topCol = topCol,
		dirt = dirt,
		outline = hexOr(biome.caveOutline or theme.outline, "9fdcff"),
	}
	lookCache[b] = lk
	return lk
end

----------------------------------------------------------------------------
-- Face decor (cf at the foot of a face, local -Z = toward the canyon, X along the face)
----------------------------------------------------------------------------
-- v18: dressed rock face (Art.Face): dark foot, rock blocks, jagged grass curtain. p = a point on the face plane at
-- Y 0, out = unit vector out of the rock, a0..a1 = extent to the left / right of p, y0..y1 = visible rock.
local function dress(par: Instance, p: Vector3, out: Vector3, a0: number, a1: number, y0: number, y1: number, r: Random, dirt: Color3, grass: Color3, o: any?)
	local opt = o or {}
	opt.rock = Art.Tones(dirt)
	opt.grass = grass
	opt.grassDark = Art.Tones(grass).dark
	Art.Face(par, CFrame.lookAt(p, p + out), a0, a1, y0, y1, r, opt)
end


----------------------------------------------------------------------------
-- Tunnel rows (Config.CaveRowZ), near -> far
----------------------------------------------------------------------------
local function rowZs(b: number): { number }
	local out = {}
	for k = 1, NROW do
		local ok, z = pcall(Config.CaveRowZ, b, k)
		if ok and type(z) == "number" then
			table.insert(out, z)
		end
	end
	table.sort(out, function(a, c)
		return a > c
	end)
	return out
end

local function rimColor(lk: Look): Color3
	return RIM_BLUE:Lerp(lk.outline, 0.15)
end

-- light-blue studded arch around one opening (face plane x = side * LH, centre z = zc)
local function tunnelRim(par: Instance, side: number, zc: number, col: Color3)
	local x = side * (LH - 0.3) -- 1 stud thick, sticks out 0.8 into the lane
	for _, dz in ipairs({ -1, 1 }) do
		-- jambs sit on the pillar edges (cover 0.4 of the opening): clear width TW - 0.8
		P(par, V3(1, TH, 1.6), CN(x, TH / 2, zc + dz * (TW / 2 + 0.4)), col, M.Plastic, SS)
		-- arch corner block inside the top corner
		P(par, V3(1, 1.2, 1.2), CN(x, TH - 0.6, zc + dz * (TW / 2 - 1)), col, M.Plastic, SS)
	end
	P(par, V3(1, 1.6, TW + 2.4), CN(x, TH + 0.8, zc), col, M.Plastic, SS)
end

-- step 1 of one wall side of one biome: slab + pillars between the tunnel openings + dark interior strips + rims
local function buildTunnelStrip(folder: Instance, b: number, side: number, lk: Look, near: number, far: number, r: Random)
	local zs = rowZs(b)
	local function cx(a0: number, a1: number): (number, number)
		return side * (LH + (a0 + a1) / 2), math.abs(a1 - a0)
	end
	-- grass slab over the whole strip (lip 0.3 into the lane)
	do
		local x, w = cx(-0.3, S1_IN)
		local slab = P(folder, V3(w, TOP_T, near - far), CN(x, S1_TOP - TOP_T / 2, (near + far) / 2), lk.topCol, M.Plastic, COL)
	end
	-- solid dirt wall between the openings (one solid studded dirt part per pillar, grass drips under the slab edge)
	local edges = { near }
	for _, z in ipairs(zs) do
		table.insert(edges, z + TW / 2)
		table.insert(edges, z - TW / 2)
	end
	table.insert(edges, far)
	local pillarH = UP_BOT + 1 -- Y -1 .. UP_BOT
	for i = 1, #edges, 2 do
		local za, zb = edges[i], edges[i + 1]
		local L = za - zb
		if L > 0.05 then
			local zc = (za + zb) / 2
			local x, w = cx(0, S1_IN)
			P(folder, V3(w, pillarH, L), CN(x, -1 + pillarH / 2, zc), lk.dirt, M.Plastic, COL)
			if L > 5 then
				-- between two rims: rims are 1.6 wide, so stay 2 studs off the openings
				dress(folder, V3(side * LH, 0, zc), V3(-side, 0, 0), -L / 2 + 2, L / 2 - 2, 0, UP_BOT, r, lk.dirt, lk.topCol, { rocks = 0.9, curtain = 0.85 })
			end
		end
	end
	-- dark side walls of every tunnel (0.05 inside the opening, 1.5 behind the face so the dirt edge shows)
	for _, z in ipairs(zs) do
		for _, dz in ipairs({ -1, 1 }) do
			local x, w = cx(1.5, TD + 0.5)
			P(folder, V3(w, TH + 0.2, 0.3), CN(x, TH / 2, z + dz * (TW / 2 + 0.1)), DARK, M.SmoothPlastic, NS)
		end
	end
	if #zs == 0 then
		return
	end
	-- dark interior strips (floor / ceiling / back wall) run under the pillars from the first to the last hole
	local z0, z1 = zs[1] + TW / 2 + 0.5, zs[#zs] - TW / 2 - 0.5
	local L, zc = z0 - z1, (z0 + z1) / 2
	local x, w = cx(0, S1_IN)
	P(folder, V3(w, 1, L), CN(x, -0.5, zc), DARK, M.SmoothPlastic, { collide = true, shadow = false, name = "TunnelFloor" })
	x, w = cx(0.2, S1_IN)
	P(folder, V3(w, 0.6, L), CN(x, TH + 0.3, zc), DARK, M.SmoothPlastic, NS)
	x, w = cx(TD, S1_IN)
	P(folder, V3(w, TH + 0.4, L), CN(x, TH / 2, zc), DARK, M.SmoothPlastic, NS)
	local col = rimColor(lk)
	for _, z in ipairs(zs) do
		tunnelRim(folder, side, z, col)
	end
end

----------------------------------------------------------------------------
-- One biome of the lane
----------------------------------------------------------------------------
type Ledge = { side: number, za: number, zb: number, x0: number, x1: number, top: number, tier: number }

-- lane-side ledges of the corner terraces (filled by buildTrench): they belong to zone 1, and to zone 2 up to CZ
local cornerLedges: { Ledge } = {}
local cornerGroves: { (Instance) -> () } = {} -- Decor's own trees there, planted only if ZoneDress leaves zone 1 alone

local function buildValleyBiome(root: Instance, b: number)
	local lk = look(b)
	local nB = #Config.Biomes
	local near, far = Config.BiomeZ(b)
	local r = Random.new(9001 + b * 131)
	local folder = Instance.new("Folder")
	folder.Name = "Biome" .. b
	local big = Extra.Props[lk.key] or Extra.Props.tree
	local ctx = { lights = (Extra.Lights[lk.key] or 0) * 2, palette = lk.biome.palette }
	local function place(fn, cf: CFrame, s: number)
		local ok, err = pcall(fn, folder, cf, r, s, ctx)
		if not ok then
			warn("[Decor] prop error", lk.key, err)
		end
	end

	-- floor (one studded part + big soft patches one small step darker / lighter; v18)
	local len = near - far
	P(folder, V3(LH * 2, 4, len), CN(0, -2, (near + far) / 2), lk.floor, M.Plastic, { collide = true, name = "Path", studs = "all" })
	do
		local fh, fs, fv = lk.floor:ToHSV()
		local deep = Color3.fromHSV(fh, math.min(1, fs * 1.06), fv * 0.94)
		local pale = Color3.fromHSV(fh, fs * 0.94, math.min(1, fv * 1.05))
		if lk.key == "void" then
			-- the void has ground: broken slabs of violet stone with light edges, star-coloured studs between them
			for k = 1, 8 do
				local w, d = rnd(r, 15, 30), rnd(r, 11, 17)
				local x, z = (if k % 2 == 0 then 1 else -1) * rnd(r, 3, LH - w / 2 - 3), near - (k - 0.5) * len / 8 + jit(r, 2)
				-- the same broken outline twice: the lower, lighter one peeps out on the sunny side only
				local seed = r:NextInteger(1, 1e6)
				Art.Patch(folder, CFrame.identity, x - 0.7, z + 0.6, w, d, Color3.fromHSV(fh, fs * 0.72, fv * 1.4), Random.new(seed), 0.05)
				Art.Patch(folder, CFrame.identity, x, z, w, d, Color3.fromHSV(fh, fs * (if k % 3 == 0 then 1.1 else 0.9), fv * (if k % 3 == 0 then 0.84 else 1.13)), Random.new(seed), 0.1)
			end
			for k = 1, 9 do
				local cx, cz = jit(r, LH - 7), near - (k - 0.4) * len / 9
				for i = 1, r:NextInteger(2, 4) do
					local w = if i == 1 then 1.3 else 0.7
					P(folder, V3(w, 0.3, w), CN(cx + jit(r, 4), 0.02, cz + jit(r, 3)), pick(r, { "f4e6b0", "b9e4f2", "e6c4ea", "f2f0ff" }), M.Plastic, SS)
				end
			end
		end
		for k = 1, if lk.key == "void" then 0 else 5 do
			local w, d = rnd(r, 18, 34), rnd(r, 14, 26)
			Art.Patch(folder, CFrame.identity, jit(r, LH - w / 2 - 1), near - (k - 0.5) * len / 5 + jit(r, 3), w, d,
				if k % 2 == 1 then deep else pale, r, if k % 2 == 1 then 0.05 else 0.1)
		end
	end

	-- step 1 with the tunnel rows, both sides, the whole biome
	for _, side in ipairs({ -1, 1 }) do
		buildTunnelStrip(folder, b, side, lk, near, far, r)
	end

	-- steps 2..3 + highlands: beyond the trench corner zone (z < CZ). Every ledge is collected for the props.
	local wz0 = math.min(near, CZ)
	local isEnd = b == nB
	local ledges: { Ledge } = {}
	for _, L in ipairs(cornerLedges) do
		local za, zb = math.min(L.za, near), math.max(L.zb, far)
		if za - zb > 4 then
			table.insert(ledges, { side = L.side, za = za, zb = zb, x0 = L.x0, x1 = L.x1, top = L.top, tier = L.tier })
		end
	end
	-- cliff blocks and grass curtains of steps and highlands: gone in the haze anyway, so hidden beyond 600 studs
	local fd = Art.Detail(folder, V3(0, 25, (near + far) / 2), 600)
	if far < wz0 - 1 then
		for _, side in ipairs({ -1, 1 }) do
			local lip = if side > 0 then "x-" else "x+"
			local out = V3(-side, 0, 0)
			-- dirt filler behind the tunnel strip, under step 2 (x LH + S1_IN .. LH + STEP_OUT)
			P(folder, V3(STEP_OUT - S1_IN, UP_BOT + 2, wz0 - far), CN(side * (LH + (S1_IN + STEP_OUT) / 2), -1 + (UP_BOT + 2) / 2,
				(wz0 + far) / 2), lk.dirt, M.Plastic, COL)
			table.insert(ledges, { side = side, za = wz0, zb = far, x0 = side * LH, x1 = side * (LH + STEP_OFF[2]), top = S1_TOP, tier = 1 })
			for k = 2, 3 do
				local cz = cuts(r, wz0, far, 26, 52)
				for i = 1, #cz - 1 do
					local za, zb = cz[i], cz[i + 1]
					local off = STEP_OFF[k] + jit(r, 2)
					local top = STEP_TOP[k] + (if k == 3 then r:NextInteger(-3, 3) else r:NextInteger(-1, 2))
					local x0 = side * (LH + off)
					block(folder, x0, side * (LH + STEP_OUT), za, zb, top, lk.dirt, lk.topCol, lip, UP_BOT)
					dress(fd, V3(x0, 0, (za + zb) / 2), out, (zb - za) / 2, (za - zb) / 2, STEP_TOP[k - 1] - 0.5, top - TOP_T, r,
						lk.dirt, lk.topCol, { rocks = if k == 3 then 1.1 else 0.5, roots = if k == 3 then 0.35 else 0 })
					table.insert(ledges, { side = side, za = za, zb = zb, x0 = x0, x1 = side * (LH + (if k == 2 then STEP_OFF[3] else HL[1].off[1])), top = top, tier = k })
				end
			end
			-- highlands: 2 broken tiers behind the wall top, out to |x| = LH + HL_OUT
			for j, t in ipairs(HL) do
				local zEnd = if isEnd then far - 40 else far
				local cz = cuts(r, wz0, zEnd, 40, 76)
				for i = 1, #cz - 1 do
					local za, zb = cz[i], cz[i + 1]
					local off = rnd(r, t.off[1], t.off[2])
					local top = math.floor(rnd(r, t.top[1], t.top[2]) + 0.5)
					local x0 = side * (LH + off)
					local grass = Build.shade(lk.topCol, -0.05 * j)
					block(folder, x0, side * (LH + HL_OUT), za, zb, top, lk.dirt, grass, lip, UP_BOT)
					dress(fd, V3(x0, 0, (za + zb) / 2), out, (zb - za) / 2, (za - zb) / 2, (if j == 1 then STEP_TOP[3] - 3 else HL[1].top[1]), top - TOP_T, r,
						lk.dirt, grass, { rocks = 0.4, curtain = 0.6, foot = false })
					table.insert(ledges, { side = side, za = za, zb = zb, x0 = x0, x1 = side * (LH + (if j == 1 then HL[2].off[1] else off + 40)), top = top, tier = 3 + j })
				end
			end
		end
	end

	-- props: ZoneDress (PROPS) dresses the zone; else groups of the zone's own props, never evenly spaced
	local dressed = false
	if ZoneDress then
		local ok, res = pcall(ZoneDress.Dress, folder, b, { near = near, far = far, laneHalf = LH, rng = r, look = lk, ledges = ledges })
		if ok then
			dressed = res == true
		else
			warn("[Decor] ZoneDress error", b, res)
		end
	end
	if not dressed then
		if b == 1 then
			for _, plant in ipairs(cornerGroves) do
				plant(folder)
			end
		end
		for _, L in ipairs(ledges) do
			local span, depth = L.za - L.zb, math.abs(L.x1 - L.x0)
			if L.tier >= 2 and span > 14 and r:NextNumber() < (if L.tier == 2 then 0.45 elseif L.tier == 5 then 0.85 else 0.75) then
				local n = if L.tier == 2 then 1 else r:NextInteger(1, 3)
				local zc = rnd(r, L.zb + 8, L.za - 8)
				for i = 1, n do
					local s = if L.tier == 2 then rnd(r, 0.55, 0.75) elseif L.tier == 3 then rnd(r, 0.75, 1.1) else rnd(r, 1.1, 1.7)
					local pos = V3(L.x0 + L.side * math.clamp(depth * rnd(r, 0.35, 0.65), 4, depth), L.top,
						math.clamp(zc + (i - (n + 1) / 2) * 9 * s + jit(r, 2), L.zb + 4, L.za - 4))
					place(big, CFrame.lookAt(pos, pos - V3(L.side, 0, 0)), s)
				end
			end
		end
	end

	folder.Parent = root
end

----------------------------------------------------------------------------
-- FRONT TRENCH (z TZ..0, |x| <= RH) + the terraced corner hills between the trench and the lane walls
----------------------------------------------------------------------------
local function buildTrench(root: Instance)
	local lk = look(1)
	local r = Random.new(7331)
	local f = Instance.new("Folder")
	f.Name = "Trench"
	-- floor
	local depth = -TZ
	if depth > 0.5 then -- v7e: TrenchZ = 0 -> no trench floor (the hills meet the ledge face)
		P(f, V3(RH * 2, 4, depth), CN(0, -2, TZ / 2), lk.ground, M.Plastic, { collide = true, name = "TrenchFloor", studs = "all" })
	end

	local grass0 = lk.topCol
	local dirtA = lk.dirt
	table.clear(cornerLedges)
	table.clear(cornerGroves)
	for _, side in ipairs({ -1, 1 }) do
		-- tunnel wall top: starts behind the skull gate's pillars (z -2..-8)
		table.insert(cornerLedges, { side = side, za = TZ - 9, zb = CZ, x0 = side * LH, x1 = side * (LH + STEP_OFF[2]), top = S1_TOP, tier = 1 })
		for k, t in ipairs(TRENCH_TIERS) do
			-- tier 1 starts behind the tunnel strip; higher tiers start at their lane-wall offset
			local a0 = if k == 1 then S1_IN else t.off
			local cz = cuts(r, EDGE_X - LH, a0, if k == 1 then 50 else 36, if k == 1 then 90 else 70)
			-- cuts() runs a -> b descending: segments from the outer end inward; flip so i = 1 is at the lane
			local segs = {}
			for i = #cz, 2, -1 do
				table.insert(segs, { cz[i], cz[i - 1] })
			end
			for i, sg in ipairs(segs) do
				local da, db = sg[1], sg[2] -- distance from the lane edge (|x| - LH)
				local zoff = if k == 1 or i == 1 then t.off else t.off + jit(r, if k == 2 then 1.5 else 4)
				local top = if k == 1 or i == 1 then t.top else t.top + r:NextInteger(if k == 2 then -1 else -3, if k == 2 then 1 else 4)
				-- coplanar-safe with the lane's own step tops at the CZ seam
				if k > 1 and i > 1 then
					top += 0.25
				end
				local zFace = TZ - zoff
				local dirt = tierDirt(dirtA, k - 1)
				local grass = tierGrass(grass0, k - 1) -- v13: value step per tier (was shade -0.04 from tier 5)
				local bottom = if k == 1 then -1 elseif k == 2 then -1 else UP_BOT
				local xa, xb = side * (LH + da), side * (LH + db)
				if k == 2 and i == 1 then
					-- over the tunnel strip the step must not reach down into the tunnels
					local xs = side * (LH + S1_IN)
					block(f, xa, xs, zFace, CZ, top, dirt, grass, "z+", UP_BOT)
					xa = xs
				end
				block(f, xa, xb, zFace, CZ, top, dirt, grass, if k == 1 then nil else "z+", bottom)
				local x0, x1 = math.min(da, db), math.max(da, db)
				if k > 1 then
					dress(f, V3(side * (LH + (x0 + x1) / 2), 0, zFace), V3(0, 0, 1), -(x1 - x0) / 2, (x1 - x0) / 2, TRENCH_TIERS[k - 1].top - 0.5,
						top - TOP_T, r, dirt, grass, { rocks = 1, roots = 0.3, curtain = 0.8 })
				end
				if i == 1 and k > 1 then
					-- the short end that looks into the lane
					dress(f, V3(side * (LH + da), 0, (zFace + CZ) / 2), V3(-side, 0, 0), (CZ - zFace) / 2, (zFace - CZ) / 2,
						(if k == 2 then S1_TOP else TRENCH_TIERS[k - 1].top) - 0.5, top - TOP_T, r, dirt, grass, { rocks = 0.8, roots = 0.3 })
				end
				if i == 1 and k > 1 then
					local nx = if k < #TRENCH_TIERS then TRENCH_TIERS[k + 1].off else t.off + 40
					table.insert(cornerLedges, { side = side, za = zFace, zb = CZ, x0 = side * (LH + t.off), x1 = side * (LH + nx), top = top, tier = k })
				end
				-- groves on the tier tops (tier 1 = the boards' ground right of the lane: only at its far end)
				local nextOff = if k < #TRENCH_TIERS then TRENCH_TIERS[k + 1].off else t.off + 40
				local depth = nextOff - t.off
				local p = if k == 1 then 0 elseif k == 2 then 0.5 else 1
				if r:NextNumber() < p and x1 - x0 > 16 then
					local function plant(f: Instance)
						local pos = V3(side * (LH + rnd(r, x0 + 9, x1 - 9)), top, zFace - depth * rnd(r, 0.42, 0.6))
						local cf = CFrame.lookAt(pos, pos + V3(0, 0, 1))
						if k == 2 then
							Art.Tree(f, cf, r, rnd(r, 0.6, 0.8), pick(r, { "oak", "birch" }))
							Art.Bush(f, cf * CN(5, 0, 0), r, 0.8)
						else
							Art.Grove(f, cf, r, rnd(r, 0.95, 1.35) + 0.08 * k, if k == 3 then 13 else 20, depth * 0.35, r:NextInteger(2, 3), k == 5)
							if x1 - x0 > 44 then
								local q = V3(side * (LH + (if pos.X * side - LH > (x0 + x1) / 2 then x0 + 9 else x1 - 9)), top, zFace - depth * rnd(r, 0.3, 0.7))
								Art.Grove(f, CFrame.lookAt(q, q + V3(0, 0, 1)), r, rnd(r, 0.8, 1.2), 9, depth * 0.3, r:NextInteger(1, 2), k == 5)
							end
						end
					end
					if i == 1 then
						table.insert(cornerGroves, plant) -- lane side: zone 1 decides
					else
						plant(f)
					end
				end
			end
		end
		-- dirt cap on the tunnel strip's outer side where it stands above trench tier 1 (z TZ .. tier 2 face):
		-- hides the dark tunnel strips from the trench
		do
			local zb = TZ - TRENCH_TIERS[2].off - 0.5
			block(f, side * (LH + S1_IN), side * (LH + S1_IN + 5), TZ, zb, S1_TOP, dirtA, grass0, nil, RIM) -- no lip: stays at z <= 0
		end
		-- v8 corner filler: x from just inside the lane highlands' outer end (|x| = LH + HL_OUT) to EDGE_X, z from
		-- the corner tiers' back (CZ) down past where the lane mountain ring moves in to |x| = 310: closes the
		-- open slot between highlands, corner tiers, side cliff band and the mountain ring (top 67.75: never
		-- coplanar with the integer / +0.25 / +0.5 tops around it)
		-- v9d: with a narrow plot row (EDGE_X < the highlands' outer end) the filler still spans the highlands' outer
		-- end out to past the lane mountain ring's inner edge (it hides under the side cliff band's high tiers)
		block(f, side * (LH + HL_OUT - 10), side * math.max(EDGE_X, LH + HL_OUT + 30), CZ + 1, CZ - 180, 67.75, dirtA, Build.shade(grass0, -0.1), nil, UP_BOT)
	end
	f.Parent = root
end

----------------------------------------------------------------------------
-- far end of the lane: stepped voxel wall + highland tiers across, in the last biome's colours
----------------------------------------------------------------------------
local function buildValleyEnd(root: Instance)
	local nB = #Config.Biomes
	local lk = look(nB)
	local far = Config.LaneEndZ()
	local r = Random.new(5151)
	local f = Instance.new("Folder")
	f.Name = "ValleyEnd"
	local hw = LH + STEP_OUT
	for k = 1, #STEP_TOP do
		block(f, -hw, hw, far - STEP_OFF[k], far - STEP_OUT, STEP_TOP[k] - 0.06, lk.dirt, lk.topCol, if k > 1 then "z+" else nil)
	end
	local hx = LH + HL_OUT
	for j, t in ipairs(HL) do
		local top = math.floor((t.top[1] + t.top[2]) / 2 + 0.5)
		block(f, -hx, hx, far - t.off[1], far - HL_OUT, top, lk.dirt, Build.shade(lk.topCol, -0.04 * j), "z+")
	end
	for k = 1, #STEP_TOP do
		dress(f, V3(0, 0, far - STEP_OFF[k]), V3(0, 0, 1), -hw, hw, (if k == 1 then 0 else STEP_TOP[k - 1]), STEP_TOP[k] - TOP_T, r, lk.dirt, lk.topCol, {})
	end
	local big = Extra.Props[lk.key] or Extra.Props.tree
	local ctx = { lights = 2, palette = lk.biome.palette }
	for k = 2, 3 do
		for _ = 1, 2 do
			local pos = V3(rnd(r, -hw + 8, hw - 8), STEP_TOP[k], far - STEP_OFF[k] - 4)
			pcall(big, f, CFrame.lookAt(pos, pos + V3(0, 0, 1)), r, rnd(r, 0.7, 0.9), ctx)
		end
	end
	for j, t in ipairs(HL) do
		for _ = 1, 2 do
			local pos = V3(rnd(r, -hx + 30, hx - 30), math.floor((t.top[1] + t.top[2]) / 2 + 0.5), far - t.off[2] - rnd(r, 6, 14))
			if j == 3 then
				pos = V3(pos.X, pos.Y, far - rnd(r, 100, 200))
			end
			pcall(big, f, CFrame.lookAt(pos, pos + V3(0, 0, 1)), r, rnd(r, 1.2, 1.6), ctx)
		end
	end
	for _ = 1, 6 do
		local st = P(f, V3(1.6, 1.6, 1.6), CN(jit(r, 36), rnd(r, 26, 52), far - rnd(r, 4, 30)) * ANG(0.5, r:NextNumber() * 3, 0.4),
			pick(r, { "ffffff", "fff3a0", "c9a6ff" }), M.Neon, NS)
		-- v13 WP1: the floating end-of-lane stars turn and bob (client Ambience)
		Extra.Tag(st, "AmbSpin", { AmbPivot = st.Position, AmbAxis = V3(0, 1, 0), AmbSpeed = 30 })
	end
	f.Parent = root
end

-- ONE shared lane for the whole server (world coords) + the front trench. Yields between biomes.
function Decor.BuildValley(parent: Instance)
	local okT, errT = pcall(buildTrench, parent)
	if not okT then
		warn("[Decor] trench build error", errT)
	end
	task.wait()
	for b = 1, #Config.Biomes do
		local ok, err = pcall(buildValleyBiome, parent, b)
		if not ok then
			warn("[Decor] valley biome build error", b, err)
		end
		task.wait()
	end
	local ok, err = pcall(buildValleyEnd, parent)
	if not ok then
		warn("[Decor] valley end build error", err)
	end
end

----------------------------------------------------------------------------
-- WORLD: cliff bands behind / beside the plot row, ring of voxel mountains, hidden ground
----------------------------------------------------------------------------
local CLIFF_DIRT = Color3.fromHex(Art.Rock.mid)
local CLIFF_DIRT2 = Color3.fromHex("74503c")
local CLIFF_GRASS = Color3.fromHex(Art.Grass.mid)
-- tiers relative to the band foot line: inner offset range, top range (tier 1 rises above WORLD-PLOT's back
-- cliff (58) / plateau side ends (50))
local CLIFF = {
	{ off = { 0, 0 }, top = { 64, 66 } },
	{ off = { 16, 24 }, top = { 80, 88 } },
	{ off = { 50, 64 }, top = { 102, 114 } },
	{ off = { 120, 150 }, top = { 124, 140 } },
}
local CLIFF_OUT = 300 -- bands reach z = 450 behind the row / |x| = 724 beside it

-- one terraced cliff band. axis "x": foot line at |x| = foot on `side`, running along z from a to b.
-- axis "z": foot line at z = foot (cliff rises toward +z), running along x from a to b.
local function cliffBand(par: Instance, r: Random, axis: string, side: number, foot: number, a: number, b: number, dTop: number)
	for k, t in ipairs(CLIFF) do
		local cz = cuts(r, math.max(a, b), math.min(a, b), 50, 90)
		for i = 1, #cz - 1 do
			local off = rnd(r, t.off[1], t.off[2])
			local top = math.floor(rnd(r, t.top[1], t.top[2]) + 0.5) + dTop
			local dirt = tierDirt(CLIFF_DIRT, k + 2) -- v13: the bands rise behind PlotService's 3 back tiers
			local grass = tierGrass(CLIFF_GRASS, k + 2)
			if axis == "x" then
				block(par, side * (foot + off), side * (foot + CLIFF_OUT), cz[i], cz[i + 1], top, dirt, grass,
					if off < 0.5 then nil elseif side > 0 then "x-" else "x+")
			else
				block(par, cz[i], cz[i + 1], foot + off, foot + CLIFF_OUT, top, dirt, grass, if off < 0.5 then nil else "z-")
			end
			local L = cz[i] - cz[i + 1]
			local hiA, loA = math.max(cz[i], cz[i + 1]), math.min(cz[i], cz[i + 1])
			-- only the two lowest bands are ever seen as faces; every band carries a tree line (bigger, simpler further back)
			local mid = (cz[i] + cz[i + 1]) / 2
			local p = if axis == "x" then V3(side * (foot + off), 0, mid) else V3(mid, 0, foot + off)
			local inward = if axis == "x" then V3(-side, 0, 0) else V3(0, 0, -1)
			if k <= 3 then
				dress(par, p, inward, -L / 2, L / 2, (if k == 1 then 50 else CLIFF[k - 1].top[1]), top - TOP_T, r, dirt, grass, { rocks = 0.5, foot = false, curtain = 0.6 })
			end
			local span = (if k < #CLIFF then CLIFF[k + 1].off[1] else CLIFF_OUT) - off
			local along = loA + rnd(r, 4, 14)
			while along < hiA - 4 do
				local s = if k == 1 then rnd(r, 1.1, 1.5) elseif k == 2 then rnd(r, 1.5, 2.1) else rnd(r, 2.1, 3)
				local d = math.clamp(rnd(r, 0.25, 0.6) * math.min(span, 40), 5, math.max(5, span - 4))
				local pos = p + inward * -d + (if axis == "x" then V3(0, top, along - mid) else V3(along - mid, top, 0))
				Art.FarTree(par, CN(pos), r, s, r:NextNumber() < 0.4)
				-- clumps with gaps
				along += (if r:NextNumber() < 0.6 then rnd(r, 7, 11) else rnd(r, 18, 34)) * s
			end
		end
	end
end

-- voxel mountain: 3 shrinking studded blocks + grass/snow cap
local HAZE = Color3.fromHex("6f9a9c") -- far hills lean toward this cool blue-green
local function mountain(par: Instance, r: Random, cx: number, cz: number, w: number, d: number, h: number, col: Color3, cap: Color3, nTier: number?)
	-- v18: every third one is a tall peak that stands clear of the tree line
	if not nTier and r:NextNumber() < 0.34 then
		h *= rnd(r, 1.55, 1.95)
	end
	col, cap = col:Lerp(HAZE, 0.22), cap:Lerp(HAZE, 0.3)
	local y = -1
	local sw, sd = w, d
	local hs = if nTier == 2 then { h * 0.6, h * 0.4 } else { h * 0.5, h * 0.3, h * 0.2 }
	for k = 1, #hs do
		local hh = hs[k]
		local ox, oz = if k == 1 then 0 else jit(r, sw * 0.12), if k == 1 then 0 else jit(r, sd * 0.12)
		P(par, V3(sw, hh, sd), CN(cx + ox, y + hh / 2, cz + oz), Build.shade(col, 0.06 * (k - 1)), M.Plastic, ST)
		P(par, V3(sw + 0.4, 2, sd + 0.4), CN(cx + ox, y + hh - 0.9, cz + oz), Build.shade(cap, -0.04 * (k - 1)), M.Plastic, ST)
		y += hh
		sw *= rnd(r, 0.6, 0.72)
		sd *= rnd(r, 0.6, 0.72)
	end
end

function Decor.BuildWorld(parent: Instance)
	local root = Instance.new("Folder")
	root.Name = "World"
	root.Parent = parent
	local r = Random.new(4242)
	local endZ = Config.LaneEndZ()

	-- hidden big ground (top Y = -1.2, below every floor / terrace body)
	local g = Instance.new("Folder")
	g.Name = "Ground"
	-- (2000-stud tiles, the Roblox part size limit): x -5000..5000, z -7000..5000
	for ix = -2, 2 do
		for iz = -3, 2 do
			P(g, V3(2000, 4, 2000), CN(ix * 2000, -3.2, iz * 2000 + 0), Art.Grass.deep, M.Plastic, { collide = true, name = "Ground", studs = "all" })
		end
	end
	g.Parent = root
	task.wait()

	-- terraced cliff bands: behind the plot row (foot z = ROW_BACK) and beside it (foot |x| = ROW_SIDE, from
	-- behind the row down past the trench corner zone)
	local cl = Instance.new("Folder")
	cl.Name = "Cliffs"
	local backHalf = ROW_SIDE + CLIFF_OUT
	cliffBand(cl, r, "z", 1, ROW_BACK, backHalf, -backHalf, 0)
	task.wait()
	for _, side in ipairs({ -1, 1 }) do
		cliffBand(cl, r, "x", side, ROW_SIDE, ROW_BACK + 10, CZ - 30, 0.5)
	end
	cl.Parent = root
	task.wait()

	-- ring of voxel mountains around everything
	local mt = Instance.new("Folder")
	mt.Name = "Mountains"
	local laneRing = LH + HL_OUT - 20 -- 310: inner edge along the lane (overlaps the highlands)
	local rowRing = ROW_SIDE + CLIFF_OUT - 40 -- beside the plot row / trench (behind the side cliff bands)
	local backZ = ROW_BACK + CLIFF_OUT - 40
	local endRing = endZ - HL_OUT + 20
	for _, side in ipairs({ -1, 1 }) do
		-- beside the row + trench corner
		local z = backZ + 60
		while z > CZ - 40 do
			local d = rnd(r, 120, 190)
			local w = rnd(r, 130, 200)
			local h = rnd(r, 110, 160)
			mountain(mt, r, side * (rowRing + w / 2 + rnd(r, 0, 8)), z - d / 2, w, d, h, CLIFF_DIRT2, CLIFF_GRASS)
			z -= d * rnd(r, 0.7, 0.9)
		end
		-- along the lane (starts inside the corner zone so there is no hole at |x| 330..424 around z = CZ)
		z = CZ + 40
		while z > endRing - 160 do
			local d = rnd(r, 120, 190)
			local w = rnd(r, 130, 200)
			local h = rnd(r, 95, 150)
			local zc = z - d / 2
			local bl = look(Config.BiomeAt(math.clamp(zc, endZ + 1, LANE0 - 1)) or 1)
			local col = Build.shade(bl.dirt, -0.06)
			local cap = Build.shade(bl.topCol, -0.08)
			local inner = if zc > CZ - 60 then laneRing + 40 else laneRing
			mountain(mt, r, side * (inner + w / 2 + rnd(r, 0, 8)), zc, w, d, h, col, cap)
			if r:NextNumber() < 0.4 then
				Art.FarTree(mt, CN(side * (inner + rnd(r, 10, 30)), h * 0.5 - 1, zc + jit(r, d * 0.3)), r, rnd(r, 2, 2.8), r:NextNumber() < 0.5, Art.Tones(bl.topCol))
			end
			z -= d * rnd(r, 0.7, 0.9)
		end
	end
	task.wait()
	-- behind the row's back cliff bands
	local x = -rowRing - 200
	while x < rowRing + 200 do
		local w = rnd(r, 130, 200)
		local h = rnd(r, 120, 170)
		local d = rnd(r, 130, 180)
		mountain(mt, r, x + w / 2, backZ + d / 2 - rnd(r, 0, 15), w, d, h, CLIFF_DIRT2, CLIFF_GRASS)
		x += w * rnd(r, 0.7, 0.9)
	end
	-- past the lane end
	local lastLk = look(#Config.Biomes)
	x = -laneRing - 200
	while x < laneRing + 200 do
		local w = rnd(r, 130, 200)
		local h = rnd(r, 110, 170)
		local col = pick(r, { Color3.fromHex("3b2a5c"), Color3.fromHex("2f2150"), Build.shade(lastLk.dirt, -0.05) })
		local d = rnd(r, 130, 180)
		mountain(mt, r, x + w / 2, endRing - d / 2 + rnd(r, 0, 15), w, d, h, col, Build.shade(lastLk.topCol, -0.1))
		x += w * rnd(r, 0.7, 0.9)
	end
	mt.Parent = root
	task.wait()

	-- OUTER FILL: a grid of big voxel mountains out to the horizon in every direction (no flat void from any
	-- view), skipping the core (row + its cliff bands / inner ring, lane + its highlands / inner ring)
	local fill = Instance.new("Folder")
	fill.Name = "OuterHills"
	local CELL = 340
	local zTop, zBot = backZ + 1150, endRing - 1000
	local NCOL = 5 -- columns at |x| = 40 + CELL * j (j = 0..NCOL) on both sides
	local fz = zTop
	while fz > zBot do
		for j = -NCOL, NCOL do
			local fx = (if j < 0 then -1 else 1) * (40 + CELL * math.abs(j))
			local cxp, czp = fx + jit(r, 60), fz + jit(r, 60)
			local ax = math.abs(cxp)
			local inRow = czp > CZ - 60 and czp < backZ + 200 and ax < rowRing + 220
			local inLane = czp <= CZ - 60 and czp > endRing - 200 and ax < laneRing + 200
			if not inRow and not inLane then
				-- further out -> taller (the outermost ones close the horizon)
				local dx = math.max(0, ax - (if czp > CZ then rowRing else laneRing))
				local dzOut = math.max(0, czp - backZ, endRing - czp)
				local far01 = math.clamp(math.max(dx, dzOut) / 900, 0, 1)
				local w, d = rnd(r, 320, 420), rnd(r, 320, 420)
				local h = rnd(r, 140, 200) + far01 * rnd(r, 80, 160)
				local col, cap
				if czp < CZ - 60 and czp > endZ then
					local bl = look(Config.BiomeAt(math.clamp(czp, endZ + 1, LANE0 - 1)) or 1)
					col, cap = Build.shade(bl.dirt, -0.1), Build.shade(bl.topCol, -0.12)
				elseif czp <= endZ then
					col, cap = pick(r, { Color3.fromHex("3b2a5c"), Color3.fromHex("2f2150") }), Build.shade(lastLk.topCol, -0.12)
				else
					col, cap = pick(r, { CLIFF_DIRT, CLIFF_DIRT2 }), Build.shade(CLIFF_GRASS, -0.05)
				end
				mountain(fill, r, cxp, czp, w, d, h, col, cap, if far01 > 0.45 then 2 else 3)
			end
		end
		fz -= CELL
	end
	fill.Parent = root
end

return Decor
