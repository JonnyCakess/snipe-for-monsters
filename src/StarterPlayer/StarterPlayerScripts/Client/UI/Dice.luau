-- Snipe for Monsters :: catch flow part 1 — luck dice + egg text (overlay on top of the 3D world, SFA style)
-- Dice.Play(parent, result, ctx?) yields until finished.
--   result.dice = { {type, value}, ... } (type indexes Config.Dice). Legacy: { value, ... } + result.diceType.
--   Empty dice (egg reward) -> straight to the egg phase.
-- The 3D egg / monster are staged by the CONTROLS side through ctx.Stage(stage, result): "egg" (a monster plops
-- the egg out, Client/EggShow), "settle" after EggShow.PoopLeft() seconds, "crack1".."crack3" EggShow.HatchTiming
-- (rarity) apart (crack sounds played here), then "hatch"; when no ctx.Stage exists a 2D egg is drawn as a
-- fallback. ctx comes from Dice.SetContext (Panels.Init) or arg 3.
-- Tap/click anywhere: during the dice -> jump to the final luck; during the egg plop -> jump to the settled egg;
-- during the cracks -> hatch now.
-- v3 (SFA): black cinematic letterbox bars ("CLICK TO SKIP" in the bottom bar), "Luck x1" with clovers top centre,
-- dice row across the middle with per-die "x5" pops coloured by die type, "LUCKY SNIPE!" rainbow banner,
-- egg text "[1 in 68]" + yellow "X36 LUCK!" + size word in its colour.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))

local New = Theme.New
local Dice = {}

local context: any = nil
function Dice.SetContext(c: any)
	context = c
end

-- pip cells (0..8, row-major 3x3) per face
local PIPS = {
	[1] = { 4 },
	[2] = { 2, 6 },
	[3] = { 2, 4, 6 },
	[4] = { 0, 2, 6, 8 },
	[5] = { 0, 2, 4, 6, 8 },
	[6] = { 0, 2, 3, 5, 6, 8 },
}
local CELL = { 0.25, 0.5, 0.75 }

-- skins: top, bottom, pip, outline
local SKIN = {
	{ "ffffff", "d6dbe3", "1a1a22", "1a1a22" }, -- Normal
	{ "ffd84a", "e89a10", "4a2a00", "4a2a00" }, -- Golden
	{ "ffffff", "ffffff", "1a1a22", "1a1a22" }, -- Rainbow (animated gradient)
	{ "5a238f", "1c0733", "e8d4ff", "0d0418" }, -- Void
	{ "44ff8f", "00994f", "062612", "062612" }, -- Glitch
}

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

function Dice.SizeSeq(z: number): ColorSequence?
	local _, seq = Kit.SizeStyle(z)
	return seq
end

-- letterbox bars (top + bottom). Returns bottom bar, its label
function Dice.Letterbox(layer: Instance, W: number, H: number, text: string, z: number, topInset: number?): (Frame, TextLabel)
	local bh = math.floor(math.clamp(H * 0.12, 48, 90))
	local th = math.floor(math.max(tonumber(topInset) or 0, math.clamp(H * 0.08, 34, 70)))
	local top = New("Frame", { Name = "BarTop", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, th), Size = UDim2.new(1, 400, 0, th + 300), ZIndex = z, Parent = layer })
	local bottom = New("Frame", { Name = "BarBottom", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, -bh), Size = UDim2.new(1, 400, 0, bh + 300), ZIndex = z, Parent = layer })
	local label = Theme.Text({ Name = "Hint", Text = text, Size = UDim2.fromOffset(360, math.min(22, bh - 16)), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, math.floor(bh / 2)), Max = 18, Stroke = 0, ZIndex = z + 1, Parent = bottom })
	return bottom, label
end

-- logical (pre-UIScale) size of a gui object
local function logicalSize(o: Instance): Vector2
	local abs = if o:IsA("GuiObject") then (o :: GuiObject).AbsoluteSize else Vector2.new(1000, 560)
	local s = 1
	local p: Instance? = o
	while p and not p:IsA("LayerCollector") do
		local sc = p:FindFirstChildOfClass("UIScale")
		if sc then s *= sc.Scale end
		p = p.Parent
	end
	if s <= 0 then s = 1 end
	local v = abs / s
	if v.X < 50 or v.Y < 50 then return Vector2.new(1000, 560) end
	return v
end

local function commas(n: number): string
	n = math.floor(n + 0.5)
	local out = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return out
end

local function numText(n: number): string
	if n < 1e9 then return commas(n) end
	return Config.Format(n)
end

-- normalise result.dice into { {t, v} }
local function readDice(result: any): { { t: number, v: number } }
	local out = {}
	local legacyType = tonumber(result.diceType) or 1
	if type(result.dice) == "table" then
		for _, d in ipairs(result.dice) do
			if type(d) == "table" then
				local t = tonumber(d.type or d.t or d[1]) or 1
				local v = tonumber(d.value or d.v or d[2]) or 1
				table.insert(out, { t = t, v = math.clamp(math.floor(v), 1, 6) })
			elseif tonumber(d) then
				table.insert(out, { t = legacyType, v = math.clamp(math.floor(tonumber(d) :: number), 1, 6) })
			end
		end
	end
	return out
end

-- free-size text (not scaled) so labels can sit in an auto-sized row
local function bigText(text: string, size: number, color: Color3?, stroke: number?, strokeColor: Color3?, z: number, parent: Instance?): TextLabel
	local t = Theme.Text({ Text = text, Size = UDim2.fromOffset(0, size + 8), Max = size, Stroke = stroke or 4, StrokeColor = strokeColor,
		Color = color, ZIndex = z })
	t.TextScaled = false
	t.TextSize = size
	t.AutomaticSize = Enum.AutomaticSize.X
	if parent then t.Parent = parent end
	return t
end

-- green four-leaf clover built from frames
local function clover(parent: Instance, size: number, order: number, z: number): Frame
	local f = New("Frame", { Name = "Clover", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), LayoutOrder = order, ZIndex = z, Parent = parent })
	local leaf = size * 0.46
	for _, p in ipairs({ { 0.3, 0.3 }, { 0.7, 0.3 }, { 0.3, 0.7 }, { 0.7, 0.7 } }) do
		local l = New("Frame", { Name = "Leaf", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromOffset(leaf, leaf), Rotation = 45, ZIndex = z, Parent = f })
		Theme.Corner(l, UDim.new(0.45, 0))
		Theme.Stroke(l, 2.5, hex("0d3a12"), true)
		Theme.Gradient(l, hex("8dff6a"), hex("27b32f"), 90)
	end
	local mid = New("Frame", { Name = "Mid", BackgroundColor3 = hex("27b32f"), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(leaf * 0.55, leaf * 0.55), Rotation = 45, ZIndex = z + 1, Parent = f })
	Theme.Corner(mid, 3)
	return f
end

----------------------------------------------------------------------------
-- one chunky pixel-style die
----------------------------------------------------------------------------
local function makeDie(parent: Instance, diceType: number, size: number, anim: { any })
	local die, face, setFace = Kit.DieArt(parent, diceType, size, nil, Vector2.new(0.5, 0.5), 4, { Value = math.random(1, 6) })
	local grad = face:FindFirstChildOfClass("UIGradient")
	if diceType == 3 and grad then
		table.insert(anim, function(t)
			grad.Offset = Vector2.new(math.sin(t * 2.2) * 0.35, math.cos(t * 2.2) * 0.35)
		end)
	elseif diceType == 4 then
		local glow = New("Frame", { Name = "Glow", BackgroundColor3 = hex("9b4dff"), BackgroundTransparency = 0.6, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.35, 1.35), ZIndex = 3, Parent = die })
		Theme.Corner(glow, UDim.new(0.3, 0))
		table.insert(anim, function(t)
			glow.BackgroundTransparency = 0.6 + 0.2 * math.sin(t * 6)
		end)
	elseif diceType == 5 and grad then
		local base = grad.Color
		local alt1 = ColorSequence.new(hex("ff3df2"), hex("7a00ff"))
		local alt2 = ColorSequence.new(hex("00f0ff"), hex("0077aa"))
		local nextAt = 0
		table.insert(anim, function(t)
			if t < nextAt then return end
			nextAt = t + 0.05 + math.random() * 0.12
			local r = math.random()
			grad.Color = if r < 0.12 then alt1 elseif r < 0.22 then alt2 else base
		end)
	elseif diceType == 2 and grad then
		table.insert(anim, function(t)
			grad.Offset = Vector2.new(0, 0.08 * math.sin(t * 4))
		end)
	end
	return die, Theme.ScaleOf(die), setFace
end

-- "x5" pop label coloured by die type
local function popLabel(layer: Instance, text: string, diceType: number, size: number, x: number, y: number): TextLabel
	local lbl = Theme.Text({ Name = "DieValue", Text = text, Size = UDim2.fromOffset(size * 1.4, size * 0.62), AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(x, y), Max = math.floor(size * 0.6), Stroke = 4, StrokeColor = hex("1a1020"), Color = Color3.new(1, 1, 1), ZIndex = 9,
		Parent = layer })
	if diceType == 3 then
		local g = Instance.new("UIGradient")
		g.Color = Theme.RainbowSeq()
		g.Parent = lbl
	else
		local c = Kit.DiceTint[diceType] or Color3.new(1, 1, 1)
		if diceType == 1 then
			Theme.Gradient(lbl, hex("ffffff"), hex("d6c8ff"), 90)
		else
			Theme.Gradient(lbl, Theme.Lighter(c, 0.45), c, 90)
		end
	end
	Theme.Pop(lbl, 0.3, 0.3)
	return lbl
end

----------------------------------------------------------------------------
-- egg (built from frames). Returns holder, setCrack(stage 0..3)
----------------------------------------------------------------------------
local function makeEgg(parent: Instance, color: Color3, size: number, z: number)
	local w, h = size, size * 1.27
	local holder = New("Frame", { Name = "Egg", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), ZIndex = z, Parent = parent })
	-- pivot frame so rotation wobbles around the bottom-ish
	local light, dark = Theme.Lighter(color, 0.45), Theme.Darker(color, 0.62)
	local function shapes(pad: number, col: Color3?, zz: number, gradient: boolean)
		local list = {}
		-- bottom: big circle
		local bot = New("Frame", { Name = "Bottom", BackgroundColor3 = col or Color3.new(1, 1, 1), BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, pad), Size = UDim2.fromOffset(w + pad * 2, w + pad * 2),
			ZIndex = zz, Parent = holder })
		Theme.Corner(bot, UDim.new(1, 0))
		-- top: narrower tall rounded cap
		local topW = w * 0.78 + pad * 2
		local cap = New("Frame", { Name = "Top", BackgroundColor3 = col or Color3.new(1, 1, 1), BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -pad), Size = UDim2.fromOffset(topW, h * 0.78 + pad * 2),
			ZIndex = zz, Parent = holder })
		Theme.Corner(cap, UDim.new(1, 0))
		table.insert(list, bot)
		table.insert(list, cap)
		if gradient then
			for _, f in ipairs(list) do
				local g = Instance.new("UIGradient")
				-- map the whole egg height onto each piece so the shading is continuous
				g.Color = ColorSequence.new(light, dark)
				g.Rotation = 90
				g.Parent = f
			end
		end
		return list
	end
	shapes(5, Theme.Ink, z, false) -- outline
	shapes(0, nil, z + 1, true)
	-- spots
	local spots = {
		{ 0.30, 0.55, 0.20 }, { 0.68, 0.40, 0.14 }, { 0.62, 0.74, 0.17 }, { 0.42, 0.28, 0.10 }, { 0.22, 0.80, 0.09 },
	}
	for _, sp in ipairs(spots) do
		local f = New("Frame", { Name = "Spot", BackgroundColor3 = Theme.Lighter(color, 0.75), BackgroundTransparency = 0.25, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(sp[1], sp[2]), Size = UDim2.fromOffset(w * sp[3], w * sp[3] * 0.85),
			ZIndex = z + 2, Parent = holder })
		Theme.Corner(f, UDim.new(1, 0))
	end
	-- shine
	local shine = New("Frame", { Name = "Shine", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.35, BorderSizePixel = 0,
		Position = UDim2.fromScale(0.22, 0.12), Size = UDim2.fromOffset(w * 0.16, h * 0.24), Rotation = 18, ZIndex = z + 3, Parent = holder })
	Theme.Corner(shine, UDim.new(1, 0))

	-- cracks: zig-zag polylines of thin frames
	local function line(x1, y1, x2, y2, zz)
		local dx, dy = (x2 - x1) * w, (y2 - y1) * h
		local len = math.sqrt(dx * dx + dy * dy)
		local f = New("Frame", { Name = "Crack", BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((x1 + x2) * 0.5 * w, (y1 + y2) * 0.5 * h), Size = UDim2.fromOffset(len + 3, math.max(3, w * 0.035)),
			Rotation = math.deg(math.atan2(dy, dx)), ZIndex = zz, Visible = false, Parent = holder })
		Theme.Corner(f, 2)
		return f
	end
	local stages = {
		{ { 0.08, 0.50 }, { 0.22, 0.42 }, { 0.32, 0.55 } },
		{ { 0.32, 0.55 }, { 0.45, 0.44 }, { 0.58, 0.57 } },
		{ { 0.58, 0.57 }, { 0.72, 0.45 }, { 0.82, 0.56 }, { 0.94, 0.48 } },
	}
	local crackFrames = {}
	for si, pts in ipairs(stages) do
		crackFrames[si] = {}
		for i = 1, #pts - 1 do
			table.insert(crackFrames[si], line(pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2], z + 4))
		end
	end
	local function setCrack(n: number)
		for si, list in ipairs(crackFrames) do
			for _, f in ipairs(list) do
				f.Visible = si <= n
			end
		end
	end
	return holder, setCrack
end

----------------------------------------------------------------------------
-- main
----------------------------------------------------------------------------
-- egg timing shared with the 3D scene (Client/EggShow): seconds left of the plop, crack gap, last crack -> burst
local eggShowMod: any = nil
local function eggTiming(rarity: number): (number, number, number)
	if eggShowMod == nil then
		local ok, mod = pcall(function()
			local client = script.Parent and script.Parent.Parent
			local m = client and client:FindFirstChild("EggShow")
			return if m then require(m :: any) else nil
		end)
		eggShowMod = if ok and type(mod) == "table" then mod else false
	end
	local poop, gap, final = 0, 0.5, 0.3
	if eggShowMod then
		local ok, p = pcall(eggShowMod.PoopLeft)
		if ok then poop = tonumber(p) or 0 end
		local ok2, g, f = pcall(eggShowMod.HatchTiming, rarity)
		if ok2 then
			gap = tonumber(g) or gap
			final = tonumber(f) or final
		end
	end
	return math.clamp(poop, 0, 4), math.clamp(gap, 0.2, 1), math.clamp(final, 0.1, 1)
end

local function stage(ctx: any, name: string, result: any): boolean
	if ctx and type(ctx.Stage) == "function" and (type(ctx.HasStage) ~= "function" or ctx.HasStage()) then
		local ok, err = pcall(ctx.Stage, name, result)
		if not ok then warn("[UI] Stage '" .. name .. "' failed:", err) end
		return true
	end
	return false
end

function Dice.Play(parent: Instance, result: any, ctxArg: any?)
	if type(result) ~= "table" then return end
	local ctx = ctxArg or context
	local dice = readDice(result)
	local L = logicalSize(parent)
	local W, H = L.X, L.Y
	if ctx and tonumber(ctx.W) and tonumber(ctx.H) then
		W, H = ctx.W, ctx.H
	end

	-- world stays visible: only a slight darken
	local layer = New("TextButton", {
		Name = "DiceLayer",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.fromRGB(8, 6, 20),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
		Parent = parent,
	})
	Theme.Tween(layer, 0.2, { BackgroundTransparency = 0.92 })

	local skip = false
	local clickAt = 0
	layer.Activated:Connect(function()
		if os.clock() - clickAt < 0.15 then return end
		clickAt = os.clock()
		skip = true
	end)
	local function wait(t: number)
		local t0 = os.clock()
		while not skip and os.clock() - t0 < t and layer.Parent do
			RunService.RenderStepped:Wait()
		end
	end

	local anim: { (number) -> () } = {}
	local t0 = os.clock()
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		for _, fn in ipairs(anim) do
			pcall(fn, t)
		end
	end)

	local topInset = (ctx and tonumber(ctx.topInset)) or 0
	local barTopH = math.floor(math.max(topInset, math.clamp(H * 0.08, 34, 70)))
	local barBotH = math.floor(math.clamp(H * 0.12, 48, 90))
	local _, skipLabel = Dice.Letterbox(layer, W, H, "CLICK TO SKIP", 20, topInset)
	local _ = skipLabel

	-- "LUCKY SNIPE!" rainbow banner (lucky charge consumed for this catch)
	if result.lucky then
		local ban = Theme.Text({ Name = "LuckyBanner", Text = "LUCKY SNIPE!", Size = UDim2.fromOffset(math.min(W - 20, 640), 52), AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, barTopH + 4), Max = 46, Stroke = 4.5, StrokeColor = hex("1a1020"), ZIndex = 8, Parent = layer })
		local g = Instance.new("UIGradient")
		g.Color = Theme.RainbowSeq()
		g.Parent = ban
		table.insert(anim, function(t)
			g.Offset = Vector2.new(math.sin(t * 2.5) * 0.25, 0)
		end)
		Theme.Pop(ban, 0.35, 0.3)
		Theme.Sound("lucky_on")
	end
	local headY = barTopH + (if result.lucky then 58 else 12)

	-- body runs protected so the full-screen TextButton layer + RenderStepped connection are always cleaned up
	local okBody, errBody = pcall(function()
	------------------------------------------------------------------ dice
	if #dice > 0 then
		local n = #dice
		-- luck header: clover  Luck x1  clover
		local fs = math.floor(math.clamp(H * 0.075, 34, 56))
		local head = New("Frame", { Name = "LuckHead", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, headY), Size = UDim2.fromOffset(W, fs + 16), ZIndex = 6, Parent = layer })
		New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = head })
		Kit.Clover(head, math.floor(fs * 0.8), nil, nil, 6, 1)
		local luckWord = bigText("Luck", fs, Color3.new(1, 1, 1), 4, hex("1a1020"), 7, head)
		luckWord.LayoutOrder = 2
		local value = bigText("x1", fs, Color3.new(1, 1, 1), 4, hex("1a1020"), 7, head)
		value.LayoutOrder = 3
		Kit.Clover(head, math.floor(fs * 0.8), nil, nil, 6, 4)
		local valueScale = Theme.ScaleOf(value)
		Theme.Pop(head, 0.3, 0.5)

		-- dice row (lower middle)
		local perRow = if n > 6 and W < 820 then math.ceil(n / 2) else n
		local rows = math.ceil(n / perRow)
		local gap = 18
		local size = math.floor(math.clamp((math.min(W - 40, 980) - gap * (perRow - 1)) / perRow, 50, 96))
		local rowY = math.floor(H * (if rows > 1 then 0.44 else 0.52))
		local _ = barBotH
		local ds = {}
		for i, d in ipairs(dice) do
			local r = (i - 1) // perRow
			local inRow = math.min(perRow, n - r * perRow)
			local k = (i - 1) % perRow
			local x = W * 0.5 + (k - (inRow - 1) / 2) * (size + gap)
			local y = rowY + r * (size + gap + 40)
			local die, scale, setFace = makeDie(layer, d.t, size, anim)
			die.Position = UDim2.fromOffset(x, y)
			die.Visible = false
			ds[i] = { die = die, scale = scale, setFace = setFace, v = d.v, t = d.t, x = x, y = y, landed = false, size = size }
		end

		local shown = 1
		local valueGrad: UIGradient? = nil
		local tier = 0
		local function setValue(v: number, pop: number)
			shown = v
			value.Text = "x" .. numText(v)
			-- small values white; big values coloured (lavender -> gold -> rainbow)
			local want = if v >= 10000 then 3 elseif v >= 1000 then 2 elseif v >= 50 then 1 else 0
			if want ~= tier then
				tier = want
				if valueGrad then valueGrad:Destroy() end
				local g = Instance.new("UIGradient")
				g.Rotation = if want == 3 then 0 else 90
				if want == 3 then
					g.Color = Theme.RainbowSeq()
					table.insert(anim, function(t)
						if g.Parent then g.Offset = Vector2.new(math.sin(t * 2) * 0.3, 0) end
					end)
				elseif want == 2 then
					g.Color = ColorSequence.new(hex("fff27a"), hex("ffb21a"))
				else
					g.Color = ColorSequence.new(hex("ffffff"), hex("c9a6ff"))
				end
				g.Parent = value
				valueGrad = g
			end
			valueScale.Scale = pop
			-- luck counter tick: higher pitch for bigger luck
			Theme.Sound("luck_tick", 1 + math.clamp(math.log10(math.max(v, 1)) * 0.18, 0, 1.2))
			Theme.Tween(valueScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end
		local function popValue(d)
			popLabel(layer, "x" .. d.v, d.t, d.size, d.x, d.y - d.size * 0.55)
		end
		local function land(d, instant: boolean)
			d.landed = true
			if d.tw then d.tw:Cancel() end
			if d.tw2 then d.tw2:Cancel() end
			d.die.Visible = true
			d.setFace(d.v)
			d.die.Position = UDim2.fromOffset(d.x, d.y)
			d.die.Rotation = math.random(-9, 9)
			if not instant then
				d.scale.Scale = 1.3
				Theme.Tween(d.scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			else
				d.scale.Scale = 1
			end
			popValue(d)
		end
		local function tumble(d)
			d.die.Visible = true
			d.die.Position = UDim2.fromOffset(d.x + math.random(-60, 60), d.y - H * 0.45)
			d.die.Rotation = math.random(-200, 200)
			d.scale.Scale = 0.6
			d.tw = Theme.Tween(d.die, 0.32, { Position = UDim2.fromOffset(d.x, d.y), Rotation = math.random(-9, 9) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			d.tw2 = Theme.Tween(d.scale, 0.32, { Scale = 1 })
			local tEnd = os.clock() + 0.32
			while os.clock() < tEnd and not skip do
				d.setFace(math.random(1, 6))
				Theme.Sound("dice_roll")
				task.wait(0.06)
			end
		end

		wait(0.35)
		local product = 1
		for di, d in ipairs(ds) do
			if skip then break end
			tumble(d)
			if skip then break end
			land(d, false)
			Theme.Sound("dice_land", 1 + (di - 1) * 0.05)
			-- special dice: Golden (2) chime, Rainbow / Void / Glitch (3+) sparkle
			if d.t >= 3 then
				Theme.Sound("dice_rainbow")
			elseif d.t == 2 then
				Theme.Sound("dice_gold")
			end
			product *= d.v
			setValue(product, 1.3)
			wait(0.32)
		end
		-- end state
		product = 1
		for _, d in ipairs(ds) do
			if not d.landed then land(d, true) end
			product *= d.v
		end
		local total = tonumber(result.luck) or product * (if result.lucky then 3 else 1)
		if total ~= shown then
			setValue(total, 1.45)
		end
		skip = false
		wait(if result.lucky then 1.0 else 0.8)
		-- clear dice
		for _, d in ipairs(ds) do
			Theme.Tween(d.scale, 0.18, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		end
		Theme.Tween(Theme.ScaleOf(head), 0.18, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.2)
		for _, ch in ipairs(layer:GetChildren()) do
			if ch:IsA("GuiObject") and string.sub(ch.Name, 1, 3) ~= "Bar" then ch:Destroy() end
		end
	end
	skip = false

	------------------------------------------------------------------ egg
	local p = if type(result.pet) == "table" then result.pet else nil
	local sp = p and Config.Species and Config.Species[p.s]
	if p and sp then
		local rar = Config.Rarities[sp.rarity] or Config.Rarities[1]
		local color = (rar and rar.color) or Color3.new(1, 1, 1)
		local staged = stage(ctx, "egg", result)
		local egg, setCrack, eggScale = nil, nil, nil
		if not staged then
			-- fallback 2D egg (no 3D stage available)
			local eggSize = math.floor(math.clamp(H * 0.3, 120, 200))
			local holder = New("Frame", { Name = "EggStage", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(eggSize * 1.6, eggSize * 1.6), ZIndex = 3, Parent = layer })
			local glow = New("Frame", { Name = "Glow", BackgroundColor3 = color, BackgroundTransparency = 0.6, BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = holder })
			Theme.Corner(glow, UDim.new(1, 0))
			egg, setCrack = makeEgg(holder, color, eggSize, 5)
			setCrack(0)
			eggScale = Theme.ScaleOf(egg)
			eggScale.Scale = 0.2
			Theme.Tween(eggScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end

		local z = tonumber(p.z) or 1
		local sizeDef = Config.Sizes and Config.Sizes[z]
		local sizeWord = string.upper(sizeDef and sizeDef.name or "NORMAL")
		local okOdds, odds = pcall(function()
			return tonumber(result.odds) or Config.Odds(p)
		end)
		local oddsN = if okOdds and odds then odds else 1
		-- "[1 in 68]" (lavender-white with dark stroke) at the top
		local oddsMax = math.floor(math.clamp(H * 0.1, 40, 72))
		local oddsL = Theme.Text({ Name = "Odds", Text = "[1 in " .. numText(oddsN) .. "]", Size = UDim2.fromOffset(math.min(W - 20, 760), oddsMax + 12),
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, barTopH + 10), Max = oddsMax, Stroke = 5,
			StrokeColor = hex("1a1030"), Color = Color3.new(1, 1, 1), ZIndex = 10, Parent = layer })
		Theme.Gradient(oddsL, hex("ffffff"), hex("c9b8ff"), 90)
		Theme.Pop(oddsL, 0.35, 0.3)
		-- size word at the bottom (above the bar), optional yellow "X36 LUCK!" above it
		local sizeMax = math.floor(math.clamp(H * 0.085, 34, 62))
		local sizeY = H - barBotH - 8
		if z > 1 then
			local c3, seq, rainbow = Kit.SizeStyle(z)
			local word = Theme.Text({ Name = "SizeWord", Text = sizeWord, Size = UDim2.fromOffset(math.min(W - 20, 600), sizeMax + 10), AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 0, sizeY), Max = sizeMax, Stroke = 4.5, StrokeColor = hex("10142a"), Color = c3, ZIndex = 10, Parent = layer })
			if rainbow then
				word.RichText = true
				word.Text = Kit.RainbowRich(sizeWord)
				word.TextColor3 = Color3.new(1, 1, 1)
			elseif seq then
				word.TextColor3 = Color3.new(1, 1, 1)
				local g = Instance.new("UIGradient")
				g.Color = seq
				g.Rotation = 90
				g.Parent = word
			end
			Theme.Pop(word, 0.35, 0.3)
			sizeY -= sizeMax + 8
		end
		local luckN = tonumber(result.luck) or 1
		if luckN >= 2 then
			local lk = Theme.Text({ Name = "LuckWord", Text = "X" .. numText(luckN) .. " LUCK!", Size = UDim2.fromOffset(math.min(W - 20, 400), 30),
				AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, sizeY), Max = 26, Stroke = 3.5, StrokeColor = hex("2a1a00"),
				Color = hex("ffe14d"), ZIndex = 10, Parent = layer })
			Theme.Pop(lk, 0.35, 0.3)
		end

		if egg and setCrack and eggScale then
			-- 2D fallback: wobble + crack
			for i = 1, 3 do
				if skip then break end
				for _ = 1, 2 do
					if skip then break end
					Theme.Tween(egg, 0.08, { Rotation = 6 + i * 4 }, Enum.EasingStyle.Sine)
					wait(0.08)
					Theme.Tween(egg, 0.08, { Rotation = -(6 + i * 4) }, Enum.EasingStyle.Sine)
					wait(0.08)
				end
				setCrack(i)
				Theme.Sound("egg_crack", 0.9 + i * 0.12)
				wait(0.22)
			end
			egg.Rotation = 0
			Theme.Tween(eggScale, 0.14, { Scale = 1.35 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.14)
		else
			-- 3D egg (Cinematic + EggShow): the monster plops the egg out (tap = jump to the settled egg), then
			-- three cracks while it wobbles harder (tap = hatch now), a final rumble, then the burst
			local poop, gap, final = eggTiming(tonumber(sp.rarity) or 1)
			if poop > 0 then
				wait(poop)
				skip = false
			end
			stage(ctx, "settle", result)
			for i = 1, 3 do
				wait(gap)
				if skip then break end
				stage(ctx, "crack" .. i, result)
				Theme.Sound("egg_crack", 0.9 + i * 0.12)
			end
			if not skip then wait(final) end
		end
		skip = true -- stop popups
		stage(ctx, "hatch", result)
		Theme.Sound("egg_hatch")
		-- the 3D scene has its own world flash + brick burst: keep the screen flash light so it stays visible
		local flash = New("Frame", { Name = "HatchFlash", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = if staged then 0.45 else 0.1, BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1), ZIndex = 50, Parent = parent })
		Theme.Tween(flash, 0.55, { BackgroundTransparency = 1 })
		task.delay(0.6, function()
			flash:Destroy()
		end)
	end
	end)

	skip = true -- stops the size popups loop
	conn:Disconnect()
	layer:Destroy()
	if not okBody then
		error(errBody, 0)
	end
end

return Dice
