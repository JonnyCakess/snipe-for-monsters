-- records frames of the gun drop (real ModeController + GunDrop) for compose.py
-- globals from the command line shim: REC_GUN, REC_RIG, REC_TIMES, REC_AGAIN (short version), REC_LEAVE
local function f(x) return string.format("%.3f", x or 0) end
local function v3s(v) return f(v.X) .. "," .. f(v.Y) .. "," .. f(v.Z) end
local function cfs(c) return table.concat({ v3s(c.p), v3s(c.x), v3s(c.y), v3s(c.z) }, ",") end
local function col(c) return if c then f(c.R) .. "," .. f(c.G) .. "," .. f(c.B) else "0.64,0.64,0.65" end
GUN = REC_GUN
SOLVE_WELDS = true
MC.Init()
local char, hum, root = SPAWN(REC_RIG, REC_X or -14, 4, 60)
do -- a face, so the head direction reads
	local head = rawget(char, "_parts").Head
	for _, e in ipairs({ { -0.25, 0.12, 0.16, 0.3 }, { 0.25, 0.12, 0.16, 0.3 }, { 0, -0.25, 0.5, 0.1 } }) do
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color, p.Parent = "Face", Vector3.new(e[3], e[4], 0.06), Color3.new(0.08, 0.08, 0.08), head
		rawset(p, "_face", CFrame.new(e[1], e[2], -0.62))
	end
end
LOCAL_PLAYER.Character = char
GIVE(LOCAL_PLAYER, char, GUN)
rawset(char, "_walk", 1)
SERVICES.Players.LocalPlayer.CharacterAdded:Fire(char)
cam.CFrame = CFrame.lookAt(root.Position + Vector3.new(6, 6, 12), root.Position)
local function dump(name, t0)
	for _, d in ipairs(rawget(char, "_parts").Head:GetChildren()) do
		if rawget(d, "_face") then d.CFrame = d.Parent.CFrame * rawget(d, "_face") end
	end
	print("F|" .. name .. "|" .. cfs(cam.CFrame) .. "|" .. f(cam.FieldOfView) .. "|" .. f(FAKE_T - t0) .. "|" .. tostring(MC.GetMode()))
	local list = char:GetDescendants()
	for _, fo in ipairs(workspace:GetChildren()) do
		if fo.Name == "ClientGunDrop" then for _, d in ipairs(fo:GetDescendants()) do table.insert(list, d) end end
	end
	for _, d in ipairs(list) do
		if d:IsA("BasePart") and (d.Transparency or 0) < 1 and (d.LocalTransparencyModifier or 0) < 1 then
			local s = function(k) return tostring(d[k] or "") end
			print(table.concat({ "X", name, d.ClassName, s("Shape"), cfs(d.CFrame), v3s(d.Size), col(d.Color), f(d.Transparency), s("Material"),
				s("TopSurface"), s("FrontSurface"), d.Name, s("BottomSurface"), s("BackSurface"), s("LeftSurface"), s("RightSurface") }, "|"))
		end
	end
end
MC_TICK = 1 / 120
RAYCAST = function(o, d) if d.Y < -1 and o.Y > 12.2 then return { Position = Vector3.new(o.X, 12.2, o.Z) } end return nil end
FRAME(MC_TICK)
if REC_AGAIN or REC_LEAVE then
	RUN(1.8)
	binds.Mode("base")
	if REC_LEAVE then
		local at = FAKE_T
		rawset(char, "_walk", 1)
		local i = 1
		while REC_TIMES[i] do
			if FAKE_T - at >= REC_TIMES[i] - 1e-6 then
				cam.CFrame, cam.FieldOfView = CFrame.lookAt(root.Position + Vector3.new(-9, 2.5, 7), root.Position + Vector3.new(0, 2.6, 0)), 70
				dump(string.format("%02d", i), at)
				i += 1
			else
				FRAME(MC_TICK)
				root.CFrame = root.CFrame + Vector3.new(0, 0, 16 * MC_TICK)
			end
		end
		return
	end
	RUN(1.2)
	rawset(char, "_walk", 1)
	root.CFrame = CFrame.new(-14, 15, 4) * CFrame.Angles(0, math.rad(60), 0)
	cam.CFrame = CFrame.lookAt(root.Position + Vector3.new(6, 6, 12), root.Position)
end
rawset(char, "_walk", 1)
local g = 0
while MC.GetMode() == "base" do g += 1 assert(g < 200, "strip did not trigger") FRAME(MC_TICK) end
local t0 = FAKE_T
rawset(char, "_walk", 0)
local i = 1
while REC_TIMES[i] do
	if FAKE_T - t0 >= REC_TIMES[i] - 1e-6 and MC.GetMode() == "drop" then
		dump(string.format("%02d", i), t0)
		i += 1
	elseif MC.GetMode() ~= "drop" then
		print("#END " .. f(FAKE_T - t0))
		break
	end
	FRAME(MC_TICK)
end
