-- Snipe for Monsters :: voxel prop library + per-biome lane themes (v3, "Snipe For Animals" look).
-- Everything is built from plain studded Plastic blocks (no spheres / cylinders): block trees with brown
-- trunks and stepped block canopies, palms, pink mushroom trees, candy canes, coral, crystals, rocks, little
-- white fence bits, grass tufts ...
-- Prop signature: (parent, cf, rng, scale, ctx). cf = ground point, local -Z faces the lane.
-- ctx.lights = PointLight budget (optional).
local Build = require(script.Parent.Build)

local M = Enum.Material
local STUDS = Enum.SurfaceType.Studs
-- v8 LEGO look: every prop part that asks for studs is Plastic with Studs on ALL six faces (canopy / rock
-- undersides included); set here so Build.part's own studs handling can never leave a smooth face.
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
local HALF_PI = math.pi / 2

local Extra = { Props = {}, Small = {}, Lights = {}, Themes = {}, Curb = {} }

-- v13 WP1 (living world): CollectionService tags + a few attributes on existing prop parts. The CLIENT animates
-- them (Client/Ambience.luau: sway / bob / spin / pulse / flicker / bounce near the camera); nothing moves here.
-- Tags: AmbSway (AmbPivot, AmbAmp deg, AmbFreq Hz), AmbBob (AmbPivot, AmbAmp studs, AmbFreq), AmbSpin (AmbPivot,
-- AmbAxis, AmbSpeed deg/s), AmbPulse (AmbColor, AmbFreq), AmbFlicker, AmbBounce (AmbBase = ground pivot),
-- AmbTree (canopy part: bird perch / falling leaves). Parts sharing a pivot move as one rigid group.
local CS: any = nil
pcall(function()
	CS = game:GetService("CollectionService")
end)
function Extra.Tag(p: any, tag: string, attrs: { [string]: any }?): any
	if typeof(p) ~= "Instance" then
		return p
	end
	-- attributes first: a client's "tag added" signal must already see them
	if attrs then
		for k, v in pairs(attrs) do
			pcall(p.SetAttribute, p, k, v)
		end
	end
	if CS then
		pcall(CS.AddTag, CS, p, tag)
	end
	return p
end
local Tag = Extra.Tag
-- tag every part of a list with the same tag / attrs
local function tagAll(list: { any }, tag: string, attrs: { [string]: any }?)
	for _, p in ipairs(list) do
		Tag(p, tag, attrs)
	end
end
local Props, Small = Extra.Props, Extra.Small

local ST = { studs = "all" } -- big studded block
local SS = { studs = "all", shadow = false } -- small studded block (no shadow)
local NS = { shadow = false }

local function pick(r: Random, t: { any }): any
	return t[r:NextInteger(1, #t)]
end
local function jit(r: Random, a: number): number
	return (r:NextNumber() * 2 - 1) * a
end
local function rnd(r: Random, a: number, b: number): number
	return a + r:NextNumber() * (b - a)
end
-- voxel props stay on the stud grid: yaw in 90 degree steps
local function yaw(r: Random): CFrame
	return ANG(0, r:NextInteger(0, 3) * HALF_PI, 0)
end
local function B(par: Instance, size: Vector3, cf: CFrame, col: any, opts: any?): BasePart
	return P(par, size, cf, col, M.Plastic, opts or ST)
end
local function shade(c: any, a: number): Color3
	return Build.shade(c, a)
end
local function light(part: Instance, ctx: any, color: any, range: number?, brightness: number?)
	if ctx and ctx.lights and ctx.lights > 0 then
		ctx.lights -= 1
		Build.make("PointLight", { Color = Build.color(color), Range = range or 14, Brightness = brightness or 1.2, Shadows = false }, part)
	end
end

----------------------------------------------------------------------------
-- Voxel builders
----------------------------------------------------------------------------
local V = {}
Extra.Voxel = V

-- block tree: brown trunk + 2 stacked studded canopy blocks (+ optional side branch with its own leaf block)
function V.tree(par, cf, r, s, leafA: any, leafB: any, trunk: any)
	cf = cf * yaw(r)
	local h = rnd(r, 4.5, 6.5) * s
	B(par, V3(1.8 * s, h, 1.8 * s), cf * CN(0, h / 2, 0), trunk or "9a5f33")
	local w = rnd(r, 7, 9) * s
	local c1 = cf * CN(jit(r, 0.6) * s, h + 1.2 * s, jit(r, 0.6) * s)
	local k1 = B(par, V3(w, 2.6 * s, w * rnd(r, 0.75, 0.95)), c1, leafB)
	local k2 = B(par, V3(w * 0.62, 2.2 * s, w * 0.56), c1 * CN(jit(r, 1) * s, 2.4 * s, jit(r, 0.8) * s), leafA)
	local sway = { AmbPivot = (cf * CN(0, h, 0)).Position }
	tagAll({ k1, k2 }, "AmbSway", sway)
	Tag(k1, "AmbTree")
	if r:NextNumber() < 0.35 then
		local bx = if r:NextNumber() < 0.5 then -1 else 1
		Tag(B(par, V3(3.4 * s, 2 * s, 3 * s), cf * CN(bx * 3.4 * s, h * 0.62, 0), leafA, SS), "AmbSway", sway)
	end
end

-- palm: 2 leaning trunk blocks + crossed leaf slabs + dark crown block
function V.palm(par, cf, r, s, leaf: any, trunk: any)
	cf = cf * yaw(r)
	local lean = rnd(r, 0.5, 1.1) * s
	trunk = trunk or "a86c3a"
	B(par, V3(1.4 * s, 4.2 * s, 1.4 * s), cf * CN(0, 2.1 * s, 0), trunk)
	B(par, V3(1.3 * s, 4.2 * s, 1.3 * s), cf * CN(lean, 6.2 * s, 0), shade(trunk, 0.12))
	local top = cf * CN(lean * 1.5, 8.6 * s, 0)
	local sway = { AmbPivot = (cf * CN(lean, 8.3 * s, 0)).Position, AmbAmp = 3 }
	local crown = B(par, V3(2.6 * s, 1.2 * s, 2.6 * s), top * CN(0, 0.8 * s, 0), shade(leaf, 0.1), SS)
	tagAll({ B(par, V3(9 * s, 0.8 * s, 2 * s), top, leaf, SS), B(par, V3(2 * s, 0.8 * s, 9 * s), top, shade(leaf, -0.08), SS), crown }, "AmbSway", sway)
	Tag(crown, "AmbTree")
end

-- mushroom tree: cream stem, wide cap, smaller cap top, one white spot block
function V.shroom(par, cf, r, s, cap: any, stem: any)
	cf = cf * yaw(r)
	local h = rnd(r, 4, 6.5) * s
	local stemP = B(par, V3(1.8 * s, h, 1.8 * s), cf * CN(0, h / 2, 0), stem or "f6ecd8")
	local w = rnd(r, 7, 9) * s
	local c = cf * CN(0, h + 1 * s, 0)
	local caps = {
		B(par, V3(w, 2 * s, w), c, cap),
		B(par, V3(w * 0.6, 1.4 * s, w * 0.6), c * CN(0, 1.7 * s, 0), shade(cap, 0.08)),
		B(par, V3(1.4 * s, 1.4 * s, 1.4 * s), c * CN(w * 0.32, 1 * s, -w * 0.2), "ffffff", SS),
	}
	-- caps bob 0.15 studs (Mushroom Woods), the whole shroom squashes when a player / bullet comes near
	tagAll(caps, "AmbBob", { AmbPivot = c.Position, AmbAmp = 0.15 * s, AmbFreq = 0.45 })
	tagAll(caps, "AmbBounce", { AmbBase = cf.Position })
	Tag(stemP, "AmbBounce", { AmbBase = cf.Position })
	Tag(caps[1], "AmbTree")
end

-- snowy pine: trunk + 3 shrinking tiers + snow cap
function V.pine(par, cf, r, s, green: any)
	cf = cf * yaw(r)
	green = green or "2f8a4e"
	B(par, V3(1.4 * s, 2.2 * s, 1.4 * s), cf * CN(0, 1.1 * s, 0), "7a4e2c")
	local y = 2.2 * s
	local sway = { AmbPivot = (cf * CN(0, 2.2 * s, 0)).Position, AmbAmp = 1 }
	for k, w in ipairs({ 7, 5, 3 }) do
		local t = Tag(B(par, V3(w * s, 2.2 * s, w * s), cf * CN(0, y + 1.1 * s, 0), if k == 2 then shade(green, 0.08) else green), "AmbSway", sway)
		if k == 1 then
			Tag(t, "AmbTree")
		end
		y += 2.2 * s
	end
	Tag(B(par, V3(2 * s, 1 * s, 2 * s), cf * CN(0, y + 0.5 * s, 0), "ffffff", SS), "AmbSway", sway)
end

-- candy cane: red/white stacked blocks + hook
function V.cane(par, cf, r, s, red: any)
	cf = cf * yaw(r)
	red = red or "ff2a3a"
	for k = 1, 3 do
		B(par, V3(1.6 * s, 2.4 * s, 1.6 * s), cf * CN(0, (k - 0.5) * 2.4 * s, 0), if k % 2 == 1 then red else "ffffff")
	end
	local top = 7.2 * s
	B(par, V3(3.2 * s, 1.6 * s, 1.6 * s), cf * CN(0.8 * s, top + 0.8 * s, 0), "ffffff")
	B(par, V3(1.6 * s, 2 * s, 1.6 * s), cf * CN(2.4 * s, top - 0.2 * s, 0), red, SS)
end

-- lollipop: stick + square head + centre swirl block
function V.lolly(par, cf, r, s, col: any)
	cf = cf * yaw(r)
	B(par, V3(0.8 * s, 6 * s, 0.8 * s), cf * CN(0, 3 * s, 0), "ffffff", SS)
	local head = cf * CN(0, 7.6 * s, 0)
	-- the lollipop head turns slowly about its stick-facing axis (Candy Canyon, 20 deg/s)
	local spin = { AmbPivot = head.Position, AmbAxis = head.LookVector, AmbSpeed = 20 }
	Tag(B(par, V3(4.4 * s, 4.4 * s, 1.2 * s), head, col), "AmbSpin", spin)
	Tag(B(par, V3(2.2 * s, 2.2 * s, 1.4 * s), head, "ffffff", SS), "AmbSpin", spin)
end

-- coral: 3 upright blocks of different heights + a side branch
function V.coral(par, cf, r, s, col: any)
	cf = cf * yaw(r)
	local h1, h2, h3 = rnd(r, 4, 6.5) * s, rnd(r, 2.5, 4) * s, rnd(r, 3, 5) * s
	local main = B(par, V3(1.4 * s, h1, 1.4 * s), cf * CN(0, h1 / 2, 0), col)
	Tag(main, "SFMAudioSpot", { SFMSound = "spot_water" }) -- WP2 audio: water lapping by the reef
	tagAll({
		main,
		B(par, V3(1.2 * s, h2, 1.2 * s), cf * CN(1.8 * s, h2 / 2, 0.6 * s), shade(col, 0.1), SS),
		B(par, V3(1.2 * s, h3, 1.2 * s), cf * CN(-1.6 * s, h3 / 2, -0.8 * s), shade(col, -0.08), SS),
		B(par, V3(3.2 * s, 1 * s, 1 * s), cf * CN(0.9 * s, h1 * 0.7, 0), col, SS),
	}, "AmbSway", { AmbPivot = cf.Position, AmbAmp = 2, AmbFreq = 0.2 })
end

-- kelp: 3 staggered tall thin blocks
function V.kelp(par, cf, r, s, col: any)
	cf = cf * yaw(r)
	local y = 0
	local sway = { AmbPivot = cf.Position, AmbAmp = 5, AmbFreq = 0.15 }
	for k = 1, 3 do
		local h = rnd(r, 3, 4.5) * s
		Tag(B(par, V3(1.2 * s, h, 1.2 * s), cf * CN(if k % 2 == 0 then 0.6 * s else 0, y + h / 2, 0), if k % 2 == 0 then shade(col, 0.12) else col, SS), "AmbSway", sway)
		y += h
	end
end

-- crystal cluster: tilted blocks, the big one glowing (Neon), the others translucent studded LEGO crystals
function V.crystal(par, cf, r, s, col: any, ctx: any)
	cf = cf * yaw(r)
	for k = 1, 3 do
		local h = (if k == 1 then rnd(r, 6, 9) else rnd(r, 3, 5)) * s
		local w = (if k == 1 then 2.2 else 1.6) * s
		local p = P(par, V3(w, h, w), cf * CN(if k == 1 then 0 else (k == 2 and 1.8 or -1.6) * s, h * 0.42, jit(r, 1) * s)
			* ANG(0, 0, if k == 1 then 0 else (k == 2 and -0.35 or 0.35)), col, if k == 1 then M.Neon else M.Plastic,
			if k == 1 then { shadow = false } else { shadow = false, transparency = 0.2, studs = "all" })
		if k == 1 then
			light(p, ctx, col, 16, 1.4)
			-- glowing core pulses toward white (Crystal Caverns, 0.25 Hz)
			Tag(p, "AmbPulse", { AmbColor = Build.color(col):Lerp(Color3.new(1, 1, 1), 0.55), AmbFreq = 0.25 })
		end
	end
end

function V.bush(par, cf, r, s, col: any)
	cf = cf * yaw(r)
	local parts = {
		B(par, V3(4 * s, 2.4 * s, 3 * s), cf * CN(0, 1.2 * s, 0), col),
		B(par, V3(2.4 * s, 1.6 * s, 2.4 * s), cf * CN(1.4 * s, 2.8 * s, 0.2 * s), shade(col, 0.1), SS),
	}
	tagAll(parts, "AmbSway", { AmbPivot = cf.Position, AmbAmp = 1.2, AmbFreq = 0.35 })
	tagAll(parts, "AmbBounce", { AmbBase = cf.Position })
end

function V.rock(par, cf, r, s, col: any)
	cf = cf * yaw(r)
	B(par, V3(rnd(r, 2.4, 3.4) * s, rnd(r, 1.6, 2.4) * s, rnd(r, 2.2, 3) * s), cf * CN(0, 1 * s, 0), col, SS)
	if r:NextNumber() < 0.5 then
		B(par, V3(1.6 * s, 1.2 * s, 1.6 * s), cf * CN(1.9 * s, 0.6 * s, 0.8 * s), shade(col, 0.1), SS)
	end
end

-- little white fence piece: 2 posts + 2 rails
function V.fence(par, cf, r, s, col: any)
	cf = cf * yaw(r)
	col = col or "ffffff"
	B(par, V3(0.8 * s, 3 * s, 0.8 * s), cf * CN(-2.4 * s, 1.5 * s, 0), col, SS)
	B(par, V3(0.8 * s, 3 * s, 0.8 * s), cf * CN(2.4 * s, 1.5 * s, 0), col, SS)
	B(par, V3(5.6 * s, 0.6 * s, 0.4 * s), cf * CN(0, 2.2 * s, 0), col, SS)
	B(par, V3(5.6 * s, 0.6 * s, 0.4 * s), cf * CN(0, 1.1 * s, 0), col, SS)
end

function V.tuft(par, cf, r, s, col: any)
	cf = cf * yaw(r)
	local parts = {
		B(par, V3(1.6 * s, 1 * s, 1.2 * s), cf * CN(0, 0.5 * s, 0), col, SS),
		B(par, V3(0.8 * s, 1.6 * s, 0.8 * s), cf * CN(0.6 * s, 0.8 * s, 0.4 * s), shade(col, 0.12), SS),
	}
	tagAll(parts, "AmbSway", { AmbPivot = cf.Position, AmbAmp = 3, AmbFreq = 0.5 })
	tagAll(parts, "AmbBounce", { AmbBase = cf.Position })
end

-- single studded block (hay bale, ice block, gift ...)
function V.cube(par, cf, r, s, col: any, size: number?)
	cf = cf * yaw(r)
	local w = (size or rnd(r, 2, 3)) * s
	B(par, V3(w, w, w), cf * CN(0, w / 2, 0), col, SS)
end

function V.dead(par, cf, r, s, col: any)
	cf = cf * yaw(r)
	local h = rnd(r, 6, 8) * s
	B(par, V3(1.6 * s, h, 1.6 * s), cf * CN(0, h / 2, 0), col)
	B(par, V3(3 * s, 1 * s, 1 * s), cf * CN(1.6 * s, h * 0.65, 0), col, SS)
	B(par, V3(1 * s, 2.2 * s, 1 * s), cf * CN(2.6 * s, h * 0.65 + 1.4 * s, 0), col, SS)
	B(par, V3(1 * s, 2.6 * s, 1 * s), cf * CN(-1.3 * s, h * 0.8 + 0.6 * s, 0), col, SS)
end

function V.tomb(par, cf, r, s, col: any)
	cf = cf * yaw(r)
	B(par, V3(2.4 * s, 3 * s, 0.8 * s), cf * CN(0, 1.5 * s, 0), col, SS)
	B(par, V3(1.6 * s, 0.8 * s, 0.8 * s), cf * CN(0, 3.4 * s, 0), col, SS)
end

function V.pumpkin(par, cf, r, s)
	cf = cf * yaw(r)
	B(par, V3(2.6 * s, 2 * s, 2.6 * s), cf * CN(0, 1 * s, 0), "ff8a1f", SS)
	B(par, V3(0.6 * s, 0.8 * s, 0.6 * s), cf * CN(0, 2.4 * s, 0), "3f7a2a", SS)
end

function V.cactus(par, cf, r, s, col: any)
	cf = cf * yaw(r)
	col = col or "4aa83a"
	local h = rnd(r, 5, 7) * s
	B(par, V3(1.8 * s, h, 1.8 * s), cf * CN(0, h / 2, 0), col)
	B(par, V3(1.8 * s, 1.2 * s, 1.2 * s), cf * CN(1.6 * s, h * 0.45, 0), col, SS)
	B(par, V3(1.2 * s, 2.6 * s, 1.2 * s), cf * CN(2.4 * s, h * 0.45 + 1.4 * s, 0), shade(col, 0.08), SS)
end

function V.tent(par, cf, r, s, col: any)
	cf = cf * yaw(r)
	B(par, V3(6 * s, 3.6 * s, 6 * s), cf * CN(0, 1.8 * s, 0), col)
	B(par, V3(4.4 * s, 2 * s, 4.4 * s), cf * CN(0, 4.6 * s, 0), "ffffff")
	B(par, V3(2.4 * s, 2 * s, 2.4 * s), cf * CN(0, 6.6 * s, 0), col, SS)
end

function V.balloons(par, cf, r, s, cols: { string })
	cf = cf * yaw(r)
	B(par, V3(0.3 * s, 6 * s, 0.3 * s), cf * CN(0, 3 * s, 0), "ffffff", SS)
	-- each balloon bobs on its own (own pivot = own phase)
	for _, b in ipairs({
		B(par, V3(2 * s, 2.4 * s, 2 * s), cf * CN(0, 7 * s, 0), pick(r, cols), SS),
		B(par, V3(1.8 * s, 2.2 * s, 1.8 * s), cf * CN(1.8 * s, 6.2 * s, 0.4 * s), pick(r, cols), SS),
		B(par, V3(1.8 * s, 2.2 * s, 1.8 * s), cf * CN(-1.6 * s, 6.4 * s, -0.4 * s), pick(r, cols), SS),
	}) do
		Tag(b, "AmbBob", { AmbPivot = b.Position, AmbAmp = 0.35 * s, AmbFreq = 0.35 })
	end
end

-- volcanic spire: stacked dark blocks + glowing top
function V.spire(par, cf, r, s, ctx: any)
	cf = cf * yaw(r)
	B(par, V3(6 * s, 3 * s, 6 * s), cf * CN(0, 1.5 * s, 0), "3a2a26")
	B(par, V3(4 * s, 3 * s, 4 * s), cf * CN(0, 4.5 * s, 0), "45302a")
	B(par, V3(2.4 * s, 2 * s, 2.4 * s), cf * CN(0, 7 * s, 0), "523830", SS)
	local top = P(par, V3(1.8 * s, 0.6 * s, 1.8 * s), cf * CN(0, 8.2 * s, 0), "ff6a1a", M.Neon, NS)
	light(top, ctx, "ff7a2e", 18, 1.5)
	Tag(top, "AmbPulse", { AmbColor = Color3.fromHex("ffc12e"), AmbFreq = 0.45 })
	Tag(top, "SFMAudioSpot", { SFMSound = "spot_lava" }) -- WP2 audio: 3D lava bubbling (nearest 6 play)
end

function V.lavarock(par, cf, r, s)
	cf = cf * yaw(r)
	B(par, V3(2.6 * s, 1.6 * s, 2.2 * s), cf * CN(0, 0.8 * s, 0), "2f2523", SS)
	Tag(P(par, V3(1 * s, 0.6 * s, 1 * s), cf * CN(1.2 * s, 0.3 * s, 1 * s), "ff6a1a", M.Neon, NS), "AmbPulse",
		{ AmbColor = Color3.fromHex("ffc12e"), AmbFreq = 0.5 })
end

function V.tower(par, cf, r, s, col: any, ctx: any)
	cf = cf * yaw(r)
	local h = rnd(r, 9, 14) * s
	B(par, V3(4 * s, h, 4 * s), cf * CN(0, h / 2, 0), pick(r, { "242238", "2b2944", "1e2a3a" }))
	local stripe = P(par, V3(4.2 * s, 0.6 * s, 4.2 * s), cf * CN(0, h * 0.6, 0), col, M.Neon, NS)
	-- neon signs flicker now and then (Neon City)
	Tag(stripe, "AmbFlicker")
	Tag(P(par, V3(4.2 * s, 0.6 * s, 4.2 * s), cf * CN(0, h + 0.3 * s, 0), col, M.Neon, NS), "AmbFlicker")
	Tag(stripe, "SFMAudioSpot", { SFMSound = "spot_neon" }) -- WP2 audio: neon hum
	light(stripe, ctx, col, 16, 1.3)
end

function V.puff(par, cf, r, s)
	cf = cf * yaw(r)
	tagAll({
		B(par, V3(5 * s, 2.4 * s, 4 * s), cf * CN(0, 1.2 * s, 0), "ffffff"),
		B(par, V3(3 * s, 2 * s, 3 * s), cf * CN(1 * s, 3.2 * s, 0), "f4f8ff", SS),
		B(par, V3(2.6 * s, 1.6 * s, 2.6 * s), cf * CN(-2.4 * s, 1.6 * s, 0.6 * s), "eef4ff", SS),
	}, "AmbBob", { AmbPivot = cf.Position, AmbAmp = 0.5 * s, AmbFreq = 0.2 })
end

function V.pillar(par, cf, r, s, stone: any, cap: any)
	cf = cf * yaw(r)
	local h = rnd(r, 6, 9) * s
	B(par, V3(3 * s, 1 * s, 3 * s), cf * CN(0, 0.5 * s, 0), cap or stone, SS)
	B(par, V3(2 * s, h, 2 * s), cf * CN(0, 1 * s + h / 2, 0), stone)
	B(par, V3(3 * s, 1 * s, 3 * s), cf * CN(0, 1.5 * s + h, 0), cap or stone, SS)
end

function V.runestone(par, cf, r, s, stone: any, glow: any)
	cf = cf * yaw(r)
	local h = rnd(r, 5, 7) * s
	B(par, V3(3 * s, h, 1.4 * s), cf * CN(0, h / 2, 0), stone)
	Tag(P(par, V3(0.6 * s, h * 0.6, 1.5 * s), cf * CN(0, h * 0.5, 0), glow, M.Neon, NS), "AmbPulse",
		{ AmbColor = Color3.fromHex("3fd9a8"), AmbFreq = 0.2 })
end

function V.voidrocks(par, cf, r, s, col: any, ctx: any)
	cf = cf * yaw(r)
	-- floating void rocks drift up and down (each on its own phase)
	for _, rk in ipairs({
		B(par, V3(4 * s, 2.4 * s, 3.4 * s), cf * CN(0, rnd(r, 5, 8) * s, 0), "3b2a5c"),
		B(par, V3(2.4 * s, 1.8 * s, 2.4 * s), cf * CN(2.8 * s, rnd(r, 9, 12) * s, 1 * s), "4a3570", SS),
	}) do
		Tag(rk, "AmbBob", { AmbPivot = rk.Position, AmbAmp = 0.6 * s, AmbFreq = 0.22 })
	end
	local star = P(par, V3(1.2 * s, 1.2 * s, 1.2 * s), cf * CN(-2.2 * s, rnd(r, 3, 6) * s, -1 * s), col, M.Neon, NS)
	light(star, ctx, col, 14, 1.2)
	Tag(star, "AmbSpin", { AmbPivot = star.Position, AmbAxis = Vector3.new(0, 1, 0), AmbSpeed = 40 })
end

function V.star(par, cf, r, s, col: any)
	local st = P(par, V3(1 * s, 1 * s, 1 * s), cf * CN(0, rnd(r, 1, 3) * s, 0) * ANG(0, 0.4, 0), col, M.Neon, NS)
	Tag(st, "AmbSpin", { AmbPivot = st.Position, AmbAxis = Vector3.new(0, 1, 0), AmbSpeed = 45 })
end

function V.reeds(par, cf, r, s, col: any)
	cf = cf * yaw(r)
	for k = 1, 3 do
		local h = rnd(r, 2.5, 4.5) * s
		local rd = B(par, V3(0.5 * s, h, 0.5 * s), cf * CN((k - 2) * 0.8 * s, h / 2, jit(r, 0.6) * s), if k == 2 then "6b4226" else col, SS)
		Tag(rd, "AmbSway", { AmbPivot = (cf * CN((k - 2) * 0.8 * s, 0, 0)).Position, AmbAmp = 4, AmbFreq = 0.4 })
		Tag(rd, "AmbBounce", { AmbBase = cf.Position })
	end
end

function V.pad(par, cf, r, s, col: any)
	cf = cf * yaw(r)
	local pd = B(par, V3(3 * s, 0.4 * s, 3 * s), cf * CN(0, 0.2 * s, 0), col, SS)
	Tag(pd, "AmbBob", { AmbPivot = pd.Position, AmbAmp = 0.08, AmbFreq = 0.3 })
end

----------------------------------------------------------------------------
-- Themes: per prop key. dirt = terrace side colour, outline = cave outline, icon = banner icon,
-- big = props for terraces / lane floor, small = 1-4 part edge props.
----------------------------------------------------------------------------
local LEAF_A, LEAF_B, TRUNK = "5ee84a", "3fc42f", "9a5f33"
local function tree(la, lb, tr)
	return function(par, cf, r, s)
		V.tree(par, cf, r, s, la or LEAF_A, lb or LEAF_B, tr or TRUNK)
	end
end
local function call(fn, ...)
	local args = table.pack(...)
	return function(par, cf, r, s, ctx)
		fn(par, cf, r, s, table.unpack(args, 1, args.n))
	end
end
local function callCtx(fn, col)
	return function(par, cf, r, s, ctx)
		fn(par, cf, r, s, col, ctx)
	end
end

local T = Extra.Themes
T.tree = { -- Mossy Meadow (reference look: green tops, brown dirt, light-blue caves)
	dirt = "8a5a35", outline = "9fdcff", icon = "🌳",
	big = { tree(), tree(), tree(), call(V.bush, "4cd83a") },
	small = { call(V.fence, "ffffff"), call(V.cube, "ffd23f"), call(V.rock, "9fc3e0"), call(V.tuft, "4cd83a") },
}
T.shroom = {
	dirt = "7a4e2e", outline = "9fdcff", icon = "🍄",
	big = { call(V.shroom, "ff6fb5"), call(V.shroom, "ff4a4a"), call(V.shroom, "b45cff"), tree("4cc23a", "3a9e34") },
	small = { call(V.cube, "ff6fb5", 1.6), call(V.tuft, "3f8f3a"), call(V.rock, "8d939b") },
}
T.jungle = {
	dirt = "7a5232", outline = "9fdcff", icon = "🌴",
	big = { call(V.palm, "3fc42f"), tree("2fae44", "238a36", "7a4e2c"), call(V.bush, "2f9e44") },
	small = { call(V.tuft, "2fae44"), call(V.cube, "ffe14d", 1.6), call(V.rock, "8d939b") },
}
T.bog = {
	dirt = "5e4a32", outline = "9fdcff", icon = "🐸",
	big = { call(V.dead, "4d3b2a"), call(V.reeds, "5c8a2e"), call(V.bush, "4a6b2f"), tree("6b8f3a", "4f7a2a", "4d3b2a") },
	small = { call(V.pad, "6fbf3a"), call(V.reeds, "6b9a35"), call(V.rock, "6b6f5a") },
}
T.candy = {
	dirt = "e58bb9", outline = "ffffff", icon = "🍭",
	big = { call(V.cane, "ff2a3a"), call(V.lolly, "ff6fb5"), call(V.lolly, "7fd8ff"), call(V.shroom, "ff8fc8", "ffffff") },
	small = { call(V.cube, "7fd8ff", 1.8), call(V.cube, "ffe066", 1.8), call(V.cube, "b388ff", 1.6) },
}
T.dune = {
	dirt = "d4ad62", outline = "f0a640", icon = "🌵",
	big = { call(V.palm, "4fbf3a"), call(V.palm, "3fae34"), call(V.cactus, "4aa83a") },
	small = { call(V.rock, "c9a46a"), call(V.cactus, "4aa83a"), call(V.cube, "e8c47a", 2) },
}
T.pine = {
	dirt = "8d96a3", outline = "9fdcff", icon = "❄️",
	big = { call(V.pine, "2f8a4e"), call(V.pine, "2b7a46"), callCtx(V.crystal, "bfefff") },
	small = { call(V.cube, "ffffff", 2), call(V.rock, "a9b3c0"), call(V.cube, "bfe3ff", 1.6) },
}
T.coral = {
	dirt = "d9c08a", outline = "9fdcff", icon = "🐚",
	big = { call(V.palm, "3fc42f"), call(V.coral, "ff7a59"), call(V.coral, "ff9de2") },
	small = { call(V.coral, "ffb347"), call(V.cube, "ffb3c6", 1.4), call(V.rock, "e8d8b0") },
}
T.kelp = {
	dirt = "2d4f6e", outline = "4fe3ff", icon = "🐙",
	big = { call(V.kelp, "3f9a4e"), call(V.kelp, "2f8a5e"), call(V.coral, "ff7a59"), call(V.coral, "b388ff") },
	small = { call(V.rock, "3a4f66"), call(V.coral, "ff9de2"), call(V.star, "4fe3ff") },
}
T.crystal = {
	dirt = "5a4a80", outline = "c7a6ff", icon = "💎",
	big = { callCtx(V.crystal, "9fe8ff"), callCtx(V.crystal, "ff9df5"), callCtx(V.crystal, "c7a6ff") },
	small = { call(V.rock, "6c5a99"), call(V.star, "9fe8ff"), call(V.star, "ff9df5") },
}
T.circus = {
	dirt = "b0763c", outline = "ffd23f", icon = "🎪",
	big = { call(V.tent, "ff3b3b"), call(V.tent, "3fa9ff"), call(V.balloons, { "ff3b3b", "ffd23f", "3fa9ff", "5ee84a" }) },
	small = { call(V.cube, "ff3b3b", 1.8), call(V.cube, "3fa9ff", 1.8), call(V.cube, "ffd23f", 1.8) },
}
T.haunt = {
	dirt = "4a4040", outline = "a8ff7a", icon = "👻",
	big = { call(V.dead, "3b3340"), call(V.dead, "4a3f4f"), call(V.tomb, "8d8f99") },
	small = { call(V.pumpkin), call(V.tomb, "8d8f99"), call(V.rock, "5a5a66") },
}
T.lava = {
	dirt = "3a2724", outline = "ff7a2e", icon = "🌋",
	big = { callCtx(V.spire, nil), call(V.dead, "2b2320"), call(V.rock, "2f2523") },
	small = { call(V.lavarock), call(V.rock, "2f2523") },
}
-- spire takes ctx as its 5th argument
T.lava.big[1] = function(par, cf, r, s, ctx)
	V.spire(par, cf, r, s, ctx)
end
T.blossom = {
	dirt = "e7a3c0", outline = "ffffff", icon = "🌸",
	big = { tree("ffb3d9", "ff8fc8", "7a4e2c"), tree("ffc8e6", "ff9ccf", "7a4e2c"), call(V.bush, "ff9ccf") },
	small = { call(V.tuft, "ff9ccf"), call(V.rock, "c9c2c8"), call(V.fence, "ffffff") },
}
T.neon = {
	dirt = "34324d", outline = "00f0ff", icon = "🌃",
	big = { callCtx(V.tower, "00f0ff"), callCtx(V.tower, "ff2bd6"), callCtx(V.tower, "b6ff00") },
	small = { call(V.star, "00f0ff"), call(V.star, "ff2bd6"), call(V.cube, "2b2944", 1.8) },
}
T.cloud = {
	dirt = "e9edf5", outline = "ffd34d", icon = "☁️",
	big = { call(V.puff), call(V.pillar, "fbf7ef", "ffd34d"), call(V.puff) },
	small = { call(V.cube, "ffffff", 1.8), call(V.cube, "ffe9a8", 1.4) },
}
T.rune = {
	dirt = "8b8670", outline = "7af5ff", icon = "🗿",
	big = { call(V.runestone, "8d939b", "7af5ff"), call(V.pillar, "b8ad8a", nil), tree("6b8f3a", "557a2e") },
	small = { call(V.rock, "8d939b"), call(V.tuft, "6b8f3a") },
}
T.void = {
	dirt = "2a1a4a", outline = "c9a6ff", icon = "🌌",
	big = { callCtx(V.voidrocks, "c9a6ff"), callCtx(V.voidrocks, "6ae3ff"), callCtx(V.crystal, "ff8ad8") },
	small = { call(V.star, "ffffff"), call(V.star, "c9a6ff"), call(V.rock, "3b2a5c") },
}

-- PointLight budget per biome per lane
Extra.Lights = { crystal = 2, lava = 2, neon = 2, void = 2, kelp = 1, pine = 1 }

for key, theme in pairs(T) do
	local big, small = theme.big, theme.small
	Props[key] = function(par, cf, r, s, ctx)
		pick(r, big)(par, cf, r, s or 1, ctx)
	end
	Small[key] = function(par, cf, r, s, ctx)
		pick(r, small)(par, cf, r, s or 1, ctx)
	end
end

-- legacy / v2 keys -> v3 themes
Extra.Legacy = {
	farm = "tree", savanna = "dune", desert = "dune", deepsea = "kelp", dino = "jungle", sakura = "blossom",
	robot = "neon", castle = "rune", myth = "rune", alien = "void", generic = "tree", bubble = "coral",
}
for k, v in pairs(Extra.Legacy) do
	Props[k] = Props[v]
	Small[k] = Small[v]
	T[k] = T[v]
end

-- substring -> prop key, checked in order (first hit wins) for unknown keys
Extra.Aliases = {
	{ "deep", "kelp" }, { "abyss", "kelp" }, { "kelp", "kelp" }, { "trench", "kelp" },
	{ "farm", "tree" }, { "barn", "tree" }, { "ranch", "tree" },
	{ "jungle", "jungle" }, { "palm", "jungle" }, { "tropic", "jungle" },
	{ "desert", "dune" }, { "cact", "dune" }, { "dune", "dune" }, { "sand", "dune" },
	{ "circus", "circus" }, { "carniv", "circus" }, { "toy", "circus" },
	{ "sakura", "blossom" }, { "cherry", "blossom" }, { "blossom", "blossom" },
	{ "robot", "neon" }, { "tech", "neon" }, { "neon", "neon" }, { "city", "neon" }, { "cyber", "neon" },
	{ "castle", "rune" }, { "myth", "rune" }, { "temple", "rune" }, { "ruin", "rune" }, { "rune", "rune" },
	{ "alien", "void" }, { "space", "void" }, { "void", "void" }, { "cosmic", "void" }, { "star", "void" },
	{ "sea", "coral" }, { "ocean", "coral" }, { "reef", "coral" }, { "beach", "coral" }, { "lagoon", "coral" },
	{ "forest", "tree" }, { "wood", "tree" }, { "meadow", "tree" }, { "grass", "tree" },
	{ "snow", "pine" }, { "ice", "pine" }, { "frost", "pine" }, { "winter", "pine" },
	{ "swamp", "bog" }, { "marsh", "bog" }, { "slime", "bog" },
	{ "spook", "haunt" }, { "ghost", "haunt" }, { "grave", "haunt" }, { "haunt", "haunt" },
	{ "volcan", "lava" }, { "magma", "lava" }, { "fire", "lava" }, { "lava", "lava" },
	{ "cloud", "cloud" }, { "sky", "cloud" },
	{ "crystal", "crystal" }, { "gem", "crystal" },
	{ "candy", "candy" }, { "sweet", "candy" },
	{ "mushroom", "shroom" }, { "shroom", "shroom" }, { "fung", "shroom" },
}

return Extra
