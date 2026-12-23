-- Snipe for Monsters :: Robux shop art + widgets (v9 shop redesign). Everything is built from GUI frames (no images):
-- v19: card shells, wrapped ribbons, section plates, price buttons and sunken state plates on top of UI/Gloss, and product icons
-- (banded bill stacks, money bag, gold-trimmed treasure chests, scope targets, clovers, tiered dice, eggs, robux hex).
-- Composite shapes use an "ink pass": every piece is drawn first a little bigger in the outline colour, then filled
-- on top, so unions (bag, clover, egg) get one clean outer outline. Used by PanelRobux.luau.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))

local New = Theme.New
local hex = Kit.Hex
local INK = Kit.Ink
local WHITE = Color3.new(1, 1, 1)

local Art = {}
Art.Ink = INK

----------------------------------------------------------------------------
-- palettes
----------------------------------------------------------------------------
Art.Pal = {
	money = { hex("86ec62"), hex("2a9a36"), hex("1d6e27") },
	range = { hex("ff8070"), hex("c8283a"), hex("86142a") },
	lucky = { hex("68eb93"), hex("1c9e5c"), hex("12663c") },
	dice = { hex("b47bff"), hex("5b24c4"), hex("3a1585") },
	passes = { hex("5fbaff"), hex("1f63d6"), hex("143f8c") },
	egg = { hex("ffb44a"), hex("e2601a"), hex("8f3a0c") },
	codes = { hex("ffd84a"), hex("f08a12"), hex("9a5406") },
	gold = { hex("ffe46b"), hex("f2a516"), hex("a8670a") },
	dark = { hex("3b3f4c"), hex("23252d"), hex("15161b") },
}

local function lerpC(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, math.clamp(t, 0, 1))
end

----------------------------------------------------------------------------
-- primitives
----------------------------------------------------------------------------
-- square art canvas; children use 0..100 units (centre coordinates)
function Art.Canvas(parent: Instance?, size: number, pos: UDim2?, anchor: Vector2?, z: number, name: string?, order: number?): Frame
	return New("Frame", { Name = name or "Art", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), Position = pos or UDim2.new(),
		AnchorPoint = anchor or Vector2.zero, LayoutOrder = order or 0, ZIndex = z, Parent = parent })
end

-- one piece, centre (cx, cy) and size (w, h) in 0..100 units of `a`.
-- o: Color | Top+Bottom | Seq (ColorSequence), GradRot, R (corner, fraction of the short side), Rot, T (transparency),
--    Stroke (px), StrokeColor, StrokeT, TSeq (NumberSequence), Name
function Art.Box(a: Instance, cx: number, cy: number, w: number, h: number, z: number, o: { [string]: any }?): Frame
	local op = o or {}
	local f = New("Frame", {
		Name = op.Name or "P",
		BackgroundColor3 = op.Color or WHITE,
		BackgroundTransparency = op.T or 0,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(cx / 100, cy / 100),
		Size = UDim2.fromScale(w / 100, h / 100),
		Rotation = op.Rot or 0,
		ZIndex = z,
	})
	if (op.R or 0) > 0 then
		New("UICorner", { CornerRadius = UDim.new(math.min(op.R, 0.5), 0), Parent = f })
	end
	if op.Top or op.Seq or op.TSeq then
		local gr = New("UIGradient", { Rotation = op.GradRot or 90, Parent = f })
		if op.Seq then
			gr.Color = op.Seq
		elseif op.Top then
			gr.Color = ColorSequence.new(op.Top, op.Bottom or op.Top)
		end
		if op.TSeq then gr.Transparency = op.TSeq end
		if op.Top or op.Seq then f.BackgroundColor3 = WHITE end
	end
	if (op.Stroke or 0) > 0 then
		local s = Theme.Stroke(f, op.Stroke, op.StrokeColor or INK, true)
		if op.StrokeT then s.Transparency = op.StrokeT end
	end
	f.Parent = a
	return f
end
local box = Art.Box

local function inkPx(size: number): number
	return math.clamp(size * 0.032, 1.6, 4)
end

-- union of pieces with ONE outline and one vertical gradient across the union.
-- parts = { {cx, cy, w, h, r?, rot?}, ... }; o: Top, Bottom (or Color), Ink (px, false = none), InkColor
function Art.Blob(a: Instance, size: number, parts: { any }, z: number, o: { [string]: any }): { Frame }
	local k = if o.Ink == false then 0 else (o.Ink or inkPx(size)) / size * 100
	local top, bot = math.huge, -math.huge
	local hh = {}
	for i, p in ipairs(parts) do
		local rr = math.rad(p[6] or 0)
		local h2 = (math.abs(p[3] * math.sin(rr)) + math.abs(p[4] * math.cos(rr))) / 2
		hh[i] = h2
		top = math.min(top, p[2] - h2)
		bot = math.max(bot, p[2] + h2)
	end
	local span = math.max(1, bot - top)
	if k > 0 then
		for _, p in ipairs(parts) do
			local r = p[5] or 0
			local m = math.min(p[3], p[4])
			local rg = if r >= 0.5 then 0.5 else (r * m + k) / (m + 2 * k)
			box(a, p[1], p[2], p[3] + 2 * k, p[4] + 2 * k, z, { Color = o.InkColor or INK, R = rg, Rot = p[6], Name = "Ink" })
		end
	end
	local out = {}
	local c0: Color3 = o.Top or o.Color or WHITE
	local c1: Color3 = o.Bottom or c0
	for i, p in ipairs(parts) do
		local t0 = (p[2] - hh[i] - top) / span
		local t1 = (p[2] + hh[i] - top) / span
		local f = box(a, p[1], p[2], p[3], p[4], z + 1, { Top = lerpC(c0, c1, t0), Bottom = lerpC(c0, c1, t1), GradRot = 90 - (p[6] or 0),
			R = p[5] or 0, Rot = p[6], Name = o.Name or "Fill" })
		table.insert(out, f)
	end
	return out
end
local blob = Art.Blob

local function txt(parent: Instance, text: string, cx: number, cy: number, w: number, h: number, z: number, o: { [string]: any }?): TextLabel
	local op = o or {}
	return Theme.Text({ Name = op.Name or "Text", Text = text, Size = UDim2.fromScale(w / 100, h / 100), Position = UDim2.fromScale(cx / 100, cy / 100),
		AnchorPoint = Vector2.new(0.5, 0.5), Max = op.Max or 100, Stroke = op.Stroke or 0, StrokeColor = op.StrokeColor, Color = op.Color,
		Rotation = op.Rot, ZIndex = z, Parent = parent })
end

----------------------------------------------------------------------------
-- animation: one RenderStepped connection per shop build drives rays + shines
----------------------------------------------------------------------------
export type Animator = { Add: (self: Animator, fn: (t: number) -> (), what: GuiObject?) -> (), Stop: (self: Animator) -> () }

-- owner = what lives as long as the animation (usually the scroll). Add(fn, what): fn rests while `what` is scrolled out of it
function Art.Animator(owner: Instance): Animator
	local fns: { any } = {}
	local function away(what: GuiObject?): boolean
		if not what or not owner:IsA("ScrollingFrame") then return false end
		local p, s, q, w = what.AbsolutePosition, what.AbsoluteSize, owner.AbsolutePosition, owner.AbsoluteSize
		return p.Y > q.Y + w.Y or p.Y + s.Y < q.Y or p.X > q.X + w.X or p.X + s.X < q.X
	end
	local t0 = os.clock()
	local conn: RBXScriptConnection? = nil
	local an: any = {}
	function an:Add(fn: (number) -> (), what: GuiObject?)
		table.insert(fns, { fn, what })
		pcall(fn, 0)
		if not conn then
			conn = RunService.RenderStepped:Connect(function()
				if not owner.Parent then
					if conn then conn:Disconnect() end
					conn = nil
					return
				end
				local t = os.clock() - t0
				for _, f in ipairs(fns) do
					if not away(f[2]) then f[1](t) end
				end
			end)
		end
	end
	function an:Stop()
		if conn then conn:Disconnect() end
		conn = nil
	end
	return an
end

local function hoverAllowed(): boolean
	return UserInputService.MouseEnabled and not UserInputService.TouchEnabled
end
Art.HoverAllowed = hoverAllowed

-- hover grow / press squash on `target` (any GuiObject), scaling `sc` (UIScale)
function Art.Hoverable(target: GuiObject, sc: UIScale, up: number?, down: number?)
	local hovering = false
	local function rest()
		Theme.Tween(sc, 0.22, { Scale = if hovering then (up or 1.04) else 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end
	target.MouseEnter:Connect(function()
		if not hoverAllowed() then return end
		hovering = true
		rest()
	end)
	target.MouseLeave:Connect(function()
		hovering = false
		rest()
	end)
	target.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			Theme.Tween(sc, 0.08, { Scale = down or 0.97 })
		end
	end)
	target.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			rest()
		end
	end)
end

-- sunburst inside `parent` (clipped by an inset frame): rays that start behind the item and fade out before the card's edge, on a
-- soft light. Turns slowly on FxTier FULL only. Returns the clip frame ("Spin" + "Glow" can be moved by the caller).
function Art.Rays(parent: Instance, z: number, anim: Animator?, o: { [string]: any }?): Frame
	local op = o or {}
	local inset = op.Inset or 3
	local clip = New("Frame", { Name = "RayClip", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(inset, inset),
		Size = UDim2.new(1, -2 * inset, 1, -2 * inset), ZIndex = z, Parent = parent })
	local at = UDim2.fromScale(op.CX or 0.5, op.CY or 0.42)
	local spin = New("Frame", { Name = "Spin", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = at, Size = UDim2.fromScale(1.7, 1.7), ZIndex = z, Parent = clip })
	New("UIAspectRatioConstraint", { AspectRatio = 1, AspectType = Enum.AspectType.ScaleWithParentSize, DominantAxis = Enum.DominantAxis.Width, Parent = spin })
	local n = op.Count or 7
	local alpha = op.Alpha or 0.72
	local mid = alpha + (1 - alpha) * 0.45
	for i = 1, n do
		local r = New("Frame", { Name = "Ray", BackgroundColor3 = op.Color or WHITE, BackgroundTransparency = 0, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(op.Width or 0.105, 1),
			Rotation = (i - 1) * (180 / n), ZIndex = z, Parent = spin })
		New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.18, mid),
			NumberSequenceKeypoint.new(0.4, alpha),
			NumberSequenceKeypoint.new(0.5, 1),
			NumberSequenceKeypoint.new(0.6, alpha),
			NumberSequenceKeypoint.new(0.82, mid),
			NumberSequenceKeypoint.new(1, 1),
		}), Parent = r })
	end
	-- soft light behind the item: three discs, so there is no hard edge
	local glowAlpha, glowSize = op.GlowAlpha or 0.86, op.GlowSize or 0.8
	for _, k in ipairs({ 1, 0.78, 0.55 }) do
		local glow = New("Frame", { Name = "Glow", BackgroundColor3 = op.GlowColor or WHITE, BackgroundTransparency = glowAlpha, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Size = UDim2.fromScale(glowSize * k, glowSize * k), ZIndex = z, Parent = clip })
		New("UIAspectRatioConstraint", { AspectRatio = 1, Parent = glow })
		New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = glow })
	end
	local base = op.Phase or 0
	spin.Rotation = base
	if anim and Gloss.Tier() == "FULL" then
		local speed = op.Speed or 9
		anim:Add(function(t)
			spin.Rotation = (base + t * speed) % 360
		end, clip)
	end
	return clip
end

-- diagonal shine sweep over a rounded frame (same corner radius, so it never leaks past the corners)
function Art.Shine(parent: GuiObject, radius: UDim?, z: number, anim: Animator?, o: { [string]: any }?): Frame
	local op = o or {}
	local f = New("Frame", { Name = "Shine", BackgroundColor3 = WHITE, BackgroundTransparency = 0, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
		ZIndex = z, Parent = parent })
	if radius then New("UICorner", { CornerRadius = radius, Parent = f }) end
	local a = op.Alpha or 0.45
	local g = New("UIGradient", { Rotation = op.Rot or 20, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.42, 1),
		NumberSequenceKeypoint.new(0.47, a),
		NumberSequenceKeypoint.new(0.5, a * 0.8),
		NumberSequenceKeypoint.new(0.53, a),
		NumberSequenceKeypoint.new(0.58, 1),
		NumberSequenceKeypoint.new(1, 1),
	}), Offset = Vector2.new(-1, 0), Parent = f })
	local period = op.Period or 3.2
	local sweep = op.Sweep or 0.9
	local phase = op.Phase or 0
	local function at(t: number)
		local k = ((t + phase) % period) / sweep
		g.Offset = Vector2.new(if k <= 1 then -1 + 2 * k else 1, 0)
	end
	if anim then anim:Add(at, parent) else at(0) end
	return f
end

-- top gloss (white -> clear) over the upper part of a rounded frame
function Art.Gloss(parent: Instance, z: number, radius: UDim?, height: number?, alpha: number?): Frame
	local f = New("Frame", { Name = "Gloss", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, height or 0.5), ZIndex = z, Parent = parent })
	if radius then New("UICorner", { CornerRadius = radius, Parent = f }) end
	New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, alpha or 0.55),
		NumberSequenceKeypoint.new(1, 1),
	}), Parent = f })
	return f
end

----------------------------------------------------------------------------
-- small glyphs
----------------------------------------------------------------------------
-- Robux hexagon (pointy top) with a rounded square hole. hole = colour behind the glyph
function Art.Robux(parent: Instance?, size: number, z: number, hole: Color3?, pos: UDim2?, anchor: Vector2?, order: number?, inkColor: Color3?): Frame
	local a = Art.Canvas(parent, size, pos, anchor, z, "Robux", order)
	local function hexa(rad: number, col: Color3, zz: number, name: string)
		for i = 0, 2 do
			box(a, 50, 50, rad * 1.732, rad, zz, { Color = col, R = 0.12, Rot = i * 60, Name = name })
		end
	end
	local ink = math.max(1.2, size * 0.07) / size * 100
	hexa(48, inkColor or INK, z, "Ink")
	hexa(48 - ink, WHITE, z + 1, "Hex")
	hexa(27, hole or hex("2fae3a"), z + 2, "Hole")
	box(a, 50, 50, 24, 24, z + 3, { Color = WHITE, R = 0.22, Name = "Core" })
	return a
end

-- single bill (for loose bills, chest loot)
function Art.Bill(a: Instance, cx: number, cy: number, w: number, h: number, z: number, rot: number?, stroke: number?)
	local b = box(a, cx, cy, w, h, z, { Top = hex("a6f27a"), Bottom = hex("3fae3a"), R = 0.12, Rot = rot, Stroke = stroke or 2, Name = "Bill" })
	local inner = New("Frame", { Name = "Edge", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.84, 0.7), ZIndex = z + 1, Parent = b })
	New("UICorner", { CornerRadius = UDim.new(0.2, 0), Parent = inner })
	local st = Theme.Stroke(inner, math.max(1, (stroke or 2) * 0.6), hex("d9ffc4"), true)
	st.Transparency = 0.35
	local seal = New("Frame", { Name = "Seal", BackgroundColor3 = hex("d6ffbf"), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.34, 0.62), ZIndex = z + 1, Parent = b })
	New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = seal })
	Theme.Text({ Name = "S", Text = "$", Size = UDim2.fromScale(1, 1), Max = 60, Stroke = 0, Color = hex("23802f"), ZIndex = z + 2, Parent = seal })
	return b
end

-- banded stack of bills: n bills, top one fully drawn, wrapped by a paper band with a $ seal
function Art.BillStack(a: Instance, cx: number, cy: number, w: number, n: number, z: number, size: number)
	local h = w * 0.5
	local step = w * 0.1
	local st = inkPx(size) * 0.8
	for i = n - 1, 1, -1 do
		local y = cy + i * step
		box(a, cx, y, w, h, z + (n - i), { Top = hex("8fe06a"), Bottom = hex("2f8f34"), R = 0.12, Stroke = st, Name = "Under" })
		-- paper edge line
		box(a, cx, y + h * 0.5 - step * 0.45, w * 0.9, step * 0.28, z + (n - i), { Color = hex("d8ffc8"), T = 0.35, R = 0.5, Name = "Edge" })
	end
	Art.Bill(a, cx, cy, w, h, z + n, nil, st)
	-- band
	local bandH = h + (n - 1) * step + 2
	box(a, cx, cy + (n - 1) * step / 2, w * 0.2, bandH, z + n + 2, { Top = hex("fff4c2"), Bottom = hex("e6b84a"), Stroke = st, Name = "Band" })
	local seal = box(a, cx, cy, w * 0.2, w * 0.2, z + n + 3, { Top = hex("ffe066"), Bottom = hex("f0a010"), R = 0.5, Stroke = st * 0.8, Name = "Seal" })
	Theme.Text({ Name = "S", Text = "$", Size = UDim2.fromScale(0.9, 0.9), Position = UDim2.fromScale(0.5, 0.52), AnchorPoint = Vector2.new(0.5, 0.5),
		Max = 60, Stroke = 0, Color = hex("8a5200"), ZIndex = z + n + 4, Parent = seal })
end

-- gold coin
function Art.Coin(a: Instance, cx: number, cy: number, d: number, z: number, size: number)
	box(a, cx, cy, d, d, z, { Top = hex("fff07a"), Bottom = hex("f0a010"), R = 0.5, Stroke = inkPx(size) * 0.8, Name = "Coin" })
	box(a, cx, cy, d * 0.62, d * 0.62, z + 1, { Color = hex("ffd23a"), R = 0.5, Stroke = math.max(1, inkPx(size) * 0.4), StrokeColor = hex("c98400"), Name = "CoinIn" })
	box(a, cx - d * 0.18, cy - d * 0.2, d * 0.16, d * 0.24, z + 2, { Color = WHITE, T = 0.35, R = 0.5, Rot = 25, Name = "CoinShine" })
end

-- scope target: red/white rings, crosshair, shine
function Art.Target(a: Instance, cx: number, cy: number, d: number, z: number, size: number)
	local st = inkPx(size) * (if d < 40 then 0.75 else 1)
	box(a, cx, cy, d, d, z, { Top = hex("ff6b6b"), Bottom = hex("c4161c"), R = 0.5, Stroke = st, Name = "Ring1" })
	box(a, cx, cy, d * 0.72, d * 0.72, z + 1, { Top = WHITE, Bottom = hex("e6e6ee"), R = 0.5, Name = "Ring2" })
	box(a, cx, cy, d * 0.5, d * 0.5, z + 2, { Top = hex("ff5a5a"), Bottom = hex("d01f26"), R = 0.5, Name = "Ring3" })
	box(a, cx, cy, d * 0.24, d * 0.24, z + 3, { Color = WHITE, R = 0.5, Name = "Ring4" })
	box(a, cx, cy, d * 0.1, d * 0.1, z + 4, { Color = hex("c4161c"), R = 0.5, Name = "Bull" })
	local lw = math.max(1.2, d * 0.045)
	for _, rot in ipairs({ 0, 90 }) do
		box(a, cx, cy, d * 1.14, lw, z + 5, { Color = INK, Rot = rot, R = 0.5, Name = "Cross" })
	end
	-- gaps in the crosshair around the bullseye
	box(a, cx, cy, d * 0.16, d * 0.16, z + 6, { Color = WHITE, R = 0.5, Name = "Gap" })
	box(a, cx, cy, d * 0.07, d * 0.07, z + 7, { Color = hex("c4161c"), R = 0.5, Name = "Dot" })
	box(a, cx - d * 0.24, cy - d * 0.24, d * 0.14, d * 0.26, z + 8, { Color = WHITE, T = 0.35, R = 0.5, Rot = 40, Name = "Shine" })
end

-- four-leaf clover (heart leaves) with stem, veins and shine
function Art.Clover(a: Instance, cx: number, cy: number, s: number, z: number, size: number, rot: number?)
	local q = s * 0.3 -- heart square side
	local r0 = rot or 0
	local parts = {}
	local function rotP(x: number, y: number, deg: number): (number, number)
		local rr = math.rad(deg)
		return x * math.cos(rr) - y * math.sin(rr), x * math.sin(rr) + y * math.cos(rr)
	end
	-- stem first (under the leaves)
	local sx, sy = rotP(s * 0.16, s * 0.3, r0)
	local stem = { { cx + sx, cy + sy, s * 0.09, s * 0.42, 0.5, r0 - 28 } }
	blob(a, size, stem, z, { Top = hex("3fbf3f"), Bottom = hex("1f7a25") })
	for i = 0, 3 do
		local ang = 45 + i * 90 + r0
		local d = q / math.sqrt(2)
		-- heart pointing to the centre: square centre at distance d, lobes beyond
		local hx, hy = rotP(0, -d * 1.02, ang)
		table.insert(parts, { cx + hx, cy + hy, q, q, 0.12, ang + 45 })
		local o = q / (2 * math.sqrt(2))
		for _, sgn in ipairs({ -1, 1 }) do
			local lx, ly = rotP(sgn * o, -d * 1.02 - o, ang)
			table.insert(parts, { cx + lx, cy + ly, q, q, 0.5, 0 })
		end
	end
	table.insert(parts, { cx, cy, q * 0.7, q * 0.7, 0.5, 0 })
	blob(a, size, parts, z + 2, { Top = hex("8af06a"), Bottom = hex("22a038") })
	-- dark separators between the leaves
	for i = 0, 3 do
		local ang = i * 90 + r0
		local vx, vy = rotP(0, -q * 0.75, ang)
		box(a, cx + vx, cy + vy, math.max(1.2, s * 0.03), q * 1.3, z + 4, { Color = hex("1a7a2a"), T = 0.15, Rot = ang, R = 0.5, Name = "Split" })
	end
	-- veins + shine
	for i = 0, 3 do
		local ang = 45 + i * 90 + r0
		local vx, vy = rotP(0, -q * 0.62, ang)
		box(a, cx + vx, cy + vy, math.max(1.2, s * 0.025), q * 0.9, z + 4, { Color = hex("c8ffb0"), T = 0.35, Rot = ang, R = 0.5, Name = "Vein" })
	end
	local shx, shy = rotP(-q * 0.9, -q * 1.25, r0)
	box(a, cx + shx, cy + shy, q * 0.28, q * 0.46, z + 5, { Color = WHITE, T = 0.3, R = 0.5, Rot = -40 + r0, Name = "Shine" })
end

-- money bag with tie, flaps, $ emblem, shine; bills peeking out of the top
function Art.MoneyBag(a: Instance, size: number, z: number)
	Art.Bill(a, 36, 12, 30, 16, z, -30, inkPx(size) * 0.8)
	Art.Bill(a, 64, 11, 30, 16, z + 1, 26, inkPx(size) * 0.8)
	blob(a, size, {
		{ 50, 64, 80, 66, 0.5 },
		{ 50, 52, 56, 56, 0.5 },
		{ 50, 31, 26, 18, 0.3 },
		{ 37, 22, 18, 16, 0.5 },
		{ 50, 19, 20, 18, 0.5 },
		{ 63, 22, 18, 16, 0.5 },
	}, z + 4, { Top = hex("ffe58a"), Bottom = hex("d48a14") })
	box(a, 50, 24, 22, 4, z + 6, { Color = hex("a8670a"), T = 0.5, R = 0.5, Name = "Fold" })
	box(a, 50, 34, 34, 7, z + 7, { Top = hex("e0503a"), Bottom = hex("a02018"), R = 0.5, Stroke = inkPx(size) * 0.7, Name = "Tie" })
	box(a, 58, 38, 8, 9, z + 8, { Top = hex("e0503a"), Bottom = hex("a02018"), R = 0.4, Rot = 20, Stroke = inkPx(size) * 0.6, Name = "Knot" })
	local em = box(a, 50, 66, 34, 34, z + 7, { Top = hex("fff3b0"), Bottom = hex("ffd25a"), R = 0.5, Stroke = math.max(1.2, inkPx(size) * 0.6), StrokeColor = hex("b87a10"), Name = "Emblem" })
	Theme.Text({ Name = "S", Text = "$", Size = UDim2.fromScale(0.95, 0.95), Position = UDim2.fromScale(0.5, 0.53), AnchorPoint = Vector2.new(0.5, 0.5),
		Max = 80, Stroke = 0, Color = hex("a86400"), ZIndex = z + 8, Parent = em })
	box(a, 26, 58, 9, 22, z + 8, { Color = WHITE, T = 0.4, R = 0.5, Rot = 18, Name = "Shine" })
	box(a, 29, 74, 5, 6, z + 8, { Color = WHITE, T = 0.5, R = 0.5, Name = "Shine2" })
	Art.Coin(a, 16, 88, 18, z + 9, size)
	Art.Coin(a, 84, 90, 15, z + 9, size)
end

-- treasure chest (wood + gold trims) overflowing with cash ("money") or targets ("range")
function Art.Chest(a: Instance, size: number, z: number, loot: string)
	local st = inkPx(size)
	if loot == "range" then
		Art.Target(a, 30, 30, 32, z, size)
		Art.Target(a, 70, 28, 32, z + 10, size)
		Art.Target(a, 50, 20, 36, z + 20, size)
	else
		Art.Bill(a, 26, 34, 34, 18, z, -38, st * 0.8)
		Art.Bill(a, 74, 32, 34, 18, z + 4, 34, st * 0.8)
		Art.Bill(a, 42, 22, 34, 18, z + 8, -12, st * 0.8)
		Art.Bill(a, 60, 21, 34, 18, z + 12, 14, st * 0.8)
		Art.Coin(a, 50, 33, 16, z + 16, size)
		Art.Coin(a, 34, 36, 13, z + 18, size)
		Art.Coin(a, 67, 37, 13, z + 18, size)
	end
	local zb = z + 30
	-- body
	box(a, 50, 70, 86, 44, zb, { Top = hex("b8642c"), Bottom = hex("6e3412"), R = 0.12, Stroke = st, Name = "Body" })
	for _, y in ipairs({ 66, 78 }) do
		box(a, 50, y, 80, 1.6, zb + 1, { Color = hex("4a2008"), T = 0.45, Name = "Plank" })
	end
	-- lid rim
	box(a, 50, 49, 92, 16, zb + 2, { Top = hex("d27c3c"), Bottom = hex("8a4418"), R = 0.3, Stroke = st, Name = "Lid" })
	box(a, 50, 45, 80, 3, zb + 3, { Color = WHITE, T = 0.55, R = 0.5, Name = "LidShine" })
	-- gold trims
	for _, x in ipairs({ 17, 83 }) do
		box(a, x, 70, 9, 44, zb + 4, { Top = hex("ffe46b"), Bottom = hex("d48a10"), Stroke = st * 0.8, Name = "Trim" })
		box(a, x, 49, 9, 16, zb + 4, { Top = hex("ffe46b"), Bottom = hex("d48a10"), Stroke = st * 0.8, Name = "TrimLid" })
		box(a, x, 63, 3, 3, zb + 5, { Color = hex("8a5200"), R = 0.5, Name = "Rivet" })
		box(a, x, 80, 3, 3, zb + 5, { Color = hex("8a5200"), R = 0.5, Name = "Rivet" })
	end
	box(a, 50, 91, 86, 4, zb + 4, { Top = hex("ffe46b"), Bottom = hex("d48a10"), Stroke = st * 0.7, R = 0.4, Name = "TrimBase" })
	-- lock
	box(a, 50, 60, 16, 20, zb + 6, { Top = hex("fff07a"), Bottom = hex("e09a10"), R = 0.25, Stroke = st * 0.9, Name = "Lock" })
	box(a, 50, 58, 5, 5, zb + 7, { Color = INK, R = 0.5, Name = "Keyhole" })
	box(a, 50, 62.5, 2.4, 6, zb + 7, { Color = INK, Name = "KeySlot" })
	box(a, 46, 55, 3, 6, zb + 7, { Color = WHITE, T = 0.35, R = 0.5, Name = "LockShine" })
	-- spill over the front
	if loot == "range" then
		Art.Target(a, 80, 52, 20, zb + 10, size)
	else
		Art.Bill(a, 77, 54, 28, 15, zb + 10, 24, st * 0.8)
		Art.Coin(a, 25, 55, 12, zb + 14, size)
	end
end

-- voxel die by Config.Dice type, pips coloured per tier. Returns the rotated holder.
local DIE = {
	[1] = { face = { "ffffff", "d9dee6" }, side = "9aa3b0", pip = { "1a1a22" } },
	[2] = { face = { "ffe680", "f2a814" }, side = "b86a00", pip = { "6a3a00" } },
	[3] = { face = { "ffffff", "e6dcff" }, side = "b07ad8", pip = { "ff4f6b", "ffa43a", "ffd83a", "4fd65a", "3aa8ff", "a65cff" } },
	[4] = { face = { "9a5cff", "3a1288" }, side = "220a4e", pip = { "f0e0ff" }, glow = "c59bff" },
	[5] = { face = { "7ff7d8", "14a088" }, side = "0b5e50", pip = { "08302a" }, scan = true },
}
Art.DieSkin = DIE
function Art.Die(parent: Instance, t: number, size: number, pos: UDim2, anchor: Vector2?, z: number, rot: number?, value: number?): Frame
	local skin = DIE[t] or DIE[1]
	local h = Art.Canvas(parent, size, pos, anchor or Vector2.new(0.5, 0.5), z, "Die")
	h.Rotation = rot or 0
	local st = math.max(2, size * 0.04)
	local d = 12
	box(h, 50 + d / 2, 50 + d / 2, 86, 86, z, { Color = hex(skin.side), R = 0.2, Stroke = st, Name = "Side" })
	local face = box(h, 50 - d / 2, 50 - d / 2, 86, 86, z + 1, { Top = hex(skin.face[1]), Bottom = hex(skin.face[2]), R = 0.2, Stroke = st, Name = "Face" })
	if t == 3 then
		local g = face:FindFirstChildOfClass("UIGradient")
		if g then
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, hex("ffffff")),
				ColorSequenceKeypoint.new(0.55, hex("f3ecff")),
				ColorSequenceKeypoint.new(1, hex("d9c8ff")),
			})
		end
		-- rainbow rim
		local rim = New("Frame", { Name = "Rim", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.88, 0.88), ZIndex = z + 2, Parent = face })
		New("UICorner", { CornerRadius = UDim.new(0.18, 0), Parent = rim })
		local rs = Theme.Stroke(rim, math.max(1.5, size * 0.035), WHITE, true)
		New("UIGradient", { Color = Theme.RainbowSeq(), Rotation = 45, Parent = rs })
	end
	if skin.scan then
		for i = 1, 3 do
			New("Frame", { Name = "Scan", BackgroundColor3 = hex("e6fff8"), BackgroundTransparency = 0.55, BorderSizePixel = 0,
				Position = UDim2.fromScale(0.08, 0.16 + i * 0.2), Size = UDim2.new(0.84, 0, 0, math.max(1, size * 0.03)), ZIndex = z + 2, Parent = face })
		end
		New("Frame", { Name = "Glitch", BackgroundColor3 = hex("ff4fd8"), BackgroundTransparency = 0.35, BorderSizePixel = 0,
			Position = UDim2.fromScale(0.62, 0.08), Size = UDim2.fromScale(0.3, 0.07), ZIndex = z + 2, Parent = face })
		New("Frame", { Name = "Glitch2", BackgroundColor3 = hex("4ff0ff"), BackgroundTransparency = 0.3, BorderSizePixel = 0,
			Position = UDim2.fromScale(0.04, 0.82), Size = UDim2.fromScale(0.26, 0.06), ZIndex = z + 2, Parent = face })
	end
	-- gloss corner
	New("Frame", { Name = "Gloss", BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, BorderSizePixel = 0, Position = UDim2.fromScale(0.1, 0.08),
		Size = UDim2.fromScale(0.22, 0.1), ZIndex = z + 2, Parent = face }):SetAttribute("g", true)
	local v = math.clamp(math.floor(value or 6), 1, 6)
	local ps = 0.19
	for i, pp in ipairs(Kit.PipPos[v]) do
		local col = hex(skin.pip[((i - 1) % #skin.pip) + 1])
		if skin.glow then
			local gl = New("Frame", { Name = "PipGlow", BackgroundColor3 = hex(skin.glow), BackgroundTransparency = 0.6, BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(pp[1], pp[2]), Size = UDim2.fromScale(ps * 1.5, ps * 1.5), ZIndex = z + 2, Parent = face })
			New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = gl })
		end
		local p = New("Frame", { Name = "Pip", BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(pp[1], pp[2]), Size = UDim2.fromScale(ps, ps), ZIndex = z + 3, Parent = face })
		New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = p })
		if t == 3 then Theme.Stroke(p, math.max(1, size * 0.02), INK, true) end
	end
	return h
end

-- eggs, the 2D twin of Shared/EggModels: "Scaled" (Monster Egg: green + orange dragon scales, horns, a glowing crack
-- with eyes, claws), "Rainbow" (pearl shell, rainbow ribbons, gold crown, stars)
local function eggHalf(y: number): number
	local u = if y < 60 then (60 - y) / 57 else (y - 60) / 37
	return 37 * math.sqrt(math.max(0, 1 - u * u)) * (if y < 60 then 1 - 0.1 * u else 1)
end
function Art.Egg(parent: Instance, size: number, pos: UDim2, anchor: Vector2?, z: number, kind: string): Frame
	local a = Art.Canvas(parent, size, pos, anchor or Vector2.new(0.5, 0.5), z, "Egg")
	local rainbow = string.lower(kind) == "rainbow"
	local ink = math.max(2, size * 0.03)
	local thin = math.max(1, size * 0.012)
	local shell = { { 50, 42, 60, 78, 0.5 }, { 50, 60, 74, 74, 0.5 } }
	if rainbow then
		blob(a, size, shell, z, { Top = hex("ffffff"), Bottom = hex("dccdf5"), Ink = ink })
		-- ribbons round the shell
		for i, y in ipairs({ 42, 61, 80 }) do
			local w = eggHalf(y + (if i == 3 then 3 else 0)) * 2 - 4
			local f = box(a, 50, y, w, 12, z + 2, { Seq = Theme.RainbowSeq(), GradRot = 0, R = 0.5, Rot = -9, Stroke = thin, Name = "Ribbon" })
			box(f, 50, 26, 90, 18, z + 3, { Color = WHITE, T = 0.6, R = 0.5, Name = "Gloss" })
		end
		-- crown
		for i = 0, 2 do
			box(a, 33 + i * 17, 17 - (if i == 1 then 3 else 0), 9, 16, z + 4, { Top = hex("fff07a"), Bottom = hex("f0a010"), R = 0.25, Stroke = thin * 1.6, Name = "Prong" })
		end
		box(a, 50, 25, 54, 10, z + 5, { Top = hex("ffe46b"), Bottom = hex("e09410"), R = 0.4, Stroke = thin * 1.6, Name = "CrownBand" })
		for i, c in ipairs({ "ff4d6d", "4fd0ff", "7dff7a" }) do
			box(a, 16 + i * 17, 17 - (if i == 2 then 4 else 0), 6, 6, z + 6, { Color = hex(c), R = 0.2, Rot = 45, Stroke = thin, Name = "Gem" })
		end
		for _, p in ipairs({ { 9, 34, 17, "ffe46b" }, { 93, 48, 14, "8fe8ff" }, { 12, 76, 12, "ffa6e8" }, { 88, 88, 13, "fff6c0" } }) do
			Art.Sparkle(a, size * p[3] / 100, UDim2.fromScale(p[1] / 100, p[2] / 100), z + 7, hex(p[4]), 10)
		end
		box(a, 30, 46, 7, 15, z + 6, { Color = WHITE, T = 0.35, R = 0.5, Rot = 18, Name = "Shine" })
		return a
	end
	-- horns behind the shell
	for _, sx in ipairs({ -1, 1 }) do
		box(a, 50 + sx * 21, 13, 12, 20, z, { Top = hex("fff4d6"), Bottom = hex("d9c08a"), R = 0.35, Rot = sx * 28, Stroke = ink * 0.9, Name = "Horn" })
		box(a, 50 + sx * 25, 3, 8, 14, z, { Top = hex("ffc25a"), Bottom = hex("ff8420"), R = 0.4, Rot = sx * 8, Stroke = ink * 0.9, Name = "HornTip" })
	end
	blob(a, size, shell, z + 1, { Top = hex("2fae55"), Bottom = hex("0f5a2c"), Ink = ink })
	-- scales
	for row = 0, 6 do
		local y = 18 + row * 11.5
		local n = math.max(1, math.floor((eggHalf(y) * 2 - 6) / 13.5))
		for i = 0, n - 1 do
			local x = 50 + (i - (n - 1) / 2) * 13.5
			local orange = (i * 3 + row * 2) % 7 == 0
			local light = (i + row) % 2 == 0
			box(a, x, y, 11.5, 11.5, z + 3, { Top = if orange then hex("ffc25a") elseif light then hex("b4f56a") else hex("4fd873"),
				Bottom = if orange then hex("f0701a") elseif light then hex("5cb832") else hex("1c8f45"), R = 0.16, Rot = 45, Stroke = thin, Name = "Scale" })
		end
	end
	-- glowing crack + eyes
	local glow = hex("caff7a")
	for _, c in ipairs({ { 24, 52, 15, 35 }, { 33, 53, 13, -40 }, { 68, 52, 13, 40 }, { 77, 51, 14, -38 }, { 53, 36, 14, 65 }, { 50, 27, 11, 125 }, { 47, 66, 13, 70 }, { 51, 77, 12, 120 } }) do
		box(a, c[1], c[2], c[3], 4.5, z + 5, { Color = glow, R = 0.4, Rot = c[4], Stroke = thin * 1.3, StrokeColor = hex("2f9a2a"), Name = "Crack" })
	end
	box(a, 50, 51, 34, 18, z + 6, { Color = hex("0b1a10"), R = 0.4, Stroke = thin * 1.6, StrokeColor = hex("6dff4a"), Name = "Hole" })
	for _, sx in ipairs({ -1, 1 }) do
		box(a, 50 + sx * 7.5, 51, 9, 11, z + 7, { Color = hex("f7ff5e"), R = 0.4, Name = "Eye" })
		box(a, 50 + sx * 6.8, 51, 3, 8.5, z + 8, { Color = hex("101010"), R = 0.5, Name = "Pupil" })
	end
	-- claws of the nest
	for _, sx in ipairs({ -1, 0, 1 }) do
		box(a, 50 + sx * 27, 90 + (if sx == 0 then 5 else 0), 9, 18, z + 9, { Top = hex("fff4d6"), Bottom = hex("3a3845"), R = 0.5, Rot = -sx * 24, Stroke = thin * 1.8, Name = "Claw" })
	end
	box(a, 33, 25, 5, 12, z + 6, { Color = WHITE, T = 0.45, R = 0.5, Rot = 28, Name = "Shine" })
	return a
end

-- "x2" badge for passes
function Art.X2(a: Instance, cx: number, cy: number, s: number, z: number, size: number)
	local b = box(a, cx, cy, s, s * 0.7, z, { Top = hex("fff07a"), Bottom = hex("f59a12"), R = 0.3, Rot = -10, Stroke = inkPx(size), Name = "X2" })
	Theme.Text({ Name = "T", Text = "x2", Size = UDim2.fromScale(0.86, 0.9), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		Max = 100, Stroke = math.max(1.5, size * 0.025), ZIndex = z + 1, Parent = b })
end

-- sparkle star (4-point) from two rotated thin diamonds
function Art.Sparkle(parent: Instance, s: number, pos: UDim2, z: number, col: Color3?, rot: number?): Frame
	local a = Art.Canvas(parent, s, pos, Vector2.new(0.5, 0.5), z, "Sparkle")
	a.Rotation = rot or 0
	box(a, 50, 50, 22, 100, z, { Color = col or WHITE, R = 0.5, Name = "V" })
	box(a, 50, 50, 100, 22, z, { Color = col or WHITE, R = 0.5, Name = "H" })
	box(a, 50, 50, 34, 34, z, { Color = col or WHITE, R = 0.2, Rot = 45, Name = "C" })
	return a
end

----------------------------------------------------------------------------
-- product icon by section + tier (in a square canvas)
----------------------------------------------------------------------------
function Art.ProductIcon(parent: Instance, kind: string, tier: number, size: number, pos: UDim2, z: number): Frame
	local a = Art.Canvas(parent, size, pos, Vector2.new(0.5, 0.5), z, "Icon")
	if kind == "Money" then
		if tier <= 1 then
			Art.BillStack(a, 50, 46, 76, 5, z, size)
		elseif tier == 2 then
			Art.BillStack(a, 30, 34, 54, 4, z, size)
			Art.BillStack(a, 70, 30, 54, 4, z + 12, size)
			Art.BillStack(a, 50, 56, 60, 4, z + 24, size)
		elseif tier == 3 then
			Art.MoneyBag(a, size, z)
		else
			Art.Chest(a, size, z, "money")
		end
	elseif kind == "Range" then
		if tier <= 1 then
			Art.Target(a, 50, 52, 74, z, size)
		elseif tier == 2 then
			Art.Target(a, 30, 62, 50, z, size)
			Art.Target(a, 70, 62, 50, z + 10, size)
			Art.Target(a, 50, 34, 54, z + 20, size)
		else
			Art.Chest(a, size, z, "range")
		end
	elseif kind == "Lucky" then
		if tier <= 1 then
			Art.Clover(a, 50, 50, 84, z, size, 0)
		elseif tier == 2 then
			Art.Clover(a, 25, 62, 48, z, size, -20)
			Art.Clover(a, 75, 62, 48, z + 8, size, 20)
			Art.Clover(a, 50, 38, 58, z + 16, size, 0)
		else
			-- golden pot of clovers
			Art.Clover(a, 30, 36, 50, z, size, -20)
			Art.Clover(a, 70, 36, 50, z + 8, size, 20)
			Art.Clover(a, 50, 28, 56, z + 16, size, 0)
			blob(a, size, { { 50, 72, 78, 50, 0.45 }, { 50, 50, 88, 14, 0.5 } }, z + 24, { Top = hex("ffe46b"), Bottom = hex("c98410") })
			box(a, 50, 49, 76, 4, z + 27, { Color = WHITE, T = 0.45, R = 0.5, Name = "RimShine" })
			box(a, 28, 70, 7, 18, z + 27, { Color = WHITE, T = 0.45, R = 0.5, Rot = 15, Name = "PotShine" })
			Art.Coin(a, 18, 90, 14, z + 28, size)
			Art.Coin(a, 82, 90, 12, z + 28, size)
		end
	end
	return a
end

----------------------------------------------------------------------------
-- widgets (v19): bodies, buttons and pills come from UI/Gloss, this part only puts shop shapes together.
-- finishes: CANDY = buy / equip buttons, ribbons; CARD = item cards; WELL = locked, owned, equipped, section names
----------------------------------------------------------------------------
-- one colour from what the callers pass: a palette name / Color3 / palette, or the old { top, bottom } pair
local function hueOf(c: any): any
	if type(c) == "table" and not c.hi then
		return Gloss.Palette(Gloss.Lift(c[1]):Lerp(Gloss.Lift(c[2] or c[1]), 0.4))
	end
	return Gloss.Palette(c)
end
Art.HueOf = hueOf

-- the matte version of a card colour (can't be bought now): same hue, dusty but not grey. For CardShell { Locked = true }
function Art.Dusty(c: Color3): any
	local h, s = c:ToHSV()
	return Gloss.Palette(Color3.fromHSV(h, math.clamp(s * 0.78, 0, 0.62), 0.7))
end

-- height in px of a frame of `size` inside `parent` (nil when it hangs on an automatic size)
local function pxHeight(parent: Instance?, size: UDim2): number?
	if size.Y.Scale == 0 then return size.Y.Offset end
	if parent and parent:IsA("GuiObject") and (parent :: any).Size.Y.Scale == 0 then
		local h = (parent :: any).Size.Y.Offset * size.Y.Scale + size.Y.Offset
		if h > 0 then return h end
	end
	return nil
end

-- card shell: shadow, lip and outline in the card's own hue, one light line, a calm sunburst. Returns (body, holder, scale, palette)
-- o: Color (Gloss colour) | Top + Bottom | Seq + GradRot (Color still gives lip and outline), Locked (matte and sunken: no lip,
--    light, burst or shadow), Selected (white outline), Radius, Stroke, StrokeColor, Rays (false), RayAlpha, RayCY, Phase, Anim,
--    Hover (bool), Name, Order, Lip (px)
function Art.CardShell(parent: Instance, size: UDim2, pos: UDim2?, z: number, o: { [string]: any }): (Frame, Frame, UIScale, any)
	local p = if o.Color ~= nil then Gloss.Palette(o.Color) else hueOf({ o.Top or hex("4a4f5c"), o.Bottom or hex("2c2f37") })
	local r = o.Radius or 16
	local radius = UDim.new(0, r)
	local lip = if o.Locked then 0 else o.Lip or 6
	local h = pxHeight(parent, size)
	if h and h < 90 then lip = math.min(lip, 4) end
	local holder = New("Frame", { Name = o.Name or "Card", BackgroundTransparency = 1, Size = size, Position = pos or UDim2.new(),
		AnchorPoint = o.Anchor or Vector2.zero, LayoutOrder = o.Order or 0, ZIndex = z, Parent = parent })
	local sc = New("UIScale", { Parent = holder })
	local base = New("Frame", { Name = "Lip", BackgroundColor3 = p.lip, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = holder })
	New("UICorner", { CornerRadius = radius, Parent = base })
	local line = Theme.Stroke(base, if o.Selected then 4.5 else (o.Stroke or 3), if o.Selected then WHITE else (o.StrokeColor or p.ink), true)
	;(line :: any).BorderStrokePosition = Enum.BorderStrokePosition.Outer
	if not o.Locked and Gloss.Tier() == "FULL" then
		New("UIShadow", { BlurRadius = UDim.new(0, 8), Offset = UDim2.fromOffset(0, 7), Transparency = 0.62, Color = hex("070a2a"), ZIndex = -1, Parent = base })
	end
	local body = New("Frame", { Name = "Body", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, -lip), ZIndex = z + 1, Parent = holder })
	New("UICorner", { CornerRadius = radius, Parent = body })
	local g = New("UIGradient", { Rotation = o.GradRot or 90, Parent = body })
	if o.Seq then
		g.Color = o.Seq
	elseif o.Locked then
		g.Color = ColorSequence.new(p.low, p.mid)
	else
		g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, p.hi:Lerp(p.mid, 0.45)), ColorSequenceKeypoint.new(0.4, p.mid), ColorSequenceKeypoint.new(1, p.low) })
	end
	if o.Locked then
		-- shade under the upper edge = lies deeper than the window
		local sh = New("Frame", { Name = "Shade", BackgroundColor3 = p.ink, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 26), ZIndex = z + 1, Parent = body })
		New("UICorner", { CornerRadius = radius, Parent = sh })
		New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.45, 1), Parent = sh })
	else
		if o.Rays ~= false then
			Art.Rays(body, z + 1, o.Anim, { Alpha = o.RayAlpha or 0.72, CX = o.RayCX, CY = o.RayCY or 0.4, Phase = o.Phase or 0, GlowAlpha = o.GlowAlpha, GlowColor = p.hi:Lerp(WHITE, 0.15), Color = p.hi:Lerp(WHITE, 0.35),
				GlowSize = o.GlowSize, Inset = math.ceil(r * 0.32) })
		end
		Gloss.Rim(body, 2.5)
	end
	if o.Hover ~= false then Art.Hoverable(body, sc) end
	return body, holder, sc, p
end

-- [hex] 64 in the middle of `parent` (price of a button). Returns the amount label
function Art.PriceRow(parent: Instance, text: string, ts: number, z: number, pal: any, robux: boolean): TextLabel
	local row = New("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = parent })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	if robux then Art.Robux(row, math.floor(ts * 1.1), z + 1, pal.low, nil, nil, 1, pal.ink) end
	local l = Theme.Text({ Name = "Amount", Text = text, Size = UDim2.fromOffset(0, ts + 6), Max = ts, Stroke = math.clamp(ts * 0.11, 2, 3.5), StrokeColor = pal.ink,
		ZIndex = z + 1, LayoutOrder = 2, Parent = row })
	l.TextScaled = false
	l.TextSize = ts
	l.AutomaticSize = Enum.AutomaticSize.X
	return l
end

-- candy button with a Robux price or a word. opts: Parent, Size, Position, AnchorPoint, ZIndex, Robux, Text (instead of a price),
-- Color (Gloss colour, default the one buy green) | Colors {top, bottom}, TextSize, OnClick, Name, LayoutOrder, Icon (false = no glyph),
-- Sound, Radius, S (Kit.Scale: gives phones a 44 px target)
function Art.PriceButton(opts: { [string]: any }): { Holder: Frame, Btn: TextButton }
	local color = if opts.Colors then hueOf(opts.Colors) else opts.Color or "green"
	local h = opts.Size.Y.Offset
	local b = Gloss.BubbleButton({ Name = opts.Name or "Price", Parent = opts.Parent, Size = opts.Size, Position = opts.Position, AnchorPoint = opts.AnchorPoint,
		LayoutOrder = opts.LayoutOrder, ZIndex = opts.ZIndex or 5, H = if h > 0 then h else 40, Color = color, Radius = opts.Radius, Sound = opts.Sound, OnClick = opts.OnClick })
	local label = Art.PriceRow(b.Content, opts.Text or tostring(opts.Robux or "?"), opts.TextSize or 20, (opts.ZIndex or 5) + 3, b.Pal, opts.Icon ~= false and opts.Text == nil)
	if opts.S then Gloss.Touch(b.Btn, nil, h, opts.S) end
	return { Holder = b.Holder, Btn = b.Btn, Label = label, Bubble = b } :: any
end

-- white tick with its own dark edge, centred at pos
function Art.Tick(parent: Instance, s: number, pos: UDim2, z: number, ink: Color3)
	local a = Art.Canvas(parent, s, pos, Vector2.new(0.5, 0.5), z, "Tick")
	for pass = 1, 2 do
		local g = if pass == 1 then 16 else 0
		box(a, 27, 62, 20 + g, 48 + g, z + pass - 1, { Color = if pass == 1 then ink else WHITE, R = 0.5, Rot = -45, Name = "T" })
		box(a, 62, 49, 20 + g, 84 + g, z + pass - 1, { Color = if pass == 1 then ink else WHITE, R = 0.5, Rot = 40, Name = "T" })
	end
end

-- round green badge with the tick (owned / equipped)
function Art.CheckBadge(parent: Instance, pos: UDim2, s: number, z: number, color: any?)
	local b = Gloss.Bubble({ Name = "Check", Parent = parent, Color = color or "green", Size = UDim2.fromOffset(s, s), Radius = UDim.new(0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = pos, ZIndex = z, Shadow = false, Glint = false, Lip = 3 })
	Art.Tick(b.Content, s * 0.6, UDim2.fromScale(0.5, 0.5), z + 4, b.Pal.ink)
end

-- the opposite of a button: sunken and matte (OWNED, EQUIPPED, MAX, too expensive). With OnClick or Select it still takes a
-- tap / the gamepad cursor. opts: like PriceButton + Tick (bool), Select (bool)
function Art.StateWell(opts: { [string]: any }): any
	local z = opts.ZIndex or 5
	local h = opts.Size.Y.Offset
	local w = Gloss.Well({ Name = opts.Name or "State", Parent = opts.Parent, Size = opts.Size, Position = opts.Position, AnchorPoint = opts.AnchorPoint, ZIndex = z,
		Color = opts.Color, H = h, Radius = math.floor(h * 0.36) })
	local pal = Gloss.Palette(opts.Color or "indigo")
	local ts = opts.TextSize or 20
	local row = New("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = w.Holder })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	if opts.Tick then
		local slot = New("Frame", { Name = "TickSlot", BackgroundTransparency = 1, Size = UDim2.fromOffset(ts * 0.9, ts), LayoutOrder = 1, ZIndex = z + 1, Parent = row })
		Art.Tick(slot, ts * 0.9, UDim2.fromScale(0.5, 0.5), z + 1, pal.ink)
	end
	local l = Theme.Text({ Name = "Label", Text = opts.Text, Size = UDim2.fromOffset(0, ts + 6), Max = ts, Stroke = 2.5, StrokeColor = pal.ink, Color = opts.TextColor, ZIndex = z + 2,
		LayoutOrder = 2, Parent = row })
	l.TextScaled = false
	l.TextSize = ts
	l.AutomaticSize = Enum.AutomaticSize.X
	if opts.OnClick or opts.Select then
		local hit = New("TextButton", { Name = "Btn", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 5, Parent = w.Holder })
		if opts.S then Gloss.Touch(hit, nil, h, opts.S) end
		if opts.OnClick then
			hit.Activated:Connect(function()
				Theme.Sound("click")
				task.spawn(opts.OnClick)
			end)
		end
	end
	return w
end

local function rainbowPair(): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, hex("ff4f8a")),
		ColorSequenceKeypoint.new(0.3, hex("ff9a2e")),
		ColorSequenceKeypoint.new(0.62, hex("c04dff")),
		ColorSequenceKeypoint.new(1, hex("3f7bff")),
	})
end

-- colours of a value tag: "Good" blue, "Most" / "Best" / "New" rainbow, others gold. Returns palette, rainbow sequence?
local function tagHue(text: string): (any, ColorSequence?)
	local t = string.lower(text)
	if string.find(t, "most") or string.find(t, "best") or string.find(t, "new") then return Gloss.Palettes.purple, rainbowPair() end
	return if string.find(t, "good") then Gloss.Palettes.blue else Gloss.Palettes.gold, nil
end

local function tagBody(parent: Instance, name: string, text: string, size: UDim2, pos: UDim2, radius: UDim, z: number): (Frame, any)
	local pal, seq = tagHue(text)
	local f = New("Frame", { Name = name, BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = size, ZIndex = z, Parent = parent })
	New("UICorner", { CornerRadius = radius, Parent = f })
	Theme.Stroke(f, 2.5, pal.ink, true)
	New("UIGradient", { Rotation = if seq then 0 else 90, Color = seq or Gloss.BodySeq(pal), Parent = f })
	Gloss.Rim(f, 1.5)
	Theme.Text({ Name = "Label", Text = text, Size = UDim2.new(1, -10, 1, -2), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		Max = math.floor(size.Y.Offset * 0.7), Stroke = 2.5, StrokeColor = pal.ink, ZIndex = z + 2, Parent = f })
	return f, pal
end

-- value tag as a pill, centred at pos
function Art.Ribbon(parent: Instance, text: string, pos: UDim2, w: number, h: number, z: number, anim: Animator?): Frame
	local f = tagBody(parent, "ValueTag", text, UDim2.fromOffset(w, h), pos, UDim.new(0.5, 0), z)
	if anim and Gloss.Tier() == "FULL" then
		Art.Shine(f, UDim.new(0.5, 0), z + 1, anim, { Alpha = 0.5, Period = 4.5, Sweep = 0.8, Phase = 0.3 })
	end
	return f
end

-- value tag as a cloth band wrapped round a card: wider than the card, its ends fold away behind it.
-- `holder` = the card's holder (cards are drawn from ZIndex z0 up), y = middle of the band
function Art.Strap(holder: Instance, text: string, y: number, h: number, z0: number, z: number): Frame
	local f, pal = tagBody(holder, "ValueTag", text, UDim2.new(1, 8, 0, h), UDim2.new(0.5, 0, 0, y), UDim.new(0, 5), z)
	for _, sx in ipairs({ -1, 1 }) do
		local fold = New("Frame", { Name = "Fold", BackgroundColor3 = pal.lip, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5 + sx * 0.5, sx * -2, 0, y + 6),
			Size = UDim2.fromOffset(12, h), ZIndex = z0 - 1, Parent = holder })
		New("UICorner", { CornerRadius = UDim.new(0, 4), Parent = fold })
		Theme.Stroke(fold, 2.5, pal.ink, true)
	end
	return f
end

-- small pill ("LIMITED", "OWNED", "40%")
function Art.Chip(parent: Instance, text: string, size: UDim2, pos: UDim2, z: number, o: { [string]: any }?): (Frame, TextLabel)
	local op = o or {}
	local pal = if op.Hue then Gloss.Palette(op.Hue) elseif op.Top then hueOf({ op.Top, op.Bottom }) else Gloss.Palettes.indigo
	local f = New("Frame", { Name = op.Name or "Chip", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = size, Position = pos, AnchorPoint = op.Anchor or Vector2.zero,
		ZIndex = z, Parent = parent })
	New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
	Theme.Stroke(f, op.Stroke or 2, pal.ink, true)
	New("UIGradient", { Rotation = 90, Color = ColorSequence.new(pal.mid, pal.low), Parent = f })
	local l = Theme.Text({ Name = "Label", Text = text, Size = UDim2.new(1, -8, 1, -2), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		Max = op.Max or 14, Stroke = 2, StrokeColor = pal.ink, Color = op.Color, ZIndex = z + 1, Parent = f })
	return f, l
end

-- section name: a sunken plate in the section's hue between two lines (matte on purpose, so it is not taken for a button) with
-- the section's picture on a bubble. pal = Gloss colour or { top, bottom }; iconFn(canvas, size, z) draws the picture.
-- Returns holder (Name "Section", label Name "Label"). o: Rainbow, Max (text size)
function Art.Section(parent: Instance, title: string, pal: any, order: number, z: number, iconFn: ((Frame, number, number) -> ())?, o: { [string]: any }?): Frame
	local op = o or {}
	local H = 46
	local p = hueOf(pal)
	local holder = New("Frame", { Name = "Section", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, H), LayoutOrder = order, ZIndex = z, Parent = parent })
	holder:SetAttribute("Title", title)
	local w = math.clamp(#title * 13 + 100, 190, 340)
	for _, side in ipairs({ -1, 1 }) do
		local rule = New("Frame", { Name = "Rule", BackgroundColor3 = p.hi, BorderSizePixel = 0, AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0.5),
			Position = UDim2.new(0.5, side * (w / 2 + 8), 0.5, 1), Size = UDim2.new(0.5, -(w / 2 + 12), 0, 5), ZIndex = z, Parent = holder })
		New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = rule })
		New("UIGradient", { Rotation = 0, Transparency = NumberSequence.new(if side < 0 then 1 else 0.1, if side < 0 then 0.1 else 1), Parent = rule })
	end
	local well = Gloss.Well({ Name = "Pill", Parent = holder, Color = p, Size = UDim2.fromOffset(w, 36), Radius = UDim.new(0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), ZIndex = z + 1 })
	local rib = well.Holder
	if op.Rainbow then
		local g = rib:FindFirstChildOfClass("UIGradient")
		if g then
			g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("b0204e")), ColorSequenceKeypoint.new(0.3, hex("b85a10")), ColorSequenceKeypoint.new(0.55, hex("1f8a3c")),
				ColorSequenceKeypoint.new(0.78, hex("1c62b8")), ColorSequenceKeypoint.new(1, hex("6a2cc0")) })
			g.Rotation = 0
		end
	end
	local hasIcon = iconFn ~= nil
	Theme.Text({ Name = "Label", Text = title, Size = UDim2.new(1, if hasIcon then -64 else -24, 1, -4), Position = UDim2.new(0.5, if hasIcon then 15 else 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5), Max = op.Max or 23, Stroke = 3, StrokeColor = p.ink, ZIndex = z + 3, Parent = rib })
	if hasIcon then
		local badge = Gloss.Bubble({ Name = "Badge", Parent = rib, Color = "white", Size = UDim2.fromOffset(50, 50), Radius = 17, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 10, 0.5, 0), ZIndex = z + 4, Shadow = false, Glint = false })
		badge.Holder.Rotation = -8
		local cv = Art.Canvas(badge.Content, 42, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), z + 8, "Icon")
		;(iconFn :: any)(cv, 42, z + 8)
	end
	return holder
end

----------------------------------------------------------------------------
-- the shop window's own title icon (idempotent; the window comes from PanelKit.Window)
----------------------------------------------------------------------------
-- make(content, z) draws another picture than the shopping bag
function Art.PolishHeader(win: any, make: ((Frame, number) -> ())?)
	local header = win and win.Header
	if not header or header:FindFirstChild("ShopPolish") then return end
	New("Folder", { Name = "ShopPolish", Parent = header })
	local z = header.ZIndex
	local d = 66
	local b = Gloss.Bubble({ Name = "TitleIcon", Parent = header, Color = "white", Size = UDim2.fromOffset(d, d), Radius = math.floor(d * 0.32), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(d * 0.42, Kit.HEADER_H * 0.42), ZIndex = z + 2 })
	b.Holder.Rotation = -8
	local title = win.Title
	if title then title.Position = UDim2.fromOffset(72, title.Position.Y.Offset) end
	if make then
		make(b.Content, z + 6)
		return
	end
	local cv = Art.Canvas(b.Content, 48, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), z + 6, "BagArt")
	-- shopping bag: handle, bag, fold, robux tag
	local gold = Gloss.Palettes.gold
	local handle = box(cv, 50, 28, 40, 40, z + 6, { R = 0.5, T = 1, Name = "Handle" })
	Theme.Stroke(handle, 4, gold.ink, true)
	local bag = box(cv, 50, 62, 78, 64, z + 7, { Top = gold.hi, Bottom = gold.low, R = 0.2, Stroke = 2.5, StrokeColor = gold.ink, Name = "Bag" })
	Gloss.Rim(bag, 1.5)
	box(cv, 50, 38, 66, 5, z + 8, { Color = gold.lip, T = 0.45, R = 0.5, Name = "Fold" })
	Art.Robux(cv, 24, z + 9, gold.mid, UDim2.fromScale(0.5, 0.66), Vector2.new(0.5, 0.5), nil, gold.ink)
end

return Art
