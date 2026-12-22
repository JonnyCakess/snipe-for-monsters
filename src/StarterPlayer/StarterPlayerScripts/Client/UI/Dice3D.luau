-- Snipe for Monsters :: the toy dice (v16). Chunky studded plastic dice made of plain parts, no asset ids.
--
-- Every die fits exactly into a cube of edge 1 (the body UI/DiceSim throws around), pips and horns included, so it
-- stands on its pips / corners and never sinks into the tray. Each kind has its own SHAPE, not only its own colour:
--   1 Normal   worn ivory toy: rounded body, dark stud pips, a big red stud as the 1, chipped edges
--   2 Golden   cast metal block: deep faces inside a crown edge of merlons all round
--   3 Rainbow  white body with six plates, one solid colour per number
--   4 Void     small dark body on eight horns, a slit eye as the 1
--   5 Glitch   cut into three slabs that sit out of line and slip further while it flies
-- Pips are real round studs sitting in a dark ring; opposite faces sum to 7 (1/6 on Z, 2/5 on Y, 3/4 on X).
--
--   Dice3D.new(parent, type, opts?) -> die    opts.lite = fewer parts, opts.seed = colour / wear variation
--   die:Pose(CFrame, slip?)                   body pose (scene units); slip = 0..1 how far the Glitch slabs are apart
--   die:TopFace() -> number                   the value that points up in the current pose
--   Dice3D.FACE_N[v] -> {x, y, z}             direction of face v on the die (DiceSim:Skin takes it)
--   Dice3D.FaceColor(type, v) -> Color3       colour of that face (chips and the plate take it)
local Dice3D = {}

local V3, CN = Vector3.new, CFrame.new
local GRID = 0.255 -- pip spacing

-- pip cells (0..8, row-major 3x3, row 0 = top) per value
local PIPS = {
	[1] = { 4 },
	[2] = { 2, 6 },
	[3] = { 2, 4, 6 },
	[4] = { 0, 2, 6, 8 },
	[5] = { 0, 2, 4, 6, 8 },
	[6] = { 0, 2, 3, 5, 6, 8 },
}
Dice3D.PIPS = PIPS

local FACE_N = {
	[1] = { 0, 0, 1 },
	[6] = { 0, 0, -1 },
	[2] = { 0, 1, 0 },
	[5] = { 0, -1, 0 },
	[3] = { 1, 0, 0 },
	[4] = { -1, 0, 0 },
}
Dice3D.FACE_N = FACE_N
-- right direction of each face as seen from outside (up = normal x right)
local FACE_R = { [1] = V3(1, 0, 0), [6] = V3(-1, 0, 0), [2] = V3(1, 0, 0), [5] = V3(1, 0, 0), [3] = V3(0, 0, -1), [4] = V3(0, 0, 1) }
-- frame of a face: +Z out of the die, +X right, +Y up
local FACE_CF: { [number]: CFrame } = {}
for v = 1, 6 do
	local n = V3(FACE_N[v][1], FACE_N[v][2], FACE_N[v][3])
	FACE_CF[v] = CFrame.fromMatrix(V3(0, 0, 0), FACE_R[v], n:Cross(FACE_R[v]), n)
end

local function hex(h: string): Color3
	return Color3.fromHex(h)
end
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

-- half = half edge of the body, face / edge / pip / ring colours
local RAINBOW = { hex("e8303a"), hex("ff8a1f"), hex("eab410"), hex("35b34a"), hex("2b86e8"), hex("8a48d8") }
local TIER: { [number]: any } = {
	{ half = 0.462, r = 0.1, face = hex("f4ead3"), edge = hex("dccaa4"), pip = hex("2a2b36"), ring = hex("a8987a") },
	{ half = 0.41, r = 0, face = hex("f3b32a"), edge = hex("b06a08"), pip = hex("4a2502"), ring = hex("c98410") },
	{ half = 0.462, r = 0.1, face = WHITE, edge = hex("f2f2ee"), pip = hex("ffffff"), ring = hex("5a5a66"), faces = RAINBOW },
	{ half = 0.36, r = 0, face = hex("5227a0"), edge = hex("26104f"), pip = hex("f0dcff"), ring = hex("180834") },
	{ half = 0.41, r = 0, face = hex("22c79c"), edge = hex("0d7d66"), pip = hex("08302a"), ring = hex("0c6b57") },
}
Dice3D.Tier = TIER

local function tierDef(t: number): any
	local d = TIER[t]
	if d then return d end
	-- unknown future type: the Normal shape in its Config colour
	local ok, def = pcall(function()
		local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")) :: any
		return Config.Dice[t]
	end)
	if ok and def and typeof(def.color) == "Color3" then
		local c: Color3 = def.color
		return { half = 0.462, r = 0.1, face = c, edge = c:Lerp(BLACK, 0.18), pip = if typeof(def.pip) == "Color3" then def.pip else hex("16161d"), ring = c:Lerp(BLACK, 0.4) }
	end
	return TIER[1]
end

function Dice3D.FaceColor(t: number, v: number): Color3
	local d = tierDef(t)
	return if d.faces then d.faces[v] else d.face
end

----------------------------------------------------------------------------
-- parts
----------------------------------------------------------------------------
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local function part(m: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, shape: any?): any
	local p = Instance.new(if shape == "Wedge" then "WedgePart" else "Part") :: any
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	if shape and shape ~= "Wedge" then p.Shape = shape end
	p.Size = size
	p.CFrame = cf
	p.Parent = m
	return p
end
Dice3D.Part = part

local FLIP = CFrame.fromMatrix(V3(0, 0, 0), V3(0, 0, 1), V3(0, 1, 0), V3(-1, 0, 0)) -- cylinder axis (X) onto +Z
-- round plate from depth z0 to z1 above the face frame
local function disc(m: Instance, name: string, d: number, f: CFrame, u: number, w: number, z0: number, z1: number, color: Color3): any
	return part(m, name, V3(z1 - z0, d, d), f * CN(u, w, (z0 + z1) / 2) * FLIP, color, CYL)
end
Dice3D.Disc = disc

local function rounded(m: Instance, h: number, r: number, def: any)
	local i = h - r
	part(m, "Core", V3(2 * i, 2 * i, 2 * i), CN(), def.edge)
	for v = 1, 6 do
		part(m, "Face" .. v, V3(2 * i, 2 * i, r), FACE_CF[v] * CN(0, 0, h - r / 2), if def.faces then def.faces[v] else def.face)
	end
	for _, ax in ipairs({ { V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1) }, { V3(0, 1, 0), V3(0, 0, 1), V3(1, 0, 0) }, { V3(0, 0, 1), V3(1, 0, 0), V3(0, 1, 0) } }) do
		for _, a in ipairs({ -i, i }) do
			for _, b in ipairs({ -i, i }) do
				part(m, "Edge", V3(2 * i, 2 * r, 2 * r), CFrame.fromMatrix(ax[2] * a + ax[3] * b, ax[1], ax[2], ax[3]), def.edge, CYL)
			end
		end
	end
	for _, x in ipairs({ -i, i }) do
		for _, y in ipairs({ -i, i }) do
			for _, z in ipairs({ -i, i }) do
				part(m, "Corner", V3(2 * r, 2 * r, 2 * r), CN(x, y, z), def.edge, BALL)
			end
		end
	end
end

local function build(t: number, lite: boolean): Model
	local def = tierDef(t)
	local h = def.half
	local m = Instance.new("Model")
	m.Name = "Die"
	local groups: { any } = { m }
	if t == 5 then
		-- three slabs, each its own model so that they can slip past each other
		for k = 1, 3 do
			local g = Instance.new("Model")
			g.Name = "Slab" .. k
			g:SetAttribute("Slab", k)
			g.Parent = m
			groups[k] = g
			local y = (k - 2) * 0.3
			part(g, "Slab", V3(2 * h, 0.225, 2 * h), CN(0, y * 0.985, 0), if k == 2 then def.edge:Lerp(def.face, 0.45) else def.face)
			if k < 3 then -- the raw cut between two slabs
				part(g, "Cut", V3(2 * h - 0.02, 0.09, 2 * h - 0.02), CN(0, y + 0.15, 0), if k == 1 then hex("ff3fb4") else hex("7df0ff")).Material = Enum.Material.Neon
			end
		end
	elseif def.r > 0 then
		rounded(m, h, def.r, def)
	else
		part(m, "Core", V3(2 * h, 2 * h, 2 * h) * 0.98, CN(), def.edge)
		for v = 1, 6 do
			part(m, "Face" .. v, V3(2 * h - 0.05, 2 * h - 0.05, 0.05), FACE_CF[v] * CN(0, 0, h - 0.025), def.face)
		end
	end
	if t == 2 then
		-- crown edge: a heavy frame, big merlons on the corners, a small one in the middle of every edge
		local hi, lo = hex("ffd23c"), hex("db8f12")
		for x = -1, 1 do
			for y = -1, 1 do
				for z = -1, 1 do
					local n = math.abs(x) + math.abs(y) + math.abs(z)
					if n == 3 then
						part(m, "Merlon", V3(0.19, 0.19, 0.19), CN(x * 0.405, y * 0.405, z * 0.405), hi)
					elseif n == 2 then
						part(m, "Frame", V3(if x == 0 then 0.7 else 0.1, if y == 0 then 0.7 else 0.1, if z == 0 then 0.7 else 0.1), CN(x * 0.405, y * 0.405, z * 0.405), lo)
						part(m, "Merlon", V3(if x == 0 then 0.17 else 0.12, if y == 0 then 0.17 else 0.12, if z == 0 then 0.17 else 0.12), CN(x * 0.43, y * 0.43, z * 0.43), lo)
					end
				end
			end
		end
	elseif t == 4 then
		-- horns: three steps out along every corner, bone at the tip
		local dark, mid, bone = hex("1b0a3a"), hex("35176e"), hex("f3e6c4")
		for x = -1, 1, 2 do
			for y = -1, 1, 2 do
				for z = -1, 1, 2 do
					local d = V3(x, y, z)
					part(m, "Horn", V3(0.24, 0.24, 0.24), CN(d * 0.315), dark)
					part(m, "Horn", V3(0.15, 0.15, 0.15), CN(d * 0.39), mid)
					part(m, "HornTip", V3(0.09, 0.09, 0.09), CN(d * 0.455), bone)
				end
			end
		end
	end

	-- pips
	local top = if t == 2 then 0.475 elseif t == 4 then 0.405 elseif t == 5 then 0.44 else 0.5
	local pd = if t == 4 then 0.145 elseif t == 2 then 0.175 else 0.18
	local grid = if t == 4 then 0.205 elseif t == 2 then 0.215 else GRID
	for v = 1, 6 do
		local f = FACE_CF[v]
		local ring = if def.faces then def.faces[v]:Lerp(BLACK, 0.42) else def.ring
		for _, cell in ipairs(PIPS[v]) do
			local u, w = (cell % 3 - 1) * grid, (1 - cell // 3) * grid
			local at = f * V3(u, w, h)
			local g = if t == 5 then groups[if at.Y > 0.15 then 3 elseif at.Y < -0.15 then 1 else 2] else m
			if v == 1 and t == 4 then
				-- the eye
				disc(g, "Lid", 0.56, f, 0, 0, h - 0.02, h + 0.015, hex("12062a"))
				disc(g, "Eye", 0.45, f, 0, 0, h, h + 0.035, hex("ffcf1a"))
				local p = part(g, "Pip", V3(0.1, 0.38, 0.03), f * CN(0, 0, h + 0.04), hex("14061f"))
				p:SetAttribute("Face", 1)
				part(g, "Brow", V3(0.5, 0.15, 0.07), f * CN(0, 0.2, h + 0.03) * CFrame.Angles(0, 0, -0.3), hex("26104f"))
				continue
			end
			local big = v == 1 and t == 1
			local d = if big then 0.3 else pd
			if not lite then disc(g, "Ring", d + 0.075, f, u, w, h - 0.02, h + 0.004, ring) end
			local p = disc(g, "Pip", d, f, u, w, h - 0.02, top, if big then hex("d42a30") else def.pip)
			p:SetAttribute("Face", v)
		end
	end
	-- wear: chipped corners and scuffs on the ivory die (placed once, turned by the seed of each die)
	if t == 1 and not lite then
		local chip = hex("c4ae82")
		part(m, "Chip", V3(0.12, 0.05, 0.09), CN(0.3, 0.43, 0.43) * CFrame.Angles(0.8, 0.2, 0.3), chip)
		part(m, "Chip", V3(0.08, 0.1, 0.06), CN(-0.43, -0.22, 0.43) * CFrame.Angles(0.1, 0.8, 0.2), chip)
		part(m, "Chip", V3(0.1, 0.1, 0.1), CN(0.395, -0.395, -0.395) * CFrame.Angles(0.6, 0.6, 0), chip)
		part(m, "Scuff", V3(0.2, 0.018, 0.01), CN(0.02, 0.33, 0.459) * CFrame.Angles(0, 0, 0.5), hex("d9caa8"))
		part(m, "Scuff", V3(0.012, 0.16, 0.018), CN(-0.459, 0.02, 0.05) * CFrame.Angles(0.7, 0, 0), hex("d9caa8"))
	end
	m.WorldPivot = CN()
	for _, g in ipairs(groups) do g.WorldPivot = CN() end
	return m
end

----------------------------------------------------------------------------
-- a die
----------------------------------------------------------------------------
local templates: { [string]: Model } = {} -- built once, then only cloned

local Die = {}
Die.__index = Die

function Dice3D.new(parent: Instance, t: number, opts: any?): any
	local o = opts or {}
	local lite = o.lite == true
	local key = t .. (if lite then "L" else "")
	if not templates[key] then templates[key] = build(t, lite) end
	local m = templates[key]:Clone()
	local self = setmetatable({ type = t, def = tierDef(t), Model = m, cf = CN(), slabs = nil }, Die)
	local seed = tonumber(o.seed) or 0
	if t == 1 then
		-- no two plastic dice are the same white
		local tone = ({ hex("f4ead3"), hex("fbf3e2"), hex("ecdcc0") })[seed % 3 + 1]
		for _, p in ipairs(m:GetChildren()) do
			if string.sub(p.Name, 1, 4) == "Face" then (p :: any).Color = tone end
		end
	elseif t == 5 then
		self.slabs = { m:FindFirstChild("Slab1"), m:FindFirstChild("Slab2"), m:FindFirstChild("Slab3") }
		self.seed = seed
	end
	m.Parent = parent
	self:Pose(CN(0, -30, 0), 0) -- out of sight until it is thrown
	return self
end

-- resting offsets of the slabs (inside the cube) and the directions they slip to
local SLAB_X, SLAB_Z = { -0.055, 0.06, -0.045 }, { 0.05, -0.055, 0.06 }
local SLIP_X, SLIP_Z = { 0.26, -0.3, 0.24 }, { -0.14, 0.12, 0.2 }

function Die:Pose(cf: CFrame, slip: number?)
	self.cf = cf
	if self.slabs then
		local s = slip or 0
		for k, g in ipairs(self.slabs) do
			g:PivotTo(cf * CN(SLAB_X[k] + SLIP_X[k] * s, 0, SLAB_Z[k] + SLIP_Z[k] * s))
		end
	else
		self.Model:PivotTo(cf)
	end
end

function Die:TopFace(): number
	local best, y = 1, -2
	for v = 1, 6 do
		local n = FACE_N[v]
		local d = self.cf.RightVector.Y * n[1] + self.cf.UpVector.Y * n[2] - self.cf.LookVector.Y * n[3]
		if d > y then best, y = v, d end
	end
	return best
end

function Die:Destroy()
	self.Model:Destroy()
end

return Dice3D
