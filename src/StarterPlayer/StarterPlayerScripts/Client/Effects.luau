-- Snipe for Monsters :: general client effects (drawn by Client/Vfx.luau since v18) + the old sound API.
-- API: Init(), Tracer(fromPos, toPos, color?), Bullet(fromPos, toPos, color?, duration?) (yields until it
-- lands), Flash(pos, diameter?, color?) (flat ink-edged star), Burst(pos, color?, scale?, pri?) (studded bricks + star),
-- Sound(name, pitchMul?, volMul?), Loop(name, level, pitchMul?, fadeRate?), Ambient(biome?), SetMuted(on), IsMuted(),
-- DownArrow(size, withShaft?) -> BillboardGui (yellow tutorial arrow)
-- All AUDIO lives in Client/Audio.luau (sound bank, mix bus, ducking, beds, sweeteners, spots, music); the
-- sound functions below are thin wrappers kept so every existing call site works unchanged.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Audio = require(script.Parent:WaitForChild("Audio"))
local Vfx = require(script.Parent:WaitForChild("Vfx")) -- v18: every shape is drawn there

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

-- Flat star that pops and flies apart. `diameter` = size in studs.
function Effects.Flash(pos: Vector3, diameter: number?, color: Color3?)
	Vfx.Star(pos, math.clamp(tonumber(diameter) or 6, 0.5, 40) * 0.5, color)
end

function Effects.Tracer(fromPos: Vector3, toPos: Vector3, color: Color3?)
	Vfx.Tracer(fromPos, toPos, color)
end

-- Fast brass bullet with an ink-edged trail flying from -> to over `duration` seconds (default 0.18).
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

		local b = newPart()
		b.Name = "Bullet"
		b.Size = Vector3.new(0.3, 0.3, 1.8)
		b.Color = Color3.fromRGB(255, 236, 170)
		b.CFrame = CFrame.lookAt(fromPos, toPos)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.15, 0)
		a0.Parent = b
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.15, 0)
		a1.Parent = b
		local a2, a3 = Instance.new("Attachment"), Instance.new("Attachment")
		a2.Parent, a3.Parent = b, b
		-- two trails: the ink edge, and the colour a little nearer to the camera
		for i, c in ipairs({ Color3.fromRGB(17, 12, 26), col }) do
			local tr = Instance.new("Trail")
			tr.Attachment0 = if i == 1 then a0 else a2
			tr.Attachment1 = if i == 1 then a1 else a3
			tr.FaceCamera = true
			tr.LightEmission, tr.LightInfluence = 0, 0
			tr.Lifetime = math.max(0.08, dur * 0.6)
			tr.MinLength = 0
			tr.Color = ColorSequence.new(c)
			tr.Transparency = NumberSequence.new(0)
			tr.WidthScale = NumberSequence.new(1, 0)
			tr.Parent = b
		end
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
			a0.Position, a1.Position = Vector3.new(0, w * 0.75, w), Vector3.new(0, -w * 0.75, w)
			a2.Position, a3.Position = Vector3.new(0, w * 0.4, 0), Vector3.new(0, -w * 0.4, 0)
			b.CFrame = CFrame.lookAt(pos, pos + dir)
			if t >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
		b.Transparency = 1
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

-- studded bricks that fly and bounce + a small star. pri 1 = something another player did (smaller share of the pool)
function Effects.Burst(pos: Vector3, color: Color3?, scale: number?, pri: number?)
	Vfx.Bricks(pos, color, scale, pri)
end

return Effects
