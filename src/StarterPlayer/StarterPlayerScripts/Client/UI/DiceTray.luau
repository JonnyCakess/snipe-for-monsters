-- Snipe for Monsters :: the dice tray (v16). One 3D scene in one ViewportFrame: a studded monster-jaw tray, the thrown
-- dice (UI/Dice3D bodies on the motion of UI/DiceSim) and the brick plate with the luck on it. UI/Dice drives it.
--
--   local tray = DiceTray.new(layer, { W, H, dice = { {t, v}, ... }, total, lucky, side = -1 | 1, tier = FxTier, take? })
--   tray:Think(seconds) -> bool     works out the throw (a few ms in all); true when it is ready
--   tray:Update(now)                poses everything for the clock `now`; call it every frame
--   tray:Finish(now)                skip: dice where they end up, plate down
--   tray.State                      "wait" -> "throw" -> "stamp" (plate in the air) -> "shown"
--   tray:Leave(now)                 the tray drops out of the picture (DiceTray.OUT seconds)
--   tray:Destroy()
--
-- The beats: tray in, dice over the back rim, every contact of the simulation makes its own sound (harder = louder and
-- lower), each die that falls onto its last side knocks its number into the plate, the last one hits hardest: the picture
-- stops for a few frames, the plate is thrown off its rack, turns over and slams down with the final luck.
-- How big that gets depends on the luck only: DiceTray.Step(total) = 0 dry, 1, 2, 3.
local Theme = require(script.Parent:WaitForChild("Theme"))
local Dice3D = require(script.Parent:WaitForChild("Dice3D"))
local DiceSim = require(script.Parent:WaitForChild("DiceSim"))

local DiceTray = {}
DiceTray.IN = 0.1 -- the dice are let go this long after the tray starts to come in
DiceTray.OUT = 0.18

local V3, CN, ANG = Vector3.new, CFrame.new, CFrame.Angles
local part, disc = Dice3D.Part, Dice3D.Disc
local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local FOV = 30
local PITCH = math.rad(56)
local BACK = V3(0, math.sin(PITCH), math.cos(PITCH)) -- from the tray to the camera
local UP = V3(0, math.cos(PITCH), -math.sin(PITCH))
local WALL = DiceSim.WALL

-- luck steps: plate colours, stop at the deciding landing, flight + turns of the plate, how near it comes, hold
local STEP: { [number]: any } = {
	[0] = { plate = hex("f1e6cd"), rim = hex("8f7f62"), ink = hex("20212b"), stop = 0.04, fly = 0.2, turns = 1, near = 0.4, hold = 0.45, kick = 0.07 },
	{ plate = hex("ffc21a"), rim = hex("9a5b00"), ink = hex("2a1600"), stop = 0.05, fly = 0.24, turns = 1, near = 1.6, hold = 0.6, kick = 0.11 },
	{ plate = hex("d92b2f"), rim = hex("5e0c12"), ink = hex("fff3dc"), stop = 0.066, fly = 0.28, turns = 1, near = 2.6, hold = 0.85, kick = 0.17 },
	{ plate = hex("17131f"), rim = hex("ffc21a"), ink = hex("ffce2e"), stop = 0.1, fly = 0.36, turns = 2, near = 3.6, hold = 1.1, kick = 0.26 },
}
DiceTray.Steps = STEP
function DiceTray.Step(total: number): number
	return if total >= 10000 then 3 elseif total >= 1000 then 2 elseif total >= 50 then 1 else 0
end

local function commas(n: number): string
	local s = string.format("%.0f", n)
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return out
end

local Tray = {}
Tray.__index = Tray

----------------------------------------------------------------------------
-- building
----------------------------------------------------------------------------
local INK, INK_HI, FLOOR, FLOOR_HI, BONE = hex("2b2c3b"), hex("3a3c50"), hex("a3282d"), hex("b8343a"), hex("f1e4c6")

local function stud(m: Instance, x: number, y: number, z: number, d: number, h: number, color: Color3)
	part(m, "Stud", V3(h, d, d), CN(x, y + h / 2, z) * ANG(0, 0, math.pi / 2), color, Enum.PartType.Cylinder)
end

function Tray:_buildTray()
	local A, B = self.A, self.B
	local m = Instance.new("Model")
	m.Name = "Tray"
	-- floor: y = 0 is the top of its studs
	part(m, "Floor", V3(2 * A, 0.3, 2 * B), CN(0, -0.24, 0), FLOOR)
	local pitch = if self.lite then 1 else 0.65
	local nx, nz = math.floor(2 * A / pitch), math.floor(2 * B / pitch)
	for i = 1, nx do
		for k = 1, nz do
			stud(m, (i - (nx + 1) / 2) * 2 * A / nx, -0.09, (k - (nz + 1) / 2) * 2 * B / nz, pitch * 0.6, 0.09, FLOOR_HI)
		end
	end
	-- rim: single bricks, no two neighbours the same shade, studs on top
	local th = 0.5
	for _, s in ipairs({ -1, 1 }) do -- dark core behind the joints
		part(m, "Core", V3(2 * A + 0.9, 0.7, 0.3), CN(0, -0.05, s * (B + 0.25)), INK)
	end
	local function row(x0: number, x1: number, z: number, h: number, count: number)
		local w = (x1 - x0) / count
		for i = 1, count do
			local x = x0 + (i - 0.5) * w
			part(m, "Rim", V3(w - 0.03, h + 0.4, th), CN(x, (h - 0.4) / 2, z), if i % 2 == 0 then INK else INK_HI)
			for _, s in ipairs({ -0.25, 0.25 }) do stud(m, x + s * w, h, z, 0.3, 0.09, INK_HI) end
		end
	end
	row(-A - th, A + th, -B - th / 2, WALL, math.floor(A * 1.3 + 0.5))
	row(-A - th, A + th, B + th / 2, WALL * 0.7, math.floor(A * 1.3 + 0.5))
	for _, s in ipairs({ -1, 1 }) do
		for k = 1, 2 do
			part(m, "Rim", V3(th, WALL + 0.4, B - 0.03), CN(s * (A + th / 2), (WALL - 0.4) / 2, (k - 1.5) * B), if k == 1 then INK_HI else INK)
			stud(m, s * (A + th / 2), WALL, (k - 1.5) * B, 0.3, 0.09, INK_HI)
		end
	end
	-- lower jaw: teeth of different size along the back, two tusks in front, two slit eyes on the back corners
	local teeth = math.floor(A * 1.7 + 0.5)
	local tw = (2 * A - 0.7) / teeth
	for i = 1, teeth do
		local x = (i - (teeth + 1) / 2) * tw
		local h = 0.36 + 0.26 * ((i * 0.618) % 1)
		for _, s in ipairs({ -1, 1 }) do
			part(m, "Tooth", V3(0.3, h, tw * 0.36), CN(x + s * tw * 0.18, WALL + h / 2, -B - 0.26) * ANG(0, -s * math.pi / 2, 0), BONE, "Wedge")
		end
	end
	for _, s in ipairs({ -1, 1 }) do
		local base = CN(s * (A + 0.28), 0, B + 0.28)
		part(m, "Tusk", V3(0.34, 0.4, 0.34), base * CN(0, WALL * 0.7 + 0.2, 0), BONE)
		part(m, "Tusk", V3(0.22, 0.3, 0.22), base * CN(-s * 0.05, WALL * 0.7 + 0.5, -0.02) * ANG(0, 0, s * 0.18), BONE)
	end
	self.pupils = {}
	for _, s in ipairs({ -1, 1 }) do
		-- the eyes look at the camera
		local f = CFrame.fromMatrix(V3(s * (A + 0.2), WALL + 0.38, -B - 0.2), V3(1, 0, 0), UP, BACK)
		part(m, "Socket", V3(1.0, 0.9, 0.5), f * CN(0, 0, -0.1), INK)
		part(m, "Eye", V3(0.72, 0.5, 0.1), f * CN(0, -0.06, 0.18), hex("ffd21f"))
		local p = part(m, "Pupil", V3(0.13, 0.46, 0.06), f * CN(0, -0.06, 0.23), hex("14061f"))
		part(m, "Brow", V3(0.98, 0.24, 0.24), f * CN(0, 0.26, 0.24) * ANG(0, 0, s * 0.32), INK_HI)
		table.insert(self.pupils, { p = p, f = f })
	end
	m.Parent = self.world
end

-- brick plate, front = +Z of its frame
local function buildPlate(parent: Instance, name: string, w: number, h: number, face: Color3, rim: Color3, studs: boolean): Model
	local m = Instance.new("Model")
	m.Name = name
	part(m, "Back", V3(w, h, 0.2), CN(0, 0, -0.12), rim)
	part(m, "Plate", V3(w - 0.14, h - 0.14, 0.14), CN(0, 0, 0), face)
	if studs then
		for _, x in ipairs({ -1, 1 }) do
			for _, y in ipairs({ -1, 1 }) do
				disc(m, "BStud", 0.34, CN(0, 0, -0.2) * ANG(0, math.pi, 0), x * w * 0.27, y * h * 0.22, 0, 0.1, rim)
				disc(m, "PStud", 0.2, CN(0, 0, 0), x * (w / 2 - 0.22), y * (h / 2 - 0.22), 0.05, 0.13, face:Lerp(rim, 0.25))
			end
		end
	end
	m.WorldPivot = CN()
	m.Parent = parent
	return m
end

function Tray:_label(name: string, color: Color3): TextLabel
	return Theme.Text({ Name = name, Text = "", Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5), Max = 200, Stroke = 0,
		Color = color, ZIndex = 8, Parent = self.layer })
end

function DiceTray.new(layer: Instance, o: any): any
	local n = #o.dice
	local self: any = setmetatable({}, Tray)
	self.layer, self.W, self.H, self.n = layer, o.W, o.H, n
	self.side = if (o.side or -1) < 0 then -1 else 1
	self.fx = o.tier or "FULL"
	self.lite = self.fx ~= "FULL"
	self.total = o.total
	self.step = DiceTray.Step(o.total)
	self.A, self.B = DiceSim.Tray(n)
	self.State = "wait"
	-- throw order: the best die of the set (first in the server's list) comes last
	self.dice = {}
	for i = 1, n do
		local d = o.dice[n + 1 - i]
		self.dice[i] = { t = d.t, v = d.v }
	end
	self.take = o.take or math.random(1, 1000)
	self.tries = 0

	-- camera: fitted to the width and height there is
	local A, B = self.A, self.B
	local S = math.min(o.W * 0.96 / (2 * A + 2), o.H * 0.6 / (2 * B * math.sin(PITCH) + 1.5))
	self.S = S
	self.sy = o.H * 0.475
	local w = math.min(o.W, math.floor(S * (2 * A + 7)))
	self.vw = w
	self.dist = (o.H / 2) / math.tan(math.rad(FOV / 2)) / S
	local vpf = Instance.new("ViewportFrame")
	vpf.Name = "DiceScene"
	vpf.BackgroundTransparency = 1
	vpf.AnchorPoint = Vector2.new(0.5, 0)
	vpf.Position = UDim2.fromScale(0.5, 0)
	vpf.Size = UDim2.fromOffset(w, o.H)
	vpf.ZIndex = 4
	vpf.Ambient = Color3.fromRGB(128, 126, 142)
	vpf.LightColor = Color3.fromRGB(142, 138, 126)
	vpf.LightDirection = V3(0.45, -1, -0.5)
	local cam = Instance.new("Camera")
	cam.FieldOfView = FOV
	cam.Parent = vpf
	vpf.CurrentCamera = cam
	self.vpf, self.cam = vpf, cam
	self.world = Instance.new("Model")
	self.world.Name = "World"
	self.world.Parent = vpf
	self:_buildTray()

	-- the plate on its rack in front of the tray; tabs for what multiplies on top of the dice
	local final = "x" .. commas(o.total) .. " LUCK"
	self.pw = math.clamp(0.33 * #final + 0.7, 2.9, 2 * A + 1)
	self.ph = 1.05
	self.p0 = V3(0, 0.42, B + 0.74)
	self.final = final
	local st = STEP[0]
	self.plate = buildPlate(self.world, "LuckPlate", self.pw, self.ph, st.plate, st.rim, true)
	self.text = self:_label("Luck", st.ink)
	self.tabs = {}
	local product = 1
	for _, d in ipairs(o.dice) do product *= d.v end
	self.product = product
	local rest = o.total / product
	if o.lucky and rest >= 3 then
		table.insert(self.tabs, { s = "LUCKY x3", x = -1, c = hex("2fae46"), r = hex("0f5a24"), ink = Color3.new(1, 1, 1), w = 1.75 })
		rest /= 3
	end
	if rest >= 2 and rest % 1 == 0 then
		table.insert(self.tabs, { s = "x" .. commas(rest), x = 1, c = hex("2b86e8"), r = hex("10407f"), ink = Color3.new(1, 1, 1), w = 0.95 })
	end
	for _, tb in ipairs(self.tabs) do
		tb.m = buildPlate(self.world, "Tab", tb.w, 0.56, tb.c, tb.r, false)
		tb.label = self:_label("Tab", tb.ink)
		tb.label.Text = tb.s
	end
	-- both places of the plate, lifted until it clears the skip bar (its tabs hang below it)
	local floorY = o.H - math.clamp(o.H * 0.12, 48, 90) - 7
	local half = self.ph / 2 + (if #self.tabs > 0 then 0.48 else 0.04)
	self:_camera(0, 0)
	local function clear(p: Vector3): Vector3
		local _, y, f = self:Project(p)
		return p + UP * math.max(0, half + 0.1 - (floorY - y) / f)
	end
	self.p0 = clear(self.p0)
	self.p1 = clear(self.p0 + BACK * STEP[self.step].near + UP * 0.12)
	self.running = 1
	self:_setPlate("LUCK", 0)
	self.kicks = {}
	self.bits = {}
	self.nextEv = 1
	self.t0 = nil
	vpf.Parent = layer
	return self
end

function Tray:_setPlate(s: string, step: number, face: Color3?)
	self.text.Text = s
	local st = STEP[step]
	-- print that reads on the coloured plate of a Rainbow die: white on the dark colours
	local dark = face ~= nil and face.R * 0.3 + face.G * 0.59 + face.B * 0.11 < 0.62
	self.text.TextColor3 = if dark then Color3.new(1, 1, 1) else st.ink
	for _, p in ipairs(self.plate:GetChildren()) do
		local q: any = p
		if p.Name == "Plate" then
			q.Color = face or st.plate
		elseif p.Name == "Back" or p.Name == "BStud" then
			q.Color = st.rim
		else
			q.Color = (face or st.plate):Lerp(st.rim, 0.25)
		end
	end
end

----------------------------------------------------------------------------
-- the throw
----------------------------------------------------------------------------
function Tray:Think(budget: number?): boolean
	if self.sim and self.sim.ok and self.ready then return true end
	local takes = DiceSim.TAKES[self.n] or {}
	if not self.sim or (self.sim.done and not self.sim.ok) then
		if self.tries >= 40 then error("no usable throw") end
		local k = self.take + self.tries
		self.tries += 1
		self.sim = DiceSim.new(self.n, if self.tries <= #takes then takes[(k - 1) % #takes + 1] else k + 1000)
	end
	if not self.sim:Run(budget) or not self.sim.ok then return false end
	local sim = self.sim
	if self.side > 0 then sim:Mirror() end
	for i, d in ipairs(self.dice) do
		local s = sim.dice[i]
		-- the server's number goes on top; the Void eye (1) looks at the player when it is not underneath
		d.skin = sim:Skin(i, Dice3D.FACE_N[d.v], if d.t == 4 then Dice3D.FACE_N[1] else nil, self.take + i)
		d.body = Dice3D.new(self.world, d.t, { lite = self.lite, seed = self.take + i })
		d.shadow = part(self.world, "Shadow", V3(1, 0.012, 1), CN(0, -20, 0), hex("1a0508"))
		d.shadow.Transparency = 1
		d.t0, d.decide, d.rest = s.t0, s.decide, s.rest
		d.told = false
	end
	self.decide = self.dice[self.n].decide
	self.ready = true
	return true
end

function Tray:_poseDie(i: number, t: number)
	local d = self.dice[i]
	if t < d.t0 - 0.12 then
		d.body:Pose(CN(0, -30, 0), 0)
		return
	end
	local x, y, z, r = self.sim:Pose(i, t)
	local q = d.skin
	local m = {}
	for a = 0, 2 do
		for b = 1, 3 do m[a * 3 + b] = r[a * 3 + 1] * q[b] + r[a * 3 + 2] * q[b + 3] + r[a * 3 + 3] * q[b + 6] end
	end
	d.x, d.y, d.z = x, y, z
	local slip = 0
	if d.t == 5 and t < d.decide then
		-- the slabs jump out of line in steps while it flies and click back on every landing
		local k = math.floor(t * 17) * 0.618034 % 1
		slip = math.min(0.45 + 0.55 * k, (y - 0.5 * (math.abs(r[4]) + math.abs(r[5]) + math.abs(r[6]))) / 0.32) -- never into the floor
	end
	d.body:Pose(CFrame.fromMatrix(V3(x, y, z), V3(m[1], m[4], m[7]), V3(m[2], m[5], m[8]), V3(m[3], m[6], m[9])), slip)
	-- shadow: the outline of the die on the studs, wider and paler with the height
	local ax, ay = 1, 2
	for k = 1, 3 do
		if math.abs(r[3 + k]) < ay then ax, ay = k, math.abs(r[3 + k]) end
	end
	local dx, dz = r[ax], r[6 + ax]
	local l = math.sqrt(dx * dx + dz * dz)
	dx, dz = dx / l, dz / l
	local e1, e2 = 0, 0
	for k = 1, 3 do
		e1 += math.abs(r[k] * dx + r[6 + k] * dz)
		e2 += math.abs(r[k] * dz - r[6 + k] * dx)
	end
	local h = math.max(0, y - 0.5)
	local inTray = math.abs(x) < self.A and math.abs(z) < self.B
	d.shadow.Transparency = if inTray then math.clamp(0.5 + h * 0.22, 0, 1) else 1
	if inTray then
		local grow = 1.04 + h * 0.12
		d.shadow.Size = V3(math.min(e1 * grow, 2), 0.012, math.min(e2 * grow, 2))
		local sx, sz = x + 0.07 + h * 0.18, z - 0.05 - h * 0.12
		d.shadow.CFrame = CFrame.fromMatrix(V3(sx, 0.012, sz), V3(dx, 0, dz), V3(0, 1, 0), V3(-dz, 0, dx))
	end
end

function Tray:Kick(now: number, amp: number, x: number?)
	if self.fx == "OFF" then return end
	table.insert(self.kicks, { t = now, a = amp, x = x or 0 })
end

local function vol(j: number): number
	return math.clamp((j / 11) ^ 0.8, 0.12, 1.25)
end

-- one contact of the simulation: harder = louder and lower, dice against dice click higher, the rim knocks
function Tray:_contact(e: any, now: number)
	local d = self.dice[e.i]
	local heavy = d.t == 2
	local p = (1.32 - math.min(e.j, 14) * 0.03) * (0.96 + 0.08 * ((e.t * 91.7) % 1)) * (if heavy then 0.72 else 1)
	local v = vol(e.j) * (if heavy then 1.25 else 1)
	if e.kind == 3 then
		Theme.Sound("dice_roll", p * 1.05, v * 1.5)
	elseif e.j > 5 then
		Theme.Sound("dice_land", p * (if e.kind == 2 then 0.85 else 1), v)
	else
		Theme.Sound("dice_bounce", p, v * 1.5)
	end
	if e.j > 9 and e.kind == 1 then
		-- crumbs off the studs where it hit
		for k = 1, 3 do
			local a = (e.t * 37.3 + k * 0.38) % 1 * 2 * math.pi
			self:_bit(now, V3(0.16, 0.12, 0.16), if k == 2 then self.dice[e.i].body.def.edge else FLOOR_HI, e.x + math.cos(a) * 0.55, 0.1, e.z + math.sin(a) * 0.55,
				math.cos(a) * 4, 2.6 + 1.3 * k, math.sin(a) * 3, V3(11, 7 * k, 5))
		end
	end
	if e.j > 6 and e.kind ~= 3 then self:Kick(now, math.min(e.j, 16) * 0.0022 * (if heavy then 2 else 1), e.x) end
end

-- a die has fallen onto its last side
function Tray:_decided(i: number, now: number)
	local d = self.dice[i]
	d.told = true
	self.running *= d.v
	local last = i == self.n
	Theme.Sound("dice_land", (if d.t == 2 then 0.7 else 0.95) + i * 0.03, if last then 1.2 else 0.8)
	if d.t == 2 then
		Theme.Sound("dice_gold")
	elseif d.t == 3 then
		Theme.Sound("dice_rainbow")
	elseif d.t == 4 then
		Theme.Sound("dice_void")
	elseif d.t == 5 then
		Theme.Sound("dice_glitch")
	end
	if last then
		self.stopAt = now
		self:Kick(now, 0.05 + 0.03 * self.step, d.x)
	else
		-- its number is knocked into the plate
		self:_setPlate("x" .. commas(self.running), 0)
		self.jolt = now
		Theme.Sound("luck_tick", 0.8 + 0.09 * i, 1.2)
	end
end

function Tray:_finalPlate()
	local d = self.dice[self.n]
	-- a Rainbow die leaves the colour of its landed face on the small plates
	self:_setPlate(self.final, self.step, if d.t == 3 and self.step < 2 then Dice3D.FaceColor(3, d.v) else nil)
end

function Tray:_bit(now: number, size: Vector3, c: Color3, x: number, y: number, z: number, vx: number, vy: number, vz: number, w: Vector3)
	if self.fx ~= "FULL" or #self.bits > 28 then return end
	table.insert(self.bits, { p = part(self.world, "Bit", size, CN(0, -30, 0), c), t = now, x = x, y = y, z = z, vx = vx, vy = vy, vz = vz, w = w })
end

function Tray:_slam(now: number, quiet: boolean?)
	local st = STEP[self.step]
	self:_finalPlate()
	self.State = "shown"
	self.shownAt = now
	self:Kick(now, st.kick, 0)
	Theme.Sound("dice_land", 0.8 - self.step * 0.1, 1 + self.step * 0.12)
	if self.step >= 1 then Theme.Sound("luck_result", 1, 0.7 + self.step * 0.2) end
	if self.step >= 2 and not quiet then
		-- the hit knocks loose bricks out of the rim
		local count = if self.step == 3 then 14 else 8
		for k = 1, count do
			local s = if k % 2 == 0 then 1 else -1
			local u = (k * 0.618034) % 1
			local c = ({ INK_HI, FLOOR_HI, st.plate, BONE })[k % 4 + 1]
			self:_bit(now, V3(0.24 + 0.2 * u, 0.24, 0.3), c, s * (self.pw / 2 - 0.4 * u), 0.5, self.B + 0.9, s * (2 + 3.6 * u), 9 + 7 * ((k * 0.37) % 1), -3 + 5 * u, V3(9 * s, 5 + 6 * u, 11 * u))
		end
	end
end

----------------------------------------------------------------------------
-- per frame
----------------------------------------------------------------------------
-- scene point -> layer pixels, pixels per unit there
function Tray:Project(p: Vector3): (number, number, number)
	local c = self.cam.CFrame
	local r = p - c.Position
	local z = -(r:Dot(BACK))
	local f = (self.H / 2) / math.tan(math.rad(FOV / 2)) / z
	return self.W / 2 + r.X * f, self.H / 2 - r:Dot(UP) * f, f
end

function Tray:_camera(up: number, roll: number)
	local at = V3(0, 0.2, 0.15) + UP * ((self.sy - self.H / 2) / self.S + up)
	self.cam.CFrame = CFrame.fromMatrix(at + BACK * self.dist, V3(1, 0, 0), UP, BACK) * ANG(0, 0, roll)
end

function Tray:_plateAt(now: number): (Vector3, number, number)
	local st = STEP[self.step]
	local p, turn, roll = self.p0, 0, 0
	local target = self.p1
	if self.State == "stamp" then
		local u = math.clamp((now - self.stampAt) / st.fly, 0, 1)
		p = self.p0:Lerp(target, u) + UP * (5.2 * u * (1 - u)) + BACK * (3 * u * (1 - u))
		turn = u * st.turns
		roll = -0.05 * u
	elseif self.State == "shown" then
		-- down: rocks out on its lower edge
		local q = now - self.shownAt
		p = target - UP * (0.16 * math.exp(-q * 16) * math.cos(q * 42))
		roll = -0.05 - 0.05 * math.exp(-q * 11) * math.cos(q * 34)
	elseif self.jolt then
		local q = now - self.jolt
		p -= UP * (0.17 * math.exp(-q * 20) * math.cos(q * 46))
	end
	return p, turn, roll
end

function Tray:_drawPlate(now: number)
	local p, turn, roll = self:_plateAt(now)
	local a = turn * 2 * math.pi
	local f = CFrame.fromMatrix(p, V3(1, 0, 0), UP, BACK) * ANG(0, 0, roll) * ANG(a, 0, 0)
	self.plate:PivotTo(f)
	-- the print is a flat label on the brick: it narrows with the turn and is gone when the back shows
	local k = math.cos(a)
	local function print2D(l: TextLabel, m: Vector3, w: number, h: number)
		local x, y, s = self:Project(m)
		l.Visible = k > 0.12
		l.Position = UDim2.fromOffset(x, y)
		l.Size = UDim2.fromOffset(w * s, h * s * math.max(k, 0.1))
		l.Rotation = -math.deg(roll)
	end
	print2D(self.text, f * V3(0, 0, 0.07), self.pw - 0.75, self.ph * 0.74)
	for _, tb in ipairs(self.tabs) do
		local tf = f * CN(tb.x * (self.pw / 2 - tb.w / 2 + 0.12), -(self.ph / 2 + 0.17), 0.12)
		tb.m:PivotTo(tf)
		print2D(tb.label, tf * V3(0, 0, 0.08), tb.w - 0.26, 0.4)
	end
end

function Tray:Update(now: number)
	if self.dead then return end
	if not self.t0 then self.t0 = now end
	if self.State == "wait" then
		for _, e in ipairs(self.pupils) do e.p.CFrame = e.f * CN(self.side * 0.22, -0.01, 0.23) end -- here they come
		self.throwAt = math.max(self.throwAt or self.t0 + DiceTray.IN, if self.ready then 0 else now)
		if self.ready and now >= self.throwAt then
			self.State = "throw"
			Theme.Sound("dice_toss", 0.9, 1.2)
		end
	end
	-- clock of the throw (starts below 0: the first die is on its way in); it stands still for a moment when the last die
	-- falls onto its side
	local t = if self.throwAt then now - self.throwAt else -1
	if self.State == "throw" then
		t = now - self.throwAt
		if self.stopAt then
			t = self.decide
			if now - self.stopAt >= STEP[self.step].stop then
				self.State = "stamp"
				self.stampAt = now
				Theme.Sound("dice_toss", 1.25, 1)
			end
		elseif t >= self.decide then
			t = self.decide
		end
	elseif self.State == "stamp" then
		t = self.decide + now - self.stampAt
		local u = (now - self.stampAt) / STEP[self.step].fly
		if u * STEP[self.step].turns >= STEP[self.step].turns - 0.5 and not self.turned then -- its back is up: the other number comes round
			self.turned = true
			self:_finalPlate()
		end
		if u >= 1 then self:_slam(now) end
	elseif self.State == "shown" then
		t = if self.stampAt then self.decide + now - self.stampAt else 1e6
	end
	if self.ready and t > -0.12 then
		local ev = self.sim.events
		while ev[self.nextEv] and ev[self.nextEv].t <= t do
			if not self.muted then self:_contact(ev[self.nextEv], now) end
			self.nextEv += 1
		end
		for i, d in ipairs(self.dice) do
			if not d.atRest then
				self:_poseDie(i, t)
				d.atRest = t > d.rest + 0.12
			end
			if not d.told and t >= d.decide then self:_decided(i, now) end
		end
		-- the tray watches the last die
		local l = self.dice[self.n]
		if l.x and not self.lite then
			for _, e in ipairs(self.pupils) do
				local gx = math.clamp((l.x - e.f.Position.X) * 0.09, -0.24, 0.24)
				local gy = math.clamp((l.y - 1.2 - l.z * 0.5) * 0.06, -0.06, 0.05)
				e.p.CFrame = e.f * CN(gx, -0.06 + gy, 0.23)
			end
		end
	end
	for i = #self.bits, 1, -1 do
		local b = self.bits[i]
		local q = now - b.t
		if q > 0.9 or b.y + b.vy * q - 17 * q * q < (if math.abs(b.x) < self.A and math.abs(b.z) < self.B then 0 else -9) then
			b.p:Destroy()
			table.remove(self.bits, i)
		else
			b.p.CFrame = CN(b.x + b.vx * q, b.y + b.vy * q - 17 * q * q, b.z + b.vz * q) * ANG(b.w.X * q, b.w.Y * q, b.w.Z * q)
		end
	end
	-- camera: tray in / out as one heavy drop, then the kicks
	local drop = 0
	local a = (now - self.t0) / 0.13
	if a < 1 then
		drop = (1 - a) * (1 - a) * (self.H - self.sy) * 1.7 / self.S
	elseif not self.landed then
		self.landed = true
		self:Kick(now, 0.05)
		Theme.Sound("dice_land", 0.7, 0.5)
	end
	if self.leaveAt then
		local u = math.clamp((now - self.leaveAt) / DiceTray.OUT, 0, 1)
		drop = u * u * (self.H - self.sy + self.S * 3.5) * 1.35 / self.S
	end
	local ky, kr = 0, 0
	for i = #self.kicks, 1, -1 do
		local k = self.kicks[i]
		local q = now - k.t
		if q > 0.4 then
			table.remove(self.kicks, i)
		else
			local s = k.a * math.exp(-q * 13) * math.cos(q * 55)
			ky += s
			kr += s * k.x * 0.03
		end
	end
	self:_camera(drop + ky, kr)
	self:_drawPlate(now)
end

function Tray:Finish(now: number)
	if self.State == "shown" or not self.ready then return end
	self.muted = true
	self.stampAt = nil
	for _, d in ipairs(self.dice) do d.told = true end
	self:_slam(now, true)
	self:Update(now)
end

function Tray:HoldTime(): number
	return STEP[self.step].hold
end

function Tray:Leave(now: number)
	self.leaveAt = now
end

function Tray:Destroy()
	self.dead = true
	self.vpf:Destroy()
	self.text:Destroy()
	for _, tb in ipairs(self.tabs) do tb.label:Destroy() end
end

return DiceTray
