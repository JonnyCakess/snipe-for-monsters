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
-- v19: glossy "bubble" look (Gloss.luau, research/UI_RESEARCH.md): candy side buttons, currency pills, gold lucky panel,
--         jelly bars. The objective line moved from the top centre to just above the hotbar: at the top it covered the
--         player's own plot tag (name, picture, income), which hangs exactly there in the normal camera.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Store = require(script.Parent.Parent:WaitForChild("Store"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))
local Hotbar = require(script.Parent:WaitForChild("Hotbar"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local MiniGames = require(script.Parent:WaitForChild("MiniGames")) -- v26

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

local WHITE = Color3.new(1, 1, 1)
local ROUND = UDim.new(0.5, 0)
local CENTER = Vector2.new(0.5, 0.5)
local LINE_INK = Gloss.Colors.Window.Outline -- text that floats over the 3D world: deep navy outline, not black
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

-- a part of the HUD that comes back slides in from its edge of the screen (it goes away at once: nothing may cover the aim)
local function show(o: GuiObject, on: boolean, dx: number, dy: number, delay: number?)
	if on == o.Visible then return end
	o.Visible = on
	if on and E.laid and not Theme.Calm() then
		local rest = Theme.Rest(o, "Position")
		Theme.Spring(o, { Position = rest }, "window", { from = { Position = rest + UDim2.fromOffset(dx, dy) }, delay = delay })
	end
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

-- icon for a Gloss Icon bubble (IconMake): glyph centred in the round bubble
local function glyph(name: string, k: number): (Instance, number) -> ()
	return function(parent, z)
		noInput(Widgets.Icon(name, parent, UDim2.fromScale(k, k * 0.92), UDim2.fromScale(0.5, 0.5), CENTER, z))
	end
end

local function squareButton(parent, name, caption, icon, size, onClick, color: string)
	return Widgets.SquareButton({ Name = name, Parent = parent, Caption = caption, Icon = icon, Px = size, OnClick = onClick, Color = color }).Holder
end

-- give a Gloss.Pill the width of its text (H = its height, size = its text size). Only works when the text changed.
local function fitPill(pill: any, text: string, H: number, size: number)
	if pill.FitText == text then return end
	pill.FitText = text
	pill:SetText(text)
	local left = if pill.Icon then H * 0.4 + math.floor(H * 1.3) / 2 else 0
	pill.Holder.Size = UDim2.fromOffset(math.ceil(left + H * 0.4 + Theme.TextWidth(text, size) + 10), H)
end

-- smallest touch target: 44 real pixels (in design units); 0 with a mouse only
local function touchMin(): number
	return if UserInputService.TouchEnabled then 44 / math.max(0.1, (ctx and ctx.s) or 1) else 0
end

----------------------------------------------------------------------------
-- builders
----------------------------------------------------------------------------
-- BASE: tutorial / guide line. A small orange (= quests) banner above the hotbar with a tilted target badge.
local OBJ_H = 42
local OBJ_TEXT = 24
local OBJ_LEFT = 50 -- room for the badge
local function buildObjective(hud)
	local b = Gloss.Bubble({ Name = "ObjectivePill", Parent = hud, Color = "orange", Size = UDim2.fromOffset(300, OBJ_H), AnchorPoint = CENTER,
		Position = UDim2.new(0.5, 0, 1, -90), Radius = 15, Glint = false, Visible = false, ZIndex = 3 })
	noInput(b.Holder)
	E.objPill = b.Holder
	local badge = Gloss.Bubble({ Name = "Target", Parent = b.Holder, Color = "white", Size = UDim2.fromOffset(50, 50), AnchorPoint = CENTER,
		Position = UDim2.new(0, 15, 0.5, -2), Radius = 17, Shadow = false, Glint = false, ZIndex = 7 })
	badge.Holder.Rotation = -8
	glyph("crosshair", 0.74)(badge.Content, 11)
	E.objective = Theme.Text({ Name = "Objective", Text = "", Size = UDim2.new(1, -OBJ_LEFT - 14, 1, -6), AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, OBJ_LEFT, 0.5, 0), Max = OBJ_TEXT, Stroke = 2.8, StrokeColor = b.Pal.ink, ZIndex = 8, Visible = false, Parent = b.Content })
	E.objective:GetPropertyChangedSignal("Visible"):Connect(function()
		b.Holder.Visible = E.objective.Visible and E.objective.Text ~= ""
	end)
end

-- size the banner to the current text (called on text change and on layout)
local function fitObjectivePill()
	local l, pill = E.objective, E.objPill
	if not l or not pill then return end
	local key = l.Text .. "|" .. math.floor(E.objMaxW or 640)
	if key ~= E.objKey then
		E.objKey = key
		pill.Size = UDim2.fromOffset(math.min(E.objMaxW or 640, Theme.TextWidth(l.Text, OBJ_TEXT) + OBJ_LEFT + 24), OBJ_H)
	end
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
	E.rangeText = autoText({ Name = "Range", Text = "RANGE: 0", TextSize = 36, Height = 42, Stroke = 4, StrokeColor = LINE_INK, ZIndex = 3, LayoutOrder = 2, Parent = row })
	E.rangeText.RichText = true
	-- "x2 0:12" while the 2X TRAIN boost runs, just right of the RANGE line
	E.t2Timer = Gloss.Pill({ Name = "Train2xTimer", Color = "purple", Text = "x2 0:00", Size = UDim2.fromOffset(100, 28), Max = 19, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(1, 8, 0, 21), ZIndex = 3, Visible = false, Parent = top })
	noInput(E.t2Timer.Holder)

	-- line 2: NEXT: <BIOME in its ground colour>
	E.nextText = Theme.Text({ Name = "Next", Text = "NEXT:", Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 41),
		Max = 25, Stroke = 3, StrokeColor = LINE_INK, ZIndex = 3, Parent = top })
	E.nextText.RichText = true

	-- line 3: jelly bar, red fill, "23 / 25"
	E.rangeBar = Gloss.Bar({ Name = "RangeBar", Parent = top, Color = "red", Position = UDim2.fromOffset(0, 73), Size = UDim2.new(1, 0, 0, 28),
		Text = " ", Max = 19, ZIndex = 2 })
	E.progText = E.rangeBar.Label
end

-- bar growth without the shine: it moves with every training shot
local function setRangeBar(v: number)
	local bar = E.rangeBar
	if math.abs(v - bar.Value) < 0.0005 then return end
	local grew = v > bar.Value
	local old = bar.Fill.Size
	bar:Set(v, nil, true)
	if grew and Gloss.Tier() ~= "OFF" then
		local new = bar.Fill.Size
		Theme.Spring(bar.Fill, { Size = new }, "snap", { from = { Size = old } })
	end
end

-- TRAIN: target badge + "+15 / shot" top left
local function buildPerShot(hud)
	E.perShot = Gloss.Pill({ Name = "PerShot", Parent = hud, Text = "+1 / shot", Size = UDim2.fromOffset(150, 34), Max = 23, IconColor = "white",
		IconMake = glyph("crosshair", 0.78), ZIndex = 2, Visible = false })
	noInput(E.perShot.Holder)
end

local function buildTrain2x(hud)
	local holder = New("Frame", { Name = "Train2x", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.62, 0.4), Size = UDim2.fromOffset(T2, T2), ZIndex = 3, Visible = false, Parent = hud })
	E.t2 = holder
	E.t2Scale = Theme.ScaleOf(holder)
	local b = Gloss.BubbleButton({ Name = "Bubble", Parent = holder, Color = "purple", Size = UDim2.fromScale(1, 1), H = T2, Radius = ROUND, ZIndex = 3,
		OnClick = function()
			if not t2Shown then return end
			ctx.Action("Train2x")
			Hud._t2PopOut(false)
		end })
	Widgets.Icon("hand", b.Content, UDim2.fromScale(0.62, 0.6), UDim2.fromScale(0.5, 0.45), CENTER, 6)
	Theme.Text({ Name = "X2", Text = "x2", Size = UDim2.fromScale(0.56, 0.44), Position = UDim2.fromScale(1.12, 1.02), AnchorPoint = Vector2.new(1, 1),
		Max = 32, Stroke = 3.5, StrokeColor = b.Pal.ink, ZIndex = 12, Parent = holder })
	E.t2Cap = Theme.Text({ Name = "Timer", Text = "FREE", Size = UDim2.new(1, 30, 0, 26), Position = UDim2.new(0.5, 0, 1, 5), AnchorPoint = Vector2.new(0.5, 0),
		Max = 22, Stroke = 3, StrokeColor = Gloss.Palettes.green.ink, Color = Theme.OkGreen, ZIndex = 12, Parent = holder })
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
	t2Tween = nil
	E.t2.Rotation = 0
	E.t2.Visible = true
	Theme.Spring(E.t2Scale, { Scale = 1 }, "bouncy", { from = { Scale = 0 } })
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
		Theme.Place(E.t2Scale, "Scale", 1)
	else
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

-- top right: gold (= luck) banner with the clover breaking out, jelly bar "196 TO GO" / "3 READY", blue DETAILS.
-- The whole card opens the window: DETAILS alone is too small for a finger.
local function buildLucky(hud)
	local card = New("Frame", { Name = "LuckyCard", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(200, 118), ZIndex = 3, Parent = hud })
	E.lucky = card
	local banner = Gloss.Bubble({ Name = "Banner", Parent = card, Color = "gold", Position = UDim2.fromOffset(28, 8), Size = UDim2.fromOffset(170, 42), Radius = 15,
		Glint = false, ZIndex = 3 })
	E.luckyText = Theme.Text({ Name = "Title", Text = "LUCKY SNIPE", Size = UDim2.new(1, -52, 1, -8), Position = UDim2.new(1, -9, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5), Max = 22, Stroke = 2.6, StrokeColor = banner.Pal.ink, ZIndex = 7, Parent = banner.Content })
	E.luckyClover = Widgets.Icon("clover", card, UDim2.fromOffset(62, 57), UDim2.fromOffset(29, 28), CENTER, 9)
	E.luckyClover.Rotation = -8
	E.luckyBar = Gloss.Bar({ Name = "Counter", Parent = card, Color = "gold", Position = UDim2.fromOffset(44, 54), Size = UDim2.fromOffset(148, 25), Text = "0",
		Max = 17, ZIndex = 3 })
	local d = Gloss.BubbleButton({ Name = "Details", Parent = card, Color = "blue", Text = "DETAILS", Max = 18, Radius = 12, Size = UDim2.fromOffset(112, 32),
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(118, 84), ZIndex = 4, OnClick = function() ctx.OpenPanel("Lucky") end })
	d.Btn.Position, d.Btn.Size = UDim2.fromOffset(-62, -84), UDim2.fromOffset(200, 118)
end

local function buildSides(hud)
	-- left: Shop + Index
	local left = New("Frame", { Name = "Left", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(74, 160), ZIndex = 2, Parent = hud })
	E.left = left
	E.leftScale = Theme.ScaleOf(left)
	local shop = squareButton(left, "Shop", "Shop", "basketred", 74, function() ctx.OpenPanel("Shop") end, "red")
	shop.Position = UDim2.fromOffset(0, 0)
	local idx = squareButton(left, "Index", "Index", "book", 74, function() ctx.OpenPanel("Index") end, Gloss.Colors.Header.index)
	idx.Position = UDim2.fromOffset(0, 86)

	-- right: My Animals (gold square, blue paw). Quests are opened at the Bounty Hunter in the world.
	local right = New("Frame", { Name = "Right", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(60, 60), ZIndex = 2, Parent = hud })
	E.right = right
	E.rightScale = Theme.ScaleOf(right)
	-- (60 units because the crown ADMIN button hangs under it at y 70; the column is scaled up to match the left one)
	local ani = squareButton(right, "Animals", "Pets", "pawblue", 60, function() ctx.OpenPanel("Animals") end, Gloss.Colors.Header.pets)
	ani.Position = UDim2.fromOffset(0, 0)
	-- v20: Backpack = pick a monster to hold in the hands. Under Pets, or left of it where there is no room (E.placeRight)
	local pack = squareButton(right, "Backpack", "Backpack", "backpack", 60, function() ctx.OpenPanel("Backpack") end, Gloss.Colors.Header.backpack)
	local cap = pack:FindFirstChild("Caption", true)
	if cap then (cap :: any).Size = UDim2.new(1, -5, 0.4, 0) end -- (a long word: keep it on the button)
	E.placeRight = function()
		local under = E.rightColumn == true
		pack.Position = if under then UDim2.fromOffset(0, 70) else UDim2.fromOffset(-75, 0)
		local admin = right:FindFirstChild("Admin") -- (made later by PanelAdmin, admins only)
		if admin and admin:IsA("GuiObject") then admin.Position = UDim2.fromOffset(0, if under then 140 else 70) end
	end
	right.ChildAdded:Connect(E.placeRight)
	-- v14: red count badge while bought eggs wait to be placed in the pen
	local bd = Gloss.Bubble({ Name = "EggBadge", Parent = ani, Color = "red", Size = UDim2.fromOffset(27, 27), Radius = ROUND, AnchorPoint = CENTER,
		Position = UDim2.fromOffset(4, 4), Glint = false, Shadow = false, Visible = false, ZIndex = 14 })
	E.eggBadge = bd.Holder
	E.eggBadgeText = Theme.Text({ Name = "N", Text = "1", Size = UDim2.new(1, -4, 1, 0), Position = UDim2.new(0.5, 0, 0.5, -1),
		AnchorPoint = CENTER, Max = 19, Stroke = 2, StrokeColor = bd.Pal.ink, ZIndex = 19, Parent = bd.Holder })
end

-- bottom left: target pill (range) + settings gear, "$" pill (cash)
local BL_H, BL_TEXT, BL_STEP = 33, 23, 43 -- pill height, text size, distance between the rows
local function buildBottomLeft(hud)
	local bl = New("Frame", { Name = "BottomLeft", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -4),
		Size = UDim2.fromOffset(240, BL_STEP * 2), ZIndex = 2, Parent = hud })
	E.bl = bl
	local function pill(name, y, o)
		o.Name, o.Parent, o.AnchorPoint, o.Position = name, bl, Vector2.new(0, 0.5), UDim2.fromOffset(9, y + BL_STEP / 2)
		o.Size, o.Max, o.Text, o.ZIndex = UDim2.fromOffset(110, BL_H), BL_TEXT, "0", 2
		local p = Gloss.Pill(o)
		noInput(p.Holder)
		return p
	end
	E.rangePill = pill("RangeRow", 0, { IconColor = "white", IconMake = glyph("crosshair", 0.78) })
	E.cashPill = pill("CashRow", BL_STEP, { IconColor = "green", Icon = "$" })
	E.blRange, E.blCash = E.rangePill.Label, E.cashPill.Label
	E.blRangeRow = E.rangePill.Holder
	E.blCashScale = Theme.ScaleOf(E.cashPill.Holder)
	E.blMoneyIcon = E.cashPill.Icon.Holder
	E.gear = Gloss.BubbleButton({ Name = "Settings", Parent = bl, Color = "white", Size = UDim2.fromOffset(34, 34), Radius = ROUND, AnchorPoint = CENTER,
		Position = UDim2.fromOffset(150, BL_STEP / 2), Glint = false, Shadow = false, ZIndex = 3, OnClick = function() ctx.OpenPanel("Help") end })
	Widgets.Icon("gear", E.gear.Content, UDim2.fromScale(0.96, 0.9), UDim2.fromScale(0.5, 0.5), CENTER, 6)
end

local function fitBottomLeft(range: string, cash: string)
	fitPill(E.rangePill, range, BL_H, BL_TEXT)
	fitPill(E.cashPill, cash, BL_H, BL_TEXT)
	E.gear.Holder.Position = UDim2.fromOffset(9 + E.rangePill.Holder.Size.X.Offset + 28, BL_STEP / 2)
end

-- bottom right: small weather pill (indigo countdown, candy in the event's colour while one runs), "2X TRAIN 4:32" above it
local WEATHER_H, WEATHER_TEXT = 26, 17
local function buildBottomRight(hud)
	E.weather = Gloss.Pill({ Name = "WeatherPill", Parent = hud, Text = "", Size = UDim2.fromOffset(200, WEATHER_H), Max = WEATHER_TEXT, AnchorPoint = Vector2.new(1, 1),
		ZIndex = 2, Visible = false })
	noInput(E.weather.Holder)
	E.t2Line = Gloss.Pill({ Name = "Train2xLine", Parent = hud, Color = "purple", Text = "", Size = UDim2.fromOffset(150, WEATHER_H), Max = WEATHER_TEXT, AnchorPoint = Vector2.new(1, 1),
		ZIndex = 2, Visible = false })
	noInput(E.t2Line.Holder)
	-- v23: the weekly boss: when it comes, or its health while it is here
	E.bossPill = Gloss.Pill({ Name = "BossPill", Parent = hud, Text = "", Size = UDim2.fromOffset(200, WEATHER_H), Max = WEATHER_TEXT, AnchorPoint = Vector2.new(1, 0),
		ZIndex = 2, Visible = false })
	noInput(E.bossPill.Holder)
end

-- v23: "INVITE +10%" left of the lucky card: Roblox's own invite window; shows the running bonus while friends are here
local INVITE_H = 38
local function buildInvite(hud)
	E.invite = Gloss.BubbleButton({ Name = "Invite", Parent = hud, Color = "green", Text = "", Max = 20, Radius = 14, Size = UDim2.fromOffset(150, INVITE_H), AnchorPoint = Vector2.new(1, 0),
		Glint = false, ZIndex = 3, OnClick = function()
			ctx.Action("Invite")
			task.spawn(function()
				local ok = pcall(function()
					local Social = game:GetService("SocialService")
					local me = game:GetService("Players").LocalPlayer
					if not Social:CanSendGameInviteAsync(me) then error("not allowed") end
					Social:PromptGameInvite(me)
				end)
				if not ok then ctx.Toast("Invites are not open right now. Friends can join you from the Roblox app!", Theme.FailRed) end
			end)
		end })
end

-- v24: REWARDS (login streak, group gift) left of INVITE, a red "!" while today's reward waits
local function buildRewards(hud)
	E.rewards = Gloss.BubbleButton({ Name = "Rewards", Parent = hud, Color = "gold", Text = "REWARDS", Max = 20, Radius = 14, Size = UDim2.fromOffset(122, INVITE_H), AnchorPoint = Vector2.new(1, 0),
		Glint = false, ZIndex = 3, OnClick = function() ctx.OpenPanel("Rewards") end })
	local bd = Gloss.Bubble({ Name = "Badge", Parent = E.rewards.Holder, Color = "red", Size = UDim2.fromOffset(25, 25), Radius = ROUND, AnchorPoint = CENTER, Position = UDim2.fromOffset(3, 4),
		Glint = false, Shadow = false, Visible = false, ZIndex = 12 })
	Theme.Text({ Name = "N", Text = "!", Size = UDim2.new(1, -4, 1, 0), Position = UDim2.new(0.5, 0, 0.5, -1), AnchorPoint = CENTER, Max = 19, Stroke = 2, StrokeColor = bd.Pal.ink, ZIndex = 17, Parent = bd.Holder })
	E.rewardsBadge = bd.Holder
end

-- v25: the running event: its name and the candy canes
local function buildEvent(hud)
	E.event = Gloss.BubbleButton({ Name = "Event", Parent = hud, Color = "cyan", Text = Config.Event.short, Max = 20, Radius = 14, Size = UDim2.fromOffset(122, INVITE_H), AnchorPoint = Vector2.new(1, 0),
		Glint = false, ZIndex = 3, Visible = false, OnClick = function() ctx.OpenPanel("Event") end })
	E.eventCandy = Gloss.Pill({ Name = "Candy", Parent = E.event.Holder, Text = "0", Size = UDim2.fromOffset(76, 23), Max = 17, Color = "red", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 8, 1, -3), ZIndex = 9 })
	require(script.Parent:WaitForChild("PanelEvent")).Cane(E.eventCandy.Holder, 32, UDim2.new(0, 0, 0.5, 0), 18)
end
local function eventShown(): boolean
	return mode == "base" and not cine and not topHidden() and not (ctx.IsBusy ~= nil and ctx.IsBusy() == true) and E.eventOn == true
end

local function inviteShown(): boolean
	return mode == "base" and not cine and not topHidden() and not (ctx.IsBusy ~= nil and ctx.IsBusy() == true)
end

----------------------------------------------------------------------------
-- money in (PS99 style): coins (notes for big sums) jump out of the place where it was earned, hang for a moment and fly along a
-- curve to the "$" bubble. The counter starts to roll when the first one lands and every landing gives it a small push.
-- Money out: the counter runs down and dips. Pooled (8 coins + 8 notes, made at first use), moved by Hud.Step, no extra loops.
----------------------------------------------------------------------------
local FLOAT_POOL = 4
local FLY_POOL = 8 -- of each kind
local OUT, HANG, FLY, GAP = 0.2, 0.05, 0.36, 0.045 -- jump out, wait, flight, one after the other
local ROLL = 0.5
local floatPool: { TextLabel } = {}
local flyPool: { [string]: { any } } = { coin = {}, money = {} }
local flying: { any } = {}
local floatIdx, flyIdx = 0, 0
local cashShown: number? = nil -- value on the counter while rolling
local roll: { from: number, to: number, t: number }? = nil
local lastCashSeen: number? = nil
local pendingSrc: { p: Vector2, t: number }? = nil

-- public: where the next detected cash gain comes from (design units, e.g. the sell booth on screen); optional.
-- Without it: the button that was pressed last (claim, sell ...), else the player in the middle of the screen
function Hud.CashSource(p: Vector2)
	if typeof(p) == "Vector2" then pendingSrc = { p = p, t = os.clock() } end
end
local lastCashClock = 0

local function cashIconPos(): Vector2
	-- "$" bubble centre in design units (E.bl anchored bottom-left at E.blPos, cash = second row)
	local p = E.blPos or Vector2.new(10, 556)
	return Vector2.new(p.X + 9 + BL_H * 0.4, p.Y - BL_STEP / 2)
end

local function earnedAt(): Vector2
	local W, H = (ctx and ctx.W) or 1000, (ctx and ctx.H) or 560
	local px = Theme.LastPress(2)
	if px and ctx and ctx.root then
		local p = (px - ctx.root.AbsolutePosition) / math.max(0.1, ctx.s or 1)
		if p.X > 0 and p.Y > 0 and p.X < W and p.Y < H then return p end
	end
	return Vector2.new(W * 0.5, H * 0.56)
end

local function getFloater(): TextLabel
	floatIdx = floatIdx % FLOAT_POOL + 1
	local l = floatPool[floatIdx]
	if not l then
		l = Theme.Text({ Name = "CashFloat", Text = "", Size = UDim2.fromOffset(220, 34), AnchorPoint = Vector2.new(0, 0.5), Max = 29, Stroke = 3.2, StrokeColor = Gloss.Palettes.green.ink,
			Color = Theme.HudCash, XAlign = "Left", ZIndex = 9, Visible = false, Parent = E.fly })
		noInput(l)
		floatPool[floatIdx] = l
	end
	return l
end

local function getPiece(kind: string): any
	flyIdx = flyIdx % FLY_POOL + 1
	local c = flyPool[kind][flyIdx]
	if not c then
		local f = Widgets.Icon(kind, E.fly, if kind == "coin" then UDim2.fromOffset(34, 31) else UDim2.fromOffset(44, 38), UDim2.new(), CENTER, 10)
		f.Name = "FlyCoin"
		f.Visible = false
		noInput(f)
		c = { f = f, sc = Theme.ScaleOf(f) }
		flyPool[kind][flyIdx] = c
	end
	for i, o in ipairs(flying) do -- (still in the air from the gain before)
		if o == c then table.remove(flying, i) break end
	end
	return c
end

-- "+$X" next to the counter: jumps up, stays readable, fades
local function floater(amount: number)
	local target = cashIconPos()
	local fl = getFloater()
	local fx = target.X + 22 + Theme.TextWidth(E.blCash.Text, BL_TEXT) + 30
	fl.Text = "+" .. Config.Money(amount)
	fl.TextTransparency = 0
	local st = fl:FindFirstChildOfClass("UIStroke")
	if st then Theme.Place(st, "Transparency", 0) end
	fl.Visible = true
	if Hud.PreviewT then
		fl.Position = UDim2.fromOffset(fx, target.Y - 40 * Hud.PreviewT)
		return
	end
	Theme.Place(fl, "TextTransparency", 0)
	Theme.Spring(Theme.ScaleOf(fl), { Scale = 1 }, "bouncy", { from = { Scale = 0.4 } })
	Theme.Spring(fl, { Position = UDim2.fromOffset(fx, target.Y - 30) }, "pop", { from = { Position = UDim2.fromOffset(fx, target.Y) } })
	local my = floatIdx
	task.delay(0.75, function()
		if floatPool[my] ~= fl then return end
		Theme.Tween(fl, 0.25, { TextTransparency = 1 })
		if st then Theme.Tween(st, 0.25, { Transparency = 1 }) end
	end)
end

-- public: show a cash gain of `amount`. from = design-unit point the coins fly from (default: where it was earned).
-- Safe to call from anywhere (Effects / ModeController can pass the world-to-screen point of a sale or chest).
function Hud.CashGain(amount: number, from: Vector2?)
	if not E.hud or not E.blCash or type(amount) ~= "number" or amount <= 0 then return end
	if mode == "snipe" or cine or not E.bl.Visible then return end -- counter hidden: nothing to fly to
	if Theme.Calm() and not Hud.PreviewT then return end -- (the number just changes)
	local now = Store.Cash()
	roll = { from = math.max(0, cashShown or now - amount), to = now, t = if Hud.PreviewT then 0 else -(OUT + HANG + FLY) }
	if Hud.PreviewT then
		cashShown = nil
		floater(amount)
	else
		cashShown = roll.from
	end
	-- 5-8 pieces by size of the gain (log scale)
	Hud.FlyCoins(from or earnedAt(), math.clamp(math.floor(math.log10(math.max(10, amount))) + 1, 5, 8), amount)
	if #flying > 0 then flying[#flying].gain = amount end
end

local function poseFlight(c: any, t: number)
	local f = c.f
	if t < 0 then
		f.Visible = false
		return
	end
	f.Visible = true
	if t < OUT + HANG then -- jumps out, slows down
		local k = math.clamp(t / OUT, 0, 1)
		local e = 1 - (1 - k) ^ 3
		local p = c.p0:Lerp(c.p1, e)
		f.Position = UDim2.fromOffset(p.X, p.Y - math.sin(k * math.pi) * 14)
		c.sc.Scale = 0.3 + 0.85 * e
		f.Rotation = c.spin * (1 - e)
	else -- falls into the counter, faster and faster
		local k = math.clamp((t - OUT - HANG) / FLY, 0, 1)
		local e = k * k * (0.55 + 0.45 * k)
		local a, b = c.p1:Lerp(c.mid, e), c.mid:Lerp(c.p2, e)
		local p = a:Lerp(b, e)
		f.Position = UDim2.fromOffset(p.X, p.Y)
		c.sc.Scale = 1.15 - 0.5 * e
		f.Rotation = -c.spin * 0.6 * e
	end
end

-- n coins fly from a design-unit point (default: screen centre) to the money icon, which jumps at every landing.
-- Only a picture: no number changes (v21: also used by Client/Tutorial)
function Hud.FlyCoins(from: Vector2?, n: number, amount: number)
	if not E.hud or not E.bl.Visible or (Theme.Calm() and not Hud.PreviewT) then return end
	local target = cashIconPos()
	local W, H = (ctx and ctx.W) or 1000, (ctx and ctx.H) or 560
	local src = from or Vector2.new(W * 0.5, H * 0.5)
	local kind = if amount >= 1e6 then "money" else "coin"
	n = math.min(n, FLY_POOL)
	for i = 1, n do
		local c = getPiece(kind)
		local a = (i / n) * math.pi * 2 + 0.6
		local r = 44 + (i * 5 % 3) * 17
		c.p0, c.p1, c.p2 = src, src + Vector2.new(math.cos(a) * r * 1.25, math.sin(a) * r * 0.8 - 12), target
		c.mid = c.p1:Lerp(target, 0.45) + Vector2.new(0, -70 - (i % 3) * 26)
		c.spin = if i % 2 == 0 then 50 else -40
		c.t, c.gain, c.last, c.amount = -(i - 1) * GAP, nil, i == n, amount
		if Hud.PreviewT then -- renderer: freeze the flight
			poseFlight(c, (OUT + HANG + FLY) * math.clamp(Hud.PreviewT - (i - 1) * 0.06, 0, 1))
		else
			poseFlight(c, c.t)
			table.insert(flying, c)
		end
	end
end

local function stepFlight(dt: number)
	for i = #flying, 1, -1 do
		local c = flying[i]
		c.t += dt
		if c.t < OUT + HANG + FLY then
			poseFlight(c, c.t)
		else
			table.remove(flying, i)
			c.f.Visible = false
			Theme.Punch(E.blMoneyIcon, if c.last then 0.3 else 0.12)
			Theme.Punch(E.cashPill.Holder, if c.last then 0.14 else 0.045)
			if c.gain then floater(c.gain) end
			if c.last then
				pcall(function() -- v18: drawn bars jump out round the icon
					(require(script.Parent.Parent:WaitForChild("Vfx", 5)) :: any).CashPop(E.hud, c.p2.X, c.p2.Y, 8, c.amount)
				end)
			end
		end
	end
end

-- per-frame counter roll (ease out)
local function stepCashRoll(dt: number)
	if not roll then return end
	roll.t += dt
	local k = math.clamp(roll.t / ROLL, 0, 1)
	k = 1 - (1 - k) * (1 - k)
	local live = Store.Cash()
	local to = if roll.to > roll.from then math.max(roll.to, live) else live
	cashShown = roll.from + (to - roll.from) * k
	if roll.t >= ROLL then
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
		elseif delta < -1 and mode ~= "snipe" and not Theme.Calm() then -- spent
			roll = { from = cashShown or lastCashSeen :: number, to = now, t = 0 }
			cashShown = (roll :: any).from
			Theme.Punch(E.cashPill.Holder, -0.09)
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
	E.zfill.Size = UDim2.new(1, 0, frac, (1 - frac) * E.zfillMin) -- at least a full circle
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

local CAP = 40 -- keycap size (touch: at least 44 real pixels, see Hud.Layout)
-- white glossy keycap with a dark letter ("W" / "S", "+" / "-" on touch)
local function keycap(parent, name, letter, anchorY, onClick)
	return Gloss.BubbleButton({ Name = name, Parent = parent, Color = "white", Text = letter, TextColor = Gloss.Palettes.white.ink, TextStroke = 0, Max = 26, Radius = 12,
		AnchorPoint = Vector2.new(0.5, anchorY), Position = UDim2.new(0, 22, anchorY, 0), Size = UDim2.fromOffset(CAP, CAP), Glint = false, ZIndex = 5, OnClick = onClick })
end

local function buildControls(hud)
	-- LEAVE: wide red button, bottom centre
	E.leave = Gloss.BubbleButton({ Parent = hud, Name = "Leave", Color = "red", Text = "LEAVE", Max = 32, Deep = true, Radius = 22,
		Size = UDim2.fromOffset(216, 58), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), ZIndex = 4,
		Visible = false, OnClick = function() ctx.Fire("Mode", "base") end })

	local snipe = New("Frame", { Name = "SnipeControls", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 3, Parent = hud })
	E.snipe = snipe
	E.shoot = Gloss.BubbleButton({ Parent = snipe, Name = "Shoot", Color = "red", Text = "SHOOT", Radius = ROUND, Max = 27, Deep = true,
		Size = UDim2.fromOffset(116, 116), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -24), ZIndex = 4,
		Sound = false, OnClick = function() ctx.Fire("Shoot") end })
	E.shoot.Label.Position, E.shoot.LabelDepth.Position = UDim2.fromScale(0.5, 0.72), UDim2.new(0.5, 0, 0.72, 3)
	Widgets.Icon("ring", E.shoot.Content, UDim2.fromOffset(56, 51), UDim2.fromScale(0.5, 0.36), CENTER, 8)

	-- v9e: LUCKY SNIPE on/off toggle (right side of the scope, like SFA's clover "ON / TURN OFF" button).
	-- Shown while the player has Lucky Snipe charges; click/tap it or press E. Server: Actions.ToggleLucky.
	local function toggleLucky()
		if mode ~= "snipe" or not E.luckyTgl.Holder.Visible then return end
		Theme.Sound("click")
		ctx.Action("ToggleLucky")
	end
	-- gold = lucky on, grey = off (still pressable)
	local lk = Gloss.BubbleButton({ Name = "LuckyToggle", Parent = snipe, Color = "gold", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, -70),
		Size = UDim2.fromOffset(196, 64), Radius = 21, Glint = false, Sound = false, Visible = false, ZIndex = 4, OnClick = toggleLucky })
	local cl = Widgets.Icon("clover", lk.Content, UDim2.fromOffset(62, 57), UDim2.new(0, 28, 0.5, -4), CENTER, 8)
	cl.Rotation = -8
	E.luckyTglText = Theme.Text({ Name = "State", Text = "LUCKY ON", Size = UDim2.new(1, -72, 0, 32), Position = UDim2.fromOffset(62, 2),
		XAlign = "Left", Max = 25, Stroke = 2.8, StrokeColor = lk.Pal.ink, ZIndex = 9, Parent = lk.Content })
	E.luckyTglSub = Theme.Text({ Name = "Sub", Text = "", Size = UDim2.new(1, -72, 0, 21), Position = UDim2.fromOffset(62, 32),
		XAlign = "Left", Max = 17, Stroke = 2.2, StrokeColor = lk.Pal.ink, ZIndex = 9, Parent = lk.Content })
	E.luckyTgl = lk
	UserInputService.InputBegan:Connect(function(input, gpe)
		if not gpe and input.KeyCode == Enum.KeyCode.E then -- v10: E (prompts are off while sniping, so E is free)
			toggleLucky()
		end
	end)

	local zoom = New("Frame", { Name = "Zoom", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 24, 0.5, 0), Size = UDim2.fromOffset(170, 280), ZIndex = 4, Parent = snipe })
	E.zoom = zoom
	E.zIn = keycap(zoom, "In", "W", 0, function() ctx.Fire("Zoom", ZOOM_STEP) end)
	E.zOut = keycap(zoom, "Out", "S", 1, function() ctx.Fire("Zoom", -ZOOM_STEP) end)
	E.zInText = Theme.Text({ Name = "InText", Text = "ZOOM IN", Size = UDim2.fromOffset(120, 27), AnchorPoint = Vector2.new(0, 0.5),
		Max = 21, Stroke = 3, StrokeColor = LINE_INK, XAlign = "Left", ZIndex = 5, Parent = zoom })
	E.zOutText = Theme.Text({ Name = "OutText", Text = "ZOOM OUT", Size = UDim2.fromOffset(120, 27), AnchorPoint = Vector2.new(0, 0.5),
		Max = 21, Stroke = 3, StrokeColor = LINE_INK, XAlign = "Left", ZIndex = 5, Parent = zoom })

	-- the invisible track is as wide as a finger; the visible groove, the jelly fill and the target knob lie inside it
	local track = New("TextButton", { Name = "Track", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0, 22, 0, 64), Size = UDim2.new(0, 44, 1, -128), ZIndex = 5, Parent = zoom })
	E.ztrack = track
	local GW, PAD = 20, 3
	local groove = Gloss.Well({ Name = "Groove", Parent = track, Color = "red", Radius = ROUND, H = GW, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, GW, 1, GW), ZIndex = 5 }).Holder
	Theme.Stroke(groove, 2.5, Gloss.Palettes.red.ink, true)
	noInput(groove)
	E.zfillMin = GW - PAD * 2
	local zfill = New("Frame", { Name = "Fill", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromScale(1, 0), ZIndex = 6, Parent = New("Frame", { Name = "Lane", BackgroundTransparency = 1,
			Position = UDim2.fromOffset(PAD, PAD), Size = UDim2.new(1, -PAD * 2, 1, -PAD * 2), ZIndex = 6, Parent = groove }) })
	Theme.Corner(zfill, ROUND)
	Theme.Gradient(zfill, Gloss.Palettes.red.hi, Gloss.Palettes.red.low, 0)
	local streak = New("Frame", { Name = "Streak", BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, BorderSizePixel = 0, Position = UDim2.new(0.2, 0, 0, 6),
		Size = UDim2.new(0.2, 0, 1, -12), ZIndex = 6, Parent = zfill })
	Theme.Corner(streak, ROUND)
	E.zfill = zfill
	local knob = Gloss.Bubble({ Name = "Knob", Parent = track, Color = "white", Size = UDim2.fromOffset(42, 42), Radius = ROUND, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 1),
		Glint = false, ZIndex = 7 })
	glyph("crosshair", 0.8)(knob.Content, 10)
	noInput(knob.Holder)
	E.knob = knob.Holder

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
	E.rimStroke = Theme.Stroke(E.rim, 8, WHITE, true)
	-- metal ring: light from the top left, like every other part
	New("UIGradient", { Rotation = 65, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("5fd0e6")),
		ColorSequenceKeypoint.new(0.3, Color3.fromHex("1f6a80")), ColorSequenceKeypoint.new(0.75, Color3.fromHex("123c4c")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("2f93aa")) }), Parent = E.rimStroke })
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

	-- chunky title: white letters, navy outline, a second copy below as depth
	E.header = New("Frame", { Name = "Header", BackgroundTransparency = 1, AnchorPoint = CENTER, Size = UDim2.fromOffset(560, 54), Position = UDim2.new(0.5, 0, 0.12, 0),
		ZIndex = 4, Visible = false, Parent = full })
	E.headerStrokes = {}
	for i = 1, 2 do
		local l = Theme.Text({ Name = if i == 1 then "Depth" else "Label", Text = "SHOOT A MONSTER!", Size = UDim2.fromScale(1, 1), Position = if i == 1 then UDim2.fromScale(0, 0.09) else UDim2.new(),
			Max = 100, Stroke = 4, StrokeColor = LINE_INK, Color = if i == 1 then LINE_INK else WHITE, ZIndex = 3 + i, Parent = E.header })
		table.insert(E.headerStrokes, l:FindFirstChildOfClass("UIStroke"))
	end

	-- v6: biome pill in the biome's colour under the header, like SFA's pill slot
	E.biomePill = Gloss.Pill({ Name = "BiomePill", Parent = full, Color = "green", Text = "", Size = UDim2.fromOffset(240, 32), AnchorPoint = CENTER,
		Position = UDim2.new(0.5, 0, 0.2, 0), Visible = false, ZIndex = 4 })

	-- aim hint: red "TOO FAR!" pill + "Need X Range"
	local aim = New("Frame", { Name = "Aim", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.5, 60), Size = UDim2.fromOffset(420, 70), Visible = false, ZIndex = 4, Parent = center })
	E.aim = aim
	Gloss.Pill({ Name = "TooFar", Parent = aim, Color = "red", Text = "TOO FAR!", Max = 25, Size = UDim2.fromOffset(156, 38), AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0), ZIndex = 5 })
	E.aimNeed = Theme.Text({ Name = "Need", Text = "", Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 42), Max = 20, Stroke = 3,
		StrokeColor = Gloss.Palettes.red.ink, ZIndex = 5, Visible = false, Parent = aim })
end

----------------------------------------------------------------------------
-- public
----------------------------------------------------------------------------
function Hud.Init(c)
	ctx = c
	E.fly = New("Frame", { Name = "Fly", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 8, Parent = c.root }) -- flying money: over the windows
	noInput(E.fly)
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
	buildInvite(hud)
	buildRewards(hud)
	buildEvent(hud)
	buildTrain2x(hud)
	buildControls(hud)
	MiniGames.Init(c, hud, function(open: boolean) -- while a game is open its window has the side of the screen for itself
		E.playing = open
		Hud.SetMode(mode)
		E.placeT2()
	end)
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
	return (ctx and ctx.topInset) or 60
end

-- the objective line: lobby only, never over the scope, a roll / egg hatch or an open window
local function objectiveShown(): boolean
	return mode == "base" and not cine and not topHidden() and E.objective.Text ~= "" and not (ctx.IsBusy ~= nil and ctx.IsBusy() == true)
end

-- v21 (Client/Tutorial). Line = { text, target?, range? }: replaces the server's line during a REPLAY (range = the practice
-- number on the training bar). OwnSound = the tutorial plays the "step done" sound with its check mark, not the line.
Hud.Line = nil :: any
Hud.OwnSound = false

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
	if E.invite then
		show(E.invite.Holder, inviteShown(), 0, -90)
		show(E.rewards.Holder, inviteShown(), 0, -90)
		show(E.event.Holder, eventShown(), 0, -90)
	end
end

-- W,H = root size in design units, s = ui scale, vp = viewport pixels
function Hud.Layout(W: number, H: number, s: number, vp: Vector2, portrait: boolean)
	if not E.hud then return end
	local topInset = ctx.topInset or 64
	local freeL = ctx.topFreeL or 170
	local tmin = touchMin()

	-- top-right lucky card
	local cardW = 200
	Theme.Place(E.lucky, "Position", UDim2.new(1, -8, 0, 4))

	-- training stack: centred in the top-bar row when it clears the Roblox buttons and the lucky card
	local maxW = math.min(TOP_W, W - 2 * math.max(freeL, cardW + 16))
	local ts = 1
	local topY = 4
	if maxW < TOP_W * 0.8 then
		ts = math.min(1, (W - 20) / TOP_W)
		topY = math.max(topInset, 6 + 118) + 6
	elseif maxW < TOP_W then
		ts = maxW / TOP_W
	end
	E.topScale.Scale = ts
	Theme.Place(E.top, "Position", UDim2.new(0.5, 0, 0, topY))
	E.topBottom = topY + TOP_H * ts + 2

	-- "+15 ⊕ / shot": top left, fully on-screen just BELOW the Roblox top-bar row (never under its buttons)
	E.perShot.Holder.Position = UDim2.fromOffset(20, if portrait then E.topBottom + 10 else math.max(8, topInset + 6))

	-- v26 mini games: button beside (portrait: under) the "/ shot" pill, window on the left below the Roblox buttons
	local py = E.perShot.Holder.Position.Y.Offset
	if portrait then
		local y = E.topBottom + 100
		MiniGames.Layout(20, py + 44, 10, y, W - 20, math.clamp(H - 98 - 66 - y, 300, 560))
	else
		local y = math.max(8, topInset + 2)
		MiniGames.Layout(20, py + 44, 12, y, math.clamp(W * 0.38, 330, 420), math.min(500, H - y - 8))
	end
	E.placeT2 = function()
		E.t2.Position = if portrait and E.playing then UDim2.new(1, -56, 0, E.topBottom + 40) else UDim2.fromScale(0.62, 0.4)
	end
	E.placeT2()

	-- side buttons: vertically centred between the lucky card and the bottom-left rows
	local midTop, midBot = math.max(topInset, 120) + 4, H - 80
	local mid = (midTop + midBot) / 2
	local avail = midBot - midTop
	local ls = math.clamp(avail / 160, 0.6, 1.12)
	local rsc = ls * 74 / 60
	E.leftScale.Scale = ls
	E.rightScale.Scale = rsc
	Theme.Place(E.left, "Position", UDim2.new(0, 10, 0, mid))
	-- Pets lines up with Shop (the ADMIN button then with Index); not under the SERVER LUCK banner (.. 208)
	local rTop = mid - 80 * ls
	if not portrait then rTop = math.max(rTop, math.min(220, midBot - 130 * rsc)) end
	Theme.Place(E.right, "Position", UDim2.new(1, -10, 0, rTop + 30 * rsc))
	E.rightColumn = not UserInputService.TouchEnabled and rTop + 200 * rsc <= midBot + 20 -- (touch: Roblox's jump button is below)
	E.placeRight()

	-- bottom rows
	Theme.Place(E.bl, "Position", UDim2.new(0, 10, 0, H - 4))
	E.blPos = Vector2.new(10, H - 4)
	local gearHit = math.max(0, tmin - 34)
	E.gear.Btn.Position, E.gear.Btn.Size = UDim2.fromOffset(0, -gearHit / 2), UDim2.new(1, gearHit, 1, gearHit)
	E.weather.Holder.Position = UDim2.new(1, -8, 0, H - 6)
	E.t2Line.Holder.Position = UDim2.new(1, -8, 0, H - 6 - WEATHER_H - 7)
	-- (portrait phones have no room beside the lucky card: under it)
	Theme.Place(E.invite.Holder, "Position", if portrait then UDim2.new(1, -8, 0, 128) else UDim2.new(1, -cardW - 14, 0, 10))
	E.bossPill.Holder.Position = if portrait then UDim2.new(1, -8, 0, 128 + INVITE_H + 10) else UDim2.new(1, -cardW - 14, 0, 10 + INVITE_H + 9)
	Theme.Place(E.rewards.Holder, "Position", if portrait then UDim2.new(1, -8, 0, 128 + INVITE_H + 10 + WEATHER_H + 12) else UDim2.new(1, -cardW - 14 - 150 - 10, 0, 10))
	Theme.Place(E.event.Holder, "Position", if portrait then UDim2.new(1, -8, 0, 128 + 2 * INVITE_H + 10 + WEATHER_H + 22) else UDim2.new(1, -cardW - 14 - 200 - 12, 0, 10 + INVITE_H + 9))
	E.rewards.Btn.Size = UDim2.new(1, 0, 0, math.max(INVITE_H, tmin))
	E.invite.Btn.Size = UDim2.new(1, 0, 0, math.max(INVITE_H, tmin))
	Hotbar.Layout(W, H, H - 6)
	ctx.hotbar = Hotbar.Height()

	-- objective: on the ground in front of the player, just above the hotbar. Nothing lives there in the 3D view: the
	-- character's name tag is at 30-45 % of the height and the plot tag (name, picture, income) above the horizon.
	E.objMaxW = math.min(640, W - (if portrait then 20 else 2 * 255)) -- (clear of the range pill and its gear)
	Hotbar.Resized = function() -- (a second row of slots pushes the guide line up)
		ctx.hotbar = Hotbar.Height()
		Theme.Stop(E.objPill, "Position")
		E.objPill.Position = UDim2.new(0.5, 0, 0, Hotbar.Top() - 14 - OBJ_H / 2)
	end
	Hotbar.Resized()
	fitObjectivePill()

	-- LEAVE
	Theme.Place(E.leave.Holder, "Position", UDim2.new(0.5, 0, 0, if portrait then H - 98 else H - 14)) -- (portrait: above the pills)
	E.leave.Holder.Size = UDim2.fromOffset(math.min(216, W * 0.35), math.max(58, tmin))

	-- snipe zoom control on the left, clear of the header and the bottom
	local zTop, zBot = math.max(topInset, 80) + 20, H - 70
	local cap = math.max(CAP, tmin)
	local zh = math.clamp(zBot - zTop, 170, 300 + (cap - CAP) * 2)
	E.zoom.Size = UDim2.fromOffset(170, zh)
	E.zoom.Position = UDim2.new(0, 24, 0, (zTop + zBot) / 2)
	for _, b in ipairs({ E.zIn, E.zOut }) do
		b.Holder.Size = UDim2.fromOffset(cap, cap)
		b.Holder.Position = UDim2.new(0, cap / 2, b.Holder.Position.Y.Scale, 0)
	end
	E.zInText.Position = UDim2.fromOffset(cap + 10, cap / 2)
	E.zOutText.Position = UDim2.new(0, cap + 10, 1, -cap / 2)
	E.ztrack.Position = UDim2.new(0, cap / 2, 0, cap + 32)
	E.ztrack.Size = UDim2.new(0, math.max(44, cap), 1, -2 * (cap + 32))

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
	Theme.Place(E.header, "Position", UDim2.new(0.5, 0, 0.5, -r + hh * 0.9))
	for _, st in ipairs(E.headerStrokes) do st.Thickness = math.max(2.5, hh * 0.09) end
	if E.biomePill then
		local ph = math.max(26, hh * 0.62)
		E.biomePill.Holder.Size = UDim2.fromOffset(math.min(vp.X - 40, ph * 7.2), ph)
		E.biomePill.Holder.Position = UDim2.new(0.5, 0, 0.5, -r + hh * 0.9 + hh * 0.5 + ph * 0.75)
	end
	E.scopeR = r
	E.laid = true
end

local function applyVisibility()
	local snipe = mode == "snipe"
	local base = mode == "base"
	local train = mode == "train"
	show(E.top, train and not topHidden(), 0, -120)
	E.objective.Visible = objectiveShown()
	local playing = train and E.playing == true
	E.perShot.Holder.Visible = train and not cine and not playing
	show(E.lucky, not snipe, 60, -130)
	show(E.left, not snipe and not playing, -110, 0, 0.03)
	show(E.right, not snipe and not (playing and ctx.portrait), 110, 0, 0.03)
	show(E.bl, not snipe and not playing, -60, 100, 0.06)
	E.weather.Holder.Visible = not snipe and (E.weather.FitText or "") ~= ""
	E.bossPill.Holder.Visible = not snipe and (E.bossPill.FitText or "") ~= ""
	show(E.invite.Holder, inviteShown(), 0, -90)
	show(E.rewards.Holder, inviteShown(), 0, -90)
	show(E.event.Holder, eventShown(), 0, -90)
	if not base then E.t2Line.Holder.Visible = false end
	if not train or cine then
		if t2Shown or E.t2.Visible then Hud._t2PopOut(true) end
		E.t2Timer.Holder.Visible = false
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
	MiniGames.SetMode(m, cine)
	E.snipe.Visible = m == "snipe" and not cine
	show(E.leave.Holder, (m == "snipe" or m == "train" or m == "drop") and not cine, 0, 110) -- "drop" = gun-drop intro (LEAVE cancels)
	E.shoot.Holder.Visible = touch
	local kb = hasKeyboard()
	local pad = not touch and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
	E.leave:SetText(if pad then "LEAVE (B)" elseif kb then "LEAVE (Q)" else "LEAVE")
	E.zIn:SetText(if kb then "W" else "+")
	E.zOut:SetText(if kb then "S" else "-")
	E.center.Visible = m == "snipe" and not cine
	show(E.header, m == "snipe" and not cine, 0, -90)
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
	E.biomePill.Holder.Visible = show
	if show then
		E.biomePill:SetText(string.upper(tostring(bi.name)))
		E.biomePill:SetColor(biomePillColor(bi))
	end
end

function Hud.SetBiome(b: number?)
	local was = curBiome
	curBiome = if type(b) == "number" and Config.Biomes[b] then b else nil
	refreshBiomePill()
	if was and curBiome and was ~= curBiome and E.biomePill and E.biomePill.Holder.Visible then Theme.Punch(E.biomePill.Holder, 0.14) end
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
function Hud.Step(dt: number, modal: boolean?)
	if not E.hud then return end
	clockT += dt
	Hotbar.Step(dt, modal == true)
	local snap = Store.Get()
	-- flying money and the counter (per frame only while they move)
	if #flying > 0 then stepFlight(dt) end
	if roll then
		stepCashRoll(dt)
		local cm0 = tonumber(snap and snap.cashMul) or 1
		fitBottomLeft(E.blRange.Text, Config.Format(cashShown or Store.Cash()) .. (if cm0 >= 2 then " (x" .. Config.Format(cm0) .. ")" else ""))
	end
	if E.eggBadge then
		local n = Kit.EggsToPlace(snap)
		-- "!" while the guide asks to open this window (EQUIP BEST)
		local call = n == 0 and snap ~= nil and type(Hud.Line or snap.objective) == "table" and (Hud.Line or snap.objective).target == "pets"
		E.eggBadge.Visible = n > 0 or call
		if n > 0 or call then
			local txt = if call then "!" elseif n > 99 then "99+" else tostring(n)
			if E.eggBadgeText.Text ~= txt then
				E.eggBadgeText.Text = txt
				Theme.Bounce(E.eggBadge, 1.35)
			end
		end
	end

	local charges = if snap then tonumber(snap.luckyCharges) else nil
	local ready = charges ~= nil and charges > 0
	-- 2X TRAIN bubble: pops up every popupEvery s (train mode, boost not running, not on cooldown), stays popupShow s
	if mode == "train" and not cine then
		local now = Store.ServerNow()
		local t2Active = snap ~= nil and (tonumber(snap.train2xEnd) or 0) > now
		local t2Ready = snap ~= nil and (tonumber(snap.train2xReadyAt) or 0) <= now
		if t2Shown then
			if t2Active or clockT >= t2PopHide then
				Hud._t2PopOut(false)
			elseif clockT >= t2AnimUntil then
				-- the one idle motion of the HUD: a free boost that can be claimed wiggles
				E.t2.Rotation = if Theme.Calm() then 0 else math.sin(clockT * 9) * 5 * math.max(0, math.sin(clockT * 2.2))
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
		if wDown ~= E.wDown then
			E.wDown = wDown
			E.zIn:SetColor(if wDown then "gold" else "white")
		end
		if sDown ~= E.sDown then
			E.sDown = sDown
			E.zOut:SetColor(if sDown then "gold" else "white")
		end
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
	local obj = Hud.Line or snap.objective
	local objText = if type(obj) == "table" and type(obj.text) == "string" then string.upper(obj.text) else ""
	if objText ~= "" and obj.target == "pets" and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad" then
		objText ..= " (Y)" -- (PadSigns opens the window)
	end
	if E.objective.Text ~= objText then
		local n = if objText ~= "" then tonumber(obj.n) else nil
		if n then
			if objN and n > objN and objSeen and not Hud.OwnSound then
				Theme.Sound("tutorial") -- previous step completed (not: ignored)
			end
			objN = n
		end
		objSeen = true
		E.objective.Text = objText
		if objText ~= "" then Theme.Enter(E.objPill, { from = 0.5, dy = 20 }) end
	end
	E.objective.Visible = objectiveShown()
	fitObjectivePill()

	-- range lines
	local practiceRange = if Hud.Line then tonumber(Hud.Line.range) else nil
	local range = practiceRange or snap.range or 0
	local t2End = tonumber(snap.train2xEnd) or 0
	local t2Active = t2End > now
	local rmul = tonumber(snap.rangeMul) or (if t2Active then 2 else 1)
	local rs = Config.Format(range)
	local x2 = if rmul >= 2 then (" x" .. Config.Format(rmul)) else ""
	E.rangeText.Text = "RANGE: <font color=\"" .. RED_HEX .. "\">" .. rs .. x2 .. "</font>"
	fitBottomLeft(rs .. (if rmul >= 2 then " (x" .. Config.Format(rmul) .. ")" else ""), E.blCash.Text)
	if lastRange and range > lastRange and mode == "train" then
		Theme.Bounce(E.blRangeRow, 1.12)
	end
	lastRange = range
	local unlocked = if practiceRange then biomeCount(range) else math.max(snap.unlocked or 0, biomeCount(range))
	if unlocked >= #Config.Biomes then
		E.nextText.Text = "<font color=\"" .. RED_HEX .. "\">MAX RANGE!</font>"
		setRangeBar(1)
		E.progText.Text = rs
	else
		local nb = Config.Biomes[unlocked + 1]
		E.nextText.Text = "NEXT: <font color=\"" .. hexOf(biomeColor(nb)) .. "\">" .. string.upper(nb.name) .. "</font>"
		local prev = if unlocked >= 1 then Config.Biomes[unlocked].range else 0
		local frac = math.clamp((range - prev) / math.max(1, nb.range - prev), 0, 1)
		setRangeBar(frac)
		E.progText.Text = rs .. " / " .. Config.Format(nb.range)
	end

	-- cash (predicted between snapshots)
	local cm = tonumber(snap.cashMul) or 1
	watchCash(snap)
	if not roll then
		fitBottomLeft(E.blRange.Text, Config.Format(Store.Cash()) .. (if cm >= 2 then " (x" .. Config.Format(cm) .. ")" else ""))
	end

	-- "+15 ⊕ / shot"
	local dm = Config.Dummies[tonumber(snap.dum) or 1] or Config.Dummies[1]
	fitPill(E.perShot, "+" .. Config.Format((tonumber(dm.gain) or 1) * rmul) .. " / shot", 34, 23)

	-- 2X TRAIN: the bubble itself pops in/out in the per-frame part above (train mode only, "FREE" caption);
	-- while the boost runs: "x2 0:12" next to the RANGE line (train) / bottom-right line (base)
	E.t2Line.Holder.Visible = mode == "base" and t2Active
	E.t2Timer.Holder.Visible = mode == "train" and not cine and t2Active
	if t2Active then
		local clock = Theme.Clock(t2End - now)
		fitPill(E.t2Line, "2X TRAIN " .. clock, WEATHER_H, WEATHER_TEXT)
		E.t2Timer:SetText("x2 " .. clock)
	end

	-- v9e: scope LUCKY toggle (only while charges are banked)
	if E.luckyTgl then
		local on = snap.luckyOn ~= false
		E.luckyTgl.Holder.Visible = ready
		if on ~= E.luckyTglOn then
			E.luckyTglOn = on
			E.luckyTgl:SetColor(if on then "gold" else "grey")
			for _, l in ipairs({ E.luckyTglText, E.luckyTglSub }) do
				local st = l:FindFirstChildOfClass("UIStroke")
				if st then st.Color = E.luckyTgl.Pal.ink end
			end
		end
		E.luckyTglText.Text = if on then "LUCKY ON" else "LUCKY OFF"
		local kb = hasKeyboard()
		E.luckyTglSub.Text = (if kb then "[E] " else "") .. (if on then "x3 luck - " .. Config.Format(charges or 0) .. " left" else "saving " .. Config.Format(charges or 0))
	end

	-- lucky snipe charge banked (on) / used up (off)
	if lastLuckyReady ~= nil and ready ~= lastLuckyReady then
		Theme.Sound(if ready then "lucky_on" else "lucky_off")
		if ready then Theme.Bounce(E.luckyClover, 1.3) end
	end
	lastLuckyReady = ready
	-- lucky card: "N READY" (full bar) when charges are banked, else the way to the next free charge: "N TO GO"
	do
		local luckyN = math.max(1, tonumber(snap.luckyN) or tonumber(Config.LuckyN) or 1)
		local done = tonumber(snap.lucky) or 0
		local txt = if ready then Config.Format(charges or 1) .. " READY" else math.max(1, luckyN - done) .. " TO GO"
		if txt ~= E.lastLucky then
			local first = E.lastLucky == nil
			E.lastLucky = txt
			E.luckyBar:Set(if ready then 1 else done / luckyN, txt, first)
		end
	end

	-- weather (bottom right): calm indigo countdown; while an event runs the pill has the event's colour
	local ev = snap.event
	local nx = snap.nextEvent
	local wt, wc = "", "indigo" :: any
	if type(ev) == "table" and (tonumber(ev.endsAt) or 0) > now then
		wt = string.upper(tostring(ev.name or ev.id or "")) .. " " .. Theme.Clock((tonumber(ev.endsAt) or 0) - now)
		wc = if typeof(ev.color) == "Color3" then ev.color else eventColor(ev.id)
	elseif type(nx) == "table" and tonumber(nx.at) then
		wt = "NEXT WEATHER IN " .. Theme.Clock((tonumber(nx.at) or 0) - now)
	end
	fitPill(E.weather, wt, WEATHER_H, WEATHER_TEXT)
	if wc ~= E.weatherColor then
		E.weatherColor = wc
		E.weather:SetColor(wc)
	end
	E.weather.Holder.Visible = mode ~= "snipe" and wt ~= ""

	-- v23 weekly boss (attributes written by BossService)
	local bt, bc = "", "indigo"
	local ends, full = string.match(tostring(ReplicatedStorage:GetAttribute("SFM_Boss") or ""), "^%d+:%d+:(%d+):(%d+)$")
	local at = tonumber(ReplicatedStorage:GetAttribute("SFM_BossAt")) or 0
	if ends then
		local pct = math.ceil((tonumber(ReplicatedStorage:GetAttribute("SFM_BossHp")) or 0) / math.max(1, tonumber(full) :: number) * 100)
		bt, bc = "BOSS FIGHT! " .. pct .. "%", "red"
	elseif at > now then
		bt = (if ReplicatedStorage:GetAttribute("SFM_BossEvent") == true then string.upper(Config.Species[Config.Event.boss].name) .. " IN " elseif snap.bossDone then "BOSS IN " else "NEW BOSS IN ") .. Theme.Clock(at - now)
	end
	fitPill(E.bossPill, bt, WEATHER_H + 2, WEATHER_TEXT + 1)
	if bc ~= E.bossColor then
		E.bossColor = bc
		E.bossPill:SetColor(bc)
	end
	E.bossPill.Holder.Visible = mode ~= "snipe" and bt ~= ""

	-- v23 friends
	local fb = Config.FriendBonus
	local fn = math.min(tonumber(snap.friends) or 0, fb.max)
	local ft = if fn > 0 then "FRIENDS +" .. math.floor(fn * fb.per * 100 + 0.5) .. "%" else "INVITE +" .. math.floor(fb.per * 100 + 0.5) .. "%"
	if ft ~= E.inviteText then
		E.inviteText = ft
		E.invite:SetText(ft)
		if fn > 0 then Theme.Bounce(E.invite.Holder, 1.2) end
	end
	show(E.invite.Holder, inviteShown(), 0, -90)
	show(E.rewards.Holder, inviteShown(), 0, -90)
	MiniGames.SetAllowed(true) -- (v28.1: for everybody who trains, also in the tutorial)
	E.eventOn = type(snap.ev) == "table" and (tonumber(snap.tutorial) or 5) >= 2
	show(E.event.Holder, eventShown(), 0, -90)
	local ca = if type(snap.ev) == "table" then Config.Format(tonumber(snap.ev.candy) or 0) else "0"
	if ca ~= E.candyText then
		if E.candyText then Theme.Bounce(E.eventCandy.Holder, 1.25) end
		E.candyText = ca
		E.eventCandy:SetText(ca)
	end
	-- (not during the tutorial: one thing at a time)
	local wait = type(snap.streak) == "table" and snap.streak.ready == true and (tonumber(snap.tutorial) or 5) >= 5
	if wait ~= E.rewardsWait then
		E.rewardsWait = wait
		E.rewardsBadge.Visible = wait
		if E.stopNudge then E.stopNudge() E.stopNudge = nil end
		if wait then -- a few times, then it only wears its red mark
			Theme.Punch(E.rewards.Holder, 0.2)
			local n = 0
			E.stopNudge = Theme.Nudge(E.rewards.Holder, 4, 9, function()
				if n >= 5 or not E.rewards.Holder.Visible then return false end
				n += 1
				return true
			end)
		end
	end
end

return Hud
