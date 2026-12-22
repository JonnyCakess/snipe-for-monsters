-- Snipe for Monsters :: natural bright daylight (like Snipe For Animals: clear blue sky, soft shadows, true
-- colours - no extra saturation / heavy bloom; v4 looked neon) + light haze + terrain clouds.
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
		Lighting.Ambient = Color3.fromRGB(110, 110, 115)
		Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 145)
		Lighting.ColorShift_Top = Color3.fromRGB(255, 248, 235)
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

	local atm = Instance.new("Atmosphere")
	atm.Density = 0.1 -- light haze; the 18-biome canyon (~2,000 studs) stays readable through the scope
	atm.Offset = 0.1
	atm.Color = Color3.fromRGB(199, 224, 250)
	atm.Decay = Color3.fromRGB(140, 180, 235)
	atm.Glare = 0
	atm.Haze = 0.6
	atm.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.2
	bloom.Size = 18
	bloom.Threshold = 1.8
	bloom.Parent = Lighting

	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.03
	rays.Spread = 0.6
	rays.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.05
	cc.Contrast = 0.05
	cc.Brightness = 0
	cc.TintColor = Color3.fromRGB(255, 255, 255)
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
