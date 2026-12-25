EXT = {{7.757,5.813,6.600},{7.258,8.046,7.546},{8.387,5.740,7.792},{7.113,7.671,8.903},{5.852,6.102,9.727},{8.742,7.790,7.055},{8.788,11.670,8.604},{8.427,9.371,5.922},{10.429,5.788,9.439},{8.674,10.028,8.675},{7.980,12.480,6.135},{11.049,8.768,8.253},{12.486,10.239,9.622},{7.219,9.884,12.156},{11.365,11.765,9.341},{8.101,10.716,10.895},{9.060,9.027,8.467},{7.245,11.750,13.274},{9.807,9.384,12.041},{14.544,9.089,8.374},{8.340,12.877,10.906},{10.965,12.148,6.758},{16.022,10.882,10.884},{8.422,10.917,6.944},{10.152,9.531,9.073},{6.832,9.593,12.448},{7.449,8.327,12.086},{12.363,9.232,12.677},{14.374,10.490,13.794},{12.545,12.047,10.033},{11.484,14.911,9.921},{8.131,9.318,11.771},{10.007,8.312,13.601},{5.728,11.810,11.651},{12.792,10.532,5.527},{6.174,12.290,9.804},{8.441,13.974,13.899},{9.386,12.988,15.025},{12.873,13.009,13.015},{9.041,9.021,13.916},{9.874,10.778,13.912},{10.692,11.846,12.662},{14.736,9.223,10.174},{11.155,10.890,11.351},{10.880,14.715,9.443},{14.990,12.413,7.849},{11.302,12.647,16.823},{9.957,12.735,10.576},{15.418,8.842,12.908},{11.464,11.310,11.017},{11.895,12.364,16.805},{14.201,8.837,15.743},{14.960,13.491,15.347},{10.500,14.579,10.646},{16.615,14.173,15.648},{11.028,11.143,8.030},{8.903,12.039,9.282},{11.959,12.200,7.412},{13.288,9.803,11.455},{9.692,10.811,14.972},{12.763,11.505,12.443},{12.290,14.754,10.431},{12.663,11.521,13.101},{9.916,11.523,9.787},{10.696,12.238,14.165},{8.061,9.711,12.003},{10.624,10.684,10.502},{12.627,12.180,10.448},{13.612,12.504,14.496},{17.269,13.217,10.044},{15.938,15.286,17.760},{9.390,12.817,11.379},{11.014,8.105,13.719},{9.311,12.892,13.972},{10.996,10.284,14.574},{17.642,13.697,8.069},{7.916,12.320,14.113},{14.412,14.842,14.566},{12.549,16.463,9.966},{10.566,10.308,13.239},{13.123,11.574,8.797},{12.336,15.713,10.661},{18.879,13.530,12.610},{10.680,19.354,12.389},{12.171,13.229,10.479},{18.342,16.432,11.448},{14.285,20.000,10.888},{10.214,10.766,8.273},{10.659,11.353,13.883},{9.637,11.492,13.038},{13.583,17.972,8.490},{11.544,12.782,10.388},{11.476,13.488,10.381},{12.956,21.173,11.684},{17.009,16.610,10.961},{8.519,13.704,6.504},{9.476,12.556,8.995},{9.867,12.842,10.569},{12.870,12.014,13.502},{13.626,8.830,18.121},{11.285,15.649,9.603},{7.368,15.042,14.494},{15.706,17.015,12.381},{11.713,11.395,7.621},{18.173,13.168,14.316},{10.113,16.391,9.088},{13.298,15.000,12.891},{12.874,13.950,10.641},{10.695,15.967,12.960},{17.190,15.590,8.161},{15.080,18.431,14.780},{11.807,11.091,9.914},{13.579,15.266,12.007},{8.892,11.032,20.645},{7.969,8.414,16.300},{8.474,13.188,13.869},{10.513,11.907,11.120},{15.044,14.604,12.066},{18.405,9.399,17.088},{7.072,9.725,10.733},{15.865,8.998,10.261},{9.347,13.432,20.160},{10.679,14.644,9.769},{16.764,16.590,9.042},{12.140,16.060,8.419},{17.458,15.441,16.451},{15.667,12.669,13.712},{11.194,13.115,6.528},{13.143,7.882,10.449},{15.364,12.211,9.005},{15.819,16.782,8.939},{9.188,14.378,10.893},{12.781,15.175,9.140},{11.231,10.327,17.169},{11.212,24.364,12.432},{10.580,11.541,8.642},{8.919,13.404,7.448},{10.680,7.198,14.921},{13.232,12.340,11.927},{6.611,15.324,12.776},{9.144,13.482,8.941},{15.576,11.278,21.183},{13.010,14.564,17.873},{8.828,16.195,6.360},{9.477,10.416,6.105},{9.170,10.658,2.737},{8.956,9.805,6.781},{7.809,11.498,10.401},{8.534,13.110,5.793},{11.454,12.220,9.858}}

os = setmetatable({ clock = function() return SERVER_TIME end }, { __index = os })
Vector3.yAxis = Vector3.new(0, 1, 0)
local BOUND = {}
SVC.RunService.BindToRenderStep = function(_, n, p, f) BOUND[n] = f end
Enum = setmetatable({ RenderPriority = { Camera = { Value = 200 } } }, { __index = getmetatable(Enum).__index })
SVC.ContentProvider = { PreloadAsync = function() end }
for s = 1, 150 do
  local m = Instance.new("Model") m.Name = string.format("S%03d_x", s) m:SetAttribute("Species", s)
  local b = Instance.new("MeshPart") b.Name = "Body" b.Size = Vector3.new(EXT[s][1], EXT[s][2], EXT[s][3]) b.TextureID = "x" b.Parent = m
  m.Parent = MESHFOLDER
end
function fcf(c) local p, x, y, z = c.Position, c.RightVector, c.UpVector, c.LookVector return string.format("%.4f %.4f %.4f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f", p.X, p.Y, p.Z, x.X, y.X, -z.X, x.Y, y.Y, -z.Y, x.Z, y.Z, -z.Z) end
function outBody(s, p, k) print(string.format("M %d %s %.4f %.4f %.4f %s", s, fcf(p.CFrame), p.Size.X, p.Size.Y, p.Size.Z, k or "0")) end
FPS = 30
function STEPBOUND(dt) for _, f in pairs(BOUND) do f(dt) end end

PETS = { { 24, 1, -14, 34, 2.6 }, { 71, 1, 6, 30, 3.4 }, { 58, 1, 16, 38, 2.4 }, { 42, 1, -2, 42, 3 }, { 8, 1, -24, 44, 3.3 }, { 48, 1, 10, 50, 3 }, { 34, 1, -26, 26, 2.2 }, { 146, 1, 24, 28, 3.6 }, { 102, 1, 24, 48, 3 }, { 21, 1, -10, 50, 3.1 } }
FOV = 60 NF = 180 SEED = 5
CAM = function(t) return CFrame.lookAt(Vector3.new(-37 + 3 - t * 0.6, 20.5, 56 + 3), Vector3.new(-37, 14, 56 + 36)) end
HMOVE = function(t) return if t < 2.2 then 1 else 0 end
HERO = function(t) return Vector3.new(-37 + 4 - 0.8 * math.min(math.max(t, 0), 2.2), 15, 56 + 9 + 4.6 * math.min(math.max(t, 0), 2.2)) end

local Config = MOD("Config") local MB = MOD("MonsterBuilder") MB.Build(1, 1)
local V3, ANG, CN = Vector3.new, CFrame.Angles, CFrame.new
local BY = Config.Layout.RimY local FIELD_HALF = 37 local PEN_X1, PEN_X2, PEN_Z1, PEN_Z2 = -35.5, 35.5, 16, 56
local penClock = 0 local penRng = Random.new(SEED or 31337) local PlotService = {} type PenEntry = any type Plot = any
local plots = {}
local function penBounds(rad: number): (number, number, number, number)
	local m = rad + 1.3
	local x1, x2, z1, z2 = PEN_X1 + m, PEN_X2 - m, PEN_Z1 + m, PEN_Z2 - m
	if x1 > x2 then
		x1 = (PEN_X1 + PEN_X2) / 2
		x2 = x1
	end
	if z1 > z2 then
		z1 = (PEN_Z1 + PEN_Z2) / 2
		z2 = z1
	end
	return x1, x2, z1, z2
end

-- v14: pets keep clear of the eggs standing in the pen. Returns the egg spot whose keep-out circle holds (x, z).
local EGG_SPOTS: { Vector3 } = Config.EggSpots or {}
local EGG_CLEAR = 3.2 -- nest radius + a little air
local function eggNear(plot: Plot, rad: number, x: number, z: number): (Vector3?, number)
	for slot in pairs(plot.eggs) do
		local s = EGG_SPOTS[slot]
		local r = rad + EGG_CLEAR
		local dx, dz = x - s.X, z - s.Z
		local d2 = dx * dx + dz * dz
		if d2 < r * r then
			return s, d2
		end
	end
	return nil, 0
end

local ANIM_DT = 1 / 15 -- ~15 Hz CFrame updates
local animAcc = 0
local TURN_RATE = 4.5 -- rad/s
local WALK_ARC = 0.6 -- |heading error| (rad) below which the pet walks; above it turns in place
local HOP_PER_STUD = 2.2 -- walk-bob phase (rad) per stud walked
local TWO_PI = math.pi * 2
local UP = V3(0, 1, 0)

-- shortest signed angle a -> b
local function angDiff(a: number, b: number): number
	return (b - a + math.pi) % TWO_PI - math.pi
end

-- min centre distance between two pets (bodies may touch a little, never stand inside each other)
local function minDist(a: PenEntry, b: PenEntry): number
	return (a.rad + b.rad) * 0.8 + 0.6
end

-- is (x, z) far enough from every other pet (and from where a walking pet is heading)?
local function spotFree(plot: Plot, e: PenEntry, x: number, z: number): boolean
	if eggNear(plot, e.rad, x, z) then
		return false
	end
	for _, o in pairs(plot.penSlots) do
		if o ~= e then
			local md = minDist(e, o)
			local dx, dz = o.x - x, o.z - z
			if dx * dx + dz * dz < md * md then
				return false
			end
			if o.walking then
				dx, dz = o.tx - x, o.tz - z
				if dx * dx + dz * dz < md * md then
					return false
				end
			end
		end
	end
	return true
end

-- would stepping to (x, z) bring e closer than minDist to another pet (and closer than it already is)?
local function stepBlocked(plot: Plot, e: PenEntry, x: number, z: number): boolean
	local s, d2 = eggNear(plot, e.rad, x, z)
	if s and d2 < (e.x - s.X) ^ 2 + (e.z - s.Z) ^ 2 then
		return true
	end
	for _, o in pairs(plot.penSlots) do
		if o ~= e then
			local md = minDist(e, o)
			local dx, dz = o.x - x, o.z - z
			local dn = dx * dx + dz * dz
			if dn < md * md then
				local cx, cz = o.x - e.x, o.z - e.z
				if dn < cx * cx + cz * cz then
					return true
				end
			end
		end
	end
	return false
end

local function pickTarget(plot: Plot, e: PenEntry)
	local x1, x2, z1, z2 = penBounds(e.rad)
	for _ = 1, 8 do
		local x = x1 + penRng:NextNumber() * (x2 - x1)
		local z = z1 + penRng:NextNumber() * (z2 - z1)
		local dx, dz = x - e.x, z - e.z
		local d2 = dx * dx + dz * dz
		if d2 > 16 and d2 < 900 and spotFree(plot, e, x, z) then -- 4..30 studs away
			e.tx, e.tz = x, z
			e.walking = true
			return
		end
	end
	e.waitUntil = penClock + 0.6 + penRng:NextNumber() -- crowded: try again soon
end

local function stepPen(plot: Plot, dt: number)
	local O = plot.origin
	for i, e in pairs(plot.penSlots) do
		if e.model.Parent == nil then
			plot.penSlots[i] = nil
			continue
		end
		local hop, roll, lean, look = 0, 0, 0, 0
		local idle = false
		if e.walking then
			local dx, dz = e.tx - e.x, e.tz - e.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d < 0.4 then
				e.walking = false
				e.waitUntil = penClock + 1 + penRng:NextNumber() * 3 -- idle 1..4 s
			else
				-- smooth turn toward the target; ANG(0, yaw, 0)'s LookVector = (-sin yaw, 0, -cos yaw)
				local want = math.atan2(-dx, -dz)
				local diff = angDiff(e.yaw, want)
				local maxTurn = TURN_RATE * dt
				e.yaw += math.clamp(diff, -maxTurn, maxTurn)
				local ad = math.abs(diff)
				if ad < WALK_ARC then
					-- walk along the heading (slower while still turning), never past the target, never out of bounds
					local step = math.min(d, e.speed * dt * (1 - ad / WALK_ARC * 0.6))
					local hx, hz = -math.sin(e.yaw), -math.cos(e.yaw)
					local x1, x2, z1, z2 = penBounds(e.rad)
					local nx = math.clamp(e.x + hx * step, x1, x2)
					local nz = math.clamp(e.z + hz * step, z1, z2)
					if stepBlocked(plot, e, nx, nz) then
						e.walking = false
						e.waitUntil = penClock + 0.4 + penRng:NextNumber() * 0.8 -- blocked: pause, then re-pick
					else
						local moved = math.abs(nx - e.x) + math.abs(nz - e.z)
						e.x, e.z = nx, nz
						e.gait += moved * HOP_PER_STUD
						local sn = math.sin(e.gait)
						hop = math.abs(sn) * math.clamp(e.rad * 0.08, 0.15, 0.4)
						roll = sn * 0.06
						if e.mesh then
							lean = -0.07 -- v12 mesh: lean into the hop (head along the heading, -Z)
						end
						if moved < 1e-3 then
							e.walking = false -- pinned against the bounds: give up this target
							e.waitUntil = penClock + 0.5
						end
					end
				end
			end
		elseif penClock >= e.waitUntil then
			pickTarget(plot, e)
		else
			idle = true
			hop = (math.sin(penClock * 2.2 + e.phase) + 1) * 0.03 -- idle breathing
			if e.mesh then
				-- v12 mesh: look around while idle (fades in / out with the sine, heading itself unchanged)
				look = 0.22 * math.sin(penClock * 0.55 + e.phase) * math.sin(penClock * 0.21 + e.phase * 1.7)
			end
		end
		-- v16: every written pose is sent to all players; a standing pet only sends one it can be seen to move by
		if idle then
			if e.sentHop and math.abs(hop - e.sentHop) < 0.015 and math.abs(look - (e.sentLook or 0)) < 0.012 then
				continue
			end
			e.sentHop, e.sentLook = hop, look
		else
			e.sentHop = nil
		end
		if e.mesh and (roll ~= 0 or lean ~= 0) then
			-- the tilted footprint's lowest corner must stay on the plateau (roll tips the x extent, lean the z one)
			hop += (e.hx or e.rad) * math.abs(math.sin(roll)) + (e.hz or e.rad) * math.abs(math.sin(lean))
		end
		-- model frame: feet at (x, RimY + hop, z), head along the heading (lookAt), slight waddle roll while walking
		local pos = V3(e.x, BY + hop, e.z)
		local cf = O * CFrame.lookAt(pos, pos + V3(-math.sin(e.yaw), 0, -math.cos(e.yaw)), UP)
		if roll ~= 0 or lean ~= 0 or look ~= 0 then
			cf *= ANG(lean, look, roll)
		end
		if e.usePivot or not e.root then
			e.model:PivotTo(cf)
		else
			-- anchored Root + welded body: moving the Root = model:PivotTo(cf) (one replicated CFrame per pet)
			local rp = e.root :: BasePart
			rp.CFrame = cf * e.rel
		end
	end
end

local function animate(dt: number)
	animAcc += dt
	if animAcc < ANIM_DT then
		return
	end
	local step = math.min(animAcc, 0.25)
	animAcc = 0
	penClock += step
	for _, plot in ipairs(plots) do
		stepPen(plot, step)
	end
end

-- (renderer / test hook) advance the pen wander by dt seconds in ANIM_DT steps
function PlotService.DebugStepPens(dt: number)
	local n = math.floor(dt / ANIM_DT + 0.5)
	for _ = 1, n do
		animate(ANIM_DT)
	end
end


local plot = { origin = Config.PlotOrigin(3), eggs = {}, penSlots = {} } plots[1] = plot
local PF = Instance.new("Folder") PF.Name = "Plots" PF.Parent = workspace
local P3 = Instance.new("Model") P3.Name = "Plot3" P3.Parent = PF
local pen = Instance.new("Folder") pen.Name = "PenMonsters" pen.Parent = P3
for i, r in ipairs(PETS) do
  local m = MB.Build(r[1], 1, true)
  if r[2] ~= 1 then MB.Scale(m, r[2]) end
  m.Name = "Pen" .. i
  local _, bb = m:GetBoundingBox()
  local rad = math.clamp(math.max(bb.X, bb.Z) / 2, 1.5, 9)
  m:PivotTo(plot.origin * CN(r[3], BY, r[4]) * ANG(0, r[5] or 0, 0))
  for _, p in ipairs(m:GetDescendants()) do if p.Name == "Aura" then p:Destroy() end end
  local root = m.PrimaryPart
  local base = plot.origin * CN(r[3], BY, r[4]) * ANG(0, r[5] or 0, 0)
  m.Parent = pen
  plot.penSlots[i] = { model = m, root = root, rel = base:ToObjectSpace(root.CFrame), phase = i * 0.73 + 3, x = r[3], z = r[4], yaw = r[5] or 0, tx = r[3], tz = r[4], walking = false,
    waitUntil = 0.5 + penRng:NextNumber() * 3, speed = math.clamp(6.5 - rad * 0.5, 4, 6), rad = rad, gait = 0, mesh = m:GetAttribute("IsMesh") == true, hx = bb.X / 2, hz = bb.Z / 2 }
end
local lp = Instance.new("Player") SVC.Players.LocalPlayer = lp
local char = Instance.new("Model") local hrp = Instance.new("Part") hrp.Name = "HumanoidRootPart" hrp.Parent = char hrp._p.CFrame = CFrame.new(0, 500, 0) lp._p.Character = char
SERVER_TIME = 3000
local cam = workspace.CurrentCamera cam._p.FieldOfView = FOV cam._p.ViewportSize = Vector2.new(1280, 720)
local hb SVC.RunService.Heartbeat = { Connect = function(_, f) hb = f end }
local PL if not NOLIFE then PL = MOD("PenLod") PL.Init() end
for f = -60, NF - 1 do
  local t = f / FPS
  cam._p.CFrame = CAM(t)
  local h = HERO and HERO(t) if h then hrp._p.CFrame = CFrame.new(h) end
  for _ = 1, 2 do SERVER_TIME += 1 / 60 animate(1 / 60) if hb then hb(1 / 60) end end
  if f >= 0 then
    print("F " .. fcf(cam.CFrame))
    for i, e in pairs(plot.penSlots) do
      local b = e.model:FindFirstChild("Body")
      print(string.format("M %d %s %.4f %.4f %.4f 0", PETS[i][1], fcf(b.CFrame), b.Size.X, b.Size.Y, b.Size.Z))
    end
    if h then
      local g = CFrame.lookAt(Vector3.new(h.X, 12, h.Z), Vector3.new(h.X, 12, h.Z) + (HLOOK or Vector3.new(0, 0, 1)))
      local w = math.sin(t * 9) * (HMOVE and HMOVE(t) or 0) * 0.6
      for _, q in ipairs({ { -0.5, 1, 0, 0.98, 2, 0.98, ".29 .59 .29", w }, { 0.5, 1, 0, 0.98, 2, 0.98, ".29 .59 .29", -w }, { 0, 3, 0, 2, 2, 1, ".05 .41 .67", 0 }, { -1.5, 3, 0, 0.98, 2, 0.98, ".96 .8 .19", -w }, { 1.5, 3, 0, 0.98, 2, 0.98, ".96 .8 .19", w }, { 0, 4.6, 0, 1.2, 1.2, 1.2, ".96 .8 .19", 0 } }) do
        local top = CFrame.new(q[1], q[2] + (if q[8] ~= 0 then 1 else 0), q[3]) * CFrame.Angles(q[8], 0, 0) * CFrame.new(0, if q[8] ~= 0 then -1 else 0, 0)
        print("B " .. fcf(g * top) .. string.format(" %.2f %.2f %.2f %s", q[4], q[5], q[6], q[7]))
      end
    end
  end
end

