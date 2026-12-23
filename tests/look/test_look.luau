local fails = 0
local function check(ok, text) if not ok then fails += 1 end print((if ok then "ok    " else "FAIL  ") .. text) end
local Config = require(SVC.ReplicatedStorage.Shared.Config)
local G = require(Client.GradeData)
local ATM = require(AtmosphereModule)
local function near(a, b) return math.abs(a - b) < 0.003 end
local function same(c, h) local k = G.Hex(h) return near(c.R, k[1]) and near(c.G, k[2]) and near(c.B, k[3]) end

-- 1. server, client and place file hold the same lobby look
ATM.Apply()
check(not WARNED, "Atmosphere.Apply writes no locked or bad property")
local L = G.Lobby
local a, cc, bl = Lighting.SFM_Atmosphere, Lighting.SFM_CC, Lighting.SFM_Bloom
check(near(Lighting.Brightness, L.sun) and near(Lighting.ExposureCompensation, L.exposure) and same(Lighting.Ambient, L.ambient) and same(Lighting.OutdoorAmbient, L.outdoor)
	and same(Lighting.ColorShift_Top, L.shift), "sun and shade: Atmosphere.luau = GradeData.Lobby")
check(near(a.Density, L.density) and near(a.Offset, L.offset) and near(a.Haze, L.haze) and near(a.Glare, L.glare) and near(a.StartDistance, L.start) and same(a.Color, L.atmColor) and same(a.Decay, L.atmDecay),
	"air: Atmosphere.luau = GradeData.Lobby")
check(near(cc.Saturation, L.sat) and near(cc.Contrast, L.contrast) and same(cc.TintColor, L.tint) and near(bl.Intensity, L.bloom) and near(bl.Size, L.bloomSize) and near(bl.Threshold, L.bloomThreshold)
	and near(Lighting.SFM_SunRays.Intensity, L.rays), "post effects: Atmosphere.luau = GradeData.Lobby")
for _, src in ipairs({ { "pack.py", PACK }, { "default.project.json", PROJ } }) do
	local bad = {}
	for k, v in pairs(ATM.Light) do
		local w = src[2][k]
		if k == "ClockTime" then w = src[2].TimeOfDay end
		if type(v) == "number" and (w == nil or not near(v, w)) then table.insert(bad, k) end
		if type(v) == "table" and (w == nil or not (near(v.R, w[1]) and near(v.G, w[2]) and near(v.B, w[3]))) then table.insert(bad, k) end
	end
	check(#bad == 0 and src[2].LightingStyle ~= nil and src[2].PrioritizeLightingQuality == true, src[1] .. " = Atmosphere.Light + unified lighting " .. table.concat(bad, " "))
end

-- 2. ranges, protected colours
local function sat01(x) return math.clamp(x, 0, 1) end
local function grade(c, g) -- ColorCorrection (tint, brightness, contrast, saturation)
	local o = {}
	for i = 1, 3 do o[i] = ((c[i] * g.tint[i] + g.bright) - 0.5) * (1 + g.contrast) + 0.5 end
	local l = 0.2126 * o[1] + 0.7152 * o[2] + 0.0722 * o[3]
	for i = 1, 3 do o[i] = sat01(l + (o[i] - l) * (1 + g.sat)) end
	return o
end
local function lin(x) return if x <= 0.04045 then x / 12.92 else ((x + 0.055) / 1.055) ^ 2.4 end
local function srgb(x) x = sat01(x) return if x <= 0.0031308 then x * 12.92 else 1.055 * x ^ (1 / 2.4) - 0.055 end
local function lab(c)
	local r, g, b = lin(c[1]), lin(c[2]), lin(c[3])
	local function f(t) return if t > 0.008856 then t ^ (1 / 3) else 7.787 * t + 16 / 116 end
	local x, y, z = f((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.9505), f(0.2126 * r + 0.7152 * g + 0.0722 * b), f((0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.089)
	return { 116 * y - 16, 500 * (x - y), 200 * (y - z) }
end
local function dist(p, q) local u, v = lab(p), lab(q) return math.sqrt((u[1] - v[1]) ^ 2 + (u[2] - v[2]) ^ 2 + (u[3] - v[3]) ^ 2) end
local rar = {}
for i, r in ipairs(Config.Rarities) do rar[i] = { r.color.R, r.color.G, r.color.B } end
local skins = { "FFDBC4", "F1C27D", "C68642", "8D5524", "5C3A21" }
local SUN_K = 0.344 -- estimate, see render.py
local function lit(c, g, ndl) -- surface colour under the zone light (sun part ndl)
	local o = {}
	for i = 1, 3 do o[i] = srgb(lin(c[i]) * (lin(g.outdoor[i]) + g.sun * SUN_K * (1 + lin(g.shift[i])) * ndl)) end
	return o
end
local NEUTRAL = { sun = 2.3, outdoor = { 0.6, 0.6, 0.6 }, shift = { 0, 0, 0 }, tint = { 1, 1, 1 }, bright = 0, contrast = 0, sat = 0 }
local badR, badS, badT, badRange, weak, worst = {}, {}, {}, {}, {}, 1e9
for b = 0, #G.Biomes do
	local g = if b == 0 then G.LobbyG() else G.BiomeG(b)
	for i, c in ipairs(rar) do
		local o, best, bi = grade(c, g), 1e9, 0
		for j, d in ipairs(rar) do local e = dist(o, d) if e < best then best, bi = e, j end end
		if bi ~= i then table.insert(badR, b .. ":" .. Config.Rarities[i].name) end
	end
	for _, h in ipairs(skins) do if dist(grade(G.Hex(h), g), G.Hex(h)) > 14 then table.insert(badS, b .. ":" .. h) end end
	if math.min(g.tint[1], g.tint[2], g.tint[3]) < 0.86 or math.abs(g.sat) > 0.121 then table.insert(badT, b) end
	if g.sun < 1 or g.sun > 3 or g.density > 0.5 or g.haze > 3 or g.bloom > 0.35 or g.bloomThreshold < 1.2 or g.contrast > 0.12 or g.start < 60 then table.insert(badRange, b) end
	if b > 0 then
		-- lane floor like Decor / Grade.laneFloorHSV: calmer, and one step darker when a monster has the same colour
		local h0, s0, v0 = Color3.fromHex(Config.Biomes[b].ground):ToHSV()
		s0, v0 = math.min(1, s0 * 1.08) * G.FloorS, math.min(1, v0 * 1.04) * G.FloorV
		for _, h in ipairs(Config.Biomes[b].palette) do
			local h1, s1, v1 = Color3.fromHex(h):ToHSV()
			if G.Matches(h1, s1, v1, h0, s0, v0) then v0 -= G.FloorMatchV break end
		end
		local fl = if Config.Biomes[b].floor then Color3.fromHex(Config.Biomes[b].floor) else Color3.fromHSV(h0, s0, v0) -- v18: a zone may name its floor
		local f = { fl.R, fl.G, fl.B }
		for _, h in ipairs(Config.Biomes[b].palette) do
			local c = G.Hex(h)
			local now = dist(grade(lit(c, g, 0.41), g), grade(lit(f, g, 0.71), g))
			local before = dist(lit(c, NEUTRAL, 0.41), lit(f, NEUTRAL, 0.71))
			worst = math.min(worst, now / before)
			if now < 12 and now < before * 0.8 or now < before * 0.5 then table.insert(weak, string.format("%d:%s %.0f<%.0f", b, h, now, before)) end
		end
	end
end
check(#badR == 0, "every rarity colour keeps its name in all looks " .. table.concat(badR, " "))
check(#badS == 0, "skin tones stay within 14 dE " .. table.concat(badS, " "))
check(#badT == 0, "tints >= 0.86, saturation within +-0.12 " .. table.concat(badT, " "))
check(#badRange == 0, "sun, air, bloom, contrast in safe ranges " .. table.concat(badRange, " "))
check(#weak == 0, string.format("monsters stay readable on their floor (worst keeps %.0f %% of the neutral contrast) %s", worst * 100, table.concat(weak, " ")))

-- 3. zones differ, no jumps on the way
local close = {}
for b = 1, #G.Biomes do
	for c = b + 1, #G.Biomes do
		local p, q = G.BiomeG(b), G.BiomeG(c)
		local d = dist(p.atmColor, q.atmColor) + dist(p.outdoor, q.outdoor) + math.abs(p.sun - q.sun) * 20 + math.abs(p.haze - q.haze) * 10
		if d < (if c == b + 1 then 25 else 12) then table.insert(close, string.format("%d-%d %.0f", b, c, d)) end
	end
end
check(#close == 0, "all 18 zones look different " .. table.concat(close, " "))
local jump, prev = 0, nil
for z = 0, -18 * 110, -1 do
	local g = G.LaneG(z)
	if prev then jump = math.max(jump, math.abs(g.sun - prev.sun), dist(g.atmColor, prev.atmColor) / 60, dist(g.outdoor, prev.outdoor) / 60) end
	prev = g
end
check(jump < 0.06, string.format("looks blend over the zone borders (largest step per stud %.3f)", jump))

-- 4. Grade drives the lighting
local Grade = require(Client.Grade)
Grade.Init()
local function run(s) for _ = 1, math.floor(s * 30) do ADVANCE(1 / 30) SVC.RunService.Heartbeat:Fire(1 / 30) end end
run(1)
check(near(Lighting.Brightness, L.sun), "lobby light in the lobby")
MODE, POS = "snipe", Vector3.new(0, 10, -11.5 * 110)
run(4)
check(math.abs(Lighting.Brightness - G.Biomes[12].sun) < 0.02 and math.abs(a.Haze - G.Biomes[12].haze) < 0.03, "Haunted Hollow light in the scope of zone 12")
Lighting.Brightness = 5 -- a late server write
run(6)
check(math.abs(Lighting.Brightness - G.Biomes[12].sun) < 0.02, "a late server value is put right")
WRITES = {}
run(4)
check((WRITES.Brightness or 0) <= 1 and (WRITES.TintColor or 0) <= 1, "steady look: no property writes every frame")
MODE = "base"
run(4)
check(near(Lighting.Brightness, L.sun) or math.abs(Lighting.Brightness - L.sun) < 0.02, "back to the lobby light")

-- 5. tuner
local Tune = require(Client.LookTune)
Tune.Set(true)
check(not Tune.IsOn(), "tuner stays closed for normal players")
LP:SetAttribute("SFM_Admin", true)
Tune.Set(true)
local pg = LP.PlayerGui
local function find(test) for _, d in ipairs(pg:GetDescendants()) do if test(d) then return d end end return nil end
local label = find(function(d) return type(d.Text) == "string" and d.Text:find("^sun ") end)
local kids = label.Parent:GetChildren()
local bar = kids[table.find(kids, label) + 1]
local UIS = SVC.UserInputService
bar.InputBegan:Fire({ UserInputType = Enum.UserInputType.Touch, Position = Vector3.new(100, 0, 0) })
check(near(L.sun, 2.5), "slider: tap in the middle = 2.5")
UIS.InputChanged:Fire({ UserInputType = Enum.UserInputType.Touch, Position = Vector3.new(120, 0, 0) })
UIS.InputEnded:Fire({ UserInputType = Enum.UserInputType.Touch })
UIS.InputChanged:Fire({ UserInputType = Enum.UserInputType.Touch, Position = Vector3.new(10, 0, 0) })
run(4)
check(near(L.sun, 3) and math.abs(Lighting.Brightness - 3) < 0.02, "slider: drag moves the light on screen, letting go stops it")
find(function(d) return d.Text == "<" end).Activated:Fire()
run(4)
check(math.abs(Lighting.Brightness - G.Biomes[18].sun) < 0.02 and #pg:GetChildren() == 1, "< shows zone 18 without scoping")
local red = find(function(d) return type(d.Text) == "string" and d.Text:find("^atmDecay red") end)
kids = red.Parent:GetChildren()
kids[table.find(kids, red) + 1].InputBegan:Fire({ UserInputType = Enum.UserInputType.MouseButton1, Position = Vector3.new(200, 0, 0) })
check(string.sub(G.Biomes[18].atmDecay, 1, 2) == "FF" and G.BiomeG(18).atmDecay[1] == 1, "colour slider writes the zone row")
local txt = Tune.Text()
check(txt:find("zone 18 Cosmic Void", 1, true) and txt:find('atmColor = "2A1060"', 1, true) and txt:find("sun direction") and txt:find("Realistic"), "PRINT text can be pasted back")
LP:SetAttribute("SFM_Admin", false)
run(4)
check(not Tune.IsOn() and #pg:GetChildren() == 0 and UIS.InputChanged:Count() == 0 and math.abs(Lighting.Brightness - L.sun) < 0.02, "losing admin closes it and the lobby look returns")
check(not WARNED, "no warnings")
print("LOOK FAILS " .. fails)
if fails > 0 then error("tests failed") end
