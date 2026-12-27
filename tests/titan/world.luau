-- a monster as MonsterMeshes builds it: feet in the middle at 0, front -Z, height from VoxelSizes. Bones with IsA / Parent / CFrame / Transform
local Motion, Rig, VS = MOD("Motion"), MOD("Rig"), MOD("VoxelSizes")
function MAKE(s: number, seed: number?, slack: number?, turned: boolean?)
	local R = RIGS[s]
	local w, d = R.hi[1] - R.lo[1], R.hi[3] - R.lo[3]
	local k = VS[s][1] / R.H
	local foot, vf = math.max(w, d) * k, math.max(VS[s][2], VS[s][3]) * 1.35
	if foot > vf then k *= vf / foot end
	local cx, cz = (R.lo[1] + R.hi[1]) / 2, (R.lo[3] + R.hi[3]) / 2
	local body = { list = {}, GetDescendants = function(b) return b.list end }
	local isa = function(b, c) return c == "Bone" end
	-- (an importer may hand over joints that are turned: everything must still work)
	local tw = if turned then CFrame.Angles(0.4, 1.1, -0.7) else CFrame.new()
	local W = {}
	for i, q in ipairs(R.bones) do
		local p = Vector3.new(-(q[3][1] - cx) * k, q[3][2] * k, -(q[3][3] - cz) * k)
		W[i] = CFrame.new(p) * tw
		local up = body.list[q[2]]
		body.list[i] = { Name = q[1], IsA = isa, Parent = up or body, CFrame = if up then W[q[2]]:Inverse() * W[i] else W[i], Transform = CFrame.new(), rest = W[i], up = q[2] }
	end
	local m = Motion.New(s, nil, seed or s * 13, R.H * k, w * k / 2, d * k / 2, slack or 1.3)
	local r = Rig.From(body, CFrame.new(), s)
	assert(r, "no rig " .. s)
	Rig.Tune(r, m)
	return { s = s, r = r, m = m, body = body, k = k, h = R.H * k, w = w * k, d = d * k }
end
-- where every bone is now, seen from the body
function BONES(c)
	local W = {}
	for i, b in ipairs(c.body.list) do
		W[i] = (if b.up > 0 then W[b.up] else CFrame.new()) * b.CFrame * b.Transform
	end
	return W
end
