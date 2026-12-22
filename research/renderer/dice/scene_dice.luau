-- v16 dice driver for the GUI renderer: runs the REAL UI/Dice.Play (DiceTray + DiceSim + Dice3D) on a simulated 60 fps
-- clock and either dumps the picture at every time of DCFG.times (render) or checks every frame (DCFG.check).
-- DCFG (prepended by run.py): { tiers, vals, times = {..}, skip = seconds?, skip2 = seconds?, kill = seconds?, lucky, luck = n?, seed, fx = "FULL", side, fps }
local UI = CLIENT_UI
CAMERA.ViewportSize = Vector2.new(SCENE.vw, SCENE.vh)
do -- 3D parts: free properties, working PivotTo with WorldPivot
	local I = getmetatable(Instance.new("Part"))
	local old, idx = I.__newindex, I.__index
	I.__newindex = function(t, k, v)
		local c = rawget(t, "ClassName")
		if (c == "Part" or c == "WedgePart") and k ~= "Parent" then
			assert(k ~= "Size" or (v.X > 0 and v.Y > 0 and v.Z > 0), "bad part size")
			assert(k ~= "CFrame" or v.p.X == v.p.X, "NaN CFrame")
			rawget(t, "_props")[k] = v
			return
		end
		if rawget(t, "_dead") then error("write to a destroyed " .. c) end
		return old(t, k, v)
	end
	local function pivotTo(m, cf)
		local p = rawget(m, "_props").WorldPivot
		local d = cf * p:Inverse()
		for _, q in ipairs(m:GetDescendants()) do
			local pr = rawget(q, "_props")
			if pr.CFrame then pr.CFrame = d * pr.CFrame elseif pr.WorldPivot then pr.WorldPivot = d * pr.WorldPivot end
		end
		rawget(m, "_props").WorldPivot = cf
	end
	I.__index = function(t, k)
		if k == "PivotTo" then return pivotTo end
		return idx(t, k)
	end
end

SIMT = 1000
local realos = os
os = setmetatable({ clock = function() return SIMT end }, { __index = realos })
local RS = game:GetService("RunService")
RS.RenderStepped.Wait = function() coroutine.yield() end
task.wait = function(t)
	local tEnd = SIMT + (t or 0)
	repeat coroutine.yield() until SIMT >= tEnd - 1e-9
	return t
end
math.randomseed(DCFG.seed or 7)
require(CLIENT:FindFirstChild("FxTier")).Set(DCFG.fx or "FULL")
local SOUNDS = {}
require(UI:FindFirstChild("Theme")).Sound = function(n, p, v) table.insert(SOUNDS, { t = SIMT - 1000, n = n, p = p or 1, v = v or 1 }) end

local Dice = require(UI:FindFirstChild("Dice"))
local DiceTray = require(UI:FindFirstChild("DiceTray"))
local tray
do
	local new = DiceTray.new
	DiceTray.new = function(l, o)
		if DCFG.side then o.side = DCFG.side end
		if DCFG.take then o.take = DCFG.take end
		if DCFG.broken then error("broken on purpose") end
		tray = new(l, o)
		return tray
	end
end

local A = Vector2.new(SCENE.vw, SCENE.vh)
local portrait = A.Y > A.X
local s = if portrait then math.min(A.X / 620, A.Y / 1000) else math.min(A.X / 1000, A.Y / 560)
s = math.clamp(s, 0.6, 1.25)
local W, H = A.X / s, A.Y / s
local screen = Instance.new("ScreenGui")
screen.Name = "SnipeUI"
local root = Instance.new("Frame")
root.Name = "Root"
root.BackgroundTransparency = 1
root.Size = UDim2.fromOffset(W, H)
root.Parent = screen
local rs = Instance.new("UIScale")
rs.Scale = s
rs.Parent = root
local roll = Instance.new("Frame")
roll.Name = "Roll"
roll.BackgroundTransparency = 1
roll.Size = UDim2.fromScale(1, 1)
roll.ZIndex = 6
roll.Parent = root

local result = { dice = {}, lucky = DCFG.lucky, luck = DCFG.luck }
for i, t in ipairs(DCFG.tiers) do result.dice[i] = { type = t, value = DCFG.vals[i] } end
local ctx = { W = W, H = H, topInset = 0 }
local co = coroutine.create(function() Dice.Play(roll, result, ctx) end)

local function f3(v) return string.format("%.5f %.5f %.5f", v.X, v.Y, v.Z) end
local function c3(c) return string.format("%.4f %.4f %.4f", c.R, c.G, c.B) end
local SH = { Block = 0, Cylinder = 1, Ball = 2 }
local function dump(k)
	print("#FRAME " .. k)
	gui_dump(screen)
	local v = tray and not tray.dead and tray.vpf
	if v then
		local c = v.CurrentCamera.CFrame
		print("#VPF " .. rawget(v, "_id"))
		print(string.format("%s %s %s %s %.3f", f3(c.p), f3(c.x), f3(c.y), f3(c.z), v.CurrentCamera.FieldOfView))
		print(string.format("%s %s %s", c3(v.Ambient), c3(v.LightColor), f3(v.LightDirection)))
		local out = {}
		for _, p in ipairs(v:GetDescendants()) do
			local cl = p.ClassName
			if (cl == "Part" or cl == "WedgePart") and (p.Transparency or 0) < 0.999 then
				local q = p.CFrame
				table.insert(out, string.format("%d %s %s %s %s %s %s %.3f %d", if cl == "WedgePart" then 3 else SH[p.Shape and p.Shape.Name or "Block"], f3(q.p), f3(q.x), f3(q.y), f3(q.z),
					f3(p.Size), c3(p.Color), p.Transparency or 0, if p.Material and p.Material.Name == "Neon" then 1 else 0))
			end
		end
		print(#out)
		for _, l in ipairs(out) do print(l) end
	end
	print("#ENDFRAME")
end

-- checks -----------------------------------------------------------------
local bad = {}
local function fail(m) if #bad < 12 then table.insert(bad, string.format("%.3f %s", SIMT - 1000, m)) end end
local prev, low, maxStep, maxJump, shownAt = {}, 1, 0, 0, nil
local lastV = {}
local function checkFrame(dt)
	if not tray or tray.dead or not tray.ready then return end
	for i, d in ipairs(tray.dice) do
		local cf = d.body.cf
		if cf.p.Y > -20 then
			local hy = 0.5 * (math.abs(cf.x.Y) + math.abs(cf.y.Y) + math.abs(cf.z.Y))
			low = math.min(low, cf.p.Y - hy)
			-- every part of the body stays above the studs (the Glitch slabs may slip a little)
			local q = prev[i]
			if q and not DCFG.skip then
				local tr = cf.x:Dot(q.x) + cf.y:Dot(q.y) + cf.z:Dot(q.z)
				maxStep = math.max(maxStep, math.deg(math.acos(math.clamp((tr - 1) / 2, -1, 1))))
				maxJump = math.max(maxJump, (cf.p - q.p).Magnitude)
				-- settled dice do not move any more
				if tray.State == "shown" and d.atRest and (cf.p - q.p).Magnitude > 0.004 then fail("die moves after rest " .. i) end
			end
			prev[i] = cf
		end
	end
	if tray.State == "shown" and not shownAt then
		shownAt = SIMT - 1000
	end
	if tray.State == "shown" then
		for i, d in ipairs(tray.dice) do
			-- geometry, not bookkeeping: count the pips whose centre lies on the top side
			local top, n = -1e9, 0
			for _, p in ipairs(d.body.Model:GetDescendants()) do
				if p.Name == "Pip" then top = math.max(top, p.CFrame.p.Y) end
			end
			for _, p in ipairs(d.body.Model:GetDescendants()) do
				if p.Name == "Pip" and p.CFrame.p.Y > top - 0.12 then n += 1 end
			end
			if (SIMT - 1000) - shownAt > 0.15 or DCFG.skip then
				if n ~= d.v or d.body:TopFace() ~= d.v then fail(string.format("die %d type %d shows %d/%d, result %d", i, d.t, n, d.body:TopFace(), d.v)) end
				local want = DCFG.vals[#DCFG.vals + 1 - i]
				if d.v ~= want then fail("order") end
			end
		end
	end
end

local DT = 1 / (DCFG.fps or 60)
local ok, err = coroutine.resume(co)
assert(ok, err)
local tEnd = if DCFG.times then DCFG.times[#DCFG.times] else 15
local ti, plate = 1, nil
local function tap() local dl = roll:FindFirstChild("DiceLayer") if dl then dl.Activated:Fire() end end
local s1, s2, killed = false, false, false
while coroutine.status(co) ~= "dead" and SIMT < 1000 + tEnd + 1e-6 do
	SIMT += DT
	RS.RenderStepped:Fire(DT)
	local t = SIMT - 1000
	if DCFG.skip and not s1 and t >= DCFG.skip then s1 = true; tap() end
	if DCFG.skip2 and not s2 and t >= DCFG.skip2 then s2 = true; tap() end
	if DCFG.kill and not killed and t >= DCFG.kill then
		killed = true
		roll:ClearAllChildren() -- UI torn down in the middle of the roll
	end
	local ok2, err2 = coroutine.resume(co)
	assert(ok2, err2)
	if DCFG.times then
		while DCFG.times[ti] and t >= DCFG.times[ti] - 1e-6 do dump(ti); ti += 1 end
	else
		checkFrame(DT)
		if tray and not tray.dead and tray.State == "shown" then plate = tray.text.Text end
	end
end
if not DCFG.times then
	local last = 0
	print(string.format("#OUT status=%s end=%.3f shown=%s low=%.4f step=%.1f jump=%.3f plate=%s left=%d conns=%d sounds=%d bad=%d", coroutine.status(co), SIMT - 1000,
		tostring(shownAt), low, maxStep, maxJump, tostring(plate), #roll:GetChildren(), #RS.RenderStepped._fns, #SOUNDS, #bad))
	for _, b in ipairs(bad) do print("#BAD " .. b) end
	if DCFG.sounds then for _, q in ipairs(SOUNDS) do print(string.format("#S %.3f %s p=%.2f v=%.2f", q.t, q.n, q.p, q.v)) end end
end
