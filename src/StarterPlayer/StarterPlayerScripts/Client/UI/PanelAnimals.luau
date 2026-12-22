-- Snipe for Monsters :: "Animals" (My Animals / Bag), "Sell" and "Pet" panels
local Theme = require(script.Parent:WaitForChild("Theme"))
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
	return tostring(p.id) .. ":" .. tostring(p.s) .. ":" .. tostring(p.z) .. ":" .. tostring(p.m)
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

-- tiny caps line (mutation / size)
local function capsLine(parent: Instance, text: string, color: Color3?, order: number, z: number, rainbow: boolean?): TextLabel
	local t = Theme.Text({ Name = "Caps", Text = text, Size = UDim2.new(1, 0, 0, 11), XAlign = "Left", Max = 11, Stroke = 1.5, Color = color,
		LayoutOrder = order, ZIndex = z, Parent = parent })
	if rainbow then
		t.RichText = true
		t.Text = Kit.RainbowRich(text)
	end
	return t
end

-- one SFA "My Animals" row: rarity square + thumb | MUTATION / Name / SIZE / $x/s | stacked buttons
-- buttons = { {text, color, fn}, ... } (1-2, stacked vertically)
local function petRow(scroll: Instance, order: number, p: any, cw: number, buttons: { any }, extra: string?)
	local sp = Config.Species[p.s]
	local r = tonumber(sp and sp.rarity) or 1
	local rcol = Kit.RarityColor(r)
	if r == 7 then rcol = Color3.fromHex("3a3a44") end
	local h = 74
	local row = Kit.Row(scroll, order, h, Z)
	-- v13: rarity accent strip on the left edge (rarity colour language) + toned-down rarity tile behind the thumb
	local strip = Kit.Box(row, UDim2.fromOffset(5, h - 18), UDim2.new(0, 3, 0.5, 0), Z + 1, { Name = "RarityStrip", Anchor = Vector2.new(0, 0.5),
		Radius = UDim.new(1, 0), Color = rcol })
	local rr = Kit.Rarity(r)
	if rr.rainbow or rr.color2 then
		strip.BackgroundColor3 = Color3.new(1, 1, 1)
		New("UIGradient", { Rotation = 90, Color = if rr.rainbow then Theme.RainbowSeq() else ColorSequence.new(rr.color, rr.color2), Parent = strip })
	end
	local tTop, tBot = Theme.CardTint(rcol, 0.55)
	local sq = Kit.Box(row, UDim2.fromOffset(58, 58), UDim2.new(0, 12, 0.5, 0), Z + 1, { Name = "Thumb", Anchor = Vector2.new(0, 0.5), Radius = 10,
		Stroke = 2.5, Top = tTop, Bottom = tBot })
	Theme.Gloss(sq, Z + 1, UDim.new(0, 10), 0.45, 0.6)
	Thumbs.Make({ Parent = sq, s = p.s, m = tonumber(p.m) or 1, Size = UDim2.fromScale(1.08, 1.08), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = Z + 2 })

	local nb = #buttons
	local bw = 86
	local tx = 78
	local tw = math.max(60, cw - 8 - tx - bw - 38) -- clear of the scrollbar + buttons
	local col = New("Frame", { Name = "Info", BackgroundTransparency = 1, Position = UDim2.new(0, tx, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(tw, h - 8), ZIndex = Z + 1, Parent = row })
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 1), Parent = col })
	local m, z = tonumber(p.m) or 1, tonumber(p.z) or 1
	if m > 1 then
		capsLine(col, Kit.MutName(m), Color3.fromHex(Kit.MutHex(m)), 1, Z + 2, Kit.IsRainbowMut(m))
	end
	local name = Theme.Text({ Name = "Name", Text = tostring(sp and sp.name or "???"), Size = UDim2.new(1, 0, 0, 20), XAlign = "Left", Max = 18,
		Stroke = 2.5, LayoutOrder = 2, ZIndex = Z + 2, Parent = col })
	Kit.RarityLabel(name, r)
	if z > 1 then
		local c3 = Kit.SizeStyle(z)
		capsLine(col, Kit.SizeName(z), Color3.new(1, 1, 1):Lerp(c3, 0.25), 3, Z + 2)
	end
	Theme.Text({ Name = "Income", Text = Kit.Money(Kit.Income(p)) .. "/s" .. (if extra then "  " .. extra else ""), Size = UDim2.new(1, 0, 0, 15),
		XAlign = "Left", Max = 14, Stroke = 2, Color = Theme.CashGreen, LayoutOrder = 4, ZIndex = Z + 2, Parent = col })

	local bh = if nb >= 2 then 28 else 36
	local ROLE = { blue = "info", red = "cant", green = "buy" }
	for i, b in ipairs(buttons) do
		local y = if nb >= 2 then (if i == 1 then -16 else 16) else 0
		Kit.Button({ Parent = row, Name = "Btn" .. i, Color = ROLE[b[2]] or b[2], Text = b[1], Max = 15, Size = UDim2.fromOffset(bw, bh), Radius = 8,
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, y - 2), ZIndex = Z + 1, OnClick = b[3] })
	end
	return row
end

-- small caps label row inside the scroll: "BACKPACK  3"
local function capsHeader(scroll: Instance, text: string, count: string, order: number)
	local f = New("Frame", { Name = "Caps", BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 20), LayoutOrder = order, ZIndex = Z, Parent = scroll })
	local hl = Kit.HList(f, UDim2.fromOffset(4, 0), UDim2.fromScale(1, 1), 6, Z, "Left")
	local a = Theme.Text({ Text = text, Size = UDim2.fromOffset(0, 18), Max = 16, Stroke = 2, LayoutOrder = 1, ZIndex = Z, Parent = hl })
	a.TextScaled = false
	a.TextSize = 15
	a.AutomaticSize = Enum.AutomaticSize.X
	local b = Theme.Text({ Text = count, Size = UDim2.fromOffset(0, 18), Max = 16, Stroke = 2, Color = Theme.GoldText, LayoutOrder = 2, ZIndex = Z, Parent = hl })
	b.TextScaled = false
	b.TextSize = 15
	b.AutomaticSize = Enum.AutomaticSize.X
	-- v13: fading rule to the right of the caps (section divider)
	local tw = Theme.TextWidth(text .. "  " .. count, 15) + 16
	local rule = New("Frame", { Name = "Rule", BackgroundColor3 = Color3.fromHex("8a93b8"), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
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

-- one egg row: art tile, name, sub line, one button
local function eggRow(scroll: Instance, order: number, kind: string, cw: number, title: string, sub: string, subColor: Color3, btn: { any })
	local h = 74
	local def = Config.Eggs[kind]
	local col = if typeof(def.color) == "Color3" then def.color else Theme.GoldText
	local row = Kit.Row(scroll, order, h, Z)
	row.Name = "Egg" .. kind
	local strip = Kit.Box(row, UDim2.fromOffset(5, h - 18), UDim2.new(0, 3, 0.5, 0), Z + 1, { Name = "RarityStrip", Anchor = Vector2.new(0, 0.5),
		Radius = UDim.new(1, 0), Color = col })
	if kind == "Rainbow" then
		strip.BackgroundColor3 = Color3.new(1, 1, 1)
		New("UIGradient", { Rotation = 90, Color = Theme.RainbowSeq(), Parent = strip })
	end
	local tTop, tBot = Theme.CardTint(col, 0.45)
	local sq = Kit.Box(row, UDim2.fromOffset(58, 58), UDim2.new(0, 12, 0.5, 0), Z + 1, { Name = "Thumb", Anchor = Vector2.new(0, 0.5), Radius = 10,
		Stroke = 2.5, Top = tTop, Bottom = tBot })
	local function art()
		return Art.Egg(sq, 50, UDim2.fromScale(0.5, 0.52), nil, Z + 2, kind)
	end
	if not (Shop3D and pcall(Shop3D.Mount, { Parent = sq, Key = kind .. "Mini", Size = UDim2.fromScale(1.06, 1.06), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = Z + 2, Scroll = scroll, Still = true, Fallback = art })) then
		art()
	end
	local tw = math.max(60, cw - 8 - 78 - 86 - 38)
	local name = Theme.Text({ Name = "Name", Text = title, Size = UDim2.fromOffset(tw, 22), Position = UDim2.fromOffset(78, 14), XAlign = "Left", Max = 18,
		Stroke = 2.5, ZIndex = Z + 2, Parent = row })
	if kind == "Rainbow" then
		New("UIGradient", { Color = Theme.RainbowSeq(), Parent = name })
	else
		name.TextColor3 = Color3.fromHex("a8f56a")
	end
	Theme.Text({ Name = "Sub", Text = sub, Size = UDim2.fromOffset(tw, 18), Position = UDim2.fromOffset(78, 38), XAlign = "Left", Max = 15, Stroke = 2,
		Color = subColor, ZIndex = Z + 2, Parent = row })
	Kit.Button({ Parent = row, Name = "Btn1", Color = btn[2], Text = btn[1], Max = 15, Size = UDim2.fromOffset(86, 36), Radius = 8,
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, -2), ZIndex = Z + 1, OnClick = btn[3] })
end

-- v14 EGGS section (top of the list): unplaced eggs with PLACE, the ones standing in the pen with PICK UP
local function eggSection(scroll: Instance, snap: any, cw: number, order: number, api: any): number
	local placed = eggSlots(snap)
	local toPlace, inPen = Kit.EggsToPlace(snap), 0
	for _, k in ipairs(placed) do
		if k and Config.Eggs[k] then inPen += 1 end
	end
	if toPlace + inPen == 0 then return order end
	capsHeader(scroll, "EGGS", tostring(toPlace + inPen), order)
	order += 1
	for _, kind in ipairs(Kit.EggKinds) do
		local n = Kit.EggsToPlace(snap, kind)
		if n > 0 then
			eggRow(scroll, order, kind, cw, Config.Eggs[kind].name, "x" .. n, Theme.GoldText, { "PLACE", "buy", function() api.Action("PlaceEgg", kind) end })
			order += 1
		end
	end
	for slot, kind in ipairs(placed) do
		if kind and Config.Eggs[kind] then
			eggRow(scroll, order, kind, cw, Config.Eggs[kind].name, "In your pen", Theme.CashGreen, { "PICK UP", "info", function() api.Action("PickUpEgg", slot) end })
			order += 1
		end
	end
	return order
end

function M.Animals(content: Frame, snap: any, c: any, api: any)
	local cw = c.cw
	local pen = penList(snap)
	local filled = 0
	for _, p in ipairs(pen) do
		if Kit.ValidPet(p) then filled += 1 end
	end
	local cap = tonumber(snap.cap) or #pen
	local list = Kit.SortedBag(snap, true)

	-- "ON YOUR PLOT 10/10" (v13: on a dark glass chip with a fill bar showing how full the pen is)
	local top = New("Frame", { Name = "Top", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), ZIndex = Z, Parent = content })
	local penFrac = if cap > 0 then math.clamp(filled / cap, 0, 1) else 0
	local penBar = Kit.Box(content, UDim2.new(1, -4, 0, 4), UDim2.new(0.5, 0, 0, 23), Z, { Name = "PenFill", Anchor = Vector2.new(0.5, 0),
		Radius = UDim.new(1, 0), Color = Color3.fromHex("0d0f18") })
	Kit.Box(penBar, UDim2.fromScale(penFrac, 1), nil, Z + 1, { Name = "Fill", Radius = UDim.new(1, 0),
		Color = if filled >= cap then Theme.Role.Premium else Theme.Role.Info }).Visible = penFrac > 0
	local hl = Kit.HList(top, UDim2.fromOffset(2, 0), UDim2.fromScale(1, 1), 6, Z, "Left")
	local a = Theme.Text({ Text = "ON YOUR PLOT", Size = UDim2.fromOffset(0, 20), Max = 16, Stroke = 2, LayoutOrder = 1, ZIndex = Z, Parent = hl })
	a.TextScaled = false
	a.TextSize = 15
	a.AutomaticSize = Enum.AutomaticSize.X
	local b = Theme.Text({ Text = filled .. "/" .. cap, Size = UDim2.fromOffset(0, 20), Max = 16, Stroke = 2,
		Color = if filled >= cap then Theme.GoldText else Color3.new(1, 1, 1), LayoutOrder = 2, ZIndex = Z, Parent = hl })
	b.TextScaled = false
	b.TextSize = 15
	b.AutomaticSize = Enum.AutomaticSize.X
	Theme.Text({ Name = "Income", Text = Kit.Money(snap.income or 0) .. "/s", Size = UDim2.fromOffset(120, 20), AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -2, 0, 0), XAlign = "Right", Max = 16, Stroke = 2, Color = Theme.CashGreen, ZIndex = Z, Parent = top })

	local footer = 62
	local scroll = Kit.Scroll(content, UDim2.fromOffset(0, 26), UDim2.new(1, 0, 1, -26 - footer), Z, 6)

	local order = eggSection(scroll, snap, cw, 1, api)
	if filled == 0 then
		Kit.Note(scroll, "Your pen is empty! Press EQUIP BEST.", order, Z, 30)
		order += 1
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
			petRow(scroll, order, pet, cw, {
				{ "PICK UP", "blue", function() api.Action("PickUp", slot) end },
				{ "SELL", "red", function()
					-- pen pets: pick up first, then sell from the backpack
					api.Action("PickUp", slot, function(res)
						if type(res) == "table" and res.ok and pet.id ~= nil then
							api.Action("Sell", pet.id)
						end
					end)
				end },
			})
			order += 1
		end
	end

	capsHeader(scroll, "BACKPACK", tostring(#list), order)
	order += 1
	if #list == 0 then
		Kit.Note(scroll, "Go snipe some monsters!", order, Z, 26)
	else
		for _, p in ipairs(list) do
			local id = p.id
			petRow(scroll, order, p, cw, {
				{ "EQUIP", "blue", function() api.Action("Place", id) end },
				{ "SELL", "red", function() api.Action("Sell", id) end },
			})
			order += 1
		end
	end

	local eb = Kit.Button({ Parent = content, Name = "EquipBest", Color = "buy", Text = "EQUIP BEST", Max = 28,
		Size = UDim2.new(1, -4, 0, 50), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Radius = 12,
		ZIndex = Z + 1, OnClick = function() api.Action("EquipBest") end })
	-- the panel's one CTA: slow shine sweep
	Art.Shine(eb.Btn, UDim.new(0, 12), Z + 2, Art.Animator(eb.Btn), { Alpha = 0.55, Period = 3.6, Sweep = 0.9 })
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

	local top = Kit.Card(content, UDim2.new(1, 0, 0, 70), UDim2.fromOffset(0, 2), Z, { Name = "Total", Top = Color3.fromHex("4a4f5c"), Bottom = Color3.fromHex("2c2f37"), Rays = true, RayAlpha = 0.92 })
	local bw = math.clamp(math.floor(cw * 0.36), 170, 260)
	Theme.Text({ Text = "Total Value", Size = UDim2.new(1, -bw - 40, 0, 22), Position = UDim2.fromOffset(14, 6), XAlign = "Left", Max = 18,
		Stroke = 2, Color = Kit.Dark, ZIndex = Z + 1, Parent = top })
	Theme.Text({ Text = Kit.Money(total), Size = UDim2.new(1, -bw - 40, 0, 38), Position = UDim2.fromOffset(14, 26), XAlign = "Left", Max = 36,
		Stroke = 3.5, Color = Theme.CashGreen, ZIndex = Z + 1, Parent = top })
	Kit.Button({ Parent = top, Name = "SellAll", Color = if #list > 0 then "buy" else "grey", Text = "SELL ALL (" .. #list .. ")", Max = 26,
		Size = UDim2.fromOffset(bw, 54), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, -2), ZIndex = Z + 1,
		OnClick = function()
			if #list > 0 then
				api.Action("SellAll")
			else
				api.Toast("Nothing to sell!", Theme.FailRed)
			end
		end })

	local scroll = Kit.Scroll(content, UDim2.fromOffset(0, 80), UDim2.new(1, 0, 1, -80), Z, 6)
	if #list == 0 then
		Kit.Note(scroll, "Your backpack is empty. Monsters in your pen are not sold.", 1, Z, 34)
		return scroll
	end
	for i, p in ipairs(list) do
		local id = p.id
		petRow(scroll, i, p, cw, { { "SELL", "red", function() api.Action("Sell", id) end } }, "sells " .. Kit.Money(Kit.SellPrice(p)))
	end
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
	local ts = math.clamp(ch - 230, 100, 170)
	-- v13: premium rarity-tinted shell with a slowly turning sunburst behind the spinning thumbnail
	local dTop, dBot = Theme.CardTint(rcol, 0.5)
	local _disc = Art.CardShell(content, UDim2.fromOffset(ts, ts), UDim2.new(0.5, -ts / 2, 0, 6), Z, { Name = "Disc", Top = dTop, Bottom = dBot,
		Anim = Art.Animator(content), RayAlpha = 0.72, RayCY = 0.5, Hover = false, Radius = 16 })
	Thumbs.Make({ Parent = content, s = p.s, m = tonumber(p.m) or 1, spin = true, Size = UDim2.fromOffset(ts + 20, ts + 20),
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -4), ZIndex = Z + 1 })
	local y = ts + 12
	local okN, full = pcall(Config.FullName, p)
	Theme.Text({ Text = string.upper(if okN then full else sp.name), Size = UDim2.new(1, -8, 0, 32), Position = UDim2.new(0.5, 0, 0, y),
		AnchorPoint = Vector2.new(0.5, 0), Max = 28, Stroke = 3, Color = Color3.new(1, 1, 1), ZIndex = Z + 1, Parent = content })
	y += 34
	local rar = Kit.Rarity(r)
	local okO, odds = pcall(Config.Odds, p)
	Theme.Text({ Text = tostring(rar.name or "?") .. "  -  1 in " .. (if okO and odds then (if odds < 1e6 then Kit.Commas(odds) else Kit.Fmt(odds)) else "?"),
		Size = UDim2.new(1, -8, 0, 22), Position = UDim2.new(0.5, 0, 0, y), AnchorPoint = Vector2.new(0.5, 0), Max = 20, Stroke = 2.5, Color = rcol,
		ZIndex = Z + 1, Parent = content })
	y += 24
	Theme.Text({ Text = "+" .. Kit.Money(Kit.Income(p)) .. "/s", Size = UDim2.new(1, -8, 0, 30), Position = UDim2.new(0.5, 0, 0, y),
		AnchorPoint = Vector2.new(0.5, 0), Max = 28, Stroke = 3, Color = Theme.CashGreen, ZIndex = Z + 1, Parent = content })
	Kit.Button({ Parent = content, Name = "PickUp", Color = "info", Text = "PICK UP", Max = 26, Size = UDim2.new(1, -30, 0, 54),
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), ZIndex = Z + 1, OnClick = function()
			api.Action("PickUp", slot)
			api.Close()
		end })
	return nil
end

return M
