local pass, fail = 0, 0
local function check(c, what) if c then pass += 1 else fail += 1 print("FAIL: " .. what) end end
local T = HP._test
local me = LOCAL_PLAYER
SERVER = function(p, arg) if not arg then HOLD(p) end end
HP.Init()
local cam = workspace.CurrentCamera
local function view(root) cam.CFrame = CFrame.lookAt(root.Position + Vector3.new(0, 4, 12), root.Position) end
local function held() local f = workspace:FindFirstChild("ClientHeld") return if f then f:GetChildren() else {} end
local function hand(char, side) local p = char:FindFirstChild(side .. "Hand") if p then return p.CFrame * Vector3.new(0, -0.15, 0) end return char:FindFirstChild(side .. " Arm").CFrame * Vector3.new(0, -1, 0) end
local function box(m, frame) -- monster bounds in the root part's space
	local lo, hi = Vector3.new(99, 99, 99), Vector3.new(-99, -99, -99)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.99 then
			local c = frame:Inverse() * p.CFrame
			local h = p.Size / 2
			local e = {}
			for _, k in ipairs({ "X", "Y", "Z" }) do e[k] = math.abs(c.x[k]) * h.X + math.abs(c.y[k]) * h.Y + math.abs(c.z[k]) * h.Z end
			lo = Vector3.new(math.min(lo.X, c.p.X - e.X), math.min(lo.Y, c.p.Y - e.Y), math.min(lo.Z, c.p.Z - e.Z))
			hi = Vector3.new(math.max(hi.X, c.p.X + e.X), math.max(hi.Y, c.p.Y + e.Y), math.max(hi.Z, c.p.Z + e.Z))
		end
	end
	return lo, hi
end
RUN(1)
check(not T.running(), "nothing runs while nobody holds anything")

-- every rig, every joint kind, small and big
for _, rig in ipairs({ { "R15", "motor" }, { "R15", "constraint" }, { "R6", "motor" }, { "R6", "constraint" }, { "R15", "motor", 1.3 }, { "R15", "none" }, { "R15", "half" }, { "R6", "none" } }) do
	for _, z in ipairs({ 1, 3, 4, 8 }) do
		local what = rig[1] .. " " .. rig[2] .. " size " .. z
		local char, hum, root = SPAWN(me, rig[1], rig[2], CFrame.new(5, 15, -3) * CFrame.Angles(0, 0.7, 0), rig[3])
		view(root)
		local before = {}
		for _, d in ipairs(char:GetDescendants()) do if d.C0 then before[d] = { d.C0, d.C1 } end end
		RUN(0.3)
		HOLD(me, 10, z, 3)
		check(T.running(), what .. ": running")
		for _ = 1, 40 do FRAME(1 / 60) check(#held() == 1, what .. ": one model") end
		RUN(2.6) -- (v28: first it fights the grip, then it settles)
		local m = held()[1]
		local lo, hi = box(m, root.CFrame)
		local long = math.max(hi.X - lo.X, hi.Y - lo.Y, hi.Z - lo.Z)
		check(long > 2.2 and long < 7.2, what .. (": %.1f studs"):format(long))
		check((lo.X + hi.X) ^ 2 < 0.3, what .. ": in the middle")
		local armsOK = rig[2] == "motor" or rig[2] == "constraint"
		if z >= 4 and armsOK then check(lo.Y > 1.9, what .. (": over the head %.2f"):format(lo.Y)) else check(hi.Z < 0 and lo.Y > -2.6, what .. (": in front %.2f"):format(hi.Z)) end
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then check(p.CanCollide == false and p.CanTouch == false and p.CanQuery == false and p.Massless and not p.Anchored, what .. ": no physics on " .. p.Name) end
			check(p.ClassName ~= "WeldConstraint" and p.ClassName ~= "PointLight", what .. ": no " .. p.ClassName)
		end
		if armsOK then -- both palms at the monster
			for _, side in ipairs({ "Right", "Left" }) do
				local h = root.CFrame:PointToObjectSpace(hand(char, side))
				local dx, dy, dz = math.max(lo.X - h.X, h.X - hi.X, 0), math.max(lo.Y - h.Y, h.Y - hi.Y, 0), math.max(lo.Z - h.Z, h.Z - hi.Z, 0)
				local d = math.sqrt(dx * dx + dy * dy + dz * dz)
				check(d < 0.55, what .. (": %s hand %.2f away"):format(side, d))
				check((h.X > 0) == (side == "Right"), what .. ": hand on its own side")
			end
		end
		for d, c in pairs(before) do if d.Parent then check(d.C0 == c[1] and d.C1 == c[2], what .. ": C0 / C1 untouched") end end
		HOLD(me)
		RUN(0.5)
		check(#held() == 0 and not T.running(), what .. ": gone, nothing runs")
		-- the Animator has the arms back
		if rig[1] == "R15" and rig[2] == "constraint" then
			for _, d in ipairs(char:GetChildren()) do if d.ClassName == "AnimationConstraint" then check(math.abs(d.Transform.p.Magnitude) < 1e-6 and math.abs(d.Transform.x.X - 1) < 1e-6, what .. ": arm given back") end end
		end
		DESPAWN(me)
	end
end

-- size order, all monsters build
local char, hum, root = SPAWN(me, "R15", "motor", CFrame.new(0, 15, 0))
view(root)
local last = 0
for z = 1, 8 do
	HOLD(me, 10, z, 1, 100 + z) RUN(1.2)
	local lo, hi = box(held()[1], root.CFrame)
	local long = math.max(hi.X - lo.X, hi.Y - lo.Y, hi.Z - lo.Z)
	check(long > last + 0.1, "size " .. z .. " is bigger than the last one")
	last = long
end
for s = 1, #Config.Species, 5 do
	HOLD(me, s, 1 + s % 8, 1 + s % 6, 200 + s) RUN(0.1)
	check(#held() >= 1, "species " .. s)
end
HOLD(me) RUN(0.5) check(#held() == 0, "all gone")

-- bad values are ignored
for _, bad in ipairs({ "x", "1:2", "1:9999:1:1", "1:3:1", 5 }) do me:SetAttribute("SFM_Hold", bad) RUN(0.1) check(#held() == 0, "bad value " .. tostring(bad)) end
me:SetAttribute("SFM_Hold", nil)

-- keys: H puts away at once and takes the last one out; not while a window is open
local function key(k) SERVICES.UserInputService.InputBegan:Fire({ KeyCode = k, UserInputType = Enum.UserInputType.Keyboard }, false) end
HOLD(me, 10, 1, 1, 77) RUN(0.6)
BUSY = true key(Enum.KeyCode.H) check(#ACTIONS == 0, "no key while a window is open") BUSY = false
key(Enum.KeyCode.H) check(ACTIONS[1] and ACTIONS[1][1] == "HoldPet" and ACTIONS[1][2] == false, "H: put away")
RUN(2) check(#held() == 0 and me:GetAttribute("SFM_Hold") == nil, "away")
key(Enum.KeyCode.H) check(ACTIONS[2] and ACTIONS[2][2] == 77, "H again: the last one")
-- mode change: gone without waiting for the server
HOLD(me, 10, 1, 1, 78) RUN(0.6) ACTIONS = {} MODE = "snipe" RUN(0.8)
check(#held() == 0 and #ACTIONS == 1, "sniping puts it away: " .. #ACTIONS) MODE = "base" RUN(2) check(not T.running(), "idle again")
-- lost request: it comes back instead of being invisible for us only
HOLD(me, 10, 1, 1, 79) RUN(0.6) SERVER = nil HP.PutAway() RUN(0.5) check(#held() == 0, "hidden at once") RUN(1.5) check(#held() == 1, "shown again, the server still holds it")
SERVER = function(p, arg) if not arg then HOLD(p) end end

-- first person: never in front of our own camera
cam.CFrame = CFrame.new(root.Position + Vector3.new(0, 1.5, 0)) RUN(0.6)
for _, p in ipairs(held()[1]:GetDescendants()) do if p:IsA("BasePart") then check(p.LocalTransparencyModifier == 1, "hidden in first person") end end
view(root) RUN(0.6)
for _, p in ipairs(held()[1]:GetDescendants()) do if p:IsA("BasePart") then check(p.LocalTransparencyModifier == 0, "back in third person") end end

-- two players; the other one with constraints, dies, leaves, walks out of sight
local bob = ADD_PLAYER("Bob")
local bc, bh, br = SPAWN(bob, "R15", "constraint", CFrame.new(20, 15, 0))
bob:SetAttribute("SFM_TagShown", "DEV")
HOLD(bob, 20, 5, 5) RUN(1)
check(#held() == 2 and T.sessions[bob] ~= nil and T.sessions[me] ~= nil, "both visible")
local tags = 0 for _, g in ipairs(me.PlayerGui:GetChildren()) do if g.Name == "HeldTag" then tags += 1 end end
check(tags == 2, "two name tags: " .. tags)
br.CFrame = CFrame.new(400, 15, 0) RUN(0.8) check(#held() == 1, "too far away: not drawn")
br.CFrame = CFrame.new(20, 15, 0) RUN(0.8) check(#held() == 2, "near again")
DESPAWN(bob) RUN(0.3) check(#held() == 1, "dead: gone at once")
HOLD(bob) SPAWN(bob, "R6", "motor", CFrame.new(20, 15, 0)) RUN(0.5) check(#held() == 1, "respawned with empty hands")
HOLD(bob, 5, 1, 1) RUN(1) check(#held() == 2, "holds again on the new body")
REMOVE_PLAYER(bob) RUN(0.3) check(#held() == 1, "left the server")
-- a joining client: the character arrives after the attribute, its arms even later
local zoe = ADD_PLAYER("Zoe") HOLD(zoe, 5, 1, 1) RUN(0.5) check(#held() == 1, "no body yet")
local zc = SPAWN(zoe, "R15", "motor", CFrame.new(-12, 15, 0))
local elbow = zc.RightLowerArm.RightElbow elbow.Parent = nil RUN(1)
check(#held() == 2 and T.sessions[zoe].arms == nil, "floats while an arm joint is missing")
elbow.Parent = zc.RightLowerArm RUN(1) check(T.sessions[zoe].arms ~= nil, "arms found when they arrive")
REMOVE_PLAYER(zoe)
-- blaster comes out: the arms are free the same moment (GunDrop writes them now)
local tool = Instance.new("Tool") tool.Parent = char HOLD(me) FRAME(1 / 60) check(#held() == 0, "no slow put-away with a blaster in hand") tool.Parent = nil
-- low end devices
FxTier.Set("Off") HOLD(me, 10, 5, 1) RUN(0.5) check(#held() == 1, "drawn on OFF too") HOLD(me) RUN(0.1) check(#held() == 0 and not T.running(), "OFF: no animation")
FxTier.Set("Full")
local n = #TASK_ERRORS check(n == 0, "script errors: " .. tostring(TASK_ERRORS[1]))
for _, name in ipairs(SOUNDS) do assert(type(name) == "string") end
print(("hold client test: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("failed") end
