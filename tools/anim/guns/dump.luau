-- shared: dump(label) prints one film frame
local function f(x) return string.format("%.3f", x or 0) end
local function v3s(v) return f(v.X) .. "," .. f(v.Y) .. "," .. f(v.Z) end
local function cfs(c) return table.concat({ v3s(c.p), v3s(c.x), v3s(c.y), v3s(c.z) }, ",") end
local function col(c) return if c then v3s(Vector3.new(c.R, c.G, c.B)) else "0.64,0.64,0.65" end
FLOATS = {}
local fcam = workspace.CurrentCamera
local TR = {}
local function hidden(o)
	return (o.Transparency or 0) >= 0.98 or (o.LocalTransparencyModifier or 0) >= 0.98 or o.CFrame.p.Y > 3000 or o.CFrame.p.Y < -300
end
SKIPDUMP = {}
function dump(label)
	print("F|" .. label .. "|" .. cfs(fcam.CFrame) .. "|" .. f(fcam.FieldOfView) .. "|" .. f(FAKE_T))
	local fills = {}
	local list = workspace:GetDescendants()
	for _, o in ipairs(list) do
		if o.ClassName == "Highlight" and o.Adornee and (o.FillTransparency or 0) < 0.97 and o.Enabled ~= false then fills[o.Adornee] = o end
	end
	for _, o in ipairs(list) do
		if o.ClassName == "Beam" and o.Enabled then
			local a, b = o.Attachment0.CFrame, o.Attachment1.CFrame
			if o.Attachment0.Parent.Name ~= "Host" then a, b = o.Attachment0.Parent.CFrame * a, o.Attachment1.Parent.CFrame * b end
			local h0, h1 = o.CurveSize0 or 0, o.CurveSize1 or 0
			print(table.concat({ "B", v3s(a.p), v3s(a.p + a.x * h0), v3s(b.p - b.x * h1), v3s(b.p), f(o.Width0), f(o.Width1), col(o.Color[1]), f(o.Transparency[1]), tostring(o.Segments or 10) }, "|"))
		elseif o.ClassName == "Trail" and o.Parent and o.Attachment0 and o.Parent.CFrame then
			local r = TR[o] or {}
			TR[o] = r
			if not hidden(o.Parent) then
				table.insert(r, { t = FAKE_T, a = o.Parent.CFrame * o.Attachment0.Position, b = o.Parent.CFrame * o.Attachment1.Position })
			end
			for i = 2, #r do
				local p, q = r[i - 1], r[i]
				local kp, kq = 1 - (FAKE_T - p.t) / o.Lifetime, 1 - (FAKE_T - q.t) / o.Lifetime
				if kq > 0 and kp > -0.3 then
					kp = math.max(kp, 0)
					local w = (q.a - q.b).Magnitude
					local pa, pb = (p.a + p.b) * 0.5, (q.a + q.b) * 0.5
					print(table.concat({ "B", v3s(pa), v3s(pa:Lerp(pb, 0.33)), v3s(pa:Lerp(pb, 0.66)), v3s(pb), f(w * kp), f(w * kq), col(o.Color[1]), "0", "1" }, "|"))
				end
			end
		elseif o:IsA("BasePart") and not hidden(o) then
			local m = nil
			local p = o
			while p and p ~= workspace do if fills[p] then m = fills[p] end p = p.Parent end
			local s = function(k) return tostring(o[k] or "") end
			local g = o:GetAttribute("glb") or ""
			print(table.concat({ "X", o.ClassName, s("Shape"), cfs(o.CFrame), v3s(o.Size), col(o.Color), f(o.Transparency), s("Material"), s("TopSurface"), s("FrontSurface"), tostring(g),
				if m then col(m.FillColor) .. "," .. f(1 - (m.FillTransparency or 0)) else "", o.Name }, "|"))
		end
	end
	local ov = LOCAL_PLAYER.PlayerGui:FindFirstChild("SFM_BulletCam")
	print("O|" .. f(ov and ov:FindFirstChild("Top") and ov.Top.Size.ys or 0) .. "|" .. tostring(SCOPE_ON and SCOPE_ON() or false))
	for _, x in ipairs(FLOATS) do
		if FAKE_T - x.t < 0.9 then print("T|" .. v3s(x.p) .. "|" .. x.s .. "|" .. col(x.c) .. "|" .. f(FAKE_T - x.t)) end
	end
end
function TWEENS()
	local tw = {}
	local EASE = { Linear = function(x) return x end, Quad = function(x) return x * x end, Back = function(x) return x * x * (2.7 * x - 1.7) end }
	SERVICES.TweenService.Create = function(_, inst, info, goal)
		local T, st, di = info[1] or 1, info[2] and info[2].Name or "Quad", info[3] and info[3].Name or "Out"
		local w
		return { Completed = NEW_SIGNAL(), Cancel = function() if w then w.off = true end end, Play = function(self)
			local from = {}
			for k in pairs(goal) do from[k] = inst[k] end
			w = { i = inst, t0 = FAKE_T, T = T, f = EASE[st] or EASE.Quad, out = di ~= "In", from = from, goal = goal, done = self.Completed }
			table.insert(tw, w)
		end }
	end
	SERVICES.RunService.Heartbeat:Connect(function()
		for n = #tw, 1, -1 do
			local w = tw[n]
			local u = math.min(1, (FAKE_T - w.t0) / w.T)
			local e = if w.out then 1 - w.f(1 - u) else w.f(u)
			if w.off then table.remove(tw, n) continue end
			for k, g in pairs(w.goal) do
				local a = w.from[k]
				if type(g) == "number" then w.i[k] = a + (g - a) * e
				elseif g.__t == "UDim2" then w.i[k] = UDim2.new(a.xs + (g.xs - a.xs) * e, 0, a.ys + (g.ys - a.ys) * e, 0)
				else w.i[k] = a:Lerp(g, e) end
			end
			if u >= 1 then table.remove(tw, n) w.done:Fire() end
		end
	end)
	SERVICES.Debris.AddItem = function(_, i, t) task.delay(t, function() i:Destroy() end) end
end
TICK, FPS = 1 / 60, 30
local nextF = 0
function GO(sec, fn)
	local t1 = FAKE_T + sec
	while FAKE_T < t1 - 1e-6 do
		if fn then if fn() then break end end
		FRAME(TICK)
	end
end

SERVICES.RunService.RenderStepped:Connect(function() -- what is on screen: after the render steps, before the next simulation
	if FILMING and FAKE_T >= nextF - 1e-6 then
		nextF = math.max(nextF, FAKE_T - 1 / FPS) + 1 / FPS
		dump(LABEL or "")
	end
end)
