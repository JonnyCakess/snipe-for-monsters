-- EggModels (v14): the look of the two exclusive eggs, used everywhere an egg stands in the world (pen spots in
-- Client/PenEggs, the hatch scene in Client/Cinematic + EggShow). The 2D twin for menus is UI/ShopArt Art.Egg.
-- Everything is LEGO: Plastic + Studs on all six faces; only the glow parts (cracks, eyes, gems) are smooth Neon.
--   Scaled  "Monster Egg": dragon egg. Raised diamond scales in two greens + orange, bone horns, a glowing crack
--           with two eyes looking out, claw nest.
--   Rainbow "Rainbow Egg": pearl shell, two raised rainbow ribbons spiralling round it, gold crown band, cloud nest.
--
-- 3D MESH: a Model / MeshPart named "MonsterEgg" or "RainbowEgg" in ReplicatedStorage.EggMeshes (or one Folder deeper)
-- replaces the shell. It is scaled to HEIGHT, footprint capped, centred, bottom on the ground, front = -Z. Attributes
-- on the asset: Yaw, Pitch, Roll (degrees), Scale, Y (studs up). A broken asset falls back to the block egg.
--
-- API: Build(kind) -> Model   anchored parts, no collide / touch / query, PrimaryPart "Root", pivot = bottom centre,
--                             front -Z. Attributes EggKind, IsMesh. Named parts for animation: "Crack", "Eye",
--                             "Pupil" (Monster), "Ribbon" (Rainbow, listed in order).
--      BuildNest(kind) -> Model   same conventions; the egg stands on it at NEST_H.
--      Find(kind) -> Instance?, Clear(), Glow[kind], HEIGHT, RADIUS, NEST_H, NEST_R
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EggModels = {}
EggModels.FolderName = "EggMeshes"
EggModels.HEIGHT = 5
EggModels.RADIUS = 1.95
EggModels.NEST_H = 0.55
EggModels.NEST_R = 2.9
EggModels.Glow = { Scaled = Color3.fromHex("6dff4a"), Rainbow = Color3.fromHex("ff9df0") }
EggModels.Kinds = { "Scaled", "Rainbow" }

local ASSET = { Scaled = "monsteregg", Rainbow = "rainbowegg" }
local FOOT_CAP = 1.3 -- mesh footprint <= this x the block egg's
local V3, CN, ANG = Vector3.new, CFrame.new, CFrame.Angles
local TAU = math.pi * 2
local H, R = EggModels.HEIGHT, EggModels.RADIUS
local BELLY = 0.4 -- height (0..1) of the widest point

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }
local function part(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, o: any?): Part
	local op = o or {}
	local p = (if op.wedge then Instance.new("WedgePart") else Instance.new("Part")) :: any
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = op.shadow ~= false
	p.Material = op.material or Enum.Material.Plastic
	p.Transparency = op.transparency or 0
	for _, f in ipairs(FACES) do
		p[f] = if op.smooth or op.material == Enum.Material.Neon then Enum.SurfaceType.Smooth else Enum.SurfaceType.Studs
	end
	p.Parent = model
	return p
end

local function newModel(name: string, kind: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("EggKind", kind)
	local root = part(m, "Root", V3(1, 0.2, 1), CN(0, 0.1, 0), Color3.new(1, 1, 1), { transparency = 1, shadow = false, smooth = true })
	root.PivotOffset = CN(0, -0.1, 0)
	m.PrimaryPart = root
	return m
end

-- egg outline: radius at height y (0..H)
local function radiusAt(y: number): number
	local t = math.clamp(y / H, 0, 1)
	local u = if t < BELLY then (t - BELLY) / BELLY else (t - BELLY) / (1 - BELLY)
	return R * math.sqrt(math.max(0, 1 - u * u * 0.96)) * (1 - 0.16 * math.max(0, u))
end

-- frame on the shell at height y, angle th (0 = front): -Z points out of the shell, +Y up along it
local function surface(y: number, th: number, lift: number): CFrame
	local r = radiusAt(y)
	local slope = (radiusAt(y + 0.1) - radiusAt(y - 0.1)) / 0.2
	local n2 = math.sqrt(1 + slope * slope)
	local out = V3(math.sin(th), 0, -math.cos(th))
	local n = (out + V3(0, -slope, 0)) / n2
	local pos = out * r + V3(0, y, 0) + n * lift
	return CFrame.lookAt(pos, pos + n)
end

----------------------------------------------------------------------------
-- Monster Egg
----------------------------------------------------------------------------
local G_DARK, G_MID, G_LIGHT = hex("1c8f45"), hex("2fc45a"), hex("9cf04e")
local ORANGE, ORANGE_HI = hex("ff8420"), hex("ffb43c")
local BONE, BONE_HI = hex("e9d9b0"), hex("fff4d6")

local function buildScaled(): Model
	local m = newModel("Monster Egg", "Scaled")
	local LAYERS = 9
	local lh = H / LAYERS
	for i = 1, LAYERS do
		local y = (i - 0.5) * lh
		local w = math.max(0.55, radiusAt(y) - 0.1) * 2
		local col = if i <= 2 then hex("14602f") else G_DARK
		part(m, "Shell", V3(w, lh, w * 0.7), CN(0, y, 0), col:Lerp(Color3.new(0, 0, 0), 0.12))
		part(m, "Shell", V3(w * 0.7, lh, w), CN(0, y, 0), col)
	end
	-- overlapping diamond scales, staggered rows; the face window (front, y 2.3..3.5) stays open
	local ROWS = { 0.55, 1.15, 1.8, 2.45, 3.1, 3.7, 4.2 }
	for k, y in ipairs(ROWS) do
		local r = radiusAt(y)
		local n = math.max(5, math.floor(TAU * r / 1.22 + 0.5))
		local s = math.min(1.02, TAU * r / n * 0.86)
		for j = 0, n - 1 do
			local th = (j + (k % 2) * 0.5) / n * TAU
			local front = math.abs((th + math.pi) % TAU - math.pi)
			if not (y > 2.2 and y < 3.4 and front < 0.52) then
				local col = if (j * 3 + k * 2) % 7 == 0 then (if k % 2 == 0 then ORANGE else ORANGE_HI)
					elseif (j + k) % 2 == 0 then G_MID else G_LIGHT
				-- the lower tip stands off the shell a little (raised scale)
				part(m, "Scale", V3(s, s, 0.34), surface(y, th, 0.1) * ANG(-0.16, 0, 0) * ANG(0, 0, math.pi / 4), col)
			end
		end
	end
	-- face window: dark hole, two eyes, glowing cracks running out of it
	local face = surface(2.85, 0, 0)
	part(m, "Hole", V3(1.5, 0.78, 0.3), face * CN(0, 0, 0), hex("0b1a10"), { shadow = false })
	part(m, "Hole", V3(0.8, 1.1, 0.28), face * CN(0.12, 0, 0), hex("0b1a10"), { shadow = false })
	for _, sx in ipairs({ -1, 1 }) do
		part(m, "Eye", V3(0.4, 0.44, 0.1), face * CN(sx * 0.36, 0, -0.18), hex("f7ff5e"), { material = Enum.Material.Neon, shadow = false })
		part(m, "Pupil", V3(0.12, 0.34, 0.06), face * CN(sx * 0.33, 0, -0.24), hex("101010"), { shadow = false })
	end
	local glow = EggModels.Glow.Scaled
	local CRACKS = { -- zig-zag lines { th, y } running out of the window
		{ { -0.42, 2.95 }, { -0.68, 3.25 }, { -0.9, 2.75 }, { -1.2, 3.1 }, { -1.5, 2.8 } },
		{ { 0.42, 2.7 }, { 0.66, 2.35 }, { 0.92, 2.8 }, { 1.2, 2.4 }, { 1.5, 2.65 } },
		{ { -0.05, 3.3 }, { 0.2, 3.65 }, { -0.12, 4.0 }, { 0.2, 4.4 } },
		{ { 0.05, 2.35 }, { -0.16, 1.95 }, { 0.14, 1.55 }, { -0.05, 1.15 } },
	}
	for _, line in ipairs(CRACKS) do
		for i = 1, #line - 1 do
			local a = surface(line[i][2], line[i][1], 0.3).Position
			local b = surface(line[i + 1][2], line[i + 1][1], 0.3).Position
			local mid = surface((line[i][2] + line[i + 1][2]) / 2, (line[i][1] + line[i + 1][1]) / 2, 0.3)
			local x = (b - a).Unit
			local z = (mid.LookVector * -1 - x * (mid.LookVector * -1):Dot(x)).Unit
			local w = 0.26 - i * 0.025
			part(m, "Crack", V3((b - a).Magnitude + w * 0.6, w, 0.24), CFrame.fromMatrix((a + b) / 2, x, z:Cross(x), z), glow,
				{ material = Enum.Material.Neon, shadow = false })
		end
	end
	-- horns (two segments + a tip each) and a crest of small spikes over the top
	for _, sx in ipairs({ -1, 1 }) do
		local base = CN(sx * 0.72, 4.45, -0.1) * ANG(0, 0, -sx * 0.75)
		part(m, "Horn", V3(0.62, 0.7, 0.62), base, BONE)
		part(m, "Horn", V3(0.46, 0.65, 0.46), base * CN(0, 0.55, 0) * ANG(0, 0, sx * 0.4), BONE_HI)
		part(m, "Horn", V3(0.28, 0.6, 0.28), base * CN(0, 0.55, 0) * ANG(0, 0, sx * 0.4) * CN(-sx * 0.06, 0.52, 0) * ANG(0, 0, sx * 0.4), ORANGE_HI)
	end
	for k = 0, 2 do
		local cf = surface(4.55 - k * 0.8, math.pi, 0.25)
		part(m, "Spike", V3(0.34, 0.7 - k * 0.08, 0.7), cf * ANG(0.5, 0, 0), ORANGE, { wedge = true })
	end
	part(m, "Spike", V3(0.5, 0.5, 0.5), CN(0, 4.95, 0) * ANG(0, math.pi / 4, 0), ORANGE)
	return m
end

----------------------------------------------------------------------------
-- Rainbow Egg
----------------------------------------------------------------------------
local PEARL, PEARL2, PEARL3 = hex("ffffff"), hex("ffe3f6"), hex("e0ecff")
local GOLD, GOLD_HI = hex("ffc21a"), hex("ffe46b")

function EggModels.RibbonColor(k: number, t: number): Color3
	return Color3.fromHSV((k * 0.036 - t * 0.22) % 1, 0.72, 1)
end

local function buildRainbow(): Model
	local m = newModel("Rainbow Egg", "Rainbow")
	local LAYERS = 10
	local lh = H / LAYERS
	for i = 1, LAYERS do
		local y = (i - 0.5) * lh
		local w = math.max(0.5, radiusAt(y)) * 2
		local col = if i % 3 == 0 then PEARL2 elseif i % 3 == 1 then PEARL else PEARL3
		-- octagon: four boxes at 0 / 45 / 90 / 135 degrees
		for q = 0, 3 do
			part(m, "Shell", V3(w, lh, w * 0.42), CN(0, y, 0) * ANG(0, q * math.pi / 4, 0), col, { shadow = q == 0 })
		end
	end
	part(m, "Cap", V3(0.8, 0.3, 0.8), CN(0, H + 0.1, 0) * ANG(0, math.pi / 4, 0), PEARL2, { shadow = false })
	-- two raised ribbons, 1.15 turns each, from the bottom to the crown
	local N = 22
	for q = 0, 1 do
		for k = 0, N - 1 do
			local u = k / (N - 1)
			local y = 0.55 + u * 2.95
			local th = u * TAU * 1.15 + q * math.pi - 0.9
			local r = radiusAt(y)
			local dx = r * TAU * 1.15 / (N - 1)
			local len = math.sqrt(dx * dx + (2.95 / (N - 1)) ^ 2) + 0.12
			local p = part(m, "Ribbon", V3(len, 0.72, 0.3), surface(y, th, 0.05) * ANG(0, 0, math.atan2(2.95 / (N - 1), dx)),
				EggModels.RibbonColor(k + q * 14, 0), { shadow = false })
			p:SetAttribute("Hue", k + q * 14)
		end
	end
	-- gold crown band with prongs and gems
	local by = 3.95
	local br = radiusAt(by) + 0.06
	local GEMS = { "ff4d6d", "4fd0ff", "7dff7a", "c58bff" }
	for k = 0, 7 do
		local th = k / 8 * TAU
		local cf = ANG(0, -th, 0) * CN(0, by, -br)
		part(m, "Crown", V3(br * 0.88, 0.42, 0.3), cf, GOLD)
		if k % 2 == 0 then
			part(m, "Crown", V3(0.4, 0.62, 0.26), cf * CN(0, 0.42, 0), GOLD_HI)
			part(m, "Gem", V3(0.27, 0.27, 0.16), cf * CN(0, 0.42, -0.14) * ANG(0, 0, math.pi / 4), hex(GEMS[k / 2 + 1]),
				{ material = Enum.Material.Neon, shadow = false })
		else
			part(m, "Crown", V3(0.26, 0.34, 0.24), cf * CN(0, 0.32, 0), GOLD_HI)
		end
	end
	return m
end

----------------------------------------------------------------------------
-- 3D mesh shell
----------------------------------------------------------------------------
local function norm(s: string): string
	return (string.gsub(string.lower(s), "[^%w]", ""))
end

function EggModels.Find(kind: string): Instance?
	local want = ASSET[kind]
	local f = want and ReplicatedStorage:FindFirstChild(EggModels.FolderName)
	if not f then
		return nil
	end
	local function scan(list: { Instance }, deep: boolean): Instance?
		for _, c in ipairs(list) do
			if (c:IsA("Model") or c:IsA("BasePart")) and norm(tostring(c.Name)) == want then
				return c
			elseif deep and c:IsA("Folder") then
				local hit = scan(c:GetChildren(), false)
				if hit then
					return hit
				end
			end
		end
		return nil
	end
	return scan(f:GetChildren(), true)
end

local function meshEgg(kind: string, asset: Instance): Model
	local clone = asset:Clone()
	local parts: { BasePart } = {}
	local function take(d: Instance)
		if d:IsA("BasePart") and d.Transparency < 0.99 then
			table.insert(parts, d)
		end
	end
	take(clone)
	for _, d in ipairs(clone:GetDescendants()) do
		take(d)
	end
	assert(#parts > 0, "no visible parts")
	local function num(k: string, d: number): number
		return tonumber(asset:GetAttribute(k)) or d
	end
	local rot = ANG(0, math.rad(num("Yaw", 0)), 0) * ANG(math.rad(num("Pitch", 0)), 0, math.rad(num("Roll", 0)))
	local lo, hi = V3(math.huge, math.huge, math.huge), V3(-math.huge, -math.huge, -math.huge)
	for _, p in ipairs(parts) do
		local cf, h = rot * p.CFrame, p.Size / 2
		local X, Y, Z = cf.RightVector, cf.UpVector, cf.LookVector
		local e = V3(math.abs(X.X) * h.X + math.abs(Y.X) * h.Y + math.abs(Z.X) * h.Z,
			math.abs(X.Y) * h.X + math.abs(Y.Y) * h.Y + math.abs(Z.Y) * h.Z,
			math.abs(X.Z) * h.X + math.abs(Y.Z) * h.Y + math.abs(Z.Z) * h.Z)
		local c = cf.Position
		lo = V3(math.min(lo.X, c.X - e.X), math.min(lo.Y, c.Y - e.Y), math.min(lo.Z, c.Z - e.Z))
		hi = V3(math.max(hi.X, c.X + e.X), math.max(hi.Y, c.Y + e.Y), math.max(hi.Z, c.Z + e.Z))
	end
	local size = hi - lo
	assert(size.Y > 1e-3, "no height")
	local k = math.min(H / size.Y, 2 * R * FOOT_CAP / math.max(size.X, size.Z, 1e-3)) * math.max(0.05, num("Scale", 1))
	local from, up = V3((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2), V3(0, num("Y", 0), 0)

	local m = newModel(if kind == "Rainbow" then "Rainbow Egg" else "Monster Egg", kind)
	m:SetAttribute("IsMesh", true)
	m:SetAttribute("MeshAsset", tostring(asset.Name))
	for _, p in ipairs(parts) do
		p.Parent = nil -- first detach them all: a part may sit inside another
	end
	for _, p in ipairs(parts) do
		for _, d in ipairs(p:GetDescendants()) do
			if d:IsA("LuaSourceContainer") or d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("BasePart") then
				d:Destroy()
			end
		end
		local cf = rot * p.CFrame
		p.Size *= k
		p.CFrame = CN((cf.Position - from) * k + up) * cf.Rotation
		p.Name = "Mesh"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Parent = m
	end
	-- invisible layers: EggShow takes the crack line, the burst bricks and their colours from them
	local cols = if kind == "Rainbow" then { hex("ff6b6b"), hex("ffd23f"), hex("5fe38a"), hex("4fb2ff"), hex("c58bff"), PEARL }
		else { G_DARK, G_MID, ORANGE, G_LIGHT, G_MID, ORANGE_HI }
	local top = math.min(H, size.Y * k)
	for i = 1, 6 do
		local y = (i - 0.5) / 6
		local w = radiusAt(y * H) * 2 * math.min(1, math.max(size.X, size.Z) * k / (2 * R))
		part(m, "Proxy", V3(w, top / 6, w), CN(0, y * top, 0), cols[i], { transparency = 1, shadow = false }):SetAttribute("ShellProxy", true)
	end
	return m
end

local templates: { [Instance]: any } = {}
function EggModels.Clear()
	templates = {}
end

function EggModels.Build(kind: string): Model
	if kind ~= "Rainbow" then
		kind = "Scaled"
	end
	local asset = EggModels.Find(kind)
	if asset then
		local t = templates[asset]
		if t == nil then
			local ok, res = pcall(meshEgg, kind, asset)
			if not ok then
				warn("[EggModels] could not use '" .. tostring(asset.Name) .. "' (block egg kept): " .. tostring(res))
			end
			t = if ok then res else false
			templates[asset] = t
		end
		if t then
			return t:Clone()
		end
	end
	return if kind == "Rainbow" then buildRainbow() else buildScaled()
end

----------------------------------------------------------------------------
-- nests
----------------------------------------------------------------------------
function EggModels.BuildNest(kind: string): Model
	local m = newModel("Nest", kind)
	local NH = EggModels.NEST_H
	if kind == "Rainbow" then
		-- cloud puffs round a gold dish
		part(m, "Dish", V3(3.4, NH, 2.2), CN(0, NH / 2, 0), GOLD)
		part(m, "Dish", V3(2.2, NH, 3.4), CN(0, NH / 2, 0), GOLD)
		for k = 0, 7 do
			local th = (k + 0.5) / 8 * TAU
			local s = if k % 2 == 0 then 1.25 else 1.0
			part(m, "Cloud", V3(s * 1.15, s * 0.8, s), ANG(0, -th, 0) * CN(0, s * 0.4, -2.1), if k % 2 == 0 then hex("ffffff") else hex("e4f0ff"))
		end
		return m
	end
	-- dark stones with six claws curving up round the egg
	part(m, "Dish", V3(3.6, NH, 2.4), CN(0, NH / 2, 0), hex("4a3a2e"))
	part(m, "Dish", V3(2.4, NH, 3.6), CN(0, NH / 2, 0), hex("4a3a2e"))
	for k = 0, 5 do
		local th = (k + 0.5) / 6 * TAU
		local f = ANG(0, -th, 0) * CN(0, 0, -2.15)
		part(m, "Stone", V3(1.5, 0.7, 0.9), f * CN(0, 0.35, 0), if k % 2 == 0 then hex("6b5647") else hex("5a483b"))
		local c = f * CN(0, 0.75, -0.2) * ANG(-0.5, 0, 0)
		part(m, "Claw", V3(0.6, 0.9, 0.55), c * CN(0, 0.15, 0), hex("2b2a33"))
		part(m, "Claw", V3(0.44, 0.75, 0.42), c * CN(0, 0.55, 0) * ANG(0.75, 0, 0) * CN(0, 0.3, 0), hex("45434f"))
		part(m, "Claw", V3(0.26, 0.5, 0.26), c * CN(0, 0.55, 0) * ANG(0.75, 0, 0) * CN(0, 0.65, 0) * ANG(0.45, 0, 0) * CN(0, 0.2, 0), BONE_HI)
	end
	return m
end

return EggModels
