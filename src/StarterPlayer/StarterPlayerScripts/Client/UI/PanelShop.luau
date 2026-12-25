-- Snipe for Monsters :: "Guns" (Gun Shop window: horizontal row of tall rarity cards, exactly like SFA).
-- The Robux "Shop" lives in PanelRobux.luau (M.Shop/M.ShopSig are forwarded there for compatibility).
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Art = require(script.Parent:WaitForChild("ShopArt"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))

local Config = Kit.Config
local Store = Kit.Store
local New = Theme.New

local M = {}

local Z = 4
local COMMON = Color3.fromHex("86aef6") -- the index grey-blue with more colour: a whole card of it must not look washed out

local function cashNow(): number
	local ok, v = pcall(Store.Cash)
	return if ok and tonumber(v) then v else 0
end

----------------------------------------------------------------------------
-- Guns ("Gun Shop": horizontal row of tall rarity cards, like SFA)
----------------------------------------------------------------------------
local gunView = require(script.Parent:WaitForChild("GunView")).Make

-- snapshot: gun = equipped index, guns = { bool per gun } (authoritative), ownedGuns = highest owned index
local function owns(snap: any, i: number): boolean
	local gun = tonumber(snap.gun) or 1
	if i == gun then return true end
	local t = snap.guns
	if type(t) == "table" then
		local v = t[i]
		if v == nil then v = t[tostring(i)] end
		if v ~= nil then return v == true end
	end
	local hi = tonumber(snap.ownedGuns)
	if hi then return i <= hi end
	return i < gun
end

function M.GunsSig(snap: any): string
	local cash = cashNow()
	local parts = { tostring(snap.gun) }
	for i, g in ipairs(Config.Guns) do
		table.insert(parts, (if owns(snap, i) then "o" else "") .. (if cash >= (tonumber(g.cost) or 0) then "1" else "0"))
	end
	return table.concat(parts, ",")
end

function M.Guns(content: Frame, snap: any, c: any, api: any)
	local cw, ch = c.cw, c.ch
	local gun = tonumber(snap.gun) or 1
	local cash = cashNow()
	local S = Kit.Scale(content) -- real pixels per unit: about 0.7 on a phone, 1.25 on a desktop
	local small = S < 0.85
	local function T(size: number): number -- never under 11 real pixels
		return math.max(size, math.ceil(11 / S))
	end

	local GAP = 14
	local scroll = New("ScrollingFrame", {
		Name = "Cards",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = Color3.fromHex("dbe4ff"),
		HorizontalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		ElasticBehavior = Enum.ElasticBehavior.Always,
		ZIndex = Z,
		Parent = content,
	})
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, GAP), VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
	New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = scroll })
	-- mouse wheel scrolls the row on PC
	scroll.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			scroll.CanvasPosition = Vector2.new(math.max(0, scroll.CanvasPosition.X - input.Position.Z * 120), 0)
		end
	end)

	local TOP, LIP, BTN = 30, 6, if small then 56 else 50 -- TOP = room above a card for the muzzle
	local cardH = math.max(250, ch - 16)
	local cardW = math.floor(math.clamp((cw - 16 - 2 * GAP) / 3.12, 170, 250)) -- (the next card peeks in: there is more to scroll to)
	if cw < 520 then cardW = math.floor(math.clamp((cw - 16 - GAP) / 2.1, 150, 240)) end

	-- the card carries the rarity colour. Raised and glossy = yours or affordable, sunken and matte = too expensive.
	-- Button: green = buy, blue = equip; equipped is a sunken plate, because there is nothing to press
	local anim = Art.Animator(scroll)
	local function card(i: number, g: any, slot: Frame)
		local cost = tonumber(g.cost) or 0
		local owned = owns(snap, i)
		local can = cash >= cost
		local equipped = i == gun
		local locked = not owned and not can
		local r = Kit.GunRarity(i)
		local rar = Kit.Rarity(r)
		local rcol: Color3 = Gloss.Colors.Rarity[tostring(rar.name)] or Kit.RarityColor(r)
		if r == 1 then rcol = COMMON end
		local body, _, _, pal = Art.CardShell(slot, UDim2.new(1, 0, 1, -TOP - 4), UDim2.fromOffset(0, TOP), Z, { Color = if locked then Art.Dusty(rcol) else rcol,
			Locked = locked, Selected = equipped, Anim = anim, Phase = i * 23, RayCY = 0.34, Radius = 20 })
		local h = cardH - TOP - 4 - LIP
		-- from the foot up: button, dice, rarity, name; the gun gets everything that is left
		local btnY = h - 12
		local dieY = btnY - BTN - 8
		local dieH = if small then 38 else 34
		local rarH = if small then 25 else 22
		local rarY = dieY - dieH - 8 - rarH / 2
		local nameY = rarY - rarH / 2 - 17
		local gcol = if typeof(g.color) == "Color3" then g.color else rcol
		local top, bottom = -TOP + 3, nameY - 13
		gunView(body, i, gcol, cardW + 6, math.max(60, bottom - top), UDim2.new(0.5, 0, 0, (top + bottom) / 2), Z + 3)
		Theme.Text({ Name = "Name", Text = tostring(g.name or "?"), Size = UDim2.new(1, -16, 0, 38), Position = UDim2.new(0.5, 0, 0, nameY),
			AnchorPoint = Vector2.new(0.5, 0.5), Max = 30, Stroke = 4, StrokeColor = pal.ink, ZIndex = Z + 5, Parent = body })
		local rarName = tostring(rar.name or "?")
		local tag = Gloss.Pill({ Name = "RarityTag", Parent = body, Color = rcol, Size = UDim2.fromOffset(math.ceil(Theme.TextWidth(rarName, T(16))) + 30, rarH),
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, rarY), ZIndex = Z + 5 })
		Theme.Text({ Name = "Rarity", Text = rarName, Size = UDim2.new(1, -8, 1, 0), Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5), Max = T(16), Stroke = 2.5, StrokeColor = pal.ink, ZIndex = Z + 7, Parent = tag.Holder })
		if rar.rainbow then
			local fill = tag.Holder:FindFirstChildOfClass("UIGradient")
			if fill then fill.Color, fill.Rotation = Theme.RainbowSeq(), 0 end
		end
		-- the dice of this gun
		local pill = Gloss.Well({ Name = "DicePill", Parent = body, Color = pal, Size = UDim2.new(1, -24, 0, dieH), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, dieY),
			ZIndex = Z + 3, Radius = 12 }).Holder
		local dl = Kit.HList(pill, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 3, Z + 4, "Center")
		local dice = Kit.GunDice(i)
		local slots = math.max(1, #dice + (if Kit.GunScope(i) then 1 else 0))
		local ds = math.clamp(math.floor((cardW - 40) / slots) - 3, 12, dieH - 11)
		for k, t in ipairs(dice) do
			Kit.DieArt(dl, tonumber(t) or 1, ds, nil, nil, Z + 4, { Flat = true, Order = k, Value = 6 })
		end
		if Kit.GunScope(i) then
			Kit.ScopeIcon(dl, ds, 100, Z + 4)
		end
		local place = { Parent = body, Name = "Action", Size = UDim2.new(1, -24, 0, BTN), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, btnY), ZIndex = Z + 5,
			TextSize = 27, S = S } :: { [string]: any }
		if equipped then
			place.Text, place.Color, place.Tick, place.Select, place.TextSize = "EQUIPPED", "blue", true, true, if cardW < 210 then 20 else 24
			local plate = Art.StateWell(place).Holder
			if c.bought == i then -- bought just now
				c.bought = nil
				Kit.Stamp(body.Parent :: any, plate)
			elseif c.equip == i then
				c.equip = nil
				Theme.Enter(plate, { from = 1.5, feel = { 5, 0.42 } })
			end
		elseif owned then
			place.Text, place.Color, place.OnClick = "EQUIP", "blue", function()
				c.equip = i
				api.Action("EquipGun", i)
			end
			local b = Art.PriceButton(place)
			if c.bought == i then
				c.bought = nil
				Kit.Stamp(body.Parent :: any, b.Holder)
			end
			Art.Chip(body, "OWNED", UDim2.fromOffset(if small then 88 else 78, if small then 28 else 26), UDim2.fromOffset(-5, -7), Z + 6, { Max = T(16), Hue = "green", Stroke = 2.5 })
		elseif can then
			local b: any
			place.Text, place.OnClick = if cost <= 0 then "FREE" else Kit.Money(cost), function()
				c.bought = i
				task.delay(3, function() if c.bought == i then c.bought = nil end end) -- (the server said no)
				Theme.Punch(b.Label, 0.25)
				api.Action("BuyGun", i)
			end
			b = Art.PriceButton(place)
			-- the one thing to do on this card: a slow shine
			if Gloss.Tier() == "FULL" then
				Art.Shine(b.Bubble.Face, UDim.new(0, b.Bubble.Radius), Z + 7, anim, { Alpha = 0.55, Period = 4.5, Sweep = 0.8, Phase = i * 0.4 })
			end
		else
			local w: any
			place.Text, place.Color, place.OnClick = Kit.Money(cost), "red", function()
				Kit.Refuse(body.Parent :: any, w.Holder)
				api.Toast("Not enough cash!", Theme.FailRed)
			end
			w = Art.StateWell(place)
		end
	end
	-- only the cards in view (and half a window to each side) are built: 21 gun models at once would be ~4,900 instances
	local list = Kit.LazyList(scroll, cw, GAP, cardH)
	for i, g in ipairs(Config.Guns) do
		list:Add(cardW, function(slot: Frame) card(i, g, slot) end, "Gun" .. i)
	end
	if c.firstBuild or not c.scrollX then c.scrollX = list:Y(math.max(1, gun - 1)) end
	list:Start(c.scrollX)
	if c.firstBuild then list:Hold(c.scrollX) end
	-- (Panels puts the old position back after a rebuild: remember it so the right cards are built at once)
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		c.scrollX = scroll.CanvasPosition.X / list:Ratio()
	end)
	return scroll
end

-- compatibility: the "Shop" window is the Robux shop now
local okR, PanelRobux = pcall(function()
	return require(script.Parent:WaitForChild("PanelRobux") :: any)
end)
if okR and type(PanelRobux) == "table" then
	M.Shop = PanelRobux.Shop
	M.ShopSig = PanelRobux.ShopSig
end

return M
