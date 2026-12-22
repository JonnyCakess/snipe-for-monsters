-- The guide line in the real Hud: when it shows, when it hides, the "!" on the Pets button, the step-done sound.
local UI = CLIENT_UI
local Theme = require(UI:FindFirstChild("Theme"))
local Hud = require(UI:FindFirstChild("Hud"))
CAMERA.ViewportSize = Vector2.new(1280, 720)
local pass, fail = 0, 0
local function check(c, what) if c then pass += 1 else fail += 1 print("FAIL: " .. what) end end
local uis = game:GetService("UserInputService")
function uis:IsKeyDown() return false end
local sounds = 0
Theme.Sound = function(n) if n == "tutorial" then sounds += 1 end end
local root = Instance.new("Frame")
local busy = false
local ctx: any = { root = root, full = Instance.new("Frame"), panelLayer = Instance.new("Frame"), s = 1, W = 1000, H = 560, topInset = 58, topFreeL = 170, topFreeR = 70,
	Fire = function() end, Action = function() end, Toast = function() end, OpenPanel = function() end, IsBusy = function() return busy end }
local snap: any = { range = 30, unlocked = 2, cash = 5, income = 1, dum = 1, gun = 2, luckyCharges = 0, lucky = 1, luckyN = 200, eggs = {}, eggSlots = {}, pen = {}, bag = {} }
SNAP = snap
Hud.Init(ctx)
Hud.SetMode("base")
Hud.Layout(1000, 560, 1, Vector2.new(1280, 720), false)
local function find(name) return root:FindFirstChild(name, true) end
local function set(o) snap.objective = o Hud.Step(0.2) end
set({ text = "OPEN THE FREE CHEST!", target = "chest", n = 4 })
local line, badge = find("Objective"), find("EggBadge")
check(line.Visible and line.Text == "OPEN THE FREE CHEST!", "line shows in the lobby")
check(sounds == 0 and not badge.Visible, "no sound for the first step, no badge")
busy = true Hud.Step(0.2)
check(not line.Visible, "hidden during a roll / egg hatch / open window")
busy = false Hud.Step(0.2)
check(line.Visible, "and back")
for _, m in ipairs({ "snipe", "train", "drop" }) do Hud.SetMode(m) Hud.Step(0.2) check(not line.Visible, "hidden in " .. m) end
Hud.SetMode("base")
Hud.SetCinematic(true) Hud.Step(0.2) check(not line.Visible, "hidden in the catch scene")
Hud.SetCinematic(false)
Hud.SetTopHidden(true, "x") check(not line.Visible, "hidden under a banner") Hud.SetTopHidden(false, "x")
set({ text = "PEN FULL! OPEN PETS, PRESS EQUIP BEST!", target = "pets", n = 5 })
check(sounds == 1, "step done: one sound")
check(badge.Visible and find("EggBadge"):FindFirstChild("N").Text == "!", "the Pets button gets a !")
set(nil)
check(sounds == 1 and not line.Visible and not badge.Visible, "all gone")
set({ text = "TALK TO THE MONSTER HUNTER!", target = "hunter", n = 5 })
check(sounds == 1, "an ignored step makes no done sound")
set({ text = "BUY THE BOOMBLOB!", target = "gunShop", n = 6 })
check(sounds == 2, "the next done step does")
print(("guide hud test: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("failed") end
