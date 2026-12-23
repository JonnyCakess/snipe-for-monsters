-- Snipe for Monsters :: v20 picture of a gun (the real model in a ViewportFrame): Gun Shop cards and hotbar slot 1.
-- Make(parent, gunIndex, color, w, h, pos, z) -> ViewportFrame.  Version() changes when 3D guns arrive: rebuild then.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(script.Parent:WaitForChild("Theme"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local New = Theme.New

local GunView = {}

local gunTemplates: { [number]: any } = {}
local modelKit: any = nil

-- the 3D guns arrive in this folder (imports are filed when the server starts, maybe after the first picture was made)
local function meshCount(): number
	local f = ReplicatedStorage:FindFirstChild("GunMeshes")
	return if f then #f:GetChildren() else 0
end
local builtWith = 0

local function gunTemplate(i: number): Model?
	local n = meshCount()
	if n ~= builtWith then
		builtWith = n
		table.clear(gunTemplates)
	end
	local t = gunTemplates[i]
	if t ~= nil then return t or nil end
	if modelKit == nil then
		local ok, mk = pcall(function()
			return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelKit", 5) :: ModuleScript)
		end)
		modelKit = if ok and type(mk) == "table" then mk else false
	end
	local model: Model? = nil
	if modelKit and modelKit.BuildBlaster then
		local ok, tool = pcall(modelKit.BuildBlaster, i)
		if ok and typeof(tool) == "Instance" then
			local m = Instance.new("Model")
			m.Name = "GunThumb"
			for _, ch in ipairs(tool:GetChildren()) do
				ch.Parent = m
			end
			tool:Destroy()
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Anchored = true
				elseif d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Sound") or d:IsA("Script") or d:IsA("LocalScript")
					or d:IsA("Beam") or d:IsA("Trail") or d:IsA("BillboardGui") then
					d:Destroy()
				end
			end
			if #m:GetChildren() > 0 then
				model = m
			else
				m:Destroy()
			end
		end
	end
	gunTemplates[i] = model or false
	return model
end

-- distance and centre at which the whole gun fits a picture of w x h, seen through `rot` (camera rotation)
local function fitGun(m: Model, rot: CFrame, fov: number, aspect: number): (Vector3, number)
	local R, U, L = rot.RightVector, rot.UpVector, rot.LookVector
	local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and (p.Transparency or 0) < 0.95 then
			local cf, s = p.CFrame, p.Size * 0.5
			for x = -1, 1, 2 do
				for y = -1, 1, 2 do
					for z = -1, 1, 2 do
						local w = cf * Vector3.new(x * s.X, y * s.Y, z * s.Z)
						for k, v in ipairs({ w:Dot(R), w:Dot(U), w:Dot(L) }) do
							lo[k], hi[k] = math.min(lo[k], v), math.max(hi[k], v)
						end
					end
				end
			end
		end
	end
	if lo[1] == math.huge then return Vector3.zero, 10 end
	local mid = R * ((lo[1] + hi[1]) / 2) + U * ((lo[2] + hi[2]) / 2) + L * ((lo[3] + hi[3]) / 2)
	local half = math.max((hi[2] - lo[2]) / 2, (hi[1] - lo[1]) / 2 / aspect)
	return mid, half / math.tan(math.rad(fov / 2)) + (hi[3] - lo[3]) / 2
end

function GunView.Make(parent: Instance, i: number, color: Color3, w: number, h: number, pos: UDim2, z: number)
	local vpf = New("ViewportFrame", { Name = "GunView", BackgroundTransparency = 1, Size = UDim2.fromOffset(w, h), Position = pos, AnchorPoint = Vector2.new(0.5, 0.5),
		Ambient = Color3.fromRGB(176, 176, 190), LightColor = Color3.fromRGB(255, 250, 238), ZIndex = z, Parent = parent })
	local tpl = gunTemplate(i)
	if not tpl then
		-- fallback silhouette
		local function part(px, py, sx, sy, col, rot)
			local f = New("Frame", { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(px, py), Size = UDim2.fromScale(sx, sy), Rotation = rot or -20, ZIndex = z, Parent = vpf })
			Theme.Corner(f, 3)
			Theme.Stroke(f, 2, Gloss.Ink(color), true)
		end
		part(0.62, 0.40, 0.5, 0.06, Theme.Darker(color, 0.6))
		part(0.45, 0.5, 0.5, 0.14, color)
		part(0.33, 0.64, 0.1, 0.2, Theme.Darker(color, 0.75), -5)
		return vpf
	end
	local world = Instance.new("WorldModel")
	world.Parent = vpf
	local m = tpl:Clone()
	m.Parent = world
	local cam = Instance.new("Camera")
	cam.FieldOfView = 26
	cam.Parent = vpf
	vpf.CurrentCamera = cam
	local ok, _, bsize = pcall(function()
		return m:GetBoundingBox()
	end)
	local sz = if ok then bsize else Vector3.new(4, 1, 1)
	-- look perpendicular to the longest horizontal axis, tilted so the gun sits diagonally and its muzzle leaves the card
	local dir = (if sz.X >= sz.Z then Vector3.new(0.22, 0.26, 1) else Vector3.new(1, 0.26, 0.22)).Unit
	local rot = CFrame.lookAt(Vector3.zero, -dir) * CFrame.Angles(0, 0, math.rad(-24))
	local center, dist = fitGun(m, rot, cam.FieldOfView, w / h)
	cam.CFrame = rot + (center - rot.LookVector * dist * 1.04)
	-- key light from the upper left, like the shop items
	vpf.LightDirection = rot.RightVector * 0.45 - rot.UpVector * 0.7 + rot.LookVector * 0.75
	return vpf
end

function GunView.Version(): number
	return meshCount()
end

return GunView
