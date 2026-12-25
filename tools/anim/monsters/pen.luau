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
