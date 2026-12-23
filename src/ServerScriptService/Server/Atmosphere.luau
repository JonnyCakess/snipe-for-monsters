-- Snipe for Monsters :: base light, sky and post effects (lobby values).
-- v18 "deep blue sky, warm sun, cool shade" (research/ART_DIRECTION.md, research/look/light_notes.md):
-- * Client/Grade.luau takes over on every client (lobby look, 18 zone moods while scoped, beats): KEEP THE NAMES, and
--   keep the numbers equal to GradeData.Lobby and to LIGHTING in pack.py (tests/look/run.sh compares all three).
-- * Lighting.LightingStyle / PrioritizeLightingQuality (and the old Technology) can NOT be written by game scripts.
--   They live in the place file: pack.py + default.project.json.
-- * ColorShift_Top is a shift on top of the sunlight (engine default is black = none). Before v18 it was almost white
--   with Brightness 2.4: grass 62b53e came out near (124, 241, 88) in the user's screenshots = the neon green.
-- * FogStart / FogEnd do nothing while an Atmosphere exists, so they are not set.
local Lighting = game:GetService("Lighting")

local Atmosphere = {}

local hex = Color3.fromHex

-- sun: x = sin(15 t) cos(L - 23.5), y = -cos(15 t) cos(L - 23.5), z = sin(L - 23.5), t = ClockTime, L = latitude.
-- 14.6 h / 48 degrees = (-0.57, 0.71, 0.41): 45 degrees high, from the left and a little behind a player who looks down
-- the lane, so monsters are lit from the front side and shadows fall to the right across lane and plots.
Atmosphere.Light = {
	ClockTime = 14.6,
	GeographicLatitude = 48,
	Brightness = 2.3,
	ExposureCompensation = 0,
	Ambient = hex("68728E"),
	OutdoorAmbient = hex("8A96B4"),
	ColorShift_Top = hex("5A3C14"),
	ColorShift_Bottom = hex("000000"),
	EnvironmentDiffuseScale = 0.4,
	EnvironmentSpecularScale = 0.35,
	GlobalShadows = true,
	ShadowSoftness = 0.15,
}

-- the engine's own sky pictures (they ship with Roblox, nothing is uploaded) = the look without a Sky object, but with
-- a sun size we choose
local SKY = "rbxasset://textures/sky/sky512_"

local function make(class: string, name: string, props: { [string]: any }, parent: Instance)
	local o = Instance.new(class)
	o.Name = name
	for k, v in pairs(props) do
		local ok, err = pcall(function()
			(o :: any)[k] = v
		end)
		if not ok then
			warn("[SFM] " .. class .. "." .. k .. ": " .. tostring(err))
		end
	end
	o.Parent = parent
end

function Atmosphere.Apply()
	for k, v in pairs(Atmosphere.Light) do
		local ok, err = pcall(function()
			(Lighting :: any)[k] = v
		end)
		if not ok then
			warn("[SFM] Lighting." .. k .. ": " .. tostring(err))
		end
	end

	for _, c in ipairs(Lighting:GetChildren()) do
		if c:IsA("Atmosphere") or c:IsA("PostEffect") or c:IsA("Sky") then
			c:Destroy()
		end
	end

	make("Sky", "SFM_Sky", {
		SkyboxBk = SKY .. "bk.tex", SkyboxDn = SKY .. "dn.tex", SkyboxFt = SKY .. "ft.tex",
		SkyboxLf = SKY .. "lf.tex", SkyboxRt = SKY .. "rt.tex", SkyboxUp = SKY .. "up.tex",
		SunAngularSize = 14,
	}, Lighting)
	make("Atmosphere", "SFM_Atmosphere", {
		Color = hex("9CCBFF"),
		Decay = hex("4F8FE6"),
		Density = 0.22,
		Offset = 0.15,
		Haze = 0.35,
		Glare = 0.1,
		StartDistance = 220,
	}, Lighting)
	make("BloomEffect", "SFM_Bloom", { Intensity = 0.12, Size = 16, Threshold = 2 }, Lighting)
	make("SunRaysEffect", "SFM_SunRays", { Intensity = 0.02, Spread = 0.6 }, Lighting)
	make("ColorCorrectionEffect", "SFM_CC", {
		Saturation = 0.06,
		Contrast = 0.08,
		Brightness = 0,
		TintColor = hex("FFFDF8"),
	}, Lighting)

	pcall(function()
		local terrain = workspace.Terrain
		local old = terrain:FindFirstChildOfClass("Clouds")
		if old then
			old:Destroy()
		end
		make("Clouds", "SFM_Clouds", { Cover = 0.45, Density = 0.7, Color = hex("FFFFFF") }, terrain)
	end)
end

return Atmosphere
