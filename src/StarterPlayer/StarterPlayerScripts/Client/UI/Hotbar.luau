-- Snipe for Monsters :: custom hotbar (replaces the Roblox Backpack CoreGui), SFA style
-- (research/sfa/plot_pen_hotbar_animals_chat_catches.png): v19 glossy tiles in the monster's rarity colour, white slot number
-- top-left, slot 1 = the Blaster (click / key 1 equips or unequips the tool), slots 2..10 = bought
-- eggs that are not in the pen yet (v14: click -> Action "PlaceEgg"), then the first backpack monsters
--  (thumbnail, tiny "$2.8K/s" above, mutation word at the bottom). Click / number key on a monster slot
-- -> Action "Place"(petId). Only the used slots are drawn (centred). Shown in base mode only.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Store = require(script.Parent.Parent:WaitForChild("Store"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local GunView = require(script.Parent:WaitForChild("GunView"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Art = require(script.Parent:WaitForChild("ShopArt"))

local New = Theme.New
local Hotbar = {}

local SLOT = 54 -- design units
local BOTTOM = 6
local GAP = 5
local MAXPETS = 9
local TOOL_NAME = "Blaster"

local ctx: any
local bar: Frame? = nil
local barScale: UIScale? = nil
local slots: { any } = {} -- [1..10] = { holder, btn, stroke, key, petId, kind }
local visible = true
local covered = false -- a centred window is open: not drawn behind it (about 50 strokes), the number keys still work
local topY, height = 0, SLOT + 8 -- where the bar is now (Hotbar.Layout)
local perRow = 10 -- slots side by side; more than that go into a second row (Hotbar.Layout)
local bottom = 0 -- lower edge of the bar
Hotbar.Resized = nil :: (() -> ())? -- called when the bar gets another row (Hud moves the guide line)
local touch = false -- finger-sized slots without key numbers
local equipped = false
local pollT = 0
local coreT = 0
local lastSig = ""
local had: { [string]: boolean }? = nil -- what lay in the bar at the last look (nil = never looked: nothing pops at the start)

local KEYS = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6, [Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8,
	[Enum.KeyCode.Nine] = 9, [Enum.KeyCode.Zero] = 10,
	[Enum.KeyCode.KeypadOne] = 1, [Enum.KeyCode.KeypadTwo] = 2, [Enum.KeyCode.KeypadThree] = 3,
	[Enum.KeyCode.KeypadFour] = 4, [Enum.KeyCode.KeypadFive] = 5, [Enum.KeyCode.KeypadSix] = 6,
	[Enum.KeyCode.KeypadSeven] = 7, [Enum.KeyCode.KeypadEight] = 8, [Enum.KeyCode.KeypadNine] = 9,
	[Enum.KeyCode.KeypadZero] = 10,
}

----------------------------------------------------------------------------
-- CoreGui backpack off (CONTROLS may have enabled it at start: re-assert a few times)
----------------------------------------------------------------------------
local function disableBackpack()
	pcall(function()
		if StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack) then
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end
	end)
end

----------------------------------------------------------------------------
-- tool
----------------------------------------------------------------------------
local function charHum(): (Model?, Humanoid?)
	local char = Players.LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return char, hum
end

local function isEquipped(): boolean
	local char = Players.LocalPlayer.Character
	local t = char and char:FindFirstChild(TOOL_NAME)
	return t ~= nil and t:IsA("Tool")
end

local function toggleTool()
	local char, hum = charHum()
	if not char or not hum then return end
	if isEquipped() then
		pcall(function() hum:UnequipTools() end)
	else
		local bp = Players.LocalPlayer:FindFirstChildOfClass("Backpack")
		local tool = bp and bp:FindFirstChild(TOOL_NAME)
		if not tool then
			-- fallback: first tool in the backpack
			tool = bp and bp:FindFirstChildOfClass("Tool")
		end
		if tool and tool:IsA("Tool") then
			pcall(function() hum:EquipTool(tool) end)
		end
	end
	Theme.Sound("equip")
end

----------------------------------------------------------------------------
-- slots
----------------------------------------------------------------------------
local function press(i: number)
	local sl = slots[i]
	if not sl or not sl.holder.Visible then return end
	Theme.Punch(sl.holder, -0.12, "snap")
	if sl.kind == "tool" then
		toggleTool()
	elseif sl.kind == "pet" and sl.petId ~= nil then
		Theme.Sound("click")
		ctx.Action("Place", sl.petId)
	elseif sl.kind == "egg" then
		Theme.Sound("click")
		ctx.Action("PlaceEgg", sl.egg)
	end
end

local function clearContent(sl)
	for _, ch in ipairs(sl.content:GetChildren()) do
		ch:Destroy()
	end
	sl.petId = nil
	sl.kind = nil
end

local function makeSlot(i: number)
	local holder = New("Frame", { Name = "Slot" .. i, BackgroundTransparency = 1, Size = UDim2.fromOffset(SLOT, SLOT), AnchorPoint = Vector2.new(0.5, 0.5),
		LayoutOrder = i, ZIndex = 2, Visible = false, Parent = bar })
	-- one Gloss tile = the whole slot; the colour says what is in it (blue = blaster, rarity colour = monster, egg colour)
	local tile = Gloss.Tile({ Name = "Btn", Parent = holder, Button = true, Size = UDim2.fromScale(1, 1), H = SLOT, Radius = 13, Color = "blue", ZIndex = 2 })
	local btn = tile.Btn
	local content = New("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = btn })
	pcall(function() (content :: any).Interactable = false end)
	local key = Theme.Text({ Name = "Key", Text = tostring(i % 10), Size = UDim2.fromOffset(16, 19), Position = UDim2.fromOffset(5, 1),
		Max = 15, Stroke = 2, StrokeColor = tile.Pal.ink, XAlign = "Left", YAlign = "Top", ZIndex = 8, Parent = btn })
	Theme.Press(btn, holder, 1.08, 0.9)
	btn.Activated:Connect(function()
		press(i)
	end)
	slots[i] = { holder = holder, btn = btn, tile = tile, key = key, content = content }
end

local function paint(sl, color: any)
	sl.tile:SetColor(color)
	sl.key:FindFirstChildOfClass("UIStroke").Color = sl.tile.Pal.ink
end

-- v20: a picture of the gun the player really holds, on its rarity colour
local function buildTool(sl, gun: number)
	clearContent(sl)
	sl.kind = "tool"
	local g = Config.Guns[gun]
	local _, rar = Theme.Rarity(tonumber(g and g.rarity) or 1)
	paint(sl, if g and g.rarity and rar then Gloss.Colors.Rarity[rar.name] or "blue" else "blue")
	local ok, view = pcall(GunView.Make, sl.content, gun, (g and g.color) or Color3.fromHex("5aa9ff"), 98, 84, UDim2.fromScale(0.5, 0.54), 4)
	if ok and view then
		view.Size = UDim2.fromScale(0.98, 0.84) -- follows the slot on every screen
	else
		Widgets.Icon("rifle", sl.content, UDim2.fromScale(0.88, 0.8), UDim2.fromScale(0.5, 0.54), Vector2.new(0.5, 0.5), 4)
	end
end

local function mutationColor(m: number): Color3
	local mu = Config.Mutations[m]
	return if mu and typeof(mu.color) == "Color3" then mu.color else Color3.new(1, 1, 1)
end

local function buildPet(sl, p: any)
	clearContent(sl)
	sl.kind = "pet"
	sl.petId = p.id
	pcall(function()
		Thumbs.Make({ Parent = sl.content, s = p.s, m = p.m, Size = UDim2.new(1, -4, 1, -8), Position = UDim2.fromScale(0.5, 0.52),
			AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 4 })
	end)
	local sp = Config.Species[p.s]
	local _, rar = Theme.Rarity(tonumber(sp and sp.rarity) or 1)
	paint(sl, Gloss.Colors.Rarity[rar.name] or (if typeof(rar.color) == "Color3" then rar.color else "blue"))
	local ink = sl.tile.Pal.ink
	local okInc, inc = pcall(Config.PetIncome, p)
	Theme.Text({ Name = "Income", Text = "$" .. Config.Format(if okInc then inc else 0), Size = UDim2.new(1, if touch then -6 else -20, 0, 16),
		Position = UDim2.new(1, -4, 0, 1), AnchorPoint = Vector2.new(1, 0), Max = if touch then 14 else 12, Stroke = 2, StrokeColor = ink, Color = Color3.fromHex("d4ffb8"),
		XAlign = "Right", ZIndex = 7, Parent = sl.content })
	local m = tonumber(p.m) or 1
	if m > 1 and Config.Mutations[m] then
		local l = Theme.Text({ Name = "Mutation", Text = tostring(Config.Mutations[m].name), Size = UDim2.new(1, -2, 0, 17),
			Position = UDim2.new(0.5, 0, 1, -2), AnchorPoint = Vector2.new(0.5, 1), Max = if touch then 14 else 13, Stroke = 2, StrokeColor = Gloss.Colors.Window.Outline, Color = mutationColor(m):Lerp(Color3.new(1, 1, 1), 0.3),
			ZIndex = 7, Parent = sl.content })
		if m == 5 then
			Theme.ApplyMutation(l, 5)
		end
	end
end

local function buildEgg(sl, kind: string, n: number)
	clearContent(sl)
	sl.kind = "egg"
	sl.egg = kind
	paint(sl, if kind == "Rainbow" then "pink" else Config.Eggs[kind].color)
	Art.Egg(sl.content, 42, UDim2.fromScale(0.5, 0.54), nil, 4, kind)
	Theme.Text({ Name = "Count", Text = "x" .. n, Size = UDim2.new(1, -20, 0, 20), Position = UDim2.new(1, -5, 0, 0), AnchorPoint = Vector2.new(1, 0),
		Max = 16, Stroke = 2.2, StrokeColor = sl.tile.Pal.ink, XAlign = "Right", ZIndex = 16, Parent = sl.content })
end

local function hasTool(): boolean
	local plr = Players.LocalPlayer
	local char = plr.Character
	if char and char:FindFirstChildOfClass("Tool") then return true end
	local bp = plr:FindFirstChildOfClass("Backpack")
	return bp ~= nil and bp:FindFirstChildOfClass("Tool") ~= nil
end

-- put the used slots into centred rows, the first ones in the lower row (next to the thumbs)
local function arrange(slide: boolean?, came: { [Instance]: UDim2 }?)
	if not bar or not barScale then return end
	local used = {}
	for _, sl in ipairs(slots) do
		if sl.holder.Visible then table.insert(used, sl.holder) end
	end
	local rows = math.max(1, math.ceil(#used / perRow))
	local cols = math.ceil(#used / rows) -- 10 slots = 5 + 5, not 7 + 3
	for k, holder in ipairs(used) do
		local row = (k - 1) // cols
		local n = math.min(cols, #used - row * cols)
		local at = UDim2.new(0.5, ((k - 1) % cols - (n - 1) / 2) * (SLOT + GAP), 1, -SLOT / 2 - row * (SLOT + GAP))
		if slide and bar.Visible and not Theme.Calm() then
			local from = came and came[holder] -- where this monster was before
			if from or Theme.Rest(holder, "Position") ~= at then Theme.Spring(holder, { Position = at }, "part", if from then { from = { Position = from } } else nil) end
		else
			Theme.Place(holder, "Position", at)
		end
	end
	local tall = rows * (SLOT + GAP) - GAP
	bar.Size = UDim2.fromOffset(perRow * (SLOT + GAP) - GAP, tall)
	local sc = barScale.Scale
	local top = bottom - tall * sc
	if top ~= topY then
		topY, height = top, tall * sc + 8
		if Hotbar.Resized then Hotbar.Resized() end
	end
end

local function refresh(snap: any)
	if not bar then return end
	local bag = if type(snap) == "table" and type(snap.bag) == "table" then snap.bag else {}
	local tool = hasTool()
	local gun = tonumber(type(snap) == "table" and snap.gun) or 1
	local toolSig = "T" .. gun .. "/" .. GunView.Version()
	local sigParts = { if tool then toolSig else "-" }
	local items = {} -- { sig, pet } | { sig, egg, n }
	for _, kind in ipairs(Kit.EggKinds) do
		local n = Kit.EggsToPlace(snap, kind)
		if n > 0 then table.insert(items, { sig = "egg:" .. kind .. ":" .. n, egg = kind, n = n }) end
	end
	for _, p in ipairs(bag) do
		if #items >= MAXPETS then break end
		table.insert(items, { sig = tostring(p.id) .. ":" .. tostring(p.s) .. ":" .. tostring(p.z) .. ":" .. tostring(p.m) .. ":" .. tostring(p.x), pet = p })
	end
	for _, it in ipairs(items) do table.insert(sigParts, it.sig) end
	local sig = table.concat(sigParts, ",")
	if sig == lastSig then return end
	lastSig = sig
	-- a slot number is only a place: remember where every monster lay, so the ones that move up slide there and only a new one pops
	local before: { [string]: UDim2 } = {}
	for i = 2, 10 do
		local sl = slots[i]
		if sl.key2 and sl.holder.Visible then before[sl.key2] = sl.holder.Position end
	end
	local came: { [Instance]: UDim2 } = {}
	local new: { any } = {}
	-- slot 1: blaster (always shown once the tool exists)
	local s1 = slots[1]
	if tool then
		if s1.kind ~= "tool" or s1.sig ~= toolSig then
			s1.sig = toolSig
			buildTool(s1, gun)
		end
		s1.holder.Visible = true
	else
		clearContent(s1)
		s1.holder.Visible = false
	end
	for i = 2, 10 do
		local sl = slots[i]
		local it = items[i - 1]
		if it then
			local id = if it.egg then "egg:" .. it.egg else "pet:" .. tostring(it.pet.id)
			if sl.key2 ~= id then
				if before[id] then came[sl.holder] = before[id] elseif had and not had[id] then table.insert(new, sl) end
			elseif it.egg and sl.sig ~= it.sig and had then
				table.insert(new, sl) -- (one egg more)
			end
			sl.key2 = id
			if sl.sig ~= it.sig then
				sl.sig = it.sig
				if it.egg then buildEgg(sl, it.egg, it.n) else buildPet(sl, it.pet) end
			end
			sl.holder.Visible = true
		else
			sl.key2 = nil
			if sl.sig then
				sl.sig = nil
				clearContent(sl)
			end
			sl.holder.Visible = false
		end
	end
	for _, sl in ipairs(new) do -- (it starts at its place, not at the one of the monster that lay there)
		Theme.Stop(sl.holder, "Position")
		came[sl.holder] = nil
	end
	arrange(had ~= nil, came)
	had = {}
	for i = 2, 10 do
		if slots[i].key2 then (had :: any)[slots[i].key2] = true end
	end
	for i, sl in ipairs(new) do
		if i > 3 or not visible then break end
		Theme.Place(sl.holder, "Position", Theme.Rest(sl.holder, "Position"))
		Theme.Enter(sl.holder, { from = 0, dy = -26, feel = "bouncy", delay = (i - 1) * 0.07 })
		task.delay(0.14 + (i - 1) * 0.07, function()
			if sl.holder.Visible and visible and not covered then Theme.Burst(sl.holder, UDim2.fromScale(0.5, 0.5), 1, { sl.tile.Pal.mid, sl.tile.Pal.hi, Color3.new(1, 1, 1) }, 8, 46) end
		end)
	end
end

local function onKey(input: InputObject, gpe: boolean)
	if gpe or not visible or not bar then return end
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local i = KEYS[input.KeyCode]
	if i then press(i) end
end

----------------------------------------------------------------------------
-- public
----------------------------------------------------------------------------
function Hotbar.Init(c: any, parent: Instance)
	ctx = c
	bar = New("Frame", { Name = "Hotbar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.fromOffset(10 * SLOT + 9 * GAP, SLOT), ZIndex = 2, Parent = parent })
	barScale = Theme.ScaleOf(bar :: Frame)
	for i = 1, 10 do
		makeSlot(i)
	end
	disableBackpack()
	task.spawn(function()
		for _ = 1, 20 do
			task.wait(1)
			disableBackpack()
		end
	end)
	UserInputService.InputBegan:Connect(onKey)
	Store.Changed:Connect(refresh)
	task.spawn(function() -- 3D guns that arrive after the first picture
		local v = GunView.Version()
		for _ = 1, 40 do
			task.wait(0.5)
			if GunView.Version() ~= v then
				v = GunView.Version()
				refresh(Store.Get())
			end
		end
	end)
	local snap = Store.Get()
	if snap then refresh(snap) end
end

-- band height (design units) the hotbar occupies at the bottom
function Hotbar.Height(): number
	return height
end

-- upper edge of the slots (design units), for whatever stands on the hotbar
function Hotbar.Top(): number
	return topY
end

function Hotbar.Layout(W: number, H: number, bottomY: number?)
	if not bar or not barScale then return end
	local s = math.max(0.1, (ctx and ctx.s) or 1)
	local isTouch = UserInputService.TouchEnabled
	local full = 10 * (SLOT + GAP) - GAP
	local free = W - 2 * (if isTouch then 258 else 235) -- clear of the bottom-left range/cash pills and the bottom-right weather pill
	local y = bottomY or (H - BOTTOM)
	local narrow = free < full * 0.55
	if narrow then -- portrait: above the bottom-left rows, on touch also above Roblox's jump button
		free = W - 20
		y = H - 98
		if isTouch then y = math.min(y, H - (if math.min(W, H) * s <= 500 then 98 else 148) / s) end
	end
	local sc
	if isTouch then
		-- fingers: ten slots of at least 44 real pixels in one row if they fit, else two rows of 46
		local px = SLOT * s
		sc = math.min(free / full, math.max(1, 48 / px))
		if free / full < 44 / px then sc = math.max(1, 46 / px) end
	else
		sc = math.clamp(free / full, 0.55, 1)
	end
	perRow = math.clamp(math.floor((free / sc + GAP) / (SLOT + GAP) + 0.001), 4, 10)
	barScale.Scale = sc
	bottom = y
	if isTouch ~= touch then
		touch = isTouch
		for _, sl in ipairs(slots) do sl.key.Visible = not touch end
		for i = 2, 10 do slots[i].sig = nil end
		lastSig = ""
		refresh(Store.Get())
	end
	bar.Position = UDim2.new(0.5, 0, 0, y)
	arrange()
end

function Hotbar.SetVisible(on: boolean)
	visible = on == true
	if bar then bar.Visible = visible and not covered end
end

-- every frame (cheap): equipped outline + keep the CoreGui backpack off
function Hotbar.Step(dt: number, modal: boolean?)
	if not bar then return end
	if (modal == true) ~= covered then
		covered = modal == true
		bar.Visible = visible and not covered
	end
	pollT += dt
	coreT += dt
	if coreT > 3 then
		coreT = 0
		disableBackpack()
	end
	if pollT < 0.15 then return end
	pollT = 0
	local eq = isEquipped()
	if eq ~= equipped then
		equipped = eq
		slots[1].tile:SetSelected(eq)
		Theme.Bounce(slots[1].holder, if eq then 1.12 else 0.92)
	end
	-- the tool can appear after the snapshot (respawn): re-check slot 1
	local tool = hasTool()
	if tool ~= slots[1].holder.Visible then
		lastSig = ""
		refresh(Store.Get())
	end
end

return Hotbar
