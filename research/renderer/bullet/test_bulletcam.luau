-- v12 bullet cam headless test: real ModeController + BulletCam + Cinematic + Config + WildPath, stubbed UI /
-- Effects / WildRenderer / Store / Net. Drives shots through every result / abort path and checks that camera, HUD,
-- mouse, render steps, parts and the wild hold are always restored.
local Client = Instance.new("Folder")
Client.Name = "Client"
MODULE(SHARED, "Config", "Config")
MODULE(SHARED, "WildPath", "WildPath")

local FAILS, PASSES = 0, 0
local function check(cond, msg)
	if cond then
		PASSES += 1
	else
		FAILS += 1
		print("FAIL: " .. msg)
	end
end

-- Net ------------------------------------------------------------------------------
SERVER = { kind = "ok", delay = 0.15, broadcast = true, broadcastAt = nil }
INVOKES = 0
local Net = { Get = function(name)
	local r = Instance.new("RemoteFunction")
	r.Name = name
	return r
end }
STUB(SHARED, "Net", Net)

-- Store ------------------------------------------------------------------------------
local Store = { Changed = NEW_SIGNAL() }
local STORE_RANGE = 1e12
function Store.Get() return { range = STORE_RANGE, gun = 1, guns = { true }, objective = nil } end
function Store.AddRange() end
STUB(Client, "Store", Store)

-- Effects ------------------------------------------------------------------------------
local FX = { sounds = {}, loops = {}, flashes = 0, bursts = 0, bullets = 0 }
local Effects = { SoundBank = {} }
function Effects.Sound(n) table.insert(FX.sounds, n) end
function Effects.Loop(n, lv) FX.loops[n] = lv end
function Effects.Flash() FX.flashes += 1 end
function Effects.Burst() FX.bursts += 1 end
function Effects.Tracer() end
function Effects.Ambient() end
function Effects.Bullet(_, _, _, dur) FX.bullets += 1 task.wait(dur or 0.18) end
function Effects.DownArrow() return Instance.new("BillboardGui") end
STUB(Client, "Effects", Effects)

-- WildRenderer ------------------------------------------------------------------------
local WildPath -- loaded below
local WR = { entries = {}, removed = {}, mode = nil }
local wildFolder = Instance.new("Folder")
wildFolder.Name = "ClientWild"
wildFolder.Parent = workspace
function WR.GetFolder() return wildFolder end
function WR.Get(id) local e = WR.entries[id] if e and not e.removed then return e end return nil end
function WR.Remove(id, burst)
	local e = WR.entries[id]
	if not e then return end
	WR.entries[id] = nil
	e.removed = true
	WR.removed[id] = { burst = burst, t = FAKE_T }
	e.model:Destroy()
end
function WR.SetMode(m) WR.mode = m end
function WR.SetTutorialArrows() end
-- the real WildRemove handler calls WildRenderer.Remove through the module table
function WR.Broadcast(id)
	local e = WR.entries[id]
	if e and not e.removed then WR.Remove(id, true) end
end
STUB(Client, "WildRenderer", WR)

local NEXT_ID = 100
local function spawnWild(b)
	NEXT_ID += 1
	local e = { id = NEXT_ID, s = 1, b = b or 1, seed = 1, t0 = 0, half = 3, halfW = 2.4, pos = Vector3.zero, yaw = 0, removed = false }
	local m = Instance.new("Model")
	m.Name = "Wild_" .. e.id
	m:SetAttribute("WildId", e.id)
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Parent = m
	m.PrimaryPart = body
	m.Parent = wildFolder
	e.model = m
	e.part = body
	WR.entries[e.id] = e
	return e
end
local function updateWilds()
	for _, e in pairs(WR.entries) do
		local pos, dir = WildPath.At(e, workspace:GetServerTimeNow())
		e.pos = pos
		e.yaw = math.atan2(-dir.X, -dir.Z)
		e.part.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) * CFrame.Angles(0, e.yaw, 0)
	end
end
SERVICES.RunService.Heartbeat:Connect(updateWilds)

-- UI -----------------------------------------------------------------------------------
local UIST = { cine = false, mode = "base", scope = false, toasts = {}, floats = {}, rolls = 0, rolling = false, startDelay = 0, rollTime = 1.0 }
local binds = {}
local UI = {}
function UI.Bind(n, fn) binds[n] = fn end
function UI.SetCinematic(on) UIST.cine = on end
function UI.SetMode(m) UIST.mode = m end
function UI.SetScope(on) UIST.scope = on end
function UI.Toast(t) table.insert(UIST.toasts, t) end
function UI.Float(_, t) table.insert(UIST.floats, t) end
function UI.SetAim() end
function UI.SetZoom() end
function UI.SetBiome() end
function UI.HitMarker() end
function UI.IsBusy() return UIST.rolling end
function UI.ShowRoll(result, cb)
	UIST.rolls += 1
	UIST.rolling = true
	task.spawn(function()
		if UIST.startDelay > 0 then task.wait(UIST.startDelay) end
		UIST.startedAt = FAKE_T
		binds.RollStage("start", result)
		task.wait(UIST.rollTime)
		binds.RollStage("done", result)
		UIST.rolling = false
		cb()
	end)
end
STUB(Client, "UI", UI)
STUB(Client, "EggShow", { Current = nil })

MODULE(Client, "BulletCam", "BulletCam")
MODULE(Client, "GunDrop", "GunDrop") -- v16 (the test character has no joints: straight to the scope)
MODULE(Client, "ModeController", "ModeController")
MODULE(Client, "Cinematic", "Cinematic")

WildPath = require(SHARED.WildPath)
local Config = require(SHARED.Config)
Config.ScopeTravel.auto = false -- A..O shoot in biome 1 from the lane head; the v17 automatic flight is tested in P
local BulletCam = require(Client.BulletCam)
local MC = require(Client.ModeController)
local Cin = require(Client.Cinematic)
local UIS = SERVICES.UserInputService

function INVOKE(name, id)
	if name ~= "Shoot" then return { ok = true } end
	INVOKES += 1
	local cfg = SERVER
	if cfg.broadcastAt then
		task.delay(cfg.broadcastAt, WR.Broadcast, id)
	end
	task.wait(cfg.delay)
	if cfg.kind == "error" then error("server exploded") end
	if cfg.kind == "ok" then
		if cfg.broadcast then WR.Broadcast(id) end
		return { ok = true, s = 1, wildId = id, dice = { 1, 2 }, pet = { s = 1, m = 1, z = 1 }, odds = 10 }
	end
	return { ok = false, reason = cfg.kind, need = 50 }
end

-- character -------------------------------------------------------------------------------
local function makeChar(at)
	local char = Instance.new("Model")
	char.Name = "Tester"
	local hum = Instance.new("Humanoid")
	hum.Name = "Humanoid"
	hum.Health = 100
	hum.RigType = Enum.HumanoidRigType.R6
	hum.WalkSpeed, hum.JumpPower, hum.JumpHeight, hum.HipHeight = 16, 50, 7.2, 2
	hum.Parent = char
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(2, 2, 1)
	hrp.CFrame = at or CFrame.new(0, 15, 4)
	hrp.Parent = char
	char.PrimaryPart = hrp
	char.Parent = workspace
	return char, hum, hrp
end
local CHAR, HUM, HRP = makeChar()
LOCAL_PLAYER.Character = CHAR
LOCAL_PLAYER:SetAttribute("PlotIndex", 1)

MC.Init()
Cin.Init()
RUN(0.2)

local cam = workspace.CurrentCamera
local function inputBegan(utype, key)
	UIS.InputBegan:Fire({ UserInputType = utype, KeyCode = key or Enum.KeyCode.Unknown, Position = Vector3.zero, Delta = Vector3.zero }, false)
end

local function enterSnipe()
	HRP.CFrame = CFrame.new(0, 15, 4)
	MC.SetMode("snipe")
	RUN(1.6) -- gun drop intro -> scope
	RUN(0.6)
	check(MC.GetMode() == "snipe", "entered snipe (mode=" .. MC.GetMode() .. ")")
end

local function countBulletParts()
	return workspace:FindFirstChild("ClientBulletCam") ~= nil
end

local HIT = nil -- wild entry the centre ray hits
RAYCAST = function(o, d, p)
	if HIT and p and p.FilterType == Enum.RaycastFilterType.Include and p.FilterDescendantsInstances
		and p.FilterDescendantsInstances[1] == wildFolder and not HIT.removed then
		return { Instance = HIT.part, Position = HIT.pos + Vector3.new(0, 3, 0) + (o - HIT.pos).Unit * 1.2, Normal = Vector3.yAxis }
	end
	return nil
end

-- puts a fresh wild into the open lane (WildPath time search) at roughly `dist` studs from the scope camera
local function freshWild(b)
	local e = spawnWild(b)
	-- advance time until it is walking in the open lane, not near a wall
	for _ = 1, 4000 do
		local pos, _, moving = WildPath.At(e, workspace:GetServerTimeNow())
		if moving and math.abs(pos.X) < 12 then break end
		FRAME(1 / 30)
	end
	updateWilds()
	return e
end

local function scopeOK(label, busy)
	FRAME(1 / 60) -- ModeController re-locks the mouse on its next frame
	check(MC.GetMode() == "snipe", label .. ": mode snipe")
	check(MC.IsCinematic() == false, label .. ": cinematic released")
	check(UIST.cine == false, label .. ": HUD cinematic off (scope / header back)")
	check(UIST.scope == SCOPE_FLAG, label .. ": scope overlay state back")
	if busy then
		-- a roll overlay is up (UI busy): the scope keeps the cursor free, like before v12
		check(UIS.MouseBehavior == Enum.MouseBehavior.Default and UIS.MouseIconEnabled == true, label .. ": cursor free while the UI is busy")
	else
		check(UIS.MouseBehavior == Enum.MouseBehavior.LockCenter, label .. ": mouse re-locked (" .. tostring(UIS.MouseBehavior) .. ")")
		check(UIS.MouseIconEnabled == false, label .. ": mouse icon hidden again (scope)")
	end
	check(RENDER_BINDS.SFM_BulletCam == nil, label .. ": bullet cam render step unbound")
	check(RENDER_BINDS.SFM_ModeCamera ~= nil, label .. ": scope camera render step bound")
	check(not countBulletParts(), label .. ": bullet parts destroyed")
	check(LOCAL_PLAYER.PlayerGui:FindFirstChild("SFM_BulletCam") == nil, label .. ": overlay destroyed")
	check(BulletCam.Active() == false, label .. ": BulletCam inactive")
	check((FX.loops.bullet_whoosh or 0) == 0, label .. ": whoosh loop off")
	check(cam.CameraType == Enum.CameraType.Scriptable, label .. ": camera scriptable (scope)")
	check(math.abs(cam.CFrame.Position.Z - SCOPE_POS.Z) < 3 and math.abs(cam.CFrame.Position.Y - SCOPE_POS.Y) < 3, label .. ": camera back at the scope " .. tostring(cam.CFrame.Position) .. " vs " .. tostring(SCOPE_POS))
	check(math.abs(cam.FieldOfView - SCOPE_FOV) < 0.5, label .. ": FOV restored " .. cam.FieldOfView .. " vs " .. SCOPE_FOV)
end

local function baseOK(label)
	check(MC.GetMode() == "base", label .. ": mode base")
	check(MC.IsCinematic() == false, label .. ": cinematic released")
	check(UIST.cine == false, label .. ": HUD cinematic off")
	check(UIS.MouseBehavior == Enum.MouseBehavior.Default, label .. ": mouse free")
	check(UIS.MouseIconEnabled == true, label .. ": mouse icon visible")
	check(RENDER_BINDS.SFM_BulletCam == nil and RENDER_BINDS.SFM_ModeCamera == nil and RENDER_BINDS.SFM_Cinematic == nil,
		label .. ": no render steps left")
	check(not countBulletParts(), label .. ": bullet parts destroyed")
	check(LOCAL_PLAYER.PlayerGui:FindFirstChild("SFM_BulletCam") == nil, label .. ": overlay destroyed")
	check(BulletCam.Active() == false, label .. ": BulletCam inactive")
	check(cam.CameraType == Enum.CameraType.Custom, label .. ": camera custom")
	check((FX.loops.bullet_whoosh or 0) == 0, label .. ": whoosh off")
end

-- wrapped Remove must pass other ids straight through (hold released)
local function holdReleased(label, e)
	check(BulletCam.Active() == false, label .. ": no session")
	-- a fresh wild removed through the (wrapped) API goes away immediately
	local x = spawnWild()
	WR.Remove(x.id, false)
	check(WR.entries[x.id] == nil, label .. ": Remove passes through for other ids")
	if e then
		WR.Remove(e.id, false)
		check(WR.entries[e.id] == nil, label .. ": shot wild not held any more")
	end
end

-- fires a shot, steps frames until the bullet cam ends or `maxT`; returns a timeline
local function shoot(opts)
	opts = opts or {}
	local e = freshWild(opts.biome)
	HIT = e
	SCOPE_POS = cam.CFrame.Position
	SCOPE_FOV = cam.FieldOfView
	SCOPE_FLAG = UIST.scope
	UIST.toasts, UIST.floats = {}, {}
	local tl = { t0 = FAKE_T, maxDist = 0, impactAt = nil, resolvedAt = nil, phases = {}, e = e, jumps = 0, prevPos = cam.CFrame.Position }
	binds.Shoot() -- HUD SHOOT button -> tapShoot
	tl.active = BulletCam.Active()
	tl.dist = (e.pos + Vector3.new(0, 3, 0) - SCOPE_POS).Magnitude
	local lastPhase = nil
	local maxStep = 0
	for i = 1, math.floor((opts.maxT or 8) * 60) do
		if opts.onFrame then opts.onFrame(FAKE_T - tl.t0, tl) end
		FRAME(1 / 60)
		local ph = BulletCam.Phase()
		if ph ~= lastPhase then
			table.insert(tl.phases, string.format("%s@%.2f", tostring(ph), FAKE_T - tl.t0))
			if ph == "impact" then
				tl.impactAt = FAKE_T - tl.t0
				local ip = BulletCam.ImpactPos()
				local body = e.pos + Vector3.new(0, 3, 0)
				tl.impactErr = ip and (ip - body).Magnitude or 99
				check(tl.impactErr < 2.5, "bullet lands on the (walking) monster: " .. string.format("%.2f", tl.impactErr))
				tl.camAtImpact = (cam.CFrame.Position - body).Magnitude
				check(tl.camAtImpact < 14, "camera is right at the monster on impact: " .. string.format("%.1f", tl.camAtImpact))
			end
			lastPhase = ph
		end
		if ph == "flight" then
			check(e.removed == false, "wild stays visible during the flight (held)")
			tl.flightFrames = (tl.flightFrames or 0) + 1
		end
		local p = cam.CFrame.Position
		if (ph == "impact" or ph == "hold") and tl.prevLook then
			local lv = cam.CFrame.LookVector
			local ang = math.deg(math.acos(math.clamp(lv:Dot(tl.prevLook), -1, 1)))
			local up = cam.CFrame.UpVector
			local rollD = math.deg(math.acos(math.clamp(up:Dot(tl.prevUp), -1, 1)))
			tl.holdTurn = math.max(tl.holdTurn or 0, ang)
			tl.holdRoll = math.max(tl.holdRoll or 0, rollD)
			tl.holdStep = math.max(tl.holdStep or 0, (p - tl.prevPos).Magnitude)
		end
		if ph == "flight" and tl.prevLook then
			local lv = cam.CFrame.LookVector
			tl.flightTurn = math.max(tl.flightTurn or 0, math.deg(math.acos(math.clamp(lv:Dot(tl.prevLook), -1, 1))))
		end
		tl.prevLook = cam.CFrame.LookVector
		tl.prevUp = cam.CFrame.UpVector
		local stepD = (p - tl.prevPos).Magnitude
		if stepD > maxStep and ph ~= "flight" and ph ~= "return" and lastPhase ~= nil then maxStep = stepD end
		tl.prevPos = p
		tl.maxDist = math.max(tl.maxDist, (p - SCOPE_POS).Magnitude)
		if ph and not tl.seenCine then
			tl.seenCine = true
			check(MC.IsCinematic() and UIST.cine, "HUD hidden / cinematic on during the bullet cam")
			check(UIS.MouseBehavior == Enum.MouseBehavior.Default, "mouse unlocked during the bullet cam")
			check(UIS.MouseIconEnabled == false, "mouse icon hidden during the flight")
			check(LOCAL_PLAYER.PlayerGui:FindFirstChild("SFM_BulletCam") ~= nil, "letterbox overlay shown")
			check(countBulletParts(), "bullet parts exist during the flight")
		end
		if ph == nil and lastPhase == nil and (FAKE_T - tl.t0) > 0.05 and not opts.keepGoing then
			tl.endAt = FAKE_T - tl.t0
			break
		end
	end
	tl.maxHoldStep = maxStep
	return tl
end

local function report(name, tl)
	if tl.holdTurn then
		print(string.format("   %s: hold max turn %.1f deg/frame, max up-vector change %.1f deg/frame, max step %.2f; flight max turn %.1f deg/frame",
			name, tl.holdTurn, tl.holdRoll, tl.holdStep, tl.flightTurn or -1))
		-- (the impact shake jitters up to ~2.4 deg per frame by design; a skip is a deliberate cut to the impact)
		if not tl.skipped then
			check(tl.holdTurn < 6 and tl.holdRoll < 6 and tl.holdStep < 1, name .. ": impact / hold camera has no jumps")
		end
	end
	print(string.format("%-22s dist %4.0f (T %.2f) impact %.2fs end %s phases %s maxCamDist %.0f", name, tl.dist or 0, BulletCam.FlightTime(tl.dist or 0), tl.impactAt or -1, tl.endAt and string.format("%.2f", tl.endAt) or "-", table.concat(tl.phases, " "), tl.maxDist))
end

-------------------------------------------------------------------------------------------
-- timing table
print("FLIGHT TIMES: 20=" .. BulletCam.FlightTime(20) .. " 50=" .. BulletCam.FlightTime(50) .. " 100=" .. BulletCam.FlightTime(100)
	.. " 150=" .. BulletCam.FlightTime(150) .. " 250=" .. BulletCam.FlightTime(250) .. " 600=" .. BulletCam.FlightTime(600))

enterSnipe()
check(UIS.MouseBehavior == Enum.MouseBehavior.LockCenter, "scope: mouse locked before the shot")
local inputConns0 = UIS.InputBegan:Count()
local rsConns0 = SERVICES.RunService.RenderStepped:Count()

-- A: catch (server answers fast, our own WildRemove arrives mid-flight) --------------------------------
SERVER = { kind = "ok", delay = 0.15, broadcast = true }
do
	local seamless = { maxJump = 0 }
	local prevCam, handed = nil, false
	local tl = shoot({ maxT = 6, keepGoing = true, onFrame = function(t, tl)
		local p = cam.CFrame.Position
		if prevCam and Cin.Active() and not handed then
			handed = true
			seamless.handJump = (p - prevCam).Magnitude
			seamless.handAt = t
			seamless.prevLook = cam.CFrame.LookVector
		end
		if handed and t < seamless.handAt + 1.3 and Cin.Active() then
			local lh = MC.LastHit()
			if lh then
				local d = Vector3.new(p.X - lh.pos.X, 0, p.Z - lh.pos.Z).Magnitude
				seamless.minR = math.min(seamless.minR or 1e9, d)
			end
			seamless.maxStep = math.max(seamless.maxStep or 0, (p - prevCam).Magnitude)
			local lv = cam.CFrame.LookVector
			local ang = math.deg(math.acos(math.clamp(lv:Dot(seamless.prevLook), -1, 1)))
			seamless.maxTurn = math.max(seamless.maxTurn or 0, ang)
			seamless.prevLook = lv
			seamless.lastPos = p
		end
		prevCam = p
	end })
	report("A catch", tl)
	check(tl.active, "A: bullet cam started")
	check(tl.impactAt ~= nil, "A: impact reached")
	check(WR.removed[tl.e.id] ~= nil, "A: wild removed after the resolve")
	check(WR.removed[tl.e.id] and WR.removed[tl.e.id].t >= tl.t0 + (tl.impactAt or 99), "A: removal deferred until after the impact")
	check(handed, "A: catch cinematic took over")
	print(string.format("A: hand-off at %.2fs, camera jump at hand-off %.3f studs", seamless.handAt or -1, seamless.handJump or -1))
	check((seamless.handJump or 99) < 0.5, "A: no jump cut at the hand-off")
	print(string.format("A: orbit min horizontal distance to the monster %.1f, max camera step %.2f studs/frame, max turn %.1f deg/frame",
		seamless.minR or -1, seamless.maxStep or -1, seamless.maxTurn or -1))
	check((seamless.minR or 0) > 3.5, "A: the hand-off orbit never flies through the monster")
	check((seamless.maxStep or 99) < 1.5 and (seamless.maxTurn or 99) < 8, "A: hand-off orbit is smooth")
	check(UIST.rolls == 1, "A: ShowRoll once")
	check(MC.GetMode() == "base", "A: ReturnToPlot after the roll")
	baseOK("A")
	holdReleased("A", nil)
	local lh = MC.LastHit()
	check(lh and (lh.pos - tl.e.pos).Magnitude < 4, "A: vortex centre = monster position at the impact")
end

-- B: GONE (someone else caught it mid-flight) -----------------------------------------------------------
enterSnipe()
SERVER = { kind = "GONE", delay = 0.2, broadcastAt = 0.1 }
do
	local tl = shoot({ maxT = 6 })
	report("B GONE", tl)
	check(table.find(UIST.floats, "TOO SLOW!") ~= nil, "B: TOO SLOW! float")
	check(WR.removed[tl.e.id] ~= nil and WR.removed[tl.e.id].t >= tl.t0 + tl.impactAt, "B: other player's catch pops it after the impact")
	scopeOK("B")
	holdReleased("B", nil)
end

-- C: MAX_RANGE -------------------------------------------------------------------------------------------
SERVER = { kind = "MAX_RANGE", delay = 0.1 }
do
	RUN(0.5)
	local tl = shoot({ maxT = 6 })
	report("C MAX_RANGE", tl)
	check(table.find(UIST.floats, "TOO FAR!") ~= nil, "C: TOO FAR! float")
	check(WR.entries[tl.e.id] ~= nil, "C: wild stays")
	scopeOK("C")
	holdReleased("C", tl.e)
end

-- D: COOLDOWN (silent) ----------------------------------------------------------------------------------------
SERVER = { kind = "COOLDOWN", delay = 0.05 }
do
	RUN(0.5)
	local tl = shoot({ maxT = 6 })
	report("D COOLDOWN", tl)
	check(#UIST.floats == 0 and #UIST.toasts == 0, "D: silent")
	scopeOK("D")
	holdReleased("D", tl.e)
end

-- E: RF error -------------------------------------------------------------------------------------------------
SERVER = { kind = "error", delay = 0.05 }
do
	RUN(0.5)
	local tl = shoot({ maxT = 6 })
	report("E error", tl)
	check(table.find(UIST.toasts, "Connection hiccup - try again!") ~= nil, "E: hiccup toast")
	scopeOK("E")
	holdReleased("E", tl.e)
end

-- F: no answer for 5 s -> back to the scope after 3 s hold; the late catch still plays ------------------------------
SERVER = { kind = "ok", delay = 5, broadcast = true }
do
	RUN(0.5)
	local tl = shoot({ maxT = 8 })
	report("F timeout", tl)
	check(tl.endAt and tl.endAt > (tl.impactAt or 0) + 3 and tl.endAt < (tl.impactAt or 0) + 4.2, "F: returned ~3.3 s after the impact")
	scopeOK("F (before the late answer)")
	RUN(2.2) -- late ok -> roll -> ReturnToPlot
	check(UIST.rolls == 2, "F: late catch still shows the roll")
	RUN(1.5)
	baseOK("F late catch")
	holdReleased("F", nil)
end

-- G: skip (click) during the flight -----------------------------------------------------------------------------
enterSnipe()
SERVER = { kind = "MAX_RANGE", delay = 0.1 }
do
	local clickAt = nil
	local tl = shoot({ maxT = 6, onFrame = function(t, tl)
		if t > 0.15 and not clickAt then
			clickAt = t
			tl.skipped = true
			inputBegan(Enum.UserInputType.MouseButton1)
		end
	end })
	report("G skip", tl)
	check(tl.impactAt and tl.impactAt <= 0.2, "G: click skipped to the impact (" .. tostring(tl.impactAt) .. ")")
	scopeOK("G")
end

-- G2: the click that fires never skips; Space skips -----------------------------------------------------------
SERVER = { kind = "COOLDOWN", delay = 0.05 }
do
	RUN(0.5)
	local tl = shoot({ maxT = 6, onFrame = function(t, tl)
		if t > 0.2 and t < 0.22 then
			tl.skipped = true
			-- Space goes through the movement sink (CAS) like in the game
			local fn = CAS_BINDS.SFMBlockMove
			if fn then fn("SFMBlockMove", Enum.UserInputState.Begin, { KeyCode = Enum.KeyCode.Space }) end
		end
	end })
	report("G2 Space skip", tl)
	check(tl.impactAt and tl.impactAt <= 0.25, "G2: Space skipped to the impact")
	scopeOK("G2")
end

-- H: Q (leave) during the flight; the catch answer still plays its roll -------------------------------------------
SERVER = { kind = "ok", delay = 0.6, broadcast = true }
do
	RUN(0.5)
	local tl = shoot({ maxT = 4, keepGoing = true, onFrame = function(t)
		if t > 0.25 and t < 0.27 then
			inputBegan(Enum.UserInputType.Keyboard, Enum.KeyCode.Q)
		end
		if t > 0.3 and t < 0.32 then
			check(MC.GetMode() == "base", "H: left snipe")
			check(BulletCam.Active() == false, "H: bullet cam aborted")
			check(not countBulletParts(), "H: bullet destroyed on leave")
			check(MC.IsCinematic() == false and UIST.cine == false, "H: cinematic / HUD released on leave")
			check(UIS.MouseIconEnabled == true and UIS.MouseBehavior == Enum.MouseBehavior.Default, "H: mouse restored on leave")
		end
	end })
	report("H leave (Q)", tl)
	check(UIST.rolls == 3, "H: catch roll still shown after leaving")
	baseOK("H")
	holdReleased("H", nil)
end

-- I: death during the flight ---------------------------------------------------------------------------------------
enterSnipe()
SERVER = { kind = "MAX_RANGE", delay = 0.1 }
do
	local tl = shoot({ maxT = 3, keepGoing = true, onFrame = function(t)
		if t > 0.2 and t < 0.22 then
			HUM.Health = 0
			HUM.Died:Fire()
		end
	end })
	report("I death", tl)
	baseOK("I")
	holdReleased("I", tl.e)
	HUM.Health = 100
end

-- J: respawn during the hold (new character) ---------------------------------------------------------------------------
enterSnipe()
SERVER = { kind = "MAX_RANGE", delay = 2.5 }
do
	local tl = shoot({ maxT = 4, keepGoing = true, onFrame = function(t, tl)
		if tl.impactAt and t > tl.impactAt + 0.5 and not tl.respawned then
			tl.respawned = true
			local c2, h2, r2 = makeChar(CFrame.new(0, 15, 80))
			CHAR, HUM, HRP = c2, h2, r2
			LOCAL_PLAYER.Character = c2
			LOCAL_PLAYER.CharacterAdded:Fire(c2)
		end
	end })
	report("J respawn", tl)
	baseOK("J")
	holdReleased("J", tl.e)
end

-- K: miss -> plain tracer, camera stays in the scope -----------------------------------------------------------------
enterSnipe()
do
	HIT = nil
	local before = cam.CFrame.Position
	local b0 = FX.bullets
	binds.Shoot()
	check(BulletCam.Active() == false, "K: no bullet cam on a miss")
	RUN(0.5)
	check(FX.bullets == b0 + 1, "K: plain bullet tracer")
	check((cam.CFrame.Position - before).Magnitude < 0.5, "K: camera did not move")
	-- v28 the kick: up, and exactly back on the line before the next shot may leave; the lean never moves the crosshair
	local look, fov = cam.CFrame.LookVector, cam.FieldOfView
	RUN(0.5)
	local fired, maxUp, maxDown, free = FAKE_T, 0, 0, nil
	binds.Shoot()
	for _ = 1, 40 do
		FRAME(1 / 60)
		local d = cam.CFrame.LookVector.Y - look.Y
		maxUp, maxDown = math.max(maxUp, d), math.min(maxDown, d)
		if FAKE_T - fired >= Config.ShotCooldown - 1e-6 then
			check((cam.CFrame.LookVector - look).Magnitude < 1e-6, "K: crosshair back on its line when the next shot is allowed")
			check(math.abs(cam.FieldOfView - fov) < 1e-6, "K: zoom back")
		end
	end
	print(string.format("   K kick: %.2f deg up, %.2f deg down", math.deg(maxUp), math.deg(maxDown)))
	check(math.deg(maxUp) > 0.8 and maxDown < 0, "K: the kick is there, with tension and overshoot")
	check(MC.IsCinematic() == false, "K: no cinematic")
end

-- K2: the monster is thrown back by the hit, stands still during the hit stop and is back on its path afterwards ---------
SERVER = { kind = "MAX_RANGE", delay = 0.1 }
do
	RUN(0.5)
	local still, away, prev, seen, e = 0, 0, nil, nil, nil
	-- (what is on screen: after the render steps, before the wilds are posed again)
	local conn = SERVICES.RunService.RenderStepped:Connect(function()
		local ph = BulletCam.Phase()
		if not e then return end
		local c = e.part.CFrame.p
		if ph == "impact" and seen == "impact" then still = math.max(still, (c - prev).Magnitude) end
		if ph == "hold" then away = math.max(away, (c - (e.pos + Vector3.new(0, 3, 0))).Magnitude) end
		prev, seen = c, ph
	end)
	local tl = shoot({ maxT = 6, onFrame = function(_, tl) e = tl.e end })
	conn.Disconnect()
	print(string.format("   K2 knock: %.3f studs in the hit stop, thrown %.1f studs", still, away))
	check(still < 0.02, "K2: it stands still during the hit stop")
	check(away > 1 and away < 6, "K2: thrown back")
	RUN(0.3)
	check((tl.e.part.CFrame.p - (tl.e.pos + Vector3.new(0, 3, 0))).Magnitude < 1e-6, "K2: back on its path")
	scopeOK("K2")
end

-- L: catch while the roll queue is busy (Cinematic starts late) -> bullet cam gives the camera back after 2.5 s --------
SERVER = { kind = "ok", delay = 0.1, broadcast = true }
do
	RUN(0.5)
	UIST.startDelay = 4
	local tl = shoot({ maxT = 5 })
	report("L late cinematic", tl)
	check(tl.endAt and tl.endAt < 4, "L: camera returned before the late cinematic")
	scopeOK("L (waiting for the queued roll)", true)
	RUN(1.5) -- cinematic starts (hard cut, no hand-off), roll, ReturnToPlot
	check(UIST.rolls == 4, "L: roll shown")
	RUN(1.2)
	baseOK("L")
	UIST.startDelay = 0
end

-- M: ReturnToPlot called during the flight (external) ------------------------------------------------------------------
enterSnipe()
SERVER = { kind = "MAX_RANGE", delay = 0.1 }
do
	local tl = shoot({ maxT = 3, keepGoing = true, onFrame = function(t)
		if t > 0.2 and t < 0.22 then MC.ReturnToPlot() end
	end })
	report("M ReturnToPlot", tl)
	baseOK("M")
	holdReleased("M", tl.e)
end

-- N: rapid re-shot attempts during the flight never start a 2nd bullet cam / RF -----------------------------------------
enterSnipe()
SERVER = { kind = "MAX_RANGE", delay = 0.1 }
do
	local inv0 = INVOKES
	local tl = shoot({ maxT = 6, onFrame = function(t)
		if t > 0.5 and t < 0.6 then binds.Shoot() end -- skips (not a new shot)
	end })
	check(INVOKES == inv0 + 1, "N: only one Shoot RF")
	scopeOK("N")
	RUN(0.5)
	-- the next shot works normally afterwards
	local tl2 = shoot({ maxT = 6 })
	check(tl2.active and tl2.impactAt ~= nil, "N: next shot plays the bullet cam again")
	scopeOK("N2")
end

-- O: long shot (biome 3) -> ~1.2 s flight with slow motion ------------------------------------------------------
SERVER = { kind = "MAX_RANGE", delay = 0.1 }
do
	RUN(0.5)
	local tl = shoot({ maxT = 6, biome = 3 })
	report("O long shot", tl)
	check(tl.impactAt and math.abs(tl.impactAt - BulletCam.FlightTime(tl.dist)) < 0.1, "O: flight time matches the table")
	scopeOK("O")
end

-- P: v17 aiming flies the scope to the furthest biome in range ------------------------------------------------------------
MC.SetMode("base")
RUN(0.5)
Config.ScopeTravel.auto = true
for _, b in ipairs({ 1, 2, 5, 12, 18 }) do
	STORE_RANGE = Config.RangeNeeded(b) -- exactly enough for biome b, not for b + 1
	local near, far = Config.BiomeZ(b)
	HRP.CFrame = CFrame.new(0, 15, 4)
	MC.SetMode("snipe")
	RUN(1.6)
	local last, worst, back = cam.CFrame.Position.Z, 0, 0
	for _ = 1, 150 do
		FRAME(1 / 60)
		local z = cam.CFrame.Position.Z
		worst = math.max(worst, math.abs(z - last))
		back = math.max(back, z - last)
		last = z
	end
	local want = math.min(near + 14, -3)
	check(math.abs(last - want) < 2, "P" .. b .. ": scope stops just before the furthest biome in range (z " .. math.floor(last) .. ", want " .. want .. ")")
	check(last > far, "P" .. b .. ": never past the range")
	check(back < 0.5, "P" .. b .. ": the flight does not swing back (" .. back .. ")")
	print(string.format("   P biome %d: camera z %.0f, fastest %.1f studs/frame", b, last, worst))
	if b == 5 then
		SERVER = { kind = "MAX_RANGE", delay = 0.1 }
		local tl = shoot({ maxT = 6, biome = 5 })
		check(tl.active and tl.impactAt ~= nil, "P5: a shot in the far biome plays the bullet cam")
		scopeOK("P5")
		binds.ZoomSet(0) -- the player can still go back by hand
		RUN(2.5)
		check(math.abs(cam.CFrame.Position.Z + 3) < 2, "P5: zooming out by hand works and is not overruled (z " .. cam.CFrame.Position.Z .. ")")
	end
	MC.SetMode("base")
	RUN(0.5)
end
do -- shot while the scope is still flying out
	STORE_RANGE = Config.RangeNeeded(12)
	SERVER = { kind = "MAX_RANGE", delay = 0.1 }
	HRP.CFrame = CFrame.new(0, 15, 4)
	MC.SetMode("snipe")
	for _ = 1, 400 do FRAME(1 / 60) if cam.CFrame.Position.Z < -250 and MC.GetMode() == "snipe" then break end end
	check(cam.CFrame.Position.Z < -250 and cam.CFrame.Position.Z > -1100, "P: caught the scope in flight")
	local tl = shoot({ maxT = 6, biome = 12 })
	RUN(3)
	check(MC.GetMode() == "snipe" and not MC.IsCinematic() and not BulletCam.Active(), "P: in-flight shot ends back in the scope")
	check(math.abs(cam.CFrame.Position.Z - (Config.BiomeZ(12) + 14)) < 3, "P: the flight finishes after an in-flight shot (z " .. cam.CFrame.Position.Z .. ")")
end
STORE_RANGE = 1e12

-- leaks -------------------------------------------------------------------------------------------------------------
MC.SetMode("base")
RUN(0.5)
check(UIS.InputBegan:Count() == inputConns0, "no input connections leaked (" .. UIS.InputBegan:Count() .. " vs " .. inputConns0 .. ")")
check(SERVICES.RunService.RenderStepped:Count() == rsConns0, "no RenderStepped connections leaked")
local live = 0
for _, o in ipairs(ALL_INST) do
	if o.Name == "ClientBulletCam" and not rawget(o, "_destroyed") then live += 1 end
end
check(live == 0, "no bullet folders alive (" .. live .. ")")
check(#TASK_ERRORS == 0, "no task errors")
print(string.format("RESULT: %d passed, %d failed, warns=%d", PASSES, FAILS, WARNS or 0))
