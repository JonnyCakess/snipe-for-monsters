-- Snipe for Monsters :: shared helpers for the menu windows (UI-MENUS). Nil-safe against Config changes.
-- v3: SFA window chrome (charcoal body, thick dark outline, coloured header with diagonal light stripes, title left,
-- red rounded-square X), dark section pills, rounded cards with sunburst rays, and glyph art built from frames
-- (money stacks, crosshair coin bundles, clovers, voxel dice, eggs, robux hex).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Store = require(script.Parent.Parent:WaitForChild("Store"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local New = Theme.New
local Kit = {}
Kit.Config = Config
Kit.Store = Store

local function hex(h: string): Color3
	return Color3.fromHex(h)
end
Kit.Hex = hex

-- SFA window look
Kit.Ink = hex("15161b")
Kit.Body = { hex("30333c"), hex("24262d") }
Kit.RowBg = { hex("3b3f4a"), hex("2c2f37") }
Kit.Slot = hex("1d1f25")
Kit.Dark = hex("d3d8e0") -- secondary text (light, on the dark body)
if Gloss.On then -- v19: bright indigo instead of charcoal (same names, same meaning)
	local W = Gloss.Colors.Window
	Kit.Ink = Theme.Ink
	Kit.Body, Kit.RowBg, Kit.Slot, Kit.Dark = W.Body, W.Sub, W.Well[1], W.SubText
end
Kit.Purple = { hex("a46bff"), hex("6a32d6") }
Kit.PurpleDark = hex("3d1a7a")
Kit.Headers = {
	green = { hex("5fd95a"), hex("2c9a34") },
	red = { hex("ff6464"), hex("c42a2a") },
	blue = { hex("4fb2ff"), hex("1f63d6") },
	orange = { hex("ffc23a"), hex("f08a12") },
	purple = { hex("9a5cff"), hex("6a2fd6") },
	gold = { hex("ffd23a"), hex("f59a12") },
	grey = { hex("9aa6b4"), hex("5a6674") },
}

local DICE_FALLBACK = {
	{ name = "Normal", color = hex("ffffff"), pip = hex("16161d") },
	{ name = "Golden", color = hex("ffd23a"), pip = hex("16161d") },
	{ name = "Rainbow", color = hex("ff7ad9"), pip = hex("16161d") },
	{ name = "Void", color = hex("2a0b4a"), pip = hex("e8d4ff") },
	{ name = "Glitch", color = hex("00b36b"), pip = hex("d9fff0") },
}

-- voxel dice skins (top, bottom, pip, side) per Config.Dice type
Kit.DiceSkin = {
	{ "ffffff", "d9dee6", "1a1a22", "a9b1bd" },
	{ "ffd84a", "f0a010", "5a3200", "b86a00" },
	{ "ffffff", "ffffff", "2a1a3a", "b06ad8" },
	{ "a070ff", "5a22b8", "f0e4ff", "3a1280" },
	{ "6ff5d0", "1aa58a", "0a3a30", "0d6e5c" },
}
-- colour of the "x5" pop / title per dice type
Kit.DiceTint = { hex("ffffff"), hex("ffd23a"), hex("ff8ad8"), hex("b98aff"), hex("5ff0c0") }

----------------------------------------------------------------------------
-- formatting
----------------------------------------------------------------------------
function Kit.Fmt(n: number?): string
	local ok, s = pcall(Config.Format, tonumber(n) or 0)
	return if ok then s else tostring(n)
end

function Kit.Money(n: number?): string
	return "$" .. Kit.Fmt(n)
end

function Kit.Commas(n: number): string
	n = math.floor(n + 0.5)
	local out = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return out
end

function Kit.Now(): number
	local ok, t = pcall(Store.ServerNow)
	return if ok and t then t else os.time()
end

function Kit.Cash(): number
	local ok, v = pcall(Store.Cash)
	return if ok and tonumber(v) then v else 0
end

----------------------------------------------------------------------------
-- data (defensive)
----------------------------------------------------------------------------
function Kit.Rarity(r: number?): any
	return Config.Rarities[tonumber(r) or 1] or Config.Rarities[1] or { name = "Common", color = Color3.new(1, 1, 1) }
end

function Kit.RarityColor(r: number?): Color3
	local rar = Kit.Rarity(r)
	return if typeof(rar.color) == "Color3" then rar.color else Color3.new(1, 1, 1)
end

-- colour a label by rarity (Eternal rainbow, Cosmic gradient, Secret black with white stroke)
function Kit.RarityLabel(label: TextLabel, r: number?)
	local ok = pcall(Theme.ApplyRarity, label, tonumber(r) or 1)
	if not ok then label.TextColor3 = Kit.RarityColor(r) end
end

function Kit.SpeciesPer(): number
	local n = tonumber(Config.SpeciesPerBiome)
	if n then return n end
	if #Config.Biomes > 0 then
		return math.max(1, math.floor(#Config.Species / #Config.Biomes))
	end
	return 6
end

function Kit.SpeciesIndex(b: number, slot: number): number
	return (b - 1) * Kit.SpeciesPer() + slot
end

function Kit.DiceDef(t: number): any
	return (Config.Dice and Config.Dice[t]) or DICE_FALLBACK[t] or DICE_FALLBACK[1]
end

function Kit.GunDice(i: number): { number }
	if type(Config.GunDice) == "function" then
		local ok, list = pcall(Config.GunDice, i)
		if ok and type(list) == "table" then return list end
	end
	local g = Config.Guns[i]
	if not g then return {} end
	if type(g.dice) == "table" then return g.dice end
	local out = {}
	for _ = 1, tonumber(g.dice) or 1 do
		table.insert(out, tonumber(g.diceType) or 1)
	end
	return out
end

function Kit.GunRarity(i: number): number
	local g = Config.Guns[i]
	if g and tonumber(g.rarity) then return tonumber(g.rarity) :: number end
	return math.clamp(math.ceil(i / 4), 1, math.max(1, #Config.Rarities))
end

function Kit.GunScope(i: number): boolean
	local g = Config.Guns[i]
	if not g then return false end
	if g.scope ~= nil then return g.scope == true end
	return (tonumber(g.zoom) or 0) > 3
end

function Kit.Income(p: any): number
	local ok, v = pcall(Config.PetIncome, p)
	return if ok and tonumber(v) then v else 0
end

function Kit.SellPrice(p: any): number
	local ok, v = pcall(Config.SellPrice, p)
	return if ok and tonumber(v) then v else 0
end

function Kit.ValidPet(p: any): boolean
	return type(p) == "table" and Config.Species[p.s] ~= nil
end

function Kit.SizeName(z: number?): string
	local d = Config.Sizes and Config.Sizes[tonumber(z) or 1]
	return string.upper(d and d.name or "NORMAL")
end

function Kit.MutName(m: number?): string
	local d = Config.Mutations and Config.Mutations[tonumber(m) or 1]
	return string.upper(d and d.name or "NORMAL")
end

function Kit.MutColor(m: number?): Color3
	local d = Config.Mutations and Config.Mutations[tonumber(m) or 1]
	return if d and typeof(d.color) == "Color3" then d.color else Color3.new(1, 1, 1)
end

-- SFA size word colours: BIG green, LARGE blue, HUGE purple, MASSIVE gold, GIGANTIC red, COLOSSAL/TITANIC rainbow
local SIZE_COL = {
	big = { "b8ff7a", "35c42a" },
	large = { "9fe3ff", "2f7bff" },
	huge = { "e6b0ff", "9a3cf0" },
	massive = { "fff27a", "ffb21a" },
	gigantic = { "ff9a9a", "e8202f" },
}
-- returns (solid colour, ColorSequence? gradient, rainbow?)
function Kit.SizeStyle(z: number?): (Color3, ColorSequence?, boolean)
	local d = Config.Sizes and Config.Sizes[tonumber(z) or 1]
	local n = string.lower(tostring(d and d.name or ""))
	if n == "colossal" or n == "titanic" then
		return hex("ff7ad9"), Theme.RainbowSeq(), true
	end
	local s = SIZE_COL[n]
	if s then
		return hex(s[2]), ColorSequence.new(hex(s[1]), hex(s[2])), false
	end
	return hex("ffe066"), nil, false
end

-- mutation word colour (solid, for tiny caps / rich text)
local MUT_HEX = { silver = "d6dde6", gold = "ffc93a", ruby = "ff3b6b", rainbow = "ff7ad9", frost = "8fe3ff", galaxy = "a67bff" }
function Kit.MutHex(m: number?): string
	local d = Config.Mutations and Config.Mutations[tonumber(m) or 1]
	local n = string.lower(tostring(d and d.name or ""))
	if MUT_HEX[n] then return MUT_HEX[n] end
	local c = Kit.MutColor(m)
	return c:ToHex()
end

function Kit.IsRainbowMut(m: number?): boolean
	return string.lower(Kit.MutName(m)) == "rainbow"
end

-- per-letter rainbow rich text
local RAINBOW_HEX = { "ff5f6d", "ffa94d", "ffe14d", "7cff6b", "4fc3ff", "8a7bff", "e46bff" }
function Kit.RainbowRich(text: string): string
	local out = {}
	local i = 0
	for _, cp in utf8.codes(text) do
		local ch = utf8.char(cp)
		if ch == " " then
			table.insert(out, ch)
		else
			i += 1
			table.insert(out, '<font color="#' .. RAINBOW_HEX[((i - 1) % #RAINBOW_HEX) + 1] .. '">' .. ch .. "</font>")
		end
	end
	return table.concat(out)
end

function Kit.RichEscape(s: string): string
	return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

function Kit.SortedBag(snap: any, desc: boolean): { any }
	local list = {}
	if type(snap.bag) == "table" then
		for _, p in ipairs(snap.bag) do
			if Kit.ValidPet(p) then table.insert(list, p) end
		end
	end
	table.sort(list, function(a, b)
		local ia, ib = Kit.Income(a), Kit.Income(b)
		if ia == ib then return (tonumber(a.id) or 0) < (tonumber(b.id) or 0) end
		if desc then return ia > ib end
		return ia < ib
	end)
	return list
end

function Kit.Unlocked(snap: any): number
	local range = tonumber(snap.range) or 0
	local n = 0
	for b, bi in ipairs(Config.Biomes) do
		if range >= (tonumber(bi.range) or 0) then n = b else break end
	end
	return math.max(n, tonumber(snap.unlocked) or 0)
end

function Kit.Caught(snap: any, s: number): boolean
	local idx = snap.idx
	if type(idx) ~= "table" then return false end
	local ok, key = pcall(Config.IdxKey, s)
	local v = idx[if ok then key else "s" .. s]
	return v ~= nil and v ~= false and v ~= 0
end

function Kit.IndexBonusText(b: number): string
	local biome = Config.Biomes[b]
	if biome and type(biome.reward) == "string" then return biome.reward end
	local pct = tonumber(biome and biome.bonus) or tonumber(Config.IndexBonus) or 0.15
	if pct < 1 then pct *= 100 end
	return "+" .. math.floor(pct + 0.5) .. "% Cash"
end

----------------------------------------------------------------------------
-- primitive pieces
----------------------------------------------------------------------------
function Kit.Text(opts: { [string]: any }): TextLabel
	return Theme.Text(opts)
end

-- plain rounded frame. opts: Color | Top+Bottom | Rainbow, Radius, Stroke, StrokeColor, Transparency
function Kit.Box(parent: Instance?, size: UDim2, pos: UDim2?, z: number, opts: { [string]: any }?): Frame
	local o = opts or {}
	local f = New("Frame", {
		Name = o.Name or "Box",
		BackgroundColor3 = o.Color or Color3.new(1, 1, 1),
		BackgroundTransparency = o.Transparency or 0,
		BorderSizePixel = 0,
		Size = size,
		Position = pos or UDim2.new(),
		AnchorPoint = o.Anchor or Vector2.zero,
		LayoutOrder = o.Order or 0,
		Rotation = o.Rotation or 0,
		ZIndex = z,
	})
	if o.Radius ~= false then
		local r = o.Radius
		Theme.Corner(f, if typeof(r) == "UDim" then r else UDim.new(0, r or 10))
	end
	if (o.Stroke or 0) > 0 then
		local sc = o.StrokeColor
		if not sc then -- v19: the outline is a dark version of the fill
			local fillC = o.Bottom or o.Color
			sc = if Gloss.On and fillC and not o.Rainbow and (o.Transparency or 0) < 0.5 then Gloss.Ink(fillC) else Kit.Ink
		end
		Theme.Stroke(f, o.Stroke, sc, true)
	end
	if o.Rainbow then
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Color = Theme.RainbowSeq()
		g.Rotation = o.GradRot or 0
		g.Parent = f
	elseif o.Top and o.Bottom then
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		Theme.Gradient(f, o.Top, o.Bottom, o.GradRot or 90)
	end
	if parent then f.Parent = parent end
	return f
end

-- diagonal light stripes over a header
function Kit.Stripes(parent: Instance, z: number, radius: number?)
	local ov = New("Frame", { Name = "Stripes", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
		ZIndex = z, Parent = parent })
	Theme.Corner(ov, radius or 16)
	local g = Instance.new("UIGradient")
	g.Rotation = -62
	local e = 0.002
	local pts = { { 0, 1 } }
	for _, s in ipairs({ { 0.40, 0.47 }, { 0.51, 0.54 }, { 0.66, 0.74 }, { 0.78, 0.81 } }) do
		table.insert(pts, { s[1], 1 })
		table.insert(pts, { s[1] + e, 0.84 })
		table.insert(pts, { s[2], 0.84 })
		table.insert(pts, { s[2] + e, 1 })
	end
	table.insert(pts, { 1, 1 })
	local kps = {}
	for _, p in ipairs(pts) do
		table.insert(kps, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	g.Transparency = NumberSequence.new(kps)
	g.Parent = ov
	return ov
end

-- sunburst rays (inside a clipping inset frame so the card's rounded corners stay clean)
function Kit.Rays(parent: Instance, z: number, n: number?, alpha: number?, color: Color3?)
	local clip = New("Frame", { Name = "RayClip", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(5, 5),
		Size = UDim2.new(1, -10, 1, -10), ZIndex = z, Parent = parent })
	local count = n or 8
	for i = 1, count do
		local r = New("Frame", { Name = "Ray", BackgroundColor3 = color or Color3.new(1, 1, 1), BackgroundTransparency = alpha or 0.84, BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.new(0.16, 0, 3, 0),
			Rotation = (i - 1) * (180 / count), ZIndex = z, Parent = clip })
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.35, 0.3),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(0.65, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = r
	end
	return clip
end

-- SFA card: rounded, thick dark border, vertical gradient (or rainbow), optional sunburst
-- opts: Top, Bottom | Rainbow, Rays (bool), Stroke, StrokeColor, Radius, Order, Name
function Kit.Card(parent: Instance?, size: UDim2, pos: UDim2?, z: number, opts: { [string]: any }?): Frame
	local o = opts or {}
	if Gloss.On then
		local W = Gloss.Colors.Window
		local top, bottom = Gloss.Lift(o.Top or W.Sub[1]), Gloss.Lift(o.Bottom or W.Sub[2])
		local card = Kit.Box(nil, size, pos, z, { Name = o.Name or "Card", Radius = o.Radius or 16, Stroke = math.min(o.Stroke or 3, 3), StrokeColor = o.StrokeColor,
			Top = top, Bottom = bottom, Rainbow = o.Rainbow, GradRot = o.GradRot, Order = o.Order, Anchor = o.Anchor })
		if o.Rays then Kit.Rays(card, z, o.RayCount, o.RayAlpha) end
		Gloss.Rim(card)
		if parent then card.Parent = parent end
		return card
	end
	local card = Kit.Box(nil, size, pos, z, {
		Name = o.Name or "Card", Radius = o.Radius or 12, Stroke = o.Stroke or 3.5, StrokeColor = o.StrokeColor or Kit.Ink,
		Top = o.Top or hex("4a4f5c"), Bottom = o.Bottom or hex("2c2f37"), Rainbow = o.Rainbow, GradRot = o.GradRot,
		Order = o.Order, Anchor = o.Anchor,
	})
	if o.Rays then
		Kit.Rays(card, z, o.RayCount, o.RayAlpha)
	end
	-- inner top gloss line
	local gl = New("Frame", { Name = "Gloss", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82, BorderSizePixel = 0,
		Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 3), ZIndex = z, Parent = card })
	Theme.Corner(gl, UDim.new(1, 0))
	if parent then card.Parent = parent end
	return card
end

-- dark rounded pill with white text (section headers, ODDS, LIMITED, amount pills)
function Kit.DarkPill(parent: Instance, text: string, size: UDim2, pos: UDim2?, z: number, opts: { [string]: any }?): (Frame, TextLabel)
	local o = opts or {}
	local f = Kit.Box(parent, size, pos, z, { Name = o.Name or "Pill", Radius = UDim.new(1, 0), Stroke = o.Stroke or 2.5,
		Top = if Gloss.On then (if o.Top then Gloss.Lift(o.Top) else hex("4a5cd0")) else (o.Top or hex("3a404c")),
		Bottom = if Gloss.On then (if o.Bottom then Gloss.Lift(o.Bottom) else hex("3545ac")) else (o.Bottom or hex("262a32")), Anchor = o.Anchor, Order = o.Order,
		Transparency = o.Transparency })
	if Gloss.On and (o.Transparency or 0) < 0.5 then Gloss.Rim(f, 1.5) end
	local l = Theme.Text({ Name = "Label", Text = text, Size = UDim2.new(1, -(o.PadX or 14), 1, -(o.PadY or 6)), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Max = o.Max or 18, Stroke = o.TextStroke or 2, Color = o.Color, ZIndex = z + 1, Parent = f })
	return f, l
end

-- centred dark section header pill inside a scroll ("Dice Upgrades")
function Kit.SectionPill(parent: Instance, text: string, order: number, z: number, width: number?): Frame
	local holder = New("Frame", { Name = "Section", BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 36), LayoutOrder = order, ZIndex = z, Parent = parent })
	local w = width or math.clamp(#text * 11 + 70, 150, 300)
	local pill = Kit.DarkPill(holder, text, UDim2.fromOffset(w, 30), UDim2.fromScale(0.5, 0.5), z, { Anchor = Vector2.new(0.5, 0.5), Max = 18,
		Top = hex("434a58"), Bottom = hex("2b3039"), Stroke = 2.5 })
	if Gloss.On then return holder end
	-- little slanted accent on the right end
	local acc = New("Frame", { Name = "Accent", BackgroundColor3 = hex("5a6272"), BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(10, 20), Rotation = 24, ZIndex = z + 1, Parent = pill })
	Theme.Corner(acc, 3)
	return holder
end

-- value tag pill ("Good Value" blue / "Most Value" rainbow / "New!" rainbow / other green)
function Kit.ValueTag(parent: Instance, text: string, size: UDim2, pos: UDim2, anchor: Vector2?, z: number): Frame
	local t = string.lower(text)
	local opts: { [string]: any } = { Name = "ValueTag", Radius = UDim.new(1, 0), Stroke = 2.5, Anchor = anchor }
	if string.find(t, "most") or string.find(t, "new") or string.find(t, "best") then
		opts.Rainbow = true
	elseif string.find(t, "good") then
		opts.Top, opts.Bottom = hex("6cc8ff"), hex("2a7ee8")
	elseif string.find(t, "great") then
		opts.Top, opts.Bottom = hex("8ff06a"), hex("2fae3a")
	else
		opts.Top, opts.Bottom = hex("ffd23a"), hex("f08a12")
	end
	local f = Kit.Box(parent, size, pos, z, opts)
	if Gloss.On then Gloss.Rim(f, 1.5) end
	Theme.Text({ Text = text, Size = UDim2.new(1, -10, 1, -4), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		Max = 16, Stroke = 2, ZIndex = z + 1, Parent = f })
	return f
end

----------------------------------------------------------------------------
-- glyph art (all in a square box, scale coordinates)
----------------------------------------------------------------------------
local function art(parent: Instance, size: number, pos: UDim2?, anchor: Vector2?, z: number, name: string, order: number?): Frame
	return New("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), Position = pos or UDim2.new(),
		AnchorPoint = anchor or Vector2.zero, LayoutOrder = order or 0, ZIndex = z, Parent = parent })
end

-- piece in 0..100 box coordinates
local function bit(a: Frame, x: number, y: number, w: number, h: number, z: number, opts: { [string]: any }): Frame
	return Kit.Box(a, UDim2.fromScale(w / 100, h / 100), UDim2.fromScale(x / 100, y / 100), z, opts)
end

-- Roblox "robux" hexagon-ish glyph (white by default)
function Kit.Robux(parent: Instance, size: number, pos: UDim2?, anchor: Vector2?, z: number, color: Color3?, order: number?): Frame
	local a = art(parent, size, pos, anchor, z, "Robux", order)
	local col = color or Color3.new(1, 1, 1)
	local ring = bit(a, 10, 10, 80, 80, z, { Radius = UDim.new(0.32, 0), Transparency = 1 })
	Theme.Stroke(ring, math.max(2, size * 0.15), col, true)
	local core = bit(a, 35, 35, 30, 30, z, { Radius = UDim.new(0.2, 0), Color = col })
	core.Rotation = 0
	-- dark outline around the whole glyph so it reads on green
	local out = bit(a, 2, 2, 96, 96, z - 1, { Radius = UDim.new(0.36, 0), Transparency = 1 })
	Theme.Stroke(out, math.max(1, size * 0.06), Kit.Ink, true)
	return a
end

-- green bill
local function bill(a: Frame, x: number, y: number, w: number, h: number, z: number, rot: number?)
	local b = bit(a, x, y, w, h, z, { Radius = UDim.new(0.18, 0), Stroke = 2, Top = hex("8ff06a"), Bottom = hex("2f9e34") })
	b.Rotation = rot or 0
	local inner = Kit.Box(b, UDim2.fromScale(0.8, 0.62), UDim2.fromScale(0.1, 0.19), z + 1, { Radius = UDim.new(0.2, 0), Color = hex("5fd35a") })
	local _ = inner
	local coin = Kit.Box(b, UDim2.fromScale(0.3, 0.7), UDim2.fromScale(0.5, 0.5), z + 2, { Radius = UDim.new(1, 0), Color = hex("c9ffb0"),
		Anchor = Vector2.new(0.5, 0.5) })
	Theme.Text({ Text = "$", Size = UDim2.fromScale(1, 1), Max = 40, Stroke = 0, Color = hex("2a7a2a"), ZIndex = z + 3, Parent = coin })
	return b
end

-- money stack glyph. tier 1 = one stack, 2 = two stacks, 3 = gold bag of cash, 4 = red chest of cash
function Kit.MoneyStack(parent: Instance, size: number, pos: UDim2?, anchor: Vector2?, z: number, tier: number?, order: number?): Frame
	local a = art(parent, size, pos, anchor, z, "MoneyStack", order)
	local t = math.clamp(tier or 1, 1, 4)
	if t == 1 then
		for i = 0, 3 do bill(a, 12, 58 - i * 9, 76, 30, z + i) end
	elseif t == 2 then
		for i = 0, 3 do bill(a, 2, 60 - i * 9, 60, 28, z + i) end
		for i = 0, 4 do bill(a, 38, 64 - i * 9, 60, 28, z + 5 + i) end
	elseif t == 3 then
		local bag = bit(a, 14, 34, 72, 62, z, { Radius = UDim.new(0.45, 0), Stroke = 2.5, Top = hex("ffe066"), Bottom = hex("e09a10") })
		local _ = bag
		bit(a, 36, 26, 28, 14, z + 1, { Radius = UDim.new(0.4, 0), Stroke = 2, Color = hex("c98a1a") })
		for i = 0, 2 do bill(a, 10 + i * 18, 8 + (i % 2) * 6, 44, 22, z + 2 + i, -20 + i * 20) end
		local s = bit(a, 38, 52, 24, 24, z + 6, { Radius = UDim.new(1, 0), Color = hex("fff3a6") })
		Theme.Text({ Text = "$", Size = UDim2.fromScale(1, 1), Max = 40, Stroke = 0, Color = hex("a86a00"), ZIndex = z + 7, Parent = s })
	else
		for i = 0, 3 do bill(a, 6 + i * 20, 10 + (i % 2) * 8, 44, 24, z + i, -25 + i * 16) end
		bit(a, 6, 40, 88, 52, z + 5, { Radius = UDim.new(0.14, 0), Stroke = 2.5, Top = hex("ff5a5a"), Bottom = hex("b81c1c") })
		bit(a, 4, 36, 92, 14, z + 6, { Radius = UDim.new(0.3, 0), Stroke = 2, Top = hex("ff7a7a"), Bottom = hex("d42a2a") })
		bit(a, 42, 40, 16, 28, z + 7, { Radius = UDim.new(0.2, 0), Stroke = 2, Color = hex("ffd23a") })
	end
	return a
end

-- red crosshair coin
local function rangeCoin(a: Frame, x: number, y: number, d: number, z: number)
	local c = bit(a, x, y, d, d, z, { Radius = UDim.new(1, 0), Stroke = 2, Top = hex("ff6a6a"), Bottom = hex("c41f2a") })
	local ring = Kit.Box(c, UDim2.fromScale(0.56, 0.56), UDim2.fromScale(0.5, 0.5), z + 1, { Radius = UDim.new(1, 0), Transparency = 1,
		Anchor = Vector2.new(0.5, 0.5) })
	Theme.Stroke(ring, 2, hex("5a0a10"), true)
	Kit.Box(c, UDim2.new(0.84, 0, 0, 2), UDim2.fromScale(0.5, 0.5), z + 1, { Radius = false, Color = hex("5a0a10"), Anchor = Vector2.new(0.5, 0.5) })
	Kit.Box(c, UDim2.new(0, 2, 0.84, 0), UDim2.fromScale(0.5, 0.5), z + 1, { Radius = false, Color = hex("5a0a10"), Anchor = Vector2.new(0.5, 0.5) })
	return c
end

-- range bundle glyph: tier 1 = coin pile, 2 = gold pot of coins, 3 = red chest of coins
function Kit.RangeBundle(parent: Instance, size: number, pos: UDim2?, anchor: Vector2?, z: number, tier: number?, order: number?): Frame
	local a = art(parent, size, pos, anchor, z, "RangeBundle", order)
	local t = math.clamp(tier or 1, 1, 3)
	if t == 1 then
		rangeCoin(a, 8, 44, 44, z)
		rangeCoin(a, 48, 44, 44, z + 1)
		rangeCoin(a, 28, 10, 44, z + 4)
	elseif t == 2 then
		rangeCoin(a, 10, 8, 36, z)
		rangeCoin(a, 34, 2, 36, z + 1)
		rangeCoin(a, 56, 10, 36, z + 2)
		bit(a, 8, 34, 84, 60, z + 5, { Radius = UDim.new(0.4, 0), Stroke = 2.5, Top = hex("ffe066"), Bottom = hex("e09a10") })
		bit(a, 4, 30, 92, 14, z + 6, { Radius = UDim.new(0.5, 0), Stroke = 2, Color = hex("ffd23a") })
	else
		rangeCoin(a, 8, 10, 34, z)
		rangeCoin(a, 32, 2, 36, z + 1)
		rangeCoin(a, 58, 8, 34, z + 2)
		bit(a, 6, 38, 88, 56, z + 5, { Radius = UDim.new(0.14, 0), Stroke = 2.5, Top = hex("ff5a5a"), Bottom = hex("b81c1c") })
		bit(a, 4, 34, 92, 14, z + 6, { Radius = UDim.new(0.3, 0), Stroke = 2, Top = hex("ff7a7a"), Bottom = hex("d42a2a") })
		bit(a, 42, 38, 16, 26, z + 7, { Radius = UDim.new(0.2, 0), Stroke = 2, Color = hex("ffd23a") })
	end
	return a
end

-- small red crosshair (for "+172M Range" pills)
function Kit.Crosshair(parent: Instance, size: number, pos: UDim2?, anchor: Vector2?, z: number, order: number?): Frame
	local a = art(parent, size, pos, anchor, z, "Crosshair", order)
	rangeCoin(a, 0, 0, 100, z)
	return a
end

-- four-leaf clover
function Kit.Clover(parent: Instance, size: number, pos: UDim2?, anchor: Vector2?, z: number, order: number?): Frame
	local a = art(parent, size, pos, anchor, z, "Clover", order)
	bit(a, 46, 56, 9, 40, z, { Radius = UDim.new(0.5, 0), Color = hex("2a8a2a"), Stroke = 1.5 }).Rotation = 18
	local function leaf(x: number, y: number, rot: number)
		local l = bit(a, x, y, 44, 44, z + 1, { Radius = UDim.new(0.5, 0), Stroke = 2.5, Top = hex("7dea5a"), Bottom = hex("2fae2f") })
		l.Rotation = rot
		-- leaf vein
		Kit.Box(l, UDim2.new(0, 2, 0.5, 0), UDim2.fromScale(0.5, 0.5), z + 2, { Radius = false, Color = hex("9cff7a"), Transparency = 0.3,
			Anchor = Vector2.new(0.5, 0.5) })
	end
	leaf(6, 6, 45)
	leaf(50, 6, -45)
	leaf(6, 48, -45)
	leaf(50, 48, 45)
	bit(a, 40, 40, 20, 20, z + 3, { Radius = UDim.new(0.5, 0), Color = hex("49c63f") })
	return a
end

-- gift box
function Kit.Gift(parent: Instance, size: number, pos: UDim2?, anchor: Vector2?, z: number, order: number?): Frame
	local a = art(parent, size, pos, anchor, z, "Gift", order)
	bit(a, 22, 4, 26, 22, z, { Radius = UDim.new(0.5, 0), Stroke = 2, Color = hex("ffd23a") }).Rotation = -25
	bit(a, 52, 4, 26, 22, z, { Radius = UDim.new(0.5, 0), Stroke = 2, Color = hex("ffd23a") }).Rotation = 25
	bit(a, 10, 40, 80, 56, z + 1, { Radius = UDim.new(0.14, 0), Stroke = 2.5, Top = hex("ff7ab0"), Bottom = hex("e0307a") })
	bit(a, 4, 24, 92, 22, z + 2, { Radius = UDim.new(0.25, 0), Stroke = 2.5, Top = hex("ff9ac8"), Bottom = hex("f04a90") })
	bit(a, 42, 24, 16, 72, z + 3, { Radius = false, Stroke = 1.5, Color = hex("ffd23a") })
	return a
end

-- v14 eggs: snap.eggs = all unopened eggs, snap.eggSlots = the ones standing in the pen (kind | false per spot)
function Kit.EggsToPlace(snap: any, kind: string?): number
	if type(snap) ~= "table" or type(snap.eggs) ~= "table" then return 0 end
	local n = 0
	for k, v in pairs(snap.eggs) do
		if kind == nil or k == kind then n += math.max(0, tonumber(v) or 0) end
	end
	if type(snap.eggSlots) == "table" then
		for _, k in pairs(snap.eggSlots) do
			if k and (kind == nil or k == kind) then n -= 1 end
		end
	end
	return math.max(0, n)
end
Kit.EggKinds = { "Scaled", "Rainbow" }

local PIP_POS = {
	[1] = { { 0.5, 0.5 } },
	[2] = { { 0.28, 0.28 }, { 0.72, 0.72 } },
	[3] = { { 0.26, 0.26 }, { 0.5, 0.5 }, { 0.74, 0.74 } },
	[4] = { { 0.28, 0.28 }, { 0.72, 0.28 }, { 0.28, 0.72 }, { 0.72, 0.72 } },
	[5] = { { 0.26, 0.26 }, { 0.74, 0.26 }, { 0.5, 0.5 }, { 0.26, 0.74 }, { 0.74, 0.74 } },
	[6] = { { 0.28, 0.22 }, { 0.72, 0.22 }, { 0.28, 0.5 }, { 0.72, 0.5 }, { 0.28, 0.78 }, { 0.72, 0.78 } },
}
Kit.PipPos = PIP_POS

-- chunky voxel die (front face + darker side face for depth). Returns holder, face, setFace(v)
function Kit.DieArt(parent: Instance, t: number, size: number, pos: UDim2?, anchor: Vector2?, z: number, opts: { [string]: any }?)
	local o = opts or {}
	local skin = Kit.DiceSkin[t] or Kit.DiceSkin[1]
	local holder = New("Frame", { Name = "DieArt", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), Position = pos or UDim2.new(),
		AnchorPoint = anchor or Vector2.zero, Rotation = o.Rotation or 0, LayoutOrder = o.Order or 0, ZIndex = z, Parent = parent })
	local depth = if o.Flat then 0 else math.max(2, math.floor(size * 0.12))
	local stroke = math.max(1.5, size * 0.05)
	if depth > 0 then
		local side = Kit.Box(holder, UDim2.new(1, -depth, 1, -depth), UDim2.fromOffset(depth, depth), z, { Radius = UDim.new(0.14, 0),
			Stroke = stroke, Color = hex(skin[4]) })
		if t == 3 then
			side.BackgroundColor3 = Color3.new(1, 1, 1)
			local g = Instance.new("UIGradient")
			g.Color = Theme.RainbowSeq()
			g.Rotation = 135
			g.Parent = side
			local dk = Kit.Box(side, UDim2.fromScale(1, 1), nil, z, { Radius = UDim.new(0.14, 0), Color = Color3.new(0, 0, 0), Transparency = 0.6 })
			local _ = dk
		end
	end
	local face = Kit.Box(holder, UDim2.new(1, -depth, 1, -depth), UDim2.new(), z + 1, { Radius = UDim.new(0.14, 0), Stroke = stroke })
	if t == 3 then
		local g = Instance.new("UIGradient")
		g.Color = Theme.RainbowSeq()
		g.Rotation = 45
		g.Parent = face
	else
		Theme.Gradient(face, hex(skin[1]), hex(skin[2]), 90)
	end
	-- pixel shine
	Kit.Box(face, UDim2.fromScale(0.13, 0.13), UDim2.fromScale(0.1, 0.1), z + 2, { Radius = false, Color = Color3.new(1, 1, 1), Transparency = 0.25 })
	if t == 5 then
		-- glitch scan lines
		for i = 1, 3 do
			Kit.Box(face, UDim2.new(0.8, 0, 0, math.max(1, size * 0.04)), UDim2.fromScale(0.1, 0.2 + i * 0.18), z + 2,
				{ Radius = false, Color = hex("d9fff0"), Transparency = 0.55 })
		end
	end
	local pipCol = hex(skin[3])
	local pips = {}
	local ps = math.max(2, math.floor((size - depth) * 0.17))
	for i = 1, 6 do
		local p = Kit.Box(face, UDim2.fromOffset(ps, ps), UDim2.new(), z + 3, { Radius = UDim.new(0.25, 0), Color = pipCol, Anchor = Vector2.new(0.5, 0.5) })
		p.Visible = false
		pips[i] = p
	end
	local function setFace(v: number)
		v = math.clamp(math.floor(tonumber(v) or 6), 1, 6)
		for i = 1, 6 do pips[i].Visible = false end
		for i, pp in ipairs(PIP_POS[v]) do
			pips[i].Position = UDim2.fromScale(pp[1], pp[2])
			pips[i].Visible = true
		end
	end
	setFace(o.Value or 6)
	return holder, face, setFace
end

-- small flat die icon by dice type (gun shop pills)
function Kit.MiniDie(parent: Instance, t: number, size: number, order: number, z: number): Frame
	local h = Kit.DieArt(parent, tonumber(t) or 1, size, nil, nil, z, { Flat = size < 22, Order = order, Value = 6 })
	return h
end

-- crosshair scope icon (gun shop pill, scoped guns)
function Kit.ScopeIcon(parent: Instance, size: number, order: number, z: number): Frame
	return Kit.Crosshair(parent, size, nil, nil, z, order)
end

----------------------------------------------------------------------------
-- buttons
----------------------------------------------------------------------------
-- Widgets.Button plus SFA's white "EQUIP" style (Color = "white")
function Kit.Button(opts: { [string]: any }): any
	local white = opts.Color == "white"
	local b = Widgets.Button(opts)
	if white then
		Kit.Recolor(b, hex("ffffff"), hex("cfd6de"))
	end
	return b
end

-- recolour a Widgets.Button (gradient + shadow) to any two colours
function Kit.Recolor(b: any, top: Color3, bottom: Color3)
	if type(b) ~= "table" or not b.Btn then return end
	if Gloss.On and b.SetColor then
		local _, sat = top:Lerp(bottom, 0.5):ToHSV()
		local light = top.R + top.G + top.B > 2.4
		b:SetColor(if sat < 0.16 then (if light then "white" else "grey") else top:Lerp(bottom, 0.35))
		return
	end
	local g = b.Btn:FindFirstChildOfClass("UIGradient")
	if g then g.Color = ColorSequence.new(top, bottom) end
	local sh = b.Holder and b.Holder:FindFirstChild("Shadow")
	if sh and sh:IsA("Frame") then sh.BackgroundColor3 = Theme.Darker(bottom, 0.55) end
end

-- green robux price button: [hex glyph] 22
function Kit.PriceButton(opts: { [string]: any }): any
	local text = tostring(opts.Robux or "?")
	local b = Widgets.Button({ Parent = opts.Parent, Name = opts.Name or "Price", Color = opts.Color or "green", Text = "", Max = 1,
		Size = opts.Size, Position = opts.Position, AnchorPoint = opts.AnchorPoint, ZIndex = opts.ZIndex, Radius = opts.Radius or 10,
		LayoutOrder = opts.LayoutOrder, OnClick = opts.OnClick })
	local z = (opts.ZIndex or 1) + 3
	local row = New("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = b.Btn })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	local hgt = opts.TextSize or 22
	if not opts.NoGlyph then
		Kit.Robux(row, math.floor(hgt * 0.95), nil, nil, z, nil, 1)
	end
	local l = Theme.Text({ Name = "Amount", Text = text, Size = UDim2.fromOffset(0, hgt + 6), Max = hgt, Stroke = 2.5, ZIndex = z, LayoutOrder = 2, Parent = row })
	l.TextScaled = false
	l.TextSize = hgt
	l.AutomaticSize = Enum.AutomaticSize.X
	b.Amount = l
	return b
end

----------------------------------------------------------------------------
-- legacy list helpers (restyled)
----------------------------------------------------------------------------
-- dark rounded row (list entries)
-- v13: calm navy glass rows (chrome S <= 35 %, V <= 25 %); a tint becomes a muted wash of that hue so the row's
-- buttons stay the brightest thing on it. Inner top highlight line for depth.
function Kit.RowColors(tint: Color3?): (Color3, Color3)
	if Gloss.On then
		if not tint then return Gloss.Colors.Window.Sub[1], Gloss.Colors.Window.Sub[2] end
		local h, sat = tint:ToHSV()
		return Color3.fromHSV(h, math.min(sat, 0.55), 0.92), Color3.fromHSV(h, math.min(sat, 0.66), 0.74)
	end
	if tint then
		local h, sat = tint:ToHSV()
		return Color3.fromHSV(h, math.min(sat, 0.55), 0.5), Color3.fromHSV(h, math.min(sat, 0.6), 0.3)
	end
	return hex("343a52"), hex("232739")
end

function Kit.Row(parent: Instance, order: number, height: number, z: number, tint: Color3?): Frame
	local top, bottom = Kit.RowColors(tint)
	local row = Kit.Box(parent, UDim2.new(1, -8, 0, height), nil, z, { Name = "Row", Radius = if Gloss.On then 16 else 12, Stroke = if Gloss.On then 2.5 else 3,
		Top = top, Bottom = bottom, Order = order })
	if Gloss.On then
		Gloss.Rim(row)
		return row
	end
	local hl = New("Frame", { Name = "Highlight", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.86, BorderSizePixel = 0,
		Position = UDim2.fromOffset(8, 3), Size = UDim2.new(1, -16, 0, 2), ZIndex = z, Parent = row })
	Theme.Corner(hl, UDim.new(1, 0))
	return row
end

-- coloured rounded square with a glyph
function Kit.Swatch(parent: Instance, color: Color3, glyph: string?, size: number, pos: UDim2, anchor: Vector2?, z: number): Frame
	local sw = Kit.Box(parent, UDim2.fromOffset(size, size), pos, z, { Name = "Swatch", Radius = math.floor(size * 0.22), Stroke = 2.5,
		Top = Theme.Lighter(color, 0.3), Bottom = Theme.Darker(color, 0.75), Anchor = anchor })
	if glyph and glyph ~= "" then
		Theme.Text({ Text = glyph, Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
			Max = math.floor(size * 0.5), Stroke = 2.5, ZIndex = z + 1, Parent = sw })
	end
	return sw
end

-- progress bar: returns frame, fill, label
function Kit.Bar(parent: Instance, pos: UDim2, size: UDim2, frac: number, text: string, colorName: string?, z: number): (Frame, Frame, TextLabel)
	if Gloss.On then
		local b = Gloss.Bar({ Parent = parent, Position = pos, Size = size, ZIndex = z, Value = frac, Text = text, Color = if colorName == "slate" then "blue" else colorName or "green" })
		return b.Holder, b.Fill, b.Label
	end
	local pair = Theme.Pair(colorName or "green")
	local bg = Kit.Box(parent, size, pos, z, { Name = "Bar", Radius = UDim.new(1, 0), Stroke = 2.5, Top = hex("0f111a"), Bottom = hex("1d2030") })
	local fill = Kit.Box(bg, UDim2.fromScale(math.clamp(frac, 0, 1), 1), nil, z + 1, { Name = "Fill", Radius = UDim.new(1, 0), Top = pair[1], Bottom = pair[2] })
	local fg = fill:FindFirstChildOfClass("UIGradient")
	if fg then fg.Color = Theme.GlossSeq(Theme.Lighter(pair[1], 0.15), pair[2]) end
	Theme.Gloss(fill, z + 1, UDim.new(0, 10), 0.5, 0.55)
	fill.Visible = frac > 0.001
	local l = Theme.Text({ Name = "Label", Text = text, Size = UDim2.new(1, -10, 1, -4), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Max = 20, Stroke = 2, ZIndex = z + 2, Parent = bg })
	return bg, fill, l
end

-- horizontal list holder
function Kit.HList(parent: Instance, pos: UDim2, size: UDim2, pad: number, z: number, align: string?): Frame
	local f = New("Frame", { Name = "HList", BackgroundTransparency = 1, Position = pos, Size = size, ZIndex = z, Parent = parent })
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
		HorizontalAlignment = Enum.HorizontalAlignment[align or "Left"], Padding = UDim.new(0, pad), SortOrder = Enum.SortOrder.LayoutOrder, Parent = f })
	return f
end

Kit.Scale = Gloss.Scale

-- text size (design units) that is never smaller than `px` real pixels on this screen
function Kit.TextSize(inst: Instance, want: number, px: number?): number
	return math.max(want, math.ceil((px or 11) / Kit.Scale(inst) * 2) / 2)
end

-- v19 culling for long lists. A row is built when it comes within half a window height of the view and hidden again when it
-- is further away. scroll = a Kit.Scroll, viewH = its height, pad = its list padding (design units).
-- cross = a holder height: the list runs sideways instead (viewH = its width, heights = widths, no Widgets.Scroll padding: 8).
-- list:Add(height, build?(holder), name?) -> holder;  list:Y(index) -> offset of a row;  list:Start(y0?) after the last Add
function Kit.LazyList(scroll: ScrollingFrame, viewH: number, pad: number, cross: number?): any
	local rows: { any } = {}
	local lead = if cross then 8 else 6 -- padding before the first row
	local at = lead
	local list: any = { Rows = rows }
	function list:Add(height: number, build: ((Frame) -> ())?, name: string?): Frame
		local holder = New("Frame", { Name = name or "Item", BackgroundTransparency = 1, Size = if cross then UDim2.fromOffset(height, cross) else UDim2.new(1, -8, 0, height), LayoutOrder = #rows + 1, ZIndex = 1, Parent = scroll })
		table.insert(rows, { holder = holder, y = at, h = height, build = build, shown = false })
		at += height + pad
		return holder
	end
	function list:Y(i: number): number
		return if rows[i] then rows[i].y - lead else 0
	end
	-- design units -> CanvasPosition pixels
	function list:Ratio(): number
		local px = if cross then scroll.AbsoluteCanvasSize.X else scroll.AbsoluteCanvasSize.Y
		return if px > 0 and at > viewH then px / math.max(1, at - pad + 10) else Kit.Scale(scroll)
	end
	-- scroll to `y0`. The window is still growing when it is called and a CanvasPosition is in real pixels, so it is set again every
	-- frame until the window has its size (or the player scrolls)
	function list:Hold(y0: number)
		if y0 <= 0 then return end
		task.defer(function()
			local mine: Vector2? = nil
			for _ = 1, 30 do
				task.wait()
				if not scroll.Parent or (mine and (scroll.CanvasPosition - mine).Magnitude > 2) then return end
				local px = y0 * list:Ratio()
				scroll.CanvasPosition = if cross then Vector2.new(px, 0) else Vector2.new(0, px)
				mine = scroll.CanvasPosition
			end
		end)
	end
	local function update(y: number)
		for _, row in ipairs(rows) do
			local on = row.y + row.h > y - viewH * 0.5 and row.y < y + viewH * 1.5
			if on ~= row.shown then
				row.shown = on
				if on and row.build then
					local fn = row.build
					row.build = nil
					local ok, err = pcall(fn, row.holder)
					if not ok then warn("[UI] list row failed", err) end
				else
					for _, ch in ipairs(row.holder:GetChildren()) do
						if ch:IsA("GuiObject") then ch.Visible = on end
					end
				end
			end
		end
	end
	function list:Start(y0: number?)
		list.At, list.View, list.Cross, list.Scroll = y0 or 0, viewH, cross ~= nil, scroll
		Kit.Opened = list
		update(y0 or 0)
		scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			update((if cross then scroll.CanvasPosition.X else scroll.CanvasPosition.Y) / list:Ratio())
		end)
	end
	return list
end

-- section heading inside a scroll (dark pill)
function Kit.Heading(parent: Instance, text: string, order: number, z: number): Frame
	return Kit.SectionPill(parent, text, order, z)
end

function Kit.Note(parent: Instance, text: string, order: number, z: number, height: number?): TextLabel
	return Theme.Text({ Name = "Note", Text = text, Size = UDim2.new(1, -8, 0, height or 26), Max = 18, Stroke = 1.5, Color = Kit.Dark,
		LayoutOrder = order, ZIndex = z, Parent = parent })
end

-- vertical scroll with a dark thin scrollbar
function Kit.Scroll(parent: Instance, pos: UDim2, size: UDim2, z: number, pad: number?): ScrollingFrame
	local sf = Widgets.Scroll(parent, pos, size, z)
	sf.ScrollBarImageColor3 = if Gloss.On then hex("c4d2ff") else hex("8a92a0")
	sf.ScrollBarThickness = 6
	local l = sf:FindFirstChildOfClass("UIListLayout")
	if l and pad then l.Padding = UDim.new(0, pad) end
	return sf
end

----------------------------------------------------------------------------
-- window chrome
----------------------------------------------------------------------------
Kit.HEADER_H = 54

-- v13: header glyph per window (Widgets.Icon names), chosen from the title
local TITLE_ICONS = {
	{ "gun", "rifle" }, { "index", "book" }, { "animals", "pawblue" }, { "monster", "pawblue" },
	{ "sell", "coin" }, { "quest", "scroll" }, { "lucky", "clover" }, { "how to", "help" },
}
-- v23: a question over the whole window. o = { Title, Text, Yes, No?, OnYes, Make? = function(card, w, z) (a picture on top) }
function Kit.Ask(main: Frame, o: any)
	local old = main:FindFirstChild("Ask")
	if old then old:Destroy() end
	local z = 60
	local dim = New("TextButton", { Name = "Ask", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromHex("0a0e38"), BackgroundTransparency = 0.3,
		BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = main })
	New("UICorner", { CornerRadius = UDim.new(0, 22), Parent = dim })
	local pic = if o.Make then 104 else 0
	local w, h = 310, 176 + pic
	local card = Gloss.Card({ Parent = dim, Name = "Card", Size = UDim2.fromOffset(w, h), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z + 1,
		Bezel = 5, Radius = 22 }).Holder
	Theme.Text({ Name = "Title", Text = o.Title, Size = UDim2.new(1, -28, 0, 38), Position = UDim2.new(0.5, 0, 0, 12), AnchorPoint = Vector2.new(0.5, 0), Max = 32, Stroke = 3.5,
		ZIndex = z + 6, Parent = card })
	if o.Make then o.Make(card, w, z + 6) end
	Theme.Text({ Name = "Text", Text = o.Text, Size = UDim2.new(1, -28, 0, 42), Position = UDim2.new(0.5, 0, 0, 54 + pic), AnchorPoint = Vector2.new(0.5, 0), Max = 21, Stroke = 2.5,
		Color = Theme.GoldText, ZIndex = z + 6, Parent = card })
	local shut = false
	local function close()
		if shut then return end
		shut = true
		pcall(function() (dim :: any).Interactable = false end)
		Theme.Tween(dim, 0.12, { BackgroundTransparency = 1 })
		Theme.Leave(card, 0.13, function() dim:Destroy() end)
	end
	local bw = (w - 42) / 2
	local no = Gloss.BubbleButton({ Parent = card, Name = "No", Color = "blue", Text = o.No or "KEEP", Max = 26, Size = UDim2.fromOffset(bw, 54), AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 14, 1, -14), ZIndex = z + 6, OnClick = close })
	local yes = Gloss.BubbleButton({ Parent = card, Name = "Yes", Color = "red", Text = o.Yes, Max = 26, Size = UDim2.fromOffset(bw, 54), AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, -14), ZIndex = z + 6, OnClick = function()
			close()
			o.OnYes()
		end })
	Gloss.Touch(no.Btn, nil, 54)
	Gloss.Touch(yes.Btn, nil, 54)
	if not Theme.Calm() then
		dim.BackgroundTransparency = 1
		Theme.Tween(dim, 0.12, { BackgroundTransparency = 0.3 })
	end
	Theme.Enter(card, { from = 0.5, dy = 24 })
	Theme.Enter(no.Holder, { from = 0.5, delay = 0.05 })
	Theme.Enter(yes.Holder, { from = 0.5, delay = 0.09 })
end

function Kit.TitleIcon(title: string?): string?
	local t = string.lower(tostring(title or ""))
	for _, e in ipairs(TITLE_ICONS) do
		if string.find(t, e[1], 1, true) then return e[2] end
	end
	return nil
end

-- opening motion of a window: side panels slide in, the others spring up; icon and close button pop out of the frame a beat later.
-- (no rotation on a window: Roblox stops clipping scrolling lists inside anything rotated)
local function windowIn(overlay: any, holder: Frame, opts: { [string]: any })
	if opts.still or Theme.Calm() then return end
	if opts.side then
		local rest = holder.Position
		Theme.Spring(holder, { Position = rest }, "side", { from = { Position = rest + UDim2.fromOffset(if opts.from == "left" then -(opts.w + 40) else opts.w + 20, 0) } })
	else
		local target = overlay.BackgroundTransparency
		overlay.BackgroundTransparency = 1
		Theme.Tween(overlay, 0.15, { BackgroundTransparency = target })
		Theme.Enter(holder, { from = 0.55, dy = 46, feel = "window" })
	end
	local close, icon = holder:FindFirstChild("Close"), holder:FindFirstChild("Icon", true)
	if icon and icon:IsA("GuiObject") and icon.Parent and icon.Parent.Name == "Header" then Theme.Enter(icon, { from = 0.3, turn = -40, feel = "bouncy", delay = 0.05 }) end
	if close and close:IsA("GuiObject") then Theme.Enter(close, { from = 0.3, delay = 0.08 }) end
end

-- the parts of a window that has just opened come in as one quick wave from the upper left (all inside 0.35 s; everything can be
-- pressed from the first frame). dx = come from the side instead (another tab: 1 = from the right, -1 = from the left).
-- Parts inside a list layout are not moved themselves (the list would jump), only what lies in their slots.
function Kit.Arrive(content: Instance, w: number, h: number, dx: number?)
	if Theme.Calm() then return end
	local items: { any } = {}
	local function add(o: GuiObject, x: number, y: number)
		table.insert(items, { o = o, at = math.clamp(x / w, 0, 1) * 0.55 + math.clamp(y / h, 0, 1) * 0.45 })
	end
	local function corner(o: GuiObject, pw: number, ph: number): (number, number)
		local p, z, a = o.Position, o.Size, o.AnchorPoint
		return p.X.Scale * pw + p.X.Offset - a.X * (z.X.Scale * pw + z.X.Offset), p.Y.Scale * ph + p.Y.Offset - a.Y * (z.Y.Scale * ph + z.Y.Offset)
	end
	local list = Kit.Opened
	for _, o in ipairs(content:GetChildren()) do
		if not o:IsA("GuiObject") or not o.Visible then continue end
		if dx and not o:IsA("ScrollingFrame") then continue end -- (another tab: only the list changes)
		local x0, y0 = corner(o, w, h)
		if o:IsA("ScrollingFrame") then
			if list and list.Scroll == o then
				for _, row in ipairs(list.Rows) do
					local at = row.y - list.At
					if row.shown and at + row.h > 0 and at < list.View then
						for _, k in ipairs(row.holder:GetChildren()) do
							if k:IsA("GuiObject") then
								local x, y = corner(k, if list.Cross then row.h else w, if list.Cross then h else row.h)
								add(k, x0 + x + (if list.Cross then at else 0), y0 + y + (if list.Cross then 0 else at))
							end
						end
					end
				end
			else
				local y = 0
				local slots = o:GetChildren()
				table.sort(slots, function(a, b) return (if a:IsA("GuiObject") then a.LayoutOrder else 0) < (if b:IsA("GuiObject") then b.LayoutOrder else 0) end)
				for _, slot in ipairs(slots) do
					if slot:IsA("GuiObject") and slot.BackgroundTransparency >= 1 and not slot:IsA("TextLabel") and slot.Size.Y.Scale == 0 and y < h then
						for _, k in ipairs(slot:GetChildren()) do
							if k:IsA("GuiObject") then
								local kx, ky = corner(k, w, slot.Size.Y.Offset)
								add(k, x0 + kx, y0 + y + ky)
							end
						end
					end
					if slot:IsA("GuiObject") then y += slot.Size.Y.Offset + 7 end
				end
			end
		else
			add(o, x0, y0)
		end
	end
	if #items > (if Theme.Tier() == "FULL" then 90 else 22) then return end
	for _, it in ipairs(items) do
		if dx then
			Theme.Enter(it.o, { from = 0.86, dx = dx * 90, delay = (if dx > 0 then it.at else 1 - it.at) * 0.07, feel = "part" })
		else
			Theme.Enter(it.o, { from = 0.4, dy = 22, delay = 0.03 + it.at * 0.13, feel = "part" })
		end
	end
end

-- bought: the card comes down like a rubber stamp, its plate (EQUIPPED, OWNED ...) a beat later, bricks jump out
function Kit.Stamp(card: GuiObject, plate: GuiObject?, color: Color3?)
	if Theme.Calm() then return end
	Theme.Enter(card, { from = 1.14, dy = -12, feel = { 5.5, 0.4 } })
	if plate then
		Theme.Enter(plate, { from = if plate.Size.X.Scale > 0 or plate.Size.X.Offset > 100 then 1.35 else 1.9, feel = { 5, 0.42 }, delay = 0.07 })
	end
	task.delay(0.12, function()
		if card.Parent then
-- (from behind the card, so they never cover its words; the width of a card that fills its slot is not known: 200)
			local slot = card.Parent
			local lift: { any } = { card, if slot and slot.Parent and slot.Parent:IsA("ScrollingFrame") then slot else nil }
			for _, o in ipairs(lift) do -- (over its neighbours while they fly)
				local z = o.ZIndex
				o.ZIndex = z + 20
				task.delay(0.56, function() o.ZIndex = z end)
			end
			local w = if card.Size.X.Scale > 0 then 200 else card.Size.X.Offset
			Theme.Burst(card, UDim2.fromScale(0.5, 0.45), 0, { color or Theme.OkGreen, Theme.White, Theme.GoldText }, 14, math.clamp(w * 0.85, 80, 190))
		end
	end)
end

-- the next one in a row of rewards wakes up: a hop and a white rim that fades. body = the frame that wears the rim
function Kit.Wake(card: GuiObject, body: GuiObject, delay: number)
	if Theme.Calm() then return end
	task.delay(delay, function()
		if not card.Parent then return end
		Theme.Kick(card, "Position", UDim2.fromOffset(0, -9), "bouncy")
		local rim = Theme.Stroke(body, 4, Theme.White, true)
		rim.Name = "Wake"
		Theme.Tween(rim, 0.9, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.92, function() rim:Destroy() end)
	end)
end

-- can't afford: the card says no, the price jumps
function Kit.Refuse(card: GuiObject, price: GuiObject?)
	Theme.Shake(card, 10)
	if price then Theme.Punch(price, 0.22) end
end

local function giftButton(holder: Frame, opts: { [string]: any }, xs: number, headerH: number, z: number)
	local at = { Name = "Gift", Parent = holder, Size = UDim2.fromOffset(112, xs), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -(10 + xs + 10), 0, headerH / 2 - 2),
		ZIndex = z, OnClick = opts.gift } :: { [string]: any }
	local face: Instance
	if Gloss.On then
		at.Color, at.Glint = "blue", false
		local b = Gloss.BubbleButton(at)
		face = b.Content
		Gloss.Touch(b.Btn, 112, xs)
	else
		at.Color, at.Text, at.Max, at.Radius = "gold", "", 1, 10
		local gb = Widgets.Button(at)
		Kit.Recolor(gb, hex("5fb8ff"), hex("2a6fe0"))
		face = gb.Btn
	end
	Kit.Gift(holder, xs + 10, UDim2.new(1, -(10 + xs + 10 + 112 - 14), 0, headerH / 2 - 4), Vector2.new(0.5, 0.5), z + 3)
	Theme.Text({ Text = "GIFT!", Size = UDim2.new(1, -40, 1, -12), Position = UDim2.new(1, -8, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5),
		Max = 22, Stroke = 2.5, StrokeColor = if Gloss.On then Gloss.Ink("blue") else nil, ZIndex = z + 3, Parent = face })
end

-- v19 window: glossy bezel in the header colour, bright indigo inside, icon and close button break the frame
function Kit._GlossWindow(overlay: any, holder: Frame, opts: { [string]: any }, Z: number, HEADER_H: number)
	local w = opts.w
	local pal = Gloss.Palette(opts.header or "green")
	local main = Gloss.Card({ Name = "Main", Parent = holder, Size = UDim2.fromScale(1, 1), H = opts.h, ZIndex = Z + 1, Bezel = 6, Radius = 22, Color = pal }).Holder
	main:FindFirstChild("Content"):Destroy()
	local icon = if opts.gift then nil else (opts.icon or Kit.TitleIcon(opts.title))
	local hd = Gloss.Header({ Name = "Header", Parent = main, Size = UDim2.new(1, 0, 0, HEADER_H), ZIndex = Z + 2, Color = pal, Radius = 22, IconSize = 66,
		IconMake = if icon then function(parent: Instance, z: number)
			Widgets.Icon(icon, parent, UDim2.fromScale(0.74, 0.68), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), z)
		end else nil })
	local header = hd.Holder
	local tx = if icon then 70 else 18
	local titleLabel = Gloss.Title({ Name = "Title", Parent = header, Text = opts.title or "", Size = UDim2.fromOffset(w - 60 - tx - (if opts.gift then 130 else 0), HEADER_H - 10),
		Position = UDim2.fromOffset(tx, 2), XAlign = "Left", Max = opts.titleMax or 36, TextStroke = 4, Ink = pal.ink, ZIndex = Z + 5 })
	local d = 52
	Gloss.Close({ Name = "Close", Parent = holder, Diameter = d, AnchorPoint = Vector2.new(0.5, 0.5), Position = if opts.side then UDim2.new(1, -24, 0, 22) else UDim2.new(1, -16, 0, 16),
		ZIndex = Z + 7, OnClick = opts.onClose })
	if opts.gift then giftButton(holder, opts, 42, HEADER_H, Z + 7) end
	local content = New("Frame", { Name = "Content", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, HEADER_H + 8),
		Size = UDim2.new(1, -24, 1, -(HEADER_H + 18)), ZIndex = Z + 2, Parent = main })
	windowIn(overlay, holder, opts)
	return { Overlay = overlay, Holder = holder, Main = main, Content = content, Title = titleLabel, Header = header, Side = opts.side == true }
end

-- opts: title, header (colour name), w, h, onClose, side (right-docked, no dim), from ("left": slides in from there), still (no motion), gift (fn), z
function Kit.Window(parent: Instance, opts: { [string]: any })
	local Z = 1
	local HEADER_H = opts.headerH or Kit.HEADER_H
	local w, h = opts.w, opts.h
	local overlay: any
	if opts.side then
		overlay = New("Frame", { Name = "PanelOverlay", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z, Parent = parent })
	else
		overlay = New("TextButton", { Name = "PanelOverlay", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.82, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z, Parent = parent })
	end
	local holder = New("Frame", { Name = "Holder", BackgroundTransparency = 1, Size = UDim2.fromOffset(w, h), ZIndex = Z, Parent = overlay })
	if opts.side then
		holder.AnchorPoint = Vector2.new(1, 0.5)
		holder.Position = UDim2.new(1, -(opts.sideMargin or 8), 0.5, opts.sideY or 0)
	else
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.new(0.5, 0, 0.5, 6)
	end
	if Gloss.On then return Kit._GlossWindow(overlay, holder, opts, Z, HEADER_H) end
	-- v13: soft drop shadow under the whole window (depth, separates it from the world)
	Theme.Shadow(holder, UDim2.fromScale(1, 1), UDim2.new(), nil, Z, UDim.new(0, 18), 0.55, 7)
	local main = Kit.Box(holder, UDim2.fromScale(1, 1), nil, Z + 1, { Name = "Main", Radius = 18, Stroke = 5, StrokeColor = Kit.Ink,
		Top = Kit.Body[1], Bottom = Kit.Body[2] })
	local premium = not opts.gift -- the Robux shop polishes its own header (ShopArt.PolishHeader) and draws its own backdrop

	local pair = Kit.Headers[opts.header or "green"] or Kit.Headers.green
	local header = Kit.Box(main, UDim2.new(1, 0, 0, HEADER_H), nil, Z + 2, { Name = "Header", Radius = 16, Top = pair[1], Bottom = pair[2] })
	New("Frame", { Name = "Filler", BackgroundColor3 = pair[2], BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 16), ZIndex = Z + 2, Parent = header })
	Kit.Stripes(header, Z + 3, 16)
	if premium then
		-- glossy 3-stop header (light top band, deep bottom) like the shop header
		local hg = header:FindFirstChildOfClass("UIGradient")
		if hg then
			hg.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Theme.Lighter(pair[1], 0.22)),
				ColorSequenceKeypoint.new(0.55, pair[1]:Lerp(pair[2], 0.55)),
				ColorSequenceKeypoint.new(1, Theme.Darker(pair[2], 0.92)),
			})
		end
		local fl = header:FindFirstChild("Filler")
		if fl and fl:IsA("Frame") then fl.BackgroundColor3 = Theme.Darker(pair[2], 0.92) end
		local hgl = Theme.Gloss(header, Z + 3, UDim.new(0, 16), 0.48, 0.58)
		hgl.Name = "HeaderGloss"
		-- navy content well (calm chrome: S <= 35 %, V <= 25 %), faintly tinted by the header hue
		local well = Kit.Box(main, UDim2.new(1, -14, 1, -(HEADER_H + 10)), UDim2.fromOffset(7, HEADER_H + 4), Z + 1, { Name = "Well", Radius = 13,
			Top = hex("252a40"):Lerp(pair[2], 0.06), Bottom = hex("141726"):Lerp(pair[2], 0.04) })
		local wst = Theme.Stroke(well, 2, Color3.new(0, 0, 0), true)
		wst.Transparency = 0.55
	end
	-- dark rule under the header
	New("Frame", { Name = "Rule", BackgroundColor3 = Kit.Ink, BorderSizePixel = 0, Position = UDim2.fromOffset(0, HEADER_H - 1),
		Size = UDim2.new(1, 0, 0, 4), ZIndex = Z + 4, Parent = main })
	local icon = if premium then (opts.icon or Kit.TitleIcon(opts.title)) else nil
	local tx = if icon then 60 else 18
	local titleW = w - 72 - tx - (if opts.gift then 130 else 0)
	local titleLabel = Theme.Text({ Name = "Title", Text = opts.title or "", Size = UDim2.new(0, titleW, 0, HEADER_H - 14), Position = UDim2.fromOffset(tx, 6),
		XAlign = "Left", Max = opts.titleMax or 34, Stroke = if premium then 4 else 3.5, StrokeColor = Kit.Ink, ZIndex = Z + 5, Parent = header })
	if premium then
		New("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Theme.Lighter(pair[1], 0.55)), Parent = titleLabel })
	end
	if icon then
		-- round badge with the panel glyph, tilted like the shop's title icon
		local badge = Kit.Box(header, UDim2.fromOffset(42, 42), UDim2.new(0, 12, 0.5, -1), Z + 5, { Name = "TitleIcon", Anchor = Vector2.new(0, 0.5),
			Radius = UDim.new(1, 0), Stroke = 3, Top = Color3.new(1, 1, 1), Bottom = hex("d6dae6") })
		badge.Rotation = -8
		Widgets.Icon(icon, badge, UDim2.fromOffset(32, 29), UDim2.fromScale(0.5, 0.52), Vector2.new(0.5, 0.5), Z + 6)
	end

	local xs = math.min(44, HEADER_H - 12)
	local closeBtn = Widgets.Button({ Name = "Close", Parent = holder, Color = "red", Text = "X", Max = math.floor(xs * 0.62), Size = UDim2.fromOffset(xs, xs),
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0, HEADER_H / 2 - 2), Radius = 10, ZIndex = Z + 7, OnClick = opts.onClose })
	local _ = closeBtn

	if opts.gift then giftButton(holder, opts, xs, HEADER_H, Z + 7) end

	local content = New("Frame", { Name = "Content", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, HEADER_H + 8),
		Size = UDim2.new(1, -24, 1, -(HEADER_H + 18)), ZIndex = Z + 2, Parent = main })
	windowIn(overlay, holder, opts)
	return { Overlay = overlay, Holder = holder, Main = main, Content = content, Title = titleLabel, Header = header, Side = opts.side == true }
end

return Kit
