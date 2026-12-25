-- after test_bulletcam's setup: miss, near miss, hit
TWEENS()
SCOPE_ON = function() return MC.GetMode() == "snipe" and not UIST.cine end
UI.Float = function(p, s, c) table.insert(FLOATS, { p = p, s = s, c = c, t = FAKE_T }) end
local sp0 = Config.Species[ARG.s]
function Store.Get() return { range = 1e12, gun = ARG.gun, guns = {}, dum = 1 } end
local near0 = nil
function WR.NearRay(o, d, grow, px, maxB)
	if grow < 2 and not HIT then return nil end
	local best, bk, bp = nil, 1e9, nil
	for _, e in pairs(WR.entries) do
		if not e.removed then
			local c = e.pos + Vector3.new(0, 3, 0)
			local t = (c - o):Dot(d)
			if t > 0 then
				local k = (o + d * t - c).Magnitude - 2.6
				if k < grow + px * t and k < bk then best, bk, bp = e, k, o + d * t end
			end
		end
	end
	return best, bp
end
function WR.Flinch(id, a) local e = WR.entries[id] if e then e.fl = FAKE_T e.fa = a or 1 end end
function WR.All() return WR.entries end
local function deck(e, s)
	e.s = s
	local h = SIZES[s] or 6
	e.model.GetExtentsSize = function() return Vector3.new(h * 0.8, h, h * 0.8) end
	e.part:SetAttribute("glb", "M" .. s)
	e.h = h
end
SERVICES.RunService.Heartbeat:Connect(function()
	for _, e in pairs(WR.entries) do
		if not e.removed then
			local ph = FAKE_T * 9 + e.id
			local up = math.abs(math.sin(ph)) * 0.7
			if e.fl and FAKE_T - e.fl < 0.24 then up += math.sin((FAKE_T - e.fl) / 0.24 * math.pi) * 1.1 * e.fa end
			e.part.CFrame = CFrame.new(e.pos + Vector3.new(0, up, 0)) * CFrame.Angles(0, e.yaw, math.sin(ph) * 0.08)
		end
	end
end)
MC.SetMode("base")
RUN(1.5)
local orig = INVOKE
function INVOKE(nm, id) local r = orig(nm, id) if r.pet then r.s = ARG.s r.pet.s = ARG.s end return r end
UIST.rollTime = 1.4
enterSnipe()
local herd = {}
local WP = require(SHARED.WildPath)
for i = 1, 7 do local e = spawnWild(2) e.t0 = -100 e.seed = i deck(e, ({ 9, 10, 11, 12, 13, 15, 9 })[i]) herd[i] = e end
local e = herd[ARG.row or 2]
deck(e, ARG.s)
for _ = 1, 4000 do
	local p, d, mv = WP.At(e, FAKE_T + 6.2)
	if mv and math.abs(p.X) < 5 and d.X > 0 then break end
	FRAME(1 / 30)
end
RUN(1)
binds.ZoomSet(ARG.zoom or 0.045)
HIT = nil
local UISs = SERVICES.UserInputService
local function aimAt(p, gain)
	local c = cam.CFrame
	local l = c:PointToObjectSpace(p)
	local dx, dy = math.atan2(l.X, -l.Z), math.atan2(l.Y, -l.Z)
	local k = 0.0035 * cam.FieldOfView / 70
	UISs.InputChanged:Fire({ UserInputType = Enum.UserInputType.MouseMovement, Delta = Vector3.new(dx / k * gain, -dy / k * gain, 0), Position = Vector3.zero }, false)
end
local function body(q) return q.pos + Vector3.new(0, q.h * 0.55, 0) end
GO(2.2, function() aimAt(body(e) + Vector3.new(9, -2, 6), 0.15) end)
FILMING = true
GO(0.35, function() aimAt(body(e) + Vector3.new(9, -2, 6), 0.15) end)
binds.Shoot() -- plain miss
GO(0.75)
GO(0.35, function() aimAt(body(e) + Vector3.new(e.h * 0.62, 0, 0), 0.12) end)
binds.Shoot() -- near miss
GO(0.75)
GO(0.4, function() aimAt(body(e), 0.12) end)
HIT = e
RAYCAST = function(o, d, p)
	if HIT and p and p.FilterDescendantsInstances and p.FilterDescendantsInstances[1] == wildFolder and not HIT.removed then
		return { Instance = HIT.part, Position = body(HIT) + (o - body(HIT)).Unit * HIT.h * 0.25, Normal = Vector3.yAxis }
	end
	return nil
end
SERVER = { kind = ARG.fail or "ok", delay = 0.15, broadcast = true }
binds.Shoot()
GO(ARG.tail or 3.2, function() return UIST.rolls > 0 and not Cin.Active() and FAKE_T - (UIST.startedAt or FAKE_T) > 1 end)
print("#WARNS " .. (WARNS or 0) .. " ERR " .. #TASK_ERRORS)
