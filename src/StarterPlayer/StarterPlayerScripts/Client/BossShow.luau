-- Snipe for Monsters :: v23 the WEEKLY BOSS on screen (rules: Server/BossService.luau, numbers: Config.Boss).
-- A giant zone boss on a flying LEGO rock over the start of the lane: drops in, sways, flinches at every hit, topples when it
-- is beaten and flies off when time runs out. Its name, health and time stand over its head. Nothing runs between fights.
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
local DROP, FALL = 0.9, 1.5 -- seconds: fall from the sky, topple at the end

local cur: any = nil -- the boss that can be shot { boss, n, endsAt, max, hp, model, rest, h, w, rock, folder, t0, flinch, out }
local leaving: { any } = {} -- fallen / flown off, still moving
local conn: RBXScriptConnection? = nil
local modules: { [string]: any } = {}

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

local function pose(c: any, t: number)
	local at = BossShow.Place(t)
	c.at = at
	for _, r in ipairs(c.rock) do
		r.part.CFrame = CFrame.new(at) * r.off
	end
	local cf = CFrame.new(at) * CFrame.Angles(0, math.pi + math.cos(t * 0.35) * 0.25, 0) -- looks at the players
	cf *= CFrame.Angles(math.sin(t * 1.7) * 0.03, 0, math.sin(t * 1.15) * 0.06)
	local f = (os.clock() - c.flinch) / 0.22
	if f < 1 then cf *= CFrame.Angles(math.sin(f * math.pi) * 0.16, 0, 0) * CFrame.new(0, math.sin(f * math.pi) * 0.6, 0) end
	if c.model then c.model:PivotTo(cf) end
	if c.anchor then c.anchor.CFrame = CFrame.new(at + Vector3.new(0, c.h + 5, 0)) end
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
		end
		text(cur)
	end
	for i = #leaving, 1, -1 do
		local c = leaving[i]
		local t = now - c.gone
		if t > FALL + 0.4 then
			c.folder:Destroy()
			table.remove(leaving, i)
		elseif c.beaten then
			-- the boss topples backwards off the rock, the rock breaks apart under it
			if c.model then
				c.model:PivotTo(CFrame.new(c.at + Vector3.new(0, 5 * t - 44 * t * t, -10 * t)) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(math.min(2.4, 1.9 * t * t + 0.4 * t), 0, 0.3 * t))
			end
			for j, r in ipairs(c.rock) do
				local a = j * 2.4
				r.part.CFrame = CFrame.new(c.at) * r.off * CFrame.new(math.cos(a) * 9 * t, 6 * t - 40 * t * t, math.sin(a) * 9 * t) * CFrame.Angles(a * t, 0, 2 * t)
			end
			if t >= c.nextPop and t < 0.9 then
				c.nextPop = t + 0.16
				local sp = Config.Species[Config.BossSpecies(c.boss)]
				local r = Vector3.new(math.random(-14, 14), math.random(2, math.floor(c.h)), 10)
				call("Vfx", "Bricks", c.at + r, sp.color, 3, 2)
				call("Effects", "Sound", "hit", 0.7 + t * 0.4)
			end
		else
			local up = CFrame.new(c.at + Vector3.new(0, 90 * t * t, 0))
			for _, r in ipairs(c.rock) do r.part.CFrame = up * r.off end
			if c.model then c.model:PivotTo(up * CFrame.Angles(0, math.pi, 0)) end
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
			if cur then cur.flinch = os.clock() end
			show(pos, r.dmg, r.crit == true)
		end
	end)
end

function BossShow.Init()
	ReplicatedStorage:GetAttributeChangedSignal("SFM_Boss"):Connect(sync)
	ReplicatedStorage:GetAttributeChangedSignal("SFM_BossHp"):Connect(function()
		local hp = tonumber(ReplicatedStorage:GetAttribute("SFM_BossHp"))
		if cur and hp and hp > 0 then cur.hp = hp end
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
