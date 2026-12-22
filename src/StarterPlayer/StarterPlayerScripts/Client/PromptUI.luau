-- Snipe for Monsters :: custom ProximityPrompt UI (v9e).
-- User: "make the floating E to talk smaller and keep it 1 size". Every prompt in the game uses
-- Style = Custom (server Build.prompt / pen pets); this draws ONE small, fixed-pixel-size pill for it:
-- [E]  Action   (object text above in small print). Offset sizes => the same size at every distance.
-- Keyboard/gamepad input is still handled by Roblox's ProximityPromptService (the key triggers the prompt);
-- the pill is also clickable / tappable (mobile) through InputHoldBegin / InputHoldEnd.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")

local PromptUI = {}

local player = Players.LocalPlayer
local FONT = Enum.Font.FredokaOne
local W, H = 128, 34 -- pixels (fixed)

local shown: { [ProximityPrompt]: BillboardGui } = {}
local conns: { [ProximityPrompt]: { RBXScriptConnection } } = {} -- prompt signal connections, dropped on hide

local function keyLabel(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): string
	if inputType == Enum.ProximityPromptInputType.Gamepad then
		local k = prompt.GamepadKeyCode.Name
		return (k:gsub("^Button", ""))
	elseif inputType == Enum.ProximityPromptInputType.Touch then
		return "TAP"
	end
	local k = prompt.KeyboardKeyCode
	return if k == Enum.KeyCode.Unknown then "?" else k.Name
end

local function corner(p: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end

local function build(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): BillboardGui?
	local adornee = prompt.Parent
	if not adornee or not (adornee:IsA("BasePart") or adornee:IsA("Attachment") or adornee:IsA("Model")) then
		return nil
	end
	local g = Instance.new("BillboardGui")
	g.Name = "Prompt"
	g.Adornee = adornee
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.Size = UDim2.fromOffset(W, H + 14) -- offset only: constant on-screen size
	g.SizeOffset = Vector2.new(0, 0.5)
	g.MaxDistance = 200
	g.ResetOnSpawn = false
	g.Active = true

	local obj = Instance.new("TextLabel")
	obj.Name = "Object"
	obj.BackgroundTransparency = 1
	obj.Size = UDim2.new(1, 0, 0, 13)
	obj.Font = FONT
	obj.TextSize = 12
	obj.TextColor3 = Color3.fromRGB(235, 235, 245)
	obj.TextStrokeTransparency = 0.4
	obj.Text = prompt.ObjectText
	obj.Visible = prompt.ObjectText ~= ""
	obj.TextTruncate = Enum.TextTruncate.AtEnd
	obj.Parent = g

	local pill = Instance.new("TextButton")
	pill.Name = "Pill"
	pill.AutoButtonColor = false
	pill.Text = ""
	pill.Size = UDim2.new(1, 0, 0, H)
	pill.Position = UDim2.fromOffset(0, 14)
	pill.BackgroundColor3 = Color3.fromRGB(24, 24, 34)
	pill.BackgroundTransparency = 0.18
	pill.Parent = g
	corner(pill, 10)
	local st = Instance.new("UIStroke")
	st.Thickness = 2
	st.Color = Color3.fromRGB(255, 255, 255)
	st.Transparency = 0.55
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = pill
	local scale = Instance.new("UIScale")
	scale.Parent = pill

	local key = Instance.new("TextLabel")
	key.Name = "Key"
	key.Size = UDim2.fromOffset(if inputType == Enum.ProximityPromptInputType.Touch then 34 else 24, 24)
	key.Position = UDim2.fromOffset(5, 5)
	key.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	key.Font = FONT
	key.TextSize = if inputType == Enum.ProximityPromptInputType.Touch then 11 else 15
	key.TextColor3 = Color3.fromRGB(30, 30, 40)
	key.Text = keyLabel(prompt, inputType)
	key.Parent = pill
	corner(key, 6)

	local act = Instance.new("TextLabel")
	act.Name = "Action"
	act.BackgroundTransparency = 1
	act.Position = UDim2.fromOffset(key.Size.X.Offset + 11, 0)
	act.Size = UDim2.new(1, -(key.Size.X.Offset + 15), 1, 0)
	act.Font = FONT
	act.TextSize = 16
	act.TextXAlignment = Enum.TextXAlignment.Left
	act.TextColor3 = Color3.fromRGB(255, 255, 255)
	act.TextStrokeTransparency = 0.5
	act.TextTruncate = Enum.TextTruncate.AtEnd
	act.Text = prompt.ActionText
	act.Parent = pill

	-- click / tap the pill = press the prompt
	pill.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			pcall(function()
				prompt:InputHoldBegin()
			end)
		end
	end)
	pill.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			pcall(function()
				prompt:InputHoldEnd()
			end)
		end
	end)

	local cs = {}
	conns[prompt] = cs
	local function press(down: boolean)
		TweenService:Create(scale, TweenInfo.new(0.08), { Scale = if down then 0.92 else 1 }):Play()
	end
	table.insert(cs, prompt.PromptButtonHoldBegan:Connect(function()
		press(true)
	end))
	table.insert(cs, prompt.PromptButtonHoldEnded:Connect(function()
		press(false)
	end))
	table.insert(cs, prompt.Triggered:Connect(function()
		press(true)
		task.delay(0.1, press, false)
	end))
	table.insert(cs, prompt:GetPropertyChangedSignal("ActionText"):Connect(function()
		act.Text = prompt.ActionText
	end))
	table.insert(cs, prompt:GetPropertyChangedSignal("ObjectText"):Connect(function()
		obj.Text = prompt.ObjectText
		obj.Visible = prompt.ObjectText ~= ""
	end))

	g.Parent = player:WaitForChild("PlayerGui")
	return g
end

function PromptUI.Init()
	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt, inputType)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
			return
		end
		local old = shown[prompt]
		if old then
			old:Destroy()
		end
		local oc = conns[prompt]
		if oc then
			for _, c in ipairs(oc) do
				c:Disconnect()
			end
			conns[prompt] = nil
		end
		local ok, g = pcall(build, prompt, inputType)
		if ok and g then
			shown[prompt] = g
		elseif not ok then
			warn("[PromptUI]", g)
		end
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		local g = shown[prompt]
		if g then
			shown[prompt] = nil
			g:Destroy()
		end
		local cs = conns[prompt]
		if cs then
			conns[prompt] = nil
			for _, c in ipairs(cs) do
				c:Disconnect()
			end
		end
	end)
end

return PromptUI
