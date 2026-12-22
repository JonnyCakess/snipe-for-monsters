-- v16 unit test of UI/DiceSim + UI/Dice3D (GUI mock): every hand-picked throw, both sides, every die type and value.
do
	local I = getmetatable(Instance.new("Part"))
	local old, idx = I.__newindex, I.__index
	I.__newindex = function(t, k, v)
		local c = rawget(t, "ClassName")
		if (c == "Part" or c == "WedgePart") and k ~= "Parent" then rawget(t, "_props")[k] = v return end
		return old(t, k, v)
	end
	local function pivotTo(m, cf)
		local d = cf * rawget(m, "_props").WorldPivot:Inverse()
		for _, q in ipairs(m:GetDescendants()) do
			local pr = rawget(q, "_props")
			if pr.CFrame then pr.CFrame = d * pr.CFrame elseif pr.WorldPivot then pr.WorldPivot = d * pr.WorldPivot end
		end
		rawget(m, "_props").WorldPivot = cf
	end
	I.__index = function(t, k) if k == "PivotTo" then return pivotTo end return idx(t, k) end
end
local Dice3D = require(CLIENT_UI:FindFirstChild("Dice3D"))
local Sim = require(CLIENT_UI:FindFirstChild("DiceSim"))
local fails, checks = 0, 0
local function check(c, msg) checks += 1 if not c then fails += 1 if fails < 25 then print("FAIL " .. msg) end end end

-- 1. the models: pips per face, everything inside the unit cube, opposite faces
local world = Instance.new("Model")
local maxParts = 0
for t = 1, 6 do
	for _, lite in ipairs({ false, true }) do
		local d = Dice3D.new(world, t, { lite = lite, seed = t })
		d:Pose(CFrame.new(), 0)
		local cnt, n, ext = {}, 0, 0
		for _, p in ipairs(d.Model:GetDescendants()) do
			if p:IsA("BasePart") then
				n += 1
				if p.Name == "Pip" then local f = p:GetAttribute("Face") cnt[f] = (cnt[f] or 0) + 1 end
				local c, s = p.CFrame, p.Size
				for _, a in ipairs({ "X", "Y", "Z" }) do
					local round = p.Shape == Enum.PartType.Cylinder
					local yz = if round then math.sqrt(math.max(0, 1 - c.x[a] ^ 2)) * s.Y / 2 else math.abs(c.y[a]) * s.Y / 2 + math.abs(c.z[a]) * s.Z / 2
					ext = math.max(ext, math.abs(c.p[a]) + math.abs(c.x[a]) * s.X / 2 + yz)
				end
			end
		end
		maxParts = math.max(maxParts, n)
		for f = 1, 6 do check(cnt[f] == f, "type " .. t .. " face " .. f .. " pips " .. tostring(cnt[f])) end
		check(ext <= 0.5 + 1e-3, "type " .. t .. " sticks out of its cube: " .. ext)
		d:Destroy()
	end
end
for v = 1, 6 do local a, b = Dice3D.FACE_N[v], Dice3D.FACE_N[7 - v] check(a[1] == -b[1] and a[2] == -b[2] and a[3] == -b[3], "opposite") end

local function boxSep(ra, a, rb, b)
	local ax, best = {}, -1e9
	for k = 1, 3 do table.insert(ax, { ra[k], ra[k + 3], ra[k + 6] }) table.insert(ax, { rb[k], rb[k + 3], rb[k + 6] }) end
	for i = 1, 3 do for j = 1, 3 do
		local p, q = ax[i * 2 - 1], ax[j * 2]
		local c = { p[2] * q[3] - p[3] * q[2], p[3] * q[1] - p[1] * q[3], p[1] * q[2] - p[2] * q[1] }
		local l = math.sqrt(c[1] ^ 2 + c[2] ^ 2 + c[3] ^ 2)
		if l > 0.05 then table.insert(ax, { c[1] / l, c[2] / l, c[3] / l }) end
	end end
	for _, x in ipairs(ax) do
		local e = 0
		for m = 1, 3 do e += math.abs(ra[m] * x[1] + ra[m + 3] * x[2] + ra[m + 6] * x[3]) + math.abs(rb[m] * x[1] + rb[m + 3] * x[2] + rb[m + 6] * x[3]) end
		best = math.max(best, math.abs((b[1] - a[1]) * x[1] + (b[2] - a[2]) * x[2] + (b[3] - a[3]) * x[3]) - e / 2)
	end
	return best
end

-- 2. the throws
local takes, sink, inside, wall, jerk, settleMax, lastTurn, runMax, lastGap = 0, 0, 0, 0, 0, 0, 0, 0, 9
local flights, flyIn = 0, 9
for n = 1, 8 do
	check(#(Sim.TAKES[n] or {}) >= 4, "takes for " .. n .. ": " .. #(Sim.TAKES[n] or {}))
	for _, take in ipairs(Sim.TAKES[n] or {}) do
		for side = 1, 2 do
			takes += 1
			local s = Sim.new(n, take)
			local c0 = os.clock()
			local steps = 0
			while not s:Run(0.002) do steps += 1 end -- in slices like the game does it
			runMax = math.max(runMax, os.clock() - c0)
			check(s.ok, "take " .. n .. "/" .. take .. " " .. tostring(s.bad))
			if not s.ok then continue end
			if side == 2 then s:Mirror() end
			settleMax = math.max(settleMax, s.settle)
			for i, d in ipairs(s.dice) do
				if i < n then lastGap = math.min(lastGap, s.dice[n].rest - d.rest) end
				-- between two contacts the die flies freely: its velocity changes by gravity only, nothing steers it
				for q = 1, #d.rec do
					local p = d.rec[q]
					local t = (q - 1) * Sim.DT
					local hy = 0.5 * (math.abs(p[7]) + math.abs(p[8]) + math.abs(p[9]))
					sink = math.max(sink, hy - p[2])
					if t > d.t0 + 0.03 then
						-- no corner inside a brick of the rim
						for c = 0, 7 do
							local a1, a2, a3 = (c % 2) - 0.5, (c // 2 % 2) - 0.5, (c // 4) - 0.5
							local y = p[2] + p[7] * a1 + p[8] * a2 + p[9] * a3
							if y < Sim.WALL then
								wall = math.max(wall, math.abs(p[1] + p[4] * a1 + p[5] * a2 + p[6] * a3) - s.A, math.abs(p[3] + p[10] * a1 + p[11] * a2 + p[12] * a3) - s.B)
							end
						end
						local function free(k)
							local g = d.rec[k]
							if g[2] < 1.2 or s.A - math.abs(g[1]) < 1.2 or s.B - math.abs(g[3]) < 1.2 then return false end
							for j, o in ipairs(s.dice) do
								if j ~= i then local r = o.rec[k] if (r[1] - g[1]) ^ 2 + (r[2] - g[2]) ^ 2 + (r[3] - g[3]) ^ 2 < 4.2 then return false end end
							end
							return true
						end
						if q > 3 and free(q) and free(q - 1) and free(q - 2) then
							local a, b = d.rec[q - 1], d.rec[q - 2]
							flights += 1
							jerk = math.max(jerk, math.abs(p[1] - 2 * a[1] + b[1]) / Sim.DT ^ 2, math.abs((p[2] - 2 * a[2] + b[2]) / Sim.DT ^ 2 + Sim.G), math.abs(p[3] - 2 * a[3] + b[3]) / Sim.DT ^ 2)
						end
					end
					for j = i + 1, n do
						local o = s.dice[j].rec[q]
						if t > s.dice[j].t0 and (o[1] - p[1]) ^ 2 + (o[2] - p[2]) ^ 2 + (o[3] - p[3]) ^ 2 < 3 then
							inside = math.min(inside, boxSep({ p[4], p[5], p[6], p[7], p[8], p[9], p[10], p[11], p[12] }, p, { o[4], o[5], o[6], o[7], o[8], o[9], o[10], o[11], o[12] }, o))
						end
					end
				end
				-- it flies in on the same arc and spin: no jump where the simulation takes over
				do
					local x0, y0, z0, r0 = s:Pose(i, d.t0 - Sim.DT)
					local x1, y1, z1, r1 = s:Pose(i, d.t0 + 1e-9)
					local x2, y2, z2, r2 = s:Pose(i, d.t0 + Sim.DT * 2)
					local x3, y3, z3 = s:Pose(i, d.t0 + Sim.DT)
					local tr1, tr2 = 0, 0
					for m = 1, 9 do tr1 += r0[m] * r1[m] tr2 += r1[m] * r2[m] end
					local a1, a2 = math.acos(math.clamp((tr1 - 1) / 2, -1, 1)), math.acos(math.clamp((tr2 - 1) / 2, -1, 1))
					local v1 = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2 + (z1 - z0) ^ 2)
					local v2 = math.sqrt((x2 - x3) ^ 2 + (y2 - y3) ^ 2 + (z2 - z3) ^ 2)
					local alone = true
					for j, o in ipairs(s.dice) do
						if j ~= i then
							for q = -14, 3 do
								local tq = d.t0 + q * Sim.DT
								local ox, oy, oz, ro = s:Pose(j, tq)
								local x, y, z, rr = s:Pose(i, tq)
								local dd = (ox - x) ^ 2 + (oy - y) ^ 2 + (oz - z) ^ 2
								if dd < 4 and q >= -1 then alone = false end
								if dd < 3 and q < 0 and tq > o.t0 - 0.12 and tq > d.t0 - 0.12 then flyIn = math.min(flyIn, boxSep(rr, { x, y, z }, ro, { ox, oy, oz })) end
							end
						end
					end
					check(not alone or math.abs(v1 - v2) < 0.02 and a2 > a1 * 0.9 - 0.02 and a2 < a1 * 2.2 + 0.02, string.format("fly-in v %.3f %.3f turn %.3f %.3f", v1, v2, a1, a2))
				end
				-- no snap at the end: the turn per frame just before the rest is small, and it rests flat
				local e, f = d.rec[#d.rec], d.rec[#d.rec - 1]
				local tr = 0
				for m = 4, 12 do tr += e[m] * f[m] end
				lastTurn = math.max(lastTurn, math.deg(math.acos(math.clamp((tr - 1) / 2, -1, 1))))
				check(math.abs(e[2] - 0.5) < 0.006, "not standing flat")
				-- every value on every type: skin + pose shows it on top
				for v = 1, 6 do
					for t = 1, 5 do
						if t == 1 or (i == n and side == 1) then
							local Q = s:Skin(i, Dice3D.FACE_N[v], if t == 4 then Dice3D.FACE_N[1] else nil, v + take)
							local _, _, _, r = s:Pose(i, 99)
							local nn = Dice3D.FACE_N[v]
							local b = { Q[1] * nn[1] + Q[2] * nn[2] + Q[3] * nn[3], Q[4] * nn[1] + Q[5] * nn[2] + Q[6] * nn[3], Q[7] * nn[1] + Q[8] * nn[2] + Q[9] * nn[3] }
							check(r[4] * b[1] + r[5] * b[2] + r[6] * b[3] > 0.9999, string.format("n%d take %d die %d value %d not on top", n, take, i, v))
							local det = Q[1] * (Q[5] * Q[9] - Q[6] * Q[8]) - Q[2] * (Q[4] * Q[9] - Q[6] * Q[7]) + Q[3] * (Q[4] * Q[8] - Q[5] * Q[7])
							check(math.abs(det - 1) < 1e-9, "skin is not a turn")
						end
					end
				end
			end
		end
	end
end
check(flyIn > -0.13, "dice overlap while they fly in " .. flyIn)
check(sink < 0.001, "sinks into the tray " .. sink)
check(inside > -0.08, "dice inside each other " .. inside)
check(wall < 0.1, "through the rim " .. wall)
check(flights > 100, "too few free samples") check(jerk < 0.01, "velocity jumps in free flight " .. jerk)
check(lastTurn < 0.6, "snaps at the end " .. lastTurn)
check(lastGap > 0.05, "the last die is not the last one " .. lastGap)
print(string.format("#RESULT checks=%d fails=%d takes=%d parts<=%d sink=%.4f inside=%.3f rim=%.3f freeFlight=%d err=%.4f lastTurn=%.2f settle<=%.2f lastGap>=%.2f flyIn=%.2f sim<=%.1fms",
	checks, fails, takes, maxParts, sink, inside, wall, flights, jerk, lastTurn, settleMax, lastGap, flyIn, runMax * 1000))
