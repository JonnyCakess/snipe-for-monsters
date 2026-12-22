-- Contact sheet of every 3D shop item (UI/Shop3D), as mounted in the shop. SCENE.snap = "spin" shows them mid-spin.
CAMERA.ViewportSize = Vector2.new(SCENE.vw, SCENE.vh)
SNAP = {}
local S3 = require(CLIENT_UI:FindFirstChild("Shop3D"))
local screen = Instance.new("ScreenGui")
screen.Enabled = true
local KEYS = { "Money1", "Money2", "Money3", "Money4", "x2Cash", "Range1", "Range2", "Range3", "x2Range", "x2Luck", "Lucky1", "Lucky3", "Lucky10", "Gift", "RainbowMini",
	"DiceGold", "DiceRainbow", "DiceVoid", "DiceGlitch", "ScaledMini", "Scaled", "Rainbow" }
local COL = { Mo = "5cc850", Ra = "e25560", Lu = "3cc478", Di = "8a50e0", x2 = "3f8ee8", Sc = "2f9a76", Gi = "f08a12" }
local cols, x, y, row = 5, 0, 0, 0
local w = SCENE.vw / cols
local kicks = {}
for _, k in ipairs(KEYS) do
	local big = k == "Scaled" or k == "Rainbow"
	local cw, ch = if big then SCENE.vw / 2 else w, if big then w * 2 else w * 0.8
	if x + cw > SCENE.vw + 1 then x, y = 0, y + row end
	row = ch
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Color3.fromHex(if k == "Rainbow" then "7a68d8" else COL[string.sub(k, 1, 2)])
	f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(cw - 4, ch - 4)
	f.Parent = screen
	local h = S3.Mount({ Parent = f, Key = k, Still = string.find(k, "Mini") ~= nil })
	rawset(h.view, "_abs", { AbsoluteSize = Vector2.new(cw - 4, ch - 4) })
	table.insert(kicks, h)
	x += cw
end
for _ = 1, 40 do S3._Step(1 / 60) end
if SCENE.snap == "spin" then
	for _, h in ipairs(kicks) do h.Kick() end
	for _ = 1, 14 do S3._Step(1 / 60) end
end
for _, k in ipairs(KEYS) do
	local n = 0
	for _, p in ipairs(S3.Build(k):GetDescendants()) do if p:IsA("BasePart") then n += 1 end end
	print("#SIG " .. k .. " " .. n .. " parts / " .. S3.Budget(k))
end
gui_dump(screen, '{"scroll":0}')
