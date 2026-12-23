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
-- base looks. One row = one complete look; every value can be tuned live with Client/LookTune (admins) and pasted back.
--   sun = Lighting.Brightness, exposure = ExposureCompensation, ambient / outdoor = Ambient / OutdoorAmbient (colour of
--   the shade), shift = ColorShift_Top (extra sun colour, dark = little); tint / sat / contrast / bright =
--   ColorCorrection; bloom*, rays; atmColor / atmDecay / density / offset / haze / glare / start = Atmosphere.
-- The mood sits mostly in the light and the air: phones on low quality get no post effects, but they do get those.
-- All numbers are ESTIMATES until somebody has looked at them in Roblox (research/look/light_notes.md).
----------------------------------------------------------------------------
-- Lobby / plots: deep blue sky, warm sun, cool shade, clear air for 220 studs, then soft blue distance.
-- Same numbers as Server/Atmosphere.luau and pack.py.
GradeData.Lobby = {
	sun = 2.3, exposure = 0, ambient = "68728E", outdoor = "8A96B4", shift = "5A3C14",
	tint = "FFFDF8", sat = 0.06, contrast = 0.08, bright = 0,
	bloom = 0.12, bloomSize = 16, bloomThreshold = 2, rays = 0.02,
	atmColor = "9CCBFF", atmDecay = "4F8FE6", density = 0.22, offset = 0.15, haze = 0.35, glare = 0.1, start = 220,
}

-- Scoped: what a zone row below does not set. The target is < 60 studs from the scope camera, so the air is clear for
-- 90 studs and the zones behind the target fall off.
GradeData.Scope = {
	sun = 2.3, exposure = 0, ambient = "68728E", outdoor = "8A96B4", shift = "5A3C14",
	tint = "FFFFFF", sat = 0.05, contrast = 0.08, bright = 0,
	bloom = 0.12, bloomSize = 16, bloomThreshold = 2, rays = 0.01,
	density = 0.28, offset = 0.2, haze = 0.6, glare = 0.05, start = 90,
}

-- Zone moods (index = Config.Biomes). atmDecay defaults to a darker atmColor. Rules, checked by tests/look: tints stay
-- >= 0.86 per channel and sat within +-0.12 (rarity colours and skin keep their name), neighbours differ clearly, and
-- every monster of the zone stays as readable as in neutral light. Dark zones: 9, 10, 12, 13, 15, 18.
GradeData.Biomes = {
	{ name = "Mossy Meadow", atmColor = "9CCBFF", haze = 0.4 },
	{ name = "Mushroom Woods", sun = 1.9, ambient = "617278", outdoor = "7E9895", shift = "4A4214", tint = "FAFFF4",
		atmColor = "8FC7A6", density = 0.34, haze = 1.1 },
	{ name = "Jelly Jungle", sun = 2.4, ambient = "648080", outdoor = "7BA09C", shift = "5A5210", tint = "FBFFF6", sat = 0.08,
		atmColor = "6FDCC0", density = 0.32, haze = 0.9 },
	{ name = "Slime Swamp", sun = 1.7, ambient = "657055", outdoor = "889670", shift = "3E4408", tint = "FAFFE8", sat = 0,
		atmColor = "A9B860", density = 0.4, haze = 1.8 },
	{ name = "Candy Canyon", sun = 2.2, ambient = "81718F", outdoor = "A693B8", shift = "50282E", tint = "FFF8FC",
		atmColor = "FFB4DE", haze = 1, contrast = 0.08 },
	{ name = "Dusty Dunes", sun = 2.6, ambient = "706A7A", outdoor = "8F8898", shift = "6E4210", tint = "FFF8EA", sat = 0.03, contrast = 0.1,
		atmColor = "F4C478", density = 0.32, haze = 1.3 },
	{ name = "Frostbite Peaks", sun = 2.2, ambient = "62789E", outdoor = "7C92BE", shift = "101820", tint = "F2F8FF", sat = 0, contrast = 0.1,
		atmColor = "D4E8FF", density = 0.36, haze = 1.4 },
	{ name = "Bubble Lagoon", sun = 2.4, ambient = "638296", outdoor = "789EB6", shift = "4A3C18", tint = "F6FEFF", sat = 0.08,
		atmColor = "5AD2F2", haze = 0.8 },
	{ name = "Abyssal Trench", sun = 1.7, ambient = "576F8E", outdoor = "6B89AE", shift = "001828", contrast = 0.04, tint = "E8F4FF",
		atmColor = "123F78", density = 0.42, haze = 2.4, bloom = 0.25, rays = 0 },
	{ name = "Crystal Caverns", sun = 1.6, ambient = "6E5C93", outdoor = "8F7ABD", shift = "281040", contrast = 0.04, tint = "F6EEFF",
		atmColor = "7A54C4", density = 0.36, haze = 2.2, bloom = 0.25, bloomThreshold = 1.6, rays = 0 },
	{ name = "Toybox Carnival", sun = 2.5, ambient = "786A7F", outdoor = "9C8A9F", shift = "6A4418", tint = "FFFAF0", sat = 0.08,
		atmColor = "FFD28A", haze = 0.9 },
	{ name = "Haunted Hollow", sun = 1.4, ambient = "526170", outdoor = "708595", shift = "00140C", contrast = 0.04, tint = "E8F4F2", sat = -0.08,
		atmColor = "2E4A48", density = 0.42, haze = 2.6, bloom = 0.2, rays = 0 },
	{ name = "Lava Lands", sun = 1.82, ambient = "7E5A57", outdoor = "A1736E", shift = "6A2408", contrast = 0.04, tint = "FFF2E8",
		atmColor = "B4461E", density = 0.38, haze = 2.2, bloom = 0.25, bloomThreshold = 1.6, rays = 0 },
	{ name = "Blossom Bluffs", sun = 2.2, ambient = "7C778F", outdoor = "A19AB4", shift = "5A3428", tint = "FFFAFB",
		atmColor = "FFCFE0", haze = 0.9, contrast = 0.08 },
	{ name = "Neon City", sun = 1.45, ambient = "555385", outdoor = "7370AF", shift = "200828", contrast = 0.04, tint = "F2EEFF", sat = 0.1,
		atmColor = "2C2468", density = 0.36, haze = 2.4, bloom = 0.3, bloomThreshold = 1.4, rays = 0 },
	{ name = "Cloud Kingdom", sun = 2.4, ambient = "7080A4", outdoor = "889AC4", shift = "5E4820", tint = "FFFDF6", sat = 0.02, contrast = 0.1,
		atmColor = "FFEBBE", density = 0.34, haze = 1.2 },
	{ name = "Rune Ruins", sun = 2.1, ambient = "6E6E71", outdoor = "8D8C8C", shift = "6A4410", tint = "FFF8E8", sat = -0.03, contrast = 0.1,
		atmColor = "D0A868", density = 0.36, haze = 1.6 },
	{ name = "Cosmic Void", sun = 1.4, ambient = "61508F", outdoor = "836ABB", shift = "24083C", contrast = 0.04, tint = "F2EAFF", sat = 0.08,
		atmColor = "2A1060", density = 0.38, haze = 2.8, bloom = 0.3, bloomThreshold = 1.4, rays = 0 },
}
for _, row in ipairs(GradeData.Biomes) do
	for k, v in pairs(GradeData.Scope) do
		if (row :: any)[k] == nil then
			(row :: any)[k] = v
		end
	end
end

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
	sun: number, exposure: number, ambient: { number }, outdoor: { number }, shift: { number },
	tint: { number }, sat: number, contrast: number, bright: number,
	bloom: number, bloomSize: number, bloomThreshold: number, rays: number,
	atmColor: { number }, atmDecay: { number }, density: number, offset: number, haze: number, glare: number, start: number,
}

local toG: (any) -> G

local function lobbyG(): G
	return toG(GradeData.Lobby)
end
GradeData.LobbyG = lobbyG

-- scoped look of ONE zone
local function biomeG(b: number): G
	return toG(GradeData.Biomes[math.clamp(b, 1, #GradeData.Biomes)])
end
GradeData.BiomeG = biomeG

local NUM = { "sun", "exposure", "sat", "contrast", "bright", "bloom", "bloomSize", "bloomThreshold", "rays", "density", "offset", "haze", "glare", "start" }
local COL = { "ambient", "outdoor", "shift", "tint", "atmColor", "atmDecay" }
GradeData.NumFields = NUM
GradeData.ColFields = COL

function toG(row: any): G
	local o: any = {}
	for _, k in ipairs(NUM) do
		o[k] = row[k]
	end
	for _, k in ipairs(COL) do
		if row[k] then
			o[k] = GradeData.Hex(row[k])
		end
	end
	if not o.atmDecay then
		local a = o.atmColor
		o.atmDecay = { a[1] * 0.7, a[2] * 0.75, a[3] * 0.88 }
	end
	return o
end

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
-- when one of the biome's species colours matches it (see Matches). A zone with Config.Biomes[b].floor uses exactly that.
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
