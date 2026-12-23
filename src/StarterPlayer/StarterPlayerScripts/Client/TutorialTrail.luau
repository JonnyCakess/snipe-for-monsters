-- Snipe for Monsters :: the way on the ground for the moving tutorial (Client/Tutorial.luau): studded brick arrows that
-- march from the player's feet to the target, one big bouncing brick arrow over it and a ring of bricks round the spot to
-- stand on. Client only, no collisions, nothing is made before it is needed and everything goes with :Destroy().
--
-- The way: a map of the plot row in 2 stud squares. Every anchored part a player bumps into (stalls, fences, signs, trees)
-- closes its squares, then the distance to the target is spread over the free ones, so the way goes round things and never
-- through them, and following it from any place costs nothing. One look through the world, spread over several frames.
-- API: Trail.new(folderParent) -> t; t:Aim(spot, ringR?, tip?) (spot = where to stand, tip = where the big arrow points);
--      t:Step(now, feet, camPos, tier) once a frame; t:Hide(); t:Destroy(); t:Heading() -> unit Vector3 of the first steps;
--      t:Length(); Trail.Scan(force?) ; Trail.Route(from, to) -> { Vector3 }? (tests)
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local L: any = Config.Layout

local Trail = {}
Trail.__index = Trail

local V3 = Vector3.new
local GROUND = L.RimY or 12
local CELL = 2
local X0, Z0 = -(L.RowHalf or 226), -2
local NX, NZ = math.ceil(-2 * X0 / CELL), 68 -- z -2 .. 134
local BODY = 1.7 -- half a player and a little air
local STEP_UP, HEAD = 1.5, 5 -- lower than this = walked over; higher than this over the ground = walked under

local YELLOW, WHITE = Color3.fromRGB(255, 214, 40), Color3.fromRGB(255, 255, 255)

----------------------------------------------------------------------------
-- the map
----------------------------------------------------------------------------
local walls: { [number]: boolean } = {}
local version = 0
local scannedAt = -1000
local scanning = false

local function cellOf(p: Vector3): (number, number)
	return math.floor((p.X - X0) / CELL), math.floor((p.Z - Z0) / CELL)
end
local function centre(i: number, j: number): Vector3
	return V3(X0 + (i + 0.5) * CELL, GROUND, Z0 + (j + 0.5) * CELL)
end
local function inMap(i: number, j: number): boolean
	return i >= 0 and j >= 0 and i < NX and j < NZ
end

local function close(into: { [number]: boolean }, p: BasePart)
	local cf, s = p.CFrame, p.Size
	local x, y, z = cf.XVector, cf.YVector, cf.ZVector
	local hx = (math.abs(x.X) * s.X + math.abs(y.X) * s.Y + math.abs(z.X) * s.Z) / 2
	local hy = (math.abs(x.Y) * s.X + math.abs(y.Y) * s.Y + math.abs(z.Y) * s.Z) / 2
	local hz = (math.abs(x.Z) * s.X + math.abs(y.Z) * s.Y + math.abs(z.Z) * s.Z) / 2
	local c = cf.Position
	if c.Y + hy <= GROUND + STEP_UP or c.Y - hy >= GROUND + HEAD then return end
	-- a square is closed when its centre is closer than BODY to the part
	local i0 = math.max(0, math.ceil((c.X - hx - BODY - X0) / CELL - 0.5))
	local i1 = math.min(NX - 1, math.floor((c.X + hx + BODY - X0) / CELL - 0.5))
	local j0 = math.max(0, math.ceil((c.Z - hz - BODY - Z0) / CELL - 0.5))
	local j1 = math.min(NZ - 1, math.floor((c.Z + hz + BODY - Z0) / CELL - 0.5))
	for j = j0, j1 do
		for i = i0, i1 do
			into[j * NX + i] = true
		end
	end
end

-- looks for everything in the way. Runs in its own thread, a few thousand objects per frame.
function Trail.Scan(force: boolean?)
	if scanning or (not force and os.clock() - scannedAt < 30) then return end
	scanning = true
	task.spawn(function()
		local new = {}
		local n = 0
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("BasePart") and d.CanCollide and d.Anchored and not d:IsA("Terrain") then
				local m = d:FindFirstAncestorOfClass("Model")
				if not (m and Players:GetPlayerFromCharacter(m)) then close(new, d) end
			end
			n += 1
			if n % 4000 == 0 then RunService.Heartbeat:Wait() end
		end
		walls = new
		version += 1
		scannedAt = os.clock()
		scanning = false
	end)
end

function Trail.Free(p: Vector3): boolean
	local i, j = cellOf(p)
	return inMap(i, j) and not walls[j * NX + i]
end

local function nearestFree(p: Vector3): number?
	local ci, cj = cellOf(p)
	for r = 0, 5 do
		local best, bestD = nil, math.huge
		for j = cj - r, cj + r do
			for i = ci - r, ci + r do
				if (math.abs(i - ci) == r or math.abs(j - cj) == r) and inMap(i, j) and not walls[j * NX + i] then
					local d = (centre(i, j) - p).Magnitude
					if d < bestD then best, bestD = j * NX + i, d end
				end
			end
		end
		if best then return best end
	end
	return nil
end

-- the closest place to p where a player can stand (p itself while the map is not ready)
function Trail.Near(p: Vector3): Vector3
	local c = if version > 0 then nearestFree(V3(p.X, GROUND, p.Z)) else nil
	return if c then centre(c % NX, c // NX) else V3(p.X, GROUND, p.Z)
end

-- distance to `goal` from every free square (steps of 5 straight, 7 across; no cutting of corners)
local function spread(goal: Vector3): { [number]: number }?
	local start = nearestFree(goal)
	if not start then return nil end
	local dist = { [start] = 0 }
	local rings: { [number]: { number } } = { [0] = { start } }
	local d, last = 0, 0
	while d <= last do
		local ring = rings[d]
		if ring then
			rings[d] = nil
			for _, c in ipairs(ring) do
				if dist[c] == d then
					local j = c // NX
					local i = c - j * NX
					local free = {}
					for k, o in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
						local a, b = i + o[1], j + o[2]
						local n = b * NX + a
						free[k] = inMap(a, b) and not walls[n]
						if free[k] and (dist[n] or math.huge) > d + 5 then
							dist[n] = d + 5
							rings[d + 5] = rings[d + 5] or {}
							table.insert(rings[d + 5], n)
							last = math.max(last, d + 5)
						end
					end
					for _, o in ipairs({ { 1, 1, 1, 3 }, { 1, -1, 1, 4 }, { -1, 1, 2, 3 }, { -1, -1, 2, 4 } }) do
						if free[o[3]] and free[o[4]] then
							local n = (j + o[2]) * NX + i + o[1]
							if not walls[n] and (dist[n] or math.huge) > d + 7 then
								dist[n] = d + 7
								rings[d + 7] = rings[d + 7] or {}
								table.insert(rings[d + 7], n)
								last = math.max(last, d + 7)
							end
						end
					end
				end
			end
		end
		d += 1
	end
	return dist
end

local function clear(a: Vector3, b: Vector3): boolean
	local d = b - a
	local n = math.ceil(d.Magnitude / (CELL * 0.45))
	for k = 1, n - 1 do
		local i, j = cellOf(a + d * (k / n))
		if not inMap(i, j) or walls[j * NX + i] then return false end
	end
	return true
end

-- corner points from `from` to `goal`, or nil (no way / outside the map)
local function follow(dist: { [number]: number }, from: Vector3, goal: Vector3): { Vector3 }?
	from = V3(from.X, GROUND, from.Z)
	local i, j = cellOf(from)
	if not inMap(i, j) then return nil end
	local c = nearestFree(from)
	if not c or not dist[c] then return nil end
	local cells = { from }
	local guard = 0
	while dist[c] > 0 and guard < 2000 do
		guard += 1
		local cj = c // NX
		local ci = c - cj * NX
		table.insert(cells, centre(ci, cj))
		local best, bestV = nil, dist[c]
		for dj = -1, 1 do
			for di = -1, 1 do
				local a, b = ci + di, cj + dj
				if (di ~= 0 or dj ~= 0) and inMap(a, b) then
					local n = b * NX + a
					local v = dist[n]
					local step = if di ~= 0 and dj ~= 0 then 7 else 5
					if v and v + step <= dist[c] and v < bestV
						and (step == 5 or not (walls[cj * NX + a] or walls[b * NX + ci])) then
						best, bestV = n, v
					end
				end
			end
		end
		if not best then return nil end
		c = best
	end
	local g = V3(goal.X, GROUND, goal.Z)
	table.insert(cells, if Trail.Free(g) then g else centre(c % NX, c // NX))
	-- pull the string tight
	local out = { from }
	local at = 1
	while at < #cells do
		local nxt = at + 1
		for k = #cells, at + 2, -1 do
			if clear(cells[at], cells[k]) then
				nxt = k
				break
			end
		end
		table.insert(out, cells[nxt])
		at = nxt
	end
	return out
end

function Trail.Route(from: Vector3, to: Vector3): { Vector3 }?
	local dist = spread(to)
	return if dist then follow(dist, from, to) else nil
end

----------------------------------------------------------------------------
-- bricks
----------------------------------------------------------------------------
local function brick(parent: Instance, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = "Brick"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Plastic
	for _, f in ipairs({ "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }) do
		(p :: any)[f] = Enum.SurfaceType.Studs
	end
	p.Color = color
	p.Size = size
	p.Parent = parent
	return p
end

-- an arrow out of bricks, rows like a stepped LEGO roof: { width, length along the arrow, middle along the arrow }. 0 = tip
local ROWS = { { 1.5, 1.1, 0.55 }, { 3.1, 1.1, 1.65 }, { 4.7, 1.1, 2.75 }, { 2.0, 2.0, 4.3 } }
local EDGE, DARK = 0.42, Color3.fromRGB(74, 42, 10) -- a dark plate under every brick: reads on grass, on dirt and on the yellow strip
local THICK = 0.55
-- the trail arrow lies on the ground with its tip lifted a little toward the player, else the low camera sees only its edge
local TILE, BIG = {}, {}
for i, d in ipairs(ROWS) do
	local w, l, at = d[1] * 1.06, d[2] * 0.74, d[3] * 0.74 - 1.95
	TILE[i] = { V3(w, THICK, l), V3(0, 0, at), YELLOW }
	TILE[i + 4] = { V3(w + EDGE * 1.7, THICK * 0.6, l + EDGE * 1.7), V3(0, -THICK * 0.55, at), DARK }
	BIG[i] = { V3(d[1], d[2], 1.3), V3(0, d[3], 0), YELLOW }
	BIG[i + 4] = { V3(d[1] + EDGE * 1.6, d[2] + EDGE * 1.6, 0.9), V3(0, d[3], 0), DARK }
end
local TILT = CFrame.Angles(math.rad(17), 0, 0)
local GAP, SPEED = 7.5, 6.5 -- studs between two arrows, studs per second
local BESIDE = 3.6 -- studs next to the player where the trail begins
local MAX = 9
local RING = 12

function Trail.new(parent: Instance): any
	local self: any = setmetatable({}, Trail)
	self.folder = Instance.new("Folder")
	self.folder.Name = "TutorialTrail"
	self.folder.Parent = parent
	self.tiles, self.big, self.ring = {}, nil, nil
	self.alpha = {}
	self.shown = false
	self.k = 1
	Trail.Scan()
	return self
end

local function setAlpha(self: any, key: any, parts: { any }, a: number)
	if self.alpha[key] == a then return end
	self.alpha[key] = a
	for _, p in ipairs(parts) do p.Transparency = a end
end

function Trail:_make()
	if self.big then return end
	for i = 1, MAX do
		local t = {}
		for r, d in ipairs(TILE) do t[r] = brick(self.folder, d[1], d[3]) end
		self.tiles[i] = t
	end
	self.big, self.ring = {}, {}
	for i, d in ipairs(BIG) do self.big[i] = brick(self.folder, d[1], d[3]) end
	for i = 1, RING do self.ring[i] = brick(self.folder, V3(1.5, 0.5, 0.9), if i % 2 == 0 then WHITE else YELLOW) end
end

-- spot = where the player has to stand, ringR = ring round it (0 = none), tip = the point the big arrow shows (nil = over the spot)
function Trail:Aim(spot: Vector3, ringR: number?, tip: Vector3?)
	if self.spot and (self.spot - spot).Magnitude < 0.5 and self.tip == tip then return end
	self.spot, self.ringR, self.tip = spot, ringR or 4, tip
	self.dist, self.path = nil, nil
	self.pathAt = -10
	Trail.Scan()
end

-- length, and the point / direction at `d` studs before the end
local function measure(path: { Vector3 }): number
	local n = 0
	for i = 2, #path do n += (path[i] - path[i - 1]).Magnitude end
	return n
end
local function atEnd(path: { Vector3 }, d: number): (Vector3, Vector3)
	for i = #path, 2, -1 do
		local a, b = path[i - 1], path[i]
		local s = (b - a).Magnitude
		if s > 0.01 and (d <= s or i == 2) then
			local u = (b - a) / s
			return b - u * math.min(d, s), u
		end
		d -= s
	end
	return path[#path], V3(0, 0, -1)
end

function Trail:Length(): number
	return if self.path then self.len else math.huge
end

function Trail:Heading(): Vector3?
	if not self.path or self.len < 1 then return nil end
	local p = atEnd(self.path, math.max(0, self.len - 7))
	local d = p - self.path[1]
	return if d.Magnitude > 0.1 then d.Unit else nil
end

local FAR = CFrame.new(0, -500, 0)

function Trail:Step(now: number, feet: Vector3, camPos: Vector3, tier: string)
	if not self.spot then return end
	self:_make()
	self.shown = true
	if self.version ~= version then
		self.version, self.dist = version, nil
	end
	if not self.dist and version > 0 then
		self.dist = spread(self.spot)
		self.path = nil
	end
	-- the way from here: again when the player has moved on
	if self.dist and (not self.path or (now - self.pathAt > 0.12 and (feet - self.from).Magnitude > 0.6)) then
		self.pathAt, self.from = now, feet
		self.path = follow(self.dist, feet, self.spot)
		self.len = if self.path then measure(self.path) else 0
		-- the camera looks over the player's back: straight ahead his body would hide the first arrows, so they start beside
		-- him (right, or left where there is no room) and swing into the way
		self.side = 0
		if self.path and self.len > 6 then
			local p, u = atEnd(self.path, self.len - 6)
			for _, s in ipairs({ 1, -1 }) do
				if Trail.Free(p + V3(-u.Z, 0, u.X) * (s * BESIDE)) then
					self.side = s
					break
				end
			end
		end
	end
	local parts, cfs = {}, {}
	local function put(p: any, cf: CFrame)
		table.insert(parts, p)
		table.insert(cfs, cf)
	end
	local still = tier == "OFF"
	local used = {}
	if self.path then
		-- counted from the target, so the arrows stay where they are while the player eats them up
		local flow = if still then 0 else (now * SPEED) % GAP
		local turn = if still then 0 else math.floor(now * SPEED / GAP)
		local from, to = self.ringR + 2, self.len - 2.4
		local count = if tier == "FULL" then MAX else 5
		local first = math.max(0, math.ceil((from + flow) / GAP), math.floor((to + flow) / GAP) - count + 1)
		for k = first, math.floor((to + flow) / GAP) do
			local d = k * GAP - flow
			local id = (k + turn) % MAX + 1 -- (one arrow keeps its bricks while it moves)
			if d >= from and d <= to and not used[id] then
				used[id] = true
				local p, u = atEnd(self.path, d)
				local v = math.clamp((self.len - d - 5) / 15, 0, 1)
				local q = p + V3(-u.Z, 0, u.X) * (self.side * BESIDE * (1 - v * v * (3 - 2 * v)))
				if Trail.Free(q) then p = q end
				-- a wave of small hops runs toward the target
				local hop = if still then 0 else math.max(0, math.sin((d / 24 + now * 0.9) * math.pi * 2)) ^ 3 * 0.55
				local at = p + V3(0, 0.95 + hop, 0)
				local cf = CFrame.lookAt(at, at + u) * TILT
				local tile = self.tiles[id]
				for r, dd in ipairs(TILE) do put(tile[r], cf * CFrame.new(dd[2])) end
				local edge = math.min(d - from, to - d)
				setAlpha(self, id, tile, if edge < 0.6 then 0.6 elseif edge < 1.3 then 0.3 else 0)
			end
		end
	end
	for i, tile in ipairs(self.tiles) do
		if not used[i] and self.alpha[i] ~= 1 then
			setAlpha(self, i, tile, 1)
			for _, p in ipairs(tile) do put(p, FAR) end
		end
	end
	-- the ring
	if self.ringR > 0 then
		local a0 = if still then 0 else now * 0.5
		for i, p in ipairs(self.ring) do
			local a = a0 + i / RING * math.pi * 2
			put(p, CFrame.new(self.spot + V3(math.sin(a) * self.ringR, 0.3, math.cos(a) * self.ringR)) * CFrame.Angles(0, a, 0))
		end
		setAlpha(self, "ring", self.ring, 0)
	elseif self.alpha.ring ~= 1 then
		setAlpha(self, "ring", self.ring, 1)
	end
	-- the big arrow: faces the camera, grows with the distance so that it can be seen from the other end of the row
	local tip = self.tip or (self.spot + V3(0, 5.5, 0))
	local far = (camPos - tip).Magnitude
	local k = math.clamp(far / 32, 0.8, 3.2)
	if math.abs(k - self.k) > 0.12 then
		self.k = k
		for i, d in ipairs(BIG) do self.big[i].Size = d[1] * k end
	end
	k = self.k
	local b = if still then 0 else (now * 1.25) % 1
	local y = 4 * b * (1 - b) * 2.4 * k -- a real bounce: hangs at the top, hits hard
	local flat = V3(camPos.X - tip.X, 0, camPos.Z - tip.Z)
	local at = tip + V3(0, 0.4 + y, 0)
	local cf = if flat.Magnitude > 0.5 then CFrame.lookAt(at, at + flat) else CFrame.new(at)
	for i, d in ipairs(BIG) do put(self.big[i], cf * CFrame.new(d[2] * k)) end
	setAlpha(self, "big", self.big, 0)
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

function Trail:Hide()
	if not self.shown then return end
	self.shown = false
	for i, tile in ipairs(self.tiles) do setAlpha(self, i, tile, 1) end
	setAlpha(self, "ring", self.ring, 1)
	setAlpha(self, "big", self.big, 1)
end

function Trail:Destroy()
	self.folder:Destroy()
	self.spot = nil
end

Trail._test = { walls = function() return walls end, version = function() return version end, cell = CELL, tiles = TILE }
return Trail
