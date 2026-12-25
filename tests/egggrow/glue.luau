-- joins the client mock (clock, scheduler, vectors) and the GUI mock (instances, UI datatypes): one tree, one clock
task, warn = B.task, B.warn
local RS = game:GetService("RunService")
local BRS = B.game:GetService("RunService")
RS.RenderStepped, RS.Heartbeat = BRS.RenderStepped, BRS.Heartbeat
function RS:BindToRenderStep(n, p, f) RENDER_BINDS[n] = { prio = p, fn = f } end
function RS:UnbindFromRenderStep(n) RENDER_BINDS[n] = nil end
game:GetService("GuiService").ReducedMotionEnabled = false
do
	local I = getmetatable(Instance.new("Part"))
	local old, idx, new0 = I.__newindex, I.__index, Instance.new
	local PART = { Part = true, WedgePart = true, MeshPart = true, CornerWedgePart = true }
	Instance.new = function(cn, parent)
		local o = new0(cn, parent)
		local p = rawget(o, "_props")
		if PART[cn] then
			p.CFrame, p.Size, p.Transparency, p.Reflectance, p.LocalTransparencyModifier = CFrame.new(), Vector3.new(4, 1, 2), 0, 0, 0
			p.Color, p.Material = Color3.fromRGB(163, 162, 165), Enum.Material.Plastic
		elseif cn == "Beam" or cn == "BillboardGui" then
			p.Enabled = true
		elseif cn == "BindableEvent" then
			local sig = B.signal()
			rawset(o, "Event", sig)
			rawset(o, "Fire", function(_, ...) sig:Fire(...) end)
		end
		return o
	end
	I.__newindex = function(t, k, v)
		local cn = rawget(t, "ClassName")
		if rawget(t, "_destroyed") and k ~= "Parent" and PART[cn] then error("write to a destroyed part " .. tostring(rawget(t, "_props").Name) .. "." .. k) end
		if k ~= "Parent" and (PART[cn] or cn == "Attachment" or cn == "Beam" or cn == "Model" or cn == "ParticleEmitter" or cn == "PointLight" or cn == "Highlight" or cn == "Camera") then
			if k == "Size" and PART[cn] then assert(v.X > 0 and v.Y > 0 and v.Z > 0 and v.X == v.X, "bad part size") end
			if k == "CFrame" then assert(v.p.X == v.p.X and v.x.X == v.x.X, "NaN CFrame") end
			if k == "Position" then local c = rawget(t, "_props").CFrame rawget(t, "_props").CFrame = CFrame.fromMatrix(v, c.x, c.y, c.z) return end
			rawget(t, "_props")[k] = v
			return
		end
		return old(t, k, v)
	end
	local function getPivot(m)
		local p = rawget(m, "_props")
		if p.CFrame then return if p.PivotOffset then p.CFrame * p.PivotOffset else p.CFrame end
		if p.PrimaryPart then return getPivot(p.PrimaryPart) end
		return p.WorldPivot or CFrame.new()
	end
	local function pivotTo(m, cf)
		local d = cf * getPivot(m):Inverse()
		local p = rawget(m, "_props")
		if p.CFrame then p.CFrame = d * p.CFrame return end
		for _, q in ipairs(m:GetDescendants()) do local pr = rawget(q, "_props") if pr.CFrame then pr.CFrame = d * pr.CFrame end end
		p.WorldPivot = cf
	end
	I.__index = function(t, k)
		if k == "PivotTo" then return pivotTo elseif k == "GetPivot" then return getPivot end
		return idx(t, k)
	end
end
local ws = Instance.new("Folder")
ws.Name = "Workspace"
CAMERA.CameraType = Enum.CameraType.Custom
rawget(ws, "_props").CurrentCamera = CAMERA
rawset(ws, "Raycast", function() return nil end)
rawset(ws, "BulkMoveTo", function(_, parts, cfs) for i, p in ipairs(parts) do p.CFrame = cfs[i] end end)
workspace, Workspace = ws, ws
do -- tweens on the clock
	local tw = {}
	local EASE = { Linear = function(x) return x end, Back = function(x) return x * x * (2.7 * x - 1.7) end, Sine = function(x) return 1 - math.cos(x * math.pi / 2) end }
	local TS = game:GetService("TweenService")
	function TS:Create(inst, info, goal)
		return { Completed = B.signal(), Cancel = function() end, Play = function(self)
			local from = {}
			for k in pairs(goal) do from[k] = inst[k] end
			table.insert(tw, { i = inst, t0 = os.clock(), T = info.Time, f = info.EasingStyle and EASE[info.EasingStyle.Name] or function(x) return x * x end, out = not info.EasingDirection or info.EasingDirection.Name == "Out", from = from, goal = goal, done = self.Completed })
		end }
	end
	RS.Heartbeat:Connect(function()
		for n = #tw, 1, -1 do
			local w = tw[n]
			local u = math.min(1, (os.clock() - w.t0) / w.T)
			local e = if w.out then 1 - w.f(1 - u) else w.f(u)
			for k, g in pairs(w.goal) do
				local a = w.from[k]
				w.i[k] = if type(g) == "number" then a + (g - a) * e else a:Lerp(g, e)
			end
			if u >= 1 then table.remove(tw, n) w.done:Fire() end
		end
	end)
end
function Color3.fromHSV(h, s, v)
	local i, f = math.floor(h * 6), h * 6 % 1
	local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
	local r = ({ { v, t, p }, { q, v, p }, { p, v, t }, { p, q, v }, { t, p, v }, { v, p, q } })[i % 6 + 1]
	return Color3.new(r[1], r[2], r[3])
end
getmetatable(Color3.new()).ToHSV = function(c)
	local mx, mn = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
	local h, d = 0, mx - mn
	if d > 0 then h = (if mx == c.R then ((c.G - c.B) / d) % 6 elseif mx == c.G then (c.B - c.R) / d + 2 else (c.R - c.G) / d + 4) / 6 end
	return h, if mx > 0 then d / mx else 0, mx
end
local LP = game:GetService("Players").LocalPlayer
rawset(LP, "CharacterAdded", B.signal())
