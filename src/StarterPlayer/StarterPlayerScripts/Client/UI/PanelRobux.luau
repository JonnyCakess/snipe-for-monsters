-- Snipe for Monsters :: "Shop" = the ROBUX shop (SFA layout, v9 polish: glossy cards with rotating sunbursts, ribbons,
-- coloured section banners, frame-built icons, Monster Egg odds that show how much better each hatch beats your best).
-- Sections: highlight banner, Money & Range, Dice Upgrades, Lucky Snipe, Gamepasses, Monster Egg, Rainbow Egg, Codes.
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
local PAL = Art.Pal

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
	{ key = "Rainbow1", section = "Egg", robux = 80, id = 0, amount = 1, egg = "Rainbow", limited = true },
	{ key = "Rainbow3", section = "Egg", robux = 200, id = 0, amount = 3, egg = "Rainbow", limited = true },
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

-- small currency glyph for amount rows
local function currencyIcon(parent: Instance, kind: string, size: number, z: number): Frame
	local a = Art.Canvas(parent, size, UDim2.new(0, 0, 0.5, 0), Vector2.new(0, 0.5), z, "Currency")
	if kind == "money" then
		Art.Bill(a, 50, 50, 96, 56, z, -8, 1.5)
	elseif kind == "range" then
		Art.Target(a, 50, 50, 92, z, size)
	else
		Art.Clover(a, 50, 50, 96, z, size, 0)
	end
	return a
end

-- "[icon] +$453Qi" centred at y, big white outlined text
local function amountRow(parent: Instance, text: string, kind: string, y: number, w: number, z: number, maxSize: number)
	local icon = 24
	local s = fitSize(text, maxSize, 10, w - 22 - icon - 4)
	local tw = math.ceil(textW(text, s)) + 6
	local row = New("Frame", { Name = "Amount", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, y),
		Size = UDim2.fromOffset(icon + 4 + tw, 30), ZIndex = z, Parent = parent })
	currencyIcon(row, kind, icon, z + 1)
	local l = Theme.Text({ Name = "Label", Text = text, Size = UDim2.fromOffset(tw, 30), Position = UDim2.fromOffset(icon + 4, 0), Max = s, Stroke = 3,
		ZIndex = z + 2, Parent = row })
	l.TextScaled = false
	l.TextSize = s
	return row
end

local function oddsChip(parent: Instance, pos: UDim2, z: number, onClick: () -> ()): Frame
	local f = Art.Chip(parent, "ODDS", UDim2.fromOffset(50, 22), pos, z, { Max = 13 })
	local b = New("TextButton", { Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 3, Parent = f })
	b.Activated:Connect(function()
		Theme.Sound("click")
		onClick()
	end)
	return f
end

-- check mark badge (OWNED)
local function checkBadge(parent: Instance, pos: UDim2, s: number, z: number)
	local a = Art.Canvas(parent, s, pos, Vector2.new(0.5, 0.5), z, "Check")
	Art.Box(a, 50, 50, 100, 100, z, { Top = hex("7df25f"), Bottom = hex("22a038"), R = 0.5, Stroke = 2.5, Name = "Disc" })
	Art.Box(a, 38, 58, 12, 34, z + 1, { Color = Color3.new(1, 1, 1), R = 0.5, Rot = -45, Name = "Tick1" })
	Art.Box(a, 58, 48, 12, 56, z + 1, { Color = Color3.new(1, 1, 1), R = 0.5, Rot = 40, Name = "Tick2" })
end

-- small icons for the section badges
local SECTION_ICON = {
	money = function(cv: Frame, s: number, z: number) Art.BillStack(cv, 50, 42, 84, 3, z, s) end,
	dice = function(cv: Frame, s: number, z: number) Art.Die(cv, 2, s * 0.86, UDim2.fromScale(0.5, 0.5), nil, z, -10, 5) end,
	lucky = function(cv: Frame, s: number, z: number) Art.Clover(cv, 50, 50, 96, z, s, 0) end,
	passes = function(cv: Frame, s: number, z: number) Art.X2(cv, 50, 52, 92, z, s) end,
	egg = function(cv: Frame, s: number, z: number) Art.Egg(cv, s, UDim2.fromScale(0.5, 0.5), nil, z, "Scaled") end,
	rainbow = function(cv: Frame, s: number, z: number) Art.Egg(cv, s, UDim2.fromScale(0.5, 0.5), nil, z, "Rainbow") end,
	codes = function(cv: Frame, s: number, z: number)
		Art.Box(cv, 50, 50, 92, 56, z, { Top = hex("ffe46b"), Bottom = hex("f08a12"), R = 0.2, Rot = -14, Stroke = 2, Name = "Ticket" })
		Art.Box(cv, 50, 50, 8, 44, z + 1, { Color = hex("a86400"), T = 0.4, Rot = -14, Name = "Perf" })
	end,
}

-- dice title colours
local DICE_TITLE = {
	[2] = { hex("fff3a0"), hex("ffc21a") },
	[4] = { hex("ecdcff"), hex("b98aff") },
	[5] = { hex("e0fff6"), hex("5ff0c0") },
}
local DICE_CARD: { [number]: any } = {
	[2] = { hex("ffd84a"), hex("e8770e") },
	[3] = "rainbow",
	[4] = { hex("a66bff"), hex("3f1694") },
	[5] = { hex("4fe0bf"), hex("0f6f68") },
}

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
	local PAD = 6
	local iw = cw - SB - 2 * PAD -- usable width inside the scroll
	local phone = false
	pcall(function()
		local vp = workspace.CurrentCamera.ViewportSize
		phone = math.min(vp.X, vp.Y) < 500
	end)
	local TS = if phone then 2 else 0 -- extra text size on small screens

	-- backdrop + scrollbar track
	local back = New("Frame", { Name = "Backdrop", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z - 1, Parent = content })
	New("UICorner", { CornerRadius = UDim.new(0, 12), Parent = back })
	New("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("2c2940"), hex("1c1b27")), Parent = back })
	local track = New("Frame", { Name = "Track", BackgroundColor3 = hex("121219"), BackgroundTransparency = 0.2, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -1, 0, 6), Size = UDim2.new(0, SB - 2, 1, -12), ZIndex = Z - 1, Parent = content })
	New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = track })

	local scroll = New("ScrollingFrame", {
		Name = "Scroll", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = SB,
		ScrollBarImageColor3 = hex("c9b4ff"), ScrollBarImageTransparency = 0.1, VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		ZIndex = Z, Parent = content,
	})
	local LIST_PAD = 12
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, LIST_PAD), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = scroll })
	local TOP_PAD = 10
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
	local function sectionBanner(title: string, pal: { Color3 }, icon: string, o: { [string]: any }?)
		local h = Art.Section(scroll, title, pal, nextOrder(), Z, function(cv: Frame, s: number, z: number)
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

	-- standard product card in `slot` (ribbon above, icon on rays, amount, price button)
	local RIB = 12
	local function productCard(slot: Frame, p: any, pal: { Color3 }, iconKind: string, tier: number, amountText: string, currency: string, onOdds: (() -> ())?)
		local w, h = slot.Size.X.Offset, slot.Size.Y.Offset - RIB
		local body, holder = Art.CardShell(slot, UDim2.new(1, 0, 1, -RIB), UDim2.fromOffset(0, RIB), Z, { Top = pal[1], Bottom = pal[2], Anim = anim,
			Phase = nextPhase(), RayCY = 0.36 })
		local zc = Z + 4
		local iconArea = h - 112
		local isz = math.floor(math.min(w - 34, iconArea + 4))
		local rib = if p.tag then 12 else 0 -- keep clear of the ribbon
		local iconPos = UDim2.new(0.5, 0, 0, 16 + iconArea / 2)
		item3D({ Parent = body, Key = key3D(p), Size = UDim2.fromOffset(w - 10, iconArea + 24 - rib), Position = UDim2.new(0.5, 0, 0, 16 + (iconArea + rib) / 2), ZIndex = zc, Scroll = scroll, Hover = body,
			Scale = if tier == 1 then 0.82 elseif tier == 2 then 0.93 else 1 }, function()
			return Art.ProductIcon(body, iconKind, tier, isz, iconPos, zc)
		end)
		amountRow(body, amountText, currency, h - 72, w, zc + 40, 21 + TS)
		Art.PriceButton({ Parent = body, Robux = p.robux, Size = UDim2.new(1, -20, 0, 36), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14),
			ZIndex = zc + 40, TextSize = 21, OnClick = function() buyProduct(api, p) end })
		if onOdds then oddsChip(body, UDim2.fromOffset(8, 8), zc + 50, onOdds) end
		if p.tag then
			Art.Ribbon(holder, tostring(p.tag), UDim2.new(0.5, 0, 0, 0), math.clamp(textW(tostring(p.tag), 15) + 30, 84, w - 16), 26, Z + 60, anim)
		end
		return body
	end

	local function productGrid(list: { any }, minW: number, build: (Frame, any, number) -> ())
		local n = #list
		local gap = 12
		local cols = columns(n, iw, minW, gap)
		local cellW = math.floor((iw - gap * (cols - 1)) / cols)
		local cellH = math.floor(math.clamp(cellW * 1.08, 214, 240)) + RIB
		local slots, H = grid(scroll, nextOrder(), n, cols, cellW, cellH, gap, 14)
		add(slots[1].Parent :: Frame, H)
		for i, p in ipairs(list) do build(slots[i], p, i) end
	end

	------------------------------------------------------------------ highlight banner
	if randomOk then
		local lucky = section("Lucky")
		local best = lucky[#lucky]
		local holder = New("Frame", { Name = "Highlight", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 62), ZIndex = Z, Parent = scroll })
		add(holder, 62)
		local w = math.min(iw - 40, 470)
		local sc = New("UIScale", { Parent = holder })
		local shadow = New("Frame", { Name = "Shadow", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 5), Size = UDim2.fromOffset(w, 50), ZIndex = Z, Parent = holder })
		New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = shadow })
		local pill = New("Frame", { Name = "Pill", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, 50), ZIndex = Z + 1, Parent = holder })
		New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = pill })
		Theme.Stroke(pill, 3.5, Art.Ink, true)
		New("UIGradient", { Rotation = 90, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, hex("9cf76c")),
			ColorSequenceKeypoint.new(0.5, hex("4fd24a")),
			ColorSequenceKeypoint.new(0.52, hex("3cc23e")),
			ColorSequenceKeypoint.new(1, hex("1f9a34")),
		}), Parent = pill })
		Theme.Stripes(pill, Z + 1, 0.9, 4)
		Art.Gloss(pill, Z + 2, UDim.new(0.5, 0), 0.48, 0.5)
		Art.Shine(pill, UDim.new(0.5, 0), Z + 3, anim, { Alpha = 0.5, Period = 3.4, Sweep = 1, Phase = 0.55 })
		local n = if best then math.floor(amountOf(snap, best)) else 10
		local label = "+" .. n .. " Lucky Snipes!"
		local ts = fitSize(label, 27 + TS, 12, w - 170)
		local t = Theme.Text({ Name = "Label", Text = label, Size = UDim2.new(1, -170, 1, -6), Position = UDim2.new(0.5, -6, 0.5, -1), AnchorPoint = Vector2.new(0.5, 0.5),
			Max = ts, Stroke = 3, ZIndex = Z + 5, Parent = pill })
		New("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), hex("fff2a8")), Parent = t })
		-- clover sticking out on the left, price chip on the right
		local cloverPos = UDim2.new(0.5, -w / 2 + 24, 0.5, 0)
		item3D({ Parent = holder, Key = "Lucky1", Size = UDim2.fromOffset(76, 76), Position = cloverPos, ZIndex = Z + 6, Scroll = scroll, Hover = pill }, function()
			local cv = Art.Canvas(holder, 66, cloverPos, Vector2.new(0.5, 0.5), Z + 6, "Clover")
			cv.Rotation = -12
			Art.Clover(cv, 50, 50, 92, Z + 6, 66, 0)
			return cv
		end)
		Art.Sparkle(holder, 14, UDim2.new(0.5, -w / 2 + 52, 0.5, -20), Z + 20, Color3.new(1, 1, 1), 15)
		Art.Sparkle(holder, 10, UDim2.new(0.5, w / 2 - 110, 0.5, 16), Z + 20, hex("fff2a8"), 0)
		if best then
			local chip = New("Frame", { Name = "PriceChip", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -9, 0.5, 0), Size = UDim2.fromOffset(82, 34), ZIndex = Z + 6, Parent = pill })
			New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = chip })
			Theme.Stroke(chip, 2.5, Art.Ink, true)
			New("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("2f3340"), hex("15161b")), Parent = chip })
			local row = New("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 7, Parent = chip })
			New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
			Art.Robux(row, 19, Z + 8, hex("22252e"), nil, nil, 1)
			local pl = Theme.Text({ Name = "Amount", Text = tostring(best.robux or "?"), Size = UDim2.fromOffset(0, 24), Max = 19, Stroke = 2, Color = hex("8dff6a"),
				ZIndex = Z + 8, LayoutOrder = 2, Parent = row })
			pl.TextScaled = false
			pl.TextSize = 19
			pl.AutomaticSize = Enum.AutomaticSize.X
		end
		local hit = New("TextButton", { Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 30, Parent = pill })
		Art.Hoverable(hit, sc, 1.03, 0.96)
		hit.Activated:Connect(function()
			Theme.Sound("click")
			if best then buyProduct(api, best) end
		end)
	end

	------------------------------------------------------------------ Money & Range
	local money = section("Money")
	local range = section("Range")
	if #money > 0 or #range > 0 then
		sectionBanner("Money & Range", PAL.money, "money")
	end
	if #money > 0 then
		productGrid(money, 150, function(slot, p, i)
			productCard(slot, p, PAL.money, "Money", math.clamp(i, 1, 4), "+" .. Kit.Money(amountOf(snap, p)), "money")
		end)
	end
	if #range > 0 then
		productGrid(range, 150, function(slot, p, i)
			local tier = math.clamp(i, 1, 3)
			productCard(slot, p, PAL.range, "Range", tier, "+" .. Kit.Fmt(amountOf(snap, p)) .. " Range", "range")
		end)
	end

	------------------------------------------------------------------ Dice Upgrades
	local dice = section("Dice")
	if #dice > 0 then
		sectionBanner("Dice Upgrades", PAL.dice, "dice")
		local maxN = diceMax()
		local n = #dice
		local gap = 12
		local cols = columns(n, iw, 150, gap)
		local cellW = math.floor((iw - gap * (cols - 1)) / cols)
		local cellH = math.floor(math.clamp(cellW * 1.36, 246, 270))
		local slots, H = grid(scroll, nextOrder(), n, cols, cellW, cellH, gap, 14)
		add(slots[1].Parent :: Frame, H)
		for i, p in ipairs(dice) do
			local slot = slots[i]
			local t = math.clamp(tonumber(p.dice) or (i + 1), 1, 5)
			local def = Kit.DiceDef(t)
			local have = diceCount(snap, t)
			local full = have >= maxN
			local cols2 = DICE_CARD[t]
			local opts: { [string]: any } = { Anim = anim, Phase = nextPhase(), RayCY = 0.44 }
			if cols2 == "rainbow" then
				opts.Seq = ColorSequence.new({
					ColorSequenceKeypoint.new(0, hex("ff6b9a")),
					ColorSequenceKeypoint.new(0.25, hex("ffb347")),
					ColorSequenceKeypoint.new(0.5, hex("6be37a")),
					ColorSequenceKeypoint.new(0.75, hex("4fb2ff")),
					ColorSequenceKeypoint.new(1, hex("a66bff")),
				})
				opts.GradRot = 45
			elseif type(cols2) == "table" then
				opts.Top, opts.Bottom = cols2[1], cols2[2]
			else
				opts.Top, opts.Bottom = PAL.dice[1], PAL.dice[2]
			end
			local body = Art.CardShell(slot, UDim2.fromScale(1, 1), nil, Z, opts)
			local zc = Z + 4
			local w, h = cellW, cellH
			local name = tostring(p.name or ((def.name or "?") .. " Dice")):gsub("Golden", "Gold")
			local title = Theme.Text({ Name = "Title", Text = name, Size = UDim2.new(1, -16, 0, 26), Position = UDim2.new(0.5, 0, 0, 6), AnchorPoint = Vector2.new(0.5, 0),
				Max = 20 + TS, Stroke = 3, ZIndex = zc + 2, Parent = body })
			if t == 3 then
				title.RichText = true
				title.Text = Kit.RainbowRich("Rainbow") .. " Dice"
			elseif DICE_TITLE[t] then
				New("UIGradient", { Rotation = 90, Color = ColorSequence.new(DICE_TITLE[t][1], DICE_TITLE[t][2]), Parent = title })
			end
			oddsChip(body, UDim2.fromOffset(8, 36), zc + 50, function() api.Open("Odds", "Die" .. t) end)
			local top, bottom = 62, h - 102
			local ds = math.floor(math.min(w * 0.46, bottom - top))
			local cy = top + (bottom - top) / 2
			item3D({ Parent = body, Key = key3D(p), Size = UDim2.fromOffset(w - 12, bottom - top + 26), Position = UDim2.new(0.5, 0, 0, cy), ZIndex = zc, Scroll = scroll,
				Hover = body }, function()
				return Art.Die(body, t, ds, UDim2.new(0.5, -4, 0, cy), nil, zc, -12, 6)
			end)
			-- "+1" badge
			local plus = New("Frame", { Name = "Plus", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, math.min(ds * 0.5 + 16, w / 2 - 26), 0, cy + ds * 0.42), Size = UDim2.fromOffset(40, 26), Rotation = 8, ZIndex = zc + 30, Parent = body })
			New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = plus })
			Theme.Stroke(plus, 2.5, Art.Ink, true)
			New("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("8af76a"), hex("22a038")), Parent = plus })
			Theme.Text({ Name = "T", Text = "+1", Size = UDim2.new(1, -6, 1, -4), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Max = 18,
				Stroke = 2, ZIndex = zc + 31, Parent = plus })
			-- progress: segmented bar + count
			local segW = w - 36
			local bar = New("Frame", { Name = "Progress", BackgroundColor3 = hex("14151a"), BackgroundTransparency = 0.15, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, h - 76), Size = UDim2.fromOffset(segW, 14), ZIndex = zc + 2, Parent = body })
			New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = bar })
			Theme.Stroke(bar, 2, Art.Ink, true)
			local seg = (segW - 6 - (maxN - 1) * 2) / math.max(1, maxN)
			local fillCol = if t == 2 then { hex("fff07a"), hex("f0a010") } elseif t == 4 then { hex("e0c8ff"), hex("9a5cff") }
				elseif t == 5 then { hex("b8fff0"), hex("2fd6b0") } else { hex("ffffff"), hex("ff8ad8") }
			for k = 1, maxN do
				local on = k <= have
				local sgf = New("Frame", { Name = "Seg", BackgroundColor3 = if on then Color3.new(1, 1, 1) else hex("3a3d48"), BorderSizePixel = 0,
					Position = UDim2.fromOffset(3 + (k - 1) * (seg + 2), 3), Size = UDim2.fromOffset(seg, 8), ZIndex = zc + 3, Parent = bar })
				New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = sgf })
				if on then
					local gg = New("UIGradient", { Rotation = 90, Color = ColorSequence.new(fillCol[1], fillCol[2]), Parent = sgf })
					if t == 3 then
						gg.Color = Theme.RainbowSeq()
						gg.Rotation = 0
					end
				end
			end
			Theme.Text({ Name = "Count", Text = have .. "/" .. maxN, Size = UDim2.fromOffset(70, 18), Position = UDim2.new(0.5, 0, 0, h - 79), AnchorPoint = Vector2.new(0.5, 1),
				Max = 15 + TS, Stroke = 2.5, Color = if full then Theme.GoldText else nil, ZIndex = zc + 4, Parent = body })
			if full then
				Art.PriceButton({ Parent = body, Name = "Max", Text = "MAX", Colors = { hex("d4d9e2"), hex("7c8792") }, Size = UDim2.new(1, -20, 0, 36),
					AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), ZIndex = zc + 40, TextSize = 21,
					OnClick = function() api.Toast("Maxed out!", Theme.GoldText) end })
			elseif not Odds.DieHelps(snap.diceSet, t) then
				-- 8 dice at most: one more of this type would never be rolled, so it is not sold
				Art.PriceButton({ Parent = body, Name = "NoUse", Text = "NOT NEEDED", Colors = { hex("d4d9e2"), hex("7c8792") }, Size = UDim2.new(1, -20, 0, 36),
					AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), ZIndex = zc + 40, TextSize = 19,
					OnClick = function() api.Toast("Your " .. Config.MaxDice .. " dice are already this good or better!", Theme.GoldText) end })
			else
				Art.PriceButton({ Parent = body, Robux = p.robux, Size = UDim2.new(1, -20, 0, 36), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14),
					ZIndex = zc + 40, TextSize = 21, OnClick = function() buyProduct(api, p) end })
			end
		end
	end

	------------------------------------------------------------------ Lucky Snipe
	local lucky = section("Lucky")
	if #lucky > 0 then
		sectionBanner("Lucky Snipe", PAL.lucky, "lucky")
		productGrid(lucky, 150, function(slot, p, i)
			local amt = math.floor(amountOf(snap, p))
			productCard(slot, p, PAL.lucky, "Lucky", math.clamp(i, 1, 3), "+" .. amt .. " Lucky Snipe" .. (if amt == 1 then "" else "s"), "clover", function()
				api.Open("Odds", "Lucky")
			end)
		end)
		local charges = tonumber(snap.luckyCharges) or 0
		if charges > 0 then
			local text = "You have " .. charges .. " Lucky Snipe" .. (if charges == 1 then "" else "s") .. " ready!"
			local tw = math.ceil(textW(text, 17)) + 60
			local holder = New("Frame", { Name = "LuckyNote", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), ZIndex = Z, Parent = scroll })
			add(holder, 30)
			local chip = Art.Chip(holder, "", UDim2.fromOffset(tw, 30), UDim2.fromScale(0.5, 0.5), Z, { Anchor = Vector2.new(0.5, 0.5),
				Top = hex("1f5a3a"), Bottom = hex("123824") })
			local cv = Art.Canvas(chip, 24, UDim2.new(0, 8, 0.5, 0), Vector2.new(0, 0.5), Z + 2, "Clover")
			Art.Clover(cv, 50, 50, 96, Z + 2, 24, 0)
			local l = Theme.Text({ Name = "Note", Text = text, Size = UDim2.new(1, -46, 1, -6), Position = UDim2.new(0, 36, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
				Max = 17, Stroke = 2, Color = hex("b8ffb0"), ZIndex = Z + 3, Parent = chip })
			local _ = l
		end
	end

	------------------------------------------------------------------ Gamepasses
	local gps = passes()
	if #gps > 0 then
		sectionBanner("Gamepasses", PAL.passes, "passes")
		local n = #gps
		local gap = 12
		local cols = columns(n, iw, 190, gap)
		local cellW = math.floor((iw - gap * (cols - 1)) / cols)
		local cellH = 248
		local slots, H = grid(scroll, nextOrder(), n, cols, cellW, cellH, gap, 14)
		add(slots[1].Parent :: Frame, H)
		for i, gp in ipairs(gps) do
			local slot = slots[i]
			local key = tostring(gp.key)
			local lk = string.lower(key)
			local isCash = string.find(lk, "cash") ~= nil
			local isRange = string.find(lk, "range") ~= nil
			local base: Color3 = if typeof(gp.color) == "Color3" then gp.color elseif isCash then hex("3aa0ff") elseif isRange then hex("a64dff") else hex("5bd85b")
			local owned = owns(snap, key)
			local body = Art.CardShell(slot, UDim2.fromScale(1, 1), nil, Z, { Top = Theme.Lighter(base, 0.28), Bottom = Theme.Darker(base, 0.62), Anim = anim,
				Phase = nextPhase(), RayCY = 0.4 })
			local zc = Z + 4
			local w, h = cellW, cellH
			Theme.Text({ Name = "Title", Text = tostring(gp.name or key), Size = UDim2.new(1, -24, 0, 30), Position = UDim2.new(0.5, 0, 0, 8), AnchorPoint = Vector2.new(0.5, 0),
				Max = 25 + TS, Stroke = 3, ZIndex = zc + 2, Parent = body })
			if key == "x2Luck" then
				oddsChip(body, UDim2.new(1, -58, 0, 42), zc + 50, function() api.Open("Odds", "x2Luck") end)
			end
			-- icon on a light disc
			local dsz = math.min(w - 60, 96)
			local disc = New("Frame", { Name = "Disc", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0, 44 + dsz / 2), Size = UDim2.fromOffset(dsz, dsz), ZIndex = zc, Parent = body })
			New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = disc })
			local ds = Theme.Stroke(disc, 3, Color3.new(1, 1, 1), true)
			ds.Transparency = 0.6
			item3D({ Parent = body, Key = key3D(gp), Size = UDim2.fromOffset(math.min(w - 16, dsz * 1.7), dsz * 1.2), Position = UDim2.new(0.5, 0, 0, 44 + dsz / 2),
				ZIndex = zc + 1, Scroll = scroll, Hover = body }, function()
				local isz = math.floor(dsz * 0.86)
				local cv = Art.Canvas(disc, isz, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), zc + 1, "Icon")
				if isCash then
					Art.BillStack(cv, 50, 42, 80, 5, zc + 1, isz)
				elseif isRange then
					Art.Target(cv, 50, 50, 84, zc + 1, isz)
				else
					Art.Clover(cv, 50, 50, 90, zc + 1, isz, 0)
				end
				return cv
			end)
			local xb = Art.Canvas(body, 46, UDim2.new(0.5, dsz / 2 - 2, 0, 44 + dsz - 20), Vector2.new(0.5, 0.5), zc + 30, "X2")
			Art.X2(xb, 50, 50, 96, zc + 30, 46)
			Theme.Text({ Name = "Desc", Text = tostring(gp.desc or ""), Size = UDim2.new(1, -24, 0, 38), Position = UDim2.new(0.5, 0, 1, -62), AnchorPoint = Vector2.new(0.5, 1),
				Max = 16 + TS, Stroke = 2.5, ZIndex = zc + 2, Parent = body })
			if owned then
				local f = New("Frame", { Name = "Owned", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(1, -20, 0, 36), ZIndex = zc + 40, Parent = body })
				New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = f })
				Theme.Stroke(f, 3, Art.Ink, true)
				New("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("2f3340"), hex("17181d")), Parent = f })
				Theme.Text({ Name = "Label", Text = "OWNED", Size = UDim2.new(1, -16, 1, -10), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
					Max = 21, Stroke = 2, Color = Theme.CashGreen, ZIndex = zc + 41, Parent = f })
				checkBadge(body, UDim2.new(1, -18, 0, 18), 30, zc + 45)
			else
				Art.PriceButton({ Parent = body, Robux = gp.robux, Size = UDim2.new(1, -20, 0, 36), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14),
					ZIndex = zc + 40, TextSize = 21, OnClick = function() buyPass(api, gp) end })
			end
			local _ = h
		end
	end

	------------------------------------------------------------------ eggs
	local function eggPlace(parent: Instance, kind: string, pos: UDim2, anchor: Vector2, w: number)
		local nEgg = Kit.EggsToPlace(snap, kind)
		if nEgg <= 0 then return end
		Art.PriceButton({ Parent = parent, Name = "Place", Text = "PLACE (" .. nEgg .. ")", Colors = { hex("ffe46b"), hex("f08a12") }, Size = UDim2.fromOffset(w, 32),
			AnchorPoint = anchor, Position = pos, ZIndex = Z + 60, TextSize = 17, OnClick = function()
				-- into the pen (first free spot); opened there with the egg's own prompt
				api.Close()
				api.Action("PlaceEgg", kind)
			end })
	end

	-- Buy xN buttons for an egg product list inside `parent` at (left, y) spanning width bw
	local function buyRow(parent: Instance, list: { any }, left: number, y: number, width: number, z: number)
		local n = #list
		local gap = 10
		local bw = math.floor(math.min(150, (width - gap * (n - 1)) / n))
		local total = n * bw + (n - 1) * gap
		local x0 = left + (width - total) / 2
		for k, p in ipairs(list) do
			local x = x0 + (k - 1) * (bw + gap)
			Theme.Text({ Name = "BuyLabel", Text = "Buy x" .. math.floor(tonumber(p.amount) or 1), Size = UDim2.fromOffset(bw, 18), Position = UDim2.fromOffset(x, y),
				Max = 15 + TS, Stroke = 2.5, ZIndex = z, Parent = parent })
			Art.PriceButton({ Parent = parent, Robux = p.robux, Size = UDim2.fromOffset(bw, 38), Position = UDim2.fromOffset(x, y + 20), ZIndex = z, TextSize = 21,
				OnClick = function() buyProduct(api, p) end })
		end
	end

	local scaled = section("Egg", "Scaled")
	if #scaled > 0 then
		local eggDef = (Config.Eggs and Config.Eggs.Scaled) or {}
		local eggName = tostring(eggDef.name or "Monster Egg")
		sectionBanner(eggName, PAL.egg, "egg")
		local wide = iw >= 600
		local H = if wide then 274 else 400
		local holder = New("Frame", { Name = "MonsterEgg", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, H), ZIndex = Z, Parent = scroll })
		add(holder, H)
		local W = iw
		local leftW = if wide then 200 else 0
		local body = Art.CardShell(holder, UDim2.fromScale(1, 1), nil, Z, { Top = hex("46c98e"), Bottom = hex("16654f"), Anim = anim, Phase = nextPhase(),
			RayCY = if wide then 0.5 else 0.2, Hover = false, Radius = 16 })
		-- move the sunburst under the egg
		local rc = body:FindFirstChild("RayClip")
		if rc then
			for _, ch in ipairs(rc:GetChildren()) do
				if ch:IsA("GuiObject") then
					ch.Position = if wide then UDim2.new(0, leftW / 2 + 4, 0.47, 0) else UDim2.new(0, 94, 0, 98)
				end
			end
		end
		local zc = Z + 4
		local eggSize = if wide then 136 else 128
		local eggPos = if wide then UDim2.new(0, leftW / 2 + 6, 0, 120) else UDim2.new(0, 94, 0, 84)
		local placing = Kit.EggsToPlace(snap, "Scaled") > 0 -- (the PLACE button sits under the egg)
		item3D({ Parent = body, Key = "Scaled", Size = if wide then UDim2.fromOffset(leftW + 6, H - (if placing then 48 else 10)) else UDim2.fromOffset(180, if placing then 152 else 186),
			Position = if wide then UDim2.new(0, leftW / 2 + 4, 0, (H - (if placing then 40 else 0)) / 2) else UDim2.new(0, 94, 0, if placing then 82 else 98),
			ZIndex = zc, Scroll = scroll, Hover = body }, function()
			return Art.Egg(body, eggSize, eggPos, Vector2.new(0.5, 0.5), zc, "Scaled")
		end)
		Art.Sparkle(body, 16, if wide then UDim2.fromOffset(34, 52) else UDim2.fromOffset(20, 24), zc + 20, Color3.new(1, 1, 1), 10)
		Art.Sparkle(body, 11, if wide then UDim2.fromOffset(142, 74) else UDim2.fromOffset(170, 30), zc + 20, hex("fff2a8"), 0)
		eggPlace(body, "Scaled", if wide then UDim2.new(0, leftW / 2 + 6, 1, -16) else UDim2.new(0, 94, 0, 192), Vector2.new(0.5, 1), 128)
		-- title row
		local left = if wide then leftW + 6 else 190
		local tRight = W - 14
		local title = Theme.Text({ Name = "Title", Text = string.upper(eggName), Size = UDim2.fromOffset(math.min(230, tRight - left - 150), 32),
			Position = UDim2.fromOffset(left, 10), XAlign = "Left", Max = 28 + TS, Stroke = 3.5, ZIndex = zc + 4, Parent = body })
		New("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("fff27a"), hex("ffa81a")), Parent = title })
		local tw = math.min(math.min(230, tRight - left - 150), textW(string.upper(eggName), 28 + TS) + 6)
		Art.Ribbon(body, "New!", UDim2.fromOffset(left + tw + 34, 26), 60, 24, zc + 6, anim)
		oddsChip(body, UDim2.new(1, -62, 0, 14), zc + 6, function()
			api.Open("Odds", "Scaled")
		end)
		Theme.Text({ Name = "Subtitle", Text = "Every monster beats your best!", Size = UDim2.fromOffset(tRight - left, 20), Position = UDim2.fromOffset(left, 42),
			XAlign = "Left", Max = 17 + TS, Stroke = 2.5, Color = hex("d8ffe0"), ZIndex = zc + 4, Parent = body })
		-- odds tiles
		local slots = (type(eggDef.slots) == "table" and eggDef.slots) or { 3, 4, 5, 6, 7, 8 }
		local chances = (type(eggDef.chances) == "table" and eggDef.chances) or { 40, 27, 18, 10, 4, 1 }
		local beat = (type(eggDef.beat) == "table" and eggDef.beat) or DEFAULT_BEAT
		local minSize = tonumber(eggDef.minSize) or 2
		local nT = math.min(#slots, 6)
		local tgap = 7
		local stripL = if wide then left else 14
		local stripW = W - stripL - 14
		local tileW = math.floor(math.min(96, (stripW - tgap * (nT - 1)) / math.max(1, nT)))
		local tileH = 120
		local tileY = if wide then 74 else 208
		local stripX = stripL + (stripW - (nT * tileW + (nT - 1) * tgap)) / 2
		local b = math.max(1, Kit.Unlocked(snap))
		local best = bestIncome(snap)
		for k = 1, nT do
			local sIdx = Kit.SpeciesIndex(b, tonumber(slots[k]) or k)
			local sp = Config.Species[sIdx]
			local r = tonumber(sp and sp.rarity) or 1
			local rcol = Kit.RarityColor(r)
			local x = stripX + (k - 1) * (tileW + tgap)
			local tile = New("Frame", { Name = "Odd", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Position = UDim2.fromOffset(x, tileY),
				Size = UDim2.fromOffset(tileW, tileH), ZIndex = zc + 2, Parent = body })
			New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = tile })
			New("UIGradient", { Rotation = 90, Color = ColorSequence.new(Theme.Darker(rcol, 0.55):Lerp(hex("2a2d38"), 0.35), hex("15161c")), Parent = tile })
			local ts = Theme.Stroke(tile, 3, if k == nT then hex("ff5fd0") else rcol, true)
			if k == nT then
				New("UIGradient", { Color = Theme.RainbowSeq(), Rotation = 45, Parent = ts })
			end
			-- inner light rays behind the monster
			Art.Rays(tile, zc + 2, nil, { Inset = 2, Alpha = 0.86, Count = 6, CY = 0.32, Phase = k * 20, GlowAlpha = 0.8, GlowSize = 0.7, Color = rcol:Lerp(Color3.new(1, 1, 1), 0.5) })
			-- chance chip straddling the top edge
			Art.Chip(tile, tostring(chances[k] or 0) .. "%", UDim2.fromOffset(math.min(tileW - 12, 54), 22), UDim2.new(0.5, 0, 0, -6), zc + 10,
				{ Anchor = Vector2.new(0.5, 0), Max = 14 + TS, Top = hex("3a3f4c"), Bottom = hex("1a1c22") })
			local thumb = math.min(tileW - 8, 60)
			if sp then
				Thumbs.Make({ Parent = tile, s = sIdx, m = 1, Size = UDim2.fromOffset(thumb, thumb), Position = UDim2.new(0.5, 0, 0, 16), AnchorPoint = Vector2.new(0.5, 0),
					ZIndex = zc + 4 })
			end
			-- "+N% BETTER" badge
			local pct = tonumber(beat[k]) or 0
			local badge = New("Frame", { Name = "Better", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 16 + thumb - 6), Size = UDim2.new(1, -8, 0, 30), Rotation = -4, ZIndex = zc + 12, Parent = tile })
			New("UICorner", { CornerRadius = UDim.new(0, 8), Parent = badge })
			Theme.Stroke(badge, 2.5, Art.Ink, true)
			New("UIGradient", { Rotation = 90, Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, hex("fff07a")),
				ColorSequenceKeypoint.new(0.5, hex("ffc22a")),
				ColorSequenceKeypoint.new(1, hex("f07a12")),
			}), Parent = badge })
			Theme.Text({ Name = "Pct", Text = "+" .. pct .. "%", Size = UDim2.new(1, -6, 0, 18), Position = UDim2.new(0.5, 0, 0, 1), AnchorPoint = Vector2.new(0.5, 0),
				Max = 17 + TS, Stroke = 2.5, ZIndex = zc + 13, Parent = badge })
			Theme.Text({ Name = "Word", Text = "BETTER", Size = UDim2.new(1, -10, 0, 10), Position = UDim2.new(0.5, 0, 1, -2), AnchorPoint = Vector2.new(0.5, 1),
				Max = 10, Stroke = 1.5, Color = hex("fff8d6"), ZIndex = zc + 13, Parent = badge })
			-- resulting income: at least best * (1 + beat%), never below the species' natural income at the egg's min size
			if sp then
				local natural = Kit.Income({ s = sIdx, z = minSize, m = 1 })
				local inc = if best > 0 then math.max(best * (1 + pct / 100), natural) else natural
				Theme.Text({ Name = "Income", Text = Kit.Money(inc) .. "/s", Size = UDim2.new(1, -6, 0, 16), Position = UDim2.new(0.5, 0, 1, -5), AnchorPoint = Vector2.new(0.5, 1),
					Max = 14 + TS, Stroke = 2, Color = Theme.CashGreen, ZIndex = zc + 13, Parent = tile })
			end
		end
		-- buy buttons
		local nb = #scaled
		local _ = nb
		buyRow(body, scaled, stripL, H - 70, stripW, zc + 20)
	end

	local rainbow = section("Egg", "Rainbow")
	if #rainbow > 0 then
		local eggDef = (Config.Eggs and Config.Eggs.Rainbow) or {}
		sectionBanner(tostring(eggDef.name or "Rainbow Egg"), PAL.egg, "rainbow", { Rainbow = true })
		local H = 244
		local holder = New("Frame", { Name = "RainbowEgg", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, H), ZIndex = Z, Parent = scroll })
		add(holder, H)
		local body = Art.CardShell(holder, UDim2.fromScale(1, 1), nil, Z, { Seq = ColorSequence.new({
			ColorSequenceKeypoint.new(0, hex("ff6b9a")),
			ColorSequenceKeypoint.new(0.25, hex("ffb347")),
			ColorSequenceKeypoint.new(0.5, hex("5fe38a")),
			ColorSequenceKeypoint.new(0.75, hex("4fb2ff")),
			ColorSequenceKeypoint.new(1, hex("b06bff")),
		}), GradRot = 15, Anim = anim, Phase = nextPhase(), RayCY = 0.5, Hover = false, Radius = 16 })
		local rc = body:FindFirstChild("RayClip")
		if rc then
			for _, ch in ipairs(rc:GetChildren()) do
				if ch:IsA("GuiObject") then ch.Position = UDim2.new(0, 104, 0.5, 0) end
			end
		end
		-- darken the right half so white text reads on the rainbow
		local shade = New("Frame", { Name = "Shade", BackgroundColor3 = hex("1a1030"), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z + 3, Parent = body })
		New("UICorner", { CornerRadius = UDim.new(0, 16), Parent = shade })
		New("UIGradient", { Rotation = 0, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, 1), NumberSequenceKeypoint.new(0.5, 0.72), NumberSequenceKeypoint.new(1, 0.62) }), Parent = shade })
		local zc = Z + 6
		Art.Chip(body, "LIMITED", UDim2.fromOffset(84, 24), UDim2.fromOffset(12, 10), zc + 10, { Max = 14, Top = hex("ff5f6d"), Bottom = hex("c41f3a") })
		oddsChip(body, UDim2.new(1, -62, 0, 12), zc + 10, function()
			api.Open("Odds", "Rainbow")
		end)
		local placeable = Kit.EggsToPlace(snap, "Rainbow") > 0 -- (the PLACE button sits under the egg)
		item3D({ Parent = body, Key = "Rainbow", Size = UDim2.fromOffset(188, H - (if placeable then 58 else 26)), Position = UDim2.new(0, 104, 0.5, if placeable then -8 else 9),
			ZIndex = zc, Scroll = scroll, Hover = body }, function()
			return Art.Egg(body, if placeable then 104 else 124, UDim2.new(0, 92, 0.5, if placeable then -4 else 6), Vector2.new(0.5, 0.5), zc, "Rainbow")
		end)
		Art.Sparkle(body, 16, UDim2.fromOffset(40, 150), zc + 20, Color3.new(1, 1, 1), 0)
		Art.Sparkle(body, 12, UDim2.fromOffset(150, 44), zc + 20, Color3.new(1, 1, 1), 20)
		eggPlace(body, "Rainbow", UDim2.new(0, 104, 1, -10), Vector2.new(0.5, 1), 120)
		local left = 208
		local tw = iw - left - 14
		local title = Theme.Text({ Name = "Title", Text = string.upper(tostring(eggDef.name or "Rainbow Egg")), Size = UDim2.fromOffset(math.min(tw - 70, 300), 34),
			Position = UDim2.fromOffset(left, 10), XAlign = "Left", Max = 30 + TS, Stroke = 3.5, ZIndex = zc + 4, Parent = body })
		local _ = title
		Theme.Text({ Name = "Desc", Text = tostring(eggDef.desc or "Hatches a random Rainbow MASSIVE monster!"), Size = UDim2.fromOffset(tw, 40), Position = UDim2.fromOffset(left, 46),
			XAlign = "Left", Max = 18 + TS, Stroke = 2.5, ZIndex = zc + 4, Parent = body })
		buyRow(body, rainbow, left, H - 74, tw, zc + 20)
	end

	------------------------------------------------------------------ Codes (bottom)
	sectionBanner("Codes", PAL.codes, "codes")
	local codeH = 76
	local cholder = New("Frame", { Name = "Codes", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, codeH), ZIndex = Z, Parent = scroll })
	add(cholder, codeH)
	local cbody = Art.CardShell(cholder, UDim2.fromScale(1, 1), nil, Z, { Top = hex("444a5a"), Bottom = hex("262a34"), Rays = false, Hover = false })
	local box = New("TextBox", {
		Name = "CodeBox",
		BackgroundColor3 = hex("15161c"),
		BorderSizePixel = 0,
		Size = UDim2.new(1, -184, 0, 46),
		Position = UDim2.new(0, 14, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		Font = Theme.Font,
		Text = "",
		PlaceholderText = "Enter code...",
		PlaceholderColor3 = hex("7d8596"),
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = Z + 6,
		Parent = cbody,
	})
	Theme.Corner(box, 12)
	Theme.Stroke(box, 3, Art.Ink, true)
	New("UITextSizeConstraint", { MaxTextSize = 22, Parent = box })
	New("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), Parent = box })
	-- inset shadow along the top of the box
	local inset = New("Frame", { Name = "Inset", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 10), ZIndex = Z + 6, Parent = box })
	New("UICorner", { CornerRadius = UDim.new(0, 12), Parent = inset })
	New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.55, 1), Parent = inset })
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
	Art.PriceButton({ Parent = cbody, Name = "Redeem", Text = "REDEEM", Size = UDim2.fromOffset(146, 46), AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, -2), ZIndex = Z + 8, TextSize = 22, OnClick = redeem })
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
		local note = Theme.Text({ Name = "Note", Text = text, Size = UDim2.new(1, 0, 0, 22), Max = 16, Stroke = 2, Color = hex("c9cfdb"), ZIndex = Z, Parent = scroll })
		add(note, 22)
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
				task.wait()
				if scroll.Parent then
					scroll.CanvasPosition = Vector2.new(0, math.max(0, ty - 4))
				end
			end)
		end
	end
	return scroll
end

return M
