-- acceptance list of research/EGG_GROWTH_DESIGN.md with the real client code. PART chooses what to run (see run.sh)
local P, F = 0, 0
local function check(c, m) if c then P += 1 else F += 1 if F < 40 then print("FAIL: " .. m) end end end
local PLOP = 1.3
local TOTAL = { 3.2, 4.25, 5.05, 5.75, 6.41, 7.07, 7.77, 9.42 } -- plop to burst (o.time = to the burst, o.reveal = to the monster)
local HIT = { 0, 0.65, 1.45, 2.15, 2.81, 3.47, 4.17, 5.02 }
local function plain(s) return (string.gsub(s, "<[^>]+>", "")) end
local function num(s) return tonumber((string.gsub(string.match(s, "%[1 in ([%d,]+)%]") or "-1", ",", ""))) end
local function finish()
	if RESULT and STAGEFN then STAGEFN("reveal", RESULT) RUN(0.8) STAGEFN("done", RESULT) end
	RUN(2.4, 1 / 20)
	check(EggShow.Current == nil and workspace:FindFirstChild("ClientCinematic") == nil and RENDER_BINDS.SFM_Cinematic == nil, "scene cleaned up")
	check(#ROLL:GetChildren() == 0, "overlay cleaned up")
	check(Vfx.Stats().live == 0, "drawn shapes gone")
end
-- runs one catch and looks at every frame. acts = { { at, fn } ... }
local function run(o, acts, dt)
	dt = dt or 1 / 60
	acts = acts or {}
	local tag = o.tag or ("z" .. (o.z or 1))
	PLAY(o)
	local z, m, final = RESULT.pet.z, RESULT.pet.m, RESULT.odds
	local out = { peaks = {}, rests = {}, flashes = {}, words = {}, strokes = 0, cam = 0, parts = 0 }
	local lastOdds, lastK, prevTint, lockPos, lastText, lastWord = 0, 1, 1, nil, nil, nil
	local ai = 1
	while not DONE and os.clock() - T0 < 16 do
		FRAME(dt)
		local t = os.clock() - T0
		while acts[ai] and t >= acts[ai][1] do acts[ai][2]() ai += 1 end
		local sh, l = SHOW(), LAYER()
		if l and l:FindFirstChild("Odds") then
			lastText = l.Odds.Text
			local n = num(l.Odds.Text)
			check(n >= lastOdds, tag .. ": odds never go down") check(n <= final, tag .. ": odds never above the result " .. n)
			lastOdds = n
			local w = l:FindFirstChild("SizeWord")
			check(l:FindFirstChild("SideWord") == nil, "one word at a time")
			if w then
				lastWord = (string.gsub(plain(w.Text), "!", ""))
				-- never cut off: hung on the right with a margin, and the whole box at its scale is inside the screen
				local s = w.UIScale.Scale
				check(w.AnchorPoint.X == 1 and w.Position.xo <= W - 20 and w.Position.xo - w.Size.xo * s >= 0 and w.Position.yo + w.Size.yo * s / 2 < H, tag .. ": word inside the screen")
				local found = false
				for i = 2, z do found = found or lastWord == string.upper(Config.Sizes[i].name) end
				check(found, tag .. ": word not above the real size: " .. lastWord)
				check(sh == nil or sh.hatched or lastWord == string.upper(Config.Sizes[sh.k].name), tag .. ": word belongs to the egg's size")
			end
			local tb = l.SizeTint.BackgroundTransparency
			if tb < 0.9 and prevTint >= 0.9 then table.insert(out.flashes, t) out.tint = tb end
			out.tint = math.min(out.tint or 1, tb)
			prevTint = tb
		end
		if sh and sh.egg and not sh.hatched then
			check(sh.k <= z, tag .. ": size above the result")
			out.parts = math.max(out.parts, #sh.egg.parts + (if sh.ped then #sh.ped.list else 0))
			if sh.settled then
				local h = HEIGHT()
				local gt = sh:T(sh:Now())
				if gt >= dt * 2 then
					-- between landing and hatch the camera only backs away, on one straight line, as far as the size says
					local pos = CAMERA.CFrame.p
					lockPos = lockPos or pos
					local pull = sh:_pull(sh:Now())
					out.pull0 = out.pull0 or pull
					check(pull >= (out.pull or 0) - 1e-9, tag .. ": the camera came nearer")
					out.pull = pull
					local d = (pos - (sh.center + (lockPos - sh.center) * (pull / out.pull0))).Magnitude
					if not (sh.knockAt and sh:Now() - sh.knockAt < 0.52) then out.cam = math.max(out.cam, d) end
					check(d < 0.95, tag .. ": knock too big")
				end
				if not sh.crackAt[1] and h then
					out.peaks[sh.k] = math.max(out.peaks[sh.k] or 0, h)
					local a = if sh.k == 1 then gt else sh:Now() - sh.hitAt[sh.k]
					if a > (if sh.k == 1 then 0.1 else 0.25) then
						out.rests[sh.k] = math.min(out.rests[sh.k] or 9, h)
					end
					-- texts keep clear of the resting egg
					if a > 0.95 and l and l:FindFirstChild("Odds") and not o.tapped then
						local _, top, _, _, right = HEIGHT()
						check((l.Odds.Position.yo + l.Odds.Size.yo) / H <= top + 0.012, string.format("%s: odds over the egg %.3f %.3f", tag, (l.Odds.Position.yo + l.Odds.Size.yo) / H, top))
						local w = l:FindFirstChild("SizeWord")
						if w then check((w.Position.xo - w.Size.xo - W / 2) / H >= right, string.format("%s: word over the egg %.3f %.3f", tag, (w.Position.xo - w.Size.xo - W / 2) / H, right)) end
						local k = l:FindFirstChild("LuckWord")
						if k then check((W / 2 - k.Position.xo - k.Size.xo / 2) / H >= right and k.Position.yo >= 60, tag .. ": luck text clear of the egg and the top bar") end
					end
				end
				if sh.crackAt[1] and not out.crackS then
					out.crackS = select(1, EggShow.ScaleAt(sh.plan, sh.crackAt[1] - sh.t0 - sh.poopTotal, sh.over))
					out.crackK = sh.k
				end
			else
				check(h == nil, "") P -= 1
			end
		end
		out.strokes = math.max(out.strokes, Vfx.Stats().stroke)
	end
	out.time = os.clock() - T0
	-- the clock of the growth ends at the burst; the monster comes HatchTiming later (a rare or huge one is a ball of light first)
	for _, q in ipairs(STAGES) do if q.n == "hatch" then
		local late, sp = os.clock() - q.t, Config.Species[RESULT.pet.s]
		out.time = q.t - T0
		if not o.noStage and not o.noShow and not o.tapped then
			local want = EggShow.HatchTiming(sp.rarity, z)
			check(math.abs(late - want) < 0.06, tag .. ": monster " .. late .. " s after the burst, want " .. want)
			check(ROLL:FindFirstChild("HatchWhite") ~= nil, tag .. ": the white is there")
		end
		check(late < 1.4, tag .. ": never waits long")
	end end
	check(DONE and PLAYERR == nil, tag .. ": finished " .. tostring(PLAYERR))
	-- the end state is right, however it was reached
	local sh = SHOW()
	if not o.noStage and not o.noShow then
		check(sh and sh.hatched ~= nil and sh.k == z, tag .. ": hatched at the true size")
		check(sh and math.abs(sh.sc - Config.Sizes[z].scale) < 1e-6, tag .. ": reveal at the true size")
		check(sh and (m <= 1 or sh.paintAt ~= nil), tag .. ": mutation painted")
	end
	out.text, out.word = lastText, lastWord
	if HATCHED then out.text, out.word = HATCHED.odds, HATCHED.word and (string.gsub(plain(HATCHED.word), "!", "")) end
	local names = {}
	for _, s in ipairs(STAGES) do table.insert(names, s.n) end
	out.stages = table.concat(names, " ")
	return out
end
local ALL = { PLAN = function()
	for z = 1, 8 do for _, q in ipairs({ false, true }) do for m = 1, 2 do
		local p = EggShow.GrowPlan(z, q, m)
		check(#p.hits == z - 1, "one hit per size")
		for i, h in ipairs(p.hits) do check(h.k == i + 1 and h.s == EggShow.Scales[h.k] and math.abs(h.s / Config.Sizes[h.k].scale - 1) < 0.071, "egg scale near Config.Sizes") end
		local quick = q and z <= 4
		if not quick then check(math.abs(PLOP + p.burst - TOTAL[z] - (if m > 1 then 0.45 else 0)) < 0.02, "total time z" .. z .. " " .. PLOP + p.burst) end
		if quick and m == 1 then check(math.abs(EggShow.PoopTotal("drop", true) + p.burst - ({ 1.45, 2.35, 2.85, 3.25 })[z]) < 0.05, "quick total z" .. z) end
		-- peaks and rests climb, for every overshoot setting; exact at the first crack
		for _, over in ipairs({ 1, 0.5, 0 }) do
			local lastPeak, lastLow = 0, 0
			for i, h in ipairs(p.hits) do
				local to = if p.hits[i + 1] then p.hits[i + 1].at else p.cracks[1]
				local hi, lo = 0, 9
				local t = h.at + 0.005
				while t < to do local s, y = EggShow.ScaleAt(p, t, over) hi = math.max(hi, s * y) if t > h.at + 0.25 then lo = math.min(lo, s * y) end t += 0.005 end
				check(hi > lastPeak + 0.02, string.format("peak climbs z%d hit %d over %.1f: %.3f > %.3f", z, h.k, over, hi, lastPeak)) check(lo > lastLow, string.format("rest climbs z%d hit %d over %.1f %.3f %.3f", z, h.k, over, lo, lastLow))
				lastPeak, lastLow = hi, lo
			end
			check(math.abs(EggShow.ScaleAt(p, p.cracks[1], over) / EggShow.Scales[z] - 1) < 0.03, "within 3 % at the crack")
			check(z == 1 or math.abs(EggShow.ScaleAt(p, p.cracks[1], over) / EggShow.Scales[z] - 1) < 1e-6, "exact at the crack")
		end
		-- a crouch always ends in a hit; no crouch after the last one
		for t = 0, p.burst, 0.01 do
			local _, y = EggShow.ScaleAt(p, t, 1)
			if y < 0.94 + 1e-9 or (y < 0.999 and t > p.last + 0.4) then
				local near = false
				for _, h in ipairs(p.hits) do near = near or (h.at >= t and h.at - t < 0.19) or math.abs(h.at - t) < 0.02 end
				check(near, "crouch without a hit at " .. t)
			end
		end
	end end end
	-- the timing gives nothing away: up to its last hit every size runs like the biggest
	local top = EggShow.GrowPlan(8)
	for z = 1, 7 do
		local p = EggShow.GrowPlan(z)
		for t = 0, (HIT[z + 1] - 0.41), 0.01 do if (EggShow.ScaleAt(p, t, 1)) ~= (EggShow.ScaleAt(top, t, 1)) and t < HIT[z] + 0.3 then check(false, "z" .. z .. " differs at " .. t) break end end
	end
	-- the server waits as long as the show
	for z = 1, 8 do check(math.abs(SERVER_SHOW[z] - (PLOP + EggShow.GrowPlan(z).burst)) < 0.03, "GameService EGG_SHOW " .. z) end
end, FULL = function()
	for z = 1, 8 do
		local o = run({ z = z, luck = 36 })
		check(math.abs(o.time - TOTAL[z]) < 0.06, "z" .. z .. " takes " .. o.time)
		check(o.text == "[1 in " .. ({ "2", "20", "80", "300", "1,400", "7,000", "30,000", "160,000" })[z] .. "]", "final odds " .. o.text) check(num(o.text) == RESULT.odds, "odds = result.odds")
		check(o.word == (if z > 1 then string.upper(Config.Sizes[z].name) else nil), "word z" .. z)
		check(o.crackK == z and math.abs(o.crackS / EggShow.Scales[z] - 1) < 0.03, "scale at the crack")
		check(o.cam < 0.36, "camera still: " .. o.cam)
		check(#o.flashes == z - 1, "one flash per hit " .. #o.flashes)
		for i = 2, #o.flashes do check(o.flashes[i] - o.flashes[i - 1] > 0.5, "flashes far apart") end
		local want = "start egg settle" for k = 2, z do want ..= " grow" .. k end
		check(o.stages == want .. " crack1 crack2 crack3 hatch", o.stages)
		local pk, rs = "", ""
		for k = 1, z do
			pk ..= string.format(" %3.0f", o.peaks[k] * 100) rs ..= string.format(" %3.0f", o.rests[k] * 100)
			if k > 1 then check(o.peaks[k] > 0.85, "every hit slams into the picture " .. k) check(o.rests[k] > o.rests[k - 1] + 0.012, "screen rest climbs " .. k .. " z" .. z) end
		end
		print(string.format("z%d %.2f s  peaks%%%s  rests%%%s  camera back x%.2f, off its line %.2f studs, %d strokes, %d egg + pedestal parts", z, o.time, pk, rs, o.pull / o.pull0, o.cam, o.strokes, o.parts))
		check(z < 2 or math.abs(o.pull / o.pull0 - EggShow.Scales[z] ^ 0.62) < 0.02, "farther back the bigger: " .. o.pull)
		check(z < 8 or (o.rests[8] > 0.55 and o.rests[8] < 0.75), "Titanic rests at 55 to 75 %")
		finish()
	end
	check(#TASK_ERRORS == 0 and (WARNS or 0) == 0, "no errors")
end, SHAPE = function()
	for _, z in ipairs({ 1, 4, 8 }) do run({ z = z, luck = 36 }) finish() end
end, MORE = function()
	-- mutation: starts plain, painted last, counts to the final number
	for _, q in ipairs({ { 1, 2 }, { 4, 5 }, { 8, 4 } }) do
		local o = run({ z = q[1], m = q[2], s = 10, tag = "mut" .. q[2] })
		check(num(o.text) == RESULT.odds and math.abs(o.time - TOTAL[q[1]] - 0.45) < 0.06, "mutation time / odds " .. o.time .. " " .. o.text) finish()
	end
	-- the server's number is not what Config.Odds says: shown as it is
	local o = run({ z = 3, odds = 55, tag = "odd odds" }) check(o.text == "[1 in 55]", o.text) finish()
	-- quest egg, quick run, no 3D scene
	o = run({ z = 4, egg = true, tag = "quest" }) check(math.abs(o.time - TOTAL[4]) < 0.06, "quest egg " .. o.time) finish()
	o = run({ z = 4, quick = true, tag = "quick" }) check(math.abs(o.time - 3.25) < 0.08 and #o.flashes == 1, "quick " .. o.time .. " " .. #o.flashes) finish()
	o = run({ z = 5, quick = true, tag = "no quick" }) check(math.abs(o.time - TOTAL[5]) < 0.06, "Massive is never quick") finish()
	o = run({ z = 6, noStage = true, tag = "2D" }) check(o.word == "GIGANTIC" and num(o.text) == RESULT.odds, "2D egg") RUN(1) check(#ROLL:GetChildren() == 0, "2D cleaned up")
	-- tiers and reduced motion
	for _, q in ipairs({ { "Lite", 0.7 }, { "Off", 1 } }) do
		FxTier.Set(q[1])
		o = run({ z = 8, tag = q[1] }) check(o.word == "TITANIC" and num(o.text) == RESULT.odds and math.abs(o.tint - q[2]) < 0.03, q[1] .. " tint " .. o.tint) check(o.strokes <= Vfx.Stats().caps.stroke, "strokes") if q[1] == "Off" then check(o.strokes <= 24, "OFF draws nothing on hits") end finish()
	end
	FxTier.Set("Full")
	game:GetService("GuiService").ReducedMotionEnabled = true
	o = run({ z = 8, tag = "calm" }) check(o.tint == 1 and o.cam < 0.01 and o.peaks[8] < 1.0, "calm: no tint, no shake, no overshoot " .. o.cam .. " " .. o.peaks[8]) for k = 3, 8 do check(o.peaks[k] > o.peaks[k - 1], "calm climbs") end finish()
	game:GetService("GuiService").ReducedMotionEnabled = false
	-- an egg show that cannot be built: the simple egg, right numbers
	local new = EggShow.new EggShow.new = function() error("broken on purpose") end
	o = run({ z = 5, tag = "broken" , noShow = true })
	EggShow.new = new
	check(o.word == "MASSIVE" and num(o.text) == RESULT.odds, "simple egg: word and odds") finish()
	WARNS = 0
	-- wild monsters in front of the egg are hidden and come back
	local wild = Instance.new("Folder") wild.Name = "ClientWild" wild.Parent = workspace
	local near, far = Instance.new("Model"), Instance.new("Model")
	for i, w in ipairs({ near, far }) do local p = Instance.new("Part") p.CFrame = CFrame.new(HITPOS + Vector3.new(if i == 1 then 1 else 60, 3, 1)) p.Parent = w w.PrimaryPart = p w.Parent = wild end
	PLAY({ z = 2 }) RUN(2)
	check(near.PrimaryPart.LocalTransparencyModifier == 1 and far.PrimaryPart.LocalTransparencyModifier == 0, "wild monster in the picture hidden") RUN(3) check(near.PrimaryPart.LocalTransparencyModifier == 0, "and back") finish()
	-- leaving in the middle
	for _, t in ipairs({ 0.4, 1.35, 2.0, 6.4, 7.8 }) do PLAY({ z = 8 }) RUN(t) Cinematic.Stop() RUN(0.5) check(DONE and PLAYERR == nil, "ends when the scene is stopped at " .. t) RESULT = nil finish() end
	check(#TASK_ERRORS == 0, "no task errors")
end, TAPS = function()
	-- taps at random moments: one tap, two taps, a hold
	local r = Random.new(SEED)
	local slow = 0
	for i = 1, 24 do
		local z, m = r:NextInteger(1, 8), if r:NextNumber() < 0.25 then 3 else 1
		local t1 = r:NextNumber(0.02, TOTAL[z])
		local kind = i % 4
		local tag = string.format("tap z%d m%d at %.2f kind %d", z, m, t1, kind)
		local acts = if kind == 0 then { { t1, DOWN }, { t1 + r:NextNumber(0.4, 2), LIFT } } elseif kind == 1 then { { t1, TAP }, { t1 + r:NextNumber(0.16, 0.7), TAP } } else { { t1, TAP } }
		local o = run({ z = z, m = m, tag = tag, egg = i % 5 == 0, tapped = true }, acts, ({ 1 / 60, 1 / 30, 1 / 20 })[i % 3 + 1])
		check(num(o.text) == RESULT.odds, tag .. ": odds " .. o.text .. " result " .. RESULT.odds)
		check(o.word == (if z > 1 then string.upper(Config.Sizes[z].name) else nil), tag .. ": word " .. tostring(o.word))
		if o.crackS then check(math.abs(o.crackS / EggShow.Scales[z] - 1) < 0.03, tag .. ": scale at the crack " .. o.crackS) end
		check(o.time < TOTAL[z] + 0.6, tag .. ": never slower")
		if kind == 2 or kind == 3 then check(o.time < t1 + 1.2 or o.time <= TOTAL[z] + 0.6 and t1 > TOTAL[z] - 1, tag .. ": over soon after the tap " .. o.time) end
		for k = 3, #o.flashes do check(o.flashes[k] - o.flashes[k - 2] > 0.66, tag .. ": at most 3 flashes a second") end
		finish()
	end
	check(#TASK_ERRORS == 0, "no task errors")
end, REVEAL = function()
	-- the eight entrances: smooth over every beat, never below the pedestal, and each one different
	for _, T in ipairs({ EggShow.RevealTiming(1, 1), EggShow.RevealTiming(7, 8) }) do
		local sums = {}
		for _, g in ipairs({ "S", "W", "T", "H", "K", "C", "L", "F" }) do
			local last, sum = nil, 0
			for f = 0, 300 do
				local a = f / 60
				local e = { EggShow._entrance({}, g, a, T, 7, 100 + a) }
				check(#e == 7, "entrance " .. g .. " gives seven")
				for i, v in ipairs(e) do
					check(v == v and math.abs(v) < 4.5, "entrance " .. g .. " value " .. i)
					if last then
						-- (a blow may start at once: landing and roar)
						local beat = math.abs(a - T.land) < 0.03 or math.abs(a - T.roar) < 0.12
						check(math.abs(v - last[i]) < (if i == 1 or i >= 6 then 0.75 else 0.3) or beat, string.format("entrance %s value %d jumps %.2f at %.2f", g, i, v - last[i], a))
					end
					sum += math.abs(v)
				end
				last = e
			end
			sums[g] = sum
			check(g == "W" or sum > 1.5, "entrance " .. g .. " does something " .. sum)
		end
	end
	for _, g in ipairs({ "W", "S", "T", "H", "K", "C", "L", "F" }) do -- played for real
		local s for i = 1, 150 do if require(CLIENT:FindFirstChild("MonsterMotion")).GaitOf(i, nil) == g then s = i break end end
		PLAY({ s = s, z = 1 })
		while not DONE do FRAME(1 / 60) end
		STAGEFN("reveal", RESULT)
		local sh = SHOW()
		check(sh.revKind == g, "species " .. s .. " enters as " .. g .. ": " .. tostring(sh.revKind))
		local prev
		for _ = 1, 200 do FRAME(1 / 60) local b = (sh.rev.parts[2] or sh.rev.parts[1]).CFrame.p check(b == b and b.Y > -1, "entrance body " .. g) local fall = sh:Now() - sh.revAt - sh.revT.land if prev then check((b - prev).Magnitude < (if (fall > -0.14 and fall < 0.05) or math.abs(fall + sh.revT.land - sh.revT.roar) < 0.1 then 3.6 else 1.6), "entrance " .. g .. " jumps " .. (b - prev).Magnitude .. " at " .. fall .. " from landing, down " .. (prev.Y - b.Y)) end prev = b end
		finish()
	end
	-- v28: the entrance of the monster and the words of the card on its times, for a common, a Legendary, a giant and a bought egg
	local Card = require(CLIENT_UI:FindFirstChild("Card"))
	for _, q in ipairs({ { s = 1 }, { s = FIRST(5) }, { s = 8, z = 6 }, { s = 1, calm = true }, { s = 1, tier = "Lite" }, { s = 1, z = 2, tier = "Off" } }) do
		local tag = "reveal s" .. q.s .. " z" .. (q.z or 1) .. (if q.calm then " calm" else q.tier or "")
		FxTier.Set(q.tier or "Full")
		game:GetService("GuiService").ReducedMotionEnabled = q.calm == true
		local res, ctx = PLAY({ s = q.s, z = q.z })
		while not DONE do FRAME(1 / 60) end
		local over = false
		task.spawn(function() Card.Show(ROLL, res, ctx) over = true end)
		local sh, t0 = SHOW(), os.clock()
		local T = sh.revT
		check(T ~= nil and T.rise < T.land and T.land < T.roar and T.roar < T.calm, tag .. ": times in order")
		check(T.roar <= (if sh.rarity >= 5 or (q.z or 1) >= 5 then 1.3 else 0.85), tag .. ": the last word is not late")
		local seen, order = {}, {}
		local up, still, last, camLast = 0, 0, nil, nil
		while os.clock() - t0 < 4.5 do
			FRAME(1 / 60)
			local a = sh:Now() - sh.revAt
			local card = ROLL:FindFirstChild("CardOverlay")
			for _, n in ipairs({ "Name", "Rarity", "OddsChip", "Income" }) do
				local o = card and card:FindFirstChild(n)
				if o and o.Visible ~= false and not seen[n] then seen[n] = a table.insert(order, n) end
			end
			local body = sh.rev.parts[2] or sh.rev.parts[1]
			local y = sh.revY or 0
			up = math.max(up, y)
			check(y >= -1e-6, tag .. ": never under the pedestal")
			check(#sh.debris + #sh.puffs < 140, tag .. ": not too many bits")
			if a > T.calm + 0.6 then -- it never freezes
				local now = body.CFrame.p + body.Size * 0.5
				if last and (now - last).Magnitude < 1e-6 then still += 1 end
				last = now
			end
			local c = CAMERA.CFrame.p
			if a > 0.2 and camLast then check((c - camLast).Magnitude < 6, tag .. ": no jump of the camera") end
			camLast = c
			if a > T.land + 0.05 then check(sh.sil == nil, tag .. ": its colours are back when it stands") end
		end
		check(still < 3, tag .. ": keeps breathing " .. still)
		check(q.calm or up > 1, tag .. ": it comes from above")
		check(#order == 4 and (q.calm or q.tier == "Off" or table.concat(order, " ") == "Name Rarity OddsChip Income"), tag .. ": words " .. table.concat(order, " "))
		if not q.calm and q.tier ~= "Off" then check(math.abs(seen.Name - T.land) < 0.05, tag .. ": the name lands with the monster " .. seen.Name) end
		check(#sh.shards == 0, tag .. ": the shell is gone")
		ROLL:FindFirstChild("CardOverlay").Activated:Fire() RUN(0.4)
		check(over, tag .. ": a tap closes the card")
		STAGEFN("done", res) RESULT = nil finish()
	end
	FxTier.Set("Full") game:GetService("GuiService").ReducedMotionEnabled = false
	check(#TASK_ERRORS == 0 and (WARNS or 0) == 0, "no errors")
end }
ALL[PART]()
print(string.format("RESULT egg growth %s: %d passed, %d failed", PART, P, F))
