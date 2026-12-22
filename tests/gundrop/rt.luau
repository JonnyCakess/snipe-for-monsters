-- v16 gun drop: rig simulation on top of research/renderer/bullet/mock_client.luau
-- (real R15 / R6 joint offsets, a fake Animator, Motor6D.Transform + WeldConstraint solving, Tool equip with RightGrip)
do -- real HSV (the client mock only has a stub), needed for the gun colours
	local C3 = getmetatable(Color3.new())
	function C3.ToHSV(c)
		local r, g, b = c.R, c.G, c.B
		local mx, mn = math.max(r, g, b), math.min(r, g, b)
		local h, d = 0, mx - mn
		if d > 0 then
			h = (if mx == r then ((g - b) / d) % 6 elseif mx == g then (b - r) / d + 2 else (r - g) / d + 4) / 6
		end
		return h, if mx > 0 then d / mx else 0, mx
	end
	function Color3.fromHSV(h, s, v)
		local i = math.floor(h * 6)
		local f = h * 6 - i
		local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
		local r = ({ { v, t, p }, { q, v, p }, { p, v, t }, { p, q, v }, { t, p, v }, { v, p, q } })[i % 6 + 1]
		return Color3.new(r[1], r[2], r[3])
	end
	SERVICES.CollectionService.AddTag = function() end
end
local Inst = getmetatable(Instance.new("Folder"))
local baseIsA = Inst.IsA
function Inst:IsA(cn)
	if cn == "Light" then return self.ClassName == "PointLight" end
	return baseIsA(self, cn)
end
function Inst:FindFirstAncestorOfClass(cn)
	local p = self.Parent
	while p do if p.ClassName == cn then return p end p = p.Parent end
	return nil
end
local baseDestroy = Inst.Destroy
LIVE = 0 -- instances made minus destroyed (leak check)
local baseNew = Instance.new
Instance.new = function(cn)
	LIVE += 1
	return baseNew(cn)
end
function Inst:Destroy()
	if not rawget(self, "_destroyed") then LIVE -= 1 end
	baseDestroy(self)
end
function Inst:Clone() -- deep, with references inside the clone kept inside
	local map = {}
	local function cl(o)
		local n = Instance.new(o.ClassName)
		for k, v in pairs(rawget(o, "_p")) do if k ~= "Parent" then rawget(n, "_p")[k] = v end end
		for k, v in pairs(rawget(o, "_a")) do rawget(n, "_a")[k] = v end
		map[o] = n
		for _, c in ipairs(o:GetChildren()) do cl(c).Parent = n end
		return n
	end
	local r = cl(self)
	for _, n in pairs(map) do
		for k, v in pairs(rawget(n, "_p")) do if map[v] then rawget(n, "_p")[k] = map[v] end end
	end
	return r
end

local ID = CFrame.new()
local function part(name, size, parent, color)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Parent, p.Color = name, size, parent, color
	p.Anchored = false
	return p
end
local function joint(name, p0, p1, c0, c1, parent)
	local j = Instance.new("Motor6D")
	j.Name, j.Part0, j.Part1, j.C0, j.C1, j.Transform = name, p0, p1, c0, c1, ID
	j.Rest = c0.Rotation
	j.Parent = parent
	return j
end
local V, CF, ANG, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local SKIN, SHIRT, PANTS = Color3.fromRGB(245, 205, 48), Color3.fromRGB(13, 105, 172), Color3.fromRGB(75, 151, 75)

function MAKE_CHAR(kind, scale)
	local k = scale or 1
	local char = Instance.new("Model")
	char.Name = kind
	local hum = Instance.new("Humanoid")
	hum.Health, hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = 100, 16, 50, 7.2
	hum.Parent = char
	local root = part("HumanoidRootPart", V(2, 2, 1) * k, char)
	root.Transparency = 1
	char.PrimaryPart = root
	local P = { HumanoidRootPart = root }
	local function add(n, s, c) P[n] = part(n, s * k, char, c) return P[n] end
	local function j(n, a, b, c0, c1, holder)
		return joint(n, P[a], P[b], CF(c0.p * k) * c0.Rotation, CF(c1.p * k) * c1.Rotation, P[holder or b])
	end
	if kind == "R15" then
		hum.RigType, hum.HipHeight = Enum.HumanoidRigType.R15, 2 * k
		add("LowerTorso", V(2, 0.4, 1), SHIRT)
		add("UpperTorso", V(2, 1.6, 1), SHIRT)
		add("Head", V(1.2, 1.2, 1.2), SKIN)
		j("Root", "HumanoidRootPart", "LowerTorso", CF(0, -1, 0), CF(0, -0.2, 0))
		j("Waist", "LowerTorso", "UpperTorso", CF(0, 0.2, 0), CF(0, -0.8, 0))
		j("Neck", "UpperTorso", "Head", CF(0, 0.8, 0), CF(0, -0.6, 0))
		for _, s in ipairs({ { "Right", 1 }, { "Left", -1 } }) do
			local n, x = s[1], s[2]
			add(n .. "UpperArm", V(1, 1.169, 1), SHIRT) add(n .. "LowerArm", V(1, 1.052, 1), SKIN) add(n .. "Hand", V(1, 0.3, 1), SKIN)
			add(n .. "UpperLeg", V(1, 1.217, 1), PANTS) add(n .. "LowerLeg", V(1, 1.193, 1), PANTS) add(n .. "Foot", V(1, 0.3, 1), PANTS)
			j(n .. "Shoulder", "UpperTorso", n .. "UpperArm", CF(x, 0.563, 0), CF(-0.5 * x, 0.394, 0))
			j(n .. "Elbow", n .. "UpperArm", n .. "LowerArm", CF(0, -0.334, 0), CF(0, 0.259, 0))
			j(n .. "Wrist", n .. "LowerArm", n .. "Hand", CF(0, -0.501, 0), CF(0, 0.125, 0))
			j(n .. "Hip", "LowerTorso", n .. "UpperLeg", CF(0.5 * x, -0.2, 0), CF(0, 0.421, 0))
			j(n .. "Knee", n .. "UpperLeg", n .. "LowerLeg", CF(0, -0.401, 0), CF(0, 0.379, 0))
			j(n .. "Ankle", n .. "LowerLeg", n .. "Foot", CF(0, -0.547, 0), CF(0, 0.102, 0))
		end
		local a = Instance.new("Attachment")
		a.Name, a.CFrame = "RightGripAttachment", CF(0, -0.15 * k, 0) * ANG(-math.pi / 2, 0, 0)
		a.Parent = P.RightHand
	else
		hum.RigType, hum.HipHeight = Enum.HumanoidRigType.R6, 0
		local flip = CFrame.fromMatrix(V(), V(-1, 0, 0), V(0, 0, 1), V(0, 1, 0))
		local r, l = ANG(0, math.pi / 2, 0), ANG(0, -math.pi / 2, 0)
		add("Torso", V(2, 2, 1), SHIRT) add("Head", V(1.2, 1.2, 1.2), SKIN)
		add("Right Arm", V(1, 2, 1), SKIN) add("Left Arm", V(1, 2, 1), SKIN)
		add("Right Leg", V(1, 2, 1), PANTS) add("Left Leg", V(1, 2, 1), PANTS)
		j("RootJoint", "HumanoidRootPart", "Torso", flip, flip, "HumanoidRootPart")
		j("Neck", "Torso", "Head", CF(0, 1, 0) * flip, CF(0, -0.6, 0) * flip, "Torso")
		j("Right Shoulder", "Torso", "Right Arm", CF(1, 0.5, 0) * r, CF(-0.5, 0.5, 0) * r, "Torso")
		j("Left Shoulder", "Torso", "Left Arm", CF(-1, 0.5, 0) * l, CF(0.5, 0.5, 0) * l, "Torso")
		j("Right Hip", "Torso", "Right Leg", CF(1, -1, 0) * r, CF(0.5, 1, 0) * r, "Torso")
		j("Left Hip", "Torso", "Left Leg", CF(-1, -1, 0) * l, CF(-0.5, 1, 0) * l, "Torso")
	end
	rawset(char, "_parts", P)
	rawset(char, "_walk", 0)
	return char, hum, root
end

-- tools ------------------------------------------------------------------------------------------------------------
local function gripC0(char)
	local P = rawget(char, "_parts")
	if P.RightHand then return P.RightHand, P.RightHand.RightGripAttachment.CFrame end
	return P["Right Arm"], CF(0, -1, 0) * ANG(-math.pi / 2, 0, 0)
end
function Inst:EquipTool(tool)
	local char = self.Parent
	local hand, c0 = gripC0(char)
	tool.Parent = char
	local w = Instance.new("Weld")
	w.Name, w.C0, w.C1, w.Part0, w.Part1 = "RightGrip", c0, tool.Grip, hand, tool.Handle
	w.Parent = hand
	char.ChildAdded:Fire(tool)
end
function Inst:UnequipTools()
	local char = self.Parent
	local tool = char and char:FindFirstChild("Blaster")
	if tool then
		local hand = gripC0(char)
		if hand:FindFirstChild("RightGrip") then hand.RightGrip:Destroy() end
		tool.Parent = rawget(char, "_bag") or LOCAL_PLAYER:FindFirstChild("Backpack")
	end
end

-- Animator: writes every joint each frame (idle / walk, tool arm up while a Tool is held), like the default Animate ------
CHARS = {}
ANIMATE_ON = true
local t = 0
ANIMATOR = function(dt)
	t += dt
	if not ANIMATE_ON then return end
	for char in pairs(CHARS) do
		local P = rawget(char, "_parts")
		local walk = rawget(char, "_walk")
		local s = math.sin(t * 9) * 40 * walk
		local arm = if char:FindFirstChild("Blaster") then 90 else -s
		local set = P.RightHand and { UpperTorso = { Waist = { 1.5 * math.sin(t * 2), 0 } }, Head = { Neck = { 2 * math.sin(t * 2), 0 } }, LowerTorso = { Root = { 0, 0 } },
			RightUpperArm = { RightShoulder = { arm, 4 } }, RightLowerArm = { RightElbow = { 12, 0 } }, RightHand = { RightWrist = { 0, 0 } },
			LeftUpperArm = { LeftShoulder = { s, -4 } }, LeftLowerArm = { LeftElbow = { 12, 0 } }, LeftHand = { LeftWrist = { 0, 0 } },
			RightUpperLeg = { RightHip = { s, 0 } }, RightLowerLeg = { RightKnee = { -math.abs(s) * 0.5, 0 } }, RightFoot = { RightAnkle = { 0, 0 } },
			LeftUpperLeg = { LeftHip = { -s, 0 } }, LeftLowerLeg = { LeftKnee = { -math.abs(s) * 0.5, 0 } }, LeftFoot = { LeftAnkle = { 0, 0 } } }
			or { HumanoidRootPart = { RootJoint = { 0, 0 } }, Torso = { Neck = { 0, 0 }, ["Right Shoulder"] = { arm, 0 }, ["Left Shoulder"] = { s, 0 }, ["Right Hip"] = { s, 0 }, ["Left Hip"] = { -s, 0 } } }
		for pn, js in pairs(set) do
			for jn, a in pairs(js) do
				local jt = P[pn]:FindFirstChild(jn)
				if jt then
					jt.Transform = jt.Rest:Inverse() * ANG(rad(a[1]), 0, rad(a[2])) * jt.C1.Rotation
				end
			end
		end
	end
end

-- joints -> part CFrames ----------------------------------------------------------------------------------------------
local OFF = setmetatable({}, { __mode = "k" }) -- WeldConstraint offsets, recorded by RECORD (right after a gun is built)
function RECORD(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d.ClassName == "WeldConstraint" then
			rawset(d, "_off", d.Part0.CFrame:Inverse() * d.Part1.CFrame)
		end
	end
	return model
end
SOLVE_WELDS = false -- the tests only look at the Handle; record.luau turns it on
local function welds(container)
	if not SOLVE_WELDS then return end
	for _, d in ipairs(container:GetDescendants()) do
		if d.ClassName == "WeldConstraint" and rawget(d, "_off") then
			d.Part1.CFrame = d.Part0.CFrame * rawget(d, "_off")
		end
	end
end
PHYSICS = function()
	for char in pairs(CHARS) do
		local P = rawget(char, "_parts")
		local todo = {}
		for _, p in pairs(P) do
			for _, d in ipairs(p:GetChildren()) do
				if d.ClassName == "Motor6D" or d.ClassName == "Weld" then table.insert(todo, d) end
			end
		end
		for _, f in ipairs(workspace:GetChildren()) do -- our grips live in the gun copies
			if f.Name == "ClientGunDrop" then
				for _, d in ipairs(f:GetDescendants()) do
					if d.ClassName == "Motor6D" and d.Part0:IsDescendantOf(char) then
						assert(not d.Part1.Anchored, "gun still anchored while it hangs in the hand")
						table.insert(todo, d)
					end
				end
			end
		end
		local done = { [P.HumanoidRootPart] = true }
		local moved = true
		while moved do
			moved = false
			for i = #todo, 1, -1 do
				local d = todo[i]
				if done[d.Part0] then
					d.Part1.CFrame = d.Part0.CFrame * d.C0 * (d.Transform or ID) * d.C1:Inverse()
					done[d.Part1] = true
					table.remove(todo, i)
					moved = true
				end
			end
		end
		local tool = char:FindFirstChild("Blaster")
		if tool then welds(tool) end
	end
	for _, f in ipairs(workspace:GetChildren()) do
		if f.Name == "ClientGunDrop" then welds(f) end
	end
end
