-- Snipe for Monsters :: LIGHT TUNER for admins (v18). Admin menu > SERVER > LIGHT TUNER.
-- Sliders for the look that is on screen (lobby, or any of the 18 zones with < >). Only this screen changes and nothing is
-- saved: PRINT writes the numbers to the console (F9) and into the box at the bottom, ready to copy into GradeData.luau
-- (lobby / zone row) and into Atmosphere.luau + pack.py (lobby + "world" values).
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local Grade = require(script.Parent:WaitForChild("Grade")) :: any
local Data = Grade.Data

local LookTune = {}

-- key, lowest, highest, digits
local NUMS = {
	{ "sun", 0, 5, 2 }, { "exposure", -1, 1, 2 }, { "sat", -0.5, 0.5, 2 }, { "contrast", -0.2, 0.5, 2 }, { "bright", -0.2, 0.2, 2 },
	{ "haze", 0, 5, 2 }, { "density", 0, 0.8, 2 }, { "offset", 0, 1, 2 }, { "glare", 0, 2, 2 }, { "start", 0, 800, 0 },
	{ "bloom", 0, 1, 2 }, { "bloomSize", 0, 56, 0 }, { "bloomThreshold", 0.8, 4, 2 }, { "rays", 0, 0.3, 2 },
}
local COLS = { "ambient", "outdoor", "shift", "tint", "atmColor", "atmDecay" }
-- values that are the same in every zone: label, object, property, lowest, highest, digits
local function clouds(): any
	local t = workspace:FindFirstChildOfClass("Terrain")
	return t and t:FindFirstChildOfClass("Clouds")
end
local function light(): any
	return Lighting
end
local WORLD = {
	{ "ClockTime", light, "ClockTime", 6, 18, 2 }, { "GeographicLatitude", light, "GeographicLatitude", -40, 90, 0 },
	{ "ShadowSoftness", light, "ShadowSoftness", 0, 1, 2 }, { "EnvironmentDiffuseScale", light, "EnvironmentDiffuseScale", 0, 1, 2 },
	{ "EnvironmentSpecularScale", light, "EnvironmentSpecularScale", 0, 1, 2 }, { "Clouds.Cover", clouds, "Cover", 0, 1, 2 },
	{ "Clouds.Density", clouds, "Density", 0, 1, 2 },
	{ "Sky.SunAngularSize", function() return Lighting:FindFirstChildOfClass("Sky") end, "SunAngularSize", 0, 60, 0 },
}

local gui: ScreenGui? = nil
local conns: { RBXScriptConnection } = {}
local zone = 0 -- 0 = lobby

local function row(): any
	return if zone == 0 then Data.Lobby else Data.Biomes[zone]
end

local function num(v: number, digits: number): string
	return string.format("%." .. digits .. "f", v)
end

-- the row on screen + the world values as Luau text
function LookTune.Text(): string
	local r = row()
	local out = { if zone == 0 then "-- Lobby" else string.format("-- zone %d %s", zone, r.name) }
	local line = {}
	for _, d in ipairs(NUMS) do
		table.insert(line, d[1] .. " = " .. num(r[d[1]], d[4]))
	end
	for _, k in ipairs(COLS) do
		if r[k] then
			table.insert(line, k .. ' = "' .. r[k] .. '"')
		end
	end
	table.insert(out, table.concat(line, ", "))
	table.insert(out, "-- world")
	line = {}
	for _, w in ipairs(WORLD) do
		local o = (w[2] :: any)()
		if o then
			table.insert(line, w[1] .. " = " .. num(o[w[3]], w[6] :: number))
		end
	end
	table.insert(out, table.concat(line, ", "))
	pcall(function()
		local s = Lighting:GetSunDirection()
		table.insert(out, string.format("-- sun direction %.2f, %.2f, %.2f", s.X, s.Y, s.Z))
	end)
	pcall(function() -- readable, but only Studio can change them
		table.insert(out, "-- " .. tostring((Lighting :: any).LightingStyle) .. ", PrioritizeLightingQuality " .. tostring((Lighting :: any).PrioritizeLightingQuality))
	end)
	return table.concat(out, "\n")
end

function LookTune.IsOn(): boolean
	return gui ~= nil
end

local function make(class: string, props: { [string]: any }, parent: Instance): any
	local o = Instance.new(class) :: any
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local DARK, MID, LIT = Color3.fromRGB(24, 26, 38), Color3.fromRGB(54, 58, 80), Color3.fromRGB(90, 170, 255)
local function text(parent: Instance, class: string, t: string, pos: UDim2, size: UDim2): any
	return make(class, { Text = t, Position = pos, Size = size, BackgroundColor3 = MID, BackgroundTransparency = if class == "TextButton" then 0 else 1,
		BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = if class == "TextButton" then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left }, parent)
end

local build: () -> ()

local function close()
	for _, c in ipairs(conns) do
		c:Disconnect()
	end
	table.clear(conns)
	if gui then
		gui:Destroy()
	end
	gui = nil
	Grade.Preview(nil)
end

function build()
	local player = Players.LocalPlayer
	local g = make("ScreenGui", { Name = "SFMLookTune", ResetOnSpawn = false, DisplayOrder = 210 }, player:WaitForChild("PlayerGui"))
	gui = g
	local f = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0, 300, 0.86, 0),
		BackgroundColor3 = DARK, BackgroundTransparency = 0.1, BorderSizePixel = 0, Active = true }, g)
	local function rebuild(z: number)
		zone = z % (#Data.Biomes + 1)
		Grade.Preview(if zone > 0 then zone else nil)
		for _, c in ipairs(conns) do
			c:Disconnect()
		end
		table.clear(conns)
		g:Destroy()
		build()
	end
	text(f, "TextButton", "<", UDim2.fromOffset(6, 6), UDim2.fromOffset(34, 34)).Activated:Connect(function() rebuild(zone - 1) end)
	text(f, "TextButton", ">", UDim2.fromOffset(44, 6), UDim2.fromOffset(34, 34)).Activated:Connect(function() rebuild(zone + 1) end)
	text(f, "TextLabel", if zone == 0 then "Lobby" else zone .. " " .. row().name, UDim2.fromOffset(86, 6), UDim2.new(1, -126, 0, 34))
	text(f, "TextButton", "X", UDim2.new(1, -40, 0, 6), UDim2.fromOffset(34, 34)).Activated:Connect(close)
	local box = make("TextBox", { Position = UDim2.new(0, 6, 1, -84), Size = UDim2.new(1, -96, 0, 78), BackgroundColor3 = MID, BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 10, TextColor3 = Color3.new(1, 1, 1), TextWrapped = true, TextEditable = false, ClearTextOnFocus = false,
		MultiLine = true, ClipsDescendants = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = "" }, f)
	text(f, "TextButton", "PRINT", UDim2.new(1, -84, 1, -84), UDim2.fromOffset(78, 78)).Activated:Connect(function()
		local s = LookTune.Text()
		box.Text = s
		print("[SFM LIGHT]\n" .. s)
	end)
	local list = make("ScrollingFrame", { Position = UDim2.fromOffset(6, 46), Size = UDim2.new(1, -12, 1, -136), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 8, CanvasSize = UDim2.new() }, f)

	local y = 0
	local drag: ((number) -> ())? = nil
	local function slider(label: string, lo: number, hi: number, digits: number, get: () -> number, put: (number) -> (), color: Color3?)
		local l = text(list, "TextLabel", "", UDim2.fromOffset(2, y), UDim2.new(1, -16, 0, 16))
		local bar = make("TextButton", { Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(2, y + 17), Size = UDim2.new(1, -16, 0, 14),
			BackgroundColor3 = MID, BorderSizePixel = 0 }, list)
		local fill = make("Frame", { BackgroundColor3 = color or LIT, BorderSizePixel = 0, Active = false }, bar)
		local function show()
			local v = get()
			l.Text = label .. "  " .. num(v, digits)
			fill.Size = UDim2.fromScale(math.clamp((v - lo) / (hi - lo), 0, 1), 1)
		end
		local function at(x: number)
			local v = lo + (hi - lo) * math.clamp((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
			local k = 10 ^ digits
			put(math.floor(v * k + 0.5) / k)
			show()
		end
		bar.InputBegan:Connect(function(i: InputObject)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				drag = at
				list.ScrollingEnabled = false
				at(i.Position.X)
			end
		end)
		show()
		y += 36
	end
	table.insert(conns, UserInputService.InputChanged:Connect(function(i: InputObject)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			drag(i.Position.X)
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag = nil
			list.ScrollingEnabled = true
		end
	end))
	table.insert(conns, player:GetAttributeChangedSignal("SFM_Admin"):Connect(function()
		if player:GetAttribute("SFM_Admin") ~= true then
			close()
		end
	end))

	local r = row()
	for _, d in ipairs(NUMS) do
		local k: any = d[1]
		slider(k, d[2] :: any, d[3] :: any, d[4] :: any, function() return r[k] end, function(v) r[k] = v end)
	end
	for _, k in ipairs(COLS) do
		for i, ch in ipairs({ "red", "green", "blue" }) do
			local function cur(): string
				if r[k] then
					return r[k]
				end
				local c = (if zone == 0 then Data.LobbyG() else Data.BiomeG(zone))[k] -- not set in this row: the computed one
				return string.format("%02X%02X%02X", c[1] * 255 + 0.5, c[2] * 255 + 0.5, c[3] * 255 + 0.5)
			end
			slider(k .. " " .. ch, 0, 255, 0, function()
				return tonumber(string.sub(cur(), i * 2 - 1, i * 2), 16) :: number
			end, function(v)
				local h = cur()
				r[k] = string.sub(h, 1, i * 2 - 2) .. string.format("%02X", v) .. string.sub(h, i * 2 + 1)
			end, Color3.new(if i == 1 then 0.9 else 0.25, if i == 2 then 0.8 else 0.25, if i == 3 then 1 else 0.25))
		end
	end
	for _, w in ipairs(WORLD) do
		local find, prop = w[2] :: any, w[3] :: any
		if find() then
			slider(w[1] :: any, w[4] :: any, w[5] :: any, w[6] :: any, function() return find()[prop] end, function(v)
				local o = find()
				if o then
					o[prop] = v
				end
			end)
		end
	end
	list.CanvasSize = UDim2.fromOffset(0, y)
end

function LookTune.Set(on: boolean)
	local lp = Players.LocalPlayer
	on = on and lp ~= nil and lp:GetAttribute("SFM_Admin") == true
	if on == LookTune.IsOn() then
		return
	end
	if on then
		zone = 0
		build()
	else
		close()
	end
end

return LookTune
