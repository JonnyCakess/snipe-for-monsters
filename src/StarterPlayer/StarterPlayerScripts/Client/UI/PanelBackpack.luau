-- Snipe for Monsters :: "Backpack" window (v20): every monster the player owns as a big tile (backpack and pen), next to it the
-- chosen one turning in 3D and one big button: HOLD (carry it in the hands, everybody sees it: Client/HoldPet, Server/HoldService)
-- or PUT AWAY. Selling and equipping stay in My Monsters (PanelAnimals); a small button leads there.
-- Tiles are built when they scroll near (Kit.LazyList). What is held follows the player attribute SFM_Hold, without a rebuild.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))

local Config = Kit.Config
local New = Theme.New

local M = {}
local Z = 4
local WHITE = Color3.new(1, 1, 1)
local ATTR = "SFM_Hold"

local SORT = { { "best", "BEST" }, { "rare", "RAREST" }, { "new", "NEWEST" } }
local SHOW = { { "all", "ALL" }, { "bag", "BAG" }, { "pen", "PEN" } }
local state = { sort = "best", show = "all", sel = nil :: any, scrollY = 0 }

local function heldId(): number?
	local me = Players.LocalPlayer
	local v = me and me:GetAttribute(ATTR)
	return if type(v) == "string" then tonumber(string.match(v, "^(%d+):")) else nil
end

-- every monster: { p, pen = true | false, inc, odds }
local function owned(snap: any): { any }
	local list = {}
	local function add(p: any, pen: boolean)
		if Kit.ValidPet(p) then
			local ok, odds = pcall(Config.Odds, p)
			table.insert(list, { p = p, pen = pen, inc = Kit.Income(p), odds = if ok then odds else 1 })
		end
	end
	for _, p in ipairs(if type(snap.bag) == "table" then snap.bag else {}) do add(p, false) end
	for _, p in ipairs(if type(snap.pen) == "table" then snap.pen else {}) do add(p, true) end
	return list
end

local function sorted(all: { any }): { any }
	local list = {}
	for _, e in ipairs(all) do
		if state.show == "all" or e.pen == (state.show == "pen") then table.insert(list, e) end
	end
	local key = if state.sort == "rare" then "odds" else "inc"
	table.sort(list, function(a, b)
		if state.sort ~= "new" and a[key] ~= b[key] then return a[key] > b[key] end
		return (tonumber(a.p.id) or 0) > (tonumber(b.p.id) or 0)
	end)
	return list
end

local function rarityOf(p: any): (number, any, Color3)
	local r = tonumber(Config.Species[p.s].rarity) or 1
	local rar = Kit.Rarity(r)
	return r, rar, Gloss.Colors.Rarity[tostring(rar.name)] or Kit.RarityColor(r)
end

local function mutText(label: TextLabel, m: number)
	if Kit.IsRainbowMut(m) then
		label.RichText = true
		label.Text = Kit.RainbowRich(Kit.MutName(m))
	end
end

local function sizeColor(z: number): Color3
	return WHITE:Lerp((Kit.SizeStyle(z)), 0.35)
end

function M.BackpackSig(snap: any): string
	local parts = {}
	for _, e in ipairs(owned(snap)) do
		local p = e.p
		table.insert(parts, table.concat({ tostring(p.id), tostring(p.s), tostring(p.z), tostring(p.m), tostring(p.x), if e.pen then "p" else "b" }, ":"))
	end
	return table.concat(parts, ",")
end

-- "4/60" in the window header (kept across rebuilds)
local function headerCount(c: any, n: number)
	local header = c.win and c.win.Header
	if not header then return end
	local text = n .. "/" .. (tonumber(Config.BagMax) or 60)
	local old = header:FindFirstChild("BagCount")
	local lbl = old and old:FindFirstChild("Label")
	if lbl and lbl:IsA("TextLabel") then
		lbl.Text = text
		return
	end
	Gloss.Pill({ Parent = header, Name = "BagCount", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -56, 0.5, -2), Size = UDim2.fromOffset(122, 32),
		ZIndex = header.ZIndex + 4, Text = text, IconColor = "white", IconMake = function(parent: Instance, z: number)
			Widgets.Icon("backpack", parent, UDim2.fromScale(0.78, 0.72), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), z)
		end })
end

local function emptyState(content: Frame, ch: number, api: any)
	local y = math.floor((ch - 300) / 2)
	local function line(name: string, text: string, dy: number, h: number, max: number, color: Color3?)
		Theme.Text({ Name = name, Text = text, Size = UDim2.new(1, -40, 0, h), Position = UDim2.new(0.5, 0, 0, y + dy), AnchorPoint = Vector2.new(0.5, 0), Max = max, Stroke = max * 0.11,
			StrokeColor = Gloss.Colors.Window.Outline, Color = color, ZIndex = Z + 1, Parent = content })
	end
	Widgets.Icon("backpack", content, UDim2.fromOffset(136, 124), UDim2.new(0.5, 0, 0, y), Vector2.new(0.5, 0), Z + 1)
	line("Title", "Nobody in here yet!", 134, 38, 32)
	line("Text", "Snipe a monster, then hold it up", 176, 24, 19, Gloss.Colors.Window.SubText)
	line("Text2", "and show it to everybody.", 200, 24, 19, Gloss.Colors.Window.SubText)
	local b = Gloss.BubbleButton({ Parent = content, Name = "Go", Color = "buy", Text = "GO SNIPE!", Max = 28, Size = UDim2.fromOffset(230, 58), AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, y + 238), ZIndex = Z + 1, OnClick = function() api.Close() end })
	Gloss.Touch(b.Btn, 230, 58)
end

function M.Backpack(content: Frame, snap: any, c: any, api: any)
	local cw, ch = c.cw, c.ch
	local all = owned(snap)
	headerCount(c, if type(snap.bag) == "table" then #snap.bag else 0)
	if #all == 0 then
		emptyState(content, ch, api)
		return nil
	end
	if c.firstBuild then
		state.scrollY = 0
		state.show = "all"
		state.sel = heldId()
	end
	local list = sorted(all)
	local byId = {}
	for _, e in ipairs(all) do byId[e.p.id] = e end
	if not byId[state.sel] then state.sel = (list[1] or all[1]).p.id end

	local fs = Kit.TextSize(content, 13, 11.6)
	local big = fs > 14 -- phone: bigger chips, fewer columns
	local s = Gloss.Scale(content)

	------------------------------------------------------------------ layout
	local below = cw < 660 -- portrait phone: the chosen monster lies under the list
	local side = if below then (if big then 244 else 222) else math.floor(math.clamp(cw * 0.28, 200, 232))
	local listW = if below then cw else cw - side - 12
	local listH = if below then ch - side - 10 else ch
	local pad = pcall(function() return UserInputService:GetLastInputType() end) and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"

	------------------------------------------------------------------ sort + show
	local barH = if big then 40 else 34
	local function chipsW(defs: { any }): number
		local w = 0
		for _, def in ipairs(defs) do w += math.ceil(Theme.TextWidth(def[2], fs)) + 27 end
		return w
	end
	local titles = 4 + chipsW(SORT) + 9 + chipsW(SHOW) + Theme.TextWidth("SORT", fs) + Theme.TextWidth("SHOW", fs) + 20 <= listW -- (phones: no room, a wider gap instead)
	local function chips(name: string, title: string, defs: { any }, key: string, x: number): number
		local tw = if titles then Theme.TextWidth(title, fs) else -10
		if titles then Theme.Text({ Name = name .. "Title", Text = title, Size = UDim2.fromOffset(tw + 4, barH), Position = UDim2.fromOffset(x, 0), XAlign = "Left", Max = fs, Stroke = 1.8,
			StrokeColor = Gloss.Colors.Window.Outline, Color = Gloss.Colors.Window.SubText, ZIndex = Z, Parent = content }) end
		x += tw + 10
		for k, def in ipairs(defs) do
			local on = (state :: any)[key] == def[1]
			local w = math.ceil(Theme.TextWidth(def[2], fs)) + 22
			local b = Gloss.BubbleButton({ Parent = content, Name = name .. def[1], Color = if on then "blue" else "indigo", Text = def[2], Max = fs, Size = UDim2.fromOffset(w, barH - 2),
				Position = UDim2.fromOffset(x, 1), Radius = 11, Lip = 3, Shadow = false, Glint = false, ZIndex = Z, TextColor = if on then WHITE else Gloss.Colors.Window.SubText,
				OnClick = function()
					if (state :: any)[key] == def[1] then return end
					for i, d in ipairs(defs) do
						if d[1] == (state :: any)[key] then c.slide = if i < k then 1 else -1 end -- (the list slides over from the side of the new tab)
					end
					c.chip = name .. def[1]
					;(state :: any)[key] = def[1]
					state.scrollY = 0
					c.scroll = nil -- (start at the top again)
					Theme.Sound("tab")
					api.Refresh(true)
				end })
			Gloss.Touch(b.Btn, w, barH - 2, s)
			if c.chip == name .. def[1] then
				c.chip = nil
				Theme.Enter(b.Holder, { from = 0.8, feel = "bouncy" })
			end
			x += w + 5
		end
		return x
	end
	local x = chips("Sort", "SORT", SORT, "sort", 4)
	chips("Show", "SHOW", SHOW, "show", if titles then x + 9 else listW - chipsW(SHOW) - 2)

	------------------------------------------------------------------ the chosen monster
	local right = New("Frame", { Name = "Chosen", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, -2),
		Size = if below then UDim2.new(1, 0, 0, side) else UDim2.new(0, side, 1, -4), ZIndex = Z, Parent = content })
	local tiles: { [number]: any } = {}
	local holdBtn: any = nil
	local busy = false

	local function holdLook()
		if not holdBtn then return end
		local on = heldId() == state.sel
		holdBtn:SetColor(if on then "orange" else "buy")
		holdBtn:SetText(if on then "PUT AWAY" else "HOLD")
	end

	local function pressHold()
		if busy then return end
		busy = true
		local my = right
		task.delay(3, function() busy = false end) -- (the server never answered)
		local putAway = heldId() == state.sel
		api.Action("HoldPet", if putAway then false else state.sel, function(res)
			busy = false
			if type(res) == "table" and res.ok and not putAway and my.Parent then
				api.Close() -- up it goes: let the player see it
			end
		end)
	end

	local function renderRight(chosen: boolean?)
		for _, ch2 in ipairs(right:GetChildren()) do ch2:Destroy() end
		local e = byId[state.sel]
		local p = e.p
		local r, rar, rc = rarityOf(p)
		local m, z = tonumber(p.m) or 1, tonumber(p.z) or 1
		local rw = if below then cw else side
		local rh = if below then side else ch - 4
		local card = Gloss.Card({ Parent = right, Name = "Card", Size = UDim2.fromOffset(rw, rh), ZIndex = Z }).Holder
		local holdH, linkH = if below then 54 else 58, if big then 36 else 32
		local nameH, subH, pillH, incH = 32, math.ceil(fs * 1.35), math.ceil(math.max(15, fs) * 1.6), 28
		local textH = nameH + (if m > 1 or z > 1 or p.b then subH else 0) + pillH + incH + 4
		local pic = if below then math.min(rh - 20, math.floor(rw * 0.38)) else math.floor(math.min(rw - 20, rh - textH - holdH - linkH - 40))
		local box = Gloss.Tile({ Parent = card, Name = "Picture", Size = UDim2.fromOffset(if below then pic else rw - 20, pic), Position = UDim2.fromOffset(10, 9), Color = rc, Radius = 18, ZIndex = Z + 1 })
		Kit.Rays(box.Holder, Z + 1, 7, 0.84)
		Thumbs.Make({ Parent = box.Holder, Name = "Monster", s = p.s, m = m, spin = true, Size = UDim2.fromOffset(pic + 6, pic + 6), Position = UDim2.fromScale(0.5, 0.49),
			AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = Z + 3 })

		if chosen then Theme.Enter(box.Holder, { from = 0.82, feel = "bouncy" }) end

		-- text column: under the picture, or right of it
		local tx = if below then pic + 20 else 6
		local tw = rw - tx - (if below then 10 else 6)
		local y = if below then 12 else pic + 14
		local mid = UDim2.new(0, tx + tw / 2, 0, 0)
		local function text(name: string, t: string, h: number, max: number, color: Color3?, ink: Color3?): TextLabel
			local l = Theme.Text({ Name = name, Text = t, Size = UDim2.fromOffset(tw, h), Position = mid + UDim2.fromOffset(0, y), AnchorPoint = Vector2.new(0.5, 0), Max = max,
				Stroke = math.max(2, max * 0.11), StrokeColor = ink or Gloss.Colors.Window.Outline, Color = color, ZIndex = Z + 2, Parent = card })
			y += h
			return l
		end
		text("MonsterName", tostring(Config.Species[p.s].name), nameH, 27)
		local egg = Config.EggBonus(p)
		if m > 1 or z > 1 or egg then
			local parts = {}
			if egg then table.insert(parts, '<font color="#ffd84a">EGG ' .. egg .. "</font>") end
			if m > 1 then table.insert(parts, if Kit.IsRainbowMut(m) then Kit.RainbowRich(Kit.MutName(m)) else '<font color="#' .. Kit.MutHex(m) .. '">' .. Kit.MutName(m) .. "</font>") end
			if z > 1 then table.insert(parts, '<font color="#' .. sizeColor(z):ToHex() .. '">' .. Kit.SizeName(z) .. "</font>") end
			text("Special", table.concat(parts, "  "), subH, math.max(16, fs)).RichText = true
		end
		y += 2
		local ptxt = tostring(rar.name or "?") .. "  1 in " .. (if e.odds < 1e6 then Kit.Commas(e.odds) else Kit.Fmt(e.odds))
		local pt = math.max(15, fs)
		local pill = Gloss.Pill({ Parent = card, Name = "Rarity", AnchorPoint = Vector2.new(0.5, 0), Position = mid + UDim2.fromOffset(0, y), Size = UDim2.fromOffset(math.min(tw, Theme.TextWidth(ptxt, pt) + 30), pillH - 3),
			Text = ptxt, Max = pt, Color = rc, ZIndex = Z + 2 })
		if rar.rainbow or rar.color2 then Kit.RarityLabel(pill.Label, r) end
		y += pillH
		text("Income", Kit.Money(e.inc) .. "/s", incH, 24, Color3.fromHex("a8ff5e"), Gloss.Ink("green"))

		-- the one big button, and the way to My Monsters
		local bw = if below then tw else rw - 20
		holdBtn = Gloss.BubbleButton({ Parent = card, Name = "Hold", Color = "buy", Text = "HOLD", Max = 32, Size = UDim2.fromOffset(bw, holdH), AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0, tx + tw / 2, 1, -(linkH + 16)), Radius = 18, ZIndex = Z + 2, OnClick = pressHold })
		Gloss.Touch(holdBtn.Btn, bw, holdH, s)
		holdLook()
		local lt = "EQUIP OR SELL"
		local lw = math.min(bw, Theme.TextWidth(lt, math.max(14, fs)) + 34)
		local link = Gloss.BubbleButton({ Parent = card, Name = "MyMonsters", Color = "indigo", Text = lt, Max = math.max(14, fs), Size = UDim2.fromOffset(lw, linkH), AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0, tx + tw / 2, 1, -8), Radius = 12, Shadow = false, Glint = false, ZIndex = Z + 2, OnClick = function() api.Open("Animals") end })
		Gloss.Touch(link.Btn, lw, linkH, s)
		for id, t in pairs(tiles) do
			if (t.tile.Selected == true) ~= (id == state.sel) then t.tile:SetSelected(id == state.sel) end
		end
	end

	------------------------------------------------------------------ tiles
	local gap = 9
	local scroll = Kit.Scroll(content, UDim2.fromOffset(0, barH + 6), UDim2.fromOffset(listW, listH - barH - 6), Z, gap)
	local rows = Kit.LazyList(scroll, listH - barH - 6, gap)
	local areaW = listW - 8 - 8 - 8
	local cols = math.clamp(math.floor((areaW + gap) / ((if big then 128 else 112) + gap)), 2, 6)
	local tw = math.floor((areaW - gap * (cols - 1)) / cols)
	local nameT, incT = math.max(15, fs), math.max(14, fs)
	local textH = nameT * 1.25 + incT * 1.25 + 7
	local picH = math.floor(tw * 0.78)
	local topH = math.ceil(fs * 1.25)
	local th = math.floor(topH + picH + textH) - 4

	local function markHeld(t: any, on: boolean)
		if on and not t.hand then
			local b = Gloss.Bubble({ Parent = t.tile.Holder, Name = "InHands", Color = "white", Size = UDim2.fromOffset(34, 34), Radius = 12, AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -5, 0, topH + 6), Shadow = false, Glint = false, ZIndex = Z + 5 })
			Widgets.Icon("hand", b.Content, UDim2.fromScale(0.74, 0.7), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), Z + 9)
			t.hand = b.Holder
		elseif not on and t.hand then
			t.hand:Destroy()
			t.hand = nil
		end
	end

	local function buildTile(e: any, row: Frame, col: number)
		local p = e.p
		local _, rar, rc = rarityOf(p)
		local m, z = tonumber(p.m) or 1, tonumber(p.z) or 1
		local tile = Gloss.Tile({ Parent = row, Name = "Pet" .. tostring(p.id), Button = true, Color = rc, Size = UDim2.fromOffset(tw, th), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(col * (tw + gap) + tw / 2, th / 2), Radius = 17,
			ZIndex = Z })
		local face, ink = tile.Face, tile.Pal.ink
		Thumbs.Make({ Parent = face, s = p.s, m = m, Size = UDim2.fromOffset(picH + 24, picH + 24), Position = UDim2.new(0.5, 0, 0, topH + picH / 2 - 1), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = Z + 1 })
		local function text(name: string, t: string, y: number, h: number, max: number, color: Color3?, align: string?): TextLabel
			return Theme.Text({ Name = name, Text = t, Size = UDim2.new(1, -14, 0, h), Position = UDim2.new(0.5, 0, 0, y), AnchorPoint = Vector2.new(0.5, 0), Max = max, Stroke = math.max(2, max * 0.13),
				StrokeColor = ink, Color = color, XAlign = align, ZIndex = Z + 3, Parent = face })
		end
		if e.pen then -- (a long size word on a narrow tile: one line lower)
			local w = math.ceil(Theme.TextWidth("PEN", fs)) + 14
			local crowded = z > 1 and Theme.TextWidth(Kit.SizeName(z), fs) + w + 18 > tw
			Gloss.Pill({ Parent = face, Name = "Pen", Text = "PEN", Max = fs, Color = "green", Size = UDim2.fromOffset(w, topH + 1), Position = UDim2.fromOffset(6, if crowded then topH + 8 else 5),
				ZIndex = Z + 3 })
		end
		local egg = Config.EggBonus(p)
		if egg then
			Gloss.Pill({ Parent = face, Name = "EggBonus", Text = egg, Max = fs, Color = "gold", Size = UDim2.fromOffset(math.ceil(Theme.TextWidth(egg, fs)) + 16, topH + 2),
				Position = UDim2.fromOffset(6, topH + 8 + (if e.pen then topH + 6 else 0)), ZIndex = Z + 4 })
		end
		if z > 1 then text("Size", Kit.SizeName(z), 5, topH, fs, sizeColor(z), "Right") end
		local y = th - textH - 3
		if m > 1 then mutText(text("Mutation", Kit.MutName(m), y - fs * 1.1, fs * 1.25, fs, Color3.fromHex(Kit.MutHex(m))), m) end
		local name = text("Name", tostring(Config.Species[p.s].name), y, nameT * 1.25, nameT)
		if rar.rainbow then name.TextColor3 = WHITE end
		text("Income", Kit.Money(e.inc) .. "/s", y + nameT * 1.25 - 1, incT * 1.25, incT, Color3.fromHex("d4ffb8"))
		local t = { tile = tile }
		tiles[p.id] = t
		Theme.Press(tile.Btn, tile.Holder, 1.04, 0.93)
		tile.Btn.Activated:Connect(function()
			if state.sel == p.id then return end
			state.sel = p.id
			Theme.Sound("click")
			renderRight(true)
		end)
		if state.sel == p.id then
			tile:SetSelected(true)
			if pad then pcall(function() GuiService.SelectedObject = tile.Btn end) end
		end
		markHeld(t, heldId() == p.id)
	end

	renderRight()
	if #list == 0 then
		Kit.Note(rows:Add(60), if state.show == "pen" then "Your pen is empty right now." else "Everybody is out in your pen!", 1, Z, 40)
	end
	for i = 1, #list, cols do
		rows:Add(th, function(holder: Frame)
			for k = 0, cols - 1 do
				local e = list[i + k]
				if e then buildTile(e, holder, k) end
			end
		end, "Row")
	end
	rows:Start(state.scrollY)
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		state.scrollY = scroll.CanvasPosition.Y / rows:Ratio()
	end)

	-- the hands change: button and marks follow (also when the monster is put away by sniping, the H key ...)
	local conns = {}
	local me = Players.LocalPlayer
	if me then
		table.insert(conns, me:GetAttributeChangedSignal(ATTR):Connect(function()
			local id = heldId()
			for pid, t in pairs(tiles) do markHeld(t, pid == id) end
			holdLook()
		end))
	end
	table.insert(conns, UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB then api.Close() end
	end))
	right.Destroying:Connect(function()
		for _, cn in ipairs(conns) do cn:Disconnect() end
	end)
	return scroll
end

M._state = state
return M
