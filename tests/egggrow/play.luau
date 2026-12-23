-- plays one catch from the egg on, with the real UI/Dice + Cinematic + EggShow + Vfx. Globals: PLAY(opts), SHOW(), HEIGHT()
stubModule(CLIENT, "Audio", setmetatable({ SoundBank = {}, Duck = function(k) DUCKED = k end }, { __index = function() return function() end end }))
stubModule(CLIENT, "Grade", setmetatable({}, { __index = function() return function() end end }))
MODE = "snipe"
HITPOS = Vector3.new(4, 0, -300)
stubModule(CLIENT, "ModeController", { GetMode = function() return MODE end, SetCinematic = function(on) CINE = on end, IsCinematic = function() return CINE end,
	LastHit = function() return { id = 7, pos = HITPOS, t = os.clock() } end, ScopeCamPos = function() return Vector3.new(0, 12, -240) end })
rawset(CLIENT_UI, "_stub", { Bind = function(_, f) STAGEFN = f end })
Config = require(SHARED_FOLDER:FindFirstChild("Config"))
FxTier, Vfx = require(CLIENT:FindFirstChild("FxTier")), require(CLIENT:FindFirstChild("Vfx"))
SND = {}
local Theme = require(CLIENT_UI:FindFirstChild("Theme"))
Theme.Sound = function(n, p, v) table.insert(SND, { t = os.clock(), n = n, p = p or 1, v = v or 1 }) end
local Effects = require(CLIENT:FindFirstChild("Effects"))
Effects.Sound = Theme.Sound
Effects.Loop = function() end
EggShow = require(CLIENT:FindFirstChild("EggShow"))
Dice = require(CLIENT_UI:FindFirstChild("Dice"))
Cinematic = require(CLIENT:FindFirstChild("Cinematic"))
Cinematic.Init()
local A = Vector2.new(VW or 1280, VH or 720)
CAMERA.ViewportSize = A
local s = math.clamp(math.min(A.X / 1000, A.Y / 560), 0.6, 1.25)
W, H = A.X / s, A.Y / s
SCREEN = Instance.new("ScreenGui")
local root = Instance.new("Frame")
root.BackgroundTransparency, root.Size, root.Parent = 1, UDim2.fromOffset(W, H), SCREEN
local rs = Instance.new("UIScale") rs.Scale, rs.Parent = s, root
ROLL = Instance.new("Frame")
ROLL.Name, ROLL.BackgroundTransparency, ROLL.Size, ROLL.ZIndex, ROLL.Parent = "Roll", 1, UDim2.fromScale(1, 1), 6, root
function LAYER() return ROLL:FindFirstChild("DiceLayer") end
function TAP() local l = LAYER() if l then l.Activated:Fire() end end
local PRESS = { UserInputType = Enum.UserInputType.MouseButton1 }
function DOWN() local l = LAYER() if l then l.InputBegan:Fire(PRESS) end end
function LIFT() local l = LAYER() if l then l.InputEnded:Fire(PRESS) l.Activated:Fire() end end
function FIRST(rarity) for i, sp in ipairs(Config.Species) do if sp.rarity == rarity and i % 8 ~= 0 then return i end end return 1 end
-- o: s, z, m, odds?, luck?, noStage?, egg (quest egg, walk mode), quick?
function PLAY(o)
	STAGES, SND = {}, {}
	local pet = { s = o.s or 1, z = o.z or 1, m = o.m or 1 }
	local res = { ok = true, wildId = if o.egg then nil else 7, egg = o.egg, dice = {}, luck = o.luck, pet = pet, odds = o.odds or Config.Odds(pet) }
	if o.quick then EggShow.Seen[pet.z] = 10 else EggShow.Seen = {} end
	local ctx = { W = W, H = H, topInset = 60, Stage = function(n, r)
		local l = LAYER()
		if n == "hatch" and l then HATCHED = { odds = l.Odds.Text, word = l:FindFirstChild("SizeWord") and l.SizeWord.Text } end
		table.insert(STAGES, { n = n, t = os.clock() }) STAGEFN(n, r) end, HasStage = function() return not o.noStage end }
	DONE, RESULT, HATCHED = false, res, nil
	if not o.noStage then ctx.Stage("start", res) if o.settleCam then RUN(o.settleCam) end end
	T0 = os.clock()
	task.spawn(function()
		local ok, err = pcall(Dice.Play, ROLL, res, ctx)
		PLAYERR = if ok then nil else err
		DONE = true
	end)
	return res, ctx
end
function SHOW() return EggShow.Current end
-- visible extent of the egg on the screen, in screen heights: top, bottom, half width of the part list
function PROJECT(parts)
	local cf, tan = CAMERA.CFrame, math.tan(math.rad(CAMERA.FieldOfView) / 2)
	local lo, hi, l, r = 1e9, -1e9, 1e9, -1e9
	for _, p in ipairs(parts) do
		if p.Transparency < 0.9 then
			local c, z = p.CFrame, p.Size * 0.5
			for i = 0, 7 do
				local w = c.p + c.x * (if i % 2 == 0 then z.X else -z.X) + c.y * (if i // 2 % 2 == 0 then z.Y else -z.Y) + c.z * (if i < 4 then z.Z else -z.Z)
				local v = cf:PointToObjectSpace(w)
				if v.Z < -0.3 then
					local y, x = v.Y / -v.Z / tan, v.X / -v.Z / tan
					lo, hi, l, r = math.min(lo, y), math.max(hi, y), math.min(l, x), math.max(r, x)
				end
			end
		end
	end
	return (1 - hi) / 2, (1 - lo) / 2, l / 2, r / 2
end
function HEIGHT()
	local sh = SHOW()
	if not sh or not sh.egg or not sh.egg.model.Parent then return nil end
	local a, b, l, r = PROJECT(sh.egg.parts)
	return b - a, a, b, l, r
end
