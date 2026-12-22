-- Snipe for Monsters :: 3D shop items (v15). Every item of the Robux shop as a small studded LEGO model in a
-- ViewportFrame, drawn from parts only (no asset ids; emitters and lights do not render in a ViewportFrame).
--
--   Shop3D.KeyFor(item) -> key        item = an entry of Config.Products / Config.Gamepasses; unknown items get "Gift"
--   Shop3D.Build(key) -> Model        anchored parts, no scripts. Throws on a broken builder (Mount falls back to 2D)
--   Shop3D.Mount(opts) -> handle?     Parent, Key, Size, Position, AnchorPoint, ZIndex, Name
--                                     Fallback = function() -> GuiObject   the old 2D art: shown while the model is not
--                                                ready and kept if its builder errors
--                                     Scroll = ScrollingFrame that clips it, Hover = GuiObject that bounces + spins it
--                                     Scale = 0..1 smaller in its picture (small packs next to big ones)
--                                     Still = true: one fixed picture, costs nothing once built
--   Shop3D.Budget(key) -> most parts the model may have
--
-- One RenderStepped connection drives everything and exists only while something is mounted. A model is built when it is
-- about to scroll into view (few per frame), its template is kept, so reopening or refreshing the shop only clones.
-- Motion moves the CAMERA (one CFrame per item), not the parts. FxTier: FULL all, LITE only eggs + the touched item,
-- OFF still pictures. Destroying the ViewportFrame (panel closed / rebuilt) is all the cleanup there is.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shop3D = {}

local V3, CN, ANG = Vector3.new, CFrame.new, CFrame.Angles
local TAU = math.pi * 2
local WHITE = Color3.new(1, 1, 1)
local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local tier = function(): string
	return "FULL"
end
pcall(function()
	local Fx = require((script.Parent :: any).Parent:WaitForChild("FxTier", 5))
	if type(Fx) == "table" and Fx.Get then tier = Fx.Get end
end)

----------------------------------------------------------------------------
-- bricks. Item models face +Z (screen right = +X), a few studs big so the stud pattern stays readable.
----------------------------------------------------------------------------
local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }
local NEON = Enum.Material.Neon

-- o: neon, smooth, wedge, shape, t (transparency)
local function brick(m: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, o: any?): any
	local op = o or {}
	local p = (if op.wedge then Instance.new("WedgePart") else Instance.new("Part")) :: any
	p.Name = name
	if op.shape then p.Shape = op.shape end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = if op.neon then NEON else Enum.Material.Plastic
	p.Transparency = op.t or 0
	local st = if op.neon or op.smooth or op.shape then Enum.SurfaceType.Smooth else Enum.SurfaceType.Studs
	for _, f in ipairs(FACES) do p[f] = st end
	p.Parent = m
	return p
end

-- round plate facing +Z of `cf`
local function disc(m: Instance, name: string, d: number, thick: number, cf: CFrame, color: Color3, o: any?): any
	local op = if o then table.clone(o) else {}
	op.shape = Enum.PartType.Cylinder
	return brick(m, name, V3(thick, d, d), cf * ANG(0, math.pi / 2, 0), color, op)
end

-- a real LEGO stud standing on +Y of `cf`
local function stud(m: Instance, cf: CFrame, d: number, color: Color3)
	brick(m, "Stud", V3(0.24, d, d), cf * ANG(0, 0, math.pi / 2), color, { shape = Enum.PartType.Cylinder })
end

local INK = hex("16171f")
local GREEN, GREEN_HI, GREEN_LO, PAPER = hex("2fae46"), hex("58d65c"), hex("14702f"), hex("e6ffd0")
local GOLD, GOLD_HI, GOLD_LO = hex("ffc21a"), hex("ffe46b"), hex("d98208")
local RED, STEEL, STEEL_HI = hex("e8262e"), hex("3c4152"), hex("7d86a0")
local LEAF_LO = hex("0f6b32")

-- "$" from bars, facing +Z, height s
local function dollar(m: Instance, cf: CFrame, s: number, color: Color3)
	local w, t, d = s * 0.56, s * 0.17, s * 0.14
	local smooth = { smooth = true }
	for i = -1, 1 do
		brick(m, "Dollar", V3(w, t, d), cf * CN(0, i * s * 0.3, 0), color, smooth)
	end
	brick(m, "Dollar", V3(t, s * 0.3, d), cf * CN(-w / 2 + t / 2, s * 0.16, 0), color, smooth)
	brick(m, "Dollar", V3(t, s * 0.3, d), cf * CN(w / 2 - t / 2, -s * 0.16, 0), color, smooth)
	brick(m, "Dollar", V3(t * 0.8, s, d * 0.9), cf, color, smooth)
end

local function coin(m: Instance, cf: CFrame, d: number)
	disc(m, "Coin", d, d * 0.24, cf, GOLD)
	disc(m, "Coin", d * 0.66, d * 0.3, cf, GOLD_HI)
end

-- banded stack of bills: bottom centre at cf, w wide, n layers. n + 4 parts (+2 studs when `studs`)
local function bills(m: Instance, cf: CFrame, w: number, n: number, studs: boolean?)
	local lh, d = w * 0.13, w * 0.56
	for i = 1, n do
		local jig = (if i % 2 == 0 then 1 else -1) * w * 0.02
		brick(m, "Bill", V3(w, lh, d), cf * CN(jig, (i - 0.5) * lh, -jig), if i % 2 == 0 then PAPER elseif i == n then GREEN_HI else GREEN)
	end
	local top = n * lh
	brick(m, "Bill", V3(w * 0.84, lh * 0.35, d * 0.72), cf * CN(0, top + lh * 0.12, 0), GREEN_LO)
	brick(m, "Band", V3(w * 0.24, top + lh * 0.7, d * 1.08), cf * CN(0, top / 2 + lh * 0.15, 0), GOLD)
	disc(m, "Seal", w * 0.32, w * 0.09, cf * CN(0, top + lh * 0.55, 0) * ANG(-math.pi / 2, 0, 0), GOLD_HI)
	if studs then
		for _, x in ipairs({ -1, 1 }) do
			stud(m, cf * CN(x * w * 0.3, top + lh * 0.4, 0), w * 0.17, GREEN_HI)
		end
	end
end

-- target facing +Z, 5 rings + crosshair (4 bars); ringStuds adds studs on the outer ring
local function target(m: Instance, cf: CFrame, d: number, ringStuds: number?)
	local th = d * 0.12
	local cols = { RED, WHITE, RED, WHITE }
	for i, k in ipairs({ 1, 0.78, 0.54, 0.3 }) do
		disc(m, "Ring", d * k, th * (1 + i * 0.35), cf, cols[i])
	end
	disc(m, "Bull", d * 0.13, th * 2.8, cf, INK)
	for i = 0, 3 do
		brick(m, "Cross", V3(d * 0.05, d * 0.34, th), cf * ANG(0, 0, i * math.pi / 2) * CN(0, d * 0.41, th * 0.9), INK, { smooth = true })
	end
	for i = 1, ringStuds or 0 do
		disc(m, "Stud", d * 0.09, th * 0.6, cf * ANG(0, 0, (i - 0.5) / (ringStuds :: number) * TAU) * CN(0, d * 0.445, th * 0.65), hex("ff6a62"))
	end
end

-- brass round standing on cf (+Y up), height h
local function bullet(m: Instance, cf: CFrame, h: number)
	local up = ANG(0, 0, math.pi / 2)
	local cyl = { shape = Enum.PartType.Cylinder }
	brick(m, "Shell", V3(h * 0.62, h * 0.36, h * 0.36), cf * CN(0, h * 0.31, 0) * up, GOLD, cyl)
	brick(m, "Shell", V3(h * 0.08, h * 0.42, h * 0.42), cf * CN(0, h * 0.05, 0) * up, GOLD_LO, cyl)
	brick(m, "Tip", V3(h * 0.22, h * 0.28, h * 0.28), cf * CN(0, h * 0.72, 0) * up, hex("d2603a"), cyl)
	brick(m, "Tip", V3(h * 0.14, h * 0.15, h * 0.15), cf * CN(0, h * 0.88, 0) * up, hex("f08a5a"), cyl)
end

-- four-leaf clover facing +Z, about 2 * r across. level 1: 4 round leaves (4 parts), 2: heart leaves (18), 3: + veins, studs
local function clover(m: Instance, cf: CFrame, r: number, level: number, c1: Color3?, c2: Color3?)
	local a, b = c1 or hex("38cf4c"), c2 or hex("a4fa6a")
	local q, t = r * 0.62, r * 0.3
	for i = 0, 3 do
		local col = if i % 2 == 0 then a else a:Lerp(b, 0.4)
		local leaf = cf * ANG(0, 0, math.pi / 4 + i * math.pi / 2)
		if level == 1 then
			disc(m, "Leaf", r * 1.04, t, leaf * CN(0, r * 0.52, 0) * ANG(-0.3, 0, 0), col)
		else
			local d = q / math.sqrt(2)
			local lf = leaf * CN(0, d * 1.02, 0) * ANG(-0.22, 0, 0)
			disc(m, "Back", q * 1.92, t * 0.7, lf * CN(0, d * 0.32, -t * 0.4), LEAF_LO:Lerp(INK, 0.35)) -- dark rim: reads on a green card
			brick(m, "Leaf", V3(q, q, t), lf * ANG(0, 0, math.pi / 4), col)
			for _, s in ipairs({ -1, 1 }) do
				local lobe = lf * CN(s * d / 2, d / 2, 0)
				disc(m, "Leaf", q, t, lobe, col)
				if level >= 3 then disc(m, "Stud", q * 0.42, t * 0.5, lobe * CN(s * q * 0.06, q * 0.06, t * 0.55), b) end
			end
			if level >= 3 then
				brick(m, "Vein", V3(q * 0.13, q * 1.05, t * 0.3), lf * CN(0, -q * 0.05, t * 0.52), LEAF_LO, { smooth = true })
			end
		end
	end
	if level >= 2 then
		disc(m, "Heart", q * 0.5, t * 1.5, cf, b)
		brick(m, "Stem", V3(r * 0.2, r * 0.95, r * 0.2), cf * ANG(0, 0, 0.32) * CN(0, -r * 0.8, -t * 0.4), LEAF_LO)
	end
end

-- open treasure chest, front +Z, about 5 wide, base on y = 0 (20 parts)
local function chest(m: Instance, wood: Color3, dark: Color3, trim: Color3, loot: Color3)
	brick(m, "Body", V3(5, 2.2, 3), CN(0, 1.1, 0), wood)
	brick(m, "Plank", V3(5.06, 0.16, 3.06), CN(0, 1.15, 0), dark, { smooth = true })
	brick(m, "Base", V3(5.3, 0.42, 3.3), CN(0, 0.21, 0), trim)
	brick(m, "Rim", V3(5.3, 0.4, 3.3), CN(0, 2.2, 0), trim)
	brick(m, "Loot", V3(4.7, 0.5, 2.7), CN(0, 2.3, 0), loot)
	for _, x in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -1, 1 }) do
			brick(m, "Trim", V3(0.62, 2.2, 0.62), CN(x * 2.3, 1.1, z * 1.3), trim)
		end
	end
	-- lid: three bent segments standing open behind the loot
	local hinge = CN(0, 2.35, -1.5) * ANG(0.5, 0, 0)
	brick(m, "Lid", V3(5, 1.3, 0.5), hinge * CN(0, 0.65, -0.5), wood)
	brick(m, "Lid", V3(5, 1.25, 0.5), hinge * CN(0, 1.62, 0) * ANG(0.75, 0, 0), wood)
	brick(m, "LidIn", V3(4.5, 1.1, 0.2), hinge * CN(0, 0.65, -0.2), dark)
	for _, x in ipairs({ -1, 0, 1 }) do
		brick(m, "Trim", V3(0.5, 1.3, 0.62), hinge * CN(x * 2.3, 0.65, -0.5), trim)
		brick(m, "Trim", V3(0.5, 1.25, 0.62), hinge * CN(x * 2.3, 1.62, 0) * ANG(0.75, 0, 0), trim)
	end
	brick(m, "Lock", V3(1.1, 1.2, 0.4), CN(0, 1.75, 1.65), GOLD_HI)
	brick(m, "Keyhole", V3(0.26, 0.55, 0.12), CN(0, 1.7, 1.87), INK, { smooth = true })
end

-- small four-point star that circles the model (moved by the fx step)
local function orbit(m: Instance, k: number, n: number, r: number, y: number, s: number, color: Color3, neon: boolean?, two: boolean?)
	for i = 1, if two then 2 else 1 do
		local p = brick(m, "Orbit", if two then V3(s, s * 0.34, s * 0.34) else V3(s, s, s), CN(0, y, r), color, { neon = neon, smooth = true })
		p:SetAttribute("K", k / n)
		p:SetAttribute("R", r)
		p:SetAttribute("Y", y)
		p:SetAttribute("Q", i)
	end
end

----------------------------------------------------------------------------
-- builders: B[key](model). View[key] = { yaw, pitch, sway (radians), full = true: keeps turning }
----------------------------------------------------------------------------
local B: { [string]: (any) -> () } = {}
local View: { [string]: any } = {}

function B.Money1(m)
	bills(m, CN(0, 0, 0), 5, 5, true)
	disc(m, "Seal", 2.1, 0.4, CN(0, 1.85, 1.55), GOLD_HI)
	dollar(m, CN(0, 1.85, 1.8), 1.5, hex("8a4a00"))
	coin(m, CN(-2.5, 0.75, 1.9) * ANG(-0.25, -0.2, 0), 1.5)
	coin(m, CN(2.55, 0.62, 1.95) * ANG(-0.3, 0.3, 0), 1.25)
end
View.Money1 = { yaw = -0.45, pitch = 0.5 }

function B.Money2(m)
	bills(m, CN(-1.75, 0, -0.4) * ANG(0, 0.25, 0), 3.3, 4)
	bills(m, CN(1.8, 0, -0.5) * ANG(0, -0.3, 0), 3.3, 4)
	bills(m, CN(0, 1.75, -0.45) * ANG(0, 0.08, 0), 3.4, 4, true)
	coin(m, CN(0, 0.95, 1.5) * ANG(-0.25, 0, 0), 1.9)
	coin(m, CN(-1.6, 0.6, 1.75) * ANG(-0.3, -0.3, 0), 1.2)
	coin(m, CN(1.65, 0.6, 1.75) * ANG(-0.3, 0.3, 0), 1.2)
end
View.Money2 = { yaw = -0.35, pitch = 0.42 }

function B.Money3(m) -- fat money bag
	local SACK, SACK_HI = hex("e8a02c"), hex("ffc95c")
	for i, l in ipairs({ { 0.4, 4.2, 0.8 }, { 1.45, 5.2, 1.4 }, { 2.5, 4.6, 0.9 }, { 3.2, 3.1, 0.8 } }) do
		brick(m, "Sack", V3(l[2], l[3], l[2] * 0.7), CN(0, l[1], 0), if i % 2 == 0 then SACK_HI else SACK)
		brick(m, "Sack", V3(l[2] * 0.7, l[3], l[2]), CN(0, l[1], 0), if i % 2 == 0 then SACK_HI else SACK)
	end
	brick(m, "Tie", V3(2.0, 0.45, 2.0), CN(0, 3.75, 0), RED)
	brick(m, "Tie", V3(0.5, 1.1, 0.35), CN(0.55, 3.3, 1.05) * ANG(0, 0, 0.35), RED)
	brick(m, "Neck", V3(2.5, 0.7, 1.7), CN(0, 4.2, 0), SACK_HI)
	brick(m, "Neck", V3(1.7, 0.7, 2.5), CN(0, 4.2, 0), SACK_HI)
	for i = -1, 1 do -- bills sticking out
		brick(m, "Bill", V3(1.1, 1.5, 0.3), CN(i * 0.75, 4.75, -0.1 * i) * ANG(0, 0.2 * i, -0.45 * i), if i == 0 then GREEN_HI else GREEN)
	end
	disc(m, "Emblem", 2.9, 0.5, CN(0, 1.7, 2.5), hex("fff0a8"))
	dollar(m, CN(0, 1.7, 2.82), 2.1, hex("8a4a00"))
	for _, c in ipairs({ { -2.5, 0.6, 2, 1.3 }, { 2.7, 0.6, 1.8, 1.3 }, { 1.7, 0.45, 2.9, 0.95 } }) do
		coin(m, CN(c[1], c[2], c[3]) * ANG(-0.3, c[1] * 0.1, 0), c[4])
	end
end
View.Money3 = { yaw = -0.4, pitch = 0.22 }

function B.Money4(m) -- overflowing vault chest
	chest(m, hex("a5542a"), hex("4d220c"), GOLD, GOLD_HI)
	bills(m, CN(-1.35, 2.5, 0) * ANG(0, 0.3, 0.12), 2.2, 3)
	bills(m, CN(1.3, 2.5, -0.1) * ANG(0, -0.3, -0.12), 2.2, 3)
	coin(m, CN(0, 3.15, 0.55) * ANG(-0.35, 0.1, 0), 1.6)
	coin(m, CN(-2.7, 0.7, 2.2) * ANG(-0.3, -0.2, 0), 1.4)
	coin(m, CN(2.65, 0.6, 2.2) * ANG(-0.3, 0.3, 0), 1.2)
end
View.Money4 = { yaw = -0.42, pitch = 0.36 }

function B.Range1(m)
	target(m, CN(0, 2.9, 0) * ANG(-0.12, 0, 0), 4.4, 8)
	for _, x in ipairs({ -1, 1 }) do
		brick(m, "Leg", V3(0.45, 3, 0.45), CN(x * 1.25, 1.1, -0.55) * ANG(-0.12, 0, x * 0.18), hex("8a4a22"))
	end
	brick(m, "Foot", V3(4.2, 0.45, 1.7), CN(0, 0, -0.4), hex("a5602c"))
end
View.Range1 = { yaw = -0.5, pitch = 0.14 }

function B.Range2(m)
	target(m, CN(-1.75, 1.75, 0) * ANG(-0.15, -0.12, 0), 3.2)
	target(m, CN(1.75, 1.75, 0) * ANG(-0.15, 0.12, 0), 3.2)
	target(m, CN(0, 4.1, -0.6) * ANG(-0.15, 0, 0), 3.5, 8)
	bullet(m, CN(-0.65, 0, 1.6), 1.7)
	bullet(m, CN(0.65, 0, 1.6), 1.7)
end
View.Range2 = { yaw = -0.35, pitch = 0.16 }

function B.Range3(m)
	chest(m, hex("5d3fd0"), hex("2a1670"), GOLD, hex("26242f"))
	target(m, CN(-1.25, 3.5, -0.2) * ANG(-0.2, 0.1, 0.1), 2.5)
	target(m, CN(1.3, 3.4, 0.15) * ANG(-0.2, -0.1, -0.1), 2.5)
	bullet(m, CN(-2.6, 0, 2.3), 1.9)
	bullet(m, CN(2.6, 0, 2.3), 1.9)
end
View.Range3 = { yaw = -0.38, pitch = 0.26 }

-- dice ------------------------------------------------------------------
local PIPS = { [1] = { { 0, 0 } }, [2] = { { -1, -1 }, { 1, 1 } }, [3] = { { -1, -1 }, { 0, 0 }, { 1, 1 } }, [4] = { { -1, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 } },
	[5] = { { -1, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { 0, 0 } }, [6] = { { -1, -1 }, { -1, 0 }, { -1, 1 }, { 1, -1 }, { 1, 0 }, { 1, 1 } } }
-- [value] = turn that brings +Z onto that face
local FACE_CF = { [6] = ANG(0, 0, 0), [1] = ANG(0, math.pi, 0), [5] = ANG(-math.pi / 2, 0, 0), [2] = ANG(math.pi / 2, 0, 0), [3] = ANG(0, math.pi / 2, 0), [4] = ANG(0, -math.pi / 2, 0) }
local function die(m: Instance, body: Color3, plates: { Color3 }, pips: { Color3 }, neon: boolean?)
	brick(m, "Core", V3(4, 4, 4), CN(0, 0, 0), body)
	for v = 1, 6 do
		local f = FACE_CF[v]
		brick(m, "Face", V3(3.4, 3.4, 0.5), f * CN(0, 0, 1.9), plates[(v - 1) % #plates + 1])
		for i, p in ipairs(PIPS[v]) do
			disc(m, "Pip", 0.86, 0.4, f * CN(p[1] * 1.02, p[2] * 1.02, 2.12), pips[(i + v - 1) % #pips + 1], { neon = neon })
		end
	end
end
local DICE_VIEW = { yaw = -0.6, pitch = 0.5, full = true }

function B.DiceGold(m)
	die(m, GOLD_LO, { hex("ffd23f"), GOLD_HI }, { hex("6a3200") })
	for k = 1, 3 do orbit(m, k, 3, 3.1, 0.4, 0.9, hex("fff6c8"), true, true) end
end
View.DiceGold = DICE_VIEW
function B.DiceRainbow(m)
	die(m, WHITE, { hex("ff4f6b"), hex("ff9a2e"), hex("ffd83a"), hex("4fd65a"), hex("3aa8ff"), hex("a65cff") }, { WHITE })
	for k = 1, 5 do orbit(m, k, 5, 3.1, 0, 0.5, Color3.fromHSV(k / 5, 0.7, 1), true) end
end
View.DiceRainbow = DICE_VIEW
function B.DiceVoid(m) -- black shell with claws, burning pips
	die(m, hex("1a0838"), { hex("3a1288"), hex("4a1aa6") }, { hex("e6a8ff") }, true)
	for _, x in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -1, 1 }) do
			brick(m, "Spike", V3(0.7, 1.5, 0.7), CN(x * 1.9, 2.3, z * 1.9) * ANG(z * 0.5, 0, -x * 0.5), hex("120426"))
		end
	end
	for k = 1, 4 do orbit(m, k, 4, 3.2, -0.3, 0.5, hex("b45cff"), true) end
end
View.DiceVoid = DICE_VIEW
function B.DiceGlitch(m) -- broken signal: slices of the die jump sideways
	die(m, hex("0b5e50"), { hex("2fd6b0"), hex("5ff0d0") }, { hex("08302a") })
	for i, g in ipairs({ { 1.25, 0.55, "ff3fd0" }, { -0.2, -0.6, "35e8ff" }, { -1.45, 0.5, "ff3fd0" }, { 0.55, -0.45, "f4fffc" } }) do
		brick(m, "Glitch", V3(4.5, 0.36, 4.5), CN(g[2], g[1], if i % 2 == 0 then 0.35 else -0.3), hex(g[3]), { neon = i < 4 })
	end
	for k = 1, 4 do orbit(m, k, 4, 3.3, 0.5, 0.42, hex(if k % 2 == 0 then "ff3fd0" else "35e8ff"), true) end
end
View.DiceGlitch = DICE_VIEW

-- luck ------------------------------------------------------------------
function B.Lucky1(m)
	clover(m, CN(0, 0, 0), 2.6, 3)
end
View.Lucky1 = { yaw = -0.4, pitch = 0.12 }
function B.Lucky3(m)
	clover(m, CN(-1.9, -1, -0.3) * ANG(0, -0.15, 0.3), 1.75, 2, hex("22b048"), hex("7dee5c"))
	clover(m, CN(1.9, -1, -0.3) * ANG(0, 0.15, -0.3), 1.75, 2, hex("22b048"), hex("7dee5c"))
	clover(m, CN(0, 1, 0.5), 2.1, 2)
end
View.Lucky3 = { yaw = -0.3, pitch = 0.12 }
function B.Lucky10(m) -- iron cauldron with ten clovers
	local IRON, IRON_HI = hex("2b2d3d"), hex("454962")
	local LUCK = { hex("168c38"), hex("9cf552"), hex("2fc04e"), GOLD, hex("6fe65a") }
	for i, l in ipairs({ { 0.5, 3.4, 0.9 }, { 1.5, 4.5, 1.2 } }) do
		brick(m, "Pot", V3(l[2], l[3], l[2] * 0.68), CN(0, l[1], 0), if i == 1 then IRON else IRON_HI)
		brick(m, "Pot", V3(l[2] * 0.68, l[3], l[2]), CN(0, l[1], 0), if i == 1 then IRON else IRON_HI)
	end
	brick(m, "Rim", V3(5, 0.5, 3.4), CN(0, 2.3, 0), GOLD)
	brick(m, "Rim", V3(3.4, 0.5, 5), CN(0, 2.3, 0), GOLD)
	disc(m, "Emblem", 1.6, 0.4, CN(0, 1.2, 2.3), GOLD_HI)
	for i, c in ipairs({ { -1.55, 3.0, 1.2, 1.1 }, { 0, 2.95, 2.0, 1.15 }, { 1.55, 3.0, 1.2, 1.1 }, { -0.85, 4.1, 0.6, 1.1 }, { 0.85, 4.1, 0.6, 1.1 },
		{ 0, 5.0, 0.1, 1.15 }, { -2.1, 3.7, -0.4, 0.95 }, { 2.1, 3.7, -0.4, 0.95 }, { -1.75, 0.75, 2.6, 0.9 }, { 1.75, 0.75, 2.6, 0.9 } }) do
		clover(m, CN(c[1], c[2], c[3]) * ANG(-0.12, c[1] * 0.16, i * 0.7), c[4], 1, LUCK[i % 5 + 1], LUCK[i % 5 + 1]:Lerp(WHITE, 0.45))
	end
end
View.Lucky10 = { yaw = -0.3, pitch = 0.24 }

-- passes ----------------------------------------------------------------
View["x2Cash"] = { yaw = -0.35, pitch = 0.34 }
B["x2Cash"] = function(m) -- two towers of cash and a big coin
	bills(m, CN(-1.55, 0, -0.5) * ANG(0, 0.12, 0), 2.9, 9)
	bills(m, CN(1.55, 0, -0.7) * ANG(0, -0.12, 0), 2.9, 6)
	disc(m, "Coin", 2.7, 0.55, CN(0.55, 1.35, 1.35) * ANG(-0.18, 0, 0), GOLD)
	disc(m, "Coin", 2.1, 0.65, CN(0.55, 1.35, 1.35) * ANG(-0.18, 0, 0), GOLD_HI)
	dollar(m, CN(0.55, 1.35, 1.72) * ANG(-0.18, 0, 0), 1.5, hex("8a4a00"))
end
View["x2Range"] = { yaw = -0.6, pitch = 0.18 }
B["x2Range"] = function(m) -- sniper scope in front of its target
	local function tube(z: number, len: number, d: number, col: Color3, o: any?)
		disc(m, "Scope", d, len, CN(0, 0, z), col, o)
	end
	tube(-0.4, 4.6, 1.5, STEEL)
	tube(2.3, 1.7, 2.7, STEEL)
	tube(3.2, 0.3, 2.9, GOLD)
	tube(3.24, 0.32, 2.2, hex("35d8ff"), { neon = true })
	tube(-2.9, 1.3, 2.1, STEEL)
	tube(-0.95, 0.4, 1.8, GOLD)
	tube(0.75, 0.4, 1.8, GOLD)
	brick(m, "Turret", V3(0.95, 0.9, 0.95), CN(0, 1.05, -0.1), STEEL_HI)
	brick(m, "Turret", V3(0.9, 0.95, 0.95), CN(1.05, 0, -0.1), STEEL_HI)
	stud(m, CN(0, 1.6, -0.1), 0.6, RED)
	brick(m, "Mount", V3(1.1, 0.9, 3), CN(0, -1.05, -0.1), INK)
	brick(m, "Mount", V3(1.8, 0.4, 3.6), CN(0, -1.6, -0.1), STEEL_HI)
	for i = 0, 1 do -- reticle in the lens
		brick(m, "Reticle", V3(0.14, 2, 0.1), CN(0, 0, 3.43) * ANG(0, 0, i * math.pi / 2), RED, { neon = true })
	end
	disc(m, "Reticle", 0.42, 0.14, CN(0, 0, 3.43), RED, { neon = true })
	target(m, CN(2.6, 1.5, -1.6) * ANG(-0.1, -0.5, 0), 3)
end
View["x2Luck"] = { yaw = -0.4, pitch = 0.1 }
B["x2Luck"] = function(m) -- clover on a golden twin
	clover(m, CN(0, 0, -0.62), 3, 1, GOLD, GOLD_HI)
	clover(m, CN(0, 0, 0.1), 2.45, 3)
end

-- any item without its own model
View.Gift = { yaw = -0.5, pitch = 0.36 }
function B.Gift(m)
	brick(m, "Box", V3(4, 3, 4), CN(0, 1.5, 0), hex("e23b8c"))
	brick(m, "Lid", V3(4.5, 0.9, 4.5), CN(0, 3.3, 0), hex("ff62a8"))
	brick(m, "Ribbon", V3(1, 3.95, 4.62), CN(0, 1.9, 0), GOLD)
	brick(m, "Ribbon", V3(4.62, 3.95, 1), CN(0, 1.9, 0), GOLD)
	for _, s in ipairs({ -1, 1 }) do
		brick(m, "Bow", V3(1.7, 1, 0.8), CN(s * 0.95, 4.4, 0) * ANG(0, 0, s * 0.5), GOLD_HI)
	end
	brick(m, "Bow", V3(0.8, 0.8, 1), CN(0, 4.15, 0), GOLD)
end

----------------------------------------------------------------------------
-- eggs (front = -Z like Shared/EggModels, hence yaw = pi)
----------------------------------------------------------------------------
local EggModels: any = nil
local function eggBase(m: Instance, kind: string, nest: boolean): number
	if not EggModels then
		EggModels = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EggModels") :: ModuleScript)
	end
	local h = if nest then EggModels.NEST_H else 0
	local function take(src: any, up: number)
		for _, p in ipairs(src:GetDescendants()) do
			if p:IsA("BasePart") then
				if p.Transparency < 0.99 then
					p.CFrame = CN(0, up, 0) * p.CFrame
					p.CastShadow = false
					p.Parent = m
				end
			end
		end
		src:Destroy()
	end
	if nest then take(EggModels.BuildNest(kind), 0) end
	take(EggModels.Build(kind), h)
	return h
end

local EGG_VIEW = { yaw = math.pi - 0.3, pitch = 0.16, sway = 0.55, egg = true }
function B.Scaled(m)
	local h = eggBase(m, "Scaled", true)
	local mesh = m:FindFirstChild("Mesh") ~= nil
	local BONE, GOO = hex("fff1cf"), hex("8dff4a")
	if not mesh then
		-- angry brows and a row of fangs in the crack
		local face = CN(0, h + 2.85, -2.05)
		for _, s in ipairs({ -1, 1 }) do
			brick(m, "Brow", V3(0.86, 0.3, 0.5), face * CN(s * 0.42, 0.42, 0) * ANG(0, 0, s * 0.42), hex("0f5a2c"))
		end
		for i = -1, 1 do
			brick(m, "Fang", V3(0.24, 0.42, 0.2), face * CN(i * 0.36, -0.36, 0) * ANG(0, 0, math.pi / 4), BONE, { smooth = true })
		end
		-- slime running out of it
		brick(m, "Goo", V3(0.3, 0.8, 0.24), face * CN(-0.58, -0.75, 0) * ANG(-0.1, 0, 0), GOO, { neon = true })
		brick(m, "Goo", V3(0.24, 0.5, 0.24), face * CN(0.6, -0.6, 0) * ANG(-0.1, 0, 0), GOO, { neon = true })
	end
	-- a small skull and crystals in the nest
	local sk = CN(1.35, 0.95, -2.75) * ANG(0, -0.35, 0.12)
	brick(m, "Skull", V3(0.95, 0.75, 0.8), sk, BONE)
	brick(m, "Skull", V3(0.6, 0.3, 0.6), sk * CN(0, -0.48, -0.06), hex("dcc89a"))
	for _, s in ipairs({ -1, 1 }) do
		brick(m, "Socket", V3(0.24, 0.26, 0.1), sk * CN(s * 0.22, 0, -0.4), INK, { smooth = true })
	end
	for i, c in ipairs({ { -1.35, 1.0, -2.6, 1.3, 0.12 }, { -1.85, 0.8, -2.35, 0.9, 0.5 } }) do -- crystals: shaded shaft, glowing tip
		local cf = CN(c[1], c[2], c[3]) * ANG(-0.15, 0.6, c[5])
		brick(m, "Crystal", V3(0.42, c[4], 0.42), cf, if i == 1 then hex("35c94a") else hex("1f9a44"), { smooth = true })
		brick(m, "Crystal", V3(0.28, 0.28, 0.28), cf * CN(0, c[4] / 2 + 0.08, 0), GOO, { neon = true })
	end
	for k = 1, 4 do orbit(m, k, 4, 2.75, h + 2.6, 0.26, if k % 2 == 0 then GOO else hex("ffb43c"), true) end
end
View.Scaled = EGG_VIEW

function B.Rainbow(m)
	local h = eggBase(m, "Rainbow", true)
	if m:FindFirstChild("Mesh") == nil then
		-- a tall middle prong with a big gem on the front of the crown
		local front = CN(0, h + 4.1, -1.62)
		brick(m, "Crown", V3(0.75, 1.2, 0.3), front * CN(0, 0.25, 0), GOLD_HI)
		brick(m, "Gem", V3(0.5, 0.5, 0.24), front * CN(0, 0.3, -0.16) * ANG(0, 0, math.pi / 4), hex("ff3f8e"), { neon = true })
		stud(m, CN(0, h + 5.45, 0), 0.5, WHITE)
	end
	for k, c in ipairs({ "ff5f8a", "ffb020", "2fb8ff", "5fe03a", "b070ff" }) do -- jewels lying between the clouds
		brick(m, "Jewel", V3(0.62, 0.62, 0.62), ANG(0, -(k - 3) * TAU / 8, 0) * CN(0, 0.85, -2.45) * ANG(math.pi / 4, 0.6, math.pi / 4), hex(c), { smooth = true })
	end
	for k = 1, 6 do
		orbit(m, k, 6, 2.75, h + 2.6, if k % 2 == 0 then 0.75 else 0.55, hex(({ "ffe46b", "8fe8ff", "ffa6e8" })[k % 3 + 1]), true, true)
	end
end
View.Rainbow = EGG_VIEW

-- small list pictures: the bare egg, no nest, nothing that moves
local MINI_VIEW = { yaw = math.pi - 0.3, pitch = 0.12, sway = 0 }
function B.ScaledMini(m) eggBase(m, "Scaled", false) end
function B.RainbowMini(m) eggBase(m, "Rainbow", false) end
View.ScaledMini = MINI_VIEW
View.RainbowMini = MINI_VIEW

Shop3D.Builders = B

function Shop3D.KeyFor(item: any): string
	if type(item) ~= "table" then return "Gift" end
	local k = tostring(item.key)
	if B[k] then return k end
	if item.egg and B[item.egg] then return item.egg end
	local dice = ({ [2] = "DiceGold", [3] = "DiceRainbow", [4] = "DiceVoid", [5] = "DiceGlitch" })[item.dice]
	if dice then return dice end
	-- a new product of a known kind: the biggest pack art; a new pass: by its name
	local sec = tostring(item.section)
	if sec == "Money" then return "Money4" elseif sec == "Range" then return "Range3" elseif sec == "Lucky" then return "Lucky10" end
	local l = string.lower(k)
	if string.find(l, "cash") or string.find(l, "money") then return "x2Cash" end
	if string.find(l, "range") then return "x2Range" end
	if string.find(l, "luck") then return "x2Luck" end
	return "Gift"
end

function Shop3D.Budget(key: string): number
	if B[key] and View[key].egg or key == "ScaledMini" or key == "RainbowMini" then return 170 end
	return 60
end

function Shop3D.Build(key: string): Model
	local fn = B[key]
	assert(fn, "no 3D item " .. tostring(key))
	local m = Instance.new("Model")
	m.Name = key
	local ok, err = pcall(fn, m)
	if not ok then
		m:Destroy()
		error(err, 0)
	end
	return m
end

----------------------------------------------------------------------------
-- camera fit
----------------------------------------------------------------------------
local FOV = 26
local TAN = math.tan(math.rad(FOV / 2))

-- the outermost corners of the model in 26 directions
local function hull(m: Model): { Vector3 }
	local dirs, best, pts = {}, {}, {}
	for x = -1, 1 do
		for y = -1, 1 do
			for z = -1, 1 do
				if x ~= 0 or y ~= 0 or z ~= 0 then table.insert(dirs, { x, y, z }) end
			end
		end
	end
	local function consider(px: number, py: number, pz: number)
		for i, d in ipairs(dirs) do
			local v = px * d[1] + py * d[2] + pz * d[3]
			if not best[i] or v > best[i] then
				best[i] = v
				pts[i] = V3(px, py, pz)
			end
		end
	end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local r = p:GetAttribute("R")
			if r then -- circling part: its whole ring counts
				local y = p:GetAttribute("Y")
				for a = 0, 7 do consider(math.cos(a * TAU / 8) * r, y, math.sin(a * TAU / 8) * r) end
			else
				local cf, s = p.CFrame, p.Size
				local c, X, Y, Z = cf.Position, cf.RightVector * (s.X / 2), cf.UpVector * (s.Y / 2), cf.LookVector * (s.Z / 2)
				for i = -1, 1, 2 do
					for j = -1, 1, 2 do
						for k = -1, 1, 2 do
							local w = c + X * i + Y * j + Z * k
							consider(w.X, w.Y, w.Z)
						end
					end
				end
			end
		end
	end
	return pts
end

local function direction(yaw: number, pitch: number): Vector3
	return V3(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
end

-- distance (and centre) that shows every point from all the given yaws
local function fit(pts: { Vector3 }, center: Vector3, pitch: number, yaws: { number }, aspect: number): (number, number)
	local top, bottom, side = 0, 0, 0
	for _, yaw in ipairs(yaws) do
		local dir = direction(yaw, pitch)
		local right = V3(math.cos(yaw), 0, -math.sin(yaw))
		local up = dir:Cross(right)
		for _, p in ipairs(pts) do
			local v = p - center
			local depth, x, y = v:Dot(dir), v:Dot(right), v:Dot(up)
			side = math.max(side, math.abs(x) / (TAN * aspect) + depth)
			top = math.max(top, y / TAN + depth)
			bottom = math.max(bottom, -y / TAN + depth)
		end
	end
	return math.max(side, (top + bottom) / 2), (top - bottom) / 2 * TAN / math.cos(pitch)
end

----------------------------------------------------------------------------
-- templates
----------------------------------------------------------------------------
local templates: { [string]: any } = {} -- key -> { model, pts, center } | false (its builder failed)
function Shop3D.Clear()
	for _, t in pairs(templates) do
		if t then t.model:Destroy() end
	end
	templates = {}
end

local function template(key: string): any
	local t = templates[key]
	if t == nil then
		local ok, res = pcall(function()
			local m = Shop3D.Build(key)
			local pts = hull(m)
			local lo, hi = pts[1], pts[1]
			for _, p in ipairs(pts) do
				lo = V3(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
				hi = V3(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
			end
			return { model = m, pts = pts, center = (lo + hi) / 2, size = (hi - lo).Magnitude }
		end)
		if not ok then warn("[Shop3D] " .. key .. " kept as 2D: " .. tostring(res)) end
		t = if ok then res else false
		templates[key] = t
	end
	return t
end

----------------------------------------------------------------------------
-- the stage: one loop for everything that is mounted
----------------------------------------------------------------------------
local items: { any } = {}
local conn: RBXScriptConnection? = nil
local frame, clock = 0, 0
local BUILD_TIME = 0.003 -- seconds of building per frame
local NEAR = 160 -- px outside the window where models are already built
local SWAY = 0.42

-- 2 = on screen, 1 = close to it, 0 = neither
local function seen(h: any): number
	local v = h.view
	local p, s = v.AbsolutePosition, v.AbsoluteSize
	local sc = h.scroll
	if not sc then return 2 end
	local q, w = sc.AbsolutePosition, sc.AbsoluteSize
	local gap = math.max(q.Y - (p.Y + s.Y), p.Y - (q.Y + w.Y))
	return if gap < 0 then 2 elseif gap < NEAR then 1 else 0
end

local function shown(h: any): boolean -- no hidden ancestor
	local n = h.view
	while n do
		if n:IsA("GuiObject") and not n.Visible then return false end
		if n:IsA("LayerCollector") and not n.Enabled then return false end
		n = n.Parent
	end
	return true
end

local function aim(h: any, yaw: number, dist: number, drop: number)
	local at = h.at - V3(0, drop, 0)
	local dir = direction(yaw, h.pitch)
	local cf = CFrame.lookAt(at + dir * dist, at)
	h.cam.CFrame = cf
	-- the key light travels with the camera: from the upper left, over the viewer's shoulder
	h.view.LightDirection = cf.RightVector * 0.45 - cf.UpVector * 0.7 + cf.LookVector * 0.75
end

local function showArt(h: any)
	if not h.art and h.fallback then
		local f = h.fallback
		h.fallback = nil
		local ok, res = pcall(f)
		if ok then h.art = res else warn("[Shop3D] 2D art failed: " .. tostring(res)) end
	end
end

local function populate(h: any)
	local t = template(h.key)
	if not t then
		h.failed = true
		showArt(h)
		return
	end
	local v = h.view
	local size = v.AbsoluteSize
	local aspect = if size.Y > 1 then math.clamp(size.X / size.Y, 0.3, 3) else 1
	local view = View[h.key]
	h.yaw, h.pitch = view.yaw, view.pitch
	h.sway = if h.still then 0 else view.sway or SWAY
	h.full = view.full and not h.still
	local around = {}
	for a = 0, 7 do table.insert(around, a * TAU / 8) end
	local dFull, sFull = fit(t.pts, t.center, h.pitch, around, aspect)
	local d, s = dFull, sFull
	if not h.full then
		d, s = fit(t.pts, t.center, h.pitch, { h.yaw - h.sway, h.yaw, h.yaw + h.sway }, aspect)
	end
	h.dist, h.distFull = d * 1.05 / h.scale, math.max(d, dFull) * 1.05 / h.scale
	h.at = t.center + V3(0, s, 0)
	h.lift = s - sFull -- a full spin is centred a little differently
	h.size = t.size
	local world = Instance.new("WorldModel")
	local clone = t.model:Clone()
	clone.Parent = world
	local cam = Instance.new("Camera")
	cam.FieldOfView = FOV
	cam.Parent = v
	h.cam = cam
	h.orbits, h.cracks, h.eyes, h.ribbons = {}, {}, {}, {}
	if not h.still then
		for _, p in ipairs(clone:GetDescendants()) do
			local n = p.Name
			if n == "Orbit" then
				table.insert(h.orbits, { p = p, k = p:GetAttribute("K") * TAU, r = p:GetAttribute("R"), y = p:GetAttribute("Y"), q = (p:GetAttribute("Q") - 1) * math.pi / 2 })
			elseif n == "Crack" or n == "Goo" then
				table.insert(h.cracks, { p = p, c = p.Color })
			elseif n == "Eye" or n == "Pupil" then
				table.insert(h.eyes, p)
			elseif n == "Ribbon" and p:GetAttribute("Hue") then
				table.insert(h.ribbons, { p = p, hue = p:GetAttribute("Hue") })
			end
		end
	end
	h.ready = true
	aim(h, h.yaw, h.dist, 0)
	world.Parent = v
	v.CurrentCamera = cam
	if h.art then
		h.art:Destroy()
		h.art = nil
	end
	h.fallback = nil
end

local function moveBits(h: any, t: number)
	for _, o in ipairs(h.orbits) do
		local a = o.k + t * 0.9
		o.p.CFrame = CN(math.cos(a) * o.r, o.y + math.sin(t * 1.6 + o.k * 2) * 0.55, math.sin(a) * o.r) * ANG(0, -a + math.pi / 2, t * 1.4 + o.q)
	end
	if t >= h.colorAt then
		h.colorAt = t + 0.1
		if #h.cracks > 0 then
			local k = 0.5 + 0.5 * math.sin(t * 3)
			for _, c in ipairs(h.cracks) do c.p.Color = hex("2a9a34"):Lerp(c.c, 0.35 + 0.65 * k) end
		end
		for _, r in ipairs(h.ribbons) do r.p.Color = EggModels.RibbonColor(r.hue, t) end
	end
	if #h.eyes > 0 and t >= h.blinkAt then
		h.open = not h.open
		h.blinkAt = t + (if h.open then 1.4 + math.random() * 2.6 else 0.13)
		for _, p in ipairs(h.eyes) do p.Transparency = if h.open then 0 else 1 end
	end
end

local function animate(h: any, dt: number)
	h.t += dt
	local t = h.t
	-- spin: runs to the next full turn, keeps going while hovered
	local busy = false
	if h.goal > h.spin then
		busy = true
		if h.hover and h.goal - h.spin < 1.5 then h.goal += TAU end
		h.spin = math.min(h.goal, h.spin + dt * math.clamp((h.goal - h.spin) * 3, 0.5, if h.hover and h.hopT > 1.2 then 3.2 else 8))
		if h.spin >= h.goal then h.spin, h.goal = 0, 0 end
	end
	h.wide += ((if busy then 1 else 0) - h.wide) * math.min(1, dt * (if busy then 30 else 6)) -- out at once, back softly
	h.hopT += dt
	local hop = if h.hopT < 0.75 then math.abs(math.sin(h.hopT / 0.75 * TAU)) * (1 - h.hopT / 0.75) else 0
	local yaw = if h.full then h.yaw + t * 0.55 else h.yaw + h.sway * math.sin(t * 0.8 + h.phase)
	local dist = h.dist + (h.distFull - h.dist) * h.wide
	aim(h, yaw + h.spin, dist * (1 + 0.1 * hop), h.size * (0.055 * hop + 0.012 * math.sin(t * 1.7 + h.phase)) + h.lift * h.wide)
	moveBits(h, t)
end

local function step(dt: number)
	dt = math.clamp(dt, 0, 0.1)
	frame += 1
	clock += dt
	local mode = tier()
	local t0 = os.clock()
	local built = 0
	for i = #items, 1, -1 do -- gone with their panel, or finished stills
		local h = items[i]
		if not h.view.Parent or h.failed or (h.ready and h.still) then table.remove(items, i) end
	end
	for i, h in ipairs(items) do
		if h.shown == nil or (frame + i) % 15 == 0 then h.shown = shown(h) end
		local s = if h.shown then seen(h) else 0
		if not h.ready then
			if s > 0 then
				if built == 0 or (built < 12 and os.clock() - t0 < BUILD_TIME) then
					built += 1
					local ok, err = pcall(populate, h)
					if not ok then
						warn("[Shop3D] " .. h.key .. ": " .. tostring(err))
						h.failed = true
						showArt(h)
					end
				elseif s == 2 then
					showArt(h) -- its turn comes in one of the next frames
				end
			end
		else
			h.wait += dt
			local touched = h.hover or h.goal > h.spin or h.hopT < 0.8
			local egg = View[h.key].egg
			-- FULL: eggs and the touched item every frame, the others every second frame. LITE: eggs (half rate) + touched
			local every = if mode == "FULL" then (if egg or touched then 1 else 2) elseif mode == "LITE" and (egg or touched) then 2 else 0
			if s == 2 and every > 0 then
				if (frame + i) % every == 0 then
					local ok, err = pcall(animate, h, math.min(h.wait, 0.1))
					h.wait = 0
					if not ok then
						warn("[Shop3D] motion " .. h.key .. ": " .. tostring(err))
						h.still = true
					end
				end
			else
				h.wait = 0
			end
		end
	end
	if #items == 0 and conn then
		conn:Disconnect()
		conn = nil
	end
end
Shop3D._Step = step
function Shop3D._Stats(): any
	return { items = #items, running = conn ~= nil }
end

local phase = 0
function Shop3D.Mount(o: { [string]: any }): any
	local v = Instance.new("ViewportFrame")
	v.Name = o.Name or "Item3D"
	v.BackgroundTransparency = 1
	v.Size = o.Size or UDim2.fromScale(1, 1)
	v.Position = o.Position or UDim2.new()
	v.AnchorPoint = o.AnchorPoint or Vector2.zero
	v.ZIndex = o.ZIndex or 1
	v.Ambient = Color3.fromRGB(158, 158, 172)
	v.LightColor = Color3.fromRGB(255, 250, 238)
	v:SetAttribute("Item", o.Key)
	v.Parent = o.Parent
	phase += 1.3
	local h: any = { view = v, key = o.Key, scroll = o.Scroll, fallback = o.Fallback, still = o.Still == true, scale = o.Scale or 1, phase = phase, t = 0, wait = 0,
		spin = 0, goal = 0, wide = 0, hopT = 9, hover = false, colorAt = 0, blinkAt = 1.5, open = true }
	table.insert(items, h)
	function h.Kick()
		if h.goal <= h.spin then h.goal = TAU end
		h.hopT = 0
	end
	local target = o.Hover
	if target and not h.still then
		target.MouseEnter:Connect(function()
			if UserInputService.TouchEnabled then return end -- a finger never "leaves": taps kick through InputBegan
			h.hover = true
			h.Kick()
		end)
		target.MouseLeave:Connect(function()
			h.hover = false
		end)
		target.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then h.Kick() end
		end)
	end
	if not conn then conn = RunService.RenderStepped:Connect(step) end
	return h
end

return Shop3D
