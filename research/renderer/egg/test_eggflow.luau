-- v14 egg flow headless client test: real UI/init + ModeController + Cinematic + EggShow + PenEggs + EggModels, stubbed
-- HUD / dice clock / effects / server. python3 egg/eggflow.py
local Inst = getmetatable(Instance.new("Part"))
local CS = SERVICES.CollectionService
local attrSig = {}
Inst.SetAttribute = function(self, k, v) rawget(self, "_a")[k] = v local s = attrSig[self] and attrSig[self][k] if s then s:Fire() end end
Inst.GetAttributeChangedSignal = function(self, k) attrSig[self] = attrSig[self] or {} attrSig[self][k] = attrSig[self][k] or NEW_SIGNAL() return attrSig[self][k] end
Inst.WaitForChild = function(self, n, t) local c = self:FindFirstChild(n) if c or t then return c end error("WaitForChild " .. n .. " in " .. self.Name) end
local TAGGED, ADDED, REMOVED = {}, NEW_SIGNAL(), NEW_SIGNAL()
function CS:GetTagged() local t = {} for i in pairs(TAGGED) do table.insert(t, i) end return t end
function CS:GetInstanceAddedSignal() return ADDED end
function CS:GetInstanceRemovedSignal() return REMOVED end
function CS:AddTag() end
SERVICES.GuiService = Instance.new("GuiService") SERVICES.Workspace = workspace
SERVICES.Players.GetPlayerByUserId = function(_, id) return if id == 1 then LOCAL_PLAYER else nil end

local Client = Instance.new("Folder") Client.Name = "Client"
MODULE(SHARED, "Config", "Config") MODULE(SHARED, "EggModels", "EggModels") MODULE(SHARED, "WildPath", "WildPath")
local Config = require(SHARED.Config)
STUB(SHARED, "MonsterBuilder", { Build = function(s)
	local m = Instance.new("Model") local r = Instance.new("Part") r.Name = "Root" r.CFrame = CFrame.new() r.Size = Vector3.new(4, 5, 4) r.Parent = m m.PrimaryPart = r BUILT = s return m
end, Scale = function() end, BuildEgg = function() error("quest egg model used for a bought egg") end })
local PASS, FAIL = 0, 0
local function check(c, w) if c then PASS += 1 else FAIL += 1 print("FAIL: " .. w) end end

-- server: plot 1 is ours, plot 2 belongs to someone else ---------------------------------
local SV = { eggs = { Scaled = 5, Rainbow = 3 }, slots = { false, false, false }, opened = 0, delay = 0.1, calls = 0, fail = nil }
local plots = Instance.new("Folder") plots.Name = "Plots" plots.Parent = workspace
local PLOTM = {}
for i = 1, 2 do
	local m = Instance.new("Model") m.Name = "Plot" .. i m:SetAttribute("OwnerUserId", i) m.Parent = plots
	for _, n in ipairs({ "PenMonsters", "PenEggs" }) do local f = Instance.new("Folder") f.Name = n f.Parent = m end
	PLOTM[i] = m
end
local HOLD = {}
local function putEgg(plot, slot, kind, fresh)
	local p = Instance.new("Part") p.Name = "Egg" .. slot
	for k, v in pairs({ EggKind = kind, Slot = slot, PlotIndex = plot, Fresh = fresh == true }) do p:SetAttribute(k, v) end
	local pr = Instance.new("ProximityPrompt") pr.Enabled = true
	pr:SetAttribute("Action", "OpenEgg") pr:SetAttribute("PlotIndex", plot) pr:SetAttribute("Slot", slot) pr.Parent = p
	p.Parent = PLOTM[plot].PenEggs
	TAGGED[p] = true ADDED:Fire(p) HOLD[plot .. ":" .. slot] = p
	return p
end
local function dropEgg(plot, slot, hatch)
	local p = HOLD[plot .. ":" .. slot] HOLD[plot .. ":" .. slot] = nil
	local function kill() if TAGGED[p] then TAGGED[p] = nil p:Destroy() REMOVED:Fire(p) end end
	if hatch then local pr = p:FindFirstChildOfClass("ProximityPrompt") pr:Destroy() p:SetAttribute("Gone", "hatch") task.delay(3, kill) else kill() end
end
function INVOKE(name, action, arg)
	if name ~= "Action" or action ~= "OpenEgg" then return { ok = true } end
	SV.calls += 1
	task.wait(SV.delay)
	if SV.fail == "error" then error("server down") end
	if SV.fail then return { ok = false, msg = SV.fail } end
	local h = arg.plot == 1 and HOLD["1:" .. arg.slot]
	if not h then return { ok = false, msg = "There is no egg there." } end
	local kind = h:GetAttribute("EggKind")
	SV.opened += 1
	dropEgg(1, arg.slot, true)
	return { ok = true, roll = { ok = true, egg = true, eggKind = kind, eggSlot = arg.slot, eggPlot = 1, s = 5, wildId = 0, dice = {}, pet = { s = 5, z = 5, m = 1 }, odds = 900 } }
end

-- client stubs ------------------------------------------------------------------------------
local Net = { Get = function(n) local r = Instance.new("RemoteFunction") r.Name = n return r end } STUB(SHARED, "Net", Net)
local Store = { Changed = NEW_SIGNAL(), Get = function() return SNAP end, AddRange = function() end, Cash = function() return 0 end } STUB(Client, "Store", Store)
local SND = {}
local FX = setmetatable({ PlayAt = function(n, p) table.insert(SND, n) end, Sound = function(n) table.insert(SND, n) end, DownArrow = function() return Instance.new("BillboardGui") end },
	{ __index = function() return function() end end }) STUB(Client, "Effects", FX)
STUB(Client, "WildRenderer", setmetatable({ GetFolder = function() return nil end, Get = function() end }, { __index = function() return function() end end }))
TIER = "FULL" STUB(Client, "FxTier", { Get = function() return TIER end })
local uiMod = MODULE(Client, "UI", "UIinit")
local TOASTS = {}
local noop = setmetatable({}, { __index = function() return function() return nil end end })
STUB(uiMod, "Theme", setmetatable({ New = function(cn, props) local o = Instance.new(cn) o.AbsoluteSize = Vector2.new(1280, 720) o.AbsolutePosition = Vector2.new(0, 0) for k, v in pairs(props) do o[k] = v end return o end, OkGreen = 1, FailRed = 2,
	Sound = function(n) table.insert(SND, n) end }, { __index = function() return function() return Instance.new("Frame") end end }))
local GPAL = setmetatable({}, { __index = function() return { ink = Color3.new(0, 0, 0) } end })
STUB(uiMod, "Gloss", { Palettes = GPAL, Palette = function() return GPAL.x end, Toast = function(o) table.insert(TOASTS, o.Text) return { Dismiss = function() end } end }) -- v19
STUB(uiMod, "Widgets", noop) STUB(uiMod, "Thumbs", noop)
STUB(uiMod, "Hud", setmetatable({ TopBottom = function() return 60 end }, { __index = function() return function() end end }))
STUB(uiMod, "Popups", setmetatable({ Toast = function(_, t) table.insert(TOASTS, t) end }, { __index = function() return function() end end }))
MODAL = false
STUB(uiMod, "Panels", setmetatable({ IsModal = function() return MODAL end, IsOpen = function() return MODAL end, Close = function() MODAL = false end }, { __index = function() return function() end end }))
STUB(uiMod, "PanelAdmin", { Init = function() end })
MODULE(Client, "EggShow", "EggShow") MODULE(Client, "ModeController", "ModeController") MODULE(Client, "PenEggs", "PenEggs") MODULE(Client, "Cinematic", "Cinematic")
local EggShow = require(Client.EggShow)
SKIP = false
local STAGES = {}
local function stage(ctx, n, r) table.insert(STAGES, n) ctx.Stage(n, r) end
-- same clock as UI/Dice.Play for a result without dice, then UI/Card
STUB(uiMod, "Dice", { Play = function(_, r, ctx)
	stage(ctx, "egg", r)
	local poop = EggShow.PoopLeft()
	POOP = poop
	if not SKIP then task.wait(poop) end
	stage(ctx, "settle", r)
	local plan, t = EggShow.Current.plan, 0 -- v19: grows first (one hit per size), all times from the show's own plan
	local function till(at) if not SKIP and at > t then task.wait(at - t) t = at end end
	for _, h in ipairs(plan.hits) do till(h.at) if SKIP then break end stage(ctx, "grow" .. h.k, r) end
	for i = 1, 3 do till(plan.cracks[i]) if SKIP then break end stage(ctx, "crack" .. i, r) end
	till(plan.burst)
	stage(ctx, "hatch", r)
end })
STUB(uiMod, "Card", { Show = function(_, r, ctx) stage(ctx, "reveal", r) task.wait(1.5) end })

local UI = require(uiMod)
local MC, Cin, PenEggs = require(Client.ModeController), require(Client.Cinematic), require(Client.PenEggs)
local function makeChar(at)
	local char = Instance.new("Model") char.Name = "Tester"
	local hum = Instance.new("Humanoid") hum.Name = "Humanoid" hum.Health = 100 hum.RigType = Enum.HumanoidRigType.R6
	hum.WalkSpeed, hum.JumpPower, hum.JumpHeight, hum.HipHeight = 16, 50, 7.2, 2 hum.Parent = char
	local hrp = Instance.new("Part") hrp.Name = "HumanoidRootPart" hrp.Size = Vector3.new(2, 2, 1) hrp.CFrame = at hrp.Parent = char
	char.PrimaryPart = hrp char.Parent = workspace
	return char, hum, hrp
end
local EGG1 = PenEggs.Spot(1, 1).Position
local CHAR, HUM, HRP = makeChar(CFrame.new(EGG1 + Vector3.new(-4, 3, 5)))
LOCAL_PLAYER.Character = CHAR LOCAL_PLAYER:SetAttribute("PlotIndex", 1)
UI.Init() MC.Init() Cin.Init() PenEggs.Init()
RUN(0.3)
local cam = workspace.CurrentCamera
cam.CFrame = CFrame.lookAt(HRP.Position + Vector3.new(0, 4, 12), HRP.Position)
local PPS = SERVICES.ProximityPromptService
local function press(plot, slot) local h = HOLD[plot .. ":" .. slot] PPS.PromptTriggered:Fire(h:FindFirstChildOfClass("ProximityPrompt"), LOCAL_PLAYER) end
local function recCount() local n = 0 for _ in pairs(PenEggs._Recs) do n += 1 end return n end
local function clientEggs() local f = workspace:FindFirstChild("ClientEggs") return f and #f:GetChildren() or 0 end
local function idleOK(label)
	check(not UI.IsBusy(), label .. ": not busy") check(not MC.IsCinematic(), label .. ": cinematic released") check(MC.GetMode() == "base", label .. ": base mode")
	check(cam.CameraType == Enum.CameraType.Custom and cam.CameraSubject == LOCAL_PLAYER.Character:FindFirstChildOfClass("Humanoid"), label .. ": camera on the player")
	check(PLOTM[1]:FindFirstChild("PenMonsters") ~= nil, label .. ": pen pets are back")
	check(workspace:FindFirstChild("ClientCinematic") == nil, label .. ": scene parts gone") check(RENDER_BINDS.SFM_Cinematic == nil, label .. ": render step gone")
	check(EggShow.Current == nil, label .. ": no show left")
end

-- eggs appear, only the owner's prompt is on, prompts of others are off
putEgg(1, 1, "Scaled", true) putEgg(1, 2, "Rainbow") putEgg(2, 1, "Scaled")
RUN(0.1) check(recCount() == 3, "3 eggs built: " .. recCount())
local r1 = PenEggs._Recs[HOLD["1:1"]]
check(r1.dropAt ~= nil and PenEggs._Recs[HOLD["1:2"]].dropAt == nil, "only the fresh egg drops in")
RUN(1.5) check(r1.dropAt == nil and table.find(SND, "egg_plop"), "drop-in landed")
check(HOLD["1:1"]:FindFirstChildOfClass("ProximityPrompt").Enabled and not HOLD["2:1"]:FindFirstChildOfClass("ProximityPrompt").Enabled, "Open only on our own eggs")
for _, w in ipairs(r1.welds) do if (w.p.Size - w.size).Magnitude > 1e-3 then check(false, "size restored after the squash") break end end
check(r1.level == 2 and r1.excite > 0.8, "excited next to the owner: " .. r1.excite)
HRP.CFrame = CFrame.new(EGG1 + Vector3.new(0, 3, 60)) RUN(2) check(r1.excite < 0.1, "calm when the owner walks away")
TIER = "LITE" RUN(0.4) check(r1.level == 1 and not r1.emitters[1].Enabled and r1.light.Enabled, "LITE") TIER = "OFF" RUN(0.4) check(r1.level == 0 and not r1.light.Enabled, "OFF")
local rest = r1.root.CFrame RUN(1) check((r1.root.CFrame.Position - rest.Position).Magnitude < 1e-6, "OFF: still") TIER = "FULL" RUN(0.4)
cam.CFrame = CFrame.new(EGG1 + Vector3.new(0, 5, 400)) RUN(0.4) check(r1.level == 0, "culled far away") cam.CFrame = CFrame.lookAt(EGG1 + Vector3.new(0, 8, 20), EGG1) RUN(0.4)
HRP.CFrame = CFrame.new(EGG1 + Vector3.new(-4, 3, 5))
local at0 = HRP.CFrame.Position

-- someone else's egg: prompt press refused without a request
press(2, 1) RUN(0.5) check(SV.calls == 0 and TOASTS[#TOASTS] == "That's not your plot!", "someone else's egg refused")
-- a window is open: ignored
MODAL = true press(1, 1) RUN(0.3) check(SV.calls == 0, "ignored behind a window") MODAL = false

-- open, double click
press(1, 1) press(1, 1) check(UI.IsBusy(), "busy while waiting") RUN(0.05) press(1, 2) RUN(0.2)
check(SV.calls == 1 and SV.opened == 1, "one request for a double click: " .. SV.calls)
check(Cin.Active() and EggShow.Current and EggShow.Current.mode == "nest" and EggShow.Current.mon == nil, "nest scene, no mother monster")
check(PLOTM[1]:FindFirstChild("PenMonsters") == nil, "pen pets hidden during the scene") check(PenEggs._Recs[HOLD["1:2"]] ~= nil and r1.dead, "the real egg is hidden, the others stay")
local show = EggShow.Current
check((show.center - EGG1).Magnitude < 1e-3, "the scene is at the egg's spot")
local jump, last = 0, cam.CFrame.Position
for _ = 1, 40 do FRAME(1 / 60) jump = math.max(jump, (cam.CFrame.Position - last).Magnitude) last = cam.CFrame.Position end
check(jump < 4, "camera glides, no cut: " .. jump)
check(POOP > 0.5 and POOP < 0.8, "short lead-in: " .. POOP)
local eggPos = show.eggCF and show.eggCF.Position check(eggPos and (eggPos - EGG1).Magnitude < 1.2, "egg stands on its nest")
press(1, 2) RUN(0.1) check(SV.calls == 1, "second egg blocked during the scene")
local z8 = show.z RUN(6.2) check(show.k == 5 and z8 == 5, "grown to the server's size: " .. show.k) check(show.hatched and show.rev ~= nil, "hatched and revealed") check(BUILT == 5, "the rolled monster")
check(table.concat(STAGES, " ") == "egg settle grow2 grow3 grow4 grow5 crack1 crack2 crack3 hatch reveal", "stages: " .. table.concat(STAGES, " "))
RUN(3) idleOK("after opening") check((HRP.CFrame.Position - at0).Magnitude < 1e-3, "the player stays where they are")
check(clientEggs() == 2 * 3, "only the two other eggs left (nest, egg, fx each): " .. clientEggs())

-- refused / broken answers: egg stays, nothing locked
SV.fail = "Your pen and backpack are full! Sell a monster first." press(1, 2) RUN(0.5) check(TOASTS[#TOASTS] == SV.fail and PenEggs._Recs[HOLD["1:2"]], "full: egg stays") idleOK("full")
SV.fail = "error" press(1, 2) RUN(0.5) idleOK("server error") SV.fail = nil

-- skipping (tap): settle, hatch at once
SKIP = true putEgg(1, 3, "Scaled") RUN(0.2) press(1, 3) RUN(0.3) check(EggShow.Current and EggShow.Current.hatched, "skip hatches at once") RUN(4) idleOK("skipped") SKIP = false

-- a new egg placed in the same spot while the old one is still hatching keeps standing
putEgg(1, 1, "Scaled") RUN(0.2) SV.delay = 0.1 press(1, 1) RUN(0.4) local new = putEgg(1, 1, "Rainbow", true) RUN(1) check(PenEggs._Recs[new] and not PenEggs._Recs[new].dead, "new egg in the same spot") RUN(9.5) idleOK("same spot") check(PenEggs._Recs[new] ~= nil, "still there")

-- death during the scene, respawn
press(1, 1) RUN(1) check(Cin.Active(), "scene runs") HUM.Health = 0 HUM.Died:Fire() RUN(0.1) check(not Cin.Active() and not MC.IsCinematic() and PLOTM[1]:FindFirstChild("PenMonsters") ~= nil, "death ends the scene")
CHAR:Destroy() CHAR, HUM, HRP = makeChar(CFrame.new(EGG1 + Vector3.new(0, 3, -20))) LOCAL_PLAYER.Character = CHAR LOCAL_PLAYER.CharacterAdded:Fire(CHAR) cam.CameraSubject = HUM RUN(8) -- (Roblox itself moves the camera to the new character)
 idleOK("after death")

-- server never answers in time: unlocked after 12 s, a late answer still plays
SV.delay = 15 press(1, 2) RUN(1) check(UI.IsBusy(), "waiting") RUN(11.5) check(not UI.IsBusy(), "unlocked after 12 s") RUN(3) check(Cin.Active(), "late answer plays") RUN(10) idleOK("late") SV.delay = 0.1

for _, k in ipairs({ "Scaled", "Rainbow" }) do for _, m in ipairs({ require(SHARED.EggModels).Build(k), require(SHARED.EggModels).BuildNest(k) }) do for _, p in ipairs(m:GetDescendants()) do
	if p.Transparency < 0.99 and p.Material ~= Enum.Material.Neon then
		local ok = p.Material == Enum.Material.Plastic
		for _, f in ipairs({ "Top", "Bottom", "Front", "Back", "Left", "Right" }) do ok = ok and p[f .. "Surface"] == Enum.SurfaceType.Studs end
		check(ok, "studs on " .. k .. " " .. p.Name)
	end
end end end

-- pick up / release: visuals go; another player's hatch: burst, no camera
dropEgg(2, 1, true)
for _, p in ipairs(workspace.ClientEggs:GetChildren()) do if p.Name == "Piece" then PIECES = (PIECES or 0) + 1 check(p.TopSurface == Enum.SurfaceType.Studs and p.LeftSurface == Enum.SurfaceType.Studs and p.Material == Enum.Material.Plastic, "burst pieces are studded") end end
check(PIECES ~= nil, "burst pieces") RUN(0.2) check(not Cin.Active() and not UI.IsBusy(), "other player's hatch leaves us alone") RUN(4)
for k in pairs(table.clone(HOLD)) do local a, b = string.match(k, "(%d):(%d)") dropEgg(tonumber(a), tonumber(b)) end RUN(0.3)
check(recCount() == 0 and clientEggs() == 0, "nothing left behind: " .. recCount() .. " " .. clientEggs())
check(#TASK_ERRORS == 0, "no task errors")
print(("egg flow client test: %d passed, %d failed, %d warnings"):format(PASS, FAIL, WARNS or 0))
