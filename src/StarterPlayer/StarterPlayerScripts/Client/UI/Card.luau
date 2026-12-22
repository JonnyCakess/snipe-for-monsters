-- Snipe for Monsters :: catch flow part 2 — the reveal overlay (SFA style, over the 3D world).
-- Card.Show(parent, result, ctx) yields until the player taps (or ~3.5 s pass).
-- The monster model itself is staged in the world via ctx.Stage("reveal", result); if no ctx.Stage exists a
-- spinning thumbnail is drawn in the middle instead. init.luau shows the "YOU CAUGHT" banner afterwards.
-- v3 (SFA): letterbox bars + "CLICK TO CONTINUE"; name in CAPS at the top (mutation word coloured, rest white),
-- rarity mixed case in rarity colour, "+$X/s" and the size word in its colour at the bottom.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Dice = require(script.Parent:WaitForChild("Dice"))

local New = Theme.New
local Card = {}

local AUTO_CLOSE = 5
local CONFETTI = { "ff4d5e", "ffe066", "72e86d", "63c8ff", "c58bff", "ff9de2", "ffffff" }

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local function confetti(layer: Instance, count: number)
	for _ = 1, count do
		local c = hex(CONFETTI[math.random(1, #CONFETTI)])
		local f = New("Frame", {
			Name = "Confetti",
			BackgroundColor3 = c,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(math.random(), 0, 0, -20 - math.random(0, 200)),
			Size = UDim2.fromOffset(math.random(8, 14), math.random(10, 18)),
			Rotation = math.random(0, 360),
			ZIndex = 3,
			Parent = layer,
		})
		local t = 1.8 + math.random() * 1.6
		Theme.Tween(f, t, {
			Position = UDim2.new(f.Position.X.Scale + (math.random() - 0.5) * 0.3, 0, 1.1, 0),
			Rotation = f.Rotation + math.random(-600, 600),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(t + 0.05, function()
			f:Destroy()
		end)
	end
end

local function rarityOf(sp: any): (any, number)
	local r = tonumber(sp and sp.rarity) or 1
	local rar = Config.Rarities[r] or Config.Rarities[1]
	return rar, r
end

-- big centred line of text with an optional gradient
local function line(parent: Instance, name: string, text: string, w: number, h: number, y: number, max: number, color: Color3,
	seq: ColorSequence?, strokeColor: Color3?, z: number): TextLabel
	local t = Theme.Text({ Name = name, Text = text, Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, y), Max = max, Stroke = math.clamp(max / 11, 3, 6), StrokeColor = strokeColor or hex("1a1020"),
		Color = if seq then Color3.new(1, 1, 1) else color, ZIndex = z, Parent = parent })
	if seq then
		local g = Instance.new("UIGradient")
		g.Color = seq
		g.Rotation = 90
		g.Parent = t
	end
	return t
end

function Card.Show(parent: Instance, result: any, ctx: any)
	if type(result) ~= "table" then return end
	local p = result.pet
	if type(p) ~= "table" or not Config.Species[p.s] then
		return
	end
	p.z = tonumber(p.z) or 1
	p.m = tonumber(p.m) or 1
	local sp = Config.Species[p.s]
	local rar, rIdx = rarityOf(sp)
	local rcolor: Color3 = (rar and rar.color) or Color3.new(1, 1, 1)
	local okO, odds = pcall(function()
		return tonumber(result.odds) or Config.Odds(p)
	end)
	odds = if okO and odds then odds else 1
	local big = (result.tag ~= nil) or odds >= 1000 or rIdx >= 5 or p.m > 1
	local huge = odds >= 10000 or rIdx >= 7

	local W = (ctx and tonumber(ctx.W)) or 1000
	local H = (ctx and tonumber(ctx.H)) or 560

	local staged = false
	if ctx and type(ctx.Stage) == "function" and (type(ctx.HasStage) ~= "function" or ctx.HasStage()) then
		local ok, err = pcall(ctx.Stage, "reveal", result)
		if not ok then warn("[UI] Stage 'reveal' failed:", err) end
		staged = true
	end

	local overlay = New("TextButton", {
		Name = "CardOverlay",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.fromRGB(8, 6, 20),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
		Parent = parent,
	})
	Theme.Tween(overlay, 0.2, { BackgroundTransparency = if staged then 0.94 else 0.6 })
	local topInset = (ctx and tonumber(ctx.topInset)) or 0
	local barTopH = math.floor(math.max(topInset, math.clamp(H * 0.08, 34, 70)))
	local barBotH = math.floor(math.clamp(H * 0.12, 48, 90))
	Dice.Letterbox(overlay, W, H, "CLICK TO CONTINUE", 20, topInset)

	------------------------------------------------------------------ rays (semi-transparent, centre)
	local centre = New("Frame", { Name = "Centre", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), ZIndex = 2, Parent = overlay })
	local rays = {}
	local nRays = if huge then 12 else 9
	local rayLen = math.floor(math.max(W, H) * 1.1)
	-- v13 (VFX colour language): Epic+ rays take the rarity colour ("withhold, then spend"); commons stay white.
	-- The glow discs are only for the 2D card: with the monster staged in the world this overlay is IN FRONT of it, so
	-- discs would wash it out (Grade.Spotlight lights it instead) and the rays keep the middle clear.
	local rayCol = if rIdx >= 4 then rcolor:Lerp(Color3.new(1, 1, 1), 0.45) else Color3.new(1, 1, 1)
	if rIdx >= 4 and not staged then
		-- radial falloff faked with 3 stacked discs (UIGradient is linear only)
		local base = if huge then 0.8 else 0.86
		for k, f in ipairs({ 0.66, 0.46, 0.28 }) do
			local d = math.floor(H * f)
			local glow = New("Frame", { Name = "Glow" .. k, BackgroundColor3 = rcolor:Lerp(Color3.new(1, 1, 1), 0.25 + 0.15 * k),
				BackgroundTransparency = base - 0.04 * k, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(d, d), ZIndex = 2, Parent = overlay })
			Theme.Corner(glow, UDim.new(1, 0))
			Theme.Pop(glow, 0.45 + 0.08 * k, 0.2)
		end
	end
	for i = 1, nRays do
		local r = New("Frame", {
			Name = "Ray",
			BackgroundColor3 = rayCol,
			Rotation = (i - 1) * (180 / nRays),
			BackgroundTransparency = if big then 0.7 else 0.82,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(math.floor(H * 0.1), rayLen),
			ZIndex = 2,
			Parent = centre,
		})
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new(if staged then {
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.25),
			NumberSequenceKeypoint.new(0.4, 1),
			NumberSequenceKeypoint.new(0.6, 1),
			NumberSequenceKeypoint.new(0.7, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		} else {
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, 0.2),
			NumberSequenceKeypoint.new(0.5, 0.6),
			NumberSequenceKeypoint.new(0.6, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = r
		rays[i] = r
	end

	if not staged then
		local ts = math.floor(math.clamp(H * 0.38, 140, 260))
		Thumbs.Make({ Parent = overlay, s = p.s, m = p.m, spin = true, Size = UDim2.fromOffset(ts, ts),
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4 })
	end

	------------------------------------------------------------------ text
	local tw = math.min(W - 30, 1000)
	-- top: "SILVER LION" (mutation word coloured, rest white with dark stroke)
	local mut = Config.Mutations and Config.Mutations[p.m]
	local baseName = Kit.RichEscape(string.upper(sp.name or "?"))
	local rich = baseName
	if p.m > 1 and mut and mut.name then
		local mw = Kit.RichEscape(string.upper(mut.name))
		if Kit.IsRainbowMut(p.m) then
			rich = Kit.RainbowRich(mw) .. " " .. baseName
		else
			rich = '<font color="#' .. Kit.MutHex(p.m) .. '">' .. mw .. "</font> " .. baseName
		end
	end
	local nameMax = math.floor(math.clamp(H * 0.09, 36, 68))
	local nameY = barTopH + 8 + nameMax * 0.5
	local nameL = line(overlay, "Name", "", tw, nameMax + 12, nameY, nameMax, Color3.new(1, 1, 1), nil, hex("1a1020"), 6)
	nameL.RichText = true
	nameL.Text = rich
	-- rarity word (mixed case) in rarity colour
	local rarMax = math.floor(nameMax * 0.5)
	local rarL = line(overlay, "Rarity", tostring(rar and rar.name or "Common"), tw, rarMax + 8, nameY + nameMax * 0.5 + rarMax * 0.7, rarMax, rcolor, nil, nil, 6)
	pcall(Theme.ApplyRarity, rarL, rIdx)
	-- v13: "1 in 48,200" chip under the rarity word (dark glass pill; gold text from 1 in 1,000 up = a lucky catch)
	local oddsTxt = "1 in " .. (if odds < 1e9 then Theme.Commas(odds) else Config.Format(odds))
	local oSize = math.floor(rarMax * 0.8)
	local oW = Theme.TextWidth(oddsTxt, oSize) + 28
	local oy = nameY + nameMax * 0.5 + rarMax * 0.7 + rarMax * 0.5 + oSize * 0.5 + 10
	local chip = New("Frame", { Name = "OddsChip", BackgroundColor3 = Color3.fromHex("0e1120"), BackgroundTransparency = 0.3, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, oy), Size = UDim2.fromOffset(oW, oSize + 10), ZIndex = 5, Parent = overlay })
	Theme.Corner(chip, UDim.new(1, 0))
	local cs = Theme.Stroke(chip, 1.5, Color3.new(1, 1, 1), true)
	cs.Transparency = 0.75
	Theme.Text({ Name = "Odds", Text = oddsTxt, Size = UDim2.new(1, -14, 1, -6), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		Max = oSize, Stroke = 2, Color = if odds >= 1000 then Theme.GoldText else Theme.White, ZIndex = 6, Parent = chip })
	Theme.Pop(chip, 0.4, 0.3)
	-- bottom: size word above the bar, income above it
	local bottomY = H - barBotH - 6
	local sizeL: TextLabel? = nil
	if p.z > 1 then
		local sd = Config.Sizes and Config.Sizes[p.z]
		local word = string.upper(sd and sd.name or "BIG")
		local sMax = math.floor(math.clamp(H * 0.09, 36, 70))
		local c3, seq, rainbow = Kit.SizeStyle(p.z)
		sizeL = line(overlay, "Size", word, tw, sMax + 10, bottomY - (sMax + 10) / 2, sMax, c3, if rainbow then nil else seq, hex("10142a"), 6)
		if rainbow and sizeL then
			sizeL.RichText = true
			sizeL.Text = Kit.RainbowRich(word)
			sizeL.TextColor3 = Color3.new(1, 1, 1)
		end
		bottomY -= sMax + 6
	end
	local okI, income = pcall(Config.PetIncome, p)
	local incMax = math.floor(math.clamp(H * 0.06, 24, 44))
	local incL = line(overlay, "Income", "+" .. Config.Money(if okI and income then income else 0) .. "/s", tw, incMax + 8, bottomY - (incMax + 8) / 2, incMax,
		Color3.new(1, 1, 1), ColorSequence.new(hex("ffffff"), hex("9dff8a")), nil, 6)
	bottomY -= incMax + 8
	for _, o in ipairs({ nameL, rarL, incL, sizeL }) do
		if o then Theme.Pop(o, 0.4, 0.3) end
	end

	-- where it went (small)
	if result.where == "sold" then
		task.delay(0.5, Theme.Sound, "cash") -- backpack full: auto-sold
		line(overlay, "Where", "BACKPACK FULL! SOLD FOR " .. string.upper(Config.Money(tonumber(result.soldFor) or 0)), tw, 26, bottomY - 14, 20,
			Theme.GoldText, nil, nil, 6)
	elseif result.where == "bag" then
		-- the pen is full: this monster earns nothing yet, say where it is and what to do
		line(overlay, "Where", if result.better then "PEN FULL! OPEN PETS AND PRESS EQUIP BEST" else "PEN FULL! PUT IN YOUR BACKPACK", tw, 26,
			bottomY - 14, 20, Theme.GoldText, nil, nil, 6)
	end
	local tagLabel: TextLabel? = nil

	------------------------------------------------------------------ animation loop
	local t0 = os.clock()
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		for i, r in ipairs(rays) do
			r.Rotation = t * 18 + (i - 1) * (180 / #rays)
		end
		if tagLabel and tagLabel.Visible and t > 0.9 then
			tagLabel.Rotation = -8 + math.sin(t * 3) * 3
		end
	end)

	if big then
		confetti(overlay, if huge then 70 else 40)
		Theme.Sound(if huge then "reveal_epic" else "reveal_rare")
	else
		Theme.Sound("reveal")
	end

	------------------------------------------------------------------ close (tap or auto)
	local closed = false
	local doneEvent = Instance.new("BindableEvent")
	local function close()
		if closed then return end
		closed = true
		Theme.Sound("card_close")
		Theme.Tween(overlay, 0.15, { BackgroundTransparency = 1 })
		for _, ch in ipairs(overlay:GetDescendants()) do
			if ch:IsA("TextLabel") then
				Theme.Tween(ch, 0.15, { TextTransparency = 1 })
			elseif ch:IsA("UIStroke") then
				Theme.Tween(ch, 0.15, { Transparency = 1 })
			elseif ch:IsA("Frame") then
				Theme.Tween(ch, 0.15, { BackgroundTransparency = 1 })
			end
		end
		task.wait(0.16)
		conn:Disconnect()
		overlay:Destroy()
		doneEvent:Fire()
	end
	overlay.Activated:Connect(function()
		if os.clock() - t0 < 0.5 then return end
		task.spawn(close)
	end)
	local wait = if tagLabel then AUTO_CLOSE + 0.6 else AUTO_CLOSE
	task.delay(wait, function()
		task.spawn(close)
	end)
	-- safety: never block the roll queue forever if the gui is removed
	overlay.Destroying:Connect(function()
		if not closed then
			closed = true
			conn:Disconnect()
			doneEvent:Fire()
		end
	end)

	if not closed then
		doneEvent.Event:Wait()
	end
	doneEvent:Destroy()
end

return Card
