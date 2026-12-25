-- Snipe for Monsters :: reusable chunky simulator widgets
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))

local New = Theme.New
local Widgets = {}

local function hoverAllowed(): boolean
	return UserInputService.MouseEnabled and not UserInputService.TouchEnabled
end

export type Button = {
	Holder: Frame,
	Btn: TextButton,
	Label: TextLabel,
	SetColor: (self: Button, name: string) -> (),
	SetText: (self: Button, text: string) -> (),
}

-- opts: Parent, Size, Position, AnchorPoint, Color ("green"...), Text, Max, OnClick, Round (bool),
--       Radius, ZIndex, Name, LayoutOrder, Visible, Sound (default "click"), TextColor
function Widgets.Button(opts: { [string]: any }): Button
	if Gloss.On then
		local o = table.clone(opts)
		local H = o.H or (if o.Size and o.Size.Y.Scale == 0 and o.Size.Y.Offset > 0 then o.Size.Y.Offset else 50)
		o.Name, o.Color, o.Text = o.Name or "Button", o.Color or "green", o.Text or ""
		o.Size = o.Size or UDim2.fromOffset(160, 50)
		o.H, o.InFace, o.Overhang = H, true, true
		o.Lip = math.clamp(math.floor(H * 0.1 + 0.5), 3, 6)
		o.Radius = if o.Round then UDim.new(0.5, 0) else math.floor(math.min(28, math.max(o.Radius or 0, H * 0.34)))
		o.Max = o.Max or 28
		if H < 40 then o.Shadow = false end
		return Gloss.BubbleButton(o) :: any
	end
	local pair = Theme.Pair(opts.Color or "green")
	local radius = if opts.Round then UDim.new(1, 0) else UDim.new(0, opts.Radius or 14)
	local z = opts.ZIndex or 1

	local holder = New("Frame", {
		Name = opts.Name or "Button",
		BackgroundTransparency = 1,
		Size = opts.Size or UDim2.fromOffset(160, 50),
		Position = opts.Position or UDim2.new(),
		AnchorPoint = opts.AnchorPoint or Vector2.zero,
		LayoutOrder = opts.LayoutOrder or 0,
		Visible = opts.Visible ~= false,
		ZIndex = z,
	})
	local scale = New("UIScale", { Parent = holder })

	local shadow = New("Frame", {
		Name = "Shadow",
		BackgroundColor3 = Theme.Darker(pair[2], 0.55),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(0, 5),
		ZIndex = z,
		Parent = holder,
	})
	Theme.Corner(shadow, radius)
	local shadowStroke = Theme.Stroke(shadow, 3, Theme.Ink, true)

	local btn = New("TextButton", {
		Name = "Btn",
		Text = "",
		Font = Theme.Font,
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = z + 1,
		Parent = holder,
	})
	Theme.Corner(btn, radius)
	Theme.Stroke(btn, 3, Theme.Ink, true)
	-- v13: glossy 3-stop body (light top, crisp mid break, deep bottom) + soft top gloss + darker bottom lip
	local grad = Theme.Gradient(btn, pair[1], pair[2], 90)
	grad.Color = Theme.GlossSeq(pair[1], pair[2])

	local gloss = New("Frame", {
		Name = "Gloss",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 3),
		Size = UDim2.new(1, -10, 0.42, 0),
		ZIndex = z + 1,
		Parent = btn,
	})
	Theme.Corner(gloss, if opts.Round then UDim.new(1, 0) else UDim.new(0, math.max(4, (opts.Radius or 14) - 4)))
	local gg = Instance.new("UIGradient")
	gg.Rotation = 90
	gg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(1, 0.86) })
	gg.Parent = gloss
	pcall(function() (gloss :: any).Interactable = false end)

	local label = Theme.Text({
		Name = "Label",
		Text = opts.Text or "",
		Size = UDim2.new(1, -12, 1, -8),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Max = opts.Max or 28,
		Color = opts.TextColor,
		ZIndex = z + 2,
		Parent = btn,
	})

	local hovering, pressed = false, false
	local function rest(back: boolean?)
		Theme.Spring(scale, { Scale = if hovering then 1.05 else 1 }, if back then "release" else "snap")
		Theme.Spring(btn, { Position = UDim2.fromOffset(0, 0) }, "snap")
	end
	btn.MouseEnter:Connect(function()
		if not hoverAllowed() then return end
		if not hovering and opts.Sound ~= false then
			Theme.Sound("hover") -- very quiet, throttled
		end
		hovering = true
		if not pressed then rest(false) end
	end)
	btn.MouseLeave:Connect(function()
		hovering = false
		local was = pressed
		pressed = false
		rest(was)
	end)
	btn.MouseButton1Down:Connect(function()
		pressed = true
		Theme.Tween(scale, 0.05, { Scale = 0.94 })
		Theme.Tween(btn, 0.05, { Position = UDim2.fromOffset(0, 3) })
	end)
	btn.MouseButton1Up:Connect(function()
		pressed = false
		rest(true)
	end)
	btn.Activated:Connect(function()
		if pressed then
			pressed = false
		end
		rest(true)
		if opts.Sound ~= false then
			Theme.Sound(opts.Sound or "click")
		end
		if opts.OnClick then
			task.spawn(opts.OnClick)
		end
	end)

	local obj = { Holder = holder, Btn = btn, Label = label } :: any
	function obj:SetColor(name: string)
		local p = Theme.Pair(name)
		grad.Color = Theme.GlossSeq(p[1], p[2])
		shadow.BackgroundColor3 = Theme.Darker(p[2], 0.55)
		shadowStroke.Color = Theme.Ink
	end
	function obj:SetText(t: string)
		label.Text = t
	end
	if opts.Parent then holder.Parent = opts.Parent end
	return obj :: Button
end

-- rounded gradient pill with a centred label. Returns frame, label, gradient
function Widgets.Pill(opts: { [string]: any }): (Frame, TextLabel, UIGradient)
	local pair = Theme.Pair(opts.Color or "blue")
	local z = opts.ZIndex or 1
	local f = New("Frame", {
		Name = opts.Name or "Pill",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = opts.Size or UDim2.fromOffset(200, 30),
		Position = opts.Position or UDim2.new(),
		AnchorPoint = opts.AnchorPoint or Vector2.zero,
		LayoutOrder = opts.LayoutOrder or 0,
		Visible = opts.Visible ~= false,
		ZIndex = z,
	})
	Theme.Corner(f, UDim.new(1, 0))
	Theme.Stroke(f, opts.StrokeThickness or (if Gloss.On then 2.5 else 3), if Gloss.On then Gloss.Ink(opts.Color or "blue") else Theme.Ink, true)
	local g = Theme.Gradient(f, pair[1], pair[2], 90)
	if Gloss.On then
		g.Color = Gloss.BodySeq(opts.Color or "blue")
		Gloss.Rim(f)
	end
	local l = Theme.Text({
		Name = "Label",
		Text = opts.Text or "",
		Size = UDim2.new(1, -14, 1, -6),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Max = opts.Max or 22,
		Stroke = opts.TextStroke or 2,
		ZIndex = z + 1,
		Parent = f,
	})
	if opts.Parent then f.Parent = opts.Parent end
	return f, l, g
end

function Widgets.SetPillColors(g: UIGradient, top: Color3, bottom: Color3)
	g.Color = if Gloss.On then Gloss.BodySeq(top:Lerp(bottom, 0.4)) else ColorSequence.new(top, bottom)
end

-- small solid tag (rarity, size, mutation). rainbow = UIGradient rainbow fill
function Widgets.Tag(opts: { [string]: any }): Frame
	local text = opts.Text or ""
	local h = opts.Height or 24
	local w = opts.Width or math.max(40, 14 + #text * (h * 0.48))
	local color: Color3 = opts.Color or Color3.new(1, 1, 1)
	local z = opts.ZIndex or 1
	local f = New("Frame", {
		Name = "Tag",
		BackgroundColor3 = if opts.Rainbow then Color3.new(1, 1, 1) else color,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(w, h),
		Position = opts.Position or UDim2.new(),
		AnchorPoint = opts.AnchorPoint or Vector2.zero,
		LayoutOrder = opts.LayoutOrder or 0,
		ZIndex = z,
	})
	Theme.Corner(f, if Gloss.On then math.floor(h * 0.38) else 8)
	Theme.Stroke(f, 2, if Gloss.On and not opts.Rainbow then Gloss.Ink(color) else Theme.Ink, true)
	if opts.Rainbow then
		local g = Instance.new("UIGradient")
		g.Color = Theme.RainbowSeq()
		g.Rotation = 0
		g.Parent = f
	else
		local tg = Theme.Gradient(f, Theme.Lighter(color, 0.25), color, 90)
		if Gloss.On then tg.Color = Gloss.BodySeq(color) end
		f.BackgroundColor3 = Color3.new(1, 1, 1)
	end
	Theme.Text({
		Text = text,
		Size = UDim2.new(1, -8, 1, -4),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Max = h - 6,
		Stroke = 2,
		ZIndex = z + 1,
		Parent = f,
	})
	if opts.Parent then f.Parent = opts.Parent end
	return f
end

function Widgets.RarityTag(r: number, opts: { [string]: any }?): Frame
	local rar = Config.Rarities[r] or Config.Rarities[1]
	local o = opts or {}
	o.Text = string.upper(rar.name)
	o.Color = rar.color
	return Widgets.Tag(o)
end

-- red notification badge (count). Returns frame, label
function Widgets.Badge(parent: Instance, z: number?): (Frame, TextLabel)
	local f = New("Frame", {
		Name = "Badge",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(28, 28),
		ZIndex = z or 5,
		Visible = false,
		Parent = parent,
	})
	Theme.Corner(f, UDim.new(1, 0))
	Theme.Stroke(f, 2.5, if Gloss.On then Gloss.Ink("red") else Theme.Ink, true)
	local bg = Theme.Gradient(f, Theme.Colors.red[1], Theme.Colors.red[2], 90)
	if Gloss.On then
		bg.Color = Gloss.BodySeq("red")
		Gloss.Rim(f)
	end
	local l = Theme.Text({ Text = "0", Size = UDim2.new(1, -4, 1, -6), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Max = 18, Stroke = 2, ZIndex = (z or 5) + 1, Parent = f })
	return f, l
end

export type Panel = {
	Overlay: TextButton,
	Main: Frame,
	Content: Frame,
	Title: TextLabel,
	Holder: Frame,
}

-- full-screen dim + centred panel with ribbon title and red X.
-- color (optional, v2): Theme.Colors key for the header ribbon + frame rim (default "window" = SFA purple)
function Widgets.Panel(parent: Instance, title: string, w: number, h: number, onClose: () -> (), z: number?, color: string?): Panel
	local Z = z or 1
	local pair = Theme.Pair(color or "window")
	local overlay = New("TextButton", {
		Name = "PanelOverlay",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Z,
		Parent = parent,
	})
	local holder = New("Frame", {
		Name = "Holder",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 10),
		Size = UDim2.fromOffset(w, h),
		ZIndex = Z,
		Parent = overlay,
	})
	local shadow = New("Frame", {
		Name = "Shadow",
		BackgroundColor3 = Theme.Darker(pair[2], 0.45),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(0, 8),
		ZIndex = Z,
		Parent = holder,
	})
	Theme.Corner(shadow, 20)
	Theme.Stroke(shadow, 4, Theme.Ink, true)
	local main = New("Frame", {
		Name = "Main",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Z + 1,
		Parent = holder,
	})
	Theme.Corner(main, 20)
	Theme.Stroke(main, 4, Theme.Ink, true)
	Theme.Gradient(main, Color3.fromHex("f6faff"), Theme.Body, 90)
	-- thick coloured rim inside the black outline (SFA windows are framed in their header colour)
	local rim = New("Frame", {
		Name = "Rim",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(1, -6, 1, -6),
		ZIndex = Z + 1,
		Parent = main,
	})
	Theme.Corner(rim, 17)
	local rimStroke = Theme.Stroke(rim, 5, pair[2], true)
	rimStroke.Transparency = 0.1

	-- ribbon title bar straddling the top edge
	local tw = math.clamp(#title * 22 + 70, 200, math.max(200, w - 120))
	local bar = New("Frame", {
		Name = "TitleBar",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 4),
		Size = UDim2.fromOffset(tw, 50),
		ZIndex = Z + 3,
		Parent = holder,
	})
	Theme.Corner(bar, 14)
	Theme.Stroke(bar, 4, Theme.Ink, true)
	Theme.Gradient(bar, pair[1], pair[2], 90)
	local titleLabel = Theme.Text({ Text = string.upper(title), Size = UDim2.new(1, -20, 1, -10),
		Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Max = 32, Stroke = 3,
		ZIndex = Z + 4, Parent = bar })

	Widgets.Button({
		Name = "Close",
		Parent = holder,
		Color = "red",
		Text = "X",
		Max = 30,
		Size = UDim2.fromOffset(50, 50),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -10, 0, 8),
		Radius = 14,
		ZIndex = Z + 5,
		OnClick = onClose,
	})

	local content = New("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 38),
		Size = UDim2.new(1, -28, 1, -50),
		ZIndex = Z + 2,
		Parent = holder,
	})
	Theme.Enter(holder, { from = 0.55, dy = 40, feel = "window" })
	return { Overlay = overlay, Main = main, Content = content, Title = titleLabel, Holder = holder } :: any
end

-- scrolling list area. Returns the ScrollingFrame (has a vertical UIListLayout)
function Widgets.Scroll(parent: Instance, pos: UDim2, size: UDim2, z: number?): ScrollingFrame
	local sf = New("ScrollingFrame", {
		Name = "Scroll",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = pos,
		Size = size,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = Color3.fromHex("1c78de"),
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		ZIndex = z or 1,
		Parent = parent,
	})
	New("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Parent = sf,
	})
	New("UIPadding", {
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 4),
		Parent = sf,
	})
	return sf
end

-- grid container that grows with its content (for use inside a Scroll)
function Widgets.Grid(parent: Instance, cell: Vector2, order: number, z: number?): Frame
	local f = New("Frame", {
		Name = "Grid",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = order,
		ZIndex = z or 1,
		Parent = parent,
	})
	New("UIGridLayout", {
		CellSize = UDim2.fromOffset(cell.X, cell.Y),
		CellPadding = UDim2.fromOffset(10, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Parent = f,
	})
	New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8), Parent = f })
	return f
end

-- section heading inside a Scroll
function Widgets.Heading(parent: Instance, text: string, order: number, z: number?, color: Color3?): TextLabel
	return Theme.Text({
		Name = "Heading",
		Text = text,
		Size = UDim2.new(1, -8, 0, 32),
		Max = 26,
		Stroke = 3,
		Color = color,
		XAlign = "Left",
		LayoutOrder = order,
		ZIndex = z,
		Parent = parent,
	})
end

-- dark note text
function Widgets.Note(parent: Instance, text: string, order: number, z: number?, height: number?): TextLabel
	return Theme.Text({
		Name = "Note",
		Text = text,
		Size = UDim2.new(1, -8, 0, height or 28),
		Max = 20,
		Stroke = 0,
		Color = Theme.TextDark,
		LayoutOrder = order,
		ZIndex = z,
		Parent = parent,
	})
end

----------------------------------------------------------------------------
-- v2: glyph icons built from frames (no images). Drawn in a 44x40 reference box using scale coords,
-- so they fit any size. Widgets.Icon(name, parent, size?, position?, anchor?, z?) -> Frame
-- names: "basket", "book", "paw", "scroll", "hand", "chest", "bag", "coin", "help", "gift", "dummy",
--        "scope", "lock", "egg", "star", "clover", "crosshair", "gear", "ring", "pawblue", "backpack", "basketred", "bookblue"
----------------------------------------------------------------------------
local function gbox(a: Frame, color: Color3, x: number, y: number, w: number, h: number, radius: any?, z: number, stroke: boolean?)
	local f = New("Frame", {
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(x / 44, y / 40),
		Size = UDim2.fromScale(w / 44, h / 40),
		ZIndex = z,
		Parent = a,
	})
	if radius then
		if typeof(radius) == "UDim" then Theme.Corner(f, radius) else Theme.Corner(f, UDim.new(radius, 0)) end
	end
	if stroke ~= false then Theme.Stroke(f, 2, Theme.Ink, true) end
	return f
end
local ROUND = UDim.new(1, 0)

local Glyphs: { [string]: (Frame, number) -> () } = {}
Glyphs.basket = function(a, z)
	-- handle arc
	local h = gbox(a, Color3.new(1, 1, 1), 11, 1, 22, 22, ROUND, z)
	h.BackgroundTransparency = 1
	local hs = h:FindFirstChildOfClass("UIStroke")
	if hs then hs.Thickness = 4; hs.Color = Color3.fromHex("6b3f12") end
	-- rim + body
	gbox(a, Color3.fromHex("d8913f"), 2, 14, 40, 8, 0.4, z + 1)
	local body = gbox(a, Color3.fromHex("c27a2c"), 6, 21, 32, 17, 0.25, z + 1)
	for i = 0, 2 do
		gbox(body, Color3.fromHex("e8a75a"), 4 + i * 13, 3, 6, 30, 0.4, z + 2, false)
	end
	-- goods poking out
	gbox(a, Color3.fromHex("ff4d5e"), 9, 8, 10, 9, ROUND, z)
	gbox(a, Color3.fromHex("7ee36a"), 24, 9, 10, 8, ROUND, z)
end
Glyphs.book = function(a, z)
	gbox(a, Color3.fromHex("ffffff"), 5, 5, 34, 31, 0.15, z)
	gbox(a, Color3.fromHex("ffd23a"), 3, 3, 18, 33, 0.15, z + 1)
	gbox(a, Color3.fromHex("ffd23a"), 23, 3, 18, 33, 0.15, z + 1)
	-- paw on the cover
	gbox(a, Color3.fromHex("7a4a1c"), 27, 17, 10, 9, ROUND, z + 2, false)
	gbox(a, Color3.fromHex("7a4a1c"), 26, 11, 4, 5, ROUND, z + 2, false)
	gbox(a, Color3.fromHex("7a4a1c"), 30, 9, 4, 5, ROUND, z + 2, false)
	gbox(a, Color3.fromHex("7a4a1c"), 34, 11, 4, 5, ROUND, z + 2, false)
	for i = 0, 2 do
		gbox(a, Color3.fromHex("c9962a"), 6, 10 + i * 7, 11, 3, 0.5, z + 2, false)
	end
end
Glyphs.paw = function(a, z)
	local c = Color3.fromHex("ffffff")
	gbox(a, c, 11, 17, 22, 19, ROUND, z)
	gbox(a, c, 4, 10, 9, 11, ROUND, z)
	gbox(a, c, 13, 2, 9, 12, ROUND, z)
	gbox(a, c, 23, 2, 9, 12, ROUND, z)
	gbox(a, c, 32, 10, 9, 11, ROUND, z)
end
Glyphs.scroll = function(a, z)
	gbox(a, Color3.fromHex("fff1c9"), 8, 5, 28, 30, 0.1, z)
	gbox(a, Color3.fromHex("d9a85a"), 4, 2, 36, 7, ROUND, z + 1)
	gbox(a, Color3.fromHex("d9a85a"), 4, 31, 36, 7, ROUND, z + 1)
	for i = 0, 2 do
		gbox(a, Color3.fromHex("8a5a2b"), 12, 12 + i * 6, if i == 2 then 12 else 20, 3, 0.5, z + 2, false)
	end
	gbox(a, Color3.fromHex("ff4d5e"), 27, 22, 7, 7, ROUND, z + 2)
end
Glyphs.hand = function(a, z)
	local c = Color3.fromHex("ffd447")
	-- tapping hand: index finger up, palm, thumb
	gbox(a, c, 16, 1, 8, 20, ROUND, z)
	gbox(a, c, 24, 9, 7, 14, ROUND, z)
	gbox(a, c, 31, 12, 7, 12, ROUND, z)
	gbox(a, c, 7, 17, 9, 8, ROUND, z)
	gbox(a, c, 12, 15, 26, 21, 0.35, z + 1)
	gbox(a, Color3.fromHex("f2a800"), 15, 30, 20, 3, 0.5, z + 2, false)
end
Glyphs.chest = function(a, z)
	gbox(a, Color3.fromHex("a8652e"), 5, 16, 34, 20, 0.15, z)
	gbox(a, Color3.fromHex("c98b4a"), 5, 4, 34, 14, 0.4, z)
	gbox(a, Color3.fromHex("ffd23a"), 18, 4, 8, 32, 0.1, z + 1)
	gbox(a, Color3.fromHex("ffd23a"), 16, 14, 12, 10, 0.25, z + 2)
end
Glyphs.bag = function(a, z)
	gbox(a, Color3.fromHex("8a5a2b"), 16, 2, 12, 10, 0.4, z)
	gbox(a, Color3.fromHex("c98b4a"), 6, 10, 32, 28, 0.35, z + 1)
	gbox(a, Color3.fromHex("ffd23a"), 12, 18, 20, 6, 0.4, z + 2)
end
Glyphs.coin = function(a, z)
	local c = gbox(a, Color3.new(1, 1, 1), 5, 3, 34, 34, ROUND, z)
	Theme.Gradient(c, Color3.fromHex("8cf57f"), Color3.fromHex("1f8f26"), 90)
	Theme.Text({ Text = "$", Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		Max = 40, Stroke = 2, ZIndex = z + 1, Parent = c })
end
Glyphs.help = function(a, z)
	Theme.Text({ Text = "?", Size = UDim2.fromScale(1, 1), Max = 60, Stroke = 3, ZIndex = z + 1, Parent = a })
end
Glyphs.gift = function(a, z)
	gbox(a, Color3.fromHex("ff4d8d"), 5, 14, 34, 24, 0.15, z)
	gbox(a, Color3.fromHex("ff7ab0"), 3, 9, 38, 8, 0.3, z + 1)
	gbox(a, Color3.fromHex("ffe066"), 19, 9, 6, 29, 0.1, z + 2)
	gbox(a, Color3.fromHex("ffe066"), 11, 2, 10, 8, ROUND, z)
	gbox(a, Color3.fromHex("ffe066"), 23, 2, 10, 8, ROUND, z)
end
Glyphs.dummy = function(a, z)
	gbox(a, Color3.fromHex("8a5a2b"), 20, 26, 4, 13, 0.3, z)
	gbox(a, Color3.fromHex("e8c46a"), 12, 12, 20, 16, 0.3, z + 1)
	gbox(a, Color3.fromHex("e8c46a"), 15, 1, 14, 12, ROUND, z + 1)
	gbox(a, Color3.fromHex("ff3b4a"), 17, 15, 10, 10, ROUND, z + 2)
	gbox(a, Color3.fromHex("ffffff"), 20, 18, 4, 4, ROUND, z + 3, false)
end
Glyphs.scope = function(a, z)
	local r = gbox(a, Color3.new(1, 1, 1), 6, 4, 32, 32, ROUND, z)
	r.BackgroundTransparency = 1
	local st = r:FindFirstChildOfClass("UIStroke")
	if st then st.Thickness = 3; st.Color = Color3.fromHex("ff2d4a") end
	gbox(a, Color3.fromHex("ff2d4a"), 21, 2, 2, 36, nil, z + 1, false)
	gbox(a, Color3.fromHex("ff2d4a"), 4, 19, 36, 2, nil, z + 1, false)
end
Glyphs.lock = function(a, z)
	local sh = gbox(a, Color3.new(1, 1, 1), 12, 2, 20, 22, ROUND, z)
	sh.BackgroundTransparency = 1
	local st = sh:FindFirstChildOfClass("UIStroke")
	if st then st.Thickness = 4; st.Color = Color3.fromHex("9aa3ad") end
	gbox(a, Color3.fromHex("ffc21a"), 8, 16, 28, 22, 0.2, z + 1)
	gbox(a, Color3.fromHex("6b4a00"), 20, 22, 4, 9, 0.5, z + 2, false)
end
Glyphs.egg = function(a, z)
	local e = gbox(a, Color3.new(1, 1, 1), 9, 1, 26, 38, ROUND, z)
	Theme.Gradient(e, Color3.fromHex("fff7e0"), Color3.fromHex("ffd27a"), 90)
	gbox(e, Color3.fromHex("7ee36a"), 4, 15, 8, 6, ROUND, z + 1, false)
	gbox(e, Color3.fromHex("4fc3ff"), 26, 24, 8, 6, ROUND, z + 1, false)
end
-- v26: gamepad (mini games)
Glyphs.gamepad = function(a, z)
	local ink = Color3.fromRGB(28, 20, 74)
	local function f(x, y, w, h, c, zz, line)
		local o = New("Frame", { BackgroundColor3 = c, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), ZIndex = z + zz, Parent = a })
		Theme.Corner(o, UDim.new(0.5, 0))
		if line then Theme.Stroke(o, line, ink, true) end
		return o
	end
	local body = Color3.fromRGB(150, 92, 255)
	f(0.2, 0.62, 0.34, 0.6, body, 1, 3).Rotation = 14
	f(0.8, 0.62, 0.34, 0.6, body, 1, 3).Rotation = -14
	f(0.5, 0.48, 0.92, 0.54, body, 2, 3)
	f(0.5, 0.32, 0.7, 0.1, Color3.fromRGB(214, 184, 255), 3)
	for _, r in ipairs({ { 0.27, 0.08 }, { 0.09, 0.26 } }) do
		local d = f(0.28, 0.5, r[1], r[2], Color3.new(1, 1, 1), 4)
		d:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.25, 0)
	end
	f(0.66, 0.56, 0.15, 0.17, Color3.fromRGB(255, 86, 104), 4, 2)
	f(0.81, 0.44, 0.15, 0.17, Color3.fromRGB(94, 226, 110), 4, 2)
end

Glyphs.star = function(a, z)
	Theme.Text({ Text = "★", Size = UDim2.fromScale(1.1, 1.1), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		Max = 60, Stroke = 2.5, Color = Theme.GoldText, ZIndex = z + 1, Parent = a })
end

Glyphs.clover = function(a, z)
	local c1, c2 = Color3.fromHex("6be35a"), Color3.fromHex("2fae2f")
	local function leaf(x, y)
		local f = gbox(a, Color3.new(1, 1, 1), x, y, 19, 18, ROUND, z)
		Theme.Gradient(f, c1, c2, 90)
	end
	gbox(a, Color3.fromHex("2a8a2a"), 20, 22, 5, 17, 0.5, z)
	leaf(4, 2)
	leaf(21, 2)
	leaf(4, 18)
	leaf(21, 18)
	gbox(a, c1, 17, 14, 10, 10, ROUND, z + 1, false)
end
Glyphs.crosshair = function(a, z)
	local red = Color3.fromHex("ff3b3b")
	local r = gbox(a, Color3.new(1, 1, 1), 8, 6, 28, 28, ROUND, z)
	r.BackgroundTransparency = 1
	local st = r:FindFirstChildOfClass("UIStroke")
	if st then st.Thickness = 4; st.Color = red end
	local o = gbox(a, Color3.new(1, 1, 1), 6, 4, 32, 32, ROUND, z)
	o.BackgroundTransparency = 1
	local os = o:FindFirstChildOfClass("UIStroke")
	if os then os.Thickness = 1.5; os.Color = Theme.Ink end
	gbox(a, red, 20, 0, 4, 11, 0.3, z + 1)
	gbox(a, red, 20, 29, 4, 11, 0.3, z + 1)
	gbox(a, red, 2, 18, 11, 4, 0.3, z + 1)
	gbox(a, red, 31, 18, 11, 4, 0.3, z + 1)
	gbox(a, red, 18, 16, 8, 8, ROUND, z + 1)
end
Glyphs.gear = function(a, z)
	local grey = Color3.fromHex("b9c0c9")
	for i = 0, 3 do
		local t = gbox(a, grey, 18, 2, 8, 36, 0.25, z)
		t.Rotation = i * 45
	end
	gbox(a, grey, 8, 6, 28, 28, ROUND, z + 1)
	gbox(a, Color3.fromHex("5a6270"), 17, 15, 10, 10, ROUND, z + 2)
end
Glyphs.ring = function(a, z)
	local r = gbox(a, Color3.new(1, 1, 1), 8, 6, 28, 28, ROUND, z, false)
	r.BackgroundTransparency = 1
	Theme.Stroke(r, 3, Color3.new(1, 1, 1), true)
	gbox(a, Color3.new(1, 1, 1), 18, 16, 8, 8, ROUND, z, false)
end
Glyphs.pawblue = function(a, z)
	local c = Color3.fromHex("2f8fff")
	gbox(a, c, 11, 17, 22, 19, ROUND, z)
	gbox(a, c, 4, 10, 9, 11, ROUND, z)
	gbox(a, c, 13, 2, 9, 12, ROUND, z)
	gbox(a, c, 23, 2, 9, 12, ROUND, z)
	gbox(a, c, 32, 10, 9, 11, ROUND, z)
end
-- v20: leather backpack; somebody looks out under the flap
Glyphs.backpack = function(a, z)
	local strap = gbox(a, Color3.new(1, 1, 1), 16, 0, 12, 12, ROUND, z)
	strap.BackgroundTransparency = 1
	local st = strap:FindFirstChildOfClass("UIStroke")
	if st then st.Thickness = 3.5; st.Color = Color3.fromHex("6b3410") end
	gbox(a, Color3.fromHex("8a4a1e"), 2, 18, 8, 17, 0.4, z)
	gbox(a, Color3.fromHex("8a4a1e"), 34, 18, 8, 17, 0.4, z)
	local body = gbox(a, Color3.new(1, 1, 1), 6, 5, 32, 34, 0.26, z + 1)
	Theme.Gradient(body, Color3.fromHex("c9753a"), Color3.fromHex("8f4a1e"), 90)
	gbox(a, Color3.fromHex("2a1230"), 9, 14, 26, 10, 0.4, z + 2, false)
	for _, x in ipairs({ 14, 24 }) do
		gbox(a, Color3.new(1, 1, 1), x, 14.5, 7, 8, ROUND, z + 3, false)
		gbox(a, Color3.fromHex("1a0a20"), x + 2.5, 17, 3.2, 4, ROUND, z + 4, false)
	end
	local flap = gbox(a, Color3.new(1, 1, 1), 6, 4, 32, 11, 0.42, z + 5)
	Theme.Gradient(flap, Color3.fromHex("f0a05a"), Color3.fromHex("c9753a"), 90)
	gbox(a, Color3.fromHex("d98a48"), 11, 26, 22, 11, 0.25, z + 2)
	gbox(a, Color3.fromHex("ffd23a"), 19, 24, 6, 6, 0.3, z + 3)
end
Glyphs.basketred = function(a, z)
	local h = gbox(a, Color3.new(1, 1, 1), 11, 1, 22, 22, ROUND, z)
	h.BackgroundTransparency = 1
	local hs = h:FindFirstChildOfClass("UIStroke")
	if hs then hs.Thickness = 4; hs.Color = Color3.fromHex("4fb2ff") end
	gbox(a, Color3.fromHex("ff5b6b"), 2, 14, 40, 8, 0.4, z + 1)
	local body = gbox(a, Color3.new(1, 1, 1), 6, 21, 32, 17, 0.25, z + 1)
	Theme.Gradient(body, Color3.fromHex("ff5b6b"), Color3.fromHex("c41f2a"), 90)
end
Glyphs.bookblue = function(a, z)
	gbox(a, Color3.fromHex("ffffff"), 9, 8, 30, 30, 0.12, z)
	local b = gbox(a, Color3.new(1, 1, 1), 5, 3, 30, 32, 0.12, z + 1)
	Theme.Gradient(b, Color3.fromHex("5ab0ff"), Color3.fromHex("1f5fd1"), 90)
	gbox(a, Color3.fromHex("ff4d5e"), 25, 30, 5, 9, 0.2, z + 2)
	gbox(a, Color3.fromHex("9fd2ff"), 9, 7, 4, 24, 0.5, z + 2, false)
end

-- v3: green money stack (bottom-left cash, popup price)
Glyphs.money = function(a, z)
	local function bill(x, y, zz)
		local b = gbox(a, Color3.new(1, 1, 1), x, y, 36, 20, 0.18, zz)
		Theme.Gradient(b, Color3.fromHex("8cf06a"), Color3.fromHex("2f9e2f"), 90)
		return b
	end
	bill(8, 6, z)
	bill(5, 11, z + 1)
	local top = bill(2, 16, z + 2)
	gbox(a, Color3.fromHex("ffd23a"), 17, 16, 7, 20, 0.15, z + 3)
	local dot = gbox(top, Color3.fromHex("1f7a24"), 0, 0, 1, 1, ROUND, z + 3, false)
	dot.Position = UDim2.fromScale(0.68, 0.3)
	dot.Size = UDim2.fromScale(0.16, 0.4)
end
-- v3: hotbar rifle (dark body, wooden stock, scope)
Glyphs.rifle = function(a, z)
	local wood, dark, metal = Color3.fromHex("9a6a3a"), Color3.fromHex("2e3340"), Color3.fromHex("5a6272")
	gbox(a, wood, 1, 17, 12, 10, 0.25, z)
	gbox(a, dark, 11, 16, 20, 8, 0.2, z + 1)
	gbox(a, metal, 29, 18, 14, 4, 0.4, z)
	gbox(a, dark, 13, 9, 15, 5, 0.4, z + 1)
	gbox(a, wood, 15, 22, 6, 11, 0.3, z)
	gbox(a, wood, 24, 22, 5, 6, 0.3, z)
end

function Widgets.Icon(name: string, parent: Instance, size: UDim2?, position: UDim2?, anchor: Vector2?, z: number?): Frame
	local Z = z or 1
	local a = New("Frame", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Size = size or UDim2.fromOffset(44, 40),
		Position = position or UDim2.new(),
		AnchorPoint = anchor or Vector2.zero,
		ZIndex = Z,
		Parent = parent,
	})
	local fn = Glyphs[name] or Glyphs.help
	local ok, err = pcall(fn, a, Z)
	if not ok then warn("[UI] icon '" .. tostring(name) .. "' failed:", err) end
	return a
end

-- the square HUD buttons (Shop, Index, Pets, Admin): solid candy body, big icon breaking the top edge, caption in the body's dark
-- hue. opts: Name, Parent, Caption, Icon (Widgets.Icon name), Px (size), Color, Position, OnClick. Returns the Gloss button
function Widgets.SquareButton(opts: { [string]: any }): any
	local size = opts.Px or 60
	local b = Gloss.BubbleButton({ Name = opts.Name, Parent = opts.Parent, Size = UDim2.fromOffset(size, size), Position = opts.Position, Color = opts.Color,
		Radius = math.floor(size * 0.27), ZIndex = 2, Glint = false, OnClick = opts.OnClick })
	local icon = Widgets.Icon(opts.Icon, b.Content, UDim2.fromScale(0.78, 0.74), UDim2.fromScale(0.5, 0.235), Vector2.new(0.5, 0.5), 5)
	local UIS = game:GetService("UserInputService")
	b.Btn.MouseEnter:Connect(function() -- (the picture follows the button with a hop)
		if UIS.MouseEnabled and not UIS.TouchEnabled then
			Theme.Punch(icon, 0.14, "bouncy")
			Theme.Kick(icon, "Rotation", -9, "bouncy")
		end
	end)
	b.Btn.Activated:Connect(function() Theme.Punch(icon, 0.2, "bouncy") end)
	Theme.Text({ Name = "Caption", Text = opts.Caption, Size = UDim2.new(1, 4, 0.4, 0), Position = UDim2.new(0.5, 0, 1, -1),
		AnchorPoint = Vector2.new(0.5, 1), Max = math.floor(size * 0.29), Stroke = 3, StrokeColor = b.Pal.ink, ZIndex = 9, Parent = b.Content })
	return b
end

----------------------------------------------------------------------------
-- v2: dice helpers
----------------------------------------------------------------------------
-- list of dice type indices for gun g (works with v1 {dice=n, diceType=t} and v2 {dice={t,...}} configs)
function Widgets.GunDice(g: number): { number }
	local C: any = Config
	if type(C.GunDice) == "function" then
		local ok, res = pcall(C.GunDice, g)
		if ok and type(res) == "table" then return res end
	end
	local gun = C.Guns and C.Guns[g]
	if not gun then return { 1 } end
	if type(gun.dice) == "table" then return gun.dice end
	local out = {}
	for _ = 1, math.max(1, tonumber(gun.dice) or 1) do
		table.insert(out, tonumber(gun.diceType) or 1)
	end
	return out
end

local PIPS = {
	[1] = { { 0.5, 0.5 } },
	[2] = { { 0.27, 0.27 }, { 0.73, 0.73 } },
	[3] = { { 0.25, 0.25 }, { 0.5, 0.5 }, { 0.75, 0.75 } },
	[4] = { { 0.28, 0.28 }, { 0.72, 0.28 }, { 0.28, 0.72 }, { 0.72, 0.72 } },
	[5] = { { 0.26, 0.26 }, { 0.74, 0.26 }, { 0.5, 0.5 }, { 0.26, 0.74 }, { 0.74, 0.74 } },
	[6] = { { 0.28, 0.22 }, { 0.72, 0.22 }, { 0.28, 0.5 }, { 0.72, 0.5 }, { 0.28, 0.78 }, { 0.72, 0.78 } },
}
-- small die icon coloured by dice type. opts: Parent, Size (px number, default 22), Position, AnchorPoint,
-- LayoutOrder, ZIndex, Value (face 1..6, default 6)
function Widgets.DieIcon(diceType: number, opts: { [string]: any }?): Frame
	local o = opts or {}
	local C: any = Config
	local dt = (C.Dice and C.Dice[diceType]) or { color = Color3.new(1, 1, 1), pip = Theme.Ink }
	local px = o.Size or 22
	local Z = o.ZIndex or 1
	local f = New("Frame", {
		Name = "Die",
		BackgroundColor3 = dt.color or Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(px, px),
		Position = o.Position or UDim2.new(),
		AnchorPoint = o.AnchorPoint or Vector2.zero,
		LayoutOrder = o.LayoutOrder or 0,
		ZIndex = Z,
	})
	Theme.Corner(f, UDim.new(0.22, 0))
	Theme.Stroke(f, if px >= 30 then 2.5 else 1.5, Theme.Ink, true)
	if diceType == 3 then
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Color = Theme.RainbowSeq()
		g.Rotation = 45
		g.Parent = f
	else
		Theme.Gradient(f, Theme.Lighter(f.BackgroundColor3, 0.3), f.BackgroundColor3, 90)
		f.BackgroundColor3 = Color3.new(1, 1, 1)
	end
	local v = math.clamp(math.floor(tonumber(o.Value) or 6), 1, 6)
	local ps = math.max(3, math.floor(px * 0.18))
	for _, p in ipairs(PIPS[v]) do
		local pip = New("Frame", {
			BackgroundColor3 = dt.pip or Theme.Ink,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(p[1], p[2]),
			Size = UDim2.fromOffset(ps, ps),
			ZIndex = Z + 1,
			Parent = f,
		})
		Theme.Corner(pip, UDim.new(1, 0))
	end
	if o.Parent then f.Parent = o.Parent end
	return f
end

-- horizontal row of die icons for a list of dice types. opts as DieIcon plus Gap; returns the row Frame
function Widgets.DiceRow(types: { number }, opts: { [string]: any }?): Frame
	local o = opts or {}
	local px = o.Size or 22
	local gap = o.Gap or 4
	local n = #types
	local row = New("Frame", {
		Name = "DiceRow",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(math.max(px, n * px + (n - 1) * gap), px),
		Position = o.Position or UDim2.new(),
		AnchorPoint = o.AnchorPoint or Vector2.zero,
		LayoutOrder = o.LayoutOrder or 0,
		ZIndex = o.ZIndex or 1,
	})
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, gap),
		HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	for i, t in ipairs(types) do
		Widgets.DieIcon(t, { Parent = row, Size = px, LayoutOrder = i, ZIndex = o.ZIndex })
	end
	if o.Parent then row.Parent = o.Parent end
	return row
end

Widgets.CardSize = Vector2.new(150, 236)

-- pet card. actions = { { text, color, fn }, ... } (0-2 buttons)
function Widgets.PetCard(p: { s: number, z: number, m: number }, actions: { any }, order: number?, z: number?): Frame
	local Z = z or 1
	local sp = Config.Species[p.s]
	local rar = Config.Rarities[sp and sp.rarity or 1]
	local card = New("Frame", {
		Name = "PetCard",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		LayoutOrder = order or 0,
		ZIndex = Z,
	})
	Theme.Corner(card, 16)
	Theme.Stroke(card, 3, Theme.Ink, true)
	Theme.Gradient(card, Color3.new(1, 1, 1), Theme.Lighter(rar.color, 0.55), 90)

	-- glow disc behind thumb
	local disc = New("Frame", {
		Name = "Disc",
		BackgroundColor3 = rar.color,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(96, 96),
		ZIndex = Z,
		Parent = card,
	})
	Theme.Corner(disc, UDim.new(1, 0))
	Thumbs.Make({ Parent = card, s = p.s, m = p.m, Size = UDim2.fromOffset(104, 104),
		Position = UDim2.new(0.5, 0, 0, 4), AnchorPoint = Vector2.new(0.5, 0), ZIndex = Z + 1 })

	Theme.Text({ Text = sp and sp.name or "???", Size = UDim2.new(1, -10, 0, 22), Position = UDim2.new(0.5, 0, 0, 106),
		AnchorPoint = Vector2.new(0.5, 0), Max = 20, Color = rar.color, Stroke = 2.5, ZIndex = Z + 1, Parent = card })

	local bits = {}
	if p.z > 1 then table.insert(bits, Config.Sizes[p.z].name .. " x" .. Config.Sizes[p.z].mult) end
	if p.m > 1 then table.insert(bits, Config.Mutations[p.m].name .. " x" .. Config.Mutations[p.m].mult) end
	local tagLine = Theme.Text({ Text = if #bits > 0 then table.concat(bits, "  ") else "Normal", Size = UDim2.new(1, -10, 0, 16),
		Position = UDim2.new(0.5, 0, 0, 128), AnchorPoint = Vector2.new(0.5, 0), Max = 14, Stroke = 2,
		Color = if p.m > 1 then Config.Mutations[p.m].color else Color3.fromHex("ffe9a8"), ZIndex = Z + 1, Parent = card })
	if p.m == 5 then
		local g = Instance.new("UIGradient")
		g.Color = Theme.RainbowSeq()
		g.Parent = tagLine
		tagLine.TextColor3 = Color3.new(1, 1, 1)
	end

	Widgets.RarityTag(sp and sp.rarity or 1, { Parent = card, Height = 20, Width = 104,
		Position = UDim2.new(0.5, 0, 0, 147), AnchorPoint = Vector2.new(0.5, 0), ZIndex = Z + 1 })

	Theme.Text({ Text = "+" .. Config.Money(Config.PetIncome(p)) .. "/s", Size = UDim2.new(1, -10, 0, 22),
		Position = UDim2.new(0.5, 0, 0, 169), AnchorPoint = Vector2.new(0.5, 0), Max = 20, Color = Theme.CashGreen,
		Stroke = 2.5, ZIndex = Z + 1, Parent = card })

	local n = #actions
	if n > 0 then
		local gap = 6
		local bw = (140 - gap * (n - 1)) / n
		for i, a in ipairs(actions) do
			Widgets.Button({ Parent = card, Text = a[1], Color = a[2], OnClick = a[3], Max = 16, Radius = 10,
				Size = UDim2.fromOffset(bw, 36), Position = UDim2.new(0, 5 + (i - 1) * (bw + gap), 1, -44), ZIndex = Z + 2 })
		end
	end
	return card
end

return Widgets
