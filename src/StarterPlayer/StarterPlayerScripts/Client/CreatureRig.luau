-- Snipe for Monsters :: PROJECT TITAN. Bones: legs that step, heads that look, jaws, tails, arms, wings, soft spines.
-- Works on top of MonsterMotion: that says how the whole body goes, this makes the limbs do it. A monster whose mesh has no bones
-- (the old import) gives From() = nil and moves exactly as before.
--   * A foot on the ground stays on its spot. Where it is follows from the distance walked alone (same on every client, no rays, no
--     memory), so there is nothing that can slide or drift. Thigh, shin and foot bend to reach it whatever the body does.
--   * Feet are set down half a step ahead and leave half a step behind; the step is as long as the leg allows (Tune).
--   * Bones by name, made by tools/titan/skin.py: Body > Head > Jaw | Leg<i>A > B > C (thigh, shin, foot) | Arm<i>A > B |
--     Tail1 > 2 > 3 | Wing<i> | Spine1 > 2 > 3 (only without legs). An importer prefix ("S005_Head") is fine.
--   * Raycasts and hit boxes do not follow bones in Roblox, so nothing here changes what can be shot.
-- From(body, rest, s) -> rig?   Tune(rig, m)   Pose(rig, m, ...) -> body CFrame relative to the feet   Flail / Curl / Rest(rig)   Check(rig) -> problems
local CreatureRig = {}

local sin, cos, floor, sqrt, pi, exp = math.sin, math.cos, math.floor, math.sqrt, math.pi, math.exp
local atan2 = math.atan2
local clamp, min, max, abs = math.clamp, math.min, math.max, math.abs
local TAU = 2 * pi
local V3, CN, ANG = Vector3.new, CFrame.new, CFrame.Angles
local ID = CFrame.new()

local ok, P = pcall(function()
	return require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("CreatureProfiles"))
end)
local PROFILES: any = if ok then P else {}

local function ss(a: number, b: number, x: number): number
	x = clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end

-- the shortest turn that brings direction a onto direction b
local function turn(a: Vector3, b: Vector3): CFrame
	local c = a:Cross(b)
	local w = a.Magnitude * b.Magnitude + a:Dot(b)
	local n = sqrt(c.X * c.X + c.Y * c.Y + c.Z * c.Z + w * w)
	if n < 1e-6 then
		return ID
	end
	return CN(0, 0, 0, c.X / n, c.Y / n, c.Z / n, w / n)
end

local function hinge(axis: Vector3, a: number): CFrame
	local n = sin(a / 2)
	return CN(0, 0, 0, axis.X * n, axis.Y * n, axis.Z * n, cos(a / 2))
end

-- how long a foot is down (part of its cycle) and how high it goes (part of the leg)
local STEP = {
	S = { d = 0.56, up = 0.3 },
	W = { d = 0.58, up = 0.24 },
	T = { d = 0.42, up = 0.26 },
	H = { d = 0.4, up = 0.1 },
	K = { d = 0.62, up = 0.16 },
	C = { d = 0.55, up = 0.2 },
	L = { d = 0.6, up = 0.2 },
	F = { d = 0.6, up = 0 },
}
CreatureRig.Step = STEP

function CreatureRig.From(body: any, rest: CFrame, s: number): any
	local bones: { [string]: any } = {}
	local any_ = false
	for _, d in ipairs(body:GetDescendants()) do
		if d:IsA("Bone") then
			local n = string.match(d.Name, "^S%d%d%d_(.+)$") or d.Name
			bones[n] = d
			any_ = true
		end
	end
	if not any_ or not bones.Body then
		return nil
	end
	local r: any = { list = {}, legs = {}, arms = {}, tail = {}, wings = {}, spine = {}, s = s }
	-- where a joint is at rest, seen from the feet (front = -Z)
	local function world(b: any): CFrame
		local cf = b.CFrame
		local q = b.Parent
		while q and q ~= body do
			if q:IsA("Bone") then
				cf = q.CFrame * cf
			end
			q = q.Parent
		end
		return rest * cf
	end
	local function joint(n: string): any
		local b = bones[n]
		if not b then
			return nil
		end
		local w = world(b)
		local rot = w.Rotation
		local j = { b = b, p = w.Position, rot = rot, inv = rot:Inverse(), plain = rot.RightVector.X > 0.99999 and rot.UpVector.Y > 0.99999 }
		table.insert(r.list, j)
		return j
	end
	r.body = joint("Body")
	r.head = joint("Head")
	r.jaw = joint("Jaw")
	local pf = PROFILES[s] or {}
	local h = tonumber(pf.h) or 1
	local size = 0
	for i = 0, 11 do
		local a, b, c = joint("Leg" .. i .. "A"), joint("Leg" .. i .. "B"), joint("Leg" .. i .. "C")
		if not (a and b and c) then
			break
		end
		local up, low = (b.p - a.p).Magnitude, (c.p - b.p).Magnitude
		local stub = string.sub(pf.legs or "", i + 1, i + 1) == "s" or up < 1e-3 or low < 1e-3
		local across = c.p - a.p
		local along = across.Magnitude
		-- which way the knee points: away from the line hip - ankle, or forward when the leg is straight
		local pole = b.p - (a.p + across * (if along > 1e-3 then (b.p - a.p):Dot(across) / (along * along) else 0))
		if pole.Magnitude < 0.04 * (up + low) then
			pole = V3(0, 0, if c.p.Z > 0 then 1 else -1)
			pole -= if along > 1e-3 then across * (pole:Dot(across) / (along * along)) else Vector3.zero
			pole = if pole.Magnitude > 1e-3 then pole else V3(1, 0, 0)
		end
		table.insert(r.legs, { a = a, b = b, c = c, up = up, low = low, L = up + low, stub = stub, pole = pole.Unit, side = if c.p.X > 0 then 1 else -1, across = across, va = b.p - a.p, vb = c.p - b.p })
		size = max(size, a.p.Y)
	end
	for i = 0, 3 do
		local a, b = joint("Arm" .. i .. "A"), joint("Arm" .. i .. "B")
		if a then
			table.insert(r.arms, { a = a, b = b, side = if (b or a).p.X > 0 then 1 else -1, down = if b then (b.p - a.p).Unit.Y else -1 })
		end
		local w = joint("Wing" .. i)
		if w then
			table.insert(r.wings, { a = w, side = if w.p.X > 0 then 1 else -1 })
		end
	end
	for i = 1, 3 do
		local t, q = joint("Tail" .. i), joint("Spine" .. i)
		if t then
			table.insert(r.tail, t)
		end
		if q then
			table.insert(r.spine, q)
		end
	end
	-- crown and halo sit on the head: hats = { weld or index, where they are at rest }, filled by who moves them
	r.hats = {}
	-- the coloured shell of a mutation has bones of its own; they do what the first ones do
	r.twins = {}
	local model = body.Parent
	if model and typeof(model) == "Instance" then
		for _, d in ipairs(model:GetChildren()) do
			if d ~= body and d:IsA("BasePart") and d.Name == "MutationSkin" then
				for _, q in ipairs(d:GetDescendants()) do
					local own = q:IsA("Bone") and bones[string.match(q.Name, "^S%d%d%d_(.+)$") or q.Name]
					if own then
						table.insert(r.twins, { own, q })
					end
				end
			end
		end
	end
	pcall(function() -- debug view: workspace attribute TitanDebug = true before Play shows every joint in Studio
		if workspace:GetAttribute("TitanDebug") == true then
			for _, j in ipairs(r.list) do
				j.b.Visible = true
			end
		end
	end)
	r.clear = (tonumber(pf.clear) or 0) / h -- free height under the belly, part of the height
	r.lying = #r.spine == 3 and abs(r.spine[3].p.Z - r.spine[1].p.Z) > abs(r.spine[3].p.Y - r.spine[1].p.Y)
	-- who steps when: across and front to back in turn (two legs: left, right; four: crosswise; six: in threes)
	table.sort(r.legs, function(x, y)
		return x.c.p.Z < y.c.p.Z
	end)
	local n = { [1] = 0, [-1] = 0 }
	local z0, z1 = math.huge, -math.huge
	for _, l in ipairs(r.legs) do
		l.rank = n[l.side]
		n[l.side] += 1
		l.group = (l.rank + (if l.side > 0 then 0 else 1)) % 2
		z0, z1 = min(z0, l.c.p.Z), max(z1, l.c.p.Z)
	end
	for _, l in ipairs(r.legs) do
		l.hind = #r.legs > 2 and l.c.p.Z > (z0 + z1) / 2
	end
	r.paws = {} -- the foremost foot of each side
	for _, l in ipairs(r.legs) do
		local i = if l.side > 0 then 1 else 2
		r.paws[i] = r.paws[i] or l
	end
	local hy = 0
	for _, l in ipairs(r.legs) do
		hy += l.a.p.Y / #r.legs
	end
	r.hy = hy
	r.stub = #r.legs > 0
	for _, l in ipairs(r.legs) do
		r.stub = r.stub and l.stub
	end
	return r
end

-- fits the step to the legs. m = MonsterMotion.New(...); only its stride changes
function CreatureRig.Tune(r: any, m: any)
	local g = m.gait
	local st = STEP[g] or STEP.W
	r.st = st
	r.crouch = 0
	r.belly = 1 - clamp(r.clear / 0.12, 0, 1) -- 1 = it lies on the floor
	if #r.legs == 0 or g == "F" then
		return
	end
	local two = g == "S" or g == "W" or g == "K" or g == "C" -- one stride = one step, a leg's cycle is two
	r.two = two
	local want = st.d * m.stride * (if two then 2 else 1)
	local low = min(0.5 * r.clear * m.h, 0.12 * m.h) -- it may go down this far on its legs
	local S = want
	for _, l in ipairs(r.legs) do
		if l.stub then
			S = min(S, 0.3 * m.h)
		else
			local hv = l.a.p.Y - l.c.p.Y - low
			local x, z = l.a.p.X - l.c.p.X, l.a.p.Z - l.c.p.Z
			local far = 2 * (sqrt(max(0, (0.97 * l.L) ^ 2 - hv * hv - x * x)) - 0.35 * abs(z))
			if far < 0.2 * m.h then -- too short to stride: the foot itself has to travel, like a stub
				l.stub = true
				far = 0.3 * m.h
			end
			S = min(S, far)
		end
	end
	for _, l in ipairs(r.legs) do
		if not l.stub then
			local x, z = l.a.p.X - l.c.p.X, l.a.p.Z - l.c.p.Z
			local far = 0.5 * S + 0.35 * abs(z)
			r.crouch = clamp(max(r.crouch, l.a.p.Y - l.c.p.Y - sqrt(max(0, (0.97 * l.L) ^ 2 - far * far - x * x))), 0, low)
		end
		l.lift = if l.stub then 0.6 * st.up * m.h else max(st.up * l.L, 0.09 * m.h)
		-- where in the cycle it is (c = 0: just set down)
		local d = st.d
		if g == "S" then -- the foot comes down exactly when the body falls
			l.ph = 0.5 + 0.5 * l.group + (if l.hind then 0.07 else 0)
		elseif two then
			l.ph = d - (d - 0.5) / 2 + 0.5 * l.group + (if l.hind then 0.09 else 0)
		elseif g == "T" and #r.legs > 2 then
			l.ph = d - (if l.hind then 0.5 else 0) + 0.045 * l.side
		elseif g == "H" then
			l.ph = if l.hind then -0.03 else 0.015 * l.side
		else
			l.ph = d + 0.5 * l.group
		end
	end
	S *= 0.94 + 0.06 * (m.k or 1)
	r.S = S
	m.stride = S / st.d / (if two then 2 else 1)
end

-- a whole model from MonsterMeshes.Build, for shows (hatch, boss, hands): rig + motion, or nil when it has no bones
function CreatureRig.Of(model: any): (any, any)
	local body = model and model:FindFirstChild("Body")
	if not body or model:GetAttribute("IsMesh") ~= true then
		return nil, nil
	end
	local s = tonumber(model:GetAttribute("Species")) or 1
	local r = CreatureRig.From(body, model:GetPivot():ToObjectSpace(body.CFrame), s)
	if not r then
		return nil, nil
	end
	local Motion = require(script.Parent:WaitForChild("MonsterMotion")) :: any
	local fine, k = pcall(model.GetScale, model)
	k = if fine and type(k) == "number" then k else 1
	local function a(n: string, d: number): number
		return (tonumber(model:GetAttribute(n)) or d) * k
	end
	local m = Motion.New(s, nil, s * 7 + 3, a("MeshH", 7), a("MeshW", 5) / 2, a("MeshD", 5) / 2, 0.8)
	CreatureRig.Tune(r, m)
	return r, m
end

local function set(j: any, q: CFrame)
	j.b.Transform = if j.plain then q else j.inv * q * j.rot
end

local function twins(r: any)
	for _, t in ipairs(r.twins) do
		t[2].Transform = t[1].Transform
	end
end

local function slide(j: any, by: Vector3, q: CFrame)
	j.b.Transform = if j.plain then CN(by) * q else CN(j.inv * by) * (j.inv * q * j.rot)
end

-- one leg: ankle to `at`, foot turned by `foot` (both seen from the tipped body). Knee on the side it was built on
local function reach(l: any, at: Vector3, foot: CFrame, up: number)
	local A, B = l.up, l.low
	local hip = l.a.p
	local over = at.Y - (hip.Y + 0.5 * l.across.Y) -- a leg never folds up more than half: close to the hip it would whirl round
	if over > 0 and l.across.Y < -0.5 * l.L then
		at -= V3(0, min(over, 0.85 * up), 0) -- (never into the floor)
	end
	local v = at - hip
	local n = v.Magnitude
	if n < 1e-4 then
		return
	end
	local near = 0.5 * l.L - n
	local to = if near > 0 then v + l.across.Unit * (1.6 * near) else v -- close to the hip the direction means little: keep the one it was built with
	local u = to.Unit
	local k = clamp(to.Magnitude, max(abs(A - B) + 1e-3, 0.3 * l.L), 0.995 * l.L)
	-- first the whole leg swings onto its line, then thigh and shin hinge in its own plane: the knee can never flip over
	local whole = turn(l.across, u)
	local pole = whole * l.pole
	local axis = u:Cross(pole)
	local x = (A * A - B * B + k * k) / (2 * k)
	local y = sqrt(max(0, A * A - x * x))
	local kn = u * x + pole * y -- hip to knee
	local va, vb, kb = whole * l.va, whole * l.vb, u * k - kn
	local qa = hinge(axis, atan2(va:Cross(kn):Dot(axis), va:Dot(kn))) * whole
	local qb = hinge(axis, atan2(vb:Cross(kb):Dot(axis), vb:Dot(kb))) * whole
	set(l.a, qa)
	local ia, ib = qa:Inverse(), qb:Inverse()
	local by = v - u * k -- what the bend could not do: knee and ankle give a bit, so the foot can stay where it stands
	local e = by.Magnitude
	if e > 1e-3 then
		by *= 0.5 * min(1, (if n > k then 0.22 else 0.6) * l.L / e)
		slide(l.b, ia * by, ia * qb)
		slide(l.c, ib * by, ib * foot)
	else
		set(l.b, ia * qb)
		set(l.c, ib * foot)
	end
end

-- walked, clock as for MonsterMotion; amp 0 = stands, 1 = walks; the seven from MonsterMotion (already faded by amp);
-- scare 0..1: jaw open, arms and wings up. Returns where the body goes, from the feet; the caller must not squash it
function CreatureRig.Pose(r: any, m: any, walked: number, clock: number, amp: number, lift: number, side: number, surge: number, pitch: number, yaw: number, roll: number, sy: number, scare: number?, air: number?): CFrame
	local h, g = m.h, m.gait
	local fear = scare or 0
	local still = 1 - amp
	local mood = m.mood or {}
	local spin = mood.spin or 0 -- once round: all of it, legs too
	yaw -= spin
	local u = walked / m.stride + m.u0
	if g == "K" or g == "C" then
		u = (walked + surge) / m.stride
	end
	-- it looks round with its head, the body follows a little
	local turnHead = 0
	if r.head then
		turnHead = clamp(yaw * (0.72 * still + 0.25 * amp), -0.75, 0.75)
		yaw -= turnHead
	end
	local n = #r.legs
	local hy = r.hy
	if n > 0 and g ~= "F" then
		lift += (sy - 1) * 0.75 * max(hy, 0.25 * h) - r.crouch * (0.3 + 0.7 * amp)
		lift = max(lift, -0.6 * r.clear * h)
	else
		hy = 0
		lift += (sy - 1) * 0.3 * h * (if g == "H" then 1 else 0)
		lift = max(lift, 0)
	end
	if r.belly > 0 or n == 0 then
		local a, b = m.hw * abs(sin(roll)), m.hd * abs(sin(pitch))
		lift += 0.72 * (if a > b then a + 0.35 * b else b + 0.35 * a) * (if n == 0 then 1 else r.belly)
	end
	local tip = ANG(0, yaw, 0) * ANG(pitch, 0, roll)
	local T = CN(side, lift + hy, -surge) * tip * CN(0, -hy, 0)
	if r.skip then -- small on the screen: the limbs only every other frame (the caller says when)
		return if spin ~= 0 then T * ANG(0, spin, 0) else T
	end
	if n > 0 then
		local Ti = T:Inverse()
		local back = tip:Inverse()
		local st = r.st
		local d, S = st.d, r.S or 0
		local onPath = if g == "K" or g == "C" then surge else 0
		if g == "H" then
			onPath = -clamp(0.176 * m.stride, 0, m.slack) * amp
		end
		for _, l in ipairs(r.legs) do
			local f0 = l.c.p
			local z, y, fp = 0, 0, 0
			if g == "F" then -- hangs and trails
				local w = clock * 1.9 * m.k + m.o + l.rank * 0.8 + l.side * 0.5
				y = lift + 0.03 * h * sin(w)
				z = -0.05 * h * amp + 0.03 * h * cos(w) - surge
				fp = -0.35 - 0.15 * sin(w)
			elseif amp > 0.01 then
				local c = (if r.two then u * 0.5 else u) + l.ph
				c -= floor(c)
				if c < d then -- on the ground: goes back exactly as fast as the body goes on
					z = S * (0.5 - c / d)
					fp = -0.45 * ss(0.8, 1, c / d) -- the heel comes up first
				else
					local q = (c - d) / (1 - d)
					-- leaves and meets the floor at the floor's own speed: no skid at either end
					z = S * (ss(0, 1, q) - 0.5 - (1 - d) / d * q * (1 - q) * (1 - 2 * q))
					if g == "S" then
						y = if q < 0.62 then ss(0, 0.62, q) else 1 - ((q - 0.62) / 0.38) ^ 3
					else
						y = sin(pi * q ^ 0.82)
					end
					y *= l.lift
					if g == "H" then
						y = max(y, lift * (1 - 0.35 * sin(pi * q)) + 0.0)
						y *= ss(0, 0.12, q) * (1 - ss(0.9, 1, q))
					end
					fp = -0.45 * (1 - ss(0, 0.3, q)) - 0.35 * sin(pi * min(1, q / 0.6)) + 0.3 * sin(pi * clamp((q - 0.5) / 0.5, 0, 1))
				end
				z = (z + onPath) * amp
				y *= amp
				fp *= amp * (if l.stub then 0.5 else 1)
			end
			if mood.paw and still > 0.5 and l == r.paws[if (mood.dir or 1) > 0 then 1 else 2] then -- one foot up: stomps, rakes the ground
				y += mood.paw * (if l.stub then 0.09 else 0.16) * h * still * (1 - 0.6 * max(0, mood.rake or 0))
				z += (mood.rake or 0) * 0.1 * h * still
				fp -= 0.3 * mood.paw * still
			end
			y += 0.85 * (air or 0) -- (leaps aside: the feet come along)
			y += max(0, fear * 0.02 * h * sin(clock * 38 + l.rank + l.side)) -- (trembles)
			if l.stub then
				local at = Ti * V3(f0.X, f0.Y + y, f0.Z - z)
				local by = at - f0
				local up, low = l.a, l.c
				local q = back * ANG(fp, 0, 0)
				-- a short foot has no knee: it goes where it must, the skin above it follows
				local half = by * 0.45
				up.b.Transform = if up.plain then CN(half) else CN(up.inv * half)
				local mid = by * 0.3
				l.b.b.Transform = if l.b.plain then CN(mid) else CN(l.b.inv * mid)
				local rest = by - half - mid
				low.b.Transform = if low.plain then CN(rest) * q else low.inv * CN(rest) * q * low.rot
			else
				local toe = ANG(fp, 0, 0)
				local ank = V3(0, f0.Y, 0)
				local at = V3(f0.X, y, f0.Z - z) + toe * ank
				-- it turns over its toes: the ankle rises with the heel
				at += V3(0, abs(sin(fp)) * 0.25 * f0.Y, 0)
				reach(l, Ti * at, back * toe, y)
			end
		end
	end
	local a = if g == "T" or g == "H" or g == "L" then TAU * u else pi * u
	local b = sin(clock * m.t.breath * m.k + m.o)
	-- head: stays level while the body rocks, nods with the step, looks
	if r.head then
		local nod = (if r.two then 0.05 * cos(2 * a + 0.6) else 0.06 * sin(a + 2.2)) * amp + 0.02 * b * still
		local q = ANG(clamp(nod - 0.6 * pitch + (mood.headP or 0) * still, -0.6, 0.55), clamp(turnHead + (mood.headY or 0) * still, -0.95, 0.95), clamp(-0.6 * roll + 0.12 * turnHead + (mood.headR or 0) * still, -0.45, 0.45))
		set(r.head, q)
		r.headCF = CN(r.head.p) * q * CN(-r.head.p)
	end
	if r.jaw then
		-- pants; standing, it snaps twice now and then
		local x = clock / (3.6 * m.k) + m.o
		local q = (x - floor(x)) * 3.6 * m.k
		local snap = if q < 0.7 then abs(sin(q / 0.7 * TAU)) else 0
		local open = 0.05 + 0.05 * b + 0.06 * amp * (0.5 + 0.5 * sin(2 * a)) + 0.3 * snap * still * (if mood.jaw or m.nap and m.nap > 0.1 then 0 else 1) + 0.42 * fear + (mood.jaw or 0) * still
		set(r.jaw, ANG(-open, 0, 0))
	end
	for i, q in ipairs(r.arms) do
		local s = q.side
		local w = if g == "H" then -0.6 * sin(pi * clamp((u - floor(u) - 0.35) / 0.65, 0, 1)) else 0.42 * s * cos(a + (i > 2 and 1 or 0))
		local shake = fear * sin(clock * 21 + s) * 0.25
		local down = clamp(-q.down * 1.2, 0.35, 1) -- arms held out swing less than arms that hang
		set(q.a, ANG(w * amp * down + 0.04 * b + 0.7 * fear + 0.8 * (mood.arm or 0) * still + shake, 0.05 * s * b * still, s * (0.05 + 0.03 * b + 0.25 * fear + 0.2 * (mood.arm or 0) * still)))
		if q.b then
			set(q.b, ANG(0.14 * amp * (1 + w) + 0.05 * sin(clock * 1.7 + m.o + s) * still + 0.35 * fear, 0, 0))
		end
	end
	for i, j in ipairs(r.tail) do
		local w = sin((if amp > 0.5 then a else clock * 1.6 * m.k + m.o) - 0.85 * i)
		set(j, ANG(0.05 * cos(clock * 1.1 + m.o - 0.7 * i) - 0.25 * pitch + 0.12 * fear, (0.13 + 0.05 * i) * w * (1 + (mood.tail or 0) * still) - 0.35 * clamp(yaw, -1, 1), 0))
	end
	for _, q in ipairs(r.wings) do
		local s = q.side
		local w = if g == "F" then 0.42 * sin(clock * 6.2 * m.k + m.o) else 0.06 * b + 0.12 * amp * sin(a * 2)
		set(q.a, ANG(0, 0, s * (w + 0.7 * (mood.wing or 0) * still + 0.35 * fear * (1 + sin(clock * 24)))))
	end
	if #r.spine == 3 then
		local f = if g == "F" then clock * 1.7 * m.k + m.o elseif amp > 0.5 then a else clock * 1.1 * m.k + m.o
		local A = (if g == "L" then 0.2 else 0.09) * (0.45 + 0.55 * amp) + 0.1 * fear
		for i, j in ipairs(r.spine) do
			if r.lying then
				set(j, ANG(0.03 * sin(clock * 1.3 + m.o - i), A * sin(f - 1.05 * i), 0))
			else
				set(j, ANG(0.6 * A * sin(f * 1 + 0.9 - 0.8 * i) - 0.12 * pitch, 0.35 * A * sin(f - i), (if i == 1 then 0.4 else 0.8) * A * sin(f - 0.9 * i)))
			end
		end
	end
	twins(r)
	return if spin ~= 0 then T * ANG(0, spin, 0) else T
end

-- off the ground: thrown by a shot or held in two hands. w 0..1 = how hard it kicks
function CreatureRig.Flail(r: any, m: any, clock: number, w: number)
	local f = clock * (15 - 4 * min(1, m.h / 12)) + m.o
	local lazy = 1 - w
	for i, l in ipairs(r.legs) do
		local a = f + l.group * pi + i * 0.4
		local k = if l.stub then 0.5 else 1
		set(l.a, ANG((0.55 * sin(a) + 0.15) * w * k - 0.18 * lazy * k + 0.05 * lazy * sin(clock * 1.7 + i), 0, 0))
		set(l.b, ANG((-0.45 + 0.45 * sin(a + 1.2)) * w * k - 0.12 * lazy * k, 0, 0))
		set(l.c, ANG(-0.3 * k + 0.3 * w * sin(a + 2), 0, 0))
	end
	for i, q in ipairs(r.arms) do
		local a = f * 0.9 + i * 2.1
		set(q.a, ANG((0.5 + 0.5 * sin(a)) * w + 0.06 * sin(clock * 1.5 + i), 0, q.side * 0.3 * w * (1 + sin(a * 0.7))))
		if q.b then
			set(q.b, ANG(0.4 * w * sin(a + 1.4), 0, 0))
		end
	end
	if r.head then
		local q = ANG(0.16 * w * sin(f * 0.6), 0.3 * w * sin(f * 0.45 + 1) + 0.2 * lazy * sin(clock * 0.8), 0.1 * w * sin(f * 0.8))
		set(r.head, q)
		r.headCF = CN(r.head.p) * q * CN(-r.head.p)
	end
	if r.jaw then
		set(r.jaw, ANG(-(0.05 + 0.38 * w + 0.12 * w * sin(f * 1.3)), 0, 0))
	end
	for i, j in ipairs(r.tail) do
		set(j, ANG(0.1 * w * cos(f * 0.5 - i), (0.08 + 0.25 * w) * sin(f * (0.25 + 0.4 * w) - 0.8 * i), 0))
	end
	for _, q in ipairs(r.wings) do
		set(q.a, ANG(0, 0, q.side * (0.05 + 0.5 * w * sin(clock * 26))))
	end
	for i, j in ipairs(r.spine) do
		local a = (0.05 + 0.2 * w) * sin(f * 0.7 - 1.05 * i)
		set(j, if r.lying then ANG(0, a, 0) else ANG(0.4 * a, 0, a))
	end
	twins(r)
end

-- how it lies in its egg: legs, arms and tail drawn in, chin on its chest. k 1 = curled up, 0 = as it stands; k < 0 stretches
function CreatureRig.Curl(r: any, k: number)
	for _, l in ipairs(r.legs) do
		if not l.stub then
			local s = if l.pole.Z > 0 then -1 else 1
			set(l.a, ANG(0.75 * s * k, 0, 0))
			set(l.b, ANG(-1.3 * s * k, 0, 0))
			set(l.c, ANG(0.5 * s * k, 0, 0))
		end
	end
	for _, q in ipairs(r.arms) do
		set(q.a, ANG(0.3 * k, 0, -q.side * 0.25 * k))
		if q.b then
			set(q.b, ANG(0.7 * k, 0, 0))
		end
	end
	if r.head then
		local q = ANG(-0.4 * k, 0, 0)
		set(r.head, q)
		r.headCF = CN(r.head.p) * q * CN(-r.head.p)
	end
	if r.jaw then
		set(r.jaw, ANG(-0.5 * max(0, -k), 0, 0))
	end
	for _, j in ipairs(r.tail) do
		set(j, ANG(0, 0.55 * k, 0))
	end
	for _, q in ipairs(r.wings) do
		set(q.a, ANG(0, 0, -q.side * 0.5 * k))
	end
	for i, j in ipairs(r.spine) do
		set(j, if r.lying then ANG(0, 0.35 * k, 0) else ANG(-0.2 * k, 0, 0))
	end
	twins(r)
end

-- the mesh was made k times its size at From(): put the joints there too
function CreatureRig.Scale(r: any, k: number)
	for _, j in ipairs(r.list) do
		j.at0 = j.at0 or j.b.Position
		j.b.Position = j.at0 * k
	end
	for _, t in ipairs(r.twins) do
		t[3] = t[3] or t[2].Position
		t[2].Position = t[3] * k
	end
end

function CreatureRig.Rest(r: any)
	for _, j in ipairs(r.list) do
		j.b.Transform = ID
	end
	r.headCF = nil
	twins(r)
end

-- what is wrong with a rig (debug view, tests); empty = fine
function CreatureRig.Check(r: any, h: number): { string }
	local bad = {}
	for i, l in ipairs(r.legs) do
		if l.c.p.Y < -0.02 * h or l.c.p.Y > 0.45 * h then
			table.insert(bad, ("leg %d: ankle at %.2f of %.2f"):format(i, l.c.p.Y, h))
		end
		if not l.stub and l.L < 0.06 * h then
			table.insert(bad, ("leg %d is too short"):format(i))
		end
		if l.a.p.Y < l.c.p.Y then
			table.insert(bad, ("leg %d: hip under its ankle"):format(i))
		end
	end
	if #r.legs == 0 and #r.spine ~= 3 then
		table.insert(bad, "no legs and no spine")
	end
	return bad
end

return CreatureRig
