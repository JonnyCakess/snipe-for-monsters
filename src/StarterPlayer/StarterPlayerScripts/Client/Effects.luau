-- Snipe for Monsters :: client visual effects (tracers, confetti bursts) + the old sound API.
-- API: Init(), Tracer(fromPos, toPos, color?), Bullet(fromPos, toPos, color?, duration?) (yields until it
-- lands), Flash(pos, diameter?, color?) (big white impact flash), Burst(pos, color?, scale?),
-- Sound(name, pitchMul?, volMul?), Loop(name, level, pitchMul?, fadeRate?), Ambient(biome?), SetMuted(on), IsMuted(),
-- DownArrow(size, withShaft?) -> BillboardGui (yellow tutorial arrow)
-- All AUDIO lives in Client/Audio.luau (sound bank, mix bus, ducking, beds, sweeteners, spots, music); the
-- sound functions below are thin wrappers kept so every existing call site works unchanged.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Audio = require(script.Parent:WaitForChild("Audio"))

local Effects = {}

----------------------------------------------------------------------------
-- SOUND (wrappers around Client/Audio.luau; see that file + README "Sounds" for the bank and slots)
----------------------------------------------------------------------------
Effects.SoundBank = Audio.SoundBank -- same table: modules may add entries (BulletCam does)
Effects.Audio = Audio

-- Effects.Sound(name, pitchMul?, volumeMul?) - fire-and-forget, throttled, never errors
function Effects.Sound(name: string, pitchMul: number?, volMul: number?)
	Audio.Sound(name, pitchMul, volMul)
end

-- Effects.Loop(name, level 0..2, pitchMul?, fadeRate?) fades a looped bank sound toward level * volume
function Effects.Loop(name: string, level: number?, pitchMul: number?, fadeRate: number?)
	Audio.Loop(name, level, pitchMul, fadeRate)
end

function Effects.StopLoops()
	Audio.StopLoops()
end

-- biome ambience: Effects.Ambient(biomeIndex | nil) (scope camera over biome b / back in the lobby)
function Effects.Ambient(biome: number?)
	Audio.SetBiome(biome)
end

function Effects.SetMuted(on: boolean)
	Audio.SetMuted(on)
end

function Effects.IsMuted(): boolean
	return Audio.IsMuted()
end

-- new audio entry points (pass-through)
function Effects.PlayAt(name: string, pos: Vector3, pitchMul: number?, volMul: number?)
	Audio.PlayAt(name, pos, pitchMul, volMul)
end

function Effects.Duck(kind: string)
	Audio.Duck(kind)
end

function Effects.Stinger(name: string?)
	Audio.Stinger(name)
end

function Effects.SetVolume(kind: string, v: number)
	Audio.SetVolume(kind, v)
end

function Effects.GetVolume(kind: string): number
	return Audio.GetVolume(kind)
end

----------------------------------------------------------------------------
-- VISUALS
----------------------------------------------------------------------------
local fxFolder: Folder? = nil
local rng = Random.new()

local function getFxFolder(): Folder
	if fxFolder and fxFolder.Parent then
		return fxFolder
	end
	local f = workspace:FindFirstChild("ClientFX")
	if not f then
		f = Instance.new("Folder")
		f.Name = "ClientFX"
		f.Parent = workspace
	end
	fxFolder = f :: Folder
	return fxFolder :: Folder
end

local function newPart(): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

function Effects.Init()
	Audio.Init()
	getFxFolder()
end

local function muzzleFlash(folder: Folder, pos: Vector3)
	local f = newPart()
	f.Name = "Flash"
	f.Shape = Enum.PartType.Ball
	f.Size = Vector3.new(0.9, 0.9, 0.9)
	f.CFrame = CFrame.new(pos)
	f.Color = Color3.new(1, 1, 0.85)
	f.Transparency = 0.1
	f.Parent = folder
	TweenService:Create(f, TweenInfo.new(0.1), { Transparency = 1, Size = Vector3.new(0.1, 0.1, 0.1) }):Play()
	Debris:AddItem(f, 0.25)
end

local function impactSpark(folder: Folder, pos: Vector3, col: Color3, grow: number)
	local s = newPart()
	s.Name = "Impact"
	s.Shape = Enum.PartType.Ball
	s.Size = Vector3.new(0.4, 0.4, 0.4)
	s.CFrame = CFrame.new(pos)
	s.Color = col
	s.Transparency = 0.1
	s.Parent = folder
	TweenService:Create(s, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Transparency = 1,
		Size = Vector3.new(grow, grow, grow),
	}):Play()
	Debris:AddItem(s, 0.3)
end

-- Big glowing flash ball (white by default) that pops and fades. `diameter` = final size in studs.
function Effects.Flash(pos: Vector3, diameter: number?, color: Color3?)
	pcall(function()
		local folder = getFxFolder()
		local dia = math.clamp(tonumber(diameter) or 6, 0.5, 200)
		local col = color or Color3.new(1, 1, 1)
		local core = newPart()
		core.Name = "FlashCore"
		core.Shape = Enum.PartType.Ball
		core.Size = Vector3.one * (dia * 0.25)
		core.CFrame = CFrame.new(pos)
		core.Color = col
		core.Transparency = 0
		core.Parent = folder
		TweenService:Create(core, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
			Size = Vector3.one * dia,
		}):Play()
		Debris:AddItem(core, 0.4)
		local halo = newPart()
		halo.Name = "FlashHalo"
		halo.Shape = Enum.PartType.Ball
		halo.Size = Vector3.one * (dia * 0.5)
		halo.CFrame = CFrame.new(pos)
		halo.Color = col
		halo.Transparency = 0.55
		halo.Parent = folder
		TweenService:Create(halo, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
			Size = Vector3.one * (dia * 1.6),
		}):Play()
		Debris:AddItem(halo, 0.5)
		local light = Instance.new("PointLight")
		light.Color = col
		light.Brightness = 6
		light.Range = math.clamp(dia * 2, 8, 60)
		light.Parent = core
		TweenService:Create(light, TweenInfo.new(0.3), { Brightness = 0 }):Play()
	end)
end

function Effects.Tracer(fromPos: Vector3, toPos: Vector3, color: Color3?)
	pcall(function()
		local d = toPos - fromPos
		local len = d.Magnitude
		if len < 0.05 or len ~= len then
			return
		end
		local col = color or Color3.fromRGB(255, 240, 120)
		local folder = getFxFolder()

		-- beam
		local p = newPart()
		p.Name = "Tracer"
		p.Size = Vector3.new(0.22, 0.22, len)
		p.CFrame = CFrame.lookAt(fromPos + d / 2, toPos)
		p.Color = col
		p.Transparency = 0.05
		p.Parent = folder
		TweenService:Create(p, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
			Size = Vector3.new(0.03, 0.03, len),
		}):Play()
		Debris:AddItem(p, 0.3)

		muzzleFlash(folder, fromPos)
		impactSpark(folder, toPos, col, math.clamp(len / 80, 1.2, 6))
	end)
end

-- Fast glowing bullet with a trail flying from -> to over `duration` seconds (default 0.18).
-- Yields until the bullet lands (also when something fails, so callers can rely on the timing).
function Effects.Bullet(fromPos: Vector3, toPos: Vector3, color: Color3?, duration: number?)
	local dur = math.clamp(tonumber(duration) or 0.18, 0.03, 1)
	local t0 = os.clock()
	pcall(function()
		local d = toPos - fromPos
		local len = d.Magnitude
		if len < 0.05 or len ~= len then
			return
		end
		local col = color or Color3.fromRGB(255, 240, 120)
		local folder = getFxFolder()
		local dir = d / len
		muzzleFlash(folder, fromPos)

		local b = newPart()
		b.Name = "Bullet"
		b.Size = Vector3.new(0.3, 0.3, 1.8)
		b.Color = col:Lerp(Color3.new(1, 1, 1), 0.35)
		b.CFrame = CFrame.lookAt(fromPos, toPos)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.15, 0)
		a0.Parent = b
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.15, 0)
		a1.Parent = b
		local tr = Instance.new("Trail")
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.FaceCamera = true
		tr.LightEmission = 1
		tr.Lifetime = math.max(0.08, dur * 0.6)
		tr.MinLength = 0
		tr.Color = ColorSequence.new(Color3.new(1, 1, 1), col)
		tr.Transparency = NumberSequence.new(0.05, 1)
		tr.WidthScale = NumberSequence.new(1, 0.15)
		tr.Parent = b
		b.Parent = folder
		Debris:AddItem(b, dur + 1)

		local cam = workspace.CurrentCamera
		while true do
			local t = math.min((os.clock() - t0) / dur, 1)
			local pos = fromPos + d * t
			-- keep it visible on screen at any distance / zoom
			local w = 0.3
			if cam then
				local tanHalf = math.tan(math.rad(cam.FieldOfView) / 2)
				w = math.clamp(0.008 * (pos - cam.CFrame.Position).Magnitude * tanHalf, 0.3, 6)
			end
			b.Size = Vector3.new(w, w, w * 6)
			a0.Position = Vector3.new(0, w * 0.5, 0)
			a1.Position = Vector3.new(0, -w * 0.5, 0)
			b.CFrame = CFrame.lookAt(pos, pos + dir)
			if t >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
		b.Transparency = 1
		impactSpark(folder, toPos, col, math.clamp(len / 60, 1.5, 9))
		-- big white impact flash, sized to stay chunky on screen at any zoom
		local dia = 5
		if cam then
			local tanHalf = math.tan(math.rad(cam.FieldOfView) / 2)
			dia = math.clamp(0.16 * 2 * (toPos - cam.CFrame.Position).Magnitude * tanHalf, 4, 80)
		end
		Effects.Flash(toPos, dia)
	end)
	local left = dur - (os.clock() - t0)
	if left > 0.01 then
		task.wait(left)
	end
end

-- Yellow "down arrow" BillboardGui (tutorial marker) built from stacked frames (no font/image dependency):
-- a dark outline arrow with a yellow arrow on top. withShaft = big arrow with a stem; otherwise a plain
-- triangle. The caller sets Adornee/offset/Parent. Returns the BillboardGui.
local ARROW_YELLOW = Color3.fromRGB(255, 221, 40)
local ARROW_DARK = Color3.fromRGB(40, 30, 10)

local function arrowShape(parent: Instance, color: Color3, inset: number, withShaft: boolean, z: number)
	-- shape in a unit box: shaft top part (0..0.42 high when withShaft), triangle head below
	local headTop = withShaft and 0.4 or 0
	local rows = 9
	local headH = 1 - headTop
	if withShaft then
		local shaft = Instance.new("Frame")
		shaft.Name = "Shaft"
		shaft.BorderSizePixel = 0
		shaft.BackgroundColor3 = color
		shaft.AnchorPoint = Vector2.new(0.5, 0)
		shaft.Position = UDim2.fromScale(0.5, inset)
		shaft.Size = UDim2.fromScale(0.42 - inset * 2, headTop - inset + 0.02)
		shaft.ZIndex = z
		shaft.Parent = parent
	end
	for i = 1, rows do
		local t = (i - 1) / rows
		local w = (1 - t) - inset * 2.2
		if w <= 0.02 then
			break
		end
		local r = Instance.new("Frame")
		r.Name = "Row" .. i
		r.BorderSizePixel = 0
		r.BackgroundColor3 = color
		r.AnchorPoint = Vector2.new(0.5, 0)
		r.Position = UDim2.fromScale(0.5, headTop + t * headH + (i == 1 and inset * 0.6 or 0))
		r.Size = UDim2.fromScale(w, headH / rows + 0.004 - (i == 1 and inset * 0.6 or 0))
		r.ZIndex = z
		r.Parent = parent
	end
end

function Effects.DownArrow(size: UDim2, withShaft: boolean?): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Name = "TutorialArrow"
	bb.Size = size
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.MaxDistance = 100000
	bb.ClipsDescendants = false
	local holder = Instance.new("Frame")
	holder.Name = "Arrow"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = bb
	arrowShape(holder, ARROW_DARK, 0, withShaft == true, 1)
	arrowShape(holder, ARROW_YELLOW, 0.07, withShaft == true, 2)
	return bb
end

function Effects.Burst(pos: Vector3, color: Color3?, scale: number?)
	pcall(function()
		local sc = scale or 1
		local folder = getFxFolder()
		local count = math.clamp(math.floor(12 * sc + 0.5), 4, 16)
		local base = color or Color3.fromRGB(255, 220, 80)
		local bh, bs, bv = base:ToHSV()
		for _ = 1, count do
			local c = newPart()
			c.Name = "Confetti"
			local sz = rng:NextNumber(0.35, 0.75) * math.max(sc, 0.35)
			c.Size = Vector3.new(sz, sz, sz)
			c.CFrame = CFrame.new(pos) * CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), 0)
			-- mix the base colour with some bright confetti hues
			if rng:NextNumber() < 0.6 then
				c.Color = Color3.fromHSV((bh + rng:NextNumber(-0.06, 0.06)) % 1, math.clamp(bs, 0.3, 1), math.max(bv, 0.8))
			else
				c.Color = Color3.fromHSV(rng:NextNumber(), 0.75, 1)
			end
			c.Parent = folder
			local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.3, 1.3), rng:NextNumber(-1, 1))
			if dir.Magnitude < 0.01 then
				dir = Vector3.yAxis
			end
			dir = dir.Unit * rng:NextNumber(3, 7) * sc
			local t = rng:NextNumber(0.45, 0.75)
			local goal = CFrame.new(pos + dir) * CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28))
			TweenService:Create(c, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = goal }):Play()
			TweenService:Create(c, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Size = Vector3.new(0.05, 0.05, 0.05),
				Transparency = 0.6,
			}):Play()
			Debris:AddItem(c, t + 0.1)
		end
		-- sparkle pop
		local holder = newPart()
		holder.Name = "BurstEmitter"
		holder.Transparency = 1
		holder.Size = Vector3.new(0.2, 0.2, 0.2)
		holder.CFrame = CFrame.new(pos)
		holder.Parent = folder
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(base, Color3.new(1, 1, 1))
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2 * sc), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new(0, 1)
		pe.Lifetime = NumberRange.new(0.4, 0.8)
		pe.Speed = NumberRange.new(6 * sc, 14 * sc)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Drag = 4
		pe.Rate = 0
		pe.Enabled = false
		pe.Parent = holder
		pe:Emit(math.floor(20 * sc + 0.5))
		Debris:AddItem(holder, 1.2)
	end)
end

return Effects
