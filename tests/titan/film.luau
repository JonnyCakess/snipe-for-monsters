-- prints, per frame and monster, where every bone is (for tools/titan/film.py). LIST, NF, MODE, SPEED set before
local cast = {}
for i, s in ipairs(LIST) do cast[i] = MAKE(s, i * 77) end
local fmt = string.rep("%.4f ", 12)
for f = 0, NF - 1 do
	print("F")
	local t = f / 30
	for i, c in ipairs(cast) do
		local r, m = c.r, c.m
		local w = t * SPEED
		local amp, scare = 1, 0
		local a, b, d, e, g, h, k
		if MODE == "idle" then amp = 0 a, b, d, e, g, h, k = Motion.Idle(m, t + 20, nil, false)
		else a, b, d, e, g, h, k = Motion.Pose(m, w, t) end
		local T
		if OLD then T = CFrame.new(b, a + Motion.Stand(m, e, h), -d) * CFrame.Angles(0, g, 0) * CFrame.Angles(e, 0, h) Rig.Rest(r)
		else T = Rig.Pose(r, m, w, t, amp, a, b, d, e, g, h, k, scare) end
		local W = BONES(c)
		print(string.format("M %d %.5f %.4f", c.s, c.k, w))
		for j, q in ipairs(W) do
			q = T * q * c.body.list[j].rest:Inverse()
			local p, x, y, z = q.Position, q.RightVector, q.UpVector, -q.LookVector
			print(string.format(fmt, x.X, y.X, z.X, p.X, x.Y, y.Y, z.Y, p.Y, x.Z, y.Z, z.Z, p.Z))
		end
	end
end
