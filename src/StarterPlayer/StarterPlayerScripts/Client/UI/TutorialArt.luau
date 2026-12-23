-- Snipe for Monsters :: the drawn hands and controls of the moving tutorial (Client/Tutorial.luau). Only GuiObjects, look of
-- UI/Gloss: a yellow brick-figure hand, key caps, a mouse, a thumb stick, gamepad buttons, the check mark stamp.
-- Every part is a table { Holder, ... }: Holder is placed by the caller in pixels, u = pixels per unit. Nothing takes input.
local Theme = require(script.Parent:WaitForChild("Theme"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))

local New = Theme.New
local M = {}

local MID = Vector2.new(0.5, 0.5)
local ROUND = UDim.new(0.5, 0)
local WHITE = Color3.new(1, 1, 1)
local INK = Gloss.Colors.Window.Outline
local function hex(h: string): Color3 return Color3.fromHex(h) end

function M.Quiet(o: Instance)
	for _, d in ipairs({ o, table.unpack(o:GetDescendants()) }) do
		if d:IsA("GuiObject") then
			d.Active = false
			pcall(function() (d :: any).Interactable = false end)
		end
	end
end

local function holder(parent: Instance, name: string, w: number, h: number, z: number, anchor: Vector2?): Frame
	return New("Frame", { Name = name, BackgroundTransparency = 1, AnchorPoint = anchor or MID, Size = UDim2.fromOffset(w, h), ZIndex = z, Visible = false, Parent = parent })
end

local function blob(parent: Instance, name: string, x: number, y: number, w: number, h: number, r: any, color: Color3, z: number, rot: number?): Frame
	local f = New("Frame", { Name = name, BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = MID, Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h),
		Rotation = rot or 0, ZIndex = z, Parent = parent })
	Theme.Corner(f, r)
	return f
end

----------------------------------------------------------------------------
-- the hand. Holder.Position = the finger tip. Pose(d): 0 = up in the air .. 1 = pressing
----------------------------------------------------------------------------
-- { x, y, w, h, corner, rotation } in a unit box, tip of the finger at (0.3, 0.06)
local HAND = {
	{ 0.30, 0.30, 0.17, 0.50, ROUND, 0 }, -- pointing finger
	{ 0.465, 0.485, 0.17, 0.24, ROUND, 0 },
	{ 0.62, 0.51, 0.17, 0.24, ROUND, 0 },
	{ 0.765, 0.555, 0.16, 0.24, ROUND, 0 },
	{ 0.165, 0.60, 0.17, 0.34, ROUND, -38 }, -- thumb
	{ 0.53, 0.665, 0.62, 0.36, UDim.new(0.34, 0), 0 }, -- palm
}
function M.Hand(parent: Instance, px: number, z: number): any
	local h = holder(parent, "Hand", px, px, z, Vector2.new(0.3, 0.06))
	local turn = New("Frame", { Name = "Turn", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = h })
	local grow = 0.075
	for _, p in ipairs(HAND) do blob(turn, "Ink", p[1], p[2], p[3] + grow, p[4] + grow, p[5], hex("5a2c02"), z, p[6]) end
	blob(turn, "CuffInk", 0.53, 0.90, 0.56 + grow, 0.17 + grow, UDim.new(0.3, 0), hex("0f2c78"), z + 1)
	blob(turn, "Cuff", 0.53, 0.90, 0.56, 0.17, UDim.new(0.3, 0), hex("30b4ff"), z + 2)
	for i, p in ipairs(HAND) do
		blob(turn, "Skin", p[1], p[2], p[3], p[4], p[5], if i == 6 then hex("ffd02e") else hex("ffd94a"), z + 2, p[6])
	end
	for _, x in ipairs({ 0.465, 0.62, 0.765 }) do blob(turn, "Fold", x, 0.60, 0.13, 0.03, ROUND, hex("d98f0c"), z + 3) end
	blob(turn, "Light", 0.27, 0.21, 0.05, 0.22, ROUND, hex("fff6c4"), z + 3)
	local ring = New("Frame", { Name = "Tap", BackgroundTransparency = 1, AnchorPoint = MID, Position = UDim2.fromScale(0.3, 0.06), Size = UDim2.fromOffset(10, 10), ZIndex = z - 1, Visible = false, Parent = h })
	Theme.Corner(ring, ROUND)
	local st = Theme.Stroke(ring, math.max(3, px * 0.06), WHITE, true)
	local self: any = { Holder = h, Px = px }
	-- turned by `deg` round the finger tip (0 = pointing up, 180 = down), moved away from it by (x, y)
	local function pose(deg: number, x: number, y: number)
		local a = math.rad(deg)
		local c, s = math.cos(a), math.sin(a)
		-- (Rotation turns a frame round its middle: put the tip back where it was)
		local tx, ty = -0.2 * c + 0.44 * s, -0.2 * s - 0.44 * c
		turn.Position = UDim2.fromOffset((-0.2 - tx) * px + x, (-0.44 - ty) * px + y)
		turn.Rotation = deg
	end
	-- t = seconds; one press every `period`. Returns true while the finger is down
	function self:Tap(t: number, period: number?, down: boolean?): boolean
		local u = (t % (period or 1.1)) / (period or 1.1)
		local d = if u < 0.45 then 0 elseif u < 0.55 then (u - 0.45) / 0.1 elseif u < 0.7 then 1 elseif u < 0.85 then 1 - (u - 0.7) / 0.15 else 0
		local away = (1 - d) * px * 0.3
		if down then pose(196 - 6 * d, -away * 0.4, -away) else pose(-14 + 6 * d, away * 0.55, away) end
		local a = (u - 0.55) / 0.35
		ring.Visible = a >= 0 and a <= 1
		if ring.Visible then
			local s = px * (0.25 + 0.85 * a)
			ring.Size = UDim2.fromOffset(s, s)
			st.Transparency = a * a
		end
		return d >= 1
	end
	-- finger down and staying down (dragging)
	function self:Down()
		pose(-14, 0, 0)
		ring.Visible = false
	end
	return self
end

----------------------------------------------------------------------------
-- key cap / round button of a gamepad. Press(on)
----------------------------------------------------------------------------
function M.Key(parent: Instance, name: string, text: string, px: number, z: number, round: boolean?, color: string?): any
	local w = if #text > 2 then px * 1.5 else px
	local h = holder(parent, name, w, px, z)
	local b = Gloss.Bubble({ Name = "Cap", Parent = h, Color = color or "white", Size = UDim2.fromScale(1, 1), H = px, Radius = if round then ROUND else math.floor(px * 0.24), Lip = math.floor(px * 0.14),
		Text = text, TextColor = if color then nil else Gloss.Palettes.white.ink, TextStroke = if color then nil else 0, Max = math.floor(px * 0.58), Glint = false, ZIndex = z })
	local self: any = { Holder = h, On = false }
	local lip = b.LipSize
	function self:Press(on: boolean)
		if on == self.On then return end
		self.On = on
		b:SetColor(if on then "gold" else (color or "white"))
		b.Face.Position = UDim2.fromOffset(0, if on then lip * 0.75 else 0)
		b.Content.Position = b.Face.Position
	end
	function self:SetText(t: string)
		b:SetText(t)
	end
	return self
end

----------------------------------------------------------------------------
-- mouse with a left button that goes down. Holder.Position = its middle. Press(on)
----------------------------------------------------------------------------
function M.Mouse(parent: Instance, px: number, z: number): any
	local h = holder(parent, "Mouse", px * 0.7, px, z)
	local ink = Gloss.Palettes.white.ink
	local body = Gloss.Bubble({ Name = "Body", Parent = h, Color = "white", Size = UDim2.fromScale(1, 1), H = px, Radius = math.floor(px * 0.34), Lip = math.floor(px * 0.07), Glint = false, ZIndex = z })
	local r = math.floor(px * 0.3)
	local left = New("Frame", { Name = "Left", BackgroundColor3 = hex("ff4f58"), BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 3, 0, 3), Size = UDim2.new(0.5, -4, 0.43, 0),
		ZIndex = z + 4, Parent = body.Content })
	local c = Instance.new("UICorner")
	c.TopLeftRadius, c.TopRightRadius, c.BottomRightRadius, c.BottomLeftRadius = UDim.new(0, r), UDim.new(0, 0), UDim.new(0, 0), UDim.new(0, 0)
	c.Parent = left
	local lw = math.max(2, px * 0.035)
	for _, l in ipairs({ { 0.5, 0.22, 0, 0.44, lw, 0 }, { 0.5, 0.45, 1, 0, 0, lw } }) do
		New("Frame", { Name = "Line", BackgroundColor3 = ink, BorderSizePixel = 0, AnchorPoint = MID, Position = UDim2.fromScale(l[1], l[2]), Size = UDim2.new(l[3], l[5], l[4], l[6]), ZIndex = z + 5, Parent = body.Content })
	end
	local wheel = blob(body.Content, "Wheel", 0.5, 0.24, 0.16, 0.2, ROUND, hex("5c6a92"), z + 6)
	Theme.Stroke(wheel, 2, ink, true)
	local self: any = { Holder = h }
	function self:Press(on: boolean)
		left.BackgroundTransparency = if on then 0 else 1
	end
	return self
end

----------------------------------------------------------------------------
-- thumb stick (touch: with the hand's thumb on it; gamepad: with its letter). Set(dir) = where it is pushed, 0..1 long
----------------------------------------------------------------------------
function M.Stick(parent: Instance, px: number, z: number, letter: string?): any
	local h = holder(parent, "Stick", px, px, z)
	local base = New("Frame", { Name = "Base", BackgroundColor3 = INK, BackgroundTransparency = 0.45, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = h })
	Theme.Corner(base, ROUND)
	Theme.Stroke(base, math.max(3, px * 0.035), WHITE, true)
	local knob = Gloss.Bubble({ Name = "Knob", Parent = h, Color = "white", Size = UDim2.fromOffset(px * 0.5, px * 0.5), H = px * 0.5, Radius = ROUND, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5),
		Glint = false, Text = letter or "", TextColor = Gloss.Palettes.white.ink, TextStroke = 0, Max = math.floor(px * 0.26), ZIndex = z + 2 })
	local self: any = { Holder = h, Px = px }
	function self:Set(d: Vector2)
		knob.Holder.Position = UDim2.new(0.5, d.X * px * 0.3, 0.5, d.Y * px * 0.3)
	end
	return self
end

----------------------------------------------------------------------------
-- small arrow head made of bars (which way to push). Rotation 0 = right
----------------------------------------------------------------------------
function M.Chevron(parent: Instance, px: number, z: number): Frame
	local h = holder(parent, "Chevron", px, px, z)
	for pass = 1, 2 do
		for i = -1, 1, 2 do
			blob(h, "Bar", 0.5, 0.5 + i * 0.2, 0.66 + (if pass == 1 then 0.2 else 0), 0.24 + (if pass == 1 then 0.2 else 0), ROUND, if pass == 1 then INK else hex("ffd62e"), z + pass - 1, i * -45)
		end
	end
	return h
end

----------------------------------------------------------------------------
-- a round line (closing in on a monster / round the crosshair). Set(cx, cy, r, alpha)
----------------------------------------------------------------------------
function M.Ring(parent: Instance, z: number, color: Color3, thick: number): any
	local dark = holder(parent, "RingInk", 10, 10, z)
	Theme.Corner(dark, ROUND)
	local s0 = Theme.Stroke(dark, thick * 2, INK, true)
	local h = holder(parent, "Ring", 10, 10, z + 1)
	Theme.Corner(h, ROUND)
	local s1 = Theme.Stroke(h, thick, color, true)
	local self: any = { Holder = h, Dark = dark }
	function self:Set(x: number, y: number, r: number, alpha: number)
		for _, f in ipairs({ h, dark }) do
			f.Visible = true
			f.Position = UDim2.fromOffset(x, y)
		end
		h.Size = UDim2.fromOffset(r * 2, r * 2)
		dark.Size = UDim2.fromOffset(r * 2 - thick, r * 2 - thick)
		s1.Transparency, s0.Transparency = alpha, alpha
	end
	function self:Hide()
		h.Visible, dark.Visible = false, false
	end
	return self
end

----------------------------------------------------------------------------
-- white check mark (two thick bars), as on the quest list
----------------------------------------------------------------------------
function M.Check(parent: Instance, size: number, z: number, ink: Color3): Frame
	local a = New("Frame", { Name = "Check", BackgroundTransparency = 1, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromOffset(size, size), ZIndex = z, Parent = parent })
	for pass = 1, 2 do
		local grow = if pass == 1 then 0.13 else 0
		for _, b in ipairs({ { 0.32, 0.62, 0.2, 0.44, -45 }, { 0.6, 0.48, 0.2, 0.78, 40 } }) do
			blob(a, "Bar", b[1], b[2], b[3] + grow, b[4] + grow, ROUND, if pass == 1 then ink else WHITE, z + pass - 1, b[5])
		end
	end
	return a
end

-- the stamp: comes down big, sits, goes. px = its size. Pose(t) -> false when it is over (0.8 s)
M.STAMP = 0.8
function M.Stamp(parent: Instance, px: number, z: number): any
	local h = holder(parent, "Stamp", px, px, z)
	h.Visible = true
	local b = Gloss.Bubble({ Name = "Disc", Parent = h, Color = "green", Size = UDim2.fromScale(1, 1), H = px, Radius = ROUND, Glint = false, ZIndex = z })
	M.Check(b.Content, px * 0.72, z + 6, Gloss.Palettes.green.ink)
	local ring = M.Ring(parent, z - 2, WHITE, math.max(4, px * 0.07))
	local scale = Theme.ScaleOf(h)
	local self: any = { Holder = h }
	function self:Pose(t: number, calm: boolean): boolean
		if t >= M.STAMP then return false end
		local down = 0.13
		local s = 1
		if calm then
			s = 1
		elseif t < down then
			local u = t / down
			s = 2.1 - 1.18 * u * u
		elseif t < 0.62 then
			local a = t - down
			s = 1 - 0.13 * math.exp(-a / 0.07) * math.cos(a * 38)
		else
			s = math.max(0.01, 1 - ((t - 0.62) / 0.18) ^ 2)
		end
		scale.Scale = s
		h.Rotation = -10
		if not calm and t >= down and t < down + 0.3 then
			local a = (t - down) / 0.3
			ring:Set(h.Position.X.Offset, h.Position.Y.Offset, px * (0.5 + 0.45 * a), a * a)
		else
			ring:Hide()
		end
		return true
	end
	function self:Destroy()
		h:Destroy()
		ring.Holder:Destroy()
		ring.Dark:Destroy()
	end
	return self
end

return M
