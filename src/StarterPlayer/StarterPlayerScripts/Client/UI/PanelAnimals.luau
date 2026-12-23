-- Snipe for Monsters :: "Animals" (My Animals / Bag), "Sell" and "Pet" panels
local Theme = require(script.Parent:WaitForChild("Theme"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Art = require(script.Parent:WaitForChild("ShopArt"))
local Shop3D: any = nil -- 3D egg pictures (2D art if it cannot load)
pcall(function()
	Shop3D = require(script.Parent:WaitForChild("Shop3D", 10) :: ModuleScript)
end)

local Config = Kit.Config
local New = Theme.New

local M = {}
local Z = 4

local function petKey(p: any): string
	if type(p) ~= "table" then return "-" end
	return tostring(p.id) .. ":" .. tostring(p.s) .. ":" .. tostring(p.z) .. ":" .. tostring(p.m) .. ":" .. tostring(p.x) -- (x: egg monsters grow)
end

local function penList(snap: any): { any }
	return if type(snap.pen) == "table" then snap.pen else {}
end

local function eggSlots(snap: any): { any }
	return if type(snap.eggSlots) == "table" then snap.eggSlots else {}
end

local function bagMax(): number
	return tonumber(Config.BagMax) or 60
end

-- sizes of a list row on this screen (design units): text that must be read is at least 11 real pixels
local function rowSizes(content: Instance, cw: number): any
	local small = Kit.TextSize(content, 12, 11.6)
	local big = small > 14 -- phone: taller rows, bigger buttons
	return { small = small, name = math.max(17, small), h = if big then 126 else 86, s = Gloss.Scale(content), bw = if big then 92 else 88, cw = cw,
		tw = cw - 14 - 8 - (if big then 78 else 76) - (if big then 92 else 88) - 22 }
end

local function lineText(parent: Instance, name: string, text: string, size: number, order: number, color: Color3?): TextLabel
	return Theme.Text({ Name = name, Text = text, Size = UDim2.new(1, 0, 0, math.ceil(size * 1.24)), XAlign = "Left", Max = size, Stroke = if size >= 16 then 2.2 else 1.8,
		Color = color, LayoutOrder = order, ZIndex = Z + 2, Parent = parent })
end

-- the row's title; a long name shrinks to 14 and then breaks into two lines instead of getting tiny
local function nameText(parent: Instance, text: string, sz: any, order: number): TextLabel
	local px = sz.name
	if Theme.TextWidth(text, px) > sz.tw - 6 then px = math.max(sz.small, math.min(px, 14)) end
	local name = lineText(parent, "Name", text, px, order)
	if string.find(text, " ") and Theme.TextWidth(text, px) > sz.tw - 6 then name.Size = UDim2.new(1, 0, 0, math.ceil(px * 2.45)) end
	return name
end

-- the plate every list row stands on: picture tile in the item's colour on the left, stacked buttons on the right
-- buttons = { {text, color, fn}, ... } (1-2)
local function plate(holder: Frame, sz: any, color: Color3, buttons: { any }): (Frame, any, Frame)
	local row = Kit.Row(holder, 1, sz.h, Z)
	row.Size = UDim2.fromScale(1, 1)
	local d = sz.h - 20
	local tile = Gloss.Tile({ Parent = row, Name = "Thumb", Color = color, Size = UDim2.fromOffset(62, d), Position = UDim2.fromOffset(9, 10), Radius = 14, ZIndex = Z + 1 })
	local col = New("Frame", { Name = "Info", BackgroundTransparency = 1, Position = UDim2.new(0, 80, 0.5, -1), AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(sz.tw, sz.h - 2), ZIndex = Z + 1, Parent = row })
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = col })
	local nb = #buttons
	local bh = if nb >= 2 then math.floor((sz.h - 30) / 2) - (if sz.h > 100 then 2 else 0) else math.min(42, sz.h - 34)
	-- two finger targets of 44 real pixels must not overlap: PICK UP and SELL are too different for a slip
	local apart = math.max(bh / 2 + 4, if sz.h > 100 then 22 / sz.s else 0)
	local ROLE = { blue = "info", red = "cant", green = "buy" }
	for i, b in ipairs(buttons) do
		local btn = Gloss.BubbleButton({ Parent = row, Name = "Btn" .. i, Shadow = false, Color = ROLE[b[2]] or b[2], Text = b[1], Max = math.max(15, sz.small), Size = UDim2.fromOffset(sz.bw, bh),
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, (if nb >= 2 then (if i == 1 then -1 else 1) * apart else 0) - 1), ZIndex = Z + 1, OnClick = b[3] })
		if sz.h > 100 then Gloss.Touch(btn.Btn, sz.bw, bh, sz.s) end
	end
	return row, tile, col
end

-- one "My Monsters" row: rarity tile + monster | MUTATION / Name / SIZE / $x/s | buttons
local function petRow(holder: Frame, p: any, sz: any, buttons: { any }, extra: string?)
	local sp = Config.Species[p.s]
	local r = tonumber(sp and sp.rarity) or 1
	local rar = Kit.Rarity(r)
	local _, tile, col = plate(holder, sz, Gloss.Colors.Rarity[tostring(rar.name)] or Kit.RarityColor(r), buttons)
	local d = sz.h - 20
	Thumbs.Make({ Parent = tile.Holder, s = p.s, m = tonumber(p.m) or 1, Size = UDim2.fromOffset(d + 6, d + 6), Position = UDim2.fromScale(0.5, 0.47),
		AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = Z + 2 })
	local egg = Config.EggBonus(p)
	if egg then -- out of a Robux Monster Egg: how much better it is, on its picture
		Gloss.Pill({ Parent = tile.Holder, Name = "EggBonus", Text = egg, Max = math.max(14, sz.small), Color = "gold", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 4),
			Size = UDim2.fromOffset(math.max(58, Theme.TextWidth(egg, math.max(14, sz.small)) + 16), math.ceil(math.max(14, sz.small) * 1.45)), ZIndex = Z + 5 })
	end
	local m, z = tonumber(p.m) or 1, tonumber(p.z) or 1
	if m > 1 then
		local t = lineText(col, "Mutation", Kit.MutName(m), sz.small, 1, Color3.fromHex(Kit.MutHex(m)))
		if Kit.IsRainbowMut(m) then
			t.RichText = true
			t.Text = Kit.RainbowRich(Kit.MutName(m))
		end
	end
	local name = nameText(col, tostring(sp and sp.name or "???"), sz, 2)
	if rar.rainbow or rar.color2 then Kit.RarityLabel(name, r) end
	if z > 1 then
		local c3 = Kit.SizeStyle(z)
		lineText(col, "Size", Kit.SizeName(z), sz.small, 3, Color3.new(1, 1, 1):Lerp(c3, 0.3))
	end
	lineText(col, "Income", Kit.Money(Kit.Income(p)) .. "/s" .. (if extra then "  " .. extra else ""), math.max(14, sz.small), 4, Theme.CashGreen)
end

-- small caps label row inside the scroll: "BACKPACK  3"
local CAPS_H = 24
local function capsHeader(list: any, text: string, count: string, sz: any)
	local f = list:Add(CAPS_H, nil, "Caps")
	local px = math.max(15, sz.small)
	local hl = Kit.HList(f, UDim2.fromOffset(4, 0), UDim2.fromScale(1, 1), 6, Z, "Left")
	local a = Theme.Text({ Text = text, Size = UDim2.fromOffset(0, 22), Max = 20, Stroke = 2, LayoutOrder = 1, ZIndex = Z, Parent = hl })
	a.TextScaled = false
	a.TextSize = px
	a.AutomaticSize = Enum.AutomaticSize.X
	local b = Theme.Text({ Text = count, Size = UDim2.fromOffset(0, 22), Max = 20, Stroke = 2, Color = Theme.GoldText, LayoutOrder = 2, ZIndex = Z, Parent = hl })
	b.TextScaled = false
	b.TextSize = px
	b.AutomaticSize = Enum.AutomaticSize.X
	-- v13: fading rule to the right of the caps (section divider)
	local tw = Theme.TextWidth(text .. "  " .. count, px) + 18
	local rule = New("Frame", { Name = "Rule", BackgroundColor3 = Color3.fromHex("c4d2ff"), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, tw, 0.5, 1), Size = UDim2.new(1, -tw - 6, 0, 2), ZIndex = Z, Parent = f })
	Theme.Corner(rule, UDim.new(1, 0))
	New("UIGradient", { Transparency = NumberSequence.new(0.3, 1), Parent = rule })
end

----------------------------------------------------------------------------
-- Animals (right-side "My Animals" panel)
----------------------------------------------------------------------------
function M.AnimalsSig(snap: any): string
	local parts = { tostring(snap.cap), Kit.Fmt(snap.income or 0) }
	for _, p in ipairs(penList(snap)) do table.insert(parts, petKey(p)) end
	table.insert(parts, "|")
	if type(snap.bag) == "table" then
		for _, p in ipairs(snap.bag) do table.insert(parts, petKey(p)) end
	end
	for _, k in ipairs(Kit.EggKinds) do table.insert(parts, "e" .. Kit.EggsToPlace(snap, k)) end
	for _, k in ipairs(eggSlots(snap)) do table.insert(parts, tostring(k)) end
	return table.concat(parts, ",")
end

-- one egg row: picture tile, name, sub line, one button
local function eggRow(list: any, scroll: Instance, kind: string, sz: any, title: string, sub: string, subColor: Color3, btn: { any })
	local def = Config.Eggs[kind]
	local color = if typeof(def.color) == "Color3" then def.color else Theme.GoldText
	list:Add(sz.h, function(holder: Frame)
		local _, tile, col = plate(holder, sz, color, { btn })
		local sq = tile.Holder
		local function art()
			return Art.Egg(sq, 50, UDim2.fromScale(0.5, 0.5), nil, Z + 2, kind)
		end
		if not (Shop3D and pcall(Shop3D.Mount, { Parent = sq, Key = kind .. "Mini", Size = UDim2.fromOffset(66, 66), Position = UDim2.fromScale(0.5, 0.48),
			AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = Z + 2, Scroll = scroll, Still = true, Fallback = art })) then
			art()
		end
		local name = nameText(col, title, sz, 1)
		if kind == "Rainbow" then
			New("UIGradient", { Color = Theme.RainbowSeq(), Parent = name })
		else
			name.TextColor3 = Color3.fromHex("c4ff8a")
		end
		lineText(col, "Sub", sub, math.max(14, sz.small), 2, subColor)
	end, "Egg" .. kind)
end

-- v14 EGGS section (top of the list): unplaced eggs with PLACE, the ones standing in the pen with PICK UP
local function eggSection(list: any, scroll: Instance, snap: any, sz: any, api: any)
	local placed = eggSlots(snap)
	local toPlace, inPen = Kit.EggsToPlace(snap), 0
	for _, k in ipairs(placed) do
		if k and Config.Eggs[k] then inPen += 1 end
	end
	if toPlace + inPen == 0 then return end
	capsHeader(list, "EGGS", tostring(toPlace + inPen), sz)
	for _, kind in ipairs(Kit.EggKinds) do
		local n = Kit.EggsToPlace(snap, kind)
		if n > 0 then
			eggRow(list, scroll, kind, sz, Config.Eggs[kind].name, "x" .. n, Theme.GoldText, { "PLACE", "buy", function() api.Action("PlaceEgg", kind) end })
		end
	end
	for slot, kind in ipairs(placed) do
		if kind and Config.Eggs[kind] then
			eggRow(list, scroll, kind, sz, Config.Eggs[kind].name, "In your pen", Theme.CashGreen, { "PICK UP", "info", function() api.Action("PickUpEgg", slot) end })
		end
	end
end

function M.Animals(content: Frame, snap: any, c: any, api: any)
	local cw = c.cw
	local pen = penList(snap)
	local filled = 0
	for _, p in ipairs(pen) do
		if Kit.ValidPet(p) then filled += 1 end
	end
	local cap = tonumber(snap.cap) or #pen
	local bag = Kit.SortedBag(snap, true)
	local sz = rowSizes(content, cw)

	-- how full the pen is, and what it earns
	local penFrac = if cap > 0 then math.clamp(filled / cap, 0, 1) else 0
	local topH = 28
	local px = math.max(15, sz.small)
	Gloss.Bar({ Parent = content, Name = "PenFill", Position = UDim2.fromOffset(2, 1), Size = UDim2.new(1, -112, 0, topH), Value = penFrac, Max = px, ZIndex = Z,
		Text = "ON PLOT " .. filled .. "/" .. cap, Color = if filled >= cap and cap > 0 then "gold" else "blue" })
	Gloss.Pill({ Parent = content, Name = "Income", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 1), Size = UDim2.fromOffset(100, topH), Max = px, ZIndex = Z,
		Text = Kit.Money(snap.income or 0) .. "/s", Color = "green" })

	local footer = 64
	local top = topH + 7
	local listH = c.ch - top - footer
	local scroll = Kit.Scroll(content, UDim2.fromOffset(0, top), UDim2.new(1, 0, 1, -top - footer), Z, 7)
	local list = Kit.LazyList(scroll, listH, 7)

	eggSection(list, scroll, snap, sz, api)
	local function note(text: string)
		Kit.Note(list:Add(32), text, 1, Z, 30)
	end
	if filled == 0 then
		note("Your pen is empty! Press EQUIP BEST.")
	else
		local slots = {}
		for i, p in ipairs(pen) do
			if Kit.ValidPet(p) then table.insert(slots, { i = i, p = p }) end
		end
		table.sort(slots, function(x, y)
			local ia, ib = Kit.Income(x.p), Kit.Income(y.p)
			if ia == ib then return x.i < y.i end
			return ia > ib
		end)
		for _, e in ipairs(slots) do
			local slot, pet = e.i, e.p
			list:Add(sz.h, function(holder: Frame)
				petRow(holder, pet, sz, {
					{ "PICK UP", "blue", function() api.Action("PickUp", slot) end },
					{ "SELL", "red", function()
						api.Action("SellPen", { slot = slot, id = pet.id })
					end },
				})
			end, "Pen" .. slot)
		end
	end

	capsHeader(list, "BACKPACK", tostring(#bag), sz)
	if #bag == 0 then
		note("Go snipe some monsters!")
	else
		for _, p in ipairs(bag) do
			local id = p.id
			list:Add(sz.h, function(holder: Frame)
				petRow(holder, p, sz, {
					{ "EQUIP", "blue", function() api.Action("Place", id) end },
					{ "SELL", "red", function() api.Action("Sell", id) end },
				})
			end, "Bag")
		end
	end
	list:Start(c.scrollY)
	-- (Panels puts the old position back after a rebuild: remember it so the right rows are built at once)
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		c.scrollY = scroll.CanvasPosition.Y / list:Ratio()
	end)

	local eb = Gloss.BubbleButton({ Parent = content, Name = "EquipBest", Color = "buy", Text = "EQUIP BEST", Max = 28,
		Size = UDim2.new(1, -8, 0, 50), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Radius = 17,
		ZIndex = Z + 1, OnClick = function() api.Action("EquipBest") end })
	Gloss.Touch(eb.Btn, nil, 50)
	-- the panel's one CTA: slow shine sweep
	Art.Shine(eb.Face, UDim.new(0, 17), Z + 2, Art.Animator(eb.Face), { Alpha = 0.55, Period = 3.6, Sweep = 0.9 })
	return scroll
end

----------------------------------------------------------------------------
-- Sell
----------------------------------------------------------------------------
function M.SellSig(snap: any): string
	local parts = {}
	if type(snap.bag) == "table" then
		for _, p in ipairs(snap.bag) do table.insert(parts, petKey(p)) end
	end
	return table.concat(parts, ",")
end

function M.Sell(content: Frame, snap: any, c: any, api: any)
	local cw = c.cw
	local list = Kit.SortedBag(snap, false)
	local total = 0
	for _, p in ipairs(list) do total += Kit.SellPrice(p) end

	local top = Kit.Card(content, UDim2.new(1, 0, 0, 70), UDim2.fromOffset(0, 2), Z, { Name = "Total" })
	local bw = math.clamp(math.floor(cw * 0.36), 170, 260)
	Theme.Text({ Text = "Total Value", Size = UDim2.new(1, -bw - 40, 0, 22), Position = UDim2.fromOffset(14, 6), XAlign = "Left", Max = 18,
		Stroke = 2, Color = Kit.Dark, ZIndex = Z + 1, Parent = top })
	Theme.Text({ Text = Kit.Money(total), Size = UDim2.new(1, -bw - 40, 0, 38), Position = UDim2.fromOffset(14, 26), XAlign = "Left", Max = 36,
		Stroke = 3.5, Color = Theme.CashGreen, ZIndex = Z + 1, Parent = top })
	local all = Gloss.BubbleButton({ Parent = top, Name = "SellAll", Color = if #list > 0 then "buy" else "grey", Text = "SELL ALL (" .. #list .. ")", Max = 26,
		Size = UDim2.fromOffset(bw, 54), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, -2), ZIndex = Z + 1,
		OnClick = function()
			if #list > 0 then
				-- v23: one wrong tap must not sell a super rare monster: ask, and show the rarest one that would go
				local best = list[1]
				for _, p in ipairs(list) do
					if Config.Odds(p) > Config.Odds(best) then best = p end
				end
				Kit.Ask(c.win.Main, {
					Title = "SELL " .. (if #list == 1 then "IT?" else "ALL " .. #list .. "?"),
					Text = Config.FullName(best) .. (if #list > 1 then " too! " else "! ") .. "You get " .. Kit.Money(total),
					Yes = "SELL",
					Make = function(card, w, z)
						Thumbs.Make({ Parent = card, s = best.s, m = best.m, Now = true, Size = UDim2.fromOffset(100, 100), Position = UDim2.fromOffset(w / 2, 104),
							AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z })
					end,
					OnYes = function() api.Action("SellAll") end,
				})
			else
				api.Toast("Nothing to sell!", Theme.FailRed)
			end
		end })
	Gloss.Touch(all.Btn, nil, 54)

	local scroll = Kit.Scroll(content, UDim2.fromOffset(0, 80), UDim2.new(1, 0, 1, -80), Z, 6)
	local sz = rowSizes(content, cw)
	if sz.h > 104 then sz.h = 104 end -- (one button per row here)
	if #list == 0 then
		Kit.Note(scroll, "Your backpack is empty. Monsters in your pen are not sold.", 1, Z, 34)
		return scroll
	end
	local rows = Kit.LazyList(scroll, c.ch - 80, 6)
	for _, p in ipairs(list) do
		local id = p.id
		rows:Add(sz.h, function(holder: Frame)
			petRow(holder, p, sz, { { "SELL", "red", function() api.Action("Sell", id) end } }, "sells " .. Kit.Money(Kit.SellPrice(p)))
		end, "Bag")
	end
	rows:Start(c.scrollY)
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		c.scrollY = scroll.CanvasPosition.Y / rows:Ratio()
	end)
	return scroll
end

----------------------------------------------------------------------------
-- Pet (one pen slot)
----------------------------------------------------------------------------
function M.PetSig(snap: any, c: any): string
	local slot = tonumber(c.arg) or 0
	return petKey(penList(snap)[slot])
end

function M.Pet(content: Frame, snap: any, c: any, api: any)
	local slot = tonumber(c.arg) or 0
	local p = penList(snap)[slot]
	if not Kit.ValidPet(p) then
		Kit.Note(content, "This spot is empty.", 1, Z)
		task.defer(function()
			if c.alive then api.Close() end
		end)
		return nil
	end
	local sp = Config.Species[p.s]
	local r = tonumber(sp.rarity) or 1
	local rcol = Kit.RarityColor(r)
	local ch = c.ch
	local ts = math.clamp(ch - 186, 100, 220)
	local rar = Kit.Rarity(r)
	local color = Gloss.Colors.Rarity[tostring(rar.name)] or rcol
	local box = Gloss.Tile({ Parent = content, Name = "Picture", Color = color, Size = UDim2.fromOffset(ts * 1.25, ts), Position = UDim2.new(0.5, 0, 0, 6), AnchorPoint = Vector2.new(0.5, 0),
		Radius = 20, ZIndex = Z })
	Kit.Rays(box.Holder, Z, 8, 0.82)
	Thumbs.Make({ Parent = box.Holder, s = p.s, m = tonumber(p.m) or 1, spin = true, Size = UDim2.fromOffset(ts + 10, ts + 10),
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), ZIndex = Z + 1 })
	local y = ts + 12
	local okN, full = pcall(Config.FullName, p)
	Theme.Text({ Text = string.upper(if okN then full else sp.name), Size = UDim2.new(1, -8, 0, 32), Position = UDim2.new(0.5, 0, 0, y),
		AnchorPoint = Vector2.new(0.5, 0), Max = 28, Stroke = 3, Color = Color3.new(1, 1, 1), ZIndex = Z + 1, Parent = content })
	y += 36
	local okO, odds = pcall(Config.Odds, p)
	local pill = Gloss.Pill({ Parent = content, Name = "Rarity", Size = UDim2.new(1, -90, 0, 28), Position = UDim2.new(0.5, 0, 0, y), AnchorPoint = Vector2.new(0.5, 0), ZIndex = Z + 1, Color = color,
		Text = tostring(rar.name or "?") .. "  -  1 in " .. (if okO and odds then (if odds < 1e6 then Kit.Commas(odds) else Kit.Fmt(odds)) else "?") })
	if rar.rainbow or rar.color2 then Kit.RarityLabel(pill.Label, r) end
	y += 32
	Theme.Text({ Text = "+" .. Kit.Money(Kit.Income(p)) .. "/s", Size = UDim2.new(1, -8, 0, 30), Position = UDim2.new(0.5, 0, 0, y),
		AnchorPoint = Vector2.new(0.5, 0), Max = 28, Stroke = 3, Color = Theme.CashGreen, ZIndex = Z + 1, Parent = content })
	local pick = Gloss.BubbleButton({ Parent = content, Name = "PickUp", Color = "info", Text = "PICK UP", Max = 26, Size = UDim2.new(1, -30, 0, 54),
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), ZIndex = Z + 1, OnClick = function()
			api.Action("PickUp", slot)
			api.Close()
		end })
	Gloss.Touch(pick.Btn, nil, 54)
	return nil
end

return M
