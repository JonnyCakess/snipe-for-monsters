-- Snipe for Monsters :: graphic effects (v18). Bold flat shapes with a dark ink edge, two or three colours, fast in, one held
-- key pose, slow out; studded brick debris. No textures, no uploaded images, no particles, no lights, no glow.
--
-- What the shapes are made of (all of it pooled, see POOLS):
--   stroke = one untextured Beam between two Attachments (cubic curve, width runs linearly from one end to the other), so one
--            stroke is a spike or half of a tapered brush mark. LightEmission 0 + LightInfluence 0 = flat colour, also black.
--   disc   = a flat cylinder that faces the camera (goo, bubbles, puffs), with a bigger ink disc behind it.
--   chip   = a studded brick or wedge that flies, bounces once and shrinks.
-- Shapes are drawn in a 2D plane: "face" (at a world point, facing the camera), "flat" (on the ground), "axis" (across a
-- direction), "tilt" (hoop round a point) or "screen" (just in front of the camera, 1 unit = half the screen height).
--
-- Every shape is a pure function of its age, one render step moves all of them, and that step is unbound when nothing is
-- alive; the pool is destroyed after POOL_IDLE seconds without effects. Nothing here touches hits, odds or timing.
-- FxTier: FULL everything; LITE smaller pools, fewer spikes, no screen strokes except for the rarest catches; OFF one small
-- plain star per event and nothing else. Effects of other players (pri = 1) may use only a part of the pool.
--
-- API: Muzzle(pos, dir, gun, opts?), Tracer(from, to, color), Hoop(pos, dir, color), Impact(pos, opts), Miss(pos, color?, dir?),
--   TooFar(pos), TooSlow(pos), Catch(pos, opts) , Swirl(center, opts) -> handle, Rays(center, opts) -> handle,
--   Reveal(center, opts), EggCrack(pos, n, r, color), EggGrow(pos, r, z, opts), EggCrouch(foot, r), FloorCracks(ground, r) -> handle,
--   LensHit(), EggPaint(pos, r), EggBurst(pos, r, opts), Star(pos, r, color, pri?), Bricks(pos, color, scale?, pri?),
--   TrainHit(pos, dummyIndex, manual) -> combo, DummyHit(model, dir, power), NearMiss(pos, dir, gun), CashPop(parent, x, y, z), PenUpgrade(cf, size), ZoneUnlocked(c1, c2),
--   FlightLines(on, color?), GunLook(gun), Watch(store), Clear(), Stats(). handle:Stop() lets a held shape leave.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local FxTier: any = nil
pcall(function()
	FxTier = require(script.Parent:WaitForChild("FxTier", 5))
end)

local Vfx = {}

local RENDER_NAME = "SFM_Vfx"
local POOL_IDLE = 12
local POOLS = {
	FULL = { stroke = 230, chip = 56, disc = 24 },
	PHONE = { stroke = 140, chip = 36, disc = 16 }, -- FULL on a touch-only device
	LITE = { stroke = 90, chip = 22, disc = 10 },
	OFF = { stroke = 24, chip = 0, disc = 0 },
}
local OTHERS = 0.35 -- share of the pool that other players' effects may fill
local HELD_MAX = 45 -- a held shape (swirl, rays) ends by itself after this long
local STEP = 1 / 15 -- turning shapes move on held poses, like drawings
local SCREEN_D = 2 -- studs between the camera and the screen plane
local TAU = math.pi * 2

local INK = Color3.fromRGB(17, 12, 26)
local WHITE = Color3.fromRGB(255, 255, 255)
local PAPER = Color3.fromRGB(255, 248, 226)
local BRASS = Color3.fromRGB(214, 168, 62)
local RED = Color3.fromRGB(255, 58, 58)
local V3, V0, UP = Vector3.new, Vector3.zero, Vector3.new(0, 1, 0)
local rgb = Color3.fromRGB
local sin, cos, clamp, floor = math.sin, math.cos, math.clamp, math.floor
local rng = Random.new()

local function rnd(a: number, b: number): number
	return rng:NextNumber(a, b)
end
local function out3(x: number): number
	x = 1 - clamp(x, 0, 1)
	return 1 - x * x * x
end
local function in2(x: number): number
	x = clamp(x, 0, 1)
	return x * x
end
local function light(c: Color3): Color3
	return c:Lerp(WHITE, 0.55)
end
-- near-black colours would vanish on the ink edge: lift them
local function vivid(c: Color3?): Color3
	local k: Color3 = c or PAPER
	local m = math.max(k.R, k.G, k.B)
	return if m < 0.38 then k:Lerp(rgb(150, 90, 230), 0.6) else k
end

local function tier(): string
	local ok, t = pcall(function()
		return FxTier.Get()
	end)
	return if ok and POOLS[t] then t else "FULL"
end
local phone = false
pcall(function()
	local uis = game:GetService("UserInputService")
	phone = uis.TouchEnabled and not uis.MouseEnabled
end)
local function caps(): any
	local t = tier()
	return if t == "FULL" and phone then POOLS.PHONE else (POOLS :: any)[t]
end
-- the system setting "reduce motion" drops everything that covers the screen
local function calm(): boolean
	local ok, on = pcall(function()
		return (game:GetService("GuiService") :: any).ReducedMotionEnabled
	end)
	return ok and on == true
end

----------------------------------------------------------------------------
-- pool
----------------------------------------------------------------------------
local folder: Folder? = nil
local host: any = nil -- one invisible part at the origin that carries every attachment
local free: { [string]: { any } } = { stroke = {}, chip = {}, wedge = {}, disc = {} }
local used = { stroke = 0, chip = 0, disc = 0 }
local usedBy1 = { stroke = 0, chip = 0, disc = 0 }
local made = 0
local live: { any } = {}
local bound = false
local idleToken = 0
local FAR = CFrame.new(0, 6000, 0)
local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }

local function getFolder(): Folder
	if folder and folder.Parent and host and host.Parent then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "ClientVfx"
	local h = Instance.new("Part")
	h.Name = "Host"
	h.Anchored, h.CanCollide, h.CanQuery, h.CanTouch, h.CastShadow = true, false, false, false, false
	h.Transparency = 1
	h.Size = V3(1, 1, 1)
	h.CFrame = CFrame.new()
	h.Parent = f
	f.Parent = workspace
	folder, host = f, h
	free = { stroke = {}, chip = {}, wedge = {}, disc = {} }
	made = 2
	return f
end

local function newPart(class: string): any
	local p: any = Instance.new(class)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CFrame = FAR
	made += 1
	return p
end

local MAKE = {
	stroke = function(f: Folder)
		local a0, a1, b = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a0.Parent, a1.Parent = host, host
		b.Attachment0, b.Attachment1 = a0, a1
		b.FaceCamera = true
		b.LightEmission, b.LightInfluence = 0, 0
		b.Transparency = NumberSequence.new(0)
		b.Enabled = false
		b.Parent = f
		made += 3
		return { b = b, a0 = a0, a1 = a1 }
	end,
	chip = function(f: Folder)
		local p = newPart("Part")
		p.Name = "Brick"
		p.Material = Enum.Material.Plastic
		for _, s in ipairs(FACES) do
			p[s] = Enum.SurfaceType.Studs
		end
		p.Parent = f
		return { p = p }
	end,
	wedge = function(f: Folder)
		local p = newPart("WedgePart")
		p.Name = "Shard"
		p.Material = Enum.Material.Plastic
		p.Parent = f
		return { p = p }
	end,
	disc = function(f: Folder)
		local p = newPart("Part")
		p.Name = "Disc"
		p.Shape = Enum.PartType.Cylinder
		p.Material = Enum.Material.Neon -- unlit; the colours stay below full white, so it does not bloom
		p.Parent = f
		return { p = p }
	end,
}

local function take(kind: string, pri: number): any
	local group = if kind == "wedge" then "chip" else kind
	local cap = caps()[group]
	if used[group] >= cap or (pri < 2 and usedBy1[group] >= cap * OTHERS) then
		return nil
	end
	local f = getFolder()
	local it = table.remove(free[kind]) or MAKE[kind](f)
	used[group] += 1
	if pri < 2 then
		usedBy1[group] += 1
	end
	it.kind, it.group, it.pri = kind, group, pri
	return it
end

local function give(it: any)
	used[it.group] -= 1
	if it.pri < 2 then
		usedBy1[it.group] -= 1
	end
	if it.b then
		it.b.Enabled = false
	else
		it.p.CFrame = FAR
	end
	if host and host.Parent then
		table.insert(free[it.kind], it)
	end
end

----------------------------------------------------------------------------
-- planes and strokes
----------------------------------------------------------------------------
-- sets sh.O, sh.R, sh.U, sh.N (origin, right, up, normal toward the camera) and sh.S (studs per unit)
local function frame(sh: any, cam: any)
	local cf: CFrame = cam.cf
	local k = sh.plane
	if k == "screen" then
		local x, y = sh.x or 0, sh.y or 0
		if sh.at then
			local v = cf:PointToObjectSpace(sh.at)
			if v.Z < -1 then
				x = clamp(v.X / -v.Z / cam.tan, -0.9, 0.9)
				y = clamp(v.Y / -v.Z / cam.tan, -0.6, 0.6)
			end
		end
		local S = SCREEN_D * cam.tan
		sh.R, sh.U, sh.N = cf.RightVector, cf.UpVector, -cf.LookVector
		sh.O = cf.Position + cf.LookVector * SCREEN_D + sh.R * (x * S) + sh.U * (y * S)
		sh.S, sh.gap, sh.L = S * (sh.k or 1), 0.012, sh.N
		return
	end
	local at: Vector3 = sh.at
	local N: Vector3
	if k == "flat" then
		N = UP
	elseif k == "axis" or k == "tilt" then
		N = sh.dir
	else
		N = cf.Position - at
		N = if N.Magnitude > 0.01 then N.Unit else -cf.LookVector
	end
	local ref = if math.abs(N.Y) > 0.9 then V3(0, 0, -1) else UP
	local R = ref:Cross(N).Unit
	sh.O, sh.R, sh.U, sh.N, sh.S = at, R, N:Cross(R), N, sh.r or 1
	sh.gap = if k == "face" then 0.05 * (sh.r or 1) else 0.03 + 0.015 * (sh.r or 1)
	-- layers are stacked toward the camera, so the colour always lies on its ink
	local L = cf.Position - at
	sh.L = if k ~= "face" and L.Magnitude > 0.01 then L.Unit else N
	if sh.back then -- negative = in front of the thing it belongs to
		sh.O = at - N * sh.back
	end
end

-- stroke i of a shape from (x0, y0) to (x1, y1); d0 / d1 = travel direction at the ends (2D), c = handle length, w = widths
local function draw(sh: any, i: number, x0: number, y0: number, x1: number, y1: number, w0: number, w1: number,
	dx0: number?, dy0: number?, dx1: number?, dy1: number?, c: number?)
	local s = sh.strokes[i]
	if not s then
		return
	end
	local b = s.b
	if w0 < 0.002 and w1 < 0.002 then
		b.Enabled = false
		return
	end
	local R, U, N, S = sh.R, sh.U, sh.N, sh.S
	local O = sh.O + sh.L * (s.layer * sh.gap)
	local ax, ay, bx, by = dx0 or (x1 - x0), dy0 or (y1 - y0), dx1 or (x1 - x0), dy1 or (y1 - y0)
	local ta, tb = R * ax + U * ay, R * bx + U * by
	if ta.Magnitude < 1e-5 or tb.Magnitude < 1e-5 then
		b.Enabled = false
		return
	end
	ta, tb = ta.Unit, tb.Unit
	s.a0.CFrame = CFrame.fromMatrix(O + (R * x0 + U * y0) * S, ta, N:Cross(ta))
	s.a1.CFrame = CFrame.fromMatrix(O + (R * x1 + U * y1) * S, tb, N:Cross(tb))
	local h = (c or 0) * S
	b.CurveSize0, b.CurveSize1 = h, h
	b.Width0, b.Width1 = w0 * S, w1 * S
	b.Enabled = true
end

-- strokes for a shape: list of { colour, layer, curved?, transparency? }; stops quietly when the pool is empty
local function ink(sh: any, color: Color3, layer: number, curved: boolean?, tr: number?): number?
	local s = take("stroke", sh.pri)
	if not s then
		return nil
	end
	s.layer = layer
	s.b.Color = ColorSequence.new(color)
	if s.tr ~= (tr or 0) then
		s.tr = tr or 0
		s.b.Transparency = NumberSequence.new(s.tr)
	end
	s.b.Segments = if curved then (if tier() == "FULL" then 10 else 6) else 1
	table.insert(sh.strokes, s)
	return #sh.strokes
end

-- tapered brush mark on a circle: thin at the tail (angle a), thickest at 30 % from the head (angle a + span). Uses strokes i, j.
local function brush(sh: any, i: number?, j: number?, r0: number, r1: number, a: number, span: number, w: number, sq: number?)
	if not i or not j then
		return
	end
	local q = sq or 1
	local function pt(k: number): (number, number, number, number)
		local an, r = a + span * k, r0 + (r1 - r0) * k
		local dr = (r1 - r0) / span
		local c, s = cos(an), sin(an)
		return r * c, r * s * q, dr * c - r * s, (dr * s + r * c) * q
	end
	local m = 0.62
	local x0, y0, u0, v0 = pt(0)
	local xm, ym, um, vm = pt(m)
	local x1, y1, u1, v1 = pt(1)
	local sg = if span < 0 then -1 else 1
	local function handle(r: number, k: number): number
		return 4 / 3 * math.tan(math.abs(span) * k / 4) * r
	end
	draw(sh, i, x0, y0, xm, ym, 0, w, u0 * sg, v0 * sg, um * sg, vm * sg, handle(r0 + (r1 - r0) * m / 2, m))
	draw(sh, j, xm, ym, x1, y1, w, 0, um * sg, vm * sg, u1 * sg, v1 * sg, handle(r0 + (r1 - r0) * (m + 1) / 2, 1 - m))
end

----------------------------------------------------------------------------
-- runner
----------------------------------------------------------------------------
local function finish(sh: any)
	for _, s in ipairs(sh.strokes) do
		give(s)
	end
	for _, c in ipairs(sh.items or {}) do
		give(c)
	end
	if sh.done then
		pcall(sh.done)
	end
	sh.strokes, sh.items, sh.dead = {}, nil, true
end

local function destroyPool()
	if folder then
		folder:Destroy()
	end
	folder, host = nil, nil
	free = { stroke = {}, chip = {}, wedge = {}, disc = {} }
	made = 0
end

local moveParts: { any }, moveCFs: { CFrame } = {}, {}
local function step(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local vp = camera.ViewportSize
	local cam = { cf = camera.CFrame, tan = math.tan(math.rad(camera.FieldOfView) / 2), aspect = if vp and vp.Y > 0 then vp.X / vp.Y else 1.78 }
	local now = os.clock()
	table.clear(moveParts)
	table.clear(moveCFs)
	for i = #live, 1, -1 do
		local sh = live[i]
		local t = now - sh.t0
		local alive = true
		if sh.stopAt and now - sh.stopAt > (sh.leave or 0.3) or t > sh.life then
			alive = false
		elseif t >= 0 then
			if sh.plane then
				frame(sh, cam)
			end
			local ok, err = pcall(sh.step, sh, t, dt, cam, if sh.stopAt then (now - sh.stopAt) / (sh.leave or 0.3) else 0)
			if not ok then
				warn("[Vfx] shape error:", err)
				alive = false
			end
		end
		if not alive then
			finish(sh)
			table.remove(live, i)
		end
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveCFs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if #live == 0 and bound then
		bound = false
		RunService:UnbindFromRenderStep(RENDER_NAME)
		idleToken += 1
		local tk = idleToken
		task.delay(POOL_IDLE, function()
			if tk == idleToken and #live == 0 then
				destroyPool()
			end
		end)
	end
end

local function start(sh: any): any
	if #sh.strokes == 0 and not (sh.items and #sh.items > 0) and not sh.done then
		sh.dead = true
		return sh
	end
	sh.t0 = os.clock() + (sh.delay or 0)
	table.insert(live, sh)
	if not bound then
		bound = true
		idleToken += 1
		RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 8, step) -- after every camera script
	end
	return sh
end

local function shape(plane: string?, o: any): any
	o.plane, o.strokes, o.pri = plane, {}, o.pri or 2
	return o
end

-- studs that cover `f` of the half screen height at a world point (never smaller than lo, never bigger than hi)
local function onScreen(pos: Vector3, f: number, lo: number, hi: number): number
	local c = workspace.CurrentCamera
	if not c then
		return lo
	end
	return clamp((pos - c.CFrame.Position).Magnitude * math.tan(math.rad(c.FieldOfView) / 2) * f, lo, hi)
end

----------------------------------------------------------------------------
-- shapes
----------------------------------------------------------------------------
-- STAR: a comic burst. Ink spikes under coloured spikes under a pale core. In 0.045 s, held, then the spikes fly off as darts.
local function star(at: Vector3, r: number, main: Color3, o: any?): any
	local p = o or {}
	local tr = tier()
	local n = p.n or 10
	if tr ~= "FULL" then
		n = math.max(5, floor(n * (if tr == "LITE" then 0.7 else 0.5)))
	end
	local hold, leave = p.hold or 0.08, p.leave or 0.24
	local sh = shape(p.plane or "face", { at = at, r = r, x = p.x, y = p.y, pri = p.pri, delay = p.delay, life = 0.045 + hold + leave, dir = p.dir, back = p.back, k = p.k })
	local a0 = p.a0 or rnd(0, TAU)
	local spikes = {}
	local under, core = p.under or INK, if p.core == false then nil else p.core or light(main)
	for i = 1, n do
		local a = a0 + (i / n) * TAU + (if p.even then 0 else rnd(-0.12, 0.12) * 10 / n)
		local L = if p.even then (if i % 2 == 0 then 1 else p.even) elseif i % 2 == 0 then rnd(0.85, 1.05) else rnd(0.5, 0.72)
		if p.aim then -- longer spikes toward the aim angle
			L *= 0.75 + 0.6 * math.max(0, cos(a - p.aim)) ^ 2
		end
		local w = (p.w or 0.42) * (0.7 + 0.5 * L) * 10 / math.max(n, 7)
		table.insert(spikes, { a = a, L = L, w = w, i1 = ink(sh, under, 0), i2 = ink(sh, main, 1),
			i3 = if tr ~= "OFF" and core and (n <= 7 or i % 2 == 0) then ink(sh, core, 2) else nil })
	end
	sh.step = function(s, t)
		local g = if t < 0.045 then 0.45 + 0.55 * (t / 0.045) else 1 + 0.06 * out3((t - 0.045) / (hold + leave))
		local e = clamp((t - 0.045 - hold) / leave, 0, 1)
		for _, q in ipairs(spikes) do
			local c, sn = cos(q.a), sin(q.a)
			local r1 = q.L * g * (1 + 0.25 * out3(e))
			local r0 = r1 * out3(e) * 0.96
			local w = q.w * (1 - in2(e))
			if q.i1 then
				draw(s, q.i1, c * r0, sn * r0, c * (r1 * 1.12 + 0.08), sn * (r1 * 1.12 + 0.08), w * 1.45, 0)
			end
			if q.i2 then
				draw(s, q.i2, c * r0, sn * r0, c * r1 * 0.9, sn * r1 * 0.9, w * 0.95, 0)
			end
			if q.i3 then
				local k = if e > 0 then 0 else 1
				draw(s, q.i3, 0, 0, c * r1 * 0.55, sn * r1 * 0.55, w * 0.85 * k, 0)
			end
		end
	end
	return start(sh)
end

-- ARCS: brush marks round a centre. arcs = { { r, a, span, w, colour, layer?, r2?, delay? } ... } in units of o.r
local function arcs(plane: string, at: Vector3?, r: number, list: { any }, o: any?): any
	local p = o or {}
	local tin, hold, leave = p.tin or 0.1, p.hold or 0.1, p.leave or 0.28
	local sh = shape(plane, { at = at, r = r, x = p.x, y = p.y, dir = p.dir, pri = p.pri, delay = p.delay, back = p.back, leave = leave, life = if p.held then HELD_MAX else tin + hold + leave + (p.spread or 0) })
	for _, q in ipairs(list) do
		q.i, q.j = ink(sh, q.c, q.layer or 0, true, q.tr), ink(sh, q.c, q.layer or 0, true, q.tr)
	end
	local spin, from, grow, sq = p.spin or 2.2, p.from or 0.55, p.grow or 0.15, p.sq
	sh.step = function(s, t, _, _, stop)
		for _, q in ipairs(list) do
			local tt = t - (q.delay or 0)
			if tt < 0 then
				continue
			end
			local k = out3(tt / tin)
			local e = if p.held then stop else clamp((tt - tin - hold) / leave, 0, 1)
			local turn = spin * (q.sp or 1) * floor(tt / STEP) * STEP
			local rr = (from + (1 - from) * k) * (1 + grow * (if p.held then 2.2 * in2(e) else out3((tt - tin) / (hold + leave))))
			-- comes in from its tail, goes out from its tail (the head runs on)
			local span = q.span * k * (1 - 0.92 * in2(e))
			local a = q.a + turn + q.span * k * 0.92 * in2(e)
			brush(s, q.i, q.j, q.r * rr, (q.r2 or q.r) * rr, a, span, q.w * k * (1 - in2(e)), sq)
		end
	end
	return start(sh)
end

-- random arcs for a hand-made ring: ink outside, colour in the middle, pale inside
local function ringArcs(n: number, main: Color3, second: Color3?, w: number): { any }
	local list = {}
	local a = rnd(0, TAU)
	for i = 1, n do
		local k = i % 3
		local col = if k == 1 then INK elseif k == 2 then main else (second or light(main))
		a += TAU / n * 1.31 + rnd(-0.3, 0.3)
		table.insert(list, { r = (if k == 1 then 1.05 else (if k == 2 then 0.92 else 0.8)) + rnd(-0.05, 0.05), a = a, span = rnd(1.5, 2.7),
			w = w * (if k == 1 then 1.25 elseif k == 2 then 0.9 else 0.5) * rnd(0.8, 1.15), c = col, layer = k })
	end
	return list
end

-- SLASHES: list = { { x, y, a (angle), len, w, colour, delay?, bow? } ... }, each with an ink edge
local function slashes(plane: string, at: Vector3?, r: number, list: { any }, o: any?): any
	local p = o or {}
	local hold, leave = p.hold or 0.1, p.leave or 0.2
	local last = 0
	local sh = shape(plane, { at = at, r = r, x = p.x, y = p.y, dir = p.dir, pri = p.pri, delay = p.delay, back = p.back })
	for _, q in ipairs(list) do
		last = math.max(last, q.delay or 0)
		q.i = { ink(sh, INK, 0, true), ink(sh, INK, 0, true), ink(sh, q.c, 1, true, p.tr), ink(sh, q.c, 1, true, p.tr) }
	end
	sh.life = last + 0.06 + hold + leave
	sh.step = function(s, t)
		for _, q in ipairs(list) do
			local tt = t - (q.delay or 0)
			if tt < 0 or not q.i[4] then
				continue
			end
			local k, e = out3(tt / 0.06), clamp((tt - 0.06 - hold) / leave, 0, 1)
			local c, sn = cos(q.a), sin(q.a)
			local bow = q.bow or 0.12
			local function pt(u: number, z: number): (number, number)
				local along, off = (u - 0.5) * q.len, (4 * u * (1 - u)) * bow * q.len + z
				return q.x + c * along - sn * off, q.y + sn * along + c * off
			end
			local lo, hi = 0.85 * in2(e), 0.1 + 0.9 * k
			local mid = lo + (hi - lo) * 0.6
			for pass = 0, 1 do
				local w = q.w * (1 - 0.8 * in2(e)) * (if pass == 0 then 1.55 else 0.9)
				local pad = if pass == 0 then 0.03 else 0
				local x0, y0 = pt(lo - pad, 0)
				local xm, ym = pt(mid, 0)
				local x1, y1 = pt(hi + pad, 0)
				local function tan(u: number): (number, number)
					local dy = 4 * (1 - 2 * u) * bow
					return c - sn * dy, sn + c * dy
				end
				local ux, uy = tan(lo)
				local mx, my = tan(mid)
				local vx, vy = tan(hi)
				local h1, h2 = (mid - lo) * q.len / 3, (hi - mid) * q.len / 3
				draw(s, q.i[1 + pass * 2], x0, y0, xm, ym, 0, w, ux, uy, mx, my, h1)
				draw(s, q.i[2 + pass * 2], xm, ym, x1, y1, w, 0, mx, my, vx, vy, h2)
			end
		end
	end
	return start(sh)
end

-- PATHS: jagged lines (cracks, bolts, cut gems). list = { { pts = { x, y, x, y ... }, w, c, delay?, taper? } ... }
local function paths(plane: string, at: Vector3?, r: number, list: { any }, o: any?): any
	local p = o or {}
	local tin, hold, leave = p.tin or 0.08, p.hold or 0.12, p.leave or 0.2
	local sh = shape(plane, { at = at, r = r, x = p.x, y = p.y, dir = p.dir, pri = p.pri, delay = p.delay, leave = leave, life = if p.held then HELD_MAX else tin + hold + leave, back = p.back })
	for _, q in ipairs(list) do
		q.i, q.o = {}, {}
		for k = 1, #q.pts / 2 - 1 do
			if p.edge ~= false then
				q.o[k] = ink(sh, p.edge or INK, 0)
			end
			q.i[k] = ink(sh, q.c, 1)
		end
	end
	sh.step = function(s, t, _, _, stop)
		local k, e = clamp(t / tin, 0, 1), if p.held then stop else clamp((t - tin - hold) / leave, 0, 1)
		for _, q in ipairs(list) do
			local n = #q.i
			for j = 1, n do
				local u0, u1 = (j - 1) / n, j / n
				local f = clamp((k - u0) * n, 0, 1)
				local x0, y0, x1, y1 = q.pts[j * 2 - 1], q.pts[j * 2], q.pts[j * 2 + 1], q.pts[j * 2 + 2]
				local g = 1 + (p.fly or 0) * out3(e)
				local wa = q.w * (if q.taper then 1 - u0 else 1) * (1 - in2(e)) * (if f > 0 then 1 else 0)
				local wb = q.w * (if q.taper then 1 - u1 else 1) * (1 - in2(e)) * (if f > 0 then 1 else 0)
				x1, y1 = x0 + (x1 - x0) * f, y0 + (y1 - y0) * f
				-- a little overlap closes the corners
				local ex, ey = (x1 - x0) * 0.04, (y1 - y0) * 0.04
				if q.o[j] then
					local pad = 0.035
					draw(s, q.o[j], (x0 - ex) * g, (y0 - ey) * g, (x1 + ex) * g, (y1 + ey) * g, if wa > 0.004 then wa + pad * 2 else 0, if wb > 0.004 then wb + pad * 2 else 0)
				end
				if q.i[j] then
					draw(s, q.i[j], (x0 - ex) * g, (y0 - ey) * g, (x1 + ex) * g, (y1 + ey) * g, wa, wb)
				end
			end
		end
	end
	return start(sh)
end

local function jag(x: number, y: number, a: number, len: number, n: number, amp: number): { number }
	local pts = { x, y }
	local side = if rnd(0, 1) < 0.5 then -1 else 1 -- every bolt bends its own way: equal bends make pinwheels
	for i = 1, n do
		local u = len * i / n
		local z = if i == n then 0 else (if i % 2 == 0 then -side else side) * amp * rnd(0.6, 1.1)
		table.insert(pts, x + cos(a) * u - sin(a) * z)
		table.insert(pts, y + sin(a) * u + cos(a) * z)
	end
	return pts
end

-- SPEED LINES from the edge of the screen toward a point; a new drawing every 1/12 s
local function speedLines(n: number, color: Color3, o: any?): any
	local p = o or {}
	local sh = shape("screen", { at = p.at, x = 0, y = 0, pri = 2, life = if p.held then 3 else (p.life or 0.4), leave = 0.12, delay = p.delay })
	for i = 1, n do
		ink(sh, if i % 3 == 0 then INK else color, if i % 3 == 0 then 0 else 1, false, 0.12)
	end
	local pose, set = -1, {}
	sh.step = function(s, t, _, cam, stop)
		local q = floor(t * 12)
		if q ~= pose then
			pose = q
			for i = 1, n do
				set[i] = { a = (i + rnd(-0.35, 0.35)) / n * TAU, r = rnd(0.86, 1.25), w = rnd(0.018, 0.05) }
			end
		end
		local e = if p.held then stop else clamp((t / s.life - 0.6) / 0.4, 0, 1)
		local far = cam.aspect * 1.25
		for i, l in ipairs(set) do
			local c, sn = cos(l.a), sin(l.a)
			-- ellipse: the clear middle follows the screen's shape
			local x0, y0 = c * l.r * cam.aspect * 0.72, sn * l.r * 0.78
			local k = 1 + 0.5 * e
			draw(s, i, c * far * 1.2, sn * far * 1.2, x0 * k, y0 * k, l.w * (p.w or 1) * (1 - e), 0)
		end
	end
	return start(sh)
end

-- BRICKS: chips that fly, bounce once and shrink. o: n, speed, up, size, floor, g, life, wedge, dir, spread, colors, grow
local function bricks(at: Vector3, o: any): any
	local sh = shape(nil, { pri = o.pri, delay = o.delay, items = {}, life = 0 })
	local tr = tier()
	local n = if tr == "FULL" then o.n else floor(o.n * 0.5)
	local life = o.life or 0.7
	for i = 1, n do
		local it = take(if o.wedge then "wedge" else "chip", sh.pri)
		if not it then
			break
		end
		local s = (o.size or 0.4) * rnd(0.7, 1.25)
		it.size = if o.shape then o.shape * rnd(0.85, 1.15) else V3(s, s * 0.6, s * rnd(0.7, 1.3))
		it.p.Size = it.size
		it.p.Color = o.colors[(i - 1) % #o.colors + 1]
		if it.mat ~= o.material then
			it.mat = o.material
			it.p.Material = o.material or Enum.Material.Plastic
		end
		local d = V3(rnd(-1, 1), 0, rnd(-1, 1)) * (o.speed or 7)
		if o.dir then
			d = o.dir * (o.speed or 7) * rnd(0.5, 1.1) + d * (o.spread or 0.35)
		end
		it.v = d + UP * (o.up or 9) * rnd(0.6, 1.2)
		it.pos = at + V3(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)) * (o.scatter or 0.2)
		it.rot = CFrame.Angles(rnd(0, TAU), rnd(0, TAU), 0)
		it.w = V3(rnd(-9, 9), rnd(-9, 9), rnd(-9, 9)) * (o.spin or 1)
		it.life = life * rnd(0.75, 1)
		it.q, it.hit = 4, false
		table.insert(sh.items, it)
	end
	sh.life = life
	local g, floorY = o.g or 42, o.floor
	sh.step = function(s, t, dt)
		dt = math.min(dt, 0.05)
		for _, it in ipairs(s.items) do
			if t > it.life then
				if it.q > 0 then
					it.q = 0
					it.p.CFrame = FAR
				end
				continue
			end
			it.v -= UP * (g * dt)
			it.pos += it.v * dt
			if floorY and it.pos.Y < floorY + it.size.Y * 0.4 and it.v.Y < 0 then
				it.pos = V3(it.pos.X, floorY + it.size.Y * 0.4, it.pos.Z)
				it.v = if it.hit then V0 else V3(it.v.X * 0.5, -it.v.Y * 0.35, it.v.Z * 0.5)
				it.w = if it.hit then V0 else it.w * 0.5
				it.hit = true
			end
			it.rot = it.rot * CFrame.Angles(it.w.X * dt, it.w.Y * dt, it.w.Z * dt)
			-- shrinks in four steps at the end of its life
			local q = clamp(math.ceil((1 - t / it.life) / 0.3 * 4), 1, 4)
			if q ~= it.q then
				it.q = q
				it.p.Size = it.size * (q / 4)
			end
			table.insert(moveParts, it.p)
			table.insert(moveCFs, CFrame.new(it.pos) * it.rot)
		end
	end
	return start(sh)
end

-- BLOBS: flat discs with an ink edge. list = { { x, y, r, c, vx?, vy?, delay? } ... } in a plane that faces the camera
local function blobs(at: Vector3, r: number, list: { any }, o: any?): any
	local p = o or {}
	local hold, leave = p.hold or 0.12, p.leave or 0.22
	local sh = shape("face", { at = at, r = r, pri = p.pri, delay = p.delay, back = p.back, items = {}, life = 0.06 + hold + leave })
	for _, q in ipairs(list) do
		local a, b = take("disc", sh.pri), nil
		if a then
			b = take("disc", sh.pri)
			table.insert(sh.items, a)
			if b then
				table.insert(sh.items, b)
				a.p.Color, b.p.Color = INK, q.c
				q.a, q.b = a, b
			else
				a.p.Color = q.c
				q.b = a
			end
		end
	end
	sh.step = function(s, t)
		local k, e = out3(t / 0.06), clamp((t - 0.06 - hold) / leave, 0, 1)
		for i, q in ipairs(list) do
			if not q.b then
				continue
			end
			local rr = q.r * s.S * (0.3 + 0.7 * k) * (1 - in2(e))
			local tt = t * (1 - 0.35 * t / s.life)
			local x, y = q.x * k + (q.vx or 0) * tt, q.y * k + (q.vy or 0) * tt - (p.fall or 0) * t * t
			local c = s.O + (s.R * x + s.U * y) * s.S
			local function put(it: any, rad: number, l: number)
				rad = math.max(rad, 0.03)
				it.p.Size = V3(0.05, rad * 2, rad * 2)
				table.insert(moveParts, it.p)
				table.insert(moveCFs, CFrame.fromMatrix(c + s.N * l, s.N, s.U))
			end
			-- all ink discs lie behind all coloured ones: overlapping blobs melt into one outlined splat
			if q.a then
				put(q.a, rr + 0.09 * s.S * (1 - e), -0.12 + i * 0.002)
			end
			put(q.b, rr, 0.12 + i * 0.002)
		end
	end
	return start(sh)
end

-- one held pose on the thing that was hit: flat fill with an ink outline. Never repeats, never covers the screen.
local function pose(target: Instance?, fill: Color3, time: number)
	if not target or not target.Parent or tier() == "OFF" then
		return
	end
	local h = Instance.new("Highlight")
	h.Name = "SFMPose"
	h.FillColor, h.OutlineColor = fill, INK
	h.FillTransparency, h.OutlineTransparency = 0.1, 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = target
	h.Parent = getFolder()
	made += 1
	local sh = shape(nil, { life = time + 0.1, done = function()
		h:Destroy()
		made -= 1
	end })
	sh.step = function(_, t)
		h.FillTransparency = if t < time then 0.1 else 0.1 + 0.9 * clamp((t - time) / 0.1, 0, 1)
	end
	start(sh)
end

----------------------------------------------------------------------------
-- guns
----------------------------------------------------------------------------
-- fam = muzzle shape; a = main colour, b = second colour, chip = what is thrown out (colour), shape = its size, wedge = shard
local STRAW, SHELL = V3(0.12, 0.12, 0.9), V3(0.22, 0.22, 0.5)
local GUNS = {
	{ fam = "pop", a = rgb(58, 160, 255), b = rgb(255, 214, 64), chip = rgb(224, 168, 104), shape = V3(0.3, 0.3, 0.3) },
	{ fam = "goo", a = rgb(143, 220, 58), b = rgb(208, 255, 120) },
	{ fam = "blast", a = rgb(255, 138, 58), b = rgb(255, 226, 120), chip = BRASS, shape = SHELL },
	{ fam = "blast", a = rgb(232, 184, 92), b = rgb(255, 240, 180), chip = rgb(240, 206, 110), shape = STRAW, many = true },
	{ fam = "claw", a = rgb(91, 216, 91), b = rgb(220, 255, 200), chip = BRASS, shape = SHELL },
	{ fam = "claw", a = rgb(74, 168, 68), b = rgb(190, 232, 120), chip = rgb(74, 150, 60), wedge = true, many = true },
	{ fam = "bone", a = rgb(240, 232, 196), b = rgb(196, 229, 56), chip = rgb(240, 232, 196), shape = V3(0.24, 0.24, 0.6) },
	{ fam = "bone", a = rgb(242, 230, 201), b = rgb(214, 152, 84), chip = BRASS, shape = SHELL },
	{ fam = "bubble", a = rgb(94, 224, 255), b = rgb(226, 250, 255) },
	{ fam = "ice", a = rgb(150, 214, 255), b = rgb(238, 250, 255), chip = rgb(190, 232, 255), wedge = true, many = true },
	{ fam = "zap", a = rgb(255, 225, 77), b = rgb(255, 250, 206) },
	{ fam = "goo", a = rgb(57, 235, 106), b = rgb(190, 255, 120) },
	{ fam = "void", a = rgb(166, 77, 255), b = rgb(232, 190, 255) },
	{ fam = "zap", a = rgb(0, 224, 240), b = rgb(214, 255, 255) },
	{ fam = "flame", a = rgb(255, 90, 31), b = rgb(255, 206, 84), chip = rgb(74, 40, 44), many = true },
	{ fam = "sun", a = rgb(255, 194, 26), b = rgb(255, 244, 186) },
	{ fam = "flame", a = rgb(255, 61, 46), b = rgb(255, 190, 60), chip = rgb(255, 120, 40), wedge = true, many = true },
	{ fam = "flame", a = rgb(209, 31, 31), b = rgb(255, 150, 40), chip = rgb(120, 22, 30), wedge = true, many = true },
	{ fam = "void", a = rgb(90, 43, 214), b = rgb(178, 120, 255) },
	{ fam = "void", a = rgb(201, 166, 255), b = rgb(255, 246, 206) },
	{ fam = "saucer", a = rgb(107, 255, 143), b = rgb(222, 255, 214) },
}

function Vfx.GunLook(gun: any): any
	return GUNS[tonumber(gun) or 1] or GUNS[1]
end

local FAM: { [string]: (Vector3, number, any, any) -> () } = {}
FAM.pop = function(at, r, g, o)
	star(at, r * 0.8, g.b, { n = 7, w = 0.5, core = PAPER, pri = o.pri })
	arcs("face", at, r * 1.05, { { r = 1, a = 0.4, span = 1.7, w = 0.13, c = g.a }, { r = 1, a = 2.5, span = 1.7, w = 0.13, c = g.a }, { r = 1, a = 4.6, span = 1.7, w = 0.13, c = g.a } },
		{ spin = 0, grow = 0.4, hold = 0.05, pri = o.pri })
end
FAM.goo = function(at, r, g, o)
	local list = { { x = 0, y = 0, r = 0.5, c = g.a } }
	for i = 1, 6 do
		local a = i / 6 * TAU + rnd(-0.3, 0.3)
		local d = rnd(0.42, 0.62)
		table.insert(list, { x = cos(a) * d, y = sin(a) * d, r = rnd(0.16, 0.3), c = g.a, vx = cos(a) * rnd(1, 2.6), vy = sin(a) * rnd(1, 2.4) + 0.6 })
	end
	table.insert(list, { x = -0.14, y = 0.18, r = 0.13, c = g.b })
	blobs(at, r, list, { fall = 7, hold = 0.14, pri = o.pri })
end
FAM.blast = function(at, r, g, o)
	star(at, r, g.a, { n = 8, w = 0.55, core = g.b, pri = o.pri, aim = o.aim })
end
FAM.bone = function(at, r, g, o)
	star(at, r, g.a, { n = 6, w = 0.36, core = g.b, even = 0.62, pri = o.pri })
end
FAM.claw = function(at, r, g, o)
	local list = {}
	for i = -1, 1 do
		table.insert(list, { x = i * 0.42, y = i * 0.1, a = -1.05, len = 2.1 - math.abs(i) * 0.45, w = 0.26, c = if i == 0 then g.b else g.a, delay = (i + 1) * 0.02 })
	end
	slashes("face", at, r, list, { pri = o.pri })
end
FAM.bubble = function(at, r, g, o)
	local list = {}
	for i = 1, 6 do
		local a = i / 6 * TAU + rnd(-0.3, 0.3)
		table.insert(list, { x = cos(a) * 0.5, y = sin(a) * 0.5, r = rnd(0.14, 0.32), c = if i % 2 == 0 then g.a else g.b, vx = cos(a) * 1.6, vy = sin(a) * 1.2 + 1.6 })
	end
	blobs(at, r, list, { fall = -1, hold = 0.16, pri = o.pri })
	arcs("face", at, r * 0.95, ringArcs(3, g.a, g.b, 0.16), { spin = 1, pri = o.pri })
end
FAM.ice = function(at, r, g, o)
	star(at, r * 1.1, g.a, { n = 12, w = 0.2, core = g.b, even = 0.45, a0 = 0.26, hold = 0.12, pri = o.pri })
end
FAM.zap = function(at, r, g, o)
	local list = {}
	local a0 = rnd(0, TAU)
	for i = 1, 5 do -- never four arms
		table.insert(list, { pts = jag(0, 0, a0 + i / 5 * TAU + rnd(-0.3, 0.3), if i % 2 == 0 then rnd(0.7, 0.9) else rnd(1.15, 1.4), 4, 0.17), w = 0.2, c = g.a, taper = true })
	end
	paths("face", at, r, list, { tin = 0.04, hold = 0.09, leave = 0.14, pri = o.pri })
	star(at, r * 0.55, g.b, { n = 7, core = WHITE, pri = o.pri })
end
FAM.void = function(at, r, g, o)
	star(at, r * 0.95, INK, { n = 9, w = 0.4, under = g.a, core = g.a, pri = o.pri })
	arcs("face", at, r * 1.05, { { r = 1.1, r2 = 0.45, a = 0, span = 2.4, w = 0.2, c = INK }, { r = 1.1, r2 = 0.45, a = 2.1, span = 2.4, w = 0.18, c = g.a, layer = 1 },
		{ r = 1.1, r2 = 0.45, a = 4.2, span = 2.4, w = 0.14, c = g.b, layer = 2 } }, { spin = 5, from = 1.25, grow = -0.35, pri = o.pri })
end
FAM.flame = function(at, r, g, o)
	-- tongues that all lick upward
	local list = {}
	for i = 1, 5 do
		local x = (i - 3) * 0.3
		local len = 1.7 - math.abs(i - 3) * 0.35
		table.insert(list, { x = x * 1.2, y = len * 0.3, a = math.pi / 2 - x * 0.7, len = len, w = 0.42, c = if i % 2 == 1 then g.a else g.b, bow = if i < 3 then 0.16 else -0.16, delay = math.abs(i - 3) * 0.015 })
	end
	slashes("face", at, r, list, { hold = 0.08, leave = 0.24, pri = o.pri })
end
FAM.sun = function(at, r, g, o)
	star(at, r * 1.2, g.a, { n = 14, w = 0.2, core = g.b, even = 0.55, hold = 0.12, pri = o.pri })
	arcs("face", at, r * 0.7, { { r = 1, a = 0, span = 3, w = 0.16, c = INK }, { r = 1, a = math.pi, span = 3, w = 0.16, c = INK } }, { spin = 1, grow = 0.5, pri = o.pri })
end
FAM.saucer = function(at, r, g, o)
	for i = 0, 2 do
		arcs("face", at + UP * ((i - 1) * 0.42 * r), r * (0.7 + 0.28 * i), { { r = 1.04, a = 0.2 + i, span = 2.9, w = 0.2, c = INK }, { r = 1, a = 0.2 + i, span = 2.9, w = 0.12, c = g.a, layer = 1 },
			{ r = 1.04, a = 3.34 + i, span = 2.9, w = 0.2, c = INK }, { r = 1, a = 3.34 + i, span = 2.9, w = 0.12, c = if i == 1 then g.b else g.a, layer = 1 } },
			{ spin = 6, sq = 0.34, delay = i * 0.03, hold = 0.1, grow = 0.2, pri = o.pri })
	end
end

function Vfx.Muzzle(pos: Vector3, dir: Vector3, gun: any, opts: any?)
	pcall(function()
		local o = opts or {}
		o.pri = o.pri or 2
		local g = Vfx.GunLook(gun)
		local cam = workspace.CurrentCamera
		local r = onScreen(pos, o.size or 0.34, 0.3, 7)
		if tier() == "OFF" then
			star(pos, r * 0.7, g.a, { n = 10, pri = o.pri })
			return
		end
		if cam then
			local v = cam.CFrame:VectorToObjectSpace(dir)
			o.aim = if math.abs(v.X) + math.abs(v.Y) > 0.35 then math.atan2(v.Y, v.X) else nil
		end
		FAM[g.fam](pos, r, g, o)
		if g.chip then
			local side = if cam then cam.CFrame.RightVector else V3(1, 0, 0)
			local k = clamp(r, 0.35, 1.6)
			bricks(pos - dir * 0.4 * k, { n = if g.many then 5 else 1, colors = { g.chip }, shape = if g.shape then g.shape * k else nil, size = (if g.many then 0.22 else 0.34) * k, wedge = g.wedge, scatter = 0.5 * k,
				dir = side, speed = 5 * k, spread = if g.many then 0.6 else 0.1, up = 7 * k, g = 30 * k, life = 0.55, pri = o.pri })
		end
	end)
end

-- straight shot: an ink-edged line that runs after the bullet
function Vfx.Tracer(from: Vector3, to: Vector3, color: Color3?, pri: number?)
	pcall(function()
		local d = to - from
		local len = d.Magnitude
		if len < 0.5 or len ~= len then
			return
		end
		local w = onScreen(from + d * 0.5, 0.03, 0.12, 1.6)
		local sh = shape("axis", { at = from, r = 1, dir = d.Unit, pri = pri, life = 0.16 })
		ink(sh, INK, 0)
		ink(sh, vivid(color), 0)
		sh.step = function(s, t, _, cam)
			local e = out3(t / 0.16)
			local a, dirU = from + d * (e * 0.9), d.Unit
			local toCam = (cam.cf.Position - a)
			toCam = if toCam.Magnitude > 0.1 then toCam.Unit else UP
			for i, st in ipairs(s.strokes) do
				local off = toCam * (if i == 2 then 0.15 * w else 0)
				local y = dirU:Cross(toCam)
				y = if y.Magnitude > 0.01 then y.Unit else UP
				st.a0.CFrame = CFrame.fromMatrix(a + off, dirU, y)
				st.a1.CFrame = CFrame.fromMatrix(to + off, dirU, y)
				st.b.CurveSize0, st.b.CurveSize1 = 0, 0
				st.b.Width0, st.b.Width1 = 0, w * (1 - e * 0.7) * (if i == 1 then 2 else 0.95)
				st.b.Enabled = true
			end
		end
		start(sh)
	end)
end

-- a drawn hoop that the bullet leaves behind; the chasing camera flies through it
function Vfx.Hoop(pos: Vector3, dir: Vector3, gun: any)
	pcall(function()
		if tier() == "OFF" then
			return
		end
		local g = Vfx.GunLook(gun)
		arcs("axis", pos, 1.5, { { r = 1.05, a = rnd(0, TAU), span = 2.5, w = 0.2, c = INK }, { r = 0.95, a = rnd(0, TAU), span = 2.1, w = 0.13, c = g.a, layer = 1 } },
			{ dir = -dir, spin = 5, tin = 0.05, hold = 0.06, leave = 0.22, grow = 0.6 })
	end)
end

local flight: any = nil
function Vfx.FlightLines(on: boolean, color: Color3?)
	if on and not (flight and not flight.dead and not flight.stopAt) then
		if tier() ~= "FULL" or calm() then
			return
		end
		pcall(function()
			flight = speedLines(18, light(vivid(color)), { held = true, w = 1.7 })
		end)
	elseif not on and flight then
		flight.stopAt = flight.stopAt or os.clock()
		flight = nil
	end
end

----------------------------------------------------------------------------
-- hits and misses
----------------------------------------------------------------------------
-- o: height (studs of the monster), color, color2 (monster), gun, model, ground (y), dir (bullet), pri
local impactAt = -10
function Vfx.Impact(pos: Vector3, opts: any?)
	pcall(function()
		local o = opts or {}
		if (o.pri or 2) >= 2 then
			impactAt = os.clock()
		end
		local h = clamp(tonumber(o.height) or 6, 1, 60)
		local g = Vfx.GunLook(o.gun)
		local main = vivid(o.color)
		local class = if h < 5 then 1 elseif h < 11 then 2 else 3
		local r = onScreen(pos, ({ 0.42, 0.58, 0.8 })[class], 1.2, 16)
		local pri = o.pri or 2
		star(pos, r, g.a, { n = ({ 8, 11, 14 })[class], core = PAPER, hold = 0.07 + 0.03 * class, pri = pri, back = -0.6 - 0.25 * h })
		if tier() == "OFF" then
			return
		end
		pose(o.model, WHITE, 0.05 + 0.02 * class)
		bricks(pos, { n = 5 + class * 5, colors = { main, vivid(o.color2 or o.color), INK }, size = 0.32 + 0.16 * class, dir = if o.dir then -o.dir else nil, spread = 0.8,
			speed = 6 + 2 * class, up = 7 + 2 * class, floor = o.ground, life = 0.8, pri = pri, scatter = r * 0.45 })
		if class >= 2 then
			arcs("face", pos, r * 1.05, ringArcs(3 + class, g.a, g.b, 0.2), { delay = 0.05, spin = 3, grow = 0.35, pri = pri, back = -0.6 - 0.25 * h })
		end
		if class >= 3 then
			if o.ground then
				arcs("flat", V3(pos.X, o.ground + 0.3, pos.Z), r * 1.3, ringArcs(5, main, PAPER, 0.12), { delay = 0.04, spin = 1, grow = 0.5, hold = 0.12, pri = pri })
			end
			if tier() == "FULL" and pri >= 2 and not calm() then
				speedLines(18, PAPER, { at = pos, life = 0.32 })
			end
		end
	end)
end

-- v28: the ground jumps up in one tall spout and the bent bullet sings away, end over end. dir = the way the shot came
function Vfx.Miss(pos: Vector3, surface: Color3?, dir: Vector3?)
	pcall(function()
		local c = vivid(surface or rgb(120, 190, 90))
		local r = onScreen(pos, 0.28, 0.6, 12)
		star(pos, r * 0.6, light(c), { n = 6, w = 0.4, core = PAPER, hold = 0.04, leave = 0.12 })
		if tier() == "OFF" then
			return
		end
		local on = if dir then V3(dir.X, 0, dir.Z) else V0
		on = if on.Magnitude > 0.05 then on.Unit else V0
		local wall = pos.Y > 0.5 -- hit a canyon wall: no ground under it
		bricks(pos, { n = 7, colors = { c, c:Lerp(INK, 0.35), light(c) }, size = 0.3 * r, dir = (UP * 2.4 - on * 0.5).Unit, spread = 0.16, speed = 6.5 * r, up = 1.2 * r, g = 24 * r,
			floor = if wall then nil else pos.Y, life = 0.62, spin = 1.4, scatter = 0.15 * r })
		if not wall then
			arcs("flat", pos + UP * 0.15, r * 0.95, { { r = 1, a = 0.3, span = 2, w = 0.16, c = c:Lerp(INK, 0.45) }, { r = 0.92, a = 2.4, span = 1.9, w = 0.13, c = light(c), layer = 1 }, { r = 1, a = 4.4, span = 1.8, w = 0.16, c = c:Lerp(INK, 0.45) } },
				{ spin = 0, tin = 0.08, from = 0.2, hold = 0.04, leave = 0.24, grow = 0.4 })
		end
		if on ~= V0 then
			local side = V3(-on.Z, 0, on.X) * (if rnd(0, 1) < 0.5 then -1 else 1)
			local off = (on * 0.55 + side * 0.6 + UP * 0.75).Unit
			if wall then
				off = (UP * 0.8 - V3(if pos.X > 0 then 1 else -1, 0, 0) + on * 0.4).Unit
			end
			Vfx.Tracer(pos, pos + off * (5.5 * r), rgb(255, 214, 90))
			bricks(pos, { n = 1, colors = { BRASS }, shape = SHELL * math.max(1, r * 0.8), dir = off, spread = 0, speed = 11 * r, up = 0, g = 17 * r, life = 0.85, spin = 2.2, scatter = 0 })
		end
	end)
end

-- the bullet went past a monster by a hair: two strokes bend round the spot, on the side it passed
function Vfx.NearMiss(pos: Vector3, dir: Vector3, gun: any)
	pcall(function()
		local r = onScreen(pos, 0.16, 0.8, 9)
		local g = Vfx.GunLook(gun)
		if tier() == "OFF" then
			return
		end
		arcs("face", pos, r, { { r = 1, a = -0.9, span = 1.8, w = 0.2, c = INK }, { r = 0.98, a = -0.8, span = 1.6, w = 0.12, c = g.b, layer = 1 },
			{ r = 1, a = 2.25, span = 1.8, w = 0.2, c = INK }, { r = 0.98, a = 2.35, span = 1.6, w = 0.12, c = g.a, layer = 1 } }, { spin = 0, tin = 0.05, from = 0.35, hold = 0.06, leave = 0.2, grow = 0.7 })
	end)
end

-- the shot does not reach: a red cross snaps over the monster and the spent brass drops
function Vfx.TooFar(pos: Vector3)
	pcall(function()
		local r = onScreen(pos, 0.3, 0.8, 14)
		slashes("face", pos, r, { { x = 0, y = 0, a = 0.72, len = 2.3, w = 0.34, c = RED, bow = 0.05 }, { x = 0, y = 0, a = math.pi - 0.72, len = 2.3, w = 0.34, c = RED, bow = -0.05, delay = 0.08 } },
			{ hold = 0.32, leave = 0.18, back = -r })
		if tier() ~= "OFF" then
			bricks(pos, { n = 1, colors = { BRASS }, shape = SHELL * math.max(1, r * 0.5), speed = 1, up = 3 * r, g = 14 * r, life = 0.7, spin = 1.6 })
		end
	end)
end

-- somebody else was faster: the place is empty, three puffs and a mark of something that ran off
function Vfx.TooSlow(pos: Vector3)
	pcall(function()
		local r = onScreen(pos, 0.26, 0.8, 12)
		local grey, pale = rgb(150, 154, 170), rgb(222, 224, 232)
		slashes("face", pos, r, { { x = 0.5, y = 0.3, a = 0.1, len = 1.8, w = 0.14, c = grey }, { x = 0.7, y = -0.05, a = 0.04, len = 2.2, w = 0.16, c = pale }, { x = 0.5, y = -0.4, a = -0.04, len = 1.7, w = 0.13, c = grey } }, { hold = 0.14 })
		if tier() ~= "OFF" then
			blobs(pos, r, { { x = -0.5, y = 0, r = 0.34, c = pale, vx = -0.7 }, { x = -0.85, y = 0.2, r = 0.22, c = pale, vx = -1 }, { x = -0.75, y = -0.25, r = 0.2, c = grey, vx = -0.9 } }, { hold = 0.2, fall = -0.6 })
		end
	end)
end

----------------------------------------------------------------------------
-- catch
----------------------------------------------------------------------------
-- 1 common, 2 uncommon, 3 rare, 4 epic, 5 legendary, 6 mythic, 7 secret, 8 ancient and above
local function level(rarity: any): number
	return clamp(floor(tonumber(rarity) or 1), 1, 8)
end

-- the ink vortex: long brush marks that spiral in to the monster from every edge of the screen, hold, and open again
local function vortex(at: Vector3, main: Color3, second: Color3, n: number, inner: number, hold: number)
	local list = {}
	for i = 1, 6 do -- broad marks behind everything else: the corners go dark
		table.insert(list, { r = 2.1, r2 = 1.75, a = i / 6 * TAU, span = 1.9, w = 0.5 + 0.16 * (n / 46), c = if i % 3 == 0 then main:Lerp(INK, 0.45) else INK, layer = -1, delay = 0, sp = 0.6 })
	end
	for i = 1, n do
		local k = i / n
		local roll = i % 9
		local col = if roll == 3 or roll == 7 then main elseif roll == 5 then second elseif roll == 0 then PAPER else INK
		local r = inner + (2.35 - inner) * k ^ 0.8 + rnd(-0.06, 0.06)
		local pale = col == PAPER
		table.insert(list, { r = r * 1.18, r2 = r * 0.8, a = i * 2.399 + rnd(-0.2, 0.2), span = rnd(1.3, 2.3), w = (0.1 + 0.27 * k) * (if pale then 0.32 elseif col == INK then 1.2 else 0.8) * rnd(0.75, 1.2),
			c = col, layer = if pale then 3 elseif col == INK then roll % 2 else 2, delay = (1 - k) * 0.12, sp = 1.25 - 0.5 * k })
	end
	arcs("screen", at, 1, list, { spin = 1.5, from = 1.5, grow = 0.75, tin = 0.2, hold = hold, leave = 0.42, spread = 0.12 })
end

-- o: rarity, color, color2 (monster), height, ground, model
function Vfx.Catch(pos: Vector3, opts: any?)
	pcall(function()
		local o = opts or {}
		local lv = level(o.rarity)
		local rar = Config.Rarities[tonumber(o.rarity) or 1] or Config.Rarities[1]
		local main, second = vivid(o.color), vivid(o.color2 or o.color)
		local r = onScreen(pos, 0.3 + 0.045 * lv, 1.5, 14)
		if tier() == "OFF" then
			star(pos, r * 0.7, main, { n = 10 })
			return
		end
		local front = -0.55 * (tonumber(o.height) or 6)
		if os.clock() - impactAt < 1.2 then
			-- v28: the bullet has just burst on it. No second burst: the air is sucked in round the monster and the funnel stands up
			arcs("face", pos, r * 1.1, { { r = 1, a = 0.4, span = 1.7, w = 0.2, c = INK }, { r = 0.96, a = 0.5, span = 1.4, w = 0.12, c = main, layer = 1 }, { r = 1, a = 2.5, span = 1.7, w = 0.2, c = INK },
				{ r = 0.96, a = 2.6, span = 1.4, w = 0.12, c = second, layer = 1 }, { r = 1, a = 4.6, span = 1.7, w = 0.2, c = INK }, { r = 0.96, a = 4.7, span = 1.4, w = 0.12, c = main, layer = 1 } },
				{ spin = 7, from = 2.6, tin = 0.16, hold = 0, leave = 0.16, grow = -0.75, back = front })
		else
			-- common: one dry hit, done
			star(pos, r, main, { n = 7 + lv, hold = 0.05 + 0.012 * lv, leave = 0.16 + 0.015 * lv, back = front })
		end
		bricks(pos, { n = 5 + 2 * lv, colors = { main, second }, size = 0.4 + 0.05 * lv, speed = 6 + lv, up = 8 + lv, floor = o.ground, life = 0.6 + 0.05 * lv })
		if lv >= 4 then -- rare ones are cut across, one cut more per tier
			local list = {}
			for i = 1, math.min(lv - 3, 4) do
				table.insert(list, { x = rnd(-0.2, 0.2), y = rnd(-0.2, 0.2), a = 0.55 + i * 2.2 + rnd(-0.15, 0.15), len = 2.4 + 0.2 * lv, w = 0.15 + 0.015 * lv, c = if i % 2 == 1 then main else PAPER, delay = 0.05 + i * 0.045 })
			end
			slashes("face", pos, r, list, { hold = 0.08, back = front * 1.2 })
		end
		if lv >= 3 then
			arcs("face", pos, r * 1.15, ringArcs(lv + 1, main, second, 0.17), { delay = 0.08, spin = 2.5, grow = 0.4, hold = 0.12 })
		end
		if lv >= 4 and o.model then
			pose(o.model, if lv >= 7 then INK else main, 0.09)
		end
		if calm() or (tier() ~= "FULL" and lv < 7) then
			return
		end
		if lv == 4 then -- epic: the corners are cut
			slashes("screen", nil, 1, { { x = -1.45, y = 0.72, a = 0.75, len = 1.5, w = 0.14, c = main, delay = 0.1 }, { x = 1.45, y = -0.72, a = 0.75 + math.pi, len = 1.5, w = 0.14, c = main, delay = 0.14 } }, { hold = 0.12 })
		elseif lv == 5 then -- legendary: four corners and speed lines
			local list = {}
			for i, s in ipairs({ { -1, 1 }, { 1, -1 }, { 1, 1 }, { -1, -1 } }) do
				table.insert(list, { x = s[1] * 1.42, y = s[2] * 0.68, a = math.atan2(-s[2], s[1]) + (if i % 2 == 0 then math.pi else 0), len = 1.8, w = 0.17, c = if i < 3 then main else vivid(rar.color), delay = 0.08 + i * 0.035 })
			end
			slashes("screen", nil, 1, list, { hold = 0.16, leave = 0.26 })
			speedLines(20, light(main), { at = pos, life = 0.5, delay = 0.08 })
		elseif lv == 6 then -- mythic: a ring of ink closes round the monster
			vortex(pos, main, vivid(rar.color), 16, 0.85, 0.24)
		elseif lv == 7 then -- secret: hardly any colour, cut by white
			vortex(pos, INK, PAPER, 22, 0.7, 0.3)
			slashes("screen", nil, 1, { { x = 0, y = 0.1, a = 0.38, len = 4.6, w = 0.12, c = PAPER, bow = 0.03, delay = 0.24 } }, { hold = 0.1 })
		elseif lv >= 8 then -- ancient and above: the whole screen turns into the vortex
			vortex(pos, main, if (tonumber(o.rarity) or 8) > 8 then vivid(rar.color2 or rar.color) else second, if tier() ~= "FULL" then 24 elseif phone then 30 else 46, 0.42, 0.42)
		end
	end)
end

-- hoops of ink that turn round the monster while the dice roll. o: rarity, color, color2, scale
function Vfx.Swirl(center: Vector3, opts: any?): any
	local o = opts or {}
	local lv = level(o.rarity)
	local sc = tonumber(o.scale) or 1
	local main, second = vivid(o.color), vivid(o.color2 or o.color)
	local set = {}
	-- v28 a funnel: narrow and fast at the feet, wide and slower above, every ring leaning a little round the last
	local rings = if tier() == "OFF" then 1 else clamp(3 + floor(lv / 2), 3, if tier() == "LITE" then 3 else 6)
	for i = 1, rings do
		pcall(function()
			local k = i / rings
			local col = if i % 3 == 1 then main elseif i % 3 == 2 then INK else second
			local w = 0.13 + 0.05 * k
			local a = i * 1.9
			local list = { { r = 1, a = a, span = 2.7, w = w, c = col }, { r = 0.97, a = a + math.pi, span = 2.5, w = w * 0.9, c = if col == INK then main else INK },
				{ r = 0.9, a = a + 2.4, span = 1.5, w = w * 0.45, c = PAPER, layer = 1 } }
			local tilt = CFrame.Angles(0, i * 1.3, 0) * CFrame.Angles(0.1 + 0.04 * (i % 2), 0, 0)
			table.insert(set, arcs("tilt", center + UP * ((0.3 + 6.4 * (i - 1) / rings) * sc), (2 + 3.6 * k ^ 1.3) * sc, list, { dir = tilt.UpVector, held = true, spin = 9 - 4.5 * k, from = 1.5, tin = 0.2, leave = 0.35, delay = 0.05 * (rings - i) }))
		end)
	end
	return { Stop = function()
		for _, s in ipairs(set) do
			s.stopAt = s.stopAt or os.clock()
		end
	end }
end

-- a flat two-tone sunburst behind the revealed monster (it stands in front of it). o: color, r, rarity
function Vfx.Rays(center: Vector3, opts: any?): any
	local o = opts or {}
	local lv = level(o.rarity)
	local n = if tier() == "FULL" then 8 + lv else 7
	local c = vivid(o.color)
	local r = tonumber(o.r) or 9
	local sh = shape("face", { at = center, r = r, back = r * 0.45, pri = 2, life = HELD_MAX, leave = 0.2 })
	if tier() ~= "OFF" then
		for i = 1, n do
			ink(sh, if i % 2 == 0 then c else c:Lerp(PAPER, 0.75), 0, false, 0.15)
		end
	end
	sh.step = function(s, t, _, _, stop)
		local turn = floor(t / STEP) * STEP * 0.35
		local k = out3(t / 0.16) * (1 - in2(stop))
		for i = 1, #s.strokes do
			local a = i / n * TAU + turn
			local L = (if i % 2 == 0 then 1.15 else 0.95) * k
			draw(s, i, cos(a) * 0.12, sin(a) * 0.12, cos(a) * L, sin(a) * L, 0.03, TAU / n * 0.62 * L)
		end
	end
	start(sh)
	return { Stop = function()
		sh.stopAt = sh.stopAt or os.clock()
	end }
end

----------------------------------------------------------------------------
-- reveal: size and mutation
----------------------------------------------------------------------------
local MUT: { [string]: (Vector3, number, any) -> () } = {}
-- Silver: one hard gleam wipes across. Gold: the same gleam, then gold bars drop out of it.
local function gleam(at: Vector3, r: number, c: Color3)
	slashes("face", at, r, { { x = -0.2, y = 0, a = 1.15, len = 3, w = 0.42, c = c, bow = 0.02 }, { x = 0.36, y = 0, a = 1.15, len = 2.6, w = 0.17, c = WHITE, bow = 0.02, delay = 0.05 } }, { hold = 0.14, leave = 0.26, back = -r * 0.9 })
end
MUT.Silver = function(at, r)
	gleam(at, r, rgb(214, 224, 234))
end
MUT.Gold = function(at, r, o)
	gleam(at, r, rgb(255, 201, 58))
	bricks(at + UP * r * 0.9, { n = 14, colors = { rgb(255, 201, 58), rgb(255, 226, 120), rgb(214, 146, 30) }, shape = V3(0.9, 0.36, 0.45) * clamp(r / 2.6, 0.8, 2.4), speed = 6, up = 7, scatter = r * 0.35, floor = o.ground, life = 1.1, delay = 0.08 })
end
-- Ruby: a cut gem is drawn round the monster and breaks into shards
MUT.Ruby = function(at, r, o)
	local a, b = rgb(255, 31, 90), rgb(255, 150, 176)
	paths("face", at, r * 1.1, {
		{ pts = { -0.55, 0.95, 0.55, 0.95, 1, 0.4, 0, -1.15, -1, 0.4, -0.55, 0.95 }, w = 0.13, c = a },
		{ pts = { -1, 0.4, -0.35, 0.4, 0, 0.95, 0.35, 0.4, 1, 0.4 }, w = 0.08, c = b },
		{ pts = { -0.35, 0.4, 0, -1.15, 0.35, 0.4 }, w = 0.08, c = b },
	}, { tin = 0.14, hold = 0.26, leave = 0.16, fly = 0.5, back = -r * 0.9 })
	bricks(at, { n = 14, wedge = true, colors = { a, b, rgb(170, 10, 60) }, size = 0.2 * r, speed = 9, up = 8, scatter = r * 0.4, floor = o.ground, life = 0.9, delay = 0.4 })
end
-- Frost: spikes of ice stab up round the feet, stand, and crumble
MUT.Frost = function(at, r, o)
	local base = V3(at.X, o.ground or at.Y - r, at.Z)
	for i = 1, 3 do
		local list = {}
		for k = -1, 1 do
			local x = (i - 2) * 0.95 + k * 0.28
			local len = (if i == 2 then 0.75 else 1.55) * (if k == 0 then 1 else 0.62)
			table.insert(list, { pts = { x, -0.12, x + x * 0.28 + k * 0.1, len }, w = 0.36, c = if k == 0 then rgb(226, 247, 255) else rgb(120, 206, 255), taper = true })
		end
		paths("face", base, r * 0.95, list, { tin = 0.07, hold = 0.42, leave = 0.14, delay = 0.05 * i, back = -r * (0.75 + 0.1 * i) })
	end
	bricks(base + UP * r * 0.5, { n = 12, wedge = true, colors = { rgb(226, 247, 255), rgb(143, 227, 255) }, size = 0.16 * r, speed = 6, up = 6, scatter = r * 0.6, floor = o.ground, life = 0.8, delay = 0.62 })
end
-- Rainbow: a real one, six flat bands painted over the monster from left to right
MUT.Rainbow = function(at, r, o)
	local cols = { rgb(255, 66, 72), rgb(255, 150, 40), rgb(255, 224, 58), rgb(72, 214, 96), rgb(60, 150, 255), rgb(170, 84, 255) }
	local base = V3(at.X, o.ground or at.Y - r * 0.6, at.Z)
	local sh = shape("face", { at = base, r = r * 2, pri = 2, life = 1.05, back = r * 0.4 })
	local rows = { { INK, 1.09, 0.2 }, { INK, 0.62, 0.1 } }
	for i, c in ipairs(cols) do
		table.insert(rows, { c, 1.08 - (i - 1) * 0.08, 0.088 })
	end
	for i, q in ipairs(rows) do
		q[4] = ink(sh, q[1], if i <= 2 then 0 else 1, true)
		q[5] = ink(sh, q[1], if i <= 2 then 0 else 1, true)
	end
	sh.step = function(s, t)
		local k, e = out3(t / 0.26), clamp((t - 0.7) / 0.35, 0, 1)
		local a0, a1 = math.pi * (1 - 0.995 * in2(e)), math.pi * (1 - k)
		for _, q in ipairs(rows) do
			local rr, w = q[2], q[3]
			local mid = (a0 + a1) / 2
			for half = 0, 1 do
				local u, v = if half == 0 then a0 else mid, if half == 0 then mid else a1
				local h = 4 / 3 * math.tan((u - v) / 4) * rr
				if q[4 + half] then
					draw(s, q[4 + half], cos(u) * rr, sin(u) * rr, cos(v) * rr, sin(v) * rr, w, w, sin(u), -cos(u), sin(v), -cos(v), h)
				end
			end
		end
	end
	start(sh)
end

-- a big one lands: the floor cracks from Huge on (v28: nothing is drawn across the screen, the monster itself fills it)
local function sizeReveal(at: Vector3, r: number, z: number, ground: number?)
	if z >= 4 and ground then
		local cr = {}
		local n = clamp(z + 1, 5, 8)
		for i = 1, n do
			table.insert(cr, { pts = jag(0, 0, i / n * TAU + rnd(-0.25, 0.25), rnd(0.9, 1.4), 4, 0.14), w = 0.13, c = INK, taper = true })
		end
		paths("flat", V3(at.X, ground + 0.12, at.Z), r * 1.3, cr, { tin = 0.12, hold = 0.7, leave = 0.4, edge = false })
	end
end

-- o: height, rarity, z (size), m (mutation), color, ground
function Vfx.Reveal(center: Vector3, opts: any?)
	pcall(function()
		local o = opts or {}
		local r = math.max(1.5, (tonumber(o.height) or 6) * 0.62)
		local z = tonumber(o.z) or 1
		local mut = Config.Mutations[tonumber(o.m) or 1]
		if tier() == "OFF" then
			star(center, r, vivid(o.color), { n = 10 })
			return
		end
		if z > 1 then
			sizeReveal(center, r, z, o.ground)
		end
		local fn = mut and MUT[mut.name]
		if fn then
			local fire = function()
				pcall(fn, center, r, o)
			end
			if z > 1 then
				task.delay(0.3, fire) -- one idea at a time: size first, then the colour
			else
				fire()
			end
		end
		bricks(center + UP * r * 0.4, { n = 6 + 2 * level(o.rarity), colors = { vivid(o.color), PAPER, vivid(o.color2 or o.color) }, size = 0.34, speed = 7, up = 10, floor = o.ground, life = 0.9 })
	end)
end

----------------------------------------------------------------------------
-- eggs
----------------------------------------------------------------------------
-- crack n of 3: a short jolt mark on each side (the egg show does not call it since v28: its crack is built into the shell)
function Vfx.EggCrack(pos: Vector3, n: number, r: number, color: Color3?)
	pcall(function()
		if tier() == "OFF" then
			return
		end
		-- one short jolt mark on each side in the rarity colour
		arcs("face", pos, r * (1.32 + 0.06 * n), { { r = 1, a = 0.55, span = 0.7, w = 0.05 + 0.015 * n, c = vivid(color) }, { r = 1, a = 0.55 + math.pi, span = 0.7, w = 0.05 + 0.015 * n, c = vivid(color) } }, { spin = 0, grow = 0.25, hold = 0.04, leave = 0.12, back = -r * 0.2 })
	end)
end

-- the colour of a size: tint, words and the inner strokes of the star (same as PanelKit.SizeStyle)
local SIZE_RGB = { rgb(255, 255, 255), rgb(53, 196, 42), rgb(47, 123, 255), rgb(154, 60, 240), rgb(255, 178, 26), rgb(232, 32, 47), rgb(255, 122, 217), rgb(255, 122, 217) }

-- one growth hit: a flat ink star BEHIND the egg (the egg stays the brightest thing) and chips off its foot.
-- pos = middle of the egg at its peak, r = its half height there. o: ground, chips, colors
function Vfx.EggGrow(pos: Vector3, r: number, z: number, opts: any?)
	pcall(function()
		if tier() == "OFF" then
			return
		end
		local o = opts or {}
		local full, still = tier() == "FULL", calm()
		local col = SIZE_RGB[clamp(z, 1, 8)]
		-- the spikes have to come out from behind the shell; they are gone well before the next hit (0.66 s)
		star(pos, r * 1.72, col, { n = if still then 6 elseif full then (if phone then 12 else 18) else 10, w = if full and not phone and not still then 0.3 else 0.36, core = false, even = 0.8,
			hold = if still then 0.3 else 0.1, leave = 0.22, back = r * 1.15 })
		if still then
			return
		end
		if full then -- two brush marks run round it
			arcs("face", pos, r * 1.2, { { r = 1.05, a = 0.5, span = 1.5, w = 0.1, c = INK }, { r = 1.05, a = 0.5 + math.pi, span = 1.5, w = 0.1, c = INK } }, { spin = 2, grow = 0.3, hold = 0.06, leave = 0.24, delay = 0.04, back = r * 0.4 })
		end
		local n = tonumber(o.chips) or 10
		if n > 0 and o.colors then
			local ground = o.ground or pos.Y - r
			bricks(V3(pos.X, ground + 0.8, pos.Z), { n = if full then n else n * 2, colors = o.colors, size = 0.5 + 0.06 * z, speed = 9 + z, up = 9 + z, scatter = r * 0.55, floor = ground, life = 0.62 })
		end
	end)
end

-- the crouch before a hit: two short ink arcs hug the foot
function Vfx.EggCrouch(foot: Vector3, r: number)
	pcall(function()
		if tier() == "OFF" or calm() then
			return
		end
		arcs("flat", foot, r * 1.25, { { r = 1, a = 3.4, span = 1.1, w = 0.13, c = INK }, { r = 1, a = 5.3, span = 1.1, w = 0.13, c = INK } }, { spin = 0, from = 1.35, grow = -0.12, tin = 0.1, hold = 0.04, leave = 0.08 })
	end)
end

-- cracks in the floor that stay until handle:Stop()
function Vfx.FloorCracks(ground: Vector3, r: number): any
	local sh: any = nil
	pcall(function()
		if tier() == "OFF" then
			return
		end
		local list = {}
		local n = if tier() == "FULL" and not phone then 8 else 5
		for i = 1, n do
			local a = i / n * TAU + rnd(-0.2, 0.2)
			table.insert(list, { pts = jag(cos(a) * 0.25, sin(a) * 0.25, a, rnd(0.55, 0.95), 3, 0.09), w = 0.075, c = INK, taper = true })
		end
		sh = paths("flat", ground + UP * 0.08, r, list, { tin = 0.1, held = true, leave = 0.2, edge = false })
	end)
	return if sh then { Stop = function()
		sh.stopAt = sh.stopAt or os.clock()
	end } else nil
end

-- the shell touches the lens: one small ink star on the glass
function Vfx.LensHit()
	pcall(function()
		if tier() == "OFF" or calm() then
			return
		end
		star(V0, 1, PAPER, { plane = "screen", k = 0.34, x = 0.28, y = 0.42, n = 9, core = false, hold = 0.12, leave = 0.2 })
	end)
end

-- the wipe that brings the colours of a mutation: one broad ink mark runs up over the shell
function Vfx.EggPaint(pos: Vector3, r: number)
	pcall(function()
		if tier() == "OFF" then
			return
		end
		slashes("face", pos, r, { { x = -0.1, y = 0, a = 1.1, len = 3.4, w = 0.3, c = PAPER, bow = 0.05 }, { x = 0.45, y = -0.1, a = 1.1, len = 2.8, w = 0.14, c = INK, bow = 0.05, delay = 0.05 } }, { hold = 0.1, leave = 0.2, back = -r * 1.3 })
	end)
end

-- a ring that races away over the ground, wide at first, a thread at the end. r = where it ends, k = how thick
function Vfx.Shock(ground: Vector3, r: number, color: Color3?, k: number?)
	pcall(function()
		if tier() == "OFF" or calm() then
			return
		end
		local sh = shape("flat", { at = ground, r = r, pri = 2, life = 0.42 })
		for i = 1, 8 do
			ink(sh, if i <= 4 then vivid(color) else PAPER, if i <= 4 then 0 else 1, true, if i <= 4 then 0.25 else 0)
		end
		local c = 4 / 3 * math.tan(math.pi / 8)
		sh.step = function(s, t)
			local u = clamp(t / 0.42, 0, 1)
			local e = 0.14 + 0.86 * out3(u)
			local w = 0.1 * (k or 1) * (1 - u) ^ 1.5
			for i = 1, 8 do
				local rr = if i <= 4 then e - w * 0.6 else e
				local a0, a1 = i * math.pi / 2, (i + 1) * math.pi / 2
				draw(s, i, cos(a0) * rr, sin(a0) * rr, cos(a1) * rr, sin(a1) * rr, if i <= 4 then w * 1.5 else w * 0.6, if i <= 4 then w * 1.5 else w * 0.6,
					-sin(a0), cos(a0), -sin(a1), cos(a1), c * rr)
			end
		end
		start(sh)
	end)
end

-- the hatch: a drawn burst as big as the egg. o: color (rarity), colors (shell), level 0..3, ground,
-- soft (v27: the egg show has its own light, only the ring on the floor and the speed lines are drawn)
function Vfx.EggBurst(pos: Vector3, r: number, opts: any?)
	pcall(function()
		local o = opts or {}
		local lv = clamp(tonumber(o.level) or 0, 0, 3)
		local main = vivid(o.color)
		local shell = o.colors and o.colors[1] or PAPER
		if not o.soft then
			star(pos, r * (1.75 + 0.15 * lv), main, { n = 11 + 2 * lv, core = PAPER, w = 0.46, hold = 0.1 + 0.02 * lv, leave = 0.26, back = -r * 0.2 })
		end
		if tier() == "OFF" then
			return
		end
		if not o.soft then
			arcs("face", pos, r * 1.7, ringArcs(4 + 2 * lv, main, vivid(shell), 0.16), { delay = 0.05, spin = 2.5, grow = 0.5, hold = 0.08, back = -r * 0.1 })
		end
		if o.ground then
			Vfx.Shock(V3(pos.X, o.ground + 0.3, pos.Z), r * 5, light(main), 1.6)
		end
		if lv >= 2 and tier() == "FULL" and not calm() then
			speedLines(20, light(main), { at = pos, life = 0.4 })
		end
	end)
end

----------------------------------------------------------------------------
-- general marks (Effects.Flash / Effects.Burst use these)
----------------------------------------------------------------------------
function Vfx.Star(pos: Vector3, r: number, color: Color3?, pri: number?)
	pcall(star, pos, r, vivid(color), { n = 10, pri = pri })
end

function Vfx.Bricks(pos: Vector3, color: Color3?, scale: number?, pri: number?)
	pcall(function()
		local s = clamp(tonumber(scale) or 1, 0.2, 3)
		local c = vivid(color or rgb(255, 210, 70))
		if tier() == "OFF" then
			return
		end
		bricks(pos, { n = clamp(floor(10 * s + 0.5), 4, 16), colors = { c, light(c), c:Lerp(INK, 0.3) }, size = 0.5 * s ^ 0.6, speed = 5 * s ^ 0.5, up = 9 * s ^ 0.5, life = 0.65, pri = pri })
		star(pos, 1.5 * s, c, { n = 7, pri = pri, hold = 0.05, leave = 0.18 })
	end)
end

----------------------------------------------------------------------------
-- training
----------------------------------------------------------------------------
-- how a dummy breaks: size of a chip, wedge shards, a second colour
local DUMMY = {
	Wood = { shape = V3(0.16, 0.16, 0.7), b = rgb(214, 160, 96) }, Straw = { shape = V3(0.1, 0.1, 0.9), b = rgb(255, 232, 150) }, Stone = { b = rgb(96, 102, 114) },
	Cactus = { wedge = true, b = rgb(150, 220, 110) }, Knight = { shape = V3(0.5, 0.12, 0.4), b = rgb(120, 130, 146) }, Pirate = { shape = V3(0.16, 0.16, 0.7), b = rgb(214, 60, 60) },
	Gold = { shape = V3(0.6, 0.24, 0.3), b = rgb(255, 232, 140) }, Candy = { b = rgb(255, 255, 255) }, Ice = { wedge = true, b = rgb(240, 251, 255) }, Coral = { b = rgb(255, 190, 170) },
	Zappy = { bolt = true, b = rgb(255, 250, 200) }, Tiki = { shape = V3(0.16, 0.16, 0.7), b = rgb(60, 200, 160) }, Obsidian = { wedge = true, b = rgb(150, 90, 210) },
	Pumpkin = { b = rgb(110, 170, 60) }, Fire = { wedge = true, b = rgb(255, 200, 70) }, Samurai = { shape = V3(0.5, 0.12, 0.4), b = rgb(214, 40, 50) },
	Robot = { bolt = true, b = rgb(255, 210, 70) }, Crystal = { wedge = true, b = rgb(230, 250, 255) }, Toxic = { goo = true, b = rgb(200, 255, 120) },
	Space = { b = rgb(255, 230, 130) }, Dragon = { wedge = true, b = rgb(255, 160, 70) }, Galaxy = { b = rgb(255, 120, 220) }, Void = { goo = true, b = rgb(160, 90, 255) },
}
local COMBO_GAP = 1.1 -- seconds between taps that still count as one combo
local combo, comboAt = 0, -10

-- v28: the dummy stands on a spring. A hit throws it back, it whips past upright and swings out; the top trails behind the
-- foot. Only the client's own copy moves (the server's parts are anchored and never change), and it ends exactly where it stood.
local SWING_W, SWING_D = 15.5, 0.15 -- rad/s, damping
local TIP_W, TIP_D = 27, 0.3
local LEAN_MAX = 0.52 -- radians
local swing: any = nil
local restOf: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any
local function restPose(model: Instance): any
	local parts, n = {}, 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and (d :: any).Anchored then
			n += 1
			if d.Name ~= "Base" then
				table.insert(parts, d)
			end
		end
	end
	local old = restOf[model]
	if old and old.n == n then
		return old
	end
	local foot, top = math.huge, -math.huge
	local cfs, at = {}, V0
	for i, p in ipairs(parts) do
		local cf: CFrame = (p :: any).CFrame
		cfs[i] = cf
		foot, top, at = math.min(foot, cf.Position.Y), math.max(top, cf.Position.Y), at + cf.Position
	end
	if #parts == 0 then
		return nil
	end
	local base: any = model:FindFirstChild("Base")
	local c = if base then base.Position else at / #parts
	local y0 = if base then base.Position.Y - base.Size.Y / 2 else foot
	local set = { n = n, parts = parts, cfs = cfs, foot = V3(c.X, y0, c.Z), k = {} }
	for i, cf in ipairs(cfs) do
		-- how much of the bend reaches this part: a little at the foot, all of it at the head
		set.k[i] = 0.45 + 0.55 * clamp((cf.Position.Y - y0) / math.max(top - y0, 1), 0, 1)
	end
	restOf[model] = set
	return set
end

-- power 1 = one tap. dir = the way the shot flies
function Vfx.DummyHit(model: Instance?, dir: Vector3, power: number?)
	if not model or not model.Parent or tier() == "OFF" then
		return
	end
	pcall(function()
		local w = swing
		if not (w and not w.dead and w.model == model) then
			if w and not w.dead then
				w.life = 0 -- (another dummy stands there now)
			end
			local set = restPose(model :: Instance)
			if not set then
				return
			end
			-- x = lean along the shot, z = lean to the side, y = twist; tip = the same for the head, one step behind
			w = shape(nil, { model = model, set = set, life = 1e9, x = 0, z = 0, y = 0, vx = 0, vz = 0, vy = 0, tx = 0, tz = 0, ux = 0, uz = 0, side = 1, squash = 0 })
			w.done = function()
				if set.parts[1] and model.Parent then
					for i, p in ipairs(set.parts) do
						p.CFrame = set.cfs[i]
					end
				end
				if swing == w then
					swing = nil
				end
			end
			w.step = function(s, _, dt)
				dt = math.min(dt, 0.05)
				if not model.Parent then
					s.life = 0
					return
				end
				for _ = 1, 3 do -- small steps: the same swing at 30 and at 240 frames a second
					local h = dt / 3
					s.vx += (-SWING_W * SWING_W * s.x - 2 * SWING_D * SWING_W * s.vx) * h
					s.vz += (-SWING_W * SWING_W * 0.8 * s.z - 2 * SWING_D * SWING_W * s.vz) * h
					s.vy += (-150 * s.y - 4 * s.vy) * h
					s.x, s.z, s.y = clamp(s.x + s.vx * h, -LEAN_MAX, LEAN_MAX), clamp(s.z + s.vz * h, -0.3, 0.3), clamp(s.y + s.vy * h, -0.5, 0.5)
					s.ux += (TIP_W * TIP_W * (s.x - s.tx) - 2 * TIP_D * TIP_W * s.ux) * h
					s.uz += (TIP_W * TIP_W * (s.z - s.tz) - 2 * TIP_D * TIP_W * s.uz) * h
					s.tx, s.tz = clamp(s.tx + s.ux * h, -LEAN_MAX * 1.35, LEAN_MAX * 1.35), s.tz + s.uz * h
				end
				if math.abs(s.x) + math.abs(s.z) + math.abs(s.y) + math.abs(s.tx) < 0.003 and math.abs(s.vx) + math.abs(s.vz) + math.abs(s.vy) + math.abs(s.ux) < 0.05 then
					s.life = 0
					return
				end
				local foot = CFrame.new(set.foot) * s.look
				local back = foot:Inverse()
				for i, p in ipairs(set.parts) do
					local k = set.k[i]
					local e = (k - 0.45) / 0.55
					local a, b = (s.x + (s.tx - s.x) * e) * k, (s.z + (s.tz - s.z) * e) * k
					table.insert(moveParts, p)
					table.insert(moveCFs, foot * CFrame.Angles(-a, s.y * k, -b) * back * set.cfs[i])
				end
			end
			swing = w
			start(w)
		end
		local flat = V3(dir.X, 0, dir.Z)
		if flat.Magnitude > 0.05 and not w.look then
			w.look = CFrame.lookAt(V0, flat.Unit)
		end
		w.look = w.look or CFrame.new()
		local p = (tonumber(power) or 1) * (if calm() then 0.4 else 1)
		-- away from the shooter however it was swinging, and a bit harder when it is caught coming back (that is what a combo feels like)
		w.side = -w.side
		w.vx = 5.8 * p + 0.35 * math.max(0, -w.vx)
		w.vz += w.side * 4.4 * p
		w.vy += w.side * 4.5 * p
		w.x += 0.05 * p -- gives way in the very frame of the hit
	end)
end

-- one hit on the training dummy. Only taps build the combo (auto fire stays small). Returns the combo count.
function Vfx.TrainHit(pos: Vector3, dummy: any, manual: boolean?): number
	local now = os.clock()
	if manual then
		combo = if now - comboAt <= COMBO_GAP then combo + 1 else 1
		comboAt = now
	elseif now - comboAt > COMBO_GAP then
		combo = 0
	end
	local count = if manual then combo else 0
	pcall(function()
		local d = Config.Dummies[tonumber(dummy) or 1] or Config.Dummies[1]
		local k = DUMMY[d.name] or DUMMY.Wood
		local c = vivid(d.color)
		local lv = if count >= 30 then 4 elseif count >= 15 then 3 elseif count >= 5 then 2 else 1
		local r = onScreen(pos, 0.14 + 0.035 * lv, 0.8, 8)
		if tier() == "OFF" then
			star(pos, r, c, { n = 10, hold = 0.03, leave = 0.1 })
			return
		end
		local shell = if k.shape then k.shape * r * 0.5 else nil
		bricks(pos, { n = (if manual then 4 else 2) + lv, colors = { d.color, k.b }, shape = shell, size = 0.22 * r, wedge = k.wedge, speed = 2.6 * r, up = 4.4 * r, g = 16 * r, life = 0.55, material = nil })
		if k.goo then
			blobs(pos, r * 0.8, { { x = 0, y = 0, r = 0.42, c = c }, { x = 0.4, y = 0.25, r = 0.2, c = k.b, vx = 1.6, vy = 1 }, { x = -0.42, y = 0.1, r = 0.24, c = c, vx = -1.5, vy = 1.2 } }, { fall = 5, hold = 0.05, leave = 0.14, back = -1.6 })
		elseif k.bolt then
			paths("face", pos, r, { { pts = jag(0, 0, rnd(0, TAU), 1.2, 4, 0.2), w = 0.2, c = k.b, taper = true }, { pts = jag(0, 0, rnd(0, TAU), 1.1, 4, 0.2), w = 0.2, c = c, taper = true } }, { tin = 0.03, hold = 0.05, leave = 0.1, back = -1.6 })
		else
			-- small, on the target: the dummy that swings away is what the eye should follow
			local big = count == 5 or (count > 0 and count % 15 == 0)
			star(pos, r * (if big then 1.15 elseif manual then 0.6 else 0.42), c, { n = if big then 6 + lv else 6, core = PAPER, hold = 0.03, leave = if big then 0.16 else 0.09, back = -2.4 })
		end
		if lv >= 3 and count % 2 == 0 then
			slashes("face", pos, r * 1.1, { { x = 0, y = 0, a = if count % 2 == 0 then 0.6 else 2.5, len = 2 + 0.3 * lv, w = 0.16, c = if lv >= 4 then RED elseif lv == 3 then rgb(255, 196, 50) else PAPER } }, { hold = 0.04, leave = 0.12, back = -1.8 })
		end
		if count > 0 and (count == 5 or count % 15 == 0) then -- a step of the combo: the ring shows it once
			arcs("face", pos, r * 1.7, ringArcs(6, if lv >= 4 then RED else c, k.b, 0.18), { spin = 4, grow = 0.6, hold = 0.08 })
		end
	end)
	return count
end

----------------------------------------------------------------------------
-- cash (screen): short bars jump out round the money icon when the coins land
----------------------------------------------------------------------------
local cashBars: { any } = {}
function Vfx.CashPop(parent: Instance, x: number, y: number, z: number?, amount: number?)
	local tr = tier()
	if tr == "OFF" or not parent then
		return
	end
	pcall(function()
		local n = if tr == "FULL" then 9 else 6
		if #cashBars == 0 or cashBars[1].f.Parent ~= parent then
			for _, b in ipairs(cashBars) do
				b.f:Destroy()
			end
			cashBars = {}
			for i = 1, n do
				local f = Instance.new("Frame")
				f.Name = "CashBar"
				f.AnchorPoint = Vector2.new(0.5, 0.5)
				f.BorderSizePixel = 0
				f.BackgroundColor3 = if i % 2 == 0 then rgb(255, 214, 64) else rgb(126, 232, 98)
				f.ZIndex = z or 8
				f.Visible = false
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, 3)
				c.Parent = f
				local s = Instance.new("UIStroke")
				s.Color, s.Thickness = INK, 2
				s.Parent = f
				f.Parent = parent
				cashBars[i] = { f = f, a = i / n * TAU }
			end
		end
		local big = clamp(math.log10(math.max(10, amount or 10)) / 12, 0.2, 1)
		local bars = cashBars
		local sh = shape(nil, { life = 0.36, done = function()
			for _, b in ipairs(bars) do
				b.f.Visible = false
			end
		end })
		sh.step = function(_, t)
			local k, e = out3(t / 0.08), clamp((t - 0.12) / 0.24, 0, 1)
			for i, b in ipairs(bars) do
				local L = (13 + 9 * big) * (if i % 2 == 0 then 1.25 else 0.85)
				local r = 20 + 12 * k + 14 * out3(e)
				b.f.Size = UDim2.fromOffset(math.max(1, L * k * (1 - in2(e))), 6)
				b.f.Position = UDim2.fromOffset(x + cos(b.a) * r, y + sin(b.a) * r)
				b.f.Rotation = math.deg(b.a)
				b.f.Visible = true
			end
		end
		start(sh)
	end)
end

----------------------------------------------------------------------------
-- pen upgrade, zone unlocked
----------------------------------------------------------------------------
-- the outline of the pen is drawn on the ground and pushed outward; bricks jump at the corners
function Vfx.PenUpgrade(cf: CFrame, size: Vector3)
	pcall(function()
		local g, b = rgb(110, 224, 92), rgb(150, 98, 54)
		local hx, hz = math.max(4, size.X / 2), math.max(4, size.Z / 2)
		local r = math.max(hx, hz)
		local list = {}
		for _, s in ipairs({ { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } }) do
			table.insert(list, { pts = { s[1] * hx * 0.55 / r, s[2] * hz / r, s[1] * hx / r, s[2] * hz / r, s[1] * hx / r, s[2] * hz * 0.55 / r }, w = 0.07, c = g })
			if tier() ~= "OFF" then
				bricks((cf * CFrame.new(s[1] * hx, 1, s[2] * hz)).Position, { n = 5, colors = { b, g, rgb(196, 140, 84) }, size = 0.6, shape = V3(0.5, 0.5, 1.3), speed = 4, up = 13, floor = cf.Position.Y, life = 1 })
			end
		end
		paths("axis", cf.Position + UP * 1.7, r, list, { dir = cf.UpVector, tin = 0.1, hold = 0.4, leave = 0.35, fly = 0.18 })
	end)
end

-- two broad brush strokes in the colours of the new zone cross the screen above the middle, hold, and run out
function Vfx.ZoneUnlocked(c1: Color3, c2: Color3?)
	pcall(function()
		local a, b = vivid(c1), vivid(c2 or c1)
		if tier() == "OFF" or calm() then
			return
		end
		slashes("screen", nil, 1, { { x = 0, y = 0.42, a = 0.05, len = 5.2, w = 0.34, c = a, bow = 0.015 }, { x = 0, y = 0.12, a = math.pi + 0.05, len = 5, w = 0.16, c = b, bow = 0.015, delay = 0.08 },
			{ x = 0, y = 0.7, a = math.pi + 0.05, len = 5, w = 0.12, c = PAPER, bow = 0.015, delay = 0.12 } }, { hold = 0.55, leave = 0.35 })
		if tier() == "FULL" then
			speedLines(16, light(a), { life = 0.6, delay = 0.05 })
		end
	end)
end

-- pen size and unlocked zones come with the server snapshot: play their effect when they go up
function Vfx.Watch(store: any)
	local cap, zone = nil, nil
	store.Changed:Connect(function(s)
		if type(s) ~= "table" then
			return
		end
		local c, u = tonumber(s.cap), tonumber(s.unlocked)
		if cap and c and c > cap then
			pcall(function()
				local i = Players.LocalPlayer:GetAttribute("PlotIndex")
				-- the pen is 71 x 40 studs, its middle 36 studs behind the front of the plot (Server/PlotService PEN_*)
				Vfx.PenUpgrade(Config.PlotOrigin(i) * CFrame.new(0, Config.Layout.RimY, 36), V3(71, 1, 40))
			end)
		end
		if zone and u and u > zone and Config.Biomes[u] then
			local z = Config.Biomes[u]
			local function col(h: any): Color3?
				local ok, v = pcall(Color3.fromHex, tostring(h))
				return if typeof(h) == "Color3" then h elseif ok then v else nil
			end
			Vfx.ZoneUnlocked(col(z.ground) or PAPER, col(z.path or z.ground))
		end
		cap, zone = c or cap, u or zone
	end)
end

----------------------------------------------------------------------------
-- housekeeping
----------------------------------------------------------------------------
function Vfx.Clear()
	for i = #live, 1, -1 do
		finish(live[i])
		live[i] = nil
	end
	flight = nil
end

function Vfx.Stats(): any
	return { live = #live, stroke = used.stroke, chip = used.chip, disc = used.disc, made = made, bound = bound, pooled = folder ~= nil, caps = caps() }
end

return Vfx
