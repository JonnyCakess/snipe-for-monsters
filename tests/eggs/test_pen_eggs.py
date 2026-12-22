import subprocess,re
subprocess.check_call(['python3','/home/claude/sfm/research/renderer/bundle.py'])
s=open('/tmp/sfm_render_bundle.luau').read()
i=s.index("local PS = MODS.PlotService\nlocal ok, err = pcall(PS.Init)")
s=s[:i]+'''
MODS.Decor.BuildWorld = function() end MODS.Decor.BuildValley = function() end
local PS, C = MODS.PlotService, MODS.Config
PS.Init()
local pass, fail = 0, 0
local function check(c, w) if c then pass += 1 else fail += 1 if fail < 15 then print("FAIL " .. w) end end end
local function pen(n, big) local l = {} for i = 1, 18 do l[i] = if i <= n then { id = i, s = ((i * 7) % #C.Species) + 1, z = if big then 8 else ((i - 1) % 8) + 1, m = 1 } else false end return l end
local function pets()
	local out = {}
	for _, o in ipairs(COUNTS.inst) do
		local par = rawget(o, "_parent")
		if o.ClassName == "Model" and par and rawget(par, "_props").Name == "PenMonsters" and not rawget(o, "_dead") then
			local root = rawget(o, "_props").PrimaryPart
			if not rawget(o, "_rad") then local pv, hx, hz, lx, lz = root._props.CFrame:Inverse(), -99, -99, 99, 99
				for _, d in ipairs(o:GetDescendants()) do local cf, sz = d._props.CFrame, d._props.Size if cf and sz and d._props.Name ~= "Aura" then cf = pv * cf
					local ex = math.abs(cf.x.X) * sz.X / 2 + math.abs(cf.y.X) * sz.Y / 2 + math.abs(cf.z.X) * sz.Z / 2
					local ez = math.abs(cf.x.Z) * sz.X / 2 + math.abs(cf.y.Z) * sz.Y / 2 + math.abs(cf.z.Z) * sz.Z / 2
					hx = math.max(hx, cf.p.X + ex) lx = math.min(lx, cf.p.X - ex) hz = math.max(hz, cf.p.Z + ez) lz = math.min(lz, cf.p.Z - ez) end end
				rawset(o, "_rad", math.clamp(math.max(hx - lx, hz - lz) / 2, 1.5, 9)) end
			table.insert(out, { root = root, rad = rawget(o, "_rad"), m = o })
		end
	end
	return out
end
local O = C.PlotOrigin(1)
local function overlap(rad0)
	local n, worst = 0, 0
	for _, p in ipairs(pets()) do
		local l = O:ToObjectSpace(p.root.CFrame).p
		for _, s in ipairs(C.EggSpots) do
			local d = math.sqrt((l.X - s.X) ^ 2 + (l.Z - s.Z) ^ 2)
			if d < p.rad + 3.1 then n += 1 worst = math.max(worst, p.rad + 3.2 - d) end
		end
	end
	return n, worst
end
for _, case in ipairs({ { 8, false }, { 18, false }, { 6, true } }) do
	-- eggs first (join): nobody starts on an egg and nobody walks into one
	for _, p in ipairs(pets()) do rawset(p.m, "_dead", true) end
	PS.RenderPen(1, {}, 18)
	PS.RenderEggs(1, { "Scaled", "Rainbow", "Scaled" })
	PS.RenderPen(1, pen(case[1], case[2]), 18)
	local n0, w0 = overlap()
	print("start", case[1], case[2], "overlaps", n0, w0)
	local bad, moved = 0, {}
	for _, p in ipairs(pets()) do moved[p.m] = p.root.CFrame.p end
	for k = 1, 600 do PS.DebugStepPens(0.2) local n, w = overlap() if w > 0.15 and k > 60 then bad += 1 end end
	check(bad == 0, "pets walk through eggs: " .. bad .. " of 540 samples, case " .. case[1])
	local walked = 0
	for _, p in ipairs(pets()) do if (p.root.CFrame.p - moved[p.m]).Magnitude > 1 then walked += 1 end end
	print("walked", walked, "of", case[1])
	check(walked >= case[1] * 0.5, "pets still wander")
	-- eggs placed on top of pets: they clear the spots
	PS.RenderEggs(1, {}) PS.DebugStepPens(60)
	PS.RenderEggs(1, { "Scaled", "Rainbow", "Scaled" }, 1, "place")
	local a = overlap() PS.DebugStepPens(25) local b, w = overlap()
	print("placed on pets", a, "-> after 25 s", b, w)
	check(w <= 0.15, "pets leave the spot")
	PS.RenderEggs(1, {})
end
print("pen egg test:", pass, "passed", fail, "failed")
'''
open('/tmp/pen_eggs.luau','w').write(s)
r=subprocess.run(['/tmp/luau/luau','/tmp/pen_eggs.luau'],capture_output=True,text=True); print(r.stdout[-3000:],r.stderr[-2000:])
