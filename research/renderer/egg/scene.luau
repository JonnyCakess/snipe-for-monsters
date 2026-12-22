-- v9 egg render driver: builds an EggShow, simulates the Dice stage clock up to FRAME_T and dumps the scene
local SPECIES, MODE, FRAME_T, SEED = SCENE[1], SCENE[2], SCENE[3], SCENE[4]
do
	local Cm = getmetatable(CFrame.new())
	Cm.__sub = function(a, v) return CFrame.fromMatrix(a.p - v, a.x, a.y, a.z) end
	Cm.VectorToObjectSpace = function(a, v) return Vector3.new(a.x:Dot(v), a.y:Dot(v), a.z:Dot(v)) end
	Vector3.one = Vector3.new(1, 1, 1)
	local I = getmetatable(Instance.new("Folder"))
	I.Destroy = function(self) rawset(self, "_destroyed", true) end
end
local Config, MB, EggShow = MODS.Config, MODS.MonsterBuilder, MODS.EggShow
local FOLDER = Instance.new("Folder")
FOLDER.Name = "ClientCinematic"
local ground = Instance.new("Part")
ground.Size = Vector3.new(400, 1, 400)
ground.CFrame = CFrame.new(0, -0.5, 0)
ground.Color = Color3.fromRGB(96, 160, 70)
ground.Material = Enum.Material.Plastic
ground.TopSurface = Enum.SurfaceType.Studs
ground.Parent = FOLDER
local FLASHES = {}
local BASE = 1000
local sp = Config.Species[SPECIES]
local rarity = sp.rarity
local s = EggShow.new({
	folder = FOLDER, now = BASE, center = Vector3.new(0, 0, 0), toCam = Vector3.new(0.3, 0, 1),
	scale = 1, rarity = rarity, config = Config,
	monster = MB.Build(if MODE == "walk" then (SPECIES % 8 == 0 and SPECIES - 1 or SPECIES + 1) else SPECIES, 1),
	egg = MB.BuildEgg(SPECIES, 1), mode = MODE, seed = SEED,
	sound = function() end,
	flash = function(pos, dia, col) table.insert(FLASHES, { pos = pos, dia = dia, col = col or Color3.new(1, 1, 1), t = CURRENT_T }) end,
	burst = function() end,
})
-- Dice clock
local P = EggShow.PoopTotal(MODE)
local gap, final = EggShow.HatchTiming(rarity)
local sched = {
	{ P, function(t) s:Settle(t) end },
	{ P + gap, function(t) s:Crack(1, t) end },
	{ P + 2 * gap, function(t) s:Crack(2, t) end },
	{ P + 3 * gap, function(t) s:Crack(3, t) end },
	{ P + 3 * gap + final, function(t) s:Hatch(t) end },
	{ P + 3 * gap + final + 0.02, function(t)
		local m = MB.Build(SPECIES, 1)
		s:Reveal(m, t)
	end },
}
TIMES = { P = P, gap = gap, final = final, hatch = P + 3 * gap + final }
-- optional skip simulation: SCENE[5] = tap during the plop at t (Dice: settle now, cracks follow from there)
-- SCENE[6] = tap during the cracks at t (Dice: hatch now)
if SCENE[5] then
	local k = SCENE[5]
	sched = {
		{ k, function(t) s:Settle(t) end },
		{ k + gap, function(t) s:Crack(1, t) end },
		{ k + 2 * gap, function(t) s:Crack(2, t) end },
		{ k + 3 * gap, function(t) s:Crack(3, t) end },
		{ k + 3 * gap + final, function(t) s:Hatch(t) end },
		{ k + 3 * gap + final + 0.02, function(t) s:Reveal(MB.Build(SPECIES, 1), t) end },
	}
	TIMES.P = k
	TIMES.hatch = k + 3 * gap + final
end
if SCENE[6] then
	local h = SCENE[6]
	local keep = {}
	for _, e in ipairs(sched) do
		if e[1] < h then table.insert(keep, e) end
	end
	table.insert(keep, { h, function(t) s:Hatch(t) end })
	table.insert(keep, { h + 0.02, function(t) s:Reveal(MB.Build(SPECIES, 1), t) end })
	sched = keep
	TIMES.hatch = h
end
local T = FRAME_T
if type(T) == "table" then
	-- { "hatch", +offset } etc.
	T = TIMES[T[1]] + T[2]
end
local si = 1
local tt = 0
while true do
	local step = math.min(tt, T)
	while sched[si] and sched[si][1] <= step do
		CURRENT_T = BASE + sched[si][1]
		sched[si][2](BASE + sched[si][1])
		si += 1
	end
	CURRENT_T = BASE + step
	s:Step(BASE + step)
	if tt >= T then break end
	tt = math.min(T, tt + 1 / 60)
end
local now = BASE + T
-- flashes (Effects.Flash emulation: core 0.25 -> 1 dia over 0.28 s fading, halo 0.5 -> 1.6 over 0.4 s)
for _, f in ipairs(FLASHES) do
	local a = now - f.t
	if a < 0.28 then
		local u = 1 - (1 - a / 0.28) ^ 2
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * (f.dia * (0.25 + 0.75 * u))
		p.CFrame = CFrame.new(f.pos)
		p.Color = f.col
		p.Material = Enum.Material.Neon
		p.Transparency = u
		p.Parent = FOLDER
	end
end
local cf, fov, shake = s:Camera(now)
local c = cf * shake
local function f3(v) return string.format("%.3f,%.3f,%.3f", v.X, v.Y, v.Z) end
print("C|" .. f3(c.Position) .. "|" .. f3(c.Position + c.LookVector * 10) .. "|" .. fov)
print(string.format("#T|r=" .. rarity .. " " .. sp.name .. " P=%.2f gap=%.2f final=%.2f hatch=%.2f frame=%.2f", P, gap, final, TIMES.hatch, T))
-- dump parts under FOLDER that are not destroyed
local function alive(o)
	local n = o
	while n do
		if rawget(n, "_destroyed") then return false end
		if n == FOLDER then return true end
		n = rawget(n, "_parent")
	end
	return false
end
local function f(x) return string.format("%.3f", x or 0) end
local function col(c) return f(c.R) .. "," .. f(c.G) .. "," .. f(c.B) end
local function cfs(cf) return table.concat({ f(cf.p.X), f(cf.p.Y), f(cf.p.Z), f(cf.x.X), f(cf.x.Y), f(cf.x.Z), f(cf.y.X), f(cf.y.Y), f(cf.y.Z), f(cf.z.X), f(cf.z.Y), f(cf.z.Z) }, ",") end
local id = 0
local n = 0
for _, o in ipairs(COUNTS.all) do
	id += 1
	local pr = rawget(o, "_props")
	if alive(o) and pr.CFrame and pr.Size then
		n += 1
		local st = function(k) return tostring(pr[k] or "") end
		print(table.concat({ "P", id, 0, o.ClassName, tostring(pr.Shape or ""), cfs(pr.CFrame), f(pr.Size.X), f(pr.Size.Y), f(pr.Size.Z), col(pr.Color or Color3.new(0.64, 0.64, 0.65)), f(pr.Transparency), tostring(pr.Material or ""), st("TopSurface"), st("FrontSurface"), tostring(pr.Name), st("BottomSurface"), st("BackSurface"), st("LeftSurface"), st("RightSurface") }, "|"))
	end
end
print("#N|" .. n)
