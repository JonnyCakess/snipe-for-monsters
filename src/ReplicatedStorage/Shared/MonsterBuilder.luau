-- MonsterBuilder: procedural VOXEL monsters (Snipe-For-Animals style) from Config.Species[s].feat.
--
-- FACING CONVENTION (v9, verified for all 144 species x 6 mutations, incl. rarity sizes and MonsterBuilder.Scale):
--   * EVERY model is built with its HEAD / FACE pointing along -Z, i.e. along PrimaryPart ("Root").CFrame.LookVector
--     (quadrupeds, bipeds, fliers, snakes / worms, fish, blobs, big ones - no per-family exceptions).
--   * The PrimaryPart is never pitched or rolled: Root.CFrame has the identity rotation at build time; the model's
--     pivot (Root.CFrame * Root.PivotOffset) is the FEET CENTRE on Y = 0 (floaters hover above it on purpose).
--   * So to make a monster stand at pos and look / walk along a horizontal dir:
--       model:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(dir.X, 0, dir.Z)))   -- or
--       model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.atan2(-dir.X, -dir.Z), 0))
--     (moving only the anchored Root also works: everything else is welded to it).
--   * Leg swing: LegWeld.C0 = base * CFrame.Angles(a, 0, 0) rotates the leg about the hip's X axis = the model's
--     lateral axis, i.e. forward / back along the walking direction (see WildRenderer's gait).
--   * Joints (BodyWeld / LegWeld / WeldConstraints) only hold while the model stays inside the workspace. Code that
--     moves a model while it is OUTSIDE the workspace (or reparents it in and out) must not rely on them: use
--     Model:PivotTo (moves every part) or anchor everything and place parts itself (WildRenderer's bakeRig).
-- Every body region is made of chunky studded blocks with pixel-art shading: a region is a "stepped box"
-- (3 crossed blocks -> bevelled voxel silhouette; top block lighter, side block darker, front block base),
-- eyes are dark cube pixels with a white highlight cube, snouts / beaks / noses / ears / horns / antlers /
-- tails / wings are stacked cubes. Built at the origin facing -Z, feet on Y = 0. Hard cap MAX_PARTS (70):
-- mandatory parts (root, body, head, face, legs, rarity + mutation visuals) first, optional features
-- (top, extra, pattern, arms, blush, mouth bits, pixel noise) only while they still fit.
--
-- Structure (other modules depend on this):
--   Root  (PrimaryPart, anchored, invisible, bottom at the feet, pivot = feet centre facing -Z)
--     Weld "BodyWeld"  Part0 = Root, Part1 = Body           (client bobs via C0)
--   Body  (everything above the legs is WeldConstraint'ed to Body; aura disc is welded to Root)
--     Weld "LegWeld"   Part0 = Body, Part1 = Leg (one per leg; rotate C0 * CFrame.Angles(a,0,0) to swing about the hip)
--   Leg   (hooves / feet are WeldConstraint'ed to their Leg)
--
-- feat (all optional, default 0):
--   body    0 box (bear / lion), 1 tall (owl / llama), 2 round (blob / jelly / pig), 3 wide-low (frog / croc / bug),
--           4 long quadruped (deer / cow: neck + head + snout)
--   eyes    0 two pixel eyes, 1 cyclops, 2 three eyes, 3 big cute eyes (white + black + highlight)
--   top     0 none, 1 ears (pointy | floppy), 2 horns (curved | antlers), 3 antennae, 4 spikes,
--           5 fins | mohawk, 6 leaf sprout | square halo ring
--   extra   0 none, 1 tail, 2 wings, 3 spots, 4 shell | crystal pack, 5 mane (cheeks) | fish tail fin
--   legs    0 two (+arms), 1 four, 2 six (wide / long bodies) | floating (jelly tentacles / ghost wisp)
--   pattern 0 none, 1 stripes, 2 belly, 3 two-tone
-- Rarity (1..12): 5+ voxel crown, 6+ aura disc + tier particles, 7 Secret dark accents + red glowing eyes,
--   8 Ancient bronze belt, 9 Divine square golden halo + light, 10 Ethereal translucent + cyan glow,
--   11 Cosmic neon purple/pink accents + stars, 12 Eternal big crown + rainbow aura (tag "Rainbow").
-- Mutation: 1 Normal, 2 Silver, 3 Gold, 4 Ruby, 5 Rainbow (tag "Rainbow"), 6 Frost (ice + frost spikes + snow).
--
-- v12 3D MESHES: Build(s, m) first asks Shared/MonsterMeshes for an imported mesh of species s
-- (ReplicatedStorage.MonsterMeshes). A mesh model keeps this convention (Root PrimaryPart anchored + invisible,
-- pivot = feet centre on Y = 0, head along -Z, Weld "BodyWeld" Root -> Body, all else WeldConstraint'ed to Body)
-- but has NO LegWelds / eyes; it carries the attribute IsMesh = true (+ MeshGait, MeshW / MeshH / MeshD). Code
-- that animates legs must use the static-mesh path for it (see WildRenderer). BuildVoxel(s, m) = always voxel.

local CollectionService = game:GetService("CollectionService")
local Config = require(script.Parent:WaitForChild("Config"))
local VoxelSizes: { [number]: any } = {} -- [species] = { height, width, depth, ShapeKey }, see VoxelDims
pcall(function()
	VoxelSizes = require(script.Parent:FindFirstChild("VoxelSizes") :: ModuleScript)
end)

local MonsterBuilder = {}

local MAX_PARTS = 70
MonsterBuilder.MaxParts = MAX_PARTS

local WHITE = Color3.fromHex("ffffff")
local BLACK = Color3.fromHex("000000")
local PUPIL = Color3.fromHex("141418")
local MOUTH = Color3.fromHex("3a1020")
local TONGUE = Color3.fromHex("ff6f8e")
local BLUSH = Color3.fromHex("ff8fb4")
local TOOTH = Color3.fromHex("fffbea")
local HORN = Color3.fromHex("f3e6c4")
local BEAK = Color3.fromHex("ffb22e")
local STALK = Color3.fromHex("2b2b35")
local LEAF = Color3.fromHex("5ccf3e")
local CROWN_GOLD = Color3.fromHex("ffcc2e")
local BRONZE = Color3.fromHex("c07a36")
local HALO_GOLD = Color3.fromHex("ffe27a")
local SECRET_DARK = Color3.fromHex("1c1a24")
local SECRET_EYE = Color3.fromHex("ff2626")
local ETHEREAL_CYAN = Color3.fromHex("7ff6ff")
local COSMIC_A = Color3.fromHex("a24bff")
local COSMIC_B = Color3.fromHex("ff5fd2")
local FROST_SPIKE = Color3.fromHex("f4fbff")
local SPARKLE_TEX = "rbxasset://textures/particles/sparkles_main.dds"

local DEFAULT_RARITY_COLORS = {
	"c9d3da", "4fd84f", "3fa9ff", "b25cff", "ffc21a", "ff3b5c",
	"2b2b2b", "c07a36", "fff3a0", "7ff6ff", "c24bff", "ff5fd0",
}
local DEFAULT_MUT_COLORS = { "ffffff", "dfe7ee", "ffc93a", "ff1f5a", "ff5fd0", "9fe4ff" }

-- Mutation palettes for body-coloured roles (c1 main, c2 accent, light belly / muzzle / inner, glow Neon bits)
-- v8 LEGO: every mutation is studded Plastic (Roblox draws surface studs ONLY on Plastic; Metal / Glass / Ice
-- would silently drop the LEGO look). The old material feel lives on as Reflectance (Silver chrome, Gold shine,
-- Ruby / Frost gloss) + Transparency (translucent "trans-red" Ruby, translucent Frost accents).
local MUT = {
	[2] = { mat = Enum.Material.Plastic, reflect = 0.2, c1 = Color3.fromHex("d5dde5"), c2 = Color3.fromHex("a4b0bc"), light = Color3.fromHex("f2f6f9"), glow = Color3.fromHex("eaf2ff") },
	[3] = { mat = Enum.Material.Plastic, reflect = 0.12, c1 = Color3.fromHex("ffcf2e"), c2 = Color3.fromHex("e8a317"), light = Color3.fromHex("ffe680"), glow = Color3.fromHex("ffe066") },
	[4] = { mat = Enum.Material.Plastic, reflect = 0.08, c1 = Color3.fromHex("e8174f"), c2 = Color3.fromHex("a30b37"), light = Color3.fromHex("ff7a9c"), glow = Color3.fromHex("ff3b6b"), transparency = 0.1 },
	[6] = { mat = Enum.Material.Plastic, reflect = 0.1, c1 = Color3.fromHex("aee8ff"), c2 = Color3.fromHex("74c8f0"), light = Color3.fromHex("e8faff"), glow = Color3.fromHex("dff8ff"),
		c2mat = Enum.Material.Plastic, c2transparency = 0.2 },
}

local function rad(d: number): number
	return math.rad(d)
end

local function toColor(v: any, fallback: Color3): Color3
	if typeof(v) == "Color3" then
		return v
	elseif type(v) == "string" then
		local ok, c = pcall(Color3.fromHex, v)
		if ok and typeof(c) == "Color3" then
			return c
		end
	end
	return fallback
end

local function int(v: any, default: number): number
	local n = tonumber(v)
	if n == nil or n ~= n then
		return default
	end
	return math.floor(n)
end

local function rarityColor(i: number): Color3
	local list = Config.Rarities
	local r = type(list) == "table" and list[i] or nil
	local fb = Color3.fromHex(DEFAULT_RARITY_COLORS[math.clamp(i, 1, 12)])
	return toColor(type(r) == "table" and r.color or nil, fb)
end

local function mutationColor(i: number): Color3
	local list = Config.Mutations
	local r = type(list) == "table" and list[i] or nil
	local fb = Color3.fromHex(DEFAULT_MUT_COLORS[math.clamp(i, 1, 6)])
	return toColor(type(r) == "table" and r.color or nil, fb)
end

-- pixel-art shade: f > 0 lighter, f < 0 darker (f in about -1.5 .. 1.5)
local function shade(c: Color3, f: number): Color3
	if f > 0 then
		return c:Lerp(WHITE, math.min(0.9, 0.3 * f))
	elseif f < 0 then
		return c:Lerp(BLACK, math.min(0.9, 0.28 * -f))
	end
	return c
end

local function emitter(name: string, parent: Instance, color: ColorSequence, rate: number, opts: { [string]: any }?): ParticleEmitter
	local o = opts or {}
	local pe = Instance.new("ParticleEmitter")
	pe.Name = name
	pe.Texture = SPARKLE_TEX
	pe.Color = color
	pe.LightEmission = 1
	pe.Rate = rate
	pe.Lifetime = o.lifetime or NumberRange.new(1, 1.8)
	pe.Speed = o.speed or NumberRange.new(1.5, 3)
	pe.SpreadAngle = o.spread or Vector2.new(30, 30)
	pe.EmissionDirection = o.dir or Enum.NormalId.Top
	pe.Acceleration = o.accel or Vector3.new(0, 1, 0)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.size or 0.45), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.1, 1)
	pe.Parent = parent
	return pe
end

local function light(parent: Instance, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Parent = parent
end

local RAINBOW_SEQ = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 0.8, 1)),
	ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 0.8, 1)),
	ColorSequenceKeypoint.new(0.66, Color3.fromHSV(0.66, 0.8, 1)),
	ColorSequenceKeypoint.new(1, Color3.fromHSV(0.9, 0.8, 1)),
})

-- Keeps the pivot at the feet centre after ScaleTo (Root's PivotOffset = half its height down).
local function scaleKeepFeet(model: Model, newScale: number)
	local root = model.PrimaryPart
	local feet = model:GetPivot()
	model:ScaleTo(newScale)
	if root then
		root.PivotOffset = CFrame.new(0, -root.Size.Y / 2, 0)
		model:PivotTo(feet)
	end
end

function MonsterBuilder.Scale(model: Model, factor: number)
	if not model or factor == nil or factor <= 0 then
		return
	end
	scaleKeepFeet(model, model:GetScale() * factor)
end

-- v8 LEGO look: every monster / egg part is Plastic with Studs on ALL six faces. Roblox only draws
-- SurfaceType studs on Enum.Material.Plastic, so body parts (mutations included) are always Plastic;
-- mutation identity comes from colour, Reflectance, Transparency, sparkles and lights instead of a material.
-- Exceptions: eye parts (smoothFace, so faces read) and Neon glow bits (neon(), studs are not drawn on Neon).
local PLASTIC = Enum.Material.Plastic
local function lego(p: BasePart)
	local S = Enum.SurfaceType.Studs
	p.Material = PLASTIC
	p.TopSurface = S
	p.BottomSurface = S
	p.FrontSurface = S
	p.BackSurface = S
	p.LeftSurface = S
	p.RightSurface = S
end
-- eye whites / pupils / shines: smooth so the face stays readable
local function smoothFace(p: BasePart): BasePart
	local N = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = N
	p.BottomSurface = N
	p.FrontSurface = N
	p.BackSurface = N
	p.LeftSurface = N
	p.RightSurface = N
	return p
end

-- Rarity particles / lights (one emitter per tier) + mutation extras (Gold light, Frost snow, sparkles).
-- Shared by the voxel models and the 3D meshes (MonsterMeshes): root = Root, body = Body.
local function addTierFx(root: BasePart, body: BasePart, rarity: number, mut: number)
	local rc = rarityColor(rarity)
	local isSecret, isAncient, isDivine = rarity == 7, rarity == 8, rarity == 9
	local isEthereal, isCosmic, isEternal = rarity == 10, rarity == 11, rarity == 12
	local isFrost = mut == 6
	------------------------------------------------------------------
	-- Rarity particles / lights (one emitter per tier)
	------------------------------------------------------------------
	if rarity == 6 then
		emitter("MythicSparkles", root, ColorSequence.new(rc, rarityColor(5)), 8, { speed = NumberRange.new(2, 4), spread = Vector2.new(20, 20), accel = Vector3.zero })
	elseif isSecret then
		emitter("SecretEmbers", root, ColorSequence.new(SECRET_EYE, Color3.fromHex("2a0008")), 7, { speed = NumberRange.new(1, 2.5), size = 0.35 })
	elseif isAncient then
		emitter("AncientDust", root, ColorSequence.new(BRONZE, Color3.fromHex("ffd9a0")), 5, { speed = NumberRange.new(0.5, 1.2), spread = Vector2.new(60, 60), size = 0.35 })
	elseif isDivine then
		emitter("DivineSparkles", root, ColorSequence.new(HALO_GOLD, WHITE), 9, { speed = NumberRange.new(2, 4), size = 0.5 })
	elseif isEthereal then
		emitter("EtherealGlow", body, ColorSequence.new(ETHEREAL_CYAN, WHITE), 8, {
			speed = NumberRange.new(0.3, 0.9), spread = Vector2.new(180, 180), lifetime = NumberRange.new(1.4, 2.2), size = 0.6, accel = Vector3.new(0, 0.6, 0),
		})
		light(body, ETHEREAL_CYAN, 10, 1)
	elseif isCosmic then
		emitter("CosmicStars", body, ColorSequence.new({
			ColorSequenceKeypoint.new(0, WHITE),
			ColorSequenceKeypoint.new(0.5, COSMIC_B),
			ColorSequenceKeypoint.new(1, COSMIC_A),
		}), 9, { speed = NumberRange.new(0.3, 0.9), spread = Vector2.new(180, 180), lifetime = NumberRange.new(1.5, 2.5), size = 0.4, accel = Vector3.zero })
		light(body, COSMIC_A, 9, 0.9)
	elseif isEternal then
		emitter("EternalSparkles", root, RAINBOW_SEQ, 12, { speed = NumberRange.new(2.5, 4.5), size = 0.55 })
		light(body, WHITE, 12, 1.2)
	end

	------------------------------------------------------------------
	-- Mutation extras
	------------------------------------------------------------------
	if mut == 3 then
		light(body, mutationColor(3), 10, 1.2)
	elseif isFrost then
		emitter("Snowflakes", root, ColorSequence.new(WHITE, Color3.fromHex("bfeaff")), 7, {
			speed = NumberRange.new(0.4, 1), spread = Vector2.new(70, 70), lifetime = NumberRange.new(1.8, 2.8),
			accel = Vector3.new(0, -0.6, 0), size = 0.4,
		})
		light(body, Color3.fromHex("9fe4ff"), 9, 0.8)
	end
	if mut >= 3 and mut <= 5 then
		emitter("MutationSparkles", root, if mut == 5 then RAINBOW_SEQ else ColorSequence.new(mutationColor(mut)), 4, {
			lifetime = NumberRange.new(1.2, 2), speed = NumberRange.new(1.5, 3), size = 0.5,
		})
	end
end

------------------------------------------------------------------------
-- Axis-aligned voxel boxes. p = bevel step (0 = plain block).
------------------------------------------------------------------------
type Box = { c: Vector3, s: Vector3, p: number }
local function box(cx: number, cy: number, cz: number, w: number, h: number, d: number, p: number?): Box
	return { c = Vector3.new(cx, cy, cz), s = Vector3.new(w, h, d), p = p or 0 }
end
local function bFront(B: Box): number
	return B.c.Z - B.s.Z / 2
end
local function bBack(B: Box): number
	return B.c.Z + B.s.Z / 2
end
local function bTop(B: Box): number
	return B.c.Y + B.s.Y / 2
end
local function bBottom(B: Box): number
	return B.c.Y - B.s.Y / 2
end
local function iw(B: Box): number -- inner half width (front / top faces)
	return math.max(0.2, B.s.X / 2 - B.p)
end
local function ih(B: Box): number
	return math.max(0.2, B.s.Y / 2 - B.p)
end
local function id(B: Box): number
	return math.max(0.2, B.s.Z / 2 - B.p)
end

local function buildVoxel(s: number, m: number?): Model
	local species = type(Config.Species) == "table" and Config.Species or {}
	local si = int(s, 1)
	local sp = species[si] or species[1] or {}
	if type(sp) ~= "table" then
		sp = {}
	end
	local mut = math.clamp(int(m, 1), 1, 6)
	local feat = type(sp.feat) == "table" and sp.feat or {}
	local fBody = math.clamp(int(feat.body, 0), 0, 4)
	local fEyes = math.clamp(int(feat.eyes, 0), 0, 3)
	local fTop = math.clamp(int(feat.top, 0), 0, 6)
	local fExtra = math.clamp(int(feat.extra, 0), 0, 5)
	local fLegs = math.clamp(int(feat.legs, 0), 0, 2)
	local fPattern = math.clamp(int(feat.pattern, 0), 0, 3)
	local rarity = math.clamp(int(sp.rarity, 1), 1, 12)
	local name = tostring(sp.name or "Monster")
	local col1 = toColor(sp.color, Color3.fromHex("9be15d"))
	local col2 = toColor(sp.color2, col1:Lerp(Color3.new(0, 0, 0), 0.2))
	-- keep the accent readable when colour2 is almost colour
	do
		local h1, s1, v1 = col1:ToHSV()
		local h2, _, v2 = col2:ToHSV()
		if math.abs(v1 - v2) < 0.12 and math.abs(h1 - h2) < 0.05 then
			col2 = Color3.fromHSV(h1, math.min(1, s1 + 0.1), math.max(0, v1 - 0.25))
		end
	end
	local varTop = si % 2 -- picks between the two looks sharing a top / extra index
	local varExtra = (si // 2) % 2
	local rngState = (si * 7919 + #name * 131 + fBody * 17) % 2147483647
	local function rnd(): number
		rngState = (rngState * 48271) % 2147483647
		return rngState / 2147483647
	end

	local crowned = rarity >= 5 and not sp.event -- v25.1: the event monsters wear hats and antlers, a crown floated above them
	local bigCrown = rarity >= 12
	local hasAura = rarity >= 6
	local isSecret = rarity == 7
	local isAncient = rarity == 8
	local isDivine = rarity == 9
	local isEthereal = rarity == 10
	local isCosmic = rarity == 11
	local isEternal = rarity == 12
	local isFrost = mut == 6

	local round = fBody == 2
	local longBody = fBody == 4
	local legMode: string
	if fLegs == 2 then
		legMode = if fBody == 3 or fBody == 4 then "six" else "float"
	elseif fLegs == 1 or longBody then
		legMode = "four"
	else
		legMode = "two"
	end
	local upright = legMode == "two" or legMode == "float"

	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("Species", si)
	model:SetAttribute("Mutation", mut)
	model:SetAttribute("Rarity", rarity)

	local count = 0
	local colored = {} -- { {part, role, shade} }
	local toBody = {} -- parts WeldConstraint'ed to Body
	local toRoot = {} -- parts WeldConstraint'ed to Root
	local legs = {} -- { leg = Part, hip = CFrame, extras = {Part}, index, phase }
	local pupils = {}
	local whites = {}
	local rainbowTagged = {}

	local function fits(n: number): boolean
		return count + n <= MAX_PARTS
	end

	-- role: nil (fixed colour), "c1", "c2", "light", "horn", "hoof", "beak", "glow", "leaf"
	local function part(kind: string, pname: string, size: Vector3, cf: CFrame, color: Color3?, role: string?, sh: number?): BasePart
		local p: BasePart
		if kind == "Wedge" then
			p = Instance.new("WedgePart")
		else
			local q = Instance.new("Part")
			q.Shape = if kind == "Cylinder" then Enum.PartType.Cylinder else Enum.PartType.Block
			p = q
		end
		p.Name = pname
		p.Size = size
		p.CFrame = cf
		p.Color = color or WHITE
		lego(p) -- Plastic + Studs on all six faces (every kind)
		p.Anchored = false
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = true
		p.Massless = true
		p.CastShadow = math.max(size.X, size.Y, size.Z) >= 0.6
		if role then
			table.insert(colored, { p, role, sh or 0 })
		end
		p.Parent = model
		count += 1
		return p
	end
	-- block welded to Body, centred at pos
	local function vox(pname: string, size: Vector3, pos: Vector3, role: string?, sh: number?, color: Color3?): BasePart
		local p = part("Block", pname, size, CFrame.new(pos), color, role, sh)
		table.insert(toBody, p)
		return p
	end
	local function neon(p: BasePart): BasePart
		p.Material = Enum.Material.Neon
		p.CastShadow = false
		return p
	end
	-- stepped (bevelled) region: A = full width (sides, darker), B = full height (top, lighter),
	-- C = full depth (front / back, base shade). Returns A. `weld` false for the Body itself.
	local function region(pname: string, B: Box, role: string, weld: boolean, sideSh: number?, topSh: number?): BasePart
		local s, pp = B.s, B.p
		if pp <= 0.01 then
			local a = part("Block", pname, s, CFrame.new(B.c), nil, role, 0)
			if weld then
				table.insert(toBody, a)
			end
			return a
		end
		local a = part("Block", pname, Vector3.new(s.X, s.Y - 2 * pp, s.Z - 2 * pp), CFrame.new(B.c), nil, role, sideSh or -0.45)
		if weld then
			table.insert(toBody, a)
		end
		vox(pname .. "Top", Vector3.new(s.X - 2 * pp, s.Y, s.Z - 2 * pp), B.c, role, topSh or 0.4)
		vox(pname .. "Front", Vector3.new(s.X - 2 * pp, s.Y - 2 * pp, s.Z), B.c, role, 0)
		return a
	end

	------------------------------------------------------------------
	-- Layout (scale 1, ~7 studs tall incl. top features)
	------------------------------------------------------------------
	local T: Box -- torso
	local Hd: Box? = nil -- separate head (nil = face on the torso)
	local Nk: Box? = nil -- neck
	local legH = 0
	local snoutKind = "none"
	if upright then
		local bottom = if legMode == "float" then 2.3 else 1.5
		legH = bottom
		if fBody == 1 then
			T = box(0, bottom + 1.7, 0, 3.0, 3.4, 2.6, 0.3)
			Hd = box(0, bottom + 3.4 - 0.25 + 1.4, -0.2, 3.2, 2.8, 2.8, 0.3)
			snoutKind = "beak"
		elseif round then
			T = box(0, bottom + 2.2, 0, 4.6, 4.4, 4.2, 0.75)
			snoutKind = "none"
		elseif fBody == 3 then
			T = box(0, bottom + 1.1, 0, 4.6, 2.2, 3.4, 0.3)
			Hd = box(0, bottom + 2.2 - 0.25 + 1.3, -0.45, 4.2, 2.6, 3.0, 0.35)
			snoutKind = "none"
		else
			T = box(0, bottom + 1.3, 0, 3.4, 2.6, 2.8, 0.3)
			Hd = box(0, bottom + 2.6 - 0.25 + 1.6, -0.25, 3.8, 3.2, 3.2, 0.35)
			snoutKind = "muzzle"
		end
	else
		local six = legMode == "six"
		if longBody then
			legH = if six then 1.3 else 2.2
			T = box(0, legH + 1.3, 0, 3.0, 2.6, 5.2, 0.3)
			local nz = bFront(T) + 0.8
			Nk = box(0, T.c.Y + 0.2 + 1.0, nz, 1.5, 2.0, 1.6, 0)
			Hd = box(0, bTop(Nk :: Box) + 0.5, nz - 0.65, 2.5, 2.3, 2.8, 0.3)
			snoutKind = "muzzle"
		elseif fBody == 1 then
			legH = if six then 1.2 else 2.0
			T = box(0, legH + 1.3, 0, 2.8, 2.6, 4.0, 0.3)
			local nz = bFront(T) + 0.75
			Nk = box(0, T.c.Y + 0.2 + 1.2, nz, 1.4, 2.4, 1.5, 0)
			Hd = box(0, bTop(Nk :: Box) + 0.55, nz - 0.5, 2.4, 2.2, 2.6, 0.3)
			snoutKind = "long"
		elseif round then
			legH = if six then 1.0 else 1.4
			T = box(0, legH + 1.8, 0, 4.4, 3.6, 4.6, 0.7)
			snoutKind = "pig"
		elseif fBody == 3 then
			legH = 0.95
			T = box(0, legH + 0.9, 0, 4.0, 1.8, 5.6, 0.25)
			Hd = box(0, T.c.Y + 0.3, bFront(T) - 0.9, 3.0, 1.7, 2.6, 0.25)
			snoutKind = if six then "none" else "croc"
		else
			legH = if six then 1.1 else 1.6
			T = box(0, legH + 1.3, 0, 3.2, 2.6, 4.4, 0.3)
			Hd = box(0, T.c.Y + 1.05, bFront(T) - 0.55, 3.2, 3.0, 3.0, 0.35)
			snoutKind = "muzzle"
		end
	end

	local F: Box = Hd or T -- the box carrying the face
	local fw, fh = F.s.X, F.s.Y
	local snoutD = if snoutKind == "muzzle" then (if longBody then 1.1 else 0.9)
		elseif snoutKind == "long" then 1.35
		elseif snoutKind == "croc" then 2.2
		elseif snoutKind == "beak" then 0.8
		elseif snoutKind == "pig" then 0.55
		else 0
	-- centre the footprint on z = 0 (pivot at the feet centre)
	do
		local front = math.min(bFront(T), bFront(F) - snoutD + 0.1)
		local back = bBack(T)
		local shift = -(front + back) / 2
		local dv = Vector3.new(0, 0, shift)
		T.c += dv
		if Hd then
			Hd.c += dv
		end
		if Nk then
			Nk.c += dv
		end
	end
	local fz = bFront(F)
	local frontZ = fz - snoutD + 0.1
	local backZ = bBack(T)
	local rootW = math.max(T.s.X, F.s.X) + 0.4
	local rootD = math.max(backZ - frontZ, 2.6)
	rootD = math.max(rootD, 2 * math.max(math.abs(frontZ), math.abs(backZ)))

	------------------------------------------------------------------
	-- Root + Body (+ neck + head)
	------------------------------------------------------------------
	local root = part("Block", "Root", Vector3.new(rootW, 1, rootD), CFrame.new(0, 0.5, 0), WHITE)
	root.Transparency = 1
	root.Anchored = true
	root.CastShadow = false
	root.CanQuery = true

	local body = region("Body", T, "c1", false)
	if Nk then
		vox("Neck", Nk.s, Nk.c, "c1", -0.2)
	end
	if Hd then
		region("Head", Hd, "c1", true)
	end

	------------------------------------------------------------------
	-- Face (front = -Z) - mandatory
	------------------------------------------------------------------
	local fiw, fih = iw(F), ih(F)
	local hasSnout = snoutKind ~= "none"
	local eyeY = F.c.Y + (if hasSnout then 0.2 else 0.12) * fh
	if snoutKind == "croc" then
		eyeY = F.c.Y + 0.24 * fh
	elseif snoutKind == "pig" then
		eyeY = F.c.Y + 0.2 * fh
	end
	local e = math.clamp(0.2 * math.min(fw, fh * 1.15), 0.5, 0.85)

	-- one pixel eye: black square (+ white sclera for the cute style) + white highlight cube
	local function eyeAt(x: number, y: number, sz: number, outward: number, cute: boolean)
		local bx, by = x, y
		if cute then
			table.insert(whites, smoothFace(vox("EyeWhite", Vector3.new(1.3 * sz, 1.4 * sz, 0.16), Vector3.new(x, y, fz - 0.06), nil, 0, WHITE)))
			bx = x - outward * 0.14 * sz
			by = y - 0.12 * sz
		end
		local bw, bh = (if cute then 0.85 else 1) * sz, (if cute then 1.0 else 1.12) * sz
		table.insert(pupils, smoothFace(vox("Pupil", Vector3.new(bw, bh, 0.2), Vector3.new(bx, by, fz - 0.1), nil, 0, PUPIL)))
		local hs = math.max(0.2, 0.38 * sz)
		smoothFace(vox("Shine", Vector3.new(hs, hs, 0.12), Vector3.new(bx + outward * (bw / 2 - hs / 2), by + bh / 2 - hs / 2, fz - 0.2), nil, 0, WHITE))
	end

	if fEyes == 1 then -- cyclops (4)
		local ec = math.clamp(math.min(0.36 * fw, 0.42 * fh), 0.9, 1.5)
		local y = eyeY + 0.04 * fh
		table.insert(whites, smoothFace(vox("EyeWhite", Vector3.new(ec, ec * 1.05, 0.16), Vector3.new(F.c.X, y, fz - 0.06), nil, 0, WHITE)))
		table.insert(pupils, smoothFace(vox("Pupil", Vector3.new(ec * 0.55, ec * 0.65, 0.2), Vector3.new(F.c.X, y - 0.08 * ec, fz - 0.1), nil, 0, PUPIL)))
		local hs = 0.24 * ec
		smoothFace(vox("Shine", Vector3.new(hs, hs, 0.12), Vector3.new(F.c.X + 0.14 * ec, y + 0.1 * ec, fz - 0.2), nil, 0, WHITE))
		local by = math.min(y + ec * 0.62, bTop(F) - 0.15)
		vox("Brow", Vector3.new(ec * 1.05, 0.26, 0.24), Vector3.new(F.c.X, by, fz - 0.08), "c2", -0.6)
	else
		local cute = fEyes == 3
		local sz = if fEyes == 2 then e * 0.85 else e
		local ex = math.min(0.27 * fw, fiw - (if cute then 0.7 else 0.6) * sz)
		ex = math.max(ex, 0.65 * sz)
		eyeAt(F.c.X - ex, eyeY, sz, -1, cute)
		eyeAt(F.c.X + ex, eyeY, sz, 1, cute)
		if fEyes == 2 then
			local y3 = math.min(eyeY + 1.15 * sz, F.c.Y + fih - 0.5 * sz)
			eyeAt(F.c.X, y3, sz * 0.8, 1, false)
		end
	end

	-- snout / beak / mouth
	local mouthPos: Vector3? = nil -- where tongue / fangs hang (front-bottom of the mouth)
	if snoutKind == "muzzle" or snoutKind == "long" then
		local sw = (if snoutKind == "long" then 0.55 else 0.6) * fw
		local shh = math.max(0.7, (if snoutKind == "long" then 0.45 else 0.42) * fh)
		local sy = F.c.Y - (if snoutKind == "long" then 0.16 else 0.2) * fh
		local sz = fz - snoutD / 2 + 0.1
		vox("Muzzle", Vector3.new(sw, shh, snoutD), Vector3.new(F.c.X, sy, sz), "light", 0)
		local mf = sz - snoutD / 2
		vox("Nose", Vector3.new(math.max(0.45, 0.5 * sw), math.max(0.3, 0.3 * shh), 0.24), Vector3.new(F.c.X, sy + shh / 2 - math.max(0.3, 0.3 * shh) / 2, mf - 0.06), "hoof", 0)
		vox("Mouth", Vector3.new(0.42 * sw, 0.14, 0.18), Vector3.new(F.c.X, sy - shh / 2 + 0.22, mf - 0.05), nil, 0, MOUTH)
		mouthPos = Vector3.new(F.c.X, sy - shh / 2 + 0.15, mf - 0.05)
	elseif snoutKind == "pig" then
		local sw, shh = 0.36 * fw, 0.24 * fh
		local sy = F.c.Y - 0.04 * fh
		local sz = fz - snoutD / 2 + 0.1
		vox("Muzzle", Vector3.new(sw, shh, snoutD), Vector3.new(F.c.X, sy, sz), "light", 0)
		local mf = sz - snoutD / 2
		for _, sx in ipairs({ -1, 1 }) do
			vox("Nostril", Vector3.new(0.26, 0.34, 0.12), Vector3.new(F.c.X + sx * sw * 0.22, sy, mf - 0.04), "hoof", 0)
		end
		vox("Mouth", Vector3.new(0.3 * fw, 0.18, 0.16), Vector3.new(F.c.X, sy - shh / 2 - 0.3, fz - 0.06), nil, 0, MOUTH)
		mouthPos = Vector3.new(F.c.X, sy - shh / 2 - 0.36, fz - 0.06)
	elseif snoutKind == "croc" then
		local sw, shh = 0.72 * fw, 0.5 * fh
		local sy = F.c.Y - 0.22 * fh
		local sz = fz - snoutD / 2 + 0.1
		vox("Snout", Vector3.new(sw, shh, snoutD), Vector3.new(F.c.X, sy, sz), "c1", -0.15)
		local mf = sz - snoutD / 2
		for _, sx in ipairs({ -1, 1 }) do
			vox("Nostril", Vector3.new(0.26, 0.12, 0.26), Vector3.new(F.c.X + sx * sw * 0.25, sy + shh / 2 + 0.04, mf + 0.3), "hoof", 0)
			vox("Tooth", Vector3.new(0.22, 0.3, 0.22), Vector3.new(F.c.X + sx * (sw / 2 - 0.16), sy - shh / 2 - 0.1, mf + 0.55), nil, 0, TOOTH)
		end
		vox("Lip", Vector3.new(sw + 0.06, 0.12, snoutD * 0.8), Vector3.new(F.c.X, sy - shh * 0.18, sz + 0.1), nil, 0, MOUTH)
	elseif snoutKind == "beak" then
		local bw, bh = math.max(0.7, 0.3 * fw), math.max(0.45, 0.17 * fh)
		local by = F.c.Y - 0.1 * fh
		vox("Beak", Vector3.new(bw, bh, snoutD), Vector3.new(F.c.X, by, fz - snoutD / 2 + 0.1), "beak", 0)
		vox("BeakLow", Vector3.new(bw * 0.78, bh * 0.7, snoutD * 0.7), Vector3.new(F.c.X, by - bh / 2 - bh * 0.35, fz - snoutD * 0.35 + 0.1), "beak", -0.8)
	else
		local mw = math.clamp(0.34 * fw, 0.8, 1.5)
		local my = F.c.Y - (if fEyes == 1 then 0.26 else 0.18) * fh
		if fBody == 3 and upright then
			mw = 0.6 * fw -- wide frog grin
		end
		vox("Mouth", Vector3.new(mw, 0.24, 0.18), Vector3.new(F.c.X, my, fz - 0.07), nil, 0, MOUTH)
		mouthPos = Vector3.new(F.c.X, my - 0.12, fz - 0.07)
	end

	------------------------------------------------------------------
	-- Legs - mandatory (arms optional, added later)
	------------------------------------------------------------------
	local tBot = bBottom(T)
	local function addLeg(i: number, x: number, z: number, lw: number, ld: number, phase: number, footKind: string)
		local legTop = tBot + 0.3
		local footH = if footKind == "none" then 0 elseif footKind == "foot" then 0.45 else 0.5
		local L = math.max(0.3, legTop - footH)
		local leg = part("Block", "Leg", Vector3.new(lw, L, ld), CFrame.new(x, footH + L / 2, z), nil, if fPattern == 3 then "c2" else "c1", -0.5)
		local extras = {}
		if footKind == "hoof" then
			table.insert(extras, part("Block", "Hoof", Vector3.new(lw + 0.1, footH, ld + 0.1), CFrame.new(x, footH / 2, z), nil, "hoof", 0))
		elseif footKind == "foot" then
			table.insert(extras, part("Block", "Foot", Vector3.new(lw + 0.2, footH, ld + 0.7), CFrame.new(x, footH / 2, z - 0.3), nil, "c2", -0.4))
		elseif footKind == "paw" then
			table.insert(extras, part("Block", "Paw", Vector3.new(lw + 0.14, footH, ld + 0.3), CFrame.new(x, footH / 2, z - 0.12), nil, "light", 0))
		end
		table.insert(legs, { leg = leg, hip = CFrame.new(x, legTop - 0.25, z), extras = extras, index = i, phase = phase })
	end

	if legMode == "two" then
		local lw = if round then 1.2 else 1.1
		for i, sx in ipairs({ -1, 1 }) do
			local x = sx * math.max(0.25 * T.s.X, lw / 2 + 0.15)
			addLeg(i, x, T.c.Z + 0.05, lw, lw + 0.1, i - 1, "foot")
		end
	elseif legMode == "four" then
		local lw = if longBody then 0.85 elseif fBody == 3 then 1.0 else 0.95
		local foot = if longBody or fBody == 1 then "hoof" else "paw"
		local qs = { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }
		for i, q in ipairs(qs) do
			local x = q[1] * (T.s.X / 2 - lw / 2 - (if fBody == 3 then -0.1 else 0.12))
			local z = T.c.Z + q[2] * (id(T) - lw / 2 - 0.05)
			addLeg(i, x, z, lw, lw, if i == 1 or i == 4 then 0 else 1, foot)
		end
	elseif legMode == "six" then -- 3 pairs of stubby bug legs, tripod gait
		local lw = 0.75
		local i = 0
		for pair, zf in ipairs({ -0.66, 0, 0.66 }) do
			for side, sx in ipairs({ -1, 1 }) do
				i += 1
				addLeg(i, sx * (T.s.X / 2 + 0.1), T.c.Z + zf * id(T), lw, lw, (pair + side) % 2, "none")
			end
		end
	else -- floating: jelly tentacles (round) or a stepped ghost wisp
		if round then
			for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
				local x, z = q[1] * 0.28 * T.s.X, T.c.Z + q[2] * 0.25 * T.s.Z
				vox("Tentacle", Vector3.new(0.6, 1.0, 0.6), Vector3.new(x, tBot - 0.4, z), "c1", -0.4)
				vox("TentacleTip", Vector3.new(0.45, 0.8, 0.45), Vector3.new(x + q[1] * 0.12, tBot - 1.25, z + 0.15), "light", 0)
			end
		else
			local w0 = math.min(T.s.X, T.s.Z)
			vox("Wisp", Vector3.new(w0 * 0.7, 0.7, w0 * 0.7), Vector3.new(0, tBot - 0.3, T.c.Z + 0.15), "c1", -0.4)
			vox("Wisp", Vector3.new(w0 * 0.45, 0.7, w0 * 0.45), Vector3.new(0, tBot - 0.95, T.c.Z + 0.45), "c1", -0.1)
			vox("WispTip", Vector3.new(w0 * 0.25, 0.6, w0 * 0.25), Vector3.new(0, tBot - 1.5, T.c.Z + 0.8), "light", 0)
		end
	end

	------------------------------------------------------------------
	-- Rarity visuals - mandatory
	------------------------------------------------------------------
	local headTop = bTop(F)
	local crownTop = headTop
	local crownZ = F.c.Z + (if fTop == 5 then -0.25 * id(F) else 0)
	if crowned then
		local cw = math.clamp((if bigCrown then 0.5 else 0.42) * fw, 1.3, 2.2)
		local bandH = if bigCrown then 0.6 else 0.5
		local crownCol = if isAncient then BRONZE else CROWN_GOLD
		local cy = headTop + bandH / 2
		local band = vox("CrownBand", Vector3.new(cw, bandH, cw), Vector3.new(F.c.X, cy, crownZ), nil, 0, crownCol)
		band.Reflectance = 0.15 -- stays Plastic (studded); the sheen comes from Reflectance
		local pr = if bigCrown then 0.5 else 0.42
		for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
			local prong = vox("CrownProng", Vector3.new(pr, pr * (if bigCrown then 1.5 else 1.1), pr),
				Vector3.new(F.c.X + q[1] * (cw / 2 - pr / 2), headTop + bandH + pr * 0.5, crownZ + q[2] * (cw / 2 - pr / 2)), nil, 0, crownCol)
			prong.Reflectance = 0.15
		end
		local gemFront = neon(vox("CrownGem", Vector3.new(0.4, 0.34, 0.14), Vector3.new(F.c.X, cy, crownZ - cw / 2 - 0.05), nil, 0,
			if rarity >= 6 then Color3.fromHex("3de8ff") else Color3.fromHex("ff2f4f")))
		crownTop = headTop + bandH + pr * 1.1
		if bigCrown then
			local gemTop = neon(vox("CrownGem", Vector3.new(0.55, 0.55, 0.55), Vector3.new(F.c.X, headTop + bandH + 0.3, crownZ), nil, 0, Color3.fromHex("ff3b8d")))
			gemTop:SetAttribute("HueOffset", 0)
			gemFront:SetAttribute("HueOffset", 0.5)
			table.insert(rainbowTagged, gemTop)
			table.insert(rainbowTagged, gemFront)
		end
	end

	if hasAura then
		local ad = math.max(rootW, rootD) + 1.6
		local auraCol = rarityColor(rarity)
		if isSecret then
			auraCol = Color3.fromHex("6b0012")
		end
		local aura = neon(part("Cylinder", "Aura", Vector3.new(0.1, ad, ad), CFrame.new(0, 0.06, 0) * CFrame.Angles(0, 0, math.pi / 2), auraCol))
		aura.Transparency = if isEternal then 0.35 else 0.45
		aura.CanQuery = false
		table.insert(toRoot, aura)
		if isEternal then
			aura:SetAttribute("HueOffset", 0)
			table.insert(rainbowTagged, aura)
		end
	end

	if isAncient then -- bronze belt around the torso
		local trim = vox("BronzeTrim", Vector3.new(T.s.X + 0.12, 0.4, T.s.Z + 0.12), Vector3.new(T.c.X, T.c.Y - 0.18 * T.s.Y, T.c.Z), nil, 0, BRONZE)
		trim.Reflectance = 0.1 -- Plastic + studs (Metal would hide the studs)
	end

	-- square voxel ring (4 bars) floating at y
	local function squareRing(pname: string, center: Vector3, half: number, color: Color3?, role: string?): { BasePart }
		local out = {}
		local t = 0.3
		for _, sd in ipairs({ { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }) do
			local size = if sd[1] == 0 then Vector3.new(2 * half + t, t, t) else Vector3.new(t, t, 2 * half - t)
			local p = vox(pname, size, center + Vector3.new(sd[1] * half, 0, sd[2] * half), role, 0, color)
			p.CastShadow = false
			table.insert(out, p)
		end
		return out
	end

	if isDivine then
		local segs = squareRing("Halo", Vector3.new(F.c.X, crownTop + 0.8, F.c.Z), 0.28 * fw + 0.25, HALO_GOLD)
		for _, p in ipairs(segs) do
			neon(p)
		end
		light(segs[1], HALO_GOLD, 12, 1.4)
	end

	-- voxel spike: base cube + smaller tip cube along dir (+Y or +Z)
	local function spike(pname: string, anchor: Vector3, dir: Vector3, sc: number, role: string?, sh: number?, color: Color3?): BasePart
		local b = 0.62 * sc
		local t = 0.36 * sc
		local alongY = math.abs(dir.Y) > 0.5
		local bs = if alongY then Vector3.new(b, b * 1.05, b) else Vector3.new(b, b, b * 1.05)
		local ts = if alongY then Vector3.new(t, t * 1.6, t) else Vector3.new(t, t, t * 1.6)
		local p = vox(pname, bs, anchor + dir * (b * 0.45), role, sh, color)
		if fits(1) then
			vox(pname .. "Tip", ts, anchor + dir * (b * 0.9 + t * 0.7), role, (sh or 0) + 0.5, color)
		end
		return p
	end

	-- Frost mutation: white ice spikes along the back (3 x 2 parts)
	if isFrost then
		local spots
		if upright then
			local zb = bBack(T)
			spots = { { Vector3.new(0, T.c.Y + 0.28 * T.s.Y, zb), 1.2 }, { Vector3.new(-0.3 * T.s.X, T.c.Y - 0.05 * T.s.Y, zb), 0.95 }, { Vector3.new(0.3 * T.s.X, T.c.Y - 0.05 * T.s.Y, zb), 0.95 } }
		else
			local yt = bTop(T)
			spots = { { Vector3.new(0, yt, T.c.Z - 0.05 * T.s.Z), 1.2 }, { Vector3.new(0.25 * T.s.X, yt, T.c.Z + 0.25 * T.s.Z), 0.95 }, { Vector3.new(-0.25 * T.s.X, yt, T.c.Z + 0.25 * T.s.Z), 0.95 } }
		end
		for _, sd in ipairs(spots) do
			local p = spike("FrostSpike", sd[1], if upright then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0), sd[2], nil, 0, FROST_SPIKE)
			p.Reflectance = 0.15 -- icy sheen on studded Plastic (Ice material would hide the studs)
		end
	end

	------------------------------------------------------------------
	-- Top features (optional, compact fallbacks)
	------------------------------------------------------------------
	local hiW, hiD = iw(F), id(F)
	local hz = F.c.Z
	if fTop == 1 then -- ears
		local full = fits(6)
		if full or fits(4) then
			for _, sx in ipairs({ -1, 1 }) do
				if varTop == 0 then -- pointy stacked-cube ears on top
					local ew = math.clamp(0.24 * fw, 0.6, 0.95)
					local x = F.c.X + sx * (hiW - ew / 2)
					if crowned then
						x = F.c.X + sx * math.max(hiW - ew / 2, 0.21 * fw + ew / 2 + 0.25)
					end
					vox("Ear", Vector3.new(ew, 0.75, 0.55), Vector3.new(x, headTop + 0.35, hz + 0.1), "c1", 0.1)
					vox("EarTip", Vector3.new(ew * 0.55, 0.5, 0.45), Vector3.new(x + sx * ew * 0.18, headTop + 0.95, hz + 0.1), "c1", -0.6)
					if full then
						vox("EarInner", Vector3.new(ew * 0.5, 0.5, 0.1), Vector3.new(x, headTop + 0.35, hz + 0.1 - 0.3), "light", 0.3)
					end
				else -- floppy ears sticking out of the head sides (cow / dog)
					local x = F.c.X + sx * (fw / 2 + 0.45)
					local y = F.c.Y + 0.24 * fh
					vox("Ear", Vector3.new(0.95, 0.5, 0.65), Vector3.new(x, y, hz + 0.1), "c1", -0.2)
					vox("EarTip", Vector3.new(0.5, 0.42, 0.55), Vector3.new(x + sx * 0.55, y - 0.18, hz + 0.1), "c1", -0.7)
					if full then
						vox("EarInner", Vector3.new(0.55, 0.3, 0.1), Vector3.new(x + sx * 0.05, y - 0.02, hz + 0.1 - 0.35), "light", 0.3)
					end
				end
			end
		end
	elseif fTop == 2 then -- horns / antlers
		local antlers = varTop == 1 or longBody
		if antlers and fits(10) then
			for _, sx in ipairs({ -1, 1 }) do
				local x0 = F.c.X + sx * math.min(hiW - 0.2, 0.3 * fw)
				local y0 = if crowned then crownTop - 0.2 else headTop
				vox("Antler", Vector3.new(0.34, 0.8, 0.34), Vector3.new(x0, y0 + 0.4, hz + 0.1), "horn", -0.6)
				vox("Antler", Vector3.new(0.34, 0.8, 0.34), Vector3.new(x0 + sx * 0.3, y0 + 1.1, hz + 0.1), "horn", -0.4)
				vox("Antler", Vector3.new(0.3, 0.7, 0.3), Vector3.new(x0 + sx * 0.55, y0 + 1.75, hz + 0.1), "horn", -0.2)
				vox("AntlerTine", Vector3.new(0.3, 0.3, 0.8), Vector3.new(x0 + sx * 0.3, y0 + 1.2, hz - 0.35), "horn", 0)
				vox("AntlerTine", Vector3.new(0.6, 0.3, 0.3), Vector3.new(x0 + sx * 0.95, y0 + 1.5, hz + 0.1), "horn", 0.2)
			end
		elseif fits(4) then
			local full = fits(6)
			for _, sx in ipairs({ -1, 1 }) do
				local x0 = F.c.X + sx * math.min(hiW - 0.25, 0.3 * fw)
				if crowned then
					x0 = F.c.X + sx * math.max(hiW - 0.25, 0.21 * fw + 0.6)
				end
				vox("Horn", Vector3.new(0.6, 0.6, 0.6), Vector3.new(x0, headTop + 0.28, hz), "horn", 0.4)
				vox("Horn", Vector3.new(0.46, 0.55, 0.46), Vector3.new(x0 + sx * 0.25, headTop + 0.82, hz), "horn", 0)
				if full then
					vox("HornTip", Vector3.new(0.34, 0.45, 0.34), Vector3.new(x0 + sx * 0.5, headTop + 1.28, hz + 0.05), "horn", -0.7)
				end
			end
		end
	elseif fTop == 3 then -- antennae with glowing tips
		local both = fits(6) and not (crowned and fw < 3)
		if both or fits(3) then
			local sides = if both then { -1, 1 } else { 1 }
			for _, sx in ipairs(sides) do
				local x = F.c.X + sx * math.min(hiW - 0.15, (if both then 0.24 else 0.3) * fw)
				if crowned then
					x = F.c.X + sx * math.max(math.min(hiW - 0.15, 0.3 * fw), 0.21 * fw + 0.4)
				end
				vox("AntennaStalk", Vector3.new(0.2, 0.75, 0.2), Vector3.new(x, headTop + 0.37, hz), nil, 0, STALK)
				vox("AntennaStalk", Vector3.new(0.2, 0.65, 0.2), Vector3.new(x + sx * 0.18, headTop + 1.0, hz), nil, 0, STALK)
				neon(vox("AntennaBulb", Vector3.new(0.5, 0.5, 0.5), Vector3.new(x + sx * 0.3, headTop + 1.5, hz), "glow", 0.4))
			end
		end
	elseif fTop == 4 then -- spikes along the back ridge
		local list
		if upright then
			local zb = bBack(T)
			list = { { Vector3.new(0, T.c.Y + 0.3 * T.s.Y, zb), 1.1 }, { Vector3.new(0, T.c.Y - 0.05 * T.s.Y, zb), 0.95 }, { Vector3.new(0, T.c.Y - 0.35 * T.s.Y, zb), 0.8 } }
			if Hd then
				list[3] = { Vector3.new(0, Hd.c.Y + 0.1 * Hd.s.Y, bBack(Hd)), 0.9 }
			end
		else
			local yt = bTop(T)
			list = { { Vector3.new(0, yt, T.c.Z - 0.25 * T.s.Z), 1.1 }, { Vector3.new(0, yt, T.c.Z + 0.05 * T.s.Z), 1.0 }, { Vector3.new(0, yt, T.c.Z + 0.33 * T.s.Z), 0.8 } }
		end
		for _, sd in ipairs(list) do
			if fits(2) then
				spike("Spike", sd[1], if upright then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0), sd[2], "c2", -0.2)
			end
		end
	elseif fTop == 5 then
		if varTop == 0 then -- stepped dorsal fin + side ear-fins
			local onTorso = not upright
			local baseY = if onTorso then bTop(T) else headTop
			local zc = if onTorso then T.c.Z else (if crowned then hz + 0.45 * hiD else hz)
			local n = if fits(5) then 3 elseif fits(2) then 2 else 0
			local fins = { { 0.7, 1.7, 0 }, { 0.6, 1.15, 0.3 }, { 0.5, 0.6, 0.55 } }
			local y = baseY
			for i = 1, n do
				local f = fins[i]
				vox("Fin", Vector3.new(0.36, f[1], f[2]), Vector3.new(F.c.X, y + f[1] / 2, zc + f[3]), "c2", -0.2 * i + 0.2)
				y += f[1]
			end
			if fits(2) then
				for _, sx in ipairs({ -1, 1 }) do
					vox("SideFin", Vector3.new(0.6, 0.8, 0.9), Vector3.new(F.c.X + sx * (fw / 2 + 0.28), F.c.Y + 0.1 * fh, hz + 0.2), "c2", -0.3)
				end
			end
		else -- mohawk: graduated cubes front-to-back
			local n = if fits(4) then 4 elseif fits(2) then 2 else 0
			local hs = { 0.9, 1.15, 0.95, 0.7 }
			for i = 1, n do
				local zf = -0.6 + (i - 1) * 0.4
				if crowned then
					zf = 0.35 + (i - 1) * 0.2
				end
				local h = hs[i]
				vox("Crest", Vector3.new(0.5, h, 0.55), Vector3.new(F.c.X, headTop + h / 2, hz + zf * hiD), "c2", if i % 2 == 0 then -0.4 else 0.1)
			end
		end
	elseif fTop == 6 then
		if varTop == 0 then -- leaf sprout: 2-cube stem + 2 leaves
			local full = fits(5)
			if full or fits(3) then
				local x = F.c.X + (if crowned then 0.3 * fw else 0)
				local z = hz + 0.1 * hiD
				vox("Stem", Vector3.new(0.26, 0.55, 0.26), Vector3.new(x, headTop + 0.27, z), "leaf", -0.8)
				vox("Stem", Vector3.new(0.26, 0.5, 0.26), Vector3.new(x, headTop + 0.8, z), "leaf", -0.6)
				vox("Leaf", Vector3.new(1.0, 0.24, 0.65), Vector3.new(x + 0.6, headTop + 1.05, z), "leaf", 0.2)
				if full then
					vox("Leaf", Vector3.new(0.9, 0.24, 0.6), Vector3.new(x - 0.55, headTop + 0.85, z), "leaf", -0.2)
					vox("LeafTip", Vector3.new(0.4, 0.24, 0.4), Vector3.new(x + 1.2, headTop + 1.25, z), "leaf", 0.6)
				end
			end
		elseif not isDivine and fits(4) then -- floating square ring in the species' accent colour
			squareRing("Ring", Vector3.new(F.c.X, (if crowned then crownTop else headTop) + 0.75, hz), 0.26 * fw + 0.2, nil, "glow")
		end
	end

	------------------------------------------------------------------
	-- Extra features (optional)
	------------------------------------------------------------------
	local cheeks = false
	local tailAnchor = if upright then Vector3.new(0, T.c.Y - 0.22 * T.s.Y, bBack(T)) else Vector3.new(0, bTop(T) - 0.45, bBack(T))
	if fExtra == 1 then -- stepped cube tail with a tuft
		if legMode ~= "float" and fits(3) then
			local a = tailAnchor
			vox("Tail", Vector3.new(0.55, 0.55, 0.9), a + Vector3.new(0, 0, 0.4), "c1", -0.4)
			vox("Tail", Vector3.new(0.45, 0.45, 0.75), a + Vector3.new(0, 0.38, 1.05), "c1", -0.1)
			vox("TailTip", Vector3.new(0.75, 0.8, 0.75), a + Vector3.new(0, 0.9, 1.45), "c2", 0)
		end
	elseif fExtra == 2 then -- stepped feather wings
		local n = if fits(6) then 3 elseif fits(4) then 2 else 0
		if n > 0 then
			local y0, z0, x0
			if upright then
				y0, z0, x0 = T.c.Y + 0.05 * T.s.Y, bBack(T) + 0.15, 0.75
			else
				y0, z0, x0 = bTop(T) - 0.2, T.c.Z - 0.1 * T.s.Z, T.s.X / 2 + 0.1
			end
			local plates = { { 1.3, 1.5, 0, 0.3, "light", 0.2 }, { 1.1, 1.2, 1.05, 0.75, "c1", 0 }, { 0.9, 0.9, 1.95, 1.1, "c2", -0.2 } }
			for _, sx in ipairs({ -1, 1 }) do
				for i = 1, n do
					local pl = plates[i]
					vox("Wing", Vector3.new(pl[1], pl[2], 0.3), Vector3.new(sx * (x0 + pl[1] / 2 + pl[3] - 0.25), y0 + pl[4], z0 + 0.05 * i), pl[5], pl[6])
				end
			end
		end
	elseif fExtra == 3 then -- spots / patches (cow-like pixel patches)
		for j = 1, 5 do
			if fits(1) then
				local sz = 0.8 + rnd() * 0.6
				if j <= 4 then
					local sx = if j % 2 == 0 then 1 else -1
					local y = T.c.Y + (rnd() * 2 - 1) * (ih(T) - sz / 2) * 0.8
					local z = T.c.Z + (rnd() * 2 - 1) * (id(T) - sz / 2) * 0.8
					vox("Spot", Vector3.new(0.12, sz, sz * 1.15), Vector3.new(sx * (T.s.X / 2 + 0.03), y, z), "c2", if j <= 2 then 0 else -0.4)
				elseif upright then
					vox("Spot", Vector3.new(sz, sz, 0.12), Vector3.new((rnd() - 0.5) * T.s.X * 0.4, T.c.Y + 0.15 * T.s.Y, bBack(T) + 0.03), "c2", 0)
				else
					vox("Spot", Vector3.new(sz * 1.1, 0.12, sz * 1.2), Vector3.new((rnd() - 0.5) * T.s.X * 0.4, bTop(T) + 0.03, T.c.Z + (rnd() - 0.3) * T.s.Z * 0.4), "c2", 0)
				end
			end
		end
	elseif fExtra == 4 then
		if varExtra == 0 then -- stepped shell
			if fits(3) then
				if upright then
					local zb = bBack(T)
					vox("Shell", Vector3.new(T.s.X * 0.88, T.s.Y * 0.85, 0.6), Vector3.new(0, T.c.Y, zb + 0.25), "c2", 0)
					vox("Shell", Vector3.new(T.s.X * 0.56, T.s.Y * 0.55, 0.4), Vector3.new(0, T.c.Y, zb + 0.7), "c2", 0.4)
					vox("ShellRim", Vector3.new(T.s.X * 0.92, 0.3, 0.7), Vector3.new(0, T.c.Y - T.s.Y * 0.42, zb + 0.25), "c2", -0.8)
				else
					local yt = bTop(T)
					vox("Shell", Vector3.new(T.s.X * 0.92, 0.6, T.s.Z * 0.82), Vector3.new(0, yt + 0.25, T.c.Z + 0.1), "c2", 0)
					vox("Shell", Vector3.new(T.s.X * 0.6, 0.45, T.s.Z * 0.55), Vector3.new(0, yt + 0.75, T.c.Z + 0.1), "c2", 0.45)
					vox("ShellRim", Vector3.new(T.s.X + 0.14, 0.3, T.s.Z * 0.88), Vector3.new(0, yt - 0.1, T.c.Z + 0.1), "c2", -0.8)
				end
			end
		else -- crystal pack: glowing 2-cube crystals
			local list
			if upright then
				local zb = bBack(T)
				list = { { Vector3.new(0, T.c.Y + 0.1 * T.s.Y, zb), 1.3 }, { Vector3.new(-0.3 * T.s.X, T.c.Y - 0.15 * T.s.Y, zb), 0.95 }, { Vector3.new(0.3 * T.s.X, T.c.Y - 0.1 * T.s.Y, zb), 1.05 } }
			else
				local yt = bTop(T)
				list = { { Vector3.new(0, yt, T.c.Z + 0.05 * T.s.Z), 1.3 }, { Vector3.new(-0.25 * T.s.X, yt, T.c.Z + 0.3 * T.s.Z), 0.95 }, { Vector3.new(0.25 * T.s.X, yt, T.c.Z - 0.2 * T.s.Z), 1.05 } }
			end
			for _, cd in ipairs(list) do
				if fits(2) then
					spike("Crystal", cd[1], if upright then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0), cd[2] * 1.2, "glow", 0)
				end
			end
		end
	elseif fExtra == 5 then
		if varExtra == 0 then
			if Hd and fits(3) then -- lion-like mane framing the head
				vox("Mane", Vector3.new(Hd.s.X + 0.9, Hd.s.Y + 0.7, 0.8), Vector3.new(Hd.c.X, Hd.c.Y - 0.05, Hd.c.Z + 0.2 * Hd.s.Z), "c2", 0)
				vox("Mane", Vector3.new(Hd.s.X * 0.7, 0.5, Hd.s.Z * 0.45), Vector3.new(Hd.c.X, bTop(Hd) + 0.2, Hd.c.Z + 0.25 * Hd.s.Z), "c2", 0.4)
				vox("ManeChin", Vector3.new(Hd.s.X * 0.55, 0.45, 0.7), Vector3.new(Hd.c.X, bBottom(Hd) - 0.12, fz + 0.45), "c2", -0.5)
			elseif not Hd and fits(2) then -- fluffy cheeks
				cheeks = true
				for _, sx in ipairs({ -1, 1 }) do
					vox("Cheek", Vector3.new(0.9, 0.8, 0.5), Vector3.new(F.c.X + sx * (fiw - 0.35), F.c.Y - 0.12 * fh, fz - 0.12), "light", 0)
				end
			end
		else -- big fish tail fin
			if fits(4) then
				local a = tailAnchor
				vox("TailStalk", Vector3.new(0.7, 0.7, 1.0), a + Vector3.new(0, 0, 0.45), "c1", -0.3)
				vox("TailFin", Vector3.new(0.3, 1.1, 0.9), a + Vector3.new(0, 0.6, 1.25), "c2", 0)
				vox("TailFin", Vector3.new(0.3, 0.9, 0.8), a + Vector3.new(0, -0.5, 1.2), "c2", -0.4)
				vox("TailFinTip", Vector3.new(0.3, 0.6, 0.6), a + Vector3.new(0, 1.25, 1.6), "c2", 0.4)
			end
		end
	end

	------------------------------------------------------------------
	-- Pattern (optional)
	------------------------------------------------------------------
	if fPattern == 1 then -- stripes
		for _, zf in ipairs({ -0.45, 0, 0.45 }) do
			if fits(1) then
				if upright then
					local y = T.c.Y + zf * 0.7 * T.s.Y
					vox("Stripe", Vector3.new(T.s.X + 0.08, 0.36, T.s.Z - 2 * T.p + 0.08), Vector3.new(T.c.X, y, T.c.Z), "c2", -0.2)
				else
					local hgt = T.s.Y * 0.7
					vox("Stripe", Vector3.new(T.s.X + 0.08, hgt + 0.04, 0.42), Vector3.new(T.c.X, bTop(T) - hgt / 2 + 0.04, T.c.Z + zf * id(T) * 1.1), "c2", -0.2)
				end
			end
		end
	elseif fPattern == 2 then -- belly patch
		if fits(1) then
			if upright then
				local h = if Hd then 0.62 * T.s.Y else 0.3 * T.s.Y
				local y = if Hd then T.c.Y - 0.08 * T.s.Y else T.c.Y - 0.3 * T.s.Y
				vox("Belly", Vector3.new(math.min(0.6 * T.s.X, 2 * iw(T) - 0.2), h, 0.12), Vector3.new(T.c.X, y, bFront(T) - 0.04), "light", 0)
			else
				vox("Belly", Vector3.new(0.66 * T.s.X, 0.12, 0.72 * T.s.Z), Vector3.new(T.c.X, bBottom(T) - 0.04, T.c.Z), "light", 0)
				if fits(1) then
					vox("Chest", Vector3.new(0.6 * T.s.X, 0.6 * T.s.Y, 0.12), Vector3.new(T.c.X, T.c.Y - 0.1 * T.s.Y, bFront(T) - 0.04), "light", 0)
				end
			end
		end
	elseif fPattern == 3 then -- two-tone: lower band of the torso in the accent colour
		if fits(1) then
			local h = 0.4 * T.s.Y
			vox("TwoTone", Vector3.new(T.s.X + 0.06, h, T.s.Z + 0.06 - (if round then 2 * T.p else 0)), Vector3.new(T.c.X, bBottom(T) + h / 2 - 0.02, T.c.Z), "c2", -0.1)
		end
	end

	------------------------------------------------------------------
	-- Small optional details
	------------------------------------------------------------------
	if upright and fits(4) then -- stubby arms with light paws
		for _, sx in ipairs({ -1, 1 }) do
			local ax = sx * (T.s.X / 2 + 0.35)
			local top = if Hd then bTop(T) - 0.2 else T.c.Y + 0.25 * T.s.Y
			local ay = top - 0.75
			local az = T.c.Z - 0.1
			vox("Arm", Vector3.new(0.7, 1.5, 0.8), Vector3.new(ax, ay, az), if fPattern == 3 then "c2" else "c1", -0.5)
			vox("Hand", Vector3.new(0.78, 0.5, 0.88), Vector3.new(ax, ay - 0.95, az - 0.04), "light", 0)
		end
	end
	if not cheeks and snoutKind ~= "croc" and snoutKind ~= "beak" and fits(2) then
		local bx = math.min(0.36 * fw, fiw - 0.35)
		local by = eyeY - 0.75 * e
		for _, sx in ipairs({ -1, 1 }) do
			vox("Blush", Vector3.new(0.6, 0.3, 0.1), Vector3.new(F.c.X + sx * bx, by, fz - 0.05), nil, 0, BLUSH)
		end
	end
	if mouthPos then
		if #name % 2 == 0 then
			if fits(2) then
				for _, sx in ipairs({ -1, 1 }) do
					vox("Fang", Vector3.new(0.2, 0.3, 0.14), mouthPos + Vector3.new(sx * 0.22, -0.1, -0.02), nil, 0, TOOTH)
				end
			end
		elseif fits(1) then
			vox("Tongue", Vector3.new(0.34, 0.22, 0.14), mouthPos + Vector3.new(0.08, -0.1, -0.02), nil, 0, TONGUE)
		end
	end
	-- darker bottom pixel row on the torso (skipped for two-tone, which already has a band)
	if fPattern ~= 3 and fits(1) then
		vox("Underside", Vector3.new(T.s.X - 2 * T.p + 0.04, 0.3, T.s.Z - 2 * T.p + 0.04), Vector3.new(T.c.X, bBottom(T) + 0.14, T.c.Z), "c1", -1.1)
	end
	-- toe pixels on biped feet
	if legMode == "two" and fits(2) then
		for _, L in ipairs(legs) do
			local ft = L.extras[1]
			if ft then
				local toe = part("Block", "Toes", Vector3.new(ft.Size.X - 0.1, 0.22, 0.1), CFrame.new(ft.Position.X, 0.14, ft.Position.Z - ft.Size.Z / 2 - 0.04), nil, "light", -0.2)
				table.insert(L.extras, toe)
			end
		end
	end
	-- light highlight pixels on the top of the head / back
	for j = 1, 2 do
		if fits(1) then
			local R = if j == 1 then F else T
			if R == F and j == 2 then
				break
			end
			local ps = 0.5
			local x = R.c.X + (rnd() * 2 - 1) * (iw(R) - ps) * 0.8
			local z = R.c.Z + (rnd() * 2 - 1) * (id(R) - ps) * 0.8
			if j == 1 then
				x = R.c.X + (if rnd() < 0.5 then -1 else 1) * (iw(R) - ps / 2 - 0.05)
				z = R.c.Z + id(R) * 0.3
			end
			vox("Pixel", Vector3.new(ps, 0.08, ps), Vector3.new(x, bTop(R) + 0.02, z), "c1", 1.1)
		end
	end
	-- pixel-art noise: a few lighter / darker cube pixels on the torso sides and head sides
	for j = 1, 8 do
		if not fits(1) then
			break
		end
		local sx = if j % 2 == 0 then 1 else -1
		local onHead = Hd ~= nil and j >= 7
		local R = if onHead then (Hd :: Box) else T
		local ps = 0.42 + rnd() * 0.12
		local y = R.c.Y + (rnd() * 2 - 1) * (ih(R) - ps) * 0.85
		local z = R.c.Z + (rnd() * 2 - 1) * (id(R) - ps) * 0.85
		if onHead then
			y = R.c.Y + (rnd() - 0.1) * ih(R) * 0.6
			z = R.c.Z + rnd() * id(R) * 0.7
		end
		vox("Pixel", Vector3.new(0.08, ps, ps), Vector3.new(R.c.X + sx * (R.s.X / 2 + 0.02), y, z), "c1", if j % 3 == 0 then 0.7 else -0.9)
	end

	------------------------------------------------------------------
	-- Paint body-coloured parts: base palette -> rarity accents -> mutation
	------------------------------------------------------------------
	local base = {
		c1 = col1,
		c2 = col2,
		light = col1:Lerp(WHITE, 0.55),
		horn = HORN,
		hoof = col2:Lerp(BLACK, 0.45),
		beak = BEAK,
		glow = col2:Lerp(WHITE, 0.3),
		leaf = LEAF,
	}
	-- rarity accent override for c2 (kept through Silver/Gold/Ruby/Frost mutations)
	local accent: ((number) -> (Color3, Enum.Material))? = nil
	if isSecret then
		accent = function()
			return SECRET_DARK, Enum.Material.Plastic
		end
	elseif isAncient then
		accent = function()
			return BRONZE, Enum.Material.Plastic -- studded bronze (Metal hides studs)
		end
	elseif isCosmic then
		accent = function(i: number)
			return if i % 2 == 0 then COSMIC_A else COSMIC_B, Enum.Material.Neon
		end
	elseif isEthereal then
		base.c2 = col2:Lerp(ETHEREAL_CYAN, 0.55)
		base.light = col1:Lerp(ETHEREAL_CYAN, 0.6)
	elseif isEternal then
		accent = function()
			return Color3.fromHex("ffe680"), Enum.Material.Plastic -- studded gold (Foil hides studs)
		end
	end

	for i, entry in ipairs(colored) do
		local p: BasePart, role: string, sh: number = entry[1], entry[2], entry[3]
		local isAccentRole = role == "c2"
		if mut == 5 then
			local off = (p.Position.Y / 8 + p.Position.X * 0.04 + (if role == "c2" then 0.08 else 0)) % 1
			p:SetAttribute("HueOffset", off)
			p.Color = shade(Color3.fromHSV(off, if role == "light" then 0.45 else 0.8, 1), sh)
			p.Material = if role == "glow" then Enum.Material.Neon else Enum.Material.Plastic
			table.insert(rainbowTagged, p)
		elseif mut == 1 then
			p.Color = shade(base[role] or col1, sh)
			if isAccentRole and accent then
				local c, mat = accent(i)
				p.Color = shade(c, sh * 0.6)
				p.Material = mat
				if isAncient or isEternal then
					p.Reflectance = 0.1 -- metallic sheen on the studded Plastic accent
				end
			end
		else
			local pal = MUT[mut]
			local key = if role == "leaf" or role == "beak" then "c2"
				elseif role == "horn" then "light"
				elseif role == "hoof" then "c2"
				else role
			local c = pal[key] or pal.c1
			if role == "hoof" then
				c = shade(c, -1.2)
			end
			p.Color = shade(c, sh)
			p.Material = pal.mat
			if pal.reflect then
				p.Reflectance = pal.reflect
			end
			if pal.transparency then
				p.Transparency = pal.transparency
			end
			if role == "c2" and pal.c2mat then
				p.Material = pal.c2mat
				p.Transparency = pal.c2transparency or 0
			end
			if isAccentRole and accent then
				local ac, mat = accent(i)
				p.Color = shade(ac, sh * 0.6)
				p.Material = mat
				p.Transparency = 0
				if isAncient or isEternal then
					p.Reflectance = 0.1
				end
			end
		end
		if role == "glow" and mut ~= 5 then
			p.Material = Enum.Material.Neon
			p.Transparency = 0
		end
		if isEthereal then
			p.Transparency = math.max(p.Transparency, 0.35)
		end
	end
	-- mutated creatures are fully recoloured (gold cow / silver lion look): blush + mouth bits follow
	if mut == 2 or mut == 3 or mut == 4 or mut == 6 then
		local pal = MUT[mut]
		for _, p in ipairs(model:GetChildren()) do
			if p:IsA("BasePart") and (p.Name == "Blush" or p.Name == "Tongue") then
				p.Color = shade(pal.light, -0.3)
				p.Material = pal.mat
			end
		end
	end

	-- Secret: dark sclera + red glowing pupils
	if isSecret then
		for _, w in ipairs(whites) do
			w.Color = SECRET_DARK
		end
		for _, p in ipairs(pupils) do
			p.Color = SECRET_EYE
			p.Material = Enum.Material.Neon
		end
		if pupils[1] then
			light(pupils[1], SECRET_EYE, 6, 1.2)
		end
	end

	for _, p in ipairs(rainbowTagged) do
		CollectionService:AddTag(p, "Rainbow")
	end

	-- rarity particles / lights + mutation extras (shared with 3D meshes, see addTierFx)
	addTierFx(root, body, rarity, mut)

	------------------------------------------------------------------
	-- Joints
	------------------------------------------------------------------
	local bodyWeld = Instance.new("Weld")
	bodyWeld.Name = "BodyWeld"
	bodyWeld.Part0 = root
	bodyWeld.Part1 = body
	bodyWeld.C0 = root.CFrame:Inverse() * body.CFrame
	bodyWeld.C1 = CFrame.new()
	bodyWeld.Parent = body

	for _, L in ipairs(legs) do
		local lw = Instance.new("Weld")
		lw.Name = "LegWeld"
		lw.Part0 = body
		lw.Part1 = L.leg
		lw.C0 = body.CFrame:Inverse() * L.hip
		lw.C1 = L.leg.CFrame:Inverse() * L.hip
		lw:SetAttribute("LegIndex", L.index)
		lw:SetAttribute("Phase", L.phase)
		lw.Parent = L.leg
		for _, ex in ipairs(L.extras) do
			local wc = Instance.new("WeldConstraint")
			wc.Part0 = L.leg
			wc.Part1 = ex
			wc.Parent = ex
		end
	end
	for _, p in ipairs(toBody) do
		local wc = Instance.new("WeldConstraint")
		wc.Part0 = body
		wc.Part1 = p
		wc.Parent = p
	end
	for _, p in ipairs(toRoot) do
		local wc = Instance.new("WeldConstraint")
		wc.Part0 = root
		wc.Part1 = p
		wc.Parent = p
	end

	model.PrimaryPart = root
	root.PivotOffset = CFrame.new(0, -root.Size.Y / 2, 0) -- pivot = feet centre, facing -Z
	model:SetAttribute("PartCount", count)
	if count > MAX_PARTS then
		warn(("[MonsterBuilder] %s uses %d parts (> %d)"):format(name, count, MAX_PARTS))
	end

	-- bake rarity size
	local RSCALE = { [5] = 1.15, [6] = 1.25, [7] = 1.28, [8] = 1.3, [9] = 1.32, [10] = 1.32, [11] = 1.35, [12] = 1.4 }
	local rs = RSCALE[rarity]
	if rs then
		scaleKeepFeet(model, rs)
	end

	return model
end

------------------------------------------------------------------------
-- v12 3D MESHES: Build returns the imported Meshy mesh of a species when ReplicatedStorage.MonsterMeshes has one
-- (Shared/MonsterMeshes.luau: same Root / Body / pivot / facing convention, attribute IsMesh = true, no legs),
-- otherwise the voxel model above. BuildVoxel always builds the voxel model.
------------------------------------------------------------------------
MonsterBuilder.BuildVoxel = buildVoxel

-- size of the voxel model (mutation 1, rarity size baked in) without Root / aura / crown / halo: the 3D mesh of
-- the species is scaled to the same height (and at most 1.25 x the footprint). Cached per species.
local dimsCache: { [number]: { h: number, w: number, d: number } } = {}
local DIMS_SKIP = { Root = true, Aura = true, CrownBand = true, CrownProng = true, CrownGem = true, Halo = true }
-- everything the block shape of a species depends on
function MonsterBuilder.ShapeKey(s: number): string
	local sp = Config.Species[s]
	local f = type(sp) == "table" and type(sp.feat) == "table" and sp.feat or {}
	local t = { tostring(sp and sp.name), tostring(sp and sp.rarity) }
	for _, k in ipairs({ "body", "eyes", "top", "extra", "legs", "pattern" }) do
		table.insert(t, tostring(f[k]))
	end
	return table.concat(t, ",")
end

function MonsterBuilder.VoxelDims(s: number): { h: number, w: number, d: number }
	local si = int(s, 1)
	local c = dimsCache[si]
	if c then
		return c
	end
	-- the sizes are stored (building a block model only to measure it costs milliseconds); a species whose shape
	-- changed since then is measured as before. Refresh the table: tests/perf/run.sh --dims
	local known = VoxelSizes[si]
	if known and known[4] == MonsterBuilder.ShapeKey(si) then
		c = { h = known[1], w = known[2], d = known[3] }
		dimsCache[si] = c
		return c
	end
	local model = buildVoxel(si, 1)
	local pivot = model:GetPivot()
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and not DIMS_SKIP[d.Name] and d.Transparency < 0.99 then
			local cf = pivot:ToObjectSpace(d.CFrame)
			local hx, hy, hz = d.Size.X / 2, d.Size.Y / 2, d.Size.Z / 2
			for _, sx in ipairs({ -1, 1 }) do
				for _, sy in ipairs({ -1, 1 }) do
					for _, sz in ipairs({ -1, 1 }) do
						local p = cf * Vector3.new(sx * hx, sy * hy, sz * hz)
						lo = Vector3.new(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
						hi = Vector3.new(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
					end
				end
			end
		end
	end
	model:Destroy()
	c = if lo.X <= hi.X then { h = math.max(0.5, hi.Y), w = hi.X - lo.X, d = hi.Z - lo.Z } else { h = 7, w = 4, d = 4 }
	dimsCache[si] = c
	return c
end

local MESH_HELPERS = {
	dims = MonsterBuilder.VoxelDims,
	fx = addTierFx,
	mut = function(m: number)
		return MUT[m]
	end,
	rarityColor = rarityColor,
	mutationColor = mutationColor,
}
MonsterBuilder.MeshHelpers = MESH_HELPERS

local Meshes: any = nil -- nil = not tried, false = unavailable
local meshWarned = false
local function getMeshes(): any
	if Meshes == nil then
		local mod = script.Parent:FindFirstChild("MonsterMeshes")
		local ok, res = false, nil
		if mod then
			ok, res = pcall(require, mod)
		end
		Meshes = if ok and type(res) == "table" then res else false
	end
	return Meshes or nil
end

function MonsterBuilder.HasMesh(s: number): boolean
	local mm = getMeshes()
	return mm ~= nil and Config.UseMeshes ~= false and mm.Has(int(s, 1))
end

-- far = true: keep the hidden low-triangle version of a 3D mesh, if the pack has one (MonsterMeshes.FarRig / ShowFar)
function MonsterBuilder.Build(s: number, m: number?, far: boolean?): Model
	if Config.UseMeshes ~= false then
		local mm = getMeshes()
		if mm then
			local ok, model = pcall(mm.Build, int(s, 1), m, MESH_HELPERS, far)
			if ok and typeof(model) == "Instance" then
				return model
			elseif not ok and not meshWarned then
				meshWarned = true
				warn("[MonsterBuilder] 3D mesh build failed, using the voxel model:", model)
			end
		end
	end
	return buildVoxel(s, m)
end

------------------------------------------------------------------------
-- Voxel egg (catch reveal): 13 stepped layers ~6.5 studs tall in the species colour with the monster's own skin
-- pattern in colour2 and a top cap in the rarity colour (mutation palette when m > 1). PrimaryPart "Root" (invisible, anchored) at the bottom centre;
-- pivot = bottom centre. All parts anchored, CanCollide / CanQuery / CanTouch false. < 90 parts.
------------------------------------------------------------------------
function MonsterBuilder.BuildEgg(s: number, m: number?): Model
	local species = type(Config.Species) == "table" and Config.Species or {}
	local si = int(s, 1)
	local sp = species[si] or species[1] or {}
	if type(sp) ~= "table" then
		sp = {}
	end
	local mut = math.clamp(int(m, 1), 1, 6)
	local rarity = math.clamp(int(sp.rarity, 1), 1, 12)
	local c1 = toColor(sp.color, Color3.fromHex("ffffff"))
	local c2 = toColor(sp.color2, c1:Lerp(Color3.new(0, 0, 0), 0.5))
	-- the pattern has to be readable from far: colour2 at least a third lighter or darker than colour
	local h1, s1 = c1:ToHSV()
	local l1 = 0.3 * c1.R + 0.59 * c1.G + 0.11 * c1.B
	local l2 = 0.3 * c2.R + 0.59 * c2.G + 0.11 * c2.B
	if math.abs(l1 - l2) < 0.3 then
		c2 = if l1 > 0.42 then c2:Lerp(Color3.fromHSV(h1, math.min(1, s1 + 0.15), 0.12), 0.72) else c2:Lerp(WHITE, 0.55)
	end
	local c3 = rarityColor(rarity)
	do
		local _, s3, v3 = c3:ToHSV()
		if s3 < 0.15 or v3 < 0.25 then
			c3 = Color3.fromHex("ffd23f") -- grey / black rarity colours -> gold cap
		end
	end
	local mat1, mat2 = Enum.Material.Plastic, Enum.Material.Plastic
	local tr1, tr2 = 0, 0
	local pal = MUT[mut]
	if pal then
		c1, c2, c3 = pal.c1, pal.c2, pal.light
		mat1, mat2 = pal.mat, pal.c2mat or pal.mat
		tr1 = pal.transparency or 0
		tr2 = pal.c2transparency or tr1
	end

	local model = Instance.new("Model")
	model.Name = tostring(sp.name or "Monster") .. " Egg"
	model:SetAttribute("Species", si)
	model:SetAttribute("Mutation", mut)

	local count = 0
	local hueParts = {}
	local function block(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, tr: number): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Transparency = tr
		lego(p) -- v8: Plastic + Studs on all six faces
		if mat == Enum.Material.Neon then
			p.Material = mat
		end
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = true
		if pal and pal.reflect then
			p.Reflectance = pal.reflect
		end
		p.Parent = model
		count += 1
		return p
	end

	local root = block("Root", Vector3.new(1, 0.2, 1), CFrame.new(0, 0.1, 0), WHITE, Enum.Material.Plastic, 1)
	root.CastShadow = false

	-- v27: rounder egg. 13 layers of THREE crossed blocks (an eight-sided outline) that wear the monster's own skin:
	-- pattern 1 = zigzag stripes, 2 / 3 = light belly half, else big patches all round. Horned monsters have a horned egg.
	-- The number and order of the parts depend on the species only, never on the mutation (EggShow paints part by part).
	local feat = if type(sp.feat) == "table" then sp.feat else {}
	local pattern = int(feat.pattern, 0)
	local LAYERS, LH, R, C = 13, 0.48, 2.42, 0.42
	local ARM, MID = 0.46, 0.75 -- short side of the crossed blocks, side of the middle block (of the layer's width)
	local BAND = if pattern == 2 or pattern == 3 then 5 else 3 -- layers 1..BAND in colour2
	local radii = {}
	for i = 1, LAYERS do
		local t = (i - 0.5) / LAYERS
		local u = if t < C then (t - C) / C else (t - C) / (1 - C)
		local r = R * math.sqrt(math.max(0, 1 - u * u * 0.9))
		radii[i] = math.max(0.6, math.floor(r / 0.1 + 0.5) * 0.1)
		local y = (i - 0.5) * LH
		local w = radii[i] * 2
		local col, mat, tr = c1, mat1, tr1
		if i <= BAND or (pattern == 1 and (i == 6 or i == 9)) then
			col, mat, tr = c2, mat2, tr2
		elseif i == LAYERS then
			col = c3
		end
		table.insert(hueParts, block("Shell", Vector3.new(w, LH, w * ARM), CFrame.new(0, y, 0), shade(col, -0.12), mat, tr))
		table.insert(hueParts, block("Shell", Vector3.new(w * ARM, LH, w), CFrame.new(0, y, 0), col, mat, tr))
		table.insert(hueParts, block("Shell", Vector3.new(w * MID, LH, w * MID), CFrame.new(0, y, 0), shade(col, -0.05), mat, tr))
	end
	table.insert(hueParts, block("Cap", Vector3.new(radii[LAYERS] * 1.15, 0.3, radii[LAYERS] * 1.15), CFrame.new(0, LAYERS * LH + 0.14, 0), shade(c3, 0.35), mat1, tr1))

	-- a block of skin on layer li at eighth k (0..7; even = a flat side, odd = a corner), h layers high
	local seed = (si * 7919) % 1000
	local function skin(name: string, li: number, k: number, w: number, h: number, yOff: number, color: Color3, mat: Enum.Material, tr: number)
		local r = radii[math.clamp(li, 1, LAYERS)]
		local a = (k % 8) * math.pi / 4
		local sx, sz = math.sin(a), -math.cos(a)
		local y = (li - 0.5) * LH + yOff
		if k % 2 == 0 then
			local x, z = math.floor(sx + 0.5), math.floor(sz + 0.5)
			local ww = math.min(w, r * 2 * ARM + 0.08)
			local d = r - 0.25 + 0.07
			local size = if x ~= 0 then Vector3.new(0.5, h * LH, ww) else Vector3.new(ww, h * LH, 0.5)
			table.insert(hueParts, block(name, size, CFrame.new(x * d, y, z * d), color, mat, tr))
		else
			local s = math.min(w, r * MID)
			local d = r * MID - s / 2 + 0.07
			table.insert(hueParts, block(name, Vector3.new(s, h * LH, s), CFrame.new(math.sign(sx) * d, y, math.sign(sz) * d), color, mat, tr))
		end
	end
	-- jagged edges: teeth of colour2 up from the band, and both ways out of the stripes
	for k = 0, 7 do
		if k % 2 == 0 then
			skin("BandTooth", BAND + 1, k, 1.1, 1, 0, c2, mat2, tr2)
		end
		if pattern == 1 then
			skin("BandTooth", if k % 2 == 0 then 7 else 5, k, 0.9, 1, 0, c2, mat2, tr2)
			skin("BandTooth", if k % 2 == 0 then 10 else 8, k, 0.8, 1, 0, c2, mat2, tr2)
		end
	end
	-- round patches (three rows: narrow, wide, narrow), placed so that every side of the turning egg shows one or two
	if pattern ~= 1 then
		local spots = if BAND == 3 then { { 0, 8 }, { 3, 6 }, { 5, 9 }, { 6, 6 }, { 1, 10 } } else { { 1, 9 }, { 4, 10 }, { 6, 8 } }
		for j, q in ipairs(spots) do
			local k, li = q[1] + seed % 8, q[2]
			local w = if j % 2 == 1 then 1.7 else 1.35
			local col = if j == 2 then shade(c2, 0.18) else c2
			skin("Patch", li, k, w, 1, 0, col, mat2, tr2)
			skin("Patch", li + 1, k, w * 0.8, 1, 0, col, mat2, tr2)
			skin("Patch", li - 1, k, w * 0.62, 1, 0, col, mat2, tr2)
		end
	end
	for j = 1, 5 do
		skin("Speckle", BAND + 2 + (seed + j * 3) % (LAYERS - BAND - 4), seed + j * 3, 0.42, 0.8, (j % 3 - 1) * 0.1, shade(c1, if j % 2 == 0 then 0.55 else -0.4), mat1, tr1)
	end
	-- horns (top 2), a crest of spikes (4, 5) or two small ears
	local top = int(feat.top, 0)
	local bone = if pal then c3 elseif top == 2 then Color3.fromHex("efe4c8") else c2
	if top == 4 or top == 5 then
		for i = -1, 1 do
			table.insert(hueParts, block("Crest", Vector3.new(0.4, 0.9 - 0.2 * math.abs(i), 0.55), CFrame.new(0, LAYERS * LH - 0.1 - 0.5 * math.abs(i), i * 0.85), bone, mat1, tr1))
		end
	elseif top >= 1 then
		for _, x in ipairs({ -1, 1 }) do
			table.insert(hueParts, block("Crest", Vector3.new(0.8, 0.6, 0.7), CFrame.new(x * 1.5, 5.05, 0), bone, mat1, tr1))
			table.insert(hueParts, block("Crest", Vector3.new(0.58, 0.6, 0.52), CFrame.new(x * 1.85, 5.55, 0), shade(bone, -0.08), mat1, tr1))
			if top == 2 then
				table.insert(hueParts, block("Crest", Vector3.new(0.36, 0.55, 0.36), CFrame.new(x * 1.98, 6.05, 0), shade(bone, -0.3), mat1, tr1))
			end
		end
	end

	if mut == 5 then
		for i, p in ipairs(hueParts) do
			local off = ((p.Position.Y / 6) + (if p.Name == "Patch" or p.Name == "BandTooth" then 0.5 else 0) + i * 0.01) % 1
			p:SetAttribute("HueOffset", off)
			p.Color = Color3.fromHSV(off, 0.8, 1)
			CollectionService:AddTag(p, "Rainbow")
		end
	end

	local sparkleCol = if mut > 1 then mutationColor(mut) else c1:Lerp(WHITE, 0.5)
	emitter("EggSparkles", hueParts[LAYERS * 2] or root, ColorSequence.new(WHITE, sparkleCol), 6, {
		speed = NumberRange.new(1, 2.5), spread = Vector2.new(180, 180), size = 0.6, accel = Vector3.zero,
	})
	if mut == 3 or mut == 6 then
		light(hueParts[LAYERS * 2] or root, mutationColor(mut), 10, 1)
	end

	model.PrimaryPart = root
	root.PivotOffset = CFrame.new(0, -root.Size.Y / 2, 0) -- pivot = bottom centre
	model:SetAttribute("PartCount", count)
	return model
end

return MonsterBuilder
