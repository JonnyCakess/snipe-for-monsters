-- MonsterMeshes (v12): registry + normaliser for imported 3D monster meshes (Meshy GLB/FBX -> Studio 3D Importer).
--
-- The owner imports each mesh into the Folder ReplicatedStorage.MonsterMeshes (see README "3D monster meshes").
-- MonsterBuilder.Build(s, m) asks MonsterMeshes.Build first and falls back to the LEGO voxel model when the
-- species has no mesh (or Config.UseMeshes is false), so every caller (WildRenderer, pens, EggShow, Cinematic,
-- Thumbs) works unchanged.
--
-- LOOKUP (case- and punctuation-insensitive), first match wins:
--   1. a "Species" attribute on the asset (species id number or species name)
--   2. the asset NAME without an optional id prefix: "S008_Clovergeist", "008 Clovergeist", "Clovergeist",
--      "clover_geist" -> species "Clovergeist"
--   3. an id-only name: "S008", "8" -> species 8
--   Assets may sit directly in the folder or one Folder deeper. An asset is a Model (one or a few MeshParts,
--   any hierarchy) or a single MeshPart.
--
-- NORMALISATION (once per asset, cached as a template; Build clones it):
--   * fix = Config.MeshFixDefault + Config.MeshFix[s] + attributes on the asset (Yaw, Pitch, Roll, Scale, Y, Gait,
--     CrownZ, CrownY). The mesh is turned by yaw / pitch / roll about the WORLD axes as imported.
--   * Bounds of all visible parts (oriented boxes) -> re-centred so the FEET CENTRE = (0, 0, 0) (bottom on Y = 0,
--     footprint centred on X / Z) and scaled uniformly to the HEIGHT of the voxel version of that species
--     (MonsterBuilder.VoxelDims, rarity size included, crown / halo / aura not counted); the footprint is capped at
--     1.25 x the voxel footprint (very long / flat meshes are shrunk so they still fit lanes and tunnels); then
--     x fix.scale and + fix.y.
--   * Same structure as the voxel model: invisible anchored "Root" (PrimaryPart, pivot = feet centre facing -Z),
--     the biggest MeshPart renamed "Body" with Weld "BodyWeld" (Root -> Body), every other part WeldConstraint'ed
--     to Body. Mesh parts: unanchored, Massless, CanCollide / CanTouch false, CanQuery TRUE (the scope raycast must
--     hit them), CastShadow true. No eyes (the mesh has its own face).
--   * Attributes: IsMesh = true, MeshAsset (asset name), MeshGait ("hop" | "waddle" | "float"), MeshScale.
--
-- MUTATIONS on meshes (textured MeshParts ignore MeshPart.Color, so):
--   * part with a SurfaceAppearance (Meshy PBR import): SurfaceAppearance.Color tint (multiplies the ColorMap;
--     scriptable, free to render), so baked colour + normal map detail (LEGO studs) stays. All five mutations; for
--     Rainbow the SurfaceAppearance itself is tagged "Rainbow".
--   * part with only TextureID: a translucent "MutationSkin" overlay = clone of the MeshPart without texture,
--     1.5% bigger, mutation colour + Reflectance, Transparency ~0.6 so the texture shows through, no shadow / query, welded to Body.
--     (Costs one extra draw of the mesh; only pens / reveals / thumbnails show mutated monsters - wilds are
--     always Normal. Highlights were rejected: max 31 on screen and a full pen would exceed it.)
--   * untextured part: MeshPart.Color + Reflectance like the voxel palette.
--   * Rainbow without a SurfaceAppearance: the overlay, tagged "Rainbow" (WildRenderer's cycler colours it).
--   * separate parts named like a face (Eye, Pupil, Mouth, Teeth, Tongue) are never recoloured.
--   Sparkles / lights per mutation + rarity come from MonsterBuilder's shared tier FX.
-- RARITY accents relative to the mesh bounds: floating gold crown (5+, gem; Eternal big + rainbow gems), Divine
-- halo, rarity aura disc ("Aura", welded to Root; wilds / pens remove it), Ethereal translucency, tier particles.
--
-- FAR VERSION (optional): a MeshPart named "Far" in the asset (pack_models.py FAR=<triangles>, filed by ModelImport) is
--   a low-triangle copy at the same place with the same texture. Build(s, m, helpers, true) keeps it, invisible, plus
--   its own mutation shell ("FarSkin"); attribute FarT = its transparency when shown. FarRig / ShowFar swap the two on
--   the client. The full mesh stays in place for raycasts (hidden with LocalTransparencyModifier), so hits don't change.
-- API: Build(s, m, helpers, far?) -> Model?, FarRig(model) -> rig?, ShowFar(rig, on), Has(s) -> boolean, Find(s) -> Instance?, Clear(), Report() -> string,
--      LoadPacks() (server: Config.MeshPackAssetIds -> MonsterMeshes folder), ParamsOf(model) -> gait params.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Config = require(script.Parent:WaitForChild("Config"))

local MonsterMeshes = {}
MonsterMeshes.FolderName = "MonsterMeshes"

local WHITE = Color3.new(1, 1, 1)
local CROWN_GOLD = Color3.fromHex("ffcc2e")
local BRONZE = Color3.fromHex("c07a36")
local HALO_GOLD = Color3.fromHex("ffe27a")
local FOOT_CAP = 1.25 -- mesh footprint <= this x the voxel footprint
local OVERLAY_GROW = 1.015
local ACCENT = { CrownBand = true, CrownProng = true, CrownGem = true, Halo = true, Aura = true, Ring = true }
MonsterMeshes.AccentNames = ACCENT

local function norm(str: string): string
	return (string.gsub(string.lower(str), "[^%w]", ""))
end

----------------------------------------------------------------------------
-- registry
----------------------------------------------------------------------------
local nameToId: { [string]: number }? = nil
local function speciesByName(): { [string]: number }
	if not nameToId then
		local t = {}
		for s, sp in ipairs(Config.Species or {}) do
			if type(sp) == "table" and sp.name then
				t[norm(tostring(sp.name))] = s
			end
		end
		nameToId = t
	end
	return nameToId :: { [string]: number }
end

local function getFolder(): Instance?
	local ok, f = pcall(function()
		return ReplicatedStorage:FindFirstChild(MonsterMeshes.FolderName)
	end)
	return if ok then f else nil
end

-- which species an asset is for (nil = unknown)
local function speciesOf(asset: Instance): number?
	local n = #(Config.Species or {})
	local attr = asset:GetAttribute("Species")
	if type(attr) == "number" and Config.Species[math.floor(attr)] then
		return math.floor(attr)
	elseif type(attr) == "string" then
		local s = speciesByName()[norm(attr)]
		if s then
			return s
		end
	end
	local name = tostring(asset.Name)
	local idStr, rest = string.match(name, "^[Ss]?(%d+)[%s_%-%.]*(.*)$")
	local key = norm(if idStr then rest else name)
	if key ~= "" then
		local s = speciesByName()[key]
		if s then
			return s
		end
	end
	local id = tonumber(idStr)
	if id and id >= 1 and id <= n then
		return id
	end
	return nil
end

local index: { [number]: Instance } = {}
local indexKey = "" -- folder identity + child names: rebuilt when it changes
local function isAsset(c: Instance): boolean
	return c:IsA("Model") or c:IsA("BasePart")
end

local function refreshIndex(): { [number]: Instance }
	local f = getFolder()
	if not f then
		if indexKey ~= "none" then
			index = {}
			indexKey = "none"
		end
		return index
	end
	local list = {}
	for _, c in ipairs(f:GetChildren()) do
		if isAsset(c) then
			table.insert(list, c)
		elseif c:IsA("Folder") then
			for _, c2 in ipairs(c:GetChildren()) do
				if isAsset(c2) then
					table.insert(list, c2)
				end
			end
		end
	end
	local names = table.create(#list)
	for i, c in ipairs(list) do
		names[i] = tostring(c.Name)
	end
	local key = tostring(f) .. "#" .. table.concat(names, "|")
	if key == indexKey then
		return index
	end
	local t = {}
	for _, c in ipairs(list) do
		local s = speciesOf(c)
		if s and not t[s] then
			t[s] = c
		elseif not s then
			warn(("[MonsterMeshes] '%s' matches no species (name it like the species, e.g. 'S008_Clovergeist')"):format(tostring(c.Name)))
		end
	end
	index = t
	indexKey = key
	return index
end

function MonsterMeshes.Find(s: number): Instance?
	if Config.UseMeshes == false then
		return nil
	end
	return refreshIndex()[s]
end

function MonsterMeshes.Has(s: number): boolean
	return MonsterMeshes.Find(s) ~= nil
end

----------------------------------------------------------------------------
-- normalisation (template per asset)
----------------------------------------------------------------------------
local templates: { [Instance]: Model | false } = {}

function MonsterMeshes.Clear()
	for _, t in pairs(templates) do
		if t then
			t:Destroy()
		end
	end
	templates = {}
	index = {}
	indexKey = ""
	nameToId = nil
end

local function fixFor(s: number, asset: Instance): { [string]: any }
	local fix = {}
	for k, v in pairs(Config.MeshFixDefault or {}) do
		fix[k] = v
	end
	local per = Config.MeshFix and Config.MeshFix[s]
	if type(per) == "table" then
		for k, v in pairs(per) do
			fix[k] = v
		end
	end
	for _, k in ipairs({ "yaw", "pitch", "roll", "scale", "y", "gait", "crownZ", "crownY" }) do
		local a = asset:GetAttribute(string.upper(string.sub(k, 1, 1)) .. string.sub(k, 2))
		if a ~= nil then
			fix[k] = a
		end
	end
	return fix
end

-- default gait from the voxel features: floaters float, two-legged waddle, everything else hops
local function defaultGait(s: number): string
	local sp = Config.Species[s]
	local f = type(sp) == "table" and type(sp.feat) == "table" and sp.feat or {}
	local body, legs = tonumber(f.body) or 0, tonumber(f.legs) or 0
	if legs == 2 and body ~= 3 and body ~= 4 then
		return "float"
	elseif legs == 0 and body ~= 4 then
		return "waddle"
	end
	return "hop"
end

-- world-axis bounds (lo, hi) of oriented part boxes, each CFrame pre-multiplied by R
local function boundsOf(parts: { BasePart }, R: CFrame): (Vector3, Vector3)
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, p in ipairs(parts) do
		local cf = R * p.CFrame
		local hx, hy, hz = p.Size.X / 2, p.Size.Y / 2, p.Size.Z / 2
		local X, Y, Z = cf.RightVector, cf.UpVector, -cf.LookVector
		local e = Vector3.new(
			math.abs(X.X) * hx + math.abs(Y.X) * hy + math.abs(Z.X) * hz,
			math.abs(X.Y) * hx + math.abs(Y.Y) * hy + math.abs(Z.Y) * hz,
			math.abs(X.Z) * hx + math.abs(Y.Z) * hy + math.abs(Z.Z) * hz
		)
		local c = cf.Position
		lo = Vector3.new(math.min(lo.X, c.X - e.X), math.min(lo.Y, c.Y - e.Y), math.min(lo.Z, c.Z - e.Z))
		hi = Vector3.new(math.max(hi.X, c.X + e.X), math.max(hi.Y, c.Y + e.Y), math.max(hi.Z, c.Z + e.Z))
	end
	return lo, hi
end

-- p.Size *= k with everything inside it. (The places are read first and written as numbers: it makes no difference whether the
-- engine moves bones along with the size or not)
local function scaleInner(p: BasePart, k: number)
	local was = {}
	for _, d in ipairs(p:GetDescendants()) do -- (bones hang on bones)
		if d:IsA("Attachment") then
			was[d] = d.Position
		end
	end
	p.Size *= k
	for _, d in ipairs(p:GetDescendants()) do
		if d:IsA("SpecialMesh") then
			d.Scale = d.Scale * k
		elseif d:IsA("Attachment") then
			d.Position = was[d] * k
		end
	end
end

local function makeTemplate(s: number, asset: Instance, helpers): Model?
	local src = asset:Clone()
	local parts: { BasePart } = {}
	local named: { [string]: Vector3 } = {} -- optional "Crown" / "Head" attachments (world positions after the fix)
	local fars: { BasePart } = {}
	local cand = if src:IsA("BasePart") then { src } else {}
	for _, d in ipairs(src:GetDescendants()) do
		table.insert(cand, d)
	end
	for _, d in ipairs(cand) do
		if d:IsA("BasePart") then
			if d.Name == "Far" then
				table.insert(fars, d)
			elseif d.Transparency < 0.99 then
				table.insert(parts, d)
			end
		elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") or d:IsA("Humanoid") or d:IsA("AnimationController") then
			d:Destroy()
		end
	end
	if #parts == 0 then
		warn(("[MonsterMeshes] '%s' has no visible parts"):format(tostring(asset.Name)))
		src:Destroy()
		return nil
	end
	local fix = fixFor(s, asset)
	local yaw, pitch, roll = tonumber(fix.yaw) or 0, tonumber(fix.pitch) or 0, tonumber(fix.roll) or 0
	local R = CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(pitch), 0, math.rad(roll))
	local lo, hi = boundsOf(parts, R)
	local size = hi - lo
	if size.Y < 1e-3 then
		src:Destroy()
		return nil
	end

	-- target: the voxel version's height (rarity size baked in), footprint capped
	local dims = helpers and helpers.dims and helpers.dims(s) or nil
	local targetH = if dims then dims.h else 7
	local k = targetH / size.Y
	if dims then
		local foot = math.max(size.X, size.Z) * k
		local vfoot = math.max(dims.w, dims.d) * FOOT_CAP
		if foot > vfoot and foot > 0 then
			k *= vfoot / foot
		end
	end
	local userScale = tonumber(fix.scale) or 1
	if userScale > 0 then
		k *= userScale
	end
	local dy = tonumber(fix.y) or 0
	local centre = Vector3.new((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2)

	-- largest part = Body
	local body = parts[1]
	local bestV = -1
	for _, p in ipairs(parts) do
		local v = p.Size.X * p.Size.Y * p.Size.Z
		if v > bestV then
			bestV, body = v, p
		end
	end

	local model = Instance.new("Model")
	local sp = Config.Species[s]
	model.Name = tostring(sp and sp.name or asset.Name)
	for _, p in ipairs(parts) do
		local cf = R * p.CFrame
		local rel = cf.Position - centre
		local newCf = CFrame.new(rel * k + Vector3.new(0, dy, 0)) * cf.Rotation
		for _, a in ipairs(p:GetChildren()) do
			if a:IsA("Attachment") and (a.Name == "Crown" or a.Name == "Head") then
				local wp = cf * a.Position
				named[a.Name] = (wp - centre) * k + Vector3.new(0, dy, 0)
			end
		end
		scaleInner(p, k)
		p.CFrame = newCf
		p.Anchored = false
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = true
		p.Massless = true
		p.CastShadow = true
		p:SetAttribute("MeshSkin", true)
		if p == body then
			p.Name = "Body"
		elseif p.Name == "Body" or p.Name == "Root" then
			p.Name = "Mesh"
		end
		-- drop old joints inside the asset (we weld everything ourselves)
		for _, j in ipairs(p:GetChildren()) do
			if j:IsA("JointInstance") or j:IsA("WeldConstraint") or j:IsA("Motor6D") then
				j:Destroy()
			end
		end
		p.Parent = model
	end
	for _, p in ipairs(fars) do
		local cf = R * p.CFrame
		p.CFrame = CFrame.new((cf.Position - centre) * k + Vector3.new(0, dy, 0)) * cf.Rotation
		p.Size = p.Size * k
		p.Anchored = false
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = false
		p.Transparency = 1
		p:SetAttribute("FarT", 0)
		p.Parent = model
	end
	if not src:IsA("BasePart") then -- (a single-MeshPart asset IS the Body now)
		src:Destroy()
	end

	local W, H, D = size.X * k, size.Y * k + dy, size.Z * k
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(math.max(1, W), 1, math.max(1, D))
	root.CFrame = CFrame.new(0, 0.5, 0)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = true
	root.CastShadow = false
	root.Parent = model

	local bw = Instance.new("Weld")
	bw.Name = "BodyWeld"
	bw.Part0 = root
	bw.Part1 = body
	bw.C0 = root.CFrame:Inverse() * body.CFrame
	bw.C1 = CFrame.new()
	bw.Parent = body
	for _, p in ipairs(parts) do
		if p ~= body then
			local wc = Instance.new("WeldConstraint")
			wc.Part0 = body
			wc.Part1 = p
			wc.Parent = p
		end
	end
	for _, p in ipairs(fars) do
		local wc = Instance.new("WeldConstraint")
		wc.Part0 = body
		wc.Part1 = p
		wc.Parent = p
	end
	model.PrimaryPart = root
	root.PivotOffset = CFrame.new(0, -0.5, 0)

	local gait = fix.gait
	if gait ~= "hop" and gait ~= "waddle" and gait ~= "float" then
		gait = defaultGait(s)
	end
	model:SetAttribute("IsMesh", true)
	model:SetAttribute("MeshAsset", tostring(asset.Name))
	model:SetAttribute("MeshGait", gait)
	model:SetAttribute("MeshScale", k)
	model:SetAttribute("MeshW", W)
	model:SetAttribute("MeshH", H)
	model:SetAttribute("MeshD", D)
	-- crown anchor: an attachment named "Crown" / "Head" in the asset, else on top toward the front
	local crown = named.Crown or named.Head
	if not crown then
		local cz = math.clamp(tonumber(fix.crownZ) or 0.35, -1, 1)
		local cy = tonumber(fix.crownY) or 1
		crown = Vector3.new(0, H * cy, -cz * D / 2)
	end
	model:SetAttribute("CrownPos", crown)
	return model
end

local function templateFor(s: number, helpers): Model?
	local asset = MonsterMeshes.Find(s)
	if not asset then
		return nil
	end
	local t = templates[asset]
	if t == nil then
		local ok, res = pcall(makeTemplate, s, asset, helpers)
		if not ok then
			warn("[MonsterMeshes] could not normalise '" .. tostring(asset.Name) .. "': " .. tostring(res))
			res = nil
		end
		t = res or false
		templates[asset] = t
	end
	return t or nil
end

----------------------------------------------------------------------------
-- mutation + rarity dressing
----------------------------------------------------------------------------
local function weldTo(p: BasePart, to: BasePart)
	local wc = Instance.new("WeldConstraint")
	wc.Part0 = to
	wc.Part1 = p
	wc.Parent = p
end

local function accentPart(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Reflectance = if neon then 0 else 0.2
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = false
	p.Parent = model
	return p
end

local function overlay(model: Model, body: BasePart, src: BasePart, color: Color3, reflect: number, transparency: number): BasePart
	local o = src:Clone()
	for _, c in ipairs(o:GetChildren()) do
		if not c:IsA("Bone") then -- (the shell moves with the limbs)
			c:Destroy()
		end
	end
	o.Name = "MutationSkin"
	pcall(function()
		(o :: any).TextureID = ""
	end)
	scaleInner(o, OVERLAY_GROW)
	o.CFrame = src.CFrame
	o.Color = color
	o.Material = Enum.Material.SmoothPlastic
	o.Reflectance = reflect
	o.Transparency = transparency
	o.CastShadow = false
	o.CanQuery = false
	o:SetAttribute("MeshSkin", nil)
	o.Parent = model
	weldTo(o, body)
	return o
end

local function isTextured(p: BasePart): (boolean, Instance?)
	local sa = p:FindFirstChildOfClass("SurfaceAppearance")
	if sa then
		return true, sa
	end
	local ok, tex = pcall(function()
		return (p :: any).TextureID
	end)
	return ok and type(tex) == "string" and tex ~= "", nil
end

local FACE_NAMES = { "eye", "pupil", "mouth", "teeth", "tongue" }
local function isFace(p: BasePart): boolean
	local n = string.lower(p.Name)
	for _, w in ipairs(FACE_NAMES) do
		if string.find(n, w, 1, true) then
			return true
		end
	end
	return false
end

local function applyMutation(model: Model, body: BasePart, skins: { BasePart }, mut: number, helpers)
	if mut <= 1 then
		return
	end
	local pal = helpers and helpers.mut and helpers.mut(mut) or nil
	local mcol = if helpers and helpers.mutationColor then helpers.mutationColor(mut) else WHITE
	for i, p in ipairs(skins) do
		if isFace(p) then
			continue
		end
		if mut == 5 then
			local off = (i * 0.17) % 1
			local _, skin = isTextured(p)
			if skin and pcall(function()
				(skin :: any).Color = Color3.fromHSV(off, 0.55, 1)
			end) then
				skin:SetAttribute("HueOffset", off)
				CollectionService:AddTag(skin, "Rainbow")
				continue
			end
			local o = overlay(model, body, p, Color3.fromHSV(off, 0.8, 1), 0.05, 0.55)
			o:SetAttribute("HueOffset", off)
			CollectionService:AddTag(o, "Rainbow")
		else
			local c1: Color3 = if pal then pal.c1 else mcol
			local reflect: number = if pal and pal.reflect then pal.reflect else 0.1
			local textured, sa = isTextured(p)
			if not textured then
				p.Color = c1
				p.Reflectance = reflect
				if pal and pal.transparency then
					p.Transparency = pal.transparency
				end
			elseif sa then
				local ok = pcall(function()
					(sa :: any).Color = c1:Lerp(WHITE, 0.2) -- tint multiplies the ColorMap: keep it light
				end)
				if not ok then
					overlay(model, body, p, c1, reflect + 0.15, 0.6)
				end
			else
				overlay(model, body, p, c1, reflect + 0.15, 0.6)
			end
		end
	end
end

local function addAccents(model: Model, root: BasePart, body: BasePart, s: number, rarity: number, helpers)
	local W = model:GetAttribute("MeshW") or 4
	local D = model:GetAttribute("MeshD") or 4
	local H = model:GetAttribute("MeshH") or 6
	local crown: Vector3 = model:GetAttribute("CrownPos") or Vector3.new(0, H, 0)
	local rainbowTagged = {}
	local crownTop = crown.Y
	if rarity >= 5 then
		local big = rarity >= 12
		local col = if rarity == 8 then BRONZE else CROWN_GOLD
		local cw = math.clamp(0.2 * H, 1.0, 2.6) * (if big then 1.2 else 1)
		local bandH = cw * 0.32
		local y = crown.Y + 0.15 + bandH / 2
		local band = accentPart(model, "CrownBand", Vector3.new(cw, bandH, cw), CFrame.new(crown.X, y, crown.Z), col)
		weldTo(band, body)
		local pr = cw * 0.28
		for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
			local prong = accentPart(model, "CrownProng", Vector3.new(pr, pr * (if big then 1.5 else 1.15), pr),
				CFrame.new(crown.X + q[1] * (cw / 2 - pr / 2), y + bandH / 2 + pr * 0.55, crown.Z + q[2] * (cw / 2 - pr / 2)), col)
			weldTo(prong, body)
		end
		local gem = accentPart(model, "CrownGem", Vector3.new(cw * 0.26, bandH * 0.7, 0.14),
			CFrame.new(crown.X, y, crown.Z - cw / 2 - 0.06), if rarity >= 6 then Color3.fromHex("3de8ff") else Color3.fromHex("ff2f4f"), true)
		weldTo(gem, body)
		crownTop = y + bandH / 2 + pr * 1.15
		if big then
			local top = accentPart(model, "CrownGem", Vector3.new(cw * 0.3, cw * 0.3, cw * 0.3), CFrame.new(crown.X, y + bandH / 2 + cw * 0.15, crown.Z),
				Color3.fromHex("ff3b8d"), true)
			weldTo(top, body)
			top:SetAttribute("HueOffset", 0)
			gem:SetAttribute("HueOffset", 0.5)
			table.insert(rainbowTagged, top)
			table.insert(rainbowTagged, gem)
		end
	end
	if rarity == 9 then -- Divine: square neon halo above the head
		local half = math.clamp(0.16 * H, 0.8, 2)
		local c = Vector3.new(crown.X, crownTop + 0.7, crown.Z)
		local t = 0.28
		local first = nil
		for _, sd in ipairs({ { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }) do
			local sz = if sd[1] == 0 then Vector3.new(2 * half + t, t, t) else Vector3.new(t, t, 2 * half - t)
			local p = accentPart(model, "Halo", sz, CFrame.new(c + Vector3.new(sd[1] * half, 0, sd[2] * half)), HALO_GOLD, true)
			weldTo(p, body)
			first = first or p
		end
		if first then
			local l = Instance.new("PointLight")
			l.Color = HALO_GOLD
			l.Range = 12
			l.Brightness = 1.4
			l.Parent = first
		end
	end
	if rarity >= 6 then
		local ad = math.max(W, D) + 1.6
		local col = if helpers and helpers.rarityColor then helpers.rarityColor(rarity) else WHITE
		if rarity == 7 then
			col = Color3.fromHex("6b0012")
		end
		local aura = Instance.new("Part")
		aura.Name = "Aura"
		aura.Shape = Enum.PartType.Cylinder
		aura.Size = Vector3.new(0.1, ad, ad)
		aura.CFrame = CFrame.new(0, 0.06, 0) * CFrame.Angles(0, 0, math.pi / 2)
		aura.Color = col
		aura.Material = Enum.Material.Neon
		aura.Transparency = if rarity == 12 then 0.35 else 0.45
		aura.Anchored = false
		aura.CanCollide = false
		aura.CanTouch = false
		aura.CanQuery = false
		aura.Massless = true
		aura.CastShadow = false
		aura.Parent = model
		weldTo(aura, root)
		if rarity == 12 then
			aura:SetAttribute("HueOffset", 0)
			table.insert(rainbowTagged, aura)
		end
	end
	for _, p in ipairs(rainbowTagged) do
		CollectionService:AddTag(p, "Rainbow")
	end
end

----------------------------------------------------------------------------
-- public
----------------------------------------------------------------------------
-- helpers (from MonsterBuilder): dims(s) -> {h, w, d}, fx(root, body, rarity, mut), mut(m) -> palette?,
-- rarityColor(r), mutationColor(m)
function MonsterMeshes.Build(s: number, m: number?, helpers, far: boolean?): Model?
	local tpl = templateFor(s, helpers)
	if not tpl then
		return nil
	end
	local sp = Config.Species[s] or {}
	local mut = math.clamp(math.floor(tonumber(m) or 1), 1, 6)
	local rarity = math.clamp(math.floor(tonumber(sp.rarity) or 1), 1, 12)
	local model = tpl:Clone()
	local root = model:FindFirstChild("Root") :: BasePart
	local body = model:FindFirstChild("Body") :: BasePart
	if not root or not body then
		model:Destroy()
		return nil
	end
	model.PrimaryPart = root
	model:SetAttribute("Species", s)
	model:SetAttribute("Mutation", mut)
	model:SetAttribute("Rarity", rarity)
	local skins = {}
	for _, d in ipairs(model:GetChildren()) do
		if d:IsA("BasePart") and d:GetAttribute("MeshSkin") then
			table.insert(skins, d)
		end
	end
	applyMutation(model, body, skins, mut, helpers)
	local low = model:FindFirstChild("Far")
	if low and not far then
		low:Destroy()
	elseif low then
		local had = {}
		for _, d in ipairs(model:GetChildren()) do
			had[d] = true
		end
		low.Transparency = 0
		applyMutation(model, body, { low }, mut, helpers) -- same colours as the full mesh
		low:SetAttribute("FarT", math.max(low.Transparency, if rarity == 10 then 0.35 else 0))
		low.Transparency = 1
		for _, d in ipairs(model:GetChildren()) do
			if not had[d] then -- its mutation shell
				d.Name = "FarSkin"
				d:SetAttribute("FarT", d.Transparency)
				d.Transparency = 1
			end
		end
	end
	if rarity == 10 then -- Ethereal: translucent body
		for _, p in ipairs(skins) do
			p.Transparency = math.max(p.Transparency, 0.35)
		end
	end
	addAccents(model, root, body, s, rarity, helpers)
	if helpers and helpers.fx then
		pcall(helpers.fx, root, body, rarity, mut)
	end
	local n = 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	model:SetAttribute("PartCount", n)
	return model
end

-- client: swap a model built with far = true between the full mesh and its low-triangle version. nil = it has none
function MonsterMeshes.FarRig(model: Instance): any
	local rig = { near = {}, far = {}, on = false }
	for _, d in ipairs(model:GetChildren()) do
		if d:IsA("BasePart") then
			if d:GetAttribute("FarT") ~= nil then
				table.insert(rig.far, d)
			elseif d:GetAttribute("MeshSkin") or d.Name == "MutationSkin" then
				table.insert(rig.near, d)
			end
		end
	end
	rig.on = rig.near[1] ~= nil and rig.near[1].LocalTransparencyModifier == 1
	return if #rig.far > 0 then rig else nil
end

function MonsterMeshes.ShowFar(rig: any, on: boolean)
	if rig.on == on then
		return
	end
	rig.on = on
	for _, p in ipairs(rig.near) do
		p.LocalTransparencyModifier = if on then 1 else 0
	end
	for _, p in ipairs(rig.far) do
		p.Transparency = if on then p:GetAttribute("FarT") or 0 else 1
	end
end

-- gait parameters for the static-mesh animation (WildRenderer / pens): from the model's own bounds
function MonsterMeshes.ParamsOf(model: Model)
	local H = tonumber(model:GetAttribute("MeshH")) or 6
	local gait = model:GetAttribute("MeshGait") or "hop"
	return {
		gait = gait,
		h = H,
		hopH = if gait == "hop" then math.clamp(0.1 * H, 0.15, 1.1) elseif gait == "waddle" then math.clamp(0.05 * H, 0.08, 0.5) else 0,
		stride = math.clamp(0.55 * H, 1.6, 8),
	}
end

-- one line per species that has a mesh (+ problems): print(require(...MonsterMeshes).Report()) in Studio
function MonsterMeshes.Report(): string
	local lines = {}
	local f = getFolder()
	if not f then
		return "[MonsterMeshes] no ReplicatedStorage." .. MonsterMeshes.FolderName .. " folder: every monster uses the voxel model"
	end
	local idx = refreshIndex()
	local n = 0
	for s = 1, #Config.Species do
		local a = idx[s]
		if a then
			n += 1
			local tpl = templates[a]
			local info = if tpl then string.format(" scale %.2f size %.1f x %.1f x %.1f gait %s", tpl:GetAttribute("MeshScale") or 0,
				tpl:GetAttribute("MeshW") or 0, tpl:GetAttribute("MeshH") or 0, tpl:GetAttribute("MeshD") or 0, tostring(tpl:GetAttribute("MeshGait")))
				else " (not built yet)"
			table.insert(lines, string.format("  %3d %-20s <- %s%s", s, tostring(Config.Species[s].name), tostring(a.Name), info))
		end
	end
	local missing = {}
	for _, s in ipairs(Config.MeshHeroes or {}) do
		if not idx[s] then
			table.insert(missing, string.format("%d %s", s, tostring(Config.Species[s] and Config.Species[s].name)))
		end
	end
	table.insert(lines, 1, string.format("[MonsterMeshes] %d species use a 3D mesh%s", n, if Config.UseMeshes == false then " (DISABLED: Config.UseMeshes = false)" else ""))
	if #missing > 0 then
		table.insert(lines, "  heroes without a mesh yet: " .. table.concat(missing, ", "))
	end
	return table.concat(lines, "\n")
end

-- SERVER: load Config.MeshPackAssetIds (Models / Folders saved to Roblox) into ReplicatedStorage.MonsterMeshes.
-- Yields (InsertService). Safe to call when the list is empty.
function MonsterMeshes.LoadPacks()
	local ids = Config.MeshPackAssetIds
	if type(ids) ~= "table" or #ids == 0 or not RunService:IsServer() then
		return
	end
	local f = getFolder()
	if not f then
		local nf = Instance.new("Folder")
		nf.Name = MonsterMeshes.FolderName
		nf.Parent = ReplicatedStorage
		f = nf
	end
	local InsertService = game:GetService("InsertService")
	for _, id in ipairs(ids) do
		local ok, res = pcall(function()
			return InsertService:LoadAsset(id)
		end)
		if ok and res then
			-- LoadAsset wraps the asset in a Model: move every asset (or the contents of a saved folder) across
			local moved = 0
			local function take(c: Instance)
				if c:IsA("Folder") or (c:IsA("Model") and c.Name == MonsterMeshes.FolderName) then
					for _, c2 in ipairs(c:GetChildren()) do
						take(c2)
					end
				elseif isAsset(c) then
					if not (f :: Instance):FindFirstChild(c.Name) then
						c.Parent = f
						moved += 1
					end
				end
			end
			for _, c in ipairs(res:GetChildren()) do
				take(c)
			end
			res:Destroy()
			print(("[MonsterMeshes] mesh pack %s: %d meshes loaded"):format(tostring(id), moved))
		else
			warn(("[MonsterMeshes] could not load mesh pack %s (must be owned by the game's creator): %s"):format(tostring(id), tostring(res)))
		end
	end
end

return MonsterMeshes
