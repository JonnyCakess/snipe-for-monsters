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

-- hover lift and press squash for things that are not Gloss buttons. btn = the GuiButton receiving input, scaleOf = the object that
-- grows (usually the holder). Hover only with a mouse. The UIScale is made at the first touch, so big grids stay cheap.
function Theme.Press(btn: GuiButton, scaleOf: Instance, hover: number?, down: number?)
	local UIS = game:GetService("UserInputService")
	local hovering, pressed = false, false
	local function rest(back: boolean?)
		Theme.Spring(Theme.ScaleOf(scaleOf), { Scale = if hovering then hover or 1.05 else 1 }, if back then "pop" else "snap")
	end
	local function up()
		if pressed then
			pressed = false
			rest(true)
		end
	end
	btn.MouseEnter:Connect(function()
		if not (UIS.MouseEnabled and not UIS.TouchEnabled) then return end
		hovering = true
		if not pressed then rest(false) end
	end)
	btn.MouseLeave:Connect(function()
		if not hovering and not pressed then return end
		hovering = false
		if pressed then up() else rest(false) end
	end)
	btn.MouseButton1Down:Connect(function()
		pressed = true
		Theme.Tween(Theme.ScaleOf(scaleOf), 0.05, { Scale = down or 0.92 })
	end)
	btn.MouseButton1Up:Connect(up)
	-- touch / gamepad activation without Down / Up events
	btn.Activated:Connect(function()
		if pressed then up() else Theme.Punch(scaleOf, -0.06, "snap") end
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

----------------------------------------------------------------------------
-- motion: ONE spring for the whole UI. Everything that pops, squashes, slides or shakes goes through here, so all of it has the
-- same weight. A spring keeps its speed when it gets a new target (a button that is hit again half way does not jump).
--   Theme.Spring(o, { Scale = 1 }, "pop", { from = { Scale = 0.6 }, delay = 0.1, done = fn })
--   Theme.Punch(o, 0.15)  grows and comes back     Theme.Shake(o, 8)  no!     Theme.Enter / Theme.Leave  things that come and go
--   Theme.Place(o, "Position", v)  sets a place at once and ends its spring    Theme.Rest(o, "Position")  where it is going to be
-- One RenderStepped connection, only while something moves. Reduced motion or FxTier OFF: values are set at once.
----------------------------------------------------------------------------
-- f = swings a second, z = damping (1 = no overshoot). Settled after about 0.6 / (f * z) seconds
Theme.Feel = {
	snap = { 5.2, 0.62 }, -- small controls: release, hover
	pop = { 4.2, 0.52 }, -- things that appear: 15 % overshoot, one small dip back
	window = { 4.0, 0.52 }, -- windows, popups, parts of the HUD
	side = { 3.8, 0.75 }, -- a panel docked to the edge of the screen: hardly past its place, or a gap shows
	part = { 4.8, 0.52 }, -- the contents of a window
	bouncy = { 3.4, 0.34 }, -- rewards, landings
	shake = { 7.5, 0.24 }, -- "no"
	calm = { 3.0, 1 }, -- no overshoot
	release = { 4.6, 0.38 }, -- a button that is let go
} :: { [string]: { number } }

local fxTier: any = nil
function Theme.Tier(): string
	if fxTier == nil then
		local ok, mod = pcall(function()
			local m = (script.Parent :: any).Parent:FindFirstChild("FxTier")
			return if m then require(m) else nil
		end)
		fxTier = if ok and mod then mod else false
	end
	return if fxTier then fxTier.Get() else "FULL"
end

function Theme.Reduced(): boolean
	local ok, on = pcall(function()
		return (game:GetService("GuiService") :: any).ReducedMotionEnabled
	end)
	return ok and on == true
end

-- true = no springs, no flying things
function Theme.Calm(): boolean
	return Theme.Tier() == "OFF" or Theme.Reduced()
end

local springs: { any } = {}
local active: { [Instance]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any
local tweening: { [Instance]: { [string]: Tween } } = setmetatable({}, { __mode = "k" }) :: any
local stepConn: RBXScriptConnection? = nil

local function unpackV(v: any): { number }
	local t = typeof(v)
	if t == "number" then return { v } end
	if t == "UDim2" then return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } end
	if t == "Vector2" then return { v.X, v.Y } end
	return { v.R, v.G, v.B }
end

local function packV(kind: string, x: { number }): any
	if kind == "number" then return x[1] end
	if kind == "UDim2" then return UDim2.new(x[1], x[2], x[3], x[4]) end
	if kind == "Vector2" then return Vector2.new(x[1], x[2]) end
	return Color3.new(math.clamp(x[1], 0, 1), math.clamp(x[2], 0, 1), math.clamp(x[3], 0, 1))
end

local function drop(sp: any)
	sp.dead = true
	local a = active[sp.o]
	if a and a[sp.prop] == sp then a[sp.prop] = nil end
end

local function stepSprings(dt: number)
	dt = math.clamp(dt, 0, 0.1)
	local list = springs
	for i = #list, 1, -1 do
		local sp = list[i]
		local left = dt
		if not sp.dead and sp.wait > 0 then
			sp.wait -= dt
			left = -sp.wait
		end
		if not sp.dead and left > 0 then
			local w, z, o = sp.w, sp.z, sp.o
			local e = math.exp(-z * w * left)
			local calm = true
			for k, to in ipairs(sp.to) do -- (the exact solution: the same curve at 20 and at 120 frames a second)
				local d, v = sp.x[k] - to, sp.v[k]
				local x, u
				if z < 1 then
					local wd = w * math.sqrt(1 - z * z)
					local c, s = math.cos(wd * left), math.sin(wd * left)
					x, u = e * (d * c + (v + z * w * d) / wd * s), e * (v * c - (w * w * d + z * w * v) / wd * s)
				else
					local q = v + w * d
					x, u = (d + q * left) * e, (v - q * w * left) * e
				end
				sp.x[k], sp.v[k] = to + x, u
				if math.abs(x) > sp.eps[k] or math.abs(u) > sp.eps[k] * w then calm = false end
			end
			if calm then
				drop(sp)
				o[sp.prop] = sp.goal
				if sp.done then task.spawn(sp.done) end
			else
				o[sp.prop] = packV(sp.kind, sp.x)
			end
		end
	end
	for i = #list, 1, -1 do
		if list[i].dead then
			list[i] = list[#list]
			list[#list] = nil
		end
	end
	if #list == 0 and stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
end

-- the button that was pressed last: money that comes in right after it flies from there (Hud), a refused buy shakes it
local lastSpot: Vector2? = nil
local lastAt = 0
function Theme.Pressed(btn: GuiObject)
	local p, z = btn.AbsolutePosition, btn.AbsoluteSize
	lastSpot, lastAt = if z.X > 0 then p + z * 0.5 else nil, os.clock()
end
-- middle of that button in screen pixels, if it was pressed in the last `within` seconds
function Theme.LastPress(within: number): Vector2?
	return if os.clock() - lastAt <= within then lastSpot else nil
end

-- end the spring (and the tween) of one property, or of all of them, where it is now
function Theme.Stop(o: Instance, prop: string?)
	local a, t = active[o], tweening[o]
	if a then
		for k, sp in pairs(a) do
			if prop == nil or k == prop then
				sp.dead = true
				a[k] = nil
			end
		end
	end
	if t then
		for k, tw in pairs(t) do
			if prop == nil or k == prop then
				t[k] = nil
				tw:Cancel()
			end
		end
	end
end

-- where a property comes to rest (its value, if nothing moves it)
function Theme.Rest(o: Instance, prop: string): any
	local sp = active[o] and active[o][prop]
	return if sp then sp.goal else (o :: any)[prop]
end

function Theme.Place(o: Instance, prop: string, v: any)
	Theme.Stop(o, prop)
	;(o :: any)[prop] = v
end

-- opts: from = { prop = value } (set now), delay (s), kick = { prop = speed per second }, done = fn (when all has settled)
function Theme.Spring(o: Instance, props: { [string]: any }, feel: any?, opts: { [string]: any }?)
	local op: any = opts or {}
	local f: { number } = if type(feel) == "table" then feel else Theme.Feel[feel or "pop"] or Theme.Feel.pop
	if Theme.Calm() then
		for prop, v in pairs(props) do Theme.Place(o, prop, v) end
		if op.done then task.spawn(op.done) end
		return
	end
	local done = op.done
	for prop, v in pairs(props) do
		local old = active[o] and active[o][prop]
		local from = op.from and op.from[prop]
		local speed = if old and from == nil then old.v else nil -- (keeps going at the speed it had)
		Theme.Stop(o, prop)
		if not old and from == nil and not (op.kick and op.kick[prop]) and (o :: any)[prop] == v then continue end -- (is there already)
		if from ~= nil then (o :: any)[prop] = from end
		local x, to = unpackV((o :: any)[prop]), unpackV(v)
		local vel, w, eps = {}, 2 * math.pi * f[1], {}
		local kick = op.kick and op.kick[prop]
		local push = if kick ~= nil then unpackV(kick) else nil
		for k = 1, #to do
			vel[k] = (if speed then speed[k] else 0) + (if push then push[k] else 0)
			eps[k] = math.max(1e-4, 0.004 * math.max(math.abs(x[k] - to[k]), math.abs(vel[k]) / w))
		end
		local sp = { o = o, prop = prop, goal = v, kind = typeof(v), x = x, to = to, v = vel, eps = eps, w = w, z = f[2], wait = op.delay or 0, done = done }
		done = nil -- once
		active[o] = active[o] or {}
		active[o][prop] = sp
		table.insert(springs, sp)
	end
	if done then task.spawn(done) end
	if not stepConn and #springs > 0 then
		stepConn = game:GetService("RunService").RenderStepped:Connect(stepSprings)
	end
end

function Theme.Moving(): number
	return #springs
end

-- hit a property: it swings out by `by` (same type as the property) and comes back to where it rests
function Theme.Kick(o: Instance, prop: string, by: any, feel: any?, delay: number?)
	if Theme.Calm() then return end
	local f: { number } = if type(feel) == "table" then feel else Theme.Feel[feel or "pop"]
	local z, w = f[2], 2 * math.pi * f[1]
	local r = math.sqrt(1 - z * z)
	local k = w / math.exp(-z / r * math.acos(z)) -- speed that swings out by exactly 1
	local p = unpackV(by)
	for i, n in ipairs(p) do p[i] = n * k end
	Theme.Spring(o, { [prop] = Theme.Rest(o, prop) }, f, { kick = { [prop] = packV(typeof(by), p) }, delay = delay })
end

-- grow by `by` (0.15 = 15 %) and settle; negative = a dip
function Theme.Punch(o: Instance, by: number?, feel: any?, delay: number?)
	Theme.Kick(Theme.ScaleOf(o), "Scale", by or 0.15, feel or "pop", delay)
end

-- "no": a short sideways shake
function Theme.Shake(o: Instance, px: number?)
	Theme.Kick(o, "Position", UDim2.fromOffset(px or 9, 0), "shake")
end

-- offset that keeps the middle of `o` in place while its UIScale is `s` (a UIScale works around the AnchorPoint)
local function centred(o: GuiObject, s: number): UDim2
	local a, z = o.AnchorPoint, o.Size
	local kx, ky = (0.5 - a.X) * (1 - s), (0.5 - a.Y) * (1 - s)
	return UDim2.new(z.X.Scale * kx, z.X.Offset * kx, z.Y.Scale * ky, z.Y.Offset * ky)
end

-- come in: from `from` (scale) and (dx, dy) px away, around the middle. opts: from, dx, dy, delay, feel, turn (degrees), done
function Theme.Enter(o: GuiObject, opts: { [string]: any }?)
	local op: any = opts or {}
	if Theme.Reduced() then
		Theme.Fade(o, true, 0.12)
		return
	end
	if Theme.Calm() then return end
	local from = op.from or 0.6
	local rest, sc = Theme.Rest(o, "Position"), Theme.ScaleOf(o)
	local size = Theme.Rest(sc, "Scale")
	local feel = op.feel or "pop"
	Theme.Spring(sc, { Scale = size }, feel, { from = { Scale = from * size }, delay = op.delay, done = op.done })
	local off = centred(o, from) + UDim2.fromOffset(op.dx or 0, op.dy or 0)
	if off ~= UDim2.new() then Theme.Spring(o, { Position = rest }, feel, { from = { Position = rest + off }, delay = op.delay }) end
	if op.turn then
		local r = Theme.Rest(o, "Rotation")
		Theme.Spring(o, { Rotation = r }, feel, { from = { Rotation = r + op.turn }, delay = op.delay })
	end
end

-- go away: a tiny swell, then gone (style Quad = without the swell). `done` = after it (default: destroy)
function Theme.Leave(o: GuiObject, t: number?, done: (() -> ())?, dx: number?, dy: number?, style: Enum.EasingStyle?)
	local d = t or 0.15
	local fin = done or function() o:Destroy() end
	if Theme.Reduced() then
		Theme.Fade(o, false, 0.12)
		task.delay(0.13, fin)
		return
	end
	if Theme.Calm() then
		fin()
		return
	end
	local sc = Theme.ScaleOf(o)
	Theme.Stop(o, "Position")
	Theme.Tween(sc, d, { Scale = 0 }, style or Enum.EasingStyle.Back, Enum.EasingDirection.In)
	Theme.Tween(o, d, { Position = o.Position + centred(o, 0) + UDim2.fromOffset(dx or 0, dy or 0) }, style or Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.delay(d + 0.01, fin)
end

-- reduced motion: small things fade instead (popups; not for whole windows)
function Theme.Fade(o: Instance, show: boolean, t: number)
	local list = o:GetDescendants()
	table.insert(list, o)
	if #list > 500 then return end
	for _, d in ipairs(list) do
		local props = if d:IsA("TextLabel") or d:IsA("TextButton") then { "BackgroundTransparency", "TextTransparency" }
			elseif d:IsA("ViewportFrame") then { "ImageTransparency" }
			elseif d:IsA("GuiObject") then { "BackgroundTransparency" }
			elseif d:IsA("UIStroke") then { "Transparency" } else nil
		if props then
			for _, prop in ipairs(props) do
				local v = (d :: any)[prop]
				if type(v) == "number" and v < 1 then
					if show then (d :: any)[prop] = 1 end
					Theme.Tween(d, t, { [prop] = if show then v else 1 })
				end
			end
		end
	end
end

-- a few LEGO bricks jump out of a point and drop (one-shot; FULL 10, LITE 6). at = place inside `parent`
function Theme.Burst(parent: Instance, at: UDim2, z: number, colors: { Color3 }?, n: number?, reach: number?)
	if Theme.Calm() then return end
	local count = math.floor((n or 10) * (if Theme.Tier() == "FULL" then 1 else 0.6))
	local cols = colors or { Theme.GoldText, Theme.White, Color3.fromHex("ff9f14") }
	local R = reach or 70
	for i = 1, count do
		local a = (i + math.random() * 0.6) / count * math.pi * 2
		local s = R * (0.13 + 0.06 * (i % 3))
		local far = R * (0.75 + 0.35 * ((i * 7) % 5) / 4)
		local f = Theme.New("Frame", { Name = "Brick", BackgroundColor3 = cols[(i - 1) % #cols + 1], BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = at,
			Size = UDim2.fromOffset(s, s * 0.8), Rotation = math.random(0, 90), ZIndex = z, Parent = parent })
		Theme.Corner(f, 3)
		Theme.Stroke(f, 1.5, Theme.Ink, true)
		local out = at + UDim2.fromOffset(math.cos(a) * far, math.sin(a) * far * 0.8 - R * 0.25)
		Theme.Tween(f, 0.22, { Position = out, Rotation = f.Rotation + (if i % 2 == 0 then 160 else -160) }, Enum.EasingStyle.Quart)
		task.delay(0.22, function()
			Theme.Tween(f, 0.3, { Position = out + UDim2.fromOffset(math.cos(a) * far * 0.25, R * 0.9), Size = UDim2.new(), Rotation = f.Rotation + 120 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		task.delay(0.54, function() f:Destroy() end)
	end
end

-- "look here" for a button that is ready: squash, hop, two small tilts. First after `first` s, then every `every` s while it is on screen.
-- on = nil or a function that says whether it still has a reason. Returns a function that ends it
function Theme.Nudge(o: GuiObject, first: number?, every: number?, on: (() -> boolean)?): () -> ()
	local live = true
	local function again()
		if not live or not o.Parent or not o:IsDescendantOf(game) then return end
		if o.Visible and (on == nil or on()) and not Theme.Calm() then
			Theme.Punch(o, -0.07, "snap")
			task.delay(0.08, function() Theme.Punch(o, 0.1) end)
			Theme.Kick(o, "Rotation", 4, { 4.5, 0.2 }, 0.09)
		end
		task.delay(every or 5, again)
	end
	task.delay(first or 1.2, again)
	return function() live = false end
end

function Theme.Tween(o: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local a = active[o]
	local mine = tweening[o]
	if not mine then
		mine = {}
		tweening[o] = mine
	end
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	for prop in pairs(props) do -- (the newest motion of a property wins, spring or tween)
		if a and a[prop] then drop(a[prop]) end
		mine[prop] = tw
	end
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

-- pop-in with Back easing (plain tween: the egg hatch times itself by it; menus use Theme.Enter)
function Theme.Pop(o: Instance, t: number?, from: number?)
	local s = Theme.ScaleOf(o)
	if Theme.Calm() then
		Theme.Place(s, "Scale", 1)
		return
	end
	Theme.Stop(s, "Scale")
	s.Scale = from or 0.3
	Theme.Tween(s, t or 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

-- quick bounce to peak and back (peak < 1 = a dip)
function Theme.Bounce(o: Instance, peak: number?)
	Theme.Punch(o, (peak or 1.25) - 1)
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
