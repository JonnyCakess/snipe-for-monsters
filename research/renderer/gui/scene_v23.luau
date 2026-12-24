-- Scene v23 / v24: snap = index (weekly bosses row) | sell (SELL ALL question) | rewards | rewardsdone | like
-- SCENE = { vw, vh, snap = "rich" | "empty" } is injected by gui_render.py.
local UI = CLIENT_UI
local Kit = require(UI:FindFirstChild("PanelKit"))
local Config = require(SHARED_FOLDER:FindFirstChild("Config"))

CAMERA.ViewportSize = Vector2.new(SCENE.vw, SCENE.vh)

-- init.luau layout(): root scale + logical size
local A = Vector2.new(SCENE.vw, SCENE.vh)
local portrait = A.Y > A.X
local s = if portrait then math.min(A.X / 620, A.Y / 1000) else math.min(A.X / 1000, A.Y / 560)
s = math.clamp(s, 0.6, 1.25)
local W, H = A.X / s, A.Y / s

local screen = Instance.new("ScreenGui")
screen.Name = "SnipeUI"
local root = Instance.new("Frame")
root.Name = "Root"
root.BackgroundTransparency = 1
root.Size = UDim2.fromOffset(W, H)
root.Parent = screen
local rs = Instance.new("UIScale")
rs.Scale = s
rs.Parent = root
local panelLayer = Instance.new("Frame")
panelLayer.Name = "Panels"
panelLayer.BackgroundTransparency = 1
panelLayer.Size = UDim2.fromScale(1, 1)
panelLayer.ZIndex = 5
panelLayer.Parent = root

if string.sub(SCENE.snap, 1, 7) == "rewards" or SCENE.snap == "like" or SCENE.snap == "winter" then
	SNAP = { streak = { day = if SCENE.snap == "rewards" then 4 else 7, ready = SCENE.snap == "rewards" }, group = { id = 1, done = SCENE.snap == "rewardsdone" }, questsReset = os.time() + 5 * 3600 + 700 }
	if SCENE.snap == "rewardsnog" then SNAP.group = nil SNAP.streak = { day = 1, ready = false } end
	local api = setmetatable({}, { __index = function() return function() end end })
	if SCENE.snap == "like" then
		require(UI:FindFirstChild("LikeCard")).Show({ topInset = 64 / s }, panelLayer)
	elseif SCENE.snap == "winter" then
		SNAP.idx = {} for _, x in ipairs({ 145, 146, 148 }) do SNAP.idx[Config.IdxKey(x)] = 1 end
		SNAP.ev = { candy = 512, buys = { tag = 1, gift = 2, egg = 0 }, boss = false }
		local w, h = math.min(W - 24, 700), math.max(300, if portrait then math.min(H - 220, 900) else math.min(H - 30, 520))
		local c: any = { name = "Event", w = w, h = h, cw = w - 24, ch = h - (Kit.HEADER_H + 18), live = {}, firstBuild = true, alive = true }
		c.win = Kit.Window(panelLayer, { title = Config.Event.name, header = "cyan", icon = "gift", w = w, h = h, onClose = function() end })
		require(UI:FindFirstChild("PanelEvent")).Event(c.win.Content, SNAP, c, api)
	else
		local w, h = math.min(W - 24, 700), math.max(300, if portrait then math.min(H - 220, 900) else math.min(H - 30, 520))
		local c: any = { name = "Rewards", w = w, h = h, cw = w - 24, ch = h - (Kit.HEADER_H + 18), live = {}, firstBuild = true, alive = true }
		c.win = Kit.Window(panelLayer, { title = "Rewards", header = "gold", icon = "gift", w = w, h = h, onClose = function() end })
		require(UI:FindFirstChild("PanelRewards")).Rewards(c.win.Content, SNAP, c, api)
	end
	screen.Enabled = true
for _, v in ipairs(screen:GetDescendants()) do if v.Name == "Item3D" then rawset(v, "_abs", { AbsoluteSize = Vector2.new(v.Size.X.Offset, v.Size.Y.Offset) }) end end
for _ = 1, 30 do game:GetService("RunService").RenderStepped:Fire(1 / 60) end
for _ = 1, 12 do game:GetService("RunService").RenderStepped:Fire(1 / 60) end
	gui_dump(screen, '{"scroll":0,"vw":' .. SCENE.vw .. ',"vh":' .. SCENE.vh .. "}")
	return
end
local Panel = require(UI:FindFirstChild(if SCENE.snap == "index" then "PanelIndex" else "PanelAnimals"))
local w = math.min(W - 24, if SCENE.snap == "index" then 860 else 700)
local h = math.max(300, if portrait then math.min(H - 220, 900) else math.min(H - 30, if SCENE.snap == "index" then 540 else 520))
local idx = {}
for i = 1, 40 do if i % 3 ~= 1 then idx[Config.IdxKey(i)] = 1 end end
local function pet(id, s0, z, m) return { id = id, s = s0, z = z, m = m } end
local tr = table.create(18, false)
tr[7], tr[2], tr[12] = true, true, true
SNAP = { range = Config.Biomes[6].range, unlocked = 6, cash = 1e6, income = 1000, idx = idx, trophies = tr, cap = 8, pen = {}, eggs = {}, eggSlots = {}, gun = 4, guns = { true, true, true, true },
	bag = { pet(1, 2, 1, 1), pet(2, 11, 2, 1), pet(3, 40, 4, 5), pet(4, 6, 1, 2), pet(5, 19, 3, 1), pet(6, 13, 1, 1) } }
local api = setmetatable({}, { __index = function() return function() end end })
local c: any = { name = "x", w = w, h = h, cw = w - 24, ch = h - (Kit.HEADER_H + 18), live = {}, firstBuild = true, alive = true, arg = if SCENE.snap == "index" then 1 else nil }
c.win = Kit.Window(panelLayer, { title = if SCENE.snap == "index" then "Index" else "Sell", w = w, h = h, onClose = function() end })
if SCENE.snap == "index" then Panel.Index(c.win.Content, SNAP, c, api) else
	local ask = Kit.Ask
	local captured
	local BB = require(UI:FindFirstChild("Gloss"))
	local make = BB.BubbleButton
	BB.BubbleButton = function(o) if o.Name == "SellAll" then captured = o.OnClick end return make(o) end
	Panel.Sell(c.win.Content, SNAP, c, api)
	captured()
end
for _ = 1, 12 do game:GetService("RunService").RenderStepped:Fire(1 / 60) end
gui_dump(screen, '{"scroll":0,"vw":' .. SCENE.vw .. ',"vh":' .. SCENE.vh .. "}")
