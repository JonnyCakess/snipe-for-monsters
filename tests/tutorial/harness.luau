-- a small Roblox for the tutorial: real clock and scheduler, real layout (AbsolutePosition), real camera, a body that walks,
-- the real plot row (WALLS, SPOTS from world.py), a server that follows the rules of GameService (tutorial, guide, prices).
-- ModeController and WildRenderer are stand-ins; their own hooks are tested in test_hooks.luau.
NOW = 1000
os = setmetatable({ clock = function() return NOW end, time = function() return 1765700000 + math.floor(NOW) end }, { __index = os })
ERRORS = {}
local waiting = {}
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then table.insert(ERRORS, tostring(err)) print("TASK ERROR " .. tostring(err) .. "\n" .. debug.traceback(co)) end
end
task = {
	spawn = function(f, ...) local co = if type(f) == "thread" then f else coroutine.create(f) resume(co, ...) return co end,
	delay = function(d, f, ...) local a = table.pack(...) table.insert(waiting, { t = NOW + (d or 0), f = function() f(table.unpack(a, 1, a.n)) end }) end,
	wait = function(d) table.insert(waiting, { t = NOW + math.max(d or 0, 1e-4), co = coroutine.running() }) return coroutine.yield() end,
	cancel = function() end,
}
task.defer = function(f, ...) task.delay(0, f, ...) end
wait, delay, spawn, tick = task.wait, task.delay, task.spawn, os.clock
WARNINGS = {}
warn = function(...) local t = {} for i, v in ipairs({ ... }) do t[i] = tostring(v) end local s = table.concat(t, " ") table.insert(WARNINGS, s) if not QUIET then print("WARN " .. s) end end
local function runDue()
	for _ = 1, 1000 do
		local bi = nil
		for i, w in ipairs(waiting) do if w.t <= NOW and (not bi or w.t < waiting[bi].t) then bi = i end end
		if not bi then return end
		local w = table.remove(waiting, bi)
		if w.co then resume(w.co, 0.016) else resume(coroutine.create(w.f)) end
	end
end

-- datatypes the GUI mock does not need
do
	local CF, V3m = getmetatable(CFrame.new()), getmetatable(Vector3.new())
	local idx = CF.__index
	CF.__index = function(t, k)
		if k == "XVector" then return t.x elseif k == "YVector" then return t.y elseif k == "ZVector" then return t.z end
		return idx(t, k)
	end
	function CF.PointToObjectSpace(a, v) return a:Inverse() * v end
	function CF.VectorToWorldSpace(a, v) return a.x * v.X + a.y * v.Y + a.z * v.Z end
	V3m.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
end

-- instances: attributes with signals, ancestors
local probe = Instance.new("Folder")
local M = getmetatable(probe)
local METHODS = {}
do
	local idx = M.__index
	M.__index = function(t, k) if METHODS[k] then return METHODS[k] end return idx(t, k) end
end
function METHODS.FindFirstAncestorOfClass(self, cn)
	local p = self.Parent
	while p do if p.ClassName == cn then return p end p = p.Parent end
	return nil
end
function METHODS.GetAttributeChangedSignal(self, k) return self:GetPropertyChangedSignal("@" .. k) end
function METHODS.FindFirstChildWhichIsA(self, cn, rec)
	for _, c in ipairs(if rec then self:GetDescendants() else self:GetChildren()) do if c:IsA(cn) then return c end end
	return nil
end
function METHODS.Fire(self, ...)
	local s = self.Event
	s:Fire(...)
	local l = rawget(s, "_co") or {}
	rawset(s, "_co", nil)
	for _, c in ipairs(l) do resume(c, ...) end
end
do -- BindableEvent.Event:Wait() really waits
	local new = Instance.new
	Instance.new = function(cn, parent)
		local o = new(cn, parent)
		if cn == "BindableEvent" then
			local s = o.Event
			function s:Wait() local l = rawget(s, "_co") or {} rawset(s, "_co", l) table.insert(l, coroutine.running()) return coroutine.yield() end
		end
		return o
	end
end
function METHODS.PivotTo(self, cf)
	local rel = rawget(self, "_rel")
	if not rel then
		rel = {}
		for _, p in ipairs(self:GetDescendants()) do if p:IsA("BasePart") and p.CFrame then rel[p] = p.CFrame end end
		rawset(self, "_rel", rel)
	end
	for p, c in pairs(rel) do p.CFrame = cf * c end
end
local isA = probe.IsA
function METHODS.IsA(self, cn)
	if self.ClassName == "BillboardGui" then return cn == "BillboardGui" or cn == "Instance" end
	return isA(self, cn)
end

-- workspace
local ws = Instance.new("Folder")
ws.Name = "Workspace"
local wp = rawget(ws, "_props")
CAMERA = Instance.new("Camera")
CAMERA.ViewportSize, CAMERA.FieldOfView, CAMERA.CFrame = Vector2.new(1280, 720), 70, CFrame.new()
wp.CurrentCamera = CAMERA
wp.BulkMoveTo = function(_, parts, cfs) MOVES = (MOVES or 0) + #parts for i, p in ipairs(parts) do p.CFrame = cfs[i] end end
rawget(CAMERA, "_props").WorldToViewportPoint = function(self, p)
	local r = self.CFrame:PointToObjectSpace(p)
	local v = self.ViewportSize
	local k = v.Y / 2 / math.tan(math.rad(self.FieldOfView) / 2)
	local z = -r.Z
	local d = if math.abs(z) < 1e-3 then 1e-3 else z
	local x, y = v.X / 2 + r.X / d * k, v.Y / 2 - r.Y / d * k
	return Vector3.new(x, y, z), z > 0 and x >= 0 and y >= 0 and x <= v.X and y <= v.Y
end
workspace, Workspace = ws, ws
local function anchored(parent, name, cf, size, solid)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CFrame, p.Size, p.Parent = name, true, solid == true, cf, size, parent
	return p
end
local function cf12(t) return CFrame.fromMatrix(Vector3.new(t[1], t[2], t[3]), Vector3.new(t[4], t[5], t[6]), Vector3.new(t[7], t[8], t[9]), Vector3.new(t[10], t[11], t[12])) end
local deco = Instance.new("Folder") deco.Name = "SFMWorld" deco.Parent = ws
for _, w in ipairs(WALLS) do anchored(deco, "Wall", cf12(w), Vector3.new(w[13], w[14], w[15]), true) end
local plots = Instance.new("Folder") plots.Name = "Plots" plots.Parent = ws
PLOT = PLOT or 3
for i = 1, 6 do local m = Instance.new("Model") m.Name = "Plot" .. i m.Parent = plots end
local ACTION = { Prompt_Guns = "Guns", Prompt_Chest = "Chest", Prompt_Quests = "Quests" }
PROMPTS_W = {}
for _, s in ipairs(SPOTS) do
	local p = anchored(if s[2] == 0 then deco else plots["Plot" .. s[2]], s[1], cf12(s[3]), Vector3.new(s[4][1], s[4][2], s[4][3]), false)
	if ACTION[s[1]] then
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText, pr.ObjectText, pr.Style, pr.MaxActivationDistance = if s[1] == "Prompt_Quests" then "Talk" else "Open", "", Enum.ProximityPromptStyle.Custom, 12
		pr.KeyboardKeyCode, pr.GamepadKeyCode = { Name = "E", Value = 101 }, { Name = "ButtonX" }
		pr.PromptButtonHoldBegan, pr.PromptButtonHoldEnded, pr.Triggered = NEW_SIGNAL(), NEW_SIGNAL(), NEW_SIGNAL()
		pr:SetAttribute("Action", ACTION[s[1]])
		pr:SetAttribute("PlotIndex", s[2])
		pr.Parent = p
		if s[2] == PLOT or s[2] == 0 then table.insert(PROMPTS_W, { part = p, prompt = pr, action = ACTION[s[1]] }) end
	elseif s[1] == "SignPanel_BuyDummySign" then
		local cd = Instance.new("ClickDetector")
		cd.MaxActivationDistance = 40
		cd:SetAttribute("Action", "BuyDummySign")
		cd:SetAttribute("PlotIndex", s[2])
		cd.Parent = p
	end
end
Config = require(SHARED_FOLDER.Config)
do -- the dummy with its target, the pen
	local m = plots["Plot" .. PLOT]
	local d = Instance.new("Model") d.Name = "Dummy" d.Parent = m
	local t = Instance.new("Attachment") t.Name = "Target" t.Parent = d
	rawget(t, "_props").WorldPosition = Config.PlotOrigin(PLOT) * (Config.Layout.Dummy + Vector3.new(0, 7.2, 0))
	PEN = Instance.new("Folder") PEN.Name = "PenMonsters" PEN.Parent = m
end

-- services
PPS = { PromptShown = NEW_SIGNAL(), PromptHidden = NEW_SIGNAL(), Enabled = true }
do
	local get = game.GetService
	function game:GetService(n)
		if n == "ProximityPromptService" then return PPS end
		if n == "Workspace" then return ws end
		return get(self, n)
	end
end
UIS = game:GetService("UserInputService")
RS = game:GetService("RunService")
GS = game:GetService("GuiService")
for _, s in ipairs({ RS.RenderStepped, RS.Heartbeat }) do -- the dice and the egg wait for frames
	local co = {}
	function s:Wait() table.insert(co, coroutine.running()) return coroutine.yield() end
	function s:Resume(dt) local l = co co = {} for _, c in ipairs(l) do resume(c, dt) end end
end
DEVICE = "mouse"
function UIS:GetLastInputType() return Enum.UserInputType[if DEVICE == "pad" then "Gamepad1" elseif DEVICE == "touch" then "Touch" else "MouseMovement"] end
function UIS:GetStringForKeyCode(k) return if DEVICE == "pad" then k.Name else "" end
function UIS:IsKeyDown() return false end
function UIS:GetFocusedTextBox() return nil end
function USE(dev, w, h)
	DEVICE = dev
	UIS.TouchEnabled, UIS.KeyboardEnabled, UIS.MouseEnabled, UIS.GamepadEnabled = dev == "touch", dev == "mouse", dev == "mouse", dev == "pad"
	if w then
		CAMERA.ViewportSize = Vector2.new(w, h)
	end
	UIS.LastInputTypeChanged:Fire()
end
ME = game:GetService("Players").LocalPlayer
rawset(game:GetService("Players"), "GetPlayerFromCharacter", function() return nil end)
rawset(ME.PlayerGui, "ClassName", "PlayerGui")
ME:SetAttribute("PlotIndex", PLOT)

-- tweens run on the clock (the GUI mock jumps to the end): only what is asked for (TWEENS = true)
-- net: remotes
SENT = {} -- everything the client asks the server for
local remotes = {}
local function remote(n)
	if not remotes[n] then
		remotes[n] = { OnClientEvent = NEW_SIGNAL(), InvokeServer = function(_, ...) return SERVER(n, ...) end, FireServer = function(_, ...) SERVER(n, ...) end }
	end
	return remotes[n]
end
stubModule(SHARED_FOLDER, "Net", { Get = remote })

-- layout engine: enough for the HUD and the windows (Position, Size, AnchorPoint, UIScale, list layouts, padding)
local function comp(o, cn) for _, c in ipairs(rawget(o, "_children")) do if rawget(c, "ClassName") == cn then return c end end return nil end
local lay
local function sizeOf(o, w, h, S)
	local s = rawget(o, "_props").Size
	local sc = comp(o, "UIScale")
	local k = if sc then sc.Scale else 1
	return (s.xs * w + s.xo * S) * k, (s.ys * h + s.yo * S) * k, S * k
end
function lay(o, x, y, w, h, S)
	rawset(o, "_abs", { AbsolutePosition = Vector2.new(x, y), AbsoluteSize = Vector2.new(w, h), AbsoluteCanvasSize = Vector2.new(w, h) })
	local pad = comp(o, "UIPadding")
	if pad then
		local l, t = pad.PaddingLeft.Offset * S, pad.PaddingTop.Offset * S
		x, y, w, h = x + l, y + t, w - l - pad.PaddingRight.Offset * S, h - t - pad.PaddingBottom.Offset * S
	end
	local list = comp(o, "UIListLayout")
	local kids = {}
	for _, c in ipairs(rawget(o, "_children")) do if rawget(c, "_props").Size and c:IsA("GuiObject") then table.insert(kids, c) end end
	if list then
		table.sort(kids, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
		local hor = list.FillDirection.Name == "Horizontal"
		local gap = list.Padding.Offset * S
		local tot, sz = -gap, {}
		for i, c in ipairs(kids) do if c.Visible then local cw, ch, cs = sizeOf(c, w, h, S) sz[i] = { cw, ch, cs } tot += gap + (if hor then cw else ch) end end
		if o.ClassName == "ScrollingFrame" then -- (the canvas is as long as its list, like in Roblox)
			local ab = rawget(o, "_abs")
			local need = tot + (if pad then (if hor then pad.PaddingLeft.Offset + pad.PaddingRight.Offset else pad.PaddingTop.Offset + pad.PaddingBottom.Offset) * S else 0)
			ab.AbsoluteCanvasSize = if hor then Vector2.new(math.max(need, ab.AbsoluteSize.X), ab.AbsoluteSize.Y) else Vector2.new(ab.AbsoluteSize.X, math.max(need, ab.AbsoluteSize.Y))
		end
		local al = (if hor then list.HorizontalAlignment else list.VerticalAlignment).Name
		local at = if al == "Center" then ((if hor then w else h) - tot) / 2 elseif al == "Right" or al == "Bottom" then (if hor then w else h) - tot else 0
		if o.ClassName == "ScrollingFrame" then at = -(if hor then o.CanvasPosition.X else o.CanvasPosition.Y) end
		for i, c in ipairs(kids) do
			if sz[i] then
				lay(c, if hor then x + at else x, if hor then y else y + at, sz[i][1], sz[i][2], sz[i][3])
				at += gap + (if hor then sz[i][1] else sz[i][2])
			end
		end
		return
	end
	for _, c in ipairs(kids) do
		local cw, ch, cs = sizeOf(c, w, h, S)
		local p, a = c.Position, c.AnchorPoint
		lay(c, x + p.xs * w + p.xo * S - a.X * cw, y + p.ys * h + p.yo * S - a.Y * ch, cw, ch, cs)
	end
end
function LAYOUT()
	local v = CAMERA.ViewportSize
	for _, g in ipairs(ME.PlayerGui:GetChildren()) do
		if g.ClassName == "ScreenGui" then
			local old = rawget(g, "_abs")
			rawset(g, "_abs", { AbsolutePosition = Vector2.new(0, 0), AbsoluteSize = v })
			if not old or old.AbsoluteSize.X ~= v.X or old.AbsoluteSize.Y ~= v.Y then
				local sig = rawget(g, "_signals")["Changed:AbsoluteSize"]
				if sig then sig:Fire() end
			end
			for _, c in ipairs(g:GetChildren()) do if c:IsA("GuiObject") then local w, h, s = sizeOf(c, v.X, v.Y, 1) local p, a = c.Position, c.AnchorPoint lay(c, p.xs * v.X + p.xo - a.X * w, p.ys * v.Y + p.yo - a.Y * h, w, h, s) end end
		end
	end
end

-- the snapshot store
local Store = require(CLIENT.Store)
local recvAt = 0
function Store.Cash() return SNAP and SNAP.cash + SNAP.income * (NOW - recvAt) or 0 end
function PUSH()
	SNAP = SERVER_SNAP()
	recvAt = NOW
	Store.Changed:Fire(SNAP)
end

-- the server's data and rules (GameService / Guide, short)
function NEW_DATA() return { cash = 0, income = 0, range = 0, gun = 1, best = 1, dum = 1, tutorial = 1, tutSkip = false, seen = false, pen = {}, bag = {}, idx = {}, guide = {}, n = 0, saves = 0 } end
D = NEW_DATA()
local function objective()
	local t = Config.Tutorial.steps[D.tutorial]
	if t then return { text = t.text, target = t.target, step = D.tutorial, n = D.tutorial - 1 } end
	for _, id in ipairs({ "chest", "equip", "hunter" }) do
		if not D.guide[id] and (id ~= "equip" or D.better) then return { text = Config.Guide.steps[id].text, target = Config.Guide.steps[id].target, step = id, n = 4 + D.n } end
	end
	return { text = "NEXT GUN", step = "goal", target = "gunShop", n = 4 + D.n }
end
function CHECK_STEPS()
	while D.tutorial <= 4 do
		local ok = if D.tutorial == 1 then next(D.idx) ~= nil elseif D.tutorial == 2 then D.dum >= 2 or D.paidDummy elseif D.tutorial == 3 then D.range >= 25 else D.best >= 2
		if not ok then return end
		D.tutorial += 1
	end
end
function SERVER_SNAP()
	CHECK_STEPS()
	return { cash = D.cash, income = D.income, range = D.range, gun = D.gun, dum = D.dum, cap = 4, pen = D.pen, bag = D.bag, idx = table.clone(D.idx), cashMul = 1, rangeMul = 1, unlocked = if D.range >= 25 then 2 else 1,
		seen = D.seen, tutorial = D.tutorial, tutSkip = D.tutSkip, objective = objective(), ownedGuns = D.best, guns = table.create(D.best, true), eggs = {}, eggSlots = {}, quests = {}, questRewards = { false, false, false },
		questsDone = 0, luckyCharges = 0, lucky = 1, luckyN = 200, passes = {}, codes = {}, boostEnd = 0, chestAt = 0, done = 0, serverTime = os.time(), diceUp = {}, productAmounts = {}, plot = PLOT, bestIncome = D.income, questsReset = os.time() + 9999 }
end
local function did(id) if not D.guide[id] then D.guide[id] = 1 D.n += 1 end end
function SERVER(remoteName, name, arg)
	table.insert(SENT, { remoteName, name, arg })
	if remoteName ~= "Action" then
		if remoteName == "TrainHit" then D.range += 1 end
		return { ok = true }
	end
	local ok = true
	if name == "Seen" then D.seen = true
	elseif name == "SkipTutorial" then D.tutSkip = true
	elseif name == "BuyDummySign" then if D.cash < 1 then ok = false elseif D.tutorial == 2 then D.cash -= 1 D.paidDummy = true else ok = D.cash >= 1500 if ok then D.cash -= 1500 D.dum = 2 end end
	elseif name == "BuyGun" then local g = Config.Guns[arg] ok = D.cash >= g.cost if ok then D.cash -= g.cost D.best = math.max(D.best, arg) D.gun = arg end
	elseif name == "EquipGun" then D.gun = arg
	elseif name == "Chest" then did("chest")
	elseif name == "EquipBest" then did("equip") D.better = false
	elseif name == "QuestsSeen" then did("hunter") end
	D.saves += 1
	PUSH()
	return { ok = ok }
end

-- stand-ins
MODE, CINE, PRACTICE, ARROW, AIMED = "base", false, nil, true, nil
MC = { GetMode = function() return MODE end, IsCinematic = function() return CINE end, SetGuideArrow = function(on) ARROW = on end, SetPractice = function(f) PRACTICE = f end,
	Aimed = function() return if MODE == "snipe" and not CINE then AIMED else nil end }
function MC.SetMode(m)
	MODE = m
	require(CLIENT_UI).SetMode(m)
	if m == "base" then PPS.Enabled = true else PPS.Enabled = false end
end
function MC.ReturnToPlot() MC.SetMode("base") RETURNS = (RETURNS or 0) + 1 GO(Config.PlotFrontCFrame(PLOT).Position, 0) end
stubModule(CLIENT, "ModeController", MC)
WILDS = {}
stubModule(CLIENT, "WildRenderer", { TutorialTarget = function(keep) if keep and table.find(WILDS, keep) then return keep end return WILDS[1] end, Get = function(id) for _, w in ipairs(WILDS) do if w.id == id then return w end end return nil end })

-- the body: BODY.pos = middle of the character, faces YAW (0 = +z, like Config.PlotFrontCFrame); the camera follows like Roblox's
CHAR = Instance.new("Model")
CHAR.Name = "Tester"
HUM = Instance.new("Humanoid") HUM.Health = 100 HUM.Parent = CHAR
HRP = Instance.new("Part") HRP.Name = "HumanoidRootPart" HRP.Size = Vector3.new(2, 2, 1) HRP.Anchored = false HRP.CanCollide = false HRP.Parent = CHAR
CHAR.PrimaryPart = HRP
CHAR.Parent = ws
rawget(ME, "_props").Character = CHAR
PITCH, CAMYAW = math.rad(16), 0
function LOOK()
	local f = HRP.CFrame.p + Vector3.new(0, 1.5, 0)
	local d = Vector3.new(math.sin(CAMYAW) * math.cos(PITCH), -math.sin(PITCH), math.cos(CAMYAW) * math.cos(PITCH))
	CAMERA.CFrame = CFrame.lookAt(f - d * 12.5, f)
	CAMERA.FieldOfView = 70
end
function GO(pos, camYaw)
	HRP.CFrame = CFrame.new(pos.X, 15, pos.Z)
	if camYaw then CAMYAW = camYaw end
	LOOK()
end

-- prompts like ProximityPromptService: the nearest one in reach
local shownPrompt = nil
local function prompts()
	local best, bestD = nil, math.huge
	if PPS.Enabled then for _, p in ipairs(PROMPTS_W) do
		local d = (p.part.CFrame.p - HRP.CFrame.p).Magnitude
		if d <= p.prompt.MaxActivationDistance and d < bestD then best, bestD = p, d end
	end end
	if best ~= shownPrompt then
		if shownPrompt then PPS.PromptHidden:Fire(shownPrompt.prompt) end
		shownPrompt = best
		if best then PPS.PromptShown:Fire(best.prompt, Enum.ProximityPromptInputType[if DEVICE == "pad" then "Gamepad" elseif DEVICE == "touch" then "Touch" else "Keyboard"]) end
	end
end
function PROMPT() return shownPrompt end

FRAMES = 0
function FRAME(dt)
	NOW += dt or 1 / 30
	FRAMES += 1
	runDue()
	if FRAMES % 3 == 0 then LAYOUT() prompts() end
	RS.RenderStepped:Fire(dt or 1 / 30)
	RS.RenderStepped:Resume(dt or 1 / 30)
	RS.Heartbeat:Fire(dt or 1 / 30)
	RS.Heartbeat:Resume(dt or 1 / 30)
	runDue()
end
function RUN(s) for _ = 1, math.floor(s * 30 + 0.5) do FRAME() end end
function CONNECTIONS() return #RS.RenderStepped._fns, #RS.Heartbeat._fns end

UI = require(CLIENT_UI)
Theme = require(CLIENT_UI.Theme)
SOUNDS = {}
Theme.Sound = function(n) table.insert(SOUNDS, n) end
FxTier = require(CLIENT.FxTier)
FxTier.Set("Full")
Panels = require(CLIENT_UI.Panels)
Hud = require(CLIENT_UI.Hud)
PromptUI = require(CLIENT.PromptUI)
Trail = require(CLIENT.TutorialTrail)
T = require(CLIENT.Tutorial)
function BOOT() -- the order of Main.client
	LAYOUT()
	UI.Init()
	LAYOUT()
	PromptUI.Init()
	T.Init()
end
