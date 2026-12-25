-- client side of the holding tests and of the picture: two simulated players, joints as Motor6D or AnimationConstraint
for _, f in ipairs({ "Config", "VoxelSizes", "MonsterMeshes", "MonsterBuilder", "ModelImport" }) do MODULE(SHARED, f, f) end
STUB(SHARED, "Net", {})
Client = Instance.new("Folder")
Client.Name = "Client"
MODULE(Client, "FxTier", "FxTier")
SOUNDS = {}
STUB(Client, "Effects", { Sound = function(n) table.insert(SOUNDS, n) end, PlayAt = function(n) table.insert(SOUNDS, "@" .. n) end })
MODE, BUSY, ACTIONS = "base", false, {}
SERVER = nil -- (player, arg) -> answers the Action remote
local ui = STUB(Client, "UI", { GetMode = function() return MODE end, IsBusy = function() return BUSY end, Action = function(n, arg, cb)
	table.insert(ACTIONS, { n, arg })
	task.delay(0.1, function() if SERVER then SERVER(LOCAL_PLAYER, arg) end if cb then cb({ ok = true }) end end)
end })
-- just enough of the UI kit for the name tag (the real one is drawn by the panel test and the renders)
TAGS = {}
local function label(o) local l = Instance.new("TextLabel") l.Name, l.Text, l.Parent = o.Name, o.Text, o.Parent return l end
STUB(ui, "Theme", { Text = label, TextWidth = function(t, s) return #t * s * 0.6 end })
STUB(ui, "Gloss", { Colors = { Rarity = {}, Window = { Outline = Color3.new() } }, Palette = function() return { ink = Color3.new() } end, Pill = function(o) return { Holder = label(o), Label = label(o) } end })
STUB(ui, "PanelKit", { Rarity = function(r) return require(SHARED.Config).Rarities[r] end, RarityColor = function() return Color3.new() end, IsRainbowMut = function(m) return m == 5 end,
	RainbowRich = function(t) return t end, MutName = function(m) return string.upper(require(SHARED.Config).Mutations[m].name) end, MutHex = function() return "ffffff" end,
	SizeStyle = function() return Color3.new(1, 1, 1) end, SizeName = function(z) return string.upper(require(SHARED.Config).Sizes[z].name) end, RarityLabel = function() end })
STUB(ui, "TagArt", { ShownOf = function(p) return p:GetAttribute("SFM_TagShown") end })

getmetatable(Color3.new()).ToHex = function() return "ffffff" end
local Inst = getmetatable(Instance.new("Folder"))
local isA = Inst.IsA
function Inst:IsA(cn)
	if cn == "JointInstance" then return self.ClassName == "Weld" or self.ClassName == "Motor6D" end
	return isA(self, cn)
end
-- attributes with signals
local attrs = {}
function Inst:GetAttributeChangedSignal(k)
	attrs[self] = attrs[self] or {}
	attrs[self][k] = attrs[self][k] or NEW_SIGNAL()
	return attrs[self][k]
end
local setA = Inst.SetAttribute
function Inst:SetAttribute(k, v)
	local old = self:GetAttribute(k)
	setA(self, k, v)
	if old ~= v and attrs[self] and attrs[self][k] then attrs[self][k]:Fire() end
end
local all = { LOCAL_PLAYER }
function SERVICES.Players:GetPlayers() return table.clone(all) end
rawset(SERVICES.CollectionService, "GetTagged", function() return {} end)
LOCAL_PLAYER.CharacterRemoving = NEW_SIGNAL()
function ADD_PLAYER(name)
	local p = Instance.new("Player")
	p.Name, p.UserId, p.CharacterRemoving = name, 50 + #all, NEW_SIGNAL()
	p.Parent = SERVICES.Players
	table.insert(all, p)
	SERVICES.Players.PlayerAdded:Fire(p)
	return p
end
function REMOVE_PLAYER(p)
	table.remove(all, table.find(all, p))
	SERVICES.Players.PlayerRemoving:Fire(p)
end

-- joints: "motor", "constraint" (other class, other names, other parents), "none" (custom rig), "half" (one elbow missing)
local AC = {}
local anim, phys = ANIMATOR, PHYSICS
function DRESS(char, joints)
	if joints == "motor" then return end
	if joints == "none" then
		phys(0)
		for _, d in ipairs(char:GetDescendants()) do if d.ClassName == "Motor6D" then d.Part0 = nil end end
		CHARS[char] = nil
		return
	end
	if joints == "half" then rawget(char, "_parts").RightLowerArm.RightElbow:Destroy() return end
	CHARS[char] = nil
	local list = {}
	AC[char] = list
	for i, d in ipairs(char:GetDescendants()) do
		if d.ClassName == "Motor6D" then
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Name, a0.CFrame, a0.Parent = "Rig" .. i, d.C0, d.Part0
			a1.Name, a1.CFrame, a1.Parent = "Rig" .. i, d.C1, d.Part1
			local c = Instance.new("AnimationConstraint")
			c.Name, c.Attachment0, c.Attachment1, c.Transform, c.Parent = "Joint_" .. i, a0, a1, CFrame.new(), char
			table.insert(list, c)
			d:Destroy()
		end
	end
end
SWING = 0
ANIMATOR = function(dt)
	if anim then anim(dt) end
	SWING += dt
	for char, list in pairs(AC) do
		for _, c in ipairs(list) do
			local n = c.Attachment1.Parent.Name
			if n:find("Arm") or n:find("Hand") then c.Transform = CFrame.Angles(math.sin(SWING * 9) * 0.4, 0, 0) end
		end
	end
end
PHYSICS = function(dt)
	phys(dt)
	for char, list in pairs(AC) do
		local done, moved = { [char.HumanoidRootPart] = true }, true
		while moved do
			moved = false
			for _, c in ipairs(list) do
				local p0, p1 = c.Attachment0.Parent, c.Attachment1.Parent
				if done[p0] and not done[p1] then
					p1.CFrame = p0.CFrame * c.Attachment0.CFrame * c.Transform * c.Attachment1.CFrame:Inverse()
					done[p1], moved = true, true
				end
			end
		end
	end
	local f = workspace:FindFirstChild("ClientHeld")
	if f then
		for _, m in ipairs(f:GetChildren()) do
			local root = m.PrimaryPart
			local g = root:FindFirstChild("HoldGrip")
			assert(not root.Anchored, "anchored")
			root.CFrame = g.Part0.CFrame * g.C0
			for _, d in ipairs(m:GetDescendants()) do
				if d.Name == "HoldWeld" then d.Part1.CFrame = root.CFrame * d.C0 end
			end
		end
	end
end
function SPAWN(p, kind, joints, pos, scale)
	local char, hum, root = MAKE_CHAR(kind, scale)
	root.CFrame = pos
	char.Parent = workspace
	CHARS[char] = true
	for _, x in ipairs(char:GetChildren()) do if x:IsA("BasePart") then x.LocalTransparencyModifier = 0 end end
	DRESS(char, joints or "motor")
	p.Character = char
	p.CharacterAdded:Fire(char)
	return char, hum, root
end
function DESPAWN(p)
	local char = p.Character
	p.CharacterRemoving:Fire(char)
	CHARS[char], AC[char] = nil, nil
	for _, d in ipairs(char:GetDescendants()) do d.Parent = nil end
	char.Parent = nil
	p.Character = nil
end
function HOLD(p, s, z, m, id)
	p:SetAttribute("SFM_Hold", if s then ("%d:%d:%d:%d"):format(id or 7, s, z or 1, m or 1) else nil)
end
Config = require(SHARED.Config)
FxTier = require(Client.FxTier)
FxTier.Set("Full")
MODULE(Client, "MonsterMotion", "MonsterMotion")
MODULE(Client, "HoldPet", "HoldPet")
HP = require(Client.HoldPet)
