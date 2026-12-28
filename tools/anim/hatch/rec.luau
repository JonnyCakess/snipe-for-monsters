do local new=CFrame.new CFrame.new=function(x,y,z,a,b,c,d) if d==nil then return new(x,y,z) end
 return CFrame.fromMatrix(Vector3.new(x,y,z),Vector3.new(1-2*(b*b+c*c),2*(a*b+c*d),2*(a*c-b*d)),Vector3.new(2*(a*b-c*d),1-2*(a*a+c*c),2*(b*c+a*d)),Vector3.new(2*(a*c+b*d),2*(b*c-a*d),1-2*(a*a+b*b))) end end
-- ARG = { s, z, m, luck, t0, t1, fps, tap, after, glb = {sx,sy,sz}, tier, calm }
if TIER then FxTier.Set(TIER) end
if CALM then game:GetService("GuiService").ReducedMotionEnabled = true end
local function f(x) return string.format("%.3f", x or 0) end
local function v3s(v) return f(v.X) .. "," .. f(v.Y) .. "," .. f(v.Z) end
local function cfs(c) return table.concat({ v3s(c.p), v3s(c.x), v3s(c.y), v3s(c.z) }, ",") end
local function col(c) return if c then v3s(Vector3.new(c.R, c.G, c.B)) else "0.64,0.64,0.65" end
local function key0(b) local c = b.Color return if c.Keypoints then c.Keypoints[1].Value else c[1] end
local function seq(b) local c = b.Transparency local o = {} if type(c) ~= "table" or not c.Keypoints then return "0,0;1,0" end
	for _, k in ipairs(c.Keypoints) do table.insert(o, f(k.Time) .. "," .. f(k.Value)) end return table.concat(o, ";") end
if ARG.bones then -- (Roblox scales the joints of a mesh too)
	local old = METHODS.ScaleTo
	METHODS.ScaleTo = function(self, x)
		local k = x / METHODS.GetScale(self)
		old(self, x)
		for _, b in ipairs(METHODS.GetDescendants(self)) do
			if b.ClassName == "Bone" then b.Position *= k end
		end
	end
end
if ARG.glb then
	local MB = require(SHARED_FOLDER:FindFirstChild("MonsterBuilder"))
	local old = MB.Build
	MB.Build = function(s, m, ...)
		if s ~= ARG.s then return old(s, m, ...) end
		local mo = Instance.new("Model") mo.Name = "GLB"
		local r = Instance.new("Part") r.Name = "Root" r.Size = Vector3.new(1, 0.2, 1) r.Transparency = 1 r.CFrame = CFrame.new(0, 0.1, 0) r.Parent = mo
		r.PivotOffset = CFrame.new(0, -0.1, 0)
		local b = Instance.new("MeshPart") b.Name = "Body" b.Size = Vector3.new(ARG.glb[1], ARG.glb[2], ARG.glb[3]) b.CFrame = CFrame.new(0, ARG.glb[2] / 2, 0) b.Parent = mo
		mo.PrimaryPart = r
		if ARG.bones then
			mo:SetAttribute("IsMesh", true) mo:SetAttribute("Species", s) mo:SetAttribute("MeshW", ARG.glb[1]) mo:SetAttribute("MeshH", ARG.glb[2]) mo:SetAttribute("MeshD", ARG.glb[3])
			local L = {}
			for i, q in ipairs(ARG.bones) do
				local B = Instance.new("Bone") B.Name = q[1]
				local up = ARG.bones[q[2]]
				local p = Vector3.new(q[3], q[4], q[5]) - (if up then Vector3.new(up[3], up[4], up[5]) else Vector3.new(0, 0, 0))
				B.CFrame = CFrame.new(p) B.Position = p B.Transform = CFrame.new() B.Parent = L[q[2]] or b L[i] = B
			end
			BONED = BONED or {} BONED[b] = L
		end
		return mo
	end
end
if ARG.nest then
	stubModule(CLIENT, "PenEggs", { Spot = function() return CFrame.lookAt(HITPOS, HITPOS + Vector3.new(0.3, 0, 1)) end, SceneStart = function() end, SceneEnd = function() end })
	Config.PlotOrigin = function() return CFrame.new(HITPOS + Vector3.new(4, 0, 20)) end
	local old = STAGEFN
	STAGEFN = function(n, r) r.eggSlot, r.eggPlot, r.eggKind = 1, 1, ARG.nest return old(n, r) end
	MODE = "plot"
end
local GUIROOT = ROLL.Parent
local function dump(t)
	print("F|" .. f(t) .. "|" .. cfs(CAMERA.CFrame) .. "|" .. f(CAMERA.FieldOfView))
	for _, o in ipairs(workspace:GetDescendants()) do
		if o.ClassName == "Beam" and o.Enabled then
			local a, b = o.Attachment0.CFrame, o.Attachment1.CFrame
			local host = o.Attachment0.Parent
			if host and host:IsA("BasePart") then a, b = host.CFrame * a, host.CFrame * b end
			local h0, h1 = o.CurveSize0 or 0, o.CurveSize1 or 0
			print(table.concat({ "B", v3s(a.p), v3s(a.p + a.x * h0), v3s(b.p - b.x * h1), v3s(b.p), f(o.Width0), f(o.Width1), col(key0(o)), seq(o), tostring(o.LightEmission or 0) }, "|"))
		elseif o.ClassName == "Highlight" and o.Adornee then
			print("H|" .. col(o.FillColor) .. "|" .. f(o.FillTransparency))
		elseif o:IsA("BasePart") and (o.Transparency or 0) < 0.98 and (o.LocalTransparencyModifier or 0) < 0.98 and o.CFrame.p.Y < 3000 then
			local p = rawget(o, "_props")
			local st = function(k) return tostring(p[k] or "") end
			print(table.concat({ "X", o.ClassName, st("Shape"), cfs(o.CFrame), v3s(o.Size), col(o.Color), f(o.Transparency), st("Material"), st("TopSurface"), o.Parent and o.Parent.Name == "GLB" and "GLB" or "" }, "|"))
			if BONED and BONED[o] then
				local W, out = {}, {}
				for i, B in ipairs(BONED[o]) do W[i] = (W[ARG.bones[i][2]] or o.CFrame) * CFrame.new(B.Position) * B.Transform out[i] = cfs(W[i]) end
				print("K|" .. table.concat(out, ";"))
			end
		end
	end
	gui_dump(SCREEN)
	print("E|")
end
local Card = require(CLIENT_UI:FindFirstChild("Card"))
local res, ctx = PLAY({ s = ARG.s, z = ARG.z, m = ARG.m, luck = ARG.luck, egg = ARG.egg, settleCam = 1.4, quick = ARG.quick })
if ARG.odds then res.odds = ARG.odds end
local nextT, carded = ARG.t0, false
while os.clock() - T0 < ARG.t1 do
	FRAME(1 / 60)
	local t = os.clock() - T0
	if ARG.tap and t >= ARG.tap then ARG.tap = nil TAP() end
	if DONE and not carded then
		carded = true
		if PLAYERR then print("ERR " .. tostring(PLAYERR)) end
		task.spawn(function() local ok, e = pcall(Card.Show, ROLL, res, ctx) if not ok then print("ERR " .. tostring(e)) end end)
	end
	if t >= nextT - 1e-6 then dump(t) nextT += 1 / ARG.fps end
end
for _, s in ipairs(SND) do print(string.format("S|%.2f|%s|%.2f", s.t - T0, s.n, s.p)) end
for _, e in ipairs(TASK_ERRORS or {}) do print("ERR " .. tostring(e)) end
