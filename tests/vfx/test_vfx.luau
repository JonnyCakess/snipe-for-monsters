-- v18 effects: every function, all tiers, budgets, own shots before other players', nothing left behind, no full-screen white,
-- comfort (one highlight pose, no strobing), errors in a shape never stop the others.
local Client = Instance.new("Folder")
Client.Name = "Client"
MODULE(SHARED, "Config", "Config")
MODULE(Client, "FxTier", "FxTier")
MODULE(Client, "Vfx", "Vfx")
local Config, Vfx, Tier = require(SHARED.Config), require(Client.Vfx), require(Client.FxTier)
local P, F = 0, 0
local function check(c, m) if c then P += 1 else F += 1 print("FAIL: " .. m) end end
local LIVE, new0 = 0, Instance.new
local Inst = getmetatable(new0("Folder"))
Instance.new = function(c) LIVE += 1 return new0(c) end
local d0 = Inst.Destroy
function Inst:Destroy() if not rawget(self, "_destroyed") then LIVE -= 1 end d0(self) end
local V = Vector3.new
local cam = workspace.CurrentCamera
cam.CFrame = CFrame.lookAt(V(0, 8, 20), V(0, 3, 0))
local target = Instance.new("Model") target.Parent = workspace
local gui = Instance.new("Frame")
local store = { Changed = NEW_SIGNAL() }
Vfx.Watch(store)
LOCAL_PLAYER:SetAttribute("PlotIndex", 2)
local BASE = LIVE
local at = V(0, 3, 0)
local cases = {}
for g = 1, 21 do cases["muzzle " .. g] = function() Vfx.Muzzle(at, V(0, 0, -1), g) end end
for r = 1, 12 do
	cases["catch " .. r] = function() Vfx.Catch(at, { rarity = r, color = Color3.new(0.1, 0.1, 0.1), height = 6, ground = 0, model = target }) end
	cases["held " .. r] = function()
		local a, b = Vfx.Swirl(at, { rarity = r, scale = 1 }), Vfx.Rays(at, { rarity = r, r = 9 })
		task.delay(0.8, function() a:Stop() b:Stop() end)
	end
end
for z = 1, 8 do for m = 1, #Config.Mutations do
	cases["reveal " .. z .. "/" .. m] = function() Vfx.Reveal(at, { height = 6 + z, rarity = 8, color = Color3.new(1, 0, 0), z = z, m = m, ground = 0 }) end
end end
for _, h in ipairs({ 2, 7, 20 }) do cases["impact " .. h] = function() Vfx.Impact(at, { height = h, color = Color3.new(1, 0, 0), gun = 3, model = target, ground = 0, dir = V(0, 0, -1) }) end end
for i = 1, #Config.Dummies do cases["train " .. i] = function() for _ = 1, 31 do Vfx.TrainHit(at, i, true) FRAME() end end end
for n = 1, 3 do cases["crack " .. n] = function() Vfx.EggCrack(at, n, 2, Color3.new(1, 1, 0)) end end
cases.miss = function() Vfx.Miss(at) end
cases.miss2 = function() Vfx.Miss(V(0, 0, 0), nil, V(0, -0.1, -1)) Vfx.Miss(V(40, 6, 0), nil, V(1, 0, -1)) end
cases.near = function() Vfx.NearMiss(at, V(0, 0, -1), 4) end
cases.far = function() Vfx.TooFar(at) end
cases.slow = function() Vfx.TooSlow(at) end
cases.hoop = function() Vfx.Hoop(at, V(0, 0, -1), 5) end
cases.tracer = function() Vfx.Tracer(at, V(0, 3, -40), nil) end
cases.lines = function() Vfx.FlightLines(true, nil) Vfx.FlightLines(true, nil) task.delay(0.4, Vfx.FlightLines, false) end
cases.lost = function() Vfx.FlightLines(true, nil) end -- nobody switches them off
cases.star = function() Vfx.Star(at, 3, nil) end
cases.bricks = function() Vfx.Bricks(at, nil, 2) end
cases.cash = function() Vfx.CashPop(gui, 10, 10, 8, 1e9) end
cases.snapshot = function() store.Changed:Fire({ cap = 3, unlocked = 1 }) store.Changed:Fire({ cap = 5, unlocked = 2 }) end
cases.bad = function() Vfx.Muzzle(at, V(0, 0, -1), "x") Vfx.Impact(at) Vfx.Catch(at) Vfx.Reveal(at) Vfx.Tracer(at, at) Vfx.Bricks(at, nil, nil) Vfx.Miss(at, nil) end
local names = {}
for k in pairs(cases) do table.insert(names, k) end
table.sort(names)
local function bars() local n = 0 for _, b in ipairs(gui:GetChildren()) do n += 1 end return n end
for _, tier in ipairs({ "Full", "Lite", "Off" }) do
	Tier.Set(tier)
	local worst, worstName = 0, ""
	for _, k in ipairs(names) do
		WARNS = 0
		cases[k]()
		local seen = 0
		for _ = 1, 260 do
			FRAME()
			local s = Vfx.Stats()
			check(s.stroke <= s.caps.stroke and s.chip <= s.caps.chip and s.disc <= s.caps.disc, tier .. " " .. k .. ": over budget")
			seen = math.max(seen, s.stroke)
			local hl = 0
			for _, d in ipairs(workspace.ClientVfx and workspace.ClientVfx:GetChildren() or {}) do
				if d.ClassName == "Highlight" then hl += 1 end
				if d.ClassName == "Beam" and d.Enabled then
					local w = math.max(d.Width0, d.Width1)
					if w ~= w or w > 60 then check(false, tier .. " " .. k .. ": width " .. w) end
					local cc = d.Color[1]
					if cc.R > 0.98 and cc.G > 0.98 and cc.B > 0.98 and w > 3 then check(false, k .. ": big white shape") end
				end
			end
			check(hl <= 1, k .. ": one highlight pose at a time")
			if s.live == 0 then break end
		end
		if seen > worst then worst, worstName = seen, k end
		local s = Vfx.Stats()
		check(s.live == 0 and s.stroke == 0 and s.chip == 0 and s.disc == 0, tier .. " " .. k .. ": still alive " .. s.live)
		check(RENDER_BINDS.SFM_Vfx == nil, tier .. " " .. k .. ": render step left bound")
		check(WARNS == 0, tier .. " " .. k .. ": warned")
		if tier == "Off" then check(seen <= 24, "OFF " .. k .. " uses " .. seen) end
	end
	print(string.format("%s: most strokes %d (%s), pool %d instances", tier, worst, worstName, Vfx.Stats().made))
	RUN(13, 0.1)
	check(workspace:FindFirstChild("ClientVfx") == nil, tier .. ": pool destroyed after the idle time")
	check(LIVE - BASE - bars() * 3 == 0, tier .. ": instances left " .. LIVE - BASE - bars() * 3)
end
-- eight players shoot and catch at once: theirs may not starve ours
Tier.Set("Full")
for i = 1, 40 do Vfx.Bricks(V(i, 3, 0), nil, 1.2, 1) Vfx.Impact(V(i, 3, 0), { pri = 1 }) end
local s = Vfx.Stats()
check(s.stroke <= s.caps.stroke * 0.35 + 1 and s.chip <= s.caps.chip * 0.35 + 1, "others stay in their share (" .. s.stroke .. " strokes)")
local b = s.stroke
Vfx.Muzzle(at, V(0, 0, -1), 3)
check(Vfx.Stats().stroke > b, "our own shot is still drawn")
RUN(3)
-- soak: 400 random effects, pool stays flat; then Clear in the middle of everything
local r = Random.new(5)
local peak = 0
for i = 1, 400 do
	cases[names[r:NextInteger(1, #names)]]()
	RUN(0.1)
	peak = math.max(peak, Vfx.Stats().made)
end
check(peak <= 230 * 3 + 56 * 2 + 24 + 12, "soak: pool grew to " .. peak)
Vfx.Catch(at, { rarity = 12, height = 6 })
FRAME()
Vfx.Clear()
RUN(6)
check(Vfx.Stats().live == 0 and Vfx.Stats().stroke == 0, "Clear drops everything")
RUN(13, 0.1)
check(LIVE - BASE - bars() * 3 == 0, "soak: instances left " .. LIVE - BASE - bars() * 3)
-- combo: only quick taps count
RUN(2)
check(Vfx.TrainHit(at, 1, true) == 1 and Vfx.TrainHit(at, 1, true) == 2 and Vfx.TrainHit(at, 1, false) == 0 and Vfx.TrainHit(at, 1, true) == 3, "taps build the combo, auto fire does not")
RUN(1.5)
check(Vfx.TrainHit(at, 1, true) == 1, "a pause ends the combo")
-- v28 the dummy on its spring: leans away from the shot, whips back past upright, ends exactly where it stood, any tier / tap rate
do
	RUN(3)
	local d = Instance.new("Model")
	local function part(n, y, h)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Anchored, p.Parent = n, V(2, h, 2), CFrame.new(10, y, 5) * CFrame.Angles(0, 0.4, 0), true, d
		return p
	end
	local base, body, head = part("Base", 0.25, 0.5), part("Body", 3, 5), part("Head", 6.5, 2)
	d.Parent = workspace
	local r0, h0 = body.CFrame, head.CFrame
	local function off(a, b) return (a.p - b.p).Magnitude + (a.x - b.x).Magnitude + (a.y - b.y).Magnitude end
	Tier.Set("Full")
	for _, gap in ipairs({ 0.11, 0.2, 0.45, 3 }) do
		local fwd, back, tilt = 0, 0, 0
		for i = 1, 30 do
			Vfx.DummyHit(d, V(0, -0.3, -1), if i % 5 == 0 then 2.3 else 1)
			for _ = 1, math.floor(gap * 60) do
				FRAME()
				fwd, back = math.min(fwd, head.CFrame.p.Z - 5), math.max(back, head.CFrame.p.Z - 5)
				tilt = math.max(tilt, math.deg(math.acos(math.clamp(head.CFrame.y.Y, -1, 1))))
				check(off(base.CFrame, CFrame.new(10, 0.25, 5) * CFrame.Angles(0, 0.4, 0)) < 1e-9, "the foot stays planted")
			end
		end
		print(string.format("dummy, a tap every %.2f s: head %.2f back, %.2f forward, tips %.0f degrees", gap, -fwd, back, tilt))
		check(fwd < -0.6 and tilt < 60, "hits throw the dummy back, and not over")
		if gap > 0.4 then check(back > 0.2, "it whips past upright") end
		RUN(4)
		check(body.CFrame == r0 and head.CFrame == h0 or off(body.CFrame, r0) + off(head.CFrame, h0) == 0, "back at rest, exactly")
		check(Vfx.Stats().live == 0, "the spring sleeps")
	end
	Vfx.DummyHit(d, V(0, 0, -1), 1) RUN(0.1)
	d:Destroy() RUN(0.2)
	check(Vfx.Stats().live == 0, "dummy replaced in the middle of a swing")
	Vfx.DummyHit(nil, V(0, 0, -1), 1) Vfx.DummyHit(d, V(0, 0, -1), 1)
	check(Vfx.Stats().live == 0, "no dummy, nothing happens")
end
-- cost of the heaviest moment
RUN(3)
Vfx.Catch(at, { rarity = 12, height = 6, ground = 0, color = Color3.new(1, 0, 0) }) Vfx.Swirl(at, { rarity = 12 })
FRAME() RUN(0.2)
local t0 = REAL_CLOCK()
for _ = 1, 20 do RENDER_BINDS.SFM_Vfx.fn(0) end
print(string.format("heaviest catch: %d strokes, %.2f ms a frame in the test mock (table maths, no native vectors)", Vfx.Stats().stroke, (REAL_CLOCK() - t0) / 20 * 1000))
check(#TASK_ERRORS == 0, "task errors")
print(string.format("vfx test: %d passed, %d failed", P, F))
