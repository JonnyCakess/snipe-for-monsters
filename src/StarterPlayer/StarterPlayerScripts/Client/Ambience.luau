-- Snipe for Monsters :: living-world ambience (v13, research/LIVING_WORLD.md WP1). CLIENT ONLY, nothing replicates.
-- One driver for every animated decor part (the Duvall Drive / Wind Shake pattern): the server only TAGS existing
-- decor (DecorExtra / Decor / PlotService: CollectionService tags + attributes); this module animates the tagged
-- parts that are near the CAMERA, at 30 Hz, with ONE workspace:BulkMoveTo per tick, and measures itself.
--
--   Tags (attributes)                           motion
--   AmbSway    (AmbPivot, AmbAmp deg, AmbFreq)  trees / pines / palms / kelp / coral / bushes / tufts / reeds: sine
--                                               sway about the pivot (trunk top / base) + a gust travelling down the lane
--   AmbBob     (AmbPivot, AmbAmp studs, AmbFreq) shroom caps, balloons, cloud puffs, void rocks, lily pads
--   AmbSpin    (AmbPivot, AmbAxis, AmbSpeed deg/s) lollipop heads, neon stars
--   AmbFlutter (AmbPivot, AmbAxis)              stall awning stripes (a wave across the stripes)
--   AmbPulse   (AmbColor, AmbFreq)              crystal cores, lava neon, runes: colour lerp (10 Hz, <= 40 parts)
--   AmbFlicker                                  neon tower stripes: short random drop-outs (10 Hz)
--   AmbBounce  (AmbBase)                        tufts / bushes / shrooms / reeds / plot flower boxes: damped wobble
--                                               when a character walks through or a shot lands near (<= 10 springs)
--   AmbTree    canopy part: bird perches + falling leaves on a shot
--   AmbFlowers plot flower boxes: butterfly homes
--   AmbChest   (folder) FREE chest: bobs while its sparkle emitter is on ("Ready to claim!"); also flips the chest's
--              SFMAudioSpot SFMSoundOn attribute (locally) so WP2's spot_chest_ready loop only plays when ready
--   AmbNudge   (AmbPlot) upgrade sign panel: a small wiggle every 6 s while its price button is GREEN (local plot)
-- Also (all client-made, pooled, behind FxTier):
--   * camera-local ambient particles: one invisible 60x30x60 box following the camera focus, 2 emitters whose look
--     is swapped only when the biome under the focus changes (18-biome table + lobby pollen)
--   * critters (<= 12, 3 parts each): butterflies / birds / bats / fish / fireflies per area, Lissajous loops
--     around homes near the camera, scatter on a shot
--   * tunnel anticipation: two glinting eyes in the dark tunnel mouth ~0.6 s before a wild walks out
--     (WildPath timing, read-only), then a dust puff at the opening
--   * shot reactions (Ambience.OnShot): critters flee, leaves fall from the nearest tree, tufts wobble, nearby wilds
--     flinch (through WildRenderer.Flinch(id, amount) when WildRenderer exposes it)
--   * footstep / landing dust for characters near the camera (Ambience.OnFootstep), tufts react to walkers
--   * Lucky Skies while SERVER LUCK is active (ReplicatedStorage SFM_ServerLuck / SFM_ServerLuckEnd): gold
--     sparkles (clover + gold on the plots), 3 slow aurora beams over the camera (x10+: hue cycling) and
--     Grade.Push("lucky") / Grade.Pop("lucky") (Grade owns every Lighting effect; Ambience sets none)
-- Sounds through Effects.PlayAt (WP2): tunnel_peek (+ spot_tunnel_breath for Legendary+), critter_flee, bounce_soft.
-- Budget (doc WP1): <= 0.35 ms/frame (self-throttled: radius halves after 30 slow ticks, grows back when cheap),
-- client parts: 36 critters + 16 eyes + 5 hosts = 57, emitters 6 (2 ambient + lucky + 3 burst pools), 0 lights.
-- FxTier.Get(): FULL = radius 140, 12 critters; LITE = radius 80, 6 critters, half rates, no aurora; OFF = nothing
-- runs (the Heartbeat connection is dropped and every moved part is put back).
-- API: Init(), OnShot(pos, opts?), OnFootstep(pos, color?, count?), TunnelPeek(pos, side, color?, dur?),
--      IsLuckySkies() -> (bool, mult), LuckyChanged:Connect(fn(on, mult)), Stats() -> table, SetEnabled(bool)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local WildPath = require(Shared:WaitForChild("WildPath"))
local FxTier = require(script.Parent:WaitForChild("FxTier"))

local Ambience = {}

----------------------------------------------------------------------------
-- tuning
----------------------------------------------------------------------------
local TICK = 1 / 30 -- decor motion rate
local COLOR_TICK = 0.1 -- pulse / flicker rate
local R_TIER = { FULL = 140, LITE = 80, OFF = 0 } -- animation radius around the camera
local R_MIN = 30
local CELL = 64 -- spatial grid cell (studs) for the tagged decor
local REBUILD_EVERY = 0.25 -- seconds between rebuilds of the near set
local REBUILD_MOVE = 10 -- ... or when the camera moved this far
local BEHIND_KEEP = 25 -- parts behind the camera are skipped beyond this distance
local MAX_ACTIVE = { FULL = 450, LITE = 220, OFF = 0 } -- hard cap on animated parts (nearest first)
local MAX_COLOR = 40 -- pulse / flicker parts
local BUDGET_HI, BUDGET_LO = 0.35e-3, 0.15e-3 -- seconds per tick (doc: halve R above 0.35 ms, grow below 0.15)
local THROTTLE_WINDOW = 30 -- ticks
local GUST_EVERY = { 8, 14 } -- seconds between gusts
local GUST_SPEED = 60 -- studs/s, travelling toward -Z (down the lane)
local GUST_WIDTH = 30
local GUST_GAIN = 0.8 -- amplitude x(1 + GAIN) at the gust front
local MAX_SPRINGS = 10
local CRITTERS = { FULL = 12, LITE = 6, OFF = 0 }
local EYE_LEAD = 0.6 -- seconds of eye glint before a wild's nose leaves the tunnel
local EYE_PAIRS = 8
local WILD_SCAN = 0.1 -- seconds between tunnel-exit checks
local WILD_NEAR = 220 -- only wilds this close (along the lane) to the camera focus get eyes
local FOOT_EVERY = 0.3
-- shot reaction ranges: the lane floor carries no decor (it all stands on the wall steps / rims, median 76 studs from
-- where shots land), so the doc's 8-30 studs would almost never react
local SHOT_LEAF_R, SHOT_SHAKE_R, SHOT_SPARK_R = 90, 75, 60
local FOOT_RANGE = 70

local TEX_SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local TEX_SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local TEX_FIRE = "rbxasset://textures/particles/fire_sparks_main.dds"
local TEX_SQUARE = "rbxasset://textures/ui/InGameMenu/WhiteSquare.png" -- ships with the client: solid voxel-style squares

local V3 = Vector3.new
local CN = CFrame.new
local TAU = math.pi * 2
local RAD = math.pi / 180
local Y_AXIS = V3(0, 1, 0)
local HIDE = CN(0, -500, 0)

local Layout = Config.Layout or {}
local LANE_START = tonumber(Layout.LaneStart) or 0

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

-- deterministic 0..2pi phase from a position (parts of one prop share a pivot -> same phase -> rigid motion)
local function phaseOf(v: Vector3): number
	local h = math.sin(v.X * 12.9898 + v.Y * 4.1414 + v.Z * 78.233) * 43758.5453
	return (h - math.floor(h)) * TAU
end

local function cellKey(cx: number, cz: number): number
	return cx * 65536 + cz
end

local function attrNum(inst: Instance, name: string, default: number): number
	local v = inst:GetAttribute(name)
	return if type(v) == "number" then v else default
end

local function attrVec(inst: Instance, name: string): Vector3?
	local v = inst:GetAttribute(name)
	return if typeof(v) == "Vector3" then v else nil
end

-- optional siblings (pcall'd: Ambience works without them)
local function lazy(name: string)
	local mod: any = nil
	return function()
		if mod == nil then
			local ok, m = pcall(function()
				return require(script.Parent:WaitForChild(name, 5) :: any)
			end)
			mod = if ok and type(m) == "table" then m else false
		end
		return mod or nil
	end
end
local getFx = lazy("Effects")
local getGrade = lazy("Grade")
local getWR = lazy("WildRenderer")

local soundAt: { [string]: number } = {}
local function playAt(name: string, pos: Vector3, minGap: number?)
	local now = os.clock()
	if now - (soundAt[name] or -10) < (minGap or 0.15) then
		return
	end
	soundAt[name] = now
	local fx = getFx()
	if fx and type(fx.PlayAt) == "function" then
		pcall(fx.PlayAt, name, pos)
	end
end

----------------------------------------------------------------------------
-- state
----------------------------------------------------------------------------
type Entry = {
	part: BasePart,
	rest: CFrame,
	pos: Vector3,
	pivot: Vector3,
	cell: number,
	sway: { amp: number, freq: number, ph: number }?,
	bob: { amp: number, freq: number, ph: number }?,
	spin: { axis: Vector3, speed: number }?,
	flutter: { axis: Vector3, ph: number }?,
	bounce: string?,
	chest: any?,
	nudge: any?,
	moving: boolean, -- has any idle CFrame motion
	dirty: boolean, -- moved off rest
	active: boolean,
}
type ColorEntry = { part: BasePart, base: Color3, to: Color3?, freq: number, ph: number, flicker: boolean, offUntil: number, nextFlick: number, dirty: boolean, cell: number, pos: Vector3 }

local entries: { [BasePart]: Entry } = {}
local grid: { [number]: { Entry } } = {}
local colorEntries: { [BasePart]: ColorEntry } = {}
local colorGrid: { [number]: { ColorEntry } } = {}
local trees: { [BasePart]: boolean } = {} -- AmbTree canopy parts
local flowers: { [BasePart]: boolean } = {}
local bounceGroups: { [string]: { base: Vector3, list: { Entry } } } = {}
local bounceGrid: { [number]: { string } } = {} -- 8-stud cells -> group keys
local springs: { [string]: { x: number, v: number, dir: Vector3, base: Vector3 } } = {}
local springCount = 0
local chests: { any } = {}
local nudges: { any } = {}

local active: { Entry } = {}
local activeColor: { ColorEntry } = {}
local bulkParts: { BasePart } = {}
local bulkCFs: { CFrame } = {}

local tier = "FULL"
local radius = R_TIER.FULL
local enabled = true
local started = false
local hbConn: RBXScriptConnection? = nil
local acc, colorAcc, rebuildAcc, wildAcc, footAcc, slowAcc = 0, 0, 0, 0, 0, 0
local lastRebuildPos = V3(1e9, 1e9, 1e9)
local nextGust, gustT0, gustZ0 = 6, -100, 0
local costSum, costN = 0, 0
local stats = { ticks = 0, active = 0, colorActive = 0, moved = 0, lastMs = 0, avgMs = 0, maxMs = 0, radius = radius, tier = tier, critters = 0, eyes = 0, eyesShown = 0, springs = 0, tagged = 0, shots = 0, steps = 0, frames = 0 }

local folder: Folder? = nil
local function getFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = workspace:FindFirstChild("ClientAmbience")
	if not f then
		f = Instance.new("Folder")
		f.Name = "ClientAmbience"
		f.Parent = workspace
	end
	folder = f :: Folder
	return f :: Folder
end

local function newPart(name: string, size: Vector3, color: Color3?, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if color then
		p.Color = color
	end
	p.CFrame = HIDE
	p.Parent = getFolder()
	return p
end

----------------------------------------------------------------------------
-- tagged decor registry
----------------------------------------------------------------------------
local MOTION_TAGS = { "AmbSway", "AmbBob", "AmbSpin", "AmbFlutter", "AmbBounce" }
local ALL_TAGS = { "AmbSway", "AmbBob", "AmbSpin", "AmbFlutter", "AmbBounce", "AmbPulse", "AmbFlicker", "AmbTree", "AmbFlowers", "AmbChest", "AmbNudge" }

local function gridAdd(g: { [number]: { any } }, pos: Vector3, item: any): number
	local k = cellKey(math.floor(pos.X / CELL), math.floor(pos.Z / CELL))
	local list = g[k]
	if not list then
		list = {}
		g[k] = list
	end
	table.insert(list, item)
	return k
end

local function gridRemove(g: { [number]: { any } }, k: number, item: any)
	local list = g[k]
	if list then
		local i = table.find(list, item)
		if i then
			list[i] = list[#list]
			list[#list] = nil
		end
	end
end

local function vkey(v: Vector3): string
	return string.format("%.1f,%.1f,%.1f", v.X, v.Y, v.Z)
end

local function removePart(part: BasePart)
	local e = entries[part]
	if e then
		entries[part] = nil
		gridRemove(grid, e.cell, e)
		if e.bounce then
			local g = bounceGroups[e.bounce]
			if g then
				local i = table.find(g.list, e)
				if i then
					table.remove(g.list, i)
				end
			end
		end
		local i = table.find(active, e)
		if i then
			table.remove(active, i)
		end
		stats.tagged -= 1
	end
	local c = colorEntries[part]
	if c then
		colorEntries[part] = nil
		gridRemove(colorGrid, c.cell, c)
		local i = table.find(activeColor, c)
		if i then
			table.remove(activeColor, i)
		end
	end
	trees[part] = nil
	flowers[part] = nil
end

local function addMotion(part: BasePart)
	local old = entries[part]
	if old and (old.chest or old.nudge) then
		return
	end
	if old then
		if old.dirty then
			part.CFrame = old.rest
		end
		removePart(part) -- re-read (a second tag arrived)
	end
	local has = false
	for _, t in ipairs(MOTION_TAGS) do
		if CollectionService:HasTag(part, t) then
			has = true
			break
		end
	end
	if not has then
		return
	end
	local rest = part.CFrame
	local pivot = attrVec(part, "AmbPivot") or rest.Position
	local e: Entry = { part = part, rest = rest, pos = rest.Position, pivot = pivot, cell = 0, moving = false, dirty = false, active = false }
	local ph = phaseOf(pivot)
	if CollectionService:HasTag(part, "AmbSway") then
		e.sway = { amp = attrNum(part, "AmbAmp", 2) * RAD, freq = attrNum(part, "AmbFreq", 0.3) * TAU, ph = ph }
	end
	if CollectionService:HasTag(part, "AmbBob") then
		e.bob = { amp = attrNum(part, "AmbAmp", 0.3), freq = attrNum(part, "AmbFreq", 0.35) * TAU, ph = ph }
	end
	if CollectionService:HasTag(part, "AmbSpin") then
		local ax = attrVec(part, "AmbAxis") or Y_AXIS
		e.spin = { axis = if ax.Magnitude > 1e-3 then ax.Unit else Y_AXIS, speed = attrNum(part, "AmbSpeed", 20) * RAD }
	end
	if CollectionService:HasTag(part, "AmbFlutter") then
		local ax = attrVec(part, "AmbAxis") or V3(1, 0, 0)
		-- phase walks along the stall (a wave across the stripes)
		e.flutter = { axis = if ax.Magnitude > 1e-3 then ax.Unit else V3(1, 0, 0), ph = pivot.X * 0.9 + pivot.Z * 0.3 }
	end
	if CollectionService:HasTag(part, "AmbBounce") then
		local base = attrVec(part, "AmbBase") or V3(rest.Position.X, rest.Position.Y - part.Size.Y / 2, rest.Position.Z)
		local key = vkey(base)
		local g = bounceGroups[key]
		if not g then
			g = { base = base, list = {} }
			bounceGroups[key] = g
			local bk = cellKey(math.floor(base.X / 8), math.floor(base.Z / 8))
			local bl = bounceGrid[bk]
			if not bl then
				bl = {}
				bounceGrid[bk] = bl
			end
			table.insert(bl, key)
		end
		table.insert(g.list, e)
		e.bounce = key
	end
	e.moving = e.sway ~= nil or e.bob ~= nil or e.spin ~= nil or e.flutter ~= nil
	e.cell = gridAdd(grid, e.pos, e)
	entries[part] = e
	stats.tagged += 1
end

local function addColor(part: BasePart)
	if colorEntries[part] then
		return
	end
	local flick = CollectionService:HasTag(part, "AmbFlicker")
	local pulse = CollectionService:HasTag(part, "AmbPulse")
	if not flick and not pulse then
		return
	end
	local to = part:GetAttribute("AmbColor")
	local ph = phaseOf(part.Position)
	local c: ColorEntry = {
		part = part,
		base = part.Color,
		to = if typeof(to) == "Color3" then to else nil,
		freq = attrNum(part, "AmbFreq", 0.3) * TAU,
		ph = ph,
		flicker = flick and not pulse,
		offUntil = 0,
		nextFlick = os.clock() + 3 + (ph / TAU) * 6,
		dirty = false,
		cell = 0,
		pos = part.Position,
	}
	c.cell = gridAdd(colorGrid, c.pos, c)
	colorEntries[part] = c
end

local function addChest(inst: Instance)
	local parts, emitter, spot = {}, nil, nil
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.99 then
			table.insert(parts, d)
			if CollectionService:HasTag(d, "SFMAudioSpot") then
				spot = d
			end
		elseif d:IsA("ParticleEmitter") and not emitter then
			emitter = d
		end
	end
	if #parts == 0 then
		return
	end
	local g = { inst = inst, emitter = emitter, spot = spot, ph = phaseOf(parts[1].Position), ready = nil :: boolean? }
	for _, p in ipairs(parts) do
		local old = entries[p]
		if old then
			removePart(p)
		end
		local e: Entry = { part = p, rest = p.CFrame, pos = p.Position, pivot = p.Position, cell = 0, moving = false, dirty = false, active = false }
		e.chest = g
		e.cell = gridAdd(grid, e.pos, e)
		entries[p] = e
		stats.tagged += 1
	end
	table.insert(chests, g)
end

local GREEN_BTN = hex("3fdc3a")
local function addNudge(part: Instance)
	if not part:IsA("BasePart") or entries[part :: BasePart] then
		return
	end
	local p = part :: BasePart
	local buttons = {}
	for _, d in ipairs(p:GetDescendants()) do
		if d:IsA("Frame") then
			table.insert(buttons, d)
		end
	end
	local n = { part = p, plot = p:GetAttribute("AmbPlot"), buttons = buttons, t0 = -100, green = false, checkAt = 0 }
	local e: Entry = { part = p, rest = p.CFrame, pos = p.Position, pivot = p.Position, cell = 0, moving = false, dirty = false, active = false }
	e.nudge = n
	e.cell = gridAdd(grid, e.pos, e)
	entries[p] = e
	stats.tagged += 1
	table.insert(nudges, n)
end

local function onTagged(inst: Instance, tag: string)
	if tag == "AmbChest" then
		task.defer(function()
			pcall(addChest, inst)
		end)
		return
	end
	if not inst:IsA("BasePart") then
		return
	end
	local part = inst :: BasePart
	if tag == "AmbTree" then
		trees[part] = true
	elseif tag == "AmbFlowers" then
		flowers[part] = true
	elseif tag == "AmbNudge" then
		task.defer(function()
			pcall(addNudge, part)
		end)
	elseif tag == "AmbPulse" or tag == "AmbFlicker" then
		addColor(part)
	else
		addMotion(part)
	end
end

----------------------------------------------------------------------------
-- camera focus + area (lobby / biome)
----------------------------------------------------------------------------
local function cameraInfo(): (Vector3, Vector3)
	local cam = workspace.CurrentCamera
	if not cam then
		return V3(0, 20, 40), V3(0, 0, -1)
	end
	local cf = cam.CFrame
	return cf.Position, cf.LookVector
end

local function focusPoint(camPos: Vector3, look: Vector3): Vector3
	return camPos + V3(look.X, math.max(look.Y, -0.6), look.Z) * 22
end

-- "lobby" on the plots / ledge, else the biome index under the focus
local function areaAt(p: Vector3): (string, number?)
	if p.Z > LANE_START - 2 then
		return "lobby", nil
	end
	local b = Config.BiomeAt(p.Z)
	if not b then
		return "lobby", nil
	end
	return "biome", b
end

local propKeyCache: { [number]: string } = {}
local ALIAS = {
	{ "deep", "kelp" }, { "abyss", "kelp" }, { "kelp", "kelp" }, { "trench", "kelp" }, { "jungle", "jungle" },
	{ "desert", "dune" }, { "dune", "dune" }, { "circus", "circus" }, { "carniv", "circus" }, { "blossom", "blossom" },
	{ "neon", "neon" }, { "rune", "rune" }, { "void", "void" }, { "coral", "coral" }, { "lagoon", "coral" },
	{ "pine", "pine" }, { "snow", "pine" }, { "bog", "bog" }, { "swamp", "bog" }, { "haunt", "haunt" },
	{ "lava", "lava" }, { "cloud", "cloud" }, { "crystal", "crystal" }, { "candy", "candy" }, { "shroom", "shroom" },
	{ "tree", "tree" },
}
local function propKey(b: number): string
	local hit = propKeyCache[b]
	if hit then
		return hit
	end
	local bi = Config.Biomes[b]
	local raw = string.lower(tostring(bi and bi.prop or "tree"))
	local key = "tree"
	for _, a in ipairs(ALIAS) do
		if string.find(raw, a[1], 1, true) then
			key = a[2]
			break
		end
	end
	propKeyCache[b] = key
	return key
end
Ambience._PropKey = propKey

----------------------------------------------------------------------------
-- ambient emitters (camera-local box) + burst pools
----------------------------------------------------------------------------
-- preset fields: col (Color3 or {Color3...}), rate (FULL tier, /s), size, le (LightEmission), tex, tr (peak
-- transparency), life {a,b}, speed {a,b}, acc (Vector3), rot (RotSpeed deg/s), drag, squash, spread
type Emit = { col: any, rate: number, size: number, le: number, tex: string, tr: number?, life: { number }?, speed: { number }?, acc: Vector3?, rot: number?, drag: number?, squash: number?, spread: number? }
local PRESETS: { [string]: { a: Emit, b: Emit? } } = {
	lobby = { a = { col = hex("fffdf0"), rate = 4, size = 0.22, le = 0, tex = TEX_SQUARE, speed = { 0.3, 1 }, acc = V3(1, 0.12, -0.5), rot = 60 } },
	tree = { a = { col = hex("fffdf0"), rate = 6, size = 0.25, le = 0, tex = TEX_SQUARE, speed = { 0.3, 1 }, acc = V3(1.2, 0.15, -0.6), rot = 60 } },
	shroom = { a = { col = hex("b8ffd9"), rate = 8, size = 0.2, le = 1, tex = TEX_SPARK, speed = { 0.2, 0.6 }, acc = V3(0, 0.25, 0) } },
	jungle = { a = { col = hex("e8ffe0"), rate = 5, size = 0.3, le = 0, tex = TEX_SMOKE, tr = 0.5, speed = { 0.1, 0.4 }, acc = V3(0.3, 0.05, 0) } },
	bog = {
		a = { col = hex("2b2b1a"), rate = 4, size = 0.12, le = 0, tex = TEX_SQUARE, speed = { 1, 3 }, drag = 2 },
		b = { col = hex("bde87a"), rate = 1.4, size = 0.35, le = 0.2, tex = TEX_SPARK, tr = 0.35, speed = { 0.5, 1 }, acc = V3(0, 1.2, 0), life = { 1.2, 2 } },
	},
	candy = { a = { col = { hex("ff6fb5"), hex("7fd8ff"), hex("ffe066") }, rate = 6, size = 0.18, le = 0, tex = TEX_SQUARE, speed = { 0.2, 0.8 }, acc = V3(0, -0.6, 0), rot = 120 } },
	dune = { a = { col = hex("e8c47a"), rate = 10, size = 0.35, le = 0, tex = TEX_SMOKE, tr = 0.45, speed = { 8, 12 }, squash = 0.6, spread = 5, life = { 2, 4 } } },
	pine = { a = { col = hex("ffffff"), rate = 12, size = 0.2, le = 0, tex = TEX_SQUARE, speed = { 0.5, 1.5 }, acc = V3(0.6, -2.2, 0), rot = 90 } },
	coral = { a = { col = hex("d9f6ff"), rate = 6, size = 0.3, le = 0.3, tex = TEX_SPARK, tr = 0.35, speed = { 0.3, 0.8 }, acc = V3(0, 1.6, 0) } },
	kelp = { a = { col = hex("c8e0ff"), rate = 8, size = 0.12, le = 0.5, tex = TEX_SQUARE, speed = { 0.1, 0.4 }, acc = V3(0, -0.35, 0) } },
	crystal = { a = { col = hex("ffffff"), rate = 3, size = 0.4, le = 1, tex = TEX_SPARK, speed = { 0, 0.3 } } },
	circus = { a = { col = { hex("ff3b3b"), hex("ffd23f"), hex("3fa9ff"), hex("5ee84a") }, rate = 3, size = 0.25, le = 0, tex = TEX_SQUARE, speed = { 0.3, 1 }, acc = V3(0, -1.2, 0), rot = 180 } },
	haunt = { a = { col = hex("e8e8f0"), rate = 3, size = 1.2, le = 0.4, tex = TEX_SMOKE, tr = 0.7, speed = { 0.2, 0.6 }, acc = V3(0.4, 0.1, 0) } },
	lava = { a = { col = { hex("ff7b2e"), hex("ffe14d") }, rate = 6, size = 0.15, le = 1, tex = TEX_FIRE, speed = { 1, 2.5 }, acc = V3(0, 2.2, 0) } },
	blossom = { a = { col = hex("ffb7d5"), rate = 7, size = 0.3, le = 0, tex = TEX_SQUARE, speed = { 0.3, 1 }, acc = V3(1, -0.8, 0), rot = 140 } },
	neon = { a = { col = { hex("00f0ff"), hex("ff2bd6") }, rate = 5, size = 0.15, le = 1, tex = TEX_SQUARE, speed = { 2, 4 }, acc = V3(0, -4, 0), squash = -0.5 } },
	cloud = { a = { col = hex("f4f8ff"), rate = 2, size = 3, le = 0, tex = TEX_SMOKE, tr = 0.75, speed = { 0.2, 0.5 }, acc = V3(0.5, 0, 0), life = { 6, 9 } } },
	rune = { a = { col = hex("fff4b0"), rate = 3, size = 0.25, le = 1, tex = TEX_SQUARE, speed = { 0.1, 0.4 }, acc = V3(0, 0.4, 0) } },
	void = { a = { col = { hex("ffffff"), hex("c9a6ff") }, rate = 6, size = 0.12, le = 1, tex = TEX_SPARK, speed = { 0, 0.2 } } },
}
Ambience.Presets = PRESETS

local host: Part? = nil
local emA: ParticleEmitter? = nil
local emB: ParticleEmitter? = nil
local emLucky: ParticleEmitter? = nil
local burstHosts: { [ParticleEmitter]: Part } = {} -- one host per burst pool
local emDust: ParticleEmitter? = nil
local emLeaf: ParticleEmitter? = nil
local emSpark: ParticleEmitter? = nil
local curPreset = ""
local curArea = "lobby"
local curBiome: number? = nil
local presetChanges = 0

local function seqColor(c: any): ColorSequence
	if typeof(c) == "Color3" then
		return ColorSequence.new(c)
	end
	if type(c) == "table" and #c >= 2 then
		local kp = {}
		for i, col in ipairs(c) do
			table.insert(kp, ColorSequenceKeypoint.new((i - 1) / (#c - 1), col))
		end
		return ColorSequence.new(kp)
	end
	return ColorSequence.new(Color3.new(1, 1, 1))
end

-- fade in / out so no particle ever pops (doc A2: Transparency 1 -> peak -> 1)
local function fadeSeq(peak: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, peak),
		NumberSequenceKeypoint.new(0.8, peak),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local function makeEmitter(parent: Instance, name: string): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Enabled = false
	e.Rate = 0
	e.LockedToPart = false
	e.Parent = parent
	return e
end

local function applyPreset(em: ParticleEmitter?, p: Emit?, scale: number)
	if not em then
		return
	end
	if not p or scale <= 0 then
		em.Enabled = false
		return
	end
	em.Texture = p.tex
	em.Color = seqColor(p.col)
	em.LightEmission = p.le
	em.LightInfluence = if p.le >= 0.5 then 0 else 1
	em.Size = NumberSequence.new(p.size)
	em.Transparency = fadeSeq(p.tr or 0.3)
	local life = p.life or { 4, 8 }
	em.Lifetime = NumberRange.new(life[1], life[2])
	local sp = p.speed or { 0.2, 1 }
	em.Speed = NumberRange.new(sp[1], sp[2])
	em.Acceleration = p.acc or Vector3.zero
	local rs = p.rot or 0
	em.RotSpeed = NumberRange.new(-rs, rs)
	em.Rotation = NumberRange.new(0, 360)
	em.Drag = p.drag or 0
	em.SpreadAngle = Vector2.new(p.spread or 180, p.spread or 180)
	pcall(function()
		em.Squash = NumberSequence.new(p.squash or 0)
	end)
	pcall(function()
		em.Shape = Enum.ParticleEmitterShape.Box
		em.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	end)
	em.Rate = p.rate * scale
	em.Enabled = true
end

-- the emitter look only changes when the area / biome (or the tier) changes: never per frame
local function setArea(area: string, b: number?)
	local key = if area == "lobby" then "lobby" else propKey(b or 1)
	local id = key .. "|" .. tier
	curArea, curBiome = area, b
	if id == curPreset then
		return
	end
	curPreset = id
	presetChanges += 1
	local pr = PRESETS[key] or PRESETS.tree
	local scale = FxTier.Scale()
	applyPreset(emA, pr.a, scale)
	applyPreset(emB, pr.b, scale)
end

local function ensureEmitters()
	if host then
		return
	end
	host = newPart("AmbientBox", V3(60, 30, 60))
	host.Transparency = 1
	emA = makeEmitter(host, "AmbientA")
	emB = makeEmitter(host, "AmbientB")
	emLucky = makeEmitter(host, "LuckySkies")
	local function burstPool(name: string): ParticleEmitter
		local h = newPart("BurstHost", V3(1, 1, 1))
		h.Transparency = 1
		local em = makeEmitter(h, name)
		burstHosts[em] = h
		return em
	end
	emDust = burstPool("Dust")
	applyPreset(emDust, { col = hex("c9b48a"), rate = 0, size = 0.9, le = 0, tex = TEX_SMOKE, tr = 0.35, life = { 0.5, 0.9 }, speed = { 2, 5 }, acc = V3(0, 1.5, 0), drag = 4, rot = 90 }, 1)
	emLeaf = burstPool("Leaves")
	applyPreset(emLeaf, { col = hex("5ee84a"), rate = 0, size = 0.45, le = 0, tex = TEX_SQUARE, tr = 0.05, life = { 1.6, 2.4 }, speed = { 1, 3 }, acc = V3(0.8, -5, 0), drag = 1.5, rot = 200 }, 1)
	emSpark = burstPool("Spark")
	applyPreset(emSpark, { col = hex("fff3a0"), rate = 0, size = 0.5, le = 1, tex = TEX_SPARK, tr = 0.1, life = { 0.4, 0.8 }, speed = { 2, 5 } }, 1)
	-- burst pools: Rate 0 + Enabled, only :Emit() is used (no per-frame property changes)
	for _, em in ipairs({ emDust, emLeaf, emSpark } :: { any }) do
		em.Rate = 0
		em.Enabled = true
		pcall(function()
			em.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		end)
	end
end

local lastBurstColor: { [ParticleEmitter]: Color3 } = {}
local function emitNow(em: ParticleEmitter, pos: Vector3, n: number, color: Color3?)
	if not burstHosts[em] or tier == "OFF" or n <= 0 then
		return
	end
	if color and lastBurstColor[em] ~= color then
		lastBurstColor[em] = color
		em.Color = ColorSequence.new(color)
	end
	burstHosts[em].CFrame = CN(pos)
	em:Emit(math.max(1, math.floor(n * (if tier == "LITE" then 0.5 else 1) + 0.5)))
end

-- one burst per emitter per frame: a pooled emitter that is moved twice in a frame would spawn both bursts at its
-- last position (several players stepping at once). Extra bursts wait a frame; more than 8 waiting are dropped.
local burstQueue: { { em: ParticleEmitter, pos: Vector3, n: number, color: Color3? } } = {}
local function burst(em: ParticleEmitter?, pos: Vector3, n: number, color: Color3?)
	if em and #burstQueue < 8 then
		table.insert(burstQueue, { em = em, pos = pos, n = n, color = color })
	end
end
local function flushBursts()
	local used: { [ParticleEmitter]: boolean } = {}
	local i = 1
	while i <= #burstQueue do
		local q = burstQueue[i]
		if used[q.em] then
			i += 1
		else
			used[q.em] = true
			table.remove(burstQueue, i)
			emitNow(q.em, q.pos, q.n, q.color)
		end
	end
end

----------------------------------------------------------------------------
-- near set (spatial grid around the camera)
----------------------------------------------------------------------------
local function restore(e: Entry)
	if e.dirty then
		e.dirty = false
		table.insert(bulkParts, e.part)
		table.insert(bulkCFs, e.rest)
	end
end

local function restoreColor(c: ColorEntry)
	if c.dirty then
		c.dirty = false
		c.part.Color = c.base
	end
end

local candidates: { { e: Entry, d: number } } = {}
local colorCand: { { c: ColorEntry, d: number } } = {}
local function byD(a, b)
	return a.d < b.d
end

local function rebuildActive(camPos: Vector3, look: Vector3)
	lastRebuildPos = camPos
	local prev = active
	for _, e in ipairs(prev) do
		e.active = false
	end
	active = {}
	table.clear(candidates)
	local r = radius
	local r2 = r * r
	local n = math.ceil(r / CELL)
	local ccx, ccz = math.floor(camPos.X / CELL), math.floor(camPos.Z / CELL)
	if tier ~= "OFF" and r > 0 then
		for dx = -n, n do
			for dz = -n, n do
				local list = grid[cellKey(ccx + dx, ccz + dz)]
				if list then
					for _, e in ipairs(list) do
						local rel = e.pos - camPos
						local d2 = rel.X * rel.X + rel.Y * rel.Y + rel.Z * rel.Z
						if d2 < r2 and (d2 < BEHIND_KEEP * BEHIND_KEEP or rel:Dot(look) > 0) then
							table.insert(candidates, { e = e, d = d2 })
						end
					end
				end
			end
		end
	end
	local cap = MAX_ACTIVE[tier] or 0
	if #candidates > cap then
		table.sort(candidates, byD)
	end
	for i = 1, math.min(#candidates, cap) do
		local e = candidates[i].e
		e.active = true
		table.insert(active, e)
	end
	-- parts that dropped out go back to rest (written with the next BulkMoveTo)
	for _, e in ipairs(prev) do
		if e.dirty and not e.active then
			restore(e)
		end
	end
	-- colour parts: nearest MAX_COLOR within the radius
	table.clear(colorCand)
	if tier ~= "OFF" and r > 0 then
		for dx = -n, n do
			for dz = -n, n do
				local list = colorGrid[cellKey(ccx + dx, ccz + dz)]
				if list then
					for _, c in ipairs(list) do
						local rel = c.pos - camPos
						local d2 = rel.X * rel.X + rel.Y * rel.Y + rel.Z * rel.Z
						if d2 < r2 then
							table.insert(colorCand, { c = c, d = d2 })
						end
					end
				end
			end
		end
	end
	if #colorCand > MAX_COLOR then
		table.sort(colorCand, byD)
	end
	local keep: { [ColorEntry]: boolean } = {}
	for i = 1, math.min(#colorCand, MAX_COLOR) do
		keep[colorCand[i].c] = true
	end
	for _, c in ipairs(activeColor) do
		if not keep[c] then
			restoreColor(c)
		end
	end
	table.clear(activeColor)
	for c in pairs(keep) do
		table.insert(activeColor, c)
	end
	stats.active = #active
	stats.colorActive = #activeColor
end

----------------------------------------------------------------------------
-- springs (reactive squash / wobble)
----------------------------------------------------------------------------
local SPRING_K = (TAU * 2.6) ^ 2
local SPRING_C = 2 * 0.18 * math.sqrt(SPRING_K)

local function kick(key: string, from: Vector3, strength: number): boolean
	local g = bounceGroups[key]
	if not g then
		return false
	end
	local s = springs[key]
	local fresh = false
	if not s then
		if springCount >= MAX_SPRINGS then
			return false
		end
		local d = g.base - from
		d = V3(d.X, 0, d.Z)
		s = { x = 0, v = 0, dir = if d.Magnitude > 1e-3 then d.Unit else V3(1, 0, 0), base = g.base }
		springs[key] = s
		springCount += 1
		fresh = true
	end
	s.v += strength
	return fresh
end

local function kickNear(pos: Vector3, rad: number, strength: number): number
	local n, fresh = 0, nil
	local r = math.ceil(rad / 8)
	local cx, cz = math.floor(pos.X / 8), math.floor(pos.Z / 8)
	for dx = -r, r do
		for dz = -r, r do
			local list = bounceGrid[cellKey(cx + dx, cz + dz)]
			if list then
				for _, key in ipairs(list) do
					local g = bounceGroups[key]
					if g and (g.base - pos).Magnitude <= rad and math.abs(g.base.Y - pos.Y) < 8 then
						if kick(key, pos, strength) then
							fresh = g.base
						end
						n += 1
					end
				end
			end
		end
	end
	if fresh then
		playAt("bounce_soft", fresh, 0.25)
	end
	return n
end

local function stepSprings(dt: number)
	for key, s in pairs(springs) do
		local a = -SPRING_K * s.x - SPRING_C * s.v
		s.v += a * dt
		s.x = math.clamp(s.x + s.v * dt, -0.45, 0.45)
		if math.abs(s.x) < 0.002 and math.abs(s.v) < 0.02 then
			springs[key] = nil
			springCount -= 1
		end
	end
	stats.springs = springCount
end

----------------------------------------------------------------------------
-- decor tick (30 Hz)
----------------------------------------------------------------------------
local function gustFactor(z: number, t: number): number
	local front = gustZ0 - (t - gustT0) * GUST_SPEED
	local d = (z - front) / GUST_WIDTH
	if d > 4 or d < -4 then
		return 1
	end
	return 1 + GUST_GAIN * math.exp(-d * d)
end

local function decorTick(t: number)
	for _, e in ipairs(active) do
		local cf = e.rest
		local moved = false
		if e.moving then
			local piv = e.pivot
			local rot: CFrame? = nil
			local sw = e.sway
			if sw then
				local a = sw.amp * gustFactor(piv.Z, t)
				local w = sw.freq * t + sw.ph
				rot = CFrame.Angles(a * math.sin(w), 0, a * 0.6 * math.sin(w * 0.73 + 1.3))
			end
			local fl = e.flutter
			if fl then
				local r2 = CFrame.fromAxisAngle(fl.axis, 2 * RAD * math.sin(t * TAU * 1.2 + fl.ph))
				rot = if rot then rot * r2 else r2
			end
			local sp = e.spin
			if sp then
				local r3 = CFrame.fromAxisAngle(sp.axis, (sp.speed * t) % TAU)
				rot = if rot then rot * r3 else r3
			end
			if rot then
				cf = CN(piv) * rot * CN(-piv) * cf
				moved = true
			end
			local bb = e.bob
			if bb then
				cf = cf + V3(0, bb.amp * math.sin(bb.freq * t + bb.ph), 0)
				moved = true
			end
		end
		local key = e.bounce
		if key then
			local s = springs[key]
			if s then
				-- tilt away from the source about the ground pivot + a small squash dip
				local base = s.base
				cf = CN(base) * CFrame.fromAxisAngle(Y_AXIS:Cross(s.dir), s.x) * CN(-base) * cf - V3(0, math.abs(s.x) * 0.8, 0)
				moved = true
			end
		end
		local ch = e.chest
		if ch and ch.ready then
			cf = cf + V3(0, 0.25 * (0.5 + 0.5 * math.sin(t * TAU * 0.5 + ch.ph)), 0)
			moved = true
		end
		local nu = e.nudge
		if nu then
			local k = t - nu.t0
			if k >= 0 and k < 0.35 then
				local a = 3 * RAD * math.sin(k / 0.35 * TAU * 2) * (1 - k / 0.35)
				cf = CN(e.pos) * CFrame.fromAxisAngle(Y_AXIS, a) * CN(-e.pos) * cf
				moved = true
			end
		end
		if moved then
			e.dirty = true
			table.insert(bulkParts, e.part)
			table.insert(bulkCFs, cf)
		elseif e.dirty then
			restore(e)
		end
	end
	stats.moved = #bulkParts
	if #bulkParts > 0 then
		workspace:BulkMoveTo(bulkParts, bulkCFs, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(bulkParts)
		table.clear(bulkCFs)
	end
end

local function colorTick(t: number)
	local clock = os.clock()
	for _, c in ipairs(activeColor) do
		if c.flicker then
			if clock >= c.nextFlick then
				c.offUntil = clock + 0.05 + (c.ph / TAU) * 0.1
				c.nextFlick = clock + 3 + math.random() * 6
				c.part.Color = c.base:Lerp(Color3.new(0, 0, 0), 0.75)
				c.dirty = true
			elseif c.dirty and clock >= c.offUntil then
				c.part.Color = c.base
				c.dirty = false
			end
		elseif c.to then
			c.part.Color = c.base:Lerp(c.to, 0.5 - 0.5 * math.cos(c.freq * t + c.ph))
			c.dirty = true
		end
	end
end

-- chests: ready = sparkle emitter on (PlotService.SetChestReady); also gates WP2's spot_chest_ready loop
local function chestTick()
	for _, g in ipairs(chests) do
		local ready = g.emitter ~= nil and g.emitter.Enabled == true
		if ready ~= g.ready then
			g.ready = ready
			if g.spot then
				pcall(g.spot.SetAttribute, g.spot, "SFMSoundOn", ready)
			end
		end
	end
end

-- local plot sign nudges (affordable = GREEN price button)
local function nudgeTick(t: number)
	local plr = Players.LocalPlayer
	local mine = plr and plr:GetAttribute("PlotIndex")
	for _, n in ipairs(nudges) do
		if n.plot == mine then
			if t >= n.checkAt then
				n.checkAt = t + 1
				local green = false
				for _, b in ipairs(n.buttons) do
					local ok, c = pcall(function()
						return b.BackgroundColor3
					end)
					if ok and typeof(c) == "Color3" and math.abs(c.R - GREEN_BTN.R) + math.abs(c.G - GREEN_BTN.G) + math.abs(c.B - GREEN_BTN.B) < 0.06 then
						green = true
						break
					end
				end
				n.green = green
			end
			if n.green and t - n.t0 > 6 then
				n.t0 = t
			end
		end
	end
end

----------------------------------------------------------------------------
-- critters
----------------------------------------------------------------------------
type Critter = { body: Part, w1: Part, w2: Part, kind: string, home: Vector3, a: number, b: number, w: number, ph: number, flee: number, vel: Vector3, pos: Vector3, blend: number, from: Vector3, look: Vector3 }
local critters: { Critter } = {}
local critterKind = "none"
local CRITTER_STYLE = {
	butterfly = { body = V3(0.18, 0.18, 0.6), wing = V3(0.7, 0.06, 0.55), bodyCol = hex("3a2a20"), cols = { "ffd23f", "ff8fb1", "6ec6ff", "ffffff", "ff9a3a" }, flap = 9, ang = 50, speed = 0.12, a = { 3, 6 }, b = { 1, 2 }, y = { 2.5, 5 } },
	bird = { body = V3(0.45, 0.45, 1), wing = V3(1.1, 0.1, 0.5), bodyCol = hex("2c3440"), cols = { "2c3440", "6b4a2e", "f4f4f4" }, flap = 5, ang = 35, speed = 0.08, a = { 8, 14 }, b = { 2, 3 }, y = { 9, 16 } },
	bat = { body = V3(0.35, 0.35, 0.6), wing = V3(0.9, 0.06, 0.45), bodyCol = hex("16141c"), cols = { "16141c" }, flap = 11, ang = 55, speed = 0.15, a = { 5, 9 }, b = { 1.5, 3 }, y = { 6, 12 } },
	fish = { body = V3(0.35, 0.55, 1.1), wing = V3(0.4, 0.06, 0.3), bodyCol = hex("ff7a59"), cols = { "ff7a59", "ffd23f", "5ee0ff" }, flap = 7, ang = 25, speed = 0.1, a = { 5, 9 }, b = { 0.5, 1 }, y = { 1.5, 4 } },
	firefly = { body = V3(0.22, 0.22, 0.22), wing = V3(0.05, 0.05, 0.05), bodyCol = hex("d8ff7a"), cols = { "d8ff7a" }, flap = 0, ang = 0, speed = 0.07, a = { 2, 5 }, b = { 1, 2 }, y = { 1.5, 5 }, neon = true },
}
local AREA_CRITTER = {
	lobby = "butterfly", tree = "butterfly", shroom = "firefly", jungle = "butterfly", bog = "firefly", candy = "butterfly",
	dune = "bird", pine = "bird", coral = "fish", kelp = "fish", crystal = "firefly", circus = "bird", haunt = "bat",
	lava = "none", blossom = "butterfly", neon = "none", cloud = "bird", rune = "bird", void = "firefly",
}
Ambience.AreaCritter = AREA_CRITTER
local rng = Random.new()

local function styleCritter(c: Critter, kind: string)
	local st = CRITTER_STYLE[kind]
	c.kind = kind
	if not st then
		return
	end
	c.body.Size = st.body
	c.body.Color = st.bodyCol
	c.body.Material = if st.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	local col = hex(st.cols[rng:NextInteger(1, #st.cols)])
	for _, w in ipairs({ c.w1, c.w2 }) do
		w.Size = st.wing
		w.Color = col
		w.Transparency = if st.flap == 0 then 1 else 0
	end
	c.a = rng:NextNumber(st.a[1], st.a[2])
	c.b = rng:NextNumber(st.b[1], st.b[2])
	c.w = st.speed * rng:NextNumber(0.8, 1.25)
end

local function homeFor(kind: string, focus: Vector3, rad: number): Vector3
	local st = CRITTER_STYLE[kind]
	local pool = {}
	local src = if kind == "butterfly" and next(flowers) and focus.Z > LANE_START then flowers
		elseif kind == "bird" or kind == "bat" or kind == "butterfly" then trees
		else nil
	-- in the lane half of them stay in the canyon air near the focus (rim trees alone are out of the scope's view)
	if src and focus.Z <= LANE_START and rng:NextNumber() < 0.5 then
		src = nil
	end
	if src then
		for p in pairs(src) do
			if (p.Position - focus).Magnitude < rad then
				table.insert(pool, p)
				if #pool >= 24 then
					break
				end
			end
		end
	end
	if #pool > 0 then
		local p = pool[rng:NextInteger(1, #pool)]
		local up = if kind == "butterfly" then rng:NextNumber(1.5, 3.5) else rng:NextNumber(2, 6)
		return p.Position + V3(rng:NextNumber(-3, 3), p.Size.Y / 2 + up, rng:NextNumber(-3, 3))
	end
	-- open air near the focus (inside the canyon in the lane, above the grass on the plots)
	local yBase = if focus.Z > LANE_START then 12 else 0
	return V3(rng:NextNumber(-30, 30), yBase + rng:NextNumber(st and st.y[1] or 3, st and st.y[2] or 6), focus.Z + rng:NextNumber(-35, 35))
end

local function ensureCritters(n: number)
	while #critters < n do
		local c: Critter = {
			body = newPart("Critter", V3(0.3, 0.3, 0.6)),
			w1 = newPart("CritterWing", V3(0.6, 0.05, 0.5)),
			w2 = newPart("CritterWing", V3(0.6, 0.05, 0.5)),
			kind = "", home = V3(0, -500, 0), a = 4, b = 1, w = 0.1, ph = rng:NextNumber(0, TAU), flee = 0,
			vel = Vector3.zero, pos = V3(0, -500, 0), blend = 1, from = V3(0, -500, 0), look = V3(0, 0, -1),
		}
		if CRITTER_STYLE[critterKind] then
			styleCritter(c, critterKind)
		end
		table.insert(critters, c)
	end
end

local function hideCritter(c: Critter)
	for _, p in ipairs({ c.body, c.w1, c.w2 }) do
		table.insert(bulkParts, p)
		table.insert(bulkCFs, HIDE)
	end
	c.pos = V3(0, -500, 0)
	c.home = V3(0, -500, 0)
	c.flee = 0
end

local critterRehome = 0
local function critterTick(t: number, dt: number, focus: Vector3)
	local kind = if curArea == "lobby" then AREA_CRITTER.lobby else (AREA_CRITTER[propKey(curBiome or 1)] or "none")
	local want = if kind == "none" then 0 else (CRITTERS[tier] or 0)
	if kind ~= critterKind then
		critterKind = kind
		for _, c in ipairs(critters) do
			if CRITTER_STYLE[kind] then
				styleCritter(c, kind)
			end
			c.home = V3(0, -500, 0)
		end
	end
	ensureCritters(want)
	critterRehome -= dt
	local rehome = critterRehome <= 0
	if rehome then
		critterRehome = 1
	end
	local st = CRITTER_STYLE[kind]
	local shown = 0
	for i, c in ipairs(critters) do
		if i > want or not st then
			if c.pos.Y > -400 then
				hideCritter(c)
			end
			continue
		end
		shown += 1
		if (rehome or c.home.Y < -400) and c.flee <= 0 and (c.home - focus).Magnitude > radius * 0.9 then
			local fresh = c.home.Y < -400 or c.pos.Y < -400
			c.home = homeFor(kind, focus, radius * 0.8)
			if fresh then
				c.blend = 1
				c.pos = c.home
			else
				c.from = c.pos
				c.blend = 0
			end
		end
		local u = t * c.w * TAU + c.ph
		local path = c.home + V3(c.a * math.sin(u), c.b * math.sin(2 * u) * 0.5, c.a * 0.7 * math.cos(u))
		local pos: Vector3
		if c.flee > 0 then
			c.flee -= dt
			c.vel += V3(0, 6, 0) * dt
			pos = c.pos + c.vel * dt
			if c.flee <= 0 then
				-- land somewhere new near the camera, blend back onto a fresh loop
				c.home = homeFor(kind, focus, radius * 0.8)
				c.from = pos
				c.blend = 0
			end
		elseif c.blend < 1 then
			c.blend = math.min(1, c.blend + dt / 1.5)
			local k = c.blend * c.blend * (3 - 2 * c.blend)
			pos = c.from:Lerp(path, k)
		else
			pos = path
		end
		local vel = pos - c.pos
		if vel.Magnitude > 1e-3 then
			c.look = c.look:Lerp(vel.Unit, math.clamp(dt * 8, 0, 1))
		end
		c.pos = pos
		local look = if c.look.Magnitude > 1e-3 then c.look.Unit else V3(0, 0, -1)
		local up = if math.abs(look.Y) > 0.95 then V3(1, 0, 0) else Y_AXIS
		local bodyCF = CFrame.lookAt(pos, pos + look, up)
		local flap = if st.flap > 0 then math.sin(t * TAU * st.flap * (if c.flee > 0 then 1.6 else 1) + c.ph) * st.ang * RAD else 0
		local half, ww = st.body.X / 2, st.wing.X / 2
		table.insert(bulkParts, c.body)
		table.insert(bulkCFs, bodyCF)
		table.insert(bulkParts, c.w1)
		table.insert(bulkCFs, bodyCF * CN(-half, 0, 0) * CFrame.Angles(0, 0, -flap) * CN(-ww, 0, 0))
		table.insert(bulkParts, c.w2)
		table.insert(bulkCFs, bodyCF * CN(half, 0, 0) * CFrame.Angles(0, 0, flap) * CN(ww, 0, 0))
	end
	stats.critters = shown
end

local function scatterCritters(pos: Vector3, rad: number): number
	local n = 0
	for _, c in ipairs(critters) do
		if c.pos.Y > -400 and c.flee <= 0 and (c.pos - pos).Magnitude < rad then
			local away = c.pos - pos
			away = V3(away.X, 0, away.Z)
			local dir = if away.Magnitude > 1e-3 then away.Unit else V3(1, 0, 0)
			c.vel = dir * rng:NextNumber(18, 26) + V3(0, rng:NextNumber(8, 14), 0)
			c.flee = rng:NextNumber(1.6, 2.4)
			n += 1
		end
	end
	return n
end

----------------------------------------------------------------------------
-- tunnel anticipation: eyes + exit dust (WildPath timing; WildRenderer is read only)
----------------------------------------------------------------------------
type Eye = { l: Part, r: Part, wild: any, side: number, tEnd: number, tStart: number, dustDone: boolean, b: number, y: number, half: number }
local eyes: { Eye } = {}
local eyeBusy: { [any]: number } = {} -- wild id -> exit time already scheduled
local knownWilds: { [any]: boolean } = {}

local function ensureEyes()
	if #eyes > 0 then
		return
	end
	for _ = 1, EYE_PAIRS do
		local l = newPart("TunnelEye", V3(0.8, 0.6, 0.15), Color3.new(1, 1, 1), Enum.Material.Neon)
		local r = newPart("TunnelEye", V3(0.8, 0.6, 0.15), Color3.new(1, 1, 1), Enum.Material.Neon)
		table.insert(eyes, { l = l, r = r, wild = nil, side = 1, tEnd = 0, tStart = 0, dustDone = true, b = 1, y = 2, half = 3 })
	end
end

local function rarityOf(s: number?): number
	local sp = s and Config.Species[s]
	return sp and sp.rarity or 1
end

local function eyeColor(s: number?): Color3
	local r = rarityOf(s)
	if r >= 5 then
		return Color3.new(1, 1, 1) -- Legendary+: white-hot core
	end
	local rr = Config.Rarities[r]
	local c = rr and rr.color or hex("ffe28a")
	return c:Lerp(Color3.new(1, 1, 0.85), 0.35)
end

local function dustColor(b: number?): Color3
	local bi = b and Config.Biomes[b]
	local ok, c = pcall(Color3.fromHex, tostring(bi and (bi.path or bi.ground) or "c9b48a"))
	if not ok then
		c = hex("c9b48a")
	end
	return c:Lerp(hex("d8cbb0"), 0.35)
end

-- nose |x| of a wild at server time t (inside the tunnel while > wall) + its path position
local function noseX(w: any, t: number): (number, Vector3)
	local pos = WildPath.At(w, t)
	return math.abs(pos.X) - (w.half or 3), pos
end
Ambience._NoseX = noseX

-- public: show a pair of eyes at a tunnel mouth (pos = point just inside the dark opening; side = sign of x)
function Ambience.TunnelPeek(pos: Vector3, side: number, color: Color3?, dur: number?)
	if tier == "OFF" or not enabled then
		return
	end
	ensureEyes()
	for _, ey in ipairs(eyes) do
		if not ey.wild then
			ey.side = if side < 0 then -1 else 1
			ey.wild = { fixed = pos }
			ey.tStart = os.clock()
			ey.tEnd = os.clock() + (dur or EYE_LEAD)
			ey.dustDone = true
			local c = color or Color3.new(1, 1, 1)
			ey.l.Color = c
			ey.r.Color = c
			playAt("tunnel_peek", pos)
			return
		end
	end
end

local function wildList(): { [any]: any }
	local wr = getWR()
	if not wr or type(wr.Get) ~= "function" then
		return {}
	end
	if type(wr.All) == "function" then
		local ok, all = pcall(wr.All)
		if ok and type(all) == "table" and next(all) ~= nil then
			return all
		end
	end
	local list = {}
	for id in pairs(knownWilds) do
		local e = wr.Get(id)
		if e then
			list[id] = e
		end
	end
	return list
end

local function scanWilds(nowSrv: number, focus: Vector3)
	if tier == "OFF" then
		return
	end
	ensureEyes()
	for id, e in pairs(wildList()) do
		if type(e) ~= "table" or e.removed or not e.half then
			continue
		end
		local zc = (typeof(e.pos) == "Vector3" and e.pos.Z) or 0
		if math.abs(zc - focus.Z) > WILD_NEAR then
			continue
		end
		local busy = eyeBusy[id]
		if busy and busy > nowSrv - 0.5 then
			continue
		end
		local ok, res = pcall(function()
			local wall = Config.LaneHalfAt(zc)
			if noseX(e, nowSrv) <= wall + 0.3 then
				return nil
			end
			if noseX(e, nowSrv + EYE_LEAD) > wall then
				return nil
			end
			-- bisect the exit moment (the nose crosses the wall plane)
			local a, b = nowSrv, nowSrv + EYE_LEAD
			for _ = 1, 6 do
				local m = (a + b) / 2
				if noseX(e, m) > wall then
					a = m
				else
					b = m
				end
			end
			return b
		end)
		if ok and res then
			eyeBusy[id] = res
			for _, ey in ipairs(eyes) do
				if not ey.wild then
					ey.wild = e
					ey.tStart = os.clock()
					ey.tEnd = os.clock() + (res - nowSrv)
					ey.dustDone = false
					ey.b = e.b or 1
					ey.half = e.half or 3
					ey.y = math.clamp((tonumber(e.h) or 5) * 0.62, 1.4, 9)
					local c = eyeColor(e.s)
					ey.l.Color = c
					ey.r.Color = c
					stats.eyes += 1
					local _, p = noseX(e, nowSrv)
					local side = if p.X >= 0 then 1 else -1
					local mouth = V3(side * (Config.LaneHalfAt(p.Z) + 1), ey.y, p.Z)
					playAt("tunnel_peek", mouth, 0.05)
					if rarityOf(e.s) >= 5 then
						playAt("spot_tunnel_breath", mouth, 0.05)
					end
					break
				end
			end
		end
	end
end

local function eyeTick(nowSrv: number)
	local clock = os.clock()
	local shown = 0
	for _, ey in ipairs(eyes) do
		local w = ey.wild
		if not w then
			continue
		end
		if clock >= ey.tEnd then
			-- the wild steps out: dust puff at the opening, eyes away
			if not ey.dustDone then
				ey.dustDone = true
				local ok, pos = pcall(function()
					local _, p = noseX(w, nowSrv)
					return p
				end)
				if ok and pos then
					local side = if pos.X >= 0 then 1 else -1
					burst(emDust, V3(side * (Config.LaneHalfAt(pos.Z) - 0.5), 0.8, pos.Z), 8, dustColor(ey.b))
				end
			end
			ey.wild = nil
			table.insert(bulkParts, ey.l)
			table.insert(bulkCFs, HIDE)
			table.insert(bulkParts, ey.r)
			table.insert(bulkCFs, HIDE)
			continue
		end
		local pos: Vector3, side: number
		if w.fixed then
			pos, side = w.fixed, ey.side
		else
			local ok, p = pcall(function()
				local _, pp = noseX(w, nowSrv)
				return pp
			end)
			if not ok or not p then
				ey.tEnd = 0
				continue
			end
			side = if p.X >= 0 then 1 else -1
			-- just behind the nose, at eye height, inside the dark
			pos = V3(side * (math.abs(p.X) - ey.half + 0.35), ey.y, p.Z)
		end
		-- one blink in the middle
		local k = (clock - ey.tStart) / math.max(0.05, ey.tEnd - ey.tStart)
		local open = not (k > 0.45 and k < 0.55)
		local cf = CFrame.lookAt(pos, pos - V3(side, 0, 0))
		table.insert(bulkParts, ey.l)
		table.insert(bulkCFs, if open then cf * CN(-0.75, 0, 0) else HIDE)
		table.insert(bulkParts, ey.r)
		table.insert(bulkCFs, if open then cf * CN(0.75, 0, 0) else HIDE)
		shown += 1
	end
	stats.eyesShown = shown
end

----------------------------------------------------------------------------
-- Lucky Skies (server luck: ReplicatedStorage attributes set by GameService.Admin.SetServerLuck)
----------------------------------------------------------------------------
local lucky, luckyMult = false, 1
local gradePushed = false
local luckyListeners: { (boolean, number) -> () } = {}
Ambience.LuckyChanged = {
	Connect = function(_self, fn: (boolean, number) -> ())
		table.insert(luckyListeners, fn)
		return {
			Disconnect = function()
				local i = table.find(luckyListeners, fn)
				if i then
					table.remove(luckyListeners, i)
				end
			end,
		}
	end,
}
local aurora: { Beam } = {}
local auroraHost: Part? = nil
local auroraOn = false
local luckyArea = ""

local function readLuck(): (boolean, number)
	local m = tonumber(ReplicatedStorage:GetAttribute("SFM_ServerLuck")) or 1
	local e = tonumber(ReplicatedStorage:GetAttribute("SFM_ServerLuckEnd")) or 0
	return m > 1 and workspace:GetServerTimeNow() < e, m
end

local function ensureAurora()
	if auroraHost then
		return
	end
	auroraHost = newPart("AuroraHost", V3(1, 1, 1))
	auroraHost.Transparency = 1
	local cols = {
		{ hex("5effa8"), hex("fff3a0"), hex("7df9ff") },
		{ hex("ffd23f"), hex("9bff7a"), hex("5ee0ff") },
		{ hex("7df9ff"), hex("c9a6ff"), hex("fff3a0") },
	}
	for i = 1, 3 do
		local a0 = Instance.new("Attachment")
		a0.Position = V3(-140, 58 + i * 7, -40 - i * 34)
		a0.Parent = auroraHost
		local a1 = Instance.new("Attachment")
		a1.Position = V3(140, 62 + i * 5, -60 - i * 30)
		a1.Parent = auroraHost
		local b = Instance.new("Beam")
		b.Attachment0 = a0
		b.Attachment1 = a1
		b.Width0 = 26 - i * 4
		b.Width1 = 20 - i * 3
		b.CurveSize0 = 50 + i * 10
		b.CurveSize1 = -40 - i * 8
		b.FaceCamera = true
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Segments = 24
		b.Texture = TEX_SMOKE
		b.TextureMode = Enum.TextureMode.Wrap
		b.TextureLength = 60
		b.TextureSpeed = 0.15 + i * 0.05
		b.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, cols[i][1]),
			ColorSequenceKeypoint.new(0.5, cols[i][2]),
			ColorSequenceKeypoint.new(1, cols[i][3]),
		})
		b.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.6),
			NumberSequenceKeypoint.new(0.8, 0.6),
			NumberSequenceKeypoint.new(1, 1),
		})
		b.Enabled = false
		b.Parent = auroraHost
		table.insert(aurora, b)
	end
end

local function applyLucky()
	local on = lucky and enabled and tier ~= "OFF"
	local area = if curArea == "lobby" then "lobby" else "lane"
	if emLucky then
		if on then
			local id = area .. tier
			if id ~= luckyArea then
				luckyArea = id
				local s = FxTier.Scale()
				if area == "lobby" then
					-- clover leaves + gold flecks over the plots
					applyPreset(emLucky, { col = { hex("5ee84a"), hex("ffd23f"), hex("3fc42f") }, rate = 5, size = 0.35, le = 0.2, tex = TEX_SQUARE, tr = 0.15, speed = { 0.3, 1 }, acc = V3(0.6, -0.9, 0), rot = 160 }, s)
				else
					applyPreset(emLucky, { col = { hex("fff3a0"), hex("ffc21a") }, rate = 6, size = 0.35, le = 1, tex = TEX_SPARK, tr = 0.15, speed = { 0.2, 0.8 }, acc = V3(0, 0.4, 0) }, s)
				end
			end
		elseif emLucky.Enabled then
			emLucky.Enabled = false
			luckyArea = ""
		end
	end
	local wantAurora = on and tier == "FULL"
	if wantAurora then
		ensureAurora()
	end
	if wantAurora ~= auroraOn then
		auroraOn = wantAurora
		for _, b in ipairs(aurora) do
			b.Enabled = wantAurora
		end
	end
end

-- the warm colour grade belongs to Grade (it owns SFM_CC / SFM_Atmosphere / SFM_Bloom): push/pop "lucky" once
local function syncGrade()
	if lucky == gradePushed then
		return
	end
	local g = getGrade()
	if not g then
		return
	end
	if lucky and type(g.Push) == "function" then
		if pcall(g.Push, "lucky") then
			gradePushed = true
		end
	elseif not lucky and type(g.Pop) == "function" then
		pcall(g.Pop, "lucky")
		gradePushed = false
	end
end

local function luckCheck()
	local on, m = readLuck()
	if on ~= lucky or m ~= luckyMult then
		lucky, luckyMult = on, m
		applyLucky()
		for _, fn in ipairs(table.clone(luckyListeners)) do
			pcall(fn, lucky, luckyMult)
		end
	end
	syncGrade()
end

function Ambience.IsLuckySkies(): (boolean, number)
	return lucky, luckyMult
end

local function auroraTick(t: number, focus: Vector3)
	if not auroraOn or not auroraHost then
		return
	end
	auroraHost.CFrame = CN(0, 0, focus.Z)
	if luckyMult >= 10 then
		-- x10+: slow rainbow drift (10 Hz on 3 beams)
		for i, b in ipairs(aurora) do
			local h = (t * 0.05 + i * 0.21) % 1
			b.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHSV(h, 0.6, 1)),
				ColorSequenceKeypoint.new(0.5, Color3.fromHSV((h + 0.15) % 1, 0.55, 1)),
				ColorSequenceKeypoint.new(1, Color3.fromHSV((h + 0.3) % 1, 0.6, 1)),
			})
		end
	end
end

----------------------------------------------------------------------------
-- shots + footsteps (public hooks)
----------------------------------------------------------------------------
local lastShotPos, lastShotAt = V3(1e9, 0, 0), -10

-- A9: the world reacts to a shot landing at pos (call it where the bullet lands, hit or miss).
-- opts: { wildId = id? } (that wild is not made to flinch)
function Ambience.OnShot(pos: Vector3, opts: any?)
	if typeof(pos) ~= "Vector3" or tier == "OFF" or not enabled then
		return
	end
	local clock = os.clock()
	if clock - lastShotAt < 0.1 and (pos - lastShotPos).Magnitude < 1 then
		return -- duplicate (explicit hook + the Effects.Bullet fallback)
	end
	lastShotPos, lastShotAt = pos, clock
	stats.shots += 1
	-- (1) birds / butterflies / fish within 45 studs scatter
	if scatterCritters(pos, 45) > 0 then
		playAt("critter_flee", pos, 0.4)
	end
	-- (2) leaves (petals / snow: the canopy's colour) fall from the nearest tree canopy in range
	local best, bd = nil, SHOT_LEAF_R
	for p in pairs(trees) do
		local d = (p.Position - pos).Magnitude
		if d < bd then
			best, bd = p, d
		end
	end
	if best then
		burst(emLeaf, best.Position - V3(0, best.Size.Y * 0.3, 0), if bd > 40 then 6 else 3, best.Color)
	end
	-- (2b) glowing crystals / runes / lava / neon near the impact throw a few sparks
	local glow, gd = nil, SHOT_SPARK_R
	for _, c in ipairs(activeColor) do
		local d = (c.pos - pos).Magnitude
		if d < gd then
			glow, gd = c, d
		end
	end
	if glow then
		burst(emSpark, glow.pos, 5, glow.base)
	end
	-- (3) tufts / bushes / shrooms at the impact wobble hard; otherwise the 3 nearest on the rims shake a little
	if kickNear(pos, 9, 3.2) == 0 then
		local near = {}
		for key, g in pairs(bounceGroups) do
			local d = (g.base - pos).Magnitude
			if d < SHOT_SHAKE_R then
				table.insert(near, { key = key, d = d })
			end
		end
		table.sort(near, byD)
		for i = 1, math.min(3, #near) do
			if kick(near[i].key, pos, 2.6 * (1 - 0.6 * near[i].d / SHOT_SHAKE_R)) and i == 1 then
				playAt("bounce_soft", bounceGroups[near[i].key].base, 0.25)
			end
		end
	end
	-- (4) nearby wilds flinch (WildRenderer owns their placement: only through its Flinch API when it has one)
	local wr = getWR()
	if wr and type(wr.Flinch) == "function" then
		local hitId = type(opts) == "table" and opts.wildId or nil
		for id, e in pairs(wildList()) do
			if id ~= hitId and type(e) == "table" and typeof(e.pos) == "Vector3" then
				local d = (e.pos - pos).Magnitude
				if d < 10 then
					pcall(wr.Flinch, id, 1 - d / 10)
				end
			end
		end
	end
end

local function groundColorAt(pos: Vector3): Color3
	if pos.Z > LANE_START - 1 and pos.Y > 8 then
		return hex("3f9e2a") -- plot grass, a value darker than the floor
	end
	local b = Config.BiomeAt(pos.Z)
	local bi = b and Config.Biomes[b]
	local ok, c = pcall(Color3.fromHex, tostring(bi and (bi.floor or bi.ground) or "3f9e2a"))
	if not ok then
		c = hex("3f9e2a")
	end
	return c:Lerp(Color3.new(0, 0, 0), 0.25)
end

-- A11: a small dust puff at a foot position (also wobbles the tufts it lands in)
function Ambience.OnFootstep(pos: Vector3, color: Color3?, count: number?)
	if typeof(pos) ~= "Vector3" or tier == "OFF" or not enabled then
		return
	end
	stats.steps += 1
	burst(emDust, pos + V3(0, 0.3, 0), count or 2, color or groundColorAt(pos))
	kickNear(pos, 3.5, 1.6)
end

local charStates: { [Model]: boolean } = {}
local function watchCharacter(char: Model)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum or not hum:IsA("Humanoid") then
		return
	end
	charStates[char] = true
	local h = hum :: Humanoid
	h.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Landed then
			local root = char:FindFirstChild("HumanoidRootPart")
			local cam = workspace.CurrentCamera
			if root and root:IsA("BasePart") and cam and (root.Position - cam.CFrame.Position).Magnitude < FOOT_RANGE then
				Ambience.OnFootstep(root.Position - V3(0, h.HipHeight + root.Size.Y / 2, 0), nil, 6)
			end
		end
	end)
	char.AncestryChanged:Connect(function(_, parent)
		if not parent then
			charStates[char] = nil
		end
	end)
end

local function footTick(camPos: Vector3)
	local n = 0
	for char in pairs(charStates) do
		if n >= 6 then
			break
		end
		local root = char:FindFirstChild("HumanoidRootPart")
		local hum = char:FindFirstChildOfClass("Humanoid")
		if root and hum and root:IsA("BasePart") and (root.Position - camPos).Magnitude < FOOT_RANGE then
			n += 1
			if hum.MoveDirection.Magnitude > 0.1 and hum.FloorMaterial ~= Enum.Material.Air then
				Ambience.OnFootstep(root.Position - V3(0, hum.HipHeight + root.Size.Y / 2, 0))
			end
		end
	end
end

----------------------------------------------------------------------------
-- main loop
----------------------------------------------------------------------------
local clock0 = os.clock()
local function step(dt: number)
	stats.frames += 1
	local t = os.clock() - clock0
	local camPos, look = cameraInfo()
	local focus = focusPoint(camPos, look)

	rebuildAcc += dt
	if rebuildAcc >= REBUILD_EVERY or (camPos - lastRebuildPos).Magnitude > REBUILD_MOVE then
		rebuildAcc = 0
		local area, b = areaAt(focus)
		if area ~= curArea or b ~= curBiome then
			setArea(area, b)
			applyLucky()
		end
		if host then
			host.CFrame = CN(focus + V3(0, 6, 0))
		end
		rebuildActive(camPos, look)
	end

	if t >= nextGust then
		gustT0 = t
		gustZ0 = camPos.Z + 80
		nextGust = t + rng:NextNumber(GUST_EVERY[1], GUST_EVERY[2])
	end

	stepSprings(dt)

	acc += dt
	if acc >= TICK then
		acc = 0
		local c0 = os.clock()
		decorTick(t)
		local cost = os.clock() - c0
		stats.ticks += 1
		stats.lastMs = cost * 1000
		stats.maxMs = math.max(stats.maxMs, cost * 1000)
		costSum += math.min(cost, 1e-3) -- one hitch (GC, tab switch) must not halve the radius; steady cost does
		costN += 1
		if costN >= THROTTLE_WINDOW then
			local avg = costSum / costN
			stats.avgMs = avg * 1000
			local rMax = R_TIER[tier] or 0
			if avg > BUDGET_HI then
				radius = math.max(R_MIN, radius * 0.5)
				rebuildAcc = REBUILD_EVERY -- shrink the near set right away
			elseif avg < BUDGET_LO and radius < rMax then
				radius = math.min(rMax, radius * 1.15)
			end
			stats.radius = radius
			costSum, costN = 0, 0
		end
	end

	colorAcc += dt
	if colorAcc >= COLOR_TICK then
		colorAcc = 0
		colorTick(t)
		chestTick()
		nudgeTick(t)
		auroraTick(t, focus)
	end

	-- critters + eyes: every frame (only these need 60 Hz), one BulkMoveTo
	local nowSrv = workspace:GetServerTimeNow()
	critterTick(t, dt, focus)
	wildAcc += dt
	if wildAcc >= WILD_SCAN then
		wildAcc = 0
		scanWilds(nowSrv, focus)
	end
	eyeTick(nowSrv)
	if #bulkParts > 0 then
		workspace:BulkMoveTo(bulkParts, bulkCFs, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(bulkParts)
		table.clear(bulkCFs)
	end

	flushBursts()

	footAcc += dt
	if footAcc >= FOOT_EVERY then
		footAcc = 0
		footTick(camPos)
	end

	slowAcc += dt
	if slowAcc >= 1 then
		slowAcc = 0
		luckCheck()
	end
end
Ambience._Step = step -- (headless tests)

-- everything back to rest, every client effect hidden (tier OFF / disabled)
local function shutdown()
	for _, e in ipairs(active) do
		e.active = false
	end
	table.clear(active)
	for _, e in pairs(entries) do
		restore(e)
	end
	for _, c in pairs(colorEntries) do
		restoreColor(c)
	end
	table.clear(activeColor)
	for _, c in ipairs(critters) do
		hideCritter(c)
	end
	for _, ey in ipairs(eyes) do
		ey.wild = nil
		table.insert(bulkParts, ey.l)
		table.insert(bulkCFs, HIDE)
		table.insert(bulkParts, ey.r)
		table.insert(bulkCFs, HIDE)
	end
	if #bulkParts > 0 then
		workspace:BulkMoveTo(bulkParts, bulkCFs, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(bulkParts)
		table.clear(bulkCFs)
	end
	table.clear(springs)
	table.clear(burstQueue)
	springCount = 0
	for _, em in ipairs({ emA, emB, emLucky } :: { any }) do
		em.Enabled = false
	end
	for _, b in ipairs(aurora) do
		b.Enabled = false
	end
	auroraOn = false
	luckyArea = ""
	curPreset = ""
	lastRebuildPos = V3(1e9, 1e9, 1e9)
	stats.active, stats.colorActive, stats.critters, stats.eyesShown, stats.moved = 0, 0, 0, 0, 0
end

local function applyTier()
	tier = FxTier.Get()
	if R_TIER[tier] == nil then
		tier = "FULL"
	end
	stats.tier = tier
	if enabled and tier ~= "OFF" then
		radius = R_TIER[tier]
		stats.radius = radius
		curPreset = ""
		luckyArea = ""
		local camPos, look = cameraInfo()
		local area, b = areaAt(focusPoint(camPos, look))
		setArea(area, b)
		applyLucky()
		for _, c in ipairs(critters) do
			c.home = V3(0, -500, 0)
		end
		rebuildAcc = REBUILD_EVERY
		lastRebuildPos = V3(1e9, 1e9, 1e9)
		if not hbConn then
			hbConn = RunService.Heartbeat:Connect(function(dt)
				local ok, err = pcall(step, dt)
				if not ok then
					warn("[Ambience] update error:", err)
				end
			end)
		end
	else
		if hbConn then
			hbConn:Disconnect()
			hbConn = nil
		end
		shutdown()
	end
end

function Ambience.SetEnabled(on: boolean)
	enabled = on ~= false
	applyTier()
end

function Ambience.Stats()
	local s = table.clone(stats)
	s.presetChanges = presetChanges
	s.running = hbConn ~= nil
	s.lucky = lucky
	s.aurora = auroraOn
	return s
end

function Ambience.Init()
	if started then
		return
	end
	started = true
	ensureEmitters()
	-- cloud drift (Terrain Clouds follow GlobalWind; client-side, only when the place has no wind of its own)
	pcall(function()
		if workspace.GlobalWind.Magnitude < 0.1 then
			workspace.GlobalWind = V3(6, 0, -3)
		end
	end)

	for _, tag in ipairs(ALL_TAGS) do
		for _, inst in ipairs(CollectionService:GetTagged(tag)) do
			onTagged(inst, tag)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
			onTagged(inst, tag)
		end)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
			if inst:IsA("BasePart") then
				removePart(inst :: BasePart)
			end
		end)
	end

	-- wild ids for the tunnel eyes when WildRenderer has no All(): new spawns + built models seen in ClientWild
	pcall(function()
		local Net = require(Shared:WaitForChild("Net"))
		Net.Get("WildSpawn").OnClientEvent:Connect(function(payload)
			if type(payload) ~= "table" then
				return
			end
			if payload.id ~= nil then
				knownWilds[payload.id] = true
			else
				for _, d in ipairs(payload) do
					if type(d) == "table" and d.id ~= nil then
						knownWilds[d.id] = true
					end
				end
			end
		end)
		Net.Get("WildRemove").OnClientEvent:Connect(function(payload)
			local ids = if type(payload) == "table" then payload else { payload }
			for _, id in ipairs(ids) do
				knownWilds[id] = nil
				eyeBusy[id] = nil
			end
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(2)
			pcall(function()
				local f = workspace:FindFirstChild("ClientWild")
				if f then
					for _, m in ipairs(f:GetChildren()) do
						local id = m:GetAttribute("WildId")
						if id ~= nil then
							knownWilds[id] = true
						end
					end
				end
			end)
			if not hbConn then
				pcall(luckCheck) -- tier OFF: step() is not running, but the "lucky" grade must still end with the luck
			end
		end
	end)

	-- shot fallback until ModeController calls Ambience.OnShot itself: misses go through Effects.Bullet (it yields
	-- until the bullet lands). OnShot ignores the duplicate when both fire.
	pcall(function()
		local Effects = getFx()
		if Effects and type(Effects.Bullet) == "function" and not Effects._ambWrapped then
			local orig = Effects.Bullet
			Effects._ambWrapped = true
			Effects.Bullet = function(fromPos, toPos, ...)
				local r = table.pack(orig(fromPos, toPos, ...))
				pcall(Ambience.OnShot, toPos)
				return table.unpack(r, 1, r.n)
			end
		end
	end)

	-- characters (footstep dust + landing puffs + walking through tufts)
	local function hook(plr: Player)
		if plr.Character then
			task.spawn(watchCharacter, plr.Character)
		end
		plr.CharacterAdded:Connect(function(c)
			task.spawn(watchCharacter, c)
		end)
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		hook(plr)
	end
	Players.PlayerAdded:Connect(hook)

	-- Lucky Skies
	ReplicatedStorage:GetAttributeChangedSignal("SFM_ServerLuck"):Connect(luckCheck)
	ReplicatedStorage:GetAttributeChangedSignal("SFM_ServerLuckEnd"):Connect(luckCheck)

	FxTier.Changed:Connect(applyTier)
	applyTier()
	luckCheck()
end

return Ambience
