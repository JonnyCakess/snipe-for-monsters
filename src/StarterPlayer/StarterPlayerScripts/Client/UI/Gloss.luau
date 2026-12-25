-- Snipe for Monsters :: Gloss (v19) — glossy "bubble" UI parts built only from GuiObjects (no images).
-- Look and colours follow research/UI_RESEARCH.md: outlines and lips in a dark version of the part's OWN hue, one smooth
-- hue-shifting gradient, thin light lines inside the top and bottom edge, bright window bodies.
--
-- Three finishes, on purpose (if everything shines, nothing does):
--   CANDY  Bubble, BubbleButton, Close, Tab, Header, Toast    things you press or should look at
--   CARD   Card, Tile, Pill                                   calm, one light line
--   WELL   Well, Bar track                                    sunken, matte: locked / empty / background
-- One bubble, bottom to top: soft shadow > lip (dark own hue + outline) > face (gradient, bounce light at its foot) >
--   rim (light line, strong on top, weak below) > soft shine (gone by 45 % of the height) > glint > content
--
-- Engine features used, all allowed in published games: UIStroke BorderStrokePosition / BorderOffset / several border
-- strokes (Dec 2025), UIShadow basic properties and per-corner UICorner (June 2026).
-- NOT used on purpose: UIGradient.Type (radial), UIShadow Inset / Mode / gradients. Rounded clipping does not exist.
--
-- Common opts: Parent, Name, Size, Position, AnchorPoint, LayoutOrder, ZIndex, Visible, Color, Radius, Outline
--   Color  = name in Gloss.Palettes, a Theme.Colors name, a Color3, or a palette table
--   Radius = px | UDim | { topLeft, topRight, bottomRight, bottomLeft } (px)
--   Size   : give the height in Offset where possible (details are sized from it); otherwise also pass H = height in px
-- Helpers for frames you build yourself: Gloss.Ink(color) = outline for that colour; Gloss.Lift(color) = old slate greys turned
--   into the window blue, other colours untouched; Gloss.Rim(frame) = light line inside top and bottom edge (1 stroke);
--   Gloss.BodySeq(color) = the candy gradient; Gloss.Title(...) = chunky two-layer title; Gloss.Claws(...) = our motif
--   Gloss.Scale(inst) = real pixels per design unit; Gloss.Touch(btn, w?, h?) = 44 px finger target around a drawn w x h
-- Old builders that already draw this look (same signatures and return fields): Widgets.Button / Pill / Tag / Badge / Panel,
--   Kit.Window / Card / Box (outline follows the fill unless StrokeColor is given) / Row / Bar / DarkPill / Button / Recolor.
--   A Widgets.Button is a Bubble whose face IS the TextButton: Btn, Label and Holder work as before, it also has SetEnabled, Sweep.
-- Every part returns a table with Holder (the frame to place), Content (put your own children here) and SetColor(color).
-- Budget (Roblox advice): < 300 UIStroke and < 100 UIShadow on screen. Repeated cells: Gloss.Tile (6 instances, 1 stroke).
-- FxTier: FULL = everything; LITE = no soft shadows, no sweeps; OFF = also no motion (state changes are instant).
-- Motion: the shared springs of Theme (Theme.Spring / Punch / Shake / Enter), started by input or by a value change.
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local New = Theme.New

local Gloss = {}
Gloss.On = Theme.Glossy == true -- false (set Theme.Glossy) = Widgets / PanelKit / Index / Pets draw the old look

local WHITE = Color3.new(1, 1, 1)
local Style, Dir = Enum.EasingStyle, Enum.EasingDirection -- (only for the light sweep)
local ROUND = UDim.new(0.5, 0)

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

----------------------------------------------------------------------------
-- quality tier
----------------------------------------------------------------------------
function Gloss.Tier(): string
	return Theme.Tier()
end

----------------------------------------------------------------------------
-- palettes. hi = light top, mid = the colour itself, low = belly, bounce = light coming back at the foot,
-- lip = slab under the face, ink = outline and text stroke (own hue, 20-30 % bright, never plain black)
----------------------------------------------------------------------------
export type Palette = { hi: Color3, mid: Color3, low: Color3, bounce: Color3, lip: Color3, ink: Color3 }

local function pal(hi: string, mid: string, low: string, bounce: string, lip: string, ink: string): Palette
	return { hi = hex(hi), mid = hex(mid), low = hex(low), bounce = hex(bounce), lip = hex(lip), ink = hex(ink) }
end

Gloss.Palettes = {
	green = pal("a6f54a", "5be23c", "25bd48", "5fe06a", "0e7a34", "0b4420"),
	blue = pal("6fe4ff", "30b4ff", "1f78f2", "55a8ff", "1546b8", "0f2c78"),
	gold = pal("fff27a", "ffcd2b", "ff9f14", "ffc552", "c4600a", "6b3006"),
	red = pal("ff9a7c", "ff4f58", "e4234a", "ff6a7a", "9e1238", "5c0a24"),
	purple = pal("dc9cff", "a65cff", "7a38f0", "a97bff", "4c1cb0", "2f1078"),
	pink = pal("ffb0de", "ff68be", "f0389c", "ff82c6", "a81a74", "640c48"),
	orange = pal("ffd070", "ff9630", "f56a18", "ffa456", "b03c0c", "662006"),
	cyan = pal("a8fff0", "3ce6e0", "14b2d2", "5ee2ea", "0b6e92", "08425e"),
	grey = pal("f0f4fc", "c0cbe0", "95a3c2", "bac6de", "5c6a92", "34406a"),
	white = pal("ffffff", "f6faff", "cfdcf6", "eaf2ff", "8296c8", "2c3c78"),
	indigo = pal("8a9cff", "5a70ea", "4152c8", "6478e6", "2b3896", "1c2568"),
} :: { [string]: Palette }

-- fixed colours: every window uses these, so all panels match (see the mock window in research/renders/v19_gloss_sheet.png)
Gloss.Colors = {
	Window = {
		Body = { hex("5c74ea"), hex("4052c4") }, -- window inside: bright indigo, top / bottom
		Sub = { hex("7389f4"), hex("5468dc") }, -- cards lying on the body
		Well = { hex("2f3da4"), hex("3c4cb8") }, -- sunken areas: bar tracks, lists, locked buttons
		Outline = hex("141a4a"), -- outer window edge, the darkest line on the screen
		Text = WHITE,
		SubText = hex("dbe4ff"),
	},
	Header = { -- one hue per window, and the HUD button that opens it wears the same one
		index = "blue", shop = "purple", guns = "green", pets = "cyan", backpack = "orange", quests = "orange", odds = "purple", lucky = "gold", admin = "purple",
	} :: { [string]: string },
	Button = { -- colour = meaning, never decoration
		Buy = "green", -- buy, claim, yes (the one main action)
		Info = "blue", -- details, equip, neutral
		Premium = "gold", -- luck and premium only
		Robux = "purple", -- paid with Robux
		Danger = "red", -- close, sell all, can't afford
		Off = "grey", -- switched off, still pressable
	},
	Zone = { -- one hue per zone, in Config.Biomes order; neighbours always differ clearly
		hex("6bd93c"), hex("ff8a3c"), hex("ff5fb0"), hex("19c09a"), hex("ff86c8"), hex("ffc23a"), hex("6cd2ff"), hex("2fd0c4"), hex("2f78ff"),
		hex("b06bff"), hex("ff5a5a"), hex("8a63e6"), hex("ff6a2a"), hex("ff9ac4"), hex("21dcff"), hex("8fbcff"), hex("a8c04a"), hex("8b4dff"),
	},
	Rarity = { -- cell hues; same meaning as Config.Rarities, tuned to glow on the indigo body. Others: pass rarity.color
		Common = hex("9db4e6"), Uncommon = hex("52d95a"), Rare = hex("2fa8ff"), Epic = hex("b05cff"), Legendary = hex("ffbe1e"), Mythic = hex("ff4668"),
		Secret = hex("6a4cb0"), Ancient = hex("e0a24e"), Divine = hex("ffe27a"), Ethereal = hex("4fe6f2"), Cosmic = hex("7a45ff"), Eternal = hex("ff86dc"),
	} :: { [string]: Color3 },
}

-- the old Widgets / Theme.Colors button names
local ALIAS: { [string]: string } = {
	buy = "green", cant = "red", premium = "gold", info = "blue", shop = "red", index = "blue", train = "purple", window = "purple", leave = "red",
	dark = "indigo", navy = "indigo", slate = "indigo",
}

local function shift(c: Color3, dh: number, ds: number, dv: number): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV((h + dh) % 1, math.clamp(s * ds, 0, 1), math.clamp(v * dv, 0, 1))
end

local function fromColor(c: Color3): Palette
	local h, s, v = c:ToHSV()
	v = math.max(v, 0.3)
	c = Color3.fromHSV(h, s, v)
	-- yellow (60 deg) is the light end, blue (240 deg) the dark end: move the hue the short way towards them
	local toLight = if s < 0.06 then 0 elseif h > 1 / 6 and h < 2 / 3 then -0.028 else 0.028
	local low = shift(c, -toLight, 1.1, 0.84)
	return {
		hi = shift(c, toLight, 0.68, 1.25):Lerp(WHITE, 0.08),
		mid = c,
		low = low,
		bounce = low:Lerp(shift(c, 0, 0.75, 1.2), 0.6),
		-- even a pale colour gets a clearly tinted lip and outline, never grey-black
		lip = Color3.fromHSV((h - toLight * 1.4) % 1, if s < 0.06 then s else math.clamp(s * 1.2, 0.5, 1), v * 0.52),
		ink = Color3.fromHSV((h - toLight * 1.6) % 1, if s < 0.06 then s else math.clamp(s * 1.1, 0.66, 0.95), 0.31),
	}
end

local cache: { [string]: Palette } = {}
function Gloss.Palette(color: any): Palette
	if type(color) == "table" and color.hi then return color end
	if typeof(color) == "Color3" then
		local k = (color :: Color3):ToHex()
		cache[k] = cache[k] or fromColor(color)
		return cache[k]
	end
	local name = tostring(color or "blue")
	name = ALIAS[name] or name
	local p = Gloss.Palettes[name]
	if p then return p end
	local pair = Theme.Colors[name]
	if pair then
		cache[name] = cache[name] or fromColor(pair[1]:Lerp(pair[2], 0.4))
		return cache[name]
	end
	return Gloss.Palettes.blue
end

function Gloss.Ink(color: any): Color3
	return Gloss.Palette(color).ink
end

function Gloss.Lift(c: Color3): Color3
	local _, s, v = c:ToHSV()
	if s > 0.42 or v > 0.6 then return c end
	return Gloss.Colors.Window.Sub[2]:Lerp(Gloss.Colors.Window.Sub[1], math.clamp((v - 0.15) / 0.2, 0, 1))
end

-- index cell colours from a rarity / zone colour. state: "caught" (full colour) | "missing" (calmer, still clearly that
-- colour) | "locked" (same hue, dusty). palette.ink is also the colour for the silhouette.
function Gloss.CellPalette(color: Color3, state: string): Palette
	if state == "caught" then return Gloss.Palette(color) end
	local h, s, v = color:ToHSV()
	if state == "locked" then return Gloss.Palette(Color3.fromHSV(h, math.min(s * 0.62, 0.5), 0.62)) end
	return Gloss.Palette(Color3.fromHSV(h, math.min(s * 0.92, 0.72), math.clamp(v, 0.6, 0.82)))
end

-- real pixels per design unit at this place (the UI root's UIScale; a window's own pop animation is left out)
function Gloss.Scale(inst: Instance?): number
	local s = 1
	local p = inst
	while p do
		local u = p:FindFirstChildOfClass("UIScale")
		if u and p.Name ~= "Holder" then s *= u.Scale end
		p = p.Parent
	end
	return if s > 0 then s else 1
end

-- A finger needs 44 real pixels: the invisible button grows evenly around what is drawn. w, h = drawn size in design units
-- (leave one out where the button must not grow). s = pixels per unit if already known. Call it after the part has its Parent.
function Gloss.Touch(btn: GuiObject, w: number?, h: number?, s: number?)
	local need = math.ceil(44 / (s or Gloss.Scale(btn)))
	btn.AnchorPoint, btn.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	btn.Size = UDim2.new(1, if w then math.max(0, need - w) else 0, 1, if h then math.max(0, need - h) else 0)
end

----------------------------------------------------------------------------
-- small builders
----------------------------------------------------------------------------
local function corner(parent: Instance, r: any, inset: number?)
	local i = inset or 0
	local c = Instance.new("UICorner")
	if typeof(r) == "UDim" then
		c.CornerRadius = if r.Scale > 0 then r else UDim.new(0, math.max(0, r.Offset - i))
	elseif type(r) == "table" then
		c.TopLeftRadius = UDim.new(0, math.max(0, r[1] - i))
		c.TopRightRadius = UDim.new(0, math.max(0, r[2] - i))
		c.BottomRightRadius = UDim.new(0, math.max(0, r[3] - i))
		c.BottomLeftRadius = UDim.new(0, math.max(0, r[4] - i))
	else
		c.CornerRadius = UDim.new(0, math.max(0, (r or 14) - i))
	end
	c.Parent = parent
	return c
end

local function frame(parent: Instance?, name: string, z: number, size: UDim2, pos: UDim2?, color: Color3?, alpha: number?): Frame
	return New("Frame", { Name = name, BackgroundColor3 = color or WHITE, BackgroundTransparency = alpha or 0, BorderSizePixel = 0,
		Size = size, Position = pos or UDim2.new(), ZIndex = z, Parent = parent })
end

local function nseq(pts: { { number } }): NumberSequence
	local k = {}
	for _, p in ipairs(pts) do table.insert(k, NumberSequenceKeypoint.new(p[1], p[2])) end
	return NumberSequence.new(k)
end

local function cseq(pts: { { any } }): ColorSequence
	local k = {}
	for _, p in ipairs(pts) do table.insert(k, ColorSequenceKeypoint.new(p[1], p[2])) end
	return ColorSequence.new(k)
end

local function grad(parent: Instance, color: ColorSequence?, alpha: NumberSequence?, rot: number?): UIGradient
	local g = Instance.new("UIGradient")
	if color then g.Color = color end
	if alpha then g.Transparency = alpha end
	g.Rotation = rot or 90
	g.Parent = parent
	return g
end

-- border stroke. where = "Outer" | "Inner"; offset in px (negative = further inside)
local function edge(parent: Instance, thick: number, color: Color3, where: string, z: number, offset: number?): UIStroke
	local s = Theme.Stroke(parent, thick, color, true)
	s.BorderStrokePosition = (Enum.BorderStrokePosition :: any)[where]
	if offset then s.BorderOffset = UDim.new(0, offset) end
	s.ZIndex = z
	return s
end

local function shadow(parent: Instance, blur: number, dy: number, alpha: number)
	if Gloss.Tier() ~= "FULL" then return end
	New("UIShadow", { BlurRadius = UDim.new(0, blur), Offset = UDim2.fromOffset(0, dy), Transparency = alpha, Color = hex("070a2a"),
		ZIndex = -1, Parent = parent })
end

local function bodySeq(p: Palette): ColorSequence
	return cseq({ { 0, p.hi }, { 0.42, p.mid }, { 0.86, p.low }, { 1, p.bounce } })
end

local RIM = nseq({ { 0, 0.12 }, { 0.22, 0.5 }, { 0.5, 0.9 }, { 0.8, 0.8 }, { 1, 0.45 } })
local SHINE = nseq({ { 0, 0.34 }, { 0.5, 0.7 }, { 1, 1 } })

Gloss.BodySeq = function(color: any): ColorSequence
	return bodySeq(Gloss.Palette(color))
end

function Gloss.Rim(f: GuiObject, thick: number?): UIStroke
	local s = edge(f, thick or 2, WHITE, "Inner", 2)
	grad(s, nil, RIM)
	return s
end

local function holderOf(o: any, name: string, w: number, h: number): Frame
	return New("Frame", { Name = o.Name or name, BackgroundTransparency = 1, BorderSizePixel = 0, BackgroundColor3 = WHITE, Size = o.Size or UDim2.fromOffset(w, h),
		Position = o.Position or UDim2.new(), AnchorPoint = o.AnchorPoint or Vector2.zero, LayoutOrder = o.LayoutOrder or 0, ZIndex = o.ZIndex or 1,
		Visible = o.Visible ~= false })
end

-- the holder itself is the visible body (parts without a lip)
local function solid(o: any, name: string, w: number, h: number, r: any): Frame
	local f = holderOf(o, name, w, h)
	f.BackgroundTransparency = 0
	corner(f, r)
	return f
end

local function heightOf(o: any, fallback: number): number
	return o.H or (o.Size and o.Size.Y.Scale == 0 and o.Size.Y.Offset > 0 and o.Size.Y.Offset) or fallback
end

local function isPill(r: any): boolean
	return typeof(r) == "UDim" and r.Scale >= 0.5
end

-- white text, outline in the part's own dark hue. Deep = a second copy just below (chunky titles, 3 more instances)
local function label(o: any, parent: Instance, ink: Color3, z: number, size: UDim2, pos: UDim2, anchor: Vector2, max: number, text: string): (TextLabel, TextLabel?)
	local args: any = { Name = "Label", Text = text, Size = size, Position = pos, AnchorPoint = anchor, Max = max, StrokeColor = ink,
		Stroke = o.TextStroke or math.clamp(max * 0.1, 1.5, 4), Color = o.TextColor, XAlign = o.XAlign, ZIndex = z + 1, Parent = parent }
	local under: TextLabel? = nil
	if o.Deep then
		local u = table.clone(args)
		u.Name, u.Color, u.ZIndex, u.Position = "LabelDepth", ink, z, pos + UDim2.fromOffset(0, math.max(2, math.floor(max * 0.1)))
		under = Theme.Text(u)
	end
	return Theme.Text(args), under
end

local function reInk(l: TextLabel?, ink: Color3)
	local st = l and l:FindFirstChildOfClass("UIStroke")
	if st then st.Color = ink end
end

-- chunky title: white text on a dark copy that follows Text, Position and Visible. Returns the white label. 7 instances
function Gloss.Title(opts: { [string]: any }): TextLabel
	local o = table.clone(opts)
	o.Deep = true
	local l, under = label(o, o.Parent, o.Ink or Theme.Ink, o.ZIndex or 1, o.Size, o.Position, o.AnchorPoint or Vector2.zero, o.Max or 34, o.Text or "")
	l.Name = o.Name or "Title"
	local dy = UDim2.fromOffset(0, math.max(2, math.floor((o.Max or 34) * 0.1)))
	for _, prop in { "Text", "Position", "Visible" } do
		l:GetPropertyChangedSignal(prop):Connect(function()
			(under :: any)[prop] = if prop == "Position" then l.Position + dy else (l :: any)[prop]
		end)
	end
	return l
end

----------------------------------------------------------------------------
-- Bubble: the candy body
----------------------------------------------------------------------------
-- InFace = the face itself is the TextButton "Btn" and Content (old Widgets.Button layout); Overhang = the lip hangs below Size
-- opts: common + Lip (px), Glint (false = none), Shadow (false = none), Text, Max (text size), TextColor, Deep
-- 16 instances (+3 with Text), 2 strokes, 1 shadow
function Gloss.Bubble(opts: { [string]: any }): any
	local o = opts
	local p = Gloss.Palette(o.Color)
	local z = o.ZIndex or 1
	local H = heightOf(o, 50)
	local r: any = o.Radius or math.floor(math.min(28, H * 0.36))
	local lip = o.Lip or math.clamp(math.floor(H * 0.1 + 0.5), 3, 8)
	local bodyH = if o.Overhang then H else H - lip
	local out = o.Outline or math.clamp(H * 0.05, 2, 4)

	local holder = holderOf(o, "Bubble", 160, H)
	local trim = if o.Overhang then 0 else lip -- how much shorter the face is than the holder
	local base = frame(holder, if o.InFace then "Shadow" else "Lip", z, UDim2.new(1, 0, 1, lip - trim), nil, p.lip)
	corner(base, r)
	local outline = edge(base, out, p.ink, "Outer", 1)
	if o.Shadow ~= false then
		shadow(base, math.clamp(H * 0.16, 5, 12), math.clamp(H * 0.08, 3, 6) + out, 0.62)
	end

	local face: any
	if o.InFace then
		face = New("TextButton", { Name = "Btn", Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, -trim),
			ZIndex = z + 1, Parent = holder })
	else
		face = frame(holder, "Face", z + 1, UDim2.new(1, 0, 1, -trim))
	end
	corner(face, r)
	local fg = grad(face, bodySeq(p))
	local rimW = math.clamp(H * 0.045, 1.5, 3)
	grad(edge(face, rimW, WHITE, "Inner", 1), nil, RIM)

	-- soft shine: follows the upper corners and fades to nothing, so it never shows a lower edge
	local gap = rimW + 1
	local shine = frame(face, "Shine", z + 1, UDim2.new(1, -gap * 2, 0.45, 0), UDim2.fromOffset(gap, gap))
	if isPill(r) then
		-- moved in from the round ends, or its corners would stick out past the circle
		local side = bodyH * 0.17
		shine.Position, shine.Size = UDim2.new(0, side, 0.05, 0), UDim2.new(1, -side * 2, 0.36, 0)
		if o.Size and o.Size.X == o.Size.Y then shine.Position, shine.Size = UDim2.fromScale(0.17, 0.05), UDim2.fromScale(0.66, 0.36) end
		corner(shine, ROUND)
	elseif type(r) == "table" and typeof(r) ~= "UDim" then
		corner(shine, { r[1] - gap, r[2] - gap, 0, 0 })
	else
		corner(shine, r, gap)
	end
	grad(shine, nil, SHINE)

	local glint: Frame? = nil
	if o.Glint ~= false then
		-- one small tilted window reflection, tucked into the upper left corner so it stays clear of the text
		local gh = math.clamp(bodyH * 0.11, 3, 8)
		local inset = if isPill(r) then bodyH * 0.24 else gap + math.clamp(bodyH * 0.07, 2, 8)
		local g = frame(face, "Glint", z + 2, UDim2.fromOffset(gh * 2.2, gh), UDim2.fromOffset(inset, gap + math.clamp(bodyH * 0.07, 1, 7)), nil, 0.12)
		g.Rotation = -24
		corner(g, ROUND)
		glint = g
	end

	local content = if o.InFace then face
		else New("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -trim), ZIndex = z + 3, Parent = holder })

	local self: any = { Holder = holder, Face = face, Lip = base, Outline = outline, Shine = shine, Glint = glint, Content = content, Radius = r,
		LipSize = lip, Trim = trim, Pal = p }
	if o.Text then
		self.Label, self.LabelDepth = label(o, content, p.ink, z + 3, UDim2.new(1, -math.floor(H * 0.3), 1, -math.floor(H * 0.12)), UDim2.fromScale(0.5, 0.5),
			Vector2.new(0.5, 0.5), o.Max or math.floor(H * 0.52), o.Text)
	end
	function self:SetColor(color: any)
		local n = Gloss.Palette(color)
		self.Pal = n
		fg.Color = bodySeq(n)
		base.BackgroundColor3 = n.lip
		if not self.Ring then outline.Color = n.ink end
		reInk(self.Label, n.ink)
		reInk(self.LabelDepth, n.ink)
		if self.LabelDepth then self.LabelDepth.TextColor3 = n.ink end
	end
	function self:SetText(t: string)
		if self.Label then self.Label.Text = t end
		if self.LabelDepth then self.LabelDepth.Text = t end
	end
	holder.Parent = o.Parent
	return self
end

-- one light sweep over any rounded frame; the overlay exists only while it moves (3 instances for ~0.6 s). FULL tier only.
function Gloss.Sweep(target: GuiObject, radius: any?, z: number?, time: number?)
	if Gloss.Tier() ~= "FULL" or target:FindFirstChild("Sweep") then return end
	local f = frame(target, "Sweep", z or target.ZIndex, UDim2.fromScale(1, 1))
	corner(f, radius or ROUND)
	local g = grad(f, nil, nseq({ { 0, 1 }, { 0.4, 1 }, { 0.44, 0.55 }, { 0.52, 0.45 }, { 0.54, 1 }, { 0.57, 1 }, { 0.58, 0.65 }, { 0.61, 0.65 }, { 0.62, 1 }, { 1, 1 } }), 18)
	g.Offset = Vector2.new(-0.75, 0)
	local tw = TweenService:Create(g, TweenInfo.new(time or 0.6, Style.Sine, Dir.InOut), { Offset = Vector2.new(0.75, 0) })
	tw.Completed:Once(function() f:Destroy() end)
	tw:Play()
end

----------------------------------------------------------------------------
-- squash and stretch, shared by all clickable parts
----------------------------------------------------------------------------
local noSelection: Frame? = nil -- replaces Roblox's blue selection box; we turn the outline white instead

-- b = a Bubble, hit = its TextButton
local function jelly(b: any, hit: TextButton, o: any)
	local scale = Theme.ScaleOf(b.Holder)
	local lip, trim = b.LipSize, b.Trim
	local inFace = b.Content == b.Face
	local hot, down = false, false
	local release: RBXScriptConnection? = nil

	if not noSelection then
		noSelection = New("Frame", { Name = "NoSelection", BackgroundTransparency = 1 })
	end
	hit.SelectionImageObject = noSelection

	-- how = "press" (fast, no spring) | a feel of Theme.Feel (springs) | "now" (no motion)
	local function pose(how: any)
		local s = if down then 0.94 elseif hot then 1.05 else 1
		-- pressed: the face goes down onto its lip and gets a little wider and flatter. Hover: it lifts off the lip
		local rest = b.RestY or 0 -- tabs sit lower while they are not selected
		local y = if down then math.max(2, lip * 0.8) elseif hot then -math.min(3, lip * 0.4) else 0
		local size = if down then UDim2.new(1, 6, 1, -trim - 2 - rest) else UDim2.new(1, 0, 1, -trim - rest)
		local pos = UDim2.fromOffset(if down then -3 else 0, y + rest)
		if inFace then size, pos = UDim2.new(1, 0, 1, -trim), UDim2.fromOffset(0, pos.Y.Offset) end -- (keeps the text size)
		local text = UDim2.fromOffset(0, y * 0.85 + rest * 0.5)
		if how == "now" or how == "press" or Theme.Calm() then
			local function set(o: Instance, props: { [string]: any })
				if how == "press" and not Theme.Calm() then
					Theme.Tween(o, 0.05, props)
				else
					for k, v in pairs(props) do Theme.Place(o, k, v) end
				end
			end
			set(scale, { Scale = s })
			set(b.Face, { Size = size, Position = pos })
			if not inFace then set(b.Content, { Position = text }) end
			return
		end
		Theme.Spring(scale, { Scale = s }, how)
		Theme.Spring(b.Face, { Size = size, Position = pos }, how)
		-- the text only moves: resizing a TextScaled label would re-rasterise it every frame
		if not inFace then Theme.Spring(b.Content, { Position = text }, how) end
	end
	b.Pose = pose
	local function letGo()
		if release then
			release:Disconnect()
			release = nil
		end
		if down then
			down = false
			pose("release") -- the face jumps above its rest size, dips once and settles
		end
	end
	hit.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if b.Disabled or down or not (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.Return) then
			return
		end
		down = true
		Theme.Pressed(hit)
		pose("press")
		-- the finger / button may be released outside the button
		release = UserInputService.InputEnded:Connect(function(i)
			if i == input or (t ~= Enum.UserInputType.Touch and i.UserInputType == t and i.KeyCode == input.KeyCode) then letGo() end
		end)
	end)
	hit.MouseEnter:Connect(function()
		if b.Disabled or UserInputService:GetLastInputType() == Enum.UserInputType.Touch then return end
		if o.Sound ~= false then Theme.Sound("hover") end
		hot = true
		if not down then pose("snap") end
	end)
	hit.MouseLeave:Connect(function()
		hot = false
		if down then letGo() else pose("snap") end
	end)
	hit.SelectionGained:Connect(function()
		hot, b.Ring = true, true
		b.Outline.Color = WHITE
		pose("snap")
	end)
	hit.SelectionLost:Connect(function()
		hot, b.Ring = false, false
		b.Outline.Color = b.Pal.ink
		letGo()
		pose("snap")
	end)
	b.Holder.Destroying:Connect(function()
		if release then release:Disconnect() end
	end)
	hit.Activated:Connect(function()
		if b.Disabled then return end
		Theme.Pressed(hit)
		if o.Sound ~= false then Theme.Sound(o.Sound or "click") end
		if o.OnClick then task.spawn(o.OnClick) end
	end)
end

-- Bubble + input (mouse, touch, gamepad). opts: Bubble's + OnClick, Sound (name | false). 21 instances with a label.
-- Fields: Btn, Label. Methods: SetText, SetColor, SetEnabled(on) (grey and dead), Sweep()
function Gloss.BubbleButton(opts: { [string]: any }): any
	local b = Gloss.Bubble(opts)
	b.Btn = if opts.InFace then b.Face else New("TextButton", { Name = "Btn", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
		ZIndex = (opts.ZIndex or 1) + 6, Parent = b.Holder })
	jelly(b, b.Btn, opts)
	local color = opts.Color
	local set = b.SetColor
	function b:SetColor(c: any)
		color = c
		if not self.Disabled then set(self, c) end
	end
	function b:SetEnabled(on: boolean)
		self.Disabled = not on
		set(self, if on then color else "grey")
	end
	function b:Sweep()
		Gloss.Sweep(self.Face, self.Radius, self.Face.ZIndex)
	end
	return b
end

-- red close button with a drawn X (thick rounded bars, not a letter). opts: Bubble's + Diameter, Round (true = circle,
-- default a very round square). 26 instances
function Gloss.Close(opts: { [string]: any }): any
	local o = table.clone(opts)
	local d = o.Diameter or 48
	o.Name, o.Size, o.Color = o.Name or "Close", UDim2.fromOffset(d, d), o.Color or "red"
	o.Radius = o.Radius or (if o.Round then ROUND else math.floor(d * 0.34))
	local b = Gloss.BubbleButton(o)
	local z = (o.ZIndex or 1) + 3
	for pass = 1, 2 do -- outline bars first, white bars on top
		local grow = if pass == 1 then d * 0.12 else 0
		for i = -1, 1, 2 do
			local bar = frame(b.Content, "X", z + pass - 1, UDim2.fromOffset(d * 0.54 + grow, d * 0.15 + grow), UDim2.fromScale(0.5, 0.5),
				if pass == 1 then b.Pal.ink else WHITE)
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Rotation = 45 * i
			corner(bar, ROUND)
		end
	end
	Gloss.Touch(b.Btn, d, d)
	return b
end

-- tab, nearly square at the bottom so it can sit on a card. Selected = coloured and full height; the others sink and go
-- indigo. opts: Bubble's + Selected, Idle (colour when not selected), OnClick. 20 instances. Methods: SetSelected(on)
function Gloss.Tab(opts: { [string]: any }): any
	local o = table.clone(opts)
	local H = heightOf(o, 44)
	local r = o.Radius or math.floor(H * 0.32)
	o.Name, o.Lip, o.Shadow = o.Name or "Tab", 0, false
	o.Radius = { r, r, 4, 4 }
	local b = Gloss.BubbleButton(o)
	local on = opts.Color or "blue"
	function b:SetSelected(sel: boolean)
		self.Selected = sel
		self:SetColor(if sel then on else (opts.Idle or "indigo"))
		self.Glint.Visible, self.Shine.Visible = sel, sel
		if self.Label then self.Label.TextColor3 = if sel then WHITE else Gloss.Colors.Window.SubText end
		self.RestY = if sel then 0 else math.floor(H * 0.12)
		self.Lip.Position, self.Lip.Size = UDim2.fromOffset(0, self.RestY), UDim2.new(1, 0, 1, -self.RestY)
		self.Pose(if self.Built then "pop" else "now") -- (the chosen one jumps up, the old one sinks back)
	end
	b:SetSelected(opts.Selected == true)
	b.Built = true
	return b
end

----------------------------------------------------------------------------
-- cheap cell for big grids (index: 144)
----------------------------------------------------------------------------
-- 6 instances, 1 stroke, no shadow: face (the lip is painted in as a hard last gradient stop), own-hue outline, one light line.
-- opts: common + Button (true = the face is a TextButton), Locked (matte: no lip, no line, 4 instances)
-- Methods: SetColor, SetSelected(on) (white outline)
function Gloss.Tile(opts: { [string]: any }): any
	local o = opts
	local p = Gloss.Palette(o.Color)
	local z = o.ZIndex or 1
	local H = heightOf(o, 72)
	local r = o.Radius or math.floor(H * 0.17)
	local lipAt = 1 - math.clamp(H * 0.06, 3, 6) / H
	local function seq(q: Palette): ColorSequence
		if o.Locked then return cseq({ { 0, q.low }, { 1, q.mid } }) end
		return cseq({ { 0, q.hi }, { 0.5, q.mid }, { lipAt - 0.003, q.low:Lerp(q.bounce, 0.5) }, { lipAt, q.lip }, { 1, q.lip } })
	end
	local face: any
	if o.Button then
		face = New("TextButton", { Name = o.Name or "Tile", Text = "", AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = WHITE,
			Size = o.Size or UDim2.fromOffset(H, H), Position = o.Position or UDim2.new(), AnchorPoint = o.AnchorPoint or Vector2.zero,
			LayoutOrder = o.LayoutOrder or 0, ZIndex = z, Visible = o.Visible ~= false })
		corner(face, r)
	else
		face = solid(o, "Tile", H, H, r)
	end
	local g = grad(face, seq(p))
	local thick = o.Outline or math.clamp(H * 0.035, 1.5, 3)
	local line = edge(face, thick, p.ink, "Outer", 1)
	if not o.Locked then
		corner(frame(face, "TopLine", z, UDim2.new(1, -r * 1.3, 0, math.clamp(H * 0.035, 2, 3)), UDim2.fromOffset(r * 0.65, 2), nil, 0.35), ROUND)
	end
	local self: any = { Holder = face, Face = face, Btn = face, Content = face, Outline = line, Pal = p }
	function self:SetColor(c: any)
		local n = Gloss.Palette(c)
		self.Pal = n
		g.Color = seq(n)
		if not self.Selected then line.Color = n.ink end
	end
	function self:SetSelected(on: boolean)
		self.Selected = on
		line.Color = if on then WHITE else self.Pal.ink
		line.Thickness = if on then thick + 1.5 else thick
	end
	face.Parent = o.Parent
	return self
end

----------------------------------------------------------------------------
-- sunken, matte: locked buttons, lists, empty states
----------------------------------------------------------------------------
-- opts: common + Text, Max. 5 instances (+3 with Text), 1 stroke
function Gloss.Well(opts: { [string]: any }): any
	local o = opts
	local H = heightOf(o, 40)
	local z = o.ZIndex or 1
	local top, bottom = Gloss.Colors.Window.Well[1], Gloss.Colors.Window.Well[2]
	if o.Color then
		local p = Gloss.Palette(o.Color)
		top, bottom = p.lip, p.lip:Lerp(p.low, 0.4)
	end
	local f = solid(o, "Well", 200, H, o.Radius or math.floor(math.min(18, H * 0.3)))
	grad(f, cseq({ { 0, top }, { 1, bottom } }))
	-- shade under the upper edge, a light catch on the lower one = the opposite of a bubble
	local groove = edge(f, math.clamp(H * 0.05, 2, 3), WHITE, "Inner", 1)
	grad(groove, cseq({ { 0, hex("0c1250") }, { 0.5, hex("0c1250") }, { 0.51, hex("c4d2ff") }, { 1, hex("c4d2ff") } }), nseq({ { 0, 0.4 }, { 0.4, 0.85 }, { 0.6, 0.95 }, { 1, 0.55 } }))
	local self: any = { Holder = f, Content = f }
	if o.Text then
		self.Label = label(o, f, Gloss.Colors.Window.Outline, z + 1, UDim2.new(1, -H * 0.4, 1, -H * 0.2), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5),
			o.Max or math.floor(H * 0.5), o.Text)
	end
	f.Parent = o.Parent
	return self
end

----------------------------------------------------------------------------
-- jelly progress bar
----------------------------------------------------------------------------
-- opts: common + Value (0..1), Text, Max. 16 instances (+3 with Text), 3 strokes. At any value > 0 the fill is at least a full circle.
-- bar:Set(value, text?, instant?) = the fill stretches thin, overshoots and settles while one shine runs over it
-- bar:FillUp(delay?, from?) = the same from `from` (default empty) to its value: for a window that has just opened
function Gloss.Bar(opts: { [string]: any }): any
	local o = opts
	local z = o.ZIndex or 1
	local H = heightOf(o, 26)
	local pad = math.clamp(math.floor(H * 0.12), 2, 4)
	local fh = H - pad * 2

	local w = table.clone(o)
	w.Text, w.Color, w.Radius, w.H, w.Name = nil, nil, ROUND, H, o.Name or "Bar"
	local holder = Gloss.Well(w).Holder
	edge(holder, math.clamp(H * 0.08, 1.5, 3), hex("1f2a80"), "Outer", 2)

	local lane = New("Frame", { Name = "Lane", BackgroundTransparency = 1, Position = UDim2.fromOffset(pad, pad), Size = UDim2.new(1, -pad * 2, 1, -pad * 2),
		ZIndex = z + 1, Parent = holder })
	local fill = frame(lane, "Fill", z + 1, UDim2.new(0, fh, 1, 0), UDim2.fromScale(0, 0.5))
	fill.AnchorPoint = Vector2.new(0, 0.5)
	corner(fill, ROUND)
	local fg = grad(fill, bodySeq(Gloss.Palette(o.Color or "green")))
	grad(edge(fill, math.clamp(H * 0.06, 1, 2), WHITE, "Inner", 1), nil, RIM)
	local streak = frame(fill, "Streak", z + 1, UDim2.new(1, -fh * 0.8, 0.17, 0), UDim2.new(0, fh * 0.4, 0.2, 0), nil, 0.35)
	corner(streak, ROUND)
	-- small bubble near the moving end: shows where the value is
	local tip = frame(fill, "Tip", z + 1, UDim2.fromOffset(fh * 0.22, fh * 0.22), UDim2.new(1, -fh * 0.4, 0.66, 0), nil, 0.4)
	tip.AnchorPoint = Vector2.new(0.5, 0.5)
	corner(tip, ROUND)

	local self: any = { Holder = holder, Fill = fill, Content = holder, Value = 0 }
	if o.Text then
		self.Label = label(o, holder, Gloss.Colors.Window.Outline, z + 3, UDim2.new(1, -H, 1, -2), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5),
			o.Max or math.floor(H * 0.72), o.Text)
	end
	local function sizeAt(v: number): UDim2
		return UDim2.new(v, (1 - v) * fh, 1, 0)
	end
	local function run(v: number, from: number, delay: number?)
		-- how much it may run past the value: never over the end of the lane
		local span = math.max(0.001, v - from)
		local over = math.log(1 / math.clamp((1.01 - v) / span, 0.004, 0.22))
		local feel = { 3, over / math.sqrt(math.pi * math.pi + over * over) }
		local now = fill.Size
		if v > from then now = UDim2.new(now.X.Scale, now.X.Offset, 0.76, 0) end -- thin while it stretches
		Theme.Spring(fill, { Size = sizeAt(v) }, feel, { from = { Size = now }, delay = delay })
	end
	function self:FillUp(delay: number?, from: number?)
		local v, f = self.Value, from or 0
		if Theme.Calm() or v - f < 0.002 then return end
		Theme.Place(fill, "Size", sizeAt(f))
		run(v, f, delay)
		task.delay((delay or 0) + 0.1, function()
			if fill.Parent then Gloss.Sweep(fill, ROUND, z + 1, 0.7) end
		end)
	end
	function self:Set(v: number, text: string?, instant: boolean?)
		v = math.clamp(v, 0, 1)
		local was = self.Value
		self.Value = v
		if text and self.Label then self.Label.Text = text end
		fill.Visible = v > 0.001
		if instant or Theme.Calm() then
			Theme.Place(fill, "Size", sizeAt(v))
			return
		end
		if v == was then return end
		run(v, was)
		if v > was then Gloss.Sweep(fill, ROUND, z + 1, 0.7) end
	end
	function self:SetColor(c: any)
		fg.Color = bodySeq(Gloss.Palette(c))
	end
	self:Set(o.Value or 0, nil, true)
	return self
end

----------------------------------------------------------------------------
-- pill (currency, counts, tags), optional round icon bubble that pokes out on the left
----------------------------------------------------------------------------
-- opts: common + Text, Max, Icon (text glyph) | IconMake (fn(parent, zIndex)), IconColor. 6 instances, with text 9, with icon and text 27; 3 to 6 strokes
function Gloss.Pill(opts: { [string]: any }): any
	local o = opts
	local p = Gloss.Palette(o.Color or "indigo")
	local z = o.ZIndex or 1
	local H = heightOf(o, 32)
	local holder = solid(o, "Pill", 150, H, ROUND)
	local g = grad(holder, bodySeq(p))
	local line = edge(holder, math.clamp(H * 0.07, 1.5, 3), p.ink, "Outer", 1)
	grad(edge(holder, math.clamp(H * 0.05, 1, 2), WHITE, "Inner", 2), nil, RIM)
	local self: any = { Holder = holder, Content = holder, Pal = p }
	local left = 0
	if o.Icon or o.IconMake then
		local d = math.floor(H * 1.3)
		self.Icon = Gloss.Bubble({ Name = "Icon", Color = o.IconColor or "gold", Size = UDim2.fromOffset(d, d), Radius = ROUND, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, H * 0.4, 0.5, 0), ZIndex = z + 1, Shadow = false, Text = o.Icon, Max = math.floor(d * 0.62), Parent = holder })
		if o.IconMake then o.IconMake(self.Icon.Content, z + 5) end
		left = H * 0.4 + d / 2
	end
	if o.Text then
		self.Label = label(o, holder, p.ink, z + 2, UDim2.new(1, -left - H * 0.4, 1, -2), UDim2.new(0.5, left * 0.5 - (if left > 0 then H * 0.08 else 0), 0.5, 0),
			Vector2.new(0.5, 0.5), o.Max or math.floor(H * 0.66), o.Text)
	end
	function self:SetColor(c: any)
		local n = Gloss.Palette(c)
		self.Pal, g.Color, line.Color = n, bodySeq(n), n.ink
		reInk(self.Label, n.ink)
	end
	function self:SetText(t: string)
		if self.Label then self.Label.Text = t end
	end
	holder.Parent = o.Parent
	return self
end

----------------------------------------------------------------------------
-- header with a soft pattern
----------------------------------------------------------------------------
-- our motif: three claw marks, the middle one longest. 7 instances
function Gloss.Claws(parent: Instance, z: number, size: number, pos: UDim2, rot: number, color: Color3, alpha: number): Frame
	local a = New("Frame", { Name = "Claws", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), Position = pos,
		Rotation = rot, ZIndex = z, Parent = parent })
	for i, m in ipairs({ { 0.16, 0.66, 0.12 }, { 0.48, 0.94, 0 }, { 0.8, 0.58, 0.2 } }) do
		local f = frame(a, "Claw" .. i, z, UDim2.fromScale(0.19, m[2]), UDim2.fromScale(m[1], m[3]), color, alpha)
		f.AnchorPoint = Vector2.new(0.5, 0)
		corner(f, ROUND)
	end
	return a
end

-- opts: common + Title, Max, Icon / IconMake, IconSize, Pattern (false = none), RightPad (space kept free on the right).
-- 65 instances with title, icon and pattern (39 without the pattern): one per window
function Gloss.Header(opts: { [string]: any }): any
	local o = opts
	local p = Gloss.Palette(o.Color or "blue")
	local z = o.ZIndex or 1
	local H = heightOf(o, 58)
	local r = o.Radius or 24
	local holder = solid(o, "Header", 500, H, { r, r, 0, 0 })
	local function seq(q: Palette)
		return cseq({ { 0, q.hi }, { 0.4, q.mid }, { 1, q.low } })
	end
	local g = grad(holder, seq(p))

	if o.Pattern ~= false then
		-- lives in a clipped strip that stays clear of the rounded corners
		local art = New("Frame", { Name = "Pattern", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(r, 0),
			Size = UDim2.new(1, -r * 2, 1, 0), ZIndex = z, Parent = holder })
		-- uneven on purpose: size, tilt and height differ
		for _, m in ipairs({ { 0.52, 0.66, 0.86, 26 }, { 0.66, 0.3, 0.58, 12 }, { 0.8, 0.72, 0.95, 32 }, { 0.95, 0.34, 0.66, 18 } }) do
			Gloss.Claws(art, z, H * m[3], UDim2.fromScale(m[1], m[2]), m[4], WHITE, 0.84)
		end
		for _, b in ipairs({ { 0.36, 0.85 }, { 0.415, 0.22 } }) do -- one wide and one thin light band
			local band = frame(art, "Band", z, UDim2.fromOffset(H * b[2], H * 2.4), UDim2.fromScale(b[1], 0.5))
			band.AnchorPoint = Vector2.new(0.5, 0.5)
			band.Rotation = 28
			grad(band, nil, nseq({ { 0, 0.55 }, { 0.75, 0.9 }, { 1, 0.95 } }))
		end
	end
	corner(frame(holder, "TopLine", z + 1, UDim2.new(1, -r * 1.2, 0, 3), UDim2.fromOffset(r * 0.6, 3), nil, 0.3), ROUND)
	local lipH = math.max(3, math.floor(H * 0.07))
	local foot = frame(holder, "BottomLine", z + 1, UDim2.new(1, 0, 0, 2), UDim2.new(0, 0, 1, -lipH - 2), p.hi, 0.35)
	local seam = frame(holder, "Seam", z + 1, UDim2.new(1, 0, 0, lipH), UDim2.new(0, 0, 1, -lipH), p.lip)

	local self: any = { Holder = holder, Content = holder, Pal = p }
	local left = r * 0.8
	if o.Icon or o.IconMake then
		-- bigger than the strip, tilted, breaking the window corner
		local d = o.IconSize or math.floor(H * 1.22)
		self.Icon = Gloss.Bubble({ Name = "Icon", Color = o.IconColor or "white", Size = UDim2.fromOffset(d, d), Radius = math.floor(d * 0.32),
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(d * 0.42, H * 0.42), ZIndex = z + 2, Text = o.Icon, Parent = holder })
		self.Icon.Holder.Rotation = -8
		if o.IconMake then o.IconMake(self.Icon.Content, z + 6) end
		left = d * 1.02
	end
	if o.Title then
		self.Label = Gloss.Title({ XAlign = "Left", TextStroke = o.TextStroke or math.clamp(H * 0.07, 2.5, 5), Parent = holder, Ink = p.ink, ZIndex = z + 3, Text = o.Title,
			Size = UDim2.new(1, -left - (o.RightPad or H * 1.2), 1, -H * 0.2), Position = UDim2.new(0, left, 0, H * 0.1 - lipH * 0.6), Max = o.Max or math.floor(H * 0.66) })
		self.LabelDepth = holder:FindFirstChild("LabelDepth")
	end
	function self:SetText(t: string)
		if self.Label then self.Label.Text = t end
	end
	function self:SetColor(c: any)
		local n = Gloss.Palette(c)
		self.Pal, g.Color, seam.BackgroundColor3, foot.BackgroundColor3 = n, seq(n), n.lip, n.hi
		reInk(self.Label, n.ink)
		reInk(self.LabelDepth, n.ink)
		if self.LabelDepth then self.LabelDepth.TextColor3 = n.ink end
	end
	holder.Parent = o.Parent
	return self
end

----------------------------------------------------------------------------
-- card (small panel) and window (thick glossy bezel in the header hue). One frame, stacked strokes.
----------------------------------------------------------------------------
-- opts: common + Bezel (px; default 0 = plain card), Fill ({top, bottom} | palette name; default Colors.Window.Sub, with a
-- bezel Colors.Window.Body), Title / Icon / IconMake / IconSize / Pattern / HeaderH / RightPad (adds a Header)
-- 8 instances as a card, 9 with a bezel, plus the header. Content = the area inside
function Gloss.Card(opts: { [string]: any }): any
	local o = opts
	local p = Gloss.Palette(o.Color or "indigo")
	local z = o.ZIndex or 1
	local bz = o.Bezel or 0
	local r = o.Radius or (if bz > 0 then 24 else 16)
	local fill = o.Fill or (if bz > 0 then Gloss.Colors.Window.Body else Gloss.Colors.Window.Sub)
	if type(fill) == "string" then
		local q = Gloss.Palette(fill)
		fill = { q.mid, q.low }
	end
	local holder = solid(o, "Card", 420, 280, r)
	grad(holder, cseq({ { 0, fill[1] }, { 1, fill[2] } }))
	edge(holder, if bz > 0 then 4 else 2.5, if bz > 0 then Gloss.Colors.Window.Outline else p.ink, "Outer", 1)
	shadow(holder, if bz > 0 then 22 else 8, if bz > 0 then 12 else 5, if bz > 0 then 0.5 else 0.7)
	local function bezelSeq(q: Palette)
		return cseq({ { 0, q.hi }, { 0.1, q.mid }, { 0.94, q.low }, { 1, q.lip } })
	end
	local ring: UIGradient? = nil
	if bz > 0 then
		ring = grad(edge(holder, bz, WHITE, "Inner", 2), bezelSeq(p))
		edge(holder, 2, p.ink, "Inner", 3, -bz)
	else
		grad(edge(holder, 2, WHITE, "Inner", 2), nil, RIM)
	end
	local inset = if bz > 0 then bz + 2 else 4
	local content = New("Frame", { Name = "Content", BackgroundTransparency = 1, Position = UDim2.fromOffset(inset, inset), Size = UDim2.new(1, -inset * 2, 1, -inset * 2),
		ZIndex = z + 1, Parent = holder })
	local self: any = { Holder = holder, Content = content, Pal = p }
	if o.Title then
		local hh = o.HeaderH or 60
		self.Header = Gloss.Header({ Title = o.Title, Icon = o.Icon, IconMake = o.IconMake, IconColor = o.IconColor, IconSize = o.IconSize, Color = p, Pattern = o.Pattern,
			Radius = r, Size = UDim2.new(1, 0, 0, hh), ZIndex = z + 2, RightPad = o.RightPad, Parent = holder })
		content.Position = UDim2.fromOffset(inset, hh)
		content.Size = UDim2.new(1, -inset * 2, 1, -hh - inset)
	end
	function self:SetColor(c: any)
		local n = Gloss.Palette(c)
		self.Pal = n
		if ring then ring.Color = bezelSeq(n) end
		if self.Header then self.Header:SetColor(n) end
	end
	holder.Parent = o.Parent
	return self
end

----------------------------------------------------------------------------
-- toast
----------------------------------------------------------------------------
-- opts: Bubble's + Text, Icon / IconMake, IconColor, Time (seconds, default 2.6; 0 = stays). 36 instances with an icon
-- drops in from above with an overshoot, leaves by shrinking. toast:Dismiss()
function Gloss.Toast(opts: { [string]: any }): any
	local o = table.clone(opts)
	local H = heightOf(o, 48)
	local text, icon = o.Text, o.Icon
	o.Name, o.Size, o.Text, o.Radius = o.Name or "Toast", o.Size or UDim2.fromOffset(300, H), nil, o.Radius or math.floor(H * 0.36)
	o.Glint = not (icon or o.IconMake)
	local b = Gloss.Bubble(o)
	local z = (o.ZIndex or 1) + 4
	local left = H * 0.3
	if icon or o.IconMake then
		local d = math.floor(H * 1.2)
		b.Icon = Gloss.Bubble({ Name = "Icon", Color = o.IconColor or "white", Size = UDim2.fromOffset(d, d), Radius = math.floor(d * 0.34), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, H * 0.34, 0.5, -2), ZIndex = z, Text = icon, Max = math.floor(d * 0.66), Shadow = false, Parent = b.Holder })
		b.Icon.Holder.Rotation = -8
		if o.IconMake then o.IconMake(b.Icon.Content, z + 4) end
		left = H * 0.34 + d * 0.62
	end
	if text then
		b.Label = label(o, b.Content, b.Pal.ink, z, UDim2.new(1, -left - H * 0.3, 1, -H * 0.2), UDim2.new(0, left, 0.5, 0), Vector2.new(0, 0.5), o.Max or math.floor(H * 0.48), text)
	end
	local gone = false
	function b:Dismiss()
		if gone then return end
		gone = true
		Theme.Leave(b.Holder, 0.14, nil, 0, -H * 0.3)
	end
	Theme.Enter(b.Holder, { from = 0.55, dy = -H * 0.9 })
	if b.Icon and not Theme.Calm() then Theme.Punch(b.Icon.Holder, 0.22, "bouncy", 0.08) end
	local t = o.Time or 2.6
	if t > 0 then task.delay(t, function() b:Dismiss() end) end
	return b
end

return Gloss
