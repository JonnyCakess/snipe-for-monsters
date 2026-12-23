-- Scene: the Robux shop window exactly as Panels.luau builds it (Kit.Window + PanelRobux.Shop).
-- SCENE = { vw, vh, snap = "rich" | "empty" } is injected by gui_render.py.
local UI = CLIENT_UI
local Kit = require(UI:FindFirstChild("PanelKit"))
local PanelRobux = require(UI:FindFirstChild("PanelRobux"))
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

-- Panels.luau panelSize("shop")
local w = math.min(W - 24, 740)
local h = if portrait then math.min(H - 200, 900) else math.min(H - 30, 540)
h = math.max(300, h)

-- snapshot
local snap: any
local function pet(s0, z, m, x) return { id = s0 * 100 + z, s = s0, z = z, m = m, x = x } end
if SCENE.snap == "empty" then
	snap = { paidRandom = true, diceSet = { 1 }, range = 0, unlocked = 1, cash = 0, income = 0, productAmounts = {}, diceUp = {}, passes = {}, luckyCharges = 0,
		eggs = {}, codes = {}, pen = { false, false, false }, bag = {} }
else
	-- mid-game player (biome 6 unlocked), the amounts from the user's screenshot
	local b = 6
	local function sp(slot) return (b - 1) * Config.SpeciesPerBiome + slot end
	snap = { paidRandom = true, diceSet = { 5, 5, 5, 5, 5, 5, 5, 5 },
		range = Config.Biomes[b].range + 1, unlocked = b, cash = 1e18, income = 1e15,
		productAmounts = { Money1 = 453e18, Money2 = 1.13e21, Money3 = 4.53e21, Money4 = 13e21, Range1 = 244e9, Range2 = 489e9, Range3 = 977e9,
			Lucky1 = 1, Lucky3 = 3, Lucky10 = 10 },
		diceUp = { [2] = 3, [3] = 0, [4] = 1, [5] = 8 },
		passes = { x2Cash = true },
		luckyCharges = 2,
		eggs = { Scaled = 2, Rainbow = 1 }, eggSlots = { "Scaled", false, false },
		codes = { RELEASE = true },
		pen = { pet(sp(2), 3, 1), false, pet(sp(4), 2, 3), pet(sp(1), 1, 1, 2.5), false },
		bag = { pet(sp(3), 2, 1), pet(sp(5), 1, 2) },
	}
end
SNAP = snap

local api = {}
function api.Action() end
function api.Toast(t) print("#TOAST " .. tostring(t)) end
function api.ShowRoll() end
function api.OpenEggs() return true end
function api.Live(fn) end
function api.SetCodeBox() end
function api.Refresh() end
function api.Close() end
function api.Open() end

local HEADER_H = Kit.HEADER_H
local c: any = { name = "Shop", w = w, h = h, cw = w - 24, ch = h - (HEADER_H + 18), live = {}, firstBuild = true, alive = true }
c.win = Kit.Window(panelLayer, { title = "Shop", header = "purple", w = w, h = h, onClose = function() end,
	gift = function() PanelRobux.Gift(api) end })
local scroll = PanelRobux.Shop(c.win.Content, snap, c, api)
for _, f in ipairs(DEFERRED) do pcall(f) end
-- a second rebuild exercises the refresh path (Panels.Refresh destroys Content children and rebuilds)
if SCENE.rebuild then
	for _, ch in ipairs(c.win.Content:GetChildren()) do ch:Destroy() end
	c.firstBuild = false
	scroll = PanelRobux.Shop(c.win.Content, snap, c, api)
end
-- v15: let the 3D items build and move for a few frames (no layout here, so everything counts as on screen)
do
	local S3 = require(UI:FindFirstChild("Shop3D"))
	for _, v in ipairs(screen:GetDescendants()) do
		if v.ClassName == "ViewportFrame" then
			local function off(d, full, parent)
				return d.Offset + d.Scale * parent
			end
			local px, py = 0, 0
			if v.Parent then
				local ps = v.Parent.Size
				px, py = ps.X.Offset, ps.Y.Offset
			end
			rawset(v, "_abs", { AbsoluteSize = Vector2.new(math.max(1, off(v.Size.X, true, px)), math.max(1, off(v.Size.Y, true, py))) })
		end
	end
	rawset(scroll, "_abs", { AbsoluteSize = Vector2.new(9999, 9999) })
	screen.Enabled = true
	local t = os.clock()
	for _ = 1, SCENE.frames or 45 do S3._Step(1 / 60) end
	if REAL_THUMBS then -- v19: fill the monster thumbnails too
		for _ = 1, 12 do game:GetService("RunService").RenderStepped:Fire(1 / 60) end
	end
	print(("#SIG 3D items %s, %.0f ms for all builds"):format(tostring(S3._Stats().items), (os.clock() - t) * 1000))
end
SCROLL_ID = scroll and rawget(scroll, "_id") or 0
print("#SIG " .. PanelRobux.ShopSig(snap))
gui_dump(screen, '{"scroll":' .. SCROLL_ID .. ',"vw":' .. SCENE.vw .. ',"vh":' .. SCENE.vh .. "}")
