-- Snipe for Monsters :: UI theme + primitive helpers (fonts, strokes, gradients, tweens)
local TweenService = game:GetService("TweenService")

local Theme = {}

Theme.Font = Enum.Font.FredokaOne
Theme.Glossy = true -- v19: the one switch of the bubble look (UI/Gloss.luau reads it as Gloss.On); false = the old look
Theme.Ink = if Theme.Glossy then Color3.fromHex("161c4c") else Color3.fromRGB(16, 16, 24) -- default outline
Theme.White = Color3.new(1, 1, 1)
Theme.Body = Color3.fromHex("e9f3ff")
Theme.BodyDark = Color3.fromHex("c9dcf5")
Theme.TextDark = Color3.fromHex("2b3a55")
Theme.CashGreen = Color3.fromHex("7dff6e")
Theme.GoldText = Color3.fromHex("ffe066")
Theme.RedText = Color3.fromHex("ff4d5e")
Theme.OkGreen = Color3.fromHex("5dff5d")
Theme.FailRed = Color3.fromHex("ff5a5a")

-- { top, bottom } gradient pairs
Theme.Colors = {
	green = { Color3.fromHex("72e86d"), Color3.fromHex("24a62b") },
	blue = { Color3.fromHex("63c8ff"), Color3.fromHex("1c78de") },
	gold = { Color3.fromHex("ffe066"), Color3.fromHex("f29b00") },
	red = { Color3.fromHex("ff7474"), Color3.fromHex("d6283a") },
	purple = { Color3.fromHex("c58bff"), Color3.fromHex("7a35e0") },
	grey = { Color3.fromHex("c4cad2"), Color3.fromHex("7c8792") },
	dark = { Color3.fromHex("3b4466"), Color3.fromHex("232843") },
	orange = { Color3.fromHex("ffb648"), Color3.fromHex("ec6a12") },
	pink = { Color3.fromHex("ff8fd0"), Color3.fromHex("e0369a") },
	cyan = { Color3.fromHex("7af2ff"), Color3.fromHex("1aa8c9") },
	shop = { Color3.fromHex("ff5b5b"), Color3.fromHex("c41f2a") }, -- SFA red SHOP button
	index = { Color3.fromHex("4fb2ff"), Color3.fromHex("1f5fd1") }, -- SFA blue INDEX button
	train = { Color3.fromHex("b56bff"), Color3.fromHex("6a1fd1") }, -- SFA purple 2X TRAIN button
	window = { Color3.fromHex("a66bff"), Color3.fromHex("6b2fd6") }, -- purple window header/frame
	leave = { Color3.fromHex("ff7a8e"), Color3.fromHex("e0304f") }, -- SFA red-pink LEAVE
	mint = { Color3.fromHex("b8ffd6"), Color3.fromHex("6fe0a0") }, -- YOU CAUGHT banner
}

-- extra named colours (v2)
Theme.Purple = Color3.fromHex("8a3cff")
Theme.PurpleDark = Color3.fromHex("4a1a9c")
Theme.Orange = Color3.fromHex("ff9a2e")
Theme.Cross = Color3.fromHex("ff2d4a")
Theme.TooFar = Color3.fromHex("ff3344")

-- v3 (SFA HUD palette)
Theme.HudRed = Color3.fromHex("ff3b4a")      -- range numbers, crosshair, training floats
Theme.HudRedHex = "#ff3b4a"
Theme.HudCash = Color3.fromHex("8dff5a")     -- bottom-left cash
Theme.Navy = Color3.fromHex("1b2034")        -- popup body
Theme.NavyDark = Color3.fromHex("10131f")
Theme.NameBlue = Color3.fromHex("7cb8ff")    -- "Straw Dummy" in the unlock popup
Theme.LuckyText = Color3.fromHex("fff1a6")   -- "LUCKY SNIPE" cream-yellow
Theme.SlotDark = Color3.fromHex("1a1e24")    -- hotbar slots

-- v13 (LIVING_WORLD.md (c) "UI hierarchy"): fixed colour meanings, never mixed.
--   Buy   green  = buy / affordable / money / claim (the CTA)     Cant  red  = can't afford / close / danger / errors
--   Premium gold = luck / Lucky Snipe / premium only               Info  blue = info badges, neutral actions (equip, details)
--   Rainbow      = only "Most Value" badges and Secret+ items      Reward (toasts) warm, Info (toasts) cool, Error red
Theme.Role = {
	Buy = Color3.fromHex("2fd64a"),
	Cant = Color3.fromHex("c8343f"),
	Premium = Color3.fromHex("ffc21a"),
	Info = Color3.fromHex("3aa0ff"),
	Reward = Color3.fromHex("ffd23a"),
	Chrome = Color3.fromHex("1b2034"),
	ChromeDark = Color3.fromHex("10131f"),
}
-- CTA button pairs (S 70-80 %, V 80-90 % at the bottom stop) for Widgets.Button Color names
Theme.Colors.buy = { Color3.fromHex("6ff07a"), Color3.fromHex("1fae3a") }
Theme.Colors.cant = { Color3.fromHex("ff7a7f"), Color3.fromHex("c8343f") }
Theme.Colors.premium = { Color3.fromHex("ffe36b"), Color3.fromHex("f0a010") }
Theme.Colors.info = { Color3.fromHex("6cc4ff"), Color3.fromHex("2a7fe0") }
Theme.Colors.white = { Color3.fromHex("ffffff"), Color3.fromHex("cfd6de") }
Theme.Colors.navy = { Color3.fromHex("343a55"), Color3.fromHex("1b2034") }
Theme.Colors.slate = { Color3.fromHex("8fa3d9"), Color3.fromHex("4a5b8f") } -- calm progress fill (not a call to action)

-- toned-down card background for a saturated base colour: S 30-45 %, V 85-92 % on top, a deeper tint at the bottom,
-- so the saturated CTA button on the card is the brightest thing (Pixar "value first"). Returns top, bottom.
function Theme.CardTint(c: Color3, depth: number?): (Color3, Color3)
	local h, s, v = c:ToHSV()
	if s < 0.08 then
		-- greys (Common) / black (Secret): neutral slate
		if Theme.Glossy then
			if v < 0.3 then return Color3.fromHex("6a5a94"), Color3.fromHex("3a2c66") end
			return Color3.fromHex("cfdcff"), Color3.fromHex("8ea2dc")
		end
		local top = if v < 0.3 then Color3.fromHex("5d6070") else Color3.fromHex("b9c0cc")
		return top, Theme.Darker(top, 0.62)
	end
	if Theme.Glossy then -- bright and clearly coloured, hue drifts a little towards the shade side
		return Color3.fromHSV(h, math.clamp(s * 0.62, 0.38, 0.6), 1), Color3.fromHSV(h, math.clamp(s * 0.86, 0.5, 0.78), math.max(depth or 0.62, 0.8))
	end
	local ts = math.clamp(s * 0.5, 0.3, 0.45)
	local top = Color3.fromHSV(h, ts, 0.9)
	local bottom = Color3.fromHSV(h, math.clamp(s * 0.62, 0.38, 0.6), (depth or 0.62))
	return top, bottom
end

-- three-stop "glossy" sequence (top, mid break, bottom) used by premium buttons / pills
function Theme.GlossSeq(top: Color3, bottom: Color3): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.5, top:Lerp(bottom, 0.45)),
		ColorSequenceKeypoint.new(0.52, top:Lerp(bottom, 0.62)),
		ColorSequenceKeypoint.new(1, bottom),
	})
end

-- soft white top gloss (white -> clear) over the upper part of a rounded frame. Returns the frame.
function Theme.Gloss(parent: Instance, z: number, radius: UDim?, height: number?, alpha: number?): Frame
	local f = Instance.new("Frame")
	f.Name = "Gloss"
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.Size = UDim2.fromScale(1, height or 0.5)
	f.ZIndex = z
	if radius and radius.Scale >= 0.5 then
		-- round badge: an inset capsule so the gloss never pokes past the circle
		f.AnchorPoint = Vector2.new(0.5, 0)
		f.Position = UDim2.fromScale(0.5, 0.06)
		f.Size = UDim2.fromScale(0.7, (height or 0.5) * 0.8)
	end
	if radius then
		local c = Instance.new("UICorner")
		c.CornerRadius = radius
		c.Parent = f
	end
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, alpha or 0.6), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = f
	pcall(function() (f :: any).Interactable = false end)
	f.Parent = parent
	return f
end

-- soft drop shadow behind a rounded frame (sibling placed under it). Returns the shadow frame.
function Theme.Shadow(parent: Instance, size: UDim2, pos: UDim2, anchor: Vector2?, z: number, radius: UDim?, alpha: number?, dy: number?): Frame
	local f = Instance.new("Frame")
	f.Name = "DropShadow"
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BackgroundTransparency = alpha or 0.6
	f.BorderSizePixel = 0
	f.AnchorPoint = anchor or Vector2.zero
	f.Position = pos + UDim2.fromOffset(0, dy or 6)
	f.Size = size
	f.ZIndex = z
	local c = Instance.new("UICorner")
	c.CornerRadius = radius or UDim.new(0, 14)
	c.Parent = f
	if Theme.Glossy then f.BackgroundColor3 = Color3.fromHex("0a0e38") end -- never plain black on coloured ground
	pcall(function() (f :: any).Interactable = false end)
	f.Parent = parent
	return f
end

-- standard button juice (DevForum "silky smooth buttons"): hover UIScale 1 -> 1.05 (0.12 s Quad Out),
-- press 0.94 (0.06 s), release -> rest (0.18 s Back Out). btn = the GuiButton receiving input, scaleOf = the object whose
-- UIScale animates (usually the holder). Hover only with a mouse.
function Theme.Press(btn: GuiButton, scaleOf: Instance, hover: number?, down: number?)
	local UIS = game:GetService("UserInputService")
	local sc = Theme.ScaleOf(scaleOf)
	local hovering, pressed = false, false
	local up = hover or 1.05
	local function rest(back: boolean?)
		local target = if hovering then up else 1
		if back then
			Theme.Tween(sc, 0.18, { Scale = target }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		else
			Theme.Tween(sc, 0.12, { Scale = target }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
	end
	btn.MouseEnter:Connect(function()
		if not (UIS.MouseEnabled and not UIS.TouchEnabled) then return end
		hovering = true
		if not pressed then rest(false) end
	end)
	btn.MouseLeave:Connect(function()
		hovering = false
		if pressed then
			pressed = false
			rest(true)
		else
			rest(false)
		end
	end)
	btn.MouseButton1Down:Connect(function()
		pressed = true
		Theme.Tween(sc, 0.06, { Scale = down or 0.94 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	end)
	btn.MouseButton1Up:Connect(function()
		if pressed then
			pressed = false
			rest(true)
		end
	end)
	-- touch / gamepad activation without Down/Up events
	btn.Activated:Connect(function()
		if pressed then
			pressed = false
		end
		rest(true)
	end)
end

-- approximate text width in design units (FredokaOne caps); used to fit pills around text before TextBounds exist
function Theme.TextWidth(text: string, size: number): number
	local ok, v = pcall(function()
		return game:GetService("TextService"):GetTextSize(text, size, Theme.Font, Vector2.new(4000, 4000))
	end)
	if ok and typeof(v) == "Vector2" and v.X > 0 then return v.X end
	return #text * size * 0.62
end

-- light diagonal stripes over a header (SFA window/popup headers). Adds a white overlay frame with a striped
-- transparency gradient; returns it.
function Theme.Stripes(parent: Instance, z: number?, alpha: number?, count: number?): Frame
	local f = Instance.new("Frame")
	f.Name = "Stripes"
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.Size = UDim2.fromScale(1, 1)
	f.ZIndex = z or 1
	local c = parent:FindFirstChildOfClass("UICorner")
	if c then
		local cc = Instance.new("UICorner")
		cc.CornerRadius = c.CornerRadius
		cc.Parent = f
	end
	local a = alpha or 0.88
	local n = math.clamp(count or 4, 1, 4)
	local kps = { NumberSequenceKeypoint.new(0, 1) }
	local step = 1 / (n * 2 + 1)
	for i = 1, n do
		local x0 = step * (2 * i - 1)
		local x1 = x0 + step
		table.insert(kps, NumberSequenceKeypoint.new(x0 - 0.001, 1))
		table.insert(kps, NumberSequenceKeypoint.new(x0, a))
		table.insert(kps, NumberSequenceKeypoint.new(x1, a))
		table.insert(kps, NumberSequenceKeypoint.new(math.min(0.999, x1 + 0.001), 1))
	end
	table.insert(kps, NumberSequenceKeypoint.new(1, 1))
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new(kps)
	g.Rotation = 25
	g.Parent = f
	f.Parent = parent
	return f
end

function Theme.Pair(name: string)
	return Theme.Colors[name] or Theme.Colors.green
end

function Theme.Darker(c: Color3, f: number?): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v * (f or 0.7), 0, 1))
end

function Theme.Lighter(c: Color3, f: number?): Color3
	return c:Lerp(Color3.new(1, 1, 1), f or 0.35)
end

-- Instance.new with a property table and children. "Parent" is applied last.
function Theme.New(class: string, props: { [string]: any }?, children: { Instance }?): any
	local o: any = Instance.new(class)
	local parent = nil
	if props then
		for k, v in pairs(props) do
			if k == "Parent" then
				parent = v
			else
				o[k] = v
			end
		end
	end
	if children then
		for _, c in ipairs(children) do
			c.Parent = o
		end
	end
	if parent then
		o.Parent = parent
	end
	return o
end

function Theme.Corner(parent: Instance, r: any?): UICorner
	local c = Instance.new("UICorner")
	if typeof(r) == "UDim" then
		c.CornerRadius = r
	else
		c.CornerRadius = UDim.new(0, (r :: number?) or 12)
	end
	c.Parent = parent
	return c
end

-- border = true strokes the frame border; false/nil strokes text (Contextual)
function Theme.Stroke(parent: Instance, thickness: number?, color: Color3?, border: boolean?): UIStroke
	local s = Instance.new("UIStroke")
	s.Thickness = thickness or 3
	s.Color = color or Theme.Ink
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.ApplyStrokeMode = if border then Enum.ApplyStrokeMode.Border else Enum.ApplyStrokeMode.Contextual
	s.Parent = parent
	return s
end

-- vertical gradient (top -> bottom). The object's BackgroundColor3 should be white.
function Theme.Gradient(parent: Instance, top: Color3, bottom: Color3, rotation: number?): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

function Theme.RainbowSeq(): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("ff5f6d")),
		ColorSequenceKeypoint.new(0.25, Color3.fromHex("ffc371")),
		ColorSequenceKeypoint.new(0.5, Color3.fromHex("7cff6b")),
		ColorSequenceKeypoint.new(0.75, Color3.fromHex("4fc3ff")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("b36bff")),
	})
end

-- resolve a rarity given as index or name -> (index, rarityTable). Safe with any Config version.
function Theme.Rarity(r: any): (number, any)
	local ok, Config = pcall(function()
		return require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")) :: any
	end)
	local list = if ok and type(Config) == "table" and type(Config.Rarities) == "table" then Config.Rarities else {}
	if type(r) == "string" then
		local lr = string.lower(r)
		for i, rr in ipairs(list) do
			if string.lower(rr.name) == lr then
				return i, rr
			end
		end
		r = 1
	end
	local i = math.clamp(math.floor(tonumber(r) or 1), 1, math.max(1, #list))
	return i, list[i] or { name = "Common", color = Color3.fromHex("c9d3da") }
end

-- colour a TextLabel (or any GuiObject's text) by rarity; tiers with color2 get a moving-free gradient.
function Theme.ApplyRarity(label: TextLabel, r: any)
	local _, rar = Theme.Rarity(r)
	local old = label:FindFirstChild("RarityGradient")
	if old then old:Destroy() end
	local st = label:FindFirstChildOfClass("UIStroke")
	if st then st.Color = if typeof(rar.stroke) == "Color3" then rar.stroke else Theme.Ink end
	if rar.rainbow then
		label.TextColor3 = Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Name = "RarityGradient"
		g.Color = Theme.RainbowSeq()
		g.Parent = label
	elseif rar.color2 then
		label.TextColor3 = Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Name = "RarityGradient"
		g.Color = ColorSequence.new(rar.color, rar.color2)
		g.Rotation = 0
		g.Parent = label
	else
		label.TextColor3 = rar.color
	end
end

-- colour a TextLabel by mutation index (Normal white, Silver light grey, Gold gold, Ruby pink, Rainbow gradient,
-- Frost icy blue). Uses a top->bottom gradient for the shiny look.
function Theme.ApplyMutation(label: TextLabel, m: number?)
	local old = label:FindFirstChild("MutationGradient")
	if old then old:Destroy() end
	m = tonumber(m) or 1
	local pairs_ = {
		[1] = { Color3.fromHex("ffffff"), Color3.fromHex("e6ecf5") },
		[2] = { Color3.fromHex("ffffff"), Color3.fromHex("b9c3cf") },
		[3] = { Color3.fromHex("fff07a"), Color3.fromHex("f2a400") },
		[4] = { Color3.fromHex("ff8fb8"), Color3.fromHex("e0174f") },
		[6] = { Color3.fromHex("e8fbff"), Color3.fromHex("6fd3ff") },
	}
	label.TextColor3 = Color3.new(1, 1, 1)
	local g = Instance.new("UIGradient")
	g.Name = "MutationGradient"
	if m == 5 then
		g.Color = Theme.RainbowSeq()
		g.Rotation = 0
	else
		local p = pairs_[m :: number] or pairs_[1]
		g.Color = ColorSequence.new(p[1], p[2])
		g.Rotation = 90
	end
	g.Parent = label
end

-- format an integer with thousands separators: 3333 -> "3,333"
function Theme.Commas(n: number): string
	local s = tostring(math.floor(tonumber(n) or 0))
	local neg = string.sub(s, 1, 1) == "-"
	if neg then s = string.sub(s, 2) end
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if string.sub(out, 1, 1) == "," then out = string.sub(out, 2) end
	return (if neg then "-" else "") .. out
end

-- Text label: FredokaOne, white, thick black stroke, TextScaled with a max size.
-- opts: Text, Size, Position, AnchorPoint, Color, Max, Stroke (0 = none), StrokeColor,
--       XAlign ("Left"/"Right"/"Center"), YAlign, ZIndex, Name, Parent, Rotation, LayoutOrder, Visible
function Theme.Text(opts: { [string]: any }): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = opts.Name or "Text"
	t.BackgroundTransparency = 1
	t.Font = Theme.Font
	t.Text = opts.Text or ""
	t.TextColor3 = opts.Color or Theme.White
	t.TextScaled = true
	t.RichText = false
	t.Size = opts.Size or UDim2.fromScale(1, 1)
	t.Position = opts.Position or UDim2.new()
	t.AnchorPoint = opts.AnchorPoint or Vector2.zero
	t.ZIndex = opts.ZIndex or 1
	t.LayoutOrder = opts.LayoutOrder or 0
	if opts.Rotation then t.Rotation = opts.Rotation end
	if opts.Visible == false then t.Visible = false end
	if opts.XAlign then t.TextXAlignment = Enum.TextXAlignment[opts.XAlign] end
	if opts.YAlign then t.TextYAlignment = Enum.TextYAlignment[opts.YAlign] end
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = opts.Max or 40
	c.MinTextSize = 1
	c.Parent = t
	local th = opts.Stroke
	if th == nil then th = 2.5 end
	if th > 0 then
		Theme.Stroke(t, th, opts.StrokeColor or Theme.Ink, false)
	end
	if opts.Parent then t.Parent = opts.Parent end
	return t
end

function Theme.Tween(o: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- get (or create) the UIScale of an object
function Theme.ScaleOf(o: Instance): UIScale
	local s = o:FindFirstChildOfClass("UIScale")
	if not s then
		s = Instance.new("UIScale")
		s.Parent = o
	end
	return s :: UIScale
end

-- pop-in with Back easing
function Theme.Pop(o: Instance, t: number?, from: number?)
	local s = Theme.ScaleOf(o)
	s.Scale = from or 0.3
	Theme.Tween(s, t or 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

-- quick bounce (grow then settle)
function Theme.Bounce(o: Instance, peak: number?)
	local s = Theme.ScaleOf(o)
	s.Scale = peak or 1.25
	Theme.Tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

function Theme.Clock(sec: number): string
	sec = math.max(0, math.floor(sec))
	local h = sec // 3600
	local m = (sec % 3600) // 60
	local s = sec % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end

-- sounds go through the client Effects module (agent D) if it exists; always safe
local effects: any = nil
local function getEffects(): any
	if effects == nil then
		local ok, mod = pcall(function()
			local client = script.Parent.Parent
			local m = client:FindFirstChild("Effects")
			return if m then require(m) else nil
		end)
		effects = if ok and mod then mod else false
	end
	return if effects == false then nil else effects
end

function Theme.Sound(name: string, pitchMul: number?, volMul: number?)
	local fx = getEffects()
	if not fx then return end
	pcall(function()
		fx.Sound(name, pitchMul, volMul)
	end)
end

-- sound on/off (Help panel toggle)
function Theme.SoundMuted(): boolean
	local fx = getEffects()
	if not fx or type(fx.IsMuted) ~= "function" then return false end
	local ok, m = pcall(fx.IsMuted)
	return ok and m == true
end

function Theme.SetSoundMuted(on: boolean)
	local fx = getEffects()
	if not fx or type(fx.SetMuted) ~= "function" then return end
	pcall(fx.SetMuted, on)
end

return Theme
