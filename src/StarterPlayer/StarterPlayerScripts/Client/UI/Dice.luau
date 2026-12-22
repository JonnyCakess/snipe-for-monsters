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
-- 2D fallback die (old chunky pixel die) — only used if UI/Dice3D cannot be loaded
----------------------------------------------------------------------------
local function makeDie2D(parent: Instance, diceType: number, size: number, anim: { any })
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

----------------------------------------------------------------------------
-- HD 3D dice: UI/Dice3D (rounded, bevelled cube with inset pips in a ViewportFrame) + 2D dressing
-- (drop shadow, glow ring, motion after-images, landing dust / tier bursts)
----------------------------------------------------------------------------
local Dice3D: any = nil
do
	local ok, mod = pcall(function()
		return require(script.Parent:WaitForChild("Dice3D") :: any)
	end)
	if ok and type(mod) == "table" then
		Dice3D = mod
	else
		warn("[UI] Dice3D unavailable, using 2D dice:", mod)
	end
end
Dice.Use3D = true -- tests / low-end toggle

local FLIGHT = 0.32 -- toss in (same length as v3)
local SETTLE = 0.22 -- bounce hop after the first impact (plays inside the existing gap before the next die)

-- accent per tier (glow ring, trails, sparks) — same family as Kit.DiceTint / ShopArt die skins
local GLOW = { hex("ffffff"), hex("ffd23a"), hex("ff8ad8"), hex("9b4dff"), hex("5ff0c0") }
local function tierGlow(t: number): Color3
	return GLOW[t] or Kit.DiceTint[t] or Color3.new(1, 1, 1)
end

local function circle(parent: Instance, color: Color3, tr: number, z: number, name: string?): Frame
	local f = New("Frame", { Name = name or "Circle", BackgroundColor3 = color, BackgroundTransparency = tr, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(0, 0), ZIndex = z, Parent = parent })
	Theme.Corner(f, UDim.new(1, 0))
	return f
end

-- 4-point twinkle star (two crossed rounded bars) centred at (sx, sy) scale coords of parent
local function star(parent: Instance, sx: number, sy: number, px: number, color: Color3, z: number): (Frame, UIScale)
	local f = New("Frame", { Name = "Twinkle", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(sx, sy),
		Size = UDim2.fromOffset(px, px), Rotation = 45, ZIndex = z, Parent = parent })
	for _, sz in ipairs({ { 0.2, 1 }, { 1, 0.2 } }) do
		local b = New("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(sz[1], sz[2]), ZIndex = z, Parent = f })
		Theme.Corner(b, UDim.new(1, 0))
	end
	local dot = circle(f, Color3.new(1, 1, 1), 0, z + 1)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromScale(0.3, 0.3)
	return f, Theme.ScaleOf(f)
end

-- "x5" pop label coloured by die type (big, punchy, dark stroke)
local function popLabel(layer: Instance, text: string, diceType: number, size: number, x: number, y: number): TextLabel
	local lbl = Theme.Text({ Name = "DieValue", Text = text, Size = UDim2.fromOffset(size * 1.5, size * 0.72), AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(x, y), Max = math.floor(size * 0.68), Stroke = 4.5, StrokeColor = hex("1a1020"), Color = Color3.new(1, 1, 1), ZIndex = 9,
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
	lbl.Rotation = math.random(-8, 8)
	Theme.Pop(lbl, 0.3, 1.9)
	Theme.Tween(lbl, 0.3, { Rotation = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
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

-- v13: colour grade beats / target rim (Client/Grade.luau). Optional and loaded on first use (Grade reads
-- ModeController lazily, so there is no require cycle); every call is a silent no-op without it.
local gradeMod: any = nil
local gradeTried = false
local function grade(fn: string, ...: any)
	if not gradeTried then
		gradeTried = true
		local ok, m = pcall(function()
			return require(script.Parent.Parent:WaitForChild("Grade", 5))
		end)
		if ok and type(m) == "table" then
			gradeMod = m
		end
	end
	if gradeMod and type(gradeMod[fn]) == "function" then
		pcall(gradeMod[fn], ...)
	end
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

	-- per-frame animators; one that returns true is finished and dropped (short-lived landing effects)
	local anim: { (number) -> any } = {}
	local t0 = os.clock()
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local i = 1
		while i <= #anim do
			local ok, done = pcall(anim[i], t)
			if ok and done == true then
				table.remove(anim, i)
			else
				i += 1
			end
		end
	end)
	-- short effect: step(u 0..1) every frame for `life` seconds, then destroy `objs` (+ onDone)
	local function fx(life: number, step: (number) -> (), objs: { Instance }, onDone: (() -> ())?)
		local s0 = os.clock()
		pcall(step, 0)
		table.insert(anim, function()
			local u = (os.clock() - s0) / life
			if u >= 1 or not layer.Parent then
				for _, o in ipairs(objs) do
					o:Destroy()
				end
				if onDone then pcall(onDone) end
				return true
			end
			step(u)
			return false
		end)
	end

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

		-- ground height under a die centre (contact shadow / dust line)
		local GROUND = 0.52
		local function easeBack(u: number): number
			u = math.clamp(u, 0, 1)
			local c1 = 1.70158
			return 1 + (c1 + 1) * (u - 1) ^ 3 + c1 * (u - 1) ^ 2
		end
		local function shadowAt(e, h: number, s: number)
			local k = math.clamp(1 - h / (H * 0.45), 0, 1) -- 1 = on the ground
			local w = e.size * (0.5 + 0.75 * k) * s
			e.shadow.Size = UDim2.fromOffset(w, w * 0.22)
			e.shadow.BackgroundTransparency = 1 - 0.6 * k * k
		end
		local function flyPos(e, u: number): (number, number, number)
			u = math.clamp(u, 0, 1)
			-- sideways drift + gravity (quad in) + coming toward the camera (scale)
			return e.x0 + (e.x - e.x0) * (1 - (1 - u) ^ 2), e.y0 + (e.y - e.y0) * u * u, 0.6 + 0.4 * u
		end

		local function stepDie(e, now: number): boolean
			if not e.die.Parent then return true end
			local d3 = e.d3
			if e.phase == "fly" then
				local u = (now - e.ft) / FLIGHT
				local x, y, s = flyPos(e, u)
				e.die.Position = UDim2.fromOffset(x, y)
				e.scale.Scale = s
				d3:Update(now, 1)
				-- after-images trail the spinning die
				local spin = d3:SpinSpeed(now)
				for k, g in ipairs(e.trail) do
					local uk = u - k * 0.1
					if uk > 0 then
						local gx, gy, gs = flyPos(e, uk)
						g.f.Visible = true
						g.f.Position = UDim2.fromOffset(gx, gy)
						g.s.Scale = gs * (1 - 0.07 * k)
						g.f.Rotation = e.rot2D * (1 - math.clamp(uk, 0, 1)) ^ 2
						g.f.BackgroundTransparency = math.clamp(0.3 + 0.16 * k + (1 - spin) * 0.3, 0, 1)
					else
						g.f.Visible = false
					end
				end
				shadowAt(e, e.y - y, s)
			elseif e.phase == "bounce" then
				local tb = now - e.lt
				local hop = 0
				if tb < SETTLE then
					local s = tb / SETTLE
					hop = 4 * s * (1 - s) * e.size * 0.17
				end
				-- squash on the first impact, a smaller one on the second touch-down
				local k1 = 0.2 * math.max(0, 1 - tb / 0.1) ^ 2
				local k2 = if tb >= SETTLE then 0.07 * math.max(0, 1 - (tb - SETTLE) / 0.08) ^ 2 else 0
				if tb >= SETTLE and not e.bounced then
					e.bounced = true
					Theme.Sound("dice_bounce", 0.95 + math.random() * 0.15)
				end
				e.die.Position = UDim2.fromOffset(e.x, e.y - hop)
				d3:Update(now, 1 - k1 - k2)
				shadowAt(e, hop, 1)
				-- trails fade out behind the landed die
				for k, g in ipairs(e.trail) do
					if g.f.Visible then
						local tr = g.f.BackgroundTransparency + 0.12
						g.f.BackgroundTransparency = tr
						g.f.Visible = tr < 1
					end
				end
				if tb >= SETTLE + 0.1 then
					e.phase = "rest"
					d3:Snap()
					e.die.Position = UDim2.fromOffset(e.x, e.y)
					shadowAt(e, 0, 1)
				end
			elseif e.phase == "rest" and e.t == 5 then
				-- glitch: a nervous one-frame jitter now and then
				if math.random() < 0.05 then
					e.die.Position = UDim2.fromOffset(e.x + math.random(-3, 3), e.y + math.random(-2, 2))
				else
					e.die.Position = UDim2.fromOffset(e.x, e.y)
				end
			end
			if e.phase ~= "idle" then
				d3:Tick(now)
			end
			if e.glow.Visible then
				local pop = if e.gt then math.max(0.05, easeBack((now - e.gt) / 0.3)) else 1
				e.glowScale.Scale = pop * (1 + 0.05 * math.sin(now * 4 + e.x * 0.02))
				if e.t == 3 then
					local h = (now * 0.35) % 1
					for k, c in ipairs(e.glowRings) do
						c.BackgroundColor3 = Color3.fromHSV((h + k * 0.12) % 1, 0.6, 1)
					end
				end
			end
			if e.twinkles and e.landed then
				for _, tw in ipairs(e.twinkles) do
					local s = math.sin(now * 5 + tw.ph)
					tw.f.Visible = s > 0
					tw.s.Scale = math.max(0, s)
					tw.f.Rotation = 45 + now * 90
				end
			end
			return false
		end

		local function buildDie3D(e)
			local sz = e.size
			local holder = New("Frame", { Name = "Die", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(e.x, e.y), Size = UDim2.fromOffset(sz, sz), ZIndex = 5, Visible = false, Parent = layer })
			e.die = holder
			e.scale = Theme.ScaleOf(holder)
			-- soft glow ring behind (shown once landed)
			local gc = tierGlow(e.t)
			local glow = New("Frame", { Name = "Glow", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1, 1), ZIndex = 3, Visible = false, Parent = holder })
			e.glowRings = {}
			local soft = if e.t == 1 then 0.08 else 0
			for k, spec in ipairs({ { 1.95, 0.9 }, { 1.6, 0.83 }, { 1.28, 0.75 } }) do
				local c = circle(glow, gc, spec[2] + soft, 3, "Ring")
				c.Position = UDim2.fromScale(0.5, 0.5)
				c.Size = UDim2.fromScale(spec[1], spec[1])
				e.glowRings[k] = c
			end
			e.glow = glow
			e.glowScale = Theme.ScaleOf(glow)
			-- the 3D die itself
			e.d3 = Dice3D.new(holder, e.t, sz)
			-- contact shadow on the ground (stays put while the die flies / hops)
			e.shadow = circle(layer, hex("0c0a14"), 1, 4, "DieShadow")
			e.shadow.Position = UDim2.fromOffset(e.x, e.y + sz * GROUND)
			New("UIGradient", { Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.22, 0.55),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(0.78, 0.55),
				NumberSequenceKeypoint.new(1, 1),
			}), Parent = e.shadow })
			e.shadow.Visible = false
			shadowAt(e, 0, 1)
			-- motion after-images
			e.trail = {}
			for k = 1, 3 do
				local g = New("Frame", { Name = "DieTrail", BackgroundColor3 = if e.t == 1 then hex("eef1f8") else gc, BackgroundTransparency = 1,
					BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(sz * 0.86, sz * 0.86), ZIndex = 4, Visible = false,
					Parent = layer })
				Theme.Corner(g, UDim.new(0.24, 0))
				if e.t == 3 then
					local gr = Instance.new("UIGradient")
					gr.Color = Theme.RainbowSeq()
					gr.Rotation = 45
					gr.Parent = g
				end
				e.trail[k] = { f = g, s = Theme.ScaleOf(g) }
			end
			-- gold glints / void sparkles around the settled die
			if e.t == 2 or e.t == 4 then
				e.twinkles = {}
				local col = if e.t == 2 then hex("fff4b8") else hex("e2c8ff")
				for k, p in ipairs({ { 0.04, 0.1 }, { 1.0, 0.28 }, { 0.92, 1.0 } }) do
					local f, sc = star(holder, p[1], p[2], sz * 0.3, col, 7)
					f.Visible = false
					e.twinkles[k] = { f = f, s = sc, ph = k * 2.1 }
				end
			end
			e.rot2D = (if math.random() < 0.5 then -1 else 1) * math.random(260, 420)
			e.phase = "idle"
			table.insert(anim, function()
				return stepDie(e, os.clock())
			end)
		end

		local use3D = Dice3D ~= nil and Dice.Use3D ~= false
		local ds = {}
		for i, d in ipairs(dice) do
			local r = (i - 1) // perRow
			local inRow = math.min(perRow, n - r * perRow)
			local k = (i - 1) % perRow
			local x = W * 0.5 + (k - (inRow - 1) / 2) * (size + gap)
			local y = rowY + r * (size + gap + 40)
			local e: any = { v = d.v, t = d.t, x = x, y = y, landed = false, size = size }
			local built = false
			if use3D then
				local ok, err = pcall(buildDie3D, e)
				built = ok
				if not ok then
					warn("[UI] 3D die failed, 2D fallback:", err)
					for _, o in ipairs({ e.die, e.shadow }) do
						if o then o:Destroy() end
					end
					for _, g in ipairs(e.trail or {}) do
						g.f:Destroy()
					end
					e.d3 = nil
				end
			end
			if not built then
				local die, scale, setFace = makeDie2D(layer, d.t, size, anim)
				die.Position = UDim2.fromOffset(x, y)
				die.Visible = false
				e.die, e.scale, e.setFace = die, scale, setFace
			end
			ds[i] = e
		end

		-- luck counter: counts up (log scale) to each new product with ticks + a scale punch
		local shown = 1 -- target value (last setValue)
		local disp = 1 -- value on screen
		local cFrom, cT0 = 1, 0
		local COUNT = 0.26
		local valueGrad: UIGradient? = nil
		local tier = 0
		local rainbowAnim = false
		local function paint(v: number)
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
					if not rainbowAnim then
						rainbowAnim = true
						table.insert(anim, function(t)
							if valueGrad and tier == 3 then valueGrad.Offset = Vector2.new(math.sin(t * 2) * 0.3, 0) end
						end)
					end
				elseif want == 2 then
					g.Color = ColorSequence.new(hex("fff27a"), hex("ffb21a"))
				else
					g.Color = ColorSequence.new(hex("ffffff"), hex("c9a6ff"))
				end
				g.Parent = value
				valueGrad = g
			end
		end
		local function setValue(v: number, pop: number)
			shown = v
			cFrom = disp
			cT0 = os.clock()
			valueScale.Scale = pop
			Theme.Tween(valueScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end
		table.insert(anim, function()
			if disp == shown then return false end
			local u = math.clamp((os.clock() - cT0) / COUNT, 0, 1)
			local e = 1 - (1 - u) ^ 2
			local a, b = math.log(math.max(cFrom, 1)), math.log(math.max(shown, 1))
			local nv = if u >= 1 then shown else math.floor(math.exp(a + (b - a) * e) + 0.5)
			if nv ~= disp then
				disp = nv
				paint(nv)
				-- luck counter tick: higher pitch for bigger luck
				Theme.Sound("luck_tick", 1 + math.clamp(math.log10(math.max(nv, 1)) * 0.18, 0, 1.2))
			end
			return false
		end)

		------------------------------------------------ landing effects (layer coords)
		local function sparks(x: number, y: number, sz: number, color: Color3, count: number)
			local objs, list = {}, {}
			for k = 1, count do
				local f, sc = star(layer, 0, 0, sz * 0.26, color, 8)
				local a = math.rad(200 + (k - 1) * (140 / math.max(1, count - 1)) + math.random(-8, 8))
				list[k] = { f = f, s = sc, dx = math.cos(a), dy = math.sin(a), sp = sz * (0.75 + math.random() * 0.4) }
				table.insert(objs, f)
			end
			fx(0.42, function(u)
				local e = 1 - (1 - u) ^ 3
				for _, p in ipairs(list) do
					p.f.Position = UDim2.fromOffset(x + p.dx * p.sp * e, y + p.dy * p.sp * e)
					p.s.Scale = math.sin(math.min(u * 1.3, 1) * math.pi) + 0.01
				end
			end, objs)
		end
		local function dust(x: number, gy: number, sz: number, color: Color3)
			local objs, list = {}, {}
			for k = 1, 7 do
				local a = math.pi * (k - 1) / 6
				local c = circle(layer, color, 0.3, 4, "Dust")
				list[k] = { c = c, dx = -math.cos(a), dy = -math.sin(a) * 0.3, r0 = sz * (0.1 + math.random() * 0.06), sp = sz * (0.5 + math.random() * 0.3) }
				table.insert(objs, c)
			end
			fx(0.4, function(u)
				local e = 1 - (1 - u) ^ 2
				for _, p in ipairs(list) do
					local r = p.r0 * (1 + 1.4 * u)
					p.c.Size = UDim2.fromOffset(r * 2, r * 1.6)
					p.c.Position = UDim2.fromOffset(x + p.dx * p.sp * e, gy + p.dy * p.sp * e - sz * 0.05 * e)
					p.c.BackgroundTransparency = 0.3 + 0.7 * u
				end
			end, objs)
		end
		local function coins(x: number, y: number, sz: number)
			local objs, list = {}, {}
			for k = 1, 8 do
				local c = circle(layer, Color3.new(1, 1, 1), 0, 8, "Coin")
				Theme.Gradient(c, hex("fff27a"), hex("f0a010"), 90)
				local st = Theme.Stroke(c, 2, hex("8a4a00"), true)
				local a = math.rad(25 + (k - 1) * (130 / 7) + math.random(-6, 6))
				local v = sz * (4.2 + math.random() * 2.2)
				list[k] = { c = c, st = st, vx = math.cos(a) * v, vy = -math.sin(a) * v, sp = 14 + math.random() * 10 }
				table.insert(objs, c)
			end
			local cs, g, life = sz * 0.2, sz * 16, 0.62
			fx(life, function(u)
				local t = u * life
				local tr = if u > 0.7 then (u - 0.7) / 0.3 else 0
				for _, p in ipairs(list) do
					p.c.Position = UDim2.fromOffset(x + p.vx * t, y + p.vy * t + 0.5 * g * t * t)
					p.c.Size = UDim2.fromOffset(cs * math.max(0.15, math.abs(math.cos(t * p.sp))), cs)
					p.c.BackgroundTransparency = tr
					p.st.Transparency = tr
				end
			end, objs)
		end
		local function shockwave(x: number, y: number, sz: number)
			local objs, rings = {}, {}
			for k = 1, 2 do
				local r = New("Frame", { Name = "Shock", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromOffset(x, y), ZIndex = 4, Parent = layer })
				Theme.Corner(r, UDim.new(1, 0))
				local st = Theme.Stroke(r, 6, Color3.new(1, 1, 1), true)
				local g = Instance.new("UIGradient")
				g.Color = Theme.RainbowSeq()
				g.Rotation = k * 60
				g.Parent = st
				rings[k] = { f = r, st = st, delay = (k - 1) * 0.12 }
				table.insert(objs, r)
			end
			fx(0.5, function(u)
				for _, rg in ipairs(rings) do
					local v = math.clamp((u - rg.delay) / (1 - rg.delay), 0, 1)
					local e = 1 - (1 - v) ^ 3
					local dd = sz * (0.8 + 2.6 * e)
					rg.f.Size = UDim2.fromOffset(dd, dd)
					rg.st.Thickness = (1 - v) * 7 + 1
					rg.st.Transparency = if u < rg.delay then 1 else v
				end
			end, objs)
		end
		local function implode(x: number, y: number, sz: number)
			local objs = {}
			local ring = New("Frame", { Name = "VoidRing", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(x, y), ZIndex = 6, Parent = layer })
			Theme.Corner(ring, UDim.new(1, 0))
			local st = Theme.Stroke(ring, 3, hex("b06bff"), true)
			local core = circle(layer, hex("12031f"), 1, 4, "VoidCore")
			core.Position = UDim2.fromOffset(x, y)
			local flash = circle(layer, hex("c59bff"), 1, 6, "VoidFlash")
			flash.Position = UDim2.fromOffset(x, y)
			table.insert(objs, ring)
			table.insert(objs, core)
			table.insert(objs, flash)
			local specks = {}
			for k = 1, 8 do
				local s = New("Frame", { Name = "VoidSpeck", BackgroundColor3 = if k % 2 == 0 then hex("e2c8ff") else hex("9b4dff"), BorderSizePixel = 0,
					AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(sz * 0.09, sz * 0.09), Rotation = 45, ZIndex = 6, Parent = layer })
				specks[k] = { f = s, a = k * math.pi / 4 + math.random() * 0.4, r = sz * (2.2 + math.random() * 0.8) }
				table.insert(objs, s)
			end
			fx(0.55, function(u)
				local a = math.clamp(u / 0.45, 0, 1) -- implosion
				local e = a * a
				local dd = sz * (3.4 - 2.9 * e)
				ring.Size = UDim2.fromOffset(dd, dd)
				st.Thickness = 2 + 6 * e
				st.Transparency = if a >= 1 then 1 else 0.55 - 0.45 * a
				local cd = sz * (0.6 + 1.1 * e)
				core.Size = UDim2.fromOffset(cd, cd)
				core.BackgroundTransparency = if a < 1 then 0.75 - 0.35 * a else 0.4 + 0.6 * ((u - 0.45) / 0.55)
				for _, p in ipairs(specks) do
					local rr = p.r * (1 - e)
					local ang = p.a + e * 2.4
					p.f.Position = UDim2.fromOffset(x + math.cos(ang) * rr, y + math.sin(ang) * rr)
					p.f.BackgroundTransparency = if a >= 1 then 1 else 0.1
				end
				if a >= 1 then
					local b = (u - 0.45) / 0.55
					local fd = sz * (0.9 + 1.7 * b)
					flash.Size = UDim2.fromOffset(fd, fd)
					flash.BackgroundTransparency = 0.3 + 0.7 * b
				end
			end, objs)
		end
		local function glitchHit()
			local objs, bars = {}, {}
			local cols = { hex("ff3df2"), hex("2ff3ff"), hex("ffffff"), hex("5ff0c0") }
			for k = 1, 4 do
				local b = New("Frame", { Name = "GlitchBar", BackgroundColor3 = cols[k], BackgroundTransparency = 0.45, BorderSizePixel = 0,
					AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, 400, 0, math.random(4, 14)), ZIndex = 8, Visible = false, Parent = layer })
				bars[k] = b
				table.insert(objs, b)
			end
			fx(0.3, function(u)
				local amp = 9 * (1 - u)
				layer.Position = UDim2.fromOffset(math.floor((math.random() * 2 - 1) * amp + 0.5), math.floor((math.random() * 2 - 1) * amp * 0.6 + 0.5))
				for _, b in ipairs(bars) do
					b.Visible = math.random() < 0.55
					b.Position = UDim2.new(0.5, math.random(-30, 30), 0, math.random(math.floor(H * 0.15), math.floor(H * 0.85)))
				end
			end, objs, function()
				layer.Position = UDim2.new()
			end)
		end
		local function landFx(e)
			local gy = e.y + e.size * GROUND
			dust(e.x, gy, e.size, if e.t == 4 then hex("b48cff") elseif e.t == 5 then hex("bfffee") else hex("f4f1ea"))
			if e.t >= 2 and e.t <= 5 then
				sparks(e.x, e.y + e.size * 0.3, e.size, tierGlow(e.t), 5)
			end
			if e.t == 2 then
				coins(e.x, e.y, e.size)
			elseif e.t == 3 then
				shockwave(e.x, e.y, e.size)
			elseif e.t == 4 then
				implode(e.x, e.y, e.size)
				Theme.Sound("dice_void")
			elseif e.t == 5 then
				glitchHit()
				Theme.Sound("dice_glitch")
			end
		end

		local function popValue(d)
			popLabel(layer, "x" .. d.v, d.t, d.size, d.x, d.y - d.size * (if d.d3 then 0.56 else 0.55))
		end
		local function land(d, instant: boolean)
			d.landed = true
			if d.d3 then
				d.die.Visible = true
				d.shadow.Visible = true
				d.glow.Visible = true
				d.scale.Scale = 1
				d.die.Position = UDim2.fromOffset(d.x, d.y)
				if instant then
					d.phase = "rest"
					d.d3:Snap(d.v)
					d.gt = nil
					for _, g in ipairs(d.trail) do
						g.f.Visible = false
					end
					shadowAt(d, 0, 1)
				else
					d.phase = "bounce"
					d.lt = os.clock()
					d.gt = d.lt
					landFx(d)
				end
				stepDie(d, os.clock())
			else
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
			end
			popValue(d)
		end
		local function tumble(d)
			if d.d3 then
				-- tossed in from above the frame: drift sideways, fall, spin on several axes (decelerating)
				d.die.Visible = true
				d.shadow.Visible = true
				local side = if math.random() < 0.5 then -1 else 1
				d.x0 = d.x + side * math.random(40, 110)
				d.y0 = d.y - H * 0.45
				d.ft = os.clock()
				d.phase = "fly"
				d.d3:Roll(d.v, d.ft, FLIGHT, SETTLE)
				stepDie(d, d.ft)
				Theme.Sound("dice_toss", 0.95 + math.random() * 0.15)
				local tEnd = d.ft + FLIGHT
				while os.clock() < tEnd and not skip do
					Theme.Sound("dice_roll")
					task.wait(0.06)
				end
				return
			end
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

		-- big "x12 LUCK!" result under the dice with a shine sweep
		local resultHolder: Frame? = nil
		local function showResult(total: number)
			if total < 2 or resultHolder then return end
			local bh = math.floor(math.clamp(H * 0.085, 34, 60))
			local lowest = 0
			for _, d in ipairs(ds) do
				lowest = math.max(lowest, d.y)
			end
			local y = math.min(lowest + size * 0.8 + 8, H - barBotH - bh - 6)
			local txt = "x" .. numText(total) .. " LUCK!"
			local holder = New("Frame", { Name = "LuckResult", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.fromOffset(math.min(W - 20, 560), bh), ZIndex = 10, Parent = layer })
			local main = Theme.Text({ Name = "Main", Text = txt, Size = UDim2.fromScale(1, 1), Max = bh - 4, Stroke = 5, StrokeColor = hex("2a1400"),
				Color = Color3.new(1, 1, 1), ZIndex = 10, Parent = holder })
			if total >= 10000 then
				local g = Instance.new("UIGradient")
				g.Color = Theme.RainbowSeq()
				g.Parent = main
			else
				Theme.Gradient(main, hex("fff6a8"), hex("ffb21a"), 90)
			end
			local shine = Theme.Text({ Name = "Shine", Text = txt, Size = UDim2.fromScale(1, 1), Max = bh - 4, Stroke = 0, Color = Color3.new(1, 1, 1),
				ZIndex = 11, Parent = holder })
			local sg = Instance.new("UIGradient")
			sg.Rotation = 20
			sg.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.42, 1),
				NumberSequenceKeypoint.new(0.5, 0.15),
				NumberSequenceKeypoint.new(0.58, 1),
				NumberSequenceKeypoint.new(1, 1),
			})
			sg.Offset = Vector2.new(-1, 0)
			sg.Parent = shine
			Theme.Pop(holder, 0.35, 0.3)
			Theme.Sound("luck_result")
			fx(0.7, function(u)
				sg.Offset = Vector2.new(-1 + 2 * math.clamp((u - 0.15) / 0.85, 0, 1), 0)
			end, {})
			resultHolder = holder
		end

		-- v13: colour-grade beat while the dice roll (expires by itself if the roll is torn down early)
		grade("Flash", "dice", 12)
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
		showResult(total)
		skip = false
		wait(if result.lucky then 1.0 else 0.8)
		grade("Clear", "dice")
		-- clear dice
		for _, d in ipairs(ds) do
			Theme.Tween(d.scale, 0.18, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			if d.shadow then Theme.Tween(d.shadow, 0.18, { BackgroundTransparency = 1 }) end
		end
		Theme.Tween(Theme.ScaleOf(head), 0.18, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		if resultHolder then
			Theme.Tween(Theme.ScaleOf(resultHolder), 0.18, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		end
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
