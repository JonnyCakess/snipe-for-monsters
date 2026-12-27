-- bones for the mesh mock + all 150 monsters as an import with bones leaves them (needs RIGS)
do
	local I = getmetatable(Instance.new("Part"))
	local get, put = I.__index, I.__newindex
	local isa = Instance.new("Part").IsA
	local scaleTo = Instance.new("Model").ScaleTo
	local function IsA(o, c) return isa(o, c) or (o.ClassName == "Bone" and c == "Attachment") end
	local function ScaleTo(o, k)
		local f = k / o:GetScale()
		scaleTo(o, k)
		for _, d in ipairs(o:GetDescendants()) do if d.ClassName == "Bone" then d.Position = d.Position * f end end
	end
	I.__index = function(o, k) if k == "IsA" then return IsA elseif k == "ScaleTo" then return ScaleTo end return get(o, k) end
	I.__newindex = function(o, k, v)
		if k == "Position" and o.ClassName == "Bone" then o._p.CFrame = CFrame.new(v) * (o._p.CFrame + o._p.CFrame.Position * -1) return end
		put(o, k, v)
	end
end
function FILL(folder, plain)
	for s, R in ipairs(RIGS) do
		local m = Instance.new("Model") m.Name = R.name:sub(7) m:SetAttribute("Species", s)
		local b = Instance.new("MeshPart") b.Name = "Body" b.TextureID = "x"
		b.Size = Vector3.new(R.hi[1] - R.lo[1], R.hi[2] - R.lo[2], R.hi[3] - R.lo[3])
		local mid = Vector3.new(-(R.lo[1] + R.hi[1]) / 2, (R.lo[2] + R.hi[2]) / 2, -(R.lo[3] + R.hi[3]) / 2)
		b.CFrame = CFrame.new(mid)
		local list = {}
		for i, q in ipairs(if plain then {} else R.bones) do
			local p = Vector3.new(-q[3][1], q[3][2], -q[3][3])
			local B = Instance.new("Bone") B.Name = "S" .. string.format("%03d", s) .. "_" .. q[1]
			local up = R.bones[q[2]]
			B.CFrame = CFrame.new(p - (if up then Vector3.new(-up[3][1], up[3][2], -up[3][3]) else mid))
			B.Transform = CFrame.new()
			B.Parent = list[q[2]] or b
			list[i] = B
		end
		b.Parent = m
		m.Parent = folder
	end
end
