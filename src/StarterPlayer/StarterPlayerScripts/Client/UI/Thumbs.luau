-- Snipe for Monsters :: ViewportFrame monster thumbnails. One template model cached per (species, mutation).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Theme = require(script.Parent:WaitForChild("Theme"))

local Thumbs = {}

local builder: any = nil -- nil = not tried, false = unavailable
local cache: { [number]: any } = {} -- key -> Model | false

local function getBuilder()
	if builder == nil then
		local ok, mod = pcall(function()
			return require(Shared:WaitForChild("MonsterBuilder", 10) :: ModuleScript)
		end)
		builder = if ok and type(mod) == "table" then mod else false
		if builder == false then
			warn("[UI] MonsterBuilder unavailable for thumbnails")
		end
	end
	return builder or nil
end

local function template(s: number, m: number): Model?
	local key = s * 16 + m
	local t = cache[key]
	if t ~= nil then
		return t or nil
	end
	local mb = getBuilder()
	local model: Model? = nil
	if mb and mb.Build then
		local ok, res = pcall(mb.Build, s, m)
		if ok and typeof(res) == "Instance" and res:IsA("Model") then
			model = res
		else
			warn("[UI] MonsterBuilder.Build failed for thumb", s, m, res)
		end
	end
	if model then
		-- strip things a ViewportFrame cannot show anyway
		for _, d in ipairs(model:GetDescendants()) do
			if d.Parent and (d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Beam") or d:IsA("Trail")) then
				d:Destroy()
			end
		end
		pcall(function()
			model:PivotTo(CFrame.new())
		end)
	end
	cache[key] = model or false
	return model
end

Thumbs.Template = template

-- opts: Parent, Size, Position, AnchorPoint, ZIndex, s, m, silhouette (bool), spin (bool), Name
function Thumbs.Make(opts: { [string]: any }): ViewportFrame
	local vpf = Instance.new("ViewportFrame")
	vpf.Name = opts.Name or "Thumb"
	vpf.BackgroundTransparency = 1
	vpf.Size = opts.Size or UDim2.fromScale(1, 1)
	vpf.Position = opts.Position or UDim2.new()
	vpf.AnchorPoint = opts.AnchorPoint or Vector2.zero
	vpf.ZIndex = opts.ZIndex or 1
	if opts.silhouette then
		vpf.ImageColor3 = Color3.new(0, 0, 0)
		vpf.Ambient = Color3.new(0, 0, 0)
		vpf.LightColor = Color3.new(0, 0, 0)
		vpf.ImageTransparency = 0.15
	else
		vpf.Ambient = Color3.fromRGB(175, 175, 185)
		vpf.LightColor = Color3.fromRGB(255, 255, 255)
		vpf.LightDirection = Vector3.new(-0.6, -1, -0.8)
	end

	local tpl = if opts.s and opts.m then template(opts.s, opts.m) else nil
	if not tpl then
		Theme.Text({ Text = "?", Size = UDim2.fromScale(0.6, 0.6), Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5), Max = 60, Parent = vpf, ZIndex = vpf.ZIndex })
		if opts.Parent then vpf.Parent = opts.Parent end
		return vpf
	end

	local world = Instance.new("WorldModel")
	world.Parent = vpf
	local clone = tpl:Clone()
	clone.Parent = world

	local cam = Instance.new("Camera")
	cam.FieldOfView = 32
	cam.Parent = vpf
	vpf.CurrentCamera = cam

	local ok, bcf, bsize = pcall(function()
		return clone:GetBoundingBox()
	end)
	local center = if ok then bcf.Position else Vector3.new(0, 3.5, 0)
	local radius = if ok then bsize.Magnitude * 0.5 else 5
	local pivot = clone:GetPivot()
	local dist = radius / math.tan(math.rad(cam.FieldOfView * 0.5)) * 0.92
	local dir0 = (pivot.LookVector - pivot.RightVector * 0.45 + Vector3.new(0, 0.32, 0)).Unit
	cam.CFrame = CFrame.lookAt(center + dir0 * dist, center)

	if opts.spin then
		local a = 0
		local conn
		conn = RunService.RenderStepped:Connect(function(dt)
			if not vpf.Parent then
				conn:Disconnect()
				return
			end
			a += dt * 0.8
			local dir = CFrame.Angles(0, a, 0):VectorToWorldSpace(dir0)
			cam.CFrame = CFrame.lookAt(center + dir * dist, center)
		end)
		vpf.Destroying:Connect(function()
			conn:Disconnect()
		end)
	end

	if opts.Parent then vpf.Parent = opts.Parent end
	return vpf
end

return Thumbs
