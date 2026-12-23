-- Snipe for Monsters :: PlotService (server). v7 (SPEC7): the six plots stand in ONE ROW IN FRONT of the lane
-- (like Snipe For Animals), side by side along X, all facing -Z down the lane. Config.PlotOrigin(i) is unrotated
-- but everything is still built in plot-local space with CFrame maths (origin * CFrame.new(local)) so a later
-- layout change stays a Config edit. Plot-local frame: x = across the plot, z = 0 is the plot FRONT, +z goes away
-- from the lane. v7b: plots start Layout.FrontGap behind the plateau front edge (WORLD z 0); the open grass
-- strip WORLD z 0..FrontGap in front of them belongs to the shared plateau.
-- v9 COMPACT LOBBY (user: "too spread out"): pitch 100 (v8 136), row x +-304 (v8 400), FrontGap 36 (kept: the user
-- wants space between the lane and the plots), plateau 82 deep (v8 110), back cliff 40 deep, pen 68 x 40 (v8 71 x 60).
-- Each plot: plateau ground (full PlotPitch wide so neighbours meet: one continuous plateau x +-RowHalf, WORLD
-- z 0..FrontGap+82; the outer plots reach the row ends) with a plain studded dirt front face at WORLD z 0 (Y 0..12,
-- no caves, grass drips) and an invisible edge blocker along it, fenced pen (walk-in opening in the FRONT fence,
-- toward the lane) whose pets WANDER inside it (v9), training ring/dummy on the open grass IN FRONT of the plot (v9b); v8: the plot FACES THE
-- LANE like a shop front: gun shop + sell stall + FREE chest in a row across the front-left (counters facing -Z),
-- double-sided capacity sign beside the pen opening and double-sided dummy sign beside the dummy (readable faces
-- -Z and +Z), spawn behind the pen (facing the lane), 3-tier terraced back cliff (plot-local z 82..122), low fences
-- + bushes toward the neighbours.
-- Built once (buildRow): the lane-wide yellow SHOOTING STRIP (one solid studded orange part + glowing edge line, WORLD
-- x -LaneHalf..LaneHalf, z 0..8 = Config.ShootStrip; no pads: anyone steps onto it anywhere to shoot), the ONE shared
-- Monster Hunter (model "BountyHunter") right behind the strip's centre at WORLD (-4, RimY, 13) (v9)
-- (prompt Action "Quests", PlotIndex 0 = shared), ONE shared set of the 3 leaderboards (1.5x) on the first back-cliff
-- tier at x = 0, and the terraced side ends of the plateau at x = +-RowHalf.
-- Decor.BuildWorld / Decor.BuildValley (VALLEY agent) build everything else (trench floor, lane, surroundings).
-- API: Init, Assign, Release, RenderPen, RenderEggs(plotIndex, slots, changed?, how?), SetDummy, SetChestReady, SetRange (no-op), SetCap, SpawnCFrame,
--      SetSignAfford(plotIndex, dummyAffordable, capAffordable), SetLeaderboards(rows),
--      SetPlotIncome(plotIndex, perSec, mult), SetTutorialSign(plotIndex, on).
-- Prompt Actions: Guns, Sell, Chest, Pen, OpenEgg (Slot 1..3), Train, BuyDummySign, BuyCapSign, Quests (PlotIndex 0).
-- Tutorial anchors (children of each plot model): ObjSnipe (above the centre of the shared shooting strip),
-- ObjDummySign, ObjGunShop, ObjTrain, ObjPen.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Build = require(script.Parent.Build)
local Decor = require(script.Parent.Decor)
local Atmosphere = require(script.Parent.Atmosphere)
local Signs = require(script.Parent.PlotSigns)
local DecorExtra = require(script.Parent.DecorExtra)
local Art = require(script.Parent.WorldArt)
local PlotLook = require(script.Parent.PlotLook)

local Layout = Config.Layout
local P = Build.part
local M = Enum.Material
local V3 = Vector3.new
local CN = CFrame.new
local ANG = CFrame.Angles
local NS = { shadow = false }

local MAX_SLOTS = (Layout.PenCols or 6) * (Layout.PenRows or 3) -- 18
local BY = tonumber(Layout.RimY) or tonumber(Layout.BaseY) or 12

local function lv(name: string, default: Vector3): Vector3
	local v = Layout[name]
	if typeof(v) == "Vector3" then
		return v
	end
	return default
end

-- world layout numbers (v9d compact lobby: pitch 74, row x +-226, open front strip 36, plateau 70 + back cliff 40)
local PITCH = tonumber(Layout.PlotPitch) or 74
local HALF_PITCH = PITCH / 2 -- 37: plot grounds span x -37..37 so neighbouring plots meet edge to edge
local ROW_HALF = tonumber(Layout.RowHalf) or 226 -- the outer plots' grounds stretch out to +-ROW_HALF

-- plot-local layout (x +-37, z 0..BACK_Z field, BACK_Z..ROW_BACK back cliff). Every plot-local spot comes from
-- Config.Layout (single source of truth: the CLIENT frames its training camera with the same numbers).
local FIELD_HALF = HALF_PITCH -- v9c: = PlotPitch / 2: the shared seam fence between two touching plots
local PATH_D = 8 -- orange shooting strip z 0..8 (SFA)
local LANE_HALF = tonumber(Layout.LaneHalf) or 40 -- v7c: the shooting strip spans world x -LANE_HALF..LANE_HALF
-- v9: the shared Monster Hunter (model "BountyHunter") stands right behind the CENTRE of the yellow strip (world),
-- on the open grass between the strip (z 0..8) and the plots' stall rows (world z >= 19), facing +Z (the plots).
-- (v8's spot (-52, 12, 12) is now plot 3's front spot = Config.PlotFrontCFrame(3).)
local BOUNTY_POS = V3(2, BY, 13)
local ROW_BACK = tonumber(Layout.PlotDeep) or 110 -- back cliff ends this far behind the plot FRONT (plot-local z)
local BACK_Z = ROW_BACK - 40 -- back cliff face (v9d: 70; v9c 82, v8 110); the 3-tier back cliff is 40 deep
local BACK_TOP1, BACK_TOP2, BACK_TOP3 = BY + 18, BY + 32, BY + 46
-- v7b: plots start FrontGap studs behind the ledge (Config.PlotOrigin z = FrontGap). The shared ledge, the plateau front
-- face (world z 0), the shooting strip and the open grass strip in front of the plots stay at WORLD z 0..FrontGap.
local FRONT_GAP = tonumber(Layout.FrontGap) or 0
local ROW_BACK_W = FRONT_GAP + ROW_BACK -- world z the back cliffs / plateau side ends reach (v9d: 146 = Decor ROW_BACK)
local BACK_TIERS = {
	{ d = 7, top = BACK_TOP1 },
	{ d = 11, top = BACK_TOP2 },
	{ d = ROW_BACK - BACK_Z - 18, top = BACK_TOP3 },
}
local BODY_BOTTOM = -12 -- plateau body goes below the trench floor (Y 0)
local CAP = 2

local TRAIN_ZONE = lv("TrainZone", lv("TrainPad", V3(24, BY, -4)))
local TRAIN_R = tonumber(Layout.TrainRadius or Layout.TrainZoneRadius) or 5
local DUMMY_POS = lv("Dummy", V3(24, BY, -20))
local SPAWN = lv("Spawn", V3(0, BY, -6)) -- v9c: spawn at the FRONT of the plot
-- v8: the plot FACES THE LANE like a shop front: Gun Shop, SELL stall and FREE chest stand in a row across the
-- plot's front-left (v9: plot-local z 6, between the open grass and the pen's front fence at z 16), counters /
-- prompts facing -Z (the ledge). The centre x -5..5 stays clear (walk-in opening of the pen).
local BOOTHS = Layout.Booths or {}
local SHOP_POS = if typeof(BOOTHS.Shop) == "Vector3" then BOOTHS.Shop else V3(-28, BY, 6)
local SELL_POS = if typeof(BOOTHS.Sell) == "Vector3" then BOOTHS.Sell else V3(-14, BY, 6)
local CHEST_POS = lv("Chest", V3(9, BY, 6))

-- pen rectangle (plot-local XZ): v9 compact pen 68 x 40 (v8: 71 x 60), 18 slots; v9b: the training area moved out to
-- the front grass, so the pen takes the freed right side (x up to 30; walkway 30..46 to the side fence)
-- v9c (user: "close in these gaps"): the pen spans the WHOLE plot width; its side fences ARE the shared seam fences
-- (x = +-FIELD_HALF, built by the field code), so there is no grass gap between pen and seam fence any more.
-- v9e (user: "fix the fence so it's all the same colour when I upgrade"): the pen has its OWN four fences again
-- (1.5 studs inside the plot edge), all in the pen's upgrade style; there is no separate seam fence any more.
local PEN_X1, PEN_X2, PEN_Z1, PEN_Z2 = -FIELD_HALF + 1.5, FIELD_HALF - 1.5, 16, 56 -- v9e: 71 x 40
local PEN_GAP = 5 -- half width of the walk-in opening in the FRONT fence (local -z: faces the ledge / lane), centred at x 0
-- v8: flat upgrade signs stand at the plot FRONT (readable face -Z toward the ledge / open grass, the same text on
-- the back face for players coming from the spawn): capacity sign right of the pen's walk-in opening (stall row
-- line); v9b: dummy sign on the open front grass beside the dummy (left of it), both faces readable.
local DUMMY_SIGN = lv("DummySign", V3(10, BY, -20))
local CAP_SIGN = lv("CapSign", V3(23, BY, 8))

local GRASS = Art.Grass.mid -- v18: calmer base, patches and paths on top (PlotLook)
local DIRT = Art.Rock.mid
-- v13 WP3 (LIVING_WORLD.md c, value steps): terrace tier k = GRASS lerped 7 % x k toward sky-green 9fc9a8 with
-- value -3 % x k; dirt lerped 6 % x k toward 7a6a60. Decor's cliff bands continue the same ramp from tier 4.
local TIER_GRASS: { Color3 }, TIER_DIRT: { Color3 } = {}, {}
for k = 1, 5 do
	TIER_GRASS[k] = Color3.fromHex(Art.Grass.mid):Lerp(Color3.fromHex("9fc9a8"), 0.05 * k)
	TIER_DIRT[k] = Color3.fromHex(Art.Rock.mid):Lerp(Color3.fromHex("7a6a60"), 0.06 * k)
end
local ORANGE1 = "ee9a2c"

local function startCap(): number
	return math.clamp(math.floor(tonumber(Config.StartCap) or 8), 1, MAX_SLOTS)
end

-- fence look per capacity level (wood -> white picket -> stone -> gold -> blue -> purple)
local FENCE_STYLES = {
	{ post = "a8703f", rail = "c58a4e" },
	{ post = "f2f2f2", rail = "ffffff" },
	{ post = "8d939b", rail = "aab0b8" },
	{ post = "e8b020", rail = "ffd23a" },
	{ post = "3f8cff", rail = "8fc4ff" },
	{ post = "7a2fe0", rail = "a35cff" },
}

local PlotService = {}

----------------------------------------------------------------------------
-- lazy requires
----------------------------------------------------------------------------
local MonsterBuilder: any = nil
local ModelKit: any = nil
local function getMB(): any
	if not MonsterBuilder then
		MonsterBuilder = require(Shared:WaitForChild("MonsterBuilder") :: ModuleScript)
	end
	return MonsterBuilder
end
local function getMK(): any
	if not ModelKit then
		ModelKit = require(Shared:WaitForChild("ModelKit") :: ModuleScript)
	end
	return ModelKit
end

----------------------------------------------------------------------------
-- state
----------------------------------------------------------------------------
-- v9: pen pets WANDER inside their pen (state in plot-local x / z + heading yaw, see stepPen). rad = footprint
-- radius (keeps the pet off the fence and away from the other pets), speed in studs/s (smaller pets are faster),
-- gait = walk-bob phase (advances per stud walked).
type PenEntry = {
	key: string, model: Model, root: BasePart?, rel: CFrame, phase: number, usePivot: boolean,
	x: number, z: number, yaw: number, tx: number, tz: number, walking: boolean, waitUntil: number,
	speed: number, rad: number, gait: number,
	sentHop: number?, sentLook: number?, -- v16: last pose sent while standing
	mesh: boolean?, -- v12: static 3D mesh (MonsterBuilder IsMesh): forward lean + idle look-around, lift-compensated
	hx: number?, hz: number?, -- v12: half footprint (model x / z, unclamped) for that lift compensation
}
type Plot = {
	index: number,
	origin: CFrame,
	model: Model,
	spawn: SpawnLocation,
	penFolder: Folder,
	penSlots: { [number]: PenEntry },
	eggFolder: Folder?,
	eggs: { [number]: { kind: string, part: BasePart } }, -- v14: placed eggs per spot (see RenderEggs)
	chest: any,
	range: number,
	owner: Player?,
	dummyIndex: number,
	cap: number,
	fence: { posts: { BasePart }, rails: { BasePart }, level: number, applied: boolean? },
	dummySign: any,
	capSign: any,
	perShot: TextLabel?,
	boards: { [string]: any },
	billboard: any,
	incomeText: string?,
	thumbToken: number,
	tutorialSign: boolean?,
}

local plots: { Plot } = {}
local initStarted = false
local coreReady = false
local plotsFolder: Folder? = nil
local boardRows: any = nil

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local function at(O: CFrame, x: number, y: number, z: number): CFrame
	return O * CN(x, y, z)
end

-- axis-aligned box in frame F (F may be rotated: Size axes follow F). Corners given in F-local coords.
local function box(par: Instance, F: CFrame, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, col: any, opts: any?): BasePart
	local o = opts or { collide = true, studs = "all" }
	return P(par, V3(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0)), F * CN((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), col, M.Plastic, o)
end

----------------------------------------------------------------------------
-- v13 WP1 (living world): CollectionService tags on existing plot decor only (Client/Ambience animates them).
----------------------------------------------------------------------------
local function ambTag(p: any, tag: string, attrs: { [string]: any }?)
	pcall(DecorExtra.Tag, p, tag, attrs)
end

-- canopy of a Build.voxelTree just built into par (children that were not there before): sway about the trunk top
local function ambTagTree(par: Instance, before: { [Instance]: boolean })
	local new, trunk = {}, nil
	for _, c in ipairs(par:GetChildren()) do
		if not before[c] and c:IsA("BasePart") then
			table.insert(new, c)
			if not trunk or c.Position.Y < trunk.Position.Y then
				trunk = c
			end
		end
	end
	if not trunk then
		return
	end
	local pivot = trunk.Position + V3(0, trunk.Size.Y / 2, 0)
	for _, c in ipairs(new) do
		if c ~= trunk then
			ambTag(c, "AmbSway", { AmbPivot = pivot })
			if c.Position.Y < pivot.Y + trunk.Size.Y * 0.5 then
				ambTag(c, "AmbTree")
			end
		end
	end
end

local function childSet(par: Instance): { [Instance]: boolean }
	local set = {}
	for _, c in ipairs(par:GetChildren()) do
		set[c] = true
	end
	return set
end

-- striped stall awning (PlotSigns stall(): stripes above 8.5 studs in the stall frame C + their valances): flutter
-- about each stripe's back edge
local function ambTagAwning(folder: Instance?, C: CFrame)
	if not folder then
		return
	end
	local stripes, valances = {}, {}
	for _, c in ipairs(folder:GetChildren()) do
		if c:IsA("BasePart") and c.Name ~= "SignHolder" and c.Transparency < 0.99 then
			local lp = C:PointToObjectSpace(c.Position)
			if lp.Y > 8.5 and c.Size.Z > 2 then
				table.insert(stripes, { part = c, x = lp.X, pivot = (c.CFrame * CN(0, 0, c.Size.Z / 2)).Position })
			elseif lp.Y > 7 and math.abs(c.Size.Y - 1) < 0.01 and c.Size.Z < 0.5 then
				table.insert(valances, { part = c, x = lp.X }) -- the short valance hanging off a stripe's front edge
			end
		end
	end
	local axis = C.RightVector
	for _, st in ipairs(stripes) do
		ambTag(st.part, "AmbFlutter", { AmbPivot = st.pivot, AmbAxis = axis })
	end
	for _, v in ipairs(valances) do
		local best, bd = nil, math.huge
		for _, st in ipairs(stripes) do
			local d = math.abs(st.x - v.x)
			if d < bd then
				best, bd = st, d
			end
		end
		if best then
			ambTag(v.part, "AmbFlutter", { AmbPivot = best.pivot, AmbAxis = axis })
		end
	end
end

----------------------------------------------------------------------------
-- fences: chunky studded posts + 2 rails (plot-local; O may be rotated)
----------------------------------------------------------------------------
local function fenceLine(par: Instance, O: CFrame, x1: number, z1: number, x2: number, z2: number, h: number, spacing: number, postCol: string, railCol: string, bag: any?)
	local a = V3(x1, BY, z1)
	local b = V3(x2, BY, z2)
	local d = b - a
	local len = d.Magnitude
	if len < 0.5 then
		return
	end
	local n = math.max(1, math.floor(len / spacing + 0.5))
	for k = 0, n do
		local p = a + d * (k / n)
		local post = P(par, V3(1.5, h, 1.5), O * CN(p + V3(0, h / 2, 0)), postCol, M.Plastic, { collide = true, studs = "all" })
		-- cap: one tone with the rails, so a post is never one bare block
		local cap = P(par, V3(1.9, 0.5, 1.9), O * CN(p + V3(0, h + 0.2, 0)), railCol, M.Plastic, { shadow = false, studs = "all" })
		if bag then
			table.insert(bag.posts, post)
			table.insert(bag.rails, cap)
		end
	end
	local cf = CFrame.lookAt((a + b) / 2, b)
	for _, yy in ipairs({ h * 0.38, h * 0.78 }) do
		local rail = P(par, V3(0.7, 0.8, len), O * (cf + V3(0, yy, 0)), railCol, M.Plastic, { collide = true, studs = "all" })
		if bag then
			table.insert(bag.rails, rail)
		end
	end
end

----------------------------------------------------------------------------
-- face helpers. F = face frame: F's X axis runs along the face, the face lies in F's z = 0 plane and its
-- outward normal is F's -Z. Works for any rotation (plots, plaza, side walls).
----------------------------------------------------------------------------
-- grass "drips" hanging over the top edge of a vertical face
local function drips(par: Instance, r: Random, F: CFrame, a0: number, a1: number, topY: number)
	local a = a0 + r:NextNumber() * 6
	while a < a1 - 4 do
		local dw = 3 + r:NextInteger(0, 3) * 1.5
		local dh = 1 + r:NextInteger(1, 3)
		P(par, V3(dw, dh, 1), F * CN(a + dw / 2, topY - CAP - dh / 2 + 0.01, -0.4), GRASS, M.Plastic, { shadow = false, studs = "all" })
		a += dw + 6 + r:NextNumber() * 10
	end
end

-- v8 (SPEC8): NO checkerboards. Every floor / wall / strip is ONE solid-colour Plastic part with Roblox Studs on
-- all six faces (classic LEGO texture). The orange shooting strip is ONE studded part (was a 2-tone tile checker).
local function strip(par: Instance, F: CFrame, x0: number, x1: number, z0: number, z1: number, col: string, y: number?)
	local len, dep = math.abs(x1 - x0), math.abs(z1 - z0)
	local yy = (y or BY) + 0.1
	return P(par, V3(len, 0.2, dep), F * CN((x0 + x1) / 2, yy, (z0 + z1) / 2), col, M.Plastic, { shadow = false, studs = "all", name = "PathStrip" })
end

-- glowing orange ledge line along F's X (x0..x1) on top of the edge at F z = 0 (+ soft glow + face glow)
-- v7c: glow = the visible white/yellow line (only along the lane-wide shooting strip), wall = the invisible
-- walk-blocker (along the WHOLE plateau front edge)
local function ledgeLine(par: Instance, F: CFrame, x0: number, x1: number, glow: boolean, wall: boolean)
	local w = x1 - x0
	local cx = (x0 + x1) / 2
	if wall then
		-- invisible walk-blocker (CanQuery = false: shots pass through)
		P(par, V3(w, 14, 1), F * CN(cx, BY + 7, -0.5), "ffffff", M.SmoothPlastic, { collide = true, transparency = 1, shadow = false, name = "LedgeWall" })
	end
	if not glow then
		return
	end
	-- v6: SFA's rim edge is a bright WHITE-hot line with a warm yellow glow fading into the orange path
	P(par, V3(w, 0.34, 0.9), F * CN(cx, BY + 0.07, 0.42), "fffbe6", M.Neon, { shadow = false, name = "Ledge" })
	P(par, V3(w, 0.3, 0.8), F * CN(cx, BY + 0.08, 1.27), "ffe07a", M.Neon, { shadow = false, transparency = 0.3 })
	P(par, V3(w, 0.6, 0.2), F * CN(cx, BY - 0.3, -0.05), "fff0b0", M.Neon, { shadow = false, transparency = 0.2, name = "LedgeFace" })
end

-- a tall terraced studded-dirt cliff with studded grass tops. F: face frame (front tier face at F z = 0, the cliff
-- extends toward F +z). a0..a1 along the face.
local function terraceCliff(par: Instance, r: Random, F: CFrame, a0: number, a1: number, tiersSpec: { { d: number, top: number } }, trees: boolean)
	local z = 0
	for ti, t in ipairs(tiersSpec) do
		local z1 = z + t.d
		-- v8: one solid studded dirt body + one solid studded grass cap per tier (no brick / field checkers)
		-- v13 WP3: per-tier value step (TIER_GRASS / TIER_DIRT) so the plot floor stays the brightest green
		box(par, F, a0, a1, BODY_BOTTOM, t.top - CAP, z, z1, TIER_DIRT[ti] or DIRT)
		box(par, F, a0, a1, t.top - CAP, t.top, z, z1, TIER_GRASS[ti] or GRASS)
		Art.Face(par, F * CN(0, 0, z), a0, a1, if ti == 1 then BY else tiersSpec[ti - 1].top - 0.5, t.top - CAP, r, {
			rock = Art.Tones(TIER_DIRT[ti] or DIRT), grass = TIER_GRASS[ti] or GRASS, grassDark = Art.Grass.deep, rocks = 0.9, roots = 0.5,
		})
		if trees and t.d >= 8 then
			-- uneven groups, never one tree every so many studs
			local a = a0 + 5 + r:NextNumber() * 12
			while a < a1 - 5 do
				local spot = F * CN(a, t.top, z + t.d * (0.45 + r:NextNumber() * 0.15))
				if r:NextNumber() < 0.55 and a < a1 - 14 then
					Art.Grove(par, spot, r, 0.8 + r:NextNumber() * 0.4, 11, t.d * 0.3, r:NextInteger(1, 2))
					a += 24 + r:NextNumber() * 22
				else
					Art.Tree(par, spot, r, 0.8 + r:NextNumber() * 0.4, if r:NextNumber() < 0.5 then "pine" else "oak")
					a += 13 + r:NextNumber() * 14
				end
			end
		end
		z = z1
	end
end

----------------------------------------------------------------------------
-- v7 ROW (world, built once): the shared Bounty Hunter on the ledge in the centre gap (world (0, RimY, 5)),
-- two lamp posts beside him, and the terraced side ends of the plateau at x = +-RowHalf (inward faces).
-- Everything else of the row (plateau, front face, edge blocker, back cliff) is built per plot so the
-- plot grounds (full PlotPitch wide) meet edge to edge: one continuous plateau x +-RowHalf, z 0..110.
----------------------------------------------------------------------------
local buildSharedBoards: (par: Instance) -> () -- forward declaration (leaderboards section)
local function buildRow(par: Instance)
	local f = Instance.new("Folder")
	f.Name = "Row"
	local r = Random.new(51077)

	-- v7c: the yellow SHOOTING STRIP: ONE solid studded orange part (v8: no checker) + glowing edge line, only as wide as the lane
	-- (world x -LANE_HALF..LANE_HALF, z 0..PATH_D = Config.ShootStrip). No pads: players shoot from anywhere on it.
	-- The invisible edge blocker runs along the whole front edge (per plot, buildGround).
	local ss = Config.ShootStrip or { xMin = -LANE_HALF, xMax = LANE_HALF, zMin = 0, zMax = PATH_D }
	ledgeLine(f, CFrame.identity, ss.xMin, ss.xMax, true, false)
	strip(f, CFrame.identity, ss.xMin + 0.05, ss.xMax - 0.05, ss.zMin + 0.7, ss.zMax, ORANGE1)

	-- the ONE shared Monster Hunter (model "BountyHunter", PlotIndex 0 = shared) on the open grass right behind the
	-- centre of the shooting strip, facing +Z (toward players coming down from the plots); lamps + quest board beside him
	-- (group spans world x -9..8, z 12..15.5: clear of the strip (z <= 8) and of plots 3/4's stall rows (z >= 19))
	local bhPos = BOUNTY_POS
	local okB, errB = pcall(Signs.BountyHunter, f, CFrame.lookAt(bhPos, bhPos + V3(0, 0, 1)), 0)
	if not okB then
		warn("[PlotService] bounty hunter build error", errB)
	end
	-- v18: his camp (lantern posts, trophies, supplies) + a quest notice board next to him
	pcall(PlotLook.HunterCamp, f, CFrame.lookAt(bhPos, bhPos + V3(0, 0, 1)))
	-- ground dressing, the landmark gate and the front edge
	for _, e in ipairs({
		{ "row ground", function()
			PlotLook.RowGround(f, CN(0, BY, 0), ROW_HALF, FRONT_GAP, PITCH, tonumber(Config.MaxPlayers) or 6, Random.new(818))
		end },
		{ "skull gate", function()
			PlotLook.SkullGate(f, Decor.BankTop)
		end },
		{ "front edge", function()
			-- only the lane-wide part of the plateau front face is ever visible (hills cover the rest)
			Art.Face(f, CN(0, 0, 0), -LANE_HALF + 1, LANE_HALF - 1, 0, BY - CAP, r, { grass = GRASS, grassDark = Art.Grass.deep, rocks = 1.4, roots = 1 })
			-- timber edging behind the strip and a post at each end
			box(f, CFrame.identity, ss.xMin, ss.xMax, BY, BY + 0.3, ss.zMax, ss.zMax + 0.7, Art.Wood.mid, { shadow = false, studs = "all" })
			for _, x in ipairs({ ss.xMin - 0.8, ss.xMax + 0.8 }) do
				box(f, CFrame.identity, x - 0.7, x + 0.7, BY, BY + 3.4, ss.zMax - 0.7, ss.zMax + 0.7, Art.Wood.dark)
				box(f, CFrame.identity, x - 0.95, x + 0.95, BY + 3.4, BY + 3.9, ss.zMax - 0.95, ss.zMax + 0.95, Art.Wood.pale, { shadow = false, studs = "all" })
			end
		end },
	}) do
		local ok, err = pcall(e[2] :: any)
		if not ok then
			warn("[PlotService] look error", e[1], err)
		end
	end
	do
		-- ground-level frame (y in world units); front faces +Z (toward the plots)
		local C = CFrame.lookAt(V3(bhPos.X + 9, 0, bhPos.Z), V3(bhPos.X + 9, 0, bhPos.Z + 30)) -- beside him (not in front)
		for _, sx in ipairs({ -2.6, 2.6 }) do
			box(f, C, sx - 0.5, sx + 0.5, BY, BY + 6.5, -0.5, 0.5, Art.Wood.dark)
		end
		PlotLook.BoardRoof(f, C * CN(0, BY, 0), 6.4, 6.8, 2.4)
		PlotLook.Skull(f, C * CN(0, BY + 8.8, 0), 0.9)
		box(f, C, -3.2, 3.2, BY + 2.6, BY + 6.6, -0.35, 0.35, Art.Wood.light, { collide = true, studs = "all", name = "QuestBoard" })
		-- notes on C's -Z side = world +Z (toward the plots)
		for k = 0, 2 do
			P(f, V3(1.4, 1.6, 0.1), C * CN(-1.9 + k * 1.9, BY + 4.6, -0.42) * ANG(0, 0, (k - 1) * 0.08), "f4ecd2", M.Plastic, { shadow = false, studs = "all", name = "QuestNote" })
		end
	end

	-- side ends of the plateau: terraced dirt-brick cliffs at x = +-RowHalf, inward faces, world z 0..ROW_BACK_W
	local ROW_BACK = ROW_BACK_W
	for _, s in ipairs({ -1, 1 }) do
		-- face frame: -Z = inward (toward x = 0). Left: F's X -> world +Z; right: F's X -> world -Z.
		local Fs = CN(s * ROW_HALF, 0, 0) * ANG(0, if s < 0 then -math.pi / 2 else math.pi / 2, 0)
		local a0, a1 = if s < 0 then 0 else -ROW_BACK, if s < 0 then ROW_BACK else 0
		terraceCliff(f, r, Fs, a0, a1, { { d = 10, top = BY + 20 }, { d = 14, top = BY + 38 } }, true)
	end

	-- the ONE shared set of leaderboards (back cliff, centre seam)
	local okLB, errLB = pcall(buildSharedBoards, f)
	if not okLB then
		warn("[PlotService] leaderboards build error", errLB)
	end

	f.Parent = par
end

----------------------------------------------------------------------------
-- per-plot ground (v7b): plateau block (full pitch wide, clipped at x = +-RowHalf) from the WORLD front edge (z 0)
-- over the open strip (FrontGap) to the plot's back cliff, plain studded dirt front face down to the trench floor (no
-- caves) + invisible edge blocker, studded grass field, low fences + bushes toward the neighbours, 3-tier terraced back
-- cliff (plot-local z 110..150).
----------------------------------------------------------------------------
local function buildGround(plot: Plot, par: Instance)
	local O = plot.origin
	local r = Random.new(4100 + plot.index * 17)
	-- ground x range: full pitch so neighbours meet without gaps (plots are unrotated: world x = cx + local x)
	local cx = O.Position.X
	-- v9: the outer plots (1 and n) stretch out to the row ends (x = +-ROW_HALF) so the plateau meets the side cliffs
	local n = tonumber(Config.MaxPlayers) or 6
	local gx0 = if plot.index <= 1 then -ROW_HALF - cx else math.max(-HALF_PITCH, -ROW_HALF - cx)
	local gx1 = if plot.index >= n then ROW_HALF - cx else math.min(HALF_PITCH, ROW_HALF - cx)
	-- v7b: F = the shared FRONT frame (world z 0 = ledge edge, same x as the plot); the plateau runs from the ledge
	-- (F z 0) over the open grass strip (FRONT_GAP deep) and the plot (plot-local z 0..BACK_Z) to the back cliff
	local F = O * CN(0, 0, -FRONT_GAP)
	local DEPTH = FRONT_GAP + BACK_Z
	box(par, F, gx0, gx1, BODY_BOTTOM, BY - CAP, 0, DEPTH, DIRT, { collide = true, studs = "all", name = "PlateauBody" })
	box(par, F, gx0, gx1, BY - CAP, BY, 0, DEPTH, GRASS, { collide = true, studs = "all", name = "PlateauTop" })
	-- front face (z = 0, toward the trench/lane): solid studded dirt (v8: no brick checker) + grass drips
	-- (v18: its grass curtain is built once in buildRow, only where the lane shows it)
	pcall(PlotLook.PlotGround, par, O * CN(0, BY, 0), r, TRAIN_ZONE)
	-- (no caves on the plateau front face: the only tunnels in the world are the lane tunnels at Config.CaveRowZ)
	-- the front edge: invisible walk-blocker only (the yellow shooting strip is lane-wide, built once in buildRow)
	ledgeLine(par, F, gx0, gx1, false, true)
	-- open grass strip between the ledge path and the plot (world z 8..FrontGap): kept clear (v9b: the training
	-- ring + dummy + dummy sign stand on it, built by buildTraining)
	-- low wooden fences at x = +-60 toward the neighbours (gap strip between them: grass + bushes)
	-- v9c (user: "remove the extra grass between the plots"): plots touch; ONE shared low fence on each seam
	-- (built by the left plot of the pair), plus the outer side fences of plots 1 and n. No seam grass / bushes.
	-- v9e: no seam fences (they stayed brown while the pen fence changed colour on upgrade); the pen's own side
	-- fences (buildPen) separate neighbouring plots now.
	-- back cliff (3 tiers, grass tops, trees on the deeper tiers): z BACK_Z..ROW_BACK (70..110)
	terraceCliff(par, r, O * CN(0, 0, BACK_Z), gx0, gx1, BACK_TIERS, true)
	-- a few bushes / flower boxes along the back cliff foot (dense, lived-in look)
	for _, x in ipairs({ -28, -12, 12, 28 }) do -- (inside x +-37, clear of the seam fences)
		local bush = box(par, O, x - 2.2, x + 2.2, BY, BY + 2.6, BACK_Z - 4.5, BACK_Z - 0.2, Art.Grass.light, { collide = true, studs = "all" })
		local base = (O * CN(x, BY, BACK_Z - 2.35)).Position
		ambTag(bush, "AmbSway", { AmbPivot = base, AmbAmp = 1.2, AmbFreq = 0.35 })
		ambTag(bush, "AmbBounce", { AmbBase = base })
		ambTag(bush, "AmbFlowers") -- butterfly home (client critters)
	end
end

----------------------------------------------------------------------------
-- spawn (invisible)
----------------------------------------------------------------------------
local function buildSpawn(plot: Plot, par: Instance)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Enabled = true
	spawn.AllowTeamChangeOnTouch = false
	spawn.Size = V3(6, 0.2, 6)
	spawn.CFrame = at(plot.origin, SPAWN.X, BY + 0.1, SPAWN.Z)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanTouch = false
	spawn.CanQuery = false
	spawn.CastShadow = false
	for _, c in ipairs(spawn:GetChildren()) do
		if c:IsA("Decal") then
			c:Destroy()
		end
	end
	spawn.Parent = par
	plot.spawn = spawn
end

----------------------------------------------------------------------------
-- pen (fence + capacity sign + walk-in opening in the front fence, facing the lane)
----------------------------------------------------------------------------
local function buildPen(plot: Plot, par: Instance)
	local O = plot.origin
	local st = FENCE_STYLES[1]
	local bag = { posts = {}, rails = {}, level = 1 }
	local h = 3.8
	-- (v9c: no pen side fences - the shared seam fences at x = +-FIELD_HALF close the sides)
	-- front fence (toward the ledge / lane) with the walk-in opening at x -PEN_GAP..PEN_GAP; back fence closed
	-- (v9c: players spawn at the FRONT of the plot, nobody needs to come in from behind)
	-- v9d: the pen fences stop 1.5 studs short of the seams, so their end posts sit right beside the shared seam
	-- fence's posts instead of inside them (no coincident / z-fighting posts, nothing of this plot crosses the seam)
	-- v9e: all four pen fences belong to the pen (same upgrade colour); sides 1.5 studs inside the plot edge
	local ex1, ex2 = PEN_X1, PEN_X2
	fenceLine(par, O, ex1, PEN_Z1, -PEN_GAP, PEN_Z1, h, 6.4, st.post, st.rail, bag)
	fenceLine(par, O, PEN_GAP, PEN_Z1, ex2, PEN_Z1, h, 5.8, st.post, st.rail, bag)
	fenceLine(par, O, ex1, PEN_Z2, ex2, PEN_Z2, h, 7.1, st.post, st.rail, bag)
	fenceLine(par, O, ex1, PEN_Z1, ex1, PEN_Z2, h, 6.1, st.post, st.rail, bag)
	fenceLine(par, O, ex2, PEN_Z1, ex2, PEN_Z2, h, 6.6, st.post, st.rail, bag)
	plot.fence = bag

	-- capacity sign on the back fence, facing the spawn (front = local -Z of C faces +z)
	local okC, capSign = pcall(Signs.CapSign, par, O * CFrame.lookAt(CAP_SIGN, CAP_SIGN - V3(0, 0, 1)), plot.index)
	if okC then
		plot.capSign = capSign
		if type(capSign) == "table" and typeof(capSign.prompt) == "Instance" then
			ambTag(capSign.prompt.Parent, "AmbNudge", { AmbPlot = plot.index }) -- v13 WP1: nudge when affordable
		end
	else
		warn("[PlotService] cap sign error", capSign)
	end
	Build.prompt(par, at(O, 0, BY + 3, PEN_Z1 - 1), "Pen", plot.index, "Manage", "My Monsters", nil, 10)

	local folder = Instance.new("Folder")
	folder.Name = "PenMonsters"
	folder.Parent = plot.model
	plot.penFolder = folder
	plot.penSlots = {}

	local eggs = Instance.new("Folder")
	eggs.Name = "PenEggs"
	eggs.Parent = plot.model
	plot.eggFolder = eggs
end

----------------------------------------------------------------------------
-- leaderboards (3 tall dark-navy boards, ONE shared set on the back cliff's first tier at the centre seam)
----------------------------------------------------------------------------
local BOARD_DEFS = {
	{ key = "luckiest", title = "LUCKIEST CATCH", head = "ffb81f", value = "7dff8a" },
	{ key = "cash", title = "MOST CASH", head = "3fbf4a", value = "7dff5a" },
	{ key = "range", title = "HIGHEST RANGE", head = "3f8cff", value = "ff6b6b" },
}

-- v7: ONE shared set (not per plot), built once by buildRow, 1.5x size. v9c: on the hill right of the shooting lane
-- (x 66..102, z -4), facing +Z so the whole lobby sees it.
local sharedBoards: { [string]: any } = {}
local BOARD_SCALE = 1.5
local BOARD_SPACING = 18 -- board 15 wide + posts
function buildSharedBoards(par: Instance)
	sharedBoards = {}
	local f = Instance.new("Folder")
	f.Name = "Leaderboards"
	for k, def in ipairs(BOARD_DEFS) do
		-- v9c (user: "put the leaderboards to the right of the shooting lane so everyone can see it"): on the first
		-- hill step right of the lane mouth (world x 66 / 84 / 102, z -4, top Y RimY; tier 2's face at z -8 behind),
		-- readable face turned to world +Z (toward the strip, the plots and everyone in the lobby)
		local C = CN(66 + (k - 1) * BOARD_SPACING, BY, -4) * ANG(0, math.pi, 0)
		local ok, b = pcall(Signs.Leaderboard, f, C, def.title, def.head, def.value, BOARD_SCALE)
		if ok then
			sharedBoards[def.key] = b
			if boardRows then
				pcall(Signs.SetBoard, b, boardRows[def.key])
				local t = boardRows["_title_" .. def.key]
				if type(t) == "string" and b.title then
					b.title.Text = t
				end
			end
		else
			warn("[PlotService] leaderboard error", b)
		end
	end
	f.Parent = par
end

----------------------------------------------------------------------------
-- training: dashed ring + table + dummy pedestal + dummy sign
----------------------------------------------------------------------------
local DUMMY_PED_H = 1.2
local function buildTraining(plot: Plot, par: Instance)
	local O = plot.origin
	local f = Instance.new("Folder")
	f.Name = "Training"
	Signs.TrainZone(f, O, plot.index, V3(TRAIN_ZONE.X, BY, TRAIN_ZONE.Z), TRAIN_R + 0.5, DUMMY_POS.Z)
	DUMMY_PED_H = Signs.DummyPedestal(f, at(O, DUMMY_POS.X, BY, DUMMY_POS.Z))
	local okD, dumSign = pcall(Signs.DummySign, f, O * CFrame.lookAt(DUMMY_SIGN, DUMMY_SIGN - V3(0, 0, 1)), plot.index)
	if okD then
		plot.dummySign = dumSign
		if type(dumSign) == "table" and typeof(dumSign.prompt) == "Instance" then
			ambTag(dumSign.prompt.Parent, "AmbNudge", { AmbPlot = plot.index }) -- v13 WP1: nudge when affordable
		end
	else
		warn("[PlotService] dummy sign error", dumSign)
	end
	pcall(PlotLook.TrainingYard, f, O * CN(0, BY, 0), DUMMY_POS)
	f.Parent = par
end

----------------------------------------------------------------------------
-- stalls + chest (v8: a row across the plot's front-left, in front of the pen, facing the ledge / lane)
----------------------------------------------------------------------------
local function boothFrame(O: CFrame, pos: Vector3): CFrame
	-- v8: stall frame front (-Z) faces local -Z = the ledge / lane (plots are unrotated: world -Z)
	return O * CN(pos.X, BY, pos.Z)
end

local function buildStalls(plot: Plot, par: Instance)
	local O = plot.origin
	local ok1, e1 = pcall(Signs.GunShop, par, boothFrame(O, SHOP_POS), plot.index)
	if not ok1 then
		warn("[PlotService] gun shop error", e1)
	elseif typeof(e1) == "Instance" then
		pcall(ambTagAwning, e1.Parent, boothFrame(O, SHOP_POS)) -- v13 WP1: awning flutter
	end
	local ok2, e2 = pcall(Signs.SellBooth, par, boothFrame(O, SELL_POS), plot.index)
	if not ok2 then
		warn("[PlotService] sell booth error", e2)
	elseif typeof(e2) == "Instance" then
		pcall(ambTagAwning, e2.Parent, boothFrame(O, SELL_POS))
	end
	local ok3, chest = pcall(Signs.Chest, par, boothFrame(O, CHEST_POS), plot.index)
	if ok3 then
		plot.chest = chest
		-- v13 WP1: the chest bobs while "Ready to claim!" (client reads its sparkle emitter's Enabled)
		if type(chest) == "table" and typeof(chest.glow) == "Instance" then
			ambTag(chest.glow.Parent, "AmbChest", { AmbBase = boothFrame(O, CHEST_POS).Position })
			-- WP2 audio spot: shimmer loop while ready (client Ambience flips SFMSoundOn from the sparkle emitter)
			if typeof(chest.light) == "Instance" then
				ambTag(chest.light.Parent, "SFMAudioSpot", { SFMSound = "spot_chest_ready", SFMSoundOn = false })
			end
		end
	else
		warn("[PlotService] chest error", chest)
	end
end

----------------------------------------------------------------------------
-- player billboard + tutorial anchors
----------------------------------------------------------------------------
local function buildMarkers(plot: Plot)
	local O = plot.origin
	local m = plot.model
	-- ObjSnipe: above the centre of the shared shooting strip (no pads any more: step onto the strip anywhere)
	local ss = Config.ShootStrip or { xMin = -40, xMax = 40, zMin = 0, zMax = 8, y = BY }
	Build.anchor(m, "ObjSnipe", CN((ss.xMin + ss.xMax) / 2, (ss.y or BY) + 6, (ss.zMin + ss.zMax) / 2))
	Build.anchor(m, "ObjDummySign", at(O, DUMMY_SIGN.X, BY + 10, DUMMY_SIGN.Z))
	Build.anchor(m, "ObjGunShop", at(O, SHOP_POS.X, BY + 10, SHOP_POS.Z - 6))
	Build.anchor(m, "ObjTrain", at(O, TRAIN_ZONE.X, BY + 7, TRAIN_ZONE.Z))
	Build.anchor(m, "ObjPen", at(O, 0, BY + 8, PEN_Z1 - 1))
	Build.anchor(m, "ObjChest", at(O, CHEST_POS.X, BY + 9.5, CHEST_POS.Z))
	Build.anchor(m, "ObjHunter", CN(BOUNTY_POS.X, BY + 10, BOUNTY_POS.Z)) -- (shared, world position)
	local holder = Build.anchor(m, "BillboardHolder", at(O, (PEN_X1 + PEN_X2) / 2, BY + 24, (PEN_Z1 + PEN_Z2) / 2 + 6))
	plot.billboard = Signs.PlayerBillboard(holder)
end

----------------------------------------------------------------------------
-- plot core
----------------------------------------------------------------------------
local function buildCore(i: number)
	local origin = Config.PlotOrigin(i)
	local model = Instance.new("Model")
	model.Name = "Plot" .. i
	model:SetAttribute("Index", i)
	local plot: Plot = {
		index = i,
		origin = origin,
		model = model,
		spawn = nil :: any,
		penFolder = nil :: any,
		penSlots = {},
		eggs = {},
		chest = nil,
		range = 0,
		owner = nil,
		dummyIndex = 0,
		cap = 0,
		fence = { posts = {}, rails = {}, level = 1 },
		dummySign = nil,
		capSign = nil,
		perShot = nil,
		boards = {},
		billboard = nil,
		incomeText = nil,
		thumbToken = 0,
	}
	local base = Instance.new("Folder")
	base.Name = "Base"
	base.Parent = model
	local okG, errG = pcall(buildGround, plot, base)
	if not okG then
		warn("[PlotService] ground build error", i, errG)
	end
	buildSpawn(plot, base)
	buildPen(plot, base)
	for _, step in ipairs({ buildStalls, buildTraining }) do
		local ok, err = pcall(step, plot, base)
		if not ok then
			warn("[PlotService] plot build error", i, err)
		end
	end
	local okM, errM = pcall(buildMarkers, plot)
	if not okM then
		warn("[PlotService] marker build error", errM)
	end
	model.WorldPivot = origin
	model.Parent = plotsFolder
	plots[i] = plot
end

----------------------------------------------------------------------------
-- pen monsters: small stacked tag; v9: they start on a jittered 6 x 3 grid and then WANDER inside the pen
----------------------------------------------------------------------------
-- slot -> plot-local START position. Cells of a 6x3 grid sorted centre-first so few pets still look spread.
local penClock = 0 -- v9: pen wander clock (seconds, advanced by animate in fixed steps)
local penRng = Random.new(31337)
local SLOT_POS: { Vector3 } = {}
local SLOT_YAW: { number } = {}
do
	local cols, rows = Layout.PenCols or 6, Layout.PenRows or 3
	local x1, x2 = PEN_X1 + 4, PEN_X2 - 4 -- v9: 6 columns of 8.7 studs
	local z1, z2 = PEN_Z1 + 5, PEN_Z2 - 5 -- v9: 3 rows of 10 studs
	local cx, cz = (x1 + x2) / 2, (z1 + z2) / 2
	local cells = {}
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local x = x1 + (c + 0.5) * (x2 - x1) / cols
			local z = z1 + (r + 0.5) * (z2 - z1) / rows
			table.insert(cells, { x = x, z = z, d = ((x - cx) / (x2 - x1)) ^ 2 + ((z - cz) / (z2 - z1)) ^ 2 * 1.4 + c * 1e-4 + r * 1e-3 })
		end
	end
	table.sort(cells, function(a, b)
		return a.d < b.d
	end)
	local rng = Random.new(90210)
	for i, cell in ipairs(cells) do
		SLOT_POS[i] = V3(cell.x + (rng:NextNumber() - 0.5) * 3, BY, cell.z + (rng:NextNumber() - 0.5) * 4)
		SLOT_YAW[i] = math.pi + (rng:NextNumber() - 0.5) * 1.6 -- roughly facing +Z (toward the spawn)
	end
end

-- pen interior for a pet of footprint radius rad (inset from the fence line so its body never clips a post / rail)
local function penBounds(rad: number): (number, number, number, number)
	local m = rad + 1.3
	local x1, x2, z1, z2 = PEN_X1 + m, PEN_X2 - m, PEN_Z1 + m, PEN_Z2 - m
	if x1 > x2 then
		x1 = (PEN_X1 + PEN_X2) / 2
		x2 = x1
	end
	if z1 > z2 then
		z1 = (PEN_Z1 + PEN_Z2) / 2
		z2 = z1
	end
	return x1, x2, z1, z2
end

-- v14: pets keep clear of the eggs standing in the pen. Returns the egg spot whose keep-out circle holds (x, z).
local EGG_SPOTS: { Vector3 } = Config.EggSpots or {}
local EGG_CLEAR = 3.2 -- nest radius + a little air
local function eggNear(plot: Plot, rad: number, x: number, z: number): (Vector3?, number)
	for slot in pairs(plot.eggs) do
		local s = EGG_SPOTS[slot]
		local r = rad + EGG_CLEAR
		local dx, dz = x - s.X, z - s.Z
		local d2 = dx * dx + dz * dz
		if d2 < r * r then
			return s, d2
		end
	end
	return nil, 0
end

local SIZE_COLORS = { "ffffff", "5cff3a", "3fa9ff", "b35cff", "ffc21a", "ff3b3b", "ff5fd0", "ff8a1f" }
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, hex("ff4d4d")),
	ColorSequenceKeypoint.new(0.25, hex("ffd23f")),
	ColorSequenceKeypoint.new(0.5, hex("4fdc4f")),
	ColorSequenceKeypoint.new(0.75, hex("3fa9ff")),
	ColorSequenceKeypoint.new(1, hex("b35cff")),
})

local function clearSlot(plot: Plot, i: number)
	local e = plot.penSlots[i]
	if e then
		plot.penSlots[i] = nil
		if e.model then
			e.model:Destroy()
		end
	end
end

local function tagLabel(gui: Instance, text: string, color: any, y: number, h: number, stroke: number): TextLabel
	return Build.label(gui, text, color, UDim2.fromScale(0, y), UDim2.fromScale(1, h), stroke)
end

-- stacked tag: MUTATION (caps, colour) / Name / SIZE (caps) / $X/s (green)
local function petTag(adornee: BasePart, topOffset: number, pet: any)
	local sp = Config.Species[pet.s]
	local rarity = Config.Rarities and Config.Rarities[sp.rarity]
	local mut = Config.Mutations[pet.m]
	local size = Config.Sizes[pet.z]
	local rows: { { kind: string, h: number } } = {}
	local egg = Config.EggBonus(pet)
	if egg then -- out of a Robux Monster Egg: how much better it is
		table.insert(rows, { kind = "egg", h = 0.66 })
	end
	if pet.m > 1 and mut then
		table.insert(rows, { kind = "mut", h = 0.5 })
	end
	table.insert(rows, { kind = "name", h = 0.8 })
	if pet.z > 1 and size then
		table.insert(rows, { kind = "size", h = 0.5 })
	end
	table.insert(rows, { kind = "cash", h = 0.62 })
	local total = 0
	for _, r in ipairs(rows) do
		total += r.h
	end
	local gui = Build.billboard(adornee, 6, total, Vector3.zero, 85)
	gui.Name = "Tag"
	gui.StudsOffsetWorldSpace = V3(0, topOffset + total / 2 + 0.4, 0)
	local y = 0
	for _, r in ipairs(rows) do
		local fy, fh = y / total, r.h / total
		if r.kind == "egg" then
			tagLabel(gui, "EGG " .. egg, "ffd84a", fy, fh, 2)
		elseif r.kind == "mut" then
			local l = tagLabel(gui, string.upper(tostring(mut.name)), mut.color or "ffffff", fy, fh, 1.5)
			if pet.m == 5 then
				l.TextColor3 = Color3.new(1, 1, 1)
				Build.make("UIGradient", { Color = RAINBOW }, l)
			end
		elseif r.kind == "name" then
			local col: any = (rarity and typeof(rarity.color) == "Color3") and rarity.color or "ffffff"
			local l = tagLabel(gui, tostring(sp.name), col, fy, fh, 2)
			if rarity and typeof(rarity.color2) == "Color3" then
				l.TextColor3 = Color3.new(1, 1, 1)
				Build.make("UIGradient", { Color = if rarity.rainbow then RAINBOW else ColorSequence.new(rarity.color, rarity.color2) }, l)
			end
			if rarity and typeof(rarity.stroke) == "Color3" then
				local st = l:FindFirstChildOfClass("UIStroke")
				if st then
					st.Color = rarity.stroke
				end
			end
		elseif r.kind == "size" then
			local l = tagLabel(gui, string.upper(tostring(size.name)), SIZE_COLORS[pet.z] or "ffffff", fy, fh, 1.5)
			if pet.z == 7 then
				l.TextColor3 = Color3.new(1, 1, 1)
				Build.make("UIGradient", { Color = RAINBOW }, l)
			end
		else
			local okInc, inc = pcall(Config.PetIncome, pet)
			tagLabel(gui, "$" .. Config.Format(if okInc and type(inc) == "number" then inc else 0) .. "/s", "5cff3a", fy, fh, 1.5)
		end
		y += r.h
	end
end

local function spawnPenMonster(plot: Plot, i: number, pet: any): PenEntry?
	local ok, model = pcall(function()
		local MB = getMB()
		local m = MB.Build(pet.s, pet.m, true) -- (with the far version, see Client/PenLod)
		local sz = Config.Sizes[pet.z]
		if sz and sz.scale ~= 1 then
			MB.Scale(m, sz.scale)
		end
		return m
	end)
	if not ok or typeof(model) ~= "Instance" or not model:IsA("Model") then
		warn("[PlotService] pen monster build failed:", model)
		return nil
	end
	-- v9e (user: "remove the shadows underneath the pets"): no rarity aura disc under pen pets
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "Aura" then
			d:Destroy()
		end
	end
	local pos = SLOT_POS[i] or V3(0, BY, (PEN_Z1 + PEN_Z2) / 2)
	local yaw0 = SLOT_YAW[i] or math.pi
	model.Name = "Pen" .. i
	-- footprint radius from the unrotated model (built at the origin facing -Z, pivot = feet centre)
	local rad = 3
	local hx, hz = 3, 3
	do
		local okB, _, bbSize = pcall(function()
			return model:GetBoundingBox()
		end)
		if okB and typeof(bbSize) == "Vector3" then
			rad = math.clamp(math.max(bbSize.X, bbSize.Z) / 2, 1.5, 9)
			hx, hz = bbSize.X / 2, bbSize.Z / 2
		end
	end
	-- start inside the pen bounds for this size (big pets never start inside the fence)
	local bx1, bx2, bz1, bz2 = penBounds(rad)
	local px, pz = math.clamp(pos.X, bx1, bx2), math.clamp(pos.Z, bz1, bz2)
	if eggNear(plot, rad, px, pz) then
		-- its start spot is taken by an egg: first free place further back in the pen
		for k = 1, 24 do
			local x = bx1 + (bx2 - bx1) * ((k * 0.382) % 1)
			local z = bz1 + (bz2 - bz1) * math.min(1, 0.35 + k / 30)
			if not eggNear(plot, rad, x, z) then
				px, pz = x, z
				break
			end
		end
	end
	local base = plot.origin * CN(px, BY, pz) * ANG(0, yaw0, 0)
	model:PivotTo(base)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	local root = model.PrimaryPart or (model:FindFirstChild("Root") :: BasePart?)
	local rel = CFrame.identity
	local usePivot = true
	if root then
		rel = base:ToObjectSpace(root.CFrame)
		usePivot = false
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and d ~= root and d.Anchored then
				usePivot = true
				break
			end
		end
	end
	local adornee: BasePart? = root or model:FindFirstChildWhichIsA("BasePart", true)
	if adornee then
		-- (tag + prompt are parented to the Root, so they follow the pet while it wanders)
		local bbCf, bbSize = model:GetBoundingBox()
		local topY = bbCf.Position.Y + bbSize.Y / 2
		pcall(petTag, adornee, topY - adornee.Position.Y, pet)
		local sp = Config.Species[pet.s]
		local pr = Build.make("ProximityPrompt", {
			ActionText = "Manage",
			ObjectText = tostring(sp and sp.name or "Monster"),
			HoldDuration = 0,
			MaxActivationDistance = 7,
			RequiresLineOfSight = false,
			KeyboardKeyCode = Enum.KeyCode.E,
			Style = Enum.ProximityPromptStyle.Custom, -- v9e: drawn by Client/PromptUI.luau
		}, adornee)
		pr:SetAttribute("Action", "Pen")
		pr:SetAttribute("PlotIndex", plot.index)
		pr:SetAttribute("Slot", i)
	end
	model.Parent = plot.penFolder
	-- v9 wander state: starts idle on its slot for a random 0.5..3.5 s (pets do not all set off together)
	return {
		key = "", model = model, root = root, rel = rel, phase = i * 0.73 + plot.index, usePivot = usePivot,
		x = px, z = pz, yaw = yaw0, tx = px, tz = pz, walking = false,
		waitUntil = penClock + 0.5 + penRng:NextNumber() * 3,
		speed = math.clamp(6.5 - rad * 0.5, 4, 6), rad = rad, gait = 0,
		mesh = model:GetAttribute("IsMesh") == true, hx = hx, hz = hz,
	}
end

local function setFenceLevel(plot: Plot, level: number)
	local fence = plot.fence
	if not fence then
		return
	end
	local lvl = math.clamp(level, 1, #FENCE_STYLES)
	if fence.level == lvl and fence.applied then
		return
	end
	fence.level = lvl
	fence.applied = true
	local st = FENCE_STYLES[lvl]
	local postCol, railCol = hex(st.post), hex(st.rail)
	for _, p in ipairs(fence.posts) do
		p.Color = postCol
	end
	for _, p in ipairs(fence.rails) do
		p.Color = railCol
	end
	-- v18: every level also adds things around the pen (PlotLook.Tier)
	local old = (plot :: any).tierLook
	if old then
		old:Destroy()
	end
	local ok, look = pcall(PlotLook.Tier, plot.model, plot.origin * CN(0, BY, 0), lvl, st, { x1 = PEN_X1, x2 = PEN_X2, z1 = PEN_Z1, z2 = PEN_Z2, gap = PEN_GAP, h = 3.8 })
	if ok then
		(plot :: any).tierLook = look
	else
		warn("[PlotService] tier look error", look)
	end
end

local function applyCap(plot: Plot, c: number)
	if plot.cap ~= c then
		plot.cap = c
		pcall(setFenceLevel, plot, Signs.CapLevel(c))
		pcall(Signs.SetCapSign, plot.capSign, c)
	end
end

function PlotService.SetCap(plotIndex: number, cap: number)
	local plot = plots[plotIndex]
	if not plot then
		return
	end
	local c = math.clamp(math.floor(tonumber(cap) or startCap()), 0, MAX_SLOTS)
	applyCap(plot, c)
	for i = c + 1, MAX_SLOTS do
		clearSlot(plot, i)
	end
end

function PlotService.RenderPen(plotIndex: number, pen: { any }?, cap: number?)
	local plot = plots[plotIndex]
	if not plot then
		return
	end
	local list = pen or {}
	local c = math.clamp(math.floor(tonumber(cap) or startCap()), 0, MAX_SLOTS)
	applyCap(plot, c)
	for i = 1, MAX_SLOTS do
		local pet = if i <= c then list[i] else nil
		local key: string? = nil
		if type(pet) == "table" and pet.s and pet.z and pet.m and Config.Species[pet.s] and Config.Sizes[pet.z] and Config.Mutations[pet.m] then
			key = tostring(pet.id) .. ":" .. pet.s .. ":" .. pet.z .. ":" .. pet.m .. ":" .. tostring(pet.b) .. ":" .. tostring(pet.x)
		end
		local cur = plot.penSlots[i]
		if cur and cur.key ~= key then
			clearSlot(plot, i)
			cur = nil
		end
		if key and not cur then
			local e = spawnPenMonster(plot, i, pet)
			if e then
				e.key = key
				plot.penSlots[i] = e
			end
		end
	end
end

-- v14 PLACED EGGS. slots[1..#Config.EggSpots] = kind | false. The server only keeps one invisible part per egg (prompt
-- "Open" + attributes, tag "SFMPenEgg"); every client builds and animates the egg itself (Client/PenEggs).
-- changed / how: the spot that just got an egg ("place": clients play the drop-in) or was opened ("hatch": the part
-- lives on for a moment with Gone = "hatch" so clients can play the burst / the owner's scene can take over).
function PlotService.RenderEggs(plotIndex: number, slots: { any }?, changed: number?, how: string?)
	local plot = plots[plotIndex]
	if not plot or not plot.eggFolder then
		return
	end
	for slot, spot in ipairs(EGG_SPOTS) do
		local kind = slots and slots[slot]
		kind = if type(kind) == "string" and Config.Eggs[kind] then kind else nil
		local cur = plot.eggs[slot]
		if cur and cur.kind ~= kind then
			plot.eggs[slot] = nil
			if how == "hatch" and changed == slot then
				local part = cur.part
				local pr = part:FindFirstChildOfClass("ProximityPrompt")
				if pr then
					pr:Destroy()
				end
				part:SetAttribute("Gone", "hatch")
				task.delay(3, function()
					part:Destroy()
				end)
			else
				cur.part:Destroy()
			end
			cur = nil
		end
		if kind and not cur then
			local pr, part = Build.prompt(nil :: any, at(plot.origin, spot.X, BY + 3, spot.Z), "OpenEgg", plot.index, "Open",
				Config.Eggs[kind].name, slot, 9)
			pr.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
			part.Name = "Egg" .. slot
			part:SetAttribute("EggKind", kind)
			part:SetAttribute("Slot", slot)
			part:SetAttribute("PlotIndex", plot.index)
			part:SetAttribute("Fresh", how == "place" and changed == slot)
			ambTag(part, "SFMPenEgg")
			part.Parent = plot.eggFolder
			plot.eggs[slot] = { kind = kind, part = part }
			-- pets standing there walk off at once
			for _, e in pairs(plot.penSlots) do
				if eggNear(plot, e.rad, e.x, e.z) then
					e.walking = false
					e.waitUntil = 0
				end
			end
		end
	end
end

-- v9 PEN WANDER: ONE Heartbeat loop for all pens, fixed ~15 Hz steps, no table / closure allocations per step.
-- Each pet: idle 1..4 s (soft breathing bob) -> pick a random free spot inside its pen (inset by its size) -> turn
-- smoothly toward it (in place while it faces away) -> walk there at 4..6 studs/s (smaller = faster) with a walk
-- bob + waddle -> idle again. Pets keep a minimum distance (they stop and re-pick instead of walking into another
-- pet). Feet stay on the plateau (pivot = feet centre at Y RimY). Heading convention: MonsterBuilder models face
-- their Root's LookVector (-Z), so the model frame is CFrame.lookAt(pos, pos + walkDir).
local ANIM_DT = 1 / 15 -- ~15 Hz CFrame updates
local animAcc = 0
local TURN_RATE = 4.5 -- rad/s
local WALK_ARC = 0.6 -- |heading error| (rad) below which the pet walks; above it turns in place
local HOP_PER_STUD = 2.2 -- walk-bob phase (rad) per stud walked
local TWO_PI = math.pi * 2
local UP = V3(0, 1, 0)

-- shortest signed angle a -> b
local function angDiff(a: number, b: number): number
	return (b - a + math.pi) % TWO_PI - math.pi
end

-- min centre distance between two pets (bodies may touch a little, never stand inside each other)
local function minDist(a: PenEntry, b: PenEntry): number
	return (a.rad + b.rad) * 0.8 + 0.6
end

-- is (x, z) far enough from every other pet (and from where a walking pet is heading)?
local function spotFree(plot: Plot, e: PenEntry, x: number, z: number): boolean
	if eggNear(plot, e.rad, x, z) then
		return false
	end
	for _, o in pairs(plot.penSlots) do
		if o ~= e then
			local md = minDist(e, o)
			local dx, dz = o.x - x, o.z - z
			if dx * dx + dz * dz < md * md then
				return false
			end
			if o.walking then
				dx, dz = o.tx - x, o.tz - z
				if dx * dx + dz * dz < md * md then
					return false
				end
			end
		end
	end
	return true
end

-- would stepping to (x, z) bring e closer than minDist to another pet (and closer than it already is)?
local function stepBlocked(plot: Plot, e: PenEntry, x: number, z: number): boolean
	local s, d2 = eggNear(plot, e.rad, x, z)
	if s and d2 < (e.x - s.X) ^ 2 + (e.z - s.Z) ^ 2 then
		return true
	end
	for _, o in pairs(plot.penSlots) do
		if o ~= e then
			local md = minDist(e, o)
			local dx, dz = o.x - x, o.z - z
			local dn = dx * dx + dz * dz
			if dn < md * md then
				local cx, cz = o.x - e.x, o.z - e.z
				if dn < cx * cx + cz * cz then
					return true
				end
			end
		end
	end
	return false
end

local function pickTarget(plot: Plot, e: PenEntry)
	local x1, x2, z1, z2 = penBounds(e.rad)
	for _ = 1, 8 do
		local x = x1 + penRng:NextNumber() * (x2 - x1)
		local z = z1 + penRng:NextNumber() * (z2 - z1)
		local dx, dz = x - e.x, z - e.z
		local d2 = dx * dx + dz * dz
		if d2 > 16 and d2 < 900 and spotFree(plot, e, x, z) then -- 4..30 studs away
			e.tx, e.tz = x, z
			e.walking = true
			return
		end
	end
	e.waitUntil = penClock + 0.6 + penRng:NextNumber() -- crowded: try again soon
end

local function stepPen(plot: Plot, dt: number)
	local O = plot.origin
	for i, e in pairs(plot.penSlots) do
		if e.model.Parent == nil then
			plot.penSlots[i] = nil
			continue
		end
		local hop, roll, lean, look = 0, 0, 0, 0
		local idle = false
		if e.walking then
			local dx, dz = e.tx - e.x, e.tz - e.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d < 0.4 then
				e.walking = false
				e.waitUntil = penClock + 1 + penRng:NextNumber() * 3 -- idle 1..4 s
			else
				-- smooth turn toward the target; ANG(0, yaw, 0)'s LookVector = (-sin yaw, 0, -cos yaw)
				local want = math.atan2(-dx, -dz)
				local diff = angDiff(e.yaw, want)
				local maxTurn = TURN_RATE * dt
				e.yaw += math.clamp(diff, -maxTurn, maxTurn)
				local ad = math.abs(diff)
				if ad < WALK_ARC then
					-- walk along the heading (slower while still turning), never past the target, never out of bounds
					local step = math.min(d, e.speed * dt * (1 - ad / WALK_ARC * 0.6))
					local hx, hz = -math.sin(e.yaw), -math.cos(e.yaw)
					local x1, x2, z1, z2 = penBounds(e.rad)
					local nx = math.clamp(e.x + hx * step, x1, x2)
					local nz = math.clamp(e.z + hz * step, z1, z2)
					if stepBlocked(plot, e, nx, nz) then
						e.walking = false
						e.waitUntil = penClock + 0.4 + penRng:NextNumber() * 0.8 -- blocked: pause, then re-pick
					else
						local moved = math.abs(nx - e.x) + math.abs(nz - e.z)
						e.x, e.z = nx, nz
						e.gait += moved * HOP_PER_STUD
						local sn = math.sin(e.gait)
						hop = math.abs(sn) * math.clamp(e.rad * 0.08, 0.15, 0.4)
						roll = sn * 0.06
						if e.mesh then
							lean = -0.07 -- v12 mesh: lean into the hop (head along the heading, -Z)
						end
						if moved < 1e-3 then
							e.walking = false -- pinned against the bounds: give up this target
							e.waitUntil = penClock + 0.5
						end
					end
				end
			end
		elseif penClock >= e.waitUntil then
			pickTarget(plot, e)
		else
			idle = true
			hop = (math.sin(penClock * 2.2 + e.phase) + 1) * 0.03 -- idle breathing
			if e.mesh then
				-- v12 mesh: look around while idle (fades in / out with the sine, heading itself unchanged)
				look = 0.22 * math.sin(penClock * 0.55 + e.phase) * math.sin(penClock * 0.21 + e.phase * 1.7)
			end
		end
		-- v16: every written pose is sent to all players; a standing pet only sends one it can be seen to move by
		if idle then
			if e.sentHop and math.abs(hop - e.sentHop) < 0.015 and math.abs(look - (e.sentLook or 0)) < 0.012 then
				continue
			end
			e.sentHop, e.sentLook = hop, look
		else
			e.sentHop = nil
		end
		if e.mesh and (roll ~= 0 or lean ~= 0) then
			-- the tilted footprint's lowest corner must stay on the plateau (roll tips the x extent, lean the z one)
			hop += (e.hx or e.rad) * math.abs(math.sin(roll)) + (e.hz or e.rad) * math.abs(math.sin(lean))
		end
		-- model frame: feet at (x, RimY + hop, z), head along the heading (lookAt), slight waddle roll while walking
		local pos = V3(e.x, BY + hop, e.z)
		local cf = O * CFrame.lookAt(pos, pos + V3(-math.sin(e.yaw), 0, -math.cos(e.yaw)), UP)
		if roll ~= 0 or lean ~= 0 or look ~= 0 then
			cf *= ANG(lean, look, roll)
		end
		if e.usePivot or not e.root then
			e.model:PivotTo(cf)
		else
			-- anchored Root + welded body: moving the Root = model:PivotTo(cf) (one replicated CFrame per pet)
			local rp = e.root :: BasePart
			rp.CFrame = cf * e.rel
		end
	end
end

local function animate(dt: number)
	animAcc += dt
	if animAcc < ANIM_DT then
		return
	end
	local step = math.min(animAcc, 0.25)
	animAcc = 0
	penClock += step
	for _, plot in ipairs(plots) do
		stepPen(plot, step)
	end
end

-- (renderer / test hook) advance the pen wander by dt seconds in ANIM_DT steps
function PlotService.DebugStepPens(dt: number)
	local n = math.floor(dt / ANIM_DT + 0.5)
	for _ = 1, n do
		animate(ANIM_DT)
	end
end

----------------------------------------------------------------------------
-- public API
----------------------------------------------------------------------------
function PlotService.SetDummy(plotIndex: number, dummyIndex: number)
	local plot = plots[plotIndex]
	if not plot then
		return
	end
	local d = math.clamp(math.floor(tonumber(dummyIndex) or 1), 1, math.max(1, #Config.Dummies))
	pcall(Signs.SetDummySign, plot.dummySign, d)
	if plot.tutorialSign then
		pcall(Signs.SetDummyTutorial, plot.dummySign)
	end
	local old = plot.model:FindFirstChild("Dummy")
	if old and plot.dummyIndex == d then
		return
	end
	local ok, m = pcall(function()
		return getMK().BuildDummy(d)
	end)
	if not ok or typeof(m) ~= "Instance" or not m:IsA("Model") then
		warn("[PlotService] BuildDummy failed:", m)
		return
	end
	if old then
		old:Destroy()
	end
	m.Name = "Dummy"
	m:PivotTo(plot.origin * CN(DUMMY_POS.X, BY + DUMMY_PED_H, DUMMY_POS.Z))
	for _, dd in ipairs(m:GetDescendants()) do
		if dd:IsA("BasePart") then
			dd.CanQuery = false
		end
	end
	m.Parent = plot.model
	plot.dummyIndex = d
end

-- wait = "5h 12m" until the next one (nil: nobody's chest, no text)
function PlotService.SetChestReady(plotIndex: number, ready: boolean, wait: string?)
	local plot = plots[plotIndex]
	if not plot or not plot.chest then
		return
	end
	local on = ready == true
	plot.chest.light.Enabled = on
	plot.chest.emitter.Enabled = on
	plot.chest.gui.Enabled = on or wait ~= nil
	local status = plot.chest.status
	if typeof(status) == "Instance" then
		status.Text = if on then "Ready to claim!" else "Next in " .. tostring(wait or "")
		status.TextColor3 = if on then hex("fff3a0") else hex("ffffff")
	end
	plot.chest.glow.Material = if on then M.Neon else M.Plastic
	plot.chest.glow.Color = if on then hex("fff3a0") else hex("c9a24a")
end

function PlotService.SetRange(plotIndex: number, range: number)
	local plot = plots[plotIndex]
	if not plot then
		return
	end
	-- v4: ONE shared valley; range no longer drives anything on the plot (kept for API compatibility)
	plot.range = tonumber(range) or 0
end

-- v3: price buttons on the upgrade signs turn green when affordable, red otherwise (server calls this)
function PlotService.SetSignAfford(plotIndex: number, dummyAffordable: boolean?, capAffordable: boolean?)
	local plot = plots[plotIndex]
	if not plot then
		return
	end
	pcall(Signs.SetAfford, plot.dummySign, dummyAffordable == true)
	pcall(Signs.SetAfford, plot.capSign, capAffordable == true)
end

-- v3: tutorial step 2 -> dummy sign reads "BUY A DUMMY >" / "WOOD" with a "$1" button; off restores it
function PlotService.SetTutorialSign(plotIndex: number, on: boolean?)
	local plot = plots[plotIndex]
	if not plot then
		return
	end
	local v = on == true
	if plot.tutorialSign == v then
		return
	end
	plot.tutorialSign = v
	if v then
		pcall(Signs.SetDummyTutorial, plot.dummySign)
	else
		pcall(Signs.SetDummySign, plot.dummySign, math.max(1, plot.dummyIndex))
	end
end

-- board key aliases (SERVER uses luck/cash/range; boards here are luckiest/cash/range)
local BOARD_ALIAS = { luck = "luckiest", luckiest = "luckiest", cash = "cash", money = "cash", range = "range" }

-- v3: accepts
--   * array of 3 boards { key, title, rows = {{rank, name, userId, value, text, sub}} } (+ .luck/.cash/.range)
--   * { luckiest = rows, cash = rows, range = rows } (rows = {{name, text}} or {{name=, text=}})
function PlotService.SetLeaderboards(boards: any)
	if type(boards) ~= "table" then
		return
	end
	local out: { [string]: any } = {}
	local titles: { [string]: string } = {}
	local function take(key: any, b: any)
		local k = BOARD_ALIAS[tostring(key)]
		if not k or type(b) ~= "table" or out[k] then
			return
		end
		if type(b.rows) == "table" then
			out[k] = b.rows
			if type(b.title) == "string" then
				titles[k] = b.title
			end
		else
			out[k] = b
		end
	end
	for _, b in ipairs(boards) do
		if type(b) == "table" then
			take(b.key, b)
		end
	end
	for key, b in pairs(boards) do
		if type(key) == "string" then
			take(key, b)
		end
	end
	boardRows = boardRows or {}
	for k, v in pairs(out) do
		boardRows[k] = v
	end
	for k, t in pairs(titles) do
		boardRows["_title_" .. k] = t
	end
	for key, board in pairs(sharedBoards) do
		if out[key] then
			pcall(Signs.SetBoard, board, out[key])
		end
		if titles[key] and board.title then
			board.title.Text = titles[key]
		end
	end
end

local function multText(mult: number): string
	if math.abs(mult - math.floor(mult + 0.5)) < 0.005 then
		return tostring(math.floor(mult + 0.5))
	end
	local s = string.format("%.2f", mult)
	s = (s:gsub("0+$", ""))
	return (s:gsub("%.$", ""))
end

-- v3: big green "$X/s (x2)" under the owner's avatar
function PlotService.SetPlotIncome(plotIndex: number, perSec: number, mult: number?)
	local plot = plots[plotIndex]
	if not plot or not plot.billboard then
		return
	end
	local m = tonumber(mult) or 1
	local text = "$" .. Config.Format(tonumber(perSec) or 0) .. "/s"
	if m > 1.001 then
		text ..= " (x" .. multText(m) .. ")"
	end
	if plot.incomeText ~= text then
		plot.incomeText = text
		plot.billboard.income.Text = text
	end
end

function PlotService.SpawnCFrame(plotIndex: number): CFrame
	-- behind the pen near the back cliff, facing plot-local -Z = down the lane (the origin carries any rotation)
	return Config.PlotOrigin(plotIndex) * CN(SPAWN.X, BY + 3.5, SPAWN.Z)
end

local function waitCore()
	if not initStarted then
		task.spawn(PlotService.Init)
	end
	while not coreReady do
		task.wait()
	end
end

local function showOwner(plot: Plot, player: Player?)
	local bb = plot.billboard
	if not bb then
		return
	end
	plot.thumbToken += 1
	local token = plot.thumbToken
	plot.incomeText = nil
	if not player then
		bb.gui.Enabled = false
		bb.name.Text = ""
		bb.image.Image = ""
		bb.income.Text = ""
		return
	end
	bb.name.Text = player.DisplayName
	bb.income.Text = "$0/s"
	bb.image.Image = ""
	bb.gui.Enabled = true
	local uid = player.UserId
	task.spawn(function()
		local ok, img = pcall(function()
			return Players:GetUserThumbnailAsync(uid, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
		end)
		if ok and type(img) == "string" and plot.thumbToken == token then
			bb.image.Image = img
		end
	end)
end

function PlotService.Assign(player: Player): number?
	waitCore()
	if player.Parent == nil then
		return nil
	end
	for i, plot in ipairs(plots) do
		if plot.owner == player then
			return i
		end
	end
	for i, plot in ipairs(plots) do
		local owner = plot.owner
		if owner ~= nil and owner.Parent == nil then
			PlotService.Release(owner)
		end
		if plot.owner == nil then
			plot.owner = player
			plot.model:SetAttribute("OwnerUserId", player.UserId)
			player:SetAttribute("PlotIndex", i)
			player.RespawnLocation = plot.spawn
			pcall(showOwner, plot, player)
			return i
		end
	end
	warn("[PlotService] no free plot for", player.Name)
	return nil
end

function PlotService.Release(player: Player)
	for i, plot in ipairs(plots) do
		if plot.owner == player then
			PlotService.RenderEggs(i, {})
			if plot.eggFolder then
				plot.eggFolder:ClearAllChildren() -- also eggs that are just hatching
			end
			plot.owner = nil
			plot.model:SetAttribute("OwnerUserId", nil)
			pcall(showOwner, plot, nil)
			for s = 1, MAX_SLOTS do
				clearSlot(plot, s)
			end
			PlotService.RenderPen(i, {}, startCap())
			PlotService.SetRange(i, 0)
			PlotService.SetChestReady(i, false)
			PlotService.SetDummy(i, 1)
			PlotService.SetSignAfford(i, false, false)
			PlotService.SetTutorialSign(i, false)
			pcall(function()
				if player.Parent ~= nil then
					player:SetAttribute("PlotIndex", nil)
					if player.RespawnLocation == plot.spawn then
						player.RespawnLocation = nil
					end
				end
			end)
		end
	end
end

function PlotService.Init()
	if initStarted then
		return
	end
	initStarted = true

	pcall(Atmosphere.Apply)

	local old = workspace:FindFirstChild("Plots")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Plots"
	folder.Parent = workspace
	plotsFolder = folder

	-- v7: the world is built ONCE: surroundings (Decor.BuildWorld), the shared row bits (buildRow: Bounty Hunter,
	-- plateau side ends), the plots (each with its own plateau, ledge + snipe pad), then the shared valley (Decor.BuildValley -> SFMWorld.Valley).
	local world = workspace:FindFirstChild("SFMWorld")
	if world then
		world:Destroy()
	end
	world = Instance.new("Folder")
	world.Name = "SFMWorld"
	world.Parent = workspace
	local buildWorld = (Decor :: any).BuildWorld
	if type(buildWorld) == "function" then
		local okWorld, errWorld = pcall(buildWorld, world)
		if not okWorld then
			warn("[PlotService] world build error", errWorld)
		end
	else
		warn("[PlotService] Decor.BuildWorld missing")
	end
	local okRow, errRow = pcall(buildRow, world)
	if not okRow then
		warn("[PlotService] row build error", errRow)
	end
	task.wait()

	for i = 1, Config.MaxPlayers do
		local ok, err = pcall(buildCore, i)
		if not ok then
			warn("[PlotService] plot core build error", i, err)
		end
		task.wait()
	end
	for i = 1, Config.MaxPlayers do
		if plots[i] then
			pcall(PlotService.SetDummy, i, 1)
			pcall(PlotService.SetChestReady, i, false)
			pcall(PlotService.SetCap, i, startCap())
			pcall(PlotService.SetSignAfford, i, false, false)
		end
	end
	coreReady = true

	RunService.Heartbeat:Connect(animate)
	Players.PlayerRemoving:Connect(function(p)
		PlotService.Release(p)
	end)

	-- the ONE shared valley for the whole server (built once, in the background, after the plots are ready)
	task.spawn(function()
		local valley = Instance.new("Folder")
		valley.Name = "Valley"
		valley.Parent = world
		local buildValley = (Decor :: any).BuildValley
		if type(buildValley) ~= "function" then
			warn("[PlotService] Decor.BuildValley missing - no valley built")
			return
		end
		local ok, err = pcall(buildValley, valley)
		if not ok then
			warn("[PlotService] valley build error", err)
		end
	end)
end

return PlotService
