-- Snipe for Monsters :: natural bright daylight (like Snipe For Animals: clear blue sky, soft shadows, true
-- colours - no extra saturation / heavy bloom; v4 looked neon) + terrain clouds.
-- v13 (WP3 colour/lighting, research/LIVING_WORLD.md section c): these are the BASE (lobby) values. The client
-- module Client/Grade.luau drives the named effects below every frame (lobby grade on the plots, per-biome grade +
-- denser fog while sniping, beat pulses at shot / catch / hatch / reveal) - keep the names.
-- * warm key / cool shadow (Pixar split): ColorShift_Top FFF1DC (warm sun on lit tops), OutdoorAmbient 8C96A8 and
--   Ambient 6C7080 (slightly blue shadow sides).
-- * atmospheric perspective: Atmosphere StartDistance 120 (plots + first biome crisp), Density 0.24, Offset 0.25:
--   the 17 far biomes of the lane melt toward the sky colour -> depth (was Density 0.1, Offset 0.1: flat).
local Lighting = game:GetService("Lighting")

local Atmosphere = {}

function Atmosphere.Apply()
	pcall(function()
		(Lighting :: any).Technology = Enum.Technology.ShadowMap
	end)
	pcall(function()
		Lighting.ClockTime = 14
		Lighting.GeographicLatitude = 30
		Lighting.Brightness = 2.4
		Lighting.ExposureCompensation = 0
		Lighting.Ambient = Color3.fromHex("6C7080")
		Lighting.OutdoorAmbient = Color3.fromHex("8C96A8")
		Lighting.ColorShift_Top = Color3.fromHex("FFF1DC")
		Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
		Lighting.EnvironmentDiffuseScale = 0.5
		Lighting.EnvironmentSpecularScale = 0.2
		Lighting.GlobalShadows = true
		Lighting.ShadowSoftness = 0.4
		Lighting.FogEnd = 100000
		Lighting.FogStart = 0
	end)

	for _, c in ipairs(Lighting:GetChildren()) do
		if c:IsA("Atmosphere") or c:IsA("PostEffect") then
			c:Destroy()
		end
	end

	-- values = Client/GradeData.luau GradeData.Lobby (the client takes over from here)
	local atm = Instance.new("Atmosphere")
	atm.Name = "SFM_Atmosphere"
	atm.Density = 0.24
	atm.Offset = 0.25
	atm.Color = Color3.fromHex("C9DFF5")
	atm.Decay = Color3.fromHex("9CB8E0")
	atm.Glare = 0.12
	atm.Haze = 0.9
	pcall(function()
		(atm :: any).StartDistance = 120 -- fog builds only beyond 120 studs (newer engine property)
	end)
	atm.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "SFM_Bloom"
	bloom.Intensity = 0.15 -- only Neon / emissive parts above the threshold bloom
	bloom.Size = 18
	bloom.Threshold = 1.8
	bloom.Parent = Lighting

	local rays = Instance.new("SunRaysEffect")
	rays.Name = "SFM_SunRays"
	rays.Intensity = 0.03
	rays.Spread = 0.6
	rays.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "SFM_CC"
	cc.Saturation = 0 -- calm lobby: no extra saturation (intensity is spent at the shot / catch / hatch peaks)
	cc.Contrast = 0.06
	cc.Brightness = 0
	cc.TintColor = Color3.fromHex("FFFBF4")
	cc.Parent = Lighting

	pcall(function()
		local terrain = workspace.Terrain
		local old = terrain:FindFirstChildOfClass("Clouds")
		if old then
			old:Destroy()
		end
		local clouds = Instance.new("Clouds")
		clouds.Cover = 0.5
		clouds.Density = 0.55
		clouds.Color = Color3.fromRGB(255, 255, 255)
		clouds.Parent = terrain
	end)
end

return Atmosphere
