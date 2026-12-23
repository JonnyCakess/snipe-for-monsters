-- a whole shot (scope -> bullet camera -> impact -> catch) for strip.py flow. ARG = { s = species, gun = gun, fail = reason? }
local TRAIL = {}
SERVICES.RunService.RenderStepped:Connect(function()
	local fo = workspace:FindFirstChild("ClientBulletCam")
	local b = fo and fo:FindFirstChild("Body")
	if b and b.Transparency < 1 then table.insert(TRAIL, { b.CFrame.p, FAKE_T }) end
end)
local gunColor = Config.Guns[ARG.gun].color
if Client:FindFirstChild("Vfx") then gunColor = require(Client.Vfx).GunLook(ARG.gun).a end
function Store.Get() return { range = 1e12, gun = ARG.gun, guns = {}, dum = 1 } end
local function shot(name, e, label)
	MON = {}
	if e and not e.removed then MON[1] = { s = ARG.s, pos = e.pos, yaw = e.yaw } end
	for _, d in ipairs(workspace:GetDescendants()) do
		if d.Name == "MON" then table.insert(MON, { s = ARG.s, pos = Vector3.new(d:GetPivot().p.X, 0, d:GetPivot().p.Z), yaw = 0.6 }) end
	end
	for _, p in ipairs(wildFolder:GetDescendants()) do if p.ClassName == "Part" then p.Transparency = 1 end end
	dump(name, label)
	for i = 2, #TRAIL do
		local a, b = TRAIL[i - 1], TRAIL[i]
		local ka, kb = 1 - (FAKE_T - a[2]) / 0.2, 1 - (FAKE_T - b[2]) / 0.2
		if ka > 0 then
			local toCam = (cam.CFrame.p - b[1]).Unit * 0.1
			for l, q in ipairs(if OLD then { { 0.32, Color3.new(1, 0.9, 0.5), 0.5 } } else { { 0.84, Color3.fromRGB(17, 12, 26), 0 }, { 0.48, gunColor, 0 } }) do
				local o = toCam * (l - 1)
				print(table.concat({ "B", name, v3s(a[1] + o), v3s(a[1]:Lerp(b[1], 0.33) + o), v3s(a[1]:Lerp(b[1], 0.66) + o), v3s(b[1] + o), f(q[1] * ka), f(q[1] * kb), col(q[2]), f(q[3]), "1" }, "|"))
			end
		end
	end
end
enterSnipe()
SERVER = { kind = ARG.fail or "ok", delay = 0.15, broadcast = true }
local orig = INVOKE
function INVOKE(nm, id) local r = orig(nm, id) if r.pet then r.s = ARG.s r.pet.s = ARG.s end return r end
local e = freshWild(2)
e.s = ARG.s
e.model.GetExtentsSize = function() return Vector3.new(5, 6, 5) end
HIT = e
UIST.rollTime = 3
local t0, impact, hand, k = FAKE_T, nil, nil, 1
binds.Shoot()
local want = { { 0, 0.034 }, { 0, 0.12 }, { 0, 0.25 }, { 0, 0.4 }, { 1, 0.02 }, { 1, 0.07 }, { 1, 0.14 }, { 1, 0.24 }, { 2, 0.05 }, { 2, 0.15 }, { 2, 0.27 }, { 2, 0.42 }, { 2, 0.65 }, { 2, 0.95 }, { 2, 1.3 }, { 2, 1.8 } }
if ARG.fail then want = { { 1, 0.02 }, { 1, 0.24 }, { 1, 0.36 }, { 1, 0.45 }, { 1, 0.6 }, { 1, 0.75 } } end
for _ = 1, 400 do
	FRAME(1 / 60)
	if BulletCam.Phase() == "impact" and not impact then impact = FAKE_T end
	if Cin.Active() and not hand then hand = FAKE_T end
	local w = want[k]
	if not w then break end
	local from = if w[1] == 0 then t0 elseif w[1] == 1 then impact else hand
	if from and FAKE_T - from >= w[2] - 1e-6 then
		shot(string.format("%02d_%02d", (k - 1) // 4 + 1, (k - 1) % 4 + 1), e, ({ "flight", "impact", "catch" })[w[1] + 1] .. string.format("  %.2f", FAKE_T - from))
		k += 1
	end
end
