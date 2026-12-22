-- Snipe for Monsters :: tiny part / gui construction helpers used by PlotService, Decor, Atmosphere.
-- All world parts are Anchored, CanTouch=false, CanQuery=false (client raycasts stay cheap).

local Build = {}
Build.Font = Enum.Font.FredokaOne

local function toColor(c: any): Color3
	if typeof(c) == "string" then
		return Color3.fromHex(c)
	elseif typeof(c) == "Color3" then
		return c
	end
	return Color3.new(1, 1, 1)
end
Build.color = toColor

function Build.make(className: string, props: { [string]: any }?, parent: Instance?): any
	local inst = Instance.new(className)
	if props then
		for k, v in pairs(props) do
			(inst :: any)[k] = v
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

-- opts: collide, shadow, shape ("Ball"|"Cylinder"|"Wedge"|"Corner"), transparency, reflectance, name,
--       studs (true = studded top face, "all" = every face; use Plastic/SmoothPlastic)
function Build.part(parent: Instance?, size: Vector3, cf: CFrame, color: any, material: Enum.Material?, opts: { [string]: any }?): BasePart
	local o = opts or {}
	local shape = o.shape
	local p: BasePart
	if shape == "Wedge" then
		p = Instance.new("WedgePart")
	elseif shape == "Corner" then
		p = Instance.new("CornerWedgePart")
	else
		local pp = Instance.new("Part")
		if shape == "Ball" then
			pp.Shape = Enum.PartType.Ball
		elseif shape == "Cylinder" then
			pp.Shape = Enum.PartType.Cylinder
		end
		p = pp
	end
	p.Anchored = true
	p.CanCollide = o.collide == true
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = if o.shadow == nil then true else (o.shadow == true)
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material or Enum.Material.SmoothPlastic
	p.Color = toColor(color)
	p.Size = size
	p.CFrame = cf
	if o.transparency then
		p.Transparency = o.transparency
	end
	if o.reflectance then
		p.Reflectance = o.reflectance
	end
	if o.name then
		p.Name = o.name
	end
	-- Lego look: studs on the top face (studs = true) or on ALL SIX faces (studs = "all"). v8 (SPEC8): a studded
	-- part is always Plastic (classic LEGO stud texture; SmoothPlastic / no material is upgraded to Plastic).
	if o.studs then
		if material == nil or material == Enum.Material.SmoothPlastic then
			p.Material = Enum.Material.Plastic
		end
		p.TopSurface = Enum.SurfaceType.Studs
		if o.studs == "all" then
			p.BottomSurface = Enum.SurfaceType.Studs
			p.FrontSurface = Enum.SurfaceType.Studs
			p.BackSurface = Enum.SurfaceType.Studs
			p.LeftSurface = Enum.SurfaceType.Studs
			p.RightSurface = Enum.SurfaceType.Studs
		end
	end
	if parent then
		p.Parent = parent
	end
	return p
end

local function withShape(opts: { [string]: any }?, shape: string): { [string]: any }
	local o = {}
	if opts then
		for k, v in pairs(opts) do
			o[k] = v
		end
	end
	o.shape = shape
	return o
end

function Build.ball(parent, d: number, cf: CFrame, color, material, opts)
	return Build.part(parent, Vector3.new(d, d, d), cf, color, material, withShape(opts, "Ball"))
end

-- vertical cylinder: cf = centre (orientation of cf's Y axis becomes the cylinder axis)
function Build.vcyl(parent, h: number, d: number, cf: CFrame, color, material, opts)
	return Build.part(parent, Vector3.new(h, d, d), cf * CFrame.Angles(0, 0, math.pi / 2), color, material, withShape(opts, "Cylinder"))
end

-- cylinder whose axis is cf's X axis
function Build.cyl(parent, len: number, d: number, cf: CFrame, color, material, opts)
	return Build.part(parent, Vector3.new(len, d, d), cf, color, material, withShape(opts, "Cylinder"))
end

function Build.wedge(parent, size: Vector3, cf: CFrame, color, material, opts)
	return Build.part(parent, size, cf, color, material, withShape(opts, "Wedge"))
end

-- ellipsoid (Block part + built-in Sphere SpecialMesh, no asset ids)
function Build.blob(parent, size: Vector3, cf: CFrame, color, material, opts)
	local p = Build.part(nil, size, cf, color, material, opts)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	p.Parent = parent
	return p
end

-- v5: world SurfaceGuis are lit like the parts they sit on (LightInfluence = 1); v4's 0 made them neon/flat.
function Build.surfaceGui(part: BasePart, face: Enum.NormalId, pps: number?): SurfaceGui
	return Build.make("SurfaceGui", {
		Face = face,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = pps or 40,
		LightInfluence = 1,
		AlwaysOnTop = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, part)
end

function Build.label(parent: Instance, text: string, color: any, pos: UDim2, size: UDim2, stroke: number?): TextLabel
	local l = Build.make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Build.Font,
		Text = text,
		TextColor3 = toColor(color),
		TextScaled = true,
		Position = pos,
		Size = size,
	}, parent)
	Build.make("UIStroke", {
		Thickness = stroke or 3,
		Color = Color3.new(0, 0, 0),
		LineJoinMode = Enum.LineJoinMode.Round,
	}, l)
	return l
end

-- BillboardGui sized in studs
function Build.billboard(parent: Instance, w: number, h: number, offset: Vector3, maxDist: number?): BillboardGui
	return Build.make("BillboardGui", {
		Size = UDim2.fromScale(w, h),
		StudsOffset = offset,
		MaxDistance = maxDist or 120,
		AlwaysOnTop = false,
		LightInfluence = 0,
		ResetOnSpawn = false,
	}, parent)
end

-- v8 (SPEC8: no checkerboards anywhere): kept only for API compatibility, builds NOTHING and returns 0.
-- Use one solid Plastic part with studs = "all" instead.
function Build.checker(_parent: Instance, _cf: CFrame, _w: number, _d: number, _nx: number, _nz: number, _color: any, _material: Enum.Material?, _studs: boolean?): number
	return 0
end

-- darker/lighter shade of a colour (amount -1..1)
function Build.shade(c: any, amount: number): Color3
	local col = toColor(c)
	if amount < 0 then
		return col:Lerp(Color3.new(0, 0, 0), -amount)
	end
	return col:Lerp(Color3.new(1, 1, 1), amount)
end

-- invisible anchored part carrying a ProximityPrompt with the attributes clients read
function Build.prompt(parent: Instance, cf: CFrame, action: string, plotIndex: number, actionText: string, objectText: string, slot: number?, dist: number?): (ProximityPrompt, BasePart)
	local holder = Build.part(parent, Vector3.new(1, 1, 1), cf, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, {
		transparency = 1, shadow = false, name = "Prompt_" .. action .. (if slot then tostring(slot) else ""),
	})
	local pr = Build.make("ProximityPrompt", {
		ActionText = actionText,
		ObjectText = objectText,
		HoldDuration = 0,
		MaxActivationDistance = dist or 12,
		RequiresLineOfSight = false,
		KeyboardKeyCode = Enum.KeyCode.E,
		Style = Enum.ProximityPromptStyle.Custom, -- v9e: drawn by the client (Client/PromptUI.luau): small, fixed size
	}, holder)
	pr:SetAttribute("Action", action)
	pr:SetAttribute("PlotIndex", plotIndex)
	if slot then
		pr:SetAttribute("Slot", slot)
	end
	return pr, holder
end

----------------------------------------------------------------------------
-- v3 add-only helpers
----------------------------------------------------------------------------
-- rounded GUI frame (radius = UDim scale 0..0.5), optional dark outline
function Build.frame(parent: Instance, color: any, pos: UDim2, size: UDim2, radius: number?, stroke: number?, strokeColor: any?): Frame
	local f = Build.make("Frame", {
		BackgroundColor3 = toColor(color),
		BorderSizePixel = 0,
		Position = pos,
		Size = size,
	}, parent)
	if radius and radius > 0 then
		Build.make("UICorner", { CornerRadius = UDim.new(radius, 0) }, f)
	end
	if stroke and stroke > 0 then
		Build.make("UIStroke", {
			Thickness = stroke,
			Color = if strokeColor then toColor(strokeColor) else Color3.fromHex("1a1410"),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, f)
	end
	return f
end

-- invisible, anchored, non-colliding, non-queryable marker part (tutorial arrow targets etc.)
function Build.anchor(parent: Instance, name: string, cf: CFrame): BasePart
	return Build.part(parent, Vector3.new(1, 1, 1), cf, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, {
		transparency = 1, shadow = false, name = name,
	})
end

-- block-voxel tree: square trunk + 2-3 stacked studded block canopies (no spheres)
function Build.voxelTree(parent: Instance, cf: CFrame, s: number?, leaf: any?, trunk: any?)
	local k = s or 1
	local lc = toColor(leaf or "3fcf2a")
	local tc = trunk or "7a4a26"
	Build.part(parent, Vector3.new(2, 7, 2) * k, cf * CFrame.new(0, 3.5 * k, 0), tc, Enum.Material.Plastic, { collide = true, studs = "all" })
	Build.part(parent, Vector3.new(10, 4, 10) * k, cf * CFrame.new(0, 8.5 * k, 0), lc, Enum.Material.Plastic, { studs = "all" })
	Build.part(parent, Vector3.new(7, 3, 7) * k, cf * CFrame.new(0.6 * k, 12 * k, -0.4 * k), Build.shade(lc, 0.08), Enum.Material.Plastic, { studs = "all" })
	Build.part(parent, Vector3.new(4, 2, 4) * k, cf * CFrame.new(-0.4 * k, 14.5 * k, 0.3 * k), Build.shade(lc, 0.14), Enum.Material.Plastic, { studs = "all" })
end

----------------------------------------------------------------------------
-- v8 (SPEC8: LEGO studs, no checkerboards): Build.checkerGui is a harmless NO-OP kept for API compatibility.
-- It returns a disabled, EMPTY SurfaceGui that is never parented (so nothing is drawn and nothing is added to the
-- part). Callers may still set properties on the returned object.
----------------------------------------------------------------------------
function Build.checkerGui(_part: BasePart, face: Enum.NormalId, _nu: number, _nv: number, _tint: any, _alpha: number, _phase: number?, _v0: number?, _v1: number?, _pps: number?): SurfaceGui
	local g = Instance.new("SurfaceGui")
	g.Name = "CheckerDisabled"
	g.Face = face
	g.Enabled = false
	return g
end

return Build
