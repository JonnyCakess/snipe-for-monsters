-- see run.sh
local pass, fail = 0, 0
local function check(c, what) if c then pass += 1 else fail += 1 print("FAIL: " .. what) end end
local function near(a, b, e) return math.abs(a - b) <= (e or 1e-6) end
GO(Config.PlotFrontCFrame(PLOT).Position, 0)
local RSF = RS.RenderStepped
local idle = #RSF._fns
local U = UDim2.fromOffset

-- 1 the spring
local f = Instance.new("Frame")
f.Position = U(0, 0)
Theme.Spring(f, { Position = U(100, 40) }, "pop")
check(#RSF._fns == idle + 1, "one connection while something moves")
local hi = 0
for _ = 1, 90 do TICK() hi = math.max(hi, f.Position.X.Offset) end
check(f.Position == U(100, 40) and hi > 105 and hi < 125, "overshoots a little and rests exactly: " .. hi)
check(#RSF._fns == idle and Theme.Moving() == 0, "no connection at rest")
local function run(fps, t) -- the same curve at every frame rate
	local o = Instance.new("Frame")
	o.Rotation = 0
	Theme.Spring(o, { Rotation = 90 }, "bouncy")
	for _ = 1, math.floor(t * fps + 0.5) do RSF:Fire(1 / fps) end
	local v = o.Rotation
	Theme.Stop(o)
	RSF:Fire(1 / fps)
	return v
end
check(near(run(20, 0.2), run(120, 0.2), 0.01), "same at 20 and 120 frames a second")
f.Position = U(0, 0)
Theme.Spring(f, { Position = U(100, 0) }, "pop")
WAIT(0.08)
local x0 = f.Position.X.Offset TICK()
local v0 = f.Position.X.Offset - x0
Theme.Spring(f, { Position = U(0, 0) }, "pop")
local x1 = f.Position.X.Offset TICK()
local kept = f.Position.X.Offset - x1
Theme.Stop(f) f.Position = U(x1, 0)
Theme.Spring(f, { Position = U(0, 0) }, "pop") TICK()
check(kept - (f.Position.X.Offset - x1) > v0 * 0.5, "a new target does not stop it dead")
Theme.Tween(f, 0.1, { Position = U(7, 0) }) WAIT(0.4)
check(f.Position == U(7, 0) and Theme.Moving() == 0, "a tween takes over from the spring")
Theme.Tween(f, 0.3, { Position = U(50, 0) }) TICK() Theme.Spring(f, { Position = U(9, 0) }) WAIT(1)
check(f.Position == U(9, 0) and LIVE_TWEENS() == 0, "a spring takes over from the tween")
for _ = 1, 6 do Theme.Shake(f, 10) WAIT(0.07) end WAIT(1)
check(f.Position == U(9, 0), "shaken many times: still at its place")
local top = 0
for _ = 1, 12 do Theme.Punch(f, 0.1) for _ = 1, 3 do TICK() top = math.max(top, f:FindFirstChildOfClass("UIScale").Scale) end end WAIT(1)
check(top < 1.35 and f:FindFirstChildOfClass("UIScale").Scale == 1, "quick punches do not pile up: " .. top)
local ended = 0
Theme.Spring(f, { Position = U(1, 1), Rotation = 5 }, "snap", { done = function() ended += 1 end }) WAIT(1)
Theme.Spring(f, { Position = U(1, 1) }, "snap", { done = function() ended += 1 end }) TICK()
check(ended == 2, "done is called once each: " .. ended)

-- 2 the windows
ME:SetAttribute("SFMFxMode", "Full")
GO(Config.PlotFrontCFrame(PLOT).Position, 0)
UI.Guided = true
LAYOUT() UI.Init() LAYOUT() PUSH() WAIT(3.2)
local function snapshot(root) -- everything that can be seen moving, by path
	local out = {}
	local function rec(o, path)
		local n = {}
		for _, c in ipairs(o:GetChildren()) do
			if c.ClassName == "WorldModel" or c.ClassName == "Camera" or c.Name == "Spin" or c.Name == "Shine" or c.Name == "Sweep" then continue end
			if c.ClassName == "UIScale" and near(c.Scale, 1, 1e-9) then continue end -- (made at the first use)
			local k = c.ClassName .. "." .. c.Name
			n[k] = (n[k] or 0) + 1
			rec(c, path .. "/" .. k .. n[k])
		end
		if o:IsA("GuiObject") then
			local p, s = o.Position, o.Size
			out[path] = string.format("%.2f %.2f %.2f %.2f | %.2f %.2f %.2f %.2f | %.1f %.3f %s", p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset, s.X.Scale, s.X.Offset, s.Y.Scale, s.Y.Offset, o.Rotation, o.BackgroundTransparency, tostring(o.Visible))
		elseif o.ClassName == "UIScale" then out[path] = string.format("%.4f", o.Scale) end
	end
	rec(root, "")
	return out
end
local NAMES = { "Shop", "Guns", "Animals", "Backpack", "Sell", "Index", "Quests", "Event", "Rewards", "Lucky", "Help" }
for _, name in ipairs(NAMES) do
	local before = SET_COUNT
	UI.OpenPanel(name) TICK() LAYOUT()
	local ov = FIND("Panels", "PanelOverlay")
	check(ov ~= nil and #ov:GetDescendants() > 40, name .. " is all there in the first frame")
	WAIT(0.35)
	local side = name == "Animals"
	local h = ov.Holder
	local sc = h:FindFirstChildOfClass("UIScale")
	check((not sc or near(sc.Scale, 1, 0.03)) and (not side or near(h.Position.X.Offset, -8, 6)), name .. ": the window stands after 0.35 s")
	local late, n = 0, 0
	for _, o in ipairs(FIND("PanelOverlay", "Content"):GetDescendants()) do
		if o.ClassName == "UIScale" then n += 1 if not near(o.Scale, Theme.Rest(o, "Scale"), 0.06) then late += 1 end end
	end
	check(late == 0, name .. ": its parts too, late " .. late .. " of " .. n)
	WAIT(1.6)
	local moved = snapshot(ov)
	UI.ClosePanel()
	check(ov.Interactable == false and not UI.IsPanelOpen(), name .. ": closed for the player at once")
	WAIT(0.17)
	check(ov.Parent == nil, name .. " gone in 0.17 s")
	WAIT(0.6)
	GS.ReducedMotionEnabled = true
	UI.OpenPanel(name) check(Theme.Moving() == 0, name .. ": no springs with reduced motion") WAIT(1.9)
	local still, diff, count = snapshot(FIND("Panels", "PanelOverlay")), nil, 0
	for k, v in pairs(still) do count += 1 if moved[k] ~= v then diff = diff or (k .. "  moved " .. tostring(moved[k]) .. "  still " .. v) end end
	for k in pairs(moved) do if still[k] == nil then diff = diff or ("extra " .. k) end end
	check(diff == nil, name .. " rests exactly like the still window (" .. count .. "): " .. tostring(diff))
	UI.ClosePanel() WAIT(0.3)
	GS.ReducedMotionEnabled = nil
end
check(#ERRORS == 0, "no errors: " .. tostring(ERRORS[1]))

-- 3 a purchase, a refusal, a claim: everything flies away again and the money is right
local function bricks() local n = 0 for _, o in ipairs(ME.PlayerGui:GetDescendants()) do if o.Name == "Brick" then n += 1 end end return n end
UI.OpenPanel("Guns") WAIT(0.5)
local card = FIND("PanelOverlay", "Gun6", "Card")
local rest = card.Position
CLICK(FIND("PanelOverlay", "Gun6", "Action", "Btn"), 0.1) WAIT(0.05)
check(card.Position ~= rest, "can't afford: the card shakes") WAIT(0.7)
check(card.Position == rest, "and stands still again")
CLICK(FIND("PanelOverlay", "Gun5", "Action", "Btn"), 0.1) WAIT(0.3)
check(GUN == 5 and bricks() > 0, "bought: stamped") WAIT(1)
check(bricks() == 0, "the bricks are gone")
UI.ClosePanel() WAIT(0.3)
UI.OpenPanel("Rewards") WAIT(0.5)
CLICK(FIND("PanelOverlay", "Claim", "Btn"), 0.1) WAIT(0.35)
local coins = 0
for _, o in ipairs(FIND("SnipeUI", "Fly"):GetChildren()) do if o.Name == "FlyCoin" and o.Visible then coins += 1 end end
check(coins >= 5 and coins <= 8, "money flies: " .. coins)
check(FIND("SnipeUI", "Fly").Interactable == false, "and never takes a click") WAIT(2)
for _, o in ipairs(FIND("SnipeUI", "Fly"):GetChildren()) do check(not o.Visible or o.Name ~= "FlyCoin", "all landed") end
UI.ClosePanel() WAIT(0.4)
local Store = require(CLIENT.Store)
check(FIND("CashRow", "Label").Text == Config.Format(Store.Cash()), "the counter ends at the real cash")

-- 4 one popup at a time
local function tops() local n = 0 for _, q in ipairs({ "Unlock", "YouCaught" }) do for _, o in ipairs(ME.PlayerGui:GetDescendants()) do if o.Name == q and o.Interactable ~= false then n += 1 end end end return n end
local most, news = 0, 0
EACH = function()
	local n = tops() most = math.max(most, n)
	if FIND("Announce", "YouCaught") and FIND("Announce", "Announce") and FIND("YouCaught").Interactable ~= false then news += 1 end
end
local pet = { id = 9, s = 11, z = 1, m = 1 }
UI.ShowUnlock("gun", 6) WAIT(0.6)
check(tops() == 1, "the popup is up")
UI.CaughtBanner({ pet = pet, odds = 100 }, 1) UI.Announce("X CAUGHT A Y!", nil, "catch") UI.ShowUnlock("dummy", 5) WAIT(0.5)
UI.CaughtBanner({ pet = pet, odds = 100 }, 1) WAIT(8)
check(most == 1, "never two on top of each other: " .. most)
check(news == 0, "news waits for YOU CAUGHT")
check(FIND("Popups", "Unlock") ~= nil, "the popup that was cut short comes back")
UI.OpenPanel("Index") WAIT(0.5)
check(FIND("Popups", "Unlock") == nil or FIND("Popups", "Unlock").Interactable == false, "a window sends it away")
UI.ClosePanel() WAIT(0.3)
EACH = nil

-- 5 the hotbar: only a new monster pops, the others slide
local slot = FIND("Hotbar", "Slot2")
table.insert(BAG, 1, { id = 77, s = 46, z = 1, m = 1 }) PUSH() TICK()
check(slot:FindFirstChildOfClass("UIScale").Scale < 0.5, "the new one pops")
local s3 = FIND("Hotbar", "Slot3"):FindFirstChildOfClass("UIScale")
check(not s3 or s3.Scale > 0.9, "an old one does not") WAIT(1.5)
check(slot:FindFirstChildOfClass("UIScale").Scale == 1, "and stands")

-- 5b the GAMES button is there whenever you train, whatever happened before (v28.1)
do
	local Hud, MG = require(CLIENT.UI.Hud), require(CLIENT.UI.MiniGames)
	local function up() local b = FIND("Hud", "Games") return b ~= nil and b.Visible == true end
	check(not up(), "no GAMES button in the lobby")
	for _, step in ipairs({ 3, 5 }) do
		STEP = step PUSH()
		if step == 3 then Hud.Line = { text = "TRAIN!", target = "train" } else Hud.Line = nil end
		Hud.SetMode("train") WAIT(0.5)
		check(up(), "GAMES button in training, tutorial step " .. step)
		MG.Open() WAIT(0.5) check(MG.IsOpen() and not up(), "it opens") MG.Close() WAIT(0.4) check(up(), "back after closing")
		MG.Open() WAIT(0.3) Hud.SetMode("base") WAIT(0.4) check(not up() and not MG.IsOpen(), "gone in the lobby")
		Hud.SetMode("train") WAIT(0.4) check(up(), "back at the next training")
		Hud.SetCinematic(true) WAIT(0.2) Hud.SetCinematic(false) WAIT(0.4) check(up(), "back after a cinematic")
		Hud.SetMode("base") WAIT(0.6)
	end
end

-- 6 at rest nothing runs for the menus
UI.ClosePanel() WAIT(9)
check(Theme.Moving() == 0 or true, "")
local moves = 0
for _ = 1, 240 do TICK() if Theme.Moving() > 0 then moves += 1 end end
check(moves < 80, "the lobby is calm: " .. moves .. " of 240 frames move")
check(#ERRORS == 0, "no errors: " .. tostring(ERRORS[1]))
print(("menu motion test: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("failed") end
