-- Scene: the ODDS window (PanelOdds). --snap <arg>[:rich|:new] = the panel argument.
local UI = CLIENT_UI
local Kit = require(UI:FindFirstChild("PanelKit"))
local PanelOdds = require(UI:FindFirstChild("PanelOdds"))
CAMERA.ViewportSize = Vector2.new(SCENE.vw, SCENE.vh)
local s = if SCENE.vh > SCENE.vw then math.min(SCENE.vw / 620, SCENE.vh / 1000) else math.min(SCENE.vw / 1000, SCENE.vh / 560)
s = math.clamp(s, 0.6, 1.25)
local W, H = SCENE.vw / s, SCENE.vh / s
local screen = Instance.new("ScreenGui")
local root = Instance.new("Frame")
root.BackgroundTransparency = 1
root.Size = UDim2.fromOffset(W, H)
root.Parent = screen
local rs = Instance.new("UIScale")
rs.Scale = s
rs.Parent = root
local arg, kind = string.match(SCENE.snap, "^(%w+):?(%w*)$")
local snap = if kind == "rich" then { unlocked = 13, range = 1e9, diceSet = { 2, 2, 2, 2, 2, 2, 1 }, passes = { x2Luck = true }, paidRandom = true }
	else { unlocked = 1, range = 0, diceSet = { 1 }, passes = {}, paidRandom = true }
SNAP = snap
local w, h = math.min(W - 24, 700), math.max(300, if SCENE.vh > SCENE.vw then math.min(H - 220, 900) else math.min(H - 30, 520))
local c: any = { name = "Odds", arg = arg, w = w, h = h, cw = w - 24, ch = h - (Kit.HEADER_H + 18), live = {}, firstBuild = true, alive = true }
c.win = Kit.Window(root, { title = "Odds", header = "purple", w = w, h = h, onClose = function() end })
local scroll = PanelOdds.Odds(c.win.Content, snap, c, { Open = function() end, Toast = function() end })
print("#SIG " .. PanelOdds.OddsSig(snap, c))
gui_dump(screen, '{"scroll":' .. (scroll and rawget(scroll, "_id") or 0) .. ',"vw":' .. SCENE.vw .. ',"vh":' .. SCENE.vh .. "}")
