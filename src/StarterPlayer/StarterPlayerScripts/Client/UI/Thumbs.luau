-- Snipe for Monsters :: ViewportFrame monster thumbnails. One template model cached per (species, mutation).
-- v16: a thumbnail is an empty frame until it is about to scroll into view; then the pictures are filled in a few per
-- frame, and emptied again when they are scrolled far away. After that nothing in them changes, so the engine can keep
-- the drawn picture (only opts.spin moves). Small pictures use the low-triangle version of a 3D mesh if it has one,
-- and a silhouette loads no texture. opts.silhouette = true (black) or a Color3 (v19: flat shape in that colour). Opts: Now = true fills it at once (spin does too).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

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

local function template(s: number, m: number, small: boolean?): Model?
	local key = s * 16 + m + (if small then 0.5 else 0)
	local t = cache[key]
	if t ~= nil then
		return t or nil
	end
	local mb = getBuilder()
	local model: Model? = nil
	if mb and mb.Build then
		local ok, res = pcall(mb.Build, s, m, small)
		if ok and typeof(res) == "Instance" and res:IsA("Model") then
			model = res
		else
			warn("[UI] MonsterBuilder.Build failed for thumb", s, m, res)
		end
	end
	if model then
		if small then
			-- keep only the low-triangle version (none: the full template does for both)
			local far = {}
			for _, d in ipairs(model:GetChildren()) do
				if d:GetAttribute("FarT") ~= nil then
					table.insert(far, d)
				end
			end
			if #far == 0 then
				key = s * 16 + m
				cache[key + 0.5] = cache[key] or model
				if cache[key] then
					model:Destroy()
					return cache[key]
				end
			else
				for _, d in ipairs(model:GetChildren()) do
					if d:GetAttribute("MeshSkin") or d.Name == "MutationSkin" then
						d:Destroy()
					end
				end
			end
			for _, d in ipairs(far) do
				d.Transparency = d:GetAttribute("FarT")
			end
		end
		-- strip things a ViewportFrame cannot show anyway
		for _, d in ipairs(model:GetDescendants()) do
			pcall(CollectionService.RemoveTag, CollectionService, d, "Rainbow") -- (a picture stands still)
			if d:IsA("BasePart") then
				d.Anchored = true
			elseif d.Parent and (d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Beam") or d:IsA("Trail")) then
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

-- put the monster into its frame
local function fill(rec: any)
	rec.full = true
	local vpf = rec.view
	local tpl = if rec.s and rec.m then template(rec.s, rec.m, rec.small) else nil
	if not tpl then
		rec.stay = true
		Theme.Text({ Text = "?", Size = UDim2.fromScale(0.6, 0.6), Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5), Max = 60, Parent = vpf, ZIndex = vpf.ZIndex })
		return
	end
	local world = Instance.new("WorldModel")
	local clone = tpl:Clone()
	if typeof(rec.silhouette) == "Color3" then
		-- plain white shape under full ambient light: ImageColor3 alone gives the colour
		for _, d in ipairs(clone:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Color, d.Material, d.Reflectance = Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 0
			elseif d:IsA("Decal") then -- (Texture too)
				d:Destroy()
			end
		end
	end
	if rec.silhouette then
		for _, d in ipairs(clone:GetDescendants()) do -- all black anyway: don't download the texture
			if d:IsA("SurfaceAppearance") then
				d:Destroy()
			elseif d:IsA("MeshPart") then
				pcall(function()
					(d :: any).TextureID = ""
				end)
			end
		end
	end
	clone.Parent = world
	local cam = Instance.new("Camera")
	cam.FieldOfView = 32
	local ok, bcf, bsize = pcall(function()
		return clone:GetBoundingBox()
	end)
	local center = if ok then bcf.Position else Vector3.new(0, 3.5, 0)
	local radius = if ok then bsize.Magnitude * 0.5 else 5
	local pivot = clone:GetPivot()
	local dist = radius / math.tan(math.rad(cam.FieldOfView * 0.5)) * 0.92
	local dir0 = (pivot.LookVector - pivot.RightVector * 0.45 + Vector3.new(0, 0.32, 0)).Unit
	cam.CFrame = CFrame.lookAt(center + dir0 * dist, center)
	cam.Parent = vpf
	vpf.CurrentCamera = cam
	world.Parent = vpf
	rec.world, rec.cam, rec.center, rec.dir0, rec.dist = world, cam, center, dir0, dist
end

local function empty(rec: any)
	rec.full = false
	rec.view.CurrentCamera = nil
	rec.world:Destroy()
	rec.cam:Destroy()
	rec.world, rec.cam = nil, nil
end

----------------------------------------------------------------------------
-- filling in what can be seen
----------------------------------------------------------------------------
local FILL_TIME = 0.004 -- seconds per frame (at least one picture)
local AHEAD = 90 -- px before it scrolls into view
local waiting: { any } = {} -- every thumbnail that is still on a panel
local conn: any = nil
local frame = 0

-- the scrolling lists around it (they don't change while it exists)
local function scrollsOf(vpf: Instance): { any }
	local list = {}
	local p = vpf.Parent
	while p and not p:IsA("LayerCollector") do
		if p:IsA("ScrollingFrame") then
			table.insert(list, p)
		end
		p = p.Parent
	end
	return list
end

-- 0 = far outside its list, 1 = in between, 2 = visible or about to be
local function near(rec: any): number
	local v = rec.view
	rec.scrolls = rec.scrolls or scrollsOf(v)
	local out = 2
	for _, sc in ipairs(rec.scrolls) do
		local a, b, p, q = v.AbsolutePosition, v.AbsoluteSize, sc.AbsolutePosition, sc.AbsoluteSize
		local gap = math.max(p.Y - (a.Y + b.Y), a.Y - (p.Y + q.Y), p.X - (a.X + b.X), a.X - (p.X + q.X))
		if gap > math.max(q.X, q.Y) * 1.5 + AHEAD then
			return 0
		elseif gap > AHEAD then
			out = 1
		end
	end
	return out
end

local function step()
	frame += 1
	local t0 = os.clock()
	local built = 0
	for i = #waiting, 1, -1 do
		if not waiting[i].view.Parent then
			table.remove(waiting, i)
		end
	end
	for i, rec in ipairs(waiting) do
		if rec.stay then
			continue
		elseif not rec.full then
			if built > 0 and os.clock() - t0 > FILL_TIME then
				break
			end
			if near(rec) == 2 then
				built += 1
				local ok, err = pcall(fill, rec)
				if not ok then
					warn("[UI] thumbnail failed", rec.s, rec.m, err)
					rec.stay = true
				end
			end
		elseif (frame + i) % 30 == 0 and near(rec) == 0 then
			empty(rec)
		end
	end
	if #waiting == 0 and conn then
		conn:Disconnect()
		conn = nil
	end
end
Thumbs._Step = step
function Thumbs._Stats(): any
	local full = 0
	for _, rec in ipairs(waiting) do
		if rec.full then full += 1 end
	end
	return { items = #waiting, full = full, running = conn ~= nil }
end

-- opts: Parent, Size, Position, AnchorPoint, ZIndex, s, m, silhouette (bool), spin (bool), Name
function Thumbs.Make(opts: { [string]: any }): ViewportFrame
	local vpf = Instance.new("ViewportFrame")
	vpf.Name = opts.Name or "Thumb"
	vpf.BackgroundTransparency = 1
	vpf.Size = opts.Size or UDim2.fromScale(1, 1)
	vpf.Position = opts.Position or UDim2.new()
	vpf.AnchorPoint = opts.AnchorPoint or Vector2.zero
	vpf.ZIndex = opts.ZIndex or 1
	if typeof(opts.silhouette) == "Color3" then
		vpf.ImageColor3 = opts.silhouette
		vpf.Ambient = Color3.new(1, 1, 1)
		vpf.LightColor = Color3.new(0, 0, 0)
	elseif opts.silhouette then
		vpf.ImageColor3 = Color3.new(0, 0, 0)
		vpf.Ambient = Color3.new(0, 0, 0)
		vpf.LightColor = Color3.new(0, 0, 0)
		vpf.ImageTransparency = 0.15
	else
		vpf.Ambient = Color3.fromRGB(175, 175, 185)
		vpf.LightColor = Color3.fromRGB(255, 255, 255)
		vpf.LightDirection = Vector3.new(-0.6, -1, -0.8)
	end

	local rec: any = { view = vpf, s = opts.s, m = opts.m, silhouette = opts.silhouette, small = not opts.spin }
	if not (opts.spin or opts.Now) then
		if opts.Parent then vpf.Parent = opts.Parent end
		table.insert(waiting, rec)
		if not conn then conn = RunService.RenderStepped:Connect(step) end
		return vpf
	end
	fill(rec)
	local cam, center, dir0, dist = rec.cam, rec.center, rec.dir0, rec.dist
	if not cam then
		if opts.Parent then vpf.Parent = opts.Parent end
		return vpf
	end

	if opts.spin then
		local a = 0
		local spinConn
		spinConn = RunService.RenderStepped:Connect(function(dt)
			if not vpf.Parent then
				spinConn:Disconnect()
				return
			end
			a += dt * 0.8
			local dir = CFrame.Angles(0, a, 0):VectorToWorldSpace(dir0)
			cam.CFrame = CFrame.lookAt(center + dir * dist, center)
		end)
		vpf.Destroying:Connect(function()
			spinConn:Disconnect()
		end)
	end

	if opts.Parent then vpf.Parent = opts.Parent end
	return vpf
end

return Thumbs
