-- Snipe for Monsters :: "Guns" (Gun Shop window: horizontal row of tall rarity cards, exactly like SFA).
-- The Robux "Shop" lives in PanelRobux.luau (M.Shop/M.ShopSig are forwarded there for compatibility).
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Art = require(script.Parent:WaitForChild("ShopArt"))

local Config = Kit.Config
local Store = Kit.Store
local New = Theme.New

local M = {}

local Z = 4

local function cashNow(): number
	local ok, v = pcall(Store.Cash)
	return if ok and tonumber(v) then v else 0
end

----------------------------------------------------------------------------
-- Guns ("Gun Shop": horizontal row of tall rarity cards, like SFA)
----------------------------------------------------------------------------
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local gunTemplates: { [number]: any } = {}
local modelKit: any = nil

local function gunTemplate(i: number): Model?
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

local function gunView(parent: Instance, i: number, color: Color3, size: UDim2, pos: UDim2, z: number)
	local vpf = New("ViewportFrame", { Name = "GunView", BackgroundTransparency = 1, Size = size, Position = pos, AnchorPoint = Vector2.new(0.5, 0.5),
		Ambient = Color3.fromRGB(190, 190, 200), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-0.5, -1, -0.7), ZIndex = z, Parent = parent })
	local tpl = gunTemplate(i)
	if not tpl then
		-- fallback silhouette
		local function part(px, py, sx, sy, col, rot)
			local f = New("Frame", { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(px, py), Size = UDim2.fromScale(sx, sy), Rotation = rot or -20, ZIndex = z, Parent = vpf })
			Theme.Corner(f, 3)
			Theme.Stroke(f, 2, Theme.Ink, true)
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
	cam.FieldOfView = 30
	cam.Parent = vpf
	vpf.CurrentCamera = cam
	local ok, bcf, bsize = pcall(function()
		return m:GetBoundingBox()
	end)
	local center = if ok then bcf.Position else Vector3.zero
	local sz = if ok then bsize else Vector3.new(4, 1, 1)
	-- look perpendicular to the longest horizontal axis, tilted so the gun sits diagonally
	local dir = if sz.X >= sz.Z then Vector3.new(0.15, 0.2, 1) else Vector3.new(1, 0.2, 0.15)
	local radius = math.max(sz.X, sz.Y, sz.Z) * 0.5
	local dist = radius / math.tan(math.rad(cam.FieldOfView * 0.5)) * 1.05
	cam.CFrame = CFrame.lookAt(center + dir.Unit * dist, center) * CFrame.Angles(0, 0, math.rad(-22))
	return vpf
end

-- snapshot: gun = equipped index, guns = { bool per gun } (authoritative), ownedGuns = highest owned index
local function owns(snap: any, i: number): boolean
	local gun = tonumber(snap.gun) or 1
	if i == gun then return true end
	local t = snap.guns
	if type(t) == "table" then
		local v = t[i]
		if v == nil then v = t[tostring(i)] end
		if v ~= nil then return v == true end
	end
	local hi = tonumber(snap.ownedGuns)
	if hi then return i <= hi end
	return i < gun
end

function M.GunsSig(snap: any): string
	local cash = cashNow()
	local parts = { tostring(snap.gun) }
	for i, g in ipairs(Config.Guns) do
		table.insert(parts, (if owns(snap, i) then "o" else "") .. (if cash >= (tonumber(g.cost) or 0) then "1" else "0"))
	end
	return table.concat(parts, ",")
end

function M.Guns(content: Frame, snap: any, c: any, api: any)
	local cw, ch = c.cw, c.ch
	local gun = tonumber(snap.gun) or 1
	local cash = cashNow()

	local scroll = New("ScrollingFrame", {
		Name = "Cards",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = Color3.fromHex("5a606c"),
		HorizontalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		ElasticBehavior = Enum.ElasticBehavior.Always,
		ZIndex = Z,
		Parent = content,
	})
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
	New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 4), Parent = scroll })
	-- mouse wheel scrolls the row on PC
	scroll.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			scroll.CanvasPosition = Vector2.new(math.max(0, scroll.CanvasPosition.X - input.Position.Z * 120), 0)
		end
	end)

	local cardH = math.max(240, ch - 22)
	local cardW = math.floor(math.clamp((cw - 12 - 2 * 12) / 3, 170, 250))
	if cw < 520 then cardW = math.floor(math.clamp((cw - 12 - 12) / 2, 150, 240)) end

	-- v13: premium cards (ShopArt.CardShell: shadow, rim light, slowly turning sunburst, gloss) on a toned-down rarity
	-- tint so the action button is the brightest block: green = buy, red = can't afford, white = equip, blue = equipped.
	local anim = Art.Animator(scroll)
	for i, g in ipairs(Config.Guns) do
		local cost = tonumber(g.cost) or 0
		local owned = owns(snap, i)
		local can = cash >= cost
		local r = Kit.GunRarity(i)
		local rar = Kit.Rarity(r)
		local rcol = Kit.RarityColor(r)
		if r == 7 then rcol = Color3.fromHex("3a3a44") end -- Secret (black) card would be unreadable
		local equipped = i == gun
		local top, bottom = Theme.CardTint(rcol, 0.5)
		local slot = New("Frame", { Name = "Gun" .. i, BackgroundTransparency = 1, Size = UDim2.fromOffset(cardW, cardH), LayoutOrder = i, ZIndex = Z, Parent = scroll })
		local body = Art.CardShell(slot, UDim2.new(1, 0, 1, -6), UDim2.fromOffset(0, 2), Z, { Top = top, Bottom = bottom, Anim = anim,
			Phase = i * 23, RayAlpha = 0.8, RayCY = 0.42, Radius = 12, Stroke = if equipped then 4 else 3.5,
			StrokeColor = if equipped then Color3.new(1, 1, 1) else Kit.Ink })
		local card = body
		if equipped then
			-- dark outer ring around the white highlight
			local ring = Kit.Box(slot, UDim2.new(1, 8, 1, 2), UDim2.fromOffset(-4, -2), Z, { Radius = 15, Transparency = 1 })
			Theme.Stroke(ring, 3, Kit.Ink, true)
		end
		-- rarity colour band along the top (rarity colour language, kept thin so it never competes with the CTA)
		local band = Kit.Box(card, UDim2.new(1, -16, 0, 5), UDim2.new(0.5, 0, 0, 5), Z + 3, { Name = "RarityBand", Anchor = Vector2.new(0.5, 0),
			Radius = UDim.new(1, 0), Color = rcol })
		if rar.rainbow or rar.color2 then
			band.BackgroundColor3 = Color3.new(1, 1, 1)
			New("UIGradient", { Color = if rar.rainbow then Theme.RainbowSeq() else ColorSequence.new(rar.color, rar.color2), Parent = band })
		end
		Theme.Text({ Name = "Name", Text = tostring(g.name or "?"), Size = UDim2.new(1, -14, 0, 32), Position = UDim2.new(0.5, 0, 0, 12),
			AnchorPoint = Vector2.new(0.5, 0), Max = 28, Stroke = 3.5, ZIndex = Z + 4, Parent = card })
		local rl = Theme.Text({ Name = "Rarity", Text = tostring(rar.name or "?"), Size = UDim2.new(1, -14, 0, 18), Position = UDim2.new(0.5, 0, 0, 42),
			AnchorPoint = Vector2.new(0.5, 0), Max = 16, Stroke = 2.5, ZIndex = Z + 4, Parent = card })
		if rar.rainbow or rar.color2 then pcall(Kit.RarityLabel, rl, r) end -- plain white on the light card, gradient only for Cosmic+
		local gcol = if typeof(g.color) == "Color3" then g.color else rcol
		local topY, bottomUsed = 62, 50 + 12 + 38 + 8
		local viewH = cardH - 6 - topY - bottomUsed
		gunView(card, i, gcol, UDim2.fromOffset(cardW + 10, math.max(60, viewH)), UDim2.new(0.5, 0, 0, topY + viewH / 2), Z + 3)
		if owned and not equipped then
			Art.Chip(card, "OWNED", UDim2.fromOffset(64, 20), UDim2.new(1, -8, 0, topY + 2), Z + 5, { Anchor = Vector2.new(1, 0), Max = 12 })
		end
		-- dice pill (dark glass)
		local pill = Kit.Box(card, UDim2.new(1, -18, 0, 34), UDim2.new(0.5, 0, 1, -(50 + 12 + 6)), Z + 3, { Name = "DicePill", Anchor = Vector2.new(0.5, 1),
			Radius = 10, Stroke = 2.5, Top = Color3.fromHex("2a2f44"), Bottom = Color3.fromHex("161927"), Transparency = 0.08 })
		local dl = Kit.HList(pill, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 3, Z + 4, "Center")
		local dice = Kit.GunDice(i)
		local slots = math.max(1, #dice + (if Kit.GunScope(i) then 1 else 0))
		local ds = math.clamp(math.floor((cardW - 40) / slots) - 3, 12, 22)
		for k, t in ipairs(dice) do
			Kit.DieArt(dl, tonumber(t) or 1, ds, nil, nil, Z + 4, { Flat = true, Order = k, Value = 6 })
		end
		if Kit.GunScope(i) then
			Kit.ScopeIcon(dl, ds, 100, Z + 4)
		end
		-- wide button: EQUIPPED blue / EQUIP white / price green (affordable) or red
		local text, color, fn
		if equipped then
			text, color, fn = "EQUIPPED", "info", nil
		elseif owned then
			text, color, fn = "EQUIP", "white", function() api.Action("EquipGun", i) end
		elseif can then
			text, color, fn = if cost <= 0 then "FREE" else Kit.Money(cost), "buy", function() api.Action("BuyGun", i) end
		else
			text, color, fn = Kit.Money(cost), "cant", function() api.Toast("Not enough cash!", Theme.FailRed) end
		end
		local b = Kit.Button({ Parent = card, Name = "Action", Color = color, Text = text, Max = 24, Size = UDim2.new(1, -18, 0, 44), Radius = 10,
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), ZIndex = Z + 5, OnClick = fn })
		if color == "buy" then
			-- the one CTA on the card: sweeping shine
			Art.Shine(b.Btn, UDim.new(0, 10), Z + 6, anim, { Alpha = 0.55, Period = 3.2, Sweep = 0.8, Phase = i * 0.4 })
		end
	end
	if c.firstBuild then
		local target = math.max(0, (gun - 2) * (cardW + 12))
		task.defer(function()
			task.wait()
			if scroll.Parent then
				scroll.CanvasPosition = Vector2.new(target, 0)
			end
		end)
	end
	return scroll
end

-- compatibility: the "Shop" window is the Robux shop now
local okR, PanelRobux = pcall(function()
	return require(script.Parent:WaitForChild("PanelRobux") :: any)
end)
if okR and type(PanelRobux) == "table" then
	M.Shop = PanelRobux.Shop
	M.ShopSig = PanelRobux.ShopSig
end

return M
