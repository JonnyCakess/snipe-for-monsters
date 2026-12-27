-- Snipe for Monsters :: v23 the WEEKLY BOSS on screen (rules: Server/BossService.luau, numbers: Config.Boss).
-- A giant zone boss on a flying LEGO rock over the start of the lane: it crashes down crouched, rises slowly and roars; shifts its
-- weight and every few seconds winds up and stamps on the rock; every hit throws it back (a critical one much more, and it
-- staggers when it is nearly beaten); beaten, it freezes, sways, rears up and falls like a tower while the rock breaks; when time
-- runs out it crouches and leaps away. Its name, health and time stand over its head. Nothing runs between fights.
-- ModeController asks BossShow.Hit(ray) and calls BossShow.Shot() for a shot that hits.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local Net = require(Shared:WaitForChild("Net")) :: any
local Client = script.Parent
local Store = require(Client:WaitForChild("Store")) :: any

local BossShow = {}
local B = Config.Boss
local STUDS = Enum.SurfaceType.Studs
local STONE, STONE2 = Color3.fromRGB(74, 78, 104), Color3.fromRGB(52, 54, 78)
local DROP, FALL = 0.9, 3 -- seconds: fall from the sky, death
local AWAY = 1.7 -- seconds: crouch and leap away
local CRUNCH, RISE, ROAR = 0.55, 1.25, 1.5 -- entrance after the crash: stays down, gets up, roars
local STAMP_EVERY = 6.5 -- seconds between two stamps
local TIP = 1.35 -- seconds into its death it starts to fall over

local cur: any = nil -- the boss that can be shot { boss, n, endsAt, max, hp, model, rest, h, w, rock, folder, t0, flinch, out }
local leaving: { any } = {} -- fallen / flown off, still moving
local conn: RBXScriptConnection? = nil
local modules: { [string]: any } = {}
local calm = false -- (Reduced Motion: no shaking)

local function mod(name: string): any
	if modules[name] == nil then
		local ok, m = pcall(function()
			return require(Client:WaitForChild(name, 5)) :: any
		end)
		modules[name] = if ok and type(m) == "table" then m else false
	end
	return modules[name] or nil
end
local function call(name: string, fn: string, ...)
	local m = mod(name)
	if m and type(m[fn]) == "function" then pcall(m[fn], ...) end
end

-- "boss:fight:ends at:full health" -> table | nil
function BossShow.Parse(s: any): any
	if type(s) ~= "string" then return nil end
	local b, n, e, m = string.match(s, "^(%d+):(%d+):(%d+):(%d+)$")
	if not b then return nil end
	return { boss = tonumber(b), n = tonumber(n), endsAt = tonumber(e), max = tonumber(m) }
end

function BossShow.Active(): boolean
	return cur ~= nil
end

----------------------------------------------------------------------------
-- building
----------------------------------------------------------------------------
local function brick(parent: Instance, size: Vector3, offset: CFrame, color: Color3): BasePart
	local p = Instance.new("Part")
	p.Name = "Rock"
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Plastic
	p.TopSurface, p.BottomSurface, p.FrontSurface, p.BackSurface, p.LeftSurface, p.RightSurface = STUDS, STUDS, STUDS, STUDS, STUDS, STUDS
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.CFrame = offset
	p.Parent = parent
	return p
end

-- four slabs, smaller toward the bottom, crags round the rim; top face at y = 0
local function buildRock(folder: Instance, zone: any): { any }
	local top = Color3.fromRGB(90, 160, 80)
	pcall(function() top = Color3.fromHex(tostring(zone.ground)) end)
	local out = {}
	local function add(sx, sy, sz, x, y, z, c)
		local cf = CFrame.new(x, y, z)
		table.insert(out, { part = brick(folder, Vector3.new(sx, sy, sz), cf, c), off = cf })
	end
	add(42, 1.6, 30, 0, -0.8, 0, top)
	add(38, 2.4, 26, 0, -2.8, 0, STONE)
	add(28, 1.6, 18, 2, -4.8, 0, STONE2)
	add(16, 1.4, 10, -2, -6.3, 0, STONE)
	-- crags and loose blocks round the rim
	add(6, 6, 6, -18, 1.6, -10, STONE)
	add(4, 9, 4, -21, 1, -6, STONE2)
	add(7, 5, 6, 18, 1.2, -10, STONE2)
	add(4, 7, 5, 21, 0.4, -5, STONE)
	add(5, 3, 5, -20, 0.4, 11, STONE2)
	add(6, 2.6, 4, 19, 0.2, 12, STONE)
	add(8, 3, 6, -14, -4, 11, STONE2)
	add(7, 3, 6, 15, -4.2, 10, STONE)
	return out
end

local function buildMonster(folder: Instance, s: number): (Model?, number, number)
	local ok, MB = pcall(function()
		return require(Shared:WaitForChild("MonsterBuilder", 15)) :: any
	end)
	if not ok then return nil, B.height, 14 end
	local okB, model = pcall(MB.Build, s, 1)
	if not okB or typeof(model) ~= "Instance" then return nil, B.height, 14 end
	local aura = model:FindFirstChild("Aura")
	if aura then aura:Destroy() end
	-- size of what can be seen, feet on the pivot
	local function bounds(): (number, number)
		local pivot = model:GetPivot()
		local h, w = 1, 1
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and d.Transparency < 0.99 then
				local p = pivot:ToObjectSpace(d.CFrame).Position
				h = math.max(h, p.Y + d.Size.Y / 2)
				w = math.max(w, math.abs(p.X) + d.Size.X / 2)
			end
		end
		return h, w
	end
	local h, w = bounds()
	pcall(MB.Scale, model, math.min(B.height / h, B.width / w))
	h, w = bounds()
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery = true, false, false, false
		end
	end
	model.Name = "WeeklyBoss"
	model.Parent = folder
	return model, h, w
end

-- a mesh boss is a few parts: every one is placed (and squashed) on its own. nil = block boss: moved as one stiff model
local function buildRig(model: any): any
	if not model or model:GetAttribute("IsMesh") ~= true then return nil end
	local pivot = model:GetPivot()
	local rig = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local c = pivot:ToObjectSpace(d.CFrame)
			local skin = d:GetAttribute("MeshSkin") == true or d.Name == "MutationSkin"
			table.insert(rig, { part = d, pos = c.Position, rot = c.Rotation, size = if skin then d.Size else nil,
				y = Vector3.new(c.RightVector.Y ^ 2, c.UpVector.Y ^ 2, c.LookVector.Y ^ 2) })
		end
	end
	return if #rig <= 24 then rig else nil
end

local function put(c: any, cf: CFrame, sy: number)
	if not c.rig then
		if c.model then c.model:PivotTo(cf) end
		return
	end
	if c.bones == nil then -- PROJECT TITAN: it stands on its own legs
		local ok, r, m = pcall(function()
			return (require(Client:WaitForChild("CreatureRig")) :: any).Of(c.model)
		end)
		c.bones, c.motion = ok and r or false, m
	end
	if c.bones then
		local Rig = require(Client:WaitForChild("CreatureRig")) :: any
		if c.falls then
			Rig.Flail(c.bones, c.motion, os.clock() * 0.6, 0.8)
		else
			cf *= Rig.Pose(c.bones, c.motion, 0, os.clock(), 0, 0, 0, 0, 0, 0, 0, sy, c.roar or 0)
		end
		sy = 1
	end
	local sxz = 1 / math.sqrt(sy)
	local resize = math.abs(sy - (c.sy or 1)) > 0.0015
	if resize then c.sy = sy end
	local s2, y2 = 1 / sy, sy * sy
	for _, r in ipairs(c.rig) do
		if resize and r.size then
			r.part.Size = r.size * Vector3.new(math.sqrt((1 - r.y.X) * s2 + r.y.X * y2), math.sqrt((1 - r.y.Y) * s2 + r.y.Y * y2), math.sqrt((1 - r.y.Z) * s2 + r.y.Z * y2))
		end
		r.part.CFrame = cf * CFrame.new(r.pos.X * sxz, r.pos.Y * sy, r.pos.Z * sxz) * r.rot
	end
end

local function buildSign(c: any)
	local Theme = require(Client:WaitForChild("UI"):WaitForChild("Theme")) :: any
	local Gloss = require(Client.UI:WaitForChild("Gloss")) :: any
	local anchor = Instance.new("Part")
	anchor.Name = "SignAnchor"
	anchor.Size = Vector3.one
	anchor.Transparency = 1
	anchor.Anchored, anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = true, false, false, false
	anchor.Parent = c.folder
	c.anchor = anchor
	local cam = workspace.CurrentCamera
	local k = if cam and cam.ViewportSize.Y < 520 then 0.72 else 1
	local gui = Instance.new("BillboardGui")
	gui.Name = "BossSign"
	gui.Size = UDim2.fromOffset(360 * k, 86 * k)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 600
	gui.Adornee = anchor
	local f = Theme.New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(360, 86), Parent = gui })
	Theme.New("UIScale", { Scale = k, Parent = f })
	Theme.Text({ Name = "BossName", Text = string.upper(Config.Species[Config.BossSpecies(c.boss)].name), Size = UDim2.new(1, 0, 0, 40), Max = 36, Stroke = 4,
		Color = Color3.fromRGB(255, 92, 92), StrokeColor = Color3.fromRGB(60, 6, 20), ZIndex = 5, Parent = f })
	c.bar = Gloss.Bar({ Name = "Health", Parent = f, Color = "red", Position = UDim2.fromOffset(10, 44), Size = UDim2.fromOffset(340, 34), Text = "", Max = 22, Value = 1, ZIndex = 3 })
	gui.Parent = c.folder
	c.sign = gui
end

----------------------------------------------------------------------------
-- movement
----------------------------------------------------------------------------
-- where the top of the rock is, for a boss that has been here t seconds
function BossShow.Place(t: number): Vector3
	local y = B.pos.Y + math.sin(t * 1.1) * 0.7
	if t < DROP then
		local k = t / DROP
		y += 130 * (1 - k * k)
	else
		local k = math.min(1, (t - DROP) / 0.7) -- the rock dips under the landing
		y -= math.sin(k * math.pi) * 3 * (1 - k)
	end
	return Vector3.new(B.pos.X + math.sin(math.max(0, t - DROP) * 0.35) * B.sway, y, B.pos.Z)
end

local function ss(a: number, b: number, x: number): number
	x = math.clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
-- a heavy blow at time 0: gives fast, rings out in T seconds
local function ring(t: number, T: number): number
	local q = t / T
	if q <= 0 or q >= 1 then
		return 0
	elseif q < 0.08 then
		return q / 0.08
	end
	q = (q - 0.08) / 0.92
	return math.exp(-4 * q) * math.cos(9 * q) * (1 - q)
end

-- everything the body does t seconds after it was sent: pitch (> 0 = leans back), roll, yaw, forward, up (parts of its height), sy, rock dip (studs)
local function act(c: any, t: number, now: number): (number, number, number, number, number, number, number)
	local pitch, roll, yaw, ahead, up, sy, dip = 0, 0, 0, 0, 0, 1, 0
	local a = t - DROP
	if a < 0 then -- in the air: stretched, arms up, looks down at them
		return -0.12, 0, 0, 0, 0, 1.07, 0
	end
	-- the crash: folds up under its own weight, stays down, rises slowly
	local down = 1 - ss(CRUNCH, CRUNCH + RISE, a)
	sy -= 0.13 * down * ss(0, 0.06, a) + 0.13 * ring(a, 0.9)
	pitch -= 0.13 * down
	-- the roar: takes a breath leaning back, then throws itself forward and shakes
	local r = a - CRUNCH - RISE + 0.35
	if r > 0 and r < ROAR + 0.6 then
		local breath = ss(0, 0.45, r) * (1 - ss(0.47, 0.58, r))
		local out = ss(0.47, 0.6, r) * (1 - ss(ROAR - 0.1, ROAR + 0.6, r))
		pitch += 0.16 * breath - 0.2 * out
		sy += 0.05 * breath + 0.03 * out - 0.05 * ring(r - 0.5, 0.5)
		ahead += 0.07 * out - 0.03 * breath
		if not calm then
			roll += 0.022 * math.sin(r * 46) * out
			yaw += 0.02 * math.sin(r * 39) * out
		end
		dip += 0.9 * out
	end
	-- alive: slow breath, weight from one foot to the other (rests on it), looks along the line of players
	local low = c.hp / c.max < 0.3
	local live = ss(CRUNCH + RISE * 0.5, CRUNCH + RISE, a)
	local b = math.sin(t * (if low then 3 else 1.7))
	local s = math.sin(t * 0.62)
	s *= 1.5 - 0.5 * s * s
	sy += 0.014 * b * live * (if low then 1.7 else 1)
	roll += 0.055 * s * live
	pitch += (0.012 * b - (if low then 0.07 else 0)) * live
	yaw += 0.24 * math.sin(t * 0.41) * live
	-- the stamp: slow wind-up on one leg, a hold, down
	local k = a - CRUNCH - RISE - ROAR - 1.2
	if k > 0 then
		local n = k // STAMP_EVERY
		local x = k - n * STAMP_EVERY
		local side = if n % 2 == 0 then 1 else -1
		if x < 2.6 then
			local lift = if x < 1.25 then ss(0, 1, x) else 1 - math.min(1, (x - 1.25) / 0.13) ^ 2
			local hit = ring(x - 1.36, 1.1)
			roll += side * 0.15 * lift
			pitch += 0.13 * lift - 0.12 * hit
			up += 0.035 * lift
			sy += 0.045 * lift - 0.1 * hit
			dip += 2.4 * hit
			if x >= 1.38 and c.stamp ~= n then
				c.stamp = n
				if x < 1.7 then
					call("Effects", "Sound", "dice_land", 0.5)
					call("Vfx", "Bricks", c.at + Vector3.new(-side * c.w * 0.35, 1, 4), STONE, 2.5, 2)
				end
			end
		end
	end
	-- hits: thrown back and twisted, swings through, comes to rest. A new one starts from where it is
	local f = now - c.flinch
	if f < 1.3 then
		local p = c.power or 1
		local e = ring(f, 1.3) * p
		pitch += 0.22 * e
		yaw += (c.side or 1) * 0.17 * e
		roll += (c.side or 1) * 0.06 * e
		ahead -= 0.06 * e
		sy -= 0.07 * ring(f, 0.45) * p
		dip += 0.8 * e
		if low and f > 0.25 then -- nearly beaten: its legs give
			local g = ss(0.25, 0.5, f) * (1 - ss(0.8, 1.3, f))
			sy -= 0.07 * g
			roll -= (c.side or 1) * 0.07 * g
		end
	end
	return pitch, roll, yaw, ahead, up, math.clamp(sy, 0.7, 1.15), dip
end

local function pose(c: any, t: number)
	local at = BossShow.Place(t)
	c.at = at
	local pitch, roll, yaw, ahead, up, sy, dip = act(c, t, os.clock())
	c.dip = math.clamp(dip, -1, 2.5)
	local rock = CFrame.new(at - Vector3.new(0, c.dip, 0)) * CFrame.Angles(-c.dip * 0.012, 0, -roll * 0.35)
	for _, r in ipairs(c.rock) do
		r.part.CFrame = rock * r.off
	end
	-- it tips over the edge of its feet
	local edge = c.w * 0.45
	up = up * c.h + edge * (0.6 * math.abs(math.sin(roll)) + 0.35 * math.abs(math.sin(pitch)))
	local cf = CFrame.new(at + Vector3.new(0, up - c.dip, 0)) * CFrame.Angles(0, math.pi + yaw, 0) * CFrame.new(0, 0, -ahead * c.h) * CFrame.Angles(pitch, 0, roll)
	c.last = cf
	put(c, cf, sy)
	if c.anchor then c.anchor.CFrame = CFrame.new(at + Vector3.new(0, c.h + 5, 0)) end
end

-- its death, t seconds after the last hit. Freezes in the blow; sways, its legs give; rears up for a last roar; falls back like a tower
-- off the breaking rock
local function die(c: any, t: number)
	local at = c.at
	local h = c.h
	local jolt = ss(0, 0.07, t) * (1 - ss(0.3, 0.6, t))
	local sway = ss(0.3, 0.6, t) * (1 - ss(1.05, TIP, t))
	local rear = ss(0.9, TIP, t)
	local f = math.max(0, t - TIP)
	c.falls = f > 0.05
	c.roar = ss(0.9, TIP, t)
	local side = c.side or 1
	local tip = math.min(1.75, 0.3 * f + 1.5 * f * f) -- sideways, so that everybody sees it go over
	local pitch = 0.3 * jolt + 0.22 * rear + 0.35 * math.min(1, f)
	local roll = 0.19 * math.sin((t - 0.3) * 6.5) * sway + side * tip
	local yaw = 0.2 * math.sin((t - 0.3) * 3.2) * sway
	local sy = 1 - 0.12 * jolt - (0.14 * sway) + 0.09 * rear * (1 - ss(0, 0.3, f))
	if not calm then
		roll += 0.02 * math.sin(t * 50) * rear * (1 - ss(0, 0.2, f))
	end
	-- turns over the edge of its foot until it has left the rock, then it only falls
	local off = math.max(0, f - 0.7)
	local edge = c.w * 0.45
	local foot = CFrame.new(-side * edge, 0, 0)
	local lift = edge * 0.35 * (math.abs(math.sin(pitch)) + (if f > 0 then 0 else math.abs(math.sin(roll))))
	if f > 0 then
		put(c, CFrame.new(at + Vector3.new(side * 9 * off, lift - 46 * off * off, -4 * f)) * CFrame.Angles(0, math.pi + yaw, 0) * foot * CFrame.Angles(pitch, 0, roll) * foot:Inverse(), math.clamp(sy, 0.7, 1.15))
	else
		put(c, CFrame.new(at + Vector3.new(0, lift, 0)) * CFrame.Angles(0, math.pi + yaw, 0) * CFrame.Angles(pitch, 0, roll), math.clamp(sy, 0.7, 1.15))
	end
	-- the rock cracks a little at every blow, then goes to pieces when it falls
	local br = math.max(0, t - TIP - 0.3)
	local shake = if calm then 0 else (0.35 * math.sin(t * 53)) * (jolt + rear * (1 - ss(0, 0.4, br)))
	for j, r in ipairs(c.rock) do
		local a = j * 2.4
		local v = 0.7 + 0.6 * ((j * 0.618) % 1)
		-- (the wide slabs only tilt, or they would hide it; the small blocks fly)
		local spin = if r.part.Size.X > 12 then 0.35 * br * (if j % 2 == 0 then 1 else -1) else a * br
		r.part.CFrame = CFrame.new(at) * CFrame.new(shake, -1.2 * jolt, 0) * r.off * CFrame.new(math.cos(a) * 11 * br * v, (4 * br - 42 * br * br) * v, math.sin(a) * 11 * br) * CFrame.Angles(if r.part.Size.X > 12 then 0 else spin, 0, spin)
	end
	if t >= c.nextPop and t < TIP + 0.9 then
		-- bricks fly off it: at the last hit, then faster and faster
		c.nextPop = if t < 0.1 then 0.55 else t + math.max(0.13, 0.3 - 0.13 * t)
		local sp = Config.Species[Config.BossSpecies(c.boss)]
		local r = Vector3.new(math.random(-9, 9), math.random(math.floor(h * 0.25), math.max(4, math.floor(h * 0.9))), 8)
		call("Vfx", "Bricks", at + r, sp.color, if t < 0.1 then 5 else 3, 2)
		call("Effects", "Sound", "hit", 0.6 + t * 0.2)
	end
	if f > 0.05 and not c.fell then
		c.fell = true
		call("Effects", "Sound", "dice_land", 0.42)
		call("Vfx", "Bricks", at + Vector3.new(0, 2, 6), STONE, 5, 2)
	end
end

-- time is up: a deep crouch, then it leaps off and takes its rock with it
local function leap(c: any, t: number)
	c.falls = t > 0.62
	local gather = ss(0, 0.5, t) * (1 - ss(0.55, 0.65, t))
	local f = math.max(0, t - 0.6)
	local up = 150 * f * f + 26 * f
	local rockUp = 90 * math.max(0, f - 0.12) ^ 2
	local kick = 2.6 * ring(t - 0.6, 0.6) + 1.2 * gather
	for _, r in ipairs(c.rock) do r.part.CFrame = CFrame.new(c.at + Vector3.new(0, rockUp - kick, 0)) * r.off end
	put(c, CFrame.new(c.at + Vector3.new(0, up - 1.2 * gather, 0)) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(-0.16 * gather + 0.12 * math.min(1, f * 5), 0, 0), 1 - 0.2 * gather + 0.13 * math.min(1, f * 8))
end

local function text(c: any)
	if not c.bar then return end
	local left = math.max(0, c.endsAt - Store.ServerNow())
	local pct = math.clamp(math.ceil(c.hp / c.max * 100), 0, 100)
	local s = pct .. "%   " .. string.format("%d:%02d", left // 60, left % 60)
	if s ~= c.text then
		c.text = s
		pcall(function() c.bar:Set(c.hp / c.max, s) end)
	end
end

local function step()
	local now = os.clock()
	if cur then
		local t = now - cur.t0
		pose(cur, t)
		if not cur.landed and t >= DROP then
			cur.landed = true
			call("Effects", "Sound", "dice_land", 0.6)
			call("Vfx", "Bricks", cur.at, STONE, 3, 2)
			call("Vfx", "Bricks", cur.at + Vector3.new(-cur.w * 0.6, 0, 5), STONE2, 3, 2)
			call("Vfx", "Bricks", cur.at + Vector3.new(cur.w * 0.6, 0, 5), STONE2, 3, 2)
		elseif cur.landed and not cur.roared and t >= DROP + CRUNCH + RISE + 0.15 then
			cur.roared = true
			if t < DROP + CRUNCH + RISE + 1 then call("Effects", "Sound", "dice_land", 0.35) end
		end
		text(cur)
	end
	for i = #leaving, 1, -1 do
		local c = leaving[i]
		local t = now - c.gone
		if t > (if c.beaten then FALL else AWAY) then
			c.folder:Destroy()
			table.remove(leaving, i)
		elseif c.beaten then
			die(c, t)
		else
			leap(c, t)
		end
	end
	if not cur and #leaving == 0 and conn then
		conn:Disconnect()
		conn = nil
	end
end

----------------------------------------------------------------------------
-- fights
----------------------------------------------------------------------------
local function finish()
	local c = cur
	if not c then return end
	cur = nil
	c.gone = os.clock()
	c.nextPop = 0
	c.beaten = Store.ServerNow() < c.endsAt - 1 and Store.Get() ~= nil -- (gone before its time = somebody beat it)
	c.at = c.at or B.pos
	if c.sign then c.sign:Destroy() end
	if c.beaten then
		call("Effects", "Sound", "reveal_epic")
		call("Grade", "Flash", "shot")
	end
	table.insert(leaving, c)
end

local function start(p: any)
	local folder = Instance.new("Folder")
	folder.Name = "SFMBoss"
	local c: any = p
	c.folder, c.t0, c.flinch = folder, os.clock(), -10
	c.hp = tonumber(ReplicatedStorage:GetAttribute("SFM_BossHp")) or c.max
	if c.endsAt - Store.ServerNow() < B.seconds - 5 then c.t0 -= 5 end -- joined in the middle: it already stands there
	c.landed = os.clock() - c.t0 > DROP
	c.rock = buildRock(folder, Config.Biomes[c.boss] or { ground = "e2effa" })
	c.model, c.h, c.w = buildMonster(folder, Config.BossSpecies(c.boss))
	local ok, err = pcall(buildSign, c)
	if not ok then warn("[BossShow] sign: " .. tostring(err)) end
	c.rig = buildRig(c.model)
	pcall(function() calm = (game:GetService("GuiService") :: any).ReducedMotionEnabled == true end)
	pose(c, os.clock() - c.t0)
	folder.Parent = workspace
	cur = c
	if not conn then
		conn = RunService.RenderStepped:Connect(function()
			local okS, errS = pcall(step)
			if not okS and not BossShow.Warned then
				BossShow.Warned = true
				warn("[BossShow] " .. tostring(errS))
			end
		end)
	end
end

local function sync()
	local p = BossShow.Parse(ReplicatedStorage:GetAttribute("SFM_Boss"))
	if cur and (not p or p.n ~= cur.n) then finish() end
	if p and not cur and p.endsAt > Store.ServerNow() then start(p) end
end

----------------------------------------------------------------------------
-- shooting
----------------------------------------------------------------------------
-- does a shot along this ray hit the boss? perStud = how forgiving the crosshair is (studs per stud of distance)
function BossShow.Hit(origin: Vector3, dir: Vector3, perStud: number?): (Instance?, Vector3?)
	local c = cur
	if not c or not c.model or not c.landed then return nil, nil end
	local mid = c.at + Vector3.new(0, c.h / 2, 0)
	local t = (mid - origin):Dot(dir)
	if t <= 0 then return nil, nil end
	local p = origin + dir * t
	local d = p - mid
	local slack = (perStud or 0) * t
	local rx, ry = c.w * 1.05 + slack, c.h / 2 * 1.1 + slack
	if (d.X / rx) ^ 2 + (d.Y / ry) ^ 2 > 1 then return nil, nil end
	-- the bullet ends on the body, not beside it
	local x = math.clamp(d.X, -c.w * 0.6, c.w * 0.6)
	local y = math.clamp(d.Y, -c.h * 0.4, c.h * 0.4)
	return c.model, mid + Vector3.new(x, y, math.min(9, c.w * 0.5))
end

-- pitch / yaw (radians) from a camera position to its chest
function BossShow.Look(from: Vector3): (number, number)
	local d = B.pos + Vector3.new(0, B.height * 0.5, 0) - from
	return math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z)), math.atan2(-d.X, -d.Z)
end

local pending = false
-- a shot that hit: asks the server for the damage; show(pos, dmg, crit) runs when the bullet lands (after `dur`)
function BossShow.Shot(pos: Vector3, dur: number, show: (Vector3, number, boolean) -> ())
	if pending then return end
	pending = true
	local t0 = os.clock()
	task.spawn(function()
		local ok, r = pcall(function()
			return Net.Get("BossHit"):InvokeServer()
		end)
		pending = false
		local wait = dur - (os.clock() - t0)
		if wait > 0 then task.wait(wait) end
		if ok and type(r) == "table" and r.ok then
			if cur then
				cur.flinch = os.clock()
				cur.power = if r.crit == true then 1.7 else 1
				cur.side = if cur.side == 1 then -1 else 1
			end
			show(pos, r.dmg, r.crit == true)
		end
	end)
end

function BossShow.Init()
	ReplicatedStorage:GetAttributeChangedSignal("SFM_Boss"):Connect(sync)
	ReplicatedStorage:GetAttributeChangedSignal("SFM_BossHp"):Connect(function()
		local hp = tonumber(ReplicatedStorage:GetAttribute("SFM_BossHp"))
		if cur and hp and hp > 0 then
			if hp < cur.hp and os.clock() - cur.flinch > 0.6 then -- somebody else hit it
				cur.flinch, cur.power, cur.side = os.clock(), 0.7, if cur.side == 1 then -1 else 1
			end
			cur.hp = hp
		end
	end)
	if Store.Get() then
		sync()
	else
		local c
		c = Store.Changed:Connect(function() -- (the server clock is known from the first snapshot on)
			c:Disconnect()
			sync()
		end)
	end
end

return BossShow
