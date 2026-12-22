-- v12 bullet cam key-frame recorder (runs after setup.luau): plays real shots and prints the camera, the bullet /
-- cinematic parts, the trail history, flashes / bursts and the wild pose at chosen moments.
local FXLOG = {}
Effects.Flash = function(pos, dia, col) table.insert(FXLOG, { k = "flash", pos = pos, dia = dia or 6, t = FAKE_T }) end
Effects.Burst = function(pos, col, sc) table.insert(FXLOG, { k = "burst", pos = pos, sc = sc or 1, col = col, t = FAKE_T }) end

local function f(x) return string.format("%.3f", x or 0) end
local function v3s(v) return f(v.X) .. "," .. f(v.Y) .. "," .. f(v.Z) end
local function cfs(cf) return table.concat({ f(cf.p.X), f(cf.p.Y), f(cf.p.Z), f(cf.x.X), f(cf.x.Y), f(cf.x.Z), f(cf.y.X), f(cf.y.Y), f(cf.y.Z), f(cf.z.X), f(cf.z.Y), f(cf.z.Z) }, ",") end
local function col(c) if not c then return "0.64,0.64,0.65" end return f(c.R) .. "," .. f(c.G) .. "," .. f(c.B) end

local TRAIL = {}
SERVICES.RunService.RenderStepped:Connect(function()
	local fo = workspace:FindFirstChild("ClientBulletCam")
	local body = fo and fo:FindFirstChild("Body")
	if body and body.Transparency < 1 then
		table.insert(TRAIL, { p = body.CFrame.Position, t = FAKE_T })
	end
end)

local function dumpFolder(name, tag)
	local fo = workspace:FindFirstChild(name)
	if not fo then return end
	for _, d in ipairs(fo:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 then
			print(table.concat({ "X", tag, d.ClassName, tostring(d.Shape or ""), cfs(d.CFrame), v3s(d.Size), col(d.Color), f(d.Transparency), tostring(d.Material or ""), d.Name }, "|"))
		end
	end
end

local function capture(name, e, shotT)
	print("F|" .. name .. "|" .. cfs(cam.CFrame) .. "|" .. f(cam.FieldOfView) .. "|" .. f(FAKE_T - shotT) .. "|" .. tostring(BulletCam.Phase()))
	if e and not e.removed then
		print("W|" .. name .. "|" .. e.s .. "|" .. v3s(e.pos) .. "|" .. f(e.yaw))
	end
	dumpFolder("ClientBulletCam", name)
	dumpFolder("ClientCinematic", name)
	for _, tp in ipairs(TRAIL) do
		if FAKE_T - tp.t <= 0.3 then
			print("T|" .. name .. "|" .. v3s(tp.p) .. "|" .. f(FAKE_T - tp.t))
		end
	end
	for _, x in ipairs(FXLOG) do
		if FAKE_T - x.t <= 0.8 then
			print("E|" .. name .. "|" .. x.k .. "|" .. v3s(x.pos) .. "|" .. f(x.dia or x.sc) .. "|" .. f(FAKE_T - x.t))
		end
	end
	local ov = LOCAL_PLAYER.PlayerGui:FindFirstChild("SFM_BulletCam")
	if ov then
		local fl = ov:FindFirstChild("Flash")
		print("O|" .. name .. "|" .. f(ov.Top.Size.ys) .. "|" .. f(fl and fl.BackgroundTransparency or 1) .. "|" .. tostring(ov.Bottom.Skip.Visible ~= false) .. "|" .. ov.Bottom.Skip.Text)
	end
end

-- shot 1: catch, biome 2 (long-ish shot)
enterSnipe()
SERVER = { kind = "ok", delay = 0.15, broadcast = true }
local e = freshWild(tonumber(SHOT_BIOME) or 2)
HIT = e
SCOPE_POS = cam.CFrame.Position
local t0 = FAKE_T
capture("scope", e, t0)
binds.Shoot()
local want = { muzzle = 0.03, chase = 0.3 }
local T = BulletCam.FlightTime(((e.pos + Vector3.new(0, 3, 0)) - SCOPE_POS).Magnitude)
print("#FLIGHT " .. f(T))
local got = {}
local impactAt = nil
local handAt = nil
for i = 1, 60 * 5 do
	FRAME(1 / 60)
	local t = FAKE_T - t0
	if BulletCam.Phase() == "impact" and not impactAt then impactAt = t end
	if t >= want.muzzle and not got.muzzle then got.muzzle = true capture("muzzle", e, t0) end
	if t >= want.chase and not got.chase then got.chase = true capture("chase", e, t0) end
	if not got.slowmo and t >= T * 0.78 then got.slowmo = true capture("slowmo", e, t0) end
	if impactAt and not got.impact and t >= impactAt + 0.03 then got.impact = true capture("impact", e, t0) end
	if Cin.Active() and not handAt then handAt = t end
	if handAt and not got.vortex and t >= handAt + 0.7 then got.vortex = true capture("vortex", e, t0) end
	if got.vortex then break end
end
print("#IMPACT " .. f(impactAt or -1) .. " HAND " .. f(handAt or -1))
RUN(2)
-- shot 2: TOO FAR -> fly back
enterSnipe()
TRAIL = {}
SERVER = { kind = "MAX_RANGE", delay = 0.1 }
local e2 = freshWild(tonumber(SHOT_BIOME) or 2)
HIT = e2
local t1 = FAKE_T
binds.Shoot()
local retAt = nil
for i = 1, 60 * 5 do
	FRAME(1 / 60)
	local t = FAKE_T - t1
	if BulletCam.Phase() == "return" and not retAt then retAt = t end
	if retAt and t >= retAt + 0.2 then capture("return", e2, t1) break end
end
