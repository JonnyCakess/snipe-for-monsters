-- Snipe for Monsters :: cheap pen monsters far away (v16, client only). Six full pens are 108 monsters, all of them
-- closer than the 250 studs at which the engine itself starts to simplify meshes. Two times a second this
--   * shows the low-triangle version (MonsterMeshes "Far", only in packs made with FAR=...) of every pet that is small
--     on screen, or not among the FULL_MAX nearest ones,
--   * switches particles, lights and shadows of pets beyond FX_DIST / SHADOW_DIST off.
-- The server owns and moves the models; only looks are changed here. Two limits everywhere, so nothing flickers.
-- v28 LIFE: the server sends one stiff pose of the Root 15 times a second. For the nearest pets on screen every frame draws the
-- body instead: the same way, made smooth, with the walk of its species (MonsterMotion), leaning into turns, and standing ones
-- breathe, look round, twitch, stomp, lunge, and turn to a player who comes close. Only the Weld Root -> Body (C0) and the size
-- of the mesh are written, on this client; the Root with its prompt and name tag stays where the server has it. Block monsters
-- keep the server's pose.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PenLod = {}
local EVERY = 0.5
local FULL_MAX = 30 -- full meshes at once
local ALWAYS_FULL = 55 -- studs
local SMALL = 0.06 -- part of the screen height
local FX_DIST, SHADOW_DIST = 110, 130
local SLACK = 1.12
local LIVE_MAX = { FULL = 20, LITE = 8, OFF = 0 }
local LIVE_DIST = 95 -- studs
local HALF_RATE = 34 -- studs: from here on every 2nd frame
local NEAR_ME, NEAR_LET = 12, 15 -- studs from its body: it turns to you / forgets you
local SNAP = 8 -- studs: moved further than this at once = put there, not walked

local recs: { [Instance]: any } = {}
local stats = { pets = 0, low = 0, live = 0 }
local MM: any = nil
local Motion: any = nil
local Rig: any = nil
local Config: any = nil
local FxTier: any = nil
local live: { any } = {} -- pets drawn by this script now
local calm = false -- (Reduced Motion)

local function record(model: Instance): any
	local root = (model :: Model).PrimaryPart
	if not root then
		return nil -- not completely replicated yet
	end
	local r: any = { model = model, root = root, h = tonumber(model:GetAttribute("MeshH")) or 7, rig = MM.FarRig(model), fx = {}, casters = {}, fxOn = true, shadow = true }
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Light") then
			table.insert(r.fx, d)
		elseif d:IsA("BasePart") and d.CastShadow and d.Transparency < 0.99 then
			table.insert(r.casters, d)
		end
	end
	return r
end

local function yawOf(v: Vector3): number
	return math.atan2(-v.X, -v.Z)
end
local function turnTo(a: number, b: number): number -- shortest way
	return (b - a + math.pi) % (2 * math.pi) - math.pi
end

-- what is needed to draw a mesh pet; false = leave it to the server
local function buildLife(model: any, r: any): any
	local body = model:FindFirstChild("Body")
	local weld = body and body:FindFirstChild("BodyWeld")
	if not Motion or model:GetAttribute("IsMesh") ~= true or not weld or weld.Part0 ~= r.root then
		return false
	end
	local s = tonumber(model:GetAttribute("Species")) or 1
	local ok, k = pcall(function()
		return model:GetScale()
	end)
	k = if ok and type(k) == "number" then k else 1
	local h, w, d = r.h * k, (tonumber(model:GetAttribute("MeshW")) or 5) * k, (tonumber(model:GetAttribute("MeshD")) or 5) * k
	local feet = r.root.PivotOffset
	local rest = feet:Inverse() * weld.C0 * weld.C1:Inverse()
	local skins, extra = {}, false
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and p ~= r.root then
			if p:GetAttribute("MeshSkin") or p:GetAttribute("FarT") ~= nil or p.Name == "MutationSkin" then
				local rel = body.CFrame:ToObjectSpace(p.CFrame)
				local c = rest * rel
				table.insert(skins, { part = p, size = p.Size, y = Vector3.new(c.RightVector.Y ^ 2, c.UpVector.Y ^ 2, c.LookVector.Y ^ 2) })
				extra = extra or rel.Position.Magnitude > 0.3 -- (made of several pieces)
			elseif p.Transparency < 0.99 then
				extra = true -- crown, belt: they hang on the body and don't squash with it
			end
		end
	end
	local seed = (tonumber(string.match(model.Name, "%d+")) or 1) * 131 + math.floor(math.abs(r.root.Position.X) / 37) * 17 + s
	local m = Motion.New(s, (Config.Species[s] or {}).feat, seed, h, w / 2, d / 2, 0.8)
	-- PROJECT TITAN: a mesh with bones walks on its legs
	local bones = if Rig then Rig.From(body, rest, s) else nil
	if bones then
		Rig.Tune(bones, m)
		-- crown and halo go with the head (only here: the server knows no poses)
		if bones.head then
			for _, p in ipairs(model:GetChildren()) do
				if p:IsA("BasePart") and (string.sub(p.Name, 1, 5) == "Crown" or p.Name == "Halo") then
					local wc = p:FindFirstChildOfClass("WeldConstraint")
					local at = rest * body.CFrame:ToObjectSpace(p.CFrame)
					local w2 = Instance.new("Weld")
					w2.Part0, w2.Part1 = body, p
					w2.C0 = rest:Inverse() * at
					if wc then
						wc:Destroy()
					end
					w2.Parent = p
					table.insert(bones.hats, { weld = w2, at = at, c0 = w2.C0 })
				end
			end
		end
	end
	return { bones = bones, rest = rest, m = m, weld = weld, c0 = weld.C0, feet = feet.Position, restPos = rest.Position, restRot = rest.Rotation * weld.C1, skins = skins, give = if extra then 0.35 else 1,
		w = 0, sy = 1, walked = 0, amp = 0, speed = 0, rate = 0, nod = 0, face = 0, acc = 0, x = nil :: number? }
end

local function setSize(l: any, sy: number)
	if math.abs(sy - l.sy) < 0.003 and (sy ~= 1 or l.sy == 1) then
		return
	end
	l.sy = sy
	local s2, y2 = 1 / sy, sy * sy
	for _, k in ipairs(l.skins) do
		local y = k.y
		k.part.Size = k.size * Vector3.new(math.sqrt((1 - y.X) * s2 + y.X * y2), math.sqrt((1 - y.Y) * s2 + y.Y * y2), math.sqrt((1 - y.Z) * s2 + y.Z * y2))
	end
end

-- give the body back to the server's pose
local function release(r: any)
	local l = r.life
	if l and l.x then
		l.x, l.w = nil, 0
		pcall(function()
			l.weld.C0 = l.c0
			if l.bones then
				Rig.Rest(l.bones)
				for _, q in ipairs(l.bones.hats) do
					q.weld.C0 = q.c0
				end
			end
			setSize(l, 1)
		end)
	end
end

local function drawPet(r: any, l: any, dt: number, clock: number, me: Vector3?)
	local m = l.m
	local R = r.root.CFrame
	local p, want = R * l.feet, yawOf(R.LookVector)
	local ground = tonumber(Config.Layout.RimY) or p.Y
	if math.abs(p.Y - ground) > 4 then
		ground = p.Y
	end
	if not l.x or math.abs(p.X - l.x) + math.abs(p.Z - l.z) > SNAP then
		l.x, l.z, l.yaw, l.speed, l.rate, l.vx = p.X, p.Z, want, 0, 0, 0
	end
	-- the server's steps made smooth
	local a = 1 - math.exp(-dt * 9)
	local dx, dz = (p.X - l.x) * a, (p.Z - l.z) * a
	l.x += dx
	l.z += dz
	local dy = turnTo(l.yaw, want) * a
	l.yaw += dy
	local moved = math.sqrt(dx * dx + dz * dz)
	local v = moved / math.max(dt, 1e-3)
	local b = 1 - math.exp(-dt * 7)
	local slower = l.speed - v
	l.speed += (v - l.speed) * b
	l.rate += (dy / math.max(dt, 1e-3) - l.rate) * b
	l.nod += (math.clamp(slower * 0.035, -0.1, 0.14) - l.nod) * b -- it stops: the head goes on; it starts: it sits back
	local going = l.speed > 0.7 or (l.bones and math.abs(l.rate) > 0.7) -- (with legs it steps round when it turns on the spot)
	l.amp += ((if going then 1 else 0) - l.amp) * (1 - math.exp(-dt * (if going then 9 else 5)))
	l.walked += moved * (if l.bones then 1 else 1.25) -- (small and slow in the pen: a little more step than way; feet on the ground: exactly the way)
	if l.bones and l.speed <= 0.7 then
		l.walked += math.abs(dy) * 0.6 * math.max(m.hd, m.hw)
	end

	-- somebody close?
	local face = 0
	if me then
		local vx, vz = me.X - l.x, me.Z - l.z
		local d = math.sqrt(vx * vx + vz * vz) - math.min(m.hd, 4)
		if d < (if l.sees then NEAR_LET else NEAR_ME) and math.abs(me.Y - ground) < 9 and d > -2 then
			face = math.clamp(turnTo(l.yaw, math.atan2(-vx, -vz)), -1.25, 1.25) * (1 - l.amp)
			if not l.sees and l.amp < 0.3 then
				l.sees = true
				if clock > (l.nextAct or 0) then
					l.act, l.nextAct = clock + 0.35 + 0.4 * Motion.Hash(clock % 97 + m.o), clock + 9
				end
			end
		else
			l.sees = false
		end
	end
	l.face += (face - l.face) * (1 - math.exp(-dt * 5 / math.max(0.4, m.t.snap * 2)))

	local lift, side, surge, pitch, yaw, roll, sy = 0, 0, 0, 0, 0, 0, 1
	local amp = l.amp
	if amp > 0.02 then
		local k = if calm then 0.5 * amp else amp
		lift, side, surge, pitch, yaw, roll, sy = Motion.Pose(m, l.walked, clock)
		lift, side, surge, pitch, yaw, roll, sy = lift * k, side * k, surge * k * 0.6, pitch * k, yaw * k, roll * k, 1 + (sy - 1) * k
	end
	if amp < 0.98 then
		local k = 1 - amp
		local a1, a2, a3, a4, a5, a6, a7 = Motion.Idle(m, clock, if l.sees then 0 else nil, calm or amp > 0.2 or l.act ~= nil or l.sees)
		lift, side, surge, pitch, yaw, roll, sy = lift + a1 * k, side + a2 * k, surge + a3 * k, pitch + a4 * k, yaw + a5 * k, roll + a6 * k, sy + (a7 - 1) * k
	end
	if l.act and clock >= l.act then
		local t = clock - l.act
		local name = m.t.act
		if t > Motion.ActTime[name] or calm then
			l.act = nil
		else
			local a1, a2, a3, a4, a5, a6, a7 = Motion.Act(m, name, t, m.left)
			local k = 1 - amp
			lift, side, surge, pitch, yaw, roll, sy = lift + a1 * k, side + a2 * k, surge + a3 * k, pitch + a4 * k, yaw + a5 * k, roll + a6 * k, sy + (a7 - 1) * k
		end
	end
	yaw += l.face
	pitch -= l.nod
	roll += math.clamp(l.rate * 0.05 * m.t.turn, -0.17, 0.17) -- into the turn
	sy = 1 + (sy - 1) * l.give
	if r.d > 60 then
		sy = 1
	end
	local T: CFrame
	local q = l.restPos
	local sxz = 1
	if l.bones and not (r.rig and r.rig.on) then
		T = CFrame.new(l.x, ground, l.z) * CFrame.Angles(0, l.yaw, 0)
			* Rig.Pose(l.bones, m, l.walked, clock, amp, lift, side, surge, pitch, yaw, roll, sy, if l.act and clock >= l.act then 0.8 else 0)
		sy = 1
		local head = l.bones.headCF
		if head and r.d < 60 then
			local inv = l.rest:Inverse()
			for _, k in ipairs(l.bones.hats) do
				k.weld.C0 = inv * head * k.at
			end
		end
	else
	lift += Motion.Stand(m, pitch, roll)
	sxz = 1 / math.sqrt(sy)
	local sn, cs = math.sin(l.yaw), math.cos(l.yaw) -- side and surge are along its own heading
	T = CFrame.new(l.x + side * cs - surge * sn, ground + lift, l.z - side * sn - surge * cs) * CFrame.Angles(0, l.yaw + yaw, 0) * CFrame.Angles(pitch, 0, roll)
	end
	local c0 = R:Inverse() * (T * CFrame.new(q.X * sxz, q.Y * sy, q.Z * sxz) * l.restRot)
	if l.w < 1 then
		l.w = math.min(1, l.w + dt * 3)
		c0 = l.c0:Lerp(c0, l.w)
	end
	l.weld.C0 = c0
	setSize(l, sy)
end

local frameNo = 0
function PenLod.Frame(dt: number)
	if #live == 0 then
		return
	end
	frameNo += 1
	local clock = os.clock()
	local me: Vector3? = nil
	pcall(function()
		local char = Players.LocalPlayer and Players.LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		me = hrp and hrp.Position
	end)
	for i, r in ipairs(live) do
		local l = r.life
		l.acc += dt
		if r.d < HALF_RATE or (frameNo + i) % 2 == 0 then
			local t = math.min(l.acc, 0.1)
			l.acc = 0
			if r.root.Parent and l.weld.Parent then
				drawPet(r, l, t, clock, me)
			end
		end
	end
end

function PenLod.Step()
	local cam = workspace.CurrentCamera
	local plots = workspace:FindFirstChild("Plots")
	if not cam or not plots then
		return
	end
	local pos = cam.CFrame.Position
	local tan = math.tan(math.rad(cam.FieldOfView) / 2)
	local list = {}
	for _, plot in ipairs(plots:GetChildren()) do
		local pen = plot:FindFirstChild("PenMonsters")
		for _, m in ipairs(if pen then pen:GetChildren() else {}) do
			local r = recs[m]
			if not r then
				-- (a model that is still arriving is read again next time)
				r = if m:IsA("Model") and #m:GetChildren() >= (m:GetAttribute("PartCount") or 1) - 1 then record(m) else nil
				recs[m] = r
			end
			if r then
				r.d = (r.root.Position - pos).Magnitude
				table.insert(list, r)
			end
		end
	end
	for m in pairs(recs) do
		if not m.Parent then -- (a hatch scene takes the pets out of the world for a while: they keep their record)
			recs[m] = nil
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	stats.pets, stats.low = #list, 0
	local tier = if FxTier then FxTier.Get() else "FULL"
	local maxLive = LIVE_MAX[tier] or LIVE_MAX.FULL
	local look = cam.CFrame.LookVector
	table.clear(live)
	for i, r in ipairs(list) do
		local fx = r.d < FX_DIST * (if r.fxOn then SLACK else 1)
		if fx ~= r.fxOn then
			r.fxOn = fx
			for _, x in ipairs(r.fx) do
				x.Enabled = fx
			end
		end
		local shadow = r.d < SHADOW_DIST * (if r.shadow then SLACK else 1)
		if shadow ~= r.shadow then
			r.shadow = shadow
			for _, p in ipairs(r.casters) do
				p.CastShadow = shadow
			end
		end
		local seen = r.d < 25 or (r.root.Position - pos):Dot(look) > -5
		if seen and #live < maxLive and r.d < LIVE_DIST * (if r.live then SLACK else 1) then
			if r.life == nil then
				r.life = buildLife(r.model, r)
			end
			r.live = r.life ~= false
			if r.live then
				table.insert(live, r)
			end
		elseif r.live then
			r.live = false
			release(r)
		end
		if r.rig then
			local on = r.rig.on
			local k = if on then 1 else SLACK -- (stays full a little longer than it takes to become full)
			local frac = r.h / (2 * math.max(r.d, 1) * tan)
			local low = r.d > ALWAYS_FULL * k and (frac < SMALL / k or i > FULL_MAX * k)
			MM.ShowFar(r.rig, low)
			if low then
				stats.low += 1
			end
		end
	end
end

function PenLod.Stats(): any
	stats.live = #live
	return stats
end

function PenLod.Init()
	MM = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MonsterMeshes"))
	Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
	pcall(function()
		Motion = require(script.Parent:FindFirstChild("MonsterMotion") :: ModuleScript)
	end)
	pcall(function()
		Rig = require(script.Parent:FindFirstChild("CreatureRig") :: ModuleScript)
	end)
	pcall(function()
		FxTier = require(script.Parent:FindFirstChild("FxTier") :: ModuleScript)
	end)
	local acc, broken = 0, false
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if not broken then
			local ok, err = pcall(PenLod.Frame, dt)
			if not ok then
				warn("[PenLod] life", err)
				broken = true -- the server's pose stays
				for _, r in ipairs(live) do
					release(r)
				end
			end
		end
		if acc >= EVERY then
			acc = 0
			pcall(function()
				calm = (game:GetService("GuiService") :: any).ReducedMotionEnabled == true
			end)
			local ok, err = pcall(PenLod.Step)
			if not ok then
				warn("[PenLod]", err)
				acc = -10
			end
		end
	end)
end

return PenLod
