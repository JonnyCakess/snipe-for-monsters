local pass, fail, shown = 0, 0, {}
local function check(c, tag, what) if c then pass += 1 else fail += 1 shown[tag] = (shown[tag] or 0) + 1 if shown[tag] <= 8 then print("FAIL " .. tag .. ": " .. what) end end end
local walkers, cad = 0, {}
local worstSlide = 0
for s = 1, #RIGS do
	local name = RIGS[s].name:sub(7)
	for _, turned in ipairs({ false, true }) do
		local c = MAKE(s, nil, nil, turned)
		local r, m = c.r, c.m
		for _, b in ipairs(Rig.Check(r, c.h)) do check(turned, "rig", name .. " " .. b) end
		if #r.legs > 0 and m.gait ~= "F" and not turned then walkers += 1 table.insert(cad, { 9 / (m.stride * (if r.two then 2 else 1)), name .. " " .. m.gait .. " " .. #r.legs }) end
		local last, jump, slide, deep, off, nan = {}, 0, 0, 0, 0, false
		local v = 8.5
		local prev, who, skid = nil, nil, 0
		for f = 0, 600 do
			local t = f / 60
			local w = t * v
			local a, b1, c1, d1, e1, f1, g1 = Motion.Pose(m, w, t)
			local T = Rig.Pose(r, m, w, t, 1, a, b1, c1, d1, e1, f1, g1, 0)
			local W = BONES(c)
			local at = CFrame.new(0, 0, -w) * T
			for i, l in ipairs(r.legs) do
				local id = table.find(c.body.list, l.c.b)
				-- the sole: straight under the ankle at rest
				local sole = at * W[id] * (l.c.b.rest:Inverse() * Vector3.new(l.c.p.X, 0, l.c.p.Z))
				if sole.X ~= sole.X then nan = true end
				deep = math.min(deep, sole.Y / c.h)
				if last[i] and m.gait ~= "F" then
					local dz = math.abs(sole.Z - last[i].Z) + math.abs(sole.X - last[i].X)
					jump = math.max(jump, dz)
					if sole.Y < 0.004 * c.h and last[i].Y < 0.004 * c.h then slide = math.max(slide, dz) skid += dz / #r.legs end
				end
				last[i] = sole
			end
			-- no bone jumps between two frames
			if prev then for i, q in ipairs(W) do local j_ = math.max((q.Position - prev[i].Position).Magnitude / c.h, (q.RightVector - prev[i].RightVector).Magnitude * 0.3) if j_ > off then who = RIGS[s].bones[i][1] .. string.format(' f%d u%.2f', f, w / m.stride + m.u0) end off = math.max(off, (q.Position - prev[i].Position).Magnitude / c.h, (q.RightVector - prev[i].RightVector).Magnitude * 0.3) end end
			prev = W
		end
		if #r.legs > 0 and m.gait ~= "F" then worstSlide = math.max(worstSlide, slide) end
		check(not nan, "nan", name)
		check(deep > -0.03, "floor", string.format("%s a sole %.3f h under the floor", name, deep))
		slips = (slips or 0) + skid / (10 * v) check(skid < 0.07 * 10 * v, "slide", string.format("%s %s a standing foot slips %.1f of 85 studs", name, m.gait, skid))
		check(off < 0.36, "jump", string.format("%s %s %s jumps %.3f", name, m.gait, who, off))
		-- standing: soles down
		for f = 0, 60 do
			local t = 20 + f / 6
			local a, b1, c1, d1, e1, f1, g1 = Motion.Idle(m, t, nil, true)
			local T = Rig.Pose(r, m, 5, t, 0, a, b1, c1, d1, e1, f1, g1, 0)
			local W = BONES(c)
			if m.gait ~= "F" then
				for i, l in ipairs(r.legs) do
					local id = table.find(c.body.list, l.c.b)
					local p = T * W[id] * (l.c.b.rest:Inverse() * Vector3.new(l.c.p.X, 0, l.c.p.Z))
					check((p - Vector3.new(l.c.p.X, 0, l.c.p.Z)).Magnitude < 0.035 * c.h, "stand", string.format("%s leg %d is %.3f h off its spot", name, i, (p - Vector3.new(l.c.p.X, 0, l.c.p.Z)).Magnitude / c.h))
				end
			end
		end
 		-- everything it does by itself: smooth, soles on the floor (but the one foot it lifts), back to where it was
		if not turned then
			for _, act in ipairs(m.habits) do
				local prevA, up1 = nil, 0
				for f = -6, math.ceil(Motion.ActTime[act] * 60) + 6 do
					local t = f / 60
					local a1, a2, a3, a4, a5, a6, a7 = 0, 0, 0, 0, 0, 0, 1
					table.clear(m.mood)
					if t > 0 and t < Motion.ActTime[act] then a1, a2, a3, a4, a5, a6, a7 = Motion.Act(m, act, t, 1) end
					local T = Rig.Pose(r, m, 5, 3, 0, a1, a2, a3, a4, a5, a6, a7, 0)
					local W = BONES(c)
					local upN = 0
					for i, l in ipairs(r.legs) do
						if m.gait ~= "F" then
							local p = T * W[table.find(c.body.list, l.c.b)] * (l.c.b.rest:Inverse() * Vector3.new(l.c.p.X, 0, l.c.p.Z))
							check(p.Y > -0.05 * c.h, "actfloor", name .. " " .. act .. " foot under the floor " .. p.Y / c.h)
							if p.Y > 0.06 * c.h then upN += 1 end
						end
					end
					if act ~= "jump" then check(upN <= (if act == "stomp" or act == "scratch" or act == "lunge" then 2 else 1), "actfeet", name .. " " .. act .. " " .. upN .. " feet off the floor") end
					if prevA then for i, q in ipairs(W) do check((q.Position - prevA[i].Position).Magnitude < (if act == "lunge" then 0.24 else 0.16) * c.h and (q.RightVector - prevA[i].RightVector).Magnitude < 1, "actjump", name .. " " .. act .. " " .. RIGS[s].bones[i][1] .. " jumps at " .. t) end end
					prevA = W
				end
			end
			SIGN = SIGN or {} SIGN[m.sign] = (SIGN[m.sign] or 0) + 1
			-- five minutes alone in the pen: mostly quiet, naps end softly
			local before, busy, naps = nil, 0, 0
			for f = 0, 300 * 10 do
				local a1, a2, a3, a4, a5, a6, a7 = Motion.Idle(m, 100 + f / 10, nil, false)
				if math.abs(a4) + math.abs(a6) + math.abs(a7 - 1) > 0.1 then busy += 1 end
				if m.nap > 0.5 then naps += 1 end
				if m.nap > 0 then check(m.nap <= 1 and math.abs(a4) < 0.4, "nap", name) end
			end
			QUIET = math.max(QUIET or 0, (busy) / 3000) NAPS = (NAPS or 0) + naps / 3000
		end
		Rig.Rest(r)
	end
end
table.sort(cad, function(a, b) return a[1] > b[1] end)
print("walkers", walkers, "step cycles per second at 9 studs/s: most", cad[1][1], cad[1][2], cad[2][1], cad[2][2], "middle", cad[#cad // 2][1], "least", cad[#cad][1], cad[#cad][2])
print("largest slip of a standing foot (studs per frame)", worstSlide)
print("mean skid, part of the way", slips / 2 / #RIGS)
do local o = "signature moves:" for k, v in pairs(SIGN) do o ..= " " .. k .. " " .. v end print(o) print(string.format("busy at most %.0f %% of the time, asleep %.0f %% on average", QUIET * 100, NAPS / #RIGS * 100)) end
print(string.format("titan: %d passed, %d failed", pass, fail))
