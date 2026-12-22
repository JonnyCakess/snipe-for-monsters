-- dumps MonsterBuilder monsters at given poses: MONS = { {tag, s, x, y, z, yaw}, ... }
local Config, MB = MODS.Config, MODS.MonsterBuilder
local function f(x) return string.format("%.3f", x or 0) end
local function col(c) return f(c.R) .. "," .. f(c.G) .. "," .. f(c.B) end
local function cfs(cf) return table.concat({ f(cf.p.X), f(cf.p.Y), f(cf.p.Z), f(cf.x.X), f(cf.x.Y), f(cf.x.Z), f(cf.y.X), f(cf.y.Y), f(cf.y.Z), f(cf.z.X), f(cf.z.Y), f(cf.z.Z) }, ",") end
for _, m in ipairs(MONS) do
	local n0 = #COUNTS.all
	local model = MB.Build(m[2], 1)
	local aura = nil
	for i = n0 + 1, #COUNTS.all do
		local o = COUNTS.all[i]
		if rawget(o, "_props").Name == "Aura" then aura = o end
	end
	model:PivotTo(CFrame.new(m[3], m[4], m[5]) * CFrame.Angles(0, m[6], 0))
	for i = n0 + 1, #COUNTS.all do
		local o = COUNTS.all[i]
		local pr = rawget(o, "_props")
		if o ~= aura and pr.CFrame and pr.Size and (pr.Transparency or 0) < 1 then
			local st = function(k) return tostring(pr[k] or "") end
			print(table.concat({ "Q", m[1], o.ClassName, tostring(pr.Shape or ""), cfs(pr.CFrame), f(pr.Size.X), f(pr.Size.Y), f(pr.Size.Z), col(pr.Color or Color3.new(0.64, 0.64, 0.65)), f(pr.Transparency), tostring(pr.Material or ""), st("TopSurface"), st("FrontSurface"), tostring(pr.Name), st("BottomSurface"), st("BackSurface"), st("LeftSurface"), st("RightSurface") }, "|"))
		end
	end
end
