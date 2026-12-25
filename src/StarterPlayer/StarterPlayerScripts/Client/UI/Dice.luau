-- Snipe for Monsters :: catch flow part 1 — luck dice + egg text (overlay on top of the 3D world, SFA style)
-- Dice.Play(parent, result, ctx?) yields until finished.
--   result.dice = { {type, value}, ... } (type indexes Config.Dice). Legacy: { value, ... } + result.diceType.
--   Empty dice (egg reward) -> straight to the egg phase.
-- v16 dice: one 3D scene, UI/DiceTray. The dice are thrown over the back rim of a studded tray from the side of the
-- monster, bounce and knock into each other on a real simulation (UI/DiceSim) and come to rest one after the other on
-- the server's numbers; the last one throws the brick plate with the luck off its rack. This file only keeps the clock,
-- the skip taps and the clean-up.
-- v19 egg: the 3D scene is staged by Client/Cinematic + EggShow through ctx.Stage(stage, result): "egg" (a monster plops
-- the egg out), "settle", "grow2" .. "grow<size>" (one hit per size the server gave), "paint" (mutation), "crack1" ..
-- "crack3", "hatch". All times come from EggShow.GrowPlan, on the show's own clock. When no ctx.Stage exists a 2D egg is
-- drawn as a fallback and grows on the same plan. ctx comes from Dice.SetContext (Panels.Init) or arg 3.
-- On the screen: "[1 in 20]" starts at the odds of the plain monster (Config.Odds with z = 1, m = 1) and counts up to the
-- next size on every hit, 0.5 s, never past it; the last number is result.odds. The size word slams in beside the egg with "!" and
-- then flies to its steady place at the lower right (one word at a time), and the whole picture gets the size colour for 0.2 s. Nothing is shown before it is reached.
-- Tap / click: during the dice -> the dice lie, the plate is down; again -> on to the egg. During the plop or the growth ->
-- the true size at once in one full hit; again (or after the last hit) -> hatch. Holding runs the egg 2.5 times as fast.
-- Black letterbox bars while the dice roll and the egg is laid; they leave when the egg has settled, the skip text stays.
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
-- the growth plan and its curve are shared with the 3D scene (Client/EggShow)
local eggShowMod: any = nil
local function eggShow(): any
	if eggShowMod == nil then
		local ok, mod = pcall(function()
			local client = script.Parent and script.Parent.Parent
			local m = client and client:FindFirstChild("EggShow")
			return if m then require(m :: any) else nil
		end)
		eggShowMod = if ok and type(mod) == "table" then mod else false
	end
	return eggShowMod or nil
end

-- one line per thing that happens on the egg: { at (seconds after it settled), stage name, size? }
local function schedule(plan: any): { any }
	local list = {}
	for _, h in ipairs(plan.hits) do
		table.insert(list, { at = h.at, n = "grow" .. h.k, k = h.k })
	end
	if plan.paint then
		table.insert(list, { at = plan.paint, n = "paint" })
	end
	for i, t in ipairs(plan.cracks) do
		table.insert(list, { at = t, n = "crack" .. i, crack = i })
	end
	return list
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
local function reducedMotion(): boolean
	local ok, on = pcall(function()
		return (game:GetService("GuiService") :: any).ReducedMotionEnabled
	end)
	return ok and on == true
end
local function skipText(): string
	local ok, touch = pcall(function()
		local uis = game:GetService("UserInputService")
		return uis.TouchEnabled and not uis.MouseEnabled
	end)
	return if ok and touch then "TAP TO SKIP" else "CLICK TO SKIP"
end
local function fxTier(): string
	local ok, t = pcall(function()
		return (require(script.Parent.Parent:WaitForChild("FxTier", 1)) :: any).Get()
	end)
	return if ok and type(t) == "string" then t else "FULL"
end

-- the white of the hatch: over the world, under the words (they stay readable). Lives on after the dice layer.
local function white(parent: Instance, top: number, hold: number, out: number)
	local f = New("Frame", { Name = "HatchWhite", BackgroundColor3 = Color3.fromRGB(255, 253, 246), BackgroundTransparency = 1 - top, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 400, 1, 400), ZIndex = 0, Parent = parent })
	task.delay(hold, function()
		Theme.Tween(f, out, { BackgroundTransparency = 1 })
	end)
	task.delay(hold + out + 0.05, function()
		f:Destroy()
	end)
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
	local downAt: number? = nil -- finger / button down since
	local wasHeld = false
	layer.Activated:Connect(function()
		if wasHeld then -- the end of a hold is not a tap
			wasHeld = false
			return
		end
		if os.clock() - clickAt < 0.15 then return end
		clickAt = os.clock()
		skip = true
	end)
	local function isPress(i: any): boolean
		return i ~= nil and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1)
	end
	layer.InputBegan:Connect(function(i)
		if isPress(i) then
			downAt, wasHeld = os.clock(), false
		end
	end)
	layer.InputEnded:Connect(function(i)
		if isPress(i) then
			downAt = nil
		end
	end)
	local function wait(t: number)
		local t0 = os.clock()
		while not skip and os.clock() - t0 < t and layer.Parent do
			RunService.RenderStepped:Wait()
		end
	end

	local topInset = (ctx and tonumber(ctx.topInset)) or 0
	local barTopH = math.floor(math.max(topInset, math.clamp(H * 0.08, 34, 70)))
	local barBottom, barHint = Dice.Letterbox(layer, W, H, skipText(), 20, topInset)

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
			local eggSize = math.floor(math.clamp(H * 0.24, 110, 180))
			local holder = New("Frame", { Name = "EggStage", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(eggSize * 1.6, eggSize * 1.6), ZIndex = 3, Parent = layer })
			local glow = New("Frame", { Name = "Glow", BackgroundColor3 = color, BackgroundTransparency = 0.6, BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = holder })
			Theme.Corner(glow, UDim.new(1, 0))
			egg, setCrack = makeEgg(holder, color, eggSize, 5)
			setCrack(0)
			eggScale = Theme.ScaleOf(egg)
			eggScale.Scale = 0.2
		end

		local z = math.clamp(math.floor(tonumber(p.z) or 1), 1, #Config.Sizes)
		local m = tonumber(p.m) or 1
		local function oddsOf(k: number, mut: number): number
			local ok, n = pcall(Config.Odds, { s = p.s, z = k, m = mut })
			return if ok and tonumber(n) then n else 1
		end
		local finalOdds = tonumber(result.odds) or oddsOf(z, m)
		-- every number on the way is real, and none is above the one the server gave
		local honest = oddsOf(z, m) == finalOdds
		local function stepOdds(k: number): number
			return if k >= z and m <= 1 then finalOdds else math.min(oddsOf(k, 1), finalOdds)
		end

		-- "[1 in 68]" at the top
		-- the texts keep clear of the resting egg on every screen shape: the odds above the biggest egg (the middle of Roblox's top bar is
		-- empty), the luck on the left below that bar, the size words in the free strip to the right of it (EGG_HALF = half the width of a resting Titanic egg)
		local EGG_HALF = 0.405 * H
		local edge = if W / H > 1.9 then W * 0.055 else 22 -- phones: clear of the rounded corner and the camera hole
		local colW = math.max(90, W * 0.5 - EGG_HALF - edge - 4)
		local oddsMax = math.floor(math.clamp(H * 0.09, 36, 58))
		local topY = 4
		local luckY = math.floor(math.max(barTopH, H * 0.1)) + 12
		local oddsL = Theme.Text({ Name = "Odds", Text = "[1 in " .. numText(stepOdds(1)) .. "]", Size = UDim2.fromOffset(W * 0.5, oddsMax + 6),
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, barTopH + 6), Max = oddsMax, Stroke = 5,
			StrokeColor = hex("1a1030"), Color = Color3.new(1, 1, 1), ZIndex = 30, Parent = layer })
		Theme.Gradient(oddsL, hex("ffffff"), hex("c9b8ff"), 90)
		Theme.Pop(oddsL, 0.3, 0.3)
		-- "X36 LUCK!" small beside it. Luck only raised the chance: it is not said to have given the size
		local luckN = tonumber(result.luck) or 1
		local luckL: any = nil
		if luckN >= 2 then
			luckL = Theme.Text({ Name = "LuckWord", Text = "X" .. numText(luckN) .. " LUCK!", Size = UDim2.fromOffset(math.min(colW, 260), 28),
				AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(edge + math.min(colW, 260) * 0.5, luckY), Max = 24, Stroke = 3.5, StrokeColor = hex("2a1a00"),
				Color = hex("ffe14d"), ZIndex = 30, Parent = layer })
		end
		-- size colour over the whole picture (under the texts)
		local tier, calm = fxTier(), reducedMotion()
		local tintTop = if calm or tier == "OFF" then 0 elseif tier == "LITE" then 0.3 else 0.45
		local tint = New("Frame", { Name = "SizeTint", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 800, 1, 800), ZIndex = 9, Parent = layer })
		local sizeMax = math.floor(math.clamp(H * 0.1, 38, 72))
		-- hung on its right end, so that a pulse grows toward the egg and never leaves the screen
		local function sizeText(k: number): any
			local c3, seq, rainbow = Kit.SizeStyle(k)
			local l = Theme.Text({ Name = "SizeWord", Text = "", Size = UDim2.fromOffset(colW, sizeMax + 12), AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromOffset(W - edge, H * 0.5), Max = sizeMax, Stroke = 5, StrokeColor = hex("10142a"), Color = c3, XAlign = "Right", ZIndex = 31, Rotation = -8, Parent = layer })
			if rainbow then
				l.RichText = true
				l.TextColor3 = Color3.new(1, 1, 1)
			elseif seq then
				l.TextColor3 = Color3.new(1, 1, 1)
				local g = Instance.new("UIGradient")
				g.Color = seq
				g.Rotation = 90
				g.Parent = l
			end
			return l
		end

		local mod = eggShow()
		local live = if staged and mod then mod.Current else nil
		local plan = if live then live.plan elseif mod then mod.GrowPlan(z, false, m) else { hits = {}, cracks = { 0.8, 0.95, 1.1 }, burst = 1.25, last = 0 }
		-- seconds after the egg settled, on the show's clock
		local clock0, clockAt, rate = -(if live then 0 else 0.45), os.clock(), 1
		local function now(): number
			if live and not live.dead then return live:T(live:Now()) end
			return clock0 + (os.clock() - clockAt) * rate
		end
		local function setRate(r: number)
			if r ~= rate then
				clock0, clockAt, rate = clock0 + (os.clock() - clockAt) * rate, os.clock(), r
				stage(ctx, if r > 1 then "fast" else "slow", result)
			end
		end

		local list, nxt = schedule(plan), 1
		local reached = 1 -- size on the screen
		local settled = false
		local word: any, hitT, bang = nil, -10, false
		local function setWord(k: number, slam: boolean)
			local name = string.upper(Config.Sizes[k].name) .. (if slam then "!" else "")
			local _, _, rainbow = Kit.SizeStyle(k)
			word.Text = if rainbow then Kit.RainbowRich(name) else name
		end
		local from, to, countT, dinged = stepOdds(1), stepOdds(1), -10, true
		local shown = to
		local cracked = 0
		local function countTo(n: number, t: number)
			from, to, countT, dinged = shown, n, t, false
		end
		local function grow(k: number, t: number)
			reached, hitT = k, t
			if word then word:Destroy() end
			word = sizeText(k)
			bang = not calm
			setWord(k, bang)
			-- the tint: one flat colour, only for the last hit when hits come fast (never more than 3 flashes a second)
			local c3 = Kit.SizeStyle(k)
			tint.BackgroundColor3 = c3
			tint:SetAttribute("On", tintTop > 0 and (k >= z or not (plan.quick or rate > 1)))
			countTo(stepOdds(k), t)
			local note = (mod and mod.Note and mod.Note[k]) or 1
			Theme.Sound("luck_tick", note, 2.2)
			Theme.Sound("luck_tick", note * 1.5, 1.4)
		end
		local function run(e: any, t: number)
			stage(ctx, e.n, result)
			if e.k then
				grow(e.k, t)
			elseif e.crack then
				cracked = e.crack
				if setCrack then setCrack(e.crack) end
				Theme.Sound("egg_crack", 0.9 + e.crack * 0.12)
			elseif e.n == "paint" then
				countTo(finalOdds, t)
			end
		end
		local function settle()
			settled = true
			stage(ctx, "settle", result)
			-- the bars would cover the growth
			local top = layer:FindFirstChild("BarTop")
			if top then Theme.Tween(top, 0.22, { Position = UDim2.new(0.5, 0, 0, -8) }) end
			Theme.Tween(barBottom, 0.22, { Position = UDim2.new(0.5, 0, 1, 8) })
			Theme.Tween(oddsL, 0.22, { Position = UDim2.new(0.5, 0, 0, topY) })
			barHint.Visible = false
			Theme.Text({ Name = "SkipHint", Text = barHint.Text, Size = UDim2.fromOffset(260, 18), AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -8), Max = 16, Stroke = 2, ZIndex = 31, Parent = layer })
		end

		local jumped = false
		local hatchAt = math.huge
		while layer.Parent do
			if live and live.dead then break end -- died or left: Cinematic has cleaned up, end here too
			-- hold = faster
			local held = downAt ~= nil and os.clock() - (downAt :: number) > 0.3
			if held then wasHeld = true end
			setRate(if held then 2.5 else 1)
			local t = now()
			if skip then
				skip = false
				if jumped or (settled and t >= plan.last + (if z > 1 then 0.45 else 0)) then
					break -- the true size is on the screen: hatch
				end
				jumped = true
				if settled and t >= plan.last then
					hatchAt = plan.last + 0.45 -- the last hit has only just come: let it be seen, then hatch
					continue
				end
				if not settled then
					if not live then clock0, clockAt = 0, os.clock() end
				end
				stage(ctx, "jump", result) -- 3D: settles, takes the true size in one hit
				if not settled then settle() end
				t = now()
				if live then
					plan = live.plan
				elseif mod then
					plan = mod.JumpPlan(z, t, (mod.ScaleAt(plan, t, 1)), m)
				end
				list, nxt = schedule(plan), 1
				while reached >= 2 and list[nxt] and list[nxt].k and list[nxt].k <= reached do nxt += 1 end
			end
			if not settled and t >= 0 then settle() end
			while list[nxt] and settled and t >= list[nxt].at - 1e-6 do
				run(list[nxt], t)
				nxt += 1
			end
			-- the word slams in slanted beside the egg with "!", then flies down to its steady place: one word at a time
			local a = t - hitT
			if word then
				local fly = math.clamp((a - 0.36) / 0.2, 0, 1)
				fly = fly * fly * (3 - 2 * fly)
				if calm then fly = 1 end
				Theme.ScaleOf(word).Scale = if calm then 1 elseif a < 0.08 then 0.5 + 1.1 * (a / 0.08) else 1 + 0.6 * math.exp(-(a - 0.08) / 0.12)
				word.Position = UDim2.fromOffset(W - edge, H * (0.5 + 0.32 * fly))
				word.Rotation = -8 * (1 - fly)
				if fly >= 0.5 and bang then
					bang = false
					setWord(reached, false)
				end
			end
			tint.BackgroundTransparency = if tint:GetAttribute("On") then 1 - tintTop * math.clamp(1 - a / 0.2, 0, 1) else 1
			if luckL then
				Theme.ScaleOf(luckL).Scale = if calm then 1 else 1 + 0.15 * math.clamp(1 - a / 0.12, 0, 1)
			end
			-- the count
			if shown ~= to then
				local u = math.clamp((t - countT) / 0.5, 0, 1)
				local n = if u >= 1 or (to == finalOdds and not honest) then to else math.floor(from + (to - from) * (1 - (1 - u) ^ 3))
				if n ~= shown then
					shown = n
					oddsL.Text = "[1 in " .. numText(n) .. "]"
				end
			elseif not dinged then
				dinged = true
				Theme.Sound("luck_tick", (mod and mod.Note and mod.Note[reached]) or 1, 1.2)
			end
			if egg and eggScale then
				eggScale.Scale = math.max(0.05, (if mod then (mod.ScaleAt(plan, t, if calm then 0 else 0.6)) else 1) * (if t < 0 then 1 + t else 1))
				egg.Rotation = if cracked > 0 then (5 + 3 * cracked) * math.sin(t * 40) else 0
			end
			if settled and t >= math.min(plan.burst, hatchAt) then break end
			RunService.RenderStepped:Wait()
		end
		setRate(1)
		if layer.Parent and not (live and live.dead) then
			-- however it ended: the true size and the true odds
			if reached < z then grow(z, now()) end
			shown, to = finalOdds, finalOdds
			oddsL.Text = "[1 in " .. numText(finalOdds) .. "]"
			local sp = type(result.pet) == "table" and Config.Species[result.pet.s]
			local wait1, core = 0.1, 0
			if live and mod and mod.HatchTiming then
				wait1, core = mod.HatchTiming(sp and sp.rarity, z)
			end
			if core > 0 then
				white(parent, if calm then 0.2 else 0.7, 0.03, 0.18) -- a short blink, the big white comes with the monster
			else
				white(parent, if calm then 0.45 else 0.96, 0.11, if calm then 0.5 else 0.26) -- gone in time to see the pieces fly
			end
			stage(ctx, "hatch", result)
			Theme.Sound("egg_hatch")
			if live then
				local t0 = os.clock()
				skip = false
				while layer.Parent and not live.dead and os.clock() - t0 < wait1 and not (skip and core > 0) do
					if core > 0 and os.clock() - t0 >= core then
						core = 0
						white(parent, if calm then 0.45 else 0.96, 0.13, if calm then 0.5 else 0.32)
						Theme.Sound("egg_burst", 1.1, 1.3)
					end
					RunService.RenderStepped:Wait()
				end
				if core > 0 and skip then white(parent, if calm then 0.45 else 0.96, 0.06, 0.4) end
			end
			if egg then
				-- no 3D scene: eight ink-edged bars jump out of the 2D egg
				local bars = {}
				for i = 1, 8 do
					local f = New("Frame", { Name = "BurstBar", BackgroundColor3 = if i % 2 == 0 then color else hex("fff8e2"), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(H * 0.16, H * 0.035), Rotation = i * 45, ZIndex = 40, Parent = parent })
					Theme.Stroke(f, 3, hex("110c1a"), true)
					local an = math.rad(i * 45)
					Theme.Tween(f, 0.3, { Position = UDim2.new(0.5, math.cos(an) * H * 0.42, 0.5, math.sin(an) * H * 0.42), Size = UDim2.fromOffset(H * 0.05, 2) })
					table.insert(bars, f)
				end
				task.delay(0.32, function()
					for _, f in ipairs(bars) do f:Destroy() end
				end)
			end
		end
	end
	end)

	skip = true
	layer:Destroy()
	if not okBody then
		error(errBody, 0)
	end
end

return Dice
