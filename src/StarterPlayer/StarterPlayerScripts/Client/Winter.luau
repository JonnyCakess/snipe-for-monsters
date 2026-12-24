-- Snipe for Monsters :: v25 the sky of the winter event: falling snow round the camera while the event runs
-- (ReplicatedStorage SFM_Event) and fireworks over the lane while SFM_Fireworks is on. Rules: Server/EventService.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Client = script.Parent
local FxTier = require(Client:WaitForChild("FxTier")) :: any
local Effects = require(Client:WaitForChild("Effects")) :: any

local Winter = {}
local TEX = "rbxasset://textures/particles/sparkles_main.dds"
local RATE = { FULL = 110, LITE = 40, OFF = 0 }
local COLORS = { Color3.fromRGB(255, 80, 70), Color3.fromRGB(255, 210, 70), Color3.fromRGB(80, 200, 255), Color3.fromRGB(120, 255, 130), Color3.fromRGB(255, 110, 230), Color3.new(1, 1, 1) }

local host: Part? = nil
local snow: ParticleEmitter? = nil
local nextRocket = 0
local rockets: { any } = {}

local function invisible(name: string, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = name, size, 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	return p
end

local function tier(): string
	local ok, t = pcall(FxTier.Get)
	return if ok and RATE[t] then t else "FULL"
end

local function setSnow(on: boolean)
	if on and not host then
		local h = invisible("Snow", Vector3.new(110, 1, 110))
		local e = Instance.new("ParticleEmitter")
		e.Texture = TEX
		e.Color = ColorSequence.new(Color3.new(1, 1, 1))
		e.LightEmission = 0.35
		e.LightInfluence = 0.4
		e.Size = NumberSequence.new(0.34, 0.5)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(0.85, 0.15), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(4.5, 6)
		e.Speed = NumberRange.new(8, 12)
		e.SpreadAngle = Vector2.new(14, 14)
		e.Acceleration = Vector3.new(1.2, 0, 0.6)
		e.RotSpeed = NumberRange.new(-60, 60)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Rate = RATE[tier()]
		e.Parent = h
		h.Parent = workspace
		host, snow = h, e
	elseif not on and host then
		host:Destroy()
		host, snow = nil, nil
	end
end

local function burst(at: Vector3, color: Color3, full: boolean)
	local p = invisible("Firework", Vector3.one)
	p.Position = at
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX
	e.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	e.LightEmission = 1
	e.Size = NumberSequence.new(3.4, 0.4)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1.3, 2)
	e.Speed = NumberRange.new(34, 46)
	e.Drag = 1.6
	e.Acceleration = Vector3.new(0, -14, 0)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Enabled = false
	e.Parent = p
	p.Parent = workspace
	e:Emit(if full then 90 else 40)
	pcall(Effects.PlayAt, "hit", at, 0.5)
	task.delay(2.3, function() p:Destroy() end)
end

local function step(dt: number)
	local cam = workspace.CurrentCamera
	if not cam then return end
	if host then
		(host :: Part).CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(cam.CFrame.LookVector.X * 25, 32, cam.CFrame.LookVector.Z * 25))
	end
	local now = os.clock()
	if ReplicatedStorage:GetAttribute("SFM_Fireworks") == true and now >= nextRocket and tier() ~= "OFF" then
		nextRocket = now + math.random() * 0.7 + 0.25
		-- in front of whoever looks down the lane, and over the plots for everybody else
		local z = if math.random() < 0.6 then -math.random(60, 190) else math.random(120, 210)
		local to = Vector3.new(math.random(-110, 110), math.random(75, 120), z)
		local p = invisible("Rocket", Vector3.new(0.8, 3, 0.8))
		p.Transparency, p.Material, p.Color = 0, Enum.Material.Neon, Color3.fromRGB(255, 220, 140)
		p.Parent = workspace
		table.insert(rockets, { p = p, from = Vector3.new(to.X, 10, to.Z), to = to, t = 0, c = COLORS[math.random(#COLORS)] })
	end
	for i = #rockets, 1, -1 do
		local r = rockets[i]
		r.t += dt / 0.9
		if r.t >= 1 then
			r.p:Destroy()
			table.remove(rockets, i)
			burst(r.to, r.c, tier() == "FULL")
		else
			r.p.Position = r.from:Lerp(r.to, 1 - (1 - r.t) ^ 2)
		end
	end
end

function Winter.Init()
	local conn: RBXScriptConnection? = nil
	local function sync()
		local on = ReplicatedStorage:GetAttribute("SFM_Event") == true
		setSnow(on)
		if on and not conn then
			conn = RunService.RenderStepped:Connect(step)
		elseif not on and conn then
			conn:Disconnect()
			conn = nil
			for _, r in ipairs(rockets) do r.p:Destroy() end
			table.clear(rockets)
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal("SFM_Event"):Connect(sync)
	sync()
	task.spawn(function() -- (the graphics level can change while playing)
		while true do
			task.wait(5)
			if snow then (snow :: ParticleEmitter).Rate = RATE[tier()] end
		end
	end)
end

return Winter
