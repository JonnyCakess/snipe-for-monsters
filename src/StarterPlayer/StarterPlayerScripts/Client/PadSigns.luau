-- Snipe for Monsters :: gamepad support for the upgrade signs (dummy, pen). The signs are clicked or tapped
-- (ModeController); a gamepad has no pointer, so a player on a console could not buy the first dummy. With a gamepad
-- in use the nearest sign in reach shows a small "X  Buy" pill and ButtonX buys. Mouse and touch see nothing.
-- Also in the lobby: ButtonY opens / closes the Pets window with EQUIP BEST selected (A presses it), ButtonB closes any window.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))

local PadSigns = {}
local REACH = 16 -- studs
local ACTIONS = { BuyDummySign = true, BuyCapSign = true }

local player = Players.LocalPlayer
local pill: BillboardGui? = nil
local near: ClickDetector? = nil
local prompts = 0 -- ProximityPrompts on screen use ButtonX too: they win
local UI: any = nil

local function usingPad(): boolean
	return string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
end

-- the plot's signs, looked up again every 5 s (a plot has thousands of parts)
local cache: { model: Instance?, at: number, list: { ClickDetector } } = { model = nil, at = -100, list = {} }
local function signsOf(plotModel: Instance): { ClickDetector }
	if cache.model ~= plotModel or os.clock() - cache.at > 5 then
		cache.model, cache.at, cache.list = plotModel, os.clock(), {}
		for _, d in ipairs(plotModel:GetDescendants()) do
			if d:IsA("ClickDetector") and ACTIONS[d:GetAttribute("Action")] then table.insert(cache.list, d) end
		end
	end
	return cache.list
end

function PadSigns.Nearest(pos: Vector3, plotModel: Instance, plot: number): ClickDetector?
	local best, bestD = nil, REACH
	for _, cd in ipairs(signsOf(plotModel)) do
		if cd:GetAttribute("PlotIndex") == plot and cd.MaxActivationDistance > 0 then
			local part = cd.Parent
			if part and part:IsA("BasePart") then
				local d = (part.Position - pos).Magnitude
				if d < bestD then best, bestD = cd, d end
			end
		end
	end
	return best
end

local function show(cd: ClickDetector?)
	near = cd
	if not cd then
		if pill then pill.Enabled = false end
		return
	end
	if not pill then
		local g = Instance.new("BillboardGui")
		g.Name = "PadSignHint"
		g.Size = UDim2.fromOffset(128, 50)
		g.StudsOffsetWorldSpace = Vector3.new(0, 4.5, 0)
		g.AlwaysOnTop = true
		g.LightInfluence = 0
		g.ResetOnSpawn = false
		g.ClipsDescendants = false
		pcall(function() -- same look as the prompts (PromptUI): blue X key on a green button
			local Gloss = require(script.Parent:WaitForChild("UI", 5):WaitForChild("Gloss")) :: any
			local b = Gloss.Bubble({ Name = "Pill", Parent = g, Color = "green", Size = UDim2.new(1, -16, 0, 40), Position = UDim2.fromOffset(8, 4), Radius = 14,
				Shadow = false, Glint = false, Text = "Buy", Max = 21 })
			b.Label.Position, b.Label.Size = UDim2.new(0.5, 17, 0.5, 0), UDim2.new(1, -50, 1, -4)
			Gloss.Bubble({ Name = "Key", Parent = b.Content, Color = "blue", Text = "X", Size = UDim2.fromOffset(28, 28), Radius = UDim.new(0.5, 0), Lip = 3, Shadow = false,
				Glint = false, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), ZIndex = 5 })
		end)
		g.Parent = player:WaitForChild("PlayerGui")
		pill = g
	end
	(pill :: BillboardGui).Adornee = cd.Parent :: BasePart
	;(pill :: BillboardGui).Enabled = true
end

local function blocked(): boolean
	return prompts > 0 or not UI or UI.GetMode() ~= "base" or UI.IsBusy()
end

local function update()
	if not usingPad() or blocked() then
		show(nil)
		return
	end
	local plot = player:GetAttribute("PlotIndex")
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local plots = workspace:FindFirstChild("Plots")
	local model = plots and type(plot) == "number" and plots:FindFirstChild("Plot" .. plot)
	show(if hrp and model then PadSigns.Nearest((hrp :: BasePart).Position, model, plot :: number) else nil)
end

function PadSigns.Init()
	local ok, mod = pcall(function()
		return require(script.Parent:WaitForChild("UI", 15))
	end)
	if ok then UI = mod end
	ProximityPromptService.PromptShown:Connect(function() prompts += 1 end)
	ProximityPromptService.PromptHidden:Connect(function() prompts = math.max(0, prompts - 1) end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then return end
		acc = 0
		update()
	end)
	UserInputService.InputBegan:Connect(function(input)
		local key = input.KeyCode
		if key ~= Enum.KeyCode.ButtonB and key ~= Enum.KeyCode.ButtonY then return end
		if not UI or UI.GetMode() ~= "base" or UserInputService:GetFocusedTextBox() then return end
		if key == Enum.KeyCode.ButtonB then
			GuiService.SelectedObject = nil
			UI.ClosePanel()
		elseif not UI.IsBusy() then
			GuiService.SelectedObject = nil
			UI.OpenPanel("Animals") -- (toggles)
			local gui = player:FindFirstChild("PlayerGui")
			local win = UI.IsPanelOpen() and gui and gui:FindFirstChild("SnipeUI")
			local best = win and win:FindFirstChild("EquipBest", true)
			local btn = best and (if best:IsA("GuiButton") then best else best:FindFirstChildWhichIsA("GuiButton", true))
			if btn then GuiService.SelectedObject = btn end
		end
	end)
	UserInputService.InputBegan:Connect(function(input, gpe)
		if gpe or input.KeyCode ~= Enum.KeyCode.ButtonX or not near or blocked() then return end
		local action = near:GetAttribute("Action")
		if UI and UI.Action then
			UI.Action(action)
		else
			task.spawn(function() Net.Get("Action"):InvokeServer(action) end)
		end
	end)
end

return PadSigns
