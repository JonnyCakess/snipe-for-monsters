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
local Kit = require(script.Parent:WaitForChild("PanelKit"))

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
local objN: number? = nil -- steps done so far (snapshot.objective.n): the "step done" sound only plays when it grows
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

-- SFA left-side square: dark rounded backing, rim, big icon, mixed-case caption under the icon.
-- v13: navy glass tile (calm chrome) with a soft accent rim in the icon's colour, top gloss, drop shadow and the shared
-- hover 1.05 / press 0.94 juice (Theme.Press). accent = rim colour (default the SFA green).
local function squareButton(parent, name, caption, glyph, size, onClick, accent: Color3?)
	local holder = New("Frame", { Name = name, BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Size = UDim2.fromOffset(size, size),
		ZIndex = 2, Parent = parent })
	Theme.Corner(holder, 14)
	local sh = Theme.Shadow(holder, UDim2.new(1, 0, 1, 0), UDim2.new(), nil, 1, UDim.new(0, 14), 0.55, 4)
	sh.Name = "Shadow"
	local btn = New("TextButton", { Name = "Btn", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ZIndex = 3, Parent = holder })
	Theme.Corner(btn, 11)
	local ac = accent or Color3.fromHex("43d65a")
	local rim = Theme.Stroke(btn, 2.5, ac:Lerp(Color3.new(1, 1, 1), 0.15), true)
	rim.Transparency = 0.1
	Theme.Gradient(btn, Color3.fromHex("343c5c"):Lerp(ac, 0.12), Color3.fromHex("141826"), 90)
	Theme.Gloss(btn, 3, UDim.new(0, 11), 0.42, 0.72)
	local isz = math.floor(size * 0.74)
	Widgets.Icon(glyph, btn, UDim2.fromOffset(isz, math.floor(isz * 40 / 44)), UDim2.new(0.5, 0, 0, math.floor(size * 0.0)), Vector2.new(0.5, 0), 4)
	Theme.Text({ Name = "Caption", Text = caption, Size = UDim2.new(1, 6, 0, math.floor(size * 0.32)), Position = UDim2.new(0.5, 0, 1, 1),
		AnchorPoint = Vector2.new(0.5, 1), Max = 24, Stroke = 3, ZIndex = 8, Parent = btn })
	Theme.Press(btn, holder)
	btn.Activated:Connect(function()
		Theme.Sound("click")
		task.spawn(onClick)
	end)
	return holder
end

-- v13: dark glass pill behind a HUD readout (range / cash / weather). Grows to the text in fitPill().
local function glassPill(parent: Instance, name: string, z: number): Frame
	local f = New("Frame", { Name = name, BackgroundColor3 = Color3.fromHex("0e1120"), BackgroundTransparency = 0.38, BorderSizePixel = 0,
		ZIndex = z, Parent = parent })
	Theme.Corner(f, UDim.new(1, 0))
	local st = Theme.Stroke(f, 1.5, Color3.new(1, 1, 1), true)
	st.Transparency = 0.82
	noInput(f)
	return f
end

----------------------------------------------------------------------------
-- builders
----------------------------------------------------------------------------
-- BASE: tutorial objective (big white caps, thick dark stroke)
local function buildObjective(hud)
	-- v13: dark glass pill behind the objective (readable over bright sky) with a red target glyph; the pill follows the
	-- label's visibility and is sized to the text. The text gets a white -> warm cream gradient (the lobby's "look here").
	local pill = glassPill(hud, "ObjectivePill", 2)
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Visible = false
	pill.BackgroundTransparency = 0.3
	E.objPill = pill
	E.objPillScale = Theme.ScaleOf(pill)
	local ic = Widgets.Icon("crosshair", pill, UDim2.fromOffset(30, 27), UDim2.new(0, 10, 0.5, 0), Vector2.new(0, 0.5), 3)
	ic.Name = "Target"
	E.objective = Theme.Text({ Name = "Objective", Text = "", Size = UDim2.fromOffset(640, 40), AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 56), Max = 36, Stroke = 4, ZIndex = 3, Visible = false, Parent = hud })
	New("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("fff0c2")), Parent = E.objective })
	noInput(E.objective)
	E.objective:GetPropertyChangedSignal("Visible"):Connect(function()
		pill.Visible = E.objective.Visible and E.objective.Text ~= ""
	end)
end

-- size / place the objective pill around the current text (called on text change and on layout)
local function fitObjectivePill()
	local l, pill = E.objective, E.objPill
	if not l or not pill then return end
	local ts = math.min(36, l.Size.Y.Offset)
	local tw = math.min(l.Size.X.Offset, Theme.TextWidth(l.Text, ts))
	pill.Size = UDim2.fromOffset(tw + 92, ts + 12)
	pill.Position = UDim2.new(0.5, -4, 0, l.Position.Y.Offset + l.Size.Y.Offset / 2)
	pill.Visible = l.Visible and l.Text ~= ""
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
	-- v13: thin progress line under the counter (catches toward the next free Lucky Snipe); gold glow ring when ready
	local track = New("Frame", { Name = "Progress", BackgroundColor3 = Color3.fromHex("0b0c12"), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -1), Size = UDim2.new(1, -16, 0, 3), ZIndex = 5, Parent = pill })
	Theme.Corner(track, UDim.new(1, 0))
	local pf = New("Frame", { Name = "Fill", BackgroundColor3 = Theme.Role.Premium, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 6, Parent = track })
	Theme.Corner(pf, UDim.new(1, 0))
	E.luckyProg = pf
	E.luckyProgTrack = track
	local glow = Theme.Stroke(pill, 2, Theme.Role.Premium, true)
	glow.Transparency = 1
	E.luckyGlow = glow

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
	local shop = squareButton(left, "Shop", "Shop", "basketred", 74, function() ctx.OpenPanel("Shop") end, Color3.fromHex("ff6b6b"))
	shop.Position = UDim2.fromOffset(0, 0)
	local idx = squareButton(left, "Index", "Index", "bookblue", 74, function() ctx.OpenPanel("Index") end, Color3.fromHex("4fb2ff"))
	idx.Position = UDim2.fromOffset(0, 82)

	-- right: My Animals (gold square, blue paw). Quests are opened at the Bounty Hunter in the world.
	local right = New("Frame", { Name = "Right", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(60, 60), ZIndex = 2, Parent = hud })
	E.right = right
	E.rightScale = Theme.ScaleOf(right)
	-- v13: same navy glass tile as Shop / Index (gold is reserved for luck / premium), blue paw, "Pets" caption
	local ani = squareButton(right, "Animals", "Pets", "pawblue", 60, function() ctx.OpenPanel("Animals") end, Color3.fromHex("4fb2ff"))
	ani.Position = UDim2.fromOffset(0, 0)
	-- v14: red count badge while bought eggs wait to be placed in the pen
	local bd = New("Frame", { Name = "EggBadge", BackgroundColor3 = Color3.fromHex("ff3b4a"), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(24, 24), ZIndex = 12, Visible = false, Parent = ani })
	Theme.Corner(bd, UDim.new(1, 0))
	Theme.Stroke(bd, 2.5, Color3.new(1, 1, 1), true)
	E.eggBadge = bd
	E.eggBadgeText = Theme.Text({ Name = "N", Text = "1", Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Max = 17, Stroke = 1.5, ZIndex = 13, Parent = bd })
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
	-- v13: glass pills behind both readouts (sized in fitBottomLeft)
	E.blRangeBack = glassPill(bl, "RangeBack", 1)
	E.blRangeBack.Position = UDim2.fromOffset(-4, -1)
	E.blCashBack = glassPill(bl, "CashBack", 1)
	E.blCashBack.Position = UDim2.fromOffset(-4, 33)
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
	E.blCashRow = r2
	E.blCashScale = Theme.ScaleOf(r2)
	E.blMoneyIcon = mi
end

local function fitBottomLeft()
	if not E.blRangeBack then return end
	local rw = 30 + 5 + Theme.TextWidth(E.blRange.Text, 24) + 5 + 24 + 12
	local cw = 32 + 5 + Theme.TextWidth(E.blCash.Text, 24) + 14
	E.blRangeBack.Size = UDim2.fromOffset(rw, 32)
	E.blCashBack.Size = UDim2.fromOffset(cw, 32)
end

-- bottom right: small white weather line (+ red "2X TRAIN 4:32" above it while running)
local function buildBottomRight(hud)
	-- v13: glass pill + coloured status dot (event colour while a weather event runs, white countdown otherwise)
	E.weatherPill = glassPill(hud, "WeatherPill", 2)
	E.weatherPill.AnchorPoint = Vector2.new(1, 1)
	local dot = New("Frame", { Name = "Dot", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(8, 8), ZIndex = 3, Parent = E.weatherPill })
	Theme.Corner(dot, UDim.new(1, 0))
	E.weatherDot = dot
	E.weather = Theme.Text({ Name = "Weather", Text = "", Size = UDim2.fromOffset(320, 16), AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -8, 1, -4), Max = 15, Stroke = 2, XAlign = "Right", ZIndex = 3, Parent = hud })
	noInput(E.weather)
	E.weather:GetPropertyChangedSignal("Visible"):Connect(function()
		E.weatherPill.Visible = E.weather.Visible and E.weather.Text ~= ""
	end)
	E.t2Line = Theme.Text({ Name = "Train2xLine", Text = "", Size = UDim2.fromOffset(320, 16), AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -8, 1, -22), Max = 15, Stroke = 2, Color = RED, XAlign = "Right", ZIndex = 3, Visible = false, Parent = hud })
	noInput(E.t2Line)
end

----------------------------------------------------------------------------
-- v13 cash juice (LIVING_WORLD WP4, PS99 style): lump gains roll the counter up over 0.4 s with a 1.15 pop, a "+$X"
-- floater rises 40 px and fades, and coins fly from the source to the money icon. Pooled (<= 12 labels / 12 coins),
-- driven by Hud.Step (no extra loops); passive income keeps ticking normally.
----------------------------------------------------------------------------
local FLOAT_POOL = 6
local COIN_POOL = 12
local floatPool: { TextLabel } = {}
local coinPool: { Frame } = {}
local floatIdx, coinIdx = 0, 0
local cashShown: number? = nil -- value on the counter while rolling
local roll: { from: number, to: number, t: number }? = nil
local lastCashSeen: number? = nil
local pendingSrc: { p: Vector2, t: number }? = nil

-- public: where the next detected cash gain comes from (design units, e.g. the sell booth on screen); optional
function Hud.CashSource(p: Vector2)
	if typeof(p) == "Vector2" then pendingSrc = { p = p, t = os.clock() } end
end
local lastCashClock = 0

local function cashIconPos(): Vector2
	-- money icon centre in design units (E.bl anchored bottom-left at (10, H - 4), cash row at y 34..64 of 66)
	local p = E.blPos or Vector2.new(10, 556)
	return Vector2.new(p.X + 16, p.Y - 66 + 49)
end

local function getFloater(): TextLabel
	floatIdx = floatIdx % FLOAT_POOL + 1
	local l = floatPool[floatIdx]
	if not l then
		l = Theme.Text({ Name = "CashFloat", Text = "", Size = UDim2.fromOffset(220, 30), AnchorPoint = Vector2.new(0, 0.5), Max = 26, Stroke = 3,
			Color = Theme.HudCash, XAlign = "Left", ZIndex = 9, Visible = false, Parent = E.hud })
		noInput(l)
		floatPool[floatIdx] = l
	end
	return l
end

local function getCoin(): Frame
	coinIdx = coinIdx % COIN_POOL + 1
	local c = coinPool[coinIdx]
	if not c then
		c = Widgets.Icon("coin", E.hud, UDim2.fromOffset(32, 29), UDim2.new(), Vector2.new(0.5, 0.5), 10)
		c.Name = "FlyCoin"
		c.Visible = false
		noInput(c)
		coinPool[coinIdx] = c
	end
	return c
end

-- public: show a cash gain of `amount`. from = design-unit point the coins fly from (default: screen centre).
-- Safe to call from anywhere (Effects / ModeController can pass the world-to-screen point of a sale or chest).
function Hud.CashGain(amount: number, from: Vector2?)
	if not E.hud or not E.blCash or type(amount) ~= "number" or amount <= 0 then return end
	if mode == "snipe" or cine or not E.bl.Visible then return end -- counter hidden: nothing to fly to
	local target = cashIconPos()
	-- counter: roll from what is shown now, pop the row
	local now = Store.Cash()
	roll = { from = math.max(0, (cashShown or now) - (if cashShown then 0 else amount)), to = now, t = 0 }
	E.blCashScale.Scale = 1.15
	Theme.Tween(E.blCashScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	-- "+$X" floater next to the counter
	local fl = getFloater()
	local fx = target.X + 22 + Theme.TextWidth(E.blCash.Text, 24) + 10
	fl.Text = "+" .. Config.Money(amount)
	fl.Position = UDim2.fromOffset(fx, target.Y)
	fl.TextTransparency = 0
	local st = fl:FindFirstChildOfClass("UIStroke")
	if st then st.Transparency = 0 end
	fl.Visible = true
	if Hud.PreviewT then
		fl.Position = UDim2.fromOffset(fx, target.Y - 40 * Hud.PreviewT)
	else
		Theme.Tween(fl, 0.9, { Position = UDim2.fromOffset(fx, target.Y - 40), TextTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		if st then Theme.Tween(st, 0.9, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
		task.delay(0.92, function() fl.Visible = false end)
	end
	-- coins: 4-7 by size of the gain (log scale), staggered, arcing to the money icon
	local W, H = (ctx and ctx.W) or 1000, (ctx and ctx.H) or 560
	local src = from or Vector2.new(W * 0.5, H * 0.5)
	local n = math.clamp(math.floor(math.log10(math.max(10, amount))) - 1, 4, 7)
	for i = 1, n do
		local c = getCoin()
		local a = (i / n) * math.pi * 2
		local spread = Vector2.new(math.cos(a), math.sin(a)) * (18 + (i % 3) * 10)
		local p0 = src + spread
		c.Position = UDim2.fromOffset(p0.X, p0.Y)
		local sc = Theme.ScaleOf(c)
		sc.Scale = 0.4
		c.Visible = true
		if Hud.PreviewT then
			-- renderer: freeze the flight at t
			local k = math.clamp(Hud.PreviewT - (i - 1) * 0.06, 0, 1)
			local mid = (p0 + target) / 2 + Vector2.new(0, -60)
			local q = (1 - k) * (1 - k) * p0 + 2 * (1 - k) * k * mid + k * k * target
			c.Position = UDim2.fromOffset(q.X, q.Y)
			sc.Scale = 1.1 - 0.4 * k
		else
			task.delay((i - 1) * 0.05, function()
				Theme.Tween(sc, 0.15, { Scale = 1.1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				local tw = Theme.Tween(c, 0.55, { Position = UDim2.fromOffset(target.X, target.Y) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				tw.Completed:Connect(function()
					c.Visible = false
					if i == n then
						Theme.Bounce(E.blMoneyIcon, 1.25)
						pcall(function() -- v18: drawn bars jump out round the icon
							(require(script.Parent.Parent:WaitForChild("Vfx", 5)) :: any).CashPop(E.hud, target.X, target.Y, 8, amount)
						end)
					end
				end)
			end)
		end
	end
end

-- per-frame counter roll (0.4 s, ease out)
local function stepCashRoll(dt: number)
	if not roll then return end
	roll.t += dt
	local k = math.clamp(roll.t / 0.4, 0, 1)
	k = 1 - (1 - k) * (1 - k)
	local live = Store.Cash()
	local to = math.max(roll.to, live)
	cashShown = roll.from + (to - roll.from) * k
	if roll.t >= 0.4 then
		roll = nil
		cashShown = nil
	end
end

-- lump detection from the predicted cash (sale, chest, quest, code...): anything well above passive income
local function watchCash(snap: any)
	local now = Store.Cash()
	local clock = os.clock()
	if lastCashSeen then
		local inc = math.max(0, tonumber(snap and snap.income) or 0)
		local dtc = math.max(0.05, clock - lastCashClock)
		local delta = now - lastCashSeen
		if delta > 1 and delta > inc * (dtc * 1.5 + 2) then
			local src = if pendingSrc and os.clock() - pendingSrc.t < 2 then pendingSrc.p else nil
			pendingSrc = nil
			Hud.CashGain(delta, src)
		end
	end
	lastCashSeen = now
	lastCashClock = clock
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

-- the objective line: lobby only, never over the scope, a roll / egg hatch or an open window
local function objectiveShown(): boolean
	return mode == "base" and not cine and not topHidden() and E.objective.Text ~= "" and not (ctx.IsBusy ~= nil and ctx.IsBusy() == true)
end

-- hide the top-centre stack/objective (while the YOU CAUGHT banner or an unlock popup covers it).
-- key: who hides it (default "caught"); shown again when every key released.
function Hud.SetTopHidden(on: boolean, key: string?)
	hiddenBy[key or "caught"] = if on then true else nil
	if E.top then
		E.top.Visible = mode == "train" and not topHidden()
	end
	if E.objective then
		E.objective.Visible = objectiveShown()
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
	fitObjectivePill()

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
	E.blPos = Vector2.new(10, H - 4)
	E.weather.Position = UDim2.new(1, -14, 0, H - 5)
	if E.weatherPill then
		E.weatherPill.Position = UDim2.new(1, -4, 0, H - 2)
		-- the red "2X TRAIN 4:32" line sits above the pill
	end
	E.t2Line.Position = UDim2.new(1, -8, 0, H - 26)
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
	E.objective.Visible = objectiveShown()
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
	local pad = not touch and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
	E.leave.Label.Text = if pad then "LEAVE (B)" elseif kb then "LEAVE (Q)" else "LEAVE"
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
	-- v13: cash roll-up (per frame only while rolling) + gentle objective bob
	if roll then
		stepCashRoll(dt)
		local cm0 = tonumber(snap and snap.cashMul) or 1
		E.blCash.Text = Config.Format(cashShown or Store.Cash()) .. (if cm0 >= 2 then " (x" .. Config.Format(cm0) .. ")" else "")
	end
	if E.eggBadge then
		local n = Kit.EggsToPlace(snap)
		-- "!" while the guide asks to open this window (EQUIP BEST)
		local call = n == 0 and snap ~= nil and type(snap.objective) == "table" and snap.objective.target == "pets"
		E.eggBadge.Visible = n > 0 or call
		if n > 0 or call then
			local txt = if call then "!" elseif n > 99 then "99+" else tostring(n)
			if E.eggBadgeText.Text ~= txt then E.eggBadgeText.Text = txt end
			E.eggBadge.Position = UDim2.fromOffset(6, 6 - math.abs(math.sin(clockT * 3)) * 4)
		end
	end
	if E.objPill and E.objPill.Visible and clockT > (E.objPopUntil or 0) then
		E.objPillScale.Scale = 1 + 0.015 * math.sin(clockT * 3)
	end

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
	if objText ~= "" and obj.target == "pets" and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad" then
		objText ..= " (Y)" -- (PadSigns opens the window)
	end
	if E.objective.Text ~= objText then
		local n = if objText ~= "" then tonumber(obj.n) else nil
		if n then
			if objN and n > objN and objSeen then
				Theme.Sound("tutorial") -- previous step completed (not: ignored)
			end
			objN = n
		end
		objSeen = true
		E.objective.Text = objText
		if objText ~= "" then
			Theme.Pop(E.objective, 0.35, 0.6)
			Theme.Pop(E.objPill, 0.35, 0.6)
			E.objPopUntil = clockT + 0.4
		end
	end
	E.objective.Visible = objectiveShown()
	fitObjectivePill()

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
	watchCash(snap)
	if not roll then
		E.blCash.Text = Config.Format(Store.Cash()) .. (if cm >= 2 then " (x" .. Config.Format(cm) .. ")" else "")
	end
	if E.blRange.Text ~= E.lastBlR or E.blCash.Text ~= E.lastBlC then
		E.lastBlR, E.lastBlC = E.blRange.Text, E.blCash.Text
		fitBottomLeft()
	end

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
	local tbx = E.luckyCount.TextBounds.X
	if tbx <= 0 then tbx = Theme.TextWidth(E.luckyCount.Text, 16) end
	E.luckyPill.Size = UDim2.fromOffset(math.max(56, tbx + (if ready then 18 else 38)), 22)
	-- v13: progress toward the next free charge (full + gold glow ring while charges are banked)
	do
		local luckyN = math.max(1, tonumber(snap.luckyN) or tonumber(Config.LuckyN) or 1)
		local frac = if ready then 1 else math.clamp((tonumber(snap.lucky) or 0) / luckyN, 0, 1)
		E.luckyProg.Size = UDim2.fromScale(frac, 1)
		E.luckyGlow.Transparency = if ready then 0.25 + 0.25 * math.sin(clockT * 4) else 1
	end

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
	-- v13: weather pill around the text, dot in the event colour
	if E.weatherPill then
		local wt = E.weather.Text
		E.weatherPill.Visible = E.weather.Visible and wt ~= ""
		if wt ~= E.lastWeatherText then
			E.lastWeatherText = wt
			E.weatherPill.Size = UDim2.fromOffset(Theme.TextWidth(wt, 15) + 30, 22)
		end
		E.weatherDot.BackgroundColor3 = E.weather.TextColor3
	end
end

return Hud
