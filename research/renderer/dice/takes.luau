-- v16: picks the throws for DiceSim.TAKES. Run through takes.sh. Prints the best takes per dice count + why they won.
local D = SIM
local BUDGET = { 0.92, 1.3, 1.5, 1.7, 1.85, 2.0, 2.1, 2.2 } -- the last die lies still by then (s after the first throw)
local TRIES = { 8000, 10000, 12000, 16000, 24000, 30000, 90000, 200000 }
local WANT = 8
local deg = math.deg

function sepOf(ra, a, rb, b) -- penetration of two cubes (positive = apart)
	local d = { b[1] - a[1], b[2] - a[2], b[3] - a[3] }
	local best = -1e9
	local ax = {}
	for k = 1, 3 do table.insert(ax, { ra[k], ra[k + 3], ra[k + 6] }) table.insert(ax, { rb[k], rb[k + 3], rb[k + 6] }) end
	for i = 1, 3 do for j = 1, 3 do
		local p, q = { ra[i], ra[i + 3], ra[i + 6] }, { rb[j], rb[j + 3], rb[j + 6] }
		local c = { p[2] * q[3] - p[3] * q[2], p[3] * q[1] - p[1] * q[3], p[1] * q[2] - p[2] * q[1] }
		local l = math.sqrt(c[1] ^ 2 + c[2] ^ 2 + c[3] ^ 2)
		if l > 0.05 then table.insert(ax, { c[1] / l, c[2] / l, c[3] / l }) end
	end end
	for _, x in ipairs(ax) do
		local e = 0
		for m = 1, 3 do
			e += math.abs(ra[m] * x[1] + ra[m + 3] * x[2] + ra[m + 6] * x[3]) + math.abs(rb[m] * x[1] + rb[m + 3] * x[2] + rb[m + 6] * x[3])
		end
		best = math.max(best, math.abs(d[1] * x[1] + d[2] * x[2] + d[3] * x[3]) - e / 2)
	end
	return best
end

local function judge(s, n)
	local last = s.dice[n]
	if s.settle > BUDGET[n] then return nil end
	local score = 0
	for i = 1, n - 1 do
		if last.rest - s.dice[i].rest < (if n > 5 then 0.07 else 0.12) then return nil end
	end
	-- final picture: readable gaps, not all in the same corner
	local rests = {}
	for i = 1, n do
		local d = s.dice[i]
		table.insert(rests, d.rest)
		for j = 1, i - 1 do
			local e = s.dice[j]
			local q = math.sqrt((d.px - e.px) ^ 2 + (d.pz - e.pz) ^ 2)
			if q < (if n > 5 then 1.07 else 1.12) then return nil end
			score -= math.max(0, 1.35 - q) * 1.5
			if sepOf(d.r, { d.px, d.py, d.pz }, e.r, { e.px, e.py, e.pz }) < 0.03 then return nil end
		end
		score -= math.abs(d.px) / s.A * 0.4 / n
	end
	local mx, x0, x1 = 0, 9, -9
	for i = 1, n do
		local x = s.dice[i].px
		mx += x / n
		x0, x1 = math.min(x0, x), math.max(x1, x)
	end
	if math.abs(mx) > s.A * 0.4 then return nil end -- the group lies in the middle, not in a corner
	if n > 2 and x1 - x0 < s.A * 0.9 then return nil end
	table.sort(rests)
	for i = 2, n do score -= math.max(0, 0.06 - (rests[i] - rests[i - 1])) * 8 / n end
	-- bounces: every die leaves the floor again after its first hit; dice touch each other
	local floor, dd = {}, 0
	for _, e in ipairs(s.events) do
		if e.kind == 1 then floor[e.i] = (floor[e.i] or 0) + 1 elseif e.kind == 3 then dd += 1 end
	end
	for i = 1, n do
		if (floor[i] or 0) < (if n > 5 then 1 else 2) then return nil end
	end
	if n > 1 and dd == 0 then return nil end
	score += math.min(dd, n) * 0.25
	-- the last die goes over an edge / rocks at the very end
	local rec, tEnd = last.rec, last.rest
	local tilt = 0
	local function up(t)
		local p = rec[math.clamp(math.floor(t / D.DT) + 1, 1, #rec)]
		local k = last.topAxis
		return deg(math.acos(math.clamp(p[6 + k] * last.topSign, -1, 1)))
	end
	for t = tEnd - 0.3, tEnd - 0.06, D.DT do tilt = math.max(tilt, up(t)) end
	if tilt < (if n > 5 then 10 else 14) then return nil end
	score += math.min(tilt, 50) / 50
	-- it hesitates on the edge: slowest turning (degrees a second) while it stands tilted near the end
	local slow = 1e9
	for t = tEnd - 0.5, tEnd - 0.08, D.DT do
		local a, b = up(t), up(t + D.DT)
		if a > 15 and a < 58 then slow = math.min(slow, math.abs(b - a) / D.DT) end
	end
	score += math.max(0, 1 - slow / 250)
	if n == 1 and s.settle < 0.76 then return nil end
	-- no dice inside each other on the way
	for f = 1, #rec, 2 do
		for i = 1, n do
			for j = 1, i - 1 do
				local a, b = s.dice[i].rec[f], s.dice[j].rec[f]
				if (a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2 < 3 and f * D.DT > math.max(s.dice[i].t0, s.dice[j].t0) then
					local q = sepOf({ a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12] }, a, { b[4], b[5], b[6], b[7], b[8], b[9], b[10], b[11], b[12] }, b)
					if q < -0.06 then return nil end
				end
			end
		end
	end
	score += (last.rest - (rests[n - 1] or last.rest - 0.25)) * 0.8 - s.settle * 0.3
	return score, tilt, dd
end

for n = N0, N1 do
	local list = {}
	for take = 1, TRIES[n] do
		local s = D.new(n, take)
		s:Run()
		if s.ok then
			local sc, tilt, dd = judge(s, n)
			if sc then table.insert(list, { take, sc, tilt, dd, s.settle, s.dice[n].topAxis * s.dice[n].topSign }) end
		end
	end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	local out = {}
	for k = 1, math.min(WANT, #list) do table.insert(out, tostring(list[k][1])) end
	print(string.format("\t[%d] = { %s },", n, table.concat(out, ", ")))
	local l = list[1]
	if l then print(string.format("--   %d good; best score %.2f tilt %.0f hits %d settle %.2f", #list, l[2], l[3], l[4], l[5])) end
end
