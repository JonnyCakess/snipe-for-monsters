-- Snipe for Monsters :: shows player TAGS (v11): a glossy pill above every player's head (their shown tag) and a
-- coloured "[DEV]" before their name in chat (TextChatService). Client-side drawing only: which tag a player shows
-- comes from the server-set attribute SFM_TagShown (see TagService.luau); every client draws every player's tag,
-- so everybody sees them. The pill hides while its head is hidden (own body while sniping / first person).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local UI = script.Parent:WaitForChild("UI")
local TagArt = require(UI:WaitForChild("TagArt"))
local Gloss = require(UI:WaitForChild("Gloss"))
local Theme = require(UI:WaitForChild("Theme"))

local TagDisplay = {}

local PILL_H = 24           -- pixels (constant size on screen, like the Roblox name above it)
local GAP_BELOW = 12        -- pixels between the pill and the anchor point (keeps it clear of the name)
local HEAD_OFFSET = 2.35    -- studs above the head centre (just above the default name)
local MAX_DISTANCE = 90     -- studs

local localPlayer = Players.LocalPlayer
local boards: { [Player]: { gui: BillboardGui, head: BasePart?, tag: string? } } = {}
local conns: { [Player]: { RBXScriptConnection } } = {}

-- billboards go straight into PlayerGui (like HunterMark's mark), ResetOnSpawn = false keeps them across respawns
local function getHolder(): Instance?
	return localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
end

local function clear(p: Player)
	local b = boards[p]
	if b then
		b.gui:Destroy()
		boards[p] = nil
	end
end

local function build(p: Player)
	local id = TagArt.ShownOf(p)
	local char = p.Character
	local head = char and char:FindFirstChild("Head")
	if not id or not head or not head:IsA("BasePart") then
		clear(p)
		return
	end
	local b = boards[p]
	if b and b.tag == id and b.head == head and b.gui.Parent then
		return
	end
	clear(p)
	local parent = getHolder()
	if not parent then return end
	local def = TagArt.Def(id)
	local text = TagArt.Label(def)
	local w = math.ceil(Theme.TextWidth(text, 16) + PILL_H)
	local g = Instance.new("BillboardGui")
	g.Name = "Tag_" .. p.UserId
	g.Adornee = head
	g.Size = UDim2.fromOffset(w + 8, PILL_H + 6 + GAP_BELOW)
	g.SizeOffset = Vector2.new(0, 0.5) -- bottom edge on the anchor point: grows upwards
	g.StudsOffsetWorldSpace = Vector3.new(0, HEAD_OFFSET, 0)
	g.MaxDistance = MAX_DISTANCE
	g.AlwaysOnTop = false
	g.LightInfluence = 0
	g.ResetOnSpawn = false
	g.ClipsDescendants = false
	-- v19: Gloss pill in the tag's own colours, outline and text stroke in a dark version of them
	local c = def.colors
	Gloss.Pill({ Name = "TagPill_" .. id, Parent = g, Text = text, Max = 16, Color = c[1]:Lerp(c[2], 0.5), Size = UDim2.fromOffset(w, PILL_H), Position = UDim2.fromOffset(4, 3) })
	g.Parent = parent
	boards[p] = { gui = g, head = head, tag = id }
end

local function watch(p: Player)
	if conns[p] then return end
	local list = {}
	conns[p] = list
	local function rebuild()
		local ok, err = pcall(build, p)
		if not ok then warn("[SFM TAGS] " .. tostring(err)) end
	end
	table.insert(list, p:GetAttributeChangedSignal("SFM_TagShown"):Connect(rebuild))
	table.insert(list, p.CharacterAdded:Connect(function(char)
		char:WaitForChild("Head", 10)
		rebuild()
	end))
	table.insert(list, p.CharacterRemoving:Connect(function()
		clear(p)
	end))
	rebuild()
end

local function unwatch(p: Player)
	clear(p)
	for _, c in ipairs(conns[p] or {}) do c:Disconnect() end
	conns[p] = nil
end

-- chat: "[DEV] Name: hi" (the tag in its colour; escaped, built from Config only)
local function hookChat()
	local ok, isNew = pcall(function()
		return TextChatService.ChatVersion == Enum.ChatVersion.TextChatService
	end)
	if not ok or not isNew then return end
	TextChatService.OnIncomingMessage = function(message: TextChatMessage)
		local props = Instance.new("TextChatMessageProperties")
		local okP, prefix = pcall(function()
			local src = message.TextSource
			if not src then return nil end
			local p = Players:GetPlayerByUserId(src.UserId)
			local id = TagArt.ShownOf(p)
			local pre = id and TagArt.ChatPrefix(id)
			if not pre then return nil end
			return pre .. " " .. message.PrefixText
		end)
		if okP and type(prefix) == "string" then
			props.PrefixText = prefix
		end
		return props
	end
end

function TagDisplay.Init()
	hookChat()
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(watch, p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(unwatch)
	-- hide a pill while its head is hidden (own body while sniping, first person) or gone
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then return end
		acc = 0
		for p, b in pairs(boards) do
			local head = b.head
			if not head or not head.Parent then
				clear(p)
			else
				local hidden = head.LocalTransparencyModifier > 0.5 or head.Transparency >= 0.99
				b.gui.Enabled = not hidden
			end
		end
	end)
end

-- renderer / tests: the art used above the head
TagDisplay.PILL_H = PILL_H

return TagDisplay
