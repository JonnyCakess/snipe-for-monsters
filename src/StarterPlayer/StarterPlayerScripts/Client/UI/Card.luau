-- Snipe for Monsters :: catch flow part 2 — the reveal overlay (SFA style, over the 3D world).
-- Card.Show(parent, result, ctx) yields until the player taps (or ~3.5 s pass).
-- The monster model itself is staged in the world via ctx.Stage("reveal", result); if no ctx.Stage exists a
-- spinning thumbnail is drawn in the middle instead. init.luau shows the "YOU CAUGHT" banner afterwards.
-- v3 (SFA): letterbox bars + "CLICK TO CONTINUE"; name in CAPS at the top (mutation word coloured, rest white),
-- rarity + odds as candy pills in the rarity's colour, "+$X/s" and the size word in its colour at the bottom.
-- v19: every word has a two-layer outline in its OWN dark hue (name = rarity hue, income = green, size = size colour).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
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

-- big centred line: the word, its outline in `ink` and a second dark copy just below (chunky). Returns (holder, label);
-- the holder is what pops. rich = rich text for the front copy
local function line(parent: Instance, name: string, text: string, w: number, h: number, y: number, max: number, color: Color3,
	seq: ColorSequence?, ink: Color3?, z: number, rich: string?): (Frame, TextLabel)
	local f = New("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, y), ZIndex = z, Parent = parent })
	local t = Gloss.Title({ Name = name, Text = text, Size = UDim2.fromScale(1, 1), Position = UDim2.new(), Max = max, TextStroke = math.clamp(max / 10, 2.5, 6),
		Ink = ink or Theme.Ink, TextColor = if seq then Color3.new(1, 1, 1) else color, ZIndex = z, Parent = f })
	if seq then
		local g = Instance.new("UIGradient")
		g.Color = seq
		g.Rotation = 90
		g.Parent = t
	end
	if rich then
		-- only the front copy: the dark copy below stays one colour
		t.RichText = true
		local dark = f:FindFirstChild("LabelDepth")
		t.Text = rich
		if dark then (dark :: TextLabel).Text = text end
	end
	return f, t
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
	local show: any = nil -- the live egg show: the words land on the times of the monster
	if ctx and type(ctx.Stage) == "function" and (type(ctx.HasStage) ~= "function" or ctx.HasStage()) then
		local ok, err = pcall(ctx.Stage, "reveal", result)
		if not ok then warn("[UI] Stage 'reveal' failed:", err) end
		staged = true
		local okS, mod = pcall(function()
			return require(script.Parent.Parent:WaitForChild("EggShow", 1)) :: any
		end)
		show = if okS and mod and mod.Current and mod.Current.revT then mod.Current else nil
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
	local tier = Gloss.Tier()
	-- (v27: a staged monster stands in front of the egg show's own light rays)
	local nRays = if tier == "OFF" or staged then 0 elseif huge then 12 else 9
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
	local plain = string.upper(sp.name or "?")
	local rich = Kit.RichEscape(plain)
	if p.m > 1 and mut and mut.name then
		local word = string.upper(mut.name)
		local mw = Kit.RichEscape(word)
		if Kit.IsRainbowMut(p.m) then
			rich = Kit.RainbowRich(mw) .. " " .. rich
		else
			rich = '<font color="#' .. Kit.MutHex(p.m) .. '">' .. mw .. "</font> " .. rich
		end
		plain = word .. " " .. plain
	end
	local rarPaint: any = Gloss.Colors.Rarity[rar and rar.name or ""] or rcolor
	local ink = Gloss.Ink(rarPaint)
	local nameMax = math.floor(math.clamp(H * 0.1, 40, 74))
	local nameY = barTopH + 8 + nameMax * 0.5
	local nameL = line(overlay, "Name", plain, tw, nameMax + 12, nameY, nameMax, Color3.new(1, 1, 1), nil, ink, 6, rich)
	-- rarity word (mixed case) on a pill in the rarity colour; the top rarities keep their gradient
	local rarMax = math.floor(nameMax * 0.5)
	local pillH = rarMax + 12
	local rarName = tostring(rar and rar.name or "Common")
	local pillY = nameY + nameMax * 0.5 + 12 + pillH * 0.5
	local rarPill = Gloss.Pill({ Name = "Rarity", Parent = overlay, Size = UDim2.fromOffset(Theme.TextWidth(rarName, rarMax) + pillH * 1.1, pillH), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, pillY), Color = rarPaint, Text = rarName, Max = rarMax, TextStroke = math.max(2.5, rarMax / 10), ZIndex = 5 })
	if rar and (rar.rainbow or rar.color2) then
		local g = rarPill.Holder:FindFirstChildOfClass("UIGradient")
		if g then
			g.Color = if rar.rainbow then Theme.RainbowSeq() else ColorSequence.new(rar.color, rar.color2)
			g.Rotation = 0
		end
	end
	-- v13: "1 in 48,200" (gold from 1 in 1,000 up = a lucky catch)
	local oddsTxt = "1 in " .. (if odds < 1e9 then Theme.Commas(odds) else Config.Format(odds))
	local oSize = math.floor(rarMax * 0.78)
	local oH = oSize + 10
	local oddsPill = Gloss.Pill({ Name = "OddsChip", Parent = overlay, Size = UDim2.fromOffset(Theme.TextWidth(oddsTxt, oSize) + oH, oH), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, pillY + pillH * 0.5 + 8 + oH * 0.5), Color = if odds >= 1000 then "gold" else "indigo", Text = oddsTxt, Max = oSize, ZIndex = 5 })
	-- bottom: size word above the bar, income above it
	local bottomY = H - barBotH - 6
	local sizeL: Frame? = nil
	if p.z > 1 then
		local sd = Config.Sizes and Config.Sizes[p.z]
		local word = string.upper(sd and sd.name or "BIG")
		local sMax = math.floor(math.clamp(H * 0.1, 40, 76))
		local c3, seq, rainbow = Kit.SizeStyle(p.z)
		sizeL = line(overlay, "Size", word, tw, sMax + 10, bottomY - (sMax + 10) / 2, sMax, if rainbow then Color3.new(1, 1, 1) else c3,
			if rainbow then nil else seq, Gloss.Ink(c3), 6, if rainbow then Kit.RainbowRich(word) else nil)
		bottomY -= sMax + 6
	end
	local okI, income = pcall(Config.PetIncome, p)
	local incMax = math.floor(math.clamp(H * 0.065, 26, 46))
	local incL = line(overlay, "Income", "+" .. Config.Money(if okI and income then income else 0) .. "/s", tw, incMax + 8, bottomY - (incMax + 8) / 2, incMax,
		Color3.new(1, 1, 1), ColorSequence.new(hex("f2ffd8"), hex("7dff5a")), Gloss.Ink("green"), 6)
	bottomY -= incMax + 8
	-- one after the other, each one slams down: the name when the monster hits the ground, rarity and odds behind it, the size
	-- (or the money) with its roar
	local T = if show then show.revT else { land = 0.15, roar = 0.62 }
	local slams: { any } = {}
	local function slam(o: any, at: number, from: number, sound: string?, pitch: number?)
		local s = Theme.ScaleOf(o)
		o.Visible = false
		table.insert(slams, { o = o, s = s, at = at, from = from, sound = sound, pitch = pitch })
	end
	if tier ~= "OFF" and not (show and show.calm) then
		local gap = (T.roar - T.land) / 3
		slam(nameL, T.land, math.clamp(W * 0.94 / math.max(1, Theme.TextWidth(plain, nameMax)), 1.3, 2.4)) -- (a long name stays on the screen)
		slam(rarPill.Holder, T.land + gap, 1.6, "luck_tick", 1)
		slam(oddsPill.Holder, T.land + 2 * gap, 1.6, "luck_tick", 1.26)
		if sizeL then
			slam(sizeL, T.roar, 2.4, "luck_tick", 1.5)
		end
		slam(incL, T.roar + (if sizeL then 0.16 else 0), 2.2, "cash", 1)
	end

	-- where it went (small)
	if result.where == "sold" then
		task.delay(0.5, Theme.Sound, "cash") -- backpack full: auto-sold
		line(overlay, "Where", "BACKPACK FULL! SOLD FOR " .. string.upper(Config.Money(tonumber(result.soldFor) or 0)), tw, 28, bottomY - 14, 22,
			Theme.GoldText, nil, Gloss.Ink("gold"), 6)
	elseif result.where == "bag" then
		-- the pen is full: this monster earns nothing yet, say where it is and what to do
		line(overlay, "Where", if result.better then "PEN FULL! OPEN PETS AND PRESS EQUIP BEST" else "PEN FULL! PUT IN YOUR BACKPACK", tw, 28,
			bottomY - 14, 22, Theme.GoldText, nil, Gloss.Ink("gold"), 6)
	end
	local tagLabel: TextLabel? = nil

	------------------------------------------------------------------ animation loop
	local t0 = os.clock()
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		for i, r in ipairs(rays) do
			r.Rotation = t * 18 + (i - 1) * (180 / #rays)
		end
		for i = #slams, 1, -1 do
			local q = slams[i]
			local a = t - q.at
			if a >= 0 then
				if not q.o.Visible then
					q.o.Visible = true
					if q.sound then
						Theme.Sound(q.sound, q.pitch, 1.6)
					end
				end
				-- big and falling for 0.09 s, a little too small, then its size
				q.s.Scale = if a < 0.09 then q.from + (0.88 - q.from) * (a / 0.09) ^ 1.6 else 1 - 0.12 * math.exp(-(a - 0.09) / 0.05) * math.cos((a - 0.09) * 30)
				if a > 0.45 then
					q.s.Scale = 1
					table.remove(slams, i)
				end
			end
		end
		if tagLabel and tagLabel.Visible and t > 0.9 then
			tagLabel.Rotation = -8 + math.sin(t * 3) * 3
		end
	end)

	if big then
		if tier ~= "OFF" then confetti(overlay, (if huge then 48 else 28) // (if tier == "LITE" then 2 else 1)) end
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
