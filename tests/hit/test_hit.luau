local pass, fail = 0, 0
local function check(ok, what) if ok then pass += 1 else fail += 1 print("FAIL " .. what) end end
local function mon(x, z, o) local e = { pos = v(x, 0, z), half = 4, halfW = 3, h = 8, model = { Parent = true } } for k, w in pairs(o or {}) do e[k] = w end return e end
local eye = v(0, 14, 0)
-- shot `side` studs beside / `up` studs above the middle of a monster at distance z. fov = scope zoom, 764 px high screen
local function shot(e, side, up, fov, px)
	local mid = e.pos + v(0, e.h / 2, 0)
	local dir = (mid + v(side, up, 0) - eye).Unit
	local per = 2 * math.tan(math.rad(fov) / 2) * px / 764
	return WildRenderer.NearRay(eye, dir, HitEasy.grow, per)
end
for _, z in ipairs({ -60, -200, -500, -900 }) do
	local e = mon(0, z) entries = { e }
	local reach, reachT = 0, 0
	for s = 0, 200 do
		if shot(e, s / 4, 0, 30, HitEasy.px) == e then reach = s / 4 end
		if shot(e, s / 4, 0, 30, HitEasy.touchPx) == e then reachT = s / 4 end
	end
	print(("distance %4d: body 4.0 studs to the side, now hit up to %.1f (touch %.1f)"):format(-z, reach, reachT))
	check(reach >= 6 and reachT >= reach, "bigger than the body")
	check(reach <= 6 + -z * 0.03 + 0.5, "not absurd")
	local _, p = shot(e, 5, 0, 30, HitEasy.px)
	check(p and math.abs(p.X) <= 2.01 and p.Y > 0 and p.Y < 8, "the bullet lands on the body")
end
local a, b = mon(-7, -300), mon(7, -300) entries = { a, b }
check(shot(a, 2, 0, 30, 26) == a and shot(b, -2, 0, 30, 26) == b, "the closer one of two neighbours")
for k, bad in ipairs({ mon(0, -300, { hidden = true }), mon(0, -300, { parked = true }), mon(0, -300, { removed = true }), mon(45, -300) }) do
	entries = { bad } check(shot(bad, 0, 0, 30, 26) == nil, "cannot be hit: case " .. k)
end
entries = { mon(0, 80) } check(WildRenderer.NearRay(eye, v(0, 0, -1), HitEasy.grow, 0.04) == nil, "nothing behind the shooter")
local e = mon(0, -300) entries = { e } check(shot(e, 60, 0, 30, 26) == nil and shot(e, 0, 40, 30, 26) == nil, "a real miss stays a miss")
-- v24.1: the next (locked) zone right behind the last open one
do
	local open, lock = mon(0, -300, { b = 17 }), mon(5, -330, { b = 18 }) entries = { open, lock }
	local eye2, per = v(0, 14, 0), 0.05
	local dir = (v(4.6, 4, -330) - eye2).Unit
	check(WildRenderer.NearRay(eye2, dir, HitEasy.grow, per) == lock, "without the limit the locked one takes it")
	check(WildRenderer.NearRay(eye2, dir, HitEasy.grow, per, 17) == open, "the one he can catch takes it")
	check(WildRenderer.NearRay(eye2, dir, HitEasy.grow, per, 18) == lock, "once the zone is open both count")
	entries = { lock } check(WildRenderer.NearRay(eye2, dir, HitEasy.grow, per, 17) == nil, "locked alone: nothing with the limit")
end
print(("hit test: %d passed, %d failed"):format(pass, fail)) if fail > 0 then error("failed") end
