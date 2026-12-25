-- Snipe for Monsters :: "Shop" = the ROBUX shop (SFA layout; v19 look: saturated cards in one hue per section, 3D items that
-- stand out of their card, value bands wrapped round it, one buy green, sunken plates for owned / maxed / not needed).
-- Sections: Monster Egg, Rainbow Egg (v20.2: first), featured offer, Money & Range, Dice Upgrades, Lucky Snipe, Gamepasses, Codes.
-- Data: Config.Products / Config.Gamepasses / Config.Eggs (SERVER); snapshot productAmounts, diceUp, passes,
-- luckyCharges, eggs, pen, bag. Buying prompts MarketplaceService directly; id == 0 -> toast (or Action DevGrant in Studio).
-- Widgets + the 2D fallback art live in ShopArt.luau, the 3D item models in Shop3D.luau.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Art = require(script.Parent:WaitForChild("ShopArt"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
-- 3D items (v15); if the module cannot load, every item keeps its 2D art
local Shop3D: any = nil
do
	local ok, mod = pcall(function()
		return require(script.Parent:WaitForChild("Shop3D", 10) :: ModuleScript)
	end)
	if ok and type(mod) == "table" then Shop3D = mod else warn("[UI] Shop3D unavailable, 2D shop art kept", mod) end
end

local Config: any = Kit.Config
local Odds: any = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Odds"))
local New = Theme.New
local hex = Kit.Hex

local M = {}
local Z = 4

----------------------------------------------------------------------------
-- data (defensive defaults mirror SPEC3 so the shop always renders)
----------------------------------------------------------------------------
local DEFAULT_PRODUCTS = {
	{ key = "Money1", section = "Money", robux = 20, id = 0, amount = 1e3 },
	{ key = "Money2", section = "Money", robux = 48, id = 0, amount = 2.5e3 },
	{ key = "Money3", section = "Money", robux = 64, id = 0, amount = 10e3, tag = "Good Value" },
	{ key = "Money4", section = "Money", robux = 160, id = 0, amount = 30e3, tag = "Most Value" },
	{ key = "Range1", section = "Range", robux = 32, id = 0, amount = 100 },
	{ key = "Range2", section = "Range", robux = 80, id = 0, amount = 500, tag = "Good Value" },
	{ key = "Range3", section = "Range", robux = 144, id = 0, amount = 2e3, tag = "Most Value" },
	{ key = "DiceGold", section = "Dice", name = "Gold Dice", robux = 22, id = 0, amount = 1, dice = 2 },
	{ key = "DiceRainbow", section = "Dice", name = "Rainbow Dice", robux = 56, id = 0, amount = 1, dice = 3 },
	{ key = "DiceVoid", section = "Dice", name = "Void Dice", robux = 240, id = 0, amount = 1, dice = 4 },
	{ key = "DiceGlitch", section = "Dice", name = "Glitch Dice", robux = 400, id = 0, amount = 1, dice = 5 },
	{ key = "Lucky1", section = "Lucky", robux = 12, id = 0, amount = 1 },
	{ key = "Lucky3", section = "Lucky", robux = 32, id = 0, amount = 3, tag = "Good Value" },
	{ key = "Lucky10", section = "Lucky", robux = 99, id = 0, amount = 10, tag = "Most Value" },
	{ key = "Scaled1", section = "Egg", robux = 64, id = 0, amount = 1, egg = "Scaled" },
	{ key = "Scaled3", section = "Egg", robux = 160, id = 0, amount = 3, egg = "Scaled" },
	{ key = "Scaled10", section = "Egg", robux = 520, id = 0, amount = 10, egg = "Scaled" },
	{ key = "Rainbow1", section = "Egg", robux = 80, id = 0, amount = 1, egg = "Rainbow" },
	{ key = "Rainbow3", section = "Egg", robux = 200, id = 0, amount = 3, egg = "Rainbow" },
}
local DEFAULT_PASSES = {
	{ key = "x2Cash", name = "x2 Cash", desc = "Double cash from every monster", robux = 149, id = 0 },
	{ key = "x2Range", name = "x2 Range", desc = "Double range from every shot", robux = 149, id = 0 },
}
local DEFAULT_BEAT = { 10, 25, 50, 100, 250, 500 }

-- Roblox policy: paid random items and paid luck (dice, Lucky Snipes, eggs, x2 Luck) are only offered when the server
-- says this player may buy them (snapshot.paidRandom, PolicyService.ArePaidRandomItemsRestricted)
local RANDOM_SECTION = { Dice = true, Lucky = true, Egg = true }
local randomOk = false

local function section(name: string, egg: string?): { any }
	if RANDOM_SECTION[name] and not randomOk then return {} end
	local src = if type(Config.Products) == "table" and #Config.Products > 0 then Config.Products else DEFAULT_PRODUCTS
	local out = {}
	for _, p in ipairs(src) do
		if type(p) == "table" and p.section == name and (egg == nil or p.egg == egg) then table.insert(out, p) end
	end
	if #out == 0 and src ~= DEFAULT_PRODUCTS then
		for _, p in ipairs(DEFAULT_PRODUCTS) do
			if p.section == name and (egg == nil or p.egg == egg) then table.insert(out, p) end
		end
	end
	return out
end

local function passes(): { any }
	local src = if type(Config.Gamepasses) == "table" and #Config.Gamepasses > 0 then Config.Gamepasses else DEFAULT_PASSES
	if randomOk then return src end
	local out = {}
	for _, gp in ipairs(src) do
		if gp.key ~= "x2Luck" then table.insert(out, gp) end
	end
	return out
end

local function amountOf(snap: any, p: any): number
	local pa = snap.productAmounts
	if type(pa) == "table" then
		local v = tonumber(pa[p.key])
		if v then return v end
	end
	return tonumber(p.amount) or 1
end

local function owns(snap: any, key: string): boolean
	local t = snap.passes
	if type(t) ~= "table" then return false end
	if t[key] == true then return true end
	for _, v in ipairs(t) do
		if v == key then return true end
	end
	return false
end

local function diceCount(snap: any, t: number): number
	local d = snap.diceUp
	if type(d) ~= "table" then return 0 end
	return tonumber(d[t]) or tonumber(d[tostring(t)]) or 0
end

local function diceMax(): number
	return tonumber(Config.DiceUpMax) or 8
end

-- the player's best monster income over pen + bag (mirrors the server's Monster Egg rule; PetIncome includes pet.x)
local function bestIncome(snap: any): number
	local best = 0
	local function consider(p: any)
		if Kit.ValidPet(p) then best = math.max(best, Kit.Income(p)) end
	end
	if type(snap.pen) == "table" then
		for _, p in pairs(snap.pen) do consider(p) end
	end
	if type(snap.bag) == "table" then
		for _, p in pairs(snap.bag) do consider(p) end
	end
	return best
end

----------------------------------------------------------------------------
-- purchasing (unchanged behaviour)
----------------------------------------------------------------------------
local function devGrant(api: any, key: string): boolean
	if RunService:IsStudio() then
		api.Action("DevGrant", key)
		return true
	end
	return false
end

-- Robux purchase finished: success jingle (cancel = soft close)
pcall(function()
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, _id, purchased)
		if userId == Players.LocalPlayer.UserId then
			Theme.Sound(if purchased then "buy" else "close")
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, _id, purchased)
		if plr == Players.LocalPlayer then
			Theme.Sound(if purchased then "buy" else "close")
		end
	end)
end)

local function buyProduct(api: any, p: any)
	local id = tonumber(p.id) or 0
	if id == 0 then
		if not devGrant(api, tostring(p.key)) then
			api.Toast("Coming soon!", Theme.GoldText) -- (no id in Config.Products yet)
		end
		return
	end
	Theme.Sound("robux")
	local ok, err = pcall(function()
		MarketplaceService:PromptProductPurchase(Players.LocalPlayer, id)
	end)
	if not ok then
		warn("[UI] PromptProductPurchase failed", err)
		api.Toast("Purchase unavailable right now", Theme.FailRed)
	end
end

local function buyPass(api: any, gp: any)
	local id = tonumber(gp.id) or 0
	if id == 0 then
		if not devGrant(api, tostring(gp.key)) then
			api.Toast("Coming soon!", Theme.GoldText) -- (no id in Config.Gamepasses yet)
		end
		return
	end
	Theme.Sound("robux")
	local ok, err = pcall(function()
		MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, id)
	end)
	if not ok then
		warn("[UI] PromptGamePassPurchase failed", err)
		api.Toast("Purchase unavailable right now", Theme.FailRed)
	end
end

function M.Gift(api: any)
	-- Config.GiftEnabled stays false until gifting is built
	local _ = Config.GiftEnabled
	api.Toast("Gifting coming soon", Theme.GoldText)
end

----------------------------------------------------------------------------
-- layout helpers
----------------------------------------------------------------------------
local function textW(text: string, size: number): number
	local ok, v = pcall(function()
		return TextService:GetTextSize(text, size, Theme.Font, Vector2.new(10000, 1000))
	end)
	if ok and typeof(v) == "Vector2" then return v.X end
	return #text * size * 0.6
end

-- largest text size <= maxSize whose width fits `avail`
local function fitSize(text: string, maxSize: number, minSize: number, avail: number): number
	local s = maxSize
	while s > minSize and textW(text, s) > avail do s -= 1 end
	return s
end

-- columns for n equal cards: all in one row when they fit at minW, else balanced rows (4 -> 2x2, 3 -> 2+1)
local function columns(n: number, iw: number, minW: number, gap: number): number
	local maxC = math.max(1, math.floor((iw + gap) / (minW + gap)))
	if maxC >= n then return n end
	local rows = math.ceil(n / maxC)
	return math.ceil(n / rows)
end

-- grid of n slots (cellW x cellH) centred per row inside a full-width holder. Returns { slot Frames }
local function grid(scroll: Instance, order: number, n: number, cols: number, cellW: number, cellH: number, gap: number, gapY: number): ({ Frame }, number)
	local rows = math.ceil(n / cols)
	local H = rows * cellH + (rows - 1) * gapY
	local holder = New("Frame", { Name = "Grid", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, H), LayoutOrder = order, ZIndex = Z, Parent = scroll })
	local slots = {}
	for i = 1, n do
		local r = (i - 1) // cols
		local c = (i - 1) % cols
		local inRow = math.min(cols, n - r * cols)
		local rowW = inRow * cellW + (inRow - 1) * gap
		local s = New("Frame", { Name = "Slot", BackgroundTransparency = 1, Size = UDim2.fromOffset(cellW, cellH),
			Position = UDim2.new(0.5, -rowW / 2 + c * (cellW + gap), 0, r * (cellH + gapY)), ZIndex = Z, Parent = holder })
		table.insert(slots, s)
	end
	return slots, H
end

-- one centred line of text at `y` of a card, white with the card's own dark hue round it
local function line(parent: Instance, name: string, text: string, y: number, w: number, size: number, ink: Color3, z: number, minSize: number?): TextLabel
	local s = fitSize(text, size, minSize or 10, w)
	return Theme.Text({ Name = name, Text = text, Size = UDim2.fromOffset(w + 12, math.ceil(s * 1.3)), Position = UDim2.new(0.5, 0, 0, y), AnchorPoint = Vector2.new(0.5, 0.5),
		Max = s, Stroke = math.clamp(s * 0.13, 2.5, 4), StrokeColor = ink, ZIndex = z, Parent = parent })
end

-- pictures of the section plates when the 3D ones cannot load
local SECTION_ICON = {
	money = function(cv: Frame, s: number, z: number) Art.BillStack(cv, 50, 42, 84, 3, z, s) end,
	dice = function(cv: Frame, s: number, z: number) Art.Die(cv, 2, s * 0.86, UDim2.fromScale(0.5, 0.5), nil, z, -10, 5) end,
	lucky = function(cv: Frame, s: number, z: number) Art.Clover(cv, 50, 50, 96, z, s, 0) end,
	passes = function(cv: Frame, s: number, z: number) Art.X2(cv, 50, 52, 92, z, s) end,
	egg = function(cv: Frame, s: number, z: number) Art.Egg(cv, s, UDim2.fromScale(0.5, 0.5), nil, z, "Scaled") end,
	rainbow = function(cv: Frame, s: number, z: number) Art.Egg(cv, s, UDim2.fromScale(0.5, 0.5), nil, z, "Rainbow") end,
	codes = function(cv: Frame, s: number, z: number)
		Art.Box(cv, 50, 50, 92, 56, z, { Top = hex("ffe46b"), Bottom = hex("f08a12"), R = 0.2, Rot = -14, Stroke = 2, StrokeColor = Gloss.Palettes.gold.ink, Name = "Ticket" })
		Art.Box(cv, 50, 50, 8, 44, z + 1, { Color = hex("a86400"), T = 0.4, Rot = -14, Name = "Perf" })
	end,
}

-- one hue per section (cards, name plate, lines). Buy green is never a card colour
local HUE = { money = "cyan", range = "red", dice = "purple", lucky = "gold", passes = "blue", egg = "orange", rainbow = "pink", codes = "indigo" }
local DICE_HUE: { [number]: any } = { [2] = "gold", [3] = "pink", [4] = "purple", [5] = hex("22d3a4") }
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, hex("ff4f8f")),
	ColorSequenceKeypoint.new(0.25, hex("ffa02e")),
	ColorSequenceKeypoint.new(0.5, hex("3fd862")),
	ColorSequenceKeypoint.new(0.75, hex("2ea4ff")),
	ColorSequenceKeypoint.new(1, hex("a455ff")),
})

-- section badges as (still) 3D pictures; codes keeps its ticket
local SECTION_3D = { money = "Money1", dice = "DiceGold", lucky = "Lucky1", passes = "x2Cash", egg = "ScaledMini", rainbow = "RainbowMini" }

-- a 3D item; `art` draws the old 2D icon (placeholder while the model is built, and fallback)
local function item3D(o: { [string]: any }, art: () -> GuiObject)
	if Shop3D then
		o.Fallback = art
		o.AnchorPoint = o.AnchorPoint or Vector2.new(0.5, 0.5)
		if pcall(Shop3D.Mount, o) then return end
	end
	art()
end
local function key3D(p: any): string
	return if Shop3D then Shop3D.KeyFor(p) else "Gift"
end

----------------------------------------------------------------------------
-- sig + build
----------------------------------------------------------------------------
function M.ShopSig(snap: any): string
	randomOk = snap.paidRandom == true
	local parts = { tostring(randomOk), if type(snap.diceSet) == "table" then table.concat(snap.diceSet, "") else "" }
	local pa = snap.productAmounts
	if type(pa) == "table" then
		local keys = {}
		for k, v in pairs(pa) do table.insert(keys, tostring(k) .. "=" .. Kit.Fmt(tonumber(v) or 0)) end
		table.sort(keys)
		table.insert(parts, table.concat(keys, ";"))
	end
	for t = 1, 5 do table.insert(parts, tostring(diceCount(snap, t))) end
	for _, gp in ipairs(passes()) do table.insert(parts, tostring(owns(snap, gp.key))) end
	table.insert(parts, tostring(snap.luckyCharges))
	table.insert(parts, Kit.EggsToPlace(snap, "Scaled") .. "/" .. Kit.EggsToPlace(snap, "Rainbow"))
	table.insert(parts, tostring(Kit.Unlocked(snap)))
	-- Monster Egg odds show $/s relative to the best monster: rebuild when the pen / bag best changes
	table.insert(parts, "best=" .. Kit.Fmt(bestIncome(snap)))
	if type(snap.codes) == "table" then
		local keys = {}
		for k, v in pairs(snap.codes) do
			if v then table.insert(keys, tostring(k)) end
		end
		table.sort(keys)
		table.insert(parts, table.concat(keys, "+"))
	end
	return table.concat(parts, ",")
end

function M.Shop(content: Frame, snap: any, c: any, api: any)
	randomOk = snap.paidRandom == true
	local cw = c.cw
	local SB = 8 -- scrollbar
	local PAD = 8
	local iw = cw - SB - 2 * PAD -- usable width inside the scroll
	local S = Kit.Scale(content) -- real pixels per unit: about 0.7 on a phone, 1.25 on a desktop
	local small = S < 0.85
	local function T(size: number): number -- text that must be read is never under 11 real pixels
		return math.max(size, math.ceil(11 / S))
	end
	local BTN = if small then 54 else 46 -- buy button height
	local TOP = 26 -- room above a card for its item to stick out
	local LIP = 6

	New("Frame", { Name = "Track", BackgroundColor3 = Gloss.Colors.Window.Well[1], BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 4), Size = UDim2.new(0, SB, 1, -8), ZIndex = Z - 1, Parent = content }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local scroll = New("ScrollingFrame", {
		Name = "Scroll", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = SB,
		ScrollBarImageColor3 = hex("dbe4ff"), ScrollBarImageTransparency = 0, VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		ZIndex = Z, Parent = content,
	})
	local LIST_PAD = 10
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, LIST_PAD), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = scroll })
	local TOP_PAD = 4
	New("UIPadding", { PaddingTop = UDim.new(0, TOP_PAD), PaddingBottom = UDim.new(0, 18), PaddingLeft = UDim.new(0, PAD), PaddingRight = UDim.new(0, PAD), Parent = scroll })

	local anim = Art.Animator(scroll)
	Art.PolishHeader(c.win)

	-- top-level items (heights tracked for the open animation + jump-to-section)
	local order = 0
	local items: { { inst: GuiObject, h: number, title: string? } } = {}
	local function add(inst: GuiObject, h: number, title: string?)
		order += 1
		inst.LayoutOrder = order
		table.insert(items, { inst = inst, h = h, title = title })
	end
	local function nextOrder(): number
		return order + 1
	end
	local function sectionBanner(title: string, hue: any, icon: string, o: { [string]: any }?)
		local h = Art.Section(scroll, title, hue, nextOrder(), Z, function(cv: Frame, s: number, z: number)
			if SECTION_3D[icon] then
				item3D({ Parent = cv, Key = SECTION_3D[icon], Name = "Badge3D", Size = UDim2.fromScale(1.08, 1.08), Position = UDim2.fromScale(0.5, 0.5), ZIndex = z,
					Scroll = scroll, Still = true }, function()
					local a = Art.Canvas(cv, s, nil, nil, z, "Icon")
					SECTION_ICON[icon](a, s, z)
					return a
				end)
			else
				SECTION_ICON[icon](cv, s, z)
			end
		end, o)
		add(h, 46, title)
	end
	local phase = 0
	local function nextPhase(): number
		phase += 37
		return phase
	end

	local function oddsChip(parent: Instance, pos: UDim2, z: number, onClick: () -> ()): Frame
		local w, h = if small then 70 else 58, if small then 36 else 29
		local b = Gloss.BubbleButton({ Name = "OddsButton", Parent = parent, Color = "blue", Text = "ODDS", Max = T(15), TextStroke = 2, Size = UDim2.fromOffset(w, h), Position = pos,
			ZIndex = z, Lip = 3, Shadow = false, Glint = false, OnClick = onClick })
		Gloss.Touch(b.Btn, w, h, S)
		return b.Holder
	end

	-- buy button along the foot of a card body
	local function footButton(body: Frame, robux: any, z: number, onClick: () -> ())
		Art.PriceButton({ Parent = body, Robux = robux, Size = UDim2.new(1, -20, 0, BTN), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10),
			ZIndex = z, TextSize = 26, S = S, OnClick = onClick })
	end
	local function footWell(body: Frame, text: string, color: any, z: number, tick: boolean?, onClick: (() -> ())?, lift: number?)
		Art.StateWell({ Parent = body, Text = text, Color = color, Tick = tick, Size = UDim2.new(1, -20, 0, BTN), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10 - (lift or 0)),
			ZIndex = z, TextSize = fitSize(text, 22, T(15), body.Parent and (body.Parent.Parent :: any).Size.X.Offset - 44 or 200), S = S, OnClick = onClick })
	end

	-- standard product card in `slot`: item standing out of the top, value band wrapped round it, amount, price.
	-- The best value one of a row is a little bigger than its neighbours
	local function productCard(slot: Frame, p: any, hue: any, iconKind: string, tier: number, amountText: string, onOdds: (() -> ())?)
		local tag = p.tag and tostring(p.tag)
		local most = tag ~= nil and string.find(string.lower(tag), "most") ~= nil
		local grow = if most then 8 else 0 -- (taller; sideways only half of it)
		local w, bh = slot.Size.X.Offset, slot.Size.Y.Offset - TOP + grow - LIP
		local body, holder, _, pal = Art.CardShell(slot, UDim2.new(1, grow / 2, 1, -TOP + grow), UDim2.fromOffset(-grow / 4, TOP - grow), Z, { Color = hue, Anim = anim,
			Phase = nextPhase(), RayCY = 0.32 })
		local zc = Z + 4
		local amountY = bh - 10 - BTN - 19
		local bandH = if small then 28 else 26
		local bandY = amountY - 18 - bandH / 2
		local top, bottom = -TOP + grow + 2, if tag then bandY - 1 else amountY - 12
		local iconPos = UDim2.new(0.5, 0, 0, (top + bottom) / 2)
		item3D({ Parent = body, Key = key3D(p), Size = UDim2.fromOffset(w + 4, bottom - top), Position = iconPos, ZIndex = zc, Scroll = scroll, Hover = body,
			Scale = if tier == 1 then 0.9 elseif tier == 2 then 0.96 else 1 }, function()
			return Art.ProductIcon(body, iconKind, tier, math.floor(math.min(w - 34, bottom - top)), iconPos, zc)
		end)
		line(body, "Amount", amountText, amountY, w - 18, 27, pal.ink, zc + 40, T(12))
		footButton(body, p.robux, zc + 40, function() buyProduct(api, p) end)
		if onOdds then oddsChip(body, UDim2.fromOffset(-5, -7), zc + 50, onOdds) end
		if tag then Art.Strap(holder, tag, bandY, bandH, Z, Z + 60) end
		return body
	end

	local function productGrid(list: { any }, minW: number, build: (Frame, any, number) -> ())
		local n = #list
		local gap = 18 -- (the value bands are wider than their cards)
		local cols = columns(n, iw, minW, gap)
		local cellW = math.floor((iw - gap * (cols - 1)) / cols)
		local cellH = math.floor(math.clamp(cellW * 1.1, 214, 236)) + (BTN - 46) + TOP + LIP
		local slots, H = grid(scroll, nextOrder(), n, cols, cellW, cellH, gap, 8)
		add(slots[1].Parent :: Frame, H)
		for i, p in ipairs(list) do build(slots[i], p, i) end
	end

	------------------------------------------------------------------ eggs
	-- into the pen (first free spot); opened there with the egg's own prompt
	local function eggPlace(parent: Instance, kind: string, pos: UDim2, anchor: Vector2, w: number)
		local nEgg = Kit.EggsToPlace(snap, kind)
		if nEgg <= 0 then return end
		Art.PriceButton({ Parent = parent, Name = "Place", Text = "PLACE (" .. nEgg .. ")", Color = "blue", Size = UDim2.fromOffset(w, if small then 48 else 40),
			AnchorPoint = anchor, Position = pos, ZIndex = Z + 60, TextSize = 21, S = S, OnClick = function()
				api.Close()
				api.Action("PlaceEgg", kind)
			end })
	end

	-- Buy xN buttons for an egg product list inside `parent` at (left, y) spanning width bw. Height 22 + BTN
	local function buyRow(parent: Instance, list: { any }, left: number, y: number, width: number, z: number, ink: Color3)
		local n = #list
		local gap = 12
		local bw = math.floor(math.min(190, (width - gap * (n - 1)) / n))
		local total = n * bw + (n - 1) * gap
		local x0 = left + (width - total) / 2
		for k, p in ipairs(list) do
			local x = x0 + (k - 1) * (bw + gap)
			Theme.Text({ Name = "BuyLabel", Text = "Buy x" .. math.floor(tonumber(p.amount) or 1), Size = UDim2.fromOffset(bw, 22), Position = UDim2.fromOffset(x, y),
				Max = T(17), Stroke = 2.5, StrokeColor = ink, ZIndex = z, Parent = parent })
			Art.PriceButton({ Parent = parent, Robux = p.robux, Size = UDim2.fromOffset(bw, BTN), Position = UDim2.fromOffset(x, y + 23), ZIndex = z, TextSize = 26, S = S,
				OnClick = function() buyProduct(api, p) end })
		end
	end

	local scaled = section("Egg", "Scaled")
	if #scaled > 0 then
		local eggDef = (Config.Eggs and Config.Eggs.Scaled) or {}
		local eggName = tostring(eggDef.name or "Monster Egg")
		sectionBanner(eggName, HUE.egg, "egg")
		-- wide: egg left, everything else beside it. Else the chances get the whole width under the egg (bigger on phones)
		local wide = iw >= 600 and not small
		local tileH, tileY = if wide then 128 else 152, if wide then 93 elseif small then 172 else 200
		local bh = tileY + tileH + 12 + 23 + BTN + 14
		local H = bh + LIP + TOP
		local holder = New("Frame", { Name = "MonsterEgg", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, H), ZIndex = Z, Parent = scroll })
		add(holder, H)
		local W = iw
		local leftW = 212
		local eggX = if wide then leftW / 2 + 2 else 104
		local placing = Kit.EggsToPlace(snap, "Scaled") > 0 -- (the PLACE button sits under the egg)
		local eggTop = -TOP + 2
		local eggBottom = if wide then bh - (if placing then 50 else 6) else tileY - 12
		local eggY = (eggTop + eggBottom) / 2
		local body, _, _, pal = Art.CardShell(holder, UDim2.new(1, 0, 1, -TOP), UDim2.fromOffset(0, TOP), Z, { Color = HUE.egg, Anim = anim, Phase = nextPhase(), Radius = 22, Hover = false,
			RayCX = eggX / W, RayCY = eggY / bh, GlowSize = if wide then 0.42 else 0.36, RayAlpha = 0.76 })
		local zc = Z + 4
		item3D({ Parent = body, Key = "Scaled", Size = UDim2.fromOffset(leftW + 6, eggBottom - eggTop), Position = UDim2.fromOffset(eggX, eggY),
			ZIndex = zc, Scroll = scroll, Hover = body }, function()
			return Art.Egg(body, 140, UDim2.fromOffset(eggX, eggY), Vector2.new(0.5, 0.5), zc, "Scaled")
		end)
		-- title row
		local left = leftW + 8
		local tRight = W - 16
		local titleMax = if wide then 36 else 38
		local tw = math.min(tRight - left - 160, textW(string.upper(eggName), titleMax) + 14)
		Gloss.Title({ Name = "Title", Parent = body, Text = string.upper(eggName), Size = UDim2.fromOffset(tw, 44), Position = UDim2.fromOffset(left, 7), XAlign = "Left",
			Max = titleMax, TextStroke = 4.5, Ink = pal.ink, ZIndex = zc + 4 })
		Art.Ribbon(body, "New!", UDim2.fromOffset(left + tw + 38, 30), 66, 29, zc + 6, anim)
		oddsChip(body, UDim2.new(1, if small then -80 else -70, 0, 12), zc + 6, function()
			api.Open("Odds", "Scaled")
		end)
		Theme.Text({ Name = "Subtitle", Text = "Every monster beats your best!", Size = UDim2.fromOffset(tRight - left, 26), Position = UDim2.fromOffset(left, 50),
			XAlign = "Left", Max = T(20), Stroke = 3, StrokeColor = pal.ink, ZIndex = zc + 4, Parent = body })
		eggPlace(body, "Scaled", if wide then UDim2.new(0, eggX, 1, -10) else UDim2.fromOffset(left + 76, tileY - 28), Vector2.new(0.5, 1), 150)
		-- odds tiles
		local slots = (type(eggDef.slots) == "table" and eggDef.slots) or { 3, 4, 5, 6, 7, 8 }
		local chances = (type(eggDef.chances) == "table" and eggDef.chances) or { 40, 27, 18, 10, 4, 1 }
		local beat = (type(eggDef.beat) == "table" and eggDef.beat) or DEFAULT_BEAT
		local minSize = tonumber(eggDef.minSize) or 2
		local nT = math.min(#slots, 6)
		local tgap = 9
		local stripL = if wide then left else 16
		local stripW = W - stripL - 16
		local tileW = math.floor(math.min(112, (stripW - tgap * (nT - 1)) / math.max(1, nT)))
		local stripX = stripL + (stripW - (nT * tileW + (nT - 1) * tgap)) / 2
		local b = math.max(1, Kit.Unlocked(snap))
		local best = bestIncome(snap)
		for k = 1, nT do
			local sIdx = Kit.SpeciesIndex(b, tonumber(slots[k]) or k)
			local sp = Config.Species[sIdx]
			local r = tonumber(sp and sp.rarity) or 1
			local rcol = Gloss.Colors.Rarity[tostring(Kit.Rarity(r).name)] or Kit.RarityColor(r)
			local x = stripX + (k - 1) * (tileW + tgap)
			local tile = Gloss.Tile({ Name = "Odd", Parent = body, Color = rcol, Size = UDim2.fromOffset(tileW, tileH), Position = UDim2.fromOffset(x, tileY), Radius = 14, ZIndex = zc + 2 })
			local ink = tile.Pal.ink
			if k == nT then -- the rarest one
				tile.Outline.Color, tile.Outline.Thickness = Color3.new(1, 1, 1), 4
				New("UIGradient", { Color = Theme.RainbowSeq(), Rotation = 45, Parent = tile.Outline })
			end
			local thumb = math.min(tileW + 26, if small then 104 else 88) -- (a monster fills about 2/3 of its picture)
			if sp then
				Thumbs.Make({ Parent = tile.Content, s = sIdx, m = 1, Size = UDim2.fromOffset(thumb, thumb), Position = UDim2.new(0.5, 0, 0, 3), AnchorPoint = Vector2.new(0.5, 0),
					ZIndex = zc + 4 })
			end
			-- chance, straddling the top edge
			Art.Chip(tile.Content, tostring(chances[k] or 0) .. "%", UDim2.fromOffset(math.min(tileW - 10, 62), 26), UDim2.new(0.5, 0, 0, -11), zc + 10,
				{ Anchor = Vector2.new(0.5, 0), Max = T(18), Stroke = 2.5 })
			-- "+N% BETTER"
			local pct = tonumber(beat[k]) or 0
			local pctH, wordH = 22, if small then 20 else 14
			local foot = if small then 26 else 23
			Theme.Text({ Name = "Pct", Text = "+" .. pct .. "%", Size = UDim2.new(1, -2, 0, pctH + 2), Position = UDim2.new(0.5, 0, 1, -foot - wordH - pctH + 2), AnchorPoint = Vector2.new(0.5, 0),
				Max = 22, Stroke = 3, StrokeColor = ink, Color = hex("fff27a"), ZIndex = zc + 13, Parent = tile.Content })
			Theme.Text({ Name = "Word", Text = "BETTER", Size = UDim2.new(1, -4, 0, wordH + 1), Position = UDim2.new(0.5, 0, 1, -foot - wordH), AnchorPoint = Vector2.new(0.5, 0),
				Max = T(13), Stroke = 2, StrokeColor = ink, ZIndex = zc + 13, Parent = tile.Content })
			-- resulting income: at least best * (1 + beat%), never below the species' natural income at the egg's min size
			if sp then
				local natural = Kit.Income({ s = sIdx, z = minSize, m = 1 })
				local inc = if best > 0 then math.max(best * (1 + pct / 100), natural) else natural
				Theme.Text({ Name = "Income", Text = Kit.Money(inc) .. "/s", Size = UDim2.new(1, -4, 0, foot - 5), Position = UDim2.new(0.5, 0, 1, -foot), AnchorPoint = Vector2.new(0.5, 0),
					Max = T(16), Stroke = 2.5, StrokeColor = ink, Color = hex("b8ff9a"), ZIndex = zc + 13, Parent = tile.Content })
			end
		end
		buyRow(body, scaled, stripL, tileY + tileH + 10, stripW, zc + 20, pal.ink)
	end

	local rainbow = section("Egg", "Rainbow")
	if #rainbow > 0 then
		local eggDef = (Config.Eggs and Config.Eggs.Rainbow) or {}
		sectionBanner(tostring(eggDef.name or "Rainbow Egg"), HUE.rainbow, "rainbow", { Rainbow = true })
		local placeable = Kit.EggsToPlace(snap, "Rainbow") > 0 -- (the PLACE button sits under the egg)
		local bh = 122 + 23 + BTN + 14
		if placeable then bh += 20 end
		local H = bh + LIP + TOP
		local holder = New("Frame", { Name = "RainbowEgg", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, H), ZIndex = Z, Parent = scroll })
		add(holder, H)
		local top, bottom = -TOP + 2, bh - (if placeable then (if small then 60 else 50) else 4)
		local body, _, _, pal = Art.CardShell(holder, UDim2.new(1, 0, 1, -TOP), UDim2.fromOffset(0, TOP), Z, { Color = "purple", Seq = RAINBOW, GradRot = 12, Anim = anim, Phase = nextPhase(),
			RayCX = 108 / iw, RayCY = 0.42, GlowSize = 0.4, Hover = false, Radius = 22 })
		local zc = Z + 6
		item3D({ Parent = body, Key = "Rainbow", Size = UDim2.fromOffset(212, bottom - top), Position = UDim2.fromOffset(108, (top + bottom) / 2),
			ZIndex = zc, Scroll = scroll, Hover = body }, function()
			return Art.Egg(body, 124, UDim2.fromOffset(104, (top + bottom) / 2), Vector2.new(0.5, 0.5), zc, "Rainbow")
		end)
		oddsChip(body, UDim2.new(1, if small then -80 else -70, 0, 12), zc + 10, function()
			api.Open("Odds", "Rainbow")
		end)
		eggPlace(body, "Rainbow", UDim2.new(0, 108, 1, -10), Vector2.new(0.5, 1), 150)
		local left = 220
		local tw = iw - left - 16
		Gloss.Title({ Name = "Title", Parent = body, Text = string.upper(tostring(eggDef.name or "Rainbow Egg")), Size = UDim2.fromOffset(math.min(tw - 84, 340), 44),
			Position = UDim2.fromOffset(left, 7), XAlign = "Left", Max = 36, TextStroke = 4.5, Ink = pal.ink, ZIndex = zc + 4 })
		Theme.Text({ Name = "Desc", Text = tostring(eggDef.desc or "Hatches a random Rainbow MASSIVE monster!"), Size = UDim2.fromOffset(tw, 56), Position = UDim2.fromOffset(left, 52),
			XAlign = "Left", Max = T(20), Stroke = 3, StrokeColor = pal.ink, ZIndex = zc + 4, Parent = body })
		buyRow(body, rainbow, left, bh - 14 - BTN - 23, tw, zc + 20, pal.ink)
	end

	------------------------------------------------------------------ the one featured offer
	if randomOk then
		local lucky = section("Lucky")
		local best = lucky[#lucky]
		local cardH = 104
		local holder = New("Frame", { Name = "Highlight", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, cardH + 36), ZIndex = Z, Parent = scroll })
		add(holder, cardH + 36)
		local body, shell, sc, pal = Art.CardShell(holder, UDim2.new(1, 0, 0, cardH), UDim2.fromOffset(0, 34), Z, { Name = "Hero", Color = HUE.lucky, Radius = 22, Hover = false,
			Anim = anim, RayCX = 0.13, RayCY = 0.45, RayAlpha = 0.82, GlowAlpha = 0.9, GlowSize = 0.24, Phase = 12 })
		if Gloss.Tier() == "FULL" then Art.Shine(body, UDim.new(0, 22), Z + 3, anim, { Alpha = 0.6, Period = 6, Sweep = 1.1, Phase = 1.4 }) end
		local n = if best then math.floor(amountOf(snap, best)) else 10
		local label = "+" .. n .. " Lucky Snipes!"
		local left, priceW = 186, if small then 146 else 138
		local tw = iw - left - priceW - 34
		Gloss.Title({ Name = "Label", Parent = body, Text = label, XAlign = "Left", Size = UDim2.fromOffset(tw, 46), Position = UDim2.fromOffset(left, 7), Ink = pal.ink, ZIndex = Z + 6,
			Max = fitSize(label, 40, 14, tw - 8), TextStroke = 4.5 })
		-- the pot of clovers, taller than its card
		local potPos = UDim2.fromOffset(94, 31)
		item3D({ Parent = body, Key = if best then key3D(best) else "Lucky10", Size = UDim2.fromOffset(196, 138), Position = potPos, ZIndex = Z + 6, Scroll = scroll, Hover = body }, function()
			local cv = Art.Canvas(body, 90, potPos, Vector2.new(0.5, 0.5), Z + 6, "Clover")
			Art.Clover(cv, 50, 50, 92, Z + 6, 90, 0)
			return cv
		end)
		local tagW = 0
		if best and best.tag then
			tagW = math.ceil(textW(tostring(best.tag), 20)) + 30
			Art.Ribbon(body, tostring(best.tag), UDim2.fromOffset(left + tagW / 2, 74), tagW, 29, Z + 8, nil)
		end
		if best then
			-- drawn like every other price; the whole card is the button
			local price = Gloss.Bubble({ Name = "PriceChip", Parent = body, Color = "green", Size = UDim2.fromOffset(priceW, 60), AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -16, 0.5, 0), ZIndex = Z + 6 })
			Art.PriceRow(price.Content, tostring(best.robux or "?"), 32, Z + 9, price.Pal, true)
		end
		local hit = New("TextButton", { Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 30, Parent = body })
		Art.Hoverable(hit, sc, 1.015, 0.98)
		hit.Activated:Connect(function()
			Theme.Sound("click")
			if best then buyProduct(api, best) end
		end)
		if best then
			oddsChip(body, UDim2.fromOffset(left + (if tagW > 0 then tagW + 10 else 0), if small then 56 else 59), Z + 32, function() api.Open("Odds", "Lucky") end)
		end
		local _ = shell
	end

	------------------------------------------------------------------ Money & Range
	local money = section("Money")
	local range = section("Range")
	if #money > 0 or #range > 0 then
		sectionBanner("Money & Range", HUE.money, "money")
	end
	if #money > 0 then
		productGrid(money, 150, function(slot, p, i)
			productCard(slot, p, HUE.money, "Money", math.clamp(i, 1, 4), "+" .. Kit.Money(amountOf(snap, p)))
		end)
	end
	if #range > 0 then
		productGrid(range, 150, function(slot, p, i)
			productCard(slot, p, HUE.range, "Range", math.clamp(i, 1, 3), "+" .. Kit.Fmt(amountOf(snap, p)) .. " Range")
		end)
	end

	------------------------------------------------------------------ Dice Upgrades
	local dice = section("Dice")
	if #dice > 0 then
		sectionBanner("Dice Upgrades", HUE.dice, "dice")
		local maxN = diceMax()
		local n = #dice
		local gap = 14
		local cols = columns(n, iw, 150, gap)
		local cellW = math.floor((iw - gap * (cols - 1)) / cols)
		local barH = if small then 26 else 22
		local cellH = math.floor(math.clamp(cellW * 1.1, 214, 230)) + (BTN - 46) + barH + 8 + TOP + LIP
		local slots, H = grid(scroll, nextOrder(), n, cols, cellW, cellH, gap, 8)
		add(slots[1].Parent :: Frame, H)
		for i, p in ipairs(dice) do
			local slot = slots[i]
			local t = math.clamp(tonumber(p.dice) or (i + 1), 1, 5)
			local def = Kit.DiceDef(t)
			local have = diceCount(snap, t)
			local full = have >= maxN
			local helps = Odds.DieHelps(snap.diceSet, t)
			local dead = not full and not helps
			local hue: any = DICE_HUE[t] or HUE.dice
			if dead then hue = Art.Dusty(Gloss.Palette(hue).mid) end
			local body, _, _, pal = Art.CardShell(slot, UDim2.new(1, 0, 1, -TOP), UDim2.fromOffset(0, TOP), Z, { Color = hue, Locked = dead, Seq = if t == 3 and not dead then RAINBOW else nil,
				GradRot = if t == 3 then 45 else nil, Anim = anim, Phase = nextPhase(), RayCY = 0.32 })
			local zc = Z + 4
			local w, bh = cellW, cellH - TOP - LIP
			local barY = bh - 10 - BTN - 8 - barH / 2
			local nameY = barY - barH / 2 - 18
			local name = tostring(p.name or ((def.name or "?") .. " Dice")):gsub("Golden", "Gold")
			line(body, "Title", name, nameY, w - 14, 25, pal.ink, zc + 40, T(12))
			local top, bottom = -TOP + 2, nameY - 13
			local cy = (top + bottom) / 2
			item3D({ Parent = body, Key = key3D(p), Size = UDim2.fromOffset(w + 4, bottom - top), Position = UDim2.new(0.5, 0, 0, cy), ZIndex = zc, Scroll = scroll,
				Hover = body }, function()
				return Art.Die(body, t, math.floor((bottom - top) * 0.72), UDim2.new(0.5, -4, 0, cy), nil, zc, -12, 6)
			end)
			-- "+1" sticker
			local plus = Gloss.Pill({ Name = "Plus", Parent = body, Color = "indigo", Text = "+1", Max = 22, TextStroke = 3, Size = UDim2.fromOffset(46, 30), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -28, 0, bottom - 18), ZIndex = zc + 30 })
			plus.Holder.Rotation = 8
			Gloss.Bar({ Name = "Progress", Parent = body, Color = if full then "gold" else "green", Value = have / math.max(1, maxN), Text = have .. "/" .. maxN, Max = T(17), TextStroke = 2.5,
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, barY), Size = UDim2.new(1, -24, 0, barH), ZIndex = zc + 36 })
			if full then
				footWell(body, "MAX", pal, zc + 40, true, function() api.Toast("Maxed out!", Theme.GoldText) end)
			elseif not helps then
				-- 8 dice at most: one more of this type would never be rolled, so it is not sold
				footWell(body, "NOT NEEDED", pal, zc + 40, false, function() api.Toast("Your " .. Config.MaxDice .. " dice are already this good or better!", Theme.GoldText) end, LIP) -- (a matte card has no lip)
			else
				footButton(body, p.robux, zc + 40, function() buyProduct(api, p) end)
			end
			oddsChip(body, UDim2.fromOffset(-5, -7), zc + 50, function() api.Open("Odds", "Die" .. t) end)
		end
	end

	------------------------------------------------------------------ Lucky Snipe
	local lucky = section("Lucky")
	if #lucky > 0 then
		sectionBanner("Lucky Snipe", HUE.lucky, "lucky")
		productGrid(lucky, 150, function(slot, p, i)
			local amt = math.floor(amountOf(snap, p))
			productCard(slot, p, HUE.lucky, "Lucky", math.clamp(i, 1, 3), "+" .. amt .. " Lucky Snipe" .. (if amt == 1 then "" else "s"), function()
				api.Open("Odds", "Lucky")
			end)
		end)
		local charges = tonumber(snap.luckyCharges) or 0
		if charges > 0 then
			local text = "You have " .. charges .. " Lucky Snipe" .. (if charges == 1 then "" else "s") .. " ready!"
			local holder = New("Frame", { Name = "LuckyNote", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), ZIndex = Z, Parent = scroll })
			add(holder, 34)
			local note = Gloss.Well({ Name = "Note", Parent = holder, Size = UDim2.fromOffset(math.ceil(textW(text, 19)) + 74, 34), Radius = UDim.new(0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5), ZIndex = Z }).Holder
			local cv = Art.Canvas(note, 26, UDim2.new(0, 12, 0.5, 0), Vector2.new(0, 0.5), Z + 2, "Clover")
			Art.Clover(cv, 50, 50, 96, Z + 2, 26, 0)
			Theme.Text({ Name = "Text", Text = text, Size = UDim2.new(1, -58, 1, -4), Position = UDim2.new(0, 44, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
				Max = 19, Stroke = 2.5, StrokeColor = Gloss.Colors.Window.Outline, Color = hex("c8ffb4"), ZIndex = Z + 3, Parent = note })
		end
	end

	------------------------------------------------------------------ Gamepasses
	local gps = passes()
	if #gps > 0 then
		sectionBanner("Gamepasses", HUE.passes, "passes")
		local n = #gps
		local gap = 14
		local cols = columns(n, iw, 190, gap)
		local cellW = math.floor((iw - gap * (cols - 1)) / cols)
		local cellH = 252 + (BTN - 46) + TOP + LIP
		local slots, H = grid(scroll, nextOrder(), n, cols, cellW, cellH, gap, 8)
		add(slots[1].Parent :: Frame, H)
		for i, gp in ipairs(gps) do
			local slot = slots[i]
			local key = tostring(gp.key)
			local lk = string.lower(key)
			local isCash = string.find(lk, "cash") ~= nil
			local isRange = string.find(lk, "range") ~= nil
			local base: Color3 = if typeof(gp.color) == "Color3" then gp.color elseif isCash then hex("3aa0ff") elseif isRange then hex("a64dff") else hex("5bd85b")
			local owned = owns(snap, key)
			local body, _, _, pal = Art.CardShell(slot, UDim2.new(1, 0, 1, -TOP), UDim2.fromOffset(0, TOP), Z, { Color = base, Anim = anim, Phase = nextPhase(), RayCY = 0.3 })
			local zc = Z + 4
			local w, bh = cellW, cellH - TOP - LIP
			local descH = if small then 44 else 40
			local descY = bh - 10 - BTN - 5 - descH / 2
			local nameY = descY - descH / 2 - 18
			line(body, "Title", tostring(gp.name or key), nameY, w - 24, 34, pal.ink, zc + 40, T(14))
			Theme.Text({ Name = "Desc", Text = tostring(gp.desc or ""), Size = UDim2.new(1, -22, 0, descH), Position = UDim2.new(0.5, 0, 0, descY), AnchorPoint = Vector2.new(0.5, 0.5),
				Max = T(17), Stroke = 2.5, StrokeColor = pal.ink, ZIndex = zc + 40, Parent = body })
			local top, bottom = -TOP + 2, nameY - 14
			local iconPos = UDim2.new(0.5, 0, 0, (top + bottom) / 2)
			item3D({ Parent = body, Key = key3D(gp), Size = UDim2.fromOffset(w, bottom - top), Position = iconPos, ZIndex = zc + 1, Scroll = scroll, Hover = body }, function()
				local isz = math.floor((bottom - top) * 0.8)
				local cv = Art.Canvas(body, isz, iconPos, Vector2.new(0.5, 0.5), zc + 1, "Icon")
				if isCash then
					Art.BillStack(cv, 50, 42, 80, 5, zc + 1, isz)
				elseif isRange then
					Art.Target(cv, 50, 50, 84, zc + 1, isz)
				else
					Art.Clover(cv, 50, 50, 90, zc + 1, isz, 0)
				end
				return cv
			end)
			if key == "x2Luck" then
				oddsChip(body, UDim2.fromOffset(-5, -7), zc + 50, function() api.Open("Odds", "x2Luck") end)
			end
			if owned then
				footWell(body, "OWNED", pal, zc + 40, true)
				Art.CheckBadge(body, UDim2.new(1, -10, 0, 8), 40, zc + 45)
			else
				footButton(body, gp.robux, zc + 40, function() buyPass(api, gp) end)
			end
		end
	end

	------------------------------------------------------------------ Codes (bottom)
	sectionBanner("Codes", HUE.codes, "codes")
	local codeH = 84
	local cholder = New("Frame", { Name = "Codes", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, codeH), ZIndex = Z, Parent = scroll })
	add(cholder, codeH)
	local cbody = Art.CardShell(cholder, UDim2.fromScale(1, 1), nil, Z, { Color = HUE.codes, Rays = false, Hover = false, Radius = 22 })
	local inputH = if small then 54 else 48
	local well = Gloss.Well({ Name = "CodeWell", Parent = cbody, Size = UDim2.new(1, -196, 0, inputH), H = inputH, Position = UDim2.new(0, 14, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		Radius = 16, ZIndex = Z + 5 })
	local box = New("TextBox", {
		Name = "CodeBox",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Font = Theme.Font,
		Text = "",
		PlaceholderText = "Enter code...",
		PlaceholderColor3 = hex("aebcf5"),
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = Z + 6,
		Parent = well.Holder,
	})
	New("UITextSizeConstraint", { MaxTextSize = 24, Parent = box })
	New("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), Parent = box })
	api.SetCodeBox(box)
	local busy = false
	local function redeem()
		if busy then return end
		local text = string.upper((box.Text:gsub("%s", "")))
		if text == "" then
			api.Toast("Type a code first!", Theme.FailRed)
			return
		end
		busy = true
		box:ReleaseFocus()
		api.Action("Code", text, function(res)
			busy = false
			if type(res) == "table" and res.ok and box.Parent then
				box.Text = ""
			end
		end)
	end
	Art.PriceButton({ Parent = cbody, Name = "Redeem", Text = "REDEEM", Size = UDim2.fromOffset(156, inputH), AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0), ZIndex = Z + 8, TextSize = 25, S = S, OnClick = redeem })
	box.FocusLost:Connect(function(enter)
		if enter then redeem() end
	end)
	local used = {}
	if type(snap.codes) == "table" then
		for k, v in pairs(snap.codes) do
			if v then table.insert(used, string.upper(tostring(k))) end
		end
	end
	table.sort(used)
	if #used > 0 then
		local text = "Redeemed: " .. table.concat(used, ", ")
		local note = Theme.Text({ Name = "Note", Text = text, Size = UDim2.new(1, 0, 0, 24), Max = T(17), Stroke = 2, StrokeColor = Gloss.Colors.Window.Outline,
			Color = Gloss.Colors.Window.SubText, ZIndex = Z, Parent = scroll })
		add(note, 24)
	end

	------------------------------------------------------------------ open animation (first build only): staggered pop-in
	if c.firstBuild then
		local shown = 0
		for i, it in ipairs(items) do
			if shown > 7 then break end
			shown += 1
			local sc = it.inst:FindFirstChildOfClass("UIScale") or New("UIScale", { Parent = it.inst })
			sc.Scale = 0.86
			TweenService:Create(sc, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.03 * i), { Scale = 1 }):Play()
		end
	end

	-- jump to a section on open (arg: "Dice" | "Lucky" | "Gamepasses" | "Egg" | "Codes")
	if c.firstBuild and type(c.arg) == "string" then
		local want = string.lower(c.arg)
		local y = TOP_PAD
		local target: number? = nil
		for _, it in ipairs(items) do
			if it.title and string.find(string.lower(it.title), want, 1, true) then
				target = y
				break
			end
			y += it.h + LIST_PAD
		end
		if target then
			local ty = target
			task.defer(function()
				-- (a CanvasPosition is in real pixels, `ty` in design units, and the window is still growing: set again until it stands)
				local mine: Vector2? = nil
				for _ = 1, 30 do
					task.wait()
					if not scroll.Parent or (mine and (scroll.CanvasPosition - mine).Magnitude > 2) then return end
					scroll.CanvasPosition = Vector2.new(0, math.max(0, ty - 4) * Kit.Scale(scroll))
					mine = scroll.CanvasPosition
				end
			end)
		end
	end
	return scroll
end

return M
