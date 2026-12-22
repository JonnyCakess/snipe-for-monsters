-- GearMeshes (v12): imported 3D meshes for the blasters and the training dummies (same idea as MonsterMeshes).
--
-- The owner imports meshes into the Folders ReplicatedStorage.GunMeshes / ReplicatedStorage.DummyMeshes (README
-- "3D gun and dummy meshes"). ModelKit.BuildBlaster / BuildDummy ask this module first; an item without a mesh (or
-- Config.UseGearMeshes = false, or a broken asset) gets the voxel model, unchanged.
--
-- LOOKUP (case- and punctuation-insensitive), first match wins:
--   1. attribute "Gun" / "Dummy" on the asset (index number or name)
--   2. the name without an optional id prefix: "Goo Slinger", "goo_slinger", "G02_Goo_Slinger"; dummies may end in
--      "Dummy": "Straw", "Straw_Dummy", "D02_Straw"
--   3. an id-only name: "G02", "D2", "2"
--   Assets (a Model or a single MeshPart) sit directly in the folder or one Folder deeper.
--
-- GUNS: the voxel Tool is built and its Handle kept as an INVISIBLE part (same size, Grip, Muzzle attachment, light
--   and particles); every other voxel part is replaced by the mesh parts, WeldConstraint'ed to the Handle, massless,
--   no collide / touch / query. Handle space: barrel along -Z, +Y up.
--   * turn: Pitch / Roll, then the longer horizontal axis is laid along the barrel (AutoTurn, a barrel along X is
--     taken to point to +X), then Yaw. So Yaw = 180 always flips a backwards gun.
--   * size: uniform, overall length = the voxel gun's length (x Scale); the front end sits where the voxel muzzle was.
--   * height: the bottom of the mesh = the bottom of the voxel pistol grip, so the hand closes on the grip.
--   * Muzzle: at the front end, centred, MUZZLE_H of the height up; + MuzzleX / Y / Z (studs), or an Attachment named
--     "Muzzle" inside the asset.
-- DUMMIES: the voxel Model is built, "Base" (PrimaryPart, pivot at ground centre) and "Torso" (Attachment "Target",
--   particles, lights) stay as INVISIBLE parts, the rest is replaced by the mesh parts (anchored, no collide / touch /
--   query). Height = the voxel dummy's, footprint <= FOOT_CAP x the voxel footprint, bottom on the ground, face on +Z
--   (imports are expected to face -Z like the monsters: same Yaw rule).
--
-- FIX: Config.GunMeshFixDefault / GunMeshFix[i], Config.DummyMeshFixDefault / DummyMeshFix[i], attributes win:
--   Yaw, Pitch, Roll (deg), Scale, Y (studs up), guns also Z (studs back), AutoTurn, MuzzleX, MuzzleY, MuzzleZ.
--
-- API: BuildGun(i, voxel) -> Tool?, BuildDummy(i, voxel) -> Model?, Find(kind, i), Clear(), Report() -> string,
--      LoadPacks() (server). kind = "Gun" | "Dummy"; voxel = the voxel builder (index) -> Instance.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(script.Parent:WaitForChild("Config"))

local GearMeshes = {}

local FOOT_CAP = 1.25
local MUZZLE_H = 0.6 -- barrel height as a fraction of the mesh height
local TIP_GAP = 0.1 -- the voxel guns' Muzzle sits this far in front of the barrel

local KINDS = {
	Gun = { folder = "GunMeshes", list = "Guns", fix = "GunMeshFix", default = "GunMeshFixDefault", packs = "GunMeshPackAssetIds" },
	Dummy = { folder = "DummyMeshes", list = "Dummies", fix = "DummyMeshFix", default = "DummyMeshFixDefault", packs = "DummyMeshPackAssetIds" },
}
local FIX_KEYS = { "yaw", "pitch", "roll", "scale", "y", "z", "autoTurn", "muzzleX", "muzzleY", "muzzleZ" }

----------------------------------------------------------------------------
-- registry
----------------------------------------------------------------------------
local function norm(str: string): string
	return (string.gsub(string.lower(str), "[^%w]", ""))
end

local function idByName(kind: string, name: string): number?
	local key = norm(name)
	if key == "" then
		return nil
	end
	local short = if kind == "Dummy" then string.gsub(key, "dummy$", "") else key
	for i, item in ipairs(Config[KINDS[kind].list] or {}) do
		local n = norm(tostring(item.name))
		if n == key or n == short then
			return i
		end
	end
	return nil
end

local function idOf(kind: string, asset: Instance): number?
	local list = Config[KINDS[kind].list] or {}
	local attr = asset:GetAttribute(kind)
	if type(attr) == "number" and list[math.floor(attr)] then
		return math.floor(attr)
	elseif type(attr) == "string" then
		local i = idByName(kind, attr)
		if i then
			return i
		end
	end
	local name = tostring(asset.Name)
	local idStr, rest = string.match(name, "^[GgDd]?(%d+)[%s_%-%.]*(.*)$")
	local i = idByName(kind, if idStr then rest else name)
	if i then
		return i
	end
	local id = tonumber(idStr)
	return if id and list[id] then id else nil
end

local function isAsset(c: Instance): boolean
	return c:IsA("Model") or c:IsA("BasePart")
end

local warned: { [string]: boolean } = {}
local function warnOnce(msg: string)
	if not warned[msg] then
		warned[msg] = true
		warn("[GearMeshes] " .. msg)
	end
end

local function indexOf(kind: string): { [number]: Instance }
	local t = {}
	local f = ReplicatedStorage:FindFirstChild(KINDS[kind].folder)
	if not f then
		return t
	end
	local function take(c: Instance)
		local i = idOf(kind, c)
		if not i then
			warnOnce(("'%s' in %s matches no %s"):format(tostring(c.Name), KINDS[kind].folder, string.lower(kind)))
		elseif not t[i] then
			t[i] = c
		end
	end
	for _, c in ipairs(f:GetChildren()) do
		if isAsset(c) then
			take(c)
		elseif c:IsA("Folder") then
			for _, c2 in ipairs(c:GetChildren()) do
				if isAsset(c2) then
					take(c2)
				end
			end
		end
	end
	return t
end

function GearMeshes.Find(kind: string, i: number): Instance?
	if Config.UseGearMeshes == false then
		return nil
	end
	return indexOf(kind)[i]
end

----------------------------------------------------------------------------
-- normalisation
----------------------------------------------------------------------------
local function fixFor(kind: string, i: number, asset: Instance): { [string]: any }
	local K = KINDS[kind]
	local fix = {}
	for _, src in ipairs({ Config[K.default] or {}, (Config[K.fix] or {})[i] or {} }) do
		for k, v in pairs(src) do
			fix[k] = v
		end
	end
	for _, k in ipairs(FIX_KEYS) do
		local a = asset:GetAttribute(string.upper(string.sub(k, 1, 1)) .. string.sub(k, 2))
		if a ~= nil then
			fix[k] = a
		end
	end
	return fix
end

-- axis-aligned bounds (lo, hi) of oriented part boxes, each CFrame pre-multiplied by R
local function boundsOf(parts: { BasePart }, R: CFrame): (Vector3, Vector3)
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, p in ipairs(parts) do
		local cf = R * p.CFrame
		local hx, hy, hz = p.Size.X / 2, p.Size.Y / 2, p.Size.Z / 2
		local X, Y, Z = cf.RightVector, cf.UpVector, cf.LookVector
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

local function partsOf(inst: Instance): { BasePart }
	local t = {}
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.99 then
			table.insert(t, d)
		end
	end
	if inst:IsA("BasePart") and inst.Transparency < 0.99 then
		table.insert(t, inst)
	end
	return t
end

-- clone of the asset -> its visible parts, free of scripts, joints and nested parts (their parents are dropped)
local function cleanParts(asset: Instance): { BasePart }
	local parts = partsOf(asset:Clone())
	for _, p in ipairs(parts) do
		p.Parent = nil
	end
	for _, p in ipairs(parts) do
		for _, d in ipairs(p:GetDescendants()) do
			if d:IsA("BasePart") or d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") or d:IsA("JointInstance")
				or d:IsA("WeldConstraint") then
				d:Destroy()
			end
		end
	end
	return parts
end

-- moves + scales the parts: new position = (R * p - from) * k + to
local function place(parts: { BasePart }, R: CFrame, from: Vector3, k: number, to: Vector3, parent: Instance, name: string)
	for _, p in ipairs(parts) do
		local cf = R * p.CFrame
		p.Size = p.Size * k
		for _, d in ipairs(p:GetChildren()) do
			if d:IsA("SpecialMesh") then
				d.Scale = d.Scale * k
			elseif d:IsA("Attachment") then
				d.Position = d.Position * k
			end
		end
		p.CFrame = CFrame.new((cf.Position - from) * k + to) * cf.Rotation
		p.Name = name
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = true
		p:SetAttribute("MeshSkin", true)
		p.Parent = parent
	end
end

-- position of a named attachment of the (placed) mesh; it is renamed so callers only find ours
local function anchorPoint(parts: { BasePart }, name: string): Vector3?
	local pos = nil
	for _, p in ipairs(parts) do
		for _, a in ipairs(p:GetChildren()) do
			if a:IsA("Attachment") and a.Name == name then
				pos = pos or p.CFrame * a.Position
				a.Name = "Mesh" .. name
			end
		end
	end
	return pos
end

local function turn(yaw: number, fix): CFrame
	return CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(tonumber(fix.pitch) or 0), 0, math.rad(tonumber(fix.roll) or 0))
end

local function userScale(fix): number
	local s = tonumber(fix.scale) or 1
	return if s > 0 then s else 1
end

local function hide(p: BasePart)
	p.Transparency = 1
	p.CastShadow = false
end

local function stamp(inst: Instance, asset: Instance, k: number, nParts: number)
	inst:SetAttribute("IsMesh", true)
	inst:SetAttribute("MeshAsset", tostring(asset.Name))
	inst:SetAttribute("MeshScale", k)
	inst:SetAttribute("PartCount", nParts)
end

local function makeGun(i: number, asset: Instance, voxel: (number) -> any): Tool
	local parts = cleanParts(asset)
	assert(#parts > 0, "no visible parts")
	local fix = fixFor("Gun", i, asset)
	local yaw = tonumber(fix.yaw) or 0
	if fix.autoTurn ~= false then
		local lo, hi = boundsOf(parts, turn(0, fix))
		if hi.X - lo.X > hi.Z - lo.Z then
			yaw += 90 -- +X -> -Z
		end
	end
	local R = turn(yaw, fix)
	local lo, hi = boundsOf(parts, R)
	local size = hi - lo
	assert(size.Z > 1e-3, "no length")

	local tool = voxel(i)
	local handle = tool:FindFirstChild("Handle")
	local muzzle = handle:FindFirstChild("Muzzle")
	local grip = tool:FindFirstChild("Grip")
	local vlo, vhi = boundsOf(partsOf(tool), CFrame.new())
	local gripLo = boundsOf({ grip }, CFrame.new())
	local k = (vhi.Z - vlo.Z) / size.Z * userScale(fix)

	for _, c in ipairs(tool:GetChildren()) do
		if c ~= handle and c:IsA("BasePart") then
			c:Destroy()
		end
	end
	hide(handle)
	local to = Vector3.new(0, gripLo.Y + (tonumber(fix.y) or 0), vlo.Z + (tonumber(fix.z) or 0))
	place(parts, R, Vector3.new((lo.X + hi.X) / 2, lo.Y, lo.Z), k, to, tool, "GunMesh")
	for _, p in ipairs(parts) do
		p.Anchored = false
		local wc = Instance.new("WeldConstraint")
		wc.Part0 = handle
		wc.Part1 = p
		wc.Parent = p
	end
	local tip = anchorPoint(parts, "Muzzle") or (to + Vector3.new(0, size.Y * k * MUZZLE_H, -TIP_GAP))
	muzzle.Position = tip + Vector3.new(tonumber(fix.muzzleX) or 0, tonumber(fix.muzzleY) or 0, tonumber(fix.muzzleZ) or 0)
	stamp(tool, asset, k, #parts + 1)
	return tool
end

local function makeDummy(i: number, asset: Instance, voxel: (number) -> any): Model
	local parts = cleanParts(asset)
	assert(#parts > 0, "no visible parts")
	local fix = fixFor("Dummy", i, asset)
	local R = turn((tonumber(fix.yaw) or 0) + 180, fix) -- imports face -Z, dummies +Z
	local lo, hi = boundsOf(parts, R)
	local size = hi - lo
	assert(size.Y > 1e-3, "no height")

	local model = voxel(i)
	local base = model:FindFirstChild("Base")
	local torso = model:FindFirstChild("Torso")
	local target = torso:FindFirstChild("Target")
	local vlo, vhi = boundsOf(partsOf(model), CFrame.new())
	local v = vhi - vlo
	local k = v.Y / size.Y
	local foot, cap = math.max(size.X, size.Z), math.max(v.X, v.Z) * FOOT_CAP
	if foot * k > cap then
		k = cap / foot
	end
	k *= userScale(fix)

	for _, c in ipairs(model:GetChildren()) do
		if c:IsA("BasePart") and c ~= base and c ~= torso then
			for _, l in ipairs(c:GetChildren()) do
				if l:IsA("PointLight") then
					l.Parent = torso -- keep the theme's glow
				end
			end
			c:Destroy()
		end
	end
	hide(base)
	hide(torso)
	local dy = tonumber(fix.y) or 0
	place(parts, R, Vector3.new((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2), k, Vector3.new(0, dy, 0), model, "DummyMesh")
	for _, p in ipairs(parts) do
		p.Anchored = true
	end
	-- the chest is as far up the mesh as it is up the voxel dummy
	local r = size.Y * k / v.Y
	torso.Size = torso.Size * r
	torso.CFrame = CFrame.new(torso.Position * r + Vector3.new(0, dy, 0))
	local hit = anchorPoint(parts, "Target")
	target.Position = if hit then hit - torso.Position else target.Position * r
	stamp(model, asset, k, #parts + 2)
	return model
end

-- finished model per asset (false = broken asset), cloned for every build
local templates: { [Instance]: any } = {}

local function build(kind: string, make: (number, Instance, any) -> any, i: number, voxel: (number) -> any): any
	local asset = GearMeshes.Find(kind, i)
	if not asset then
		return nil
	end
	local t = templates[asset]
	if t == nil then
		local ok, res = pcall(make, i, asset, voxel)
		if not ok then
			warnOnce(("could not use '%s' (block model kept): %s"):format(tostring(asset.Name), tostring(res)))
		end
		t = if ok then res else false
		templates[asset] = t
	end
	return if t then t:Clone() else nil
end

function GearMeshes.BuildGun(i: number, voxel: (number) -> any): Tool?
	return build("Gun", makeGun, i, voxel)
end

function GearMeshes.BuildDummy(i: number, voxel: (number) -> any): Model?
	return build("Dummy", makeDummy, i, voxel)
end

-- forget the finished models (after changing a fix while the game runs)
function GearMeshes.Clear()
	for _, t in pairs(templates) do
		if t then
			t:Destroy()
		end
	end
	templates = {}
	warned = {}
end

-- print(require(game.ReplicatedStorage.Shared.GearMeshes).Report()) in Studio
function GearMeshes.Report(): string
	local lines = {}
	for _, kind in ipairs({ "Gun", "Dummy" }) do
		local K = KINDS[kind]
		local idx = indexOf(kind)
		local found, missing = {}, {}
		for i, item in ipairs(Config[K.list]) do
			if idx[i] then
				table.insert(found, ("  %2d %-16s <- %s"):format(i, item.name, tostring(idx[i].Name)))
			else
				table.insert(missing, item.name)
			end
		end
		table.insert(lines, ("[GearMeshes] %s: %d of %d use a 3D mesh%s"):format(K.folder, #found, #Config[K.list],
			if Config.UseGearMeshes == false then " (DISABLED: Config.UseGearMeshes = false)" else ""))
		for _, l in ipairs(found) do
			table.insert(lines, l)
		end
		if #missing > 0 then
			table.insert(lines, "  block model: " .. table.concat(missing, ", "))
		end
	end
	return table.concat(lines, "\n")
end

-- SERVER: Config.GunMeshPackAssetIds / DummyMeshPackAssetIds (Models / Folders saved to Roblox) -> the folders.
-- Yields (InsertService). Safe to call when the lists are empty.
function GearMeshes.LoadPacks()
	if not RunService:IsServer() then
		return
	end
	for _, K in pairs(KINDS) do
		local ids = Config[K.packs]
		if type(ids) == "table" and #ids > 0 then
			local f = ReplicatedStorage:FindFirstChild(K.folder)
			if not f then
				f = Instance.new("Folder")
				f.Name = K.folder
				f.Parent = ReplicatedStorage
			end
			for _, id in ipairs(ids) do
				local ok, res = pcall(function()
					return game:GetService("InsertService"):LoadAsset(id)
				end)
				if ok and res then
					local moved = 0
					local function take(c: Instance)
						if c:IsA("Folder") or (c:IsA("Model") and c.Name == K.folder) then
							for _, c2 in ipairs(c:GetChildren()) do
								take(c2)
							end
						elseif isAsset(c) and not f:FindFirstChild(c.Name) then
							c.Parent = f
							moved += 1
						end
					end
					for _, c in ipairs(res:GetChildren()) do
						take(c)
					end
					res:Destroy()
					print(("[GearMeshes] %s pack %s: %d meshes loaded"):format(K.folder, tostring(id), moved))
				else
					warn(("[GearMeshes] could not load %s pack %s (must be owned by the game's creator): %s"):format(K.folder, tostring(id), tostring(res)))
				end
			end
		end
	end
end

return GearMeshes
