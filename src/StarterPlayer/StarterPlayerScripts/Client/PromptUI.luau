-- Snipe for Monsters :: custom ProximityPrompt UI (v9e).
-- User: "make the floating E to talk smaller and keep it 1 size". Every prompt in the game uses
-- Style = Custom (server Build.prompt / pen pets); this draws ONE small, fixed-pixel-size pill for it:
-- [E]  Action   (object text above in small print). Offset sizes => the same size at every distance.
-- v19: glossy candy button (Gloss), green = go / open / talk, red = sell.
-- Keyboard/gamepad input is still handled by Roblox's ProximityPromptService (the key triggers the prompt);
-- the pill is also clickable / tappable (mobile) through InputHoldBegin / InputHoldEnd.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")

local UI = script.Parent:WaitForChild("UI")
local Theme = require(UI:WaitForChild("Theme"))
local Gloss = require(UI:WaitForChild("Gloss"))

local PromptUI = {}

local player = Players.LocalPlayer
local MIN_W, MAX_W, H, TOUCH_H = 124, 210, 40, 46 -- pixels (fixed: the same size at every distance)
local PAD = 8 -- room round the button for its outline and the press / hover growth
local TOP = 20 -- line of small print above it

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
	return if k.Value == 0 then "?" else k.Name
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
	g.ClipsDescendants = false
	g.SizeOffset = Vector2.new(0, 0.5)
	g.MaxDistance = 200
	g.ResetOnSpawn = false
	g.Active = true

	local isTouch = inputType == Enum.ProximityPromptInputType.Touch
	local h = if isTouch then TOUCH_H else H
	local ink = Gloss.Colors.Window.Outline
	local obj = Theme.Text({ Name = "Object", Text = prompt.ObjectText, Size = UDim2.new(1, 0, 0, TOP - 1), Max = 14, Stroke = 2, StrokeColor = ink,
		Visible = prompt.ObjectText ~= "", ZIndex = 9, Parent = g })

	local sell = prompt.ActionText == "Sell"
	local b = Gloss.BubbleButton({ Name = "Pill", Parent = g, Color = if sell then "red" else "green", Size = UDim2.new(1, -PAD * 2, 0, h),
		Position = UDim2.fromOffset(PAD, TOP), Radius = 14, Shadow = false, Glint = false, Sound = false, ZIndex = 1 })
	local pill = b.Btn
	local scale = Theme.ScaleOf(b.Holder)

	local ks = h - 13
	local kw = if isTouch then 42 else ks
	local key = Gloss.Bubble({ Name = "Key", Parent = b.Content, Color = "white", Size = UDim2.fromOffset(kw, ks), AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 6, 0.5, 0), Radius = 9, Lip = 3, Shadow = false, Glint = false, Text = keyLabel(prompt, inputType),
		TextColor = Gloss.Palettes.white.ink, TextStroke = 0, Max = if isTouch then 15 else 19, ZIndex = 5 })
	key.Label.Size = UDim2.new(1, -4, 1, 0)

	local left = 6 + kw + 8
	local act = Theme.Text({ Name = "Action", Text = "", Size = UDim2.new(1, -left - 10, 1, -4), Position = UDim2.new(0, left, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		Max = 21, Stroke = 2.4, StrokeColor = b.Pal.ink, ZIndex = 5, Parent = b.Content })
	local function setAction()
		act.Text = prompt.ActionText
		local w = math.clamp(math.ceil(Theme.TextWidth(act.Text, 21)) + left + 22, MIN_W, MAX_W)
		g.Size = UDim2.fromOffset(w + PAD * 2, TOP + h + 4)
	end
	setAction()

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
		setAction()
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
