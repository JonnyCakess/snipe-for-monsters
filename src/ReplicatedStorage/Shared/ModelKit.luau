-- ModelKit: voxel blaster Tool and voxel training dummy models, built from studded blocks (no asset ids).
--   ModelKit.BuildBlaster(gunIndex) -> Tool "Blaster" (Handle + welded parts, Attachment "Muzzle" in Handle)
--   ModelKit.BuildDummy(dummyIndex) -> Model (PrimaryPart "Base", pivot at ground centre, faces +Z,
--                                     Attachment "Target" in "Torso"). The "+N PER SHOT" sign is NOT part
--                                     of the dummy (the world builds it).
-- 3D MESHES (v12): both ask Shared/GearMeshes for an imported mesh first (ReplicatedStorage.GunMeshes / DummyMeshes);
-- without one they return VoxelBlaster / VoxelDummy, the block models below.
-- Look: Snipe-For-Animals gun shop renders (chunky two-tone rifles, square scopes, open-frame stocks, glowing
-- details on high tiers) and the training-ring dummies (blocky figure with X eyes and a themed outfit on a
-- small studded pedestal with red arrows).

local CollectionService = game:GetService("CollectionService")
local Config = require(script.Parent:WaitForChild("Config"))

local ModelKit = {}

local Gear: any = nil -- nil = not tried, false = unavailable
local function getGear(): any
	if Gear == nil then
		local ok, res = pcall(function()
			return require(script.Parent:FindFirstChild("GearMeshes"))
		end)
		Gear = if ok and type(res) == "table" then res else false
	end
	return Gear
end

local function clampIndex(i: any, list: any): number
	return math.clamp(math.floor(tonumber(i) or 1), 1, math.max(if type(list) == "table" then #list else 1, 1))
end

function ModelKit.BuildBlaster(gunIndex: number): Tool
	local gear = getGear()
	return gear and gear.BuildGun(clampIndex(gunIndex, Config.Guns), ModelKit.VoxelBlaster) or ModelKit.VoxelBlaster(gunIndex)
end

function ModelKit.BuildDummy(dummyIndex: number): Model
	local gear = getGear()
	return gear and gear.BuildDummy(clampIndex(dummyIndex, Config.Dummies), ModelKit.VoxelDummy) or ModelKit.VoxelDummy(dummyIndex)
end

local WHITE = Color3.fromHex("f2f4f8")
local DARK = Color3.fromHex("2a2e38")
local MID = Color3.fromHex("4a5060")
local BLACK = Color3.fromHex("111111")
local WOOD = Color3.fromHex("8a5a32")
local DARK_WOOD = Color3.fromHex("5e3b1f")
local CREAM = Color3.fromHex("e9dfc4")
local SPARKLE_TEX = "rbxasset://textures/particles/sparkles_main.dds"

local DEFAULT_GUN_COLORS = { "3aa0ff", "33dd66", "ffc21a", "ff66cc", "66ffee", "7a3cff", "00ff9c" }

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

local function toMaterial(v: any, fallback: Enum.Material): Enum.Material
	if typeof(v) == "EnumItem" then
		return v :: any
	elseif type(v) == "string" then
		local ok, m = pcall(function()
			return (Enum.Material :: any)[v]
		end)
		if ok and m then
			return m
		end
	end
	return fallback
end

local function rarityColor(i: any, fallback: Color3): Color3
	local list = Config.Rarities
	local r = type(list) == "table" and list[tonumber(i) or 0] or nil
	return toColor(type(r) == "table" and r.color or nil, fallback)
end

local function shade(c: Color3, f: number): Color3
	if f > 0 then
		return c:Lerp(Color3.new(1, 1, 1), math.min(0.9, 0.3 * f))
	elseif f < 0 then
		return c:Lerp(Color3.new(0, 0, 0), math.min(0.9, 0.28 * -f))
	end
	return c
end

-- LEGO look (v8 dummies, v14 blasters too): Plastic + Studs on ALL six faces, like the monsters. Roblox draws surface
-- studs only on Plastic, so Metal / Wood / SmoothPlastic parts become Plastic (metals keep a sheen); Neon stays Neon.
local SHINY = { [Enum.Material.Metal] = 0.12, [Enum.Material.Foil] = 0.12, [Enum.Material.DiamondPlate] = 0.12 }
local function legoAll(p: BasePart, material: Enum.Material?)
	local S = Enum.SurfaceType.Studs
	p.Material = if material == Enum.Material.Neon then Enum.Material.Neon else Enum.Material.Plastic
	local r = material and SHINY[material]
	if r then
		p.Reflectance = r -- keep a metal / foil sheen on the studded Plastic
	end
	p.TopSurface = S
	p.BottomSurface = S
	p.FrontSurface = S
	p.BackSurface = S
	p.LeftSurface = S
	p.RightSurface = S
end
-- eyes stay smooth so the face reads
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

local function sparkles(name: string, parent: Instance, color: ColorSequence, rate: number, size: number, speed: NumberRange?): ParticleEmitter
	local pe = Instance.new("ParticleEmitter")
	pe.Name = name
	pe.Texture = SPARKLE_TEX
	pe.Color = color
	pe.LightEmission = 1
	pe.Rate = rate
	pe.Lifetime = NumberRange.new(0.5, 1)
	pe.Speed = speed or NumberRange.new(0.5, 1.5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0, 1)
	pe.Parent = parent
	return pe
end

local function pointLight(parent: Instance, color: Color3, range: number, brightness: number)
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

------------------------------------------------------------------------
-- Blaster
------------------------------------------------------------------------
-- v14: studded Plastic on every face (legoAll), glow parts are Neon.
-- Handle space: barrel points along -Z, +Y is up. Tool.Grip puts the pistol grip in the right hand.
-- Looks escalate with the index: 1 blocky pistol, 2 six-shooter, 3 double-barrel shotgun, 4 lever carbine,
-- 5 carbine, 6+ long voxel sniper rifles (square scope when Config.Guns[g].scope), with neon stripes, fins,
-- energy cells, floating cubes and a signature muzzle on the top tiers (21 = rainbow-cycling accents).
function ModelKit.VoxelBlaster(gunIndex: number): Tool
	local guns = type(Config.Guns) == "table" and Config.Guns or {}
	local nGuns = math.max(#guns, 1)
	local g = math.clamp(math.floor(tonumber(gunIndex) or 1), 1, math.max(nGuns, 1))
	local gun = guns[g]
	if type(gun) ~= "table" then
		gun = {}
	end
	-- visual tier on the 1..21 scale (works if the data has fewer/more guns)
	local tier = if nGuns >= 2 then math.clamp(math.floor(1 + (g - 1) * 20 / math.max(nGuns - 1, 1) + 0.5), 1, 21) else 1
	if nGuns >= 15 then
		tier = math.clamp(g, 1, 21)
	end
	local col = toColor(gun.color, Color3.fromHex(DEFAULT_GUN_COLORS[(g - 1) % #DEFAULT_GUN_COLORS + 1]))
	local rcol = rarityColor(gun.rarity, col:Lerp(Color3.new(1, 1, 1), 0.4))
	local hasScope: boolean
	if type(gun.scope) == "boolean" then
		hasScope = gun.scope
	else
		hasScope = tier >= 6
	end
	-- two-tone chunky body (gun shop: tan + black, blue + white, white + grey)
	local _, cs, cv = col:ToHSV()
	local bodyCol = col
	local sec = if tier % 2 == 0 or cv > 0.9 and cs < 0.25 then DARK else CREAM
	if cv < 0.35 then
		sec = col:Lerp(Color3.new(1, 1, 1), 0.55)
	end
	local accent = col:Lerp(Color3.new(1, 1, 1), 0.35)
	local glowCol = if tier >= 12 then rcol:Lerp(col, 0.4) else accent

	local tool = Instance.new("Tool")
	tool.Name = "Blaster"
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool.ToolTip = tostring(gun.name or "Blaster")
	tool:SetAttribute("GunIndex", g)

	local count = 0
	local glowParts = {}

	local function setup(p: BasePart, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		legoAll(p, material)
		p.Anchored = false
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = math.max(size.X, size.Y, size.Z) >= 0.5
		count += 1
		if material == Enum.Material.Neon then
			table.insert(glowParts, p)
		end
	end

	-- class dimensions
	local cls = if tier == 1 then "pistol" elseif tier == 2 then "revolver" elseif tier == 3 then "shotgun" elseif tier <= 5 then "carbine" else "rifle"
	local recv: Vector3
	if cls == "pistol" then
		recv = Vector3.new(0.55, 0.8, 1.8)
	elseif cls == "revolver" then
		recv = Vector3.new(0.55, 0.8, 1.9)
	elseif cls == "shotgun" then
		recv = Vector3.new(0.75, 0.9, 2.4)
	elseif cls == "carbine" then
		recv = Vector3.new(0.7, 0.95, 2.6)
	else
		recv = Vector3.new(0.85, 1.1, 3.0 + math.min(tier - 6, 10) * 0.05)
	end
	local front = -recv.Z / 2
	local back = recv.Z / 2
	local topY = recv.Y / 2

	local handle = Instance.new("Part")
	setup(handle, "Handle", recv, CFrame.new(), bodyCol)
	if tier >= 11 then
		handle.Reflectance = 0.1
	end
	handle.Parent = tool

	local function add(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
		local p = Instance.new("Part")
		setup(p, name, size, cf, color, material)
		local wc = Instance.new("WeldConstraint")
		wc.Part0 = handle
		wc.Part1 = p
		wc.Parent = p
		p.Parent = tool
		return p
	end
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(x, y, z)
	end
	local woodStock = cls == "revolver" or cls == "shotgun" or tier == 4
	local stockCol = if woodStock then WOOD else sec
	local stockMat = if woodStock then Enum.Material.Wood else Enum.Material.SmoothPlastic

	-- receiver detailing: top rail in the second tone, side panel pixels, glowing stripe on higher tiers
	add("TopRail", Vector3.new(recv.X * 0.7, 0.18, recv.Z * 0.85), at(0, topY + 0.09, -0.05), sec)
	if cls == "rifle" or cls == "carbine" then
		add("LowerReceiver", Vector3.new(recv.X + 0.04, 0.32, recv.Z * 0.55), at(0, -recv.Y / 2 + 0.12, front + recv.Z * 0.3), sec)
		add("EjectionPort", Vector3.new(recv.X + 0.06, 0.22, 0.6), at(0, 0.15, back - 0.9), DARK)
	end
	for _, sx in ipairs({ -1, 1 }) do
		if tier >= 6 then
			add("Stripe", Vector3.new(0.06, 0.16, recv.Z * 0.6), at(sx * (recv.X / 2 + 0.02), -0.05, front + recv.Z * 0.35), glowCol, Enum.Material.Neon)
		else
			add("SidePanel", Vector3.new(0.06, 0.3, recv.Z * 0.35), at(sx * (recv.X / 2 + 0.02), -0.05, front + recv.Z * 0.3), shade(bodyCol, -0.8))
		end
	end

	-- barrel(s): square voxel barrel, handguard around its back half, chunky muzzle block
	local bl: number
	local bd: number
	local by: number = 0.12
	if cls == "pistol" then
		bl, bd = 0.7, 0.36
	elseif cls == "revolver" then
		bl, bd = 1.3, 0.32
	elseif cls == "shotgun" then
		bl, bd = 2.2, 0.36
	elseif cls == "carbine" then
		bl, bd = if tier == 4 then 2.3 else 2.0, 0.32
	else
		bl, bd = 2.2 + (tier - 6) * 0.13, 0.34
	end
	local tipZ = front - bl
	local muzzleY = by
	if cls == "shotgun" then
		for _, sx in ipairs({ -1, 1 }) do
			add("Barrel", Vector3.new(bd, bd, bl), at(sx * 0.19, by + 0.1, front - bl / 2 + 0.05), DARK, Enum.Material.Metal)
		end
		add("MuzzleBand", Vector3.new(0.78, 0.48, 0.18), at(0, by + 0.1, tipZ + 0.15), MID, Enum.Material.Metal)
		muzzleY = by + 0.1
		add("Pump", Vector3.new(0.66, 0.4, 1.0), at(0, by - 0.3, front - 1.0), WOOD, Enum.Material.Wood)
	else
		add("Barrel", Vector3.new(bd, bd, bl), at(0, by, front - bl / 2 + 0.05), DARK, Enum.Material.Metal)
		local mz = if tier >= 8 then 0.5 else 0.3
		add("MuzzleBlock", Vector3.new(bd + 0.2, bd + 0.2, mz), at(0, by, tipZ + mz / 2), if tier >= 8 then MID else DARK, Enum.Material.Metal)
		if tier >= 6 then
			add("MuzzleRing", Vector3.new(bd + 0.24, bd + 0.24, 0.1), at(0, by, tipZ + mz + 0.05), glowCol, Enum.Material.Neon)
		end
		tipZ -= 0.02
	end
	if cls == "rifle" or cls == "carbine" then
		local hl = bl * (if cls == "rifle" then 0.5 else 0.45)
		add("Handguard", Vector3.new(bd + 0.34, bd + 0.3, hl), at(0, by - 0.02, front - hl / 2 + 0.02), bodyCol)
		add("HandguardRail", Vector3.new(bd + 0.1, 0.12, hl * 0.9), at(0, by + (bd + 0.3) / 2 + 0.05, front - hl / 2), sec)
		if tier >= 9 then
			for _, sx in ipairs({ -1, 1 }) do
				add("Vent", Vector3.new(0.05, 0.14, hl * 0.6), at(sx * ((bd + 0.34) / 2 + 0.02), by, front - hl / 2), shade(bodyCol, -1))
			end
		end
	end

	if cls == "revolver" then
		add("Drum", Vector3.new(0.72, 0.72, 0.7), at(0, 0.02, front + 0.45), MID, Enum.Material.Metal)
		add("DrumBand", Vector3.new(0.78, 0.3, 0.5), at(0, 0.02, front + 0.45), DARK, Enum.Material.Metal)
		add("Hammer", Vector3.new(0.16, 0.3, 0.3), at(0, topY + 0.12, back - 0.15) * CFrame.Angles(rad(-25), 0, 0), DARK)
		add("Sight", Vector3.new(0.1, 0.2, 0.14), at(0, by + bd / 2 + 0.08, tipZ + 0.2), accent)
	elseif cls == "pistol" then
		add("Slide", Vector3.new(recv.X + 0.04, 0.3, recv.Z * 0.9), at(0, topY - 0.05, -0.05), sec)
		add("Sight", Vector3.new(0.12, 0.16, 0.14), at(0, topY + 0.18, front + 0.15), accent)
	end

	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = Vector3.new(0, muzzleY, tipZ - 0.1)
	muzzle.Parent = handle

	-- grip / trigger / magazine / stock per class
	local gripPos: Vector3
	if cls == "pistol" or cls == "revolver" then
		gripPos = Vector3.new(0, -0.72, back - 0.35)
		add("Grip", Vector3.new(0.48, 1.0, 0.56), CFrame.new(gripPos) * CFrame.Angles(rad(-14), 0, 0), if cls == "revolver" then WOOD else DARK,
			if cls == "revolver" then Enum.Material.Wood else Enum.Material.SmoothPlastic)
		add("TriggerGuard", Vector3.new(0.1, 0.12, 0.5), at(0, -0.62, back - 0.95), DARK)
		add("Trigger", Vector3.new(0.08, 0.25, 0.1), at(0, -0.48, back - 0.85), BLACK)
	else
		gripPos = Vector3.new(0, -0.9, back - 0.9)
		add("Grip", Vector3.new(0.5, 1.05, 0.56), CFrame.new(gripPos) * CFrame.Angles(rad(-15), 0, 0), DARK)
		add("TriggerGuard", Vector3.new(0.1, 0.12, 0.6), at(0, -0.72, back - 1.5), DARK)
		add("Trigger", Vector3.new(0.1, 0.3, 0.12), at(0, -0.62, back - 1.4), BLACK)
		-- open-frame stock: top bar + lower bar + butt plate (Longhorn / Glacier style)
		local sl = if cls == "shotgun" then 1.5 elseif cls == "carbine" then 1.35 else 1.6
		if woodStock then
			add("Stock", Vector3.new(0.6, 0.8, sl), at(0, -0.15, back + sl / 2 - 0.05) * CFrame.Angles(rad(6), 0, 0), stockCol, stockMat)
		else
			add("StockTop", Vector3.new(0.56, 0.4, sl), at(0, 0.18, back + sl / 2 - 0.05), stockCol, stockMat)
			add("StockLow", Vector3.new(0.56, 0.3, sl * 0.8), at(0, -0.55, back + sl * 0.55), stockCol, stockMat)
			add("StockStrut", Vector3.new(0.5, 0.5, 0.25), at(0, -0.2, back + 0.15), shade(stockCol, -0.5))
		end
		add("ButtPad", Vector3.new(0.64, 1.15, 0.22), at(0, -0.18, back + sl + 0.05), DARK)
		if cls == "rifle" then
			add("CheekRiser", Vector3.new(0.46, 0.22, sl * 0.55), at(0, 0.48, back + sl * 0.5), bodyCol)
		end
		if tier >= 7 and tier <= 13 then -- folded bipod under the handguard
			for _, sx in ipairs({ -1, 1 }) do
				add("Bipod", Vector3.new(0.12, 0.12, 1.0), at(sx * 0.2, by - bd / 2 - 0.25, front - bl * 0.55), DARK, Enum.Material.Metal)
			end
			add("BipodFoot", Vector3.new(0.55, 0.12, 0.16), at(0, by - bd / 2 - 0.25, front - bl * 0.55 - 0.5), DARK, Enum.Material.Metal)
		end
		if tier == 4 then -- lever loop
			add("Lever", Vector3.new(0.1, 0.12, 0.8), at(0, -1.05, back - 1.3), MID, Enum.Material.Metal)
			add("Lever", Vector3.new(0.1, 0.5, 0.12), at(0, -0.8, back - 1.7), MID, Enum.Material.Metal)
			add("Forend", Vector3.new(0.6, 0.4, 1.2), at(0, by - 0.3, front - 0.55), WOOD, Enum.Material.Wood)
		elseif cls ~= "shotgun" then
			add("Magazine", Vector3.new(0.45, 0.95, 0.62), at(0, -0.82, front + 0.85) * CFrame.Angles(rad(12), 0, 0), sec)
			add("MagBase", Vector3.new(0.5, 0.16, 0.7), at(0, -1.3, front + 0.75) * CFrame.Angles(rad(12), 0, 0), bodyCol)
		end
	end

	-- square voxel scope (only when the data says so)
	if hasScope then
		local sy = topY + 0.62
		local slen = math.clamp(recv.Z * 0.62, 1.3, 2.1)
		for _, mzz in ipairs({ -0.5, 0.35 }) do
			add("ScopeMount", Vector3.new(0.26, 0.34, 0.26), at(0, topY + 0.3, -0.15 + mzz), DARK)
		end
		add("Scope", Vector3.new(0.46, 0.46, slen), at(0, sy, -0.15), DARK, Enum.Material.Metal)
		add("ScopeBand", Vector3.new(0.52, 0.52, 0.2), at(0, sy, -0.15), bodyCol)
		add("ScopeBell", Vector3.new(0.64, 0.64, 0.4), at(0, sy, -0.15 - slen / 2 - 0.12), MID, Enum.Material.Metal)
		add("ScopeLens", Vector3.new(0.48, 0.48, 0.06), at(0, sy, -0.15 - slen / 2 - 0.34), rcol, Enum.Material.Neon)
		add("Eyepiece", Vector3.new(0.52, 0.52, 0.3), at(0, sy, -0.15 + slen / 2 + 0.12), MID, Enum.Material.Metal)
		add("ScopeKnob", Vector3.new(0.2, 0.2, 0.2), at(0.3, sy, -0.15), sec)
	elseif cls ~= "pistol" and cls ~= "revolver" then
		add("IronSight", Vector3.new(0.12, 0.25, 0.14), at(0, by + bd / 2 + 0.12, tipZ + 0.35), accent)
		add("RearSight", Vector3.new(0.3, 0.2, 0.14), at(0, topY + 0.25, back - 0.3), DARK)
	end

	------------------------------------------------------------------
	-- tier flair
	------------------------------------------------------------------
	if tier >= 10 then -- stepped stock fins
		for _, sx in ipairs({ -1, 1 }) do
			add("Fin", Vector3.new(0.12, 0.45, 0.8), at(sx * 0.34, 0.25, back + 0.9), col)
			add("Fin", Vector3.new(0.12, 0.3, 0.5), at(sx * 0.34, 0.55, back + 1.05), accent)
		end
	end
	if tier >= 12 then
		pointLight(handle, glowCol, 6, 1.5)
		for _, sx in ipairs({ -1, 1 }) do
			add("EnergyCell", Vector3.new(0.22, 0.3, 0.9), at(sx * (recv.X / 2 + 0.11), -0.28, front + 0.6), glowCol, Enum.Material.Neon)
		end
	end
	if tier >= 14 then
		local pe = sparkles("MuzzleGlow", muzzle, ColorSequence.new(col, rcol), if tier >= 20 then 8 else 3, 0.25)
		pe.Lifetime = NumberRange.new(0.4, 0.8)
	end
	if tier >= 15 then -- glowing barrel fins
		for _, sx in ipairs({ -1, 1 }) do
			add("BarrelFin", Vector3.new(0.1, 0.36, bl * 0.4), at(sx * (bd / 2 + 0.25), by, front - bl * 0.62), glowCol, Enum.Material.Neon)
		end
	end
	if tier >= 16 then
		add("Core", Vector3.new(0.5, 0.5, 0.5), at(0, 0.1, back - 0.45) * CFrame.Angles(0, rad(45), 0), glowCol, Enum.Material.Neon)
		for _, sx in ipairs({ -1, 1 }) do
			add("StockFin", Vector3.new(0.1, 0.5, 0.7), at(sx * 0.33, -0.85, back + 0.9), col, Enum.Material.Neon)
		end
	end
	if tier >= 18 then -- floating square rings around the barrel + glitch cubes
		for i, f in ipairs({ 0.3, 0.62 }) do
			local s = bd + 0.75 - i * 0.12
			local zc = front - bl * f
			for _, sd in ipairs({ { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } }) do
				local size = if sd[1] == 0 then Vector3.new(s + 0.08, 0.08, 0.08) else Vector3.new(0.08, s - 0.08, 0.08)
				local r = add("OrbitRing", size, at(sd[1] * s / 2, by + sd[2] * s / 2, zc), rcol, Enum.Material.Neon)
				r.Transparency = 0.25
			end
		end
		local bits = {
			{ Vector3.new(0.55, 0.95, front - 0.5), Vector3.new(20, 35, 10) },
			{ Vector3.new(-0.6, 0.6, front - 1.2), Vector3.new(-15, 10, 40) },
			{ Vector3.new(0.5, -0.5, back - 0.2), Vector3.new(30, -20, 15) },
		}
		for _, bit in ipairs(bits) do
			local r = bit[2]
			add("GlitchBit", Vector3.new(0.22, 0.22, 0.22), CFrame.new(bit[1]) * CFrame.Angles(rad(r.X), rad(r.Y), rad(r.Z)), col, Enum.Material.Neon)
		end
	end
	if tier == 18 or tier == 19 then -- reaper hook under the muzzle (Void Reaper style)
		add("Hook", Vector3.new(0.18, 0.9, 0.28), at(0, by - 0.6, tipZ + 0.45), MID, Enum.Material.Metal)
		add("Hook", Vector3.new(0.18, 0.26, 0.7), at(0, by - 1.0, tipZ + 0.75), MID, Enum.Material.Metal)
		add("HookEdge", Vector3.new(0.2, 0.12, 0.5), at(0, by - 1.15, tipZ + 0.85), glowCol, Enum.Material.Neon)
	elseif tier == 20 then -- spiked eclipse ring around the barrel
		local zc = front - bl * 0.8
		for k = 0, 5 do
			local a = k * math.pi / 3
			add("EclipseSpike", Vector3.new(0.2, 0.2, 0.32), at(math.cos(a) * 0.55, by + math.sin(a) * 0.55, zc) * CFrame.Angles(0, 0, a + rad(45)), accent)
		end
	elseif tier >= 21 then -- saucer dish at the muzzle (Abductor style)
		add("Saucer", Vector3.new(1.4, 0.18, 0.5), at(0, by, tipZ + 0.6), col)
		add("Saucer", Vector3.new(0.9, 0.18, 0.5), at(0, by + 0.18, tipZ + 0.6), accent)
		add("SaucerDome", Vector3.new(0.45, 0.25, 0.4), at(0, by + 0.38, tipZ + 0.6), rcol, Enum.Material.Neon)
	end
	if tier >= 20 then -- big square halo at the muzzle + energy trail
		local halo = add("MuzzleHalo", Vector3.new(1.4, 1.4, 0.06), at(0, by, tipZ + 0.2) * CFrame.Angles(0, 0, rad(45)), accent, Enum.Material.Neon)
		halo.Transparency = 0.55
		halo.CastShadow = false
		local trail = sparkles("EnergyTrail", handle, if tier >= 21 then RAINBOW_SEQ else ColorSequence.new(col, rcol), 6, 0.3, NumberRange.new(0.2, 0.6))
		trail.Lifetime = NumberRange.new(0.6, 1.2)
	end
	if tier >= 21 then
		for i, p in ipairs(glowParts) do
			p:SetAttribute("HueOffset", (i * 0.13) % 1)
			CollectionService:AddTag(p, "Rainbow")
		end
	end

	tool:SetAttribute("PartCount", count)
	-- hand holds the pistol grip; barrel (-Z) points forward
	tool.Grip = CFrame.new(gripPos.X, gripPos.Y + 0.15, gripPos.Z)

	return tool
end

------------------------------------------------------------------------
-- Training dummy (faces +Z, pivot at ground centre, PrimaryPart "Base")
------------------------------------------------------------------------
-- Themes by name keyword first, otherwise by index (the research's dummy order).
local THEME_KEYS = {
	{ "straw", "straw" }, { "stone", "stone" }, { "rock", "stone" }, { "cactus", "cactus" },
	{ "knight", "knight" }, { "pirate", "pirate" }, { "candy", "candy" }, { "sweet", "candy" },
	{ "gold", "gold" }, { "ice", "ice" }, { "frost", "ice" }, { "snow", "ice" }, { "coral", "coral" },
	{ "electric", "electric" }, { "thunder", "electric" }, { "storm", "electric" }, { "volt", "electric" }, { "zap", "electric" },
	{ "tiki", "tiki" }, { "obsidian", "obsidian" }, { "pumpkin", "pumpkin" },
	{ "fire", "fire" }, { "flame", "fire" }, { "lava", "fire" }, { "magma", "fire" }, { "inferno", "fire" },
	{ "samurai", "samurai" }, { "ninja", "samurai" }, { "robot", "robot" }, { "mech", "robot" }, { "cyber", "robot" },
	{ "crystal", "crystal" }, { "diamond", "crystal" }, { "gem", "crystal" },
	{ "toxic", "toxic" }, { "slime", "toxic" }, { "acid", "toxic" },
	{ "space", "space" }, { "astro", "space" }, { "alien", "space" }, { "dragon", "dragon" },
	{ "galaxy", "galaxy" }, { "cosmic", "galaxy" }, { "void", "galaxy" }, { "nova", "galaxy" },
	{ "star", "galaxy" }, { "nebula", "galaxy" },
}
local THEME_BY_INDEX = {
	"wood", "straw", "stone", "cactus", "knight", "pirate", "gold", "candy", "ice", "coral", "electric",
	"tiki", "obsidian", "pumpkin", "fire", "samurai", "robot", "crystal", "toxic", "space", "dragon", "galaxy",
}

function ModelKit.DummyTheme(dummyIndex: number): string
	local list = type(Config.Dummies) == "table" and Config.Dummies or {}
	local d = math.max(1, math.floor(tonumber(dummyIndex) or 1))
	local dum = list[d]
	local nm = string.lower(tostring(type(dum) == "table" and dum.name or ""))
	if nm:find("wood", 1, true) then
		return "wood"
	end
	for _, kv in ipairs(THEME_KEYS) do
		if nm:find(kv[1], 1, true) then
			return kv[2]
		end
	end
	return THEME_BY_INDEX[d] or "galaxy"
end

function ModelKit.VoxelDummy(dummyIndex: number): Model
	local list = type(Config.Dummies) == "table" and Config.Dummies or {}
	local d = math.clamp(math.floor(tonumber(dummyIndex) or 1), 1, math.max(#list, 1))
	local dum = list[d]
	if type(dum) ~= "table" then
		dum = {}
	end
	local dname = tostring(dum.name or "Wood")
	local dcol = toColor(dum.color, Color3.fromHex("9b6a3c"))
	local dmat = toMaterial(dum.material, Enum.Material.SmoothPlastic)
	-- keep the figure a readable studded voxel: glowing / force-field materials become accents only
	local glowBody = dmat == Enum.Material.Neon or dmat == Enum.Material.ForceField
	if glowBody then
		dmat = Enum.Material.SmoothPlastic
	end
	local theme = ModelKit.DummyTheme(d)
	local red = Color3.fromHex("ff3b3b")
	local white = Color3.fromHex("ffffff")
	local gold = Color3.fromHex("ffcc2e")

	local model = Instance.new("Model")
	model.Name = dname .. " Dummy"
	model:SetAttribute("DummyIndex", d)
	model:SetAttribute("Theme", theme)

	local count = 0
	local function add(kind: string, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): BasePart
		local p: BasePart
		if kind == "Wedge" then
			p = Instance.new("WedgePart")
		else
			local q = Instance.new("Part")
			if kind == "Cylinder" then
				q.Shape = Enum.PartType.Cylinder
			end
			p = q
		end
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		legoAll(p, material) -- v8: Plastic (Neon stays Neon) + Studs on all six faces
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = math.max(size.X, size.Y, size.Z) >= 0.5
		p.Parent = model
		count += 1
		return p
	end
	local function blk(name: string, size: Vector3, x: number, y: number, z: number, color: Color3, material: Enum.Material?): BasePart
		return add("Block", name, size, CFrame.new(x, y, z), color, material)
	end
	local function glow(p: BasePart): BasePart
		p.Material = Enum.Material.Neon
		p.CastShadow = false
		return p
	end

	local bodyCol = dcol
	local dark = shade(dcol, -0.9)
	local lightC = shade(dcol, 0.7)

	-- pedestal: wide dark plate + raised top in the dummy colour + red arrows on the front (+Z)
	local base = blk("Base", Vector3.new(5, 0.6, 5), 0, 0.3, 0, shade(dcol, -1.4), dmat)
	blk("PedestalTop", Vector3.new(4.2, 0.5, 4.2), 0, 0.85, 0, shade(dcol, -0.4), dmat)
	for _, sx in ipairs({ -1, 1 }) do
		add("Block", "Arrow", Vector3.new(0.7, 0.16, 0.08), CFrame.new(sx * 0.22, 0.38, 2.52) * CFrame.Angles(0, 0, sx * rad(35)), red)
		add("Block", "Arrow", Vector3.new(0.7, 0.16, 0.08), CFrame.new(sx * 0.22, 0.85, 2.13) * CFrame.Angles(0, 0, sx * rad(35)), red)
	end

	-- legs / lower body (stubby voxel trousers), torso, belt, shoulders
	for _, sx in ipairs({ -1, 1 }) do
		blk("Leg", Vector3.new(0.9, 1.6, 1.0), sx * 0.55, 1.9, 0, shade(bodyCol, -0.4), dmat)
	end
	local torso = blk("Torso", Vector3.new(2.8, 2.6, 1.6), 0, 4.0, 0, bodyCol, dmat)
	blk("TorsoTop", Vector3.new(2.4, 0.3, 1.3), 0, 5.4, 0, lightC, dmat)
	blk("Belt", Vector3.new(2.9, 0.4, 1.7), 0, 2.9, 0, dark, dmat)
	-- arms out to the sides, slightly down (classic dummy pose)
	for _, sx in ipairs({ -1, 1 }) do
		blk("Shoulder", Vector3.new(0.9, 0.9, 1.1), sx * 1.75, 4.9, 0, shade(bodyCol, -0.25), dmat)
		blk("Arm", Vector3.new(0.8, 1.5, 0.9), sx * 1.9, 3.95, 0, shade(bodyCol, -0.5), dmat)
		blk("Hand", Vector3.new(0.85, 0.5, 0.95), sx * 1.9, 3.0, 0, lightC, dmat)
	end
	-- head cube with stitched X eyes and a stitch mouth on +Z
	local headY = 6.55
	blk("Neck", Vector3.new(0.8, 0.4, 0.8), 0, 5.5, 0, dark, dmat)
	local head = blk("Head", Vector3.new(2.1, 2.0, 2.0), 0, headY, 0, shade(bodyCol, 0.15), dmat)
	blk("HeadTop", Vector3.new(1.7, 0.2, 1.6), 0, headY + 1.1, 0, lightC, dmat)
	local _, _, hv = head.Color:ToHSV()
	local eyeCol = if hv < 0.45 then white else BLACK
	if theme ~= "pumpkin" and theme ~= "tiki" and theme ~= "robot" then
		for _, sx in ipairs({ -1, 1 }) do
			for _, a in ipairs({ 45, -45 }) do
				smoothFace(add("Block", "EyeX", Vector3.new(0.62, 0.15, 0.1), CFrame.new(sx * 0.48, headY + 0.25, 1.04) * CFrame.Angles(0, 0, rad(a)), eyeCol))
			end
		end
		blk("Mouth", Vector3.new(0.8, 0.12, 0.1), 0, headY - 0.45, 1.04, eyeCol)
		for _, sx in ipairs({ -1, 0, 1 }) do
			blk("Stitch", Vector3.new(0.08, 0.3, 0.1), sx * 0.28, headY - 0.45, 1.05, eyeCol)
		end
	end
	-- chest stitching (a straw-dummy patch), the shot target
	blk("Patch", Vector3.new(1.0, 1.0, 0.1), -0.5, 4.3, 0.83, shade(bodyCol, -0.6), dmat)
	local target = Instance.new("Attachment")
	target.Name = "Target"
	target.Position = Vector3.new(0, 0, 0.85)
	target.Parent = torso

	------------------------------------------------------------------
	-- themed outfits (voxel blocks)
	------------------------------------------------------------------
	local top = headY + 1.0
	if theme == "wood" then
		for _, y in ipairs({ 3.5, 4.6 }) do
			blk("Grain", Vector3.new(2.84, 0.1, 1.64), 0, y, 0, shade(bodyCol, -0.6), dmat)
		end
	elseif theme == "straw" then
		local straw = Color3.fromHex("e8c46a")
		blk("HatBrim", Vector3.new(3.0, 0.2, 3.0), 0, top + 0.15, 0, straw, Enum.Material.Fabric)
		blk("HatTop", Vector3.new(1.6, 0.8, 1.6), 0, top + 0.6, 0, straw, Enum.Material.Fabric)
		blk("HatBand", Vector3.new(1.66, 0.22, 1.66), 0, top + 0.35, 0, red, Enum.Material.Fabric)
		for _, sx in ipairs({ -1, 1 }) do
			blk("Tuft", Vector3.new(0.4, 0.5, 0.4), sx * 1.9, 2.55, 0.1, shade(straw, 0.3))
		end
	elseif theme == "stone" then
		local rock = Color3.fromHex("7d858f")
		for _, sx in ipairs({ -1, 1 }) do
			blk("Rock", Vector3.new(1.1, 0.8, 1.2), sx * 1.75, 5.55, 0, rock, Enum.Material.Slate)
		end
		blk("Rock", Vector3.new(0.9, 0.6, 0.8), 1.6, 1.4, 1.3, shade(rock, 0.4), Enum.Material.Slate)
	elseif theme == "cactus" then
		local green = Color3.fromHex("3fa34d")
		for _, sx in ipairs({ -1, 1 }) do
			blk("CactusArm", Vector3.new(0.6, 1.4, 0.6), sx * 2.6, 5.3, 0, green, Enum.Material.Grass)
			blk("CactusArm", Vector3.new(0.9, 0.6, 0.6), sx * 2.35, 4.7, 0, green, Enum.Material.Grass)
		end
		blk("Flower", Vector3.new(0.6, 0.4, 0.6), 0, top + 0.2, 0, Color3.fromHex("ff6fb5"))
		blk("FlowerCore", Vector3.new(0.3, 0.2, 0.3), 0, top + 0.45, 0, gold)
	elseif theme == "knight" then
		local steel = shade(dcol, 0.3)
		blk("Helmet", Vector3.new(2.3, 0.6, 2.2), 0, top + 0.05, 0, steel, Enum.Material.Metal)
		for _, sx in ipairs({ -1, 1 }) do
			blk("HelmetSide", Vector3.new(0.2, 1.6, 2.2), sx * 1.15, headY + 0.15, 0, steel, Enum.Material.Metal)
			blk("Pauldron", Vector3.new(1.1, 0.5, 1.3), sx * 1.75, 5.45, 0, steel, Enum.Material.Metal)
		end
		blk("Plume", Vector3.new(0.35, 0.7, 1.2), 0, top + 0.7, -0.1, red, Enum.Material.Fabric)
		blk("Plume", Vector3.new(0.35, 0.5, 0.7), 0, top + 1.2, 0.2, red, Enum.Material.Fabric)
		blk("Trim", Vector3.new(2.9, 0.25, 1.7), 0, 5.1, 0, gold)
		blk("Shield", Vector3.new(1.5, 1.8, 0.25), -2.0, 3.9, 0.65, shade(dcol, -0.5))
		blk("ShieldRim", Vector3.new(1.6, 0.2, 0.3), -2.0, 4.75, 0.65, gold)
		blk("Cross", Vector3.new(0.3, 1.2, 0.1), -2.0, 3.9, 0.82, red)
		blk("Cross", Vector3.new(0.9, 0.3, 0.1), -2.0, 4.1, 0.82, red)
	elseif theme == "pirate" then
		blk("HatBrim", Vector3.new(2.9, 0.22, 2.4), 0, top + 0.12, 0, BLACK, Enum.Material.Fabric)
		blk("HatTop", Vector3.new(1.9, 0.8, 1.6), 0, top + 0.6, 0, BLACK, Enum.Material.Fabric)
		for _, sx in ipairs({ -1, 1 }) do
			blk("HatCorner", Vector3.new(0.5, 0.5, 0.5), sx * 1.25, top + 0.4, 0, BLACK, Enum.Material.Fabric)
		end
		blk("Skull", Vector3.new(0.45, 0.45, 0.1), 0, top + 0.6, 0.82, white)
		blk("Sash", Vector3.new(2.9, 0.5, 1.7), 0, 2.95, 0, red, Enum.Material.Fabric)
		blk("Hook", Vector3.new(0.2, 0.5, 0.2), 1.9, 2.55, 0, Color3.fromHex("c9d0d8"), Enum.Material.Metal)
	elseif theme == "gold" then
		blk("CrownBand", Vector3.new(1.8, 0.5, 1.8), 0, top + 0.25, 0, gold, Enum.Material.Foil)
		for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
			blk("CrownProng", Vector3.new(0.4, 0.45, 0.4), q[1] * 0.7, top + 0.72, q[2] * 0.7, gold, Enum.Material.Foil)
		end
		local gem = glow(blk("Gem", Vector3.new(0.4, 0.35, 0.12), 0, top + 0.25, 0.92, Color3.fromHex("ff2f4f")))
		pointLight(gem, gold, 8, 1)
	elseif theme == "candy" then
		blk("LollipopStick", Vector3.new(0.18, 1.4, 0.18), 0, top + 0.7, 0, white)
		blk("Lollipop", Vector3.new(1.6, 1.6, 0.3), 0, top + 2.0, 0, Color3.fromHex("ff6fb5"))
		blk("LollipopSwirl", Vector3.new(0.8, 0.8, 0.34), 0, top + 2.0, 0, white)
		for _, sx in ipairs({ -1, 1 }) do
			for _, y in ipairs({ 1.5, 2.3 }) do
				blk("CandyStripe", Vector3.new(0.96, 0.25, 1.06), sx * 0.55, y, 0, red)
			end
		end
	elseif theme == "ice" or theme == "obsidian" or theme == "crystal" then
		local shardCol = if theme == "ice" then Color3.fromHex("bfeaff") elseif theme == "obsidian" then Color3.fromHex("1d1528") else dcol:Lerp(white, 0.3)
		local shardMat = if theme == "obsidian" then Enum.Material.Glass elseif theme == "crystal" then Enum.Material.Neon else Enum.Material.Ice
		local shards = { { -1.75, 5.5, 0, 1.4 }, { 1.75, 5.4, 0, 1.1 }, { 0.3, top + 0.5, 0, 1.0 }, { -1.7, 1.6, 1.3, 1.2 } }
		local n = if theme == "crystal" then 4 else 3
		for i = 1, n do
			local sd = shards[i]
			local p = add("Block", "Shard", Vector3.new(0.5, sd[4], 0.5), CFrame.new(sd[1], sd[2] + sd[4] / 2, sd[3]) * CFrame.Angles(0, rad(45), 0), shardCol, shardMat)
			add("Block", "ShardTip", Vector3.new(0.3, sd[4] * 0.5, 0.3), CFrame.new(sd[1], sd[2] + sd[4] * 1.2, sd[3]) * CFrame.Angles(0, rad(45), 0), shade(shardCol, 0.5), shardMat)
			if theme == "ice" then
				p.Transparency = 0.15
			end
		end
		if theme == "obsidian" then
			for _, sx in ipairs({ -1, 1 }) do
				glow(blk("Vein", Vector3.new(0.14, 1.6, 0.06), sx * 0.95, 4.0, 0.82, Color3.fromHex("b04bff")))
			end
		else
			sparkles("Sparkle", torso, ColorSequence.new(white, shardCol), 3, 0.35)
		end
	elseif theme == "coral" then
		local pink = Color3.fromHex("ff7fae")
		blk("Coral", Vector3.new(0.4, 1.2, 0.4), 0, top + 0.6, 0, pink, Enum.Material.Sand)
		blk("Coral", Vector3.new(0.4, 0.8, 0.4), -0.55, top + 0.75, 0, pink, Enum.Material.Sand)
		blk("Coral", Vector3.new(0.6, 0.35, 0.4), -0.3, top + 0.3, 0, pink, Enum.Material.Sand)
		blk("Coral", Vector3.new(0.4, 1.0, 0.4), 2.3, 5.2, 0, shade(pink, 0.3), Enum.Material.Sand)
	elseif theme == "electric" then
		local yellow = Color3.fromHex("ffe600")
		for _, sx in ipairs({ -1, 1 }) do
			glow(blk("Bolt", Vector3.new(0.25, 0.6, 0.25), sx * 0.55, top + 0.3, 0, yellow))
			glow(blk("Bolt", Vector3.new(0.45, 0.22, 0.25), sx * 0.7, top + 0.6, 0, yellow))
			glow(blk("Bolt", Vector3.new(0.25, 0.6, 0.25), sx * 0.85, top + 0.9, 0, yellow))
		end
		glow(blk("ChestBolt", Vector3.new(0.3, 1.0, 0.1), 0.5, 4.2, 0.84, yellow))
		pointLight(torso, yellow, 10, 1.2)
		sparkles("Sparks", torso, ColorSequence.new(yellow, white), 6, 0.3, NumberRange.new(2, 4))
	elseif theme == "tiki" then
		local woodC = Color3.fromHex("a0703c")
		blk("Mask", Vector3.new(1.9, 2.3, 0.35), 0, headY, 1.15, woodC, Enum.Material.Wood)
		for _, sx in ipairs({ -1, 1 }) do
			glow(blk("MaskEye", Vector3.new(0.45, 0.3, 0.1), sx * 0.45, headY + 0.35, 1.36, Color3.fromHex("ff9a1f")))
		end
		blk("MaskMouth", Vector3.new(1.1, 0.35, 0.1), 0, headY - 0.5, 1.36, DARK_WOOD)
		local leaf = Color3.fromHex("3fbf4f")
		for _, x in ipairs({ -0.6, 0, 0.6 }) do
			blk("Leaf", Vector3.new(0.35, 1.1 - math.abs(x) * 0.5, 0.3), x, top + 0.5, 0.2, leaf, Enum.Material.Grass)
		end
	elseif theme == "pumpkin" then
		local orange = Color3.fromHex("ff8a1f")
		blk("Pumpkin", Vector3.new(2.6, 2.1, 2.4), 0, headY, 0, orange)
		blk("PumpkinRib", Vector3.new(0.4, 2.2, 2.5), 0, headY, 0, shade(orange, -0.4))
		blk("Stem", Vector3.new(0.3, 0.6, 0.3), 0, headY + 1.35, 0, Color3.fromHex("3f7a2a"))
		local fire = Color3.fromHex("ffd23a")
		for _, sx in ipairs({ -1, 1 }) do
			glow(blk("JackEye", Vector3.new(0.45, 0.4, 0.1), sx * 0.6, headY + 0.3, 1.25, fire))
		end
		local mouth = glow(blk("JackMouth", Vector3.new(1.3, 0.3, 0.1), 0, headY - 0.45, 1.25, fire))
		pointLight(mouth, orange, 8, 1)
	elseif theme == "fire" then
		local flames = { { 0, top + 0.4, 0, 0.9, Color3.fromHex("ff7a1a") }, { 0, top + 1.1, 0, 0.5, Color3.fromHex("ffd23a") },
			{ -1.9, 2.95, 0, 0.6, Color3.fromHex("ffb02e") }, { 1.9, 2.95, 0, 0.6, Color3.fromHex("ffb02e") } }
		for _, f in ipairs(flames) do
			glow(blk("Flame", Vector3.new(f[4], f[4], f[4]), f[1], f[2], f[3], f[5]))
		end
		local fire = Instance.new("Fire")
		fire.Size = 4
		fire.Heat = 6
		fire.Color = Color3.fromHex("ff7a1a")
		fire.SecondaryColor = Color3.fromHex("ffd23a")
		fire.Parent = torso
		pointLight(torso, Color3.fromHex("ff7a1a"), 10, 1.2)
	elseif theme == "samurai" then
		blk("Kabuto", Vector3.new(2.3, 0.7, 2.2), 0, top + 0.1, 0, BLACK, Enum.Material.Metal)
		blk("KabutoBrim", Vector3.new(3.0, 0.2, 2.6), 0, top - 0.2, -0.1, BLACK, Enum.Material.Metal)
		for _, sx in ipairs({ -1, 1 }) do
			add("Block", "Crest", Vector3.new(0.18, 1.1, 0.15), CFrame.new(sx * 0.35, top + 0.9, 0.95) * CFrame.Angles(0, 0, rad(-25 * sx)), gold, Enum.Material.Foil)
			blk("ShoulderPlate", Vector3.new(1.2, 0.3, 1.4), sx * 1.8, 5.45, 0, Color3.fromHex("c8262e"))
		end
		blk("Obi", Vector3.new(2.9, 0.4, 1.7), 0, 2.9, 0, Color3.fromHex("c8262e"), Enum.Material.Fabric)
	elseif theme == "robot" then
		blk("AntennaStalk", Vector3.new(0.15, 0.9, 0.15), 0, top + 0.45, 0, DARK)
		glow(blk("AntennaBulb", Vector3.new(0.4, 0.4, 0.4), 0, top + 1.05, 0, red))
		local visor = glow(blk("Visor", Vector3.new(1.7, 0.4, 0.15), 0, headY + 0.2, 1.05, Color3.fromHex("38e8ff")))
		pointLight(visor, Color3.fromHex("38e8ff"), 6, 1)
		blk("Grille", Vector3.new(1.0, 0.3, 0.1), 0, headY - 0.5, 1.04, DARK)
		for _, sx in ipairs({ -1, 1 }) do
			blk("EarBolt", Vector3.new(0.3, 0.5, 0.5), sx * 1.2, headY, 0, MID, Enum.Material.Metal)
		end
	elseif theme == "toxic" then
		local green = Color3.fromHex("7cff3a")
		for _, p in ipairs({ { -0.6, 3.5, 0.82 }, { 0.7, 3.2, 0.82 }, { 0.3, top + 0.15, 0.3 } }) do
			glow(blk("Drip", Vector3.new(0.35, 0.55, 0.15), p[1], p[2], p[3], green))
		end
		pointLight(torso, green, 9, 1)
		local pe = sparkles("Bubbles", torso, ColorSequence.new(green), 4, 0.35, NumberRange.new(0.5, 1.5))
		pe.Acceleration = Vector3.new(0, 2, 0)
	elseif theme == "space" then
		local bowl = blk("Fishbowl", Vector3.new(2.6, 2.5, 2.5), 0, headY + 0.1, 0, Color3.fromHex("cfefff"), Enum.Material.Glass)
		bowl.Transparency = 0.65
		bowl.CastShadow = false
		blk("Collar", Vector3.new(2.4, 0.35, 2.2), 0, 5.55, 0, WHITE)
		blk("AntennaStalk", Vector3.new(0.12, 0.8, 0.12), 0.6, top + 0.7, 0, MID)
		glow(blk("AntennaBulb", Vector3.new(0.35, 0.35, 0.35), 0.6, top + 1.2, 0, Color3.fromHex("38ff9c")))
	elseif theme == "dragon" then
		local horn = Color3.fromHex("fff1c9")
		local wing = dcol:Lerp(BLACK, 0.3)
		for _, sx in ipairs({ -1, 1 }) do
			blk("Horn", Vector3.new(0.35, 0.6, 0.35), sx * 0.6, top + 0.3, -0.2, horn)
			blk("HornTip", Vector3.new(0.25, 0.5, 0.25), sx * 0.8, top + 0.8, -0.3, shade(horn, -0.5))
			blk("Wing", Vector3.new(1.2, 1.8, 0.2), sx * 1.2, 4.8, -0.95, wing, dmat)
			blk("Wing", Vector3.new(1.0, 1.2, 0.2), sx * 2.2, 5.3, -0.95, shade(wing, -0.4), dmat)
		end
	elseif theme == "galaxy" then
		local c1 = dcol:Lerp(white, 0.3)
		for i, h in ipairs({ 2.8, 2.3 }) do
			local y = if i == 1 then 4.1 else 4.6
			local cc = if i == 1 then c1 else Color3.fromHex("ff5fd2")
			for _, sd in ipairs({ { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } }) do
				local size = if sd[1] == 0 then Vector3.new(2 * h + 0.12, 0.12, 0.12) else Vector3.new(0.12, 0.12, 2 * h - 0.12)
				local r = glow(add("Block", "OrbitRing", size, CFrame.Angles(0, rad(if i == 1 then 20 else -25), 0) * CFrame.new(sd[1] * h, y, sd[2] * h), cc))
				r.Transparency = 0.35
			end
		end
		glow(blk("Planet", Vector3.new(0.6, 0.6, 0.6), -1.8, top + 0.6, 0.4, Color3.fromHex("ffd86b")))
		sparkles("Stars", torso, ColorSequence.new(white, c1), 6, 0.35)
		pointLight(torso, c1, 10, 1)
	end
	if glowBody and theme ~= "galaxy" then
		glow(blk("GlowCore", Vector3.new(0.6, 0.6, 0.1), 0.6, 4.6, 0.84, dcol))
	end

	model.PrimaryPart = base
	base.PivotOffset = base.CFrame:ToObjectSpace(CFrame.new()) -- pivot at ground centre, identity rotation
	model:SetAttribute("PartCount", count)

	return model
end

return ModelKit
