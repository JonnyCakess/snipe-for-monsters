-- frame recorder for grow_strip.py (after tests/egggrow/play.luau). ARG = { s, z, m, luck, times = { seconds after "egg" }, reveal, egg, tap }
if TIER then FxTier.Set(TIER) end
if CALM then game:GetService("GuiService").ReducedMotionEnabled = true end
local function f(x) return string.format("%.4f", x or 0) end
local function v3s(v) return f(v.X) .. "," .. f(v.Y) .. "," .. f(v.Z) end
local function cfs(c) return table.concat({ v3s(c.p), v3s(c.x), v3s(c.y), v3s(c.z) }, ",") end
local function col(c) return if c then v3s(Vector3.new(c.R, c.G, c.B)) else "0.64,0.64,0.65" end
local function key0(b) local c = b.Color return if c.Keypoints then c.Keypoints[1].Value else c[1] end
local function tr0(b) local c = b.Transparency return if type(c) == "table" then (if c.Keypoints then c.Keypoints[1].Value else c[1]) else 0 end
local function seq(b) local c = b.Transparency if type(c) ~= "table" or not c.Keypoints or #c.Keypoints < 3 then return f(tr0(b)) end
	local o = {} for _, k in ipairs(c.Keypoints) do table.insert(o, f(k.Time) .. "," .. f(k.Value)) end return table.concat(o, ";") end
local function dump(name, label)
	local h = HEIGHT()
	print("F|" .. name .. "|" .. cfs(CAMERA.CFrame) .. "|" .. f(CAMERA.FieldOfView) .. "|" .. label .. "|" .. f(h or 0))
	for _, o in ipairs(workspace:GetDescendants()) do
		if o.ClassName == "Beam" and o.Enabled then
			local a, b = o.Attachment0.CFrame, o.Attachment1.CFrame
			local host = o.Attachment0.Parent
			if host and host:IsA("BasePart") then a, b = host.CFrame * a, host.CFrame * b end
			local h0, h1 = o.CurveSize0 or 0, o.CurveSize1 or 0
			print(table.concat({ "B", name, v3s(a.p), v3s(a.p + a.x * h0), v3s(b.p - b.x * h1), v3s(b.p), f(o.Width0), f(o.Width1), col(key0(o)), seq(o), tostring(o.Segments or 10) }, "|"))
		elseif o:IsA("BasePart") and (o.Transparency or 0) < 0.98 and o.CFrame.p.Y < 3000 then
			local st = function(k) return tostring(rawget(o, "_props")[k] or "") end
			print(table.concat({ "X", name, o.ClassName, st("Shape"), cfs(o.CFrame), v3s(o.Size), col(o.Color), f(o.Transparency), st("Material"), st("TopSurface") }, "|"))
		end
	end
	gui_dump(SCREEN)
	print("E|" .. name)
end
PLAY({ s = ARG.s, z = ARG.z, m = ARG.m, luck = ARG.luck, egg = ARG.egg, settleCam = 1.4, quick = ARG.quick })
local i, revAt = 1, nil
while ARG.times[i] do
	FRAME(1 / 60)
	local t = os.clock() - T0
	if ARG.tap and t >= ARG.tap then ARG.tap = nil TAP() end
	if DONE and not revAt then
		revAt = os.clock()
		STAGEFN("reveal", RESULT)
	end
	if t >= ARG.times[i] - 1e-6 then
		dump(string.format("%02d", i), string.format("%.2f s", t))
		i += 1
	end
end
