-- Snipe for Monsters :: HD 3D luck die rendered in a ViewportFrame (crisp at any resolution, no MeshParts).
-- Each die is a real rounded cube built from plain parts: core block + 6 face plates + 12 edge cylinders +
-- 8 corner balls (= an exact rounded box), inset pips on all six faces (hole rim + pip disc, opposite faces sum
-- to 7: 1/6 on Z, 2/5 on Y, 3/4 on X), a gloss strip per face (same top-centre gloss as ShopArt.Die) and per-tier
-- extras: Void = neon pips with glow halos + star specks, Glitch = RGB-split ghost copies, Rainbow = hue-cycling faces.
--
-- API (all driven by the caller's RenderStepped clock, no connections of its own):
--   Dice3D.new(parent, tier, px)        -> die; die.Frame = ViewportFrame (px * Dice3D.VIEW square, centred in parent);
--                                          the die edge is px * Dice3D.FILL on screen
--   die:Roll(value, now, flight, settle)   start a tumble: multi-axis spin that decelerates to rest exactly on `value`
--                                          (front face toward the camera) at now + flight + settle
--   die:Update(now, squash?)               pose for `now`; squash = vertical squash factor (1 = none, 0.8 = flattened)
--   die:Snap(value?)                        jump to the settled pose (skip)
--   die:Tick(now)                           tier ambience (rainbow hue, void twinkle, glitch flicker); throttled
--   die:FrontFace() -> value whose face points most toward the camera (debug / tests)
--   die:SpinSpeed() -> 0..1 how fast the die is still spinning (for 2D trails)
local Dice3D = {}

Dice3D.VIEW = 1.8 -- viewport frame size in slot sizes (room for tilt, squash and the RGB ghosts)
Dice3D.FILL = 0.84 -- die edge as a fraction of the slot size (a tilted cube projects ~1.3x its edge)

local PI = math.pi
local R = 0.14 -- rounding radius (edge = 1)
local IN = 0.5 - R -- flat half-extent of a face
local GRID = 0.26 -- pip spacing
local PIP_D, RIM_D = 0.17, 0.215

-- pip cells (0..8, row-major 3x3, row 0 = top) per value; cells 1 and 7 are never used (gloss / free)
local PIPS = {
	[1] = { 4 },
	[2] = { 2, 6 },
	[3] = { 2, 4, 6 },
	[4] = { 0, 2, 6, 8 },
	[5] = { 0, 2, 4, 6, 8 },
	[6] = { 0, 2, 3, 5, 6, 8 },
}
Dice3D.PIPS = PIPS

-- face normals in die space (opposites sum to 7)
local FACE_N = {
	[1] = { 0, 0, 1 },
	[6] = { 0, 0, -1 },
	[2] = { 0, 1, 0 },
	[5] = { 0, -1, 0 },
	[3] = { 1, 0, 0 },
	[4] = { -1, 0, 0 },
}
Dice3D.FACE_N = FACE_N

------------------------------------------------------------------------ 3x3 maths (row-major, 9 numbers)
type M3 = { number }
local function mul(a: M3, b: M3): M3
	return {
		a[1] * b[1] + a[2] * b[4] + a[3] * b[7], a[1] * b[2] + a[2] * b[5] + a[3] * b[8], a[1] * b[3] + a[2] * b[6] + a[3] * b[9],
		a[4] * b[1] + a[5] * b[4] + a[6] * b[7], a[4] * b[2] + a[5] * b[5] + a[6] * b[8], a[4] * b[3] + a[5] * b[6] + a[6] * b[9],
		a[7] * b[1] + a[8] * b[4] + a[9] * b[7], a[7] * b[2] + a[8] * b[5] + a[9] * b[8], a[7] * b[3] + a[8] * b[6] + a[9] * b[9],
	}
end
local function app(m: M3, x: number, y: number, z: number): (number, number, number)
	return m[1] * x + m[2] * y + m[3] * z, m[4] * x + m[5] * y + m[6] * z, m[7] * x + m[8] * y + m[9] * z
end
local IDENT: M3 = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
-- right-handed rotation about an axis (Rodrigues)
local function aa(x: number, y: number, z: number, a: number): M3
	local m = math.sqrt(x * x + y * y + z * z)
	if m < 1e-9 or a == 0 then return IDENT end
	x, y, z = x / m, y / m, z / m
	local c, s = math.cos(a), math.sin(a)
	local t = 1 - c
	return {
		t * x * x + c, t * x * y - s * z, t * x * z + s * y,
		t * x * y + s * z, t * y * y + c, t * y * z - s * x,
		t * x * z - s * y, t * y * z + s * x, t * z * z + c,
	}
end
Dice3D.AxisAngle = aa
Dice3D.Mul = mul

-- rotation that turns face `v` toward the camera (+Z)
local FACE_ROT: { [number]: M3 } = {
	[1] = IDENT,
	[6] = aa(0, 1, 0, PI),
	[2] = aa(1, 0, 0, PI / 2),
	[5] = aa(1, 0, 0, -PI / 2),
	[3] = aa(0, 1, 0, -PI / 2),
	[4] = aa(0, 1, 0, PI / 2),
}
Dice3D.FACE_ROT = FACE_ROT

-- part orientation that lays a Roblox cylinder (axis = part X) along die axis 1/2/3
local CYL_ROT: { M3 } = { IDENT, aa(0, 0, 1, PI / 2), aa(0, 1, 0, -PI / 2) }

local function cf(px: number, py: number, pz: number, m: M3): CFrame
	return CFrame.fromMatrix(Vector3.new(px, py, pz), Vector3.new(m[1], m[4], m[7]), Vector3.new(m[2], m[5], m[8]), Vector3.new(m[3], m[6], m[9]))
end

------------------------------------------------------------------------ tiers
local function hex(h: string): Color3
	return Color3.fromHex(h)
end
-- face, edge, pip, rim (hole bevel), pip material, gloss transparency, light colour
local TIER = {
	[1] = { face = hex("fbfaf6"), edge = hex("eef0f5"), pip = hex("1a1a22"), rim = hex("b9bcc6"), gloss = 1, light = Color3.fromRGB(200, 198, 192) },
	[2] = { face = hex("ffc72a"), edge = hex("ffd95c"), pip = hex("6a3a00"), rim = hex("c98a0c"), gloss = 0.5, light = Color3.fromRGB(215, 200, 168) },
	[3] = { face = hex("ff9be6"), edge = hex("f6f0ff"), pip = hex("2a1a3a"), rim = hex("c9a6ff"), gloss = 0.4, light = Color3.fromRGB(200, 196, 208), rainbow = true },
	[4] = { face = hex("1e0838"), edge = hex("5a22b8"), pip = hex("e2c8ff"), rim = hex("9b4dff"), gloss = 0.7, light = Color3.fromRGB(190, 172, 235),
		neonPip = true, specks = true },
	[5] = { face = hex("4ff0c0"), edge = hex("1fb894"), pip = hex("08302a"), rim = hex("1aa58a"), gloss = 0.5, light = Color3.fromRGB(190, 215, 205), glitch = true },
}
Dice3D.Tier = TIER

local function tierDef(t: number): any
	local d = TIER[t]
	if d then return d end
	-- unknown future tier: colour it from Config.Dice if present
	local ok, Config = pcall(function()
		return require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")) :: any
	end)
	local def = ok and Config and Config.Dice and Config.Dice[t]
	if def and typeof(def.color) == "Color3" then
		local c: Color3 = def.color
		local p: Color3 = if typeof(def.pip) == "Color3" then def.pip else hex("16161d")
		return { face = c, edge = c:Lerp(Color3.new(1, 1, 1), 0.35), pip = p, rim = c:Lerp(Color3.new(0, 0, 0), 0.3), gloss = 0.45,
			light = Color3.fromRGB(235, 233, 228) }
	end
	return TIER[1]
end

------------------------------------------------------------------------ build
local Die = {}
Die.__index = Die

local function newPart(model: Instance, name: string, color: Color3, shape: any?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = color
	if shape then p.Shape = shape end
	p.Parent = model
	return p
end

function Dice3D.new(parent: Instance, tier: number, px: number, seed: number?): any
	local def = tierDef(tier)
	local self = setmetatable({}, Die)
	self.tier = tier
	self.def = def
	self.rng = Random.new(seed or math.random(1, 2 ^ 30))
	self.parts = {} -- { inst, lc = {x,y,z}, size = {x,y,z}, lrot = M3 }
	self.plates = {} -- [value] = face plate part
	self.rims = {} -- [value] = { rim parts }
	self.specks = {}
	self.ghosts = {}
	self.v = 1
	self.M = IDENT
	self.squashed = false
	self.nextTick = 0

	local vpf = Instance.new("ViewportFrame")
	vpf.Name = "Die3D"
	vpf.BackgroundTransparency = 1
	vpf.AnchorPoint = Vector2.new(0.5, 0.5)
	vpf.Position = UDim2.fromScale(0.5, 0.5)
	vpf.Size = UDim2.fromOffset(math.floor(px * Dice3D.VIEW + 0.5), math.floor(px * Dice3D.VIEW + 0.5))
	vpf.ZIndex = 5
	-- studio light: soft key from the upper left / front, cool ambient fill
	vpf.Ambient = Color3.fromRGB(140, 140, 152)
	vpf.LightColor = def.light
	vpf.LightDirection = Vector3.new(0.3, -0.6, -0.74)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 0, (Dice3D.VIEW / Dice3D.FILL / 2) / math.tan(math.rad(15))), Vector3.new(0, 0, 0))
	cam.Parent = vpf
	vpf.CurrentCamera = cam
	local model = Instance.new("Model")
	model.Name = "Die"
	model.Parent = vpf
	self.Frame = vpf
	self.Camera = cam
	self.Model = model

	local function add(inst: Part, lc: { number }, size: { number }, lrot: M3)
		inst.Size = Vector3.new(size[1], size[2], size[3])
		table.insert(self.parts, { inst = inst, lc = lc, size = size, lrot = lrot })
	end

	-- body: core + face plates + edges + corners = exact rounded box of edge 1
	add(newPart(model, "Core", def.edge), { 0, 0, 0 }, { 1 - 2 * R, 1 - 2 * R, 1 - 2 * R }, IDENT)
	for v = 1, 6 do
		local n = FACE_N[v]
		local sz = { 1 - 2 * R, 1 - 2 * R, 1 - 2 * R }
		for k = 1, 3 do
			if n[k] ~= 0 then sz[k] = R end
		end
		local plate = newPart(model, "Face" .. v, def.face)
		plate:SetAttribute("Face", v)
		add(plate, { n[1] * (0.5 - R / 2), n[2] * (0.5 - R / 2), n[3] * (0.5 - R / 2) }, sz, IDENT)
		self.plates[v] = plate
	end
	for axis = 1, 3 do
		for _, s1 in ipairs({ -1, 1 }) do
			for _, s2 in ipairs({ -1, 1 }) do
				local c = { 0, 0, 0 }
				local o1, o2 = axis % 3 + 1, (axis + 1) % 3 + 1
				c[o1] = s1 * IN
				c[o2] = s2 * IN
				add(newPart(model, "Edge", def.edge, Enum.PartType.Cylinder), c, { 1 - 2 * R, 2 * R, 2 * R }, CYL_ROT[axis])
			end
		end
	end
	for _, sx in ipairs({ -1, 1 }) do
		for _, sy in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				add(newPart(model, "Corner", def.edge, Enum.PartType.Ball), { sx * IN, sy * IN, sz * IN }, { 2 * R, 2 * R, 2 * R }, IDENT)
			end
		end
	end

	-- pips: hole rim (bevel) + pip disc, plus the gloss strip and void star specks; laid out in each face's own
	-- (right, up) frame = the frame it has once turned toward the camera, so the pattern reads upright
	for v = 1, 6 do
		local n = FACE_N[v]
		local inv = FACE_ROT[v]
		-- inverse of a rotation = transpose: face-local right / up in die space
		local rx, ry, rz = inv[1], inv[2], inv[3] -- row 1 of FACE_ROT = die-space vector that maps to +X
		local ux, uy, uz = inv[4], inv[5], inv[6] -- row 2 -> +Y
		local axis = if n[1] ~= 0 then 1 elseif n[2] ~= 0 then 2 else 3
		local function onFace(u: number, w: number, out: number): { number }
			return {
				n[1] * (0.5 + out) + rx * u + ux * w,
				n[2] * (0.5 + out) + ry * u + uy * w,
				n[3] * (0.5 + out) + rz * u + uz * w,
			}
		end
		self.rims[v] = {}
		for _, cell in ipairs(PIPS[v]) do
			local col, row = cell % 3, cell // 3
			local u, w = (col - 1) * GRID, (1 - row) * GRID
			local rim = newPart(model, "Rim", def.rim, Enum.PartType.Cylinder)
			if def.neonPip then
				rim.Material = Enum.Material.Neon
				rim.Transparency = 0.35
			end
			add(rim, onFace(u, w, -0.01 + 0.004), { 0.02, RIM_D, RIM_D }, CYL_ROT[axis])
			table.insert(self.rims[v], rim)
			local pip = newPart(model, "Pip", def.pip, Enum.PartType.Cylinder)
			pip:SetAttribute("Face", v)
			if def.neonPip then pip.Material = Enum.Material.Neon end
			add(pip, onFace(u, w, -0.01 + 0.008), { 0.02, PIP_D, PIP_D }, CYL_ROT[axis])
		end
		-- gloss strip on the free top-centre cell (none on the plain white die)
		local gl = if def.gloss < 1 then newPart(model, "Gloss", Color3.new(1, 1, 1)) else nil
		local gsz = { 0.004, 0.004, 0.004 }
		local ru = { math.abs(rx), math.abs(ry), math.abs(rz) }
		local uu = { math.abs(ux), math.abs(uy), math.abs(uz) }
		for k = 1, 3 do
			if ru[k] > 0.5 then gsz[k] = 0.2 elseif uu[k] > 0.5 then gsz[k] = 0.045 end
		end
		if gl then
			gl.Transparency = def.gloss
			add(gl, onFace(0, 0.335, 0.002), gsz, IDENT)
		end
		if def.specks then
			for i, sp in ipairs({ { 0.13, 0.13 }, { -0.13, -0.13 }, { 0.34, -0.13 }, { -0.34, 0.13 } }) do
				if i <= 2 or v % 2 == 0 then
					local s = newPart(model, "Speck", if i % 2 == 0 then hex("ffffff") else hex("d9c2ff"))
					s.Material = Enum.Material.Neon
					add(s, onFace(sp[1], sp[2], 0.002), { 0.035, 0.035, 0.035 }, IDENT)
					table.insert(self.specks, s)
				end
			end
		end
	end

	-- glitch: magenta / cyan ghost copies (RGB split), flickered by Tick
	if def.glitch then
		for i, c in ipairs({ hex("ff3df2"), hex("2ff3ff") }) do
			local g = newPart(model, "Ghost", c)
			g.Size = Vector3.new(0.97, 0.97, 0.97)
			g.Transparency = 1
			self.ghosts[i] = { inst = g, dx = if i == 1 then -0.05 else 0.05, dy = 0, on = false }
		end
	end

	vpf.Parent = parent
	self:Snap(1)
	return self
end

------------------------------------------------------------------------ pose
-- final pose: face v toward the camera, tilted so the top + one side show (3/4 view)
function Die:_bake(v: number)
	self.v = math.clamp(math.floor(tonumber(v) or 1), 1, 6)
	local F = FACE_ROT[self.v]
	self.F = F
	for _, p in ipairs(self.parts) do
		local x, y, z = app(F, p.lc[1], p.lc[2], p.lc[3])
		p.pc = { x, y, z }
		local pr = mul(F, p.lrot)
		p.pr = pr
		-- world-aligned (post face-rotation) extents of this part
		p.ext = {
			math.abs(pr[1]) * p.size[1] + math.abs(pr[2]) * p.size[2] + math.abs(pr[3]) * p.size[3],
			math.abs(pr[4]) * p.size[1] + math.abs(pr[5]) * p.size[2] + math.abs(pr[6]) * p.size[3],
			math.abs(pr[7]) * p.size[1] + math.abs(pr[8]) * p.size[2] + math.abs(pr[9]) * p.size[3],
		}
	end
end

function Die:_tilt()
	local rng = self.rng
	local yaw = math.rad(rng:NextNumber(11, 18)) * (if rng:NextNumber() < 0.5 then -1 else 1)
	local pitch = math.rad(rng:NextNumber(17, 22))
	local roll = math.rad(rng:NextNumber(-6, 6))
	self.tilt = mul(aa(0, 1, 0, yaw), mul(aa(1, 0, 0, pitch), aa(0, 0, 1, roll)))
end

function Die:Roll(v: number, now: number, flight: number, settle: number)
	self:_bake(v)
	self:_tilt()
	local rng = self.rng
	local function axis(): { number }
		local x, y, z = rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-0.6, 0.6)
		if math.abs(x) + math.abs(y) < 0.6 then x = 0.8 end
		return { x, y, z }
	end
	self.ax1, self.ax2 = axis(), axis()
	-- total spin (turns) kept so the first frames stay under ~35 deg per frame at 60 fps (no wagon-wheel strobing)
	self.a1 = rng:NextNumber(0.75, 1.0) * 2 * PI * (if rng:NextNumber() < 0.5 then -1 else 1)
	self.a2 = rng:NextNumber(0.2, 0.35) * 2 * PI * (if rng:NextNumber() < 0.5 then -1 else 1)
	self.t0 = now
	self.T = math.max(0.05, flight + settle)
	self.rolling = true
	self:Update(now, 1)
end

-- 0..1 remaining spin speed (1 = just thrown)
function Die:SpinSpeed(now: number?): number
	if not self.rolling or not self.t0 then return 0 end
	local u = math.clamp(((now or os.clock()) - self.t0) / self.T, 0, 1)
	return (1 - u) ^ 2
end

function Die:Update(now: number, squash: number?)
	local sy = math.clamp(tonumber(squash) or 1, 0.5, 1.5)
	local M = self.tilt or IDENT
	if self.rolling and self.t0 then
		local u = math.clamp((now - self.t0) / self.T, 0, 1)
		-- spin decelerates (cubic / quadratic ease-out) and is exactly zero at u = 1
		local s1 = self.a1 * (1 - u) ^ 3
		local s2 = self.a2 * (1 - u) ^ 2
		if u < 1 then
			local a1, a2 = self.ax1, self.ax2
			M = mul(M, mul(aa(a1[1], a1[2], a1[3], s1), aa(a2[1], a2[2], a2[3], s2)))
		else
			self.rolling = false
		end
	end
	self.M = M
	local sx = 1 + (1 - sy) * 0.6
	local squashing = math.abs(sy - 1) > 1e-3
	local drop = -(1 - sy) * 0.5 -- keep the bottom on the ground while squashed
	for _, p in ipairs(self.parts) do
		local cx, cy, cz = p.pc[1] * sx, p.pc[2] * sy, p.pc[3] * sx
		local wx, wy, wz = app(M, cx, cy, cz)
		p.inst.CFrame = cf(wx, wy + drop, wz, mul(M, p.pr))
		if squashing or self.squashed then
			local pr, e = p.pr, p.ext
			local ex, ey, ez = e[1] * sx, e[2] * sy, e[3] * sx
			if not squashing then ex, ey, ez = e[1], e[2], e[3] end
			-- back to the part's own axes (pr is a signed permutation)
			p.inst.Size = Vector3.new(
				math.abs(pr[1]) * ex + math.abs(pr[4]) * ey + math.abs(pr[7]) * ez,
				math.abs(pr[2]) * ex + math.abs(pr[5]) * ey + math.abs(pr[8]) * ez,
				math.abs(pr[3]) * ex + math.abs(pr[6]) * ey + math.abs(pr[9]) * ez
			)
		end
	end
	self.squashed = squashing
	for _, g in ipairs(self.ghosts) do
		g.inst.CFrame = cf(g.dx, g.dy + drop, -0.02, M)
		g.inst.Transparency = if g.on then 0.6 else 1
	end
end

function Die:Snap(v: number?)
	if v then self:_bake(v) elseif not self.parts[1].pc then self:_bake(self.v) end
	if not self.tilt then self:_tilt() end
	self.rolling = false
	self:Update(os.clock(), 1)
end

-- value of the face pointing most toward the camera (+Z)
function Die:FrontFace(): number
	local best, bestZ = 1, -math.huge
	local M = mul(self.M, self.F or IDENT)
	for v = 1, 6 do
		local n = FACE_N[v]
		local _, _, z = app(M, n[1], n[2], n[3])
		if z > bestZ then
			best, bestZ = v, z
		end
	end
	return best
end

------------------------------------------------------------------------ tier ambience
function Die:Tick(now: number)
	if now < self.nextTick then return end
	local def = self.def
	local rng = self.rng
	if def.rainbow then
		self.nextTick = now + 0.05
		local h0 = (now * 0.35) % 1
		for v = 1, 6 do
			local h = (h0 + v / 6) % 1
			self.plates[v].Color = Color3.fromHSV(h, 0.5, 1)
			local rc = Color3.fromHSV(h, 0.55, 0.78)
			for _, r in ipairs(self.rims[v]) do
				r.Color = rc
			end
		end
	elseif def.specks then
		self.nextTick = now + 0.12
		for _, s in ipairs(self.specks) do
			s.Transparency = if rng:NextNumber() < 0.3 then 0.75 else 0
		end
	elseif def.glitch then
		self.nextTick = now + 0.05 + rng:NextNumber() * 0.08
		local on = rng:NextNumber() < 0.35
		for i, g in ipairs(self.ghosts) do
			g.on = on
			local mag = rng:NextNumber(0.03, 0.065)
			g.dx = (if i == 1 then -mag else mag)
			g.dy = rng:NextNumber(-0.03, 0.03)
			g.inst.CFrame = cf(g.dx, g.dy, -0.02, self.M)
			g.inst.Transparency = if on then 0.6 else 1
		end
		local flip = rng:NextNumber() < 0.08
		for v = 1, 6 do
			self.plates[v].Color = if flip then hex("ff4fd8") else def.face
		end
	else
		self.nextTick = math.huge
	end
end

function Die:Destroy()
	if self.Frame then self.Frame:Destroy() end
	self.parts = {}
end

return Dice3D
