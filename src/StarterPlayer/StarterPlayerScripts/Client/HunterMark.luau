-- Snipe for Monsters :: red "!" over the Monster Hunter's head while this player has a quest reward to collect.
-- Client-side only (each player sees their own state). Claimable = reward milestone n (1..3) reached
-- (quests done >= n) and not claimed yet - the same rule as the Quests panel (UI/PanelQuests.luau).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Store = require(script.Parent:WaitForChild("Store"))
local Gloss = require(script.Parent:WaitForChild("UI"):WaitForChild("Gloss"))

local HunterMark = {}

local player = Players.LocalPlayer
local gui: BillboardGui? = nil
local label: GuiObject? = nil
local showing = false

local function questsDone(snap: any): number
	local n = tonumber(snap.questsDone)
	if n then
		return n
	end
	n = 0
	if type(snap.quests) == "table" then
		for _, q in pairs(snap.quests) do
			if type(q) == "table" and (q.done == true or (tonumber(q.progress) or 0) >= (tonumber(q.goal) or math.huge)) then
				n += 1
			end
		end
	end
	return n
end

local function claimed(snap: any, n: number): boolean
	local r = snap.questRewards
	return type(r) == "table" and (r[n] == true or r[tostring(n)] == true)
end

local function hasReward(snap: any): boolean
	if type(snap) ~= "table" then
		return false
	end
	local done = questsDone(snap)
	for n = 1, 3 do
		if done >= n and not claimed(snap, n) then
			return true
		end
	end
	return false
end

-- the shared NPC model is named "BountyHunter" (display name "Monster Hunter")
local function findHead(): BasePart?
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d.Name == "BountyHunter" then
			local head = d:FindFirstChild("Head", true)
			if head and head:IsA("BasePart") then
				return head
			end
		end
	end
	return nil
end

local function ensureGui(): boolean
	if gui and gui.Parent and gui.Adornee and gui.Adornee.Parent then
		return true
	end
	local head = findHead()
	if not head then
		return false
	end
	if gui then
		gui:Destroy()
	end
	local g = Instance.new("BillboardGui")
	g.Name = "HunterRewardMark"
	g.Adornee = head
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.Size = UDim2.fromScale(3.6, 3.6) -- studs (scales with distance like a world object)
	g.StudsOffsetWorldSpace = Vector3.new(0, 7.6, 0) -- above the name tag
	g.MaxDistance = 400
	g.ResetOnSpawn = false
	-- glossy red badge with a white "!". Everything in Scale (no pixel strokes), so it keeps its look at every distance.
	local t = Instance.new("Frame")
	t.Name = "Mark"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	local red = Gloss.Palettes.red
	local function disc(name: string, z: number, w: number, h: number, y: number, color: Color3): Frame
		local f = Instance.new("Frame")
		f.Name = name
		f.BorderSizePixel = 0
		f.BackgroundColor3 = color
		f.AnchorPoint = Vector2.new(0.5, 0)
		f.Position = UDim2.fromScale(0.5, y)
		f.Size = UDim2.fromScale(w, h)
		f.ZIndex = z
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
		f.Parent = t
		return f
	end
	local WHITE = Color3.new(1, 1, 1)
	disc("Outline", 1, 1, 1, 0, red.ink)
	disc("Rim", 2, 0.9, 0.9, 0.05, red.lip)
	disc("Light", 3, 0.9, 0.82, 0.05, red.hi)
	local face = disc("Face", 4, 0.84, 0.76, 0.08, WHITE)
	local fg = Instance.new("UIGradient")
	fg.Rotation = 90
	fg.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, red.hi), ColorSequenceKeypoint.new(0.42, red.mid), ColorSequenceKeypoint.new(0.86, red.low), ColorSequenceKeypoint.new(1, red.bounce) })
	fg.Parent = face
	local shine = disc("Shine", 5, 0.6, 0.3, 0.1, WHITE)
	local sg = Instance.new("UIGradient")
	sg.Rotation = 90
	sg.Transparency = NumberSequence.new(0.35, 1)
	sg.Parent = shine
	for i, d in ipairs({ { "BarInk", red.ink, 0.3, 0.52, 0.27, 0.2 }, { "Bar", WHITE, 0.19, 0.4, 0.17, 0.225 } }) do
		disc(d[1] :: string, 5 + i, d[3] :: number, d[4] :: number, 0.13 + (i - 1) * 0.05, d[2] :: Color3)
		disc((d[1] :: string) .. "Dot", 5 + i, d[5] :: number, d[5] :: number, 0.6 + (i - 1) * 0.05, d[2] :: Color3)
	end
	t.Parent = g
	g.Enabled = showing
	g.Parent = player:WaitForChild("PlayerGui")
	gui, label = g, t
	return true
end

local function refresh(snap: any)
	showing = hasReward(snap)
	if ensureGui() and gui then
		gui.Enabled = showing
	end
end

function HunterMark.Init()
	Store.Changed:Connect(refresh)
	local ok, snap = pcall(Store.Get)
	if ok then
		refresh(snap)
	end
	-- the NPC may replicate after us / be rebuilt: retry the lookup, and bob the mark
	local t0 = os.clock()
	local lastLook = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if (not gui or not gui.Parent) and now - lastLook > 1 then
			lastLook = now
			if ensureGui() and gui then
				gui.Enabled = showing
			end
		end
		if showing and gui and label then
			local k = now - t0
			gui.StudsOffsetWorldSpace = Vector3.new(0, 7.6 + math.sin(k * 3.2) * 0.45, 0)
			label.Rotation = math.sin(k * 6.4) * 6
		end
	end)
end

return HunterMark
