-- Snipe for Monsters :: GradeData — the game's COLOUR SCRIPT as pure data + math (no services, no Roblox types).
-- Used by Client/Grade.luau (applies it to Lighting) and by research/renderer (render.py evaluates the same
-- numbers for its preview renders), so the two can never drift apart.
--
-- Colours are hex strings; Compute() returns plain numbers / {r, g, b} arrays (0..1). Grade converts to Color3.
--
-- Pixar colour-script idea (research/LIVING_WORLD.md section c): calm lobby -> focused scope (per-biome grade,
-- far zones melt into the sky = atmospheric perspective) -> peaks at shot / catch / hatch (saturation, contrast,
-- bloom rise ONLY there) -> calm again. Rare reveals DIM the world so the monster is the brightest thing.
local GradeData = {}

----------------------------------------------------------------------------
-- base grades
----------------------------------------------------------------------------
-- Lobby / plots: calm, warm, safe. Atmosphere starts 120 studs out: the plots + the first biome stay crisp, the
-- 17 far biomes of the lane fade toward the sky (depth). Haze kept under 1 so the sky stays SFA-blue.
GradeData.Lobby = {
	tint = "FFFBF4", sat = 0.0, contrast = 0.06, bright = 0.0,
	bloom = 0.15, bloomSize = 18, bloomThreshold = 1.8, rays = 0.03,
	atmColor = "C9DFF5", atmDecay = "9CB8E0", density = 0.24, offset = 0.25, haze = 0.9, glare = 0.12, start = 120,
}

-- Scope mode: the camera dollies right up to the target, so fog starts closer and is denser: biomes BEHIND the
-- target fall off (Brave "light falls off around the subject"); the target itself is < 60 studs away -> crisp.
GradeData.Scope = { density = 0.30, start = 60, haze = 1.0, offset = 0.2 }

-- Per-biome grade while scoped (index = Config.Biomes). tint/sat/contrast/bloom are ABSOLUTE CC/Bloom values;
-- atm = Atmosphere.Color (Decay = atm darkened); dens = extra density on top of GradeData.Scope.density;
-- thr = Bloom.Threshold override (neon biomes bloom their signs). Rule: dark biomes (9, 12, 13, 15, 18) are where
-- rare monsters glow brightest; desaturated biomes (7, 12, 17) make saturated monsters pop. Never so hard that a
-- rarity colour changes name (tints kept >= ~0.82 per channel, Haunted sat -0.18 not -0.25).
GradeData.Biomes = {
	{ name = "Mossy Meadow",    tint = "FFF8EC", sat = 0.05,  contrast = 0.05, atm = "C7E0FA", bloom = 0.15 },
	{ name = "Mushroom Woods",  tint = "F4FFF0", sat = 0.00,  contrast = 0.08, atm = "B8D9C2", bloom = 0.20 },
	{ name = "Jelly Jungle",    tint = "F0FFF4", sat = 0.06,  contrast = 0.06, atm = "A8E0C8", bloom = 0.20 },
	{ name = "Slime Swamp",     tint = "EEF5DC", sat = -0.05, contrast = 0.08, atm = "9DB38A", bloom = 0.15 },
	{ name = "Candy Canyon",    tint = "FFF0F6", sat = 0.06,  contrast = 0.04, atm = "FFD6EC", bloom = 0.20 },
	{ name = "Dusty Dunes",     tint = "FFF1DC", sat = 0.00,  contrast = 0.10, atm = "F2DCA8", bloom = 0.15 },
	{ name = "Frostbite Peaks", tint = "EAF4FF", sat = -0.10, contrast = 0.06, atm = "DCEBFF", bloom = 0.20 },
	{ name = "Bubble Lagoon",   tint = "EAFBFF", sat = 0.06,  contrast = 0.05, atm = "A8E6F5", bloom = 0.20 },
	{ name = "Abyssal Trench",  tint = "D6E4FF", sat = -0.05, contrast = 0.10, atm = "1A3D66", bloom = 0.30, dens = 0.10 },
	{ name = "Crystal Caverns", tint = "EDE6FF", sat = 0.06,  contrast = 0.08, atm = "6C5A99", bloom = 0.35, thr = 1.4 },
	{ name = "Toybox Carnival", tint = "FFF4E6", sat = 0.10,  contrast = 0.06, atm = "FFE6C2", bloom = 0.20 },
	{ name = "Haunted Hollow",  tint = "E0E6FF", sat = -0.18, contrast = 0.12, atm = "4A5A4A", bloom = 0.25, dens = 0.05 },
	{ name = "Lava Lands",      tint = "FFE8D6", sat = 0.05,  contrast = 0.12, atm = "7A3A28", bloom = 0.35, thr = 1.4 },
	{ name = "Blossom Bluffs",  tint = "FFF0F4", sat = 0.05,  contrast = 0.04, atm = "FFE0EA", bloom = 0.20 },
	{ name = "Neon City",       tint = "E6E0FF", sat = 0.10,  contrast = 0.10, atm = "2C2A45", bloom = 0.50, thr = 1.2 },
	{ name = "Cloud Kingdom",   tint = "FFFBEF", sat = -0.05, contrast = 0.03, atm = "FFF4D6", bloom = 0.20 },
	{ name = "Rune Ruins",      tint = "F4F0E0", sat = -0.08, contrast = 0.08, atm = "B8AD8A", bloom = 0.25 },
	{ name = "Cosmic Void",     tint = "E0D6FF", sat = 0.10,  contrast = 0.10, atm = "26124D", bloom = 0.50, thr = 1.2, dens = 0.05 },
}

-- lane geometry (mirrors Config.Layout: LaneStart 0, BiomeLen 110; Grade passes the live values in)
GradeData.LaneStart = 0
GradeData.BiomeLen = 110
GradeData.Blend = 30 -- studs on EACH side of a biome boundary over which two grades cross-fade

----------------------------------------------------------------------------
-- beats: Grade.Push(name) / Grade.Pop(name) / Grade.Flash(name). Values are ADDED on top of the base grade,
-- weighted by the beat's own fade (inT / outT seconds). hold = auto-pop after this many seconds (flashes).
-- tintTo/tintW: multiply-tint blended toward a colour; atmTo/atmW: Atmosphere.Color blended toward a colour.
----------------------------------------------------------------------------
GradeData.Beats = {
	-- crosshair on a wild: tension (small, so it can stay on for long)
	target = { sat = 0.05, contrast = 0.04, inT = 0.15, outT = 0.3 },
	-- trigger pulled: warm white flash
	shot = { sat = 0.12, contrast = 0.08, bright = 0.04, bloom = 0.35, tintTo = "FFF4C2", tintW = 0.35, inT = 0.03, outT = 0.25, hold = 0.12 },
	-- bullet connected (stronger than shot)
	hit = { sat = 0.15, contrast = 0.10, bright = 0.07, bloom = 0.45, tintTo = "FFF4C2", tintW = 0.45, inT = 0.03, outT = 0.35, hold = 0.1 },
	-- in-world catch sequence (replaces Cinematic's own SFM_CineCC "setDark"): world a touch darker, richer
	catch = { sat = 0.08, contrast = 0.08, bright = -0.05, bloom = 0.15, inT = 0.4, outT = 0.6 },
	-- luck dice rolling: excitement
	dice = { sat = 0.10, contrast = 0.06, bloom = 0.15, inT = 0.3, outT = 0.5 },
	-- egg bursts: flash
	hatch = { sat = 0.15, contrast = 0.06, bright = 0.10, bloom = 0.50, tintTo = "FFFFFF", tintW = 0.3, inT = 0.04, outT = 0.5, hold = 0.15 },
	-- Legendary+ reveal: the WORLD dims and desaturates, the monster gets Grade.Spotlight (light + rim)
	reveal = { sat = -0.12, contrast = 0.10, bright = -0.08, bloom = 0.15, inT = 1.2, outT = 1.0 },
	-- server luck active ("Lucky Skies", WP1 A4): warm golden air
	lucky = { sat = 0.04, atmTo = "FFE9A8", atmW = 0.55, tintTo = "FFF6DC", tintW = 0.5, inT = 2.0, outT = 2.0 },
}

----------------------------------------------------------------------------
-- math helpers (plain arrays)
----------------------------------------------------------------------------
local cache: { [string]: { number } } = {}
function GradeData.Hex(h: string): { number }
	local c = cache[h]
	if c then
		return c
	end
	local r = tonumber(string.sub(h, 1, 2), 16) or 255
	local g = tonumber(string.sub(h, 3, 4), 16) or 255
	local b = tonumber(string.sub(h, 5, 6), 16) or 255
	c = { r / 255, g / 255, b / 255 }
	cache[h] = c
	return c
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end
local function lerp3(a: { number }, b: { number }, t: number): { number }
	return { lerp(a[1], b[1], t), lerp(a[2], b[2], t), lerp(a[3], b[3], t) }
end
GradeData.Lerp3 = lerp3

-- a full grade record (all fields present, colours as arrays)
export type G = {
	tint: { number }, sat: number, contrast: number, bright: number,
	bloom: number, bloomSize: number, bloomThreshold: number, rays: number,
	atmColor: { number }, atmDecay: { number }, density: number, offset: number, haze: number, glare: number, start: number,
}

local function lobbyG(): G
	local L = GradeData.Lobby
	return {
		tint = GradeData.Hex(L.tint), sat = L.sat, contrast = L.contrast, bright = L.bright,
		bloom = L.bloom, bloomSize = L.bloomSize, bloomThreshold = L.bloomThreshold, rays = L.rays,
		atmColor = GradeData.Hex(L.atmColor), atmDecay = GradeData.Hex(L.atmDecay), density = L.density,
		offset = L.offset, haze = L.haze, glare = L.glare, start = L.start,
	}
end
GradeData.LobbyG = lobbyG

-- scoped grade of ONE biome
local function biomeG(b: number): G
	local B = GradeData.Biomes[math.clamp(b, 1, #GradeData.Biomes)]
	local L, S = GradeData.Lobby, GradeData.Scope
	local atm = GradeData.Hex(B.atm)
	return {
		tint = GradeData.Hex(B.tint), sat = B.sat, contrast = B.contrast, bright = 0,
		bloom = B.bloom, bloomSize = L.bloomSize, bloomThreshold = B.thr or L.bloomThreshold, rays = L.rays * 0.5,
		atmColor = atm, atmDecay = { atm[1] * 0.78, atm[2] * 0.82, atm[3] * 0.9 }, density = S.density + (B.dens or 0),
		offset = S.offset, haze = S.haze, glare = L.glare * 0.5, start = S.start,
	}
end
GradeData.BiomeG = biomeG

local NUM = { "sat", "contrast", "bright", "bloom", "bloomSize", "bloomThreshold", "rays", "density", "offset", "haze", "glare", "start" }
local COL = { "tint", "atmColor", "atmDecay" }
GradeData.NumFields = NUM
GradeData.ColFields = COL

function GradeData.Mix(a: G, b: G, t: number): G
	local o: any = {}
	for _, k in ipairs(NUM) do
		o[k] = lerp((a :: any)[k], (b :: any)[k], t)
	end
	for _, k in ipairs(COL) do
		o[k] = lerp3((a :: any)[k], (b :: any)[k], t)
	end
	return o
end

-- scoped grade at lane world z, cross-faded over GradeData.Blend studs around every biome boundary
function GradeData.LaneG(z: number, laneStart: number?, biomeLen: number?): G
	local z0 = laneStart or GradeData.LaneStart
	local len = biomeLen or GradeData.BiomeLen
	local n = #GradeData.Biomes
	local u = (z0 - z) / len -- 0 at the ledge, 1 at the end of biome 1 ...
	local b = math.clamp(math.floor(u) + 1, 1, n)
	local into = (u - (b - 1)) * len -- studs into biome b
	local half = GradeData.Blend
	if into < half and b > 1 then
		-- near the boundary with the previous biome
		local t = 0.5 + 0.5 * (into / half)
		return GradeData.Mix(biomeG(b - 1), biomeG(b), t * t * (3 - 2 * t))
	elseif into > len - half and b < n then
		local t = 0.5 * ((into - (len - half)) / half)
		return GradeData.Mix(biomeG(b), biomeG(b + 1), t * t * (3 - 2 * t))
	end
	return biomeG(b)
end

-- add the active beats (weights 0..1) on top of a grade
function GradeData.ApplyBeats(g: G, weights: { [string]: number }): G
	local o: any = table.clone(g)
	for name, w in pairs(weights) do
		local B = GradeData.Beats[name]
		if B and w > 0.001 then
			o.sat += (B.sat or 0) * w
			o.contrast += (B.contrast or 0) * w
			o.bright += (B.bright or 0) * w
			o.bloom += (B.bloom or 0) * w
			o.density += (B.density or 0) * w
			if B.tintTo then
				o.tint = lerp3(o.tint, GradeData.Hex(B.tintTo), (B.tintW or 1) * w)
			end
			if B.atmTo then
				o.atmColor = lerp3(o.atmColor, GradeData.Hex(B.atmTo), (B.atmW or 1) * w)
			end
		end
	end
	o.sat = math.clamp(o.sat, -1, 1)
	o.contrast = math.clamp(o.contrast, -1, 1)
	o.bright = math.clamp(o.bright, -1, 1)
	o.bloom = math.clamp(o.bloom, 0, 1)
	o.density = math.clamp(o.density, 0, 1)
	return o
end

-- the goal grade for a camera state. mode: "lobby" | "scope"; z = scope camera world z (scope only).
function GradeData.Compute(mode: string, z: number?, weights: { [string]: number }?, laneStart: number?, biomeLen: number?): G
	local g = if mode == "scope" and z then GradeData.LaneG(z, laneStart, biomeLen) else lobbyG()
	if weights then
		g = GradeData.ApplyBeats(g, weights)
	end
	return g
end

----------------------------------------------------------------------------
-- figure-ground (monster vs. floor) rule, shared with Grade's client pass. The lane floor colour mirrors
-- Server/Decor.luau look().floor: vivid(ground) (S x1.08, V x1.04), then S x0.85, V x0.9, and a further V -0.08
-- when one of the biome's species colours matches it (see Matches).
----------------------------------------------------------------------------
GradeData.FloorS, GradeData.FloorV, GradeData.FloorMatchV = 0.85, 0.9, 0.08
GradeData.MatchHue, GradeData.MatchV, GradeData.MatchGreyS = 25 / 360, 0.15, 0.2

-- h, s, v (0..1) of two colours -> true when a monster of colour A would melt into a floor of colour B
function GradeData.Matches(h1: number, s1: number, v1: number, h2: number, s2: number, v2: number): boolean
	if math.abs(v1 - v2) >= GradeData.MatchV then
		return false
	end
	if s1 < GradeData.MatchGreyS and s2 < GradeData.MatchGreyS then
		return true -- two greys / whites of similar value
	end
	if s1 < GradeData.MatchGreyS or s2 < GradeData.MatchGreyS then
		return false
	end
	local dh = math.abs(h1 - h2)
	dh = math.min(dh, 1 - dh)
	return dh < GradeData.MatchHue
end

return GradeData
