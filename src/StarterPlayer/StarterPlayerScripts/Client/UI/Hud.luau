-- Snipe for Monsters :: HUD v3 — copies Snipe For Animals frame by frame (research/sfa/*.jpg|png, REFERENCE.md "HUD")
-- BASE  : top centre tutorial objective ("SHOOT A MONSTER!") · left Shop + Index · right paw (My Animals) · top right
--         LUCKY SNIPE card · bottom left red range + gear / money stack + cash · bottom right "NEXT WEATHER EVENT IN
--         17:53" · bottom centre custom hotbar (Hotbar.luau).
-- TRAIN : top centre RANGE stack (crosshair + "RANGE: 10.1K", "NEXT: FOREST" in the biome colour, dark pill bar with red
--         fill "23 / 25") · purple 2X TRAIN circle · top-left "+15 ⊕ / shot" · red LEAVE bottom centre.
-- SNIPE : black outside a big circle with a dark teal rim, black cross lines with a centre gap, "SHOOT A MONSTER!" top
--         centre, left zoom control (W keycap / ZOOM IN, red bar + crosshair knob, S keycap / ZOOM OUT), touch SHOOT, LEAVE.
--         v6: the zoom bar shows the scope TRAVEL fraction down the lane (knob at the bottom = lane start), biome pill
--         under the header, no name/rarity pile under the crosshair (only TOO FAR!).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Store = require(script.Parent.Parent:WaitForChild("Store"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))
local Hotbar = require(script.Parent:WaitForChild("Hotbar"))

local New = Theme.New
local Hud = {}

local C: any = Config
local ctx: any
local E: { [string]: any } = {} -- element refs
local mode = "base"
local scoped = false
local hiddenBy: { [string]: boolean } = {} -- top-centre stack hidden by (caught banner, unlock popup, ...)
local cine = false -- in-world catch cinematic running (Hud.SetCinematic)
local clockT = 0
local lastRange: number? = nil

local RED = Theme.HudRed
local RED_HEX = Theme.HudRedHex

-- training top stack geometry (design units)
local TOP_W = 340
local TOP_H = 102
local T2 = 80 -- 2X TRAIN circle

-- 2X TRAIN bubble pop-up (train mode only): appears every Config.Train2x.popupEvery s for popupShow s
local t2Shown = false
local t2PopNext: number? = nil -- clockT of the next pop-up
local objSeen = false -- an objective text has been shown (no "step done" sound for the first one)
local lastLuckyReady: boolean? = nil
local t2PopHide = 0 -- clockT when the shown bubble pops out
local t2AnimUntil = 0 -- no idle pulse while the pop-in tween runs
local t2Tween: Tween? = nil

-- zoom slider state (v6: travel fraction 0..1 down the lane, knob at the bottom = 0 = lane start)
local zoomFrac = 0
local ZOOM_STEP = 0.15 -- W/S keycap click (touch "+"/"-") step
local curBiome: number? = nil -- biome the scope camera is in (Hud.SetBiome)
local refreshBiomePill: () -> () -- forward declaration (defined next to Hud.SetBiome)
local dragInput: InputObject? = nil

----------------------------------------------------------------------------
-- helpers
----------------------------------------------------------------------------
local function isTouch(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		or UserInputService:GetLastInputType() == Enum.UserInputType.Touch
end

local function hasKeyboard(): boolean
	return UserInputService.KeyboardEnabled and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch
end

local function noInput(o: GuiObject)
	pcall(function()
		o.Active = false
	end)
	pcall(function()
		(o :: any).Interactable = false
	end)
end

local function topHidden(): boolean
	return next(hiddenBy) ~= nil
end

-- text label with a fixed height that grows horizontally (for icon + text rows)
local function autoText(opts: { [string]: any }): TextLabel
	local t = Theme.Text(opts)
	t.TextScaled = false
	t.TextSize = opts.TextSize or 30
	t.AutomaticSize = Enum.AutomaticSize.X
	t.Size = UDim2.fromOffset(0, opts.Height or 36)
	return t
end

local function hexOf(c: Color3): string
	return "#" .. c:ToHex()
end

local function pressFx(btn: GuiButton, scaleObj: Instance)
	local sc = Theme.ScaleOf(scaleObj)
	btn.MouseButton1Down:Connect(function()
		Theme.Tween(sc, 0.06, { Scale = 0.9 })
	end)
	local function up()
		Theme.Tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end
	btn.MouseButton1Up:Connect(up)
	btn.MouseLeave:Connect(up)
end

-- SFA left-side square: dark rounded backing, thin green rim, big icon, mixed-case caption under the icon
local function squareButton(parent, name, caption, glyph, size, onClick)
	local holder = New("Frame", { Name = name, BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Size = UDim2.fromOffset(size, size),
		ZIndex = 2, Parent = parent })
	Theme.Corner(holder, 14)
	local btn = New("TextButton", { Name = "Btn", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ZIndex = 3, Parent = holder })
	Theme.Corner(btn, 11)
	Theme.Stroke(btn, 2.5, Color3.fromHex("43d65a"), true)
	Theme.Gradient(btn, Color3.fromHex("2f4a3a"), Color3.fromHex("16201c"), 90)
	local isz = math.floor(size * 0.74)
	Widgets.Icon(glyph, btn, UDim2.fromOffset(isz, math.floor(isz * 40 / 44)), UDim2.new(0.5, 0, 0, math.floor(size * 0.0)), Vector2.new(0.5, 0), 4)
	Theme.Text({ Name = "Caption", Text = caption, Size = UDim2.new(1, 6, 0, math.floor(size * 0.32)), Position = UDim2.new(0.5, 0, 1, 1),
		AnchorPoint = Vector2.new(0.5, 1), Max = 24, Stroke = 3, ZIndex = 8, Parent = btn })
	pressFx(btn, holder)
	btn.Activated:Connect(function()
		Theme.Sound("click")
		task.spawn(onClick)
	end)
	return holder
end

----------------------------------------------------------------------------
-- builders
----------------------------------------------------------------------------
-- BASE: tutorial objective (big white caps, thick dark stroke)
local function buildObjective(hud)
	E.objective = Theme.Text({ Name = "Objective", Text = "", Size = UDim2.fromOffset(640, 40), AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 56), Max = 36, Stroke = 4, ZIndex = 3, Visible = false, Parent = hud })
	noInput(E.objective)
end

-- TRAIN: RANGE / NEXT / bar
local function buildTop(hud)
	local top = New("Frame", { Name = "Top", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(TOP_W, TOP_H), ZIndex = 2, Visible = false, Parent = hud })
	noInput(top)
	E.top = top
	E.topScale = Theme.ScaleOf(top)

	-- line 1: crosshair + RANGE: <red number>
	local row = New("Frame", { Name = "RangeRow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 42), ZIndex = 2, Parent = top })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	local ic = Widgets.Icon("crosshair", row, UDim2.fromOffset(40, 36), nil, nil, 3)
	ic.LayoutOrder = 1
	E.rangeText = autoText({ Name = "Range", Text = "RANGE: 0", TextSize = 36, Height = 42, Stroke = 3.5, ZIndex = 3, LayoutOrder = 2, Parent = row })
	E.rangeText.RichText = true
	-- "x2 0:12" while the 2X TRAIN boost runs, just right of the RANGE line
	E.t2Timer = Theme.Text({ Name = "Train2xTimer", Text = "", Size = UDim2.fromOffset(110, 28), AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(1, 6, 0, 21), Max = 24, Stroke = 3, Color = Color3.fromHex("d79bff"), XAlign = "Left", ZIndex = 3,
		Visible = false, Parent = top })
	noInput(E.t2Timer)

	-- line 2: NEXT: <BIOME in its ground colour>
	E.nextText = Theme.Text({ Name = "Next", Text = "NEXT:", Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 42),
		Max = 26, Stroke = 3, ZIndex = 3, Parent = top })
	E.nextText.RichText = true

	-- line 3: near-black pill with red fill growing from the left, "23 / 25"
	local track = New("Frame", { Name = "RangeBar", BackgroundColor3 = Color3.fromHex("1d1d26"), BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 73), Size = UDim2.new(1, 0, 0, 27), ZIndex = 2, Parent = top })
	Theme.Corner(track, UDim.new(1, 0))
	Theme.Stroke(track, 3, Color3.fromHex("0b0b10"), true)
	local clip = New("Frame", { Name = "FillClip", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(1, -6, 1, -6), ZIndex = 3, Parent = track })
	local fill = New("Frame", { Name = "Fill", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(0, 1),
		ZIndex = 3, Parent = clip })
	Theme.Corner(fill, UDim.new(1, 0))
	Theme.Gradient(fill, Color3.fromHex("ff6b6b"), Color3.fromHex("d42a2a"), 90)
	E.fill = fill
	E.progText = Theme.Text({ Name = "BarText", Text = "", Size = UDim2.new(1, -24, 1, -8), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Max = 18, Stroke = 2.5, ZIndex = 5, Parent = track })
end

-- TRAIN: "+15 ⊕ / shot" top left
local function buildPerShot(hud)
	local row = New("Frame", { Name = "PerShot", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 64), Size = UDim2.fromOffset(0, 34),
		ZIndex = 2, Visible = false, Parent = hud })
	row.AutomaticSize = Enum.AutomaticSize.X
	noInput(row)
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	E.perShot = row
	E.perShotNum = autoText({ Name = "Gain", Text = "+1", TextSize = 28, Height = 34, Stroke = 3, Color = RED, ZIndex = 3, LayoutOrder = 1, Parent = row })
	local ic = Widgets.Icon("crosshair", row, UDim2.fromOffset(30, 27), nil, nil, 3)
	ic.LayoutOrder = 2
	autoText({ Name = "Per", Text = "/ shot", TextSize = 28, Height = 34, Stroke = 3, ZIndex = 3, LayoutOrder = 3, Parent = row })
end

local function buildTrain2x(hud)
	local holder = New("Frame", { Name = "Train2x", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.62, 0.4), Size = UDim2.fromOffset(T2, T2), ZIndex = 3, Visible = false, Parent = hud })
	E.t2 = holder
	E.t2Scale = Theme.ScaleOf(holder)
	local ring = New("Frame", { Name = "Outline", BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = holder })
	Theme.Corner(ring, UDim.new(1, 0))
	local btn = New("TextButton", { Name = "Btn", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
		Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ZIndex = 4, Parent = holder })
	Theme.Corner(btn, UDim.new(1, 0))
	E.t2Grad = Theme.Gradient(btn, Color3.fromHex("c06bff"), Color3.fromHex("7a2fe0"), 90)
	Widgets.Icon("hand", btn, UDim2.fromScale(0.58, 0.58), UDim2.fromScale(0.5, 0.47), Vector2.new(0.5, 0.5), 5)
	Theme.Text({ Name = "X2", Text = "x2", Size = UDim2.fromScale(0.5, 0.36), Position = UDim2.fromScale(1.08, 1.04), AnchorPoint = Vector2.new(1, 1),
		Max = 30, Stroke = 3.5, ZIndex = 9, Parent = holder })
	E.t2Cap = Theme.Text({ Name = "Timer", Text = "FREE", Size = UDim2.new(1, 30, 0, 22), Position = UDim2.new(0.5, 0, 1, 6), AnchorPoint = Vector2.new(0.5, 0),
		Max = 20, Stroke = 3, Color = Theme.OkGreen, ZIndex = 9, Parent = holder })
	pressFx(btn, btn)
	btn.Activated:Connect(function()
		if not t2Shown then return end
		Theme.Sound("click")
		ctx.Action("Train2x")
		Hud._t2PopOut(false)
	end)
end

local function randIn(r: any, a: number, b: number): number
	local lo, hi = a, b
	if type(r) == "table" then
		lo = tonumber(r[1]) or a
		hi = tonumber(r[2]) or lo
	elseif tonumber(r) then
		lo = tonumber(r) :: number
		hi = lo
	end
	if hi < lo then lo, hi = hi, lo end
	return lo + math.random() * (hi - lo)
end

local function t2Cfg(): any
	return if type(C.Train2x) == "table" then C.Train2x else {}
end

local function t2Schedule()
	t2PopNext = clockT + randIn(t2Cfg().popupEvery, 10, 15)
end

local function t2PopIn()
	if not E.t2 then return end
	t2Shown = true
	t2PopHide = clockT + randIn(t2Cfg().popupShow, 4, 5)
	t2AnimUntil = clockT + 0.4
	if t2Tween then t2Tween:Cancel() end
	E.t2Scale.Scale = 0
	E.t2.Visible = true
	t2Tween = Theme.Tween(E.t2Scale, 0.38, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	Theme.Sound("bubble")
end

-- instant = hide right away (mode change); otherwise bounce out
function Hud._t2PopOut(instant: boolean)
	if not E.t2 then return end
	local wasShown = t2Shown
	t2Shown = false
	if t2Tween then t2Tween:Cancel() t2Tween = nil end
	if instant or not E.t2.Visible then
		E.t2.Visible = false
		E.t2Scale.Scale = 1
	else
		E.t2Scale.Scale = math.max(E.t2Scale.Scale, 1)
		local tw = Theme.Tween(E.t2Scale, 0.22, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		t2Tween = tw
		tw.Completed:Connect(function()
			if t2Tween == tw then
				t2Tween = nil
				if not t2Shown then
					E.t2.Visible = false
					E.t2Scale.Scale = 1
				end
			end
		end)
	end
	if wasShown and mode == "train" then
		t2Schedule()
	end
end

-- top right: clover + purple "LUCKY SNIPE" banner, dark pill "⊙ 13" / "10 READY", blue DETAILS
local function buildLucky(hud)
	local card = New("Frame", { Name = "LuckyCard", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(200, 112), ZIndex = 3, Parent = hud })
	E.lucky = card
	local banner = New("Frame", { Name = "Banner", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Position = UDim2.fromOffset(36, 12),
		Size = UDim2.fromOffset(164, 36), ZIndex = 3, Parent = card })
	Theme.Corner(banner, 6)
	Theme.Stroke(banner, 2.5, Color3.fromHex("3a0f6e"), true)
	E.luckyGrad = Theme.Gradient(banner, Color3.fromHex("9b3cff"), Color3.fromHex("6a1fd1"), 90)
	Theme.Stripes(banner, 3, 0.86, 3)
	-- thin pink highlight along the top edge (SFA banner)
	local hl = New("Frame", { Name = "Edge", BackgroundColor3 = Color3.fromHex("ff6bd5"), BorderSizePixel = 0, Size = UDim2.new(1, -10, 0, 3),
		Position = UDim2.fromOffset(5, 2), ZIndex = 4, Parent = banner })
	Theme.Corner(hl, UDim.new(1, 0))
	E.luckyText = Theme.Text({ Name = "Title", Text = "LUCKY SNIPE", Size = UDim2.new(1, -34, 1, -8), Position = UDim2.new(1, -6, 0.5, 1),
		AnchorPoint = Vector2.new(1, 0.5), Max = 22, Stroke = 3, Color = Theme.LuckyText, ZIndex = 5, Parent = banner })
	E.luckyClover = Widgets.Icon("clover", card, UDim2.fromOffset(62, 57), UDim2.fromOffset(0, 0), nil, 6)
	E.luckyCloverScale = Theme.ScaleOf(E.luckyClover)

	local pill = New("Frame", { Name = "Counter", BackgroundColor3 = Color3.fromHex("1d1f2b"), BackgroundTransparency = 0.05, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(122, 50), Size = UDim2.fromOffset(78, 22), ZIndex = 3, Parent = card })
	Theme.Corner(pill, UDim.new(1, 0))
	E.luckyPill = pill
	local inner = New("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = pill })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = inner })
	E.luckyRing = Widgets.Icon("ring", inner, UDim2.fromOffset(16, 15), nil, nil, 4)
	E.luckyRing.LayoutOrder = 1
	E.luckyCount = autoText({ Name = "Count", Text = "0", TextSize = 16, Height = 20, Stroke = 1.5, ZIndex = 5, LayoutOrder = 2, Parent = inner })

	Widgets.Button({ Parent = card, Name = "Details", Color = "index", Text = "DETAILS", Max = 15, Radius = 9,
		Size = UDim2.fromOffset(92, 26), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(122, 78), ZIndex = 3,
		OnClick = function() ctx.OpenPanel("Lucky") end })
end

local function buildSides(hud)
	-- left: Shop + Index
	local left = New("Frame", { Name = "Left", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(74, 156), ZIndex = 2, Parent = hud })
	E.left = left
	E.leftScale = Theme.ScaleOf(left)
	local shop = squareButton(left, "Shop", "Shop", "basketred", 74, function() ctx.OpenPanel("Shop") end)
	shop.Position = UDim2.fromOffset(0, 0)
	local idx = squareButton(left, "Index", "Index", "bookblue", 74, function() ctx.OpenPanel("Index") end)
	idx.Position = UDim2.fromOffset(0, 82)

	-- right: My Animals (gold square, blue paw). Quests are opened at the Bounty Hunter in the world.
	local right = New("Frame", { Name = "Right", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(60, 60), ZIndex = 2, Parent = hud })
	E.right = right
	E.rightScale = Theme.ScaleOf(right)
	local ani = Widgets.Button({ Parent = right, Name = "Animals", Color = "gold", Text = "", Size = UDim2.fromOffset(60, 60), Radius = 12,
		ZIndex = 2, OnClick = function() ctx.OpenPanel("Animals") end })
	ani.Label.Visible = false
	Widgets.Icon("pawblue", ani.Btn, UDim2.fromOffset(40, 36), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), 5)
end

-- bottom left: red crosshair + red range (x2) + grey gear / green money stack + cash (x2)
local function buildBottomLeft(hud)
	local bl = New("Frame", { Name = "BottomLeft", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -4),
		Size = UDim2.fromOffset(240, 66), ZIndex = 2, Parent = hud })
	E.bl = bl
	local function row(name, y)
		local r = New("Frame", { Name = name, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(240, 30),
			ZIndex = 2, Parent = bl })
		New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = r })
		return r
	end
	local r1 = row("RangeRow", 0)
	E.blRangeRow = r1
	local ic = Widgets.Icon("crosshair", r1, UDim2.fromOffset(30, 27), nil, nil, 3)
	ic.LayoutOrder = 1
	E.blRange = autoText({ Name = "Range", Text = "0", TextSize = 24, Height = 30, Stroke = 3, Color = RED, ZIndex = 3, LayoutOrder = 2, Parent = r1 })
	local gear = New("ImageButton", { Name = "Settings", BackgroundTransparency = 1, Image = "", Size = UDim2.fromOffset(24, 24), LayoutOrder = 3,
		ZIndex = 3, Parent = r1 })
	Widgets.Icon("gear", gear, UDim2.fromScale(1, 0.92), nil, nil, 4)
	pressFx(gear, gear)
	gear.Activated:Connect(function()
		Theme.Sound("click")
		ctx.OpenPanel("Help")
	end)

	local r2 = row("CashRow", 34)
	local mi = Widgets.Icon("money", r2, UDim2.fromOffset(32, 29), nil, nil, 3)
	mi.LayoutOrder = 1
	E.blCash = autoText({ Name = "Cash", Text = "0", TextSize = 24, Height = 30, Stroke = 3, Color = Theme.HudCash, ZIndex = 3, LayoutOrder = 2, Parent = r2 })
	E.blRangeScale = Theme.ScaleOf(r1)
end

-- bottom right: small white weather line (+ red "2X TRAIN 4:32" above it while running)
local function buildBottomRight(hud)
	E.weather = Theme.Text({ Name = "Weather", Text = "", Size = UDim2.fromOffset(320, 16), AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -8, 1, -4), Max = 15, Stroke = 2, XAlign = "Right", ZIndex = 3, Parent = hud })
	noInput(E.weather)
	E.t2Line = Theme.Text({ Name = "Train2xLine", Text = "", Size = UDim2.fromOffset(320, 16), AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -8, 1, -22), Max = 15, Stroke = 2, Color = RED, XAlign = "Right", ZIndex = 3, Visible = false, Parent = hud })
	noInput(E.t2Line)
end

----------------------------------------------------------------------------
-- snipe zoom control (left side)
----------------------------------------------------------------------------
local function setSliderFrac(frac: number)
	frac = math.clamp(frac, 0, 1)
	E.knob.Position = UDim2.new(0.5, 0, 1 - frac, 0)
	E.zfill.Size = UDim2.new(1, 0, frac, 0)
end

local function dragTo(screenY: number)
	local tr = E.ztrack
	local h = tr.AbsoluteSize.Y
	if h < 2 then return end
	local frac = math.clamp(1 - (screenY - tr.AbsolutePosition.Y) / h, 0, 1)
	setSliderFrac(frac)
	zoomFrac = frac
	ctx.Fire("ZoomSet", frac)
end

local function inputY(inp: InputObject): number
	local inset = 0
	pcall(function()
		inset = GuiService:GetGuiInset().Y
	end)
	return inp.Position.Y + inset
end

-- white rounded keycap with a dark letter (SFA "W" / "S")
local function keycap(parent, name, letter, y, anchorY, onClick)
	local b = New("TextButton", { Name = name, Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, anchorY), Position = UDim2.new(0, 0, anchorY, y), Size = UDim2.fromOffset(34, 34), ZIndex = 5, Parent = parent })
	Theme.Corner(b, 8)
	local l = Theme.Text({ Name = "Letter", Text = letter, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Max = 24, Stroke = 0, Color = Color3.fromHex("16161d"), ZIndex = 6, Parent = b })
	pressFx(b, b)
	b.Activated:Connect(function()
		Theme.Sound("click")
		onClick()
	end)
	return b, l
end

local function buildControls(hud)
	-- LEAVE: wide red rounded button, bottom centre
	E.leave = Widgets.Button({ Parent = hud, Name = "Leave", Color = "leave", Text = "LEAVE", Max = 36, Radius = 14,
		Size = UDim2.fromOffset(200, 58), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), ZIndex = 4,
		Visible = false, OnClick = function() ctx.Fire("Mode", "base") end })

	local snipe = New("Frame", { Name = "SnipeControls", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 3, Parent = hud })
	E.snipe = snipe
	E.shoot = Widgets.Button({ Parent = snipe, Name = "Shoot", Color = "red", Text = "SHOOT", Round = true, Max = 28,
		Size = UDim2.fromOffset(112, 112), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -24), ZIndex = 4,
		Sound = false, OnClick = function() ctx.Fire("Shoot") end })

	-- v9e: LUCKY SNIPE on/off toggle (right side of the scope, like SFA's clover "ON / TURN OFF" button).
	-- Shown while the player has Lucky Snipe charges; click/tap it or press E. Server: Actions.ToggleLucky.
	local lk = New("TextButton", { Name = "LuckyToggle", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -28, 0.5, -70), Size = UDim2.fromOffset(176, 58), BackgroundColor3 = Color3.fromHex("37c43a"),
		Visible = false, ZIndex = 4, Parent = snipe })
	Theme.Corner(lk, UDim.new(0, 14))
	E.luckyTglStroke = Theme.Stroke(lk, 3, Color3.fromHex("14361a"), true)
	E.luckyTglGrad = Theme.Gradient(lk, Color3.fromHex("ffffff"), Color3.fromHex("bdbdbd"), 90)
	Theme.Text({ Name = "Clover", Text = "\u{1F340}", Size = UDim2.fromOffset(44, 44), AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 6, 0.5, 0), Max = 34, Stroke = 0, ZIndex = 5, Parent = lk })
	E.luckyTglText = Theme.Text({ Name = "State", Text = "LUCKY ON", Size = UDim2.new(1, -56, 0, 28), Position = UDim2.fromOffset(52, 5),
		XAlign = "Left", Max = 24, Stroke = 2.5, ZIndex = 5, Parent = lk })
	E.luckyTglSub = Theme.Text({ Name = "Sub", Text = "", Size = UDim2.new(1, -56, 0, 18), Position = UDim2.fromOffset(52, 33),
		XAlign = "Left", Max = 15, Stroke = 2, ZIndex = 5, Parent = lk })
	E.luckyTgl = lk
	local function toggleLucky()
		if mode ~= "snipe" or not E.luckyTgl.Visible then return end
		Theme.Sound("click")
		ctx.Action("ToggleLucky")
	end
	lk.MouseButton1Click:Connect(toggleLucky)
	game:GetService("UserInputService").InputBegan:Connect(function(input, gpe)
		if not gpe and input.KeyCode == Enum.KeyCode.E then -- v10: E (prompts are off while sniping, so E is free)
			toggleLucky()
		end
	end)

	local zoom = New("Frame", { Name = "Zoom", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 28, 0.5, 0), Size = UDim2.fromOffset(160, 280), ZIndex = 4, Parent = snipe })
	E.zoom = zoom
	E.zIn, E.zInL = keycap(zoom, "In", "W", 0, 0, function() ctx.Fire("Zoom", ZOOM_STEP) end)
	E.zOut, E.zOutL = keycap(zoom, "Out", "S", 0, 1, function() ctx.Fire("Zoom", -ZOOM_STEP) end)
	Theme.Text({ Name = "InText", Text = "ZOOM IN", Size = UDim2.fromOffset(120, 24), Position = UDim2.fromOffset(42, 17), AnchorPoint = Vector2.new(0, 0.5),
		Max = 20, Stroke = 2.5, XAlign = "Left", ZIndex = 5, Parent = zoom })
	Theme.Text({ Name = "OutText", Text = "ZOOM OUT", Size = UDim2.fromOffset(120, 24), Position = UDim2.new(0, 42, 1, -17), AnchorPoint = Vector2.new(0, 0.5),
		Max = 20, Stroke = 2.5, XAlign = "Left", ZIndex = 5, Parent = zoom })

	local track = New("TextButton", { Name = "Track", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromHex("3a0d12"),
		BackgroundTransparency = 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0, 17, 0, 60),
		Size = UDim2.new(0, 11, 1, -120), ZIndex = 5, Parent = zoom })
	Theme.Corner(track, UDim.new(1, 0))
	E.ztrack = track
	local zfill = New("Frame", { Name = "Fill", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 5, Parent = track })
	Theme.Corner(zfill, UDim.new(1, 0))
	Theme.Gradient(zfill, Color3.fromHex("ff5b4a"), Color3.fromHex("e0201f"), 0)
	noInput(zfill)
	E.zfill = zfill
	local knob = Widgets.Icon("crosshair", track, UDim2.fromOffset(34, 31), UDim2.fromScale(0.5, 1), Vector2.new(0.5, 0.5), 7)
	knob.Name = "Knob"
	noInput(knob)
	E.knob = knob

	track.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragInput = inp
			dragTo(inputY(inp))
		end
	end)
	UserInputService.InputChanged:Connect(function(inp)
		if not dragInput then return end
		if inp == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and inp.UserInputType == Enum.UserInputType.MouseMovement) then
			dragTo(inputY(inp))
		end
	end)
	UserInputService.InputEnded:Connect(function(inp)
		if not dragInput then return end
		if inp == dragInput or inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragInput = nil
		end
	end)
end

----------------------------------------------------------------------------
-- scope (unscaled full-screen layer): pure black outside a big circle, dark teal rim, thick black cross with a gap
----------------------------------------------------------------------------
local function buildScope(full)
	local scope = New("Frame", { Name = "Scope", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 1, Parent = full })
	E.scope = scope
	local function black(name)
		return New("Frame", { Name = name, BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 1, Parent = scope })
	end
	E.fTop, E.fBottom, E.fLeft, E.fRight = black("Top"), black("Bottom"), black("Left"), black("Right")
	E.ring = New("Frame", { Name = "Ring", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), ZIndex = 1, Parent = scope })
	Theme.Corner(E.ring, UDim.new(1, 0))
	E.ringStroke = Theme.Stroke(E.ring, 100, Color3.new(0, 0, 0), true)
	-- dark teal/blue rim (outer band) + thin lighter inner line
	E.rim = New("Frame", { Name = "Rim", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), ZIndex = 2, Parent = scope })
	Theme.Corner(E.rim, UDim.new(1, 0))
	E.rimStroke = Theme.Stroke(E.rim, 8, Color3.fromHex("174452"), true)
	E.rim2 = New("Frame", { Name = "RimInner", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), ZIndex = 2, Parent = scope })
	Theme.Corner(E.rim2, UDim.new(1, 0))
	E.rim2Stroke = Theme.Stroke(E.rim2, 2, Color3.fromHex("2f7d8f"), true)
	-- cross: 4 thick black arms from the rim to a small gap round the centre
	E.arms = {}
	for _, n in ipairs({ "L", "R", "U", "D" }) do
		local f = New("Frame", { Name = "Arm" .. n, BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 2, Parent = scope })
		E.arms[n] = f
	end
	E.crossParts = { E.arms.L, E.arms.R, E.arms.U, E.arms.D }

	local center = New("Frame", { Name = "Center", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 420), Visible = false, ZIndex = 3, Parent = full })
	E.center = center
	E.centerScale = Theme.ScaleOf(center)
	-- small centre mark (only used if the scope overlay is not shown)
	local cross = New("Frame", { Name = "Cross", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(44, 44), ZIndex = 4, Visible = false, Parent = center })
	E.cross = cross
	E.crossScale = Theme.ScaleOf(cross)
	for _, sz in ipairs({ UDim2.fromOffset(44, 3), UDim2.fromOffset(3, 44) }) do
		local f = New("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5), Size = sz, ZIndex = 4, Parent = cross })
		table.insert(E.crossParts, f)
	end

	E.header = Theme.Text({ Name = "Header", Text = "SHOOT A MONSTER!", Size = UDim2.fromOffset(560, 54), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.12, 0), Max = 100, Stroke = 4, ZIndex = 4, Visible = false, Parent = full })
	E.headerStroke = E.header:FindFirstChildOfClass("UIStroke")

	-- v6: biome pill (dark rounded pill, biome-coloured rim, white caps) under the header, like SFA's pill slot
	local pill = New("Frame", { Name = "BiomePill", BackgroundColor3 = Color3.fromHex("1b1b26"), BackgroundTransparency = 0.15,
		BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.2, 0), Size = UDim2.fromOffset(240, 34),
		Visible = false, ZIndex = 4, Parent = full })
	Theme.Corner(pill, UDim.new(1, 0))
	E.biomeStroke = Theme.Stroke(pill, 3, Color3.new(1, 1, 1), true)
	E.biomeText = Theme.Text({ Name = "Text", Text = "", Size = UDim2.new(1, -24, 1, -8), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Max = 24, Stroke = 2.5, ZIndex = 5, Parent = pill })
	E.biomePill = pill

	-- aim label: Name (rarity colour) / Rarity / Too Far! / Need X Range
	local aim = New("Frame", { Name = "Aim", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, 40), Size = UDim2.fromOffset(420, 106), Visible = false, ZIndex = 4, Parent = center })
	E.aim = aim
	E.aimName = Theme.Text({ Name = "Name", Text = "", Size = UDim2.new(1, 0, 0, 26), Max = 24, Stroke = 3, ZIndex = 5, Parent = aim })
	E.aimRarity = Theme.Text({ Name = "Rarity", Text = "", Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 26), Max = 20, Stroke = 3,
		ZIndex = 5, Parent = aim })
	E.aimFar = Theme.Text({ Name = "TooFar", Text = "TOO FAR!", Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 48), Max = 28,
		Stroke = 3.5, Color = Theme.TooFar, ZIndex = 5, Visible = false, Parent = aim })
	E.aimNeed = Theme.Text({ Name = "Need", Text = "", Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 80), Max = 20, Stroke = 3,
		Color = Color3.fromHex("ffb3b3"), ZIndex = 5, Visible = false, Parent = aim })
end

----------------------------------------------------------------------------
-- public
----------------------------------------------------------------------------
function Hud.Init(c)
	ctx = c
	if not Theme.Colors.leave then
		Theme.Colors.leave = { Color3.fromHex("ff6b7d"), Color3.fromHex("e0263f") }
	end
	local hud = New("Frame", { Name = "Hud", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = c.root })
	E.hud = hud
	buildScope(c.full)
	buildObjective(hud)
	buildTop(hud)
	buildPerShot(hud)
	buildLucky(hud)
	buildSides(hud)
	buildBottomLeft(hud)
	buildBottomRight(hud)
	buildTrain2x(hud)
	buildControls(hud)
	Hotbar.Init(c, hud)
	Hud.SetMode("base")
	UserInputService.LastInputTypeChanged:Connect(function()
		Hud.SetMode(mode)
	end)
end

-- bottom (design units) of whatever occupies the top centre in this mode; toasts/announcements go below it
function Hud.TopBottom(): number
	if mode == "train" then
		return E.topBottom or (TOP_H + 8)
	end
	if mode == "base" and E.objective and E.objective.Visible then
		return (E.objY or 56) + 42
	end
	return (ctx and ctx.topInset) or 60
end

-- hide the top-centre stack/objective (while the YOU CAUGHT banner or an unlock popup covers it).
-- key: who hides it (default "caught"); shown again when every key released.
function Hud.SetTopHidden(on: boolean, key: string?)
	hiddenBy[key or "caught"] = if on then true else nil
	if E.top then
		E.top.Visible = mode == "train" and not topHidden()
	end
	if E.objective then
		E.objective.Visible = mode == "base" and not topHidden() and E.objective.Text ~= ""
	end
end

-- W,H = root size in design units, s = ui scale, vp = viewport pixels
function Hud.Layout(W: number, H: number, s: number, vp: Vector2, portrait: boolean)
	if not E.hud then return end
	local topInset = ctx.topInset or 64
	local freeL = ctx.topFreeL or 170
	local hotH = Hotbar.Height()
	ctx.hotbar = hotH

	-- top-right lucky card
	local cardW = 200
	E.lucky.Position = UDim2.new(1, -8, 0, 4)

	-- training stack: centred in the top-bar row when it clears the Roblox buttons and the lucky card
	local maxW = math.min(TOP_W, W - 2 * math.max(freeL, cardW + 16))
	local ts = 1
	local topY = 4
	if maxW < TOP_W * 0.8 then
		ts = math.min(1, (W - 20) / TOP_W)
		topY = math.max(topInset, 6 + 112) + 2
	elseif maxW < TOP_W then
		ts = maxW / TOP_W
	end
	E.topScale.Scale = ts
	E.top.Position = UDim2.new(0.5, 0, 0, topY)
	E.topBottom = topY + TOP_H * ts + 2

	-- objective: just under the Roblox top-bar row (below the lucky card on narrow screens)
	local objW = math.min(640, W - 2 * (cardW + 12))
	local objY = topInset - 2
	if objW < 300 then
		objW = W - 20
		objY = math.max(topInset, 116)
	end
	E.objective.Size = UDim2.fromOffset(objW, 40)
	E.objective.Position = UDim2.new(0.5, 0, 0, objY)
	E.objY = objY

	-- "+15 ⊕ / shot": top left, fully on-screen just BELOW the Roblox top-bar row (never under its buttons)
	E.perShot.Position = UDim2.fromOffset(14, math.max(8, topInset + 2))

	-- side buttons: vertically centred between the lucky card and the bottom-left rows
	local midTop, midBot = math.max(topInset, 120) + 4, H - 80
	local mid = (midTop + midBot) / 2
	local avail = midBot - midTop
	E.leftScale.Scale = math.clamp(avail / 156, 0.6, 1.2)
	E.rightScale.Scale = math.clamp(avail / 156, 0.6, 1.2)
	E.left.Position = UDim2.new(0, 10, 0, mid)
	E.right.Position = UDim2.new(1, -10, 0, mid)

	-- bottom rows
	E.bl.Position = UDim2.new(0, 10, 0, H - 4)
	E.weather.Position = UDim2.new(1, -8, 0, H - 4)
	E.t2Line.Position = UDim2.new(1, -8, 0, H - 21)
	Hotbar.Layout(W, H, H - 6)

	-- LEAVE
	E.leave.Holder.Position = UDim2.new(0.5, 0, 0, H - 14)
	E.leave.Holder.Size = UDim2.fromOffset(math.min(200, W * 0.32), 58)

	-- snipe zoom control on the left, clear of the header and the bottom
	local zTop, zBot = math.max(topInset, 80) + 20, H - 70
	local zh = math.clamp(zBot - zTop, 170, 300)
	E.zoom.Size = UDim2.fromOffset(160, zh)
	E.zoom.Position = UDim2.new(0, 28, 0, (zTop + zBot) / 2)

	-- scope geometry (pixels): circle ~89% of the screen height, pure black outside
	local r = math.min(vp.Y * 0.445, vp.X * 0.45)
	local h = r * 1.15
	local BIG = 20000
	E.fTop.AnchorPoint = Vector2.new(0.5, 1)
	E.fTop.Position = UDim2.new(0.5, 0, 0.5, -h + 1)
	E.fTop.Size = UDim2.fromOffset(BIG, BIG)
	E.fBottom.AnchorPoint = Vector2.new(0.5, 0)
	E.fBottom.Position = UDim2.new(0.5, 0, 0.5, h - 1)
	E.fBottom.Size = UDim2.fromOffset(BIG, BIG)
	E.fLeft.AnchorPoint = Vector2.new(1, 0.5)
	E.fLeft.Position = UDim2.new(0.5, -h + 1, 0.5, 0)
	E.fLeft.Size = UDim2.fromOffset(BIG, 2 * h + 4)
	E.fRight.AnchorPoint = Vector2.new(0, 0.5)
	E.fRight.Position = UDim2.new(0.5, h - 1, 0.5, 0)
	E.fRight.Size = UDim2.fromOffset(BIG, 2 * h + 4)
	E.ring.Size = UDim2.fromOffset(2 * r, 2 * r)
	E.ringStroke.Thickness = math.ceil(r * 0.75)
	local rimT = math.max(4, math.floor(r * 0.03 + 0.5))
	E.rim.Size = UDim2.fromOffset(2 * r, 2 * r)
	E.rimStroke.Thickness = rimT
	E.rim2.Size = UDim2.fromOffset(2 * r - 2, 2 * r - 2)
	E.rim2Stroke.Thickness = math.max(1.5, rimT * 0.3)
	local lw = math.max(3, math.floor(r * 0.016 + 0.5))
	local gap = r * 0.17
	local arm = r - gap + 1
	E.arms.L.AnchorPoint, E.arms.L.Position, E.arms.L.Size = Vector2.new(1, 0.5), UDim2.new(0.5, -gap, 0.5, 0), UDim2.fromOffset(arm, lw)
	E.arms.R.AnchorPoint, E.arms.R.Position, E.arms.R.Size = Vector2.new(0, 0.5), UDim2.new(0.5, gap, 0.5, 0), UDim2.fromOffset(arm, lw)
	E.arms.U.AnchorPoint, E.arms.U.Position, E.arms.U.Size = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 0.5, -gap), UDim2.fromOffset(lw, arm)
	E.arms.D.AnchorPoint, E.arms.D.Position, E.arms.D.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.5, gap), UDim2.fromOffset(lw, arm)

	E.centerScale.Scale = s
	-- header: big white caps near the top of the circle
	local hh = math.max(28, vp.Y * 0.068)
	E.header.Size = UDim2.fromOffset(math.min(vp.X - 40, hh * 12), hh)
	E.header.Position = UDim2.new(0.5, 0, 0.5, -r + hh * 0.9)
	if E.headerStroke then E.headerStroke.Thickness = math.max(2.5, hh * 0.085) end
	if E.biomePill then
		local ph = math.max(26, hh * 0.62)
		E.biomePill.Size = UDim2.fromOffset(math.min(vp.X - 40, ph * 7.5), ph)
		E.biomePill.Position = UDim2.new(0.5, 0, 0.5, -r + hh * 0.9 + hh * 0.5 + ph * 0.75)
	end
	E.scopeR = r
end

local function applyVisibility()
	local snipe = mode == "snipe"
	local base = mode == "base"
	local train = mode == "train"
	E.top.Visible = train and not topHidden()
	E.objective.Visible = base and not topHidden() and E.objective.Text ~= ""
	E.perShot.Visible = train and not cine
	E.lucky.Visible = not snipe
	E.left.Visible = not snipe
	E.right.Visible = not snipe
	E.bl.Visible = not snipe
	E.weather.Visible = not snipe
	if not base then E.t2Line.Visible = false end
	if not train or cine then
		if t2Shown or E.t2.Visible then Hud._t2PopOut(true) end
		E.t2Timer.Visible = false
	end
	Hotbar.SetVisible(base and not cine)
end

function Hud.SetMode(m: string)
	local changed = m ~= mode
	mode = m
	if not E.hud then return end
	local touch = isTouch()
	applyVisibility()
	if m == "train" then
		if changed or t2PopNext == nil then
			t2Schedule()
		end
	else
		t2PopNext = nil
	end
	E.snipe.Visible = m == "snipe" and not cine
	E.leave.Holder.Visible = (m == "snipe" or m == "train" or m == "drop") and not cine -- "drop" = gun-drop intro (LEAVE cancels)
	E.shoot.Holder.Visible = touch
	local kb = hasKeyboard()
	E.leave.Label.Text = if kb then "LEAVE (Q)" else "LEAVE"
	E.zInL.Text = if kb then "W" else "+"
	E.zOutL.Text = if kb then "S" else "-"
	E.center.Visible = m == "snipe" and not cine
	E.header.Visible = m == "snipe" and not cine
	refreshBiomePill()
	if m ~= "snipe" then
		E.scope.Visible = false
		E.aim.Visible = false
		dragInput = nil
	else
		-- SFA always shows the full scope while sniping
		E.scope.Visible = not cine
		E.cross.Visible = false
	end
end

-- hide the snipe/train overlays (scope, header, slider, SHOOT, LEAVE) while the in-world catch cinematic runs
function Hud.SetCinematic(on: boolean)
	cine = on == true
	if not E.hud then return end
	Hud.SetMode(mode)
end

function Hud.SetScope(on: boolean)
	scoped = on == true
	if not E.hud then return end
	E.scope.Visible = mode == "snipe" and not cine
end

-- v6: frac = scope travel fraction 0 (lane start, knob at the bottom) .. 1 (just before MAX RANGE, knob at the top)
function Hud.SetZoom(frac: number)
	if not E.hud then return end
	if frac ~= frac then return end
	zoomFrac = math.clamp(frac, 0, 1)
	if dragInput then return end -- the slider owns the value while dragging
	setSliderFrac(zoomFrac)
end

-- v6: biome pill under "SHOOT A MONSTER!" naming the biome the scope camera is in (nil hides it)
local function biomePillColor(bi: any): Color3
	local ok, c = pcall(function()
		return if typeof(bi.ground) == "Color3" then bi.ground else Color3.fromHex(tostring(bi.ground))
	end)
	if ok and typeof(c) == "Color3" then
		local _, _, v = c:ToHSV()
		if v < 0.6 then c = c:Lerp(Color3.new(1, 1, 1), 0.4) end
		return c
	end
	return Color3.new(1, 1, 1)
end

function refreshBiomePill()
	if not E.biomePill then return end
	local bi = curBiome and Config.Biomes[curBiome]
	local show = mode == "snipe" and not cine and bi ~= nil
	E.biomePill.Visible = show
	if show then
		E.biomeText.Text = string.upper(tostring(bi.name))
		E.biomeStroke.Color = biomePillColor(bi)
		E.biomeText.TextColor3 = Color3.new(1, 1, 1)
	end
end

function Hud.SetBiome(b: number?)
	curBiome = if type(b) == "number" and Config.Biomes[b] then b else nil
	refreshBiomePill()
end

function Hud.SetAim(info: any)
	if not E.hud then return end
	if type(info) ~= "table" or mode ~= "snipe" then
		E.aim.Visible = false
		return
	end
	-- v6 (SFA): no name/rarity pile under the crosshair (the single rarity tag sits on the monster, WildRenderer);
	-- only the TOO FAR hint for monsters past the player's range
	local tooFar = info.tooFar == true or info.locked == true
	E.aim.Visible = tooFar
	E.aimName.Text = ""
	E.aimRarity.Text = ""
	E.aimFar.Visible = tooFar
	E.aimNeed.Visible = tooFar and tonumber(info.need) ~= nil
	if tooFar and tonumber(info.need) then
		E.aimNeed.Text = "Need " .. Config.Format(tonumber(info.need) :: number) .. " Range"
	end
end

function Hud.HitMarker()
	if not E.hud then return end
	for _, f in ipairs(E.crossParts) do
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		Theme.Tween(f, 0.25, { BackgroundColor3 = Color3.new(0, 0, 0) })
	end
	E.crossScale.Scale = 1.5
	Theme.Tween(E.crossScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

local function biomeCount(range: number): number
	local n = 0
	for b, bi in ipairs(Config.Biomes) do
		if range >= bi.range then n = b else break end
	end
	return n
end

local function biomeColor(bi: any): Color3
	local ok, c = pcall(function()
		return if typeof(bi.ground) == "Color3" then bi.ground else Color3.fromHex(tostring(bi.ground))
	end)
	if ok and typeof(c) == "Color3" then
		-- keep dark grounds readable on the sky
		local _, _, v = c:ToHSV()
		if v < 0.55 then c = c:Lerp(Color3.new(1, 1, 1), 0.35) end
		return c
	end
	return Theme.OkGreen
end

local function eventColor(id: any): Color3
	local ev = C.Events
	if type(ev) == "table" and type(ev.list) == "table" then
		for _, e in ipairs(ev.list) do
			if e.id == id and typeof(e.color) == "Color3" then return e.color end
		end
	end
	return Theme.GoldText
end

-- called every frame
function Hud.Step(dt: number)
	if not E.hud then return end
	clockT += dt
	Hotbar.Step(dt)
	local snap = Store.Get()

	local charges = if snap then tonumber(snap.luckyCharges) else nil
	local ready = charges ~= nil and charges > 0
	E.luckyCloverScale.Scale = if ready then 1 + 0.08 * math.sin(clockT * 6) else 1
	-- 2X TRAIN bubble: pops up every popupEvery s (train mode, boost not running, not on cooldown), stays popupShow s
	if mode == "train" and not cine then
		local now = Store.ServerNow()
		local t2Active = snap ~= nil and (tonumber(snap.train2xEnd) or 0) > now
		local t2Ready = snap ~= nil and (tonumber(snap.train2xReadyAt) or 0) <= now
		if t2Shown then
			if t2Active or clockT >= t2PopHide then
				Hud._t2PopOut(false)
			elseif clockT >= t2AnimUntil then
				E.t2Scale.Scale = 1 + 0.05 * math.sin(clockT * 6)
			end
		elseif t2PopNext and clockT >= t2PopNext and not topHidden() then
			if not t2Active and t2Ready then
				t2PopIn()
			else
				t2Schedule() -- boost running / cooling down: wait a fresh 10-15 s so the gap is never shorter
			end
		end
	elseif t2Shown then
		Hud._t2PopOut(true)
	end
	if mode == "snipe" then
		local kb = hasKeyboard()
		local wDown = kb and (UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up))
		local sDown = kb and (UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down))
		E.zIn.BackgroundColor3 = if wDown then Color3.fromHex("bfc4cc") else Color3.new(1, 1, 1)
		E.zOut.BackgroundColor3 = if sDown then Color3.fromHex("bfc4cc") else Color3.new(1, 1, 1)
	end

	E.acc = (E.acc or 0) + dt
	if E.acc < 0.1 then return end
	E.acc = 0
	if not snap then
		E.rangeText.Text = "RANGE: <font color=\"" .. RED_HEX .. "\">0</font>"
		E.progText.Text = "Loading..."
		return
	end
	local now = Store.ServerNow()

	-- tutorial objective (base mode)
	local obj = snap.objective
	local objText = if type(obj) == "table" and type(obj.text) == "string" then string.upper(obj.text) else ""
	if E.objective.Text ~= objText then
		if E.objective.Text ~= "" and objSeen then
			Theme.Sound("tutorial") -- previous tutorial step completed
		end
		objSeen = true
		E.objective.Text = objText
		if objText ~= "" then Theme.Pop(E.objective, 0.35, 0.6) end
	end
	E.objective.Visible = mode == "base" and not topHidden() and objText ~= ""

	-- range lines
	local range = snap.range or 0
	local t2End = tonumber(snap.train2xEnd) or 0
	local t2Active = t2End > now
	local rmul = tonumber(snap.rangeMul) or (if t2Active then 2 else 1)
	local rs = Config.Format(range)
	local x2 = if rmul >= 2 then (" x" .. Config.Format(rmul)) else ""
	E.rangeText.Text = "RANGE: <font color=\"" .. RED_HEX .. "\">" .. rs .. x2 .. "</font>"
	E.blRange.Text = rs .. (if rmul >= 2 then " (x" .. Config.Format(rmul) .. ")" else "")
	if lastRange and range > lastRange and mode == "train" then
		Theme.Bounce(E.blRangeRow, 1.12)
	end
	lastRange = range
	local unlocked = math.max(snap.unlocked or 0, biomeCount(range))
	if unlocked >= #Config.Biomes then
		E.nextText.Text = "<font color=\"" .. RED_HEX .. "\">MAX RANGE!</font>"
		E.fill.Size = UDim2.fromScale(1, 1)
		E.progText.Text = rs
	else
		local nb = Config.Biomes[unlocked + 1]
		E.nextText.Text = "NEXT: <font color=\"" .. hexOf(biomeColor(nb)) .. "\">" .. string.upper(nb.name) .. "</font>"
		local prev = if unlocked >= 1 then Config.Biomes[unlocked].range else 0
		local frac = math.clamp((range - prev) / math.max(1, nb.range - prev), 0, 1)
		E.fill.Size = UDim2.fromScale(math.max(frac, 0.06), 1)
		E.progText.Text = rs .. " / " .. Config.Format(nb.range)
	end

	-- cash (predicted between snapshots)
	local cm = tonumber(snap.cashMul) or 1
	E.blCash.Text = Config.Format(Store.Cash()) .. (if cm >= 2 then " (x" .. Config.Format(cm) .. ")" else "")

	-- "+15 ⊕ / shot"
	local dm = Config.Dummies[tonumber(snap.dum) or 1] or Config.Dummies[1]
	E.perShotNum.Text = "+" .. Config.Format((tonumber(dm.gain) or 1) * rmul)

	-- 2X TRAIN: the bubble itself pops in/out in the per-frame part above (train mode only, "FREE" caption);
	-- while the boost runs: "x2 0:12" next to the RANGE line (train) / bottom-right line (base)
	E.t2Line.Visible = mode == "base" and t2Active
	E.t2Timer.Visible = mode == "train" and not cine and t2Active
	if t2Active then
		local clock = Theme.Clock(t2End - now)
		E.t2Line.Text = "2X TRAIN " .. clock
		E.t2Timer.Text = "x2 " .. clock
	end
	E.t2Cap.Text = "FREE"
	E.t2Cap.TextColor3 = Theme.OkGreen

	-- v9e: scope LUCKY toggle (only while charges are banked)
	if E.luckyTgl then
		local on = snap.luckyOn ~= false
		E.luckyTgl.Visible = ready
		E.luckyTgl.BackgroundColor3 = if on then Color3.fromHex("37c43a") else Color3.fromHex("8a8a96")
		E.luckyTglStroke.Color = if on then Color3.fromHex("14361a") else Color3.fromHex("2a2a33")
		E.luckyTglText.Text = if on then "LUCKY ON" else "LUCKY OFF"
		local kb = hasKeyboard()
		E.luckyTglSub.Text = (if kb then "[E] " else "") .. (if on then "x3 luck - " .. Config.Format(charges or 0) .. " left" else "saving " .. Config.Format(charges or 0))
	end

	-- lucky snipe charge banked (on) / used up (off)
	if lastLuckyReady ~= nil and ready ~= lastLuckyReady then
		Theme.Sound(if ready then "lucky_on" else "lucky_off")
	end
	lastLuckyReady = ready
	-- lucky card: "N READY" when charges are banked, else "⊙ N" catches left until the next free charge
	if ready then
		local n = charges or 1
		E.luckyRing.Visible = false
		E.luckyCount.Text = Config.Format(n) .. " READY"
		E.luckyCount.TextColor3 = Theme.GoldText
	else
		local luckyN = tonumber(snap.luckyN) or Config.LuckyN
		local left = math.max(1, luckyN - (tonumber(snap.lucky) or 0))
		E.luckyRing.Visible = true
		E.luckyCount.Text = tostring(left)
		E.luckyCount.TextColor3 = Theme.White
	end
	E.luckyPill.Size = UDim2.fromOffset(math.max(56, E.luckyCount.TextBounds.X + (if ready then 18 else 38)), 22)

	-- weather (bottom right)
	local ev = snap.event
	local nx = snap.nextEvent
	if type(ev) == "table" and (tonumber(ev.endsAt) or 0) > now then
		E.weather.Text = string.upper(tostring(ev.name or ev.id or "")) .. " " .. Theme.Clock((tonumber(ev.endsAt) or 0) - now)
		E.weather.TextColor3 = if typeof(ev.color) == "Color3" then ev.color else eventColor(ev.id)
	elseif type(nx) == "table" and tonumber(nx.at) then
		E.weather.Text = "NEXT WEATHER EVENT IN " .. Theme.Clock((tonumber(nx.at) or 0) - now)
		E.weather.TextColor3 = Theme.White
	else
		E.weather.Text = ""
	end
end

return Hud
