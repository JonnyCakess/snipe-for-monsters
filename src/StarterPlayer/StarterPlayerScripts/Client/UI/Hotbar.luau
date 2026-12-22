-- Snipe for Monsters :: custom hotbar (replaces the Roblox Backpack CoreGui), SFA style
-- (research/sfa/plot_pen_hotbar_animals_chat_catches.png): dark translucent rounded square slots, white slot number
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
local Widgets = require(script.Parent:WaitForChild("Widgets"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Art = require(script.Parent:WaitForChild("ShopArt"))

local New = Theme.New
local Hotbar = {}

local SLOT = 48 -- design units
local GAP = 5
local MAXPETS = 9
local TOOL_NAME = "Blaster"

local ctx: any
local bar: Frame? = nil
local barScale: UIScale? = nil
local slots: { any } = {} -- [1..10] = { holder, btn, stroke, key, petId, kind }
local visible = true
local equipped = false
local pollT = 0
local coreT = 0
local lastSig = ""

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
	Theme.Bounce(sl.holder, 0.86)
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
	if sl.bar then sl.bar.Visible = false end
end

local function makeSlot(i: number)
	local holder = New("Frame", { Name = "Slot" .. i, BackgroundTransparency = 1, Size = UDim2.fromOffset(SLOT, SLOT),
		LayoutOrder = i, ZIndex = 2, Visible = false, Parent = bar })
	-- v13: navy glass slot (gradient + soft top gloss + faint rim), rarity bar along the bottom for monsters,
	-- white rim + lift when equipped, shared hover / press juice
	local btn = New("TextButton", { Name = "Btn", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.22, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = holder })
	Theme.Corner(btn, 8)
	Theme.Gradient(btn, Color3.fromHex("2b3250"), Color3.fromHex("10131f"), 90)
	local rim = Theme.Stroke(btn, 1.5, Color3.new(1, 1, 1), true)
	rim.Transparency = 0.8
	local stroke = rim
	Theme.Gloss(btn, 2, UDim.new(0, 8), 0.4, 0.82)
	local bar = New("Frame", { Name = "RarityBar", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.new(1, -10, 0, 3), ZIndex = 6, Visible = false, Parent = btn })
	Theme.Corner(bar, UDim.new(1, 0))
	local content = New("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = btn })
	pcall(function() (content :: any).Interactable = false end)
	local key = Theme.Text({ Name = "Key", Text = tostring(i % 10), Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(3, 2),
		Max = 13, Stroke = 1.5, XAlign = "Left", YAlign = "Top", ZIndex = 8, Parent = btn })
	Theme.Press(btn, holder, 1.08, 0.9)
	btn.Activated:Connect(function()
		press(i)
	end)
	slots[i] = { holder = holder, btn = btn, stroke = stroke, key = key, content = content, bar = bar }
end

local function buildTool(sl)
	clearContent(sl)
	sl.kind = "tool"
	Widgets.Icon("rifle", sl.content, UDim2.fromScale(0.86, 0.78), UDim2.fromScale(0.5, 0.56), Vector2.new(0.5, 0.5), 4)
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
		Thumbs.Make({ Parent = sl.content, s = p.s, m = p.m, Size = UDim2.new(1, -4, 1, -6), Position = UDim2.new(0.5, 0, 0.5, 3),
			AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 4 })
	end)
	-- rarity colour bar (rarity colour language)
	if sl.bar then
		local sp = Config.Species[p.s]
		local _, rar = Theme.Rarity(tonumber(sp and sp.rarity) or 1)
		sl.bar.BackgroundColor3 = if typeof(rar.color) == "Color3" then rar.color else Color3.new(1, 1, 1)
		local og = sl.bar:FindFirstChildOfClass("UIGradient")
		if og then og:Destroy() end
		if rar.rainbow or rar.color2 then
			sl.bar.BackgroundColor3 = Color3.new(1, 1, 1)
			local g = Instance.new("UIGradient")
			g.Color = if rar.rainbow then Theme.RainbowSeq() else ColorSequence.new(rar.color, rar.color2)
			g.Parent = sl.bar
		end
		sl.bar.Visible = true
	end
	local okInc, inc = pcall(Config.PetIncome, p)
	Theme.Text({ Name = "Income", Text = "$" .. Config.Format(if okInc then inc else 0) .. "/s", Size = UDim2.new(1, -14, 0, 11),
		Position = UDim2.new(1, -2, 0, 3), AnchorPoint = Vector2.new(1, 0), Max = 10, Stroke = 1.2, Color = Theme.CashGreen,
		XAlign = "Right", ZIndex = 7, Parent = sl.content })
	local m = tonumber(p.m) or 1
	if m > 1 and Config.Mutations[m] then
		local l = Theme.Text({ Name = "Mutation", Text = string.upper(tostring(Config.Mutations[m].name)), Size = UDim2.new(1, -4, 0, 10),
			Position = UDim2.new(0.5, 0, 1, -5), AnchorPoint = Vector2.new(0.5, 1), Max = 9, Stroke = 1.2, Color = mutationColor(m),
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
	Art.Egg(sl.content, 38, UDim2.fromScale(0.5, 0.54), nil, 4, kind)
	Theme.Text({ Name = "Count", Text = "x" .. n, Size = UDim2.new(1, -16, 0, 12), Position = UDim2.new(1, -3, 0, 2), AnchorPoint = Vector2.new(1, 0),
		Max = 12, Stroke = 1.6, Color = Theme.GoldText, XAlign = "Right", ZIndex = 16, Parent = sl.content })
	if sl.bar then
		local og = sl.bar:FindFirstChildOfClass("UIGradient")
		if og then og:Destroy() end
		sl.bar.BackgroundColor3 = if kind == "Rainbow" then Color3.new(1, 1, 1) else Config.Eggs[kind].color
		if kind == "Rainbow" then
			New("UIGradient", { Color = Theme.RainbowSeq(), Parent = sl.bar })
		end
		sl.bar.Visible = true
	end
end

local function hasTool(): boolean
	local plr = Players.LocalPlayer
	local char = plr.Character
	if char and char:FindFirstChildOfClass("Tool") then return true end
	local bp = plr:FindFirstChildOfClass("Backpack")
	return bp ~= nil and bp:FindFirstChildOfClass("Tool") ~= nil
end

local function refresh(snap: any)
	if not bar then return end
	local bag = if type(snap) == "table" and type(snap.bag) == "table" then snap.bag else {}
	local tool = hasTool()
	local sigParts = { if tool then "T" else "-" }
	local items = {} -- { sig, pet } | { sig, egg, n }
	for _, kind in ipairs(Kit.EggKinds) do
		local n = Kit.EggsToPlace(snap, kind)
		if n > 0 then table.insert(items, { sig = "egg:" .. kind .. ":" .. n, egg = kind, n = n }) end
	end
	for _, p in ipairs(bag) do
		if #items >= MAXPETS then break end
		table.insert(items, { sig = tostring(p.id) .. ":" .. tostring(p.s) .. ":" .. tostring(p.z) .. ":" .. tostring(p.m), pet = p })
	end
	for _, it in ipairs(items) do table.insert(sigParts, it.sig) end
	local sig = table.concat(sigParts, ",")
	if sig == lastSig then return end
	lastSig = sig
	-- slot 1: blaster (always shown once the tool exists)
	local s1 = slots[1]
	if tool then
		if s1.kind ~= "tool" then buildTool(s1) end
		s1.holder.Visible = true
	else
		clearContent(s1)
		s1.holder.Visible = false
	end
	for i = 2, 10 do
		local sl = slots[i]
		local it = items[i - 1]
		if it then
			if sl.sig ~= it.sig then
				sl.sig = it.sig
				if it.egg then buildEgg(sl, it.egg, it.n) else buildPet(sl, it.pet) end
			end
			sl.holder.Visible = true
		else
			if sl.sig then
				sl.sig = nil
				clearContent(sl)
			end
			sl.holder.Visible = false
		end
	end
end

local function onKey(input: InputObject, gpe: boolean)
	if gpe or not visible or not bar or not bar.Visible then return end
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
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder, Parent = bar })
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
	local snap = Store.Get()
	if snap then refresh(snap) end
end

-- band height (design units) the hotbar occupies at the bottom
function Hotbar.Height(): number
	return SLOT + 8
end

function Hotbar.Layout(W: number, H: number, bottomY: number?)
	if not bar or not barScale then return end
	local full = 10 * SLOT + 9 * GAP
	local free = W - 2 * 190 -- clear of the bottom-left range/cash rows and the bottom-right weather line
	local sc = math.clamp(free / full, 0.55, 1)
	local y = bottomY or (H - 6)
	if free < full * 0.55 then
		-- narrow / portrait: lift the hotbar above the bottom-left rows
		sc = math.clamp((W - 20) / full, 0.5, 1)
		y = H - 74
	end
	barScale.Scale = sc
	bar.Position = UDim2.new(0.5, 0, 0, y)
end

function Hotbar.SetVisible(on: boolean)
	visible = on == true
	if bar then bar.Visible = visible end
end

-- every frame (cheap): equipped outline + keep the CoreGui backpack off
function Hotbar.Step(dt: number)
	if not bar then return end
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
		slots[1].stroke.Transparency = if eq then 0 else 0.8
		slots[1].stroke.Thickness = if eq then 2.5 else 1.5
		slots[1].btn.BackgroundTransparency = if eq then 0.08 else 0.22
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
