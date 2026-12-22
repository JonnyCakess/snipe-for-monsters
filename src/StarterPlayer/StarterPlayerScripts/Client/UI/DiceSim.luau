-- Snipe for Monsters :: the physics of the dice throw (v16). A tiny rigid body solver for cubes in a tray, nothing else.
--
-- The whole throw is worked out BEFORE the first frame is shown: DiceSim.new(n, take) + sim:Run(seconds) (call it again
-- until it returns true). The client then knows which side of every cube ends up on top, and UI/Dice3D turns the die's
-- SKIN on its body (sim:Skin) so that this side carries the server's number. So the motion is real from first to last
-- frame and nothing is ever swapped, steered or snapped.
--
-- Deterministic: only + - * / and sqrt (exact on every device), own random numbers, fixed step. That is why the takes
-- in TAKES can be picked by hand (research/renderer/dice/takes.luau): each one is a throw that looks good, ends in
-- time, has its last die come to rest last, and leaves every die flat and readable. A take that does not check out on
-- a device is skipped for the next one.
--
-- Units: die edge = 1, y up, y = 0 is what the dice stand on, +z is toward the camera; dice come in over the back wall.
local DiceSim = {}

local HZ = 120
local DT = 1 / HZ
local REC = 1 -- record every REC-th step
local G = 78 -- edges / s^2: heavy, but slow enough to read
local H = 0.5
local MU, MU_DIE = 0.32, 0.2
local E_FLOOR, E_WALL, E_DIE = 0.44, 0.36, 0.35
local V_REST = 2.2 -- below this impact speed nothing bounces
local INV_I = 6 -- inverse inertia of a unit cube with mass 1
local ITER = 6
local FAN = 160 -- how fast the fly-in paths of neighbouring dice part, edges / s^2
DiceSim.G = G
DiceSim.DT = DT * REC

-- inner half width / depth of the tray per dice count, height of its rim
DiceSim.WALL = 0.62
function DiceSim.Tray(n: number): (number, number)
	if n <= 1 then return 1.95, 1.5 end
	if n <= 3 then return 2.55, 1.75 end
	if n <= 5 then return 3.15, 1.95 end
	return 4.1, 2.25
end

-- hand-picked throws per dice count
local TAKES: { [number]: { number } } = {
	[1] = { 6648, 4719, 7947, 6470, 4972, 4548, 2905, 1065 },
	[2] = { 8274, 2432, 9020, 2084, 7842, 6829, 7400, 4211 },
	[3] = { 3447, 8851, 10569, 9879, 4559, 6401, 2983, 588 },
	[4] = { 1766, 9504, 7855, 12120, 13032, 1675, 15179, 979 },
	[5] = { 3299, 21288, 5400, 5457, 6239, 21295, 5330, 2748 },
	[6] = { 1307, 6274, 27825, 24938, 17197, 17792, 25216 },
	[7] = { 1008, 23792, 2356, 12647, 25722 },
	[8] = { 110697, 84490, 95608, 48624, 136679, 93781 },
}
DiceSim.TAKES = TAKES

local sqrt, abs, max, min = math.sqrt, math.abs, math.max, math.min

local SX = { -1, 1, -1, 1, -1, 1, -1, 1 }
local SY = { -1, -1, 1, 1, -1, -1, 1, 1 }
local SZ = { -1, -1, -1, -1, 1, 1, 1, 1 }

local Sim = {}
Sim.__index = Sim

function DiceSim.new(n: number, take: number): any
	local A, B = DiceSim.Tray(n)
	local seed = (take * 48271 + n * 7919) % 2147483647
	local function rnd(lo: number, hi: number): number
		seed = (seed * 16807) % 2147483647
		return lo + (hi - lo) * (seed / 2147483647)
	end
	for _ = 1, 4 do rnd(0, 1) end
	local self = setmetatable({ n = n, A = A, B = B, t = 0, step = 0, dice = {}, events = {}, axis = {}, done = false, ok = false }, Sim)
	local at = 0
	for i = 1, n do
		local last = i == n
		-- thrown over the back wall in one handful from the same side, the last die after a beat and higher
		local x0, y0, z0 = -A * 0.8 - 0.9 + rnd(-0.5, 0.5), rnd(2.6, 3.4), -B - rnd(2.6, 3.4)
		local fl = rnd(0.24, 0.29)
		if last then
			y0 += 0.6
			fl = rnd(0.31, 0.38)
		end
		local x1 = if n == 1 then rnd(-0.6, 0.6) else (-0.62 + 1.24 * ((i * 0.618034 + rnd(-0.12, 0.12)) % 1)) * A
		local z1, y1 = rnd(-0.6, 0.15) * B, 0.8
		-- random turn from a random unit quaternion
		local a, b, c, d = rnd(-1, 1), rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)
		local l = sqrt(a * a + b * b + c * c + d * d) + 1e-9
		a, b, c, d = a / l, b / l, c / l, d / l
		local vx, vz = (x1 - x0) / fl, (z1 - z0) / fl
		-- the spin follows the travel (rolls forward) with some wobble
		local k = rnd(0.55, 1.0) * (if last then 1.15 else 1)
		table.insert(self.dice, {
			i = i, t0 = at, on = false, inside = false,
			px = x0, py = y0, pz = z0,
			vx = vx, vy = (y1 - y0) / fl + 0.5 * G * fl, vz = vz,
			wx = vz * k + rnd(-3, 3), wy = rnd(-5, 5), wz = -vx * k + rnd(-3, 3),
			r = {
				1 - 2 * (c * c + d * d), 2 * (b * c - a * d), 2 * (b * d + a * c),
				2 * (b * c + a * d), 1 - 2 * (b * b + d * d), 2 * (c * d - a * b),
				2 * (b * d - a * c), 2 * (c * d + a * b), 1 - 2 * (b * b + c * c),
			},
			v0 = { vx, (y1 - y0) / fl + 0.5 * G * fl, vz }, w0 = nil,
			rec = {}, still = 0, asleep = false, hitT = { -1, -1, -1 }, jn = { 0, 0, 0 },
		})
		local d0 = self.dice[i]
		d0.w0 = { d0.wx, d0.wy, d0.wz }
		at += if i == n - 1 then rnd(0.2, 0.26) else rnd(0.05, 0.1)
	end
	self.tMax = at + 2.2
	return self
end

-- contacts: { a?, b, n(3), ra(3), rb(3), sep, e, mu, kind }, normal points from a (or the tray) to b
local function relVel(c: any): (number, number, number)
	local b = c.b
	local x = b.vx + b.wy * c.bz - b.wz * c.by
	local y = b.vy + b.wz * c.bx - b.wx * c.bz
	local z = b.vz + b.wx * c.by - b.wy * c.bx
	local a = c.a
	if a then
		x -= a.vx + a.wy * c.az - a.wz * c.ay
		y -= a.vy + a.wz * c.ax - a.wx * c.az
		z -= a.vz + a.wx * c.ay - a.wy * c.ax
	end
	return x, y, z
end

local function push(d: any, rx: number, ry: number, rz: number, x: number, y: number, z: number, s: number)
	d.vx += x * s
	d.vy += y * s
	d.vz += z * s
	local k = INV_I * s
	d.wx += (ry * z - rz * y) * k
	d.wy += (rz * x - rx * z) * k
	d.wz += (rx * y - ry * x) * k
end

local function impulse(c: any, x: number, y: number, z: number)
	push(c.b, c.bx, c.by, c.bz, x, y, z, 1)
	if c.a then push(c.a, c.ax, c.ay, c.az, x, y, z, -1) end
end

-- 1 / effective mass along a unit direction
local function effMass(c: any, x: number, y: number, z: number): number
	local cx, cy, cz = c.by * z - c.bz * y, c.bz * x - c.bx * z, c.bx * y - c.by * x
	local k = 1 + INV_I * (cx * cx + cy * cy + cz * cz)
	if c.a then
		cx, cy, cz = c.ay * z - c.az * y, c.az * x - c.ax * z, c.ax * y - c.ay * x
		k += 1 + INV_I * (cx * cx + cy * cy + cz * cz)
	end
	return 1 / k
end

local function addContact(list: { any }, a: any, b: any, nx: number, ny: number, nz: number, x: number, y: number, z: number, sep: number, e: number, mu: number, kind: number)
	local c: any = { a = a, b = b, nx = nx, ny = ny, nz = nz, bx = x - b.px, by = y - b.py, bz = z - b.pz, mu = mu, kind = kind, jn = 0, j1 = 0, j2 = 0 }
	if a then
		c.ax, c.ay, c.az = x - a.px, y - a.py, z - a.pz
	end
	local vx, vy, vz = relVel(c)
	local vn = vx * nx + vy * ny + vz * nz
	if sep > 0 and sep + vn * DT > 0 then return end -- does not touch during this step
	if b.asleep then b.asleep, b.still = false, 0 end
	if a and a.asleep then a.asleep, a.still = false, 0 end
	c.target = if vn < -V_REST then -e * vn else (if sep > 0 then -sep / DT else 0)
	-- two tangents
	local tx, ty, tz
	if abs(nx) < 0.7 then
		tx, ty, tz = 0, nz, -ny
	else
		tx, ty, tz = -nz, 0, nx
	end
	local l = sqrt(tx * tx + ty * ty + tz * tz)
	tx, ty, tz = tx / l, ty / l, tz / l
	c.tx, c.ty, c.tz = tx, ty, tz
	c.ux, c.uy, c.uz = ny * tz - nz * ty, nz * tx - nx * tz, nx * ty - ny * tx
	c.mn, c.mt, c.mu2 = effMass(c, nx, ny, nz), effMass(c, tx, ty, tz), effMass(c, c.ux, c.uy, c.uz)
	table.insert(list, c)
end

-- cube against cube: separating axes, then the touching corners (face contact) or the two closest edge points
local function pair(list: { any }, a: any, b: any, axis: { [any]: number }, key: number)
	if a.asleep and b.asleep then return end
	local dx, dy, dz = b.px - a.px, b.py - a.py, b.pz - a.pz
	local d2 = dx * dx + dy * dy + dz * dz
	if d2 > 4 then return end
	-- the most the two can close in during this step
	local vx, vy, vz = b.vx - a.vx, b.vy - a.vy, b.vz - a.vz
	local reach = (sqrt(vx * vx + vy * vy + vz * vz)
		+ 0.87 * (sqrt(a.wx * a.wx + a.wy * a.wy + a.wz * a.wz) + sqrt(b.wx * b.wx + b.wy * b.wy + b.wz * b.wz))) * DT + 0.005
	if sqrt(d2) > 1.7321 + reach then return end
	local ra, rb = a.r, b.r
	-- the axis that kept them apart a step ago mostly still does
	local ck = axis[key]
	if ck then
		local x, y, z
		if ck <= 3 then
			x, y, z = ra[ck], ra[ck + 3], ra[ck + 6]
		else
			x, y, z = rb[ck - 3], rb[ck], rb[ck + 3]
		end
		local q = if ck <= 3 then rb else ra
		if abs(dx * x + dy * y + dz * z) - H - H * (abs(q[1] * x + q[4] * y + q[7] * z) + abs(q[2] * x + q[5] * y + q[8] * z) + abs(q[3] * x + q[6] * y + q[9] * z)) > reach then
			return
		end
	end
	local best, bx, by, bz, bk, bi, bj = -1e9, 0, 0, 0, 0, 0, 0
	for k = 1, 15 do
		local x, y, z, i, j
		if k <= 3 then
			x, y, z = ra[k], ra[k + 3], ra[k + 6]
		elseif k <= 6 then
			x, y, z = rb[k - 3], rb[k], rb[k + 3]
		else
			i, j = (k - 7) // 3 + 1, (k - 7) % 3 + 1
			local ax, ay, az, cx, cy, cz = ra[i], ra[i + 3], ra[i + 6], rb[j], rb[j + 3], rb[j + 6]
			x, y, z = ay * cz - az * cy, az * cx - ax * cz, ax * cy - ay * cx
			local l = sqrt(x * x + y * y + z * z)
			if l < 0.05 then continue end
			x, y, z = x / l, y / l, z / l
		end
		local dist = dx * x + dy * y + dz * z
		if dist < 0 then x, y, z, dist = -x, -y, -z, -dist end
		local sep = dist - H * (abs(ra[1] * x + ra[4] * y + ra[7] * z) + abs(ra[2] * x + ra[5] * y + ra[8] * z) + abs(ra[3] * x + ra[6] * y + ra[9] * z)
			+ abs(rb[1] * x + rb[4] * y + rb[7] * z) + abs(rb[2] * x + rb[5] * y + rb[8] * z) + abs(rb[3] * x + rb[6] * y + rb[9] * z))
		if sep > reach then
			if k <= 6 then axis[key] = k end
			return
		end
		if sep > best + (if k > 6 then 0.012 else 0) then
			best, bx, by, bz, bk, bi, bj = sep, x, y, z, k, i, j
		end
	end
	if bk > 6 then
		local px, py, pz, qx, qy, qz = a.px, a.py, a.pz, b.px, b.py, b.pz
		for m = 1, 3 do
			if m ~= bi then
				local s = if ra[m] * bx + ra[m + 3] * by + ra[m + 6] * bz > 0 then H else -H
				px += ra[m] * s; py += ra[m + 3] * s; pz += ra[m + 6] * s
			end
			if m ~= bj then
				local s = if rb[m] * bx + rb[m + 3] * by + rb[m + 6] * bz > 0 then -H else H
				qx += rb[m] * s; qy += rb[m + 3] * s; qz += rb[m + 6] * s
			end
		end
		local ux, uy, uz, wx, wy, wz = ra[bi], ra[bi + 3], ra[bi + 6], rb[bj], rb[bj + 3], rb[bj + 6]
		local ex, ey, ez = px - qx, py - qy, pz - qz
		local uw, ue, we = ux * wx + uy * wy + uz * wz, ux * ex + uy * ey + uz * ez, wx * ex + wy * ey + wz * ez
		local den = 1 - uw * uw
		local s = if den > 1e-6 then (uw * we - ue) / den else 0
		s = max(-H, min(H, s))
		addContact(list, a, b, bx, by, bz, px + ux * s, py + uy * s, pz + uz * s, best, E_DIE, MU_DIE, 3)
		return
	end
	-- corners of one cube at the face of the other
	local any = false
	for side = 1, 2 do
		local p, q = if side == 1 then b else a, if side == 1 then a else b
		local sgn = if side == 1 then 1 else -1
		local r, o = p.r, q.r
		for c = 1, 8 do
			local x = p.px + (r[1] * SX[c] + r[2] * SY[c] + r[3] * SZ[c]) * H
			local y = p.py + (r[4] * SX[c] + r[5] * SY[c] + r[6] * SZ[c]) * H
			local z = p.pz + (r[7] * SX[c] + r[8] * SY[c] + r[9] * SZ[c]) * H
			local ox, oy, oz = x - q.px, y - q.py, z - q.pz
			local inside = true
			for m = 1, 3 do
				if abs(o[m] * ox + o[m + 3] * oy + o[m + 6] * oz) > H + 0.005 + reach then
					inside = false
					break
				end
			end
			if inside then
				-- depth along the normal against the other cube's extent
				local ext = 0
				for m = 1, 3 do ext += abs(o[m] * bx + o[m + 3] * by + o[m + 6] * bz) end
				local sep = (ox * bx + oy * by + oz * bz) * sgn - ext * H
				if sep < reach then
					any = true
					addContact(list, a, b, bx, by, bz, x, y, z, sep, E_DIE, MU_DIE, 3)
				end
			end
		end
	end
	if not any and best < 0 then
		addContact(list, a, b, bx, by, bz, (a.px + b.px) / 2, (a.py + b.py) / 2, (a.pz + b.pz) / 2, best, E_DIE, MU_DIE, 3)
	end
end

function Sim:_step()
	local A, B, W = self.A, self.B, DiceSim.WALL
	local list: { any } = {}
	local act = {}
	local t = self.t
	for _, d in ipairs(self.dice) do
		if not d.on and t >= d.t0 then d.on = true end
		if d.on then
			table.insert(act, d)
			if d.asleep then continue end
			d.vy -= G * DT
			local r = d.r
			local px, py, pz = d.px, d.py, d.pz
			if not d.inside and pz > -B + 0.75 and px > -A + 0.75 then d.inside = true end
			-- only look at the corners when something is in reach
			local near = 0.87 + 0.3
			if py > near and px < A - near and pz < B - near and (not d.inside or (px > near - A and pz > near - B)) then continue end
			for c = 1, 8 do
				local sx, sy, sz = SX[c], SY[c], SZ[c]
				local y = py + (r[4] * sx + r[5] * sy + r[6] * sz) * H
				local x = px + (r[1] * sx + r[2] * sy + r[3] * sz) * H
				local z = pz + (r[7] * sx + r[8] * sy + r[9] * sz) * H
				if y < 0.3 then addContact(list, nil, d, 0, 1, 0, x, y, z, y, E_FLOOR, MU, 1) end
				if x > A - 0.3 then addContact(list, nil, d, -1, 0, 0, x, y, z, A - x, E_WALL, MU_DIE, 2) end
				if z > B - 0.3 then addContact(list, nil, d, 0, 0, -1, x, y, z, B - z, E_WALL, MU_DIE, 2) end
				if d.inside then
					if x < 0.3 - A then addContact(list, nil, d, 1, 0, 0, x, y, z, x + A, E_WALL, MU_DIE, 2) end
					if z < 0.3 - B then addContact(list, nil, d, 0, 0, 1, x, y, z, z + B, E_WALL, MU_DIE, 2) end
				elseif y < W and (z < -B or x < -A) then
					self.bad = "entry"
				end
			end
		end
	end
	for i = 1, #act - 1 do
		for j = i + 1, #act do
			pair(list, act[i], act[j], self.axis, act[i].i * 16 + act[j].i)
		end
	end
	for _, c in ipairs(list) do
		-- a hit on the rim needs part of the die below its top edge
		if c.kind == 2 then
			local r = c.b.r
			if c.b.py - H * (abs(r[4]) + abs(r[5]) + abs(r[6])) > W - 0.08 then self.bad = "over the rim" end
		end
	end
	for _ = 1, ITER do
		for _, c in ipairs(list) do
			local vx, vy, vz = relVel(c)
			local j = (c.target - (vx * c.nx + vy * c.ny + vz * c.nz)) * c.mn
			local old = c.jn
			c.jn = max(0, old + j)
			j = c.jn - old
			impulse(c, c.nx * j, c.ny * j, c.nz * j)
			local lim = c.mu * c.jn
			vx, vy, vz = relVel(c)
			j = -(vx * c.tx + vy * c.ty + vz * c.tz) * c.mt
			old = c.j1
			c.j1 = max(-lim, min(lim, old + j))
			j = c.j1 - old
			impulse(c, c.tx * j, c.ty * j, c.tz * j)
			vx, vy, vz = relVel(c)
			j = -(vx * c.ux + vy * c.uy + vz * c.uz) * c.mu2
			old = c.j2
			c.j2 = max(-lim, min(lim, old + j))
			j = c.j2 - old
			impulse(c, c.ux * j, c.uy * j, c.uz * j)
		end
	end
	-- how hard every die was hit, for the sounds and kicks
	for _, c in ipairs(list) do
		c.b.jn[c.kind] += c.jn
		if c.a then c.a.jn[c.kind] = max(c.a.jn[c.kind], 0) end
	end
	for _, d in ipairs(act) do
		if d.asleep then continue end
		for k = 1, 3 do
			local j = d.jn[k]
			d.jn[k] = 0
			if j > 1.1 then
				if t - d.hitT[k] > 0.045 then
					table.insert(self.events, { t = t, i = d.i, kind = k, j = j, x = d.px, y = d.py, z = d.pz })
				end
				d.hitT[k] = t
			end
		end
		-- a die that lies flat and hardly moves gives up the rest of its energy
		local r = d.r
		local up = max(abs(r[4]), abs(r[5]), abs(r[6]))
		local v2, w2 = d.vx * d.vx + d.vy * d.vy + d.vz * d.vz, d.wx * d.wx + d.wy * d.wy + d.wz * d.wz
		local k = if up > 0.9995 and d.py < 0.52 then 0.865 else 0.997
		d.wx *= k; d.wy *= k; d.wz *= k
		if up > 0.9995 and d.py < 0.52 then
			d.vx *= 0.9; d.vz *= 0.9
		end
		d.still = if v2 < 0.02 and w2 < 0.05 and up > 0.9999 then d.still + 1 else 0
		if d.still >= 6 then d.asleep = true end
		-- move
		d.px += d.vx * DT; d.py += d.vy * DT; d.pz += d.vz * DT
		local wx, wy, wz = d.wx * DT, d.wy * DT, d.wz * DT
		local m = {}
		for q = 1, 3 do -- columns: c' = c + w x c + w x (w x c) / 2
			local x, y, z = r[q], r[q + 3], r[q + 6]
			local cx, cy, cz = wy * z - wz * y, wz * x - wx * z, wx * y - wy * x
			m[q] = x + cx + (wy * cz - wz * cy) * 0.5
			m[q + 3] = y + cy + (wz * cx - wx * cz) * 0.5
			m[q + 6] = z + cz + (wx * cy - wy * cx) * 0.5
		end
		local l = 1 / sqrt(m[1] * m[1] + m[4] * m[4] + m[7] * m[7])
		local ax, ay, az = m[1] * l, m[4] * l, m[7] * l
		local dt = m[2] * ax + m[5] * ay + m[8] * az
		local bx, by, bz = m[2] - ax * dt, m[5] - ay * dt, m[8] - az * dt
		l = 1 / sqrt(bx * bx + by * by + bz * bz)
		bx, by, bz = bx * l, by * l, bz * l
		d.r = { ax, bx, ay * bz - az * by, ay, by, az * bx - ax * bz, az, bz, ax * by - ay * bx }
		-- never below the floor
		r = d.r
		local low = d.py - H * (abs(r[4]) + abs(r[5]) + abs(r[6]))
		if low < 0 then d.py -= low end
	end
	self.t += DT
end

local function record(self: any)
	for _, d in ipairs(self.dice) do
		local r = d.r
		table.insert(d.rec, { d.px, d.py, d.pz, r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9] })
	end
end

-- works for about `budget` seconds; true when the throw is finished (then .ok says whether it is a good one)
function Sim:Run(budget: number?): boolean
	local c0 = os.clock()
	while not self.done do
		if self.step % REC == 0 then record(self) end
		self:_step()
		self.step += 1
		local all = true
		for _, d in ipairs(self.dice) do
			if d.still < 6 then
				all = false
				break
			end
		end
		if all or self.t > self.tMax or self.bad then
			self:_finish(all)
		elseif budget and self.step % 4 == 0 and os.clock() - c0 > budget then
			return false
		end
	end
	return true
end

function Sim:_finish(all: boolean)
	self.done = true
	if self.bad or not all then
		self.bad = self.bad or "too long"
		return
	end
	self.settle = 0
	for i, d in ipairs(self.dice) do
		-- away from the die in front of it at the moment it enters
		d.away = { 0, 0, 0 }
		local o = self.dice[i - 1]
		if o then
			local q = o.rec[min(#o.rec, math.floor(d.t0 / (DT * REC)) + 1)]
			local x, y, z = d.rec[1][1] - q[1], d.rec[1][2] - q[2], d.rec[1][3] - q[3]
			local l = sqrt(x * x + y * y + z * z) + 1e-9
			d.away = { x / l, y / l, z / l }
		end
		-- the side that ended up on top, and the exactly flat pose under the last fraction of a degree
		local r = d.r
		local k = if abs(r[4]) >= abs(r[5]) and abs(r[4]) >= abs(r[6]) then 1 elseif abs(r[5]) >= abs(r[6]) then 2 else 3
		d.topAxis, d.topSign = k, if r[3 + k] > 0 then 1 else -1
		if abs(d.py - H) > 0.01 or abs(d.px) > self.A - H * 0.95 or abs(d.pz) > self.B - H * 0.95 then
			self.bad = "not on the floor"
			return
		end
		local rec = d.rec
		local nr = #rec
		local e = rec[nr]
		-- rest = from here on the die does not visibly move
		local last = 1
		for q = nr, 1, -1 do
			local p = rec[q]
			local tr = 0
			for m = 4, 12 do tr += p[m] * e[m] end
			if tr < 3 - 0.0012 or abs(p[1] - e[1]) + abs(p[2] - e[2]) + abs(p[3] - e[3]) > 0.02 then
				last = q
				break
			end
		end
		d.rest = last * DT * REC
		-- decide = the moment it falls onto its last side (after this it only rocks a degree or two)
		d.decide = 0
		for q = nr, 1, -1 do
			if rec[q][6 + k] * d.topSign < 0.992 then
				d.decide = min(nr - 1, q) * DT * REC
				break
			end
		end
		self.settle = max(self.settle, d.rest)
	end
	self.ok = true
end

-- the same throw from the other side (x -> -x); call it before Skin / Pose
function Sim:Mirror()
	for _, d in ipairs(self.dice) do
		for _, p in ipairs(d.rec) do
			p[1], p[5], p[6], p[7], p[10] = -p[1], -p[5], -p[6], -p[7], -p[10]
		end
		local r = d.r
		d.px, r[2], r[3], r[4], r[7] = -d.px, -r[2], -r[3], -r[4], -r[7]
		if d.topAxis == 1 then d.topSign = -d.topSign end
		d.v0[1], d.w0[2], d.w0[3] = -d.v0[1], -d.w0[2], -d.w0[3]
		d.away[1] = -d.away[1]
	end
	for _, e in ipairs(self.events) do e.x = -e.x end
end

-- pose of die i at time t: position + 9 numbers (row major), interpolated between the recorded ones
function Sim:Pose(i: number, t: number): (number, number, number, { number })
	local d = self.dice[i]
	local rec = d.rec
	if t < d.t0 then
		-- before the simulation takes over: the same arc and spin run backwards, so that it flies in from out of sight
		local q, p, v, w = t - d.t0, rec[1], d.v0, d.w0
		local wl = sqrt(w[1] * w[1] + w[2] * w[2] + w[3] * w[3]) + 1e-9
		local x, y, z, c, s = w[1] / wl, w[2] / wl, w[3] / wl, math.cos(wl * q), math.sin(wl * q)
		local k = 1 - c
		local m = {}
		for a = 1, 3 do
			local e, f, g = p[3 + a], p[6 + a], p[9 + a]
			m[a] = (k * x * x + c) * e + (k * x * y - s * z) * f + (k * x * z + s * y) * g
			m[a + 3] = (k * x * y + s * z) * e + (k * y * y + c) * f + (k * y * z - s * x) * g
			m[a + 6] = (k * x * z - s * y) * e + (k * y * z + s * x) * f + (k * z * z + c) * g
		end
		-- dice thrown right after each other come in side by side, not through one another (no kick: the bend starts at 0)
		local o, b = d.away, q * q * FAN
		return p[1] + v[1] * q + o[1] * b, p[2] + v[2] * q - 0.5 * G * q * q + o[2] * b, p[3] + v[3] * q + o[3] * b, m
	end
	local f = max(0, t) / (DT * REC) + 1
	local q = min(#rec, math.floor(f))
	local a, b = rec[q], rec[min(#rec, q + 1)]
	local u = min(1, f - q)
	local m = {}
	for k = 1, 9 do m[k] = a[k + 3] + (b[k + 3] - a[k + 3]) * u end
	-- square it up again
	local l = 1 / sqrt(m[1] * m[1] + m[4] * m[4] + m[7] * m[7])
	local ax, ay, az = m[1] * l, m[4] * l, m[7] * l
	local dt = m[2] * ax + m[5] * ay + m[8] * az
	local bx, by, bz = m[2] - ax * dt, m[5] - ay * dt, m[8] - az * dt
	l = 1 / sqrt(bx * bx + by * by + bz * bz)
	bx, by, bz = bx * l, by * l, bz * l
	return a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u,
		{ ax, bx, ay * bz - az * by, ay, by, az * bx - ax * bz, az, bz, ax * by - ay * bx }
end

-- turn of the skin on the body of die i (9 numbers) so that the skin direction `n` (the face with the server's number)
-- ends up on top. Of the four ways to do it: the one whose direction `front` ends up nearest the camera, or number `spin`.
function Sim:Skin(i: number, n: { number }, front: { number }?, spin: number?): { number }
	local d = self.dice[i]
	local up = { 0, 0, 0 }
	up[d.topAxis] = d.topSign
	local best, bestS = nil, -1e9
	for k = 0, 3 do
		-- body side axis: one of the four directions square to `up`
		local side = { 0, 0, 0 }
		side[(d.topAxis + k % 2) % 3 + 1] = if k < 2 then 1 else -1
		-- skin axis square to n that goes there
		local s = { n[2], n[3], n[1] }
		local n2 = { n[2] * s[3] - n[3] * s[2], n[3] * s[1] - n[1] * s[3], n[1] * s[2] - n[2] * s[1] }
		local u2 = { up[2] * side[3] - up[3] * side[2], up[3] * side[1] - up[1] * side[3], up[1] * side[2] - up[2] * side[1] }
		local Q = {}
		for r = 1, 3 do
			for c = 1, 3 do Q[(r - 1) * 3 + c] = up[r] * n[c] + side[r] * s[c] + u2[r] * n2[c] end
		end
		local score = if k == (spin or 0) % 4 then 0 else -1
		if front then
			local e = d.r
			local x, y, z = Q[1] * front[1] + Q[2] * front[2] + Q[3] * front[3], Q[4] * front[1] + Q[5] * front[2] + Q[6] * front[3],
				Q[7] * front[1] + Q[8] * front[2] + Q[9] * front[3]
			score = e[7] * x + e[8] * y + e[9] * z
		end
		if score > bestS then best, bestS = Q, score end
	end
	return best :: any
end

return DiceSim
