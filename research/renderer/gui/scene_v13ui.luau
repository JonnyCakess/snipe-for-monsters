-- Scene (v13 UI pass): HUD + every menu window + catch card, built exactly like init.luau / Panels.luau do.
-- SCENE.snap = "hud" | "hud_train" | "hud_new" (fresh player) | "fx" (toasts + unlock popup + YOU CAUGHT + cash floaters)
--            | "Guns" | "Animals" | "Sell" | "Pet" | "Index" | "Quests" | "Lucky" | "Help" | "card"
local UI = CLIENT_UI
local Theme = require(UI:FindFirstChild("Theme"))
local Kit = require(UI:FindFirstChild("PanelKit"))
local Config = require(SHARED_FOLDER:FindFirstChild("Config"))

CAMERA.ViewportSize = Vector2.new(SCENE.vw, SCENE.vh)
local A = Vector2.new(SCENE.vw, SCENE.vh)
local portrait = A.Y > A.X
local s = if portrait then math.min(A.X / 620, A.Y / 1000) else math.min(A.X / 1000, A.Y / 560)
s = math.clamp(s, 0.6, 1.25)
local W, H = A.X / s, A.Y / s

local screen = Instance.new("ScreenGui")
screen.Name = "SnipeUI"
local fullGui = Instance.new("Frame")
fullGui.Name = "Full"
fullGui.BackgroundTransparency = 1
fullGui.Size = UDim2.fromScale(1, 1)
fullGui.Parent = screen
local root = Instance.new("Frame")
root.Name = "Root"
root.BackgroundTransparency = 1
root.Size = UDim2.fromOffset(W, H)
root.Parent = screen
local rs = Instance.new("UIScale")
rs.Scale = s
rs.Parent = root
local function layer(name, z)
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromScale(1, 1)
	f.ZIndex = z
	f.Parent = root
	return f
end

-- snapshot (mid-game player, biome 6)
local b = 6
local function sp(biome, slot) return (biome - 1) * Config.SpeciesPerBiome + slot end
local function pet(s0, z, m) return { id = s0 * 100 + z * 10 + m, s = s0, z = z, m = m } end
local now = os.time()
local caught = {}
for i = 1, (b - 1) * Config.SpeciesPerBiome + 3 do if i % 3 ~= 0 then local ok, k = pcall(Config.IdxKey, i) caught[if ok then k else "s" .. i] = true end end
local snap: any = {
	range = Config.Biomes[b].range * 1.4, unlocked = b, cash = 4.53e12, income = 2.81e9, dum = 4, gun = 5, ownedGuns = 6,
	guns = { true, true, true, true, true, true },
	luckyCharges = 0, lucky = 137, luckyN = 200, luckyOn = true,
	cap = 10,
	pen = { pet(sp(6, 2), 3, 1), pet(sp(5, 4), 2, 3), pet(sp(6, 5), 1, 5), pet(sp(4, 1), 4, 2), false, false },
	bag = { pet(sp(6, 3), 2, 1), pet(sp(5, 5), 1, 4), pet(sp(6, 1), 1, 1), pet(sp(3, 6), 5, 6) },
	idx = caught,
	objective = { text = "Shoot a monster!" },
	nextEvent = { id = "Blizzard", at = now + 17 * 60 + 53 },
	quests = {
		{ text = "Catch %d monsters", goal = 25, progress = 25, done = true, rerolled = false },
		{ text = "Catch a Rare or better", goal = 1, progress = 0, rerolled = false },
		{ text = "Train %d times", goal = 50, progress = 31, rerolled = true },
	},
	questsDone = 1, questsReset = now + 5 * 3600 + 12 * 60, questRewards = {},
	seen = true,
}
if SCENE.snap == "hud_new" then
	snap.cash, snap.range, snap.unlocked, snap.pen, snap.bag, snap.luckyCharges = 0, 10, 1, { false, false, false }, {}, 3
end
if SCENE.snap == "hud_guide" then SCENE.snap = "hud" snap.objective = { text = "PEN FULL! OPEN PETS, PRESS EQUIP BEST!", target = "pets", n = 5 } end
if SCENE.snap == "hud_train" then snap.train2xEnd = now + 272 end
if SCENE.snap == "Guns" then snap.gun, snap.ownedGuns, snap.guns, snap.cash = 2, 2, { true, true }, 5000 end
if SCENE.snap == "Guns2" then
	-- later guns: shift the list so the window shows Epic -> Legendary cards (equipped / buy / can't afford)
	local G = Config.Guns
	local shifted = {}
	for i = 12, #G do table.insert(shifted, G[i]) end
	Config.Guns = shifted
	snap.gun, snap.ownedGuns, snap.guns, snap.cash = 2, 2, { true, true }, 1e15
end
-- v14: "...Eggs" scenes: bought eggs in the inventory + one standing in the pen
if string.sub(SCENE.snap, -4) == "Eggs" then
	SCENE.snap = string.sub(SCENE.snap, 1, -5)
	snap.eggs, snap.eggSlots = { Scaled = 3, Rainbow = 2 }, { "Scaled", "Rainbow", false }
end
if SCENE.snap == "AnimalsLong" then -- longest names, every line used
	SCENE.snap = "Animals"
	snap.pen = {}
	for i, sc in ipairs(Config.Species) do
		if #sc.name >= 15 and #snap.pen < 10 then table.insert(snap.pen, pet(i, 5, 5)) end
	end
end
-- v20: "Backpack" (many monsters) | "BackpackHeld" (one is in the hands) | "BackpackEmpty"
if string.sub(SCENE.snap, 1, 8) == "Backpack" then
	local me = game:GetService("Players").LocalPlayer
	rawget(me, "_props").GetAttributeChangedSignal = function() return NEW_SIGNAL() end
	snap.pen, snap.bag = {}, {}
	if SCENE.snap ~= "BackpackEmpty" then
		local id = 100
		local function own(to, s0, z, m) id += 1 table.insert(to, { id = id, s = s0, z = z, m = m }) end
		for _, q in ipairs({ { 47, 4, 5 }, { 30, 2, 3 }, { 21, 1, 1 }, { 38, 6, 2 } }) do own(snap.pen, q[1], q[2], q[3]) end
		for _, q in ipairs({ { 2, 1, 1 }, { 6, 2, 1 }, { 10, 1, 2 }, { 14, 3, 1 }, { 16, 7, 1 }, { 19, 1, 4 }, { 23, 1, 1 }, { 26, 2, 6 }, { 29, 1, 1 }, { 33, 1, 1 }, { 35, 5, 3 }, { 41, 1, 5 }, { 44, 8, 6 },
			{ 46, 1, 1 }, { 12, 1, 1 }, { 5, 1, 1 }, { 3, 2, 2 }, { 8, 1, 1 } }) do own(snap.bag, q[1], q[2], q[3]) end
	end
	if SCENE.snap == "BackpackHeld" then me:SetAttribute("SFM_Hold", "101:47:4:5") end
	if SCENE.vw < 900 then
		local UIS = game:GetService("UserInputService")
		UIS.TouchEnabled, UIS.KeyboardEnabled, UIS.MouseEnabled = true, false, false
	end
	SCENE.snap = "Backpack"
end
SNAP = snap

local ctx: any = { root = root, full = fullGui, s = s, W = W, H = H, portrait = portrait, topInset = 58 / s, topFreeL = 170 / s, topFreeR = 70 / s }
ctx.Fire = function() end
ctx.Action = function(n) print("#ACTION " .. tostring(n)) end
ctx.Toast = function(t) print("#TOAST " .. tostring(t)) end
ctx.OpenPanel = function() end
ctx.SetTopHidden = function(on, key) local H2 = require(UI:FindFirstChild("Hud")) H2.SetTopHidden(on, key) end
ctx.HudTop = function() return 100 end
ctx.Stage = function() end
ctx.HasStage = function() return true end

local api = {}
function api.Action(n) print("#ACTION " .. tostring(n)) end
function api.Toast(t) print("#TOAST " .. tostring(t)) end
function api.ShowRoll() end
function api.OpenEggs() return true end
function api.Live(fn) end
function api.SetCodeBox() end
function api.Refresh() end
function api.Close() end
function api.Open() end

local mode = SCENE.snap
local ARG = tonumber(string.match(mode, "@(%d+)$"))
mode = string.gsub(mode, "@%d+$", "")
if mode == "IndexDone" then -- zone ARG complete
	mode = "Index"
	for i = 1, Config.SpeciesPerBiome do local _, k = pcall(Config.IdxKey, sp(ARG, i)) caught[k] = true end
end
local SCROLL_ID = 0
if mode == "hud" or mode == "hud_train" or mode == "hud_new" or mode == "fx" then
	local Hud = require(UI:FindFirstChild("Hud"))
	local Popups = require(UI:FindFirstChild("Popups"))
	ctx.panelLayer = layer("Panels", 5)
	local popupLayer = layer("Popups", 7)
	local annLayer = layer("Announce", 9)
	Hud.Init(ctx)
	Popups.Init(ctx, popupLayer, annLayer)
	Hud.SetMode(if mode == "hud_train" then "train" else "base")
	Hud.Layout(W, H, s, A, portrait)
	Hud.Step(0.2)
	ctx.HudTop = function() return Hud.TopBottom() end
	if mode == "fx" then
		-- toasts stack (reward / info / error), unlock popup, cash gain pop + floater + coins
		local toastHolder = Instance.new("Frame")
		toastHolder.Name = "Toasts"
		toastHolder.BackgroundTransparency = 1
		toastHolder.AnchorPoint = Vector2.new(0.5, 0)
		toastHolder.Position = UDim2.new(0.5, 0, 0, Hud.TopBottom() + 48)
		toastHolder.Size = UDim2.fromOffset(math.min(480, W - 40), 150)
		toastHolder.ZIndex = 10
		toastHolder.Parent = root
		local ll = Instance.new("UIListLayout")
		ll.SortOrder = Enum.SortOrder.LayoutOrder
		ll.HorizontalAlignment = Enum.HorizontalAlignment.Center
		ll.Padding = UDim.new(0, 6)
		ll.Parent = toastHolder
		if Popups.Toast then
			Popups.Toast(toastHolder, "Quest complete! +$1.2M", Theme.OkGreen, W)
			Popups.Toast(toastHolder, "Blizzard starts in 1:00", nil, W)
			Popups.Toast(toastHolder, "Not enough cash!", Theme.FailRed, W)
		end
		Popups.ShowUnlock("gun", 7)
		Popups.Step(false)
		if Hud.CashGain then
			Hud.PreviewT = 0.55
			SNAP.cash += 2.5e12
			Hud.CashGain(2.5e12, Vector2.new(W * 0.5, H * 0.5))
		end
	end
	if mode == "hud_new" then
		Popups.CaughtBanner({ pet = pet(sp(1, 2), 2, 3), odds = 1250 }, 4)
	end
else
	local Panels = {
		Guns = { title = "Gun Shop", header = "green", size = "guns", mod = "PanelShop", fn = "Guns" },
		Guns2 = { title = "Gun Shop", header = "green", size = "guns", mod = "PanelShop", fn = "Guns" },
		Animals = { title = "My Monsters", header = "cyan", size = "side", mod = "PanelAnimals", fn = "Animals", side = true },
		Backpack = { title = "Backpack", header = "orange", icon = "backpack", size = "big", mod = "PanelBackpack", fn = "Backpack" },
		Sell = { title = "Sell", header = "red", size = "mid", mod = "PanelAnimals", fn = "Sell" },
		Pet = { title = "Your Monster", header = "cyan", size = "pet", mod = "PanelAnimals", fn = "Pet", arg = 1 },
		Index = { title = "Monster Index", header = "blue", size = "big", mod = "PanelIndex", fn = "Index" },
		Quests = { title = "Daily Quests", header = "orange", size = "mid", mod = "PanelQuests", fn = "Quests" },
		Lucky = { title = "Lucky Snipe", header = "purple", size = "lucky", mod = "PanelQuests", fn = "Lucky" },
		Help = { title = "How to Play", header = "blue", size = "help", mod = "PanelQuests", fn = "Help" },
	}
	local panelLayer = layer("Panels", 5)
	if mode == "card" then
		local Card = require(UI:FindFirstChild("Card"))
		ctx.HasStage = function() return true end
		Card.Show(layer("Roll", 6), { pet = pet(sp(6, 5), 4, 3), odds = 48200 }, ctx)
	else
		local def = Panels[mode]
		-- Panels.luau panelSize()
		local w, h
		if def.size == "side" then
			local top = math.max(40, ctx.topInset)
			w, h = math.min(W - 20, 330), math.max(300, math.min(H - top - 24, 560))
		elseif def.size == "pet" then
			w, h = math.min(W - 30, 380), math.min(H - 40, 440)
		elseif def.size == "lucky" then
			w, h = math.min(W - 30, 580), math.min(H - 40, 380)
		elseif def.size == "help" then
			w, h = math.min(W - 30, 640), math.min(H - 40, 540)
		elseif def.size == "guns" then
			w = math.min(W - 24, 840)
			h = math.max(300, if portrait then math.min(H - 220, 460) else math.min(H - 40, 430))
		elseif def.size == "mid" then
			w = math.min(W - 24, 700)
			h = math.max(300, if portrait then math.min(H - 220, 900) else math.min(H - 30, 520))
		else
			w = math.min(W - 24, 860)
			h = math.max(300, if portrait then math.min(H - 220, 900) else math.min(H - 30, 540))
		end
		local sideY = 0
		if def.side then
			local top = math.max(40, ctx.topInset)
			sideY = math.floor(top / 2) - 4
			if h + top + 12 > H then sideY = math.floor((H - h) / 2) end
		end
		local HEADER_H = Kit.HEADER_H
		local c: any = { name = mode, arg = ARG or def.arg, w = w, h = h, cw = w - 24, ch = h - (HEADER_H + 18), live = {}, firstBuild = true, alive = true }
		c.win = Kit.Window(panelLayer, { title = def.title, header = def.header, w = w, h = h, side = def.side, sideY = sideY, onClose = function() end,
			icon = def.icon })
		local mod = require(UI:FindFirstChild(def.mod))
		local res = mod[def.fn](c.win.Content, snap, c, api)
		if mode == "Index" then res = c.win.Content:FindFirstChild("Scroll") end
		if typeof(res) == "Instance" then SCROLL_ID = rawget(res, "_id") or 0 end
	end
end
for _, f in ipairs(DEFERRED) do pcall(f) end
do -- v15: build the 3D egg pictures (UI/Shop3D)
	screen.Enabled = true
	local S3 = require(UI:FindFirstChild("Shop3D"))
	for _ = 1, 20 do S3._Step(1 / 60) end
end
do -- v19: fill in the monster pictures (they normally come a few per frame)
	local TH = require(UI:FindFirstChild("Thumbs"))
	if TH._Step then for _ = 1, 400 do TH._Step() end end
	local n, st, sh = 0, 0, 0
	for _, d in ipairs(screen:GetDescendants()) do
		if d:IsA("GuiObject") or d:IsA("UIComponent") then n += 1 end
		if d.ClassName == "UIStroke" then st += 1 elseif d.ClassName == "UIShadow" then sh += 1 end
	end
	print("#SIG gui instances " .. n .. " strokes " .. st .. " shadows " .. sh)
end
gui_dump(screen, '{"scroll":' .. SCROLL_ID .. ',"vw":' .. SCENE.vw .. ',"vh":' .. SCENE.vh .. "}")
