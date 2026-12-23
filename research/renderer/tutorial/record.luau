-- plays the first minutes of a new player through the real tutorial and prints a picture (camera, bricks, gui) at each step.
-- ARG = { dev, vw, vh }. storyboard.py draws them.
local ONLY = ARG.only
local function f(x) return string.format("%.4g", x or 0) end
local function v3(v) return f(v.X) .. "," .. f(v.Y) .. "," .. f(v.Z) end
local function cfs(c) return table.concat({ v3(c.p), v3(c.x), v3(c.y), v3(c.z) }, ",") end
local PG = ME.PlayerGui
local walk = 0
function SHOT(label, o)
	o = o or {}
	if ONLY and not string.find("," .. ONLY .. ",", "," .. label .. ",", 1, true) then return end
	LAYOUT()
	print("F|" .. label .. "|" .. cfs(CAMERA.CFrame) .. "|" .. f(CAMERA.FieldOfView) .. "|" .. (if MODE == "snipe" then "none" else v3(HRP.CFrame.p)) .. "|" .. f(BODYYAW or CAMYAW) .. "|" .. f(o.walk and walk or 0) .. "|" .. tostring(o.bg or ""))
	local tf = workspace:FindFirstChild("TutorialTrail")
	if tf then
		for _, p in ipairs(tf:GetChildren()) do
			if p.Transparency == nil or p.Transparency < 1 then
				print(table.concat({ "X", cfs(p.CFrame), v3(p.Size), f(p.Color.R) .. "," .. f(p.Color.G) .. "," .. f(p.Color.B), f(p.Transparency) }, "|"))
			end
		end
	end
	for _, w in ipairs(o.wilds or {}) do print("M|" .. w.s .. "|" .. v3(w.pos) .. "|" .. f(w.yaw or 0) .. "|" .. f(w.k or 1)) end
	local V = CAMERA.ViewportSize
	local all = Instance.new("ScreenGui")
	local moved = {}
	local function layer(z, src, x, y, w, h)
		local fr = Instance.new("Frame")
		fr.BackgroundTransparency, fr.BorderSizePixel, fr.Size, fr.Position, fr.ZIndex, fr.Parent = 1, 0, UDim2.fromOffset(w or V.X, h or V.Y), UDim2.fromOffset(x or 0, y or 0), z, all
		for _, c in ipairs(src:GetChildren()) do table.insert(moved, { c, src }) c.Parent = fr end
	end
	if not o.only then
		for _, g in ipairs(PG:GetChildren()) do
			if g.ClassName == "BillboardGui" and g.Adornee then
				local p = CAMERA:WorldToViewportPoint(g.Adornee.CFrame.p)
				if p.Z > 0 then layer(1, g, p.X - g.Size.xo / 2, p.Y - g.Size.yo, g.Size.xo, g.Size.yo) end
			end
		end
		layer(4, PG.SnipeUIScope)
		layer(5, PG.SnipeUI)
		for _, n in ipairs({ "Top", "Bottom", "Left", "Right" }) do -- (20000 px frames are too much for the renderer)
			local s = all:FindFirstChild("Scope", true)
			local b = s and s:FindFirstChild(n)
			if b then b.Size = UDim2.fromOffset(math.min(b.Size.X.Offset, 1500), math.min(b.Size.Y.Offset, 1500)) end
		end
	end
	if PG:FindFirstChild("SnipeTutorial") then layer(6, PG.SnipeTutorial) end
	gui_dump(all)
	for _, m in ipairs(moved) do m[1].Parent = m[2] end
end
local function untilScene(name, max)
	for _ = 1, (max or 20) * 30 do
		FRAME()
		if T._test.state().scene == name then return true end
	end
	error("no scene " .. name .. ", is " .. T._test.state().scene .. " at " .. tostring(T._test.state().step))
end
-- walks along the trail like a player who turns the camera with the way
function STROLL(stop, maxT)
	for _ = 1, (maxT or 15) * 30 do
		local s = T._test.state()
		if stop(s) then return end
		local h = s.trail and s.scene == "walk" and s.trail:Heading()
		if h then
			local want = math.atan2(h.X, h.Z)
			local d = (want - CAMYAW + math.pi) % (2 * math.pi) - math.pi
			CAMYAW += math.clamp(d, -0.08, 0.08)
			BODYYAW = want
			walk += 1
			GO(HRP.CFrame.p + h * (16 / 30))
		end
		FRAME()
	end
	error("did not arrive: " .. T._test.state().scene)
end

USE(ARG.dev, ARG.vw, ARG.vh)
if ARG.dev == "touch" then PITCH = math.rad(18) end
GO(Config.PlotSpawnCFrame(PLOT).Position, math.pi)
BODYYAW = math.pi
QUIET = true
BOOT()
UI.Bind("RollStage", function() end)
PUSH()
untilScene("walk")
RUN(3.35)
SHOT("walk")
STROLL(function(s) return s.trail and s.trail:Length() < 26 end)
SHOT("walk2", { walk = true })
STROLL(function(s) return s.trail and s.trail:Length() < 3 end)

-- the scope
MC.SetMode("snipe")
UI.SetZoom(0) UI.SetBiome(1) UI.SetScope(true)
CAMERA.CFrame = CFrame.new(0, 13, -3) * CFrame.Angles(math.rad(-3), 0, 0)
CAMERA.FieldOfView = 62
WILDS = { { id = 1, s = 2, b = 1, pos = Vector3.new(15, 0, -52), h = 6.8, yaw = 200, model = Instance.new("Model") }, { id = 2, s = 1, b = 1, pos = Vector3.new(-24, 0, -74), h = 4.2, yaw = 120, model = Instance.new("Model") },
	{ id = 3, s = 3, b = 1, pos = Vector3.new(4, 0, -96), h = 6.1, yaw = 160, model = Instance.new("Model") } }
for _, w in ipairs(WILDS) do w.model:SetAttribute("WildId", w.id) end
RUN(0.94)
SHOT("aim", { wilds = WILDS })
local cc = CAMERA.CFrame
CAMERA.CFrame = CFrame.lookAt(cc.p, WILDS[1].pos + Vector3.new(0, 3.3, 0))
AIMED = WILDS[1].model
RUN(0.85)
SHOT("shoot", { wilds = WILDS })

-- caught: the real dice, then the egg (its picture comes from the egg renderer)
CINE = true
UI.SetCinematic(true)
AIMED = nil
local roll = { ok = true, dice = { { 1, 5 }, { 1, 4 } }, luck = 20, odds = 20, pet = { id = 1, s = 2, z = 3, m = 1 } }
D.idx = { [2] = 1 } D.pen = { { id = 1, s = 2, z = 3, m = 1 } } D.income, D.cash = 1.2, 0
UI.ShowRoll(roll, function() CINE = false UI.SetCinematic(false) MC.ReturnToPlot() end)
PUSH()
local shotDice, shotEgg = false, false
for _ = 1, 30 * 40 do
	FRAME()
	local st = UI.Stage
	local l = PG.SnipeUI:FindFirstChild("DiceLayer", true)
	if not shotDice and T._test.state().scene == "luck" and l and l:FindFirstChild("Luck") and string.find(l.Luck.Text, "20") and T._test.state().arg.phase == "dice" then
		RUN(0.35)
		shotDice = true
		SHOT("luck", { bg = "lane" })
	end
	if not shotEgg and st and st.name == "grow3" and NOW - st.t > 0.6 then
		shotEgg = true
		SHOT("egg", { bg = "egg", only = true })
	end
	if MODE == "base" and not CINE then break end
end
PEN_PETS = { { s = 2, pos = Config.PlotOrigin(PLOT) * Vector3.new(-6, 12, 24), yaw = 170, k = 1.35 } }
do
	local m = Instance.new("Model") local p = Instance.new("Part") p.CFrame = CFrame.new(PEN_PETS[1].pos + Vector3.new(0, 4, 0)) p.Size = Vector3.new(4, 4, 4) p.Parent = m m.PrimaryPart = p m.Parent = PEN
end
BODYYAW = 0
D.cash = 14
PUSH()
for _ = 1, 90 do FRAME() if T._test.state().stampAt then break end end
RUN(0.33)
SHOT("done", { wilds = PEN_PETS })
untilScene("earn")
Hud.PreviewT = nil
FRAME()
-- coins in the air: put them on their way by hand (tweens end at once here)
Hud.PreviewT = 0.55
RUN(0.8)
SHOT("earn", { wilds = PEN_PETS })
Hud.PreviewT = nil
for _, c in ipairs(PG.SnipeUI:GetDescendants()) do if c.Name == "FlyCoin" or c.Name == "CashFloat" then c.Visible = false end end
untilScene("walk")
RUN(2.1)
SHOT("turn", { wilds = PEN_PETS })

-- the sign
STROLL(function(s) return s.scene == "press" or s.scene == "look" end)
SHOT("look")
local sign = workspace.Plots["Plot" .. PLOT]:FindFirstChild("SignPanel_BuyDummySign").CFrame.p
CAMYAW = math.atan2(sign.X - HRP.CFrame.p.X, sign.Z - HRP.CFrame.p.Z)
BODYYAW = CAMYAW
GO(HRP.CFrame.p)
RUN(0.65)
SHOT("sign")
UI.Action("BuyDummySign")
untilScene("walk")
RUN(0.3)
SHOT("totrain", { walk = true })
STROLL(function(s) return s.trail and s.trail:Length() < 5 end)

-- training
MC.SetMode("train")
local o = Config.PlotOrigin(PLOT)
CAMERA.CFrame = CFrame.lookAt(o * Config.Layout.TrainCam, o * Config.Layout.TrainLook)
HRP.CFrame = CFrame.new((o * Config.Layout.TrainPad) + Vector3.new(0, 3, 0))
BODYYAW = math.pi
D.range = 16 PUSH()
RUN(1.08)
SHOT("train")
D.range = 25 D.cash = 12 PUSH()
untilScene("ui")
RUN(0.75)
SHOT("leave")
MC.SetMode("base")
GO((o * Config.Layout.TrainPad) + Vector3.new(0, 0, 9), math.pi * 1.5)
BODYYAW = CAMYAW
untilScene("walk")
RUN(0.4)
SHOT("toshop", { walk = true })
STROLL(function(s) return s.scene == "wait" end)
do local p = o * Vector3.new(-28, 12, 6) CAMYAW = math.atan2(p.X - HRP.CFrame.p.X, p.Z - HRP.CFrame.p.Z) BODYYAW = CAMYAW GO(HRP.CFrame.p) end
D.cash = 18 PUSH() RUN(0.3)
SHOT("wait")
D.cash = 34 PUSH()
STROLL(function(s) return s.scene == "press" or s.scene == "look" end)
do local p = o * Vector3.new(-28, 12, 6) CAMYAW = math.atan2(p.X - HRP.CFrame.p.X, p.Z - HRP.CFrame.p.Z) BODYYAW = CAMYAW GO(HRP.CFrame.p) end
RUN(0.6)
SHOT("shop")
UI.OpenPanel("Guns")
untilScene("ui")
RUN(0.65)
SHOT("buy")
UI.Action("BuyGun", 2)
RUN(1.6)
SHOT("close")
UI.ClosePanel()
untilScene("walk")
STROLL(function(s) return s.scene == "press" or s.scene == "look" end)
do local p = o * Vector3.new(9, 12, 6) CAMYAW = math.atan2(p.X - HRP.CFrame.p.X, p.Z - HRP.CFrame.p.Z) BODYYAW = CAMYAW GO(HRP.CFrame.p) end
RUN(0.62)
SHOT("chest")
D.pen = { { id = 1, s = 2, z = 3, m = 1 }, { id = 2, s = 1, z = 1, m = 1 }, { id = 3, s = 3, z = 1, m = 1 }, { id = 4, s = 4, z = 1, m = 1 } }
D.bag = { { id = 5, s = 6, z = 2, m = 1 } }
D.better = true
SERVER("Action", "Chest")
untilScene("ui")
RUN(0.65)
SHOT("pets")
UI.OpenPanel("Animals")
RUN(0.66)
SHOT("equip")
UI.Action("EquipBest")
UI.ClosePanel()
untilScene("walk")
STROLL(function(s) return s.scene == "press" or s.scene == "look" end)
do local p = PROMPT().part.CFrame.p CAMYAW = math.atan2(p.X - HRP.CFrame.p.X, p.Z - HRP.CFrame.p.Z) BODYYAW = CAMYAW GO(HRP.CFrame.p) end
RUN(0.62)
SHOT("hunter")
