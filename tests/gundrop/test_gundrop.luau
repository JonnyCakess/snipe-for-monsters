-- v16 gun drop tests: real ModeController + GunDrop + ModelKit + Config on a simulated rig (rt.luau)
local FAILS, N = 0, 0
local function check(ok, msg)
	N += 1
	if not ok then
		FAILS += 1
		if FAILS < 40 then print("FAIL " .. msg) end
	end
end
RAYCAST = function(o, d) if d.Y < -1 and o.Y > 12.2 then return { Position = Vector3.new(o.X, 12.2, o.Z) } end return nil end
MC.Init()
local X = GD._test
local char, hum, root
local bagHolder = LOCAL_PLAYER
local function spawnMe(kind, gun, scale)
	if char then
		hum.Health = 0
		CHARS[char] = nil
		char:Destroy()
		char.AncestryChanged:Fire(char, nil)
	end
	GUN = gun
	char, hum, root = SPAWN(kind, -10, 30, 0, scale)
	bagHolder.Character = char
	GIVE(bagHolder, char, gun)
	bagHolder.CharacterAdded:Fire(char)
	RUN(0.05)
end
local function toStrip(yaw)
	root.CFrame = CFrame.new(-10, 12.2 + root.CFrame.Y - 12, 4) * CFrame.Angles(0, math.rad(yaw or 60), 0)
end
local function dropFolder() return workspace:FindFirstChild("ClientGunDrop") end
local function copyHandle()
	local f = dropFolder()
	local m = f and f:FindFirstChild("DropBlaster")
	return m and m:FindFirstChild("Handle"), m
end
local function part(n) return rawget(char, "_parts")[n] end
local function handGrip()
	local P = rawget(char, "_parts")
	return if P.RightHand then P.RightHand.CFrame * P.RightHand.RightGripAttachment.CFrame else P["Right Arm"].CFrame * CFrame.new(0, -1, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
end
local function dist(a, b) return (a.p - b.p).Magnitude + (a.z - b.z).Magnitude + (a.y - b.y).Magnitude end
local function snapshot()
	local t = {}
	for n, p in pairs(rawget(char, "_parts")) do t[n] = root.CFrame:Inverse() * p.CFrame end
	return t
end
local function diff(a, b) local m, who = 0, "" for n, cf in pairs(a) do local d = dist(cf, b[n]) if d > m then m, who = d, n end end return m, who end
local function heard(name, from) for _, s in ipairs(SOUNDS) do if s[1] == name and s[2] >= from then return s[2] - from end end return nil end
local GRIP = {}
for g = 1, #Config.Guns do local t = MK.BuildBlaster(g) GRIP[g] = t.Grip t:Destroy() end

-- one whole visit to the strip; returns its length
local function show(label, dt, opts)
	opts = opts or {}
	toStrip(opts.yaw)
	rawset(char, "_walk", 1)
	local guard = 0
	local before = nil
	while MC.GetMode() == "base" do
		before = snapshot()
		FRAME(dt)
		guard += 1
		if guard > 400 then check(false, label .. " never starts") return 0 end
	end
	rawset(char, "_walk", 0)
	check(MC.GetMode() == "drop", label .. " starts in drop mode")
	local t0, prev = FAKE_T, nil
	local prof = nil
	local maxGrip, maxStep, stepWho, floatOut, footSink, footMove, heldFrames = 0, 0, "", 0, 0, 0, 0
	local feet = if part("RightFoot") then { "RightFoot", "LeftFoot" } else {}
	local footAt = 0
	while MC.GetMode() == "drop" do
		FRAME(dt)
		if MC.GetMode() ~= "drop" then break end
		local s = X.mine()
		if s then
			prof = s.prof
			local h, m = copyHandle()
			if h and s.motor then
				local want = handGrip() * (s.motor.Transform or CFrame.new()) * GRIP[GUN]:Inverse()
				maxGrip = math.max(maxGrip, dist(h.CFrame, want))
				heldFrames += 1
			end
			if s.t >= prof.catch and not (prof.toss and s.t >= prof.toss[1] and s.t < prof.toss[2]) then
				check(s.motor ~= nil, label .. string.format(" gun in the hand at %.2f", s.t))
			end
			-- the real Tool never shows together with the copy
			local tool = char:FindFirstChild("Blaster")
			if tool and m then
				check(tool.Handle.LocalTransparencyModifier == 1, label .. " real tool hidden")
			end
			for _, f in ipairs(feet) do
				local y = part(f).CFrame.Y - part(f).Size.Y / 2
				if s.t > 0.15 and math.abs(y - 12.2) > footSink then footSink = math.abs(y - 12.2) footAt = s.t end
			end
		end
		local snap = snapshot()
		if prev and FAKE_T - t0 > 0.2 then
			local d, who = diff(prev, snap)
			if d / dt > maxStep then maxStep, stepWho = d / dt, string.format('%s at %.2f', who, FAKE_T - t0) end
		end
		prev = snap
		check(FAKE_T - t0 < 2.1, label .. " ends")
		if FAKE_T - t0 > 2.1 then break end
	end
	local len = FAKE_T - t0
	check(MC.GetMode() == "snipe", label .. " scope opens, got " .. MC.GetMode())
	check(len <= 1.2 * 1.3 + 2 * dt + 0.02, string.format("%s too long: %.2f", label, len))
	check(maxGrip < 1e-3, string.format("%s drift hand / grip %.5f", label, maxGrip))
	check(heldFrames > 0 or dt > 0.2, label .. " held")
	if dt < 0.05 then check(footSink < 0.06 * (opts.scale or 1), string.format("%s feet off the strip %.3f at %.2f", label, footSink, footAt)) end
	return len, maxStep, stepWho, prof
end
local function leave()
	binds.Mode("base")
	check(MC.GetMode() == "base", "left")
end
local function settled(label)
	check(not dropFolder(), label .. ": folder gone")
	check(X.mine() == nil, label .. ": no session")
	check(not X.bound(), label .. ": step disconnected")
	check(RENDER_BINDS.SFM_GunDrop == nil, label .. ": no render step")
	check((LOOPS.drop_whistle or 0) == 0, label .. ": whistle off")
	-- arms belong to the Animator again: same as a fresh character of this kind
	FRAME(1 / 60)
	for _, p in pairs(rawget(char, "_parts")) do
		for _, j in ipairs(p:GetChildren()) do
			if j.ClassName == "Motor6D" then
				check(j.C0.Rotation ~= nil and dist(j.C0.Rotation, j.Rest) < 1e-9, label .. ": C0 untouched " .. j.Name)
			end
		end
	end
	local a = snapshot()
	local P = rawget(char, "_parts")
	local arm = P.RightUpperArm or P["Right Arm"]
	if char:FindFirstChild("Blaster") == nil and rawget(char, "_walk") == 0 then
		check((root.CFrame:Inverse() * arm.CFrame).y.Y > 0.99, label .. ": arm hangs")
	end
	return a
end

-- 1. all 21 guns, both rigs, full show, final pose, real gun = copy --------------------------------------------------------
for _, kind in ipairs({ "R15", "R6" }) do
	spawnMe(kind, 1)
	local lens = {}
	for g = 1, #Config.Guns do
		GUN = g
		GIVE(LOCAL_PLAYER, char, g)
		local label = kind .. " gun " .. g
		SOUNDS = {}
		local t0 = FAKE_T
		local len, maxStep, who, prof = show(label, 1 / 60)
		table.insert(lens, string.format("%.2f", len))
		check(len > 1.17 and len < 1.24 * 1.3, string.format("%s length %.2f", label, len))
		check(prof and prof.kind == "full", label .. " full version for a new gun")
		check(maxStep < 130, string.format("%s pops: %.0f studs/s at %s", label, maxStep, who))
		for _, n in ipairs({ "drop_whoosh", "drop_catch", "drop_stomp", "drop_slap", "drop_ready" }) do
			check(heard(n, t0) ~= nil, label .. " plays " .. n)
		end
		check((heard("drop_toss", t0) ~= nil) == (g <= 4), label .. " toss only on light guns")
		check((heard("drop_spin", t0) ~= nil) == (g > 4 and g <= 13), label .. " spin only on middle guns")
		check((heard("drop_roar", t0) ~= nil) == (g > 13), label .. " roar only on late guns")
		check(heard("drop_catch", t0) < heard("drop_stomp", t0) and heard("drop_stomp", t0) < heard("drop_slap", t0) and heard("drop_slap", t0) < heard("drop_ready", t0), label .. " beat order")
		-- final pose = held aiming pose, real Tool exactly where the copy was
		local last = snapshot()
		local s = X.mine()
		check(s.phase == "aim", label .. " aim held")
		local tool = char.Blaster
		check(dist(tool.Handle.CFrame, handGrip() * GRIP[g]:Inverse()) < 1e-6, label .. " real gun on the grip")
		check(tool.Handle.LocalTransparencyModifier ~= nil and not copyHandle(), label .. " copy gone")
		local lv = root.CFrame:VectorToObjectSpace(tool.Handle.CFrame.LookVector)
		check((lv - Vector3.new(0, 0, -1)).Magnitude < 1e-3, label .. " gun level down the lane")
		local A = X.solve(s.rig, X.AIM, { grip = GRIP[g], fore = s.gun.fore })
		for key, j in pairs(s.rig.J) do
			if key ~= "Waist" then check(dist(j.inst.Transform, A[key]) < 1e-6, label .. " aim pose " .. key) end
		end
		-- second hand on the gun (R15: palm reaches the barrel)
		if kind == "R15" then
			local palm = part("LeftHand").CFrame * Vector3.new(0, -0.15, 0)
			local fore = tool.Handle.CFrame * s.gun.fore
			check((palm - fore).Magnitude < 0.75, string.format("%s second hand %.2f from the barrel", label, (palm - fore).Magnitude))
			if g == 18 then print(string.format("second hand to barrel point: %.2f studs", (palm - fore).Magnitude)) end
		end
		FRAME(1 / 60)
		local d, w = diff(last, snapshot())
		check(d < 0.03, string.format("%s jump when aiming starts %.4f %s", label, d, w))
		RUN(1)
		leave()
		check(copyHandle() ~= nil, label .. " gun thrown, not vanished")
		RUN(0.62)
		settled(label .. " after leave")
		RUN(0.6)
	end
	print(kind .. " lengths: " .. table.concat(lens, " "))
end

-- 2. frame rates: same length, same end, no drift ------------------------------------------------------------------------
for _, dt in ipairs({ 1 / 240, 1 / 144, 1 / 30, 1 / 12, 0.3 }) do
	for _, g in ipairs({ 1, 9, 21 }) do
		spawnMe("R15", g)
		X.mine()
		RUN(26, 0.25) -- (past the short window)
		local len = show(string.format("dt %.4f gun %d", dt, g), dt)
		check(len < 1.2 * 1.3 + 2 * dt + 0.02, "length")
		FRAME(1 / 60)
		check(X.mine() and X.mine().phase == "aim", "aim at any dt")
		leave()
		RUN(1.4 * 1.3)
		settled("dt")
	end
end

-- 3. pure poses: the last sample is AIM, every channel is continuous --------------------------------------------------------
for g = 1, #Config.Guns do
	for _, kind in ipairs({ "full", "short", "remote" }) do
		local prof = X.profileFor(g, kind)
		local e = X.sample(prof, prof.T)
		for ch, v in pairs(X.AIM) do check(math.abs(e[ch] - v) < 1e-9, g .. kind .. " ends in AIM: " .. ch) end
		local prev = X.sample(prof, 0)
		for i = 1, 600 do
			local p = X.sample(prof, prof.T * i / 600)
			for ch, v in pairs(p) do
				check(v == v and math.abs(v - prev[ch]) < 11, g .. kind .. " channel " .. ch .. " jumps")
			end
			prev = p
		end
	end
end

-- 4. short version when seen seconds ago; full again for another gun --------------------------------------------------------
spawnMe("R15", 5)
RUN(30, 0.25)
local a = show("first", 1 / 60)
leave()
RUN(1.3 * 1.3)
local b = show("again", 1 / 60)
check(b < 0.65 * 1.3 and a > 0.95 * 1.3, string.format("short version %.2f after %.2f", b, a))
leave()
RUN(1.3 * 1.3)
GUN = 6
GIVE(LOCAL_PLAYER, char, 6)
local c = show("new gun", 1 / 60)
check(c > 0.95, "full version for the new gun")
leave()
RUN(1.3 * 1.3)
RUN(26, 0.25)
check(show("later", 1 / 60) > 0.95, "full version later")
leave()
RUN(1.3 * 1.3)

-- 5. on / off 100 times, leaving at a different moment each time (also while the last throw still plays) -----------------------
for _, kind in ipairs({ "R15", "R6" }) do
	spawnMe(kind, 16)
	show("warm", 1 / 60)
	leave()
	RUN(1.4 * 1.3)
	local ref = settled("warm " .. kind)
	local live0 = LIVE
	for i = 1, 100 do
		root.CFrame = CFrame.new(-10, 12.2 + 3, 4) * CFrame.Angles(0, i, 0)
		if i % 3 == 0 then GUN = 14 + i % 7 GIVE(LOCAL_PLAYER, char, GUN) end
		binds.Mode("snipe")
		local folders = 0
		for k = 1, (i * 7) % 80 do
			FRAME(1 / 60)
		end
		for _, f in ipairs(workspace:GetChildren()) do if f.Name == "ClientGunDrop" then folders += 1 end end
		check(folders <= 1, "never two gun drops at once")
		binds.Mode("base")
		for _ = 1, (i * 5) % 9 do FRAME(1 / 60) end
	end
	rawset(char, "_walk", 0)
	RUN(1.5 * 1.3)
	local now = settled("100x " .. kind)
	local grew = LIVE - live0
	check(grew < 80, "leak: " .. grew .. " instances after 100 visits") -- (the cached gun may differ in part count)
	print(kind .. " 100x on/off: instances " .. (if grew >= 0 then "+" else "") .. grew)
	local d, who = diff(ref, now)
	check(d < 0.45, string.format("same pose as before the spam (idle sway only) %.2f %s", d, who))
end

-- 6. death / respawn / character removed / teleport / gun swap in the middle ----------------------------------------------------
for i, at in ipairs({ 0.05, 0.3, 0.5, 0.7, 0.9 }) do
	for _, what in ipairs({ "death", "respawn", "teleport", "swap", "toolgone", "returnplot" }) do
		spawnMe(if i % 2 == 0 then "R6" else "R15", 9)
		RUN(26, 0.25)
		toStrip()
		local label = what .. " at " .. at
		while MC.GetMode() == "base" do FRAME(1 / 60) end
		RUN(at)
		check(MC.GetMode() == "drop", label .. " in the drop")
		if what == "death" then
			hum.Health = 0
			hum.Died:Fire()
			RUN(0.1)
			check(MC.GetMode() == "base", label .. " mode")
			settled(label)
		elseif what == "respawn" then
			spawnMe("R15", 9)
			settled(label)
			RUN(1.2 * 1.3)
			check(show(label .. " next", 1 / 60) > 0.5, label .. " works for the new character")
			leave()
			RUN(0.7)
		elseif what == "teleport" then
			root.CFrame = root.CFrame + Vector3.new(40, 0, 0)
			RUN(1.3 * 1.3)
			check(MC.GetMode() ~= "drop", label .. " finished")
			if MC.GetMode() ~= "base" then leave() end
			RUN(0.7)
			settled(label)
		elseif what == "swap" then
			GUN = 20
			GIVE(LOCAL_PLAYER, char, 20)
			FRAME(1 / 60)
			local h = copyHandle()
			check(h and math.abs(h.Size.Z - 3.5) < 0.2, label .. " copy is the new gun")
			if X.mine().motor then check(dist(h.CFrame, handGrip() * X.mine().motor.Transform * GRIP[20]:Inverse()) < 1e-3, label .. " new gun in the hand") end
			RUN(1.3 * 1.3)
			check(MC.GetMode() == "snipe", label .. " scope")
			check(char.Blaster:GetAttribute("GunIndex") == 20, label .. " new gun")
			leave()
			RUN(0.7)
			settled(label)
		elseif what == "toolgone" then
			hum:UnequipTools()
			RUN(1.3 * 1.3)
			check(MC.GetMode() == "snipe", label .. " scope")
			leave()
			RUN(0.7)
			settled(label)
		else
			MC.ReturnToPlot()
			check(MC.GetMode() == "base", label)
			FRAME(1 / 60)
			settled(label)
		end
	end
end

-- 7. FX tiers, first person, avatar scale, joints nobody animates ------------------------------------------------------------------
for _, m in ipairs({ "Lite", "Off" }) do
	FxTier.Set(m)
	spawnMe("R15", 19)
	RUN(26, 0.25)
	toStrip()
	while MC.GetMode() == "base" do FRAME(1 / 60) end
	local most = 0
	while MC.GetMode() == "drop" do
		FRAME(1 / 60)
		local n = 0
		for _, d in ipairs(dropFolder():GetChildren()) do if d.Name == "DropFx" then n += 1 end end
		most = math.max(most, n)
	end
	check(if m == "Off" then most == 0 else most > 0 and most < 24, m .. " effect parts " .. most)
	leave()
	RUN(0.8)
	settled(m)
end
FxTier.Set("Full")
for _, scale in ipairs({ 0.7, 1.35 }) do
	spawnMe("R15", 12, scale)
	RUN(26, 0.25)
	show("scale " .. scale, 1 / 60, { scale = scale })
	leave()
	RUN(1.3 * 1.3)
end
spawnMe("R15", 3)
RUN(26, 0.25)
toStrip()
cam.CFrame = root.CFrame * CFrame.new(0, 1.5, 0)
for _, p in pairs(rawget(char, "_parts")) do p.LocalTransparencyModifier = 1 end
while MC.GetMode() == "base" do cam.CFrame = root.CFrame * CFrame.new(0, 1.5, 0) FRAME(1 / 60) end
RUN(0.3)
check(part("Head").LocalTransparencyModifier == 0 and (cam.CFrame.p - part("Head").CFrame.p).Magnitude > 3, "first person: camera outside, body visible")
RUN(1.2 * 1.3)
leave()
RUN(1.3 * 1.3)
ANIMATE_ON = false -- a joint without any animation keeps our Transform unless we put the old one back
local ref = snapshot()
show("frozen", 1 / 60)
leave()
RUN(0.8)
check(diff(ref, snapshot()) < 1e-3, "joints without an Animator go back to their old pose")
ANIMATE_ON = true

-- 8. camera: no cuts, never inside the character -----------------------------------------------------------------------------------
for _, g in ipairs({ 2, 10, 18 }) do
	spawnMe("R15", g)
	RUN(26, 0.25)
	toStrip()
	cam.CFrame = CFrame.lookAt(root.Position + Vector3.new(6, 6, 12), root.Position)
	while MC.GetMode() == "base" do FRAME(1 / 60) end
	local prev, worst = cam.CFrame, 0
	while MC.GetMode() == "drop" do
		FRAME(1 / 60)
		if MC.GetMode() == "drop" then
			worst = math.max(worst, (cam.CFrame.p - prev.p).Magnitude)
			check((cam.CFrame.p - root.Position).Magnitude > 4, "camera distance")
			prev = cam.CFrame
		end
	end
	check(worst < 2.2, string.format("camera step %.2f studs in one frame", worst))
	leave()
	RUN(1.3 * 1.3)
end

-- 9. other players: Tool on the strip = short show, hold, throw; nothing for people off the strip / tier OFF / far away ----------------
do
	local function other(kind, gun, z)
		local plr = Instance.new("Player")
		plr.Name = "Other"
		local bag = Instance.new("Backpack")
		bag.Parent = plr
		local ch, h, r = SPAWN(kind, 5, z, 0)
		rawset(ch, "_bag", bag)
		plr.Character = ch
		plr.Parent = SERVICES.Players
		local _ = plr.CharacterAdded
		SERVICES.Players.PlayerAdded:Fire(plr)
		GIVE(plr, ch, gun)
		return plr, ch, h, r, bag
	end
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 20, 30), Vector3.new(0, 12, 0))
	for _, kind in ipairs({ "R15", "R6" }) do
		local plr, ch, h, r, bag = other(kind, 15, 4)
		h:EquipTool(bag.Blaster)
		FRAME(1 / 60)
		local s = X.others[ch]
		check(s and s.phase == "show" and s.prof.kind == "remote", kind .. " other player's show")
		RUN(0.3)
		check(ch.Blaster.Handle.LocalTransparencyModifier == 1, "their real gun hidden")
		RUN(0.65)
		check(s.phase == "aim" and ch.Blaster.Handle.LocalTransparencyModifier == 0 and #dropFolder():GetChildren() == 0, "they aim with their real gun")
		check(r.Anchored ~= true, "their root is not touched")
		h:UnequipTools()
		FRAME(1 / 60)
		FRAME(1 / 60)
		check(X.others[ch] and X.others[ch].phase == "leave" and copyHandle() ~= nil, "their gun flies off")
		RUN(0.7)
		check(X.others[ch] == nil and not dropFolder() and not X.bound(), "all gone")
		h:EquipTool(bag.Blaster)
		FRAME(1 / 60)
		CHARS[ch] = nil
		ch:Destroy()
		ch.AncestryChanged:Fire(ch, nil)
		RUN(0.1)
		check(next(X.others) == nil and not dropFolder(), "player left mid-show")
	end
	local _, ch, h, _, bag = other("R15", 3, 40)
	h:EquipTool(bag.Blaster)
	RUN(0.1)
	check(X.others[ch] == nil, "off the strip: nothing")
	FxTier.Set("Off")
	local _, ch2, h2, _, bag2 = other("R15", 3, 4)
	h2:EquipTool(bag2.Blaster)
	RUN(0.1)
	check(X.others[ch2] == nil, "tier OFF: nothing")
	FxTier.Set("Full")
end
-- 10. broken GunDrop: the scope still opens
spawnMe("R15", 4)
RUN(1.2 * 1.3)
part("RightShoulder")
rawget(char, "_parts").RightUpperArm.RightShoulder:Destroy()
toStrip()
while MC.GetMode() == "base" do FRAME(1 / 60) end
-- v20: a rig we cannot pose still gets a gun out of the sky (simple drop)
RUN(0.35)
local h1 = copyHandle()
check(MC.GetMode() == "drop" and h1 ~= nil and h1.Position.Y > root.Position.Y + 2, "simple drop: gun in the sky")
RUN(0.6)
local h2 = copyHandle()
check(h2 ~= nil and (h2.Position - root.Position).Magnitude < 4, "simple drop: gun at the player")
check(h2 and #h2.Parent:GetDescendants() > 1, "simple drop: whole gun")
RUN(1)
check(MC.GetMode() == "snipe" and not dropFolder(), "simple drop: scope opens, copy gone")
leave()
RUN(0.7)
-- cancelled half way
toStrip()
while MC.GetMode() == "base" do FRAME(1 / 60) end
RUN(0.3)
leave()
check(MC.GetMode() == "base" and not dropFolder(), "simple drop: cancel cleans up")
check((WARNS or 0) <= 2, "only the joint warning, got " .. tostring(WARNS))
-- v20: joints under other names, AnimationConstraint style (Avatar Joint Upgrade)
do
	spawnMe("R15", 7)
	for _, d in ipairs(char:GetDescendants()) do
		if d.ClassName == "Motor6D" then
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.CFrame, a1.CFrame = d.C0, d.C1
			a0.Parent, a1.Parent = d.Part0, d.Part1
			local c = Instance.new("AnimationConstraint")
			c.Name, c.Attachment0, c.Attachment1, c.Transform = "Joint", a0, a1, CFrame.new()
			c.Parent = d.Part1
		end
	end
	for _, d in ipairs(char:GetDescendants()) do
		if d.ClassName == "Motor6D" then d:Destroy() end
	end
	local rig, missing = X.getRig(char, root)
	check(rig ~= nil, "upgraded avatar rig found, missing " .. tostring(missing))
	local n = 0
	for _, j in pairs(rig and rig.J or {}) do n += 1 end
	check(n == 15, "all 15 joints, got " .. n)
end
-- v20: the copy is held by fixed welds with the offsets of the built gun
do
	local g = X.gunFor(9, true)
	local welds, bad = 0, 0
	for _, d in ipairs(g.model:GetDescendants()) do
		if d.ClassName == "WeldConstraint" then bad += 1 end
		if d.ClassName == "Weld" then welds += 1 end
	end
	check(welds > 0 and bad == 0, "fixed welds only: " .. welds .. "/" .. bad)
end
-- v28: a training shot jumps through the arm and gives every joint back, with and without an Animator, while a show wins
for _, kind in ipairs({ "R15", "R6" }) do
	for _, anim in ipairs({ true, false }) do
		spawnMe(kind, 3)
		RUN(0.5)
		ANIMATE_ON = anim
		RUN(0.1)
		local key = if kind == "R15" then "RightUpperArm" else "Right Arm"
		local arm0 = root.CFrame:Inverse() * part(key).CFrame
		local most, conns = 0, SERVICES.RunService.PreSimulation:Count()
		for i = 1, 12 do
			GD.Kick(char, 1 + i / 12)
			for _ = 1, 12 do
				FRAME(1 / 60)
				most = math.max(most, dist(root.CFrame:Inverse() * part(key).CFrame, arm0))
			end
		end
		check(most > 0.25 and most < 2.2, string.format("%s arm kick %.2f", kind, most))
		RUN(1)
		check(dist(root.CFrame:Inverse() * part(key).CFrame, arm0) < 0.12, kind .. " arm back in place")
		if not anim then check(dist(root.CFrame:Inverse() * part(key).CFrame, arm0) < 1e-3, kind .. " exactly, without an Animator") end
		check(SERVICES.RunService.PreSimulation:Count() == conns, kind .. " kick step gone")
		ANIMATE_ON = true
	end
end
GD.Kick(nil, 1)
check(#TASK_ERRORS == 0, "no task errors")
print("GUNDROP CHECKS " .. N .. "  FAILS " .. FAILS)
if FAILS > 0 then error("gun drop tests failed") end
