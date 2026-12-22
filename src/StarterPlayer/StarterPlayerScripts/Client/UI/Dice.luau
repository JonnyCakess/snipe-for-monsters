-- Snipe for Monsters :: catch flow part 1 — luck dice + egg text (overlay on top of the 3D world, SFA style)
-- Dice.Play(parent, result, ctx?) yields until finished.
--   result.dice = { {type, value}, ... } (type indexes Config.Dice). Legacy: { value, ... } + result.diceType.
--   Empty dice (egg reward) -> straight to the egg phase.
-- v16 dice: one 3D scene, UI/DiceTray. The dice are thrown over the back rim of a studded tray from the side of the
-- monster, bounce and knock into each other on a real simulation (UI/DiceSim) and come to rest one after the other on
-- the server's numbers; the last one throws the brick plate with the luck off its rack. This file only keeps the clock,
-- the skip taps and the clean-up.
-- The 3D egg / monster are staged by the CONTROLS side through ctx.Stage(stage, result): "egg" (a monster plops
-- the egg out, Client/EggShow), "settle" after EggShow.PoopLeft() seconds, "crack1".."crack3" EggShow.HatchTiming
-- (rarity) apart (crack sounds played here), then "hatch"; when no ctx.Stage exists a 2D egg is drawn as a
-- fallback. ctx comes from Dice.SetContext (Panels.Init) or arg 3.
-- Tap/click anywhere: during the dice -> the dice lie, the plate is down; again -> on to the egg; during the egg plop ->
-- jump to the settled egg; during the cracks -> hatch now.
-- Black letterbox bars ("CLICK TO SKIP" in the bottom bar), egg text "[1 in 68]" + yellow "X36 LUCK!" + size word.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))

local DiceTray = require(script.Parent:WaitForChild("DiceTray")) :: any

local New = Theme.New
local Dice = {}

local context: any = nil
function Dice.SetContext(c: any)
	context = c
end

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

-- which side of the screen the monster was hit on: the dice come from there
local function throwSide(): number
	local ok, side = pcall(function()
		local mc = require(script.Parent.Parent:WaitForChild("ModeController", 1)) :: any
		local hit = mc.LastHit()
		local cam = workspace.CurrentCamera
		if not hit or not cam then return nil end
		return if cam.CFrame:PointToObjectSpace(hit.pos).X > 0 then 1 else -1
	end)
	return if ok and side then side else (if math.random() < 0.5 then -1 else 1)
end
local function fxTier(): string
	local ok, t = pcall(function()
		return (require(script.Parent.Parent:WaitForChild("FxTier", 1)) :: any).Get()
	end)
	return if ok and type(t) == "string" then t else "FULL"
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

	local topInset = (ctx and tonumber(ctx.topInset)) or 0
	local barTopH = math.floor(math.max(topInset, math.clamp(H * 0.08, 34, 70)))
	local barBotH = math.floor(math.clamp(H * 0.12, 48, 90))
	local _, skipLabel = Dice.Letterbox(layer, W, H, "CLICK TO SKIP", 20, topInset)
	local _ = skipLabel

	------------------------------------------------------------------ dice: the tray
	local tray: any = nil
	local function dropTray()
		if tray then pcall(tray.Destroy, tray) end
		tray = nil
	end
	local function rollTray(total: number)
		tray = DiceTray.new(layer, { W = W, H = H, dice = dice, total = total, lucky = result.lucky == true, side = throwSide(), tier = fxTier() })
		skip = false
		while layer.Parent do
			local now = os.clock()
			local ready = tray:Think(if skip then nil else 0.006)
			if skip and ready then
				tray:Finish(now)
			else
				tray:Update(now)
			end
			if tray.State == "shown" then break end
			RunService.RenderStepped:Wait()
		end
		skip = false
		-- read the plate (a tap ends it), then the tray drops away
		local t1 = os.clock()
		while layer.Parent and not skip and os.clock() - t1 < tray:HoldTime() do
			RunService.RenderStepped:Wait()
			tray:Update(os.clock())
		end
		t1 = os.clock()
		tray:Leave(t1)
		while layer.Parent and os.clock() - t1 < DiceTray.OUT do
			RunService.RenderStepped:Wait()
			tray:Update(os.clock())
		end
	end
	-- should the 3D scene ever fail: flat dice and the number, nothing more
	local function rollPlain(total: number)
		local n = #dice
		local size = math.floor(math.clamp((W - 40) / n - 14, 40, 96))
		local objs: { Instance } = {}
		for i, d in ipairs(dice) do
			local die = Kit.DieArt(layer, d.t, size, UDim2.fromOffset(W / 2 + (i - (n + 1) / 2) * (size + 14), H * 0.5), Vector2.new(0.5, 0.5), 4, { Value = d.v })
			table.insert(objs, die)
		end
		table.insert(objs, Theme.Text({ Name = "Luck", Text = "x" .. numText(total) .. " LUCK", Size = UDim2.fromOffset(W - 20, 50), AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(W / 2, H * 0.5 + size * 0.8), Max = 44, ZIndex = 8, Parent = layer }))
		Theme.Sound("dice_land")
		skip = false
		wait(1)
		for _, o in ipairs(objs) do o:Destroy() end
	end

	-- body runs protected so the full-screen TextButton layer + RenderStepped connection are always cleaned up
	local okBody, errBody = pcall(function()
	------------------------------------------------------------------ dice
	if #dice > 0 then
		local total = 1
		for _, d in ipairs(dice) do total *= d.v end
		total = tonumber(result.luck) or total * (if result.lucky then 3 else 1)
		if result.lucky then Theme.Sound("lucky_on") end
		-- v13: colour-grade beat while the dice roll (expires by itself if the roll is torn down early)
		grade("Flash", "dice", 12)
		local ok, err = pcall(rollTray, total)
		if not ok then
			warn("[UI] dice tray failed, plain dice:", err)
			dropTray()
			rollPlain(total)
		end
		dropTray()
		grade("Clear", "dice")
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
	layer:Destroy()
	if not okBody then
		error(errBody, 0)
	end
end

return Dice
