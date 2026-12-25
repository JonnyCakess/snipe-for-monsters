-- Snipe for Monsters :: v16 GUN DROP ("the gun falls into your hand") for the yellow shooting strip.
--
-- One short character moment, all procedural (no animation assets):
--   reach   the player turns to the lane, looks up and reaches; a shadow grows on the strip, a falling whistle
--   catch   the gun tumbles out of the sky on a real arc and its spin ends exactly in the raised hand
--   weight  the arm swings through, the knees give in (heavier gun = deeper), dust + studs jump from the feet
--   show    light guns (1-4) are tossed and flipped, middle guns (5-13) spin once round the hand, late monster guns
--           (14+) buck and snap until the player pulls them level
--   ready   the second hand slaps onto the barrel, the gun snaps to the shoulder with a small overshoot and settles in
--           AIM, the pose that is then HELD while the player snipes (so nothing changes when aiming starts)
-- Leaving throws the gun back into the sky (upper body only: the player can already walk).
-- Shown again within SHORT_WINDOW seconds with the same gun = short version. Total time <= 1.2 s x PACE.
--
-- HOW: every pose is a set of numbers (CH below) interpolated between keys as a pure function of time, so the result is
-- the same at any frame rate. solve() turns the numbers into joint Transforms: two-bone IK for arms and legs on R15
-- (feet stay planted, hand on the grip, second hand on the barrel), straight limbs on R6. Transforms are written in
-- PreSimulation, after the Animator, and blended with what the Animator wrote. C0 / C1 are never touched, so letting
-- go of the joints is always enough to restore the character. A held gun hangs on a Motor6D in the hand with the same
-- C0 / C1 as Roblox's own RightGrip: it cannot drift, and swapping it for the real Tool at the end is invisible.
-- The real Blaster Tool is equipped at the start (that is what other clients see) and hidden locally until the end.
-- Other players: their client only equips / unequips the Tool as before. We watch that and play a short version on
-- their character locally. No remotes, no server work.
--
-- API: Init{inStrip}, Start(opts) -> token? (opts: char, hum, root, rootCF, gun = fn, onDone), Camera() -> CFrame?, fov,
--      Leave(char, hum, root), Cancel(), Phase() -> "show" | "aim" | "leave" | nil,
--      Kick(char, power) (one training shot through the arm)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Client = script.Parent
local Effects = require(Client:WaitForChild("Effects"))
local function optional(parent: Instance, name: string): any
	local ok, m = pcall(function()
		return require(parent:WaitForChild(name, 10) :: any)
	end)
	return if ok and type(m) == "table" then m else nil
end
local ModelKit = optional(Shared, "ModelKit")
local FxTier = optional(Client, "FxTier")

local GunDrop = {}

local rad, sin, cos = math.rad, math.sin, math.cos
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local ID = CFrame.new()
local X = V3(1, 0, 0)

local SHORT_WINDOW = 6 -- seconds: the same gun again within this = the short version
local PACE = 1.3 -- the show runs this much slower than its key times, so the eye can follow the fall
local REMOTE_DIST = 160 -- other players' shows are skipped further than this from the camera
local BLEND_IN = 0.13 -- walk -> reach
local LEAVE_T, LEAVE_OUT, LEAVE_THROW = 0.56, 0.3, 0.2 -- total, start of the arm fade, moment the gun leaves the hand

local function tier(): string
	return FxTier and FxTier.Get() or "FULL"
end

----------------------------------------------------------------------------
-- gun model (local copy; same builder as the server's Tool, no scripts, no particles / lights)
----------------------------------------------------------------------------
local function buildDropGun(gun: number): (Model?, BasePart?, CFrame)
	local model = Instance.new("Model")
	model.Name = "DropBlaster"
	local handle: BasePart? = nil
	local grip = CFrame.new()
	if ModelKit and type(ModelKit.BuildBlaster) == "function" then
		local ok, tool = pcall(ModelKit.BuildBlaster, gun)
		if ok and typeof(tool) == "Instance" and tool:IsA("Tool") then
			grip = tool.Grip
			for _, c in ipairs(tool:GetChildren()) do
				c.Parent = model
			end
			tool:Destroy()
			local h = model:FindFirstChild("Handle")
			handle = if h and h:IsA("BasePart") then h else nil
		end
	end
	if not handle then
		model:ClearAllChildren()
		local h = Instance.new("Part") -- fallback: a plain block (barrel along -Z)
		h.Name = "Handle"
		h.Size = Vector3.new(0.6, 0.8, 3)
		h.Color = Color3.fromRGB(90, 96, 110)
		h.Parent = model
		handle = h
		grip = CFrame.new(0, -0.3, 0.5)
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
		elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Trail") then
			d:Destroy()
		end
	end
	local hp = handle :: BasePart
	-- v20: fixed welds. A WeldConstraint takes its offset from where the parts are when it wakes up, and we move the handle while
	-- the copy is out of the world: the 3D gun would stay behind and only the invisible handle would fall
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("WeldConstraint") or d:IsA("Weld") then
			d:Destroy()
		end
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d ~= hp then
			d.Anchored = false
			local w = Instance.new("Weld")
			w.Name = "DropWeld"
			w.C0 = hp.CFrame:ToObjectSpace(d.CFrame)
			w.Part0, w.Part1 = hp, d
			w.Parent = d
		end
	end
	hp.Anchored = true
	model.PrimaryPart = hp
	return model, hp, grip
end

local cached: any = nil -- our own last gun, kept (unparented) between drop, aim and leave
local function gunFor(index: number, own: boolean): any
	if own and cached and cached.index == index and cached.handle.Parent == cached.model then
		return cached
	end
	local model, handle, grip = buildDropGun(index)
	local muzzle = handle and handle:FindFirstChild("Muzzle")
	local mp = if muzzle and muzzle:IsA("Attachment") then muzzle.Position else V3(0, 0.1, -1.8)
	local g = { index = index, model = model, handle = handle, grip = grip }
	g.com = CF(0, 0, mp.Z * 0.3) -- tumbles round this point
	-- where the second hand goes: under the barrel, as far forward as short arms allow
	g.fore = V3(0, grip.Y + 0.3, grip.Z - math.clamp(grip.Z - mp.Z - 0.5, 0.7, 1.35))
	if own then
		if cached then
			cached.model:Destroy()
		end
		cached = g
	end
	return g
end

----------------------------------------------------------------------------
-- rig: joints by role, R15 or R6 (Motor6D, or AnimationConstraint on upgraded avatars)
----------------------------------------------------------------------------
local R15 = {
	Root = "Root", Waist = "Waist", Neck = "Neck",
	RS = "RightShoulder", RE = "RightElbow", RW = "RightWrist", LS = "LeftShoulder", LE = "LeftElbow", LW = "LeftWrist",
	RH = "RightHip", RK = "RightKnee", RA = "RightAnkle", LH = "LeftHip", LK = "LeftKnee", LA = "LeftAnkle",
}
local R6 = { Root = "RootJoint", Neck = "Neck", RS = "Right Shoulder", LS = "Left Shoulder", RH = "Right Hip", LH = "Left Hip" }
-- v20: joints are found by the two parts they connect, not by name: avatars spawned with Roblox's Avatar Joint Upgrade have
-- AnimationConstraints whose names and parents may differ from the old Motor6Ds
local PAIR = {
	["HumanoidRootPart>LowerTorso"] = "Root", ["LowerTorso>UpperTorso"] = "Waist", ["UpperTorso>Head"] = "Neck",
	["UpperTorso>RightUpperArm"] = "RS", ["RightUpperArm>RightLowerArm"] = "RE", ["RightLowerArm>RightHand"] = "RW",
	["UpperTorso>LeftUpperArm"] = "LS", ["LeftUpperArm>LeftLowerArm"] = "LE", ["LeftLowerArm>LeftHand"] = "LW",
	["LowerTorso>RightUpperLeg"] = "RH", ["RightUpperLeg>RightLowerLeg"] = "RK", ["RightLowerLeg>RightFoot"] = "RA",
	["LowerTorso>LeftUpperLeg"] = "LH", ["LeftUpperLeg>LeftLowerLeg"] = "LK", ["LeftLowerLeg>LeftFoot"] = "LA",
	["HumanoidRootPart>Torso"] = "Root", ["Torso>Head"] = "Neck", ["Torso>Right Arm"] = "RS", ["Torso>Left Arm"] = "LS",
	["Torso>Right Leg"] = "RH", ["Torso>Left Leg"] = "LH",
}
local LOWER = { Root = true, RH = true, RK = true, RA = true, LH = true, LK = true, LA = true }

local function getRig(char: Model, root: BasePart): any
	local r15 = char:FindFirstChild("UpperTorso") ~= nil
	local names = if r15 then R15 else R6
	local byRole = {}
	for _, d in ipairs(char:GetDescendants()) do
		local p0, p1, c0, c1
		if d:IsA("Motor6D") then
			p0, p1, c0, c1 = d.Part0, d.Part1, d.C0, d.C1
		elseif d.ClassName == "AnimationConstraint" then
			local a0, a1 = d.Attachment0, d.Attachment1
			if a0 and a1 then
				p0, p1, c0, c1 = a0.Parent, a1.Parent, a0.CFrame, a1.CFrame
			end
		end
		local key = p0 and p1 and PAIR[p0.Name .. ">" .. p1.Name]
		if key and p0:IsDescendantOf(char) and not (byRole[key] and byRole[key].motor) then
			byRole[key] = { inst = d, c0 = c0, c1 = c1, motor = d:IsA("Motor6D") }
		end
	end
	local rig = { r15 = r15, root = root, J = {} :: { [string]: any } }
	for key, name in pairs(names) do
		local f = byRole[key]
		if not f then
			return nil, name
		end
		local d, c0, c1 = f.inst, f.c0, f.c1
		rig.J[key] = { inst = d, c0 = c0, c1 = c1, c1i = c1:Inverse(), c0ri = c0.Rotation:Inverse(), c1r = c1.Rotation, lower = LOWER[key] }
	end
	-- same grip offsets as Roblox's RightGrip weld
	local hand = char:FindFirstChild(if r15 then "RightHand" else "Right Arm")
	if not hand then
		return nil, "hand"
	end
	rig.hand = hand
	rig.handC0 = CF(0, -1, 0) * ANG(-math.pi / 2, 0, 0)
	if r15 then
		local att = hand:FindFirstChild("RightGripAttachment")
		rig.handC0 = if att and att:IsA("Attachment") then att.CFrame else CF(0, -0.15, 0) * ANG(-math.pi / 2, 0, 0)
	end
	local J = rig.J
	local function bone(from: any, to: Vector3): any -- from joint `from` (inside its part) to a point of that part
		local v = to - from.c1.Position
		return { x = v.X, len = math.sqrt(v.Y * v.Y + v.Z * v.Z), y = v.Y, z = v.Z }
	end
	if r15 then
		local palm = J.LW.c0.Position + (V3(0, -0.15, 0) - J.LW.c1.Position)
		rig.arm = { bone(J.RS, J.RE.c0.Position), bone(J.RE, J.RW.c0.Position) }
		rig.armL = { bone(J.LS, J.LE.c0.Position), bone(J.LE, palm) }
		rig.legR = { bone(J.RH, J.RK.c0.Position), bone(J.RK, J.RA.c0.Position) }
		rig.legL = { bone(J.LH, J.LK.c0.Position), bone(J.LK, J.LA.c0.Position) }
		rig.reach = rig.arm[1].len + rig.arm[2].len + (J.RW.c1.Position - rig.handC0.Position).Magnitude
		rig.reachL = rig.armL[1].len + rig.armL[2].len
		rig.leg = rig.legR[1].len + rig.legR[2].len
	else
		rig.armR6 = bone(J.RS, V3(0, -1, 0))
		rig.armL = { bone(J.LS, V3(0, -1, 0)) }
		rig.legR, rig.legL = { bone(J.RH, V3(0, -1, 0)) }, { bone(J.LH, V3(0, -1, 0)) }
		rig.reach, rig.reachL, rig.leg = 1.5, 1.5, 2
	end
	-- rest pose of the feet in root space
	local function at(parent: CFrame, j: any): CFrame
		return parent * j.c0 * j.c1i
	end
	local pelvis = at(ID, J.Root)
	if r15 then
		rig.footR = at(at(at(pelvis, J.RH), J.RK), J.RA)
		rig.footL = at(at(at(pelvis, J.LH), J.LK), J.LA)
	else
		rig.footR, rig.footL = at(pelvis, J.RH) * CF(0, -1, 0), at(pelvis, J.LH) * CF(0, -1, 0)
	end
	return rig
end

-- joint Transform that turns the child by `q` (parent axes) and shifts it by `d`; works with rotated C0 (R6)
local function toTransform(j: any, q: CFrame, d: Vector3?): CFrame
	local r = j.c0ri * q * j.c1r
	return if d then CF(j.c0ri * d) * r else r
end

-- rotation that points a bone (local offset b) along `dir` with the part's X axis on `x`
local function aimBone(b: any, x: Vector3, dir: Vector3): CFrame
	local z = x:Cross(-dir)
	local l = math.max(b.len, 1e-4)
	local uy, uz = b.y / l, b.z / l
	return CFrame.fromMatrix(Vector3.zero, x, -dir, z) * CFrame.fromMatrix(Vector3.zero, X, V3(0, -uy, -uz), V3(0, uz, -uy))
end

-- one or two bones from S to W. The part X axes stay parallel to `ex` as far as possible (that is the hinge);
-- side = 1: the middle joint goes back (elbow), -1: forward (knee). Returns the rotation of each bone.
local function limb(b: any, S: Vector3, W: Vector3, ex: Vector3, side: number): (CFrame, CFrame)
	local one = b[2] == nil
	local U = b[1].x + (if one then 0 else b[2].x)
	local x = ex
	local dir = V3(0, -1, 0)
	local dist = 0
	for _ = 1, 6 do
		local v = W - S - x * U
		dist = v.Magnitude
		if dist > 1e-3 then
			dir = v / dist
		end
		local p = ex - dir * ex:Dot(dir)
		if p.Magnitude > 0.05 then
			x = p.Unit
		end
	end
	if one then
		return aimBone(b[1], x, dir), ID
	end
	local a, c = b[1].len, b[2].len
	dist = math.clamp(dist, math.abs(a - c) + 0.02, a + c - 1e-4)
	local ca = math.clamp((a * a + dist * dist - c * c) / (2 * a * dist), -1, 1)
	local d1 = dir * ca + dir:Cross(x) * (side * math.sqrt(1 - ca * ca))
	local d2 = (dir * dist - d1 * a).Unit
	return aimBone(b[1], x, d1), aimBone(b[2], x, d2)
end

----------------------------------------------------------------------------
-- pose: numbers -> joint Transforms
----------------------------------------------------------------------------
-- CH, all angles in degrees, root space (-Z = down the lane):
--   sw so sr   right hand from the shoulder: swing (0 down, 90 ahead, 180 up), outward angle, reach (1 = straight arm)
--   gp gy gr   gun pitch (+ barrel up), yaw (+ left), roll
--   lw         second hand: 0 free (lsw lso lsr like the right one) .. 1 on the barrel
--   dy dz      hips down / forward (x leg length)      ln tw rl  torso lean ahead, twist (+ right shoulder ahead), roll
--   hp hy      head pitch (+ up), yaw (+ left)          fr fl fw  feet: right back, left ahead, wider (x leg length)
local function dirOf(sw: number, so: number): Vector3
	local a, o = rad(sw), rad(so)
	return V3(sin(o), -cos(a) * cos(o), -sin(a) * cos(o))
end

-- returns transforms by role and the hand CFrame in root space
local function solve(rig: any, p: any, gun: any): ({ [string]: CFrame }, CFrame)
	local J, T = rig.J, {}
	local L = rig.leg
	local torso = ANG(0, rad(p.tw), 0) * ANG(-rad(p.ln), 0, rad(p.rl))
	local drop, fr, fl = p.dy * L, p.fr * L, p.fl * L
	local chest: CFrame -- the part that carries shoulders and neck
	local pelvis: CFrame
	if rig.r15 then
		local hips = ANG(0, rad(p.tw * 0.45), 0) * ANG(-rad(p.ln * 0.4), 0, rad(p.rl * 0.4))
		T.Root = toTransform(J.Root, hips, V3(0, -drop, -p.dz * L))
		pelvis = J.Root.c0 * T.Root * J.Root.c1i
		T.Waist = toTransform(J.Waist, hips:Inverse() * torso)
		chest = pelvis * J.Waist.c0 * T.Waist * J.Waist.c1i
	else
		-- straight legs: the hips only go down when the feet slide apart
		drop = math.min(drop * 0.6, L * 0.17)
		local s = math.sqrt(math.max(0, L * L - (L - drop) ^ 2))
		fr, fl = math.max(fr * 0.6, s), math.max(fl * 0.6, s)
		T.Root = toTransform(J.Root, torso, V3(0, -drop, -p.dz * L * 0.6))
		pelvis = J.Root.c0 * T.Root * J.Root.c1i
		chest = pelvis
	end
	local chestR = chest.Rotation
	local chestRi = chestR:Inverse()
	T.Neck = toTransform(J.Neck, chestRi * ANG(0, rad(p.hy), 0) * ANG(rad(p.hp), 0, rad(p.rl * 0.5)))

	-- right arm: the gun's rotation gives the hand's, the hand's gives the wrist point
	local gunR = ANG(0, rad(p.gy), 0) * ANG(rad(p.gp), 0, rad(p.gr))
	local handR = gunR * gun.grip.Rotation * rig.handC0.Rotation:Inverse()
	local S = chest * J.RS.c0.Position
	local handCF: CFrame
	if rig.r15 then
		local G = S + dirOf(p.sw, p.so) * (p.sr * rig.reach)
		local W = G - handR * (rig.handC0.Position - J.RW.c1.Position)
		local r1, r2 = limb(rig.arm, S, W, ANG(0, rad(p.tw * 0.5), rad(12)) * X, 1)
		T.RS, T.RE, T.RW = toTransform(J.RS, chestRi * r1), toTransform(J.RE, r1:Inverse() * r2), toTransform(J.RW, r2:Inverse() * handR)
		handCF = chest * J.RS.c0 * T.RS * J.RS.c1i * J.RE.c0 * T.RE * J.RE.c1i * J.RW.c0 * T.RW * J.RW.c1i
	else
		T.RS = toTransform(J.RS, chestRi * handR)
		handCF = chest * J.RS.c0 * T.RS * J.RS.c1i
	end

	-- left arm: free swing <-> palm on the barrel
	local SL = chest * J.LS.c0.Position
	local free = SL + dirOf(p.lsw, -p.lso) * (p.lsr * rig.reachL)
	if p.lw > 0 then
		local fore = handCF * rig.handC0 * gun.grip:Inverse() * gun.fore
		free = free:Lerp(fore, p.lw)
	end
	local l1, l2 = limb(rig.armL, SL, free, ANG(0, rad(p.tw * 0.5), rad(-12)) * X, 1)
	T.LS = toTransform(J.LS, chestRi * l1)
	if rig.r15 then
		T.LE, T.LW = toTransform(J.LE, l1:Inverse() * l2), toTransform(J.LW, ID)
	end

	-- legs: feet planted
	local pelRi = pelvis.Rotation:Inverse()
	for _, k in ipairs({ "R", "L" }) do
		local right = k == "R"
		local off = V3((if right then p.fw else -p.fw) * L, 0, if right then fr else -fl)
		local foot = CF(off) * (if right then rig.footR else rig.footL)
		local hip = J[k .. "H"]
		local H = pelvis * hip.c0.Position
		if rig.r15 then
			foot = foot * ANG(0, rad(if right then -18 else 6), 0)
			local ankle = J[k .. "A"]
			local r1, r2 = limb(if right then rig.legR else rig.legL, H, foot * ankle.c1.Position, X, -1)
			T[k .. "H"] = toTransform(hip, pelRi * r1)
			T[k .. "K"] = toTransform(J[k .. "K"], r1:Inverse() * r2)
			T[k .. "A"] = toTransform(ankle, r2:Inverse() * foot.Rotation)
		else
			T[k .. "H"] = toTransform(hip, pelRi * limb(if right then rig.legR else rig.legL, H, foot.Position, X, -1))
		end
	end
	return T, handCF
end

----------------------------------------------------------------------------
-- keys
----------------------------------------------------------------------------
local EASE = {
	lin = function(k) return k end,
	in2 = function(k) return k * k end,
	in3 = function(k) return k * k * k end,
	out3 = function(k) return 1 - (1 - k) ^ 3 end,
	io = function(k) return k * k * (3 - 2 * k) end,
	hit = function(k) return 1 - (1 - k) ^ 2 end, -- jerks away at once, then sticks
}

-- THE aiming pose: bladed stance, gun on the right shoulder, second hand under the barrel
local AIM = {
	sw = 74, so = 12, sr = 0.72, gp = 0, gy = 0, gr = 0, lw = 1, lsw = 70, lso = 0, lsr = 0.9,
	dy = 0.07, dz = 0.04, ln = 7, tw = -40, rl = 0, hp = -2, hy = 0, fr = 0.3, fl = 0.28, fw = 0.05,
}
local CROUCH = { sw = 60, so = 14, sr = 0.8, gp = -30, gy = 0, gr = 0, lw = 0, lsw = -25, lso = 24, lsr = 0.9,
	dy = 0.13, dz = 0, ln = 10, tw = -10, rl = 0, hp = 34, hy = 0, fr = 0.12, fl = 0.1, fw = 0.05 }
local REACH = { sw = 140, so = 16, sr = 1, gp = 56, lsw = -22, lso = 34, dy = 0.03, ln = -6, tw = 26, rl = 8, hp = 32, hy = -10 }

-- pose at time t: every channel eased from its previous key to its next one. Head and free hand trail the body a little;
-- the lag shrinks to 0 at the end so the last frame is exactly the last key.
local LAG = { hp = 0.03, hy = 0.03, lsw = 0.035, lso = 0.035, rl = 0.02 }
local function sample(prof: any, t: number): any
	local keys, out = prof.keys, {}
	for ch in pairs(AIM) do
		local tt = t - (LAG[ch] or 0) * math.clamp(1 - t / prof.T, 0, 1)
		local i = 1
		while i < #keys and keys[i + 1].t <= tt do
			i += 1
		end
		local a, b = keys[i], keys[i + 1]
		if b and tt > a.t then
			out[ch] = a.p[ch] + (b.p[ch] - a.p[ch]) * EASE[b.e]((tt - a.t) / (b.t - a.t))
		else
			out[ch] = a.p[ch]
		end
	end
	return out
end

-- {time, ease, changes} rows -> full keys (missing channels keep the previous key's value)
local function build(prof: any, rows: any): any
	local prev, keys = nil, {}
	for _, r in ipairs(rows) do
		local p = {}
		for ch, v in pairs(prev or AIM) do
			p[ch] = v
		end
		for ch, v in pairs(r[3]) do
			p[ch] = v
		end
		table.insert(keys, { t = r[1], e = r[2], p = p })
		prev = p
	end
	prof.keys = keys
	return prof
end

local function with(base: any, more: any): any
	local p = table.clone(base)
	for k, v in pairs(more) do
		p[k] = v
	end
	return p
end

-- w = weight 0..1. Every profile: catch (hand meets grip), low (bottom of the dip: dust), slap, T; optional toss / spin / roar
local function profileFor(gun: number, kind: string): any
	local n = math.max(#Config.Guns, 2)
	local w = math.clamp((gun - 1) / (n - 1), 0, 1)
	-- the weight takes the arm down and through, the free arm flies out, the head follows the gun
	local function dip(k: number): any
		return { sw = 34 - 10 * k, so = 20, sr = 0.97, gp = -38 - 22 * k, gy = -8, gr = -8, lsw = -38, lso = 52, lsr = 0.95,
			dy = 0.1 + 0.27 * k, dz = 0.03 + 0.1 * k, ln = 14 + 24 * k, tw = 14 + 8 * k, rl = -5 - 6 * k, hp = -22, hy = -8,
			fr = 0.2 + 0.14 * k, fl = 0.14 + 0.16 * k, fw = 0.05 + 0.07 * k }
	end
	local over = with(AIM, { gp = 10 + 7 * w, sr = 0.62, sw = 81, ln = -1, dy = 0.02, hp = 4 })
	local sink = with(AIM, { gp = -2.5 - 2 * w, sr = 0.75, ln = 9 + 2 * w, dy = 0.085 + 0.02 * w }) -- and the weight comes down once more
	if kind ~= "full" then
		return build({ kind = kind, w = w, T = 0.56, fall = 0, catch = 0.2, low = 0.31, slap = 0.38, height = 11, turns = 1 }, {
			{ 0, "lin", with(CROUCH, REACH) },
			{ 0.2, "lin", {} },
			{ 0.31, "in2", dip(w * 0.6) },
			{ 0.38, "in2", with(AIM, { gp = -16, sr = 0.85, ln = 14, dy = 0.12, tw = -26 }) },
			{ 0.44, "out3", over },
			{ 0.51, "io", sink },
			{ 0.56, "io", AIM },
		})
	elseif gun <= 4 then -- light: caught, tossed, flipped, caught again
		return build({ kind = kind, w = w, T = 1.02, fall = 0.1, catch = 0.4, low = 0.5, toss = { 0.56, 0.78 }, slap = 0.85, height = 13, turns = 2.25 }, {
			{ 0, "lin", CROUCH },
			{ 0.13, "io", { dy = 0.2, ln = 16 } },
			{ 0.32, "out3", REACH },
			{ 0.42, "lin", {} },
			{ 0.51, "in2", with(dip(0.05), { gp = -20, sw = 48 }) },
			{ 0.57, "out3", { sw = 100, sr = 0.95, gp = 28, dy = 0.02, ln = -4, tw = 4, rl = 0, hp = 24, lsw = 8, lso = 40 } },
			{ 0.68, "io", { sw = 84, sr = 0.8, gp = 10, hp = 36 } },
			{ 0.78, "io", { sw = 92, sr = 0.86, gp = 6, hp = 10, lsw = 55, lso = 12 } },
			{ 0.85, "in2", with(AIM, { gp = -12, sr = 0.82, ln = 12, dy = 0.1, tw = -28 }) },
			{ 0.9, "out3", over },
			{ 0.97, "io", sink },
			{ 1.02, "io", AIM },
		})
	elseif gun <= 13 then -- middle: one spin round the hand on the way up
		return build({ kind = kind, w = w, T = 1.12, fall = 0.12, catch = 0.43, low = 0.57, spin = { 0.63, 0.88 }, slap = 0.93, height = 13, turns = 1.6 }, {
			{ 0, "lin", CROUCH },
			{ 0.14, "io", { dy = 0.2, ln = 16 } },
			{ 0.34, "out3", REACH },
			{ 0.45, "lin", {} },
			{ 0.57, "in2", dip(w) },
			{ 0.62, "out3", { dy = 0.12 + 0.3 * w, gp = -44 } },
			{ 0.7, "io", { sw = 122, so = 26, sr = 1, gp = 24, gr = 0, gy = 0, dy = 0.02, dz = 0, ln = -5, tw = 6, rl = 3, hp = 8, hy = -10, lsw = 25, lso = 48 } },
			{ 0.86, "io", { sw = 94, sr = 0.96, gp = 6, lsw = 62, lso = 8 } },
			{ 0.93, "in2", with(AIM, { gp = -14, sr = 0.84, ln = 14, dy = 0.12, tw = -26 }) },
			{ 0.98, "out3", over },
			{ 1.06, "io", sink },
			{ 1.12, "io", AIM },
		})
	end
	-- late monster guns: nearly rip the arm off, then buck and snap until the second hand gets hold of them
	return build({ kind = kind, w = w, T = 1.18, fall = 0.12, catch = 0.4, low = 0.55, roar = 0.62, slap = 0.89, height = 14, turns = 0.8 }, {
		{ 0, "lin", CROUCH },
		{ 0.13, "io", { dy = 0.22, ln = 18 } },
		{ 0.32, "out3", REACH },
		{ 0.42, "lin", {} },
		{ 0.55, "in2", dip(w) },
		{ 0.59, "lin", {} },
		{ 0.68, "hit", { sw = 100, so = 26, sr = 1, gp = 34, gy = -24, gr = 16, dy = 0.12, dz = 0.12, ln = -12, tw = 26, rl = -10, hp = 18, hy = -22, lsw = 60, lso = 50 } },
		{ 0.76, "hit", { sw = 66, so = -6, sr = 1, gp = -26, gy = 26, gr = -14, dy = 0.22, dz = 0.2, ln = 26, tw = 8, rl = 8, hp = -4, hy = 18, lsw = 84, lso = 30 } },
		{ 0.83, "hit", { sw = 92, so = 16, sr = 0.96, gp = 16, gy = -12, gr = 8, dy = 0.16, dz = 0.08, ln = 4, tw = 0, rl = -4, hp = 4, hy = -8 } },
		{ 0.89, "in2", with(AIM, { sw = 78, sr = 0.88, gp = 4, gy = -5, ln = 14, dy = 0.16, tw = -20 }) },
		{ 0.97, "io", with(AIM, { gp = -13, sr = 0.8, ln = 17, dy = 0.17, tw = -34, hp = -6 }) },
		{ 1.04, "out3", over },
		{ 1.12, "io", sink },
		{ 1.18, "io", AIM },
	})
end

-- v28 the hand closes on the gun: everything stands still for a blink, then the weight pulls it down faster than before.
-- The show is not longer: the lost time is made up on the way down.
local STOP_T, STOP_BACK = 0.04, 0.12
local function hitStop(prof: any, t: number): number
	local a = t - prof.catch
	if a <= 0 or a >= STOP_T + STOP_BACK then
		return t
	elseif a < STOP_T then
		return prof.catch + a * 0.12
	end
	local from = STOP_T * 0.12
	return prof.catch + from + (STOP_T + STOP_BACK - from) * (a - STOP_T) / STOP_BACK
end

local LEAVE = build({ kind = "leave", T = LEAVE_T, w = 0 }, {
	{ 0, "lin", AIM },
	{ 0.1, "out3", { sw = 38, so = 14, sr = 0.95, gp = -30, lw = 0, lsw = 40, lso = 14, ln = 10, tw = -6, hp = 8 } },
	{ LEAVE_THROW, "in2", { sw = 158, sr = 1, gp = 66, ln = -8, tw = 16, hp = 40, lsw = -10, lso = 30 } },
	{ 0.3, "out3", { sw = 176, gp = 86, hp = 52 } },
	{ LEAVE_T, "io", { sw = 150, gp = 60, hp = 30 } },
})

----------------------------------------------------------------------------
-- small world effects: matt parts moved by hand, everything lives in the session folder
----------------------------------------------------------------------------
local DUST = Color3.fromRGB(222, 196, 146) -- sand off the strip
local STUD = Color3.fromRGB(255, 205, 40) -- the strip's own yellow

local function fxPart(s: any, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = "DropFx"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = color
	if shape then
		p.Shape = shape
	end
	p.Parent = s.folder
	return p
end

local function bit(s: any, color: Color3, shape: Enum.PartType?, pos: Vector3, vel: Vector3, size: number, life: number, grav: number)
	table.insert(s.bits, { p = fxPart(s, color, shape), x = pos, v = vel, size = size, life = life, g = grav, t0 = s.t, r = #s.bits * 1.3 })
end

-- dust pushed out along the ground from both feet + a few studs that jump off the strip
local function stomp(s: any, power: number)
	local ft = tier()
	if ft == "OFF" then
		return
	end
	local c = V3(s.root.Position.X, s.ground, s.root.Position.Z)
	local n = math.floor((6 + 8 * power) * (if ft == "LITE" or s.remote then 0.5 else 1))
	for i = 1, n do
		local a = (i + 0.35 * (i % 3)) / n * math.pi * 2
		local out = V3(cos(a), 0, sin(a))
		bit(s, DUST, nil, c + out * 1.1 + V3(0, 0.2, 0), out * (9 + 8 * power) + V3(0, 0.8, 0), 0.2 + 0.22 * power + 0.08 * (i % 3), 0.3 + 0.12 * power, 0)
	end
	for i = 1, math.floor(n * 0.45) do
		local a = i * 2.4
		bit(s, STUD, nil, c + V3(cos(a), 0.2, sin(a)), V3(cos(a) * 5, 9 + 5 * power + (i % 3) * 2, sin(a) * 5), 0.24, 0.42, 60)
	end
end

local function updateBits(s: any)
	for i = #s.bits, 1, -1 do
		local b = s.bits[i]
		local a = s.t - b.t0
		local k = a / b.life
		if k >= 1 then
			b.p:Destroy()
			table.remove(s.bits, i)
		else
			local travel = if b.g > 0 then a else b.life * 0.4 * (1 - (1 - k) ^ 3) -- dust stops, studs fly
			local size = b.size * (if b.g > 0 then 1 else math.min(1, 0.45 + k * 3)) * (1 - k ^ 3)
			local y = math.max(b.x.Y + b.v.Y * travel - b.g * a * a / 2, s.ground + size / 2)
			b.p.Size = V3(size, if b.g > 0 then size * 0.6 else size, size)
			b.p.CFrame = CF(b.x.X + b.v.X * travel, y, b.x.Z + b.v.Z * travel) * ANG(b.r + a * (if b.g > 0 then 14 else 3), b.r * 2, 0)
		end
	end
end

----------------------------------------------------------------------------
-- session
----------------------------------------------------------------------------
local mine: any = nil -- the local player's session
local others: { [Model]: any } = {}
local lastShown = { gun = 0, t = -1000 }
local token = 0
local stepConn: RBXScriptConnection? = nil
local lastWarn = -100

local function nearCF(a: CFrame, b: CFrame): boolean
	return (a.Position - b.Position).Magnitude < 1e-3 and (a.LookVector - b.LookVector).Magnitude < 1e-3
		and (a.UpVector - b.UpVector).Magnitude < 1e-3
end

local function sound(s: any, name: string, pitch: number?, vol: number?)
	if not s.remote then
		Effects.Sound(name, pitch, vol)
	elseif name == "drop_catch" and type(Effects.PlayAt) == "function" then
		Effects.PlayAt(name, s.root.Position, pitch, 0.5)
	end
end

local function whistle(s: any, level: number, pitch: number?)
	if not s.remote and (level > 0 or s.whistling) then
		s.whistling = level > 0
		Effects.Loop("drop_whistle", level, pitch, if level > 0 then 9 else 30)
	end
end

-- the real Tool stays invisible while the copy is in the scene (also after a gun swap: checked every frame)
local function hideTool(s: any, on: boolean)
	local tool = s.char:FindFirstChild("Blaster")
	local count = tool and #tool:GetChildren() -- (its parts may still be streaming in)
	if s.tool and (not on or s.tool ~= tool or s.toolCount ~= count) then
		for _, d in ipairs(s.toolParts) do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0
			else
				d.Enabled = true
			end
		end
		s.tool, s.toolParts = nil, nil
	end
	if on and tool then
		if not s.tool then
			s.tool, s.toolParts, s.toolCount = tool, {}, count
			for _, d in ipairs(tool:GetDescendants()) do
				if d:IsA("BasePart") or ((d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Trail")) and d.Enabled) then
					table.insert(s.toolParts, d)
				end
			end
		end
		for _, d in ipairs(s.toolParts) do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 1
			else
				d.Enabled = false
			end
		end
	end
end

local function attach(s: any)
	local g = s.gun
	if not s.motor and g.handle then
		g.handle.CFrame = s.rig.hand.CFrame * s.rig.handC0 * g.grip:Inverse()
		g.handle.Anchored = false
		local m = Instance.new("Motor6D")
		m.Name = "DropGrip"
		m.C0, m.C1 = s.rig.handC0, g.grip
		m.Part0, m.Part1 = s.rig.hand, g.handle
		m.Parent = g.handle
		s.motor = m
	end
end

local function detach(s: any)
	if s.motor then
		s.motor:Destroy()
		s.motor = nil
	end
	if s.gun and s.gun.handle then
		s.gun.handle.Anchored = true
	end
end

-- take the copy out of the world (our own is cached for the way out, others' are destroyed)
local function dropCopy(s: any)
	detach(s)
	if s.gun then
		if s.gun == cached then
			s.gun.model.Parent = nil
		else
			s.gun.model:Destroy()
		end
	end
end

local function release(s: any)
	if s.dead then
		return
	end
	s.dead = true
	whistle(s, 0)
	pcall(hideTool, s, false)
	pcall(dropCopy, s)
	s.folder:Destroy()
	-- give the joints back: a joint the Animator does not drive would keep our last pose
	for _, j in pairs(s.rig.J) do
		if j.last and j.base then
			pcall(function()
				if nearCF(j.inst.Transform, j.last) then
					j.inst.Transform = j.base
				end
			end)
		end
	end
	if mine == s then
		mine = nil
	end
	if others[s.char] == s then
		others[s.char] = nil
	end
	if not mine and not next(others) and stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
end

-- write the pose: `up` / `low` = our share of the upper / lower body, the rest is the Animator's
local function pose(s: any, T: { [string]: CFrame }, up: number, low: number)
	for key, j in pairs(s.rig.J) do
		local cur = j.inst.Transform
		if not (j.last and nearCF(cur, j.last)) then
			j.base = cur -- the Animator wrote this frame; otherwise keep what it wrote last
		end
		local w = if j.lower then low else up
		local out = j.base
		if s.from and s.from[key] then -- coming out of another of our poses: start from what is on screen
			local k = math.clamp(s.t / BLEND_IN, 0, 1)
			out = if k < 1 then s.from[key]:Lerp(out, EASE.io(k)) else out
		end
		if w >= 1 then
			out = T[key]
		elseif w > 0 then
			out = out:Lerp(T[key], w)
		end
		if key == "Root" and s.turn then
			-- the root part is already on its spot facing the lane; the body still turns there
			local k = 1 - EASE.io(math.clamp(s.t / 0.17, 0, 1))
			if k > 0 then
				local c0 = j.c0
				out = c0:Inverse() * CF(s.turn.d * k) * ANG(0, s.turn.yaw * k, 0) * c0 * out
			else
				s.turn = nil
			end
		end
		j.inst.Transform = out
		j.last = out
	end
end

-- hand in root space from the Transforms that are on the joints right now
local function handNow(rig: any): CFrame
	local c = ID
	for _, key in ipairs(if rig.r15 then { "Root", "Waist", "RS", "RE", "RW" } else { "Root", "RS" }) do
		local j = rig.J[key]
		c = c * j.c0 * j.inst.Transform * j.c1i
	end
	return c
end

-- free flight in root space: `to` = gun CFrame at k = 1, `turns` = tumbles left at k = 0 (barrel over barrel,
-- so the swing after the catch carries on in the same direction)
local function tumble(to: CFrame, com: CFrame, shift: Vector3, turns: number): CFrame
	return CF(shift) * to * com * ANG(turns * math.pi * 2, 0, 0) * com:Inverse()
end
local function fallCF(s: any, k: number): CFrame
	local h = s.prof.height
	local r = 1 - k
	return tumble(s.catchCF, s.gun.com, V3(-3.2 * r, h * (1 - k * (0.45 + 0.55 * k)), -6 * r), s.prof.turns * r)
end

local function sweep(s: any, on: boolean, k: number)
	-- motion lines: thin matt streaks along the path just flown
	if not s.lines then
		if not on or tier() == "OFF" then
			return
		end
		s.lines = {}
		for i = 1, if tier() == "LITE" or s.remote then 2 else 4 do
			local p = fxPart(s, Color3.fromRGB(250, 248, 240))
			p.Transparency = 0.25
			s.lines[i] = p
		end
	end
	local dur = s.prof.catch - s.prof.fall
	for i, p in ipairs(s.lines) do
		local side = V3(({ -0.55, 0.6, 0.1, -0.15 })[i], ({ 0.1, 0.35, -0.5, 0.75 })[i], 0)
		local a = math.clamp(k - 0.03 * i, 0, 1)
		local b = math.clamp(k - (0.055 + 0.025 * ((i * 2) % 4)) / dur, 0, 1)
		local pa = s.root.CFrame * ((fallCF(s, a) * s.gun.com).Position + side)
		local pb = s.root.CFrame * ((fallCF(s, b) * s.gun.com).Position + side)
		local len = (pa - pb).Magnitude
		if len > 0.2 and k > 0 then
			p.Size = V3(0.1, 0.1, len)
			p.CFrame = CFrame.lookAt((pa + pb) / 2, pa, X)
		else
			p.Size = V3(0.05, 0.05, 0.05)
			p.CFrame = CF(0, -500, 0)
		end
	end
end

local function shadow(s: any, k: number)
	if not s.shade then
		s.shade = fxPart(s, Color3.fromRGB(28, 24, 12), Enum.PartType.Cylinder)
		s.shade.Name = "DropShadow"
	end
	local d = 0.8 + 2.8 * k
	s.shade.Size = V3(0.05, d, d)
	s.shade.Transparency = 1 - 0.42 * k
	local p = s.root.CFrame * V3(s.catchCF.X * 0.6, 0, s.catchCF.Z)
	s.shade.CFrame = CF(p.X, s.ground + 0.05, p.Z) * ANG(0, 0, math.pi / 2)
end

local function beat(s: any, name: string): boolean
	local at = s.prof[name]
	if at and s.t >= at and not s.beats[name] then
		s.beats[name] = true
		return true
	end
	return false
end

local function finishShow(s: any)
	s.phase = "aim"
	s.from = nil
	whistle(s, 0)
	s.aim = solve(s.rig, AIM, s.gun)
	pose(s, s.aim, 1, 1)
	hideTool(s, false)
	dropCopy(s)
	if s.gun ~= cached then
		s.gun = nil
	end
	s.folder:ClearAllChildren()
	s.bits, s.lines, s.shade = {}, nil, nil
	s.aimAt = s.t
	if s.onDone then
		task.defer(s.onDone, s.token)
	end
end

local function stepShow(s: any)
	local prof, t = s.prof, s.t
	local index = s.getGun()
	s.index = index
	if index ~= s.gun.index then -- swapped mid-way: same moment, other gun
		dropCopy(s)
		s.gun = gunFor(index, not s.remote)
		s.gun.model.Parent = s.folder
		s.catchCF = nil
	end
	if not s.catchCF then
		local _, hand = solve(s.rig, sample(prof, prof.catch), s.gun)
		s.catchCF = hand * s.rig.handC0 * s.gun.grip:Inverse()
	end
	if t >= prof.T then
		finishShow(s)
		return
	end
	hideTool(s, true)
	if s.firstPerson then
		for _, d in ipairs(s.firstPerson) do
			d.LocalTransparencyModifier = if t > 0.1 then 0 else 1
		end
	end
	local p = sample(prof, t)
	if t > prof.slap then -- the slap jolts the gun
		local a = t - prof.slap
		p.gp += 7 * sin(a * 70) * math.exp(-a * 26) * math.clamp((prof.T - t) / 0.1, 0, 1)
	end
	local T, hand = solve(s.rig, p, s.gun)
	local w = EASE.io(math.clamp(t / BLEND_IN, 0, 1))
	pose(s, T, w, w)

	-- the gun
	local toss, spin = prof.toss, prof.spin
	if t < prof.catch then
		local k = math.clamp((t - prof.fall) / (prof.catch - prof.fall), 0, 1)
		detach(s)
		s.gun.handle.CFrame = if t < prof.fall then CF(0, -500, 0) else s.root.CFrame * fallCF(s, k)
		sweep(s, true, k)
		shadow(s, math.clamp(t / prof.catch, 0, 1) ^ 2)
		whistle(s, 0.3 + 0.7 * k, 1.5 - 0.7 * k) -- falls in pitch as it comes down
	elseif toss and t >= toss[1] and t < toss[2] then
		if s.motor then
			sound(s, "drop_toss")
		end
		detach(s)
		if not s.toss then
			local function at(tt: number): CFrame
				local _, h = solve(s.rig, sample(prof, tt), s.gun)
				return h * s.rig.handC0 * s.gun.grip:Inverse()
			end
			s.toss = { at(toss[1]), at(toss[2]) }
		end
		local k = (t - toss[1]) / (toss[2] - toss[1])
		local a, b = s.toss[1], s.toss[2]
		local base = CF(a.Position:Lerp(b.Position, k)) * a.Rotation:Lerp(b.Rotation, k)
		s.gun.handle.CFrame = s.root.CFrame * tumble(base, s.gun.com, V3(0, 1.9 * 4 * k * (1 - k), 0), k)
	else
		attach(s)
		local k = if spin then math.clamp((t - spin[1]) / (spin[2] - spin[1]), 0, 1) else 0
		s.motor.Transform = if k > 0 and k < 1 then ANG(-EASE.io(k) * math.pi * 2, 0, 0) else ID
		if s.lines then
			sweep(s, false, 1 + (t - prof.catch) / (prof.catch - prof.fall))
		end
		if s.shade then
			s.shade.Transparency = math.min(1, 0.58 + (t - prof.catch) * 6)
		end
	end
	s.held = s.motor ~= nil

	-- beats
	if beat(s, "fall") then
		sound(s, "drop_whoosh")
	end
	local low = 1 - 0.3 * prof.w -- heavier = deeper
	if beat(s, "catch") then
		whistle(s, 0)
		sound(s, "drop_catch", 1.25 * low)
	end
	if beat(s, "low") then
		sound(s, "drop_stomp", 1.3 * low, 0.35 + 0.65 * prof.w)
		stomp(s, if prof.kind == "full" then prof.w else prof.w * 0.5)
	end
	if spin and s.t >= spin[1] and not s.beats.spin then
		s.beats.spin = true
		sound(s, "drop_spin")
	end
	if toss and t >= toss[2] and not s.beats.recatch then
		s.beats.recatch = true
		sound(s, "drop_catch", 1.45)
	end
	if beat(s, "roar") then
		sound(s, "drop_roar", 1.25 - 0.35 * prof.w)
		if tier() ~= "OFF" then -- it spits
			local g = s.root.CFrame * hand * s.rig.handC0 * s.gun.grip:Inverse()
			local col = Config.Guns[s.gun.index] and Config.Guns[s.gun.index].color or DUST
			for i = 1, 6 do
				local dir = (g.LookVector + g.RightVector * (((i * 37) % 11) / 11 - 0.5) + g.UpVector * (((i * 53) % 13) / 13 - 0.3)).Unit
				bit(s, col, nil, g * V3(0, 0.2, s.gun.com.Z * 2.6), dir * (12 + (i % 3) * 5), 0.3 + 0.08 * (i % 3), 0.4, 45)
			end
		end
	end
	if beat(s, "slap") then
		sound(s, "drop_slap", low)
	end
	if s.t >= prof.slap + 0.07 and not s.beats.ready then
		s.beats.ready = true
		sound(s, "drop_ready")
	end
end

local function stepLeave(s: any)
	local t = s.t
	if t >= LEAVE_T then
		release(s)
		return
	end
	local up = 1 - EASE.io(math.clamp((t - LEAVE_OUT) / (LEAVE_T - LEAVE_OUT), 0, 1))
	if s.early then
		up *= 1 - EASE.io(math.clamp(t / 0.25, 0, 1)) -- never caught it: just let the arm sink
	end
	local T = solve(s.rig, sample(LEAVE, t), s.gun)
	pose(s, T, up * EASE.io(math.clamp(t / 0.07, 0, 1)), 0)
	if t < LEAVE_THROW and not s.early then
		attach(s)
		s.held = true
		return
	end
	s.held = false
	if not s.throw then
		if s.motor then
			s.throw = { cf = s.root.CFrame * handNow(s.rig) * s.rig.handC0 * s.gun.grip:Inverse(), t = t }
		else
			s.throw = { cf = s.gun.handle.CFrame, t = t }
		end
		detach(s)
		sound(s, "drop_throw")
	end
	local a = t - s.throw.t
	local cf = s.throw.cf
	s.gun.handle.CFrame = CF(V3(0, 58 * a + 160 * a * a, -8 * a)) * cf * s.gun.com * ANG(a * 19, 0, 0) * s.gun.com:Inverse()
end

local function step(s: any)
	if not s.char.Parent or not s.root.Parent or not s.rig.hand.Parent then
		release(s)
		return
	end
	if not s.t0 then
		s.t0 = os.clock()
		if s.rootCF then
			-- snap the root part and start the visible turn in the same frame
			local d = s.rootCF:ToObjectSpace(s.root.CFrame)
			local look = d.LookVector
			s.turn = { yaw = math.atan2(-look.X, -look.Z), d = V3(d.X, math.clamp(d.Y, -1, 6), d.Z) }
			s.char:PivotTo(s.rootCF)
		end
	end
	s.t = (os.clock() - s.t0) / (if s.phase == "leave" then 1 else PACE)
	if s.phase == "show" then
		s.t = hitStop(s.prof, s.t)
		stepShow(s)
	elseif s.phase == "leave" then
		stepLeave(s)
	else
		if s.remote then
			if not s.char:FindFirstChild("Blaster") then
				GunDrop.Leave(s.char, s.hum, s.root, s)
				return
			elseif not s.inStrip(s.root.Position) then
				release(s) -- walked off with the gun in hand
				return
			end
		end
		pose(s, s.aim, 1, 1)
		if s.rig.J.Waist then -- breathing
			local j = s.rig.J.Waist
			j.last = j.last * ANG(rad(1.1) * sin((s.t - s.aimAt) * 1.9), 0, 0)
			j.inst.Transform = j.last
		end
	end
	updateBits(s)
end

local function stepAll()
	local list = { mine }
	for _, s in pairs(others) do
		table.insert(list, s)
	end
	for _, s in pairs(list) do
		if not s.dead then
			local ok, err = pcall(step, s)
			if not ok then
				if os.clock() - lastWarn > 5 then
					lastWarn = os.clock()
					warn("[GunDrop] step error:", err)
				end
				local done, tok = s.onDone, s.token
				local showing = s.phase == "show"
				release(s)
				if showing and done then
					task.defer(done, tok) -- never get stuck: straight to the scope
				end
			end
		end
	end
end

local function newSession(char: Model, hum: Humanoid, root: BasePart, remote: boolean): any
	local rig, missing = getRig(char, root)
	if not rig then
		if not remote and os.clock() - lastWarn > 5 then
			lastWarn = os.clock()
			warn("[GunDrop] avatar joint not found:", missing, "- playing the simple drop")
		end
		return nil
	end
	local folder = Instance.new("Folder")
	folder.Name = "ClientGunDrop"
	folder.Parent = workspace
	local up = if rig.r15 then hum.HipHeight + root.Size.Y / 2 else 3
	local floor = root.Position.Y - up
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { char, folder }
	local hit = workspace:Raycast(root.Position, V3(0, -up - 4, 0), rp)
	if hit then
		floor = hit.Position.Y -- the strip lies a little above the ledge
	end
	local s = { char = char, hum = hum, root = root, rig = rig, folder = folder, remote = remote, t = 0, bits = {}, beats = {}, up = up,
		ground = floor }
	if not stepConn then
		stepConn = RunService.PreSimulation:Connect(stepAll)
	end
	return s
end

-- pose that is on screen now (to blend out of) from the session we replace
local function takeOver(old: any, s: any)
	if not old then
		return
	end
	s.from = {}
	for key, j in pairs(old.rig.J) do
		s.from[key] = j.last
		s.rig.J[key].base, s.rig.J[key].last = j.base, j.last
		j.last = nil -- release() must not reset them
	end
end

function GunDrop.Phase(): string?
	return mine and mine.phase or simple and simple.phase
end

----------------------------------------------------------------------------
-- v20 SIMPLE DROP: for avatars whose joints we cannot pose (custom rigs). The gun falls out of the sky next to the player's
-- right hand, bounces with its weight and settles; the character itself stays as it is.
----------------------------------------------------------------------------
local simple: any = nil
local function endSimple(finished: boolean)
	local s = simple
	if not s then
		return
	end
	simple = nil
	s.conn:Disconnect()
	whistle(s, 0)
	pcall(hideTool, s, false)
	if s.gun == cached then
		s.gun.model.Parent = nil
	else
		s.gun.model:Destroy()
	end
	s.folder:Destroy()
	if finished and s.onDone then
		task.defer(s.onDone, s.token)
	end
end

local function startSimple(o: any, index: number): number
	endSimple(false)
	token += 1
	local folder = Instance.new("Folder")
	folder.Name = "ClientGunDrop"
	folder.Parent = workspace
	o.char:PivotTo(o.rootCF)
	local cam = workspace.CurrentCamera
	local s = { char = o.char, root = o.root, rootCF = o.rootCF, folder = folder, phase = "show", t = 0, t0 = os.clock(), token = token,
		onDone = o.onDone, prof = profileFor(index, "full"), gun = gunFor(index, true), index = index,
		camFrom = cam and cam.CFrame, fovFrom = cam and cam.FieldOfView or 70 } :: any
	s.gun.handle.Anchored = true
	s.gun.handle.CFrame = CF(0, -500, 0)
	s.gun.model.Parent = folder
	simple = s
	local low = 1 - 0.3 * s.prof.w
	s.conn = RunService.PreSimulation:Connect(function()
		s.t = (os.clock() - s.t0) / PACE
		local t, prof = s.t, s.prof
		if t >= prof.T or not s.char.Parent or not s.root.Parent then
			endSimple(true)
			return
		end
		pcall(hideTool, s, true)
		local home = s.rootCF * CF(1.25, 0.75, -1.5) -- in front of the right shoulder, barrel down the lane
		if t < prof.fall then
			return
		elseif t < prof.catch then
			local k = (t - prof.fall) / (prof.catch - prof.fall)
			s.gun.handle.CFrame = home * CF(0, prof.height * (1 - k * k), 0) * ANG((1 - k) * math.pi * 2 * prof.turns, 0, 0)
			whistle(s, 0.3 + 0.7 * k, 1.5 - 0.7 * k)
			return
		end
		if not s.landed then
			s.landed = true
			whistle(s, 0)
			sound(s, "drop_catch", 1.25 * low)
			sound(s, "drop_stomp", 1.3 * low, 0.35 + 0.65 * prof.w)
		end
		if t >= prof.slap and not s.ready then
			s.ready = true
			sound(s, "drop_slap", low)
			sound(s, "drop_ready")
		end
		local a = t - prof.catch
		local swing = math.exp(-a * 7) * sin(a * 16)
		s.gun.handle.CFrame = home * CF(0, -(0.5 + 0.6 * prof.w) * swing, 0) * ANG(-rad(26) * swing, 0, 0)
	end)
	return token
end

-- begin the show for our own character. Returns a token (passed to onDone when the scope may open) or nil
function GunDrop.Start(o: any): number?
	local index = o.gun()
	local old = mine
	if old and old.char ~= o.char then
		release(old)
		old = nil
	end
	local s = newSession(o.char, o.hum, o.root, false)
	if not s then
		if old then
			release(old)
		end
		return startSimple(o, index)
	end
	takeOver(old, s)
	mine = s -- (before release: it stops the step when nobody is left)
	if old then
		release(old)
	end
	token += 1
	local short = lastShown.gun == index and os.clock() - lastShown.t < SHORT_WINDOW
	lastShown.gun, lastShown.t = index, os.clock()
	s.phase, s.token, s.getGun, s.onDone = "show", token, o.gun, o.onDone
	-- feet on the strip itself (o.rootCF only knows Config's height)
	local lift = s.ground - (o.rootCF.Position.Y - s.up)
	if math.abs(lift) > 1 then
		s.ground -= lift
		lift = 0
	end
	s.rootCF = o.rootCF + V3(0, lift, 0)
	s.prof = profileFor(index, if short then "short" else "full")
	s.gun = gunFor(index, true)
	s.gun.handle.CFrame = CF(0, -500, 0)
	s.gun.model.Parent = s.folder
	local cam = workspace.CurrentCamera
	s.camFrom, s.fovFrom = cam and cam.CFrame, cam and cam.FieldOfView or 70
	s.index = index
	if cam and (cam.CFrame.Position - (o.root.CFrame * V3(0, 1.5, 0))).Magnitude < 2 then
		s.firstPerson = {} -- the camera script has hidden the body: show it once the camera has left the head
		for _, d in ipairs(o.char:GetDescendants()) do
			if (d:IsA("BasePart") or d:IsA("Decal")) and not d:FindFirstAncestorOfClass("Tool") then
				table.insert(s.firstPerson, d)
			end
		end
	end
	return token
end

-- throw the gun back into the sky. The mode is over: the character can walk, only the upper body plays
function GunDrop.Leave(char: Model, hum: Humanoid, root: BasePart, other: any?)
	if not other then
		endSimple(false)
	end
	local old = other or mine
	if not old or old.char ~= char or old.phase == "leave" then
		return
	end
	local early = old.phase == "show" and old.t < old.prof.catch
	local cf = early and old.t > old.prof.fall and old.gun.handle.CFrame or nil
	if early and not cf then
		release(old) -- nothing in the scene yet
		return
	end
	local index = old.index
	local remote = old.remote
	local s = newSession(char, hum, root, remote)
	if s then
		takeOver(old, s)
		if remote then
			others[char] = s
		else
			mine = s
		end
	end
	release(old)
	if not s then
		return
	elseif remote and tier() ~= "FULL" then
		s.t = 1 -- (cheap: other players' guns just go away)
		release(s)
		return
	end
	s.phase, s.early = "leave", early
	s.index = index
	s.gun = gunFor(index, not remote)
	s.gun.model.Parent = s.folder
	if cf then
		s.gun.handle.CFrame = cf
	else
		attach(s)
	end
	if not remote then
		lastShown.t = os.clock()
	end
end

function GunDrop.Cancel()
	endSimple(false)
	if mine then
		release(mine)
	end
end

----------------------------------------------------------------------------
-- v28 KICK: a training shot jumps through the arm and the shoulders of our own character. One spring on top of whatever the
-- Animator plays; it lives for half a second after the last shot and gives the joints back.
----------------------------------------------------------------------------
local KICK = { RS = V3(38, 0, 0), Waist = V3(-7, 5, 0), Neck = V3(5, -4, 0) } -- degrees at full kick (+X = up / back)
local kickS: any = nil
local function kickEnd()
	local k = kickS
	if not k then
		return
	end
	kickS = nil
	k.conn:Disconnect()
	for _, j in ipairs(k.list) do
		if j.last then
			pcall(function()
				if nearCF(j.inst.Transform, j.last) then
					j.inst.Transform = j.base
				end
			end)
		end
	end
end

function GunDrop.Kick(char: Model?, power: number?)
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not char or not root or tier() == "OFF" or (mine and mine.char == char) then
		return
	end
	if kickS and kickS.char ~= char then
		kickEnd()
	end
	if not kickS then
		local rig = getRig(char, root)
		if not rig then
			return -- (an avatar we cannot pose)
		end
		local k = { char = char, x = 0, v = 0, list = {} } :: any
		for key, turn in pairs(KICK) do
			local j = rig.J[key]
			if j then
				table.insert(k.list, { inst = j.inst, a = j.c0ri, b = j.c0ri:Inverse(), turn = turn })
			end
		end
		k.conn = RunService.PreSimulation:Connect(function(dt: number)
			if mine or not char.Parent or (math.abs(k.x) < 0.004 and math.abs(k.v) < 0.1) then
				kickEnd()
				return
			end
			local h = math.min(dt, 0.05) / 2
			for _ = 1, 2 do
				k.v += (-560 * k.x - 19 * k.v) * h
				k.x += k.v * h
			end
			local x = math.clamp(k.x, -0.6, 1.5)
			for _, j in ipairs(k.list) do
				local cur = j.inst.Transform
				if not (j.last and nearCF(cur, j.last)) then
					j.base = cur
				end
				local q = ANG(rad(j.turn.X * x), rad(j.turn.Y * x), 0)
				j.last = j.a * q * j.b * j.base -- turned in the axes of the parent
				j.inst.Transform = j.last
			end
		end)
		kickS = k
	end
	kickS.v += 34 * math.clamp(tonumber(power) or 1, 0, 2.2)
end

----------------------------------------------------------------------------
-- camera of the show: beside the player, follows the gun down, dips with the weight, leans in at the end
----------------------------------------------------------------------------
function GunDrop.Camera(): (CFrame?, number)
	local s = mine or simple
	if not s or s.phase == "leave" then
		return nil, 70
	end
	local prof = s.prof
	local root = s.rootCF or s.root.CFrame
	local t = math.min(s.t, prof.T)
	if not s.camOff then
		s.camOff = V3(9, 1.3, -1.2)
		-- keep walls and stalls out of the picture
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { s.char, s.folder }
		local from = root * V3(0, 1.3, 0)
		local dir = root * s.camOff - from
		local hit = workspace:Raycast(from, dir * 1.1, rp)
		if hit then
			s.camOff *= math.clamp((hit.Position - from).Magnitude / dir.Magnitude - 0.1, 0.45, 1)
		end
	end
	local calm = false
	pcall(function()
		calm = (game:GetService("GuiService") :: any).ReducedMotionEnabled == true
	end)
	local m = if calm then 0.3 else 1
	local up = EASE.io(math.clamp(t / (prof.catch * 0.75), 0, 1)) -- look up with the player, early enough to see it come ...
	local fall = EASE.in2(math.clamp((t - prof.fall) / (prof.catch - prof.fall), 0, 1)) -- ... follow the gun down ...
	-- ... and the catch pulls the view down past the end point and lets it spring back
	local a = math.max(0, t - prof.catch)
	local down = (1 - math.exp(-a * 13) * (math.cos(a * 17) + 0.5 * math.sin(a * 17)))
	local b = math.max(0, t - prof.low)
	local kick = if t > prof.low then (0.1 + 0.32 * prof.w) * math.exp(-b * 11) * sin(b * 38) * m else 0
	local close = EASE.io(math.clamp((t - prof.slap) / (prof.T - prof.slap), 0, 1))
	local dive = math.clamp((t - (prof.T - 0.13)) / 0.13, 0, 1) ^ 2 * m -- the eye goes to the scope
	local look = V3(0, 0.8 + 3 * up - 1.6 * fall - (1.5 + 0.7 * prof.w) * down + 0.7 * close, -1.8)
	local off = s.camOff * (1 - 0.16 * close - 0.45 * dive)
	local eye = off + V3(0, 0.35 * down - 0.7 * up * (1 - fall) + 0.5 * dive, 0.6 * dive)
	local cf = CFrame.lookAt(root * eye, root * look) * CF(0, -kick, 0) * ANG(rad(kick * 1.5), 0, rad(kick * 2.5))
	local k = EASE.io(math.clamp(t / 0.24, 0, 1))
	local fov = 66 - 9 * close - 14 * dive - (3 + 3 * prof.w) * math.exp(-a * 10) * (if t > prof.catch then m else 0)
	if k < 1 and s.camFrom then
		cf = s.camFrom:Lerp(cf, k)
		fov = s.fovFrom + (fov - s.fovFrom) * k
	end
	return cf, fov
end

----------------------------------------------------------------------------
-- other players: their Tool appearing / disappearing on the strip is all we need
----------------------------------------------------------------------------
local function remoteDrop(char: Model, tool: Instance)
	task.defer(function() -- (the character's own position may arrive with the same packet)
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local cam = workspace.CurrentCamera
		if tool.Parent ~= char or others[char] or not hum or not root or not cam or tier() == "OFF" then
			return
		end
		if not GunDrop.inStrip(root.Position) or (cam.CFrame.Position - root.Position).Magnitude > REMOTE_DIST then
			return
		end
		local index = tonumber(tool:GetAttribute("GunIndex")) or 1
		local s = newSession(char, hum, root, true)
		if s then
			s.phase, s.inStrip, s.index = "show", GunDrop.inStrip, index
			s.getGun = function()
				return index
			end
			s.prof = profileFor(index, "remote")
			s.gun = gunFor(index, false)
			s.gun.handle.CFrame = CF(0, -500, 0)
			s.gun.model.Parent = s.folder
			others[char] = s
		end
	end)
end

function GunDrop.Init(o: any)
	if GunDrop.inStrip then
		return
	end
	GunDrop.inStrip = o.inStrip
	local function onChar(char: Model)
		char.ChildAdded:Connect(function(c)
			if c.Name == "Blaster" then
				remoteDrop(char, c)
			end
		end)
		char.AncestryChanged:Connect(function(_, parent)
			if not parent and others[char] then
				release(others[char])
			end
		end)
	end
	local function onPlayer(plr: Player)
		if plr == Players.LocalPlayer then
			return
		end
		plr.CharacterAdded:Connect(onChar)
		if plr.Character then
			onChar(plr.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, plr in ipairs(Players:GetPlayers()) do
		onPlayer(plr)
	end
end

GunDrop._test = { gunFor = gunFor, profileFor = profileFor, sample = sample, solve = solve, getRig = getRig, AIM = AIM, others = others,
	mine = function() return mine end, bound = function() return stepConn ~= nil end }

return GunDrop
