-- after tests/gundrop setup: the drop and the training
TWEENS()
SOLVE_WELDS = true
RAYCAST = function(o, d) if d.Y < -1 and o.Y > 12.2 then return { Position = Vector3.new(o.X, 12.2, o.Z) } end return nil end
local UI = require(Client.UI)
UI.Float = function(p, s, c) table.insert(FLOATS, { p = p, s = s, c = c, t = FAKE_T }) end
SCOPE_ON = function() return MC.GetMode() == "snipe" end
local st = require(Client.Store)
st.Get = function() return { range = 1e12, gun = ARG.gun, guns = {}, dum = ARG.dummy } end
GUN = ARG.gun
MC.Init()
LOCAL_PLAYER:SetAttribute("PlotIndex", 3)
local O = Config.PlotOrigin(3)
local char, hum, root = SPAWN("R15", ARG.x or -14, 4, 60)
do
	local head = rawget(char, "_parts").Head
	for _, e in ipairs({ { -0.25, 0.12, 0.16, 0.3 }, { 0.25, 0.12, 0.16, 0.3 }, { 0, -0.25, 0.5, 0.1 } }) do
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color, p.Parent = "Face", Vector3.new(e[3], e[4], 0.06), Color3.new(0.08, 0.08, 0.08), head
		rawset(p, "_face", CFrame.new(e[1], e[2], -0.62))
		SERVICES.RunService.Heartbeat:Connect(function() p.CFrame = head.CFrame * rawget(p, "_face") end)
	end
end
LOCAL_PLAYER.Character = char
GIVE(LOCAL_PLAYER, char, GUN)
local cam = workspace.CurrentCamera
cam.CFrame = CFrame.lookAt(root.Position + Vector3.new(6, 6, 12), root.Position)
if ARG.scene == "train" then
	local plots = Instance.new("Folder") plots.Name = "Plots" plots.Parent = workspace
	local plot = Instance.new("Model") plot.Name = "Plot3" plot.Parent = plots
	local m = Instance.new("Model") m.Name = "Dummy"
	local h = ARG.dh
	local foot = O * CFrame.new(24, 13.2, -20)
	local function part(n, size, cf, tr) local p = Instance.new("Part") p.Name, p.Size, p.CFrame, p.Transparency, p.Anchored, p.Parent = n, size, cf, tr, true, m return p end
	local base = part("Base", Vector3.new(3, 0.4, 3), foot * CFrame.new(0, 0.2, 0), 1)
	m.PrimaryPart = base
	local torso = part("Torso", Vector3.new(2, 2, 1.4), foot * CFrame.new(0, h * 0.5, 0), 1)
	local a = Instance.new("Attachment") a.Name = "Target" a.Position = Vector3.new(0, 0.4, 0.8) a.Parent = torso
	local w0 = nil
	getmetatable(a).__index = (function(old) return function(t, k)
		if k == "WorldPosition" then return t.Parent.CFrame * t.Position end
		return old(t, k)
	end end)(getmetatable(a).__index)
	local mesh = part("DummyMesh", Vector3.new(h * 0.6, h, h * 0.4), foot * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, math.pi, 0), 0)
	mesh:SetAttribute("glb", "D" .. ARG.dummy)
	m.Parent = plot
	hum:EquipTool(LOCAL_PLAYER.Backpack.Blaster)
	root.CFrame = O * CFrame.new(24, 15, -4)
	local snipe = MC.SetMode("train")
	RUN(0.1)
	FILMING = true
	GO(1.0) -- two auto shots
	for i = 1, ARG.taps or 10 do
		binds.Shoot()
		GO(ARG.gap or 0.2)
	end
	GO(1.3)
else
	rawset(char, "_walk", 1)
	FILMING = false
	LABEL = "drop"
	local g = 0
	while MC.GetMode() == "base" do g += 1 assert(g < 200) FRAME(1 / 60) end
	rawset(char, "_walk", 0)
	FILMING = true
	GO(2.4)
end
print("#WARNS " .. (WARNS or 0) .. " ERR " .. #TASK_ERRORS)
