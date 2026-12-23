-- Scene: Gloss.luau (v19). --snap parts = old widgets next to the new parts; --snap index = the Monster Index mock (target picture)
-- SFM_THUMBS=1 draws the real monsters. Prints instance counts per part (#SIG lines).
local UI = CLIENT_UI
local Theme = require(UI:FindFirstChild("Theme"))
local Widgets = require(UI:FindFirstChild("Widgets"))
local Kit = require(UI:FindFirstChild("PanelKit"))
local Gloss = require(UI:FindFirstChild("Gloss"))
local Thumbs = require(UI:FindFirstChild("Thumbs"))
local Config = require(SHARED_FOLDER:FindFirstChild("Config"))
local V, U, S = Vector2.new, UDim2.fromOffset, UDim2.fromScale
CAMERA.ViewportSize = V(SCENE.vw, SCENE.vh)
local screen = Instance.new("ScreenGui")
local root = Theme.New("Frame", { BackgroundTransparency = 1, Size = S(1, 1), Parent = screen })
local function hex(h) return Color3.fromHex(h) end
local function txt(parent, t, x, y, w, max, col, stroke, align)
	return Theme.Text({ Text = t, Position = U(x, y), Size = U(w, max * 1.3), Max = max, Color = col, Stroke = stroke or 0, XAlign = align or "Left", ZIndex = 50, Parent = parent })
end
local function count(name, h)
	local n, st, sh = 1, 0, 0
	for _, d in ipairs(h:GetDescendants()) do
		n += 1
		if d.ClassName == "UIStroke" then st += 1 end
		if d.ClassName == "UIShadow" then sh += 1 end
	end
	print(string.format("#SIG %-14s %3d instances %2d strokes %d shadows", name, n, st, sh))
end
-- a silhouette in one flat colour: white parts, white ambient, ImageColor3 = colour (needs the same change in Thumbs)
local function thumb(parent, s, size, pos, z, sil, spin)
	local v = Thumbs.Make({ Parent = parent, s = s, m = 1, silhouette = false, Size = size, Position = pos, AnchorPoint = V(0.5, 0.5), ZIndex = z, spin = true })
	if sil then
		for _, d in ipairs(v:GetDescendants()) do
			if d:IsA("BasePart") then d.Color = Color3.new(1, 1, 1) end
		end
		v.Ambient, v.LightColor, v.ImageColor3 = Color3.new(1, 1, 1), Color3.new(0, 0, 0), sil
		if not REAL_THUMBS then rawget(v, "_props").ThumbColor = sil; rawget(v, "_props").ThumbColor2 = sil end
	end
	return v
end
local function icon(name, scale)
	return function(parent, z) Widgets.Icon(name, parent, S(scale or 0.7, (scale or 0.7) * 0.92), S(0.5, 0.5), V(0.5, 0.5), z) end
end

local function parts()
	Theme.New("Frame", { BackgroundColor3 = hex("4b5a9a"), BorderSizePixel = 0, Size = S(0.5, 1), Parent = root })
	Theme.New("Frame", { BackgroundColor3 = hex("5a70e0"), BorderSizePixel = 0, Position = S(0.5, 0), Size = S(0.5, 1), Parent = root })
	txt(root, "NOW", 24, 14, 300, 30, nil, 3)
	txt(root, "GLOSS", 758, 14, 300, 30, nil, 3)
	local NX = 734
	local cols = { "green", "blue", "gold", "red", "purple", "pink", "orange", "cyan", "grey" }
	-- buttons, medium
	for i, c in ipairs(cols) do
		local x, y = 24 + ((i - 1) % 5) * 138, 66 + ((i - 1) // 5) * 74
		local names = { "BUY", "EQUIP", "LUCK x2", "SELL", "ROBUX", "GIFT", "QUEST", "PETS", "OFF" }
		Widgets.Button({ Parent = root, Size = U(120, 50), Position = U(x, y), Color = c, Text = names[i] })
		local b = Gloss.BubbleButton({ Parent = root, Size = U(120, 54), Position = U(x + NX, y), Color = c, Text = names[i] })
		if i == 1 then count("BubbleButton", b.Holder) end
	end
	count("Bubble", Gloss.Bubble({ Size = U(100, 50) }).Holder)
	Gloss.Close({ Parent = root, Position = U(24 + 4 * 138 + NX, 138), Round = true, Diameter = 54 })
	local cl = Gloss.Close({ Parent = root, Position = U(24 + 4 * 138 + NX + 66, 138), Diameter = 54 })
	count("Close", cl.Holder)
	Widgets.Button({ Parent = root, Size = U(50, 50), Position = U(24 + 4 * 138, 140), Color = "red", Text = "X", Max = 30, Radius = 10 })
	-- sizes
	Widgets.Button({ Parent = root, Size = U(330, 84), Position = U(24, 222), Color = "green", Text = "CLAIM REWARD", Max = 40 })
	Gloss.BubbleButton({ Parent = root, Size = U(330, 88), Position = U(24 + NX, 222), Color = "green", Text = "CLAIM REWARD", Max = 42, Deep = true })
	Widgets.Button({ Parent = root, Size = U(84, 32), Position = U(374, 222), Color = "blue", Text = "DETAILS", Max = 16 })
	Gloss.BubbleButton({ Parent = root, Size = U(88, 34), Position = U(374 + NX, 222), Color = "blue", Text = "DETAILS", Max = 17 })
	Widgets.Button({ Parent = root, Size = U(84, 32), Position = U(374, 272), Color = "gold", Text = "x10", Max = 18, Round = true })
	Gloss.BubbleButton({ Parent = root, Size = U(88, 34), Position = U(374 + NX, 274), Color = "gold", Text = "x10", Max = 19, Radius = UDim.new(0.5, 0) })
	-- hud buttons
	for i, h in ipairs({ { "red", "basketred", "Shop" }, { "blue", "book", "Index" } }) do
		local x = 480 + (i - 1) * 108
		local k = Kit.Box(root, U(92, 88), U(x, 222), 2, { Radius = 14, Stroke = 3, Top = hex("2e3a5c"), Bottom = hex("1b2034"), StrokeColor = Theme.Colors[h[1]][2] })
		Widgets.Icon(h[2], k, U(56, 50), S(0.5, 0.4), V(0.5, 0.5), 3)
		Theme.Text({ Text = h[3], Size = UDim2.new(1, -8, 0, 22), Position = S(0.5, 1), AnchorPoint = V(0.5, 1), Max = 20, ZIndex = 5, Parent = k })
		local b = Gloss.BubbleButton({ Parent = root, Size = U(94, 92), Position = U(x + NX, 220), Color = h[1], Radius = 24 })
		Widgets.Icon(h[2], b.Content, U(70, 64), S(0.5, 0.3), V(0.5, 0.5), 5)
		Theme.Text({ Text = h[3], Size = UDim2.new(1, -8, 0, 28), Position = UDim2.new(0.5, 0, 1, -2), AnchorPoint = V(0.5, 1), Max = 25, Stroke = 3, StrokeColor = b.Pal.ink, ZIndex = 9, Parent = b.Content })
	end
	-- pressed / hover poses
	-- pills + tabs
	Kit.DarkPill(root, "121K", U(120, 32), U(24, 340), 2, {})
	Kit.DarkPill(root, "NEW", U(80, 28), U(164, 342), 2, { Top = hex("ff6464"), Bottom = hex("c42a2a") })
	local pl = Gloss.Pill({ Parent = root, Size = U(130, 34), Position = U(34 + NX, 340), Text = "121K", Icon = "$", IconColor = "green" })
	count("Pill + icon", pl.Holder)
	local p2 = Gloss.Pill({ Parent = root, Size = U(76, 30), Position = U(186 + NX, 342), Text = "NEW", Color = "red" })
	count("Pill", p2.Holder)
	for i, t in ipairs({ "Dice", "Luck", "Pets" }) do
		Widgets.Button({ Parent = root, Size = U(100, 38), Position = U(300 + (i - 1) * 110, 338), Color = if i == 1 then "blue" else "grey", Text = t, Max = 20 })
		local tb = Gloss.Tab({ Parent = root, Size = U(112, 44), Position = U(300 + NX + (i - 1) * 118, 336), Text = t, Max = 24, Selected = i == 1, Color = "blue" })
		if i == 1 then count("Tab", tb.Holder) end
	end
	-- bars
	Kit.Bar(root, U(24, 402), U(640, 26), 0.13, "1/8", "slate", 2)
	Kit.Bar(root, U(24, 442), U(640, 30), 0.72, "72%", "green", 2)
	local br = Gloss.Bar({ Parent = root, Position = U(24 + NX, 400), Size = U(676, 30), Value = 0.125, Text = "1/8", Color = "green" })
	count("Bar", br.Holder)
	Gloss.Bar({ Parent = root, Position = U(24 + NX, 442), Size = U(676, 34), Value = 0.72, Text = "72%", Color = "gold" })
	-- tiles
	for i, r in ipairs({ 1, 2, 3, 4, 5, 6 }) do
		local x = 24 + (i - 1) * 88
		local f = Kit.Box(root, U(76, 76), U(x, 496), 2, { Radius = 8, Stroke = 2.5, Top = hex("55607e"), Bottom = hex("2f3550") })
		thumb(f, i, S(0.86, 0.86), S(0.5, 0.54), 4, hex("0a0a10"))
		Theme.Text({ Text = "???", Size = UDim2.new(1, -4, 0, 12), Position = UDim2.new(0.5, 0, 0, 2), AnchorPoint = V(0.5, 0), Max = 11, Stroke = 1.5, ZIndex = 6, Parent = f })
		Theme.Text({ Text = Config.Rarities[r].name, Size = UDim2.new(1, -4, 0, 11), Position = UDim2.new(0.5, 0, 1, -2), AnchorPoint = V(0.5, 1), Max = 10, Stroke = 1.5, ZIndex = 6, Parent = f })
		local rc = Gloss.Colors.Rarity[Config.Rarities[r].name]
		local pal = Gloss.CellPalette(rc, if i % 3 == 0 then "caught" else "missing")
		local t = Gloss.Tile({ Parent = root, Size = U(80, 80), Position = U(x + NX, 494), Color = pal, Button = true })
		if i == 1 then count("Tile", t.Holder) end
		thumb(t.Content, i, S(0.9, 0.9), S(0.5, 0.45), 4, i % 3 ~= 0 and pal.ink)
	end
	Kit.Button({ Parent = root, Size = U(130, 44), Position = U(556, 510), Color = "grey", Text = "LOCKED", Max = 22 })
	count("Well", Gloss.Well({ Parent = root, Size = U(140, 48), Position = U(560 + NX, 508), Text = "LOCKED" }).Holder)
	-- header + card
	local pair = Kit.Headers.blue
	local hd = Kit.Box(root, U(676, 58), U(24, 604), 2, { Radius = 16, Top = Theme.Lighter(pair[1], 0.22), Bottom = pair[2], Stroke = 5 })
	Theme.New("Frame", { BackgroundColor3 = Theme.Darker(pair[2], 0.92), BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -16), Size = UDim2.new(1, 0, 0, 16), ZIndex = 2, Parent = hd })
	Kit.Stripes(hd, 3, 16)
	Theme.Text({ Text = "Monster Index", Size = U(400, 44), Position = U(60, 6), XAlign = "Left", Max = 34, Stroke = 4, ZIndex = 6, Parent = hd })
	Widgets.Button({ Parent = hd, Size = U(44, 44), Position = U(620, 6), Color = "red", Text = "X", Max = 27, Radius = 10, ZIndex = 5 })
	Kit.Card(root, U(330, 110), U(24, 690), 2, { Rays = true })
	local row = Kit.Row(root, 1, 110, 2)
	row.Position, row.Size = U(370, 690), U(330, 110)
	local w = Gloss.Card({ Parent = root, Position = U(24 + NX, 604), Size = U(676, 206), Bezel = 7, Color = "blue", Title = "Monster Index", IconMake = icon("bookblue", 0.74) })
	Gloss.Close({ Parent = w.Holder, AnchorPoint = V(0.5, 0.5), Position = UDim2.new(1, -14, 0, 16), Diameter = 56, ZIndex = 9 })
	count("Card+header", w.Holder)
	local c1 = Gloss.Card({ Parent = w.Content, Position = U(8, 10), Size = U(310, 114) })
	count("Card", c1.Holder)
	count("Card bezel", Gloss.Card({ Size = U(310, 114), Bezel = 6 }).Holder)
	count("Header", w.Header.Holder)
	count("Header plain", Gloss.Header({ Title = "A", Icon = "!", Pattern = false }).Holder)
	count("Header text", Gloss.Header({ Title = "A", Icon = "!" }).Holder)
	Gloss.Card({ Parent = w.Content, Position = U(330, 10), Size = U(318, 114), Fill = "purple", Color = "purple" })
	-- toast
	Widgets.Button({ Parent = root, Size = U(330, 46), Position = U(24, 836), Color = "navy", Text = "New monster: Mossmaw!", Max = 22 })
	local ts = Gloss.Toast({ Parent = root, Size = U(340, 52), Position = U(30 + NX, 834), Text = "New monster: Mossmaw!", Icon = "!", IconColor = "gold", Color = "green", Time = 0 })
	count("Toast", ts.Holder)
	Gloss.Toast({ Parent = root, Size = U(280, 52), Position = U(404 + NX, 834), Text = "Not enough cash", Icon = "$", IconColor = "white", Color = "red", Time = 0 })
end

local function index()
	local C = Gloss.Colors
	-- hud around the window
	for i, h in ipairs({ { "red", "basketred", "Shop", 14, 292 }, { "blue", "book", "Index", 14, 424 }, { "cyan", "pawblue", "Pets", 1358, 330 }, { "purple", "gear", "Admin", 1358, 460 } }) do
		local b = Gloss.BubbleButton({ Parent = root, Size = U(104, 102), Position = U(h[4], h[5]), Color = h[1], Radius = 27 })
		Widgets.Icon(h[2], b.Content, U(80, 74), S(0.5, 0.28), V(0.5, 0.5), 5)
		Theme.Text({ Text = h[3], Size = UDim2.new(1, 0, 0, 32), Position = UDim2.new(0.5, 0, 1, -2), AnchorPoint = V(0.5, 1), Max = 28, Stroke = 3, StrokeColor = b.Pal.ink, ZIndex = 9, Parent = b.Content })
	end
	Gloss.Pill({ Parent = root, Size = U(150, 38), Position = U(22, 706), Text = "121K", Icon = "$", IconColor = "green" })
	local WX, WY, WW, WH = 184, 52, 1100, 688
	local win = Gloss.Card({ Parent = root, Position = U(WX, WY), Size = U(WW, WH), Bezel = 8, Color = C.Header.index, Radius = 28, HeaderH = 74, ZIndex = 3,
		Title = "Monster Index", IconSize = 96, IconMake = icon("bookblue", 0.74), RightPad = 330 })
	Gloss.Close({ Parent = win.Holder, AnchorPoint = V(0.5, 0.5), Position = UDim2.new(1, -20, 0, 20), Diameter = 68, ZIndex = 12 })
	Gloss.Pill({ Parent = win.Header.Holder, AnchorPoint = V(1, 0.5), Position = UDim2.new(1, -74, 0.5, -2), Size = U(176, 40), ZIndex = 8, Text = "3/144", IconMake = icon("pawblue", 0.72), IconColor = "white" })
	local c = win.Content -- 1080 wide
	local zones = { hex("6bd93c"), hex("ff8a3c"), hex("ff5fb0"), hex("19b8a0") }
	local rowH, y0, ZW = 138, 14, 132
	for b = 1, 4 do
		local y = y0 + (b - 1) * (rowH + 6)
		local zone = Config.Biomes[b]
		local open = b < 4
		local zp = if open then Gloss.Palette(zones[b]) else Gloss.CellPalette(zones[b], "missing")
		local t = Gloss.Tile({ Parent = c, Size = U(ZW, rowH - 10), Position = U(12, y + 2), Color = zp, Radius = 20, ZIndex = 4 })
		if b == 1 then t:SetSelected(true) end
		thumb(t.Content, (b - 1) * 8 + (({ 2, 1, 1, 1 })[b]), S(0.66, 0.68), S(0.32, 0.6), 5, not open and zp.ink)
		thumb(t.Content, (b - 1) * 8 + (({ 6, 3, 5, 6 })[b]), S(0.72, 0.74), S(0.68, 0.56), 6, not open and zp.ink)
		Theme.Text({ Text = zone.name, Size = UDim2.new(1, -10, 0, 24), Position = UDim2.new(0.5, 0, 0, 6), AnchorPoint = V(0.5, 0), Max = 17, Stroke = 2.2, StrokeColor = zp.ink, ZIndex = 9, Parent = t.Content })
		if open then
			Gloss.Pill({ Parent = t.Content, AnchorPoint = V(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = U(62, 24), Text = "13%", Color = zones[b], ZIndex = 9 })
		else
			Widgets.Icon("lock", t.Content, U(40, 38), UDim2.new(0.5, 0, 1, -28), V(0.5, 0.5), 9)
		end
		for s = 1, 8 do
			local id = (b - 1) * 8 + s
			local sp = Config.Species[id]
			local rn = Config.Rarities[sp.rarity].name
			local caught = (b == 1 and s == 6) or (b == 2 and s == 2) or (b == 3 and s == 5)
			local cp = Gloss.CellPalette(C.Rarity[rn], if caught then "caught" elseif open then "missing" else "locked")
			local cell = Gloss.Tile({ Parent = c, Size = U(77, 88), Position = U(158 + (s - 1) * 85, y), Color = cp, Radius = 15, ZIndex = 4, Button = true })
			if b == 1 and s == 8 then cell:SetSelected(true) end
			thumb(cell.Content, id, U(76, 76), S(0.5, 0.42), 5, not caught and cp.ink)
			Theme.Text({ Text = if caught then sp.name else rn, Size = UDim2.new(1, -4, 0, 18), Position = UDim2.new(0.5, 0, 1, -6), AnchorPoint = V(0.5, 1), Max = 15, Stroke = 2, StrokeColor = cp.ink, ZIndex = 7, Parent = cell.Content })
		end
		Gloss.Bar({ Parent = c, Position = U(158, y + 98), Size = U(672, 28), Value = if open then 0.125 else 0, Text = if open then "1/8" else "0/8", Color = zones[b], ZIndex = 4 })
	end
	-- right column
	local RX, RW = 850, 220
	local sel = Gloss.Card({ Parent = c, Position = U(RX, 14), Size = U(RW, 290), ZIndex = 4 })
	local rp = Gloss.CellPalette(C.Rarity.Rare, "missing")
	local box = Gloss.Tile({ Parent = sel.Content, Size = U(196, 196), Position = U(8, 8), Color = "blue", Radius = 20, ZIndex = 5 })
	local rays = Kit.Rays(box.Content, 5, 7, 0.86)
	thumb(box.Content, 8, S(0.98, 0.98), S(0.5, 0.5), 7, rp.ink)
	Theme.Text({ Text = "???", Size = U(196, 34), Position = U(8, 206), Max = 30, Stroke = 3, StrokeColor = C.Window.Outline, ZIndex = 7, Parent = sel.Content })
	Gloss.Pill({ Parent = sel.Content, Position = U(56, 244), Size = U(100, 30), Text = "Rare", Color = "blue", ZIndex = 7 })
	local rew = Gloss.Card({ Parent = c, Position = U(RX, 316), Size = U(RW, 184), ZIndex = 4, Fill = "purple", Color = "purple" })
	Theme.Text({ Text = "Meadow reward", Size = U(200, 26), Position = U(6, 10), Max = 22, Stroke = 2.5, StrokeColor = Gloss.Palettes.purple.ink, ZIndex = 7, Parent = rew.Content })
	Widgets.Icon("money", rew.Content, U(92, 80), U(106, 78), V(0.5, 0.5), 7)
	Theme.Text({ Text = "+15% Cash", Size = U(200, 34), Position = U(6, 116), Max = 30, Stroke = 3, StrokeColor = Gloss.Palettes.green.ink, Color = hex("a8ff5e"), ZIndex = 9, Parent = rew.Content })
	Theme.Text({ Text = "7 more to find", Size = U(200, 20), Position = U(6, 150), Max = 16, Stroke = 2, StrokeColor = Gloss.Palettes.purple.ink, ZIndex = 9, Parent = rew.Content })
	local lk = Gloss.Well({ Parent = c, Position = U(RX, 512), Size = U(RW, 64), ZIndex = 4, Radius = 20, Text = "LOCKED", Max = 30 })
	lk.Label.Position = S(0.58, 0.5)
	Widgets.Icon("lock", lk.Content, U(38, 36), UDim2.new(0, 34, 0.5, 0), V(0.5, 0.5), 7)
end

if SCENE.snap == "index" then index() else parts() end
local n = #screen:GetDescendants()
print("#SIG total instances " .. n)
gui_dump(screen, '{"vw":' .. SCENE.vw .. ',"vh":' .. SCENE.vh .. "}")
