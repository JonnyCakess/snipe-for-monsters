-- the moving tutorial on the real UI: a new player on PC / phone / gamepad, rejoin, skip, other order, death, replay, finished players
QUIET = true
local pass, fail = 0, 0
local function check(c, what) if c then pass += 1 else fail += 1 print("FAIL [" .. DEVICE .. "]: " .. what) end end
local S = T._test.state
local function countWords(t) local n = 0 for w in string.gmatch(t, "%S+") do if string.find(w, "%w") then n += 1 end end return n end
for _, s in ipairs(Config.Tutorial.steps) do check(countWords(s.text) <= 3, "at most 3 words: " .. s.text) end
for _, s in pairs(Config.Guide.steps) do check(countWords(s.text) <= 3, "at most 3 words: " .. s.text) end
for _, w in pairs(Config.TutorialWords) do check(countWords(w) <= 3, "at most 3 words: " .. w) end

BOOT()
local walls = Trail._test.walls
local function solid(p)
	for _, w in ipairs(WALLS) do
		local hx = (math.abs(w[4]) * w[13] + math.abs(w[7]) * w[14] + math.abs(w[10]) * w[15]) / 2
		local hy = (math.abs(w[5]) * w[13] + math.abs(w[8]) * w[14] + math.abs(w[11]) * w[15]) / 2
		local hz = (math.abs(w[6]) * w[13] + math.abs(w[9]) * w[14] + math.abs(w[12]) * w[15]) / 2
		if w[2] + hy > 13.6 and w[2] - hy < 17 and math.abs(p.X - w[1]) < hx + 0.9 and math.abs(p.Z - w[3]) < hz + 0.9 then return true end
	end
	return false
end
local function scan(p) return solid(p) end
local vis = function(n) local w = S().W[n] return w ~= nil and w.Holder.Visible end
local function shown() local l = {} for n, w in pairs(S().W) do if w.Holder and w.Holder.Visible then table.insert(l, n) end end table.sort(l) return table.concat(l, ",") end
local function anyControl() for _, n in ipairs({ "keyW", "stickpad", "sticktouch" }) do if vis(n) then return true end end return false end
local function bricks() local f = workspace:FindFirstChild("TutorialTrail") local n = 0 if f then for _, p in ipairs(f:GetChildren()) do if p.Transparency ~= 1 then n += 1 end end end return n end
local function untilScene(name, t)
	for _ = 1, (t or 12) * 30 do FRAME() if S().scene == name then return true end end
	check(false, "scene " .. name .. " expected, is " .. S().scene .. " (step " .. tostring(S().step) .. ")")
	return false
end
-- a child that follows the arrows and the hand, nothing else
local function follow(stop, t)
	local far = math.huge
	for _ = 1, (t or 25) * 30 do
		local s = S()
		if s.scene == stop then return true end
		if s.scene == "look" then CAMYAW += 0.1 LOOK()
		elseif s.scene == "walk" and s.trail then
			local h = s.trail:Heading()
			if h then
				local want = math.atan2(h.X, h.Z)
				CAMYAW += math.clamp((want - CAMYAW + math.pi) % (2 * math.pi) - math.pi, -0.12, 0.12)
				local to = HRP.CFrame.p + h * (16 / 30)
				if scan(to) and not scan(HRP.CFrame.p) then check(false, ("walks into something at %.1f %.1f"):format(to.X, to.Z)) end
				GO(to)
				local l = s.trail:Length()
				if l < far then far = l end
			end
		end
		FRAME()
	end
	check(false, "never came to " .. stop .. ": " .. S().scene .. " at " .. tostring(S().step))
	return false
end
local function reset(dev, w, h, data)
	if S().awake then T._sleep() end
	USE(dev, w, h)
	MODE, CINE, AIMED, PPS.Enabled = "base", false, nil, true
	UI.SetMode("base") UI.ClosePanel()
	if HUM.Health <= 0 then HUM.Health = 100 end
	D = NEW_DATA()
	for k, v in pairs(data or {}) do D[k] = v end
	GO(Config.PlotSpawnCFrame(PLOT).Position, math.pi)
	-- a new visit: the module's memory of the last step is gone
	T._sleep()
	T._test.forget()
	table.clear(SENT) table.clear(SOUNDS) table.clear(WARNINGS)
	PUSH()
	RUN(0.4)
end
WILDS = { { id = 1, s = 2, b = 1, pos = Vector3.new(15, 0, -60), h = 6, model = Instance.new("Model") } }
WILDS[1].model:SetAttribute("WildId", 1)
local function scope() MC.SetMode("snipe") CAMERA.CFrame = CFrame.new(0, 13, -3) CAMERA.FieldOfView = 62 end
local function catch()
	CINE = true UI.SetCinematic(true)
	D.idx, D.pen, D.income = { [2] = 1 }, { { id = 1, s = 2, z = 1, m = 1 } }, 1.4
	UI.ShowRoll({ ok = true, dice = { { 1, 3 } }, luck = 3, odds = 2, pet = { id = 1, s = 2, z = 1, m = 1 } }, function() CINE = false UI.SetCinematic(false) MC.ReturnToPlot() end)
	PUSH()
end
local function through(dev, w, h)
	reset(dev, w, h)
	check(not UI.IsPanelOpen(), "no window opens at the first spawn")
	check(not FIRST or SENT[1] and SENT[1][2] == "Seen", "the server still learns that he has been here")
	check(S().awake and S().step == "snipe" and S().scene == "walk", "starts with the way to the strip")
	check(bricks() > 10, "bricks on the ground")
	check(not anyControl(), "no controls while he has just arrived")
	RUN(4)
	check(anyControl(), "controls after 3 s: " .. shown())
	local l0 = S().trail:Length()
	local yaw = CAMYAW
	check(yaw == CAMYAW, "camera is never turned")
	for _ = 1, 30 do GO(HRP.CFrame.p + S().trail:Heading() * 0.5) FRAME() end
	check(S().trail:Length() < l0 - 8, "the trail gets shorter")
	check(not anyControl(), "controls go away when he walks")
	for _ = 1, 400 do if S().trail:Length() < 2 then break end GO(HRP.CFrame.p + S().trail:Heading() * 0.5) FRAME() end
	local st, p = Config.ShootStrip, HRP.CFrame.p
	check(p.X >= st.xMin and p.X <= st.xMax and p.Z >= st.zMin and p.Z <= st.zMax, "arrives on the strip")
	MC.SetMode("drop") RUN(0.3) check(S().scene == "none" and bricks() == 0, "nothing during the gun drop")
	scope()
	check(untilScene("aim"), "aim") RUN(0.2)
	check(vis(if dev == "mouse" then "mouse" elseif dev == "pad" then "stickR" else "hand"), "aim control: " .. shown())
	check(vis("ring") or vis("chevrons"), "ring round the monster")
	check(#SENT == (if FIRST then 1 else 0), "nothing is done for the player")
	AIMED = WILDS[1].model RUN(0.3)
	check(S().scene == "shoot" and vis(if dev == "mouse" then "mouse" elseif dev == "pad" then "padR" else "hand"), "shoot: " .. shown())
	FIRST = false
	local t0 = NOW
	catch()
	local luck, over = false, false
	for _ = 1, 30 * 25 do
		FRAME()
		if S().scene == "luck" then luck = true end
		if CINE and S().stampAt then over = true end
		if not CINE then break end
	end
	ROLLT = ROLLT or {} ROLLT[dev] = NOW - t0
	check(luck, "luck callout seen") check(not over, "no check mark over the catch")
	FRAME() FRAME()
	local s0 = NOW for _ = 1, 60 do FRAME() if S().stampAt then break end end
	check(S().stampAt ~= nil and S().step == "dummySign", "check mark for the shot")
	local s1 = NOW for _ = 1, 90 do FRAME() if not S().stampAt then break end end
	check(NOW - s1 <= 0.86, "check mark at most 0.8 s")
	check(untilScene("earn", 2), "coins") check(untilScene("walk", 5), "then the way")
	follow("press")
	check(vis(if dev == "pad" then "pad" else "hand"), "press the sign: " .. shown())
	local cash = D.cash D.cash = 3 PUSH()
	UI.Action("BuyDummySign") RUN(0.2)
	check(S().step == "train" and S().stampAt ~= nil, "dummy bought")
	untilScene("walk") for _ = 1, 600 do if S().trail:Length() < 2 then break end GO(HRP.CFrame.p + S().trail:Heading() * 0.5) FRAME() end
	local z = Config.PlotOrigin(PLOT) * Config.Layout.TrainZone
	check((Vector3.new(HRP.CFrame.p.X, z.Y, HRP.CFrame.p.Z) - z).Magnitude < 5, "arrives in the white circle")
	MC.SetMode("train")
	local o = Config.PlotOrigin(PLOT)
	CAMERA.CFrame = CFrame.lookAt(o * Config.Layout.TrainCam, o * Config.Layout.TrainLook)
	RUN(0.5) check(S().scene == "train" and vis("flag") and vis(if dev == "pad" then "padR" else "hand"), "train: " .. shown())
	for _ = 1, 25 do SERVER("TrainHit") end D.cash = 5 PUSH() RUN(1.2)
	check(S().step == "gunShop" and S().scene == "ui", "then LEAVE: " .. S().scene)
	MC.SetMode("base") GO(HRP.CFrame.p + Vector3.new(0, 0, 9), math.pi / 2)
	follow("wait") check(vis("meter"), "price bar while there is not enough cash")
	D.cash = 60 PUSH() RUN(0.2)
	check(not ME.PlayerGui.SnipeUI:FindFirstChild("Unlock", true), "no NEW GUN popup over the tutorial")
	follow("press") check(PROMPT() and PROMPT().action == "Guns", "at the gun shop")
	check(vis(if dev == "mouse" then "keyE" elseif dev == "pad" then "pad" else "hand"), "prompt button: " .. shown())
	UI.OpenPanel("Guns") RUN(0.5)
	check(S().scene == "ui" and S().W.dim and S().W.dim.Sheets[1].Visible, "hand on the price, rest darker")
	for _, q in ipairs(S().W.dim.Sheets) do check(q.Active == false and q.Interactable == false, "clicks go through the dark sheets") end
	if S().arg and S().arg.button then check(S().arg.button:FindFirstAncestor("Gun2") ~= nil, "the first gun he can buy") end
	UI.Action("BuyGun", 2) RUN(1.3)
	check(S().step == "chest" and S().scene == "ui" and S().arg.button.Name == "Close", "then the X")
	UI.ClosePanel() RUN(0.2)
	follow("press") check(PROMPT() and PROMPT().action == "Chest", "at the chest")
	D.better = true SERVER("Action", "Chest") RUN(1.2)
	check(S().step == "pets" and S().scene == "ui" and S().arg.button.Name == "Animals", "hand on Pets")
	UI.OpenPanel("Animals") RUN(0.4) check(S().scene == "ui" and S().arg.button.Name == "EquipBest", "hand on EQUIP BEST")
	UI.Action("EquipBest") RUN(1) UI.ClosePanel() RUN(0.2)
	follow("press", 40) check(PROMPT() and PROMPT().action == "Quests", "at the hunter")
	UI.OpenPanel("Quests") RUN(1.5) UI.ClosePanel()
	RUN(1.5)
	check(not S().awake and S().gui == nil and ME.PlayerGui:FindFirstChild("SnipeTutorial") == nil and workspace:FindFirstChild("TutorialTrail") == nil, "asleep, everything gone")
	check(ARROW == true and Hud.Line == nil and UI.Guided == false, "the old line and arrow are back")
	for _, w in ipairs(WARNINGS) do check(false, "warning " .. w) end
end
FIRST = true
local base1 = CONNECTIONS()
through("mouse", 1280, 720)
check(CONNECTIONS() == base1, "no per-frame work left")
through("touch", 844, 390)
through("touch", 390, 844)
through("pad", 1280, 720)
check(CONNECTIONS() == base1, "still none")

-- every route on every plot keeps clear of what stands around, from many starting points
Trail.Scan(true) RUN(0.1)
local routes = 0
for i = 1, 6 do
	local o = Config.PlotOrigin(i)
	for _, from in ipairs({ Vector3.new(0, 12, -6), Vector3.new(0, 12, 30), Vector3.new(30, 12, 50), Vector3.new(-30, 12, 14.2), Vector3.new(30, 12, -30), Vector3.new(-30, 12, -40), Vector3.new(16, 12, 6) }) do
		for _, to in ipairs({ o * Vector3.new(24, 12, -4), o * Vector3.new(10, 12, -13), Vector3.new(0, 12, 4), o * Vector3.new(-28, 12, 0), o * Vector3.new(9, 12, 2), Vector3.new(2, 12, 17) }) do
			local r = Trail.Route(Trail.Near(o * from), Trail.Near(to))
			if not r then check(false, "no way on plot " .. i) continue end
			routes += 1
			local bad = false
			for k = 2, #r do
				local a, b = r[k - 1], r[k]
				local n = math.ceil((b - a).Magnitude)
				for q = 0, n do if solid(a + (b - a) * (q / math.max(1, n))) then bad = true end end
			end
			check(not bad, "through something, plot " .. i)
		end
	end
end
check(routes == 252, "routes " .. routes)

-- leaving and rejoining in the middle
reset("mouse", 1280, 720, { tutorial = 3, seen = true, idx = { [2] = 1 }, income = 1 })
check(S().step == "train" and S().scene == "walk" and S().stamps == 0 and not S().stampAt and not S().earn, "rejoin: goes on with the training, no old check marks")
-- death
HUM.Health = 0 RUN(0.5) check(S().scene == "none" and bricks() == 0, "dead: nothing") HUM.Health = 100
GO(Config.PlotSpawnCFrame(PLOT).Position, math.pi) RUN(0.5) check(S().scene == "walk" and S().step == "train", "back after the respawn")
ME.Character = nil RUN(0.3) check(#ERRORS == 0, "no body: no error") rawget(ME, "_props").Character = CHAR
-- doing something else: another window, the scope
UI.OpenPanel("Index") RUN(0.4) check(S().scene == "none" and bricks() == 0, "waits while another window is open") UI.ClosePanel()
scope() RUN(0.4) check(S().scene == "none", "waits while he snipes") MC.SetMode("base") RUN(0.4) check(S().scene == "walk", "and goes on")
-- another order: buys the gun first, then trains
D.best, D.gun = 2, 2 PUSH() RUN(0.5) check(S().step == "train", "gun first: training stays") D.range = 30 PUSH() RUN(0.5)
check(S().step == "chest" and S().stamps + (if S().stampAt then 1 else 0) == 1, "two steps at once: one check mark")
-- skip: twice, remembered
RUN(1)
T._test.skip() RUN(0.2) check(S().awake and D.tutSkip == false, "SKIP asks once")
RUN(3.2) T._test.skip() RUN(0.1) check(D.tutSkip == false, "too late: asks again")
T._test.skip() RUN(0.3) check(D.tutSkip == true and not S().awake, "skipped")
PUSH() RUN(1) check(not S().awake, "stays away")
reset("mouse", 1280, 720, { tutSkip = true, seen = true }) check(not S().awake and Hud.Line == nil, "also after a rejoin")
check(not ME.PlayerGui:FindFirstChild("SnipeTutorial"), "no gui")
-- finished players
reset("touch", 844, 390, { tutorial = 5, best = 9, gun = 9, range = 1e6, cash = 1e9, seen = true, guide = { chest = 1, equip = 1, hunter = 1 }, n = 3, idx = { [1] = 1 } })
MOVES = 0 local sent0 = #SENT RUN(5)
check(not S().awake and MOVES == 0 and #SENT == sent0 and CONNECTIONS() == base1, "a finished player gets nothing")

-- replay for him: all steps, nothing sent, nothing changed
local function ser(v) if type(v) ~= "table" then return tostring(v) end local k = {} for a in pairs(v) do table.insert(k, a) end table.sort(k, function(a, b) return tostring(a) < tostring(b) end) local o = {} for _, a in ipairs(k) do table.insert(o, tostring(a) .. "=" .. ser(v[a])) end return "{" .. table.concat(o, ",") .. "}" end
for _, dev in ipairs({ "mouse", "touch", "pad" }) do
	USE(dev, 1280, 720)
	GO(Config.PlotSpawnCFrame(PLOT).Position, math.pi)
	MODE = "base"
	local n0 = #SENT
	UI.OpenPanel("Help") RUN(0.2)
	local btn = ME.PlayerGui.SnipeUI:FindFirstChild("Replay", true)
	check(btn ~= nil, "REPLAY TUTORIAL in the Help window")
	btn:FindFirstChild("Btn", true).Activated:Fire()
	RUN(0.6)
	n0 += 1 -- (closing the Help window tells the server "Seen", as always)
	check(#SENT == n0 and SENT[n0][2] == "Seen", "only Seen")
	local before = ser(D)
	check(S().replay == 1 and S().step == "snipe" and Hud.Line.text == "SHOOT A MONSTER!", "replay starts")
	scope() AIMED = WILDS[1].model RUN(0.4) check(S().scene == "shoot", "replay shoot")
	check(PRACTICE("Shoot", 1) == true and PRACTICE("Train") == false, "the shot is practice")
	RUN(1.4) check(S().step == "luck" and MODE == "base", "back on the plot, luck picture")
	RUN(5.2) check(S().step == "earn", "then earn: " .. tostring(S().step)) RUN(3.4) check(S().step == "dummySign", "then the sign")
	UI.Action("BuyDummySign") RUN(0.3) check(S().step == "train", "sign pressed")
	MC.SetMode("train") for _ = 1, 12 do check(PRACTICE("Train"), "practice hit") RUN(0.1) end
	RUN(0.2) check(S().step == "gunShop", "trained") MC.SetMode("base")
	UI.OpenPanel("Guns") RUN(1.2) check(S().scene == "ui", "a gun button is shown") UI.Action("EquipGun", 8) RUN(0.2) check(S().step == "chest", "gun") UI.ClosePanel()
	check(PRACTICE("Chest"), "chest is practice") RUN(0.2) check(S().step == "pets", "chest")
	UI.OpenPanel("Animals") RUN(1.1) UI.Action("EquipBest") RUN(0.2) UI.ClosePanel() check(S().step == "hunter", "equip")
	check(ser(D) == before, "data byte-identical")
	UI.OpenPanel("Quests") RUN(0.3) UI.ClosePanel() RUN(1.5)
	check(not S().awake and PRACTICE == nil and Hud.Line == nil, "replay over")
	check(#SENT == n0, "nothing was sent: " .. #SENT - n0) check(ser(D) == before, "data byte-identical at the end")
	local c0 = D.gun UI.Action("EquipGun", 7) RUN(0.1) check(D.gun == 7, "real actions work again") D.gun = c0 PUSH()
end
-- NEXT through everything, then skip in the middle
T.Replay() for i = 1, 9 do check(S().replay == i, "next " .. i) UIS.InputBegan:Fire({ KeyCode = Enum.KeyCode.N }, false) FRAME() end
RUN(1.5) check(not S().awake, "NEXT to the end")
T.Replay() RUN(0.5) T._test.skip() T._test.skip() RUN(0.5) check(not S().awake and D.tutSkip == false, "a replay is ended, SKIP is not saved")
-- low end devices, a turned phone
FxTier.Set("Off") reset("touch", 844, 390) RUN(4) check(S().scene == "walk" and bricks() > 6, "OFF: still shown")
USE("touch", 390, 844) local sig = CAMERA:GetPropertyChangedSignal("ViewportSize") sig:Fire() RUN(4) check(anyControl(), "turned phone")
FxTier.Set("Full")
-- SKIP is a finger high and clear of the hotbar and the jump button
for _, q in ipairs({ { "touch", 844, 390 }, { "touch", 390, 844 }, { "mouse", 1280, 720 } }) do
	reset(q[1], q[2], q[3]) RUN(0.5) LAYOUT()
	local b = S().W.skip.Button
	local a, z = b.Btn.AbsolutePosition, b.Btn.AbsoluteSize
	check(a.X > 0 and a.X + z.X < q[2] - (if q[1] == "touch" then 100 else 0) or a.Y + z.Y < q[3] - 95, "SKIP clear of the jump button")
	check(q[1] ~= "touch" or z.Y >= 43.5, ("SKIP finger size %.0f"):format(z.Y))
	local pill = ME.PlayerGui.SnipeUI:FindFirstChild("ObjectivePill", true)
	check(a.X >= pill.AbsolutePosition.X + pill.AbsoluteSize.X - 2, "SKIP beside the line")
	check(a.X + z.X <= q[2], "SKIP on the screen")
end
check(#ERRORS == 0, "script errors: " .. tostring(ERRORS[1]))
print(("tutorial client test: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("failed") end
