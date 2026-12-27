-- ModelImport (v15): picks up 3D models imported with Studio's File > Import 3D, wherever they were left, and files
-- them into MonsterMeshes / GunMeshes / DummyMeshes / EggMeshes, so nobody has to drag, rename or turn anything.
--
-- PACK MODELS (tools/blender/pack_models.py): each MeshPart is named "SFM_<kind>_<name>" (M monster, G gun, D dummy,
--   E egg, P lane prop such as SFM_P_Z01_CloverTree, see PropKit) and comes with three tiny marker parts "<name>_MO", "_MF", "_MU" (origin, one unit to the FRONT, one unit
--   UP), plus "<name>_LO" if the pack was made with FAR=<triangles>: the cheap version shown from far away (same
--   place, same texture; it becomes the part "Far" of the filed model). The markers tell exactly how the importer turned the model, so it is set upright facing -Z even if it fell over.
-- SINGLE MODELS: a Model or MeshPart named "S008_Clovergeist", or an import still called "Scene" whose MeshPart has
--   such a name. Used the way it was imported.
-- Only names of these exact forms are touched; everything else in the Workspace is left alone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModelImport = {}
local FOLDERS = { M = "MonsterMeshes", G = "GunMeshes", D = "DummyMeshes", E = "EggMeshes", P = "PropMeshes" }
local MARKS = { MO = true, MF = true, MU = true } -- (LO = the optional low-detail copy of a monster, see file())

local function folder(kind: string): Instance
	local name = FOLDERS[kind]
	local f = ReplicatedStorage:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = ReplicatedStorage
	end
	return f :: Instance
end

-- "SFM_M_S008_Clovergeist_MF" -> "M", "S008_Clovergeist", "MF"
function ModelImport.Parse(name: string): (string?, string?, string?)
	local kind, rest = string.match(name, "^SFM_([MGDEP])_(.+)$")
	if not kind then
		return nil, nil, nil
	end
	local base, mark = string.match(rest, "^(.+)_(M[OFU])$")
	if mark and MARKS[mark] then
		return kind, base, mark
	end
	local lowOf = string.match(rest, "^(.+)_LO$")
	if lowOf then
		return kind, lowOf, "LO"
	end
	return kind, rest, nil
end

local function file(kind: string, name: string, body: BasePart, low: BasePart?, unit: number?)
	local f = folder(kind)
	local old = f:FindFirstChild(name)
	if old and not low and kind == "M" and body:FindFirstChildWhichIsA("Bone", true) then
		-- a mesh with bones (PROJECT TITAN) comes without its far-away version: the one of the old import stays
		local far, was = old:FindFirstChild("Far"), old:FindFirstChild("Body")
		if far and was then
			local k = body.Size.Magnitude / was.Size.Magnitude
			far.Size *= k
			far.CFrame = CFrame.new(far.Position * k) * far.CFrame.Rotation
			low = far :: BasePart
			low.Parent = nil
		end
	end
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = name
	if unit then -- size of one Blender unit after the import (props keep their modelled size, see PropKit.Make)
		model:SetAttribute("Unit", unit)
	end
	body.Name = "Body"
	body.Anchored = true
	body.Parent = model
	if low and kind == "M" then
		low.Name = "Far"
		low.Anchored = true
		low.Parent = model
	end
	model.Parent = f
end

-- roots: where to look (default: the Workspace and the five folders). Returns how many models were filed.
function ModelImport.Adopt(roots: { Instance }?): number
	local found: { [string]: any } = {}
	local singles: { { name: string, inst: BasePart } } = {}
	local list = roots
	if not list then
		list = { workspace }
		for _, name in pairs(FOLDERS) do
			local f = ReplicatedStorage:FindFirstChild(name)
			if f then
				table.insert(list, f)
			end
		end
	end
	for _, root in ipairs(list :: { Instance }) do
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("MeshPart") then
				local kind, name, mark = ModelImport.Parse(d.Name)
				if kind and name then
					local key = kind .. ":" .. name
					local e = found[key]
					if not e then
						e = { kind = kind, name = name }
						found[key] = e
					end
					e[mark or "body"] = d
				elseif root == workspace then
					local n = if string.match(d.Name, "^S%d%d%d_") then d.Name
						elseif d.Parent and string.match(d.Parent.Name, "^S%d%d%d_") then d.Parent.Name
						else nil
					if n then
						table.insert(singles, { name = n, inst = d })
					end
				end
			end
		end
	end
	local count = 0
	local husks: { [Instance]: boolean } = {}
	for _, e in pairs(found) do
		local body: BasePart? = e.body
		if body then
			local o, f, u = e.MO, e.MF, e.MU
			if o and f and u then
				local look = f.Position - o.Position
				local up = u.Position - o.Position
				if look.Magnitude > 1e-4 and up.Magnitude > 1e-4 then
					e.unit = if e.kind == "P" then look.Magnitude else nil
					look, up = look.Unit, up.Unit
					local right = look:Cross(up)
					if right.Magnitude > 0.5 then
						local basis = CFrame.fromMatrix(Vector3.zero, right.Unit, up, -look)
						local fix = basis:Inverse() * CFrame.new(-o.Position)
						body.CFrame = fix * body.CFrame
						if e.LO then
							e.LO.CFrame = fix * e.LO.CFrame
						end
					end
				end
			end
			if body.Parent then
				husks[body.Parent] = true
			end
			if e.LO and e.LO.Parent then
				husks[e.LO.Parent] = true
			end
			file(e.kind, e.name, body, e.LO, e.unit)
			count += 1
		end
		if e.LO and (not body or e.kind ~= "M") then
			e.LO:Destroy()
		end
		for m in pairs(MARKS) do
			if e[m] then
				e[m]:Destroy()
			end
		end
	end
	for _, s in ipairs(singles) do
		if s.inst.Parent then
			husks[s.inst.Parent] = true
		end
		file("M", s.name, s.inst)
		count += 1
	end
	-- remove the empty import wrappers ("Scene" models)
	for h in pairs(husks) do
		local cur: Instance? = h -- Studio nests them: "Scene" > "<name>_Node" > MeshPart
		while cur and cur:IsA("Model") and cur ~= workspace and #cur:GetChildren() == 0 do
			local up = cur.Parent
			cur:Destroy()
			cur = up
		end
	end
	if count > 0 then
		print(("[ModelImport] %d imported 3D models ready"):format(count))
		local boned, lost = 0, {}
		for _, e in pairs(found) do
			local b: any = e.kind == "M" and e.body
			if b and b:FindFirstChildWhichIsA("Bone", true) then
				boned += 1
			elseif b then
				local ok, skinned = pcall(function()
					return b.HasSkinnedMesh
				end)
				if ok and skinned then
					table.insert(lost, e.name)
				end
			end
		end
		if boned > 0 then
			print(("[ModelImport] %d monsters with bones"):format(boned))
		end
		if #lost > 0 then
			warn("[ModelImport] skinned, but their bones are somewhere else: " .. table.concat(lost, ", "))
		end
	end
	return count
end

return ModelImport
