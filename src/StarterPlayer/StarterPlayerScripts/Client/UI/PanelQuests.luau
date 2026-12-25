-- Snipe for Monsters :: "Quests" (Bounty Hunter daily quests), "Lucky" (Lucky Snipe details) and "Help" panels
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local TagArt = require(script.Parent:WaitForChild("TagArt"))
local Art = require(script.Parent:WaitForChild("ShopArt"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Config = Kit.Config
local New = Theme.New

local M = {}
local Z = 4
local MID = Vector2.new(0.5, 0.5)
local INK = Gloss.Colors.Window.Outline

-- 44 real pixels in design units (the whole UI is scaled down on a phone; same rule as UI/init.luau)
local function touchMin(): number
	local s = 1
	pcall(function()
		local v = workspace.CurrentCamera.ViewportSize
		s = math.clamp(if v.Y > v.X then math.min(v.X / 620, v.Y / 1000) else math.min(v.X / 1000, v.Y / 560), 0.6, 1.25)
	end)
	return 44 / s
end

-- Gloss button whose invisible hit area is never smaller than a finger. H = drawn height
local function bubble(o: { [string]: any }, w: number): any
	local b = Gloss.BubbleButton(o)
	Gloss.Touch(b.Btn, w, o.Size.Y.Offset)
	return b
end

local function check(parent: Instance, size: number, pos: UDim2, z: number, ink: Color3): Frame
	local a = New("Frame", { Name = "Check", BackgroundTransparency = 1, AnchorPoint = MID, Position = pos, Size = UDim2.fromOffset(size, size), ZIndex = z, Parent = parent })
	for pass = 1, 2 do
		local grow = if pass == 1 then 0.14 else 0
		for _, b in ipairs({ { 0.34, 0.62, 0.18, 0.42, -42 }, { 0.6, 0.48, 0.18, 0.74, 38 } }) do
			local f = New("Frame", { Name = "Bar", BackgroundColor3 = if pass == 1 then ink else Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = MID,
				Position = UDim2.fromScale(b[1], b[2]), Size = UDim2.fromScale(b[3] + grow, b[4] + grow), Rotation = b[5], ZIndex = z + pass - 1, Parent = a })
			Theme.Corner(f, UDim.new(0.5, 0))
		end
	end
	return a
end

-- how full every quest bar was when the player last looked: next time it fills up from there
local seen: { [string]: number } = {}

----------------------------------------------------------------------------
-- Quests
----------------------------------------------------------------------------
local function quests(snap: any): { any }
	local out = {}
	if type(snap.quests) == "table" then
		for _, q in ipairs(snap.quests) do
			if type(q) == "table" then table.insert(out, q) end
		end
	end
	return out
end

local function questText(q: any): string
	local t = tostring(q.text or "Quest")
	if string.find(t, "%%") then
		local ok, s = pcall(string.format, t, tonumber(q.goal) or 0)
		if ok then t = s end
	end
	return t
end

local function claimed(snap: any, n: number): boolean
	local r = snap.questRewards
	return type(r) == "table" and (r[n] == true or r[tostring(n)] == true)
end

local function nextReset(snap: any, now: number): number
	local rs = tonumber(snap.questsReset)
	if rs and rs > now then return rs end
	if rs and rs > 0 then
		local nxt = rs + 86400
		if nxt > now then return nxt end
	end
	return (math.floor(now / 86400) + 1) * 86400
end

local REWARDS = {
	{ kind = "cash", text = "Cash", sub = "10 min income", color = "green" },
	{ kind = "boost", text = "2x Cash + Range", sub = "10 min", color = "purple" },
	{ kind = "egg", text = "Mystery Egg", sub = "1 monster", color = "gold" },
}

local function rewardInfo(n: number): any
	local base = REWARDS[n] or REWARDS[1]
	local cfg = Config.Quests and Config.Quests.rewards and Config.Quests.rewards[n]
	if type(cfg) == "table" then
		for _, r in ipairs(REWARDS) do
			if r.kind == cfg.kind then
				local mins = math.floor((tonumber(cfg.seconds) or 600) / 60)
				return { kind = r.kind, text = r.text, color = r.color, sub = (r.sub:gsub("10 min", mins .. " min")) }
			end
		end
	end
	return base
end

local function rewardPicture(parent: Instance, kind: string, size: number, pos: UDim2, z: number)
	if kind == "boost" then
		local a = Art.Canvas(parent, size, pos, MID, z, "Boost")
		Art.Target(a, 42, 44, 74, z, size)
		Art.X2(a, 66, 74, 66, z + 10, size)
	elseif kind == "egg" then
		Art.Egg(parent, size, pos, MID, z, "Scaled")
	else
		Art.ProductIcon(parent, "Money", 2, size, pos, z)
	end
end

-- what the quest asks for: colour of its tile and a picture (real monsters where it is about monsters)
local function questLook(q: any): (string, string)
	local kind = tostring(q.kind or q.id or "")
	if kind == "train" or kind == "earn" or kind == "mutation" or kind == "size" then
		return kind, ({ train = "red", earn = "green", mutation = "gold", size = "purple" })[kind]
	elseif kind == "catchRarity" or kind == "rarity" then
		return "rarity", "blue"
	end
	return "catch", "cyan"
end

local function questPicture(parent: Instance, kind: string, snap: any, z: number)
	local at = UDim2.fromScale(0.5, 0.48)
	if kind == "train" then
		Widgets.Icon("dummy", parent, UDim2.fromScale(0.86, 0.8), at, MID, z)
	elseif kind == "earn" then
		Widgets.Icon("money", parent, UDim2.fromScale(0.86, 0.8), at, MID, z)
	else
		local b = math.clamp(Kit.Unlocked(snap), 1, #Config.Biomes)
		local slot = ({ catch = 1, mutation = 2, rarity = 6, size = 3 })[kind] or 1
		local k = if kind == "size" then 1.32 else 1.02
		local s = Kit.SpeciesIndex(b, slot)
		if not Config.Species[s] then s = 1 end
		Thumbs.Make({ Parent = parent, s = s, m = if kind == "mutation" then 3 else 1, Size = UDim2.fromScale(k, k), Position = UDim2.fromScale(0.5, if kind == "size" then 0.42 else 0.48),
			AnchorPoint = MID, ZIndex = z })
	end
end

function M.QuestsSig(snap: any): string
	local parts = { tostring(snap.questsDone), tostring(snap.questsReset) }
	for _, q in ipairs(quests(snap)) do
		table.insert(parts, questText(q) .. ":" .. tostring(q.progress) .. "/" .. tostring(q.goal) .. ":" .. tostring(q.done) .. ":" .. tostring(q.rerolled))
	end
	for n = 1, 3 do table.insert(parts, tostring(claimed(snap, n))) end
	return table.concat(parts, ",")
end

function M.Quests(content: Frame, snap: any, c: any, api: any)
	local cw, ch = c.cw, c.ch
	local now = Kit.Now()
	local list = quests(snap)
	local doneCount = tonumber(snap.questsDone)
	if not doneCount then
		doneCount = 0
		for _, q in ipairs(list) do
			if q.done then doneCount += 1 end
		end
	end

	local opening = c.firstBuild == true
	local SIDE = 11 -- leaves room for the scroll bar
	local rowW = cw - 2 * SIDE
	local nodeW = math.floor((rowW - 2 * 10) / 3)
	local narrow = nodeW < 195 -- portrait phone: reward text goes under the picture
	local TOP, REW, GAP = 38, if narrow then 204 else 150, 7
	Theme.Text({ Name = "Sub", Text = "Monster Hunter", Size = UDim2.fromOffset(260, 30), Position = UDim2.fromOffset(14, 2), XAlign = "Left", Max = 25,
		Stroke = 3, StrokeColor = Gloss.Ink("gold"), Color = Theme.GoldText, ZIndex = Z, Parent = content })
	local reset = Gloss.Pill({ Name = "Reset", Parent = content, Text = "", Size = UDim2.fromOffset(190, 28), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -SIDE - 2, 0, 3),
		Max = 18, ZIndex = Z })
	local resetAt = nextReset(snap, now)
	local function updReset()
		reset:SetText("Resets in " .. Theme.Clock(resetAt - Kit.Now()))
	end
	updReset()
	api.Live(updReset)

	local scroll = New("ScrollingFrame", { Name = "Scroll", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, TOP - 4),
		Size = UDim2.new(1, 0, 1, 4 - TOP), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 7, ScrollBarImageColor3 = Color3.fromHex("c4d2ff"), ZIndex = Z, Parent = content })
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, GAP), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = scroll })
	New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, SIDE), PaddingRight = UDim.new(0, SIDE), Parent = scroll })

	if #list == 0 then
		Kit.Note(scroll, "No quests yet! Talk to the Monster Hunter.", 1, Z, 40)
	end
	-- three rows and the rewards fit without scrolling in the normal window
	local rowH = math.clamp(math.floor((ch - TOP - 5 - REW - math.max(3, #list) * GAP) / math.max(3, #list)), 68, 92)
	for i, q in ipairs(list) do
		local goal = math.max(1, tonumber(q.goal) or 1)
		local prog = math.clamp(tonumber(q.progress) or 0, 0, goal)
		local done = q.done == true or prog >= goal
		local slot = New("Frame", { Name = "Slot", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, rowH), LayoutOrder = i, ZIndex = Z, Parent = scroll }) -- (the row can move inside it)
		local card = Gloss.Card({ Name = "Row", Parent = slot, Size = UDim2.new(1, 0, 0, rowH), ZIndex = Z, Color = if done then "green" else "indigo",
			Fill = if done then { Color3.fromHex("6fd86a"), Color3.fromHex("35ac52") } else nil })
		local row = card.Holder
		local kind, tint = questLook(q)
		local ts = rowH - 12
		local tile = Gloss.Tile({ Name = "Picture", Parent = row, Size = UDim2.fromOffset(ts, ts), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0),
			Color = tint, Radius = 16, ZIndex = Z + 1 })
		questPicture(tile.Content, kind, snap, Z + 3)
		local tx = ts + 19
		local canReroll = not done and not q.rerolled
		local bw = if done then 112 elseif canReroll then math.clamp(math.floor(cw * 0.22), 126, 160) else 0
		local tw = rowW - tx - (if bw > 0 then bw + 26 else 16)
		Theme.Text({ Name = "Text", Text = questText(q), Size = UDim2.fromOffset(tw, 26), Position = UDim2.new(0, tx, 0.5, -30), XAlign = "Left", Max = 22,
			Stroke = 2.5, StrokeColor = if done then Gloss.Ink("green") else INK, ZIndex = Z + 1, Parent = row })
		local bar = Gloss.Bar({ Parent = row, Position = UDim2.new(0, tx, 0.5, 0), Size = UDim2.fromOffset(tw, 26), Value = prog / goal,
			Text = Kit.Fmt(prog) .. "/" .. Kit.Fmt(goal), Color = if done then "green" else "gold", ZIndex = Z + 1 })
		local key = questText(q)
		bar:FillUp(if opening then 0.14 + i * 0.06 else 0, math.min(seen[key] or 0, prog / goal))
		seen[key] = prog / goal
		if done then
			local p = Gloss.Pill({ Name = "Done", Parent = row, Text = "DONE", Size = UDim2.fromOffset(bw, 36), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -13, 0.5, 0),
				Color = "green", Max = 22, ZIndex = Z + 1 })
			p.Label.Position = UDim2.fromScale(0.6, 0.5)
			p.Label.Size = UDim2.new(0.66, 0, 1, -2)
			check(p.Holder, 26, UDim2.new(0, 22, 0.5, 0), Z + 4, p.Pal.ink)
		elseif canReroll then
			local idx = i
			bubble({ Parent = row, Name = "Reroll", Color = "blue", Text = "FREE REROLL", Max = 19, Size = UDim2.fromOffset(bw, 46),
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -13, 0.5, 0), ZIndex = Z + 1, OnClick = function()
					api.Action("QuestReroll", idx)
				end }, bw)
		end
	end

	-- rewards: three cards. claimable = full colour, white rim, big green CLAIM; claimed = sunken with a check mark;
	-- locked = its colour turned down, padlock, jelly bar with how many quests are missing
	local track = New("Frame", { Name = "Rewards", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, REW), LayoutOrder = 10, ZIndex = Z, Parent = scroll })
	for n = 1, 3 do
		local info = rewardInfo(n)
		local reached, got = doneCount >= n, claimed(snap, n)
		local at, size = UDim2.new(0, (n - 1) * (nodeW + 10), 0, 3), UDim2.fromOffset(nodeW, REW - 6)
		local pal = Gloss.Palette(info.color)
		local node: any
		if got then
			node = Gloss.Well({ Name = "Node" .. n, Parent = track, Position = at, Size = size, Radius = 18, ZIndex = Z })
		elseif reached then
			node = Gloss.Bubble({ Name = "Node" .. n, Parent = track, Position = at, Size = size, Radius = 18, Lip = 6, Color = info.color, Glint = false, ZIndex = Z })
			node.Outline.Color = Color3.new(1, 1, 1)
		else
			local dim = Gloss.CellPalette(pal.mid, "missing")
			node = Gloss.Card({ Name = "Node" .. n, Parent = track, Position = at, Size = size, Radius = 18, Color = dim, Fill = { dim.mid, dim.low }, ZIndex = Z })
		end
		local face: Instance = if reached and not got then node.Content else node.Holder
		local ink = if got then INK elseif reached then pal.ink else Gloss.CellPalette(pal.mid, "missing").ink
		local pic = 68
		local spot = New("Frame", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = MID, Position = UDim2.fromOffset(if narrow then nodeW / 2 else 12 + pic / 2, 10 + pic / 2),
			Size = UDim2.fromOffset(pic, pic), ZIndex = Z + 4, Parent = face })
		rewardPicture(spot, info.kind, pic, UDim2.fromScale(0.5, 0.5), Z + 4)
		local tx, tw = if narrow then 8 else pic + 18, if narrow then nodeW - 16 else nodeW - pic - 28
		local title = Theme.Text({ Name = "Title", Text = info.text, Size = UDim2.fromOffset(tw, if narrow then 26 else 44), Position = UDim2.fromOffset(tx, if narrow then 82 else 12), Max = 21, Stroke = 2.5, StrokeColor = ink,
			ZIndex = Z + 4, Parent = face })
		title.TextWrapped = true
		Theme.Text({ Name = "Info", Text = info.sub, Size = UDim2.fromOffset(tw, 20), Position = UDim2.fromOffset(tx, if narrow then 109 else 58), Max = if narrow then 18 else 16, Stroke = 2, StrokeColor = ink,
			Color = if got then Gloss.Colors.Window.SubText else Color3.new(1, 1, 1), ZIndex = Z + 4, Parent = face })
		if got then
			local mark = check(spot, 58, UDim2.fromScale(0.62, 0.62), Z + 60, Gloss.Ink("green"))
			if c.claimed == n then
				c.claimed = nil
				Kit.Stamp(node.Holder, nil, Theme.GoldText)
				Theme.Enter(mark, { from = 2, feel = { 5, 0.42 }, delay = 0.07 })
				if track:FindFirstChild("Node" .. n + 1) == nil then c.wake = n + 1 end -- (it is built after this one)
			end
			Theme.Text({ Name = "State", Text = "CLAIMED", Size = UDim2.new(1, -20, 0, 34), Position = UDim2.new(0.5, 0, 1, -10), AnchorPoint = Vector2.new(0.5, 1),
				Max = 23, Stroke = 2.5, StrokeColor = INK, Color = Color3.fromHex("a8ff8a"), ZIndex = Z + 4, Parent = face })
		elseif reached then
			local bw = nodeW - 20
			local hopper = New("Frame", { Name = "ClaimSpot", BackgroundTransparency = 1, AnchorPoint = MID, Position = UDim2.new(0.5, 0, 1, -32), Size = UDim2.fromOffset(bw, 46),
				ZIndex = Z + 4, Parent = face })
			local cb = bubble({ Parent = hopper, Name = "Claim", Color = "green", Text = "CLAIM", Max = 28, Size = UDim2.fromOffset(bw, 46), Deep = true, ZIndex = Z + 4,
				OnClick = function()
					c.claimed = n
					task.delay(3, function() c.claimed = nil end)
					api.Action("QuestClaim", n, function(res)
						if type(res) == "table" and res.roll then
							api.ShowRoll(res.roll)
						end
					end)
				end }, bw)
			Theme.Nudge(hopper, 1.4 + n * 0.5, 4.5, function()
				cb:Sweep()
				return true
			end)
		else
			local bar = Gloss.Bar({ Parent = face, Position = UDim2.new(0, 10, 1, -44), Size = UDim2.fromOffset(nodeW - 20, 32), Value = doneCount / n, Text = doneCount .. "/" .. n .. " quests",
				Max = 20, Color = info.color, ZIndex = Z + 4 })
			if opening then bar:FillUp(0.3 + n * 0.05) end
			Widgets.Icon("lock", spot, UDim2.fromOffset(34, 32), UDim2.fromScale(0.86, 0.82), MID, Z + 60)
			local hit = New("TextButton", { Name = "Claim", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 70, Parent = face })
			hit.Activated:Connect(function()
				Theme.Sound("click")
				Kit.Refuse(node.Holder, spot)
				api.Toast("Finish " .. n .. " quest" .. (if n > 1 then "s" else "") .. " first!", Theme.FailRed)
			end)
		end
		if c.wake == n then
			c.wake = nil
			Kit.Wake(node.Holder, node.Holder, 0.5)
		end
	end
	return scroll
end

----------------------------------------------------------------------------
-- Lucky
----------------------------------------------------------------------------
function M.LuckySig(snap: any): string
	return tostring(snap.lucky) .. ":" .. tostring(snap.luckyCharges) .. ":" .. tostring(snap.paidRandom)
end

function M.Lucky(content: Frame, snap: any, c: any, api: any)
	local n = math.max(1, tonumber(Config.LuckyN) or 20)
	local cur = math.clamp(tonumber(snap.lucky) or 0, 0, n)
	local charges = math.max(0, math.floor(tonumber(snap.luckyCharges) or 0))
	local cw = c.cw
	local green = Gloss.Palette("green")
	local card = Gloss.Bubble({ Parent = content, Name = "Hero", Size = UDim2.new(1, -8, 0, 124), Position = UDim2.fromOffset(4, 4), Color = "green", Radius = 24, Glint = false, ZIndex = Z })
	Kit.Rays(card.Face, Z + 1, 7, 0.9)
	Art.ProductIcon(card.Content, "Lucky", 1, 132, UDim2.new(0, 70, 0.5, -2), Z + 3)
	Gloss.Title({ Text = "LUCKY SNIPE", Size = UDim2.new(1, -156, 0, 44), Position = UDim2.fromOffset(142, 12), XAlign = "Left", Max = 40,
		TextStroke = 4, Ink = green.ink, ZIndex = Z + 4, Parent = card.Content })
	Gloss.Pill({ Parent = card.Content, Text = if charges > 0 then charges .. " READY" else "0 charges", Size = UDim2.fromOffset(170, 38), Position = UDim2.fromOffset(142, 64),
		Max = 24, Color = if charges > 0 then "gold" else "indigo", ZIndex = Z + 4 })
	local barW = math.min(cw - 30, 480)
	local bar = Gloss.Bar({ Parent = content, Position = UDim2.new(0.5, -math.floor(barW / 2), 0, 142), Size = UDim2.fromOffset(barW, 32), Value = cur / n,
		Text = "Next free: " .. cur .. "/" .. n, Color = "green", Max = 21, ZIndex = Z })
	if c.firstBuild then bar:FillUp(0.16) end
	local lines = {
		"Every " .. n .. " catches gives a free Lucky Snipe.",
		"Each charge gives your next catch x3 Luck!",
	}
	for i, t in ipairs(lines) do
		Theme.Text({ Text = t, Size = UDim2.new(1, -16, 0, 26), Position = UDim2.new(0.5, 0, 0, 182 + (i - 1) * 27), AnchorPoint = Vector2.new(0.5, 0),
			Max = 20, Stroke = 2.5, StrokeColor = INK, Color = Theme.White, ZIndex = Z, Parent = content })
	end
	local bw = math.min(math.floor((cw - 30) / 2), 220)
	-- players who may not buy random items / luck (Roblox policy) only get the free Lucky Snipes
	local canBuy = snap.paidRandom == true
	if canBuy then bubble({ Parent = content, Name = "More", Color = "green", Text = "GET MORE", Max = 27, Size = UDim2.fromOffset(bw, 54),
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.5, -6, 1, -8), ZIndex = Z + 1, OnClick = function() api.Open("Shop", "Lucky") end }, bw) end
	bubble({ Parent = content, Name = "Ok", Color = "blue", Text = "OK", Max = 27, Size = UDim2.fromOffset(bw, 54),
		AnchorPoint = Vector2.new(if canBuy then 0 else 0.5, 1), Position = UDim2.new(0.5, if canBuy then 6 else 0, 1, -8), ZIndex = Z + 1,
		OnClick = function() api.Close() end }, bw)
	return nil
end

----------------------------------------------------------------------------
-- Help
----------------------------------------------------------------------------
-- v21: pictures, two words each; the moving tutorial (Client/Tutorial) shows the rest
local STEPS = {
	{ "crosshair", "red", "SNIPE" },
	{ "die", "gold", "ROLL LUCK" },
	{ "coin", "green", "EARN CASH" },
	{ "dummy", "blue", "TRAIN" },
	{ "scroll", "orange", "QUESTS" },
}

function M.HelpSig(): string
	return "help"
end

-- v11 "MY TAG" picker: cycles BEST -> each owned tag -> HIDDEN; the last pick is sent to the server (TagRF) after a
-- short pause. The server checks the player really owns the tag. tagChoice survives closing the window.
local tagChoice: string? = nil
local tagSendToken = 0
local tagInvoker: ((string, any) -> any)? = nil -- renderer / tests

function M.SetTagInvoker(fn: ((string, any) -> any)?)
	tagInvoker = fn
end

local function tagOptions(): { string }
	local opts = { "" }
	for _, id in ipairs(TagArt.OwnedOf(TagArt.Me())) do table.insert(opts, id) end
	table.insert(opts, "NONE")
	return opts
end

local function tagButtonText(choice: string): string
	if choice == "" then return "TAG: BEST" end
	if choice == "NONE" then return "TAG: HIDDEN" end
	local def = TagArt.Def(choice)
	return "TAG: " .. tostring(def and def.text or choice)
end

local function currentChoice(): string
	if tagChoice ~= nil and (tagChoice == "" or tagChoice == "NONE" or table.find(TagArt.OwnedOf(TagArt.Me()), tagChoice)) then
		return tagChoice
	end
	local shown = TagArt.ShownOf(TagArt.Me())
	return if shown then shown else "NONE"
end

local function sendTagChoice(choice: string, api: any)
	tagSendToken += 1
	local token = tagSendToken
	task.delay(1.6, function()
		if token ~= tagSendToken then return end -- a newer pick replaced it
		local ok, res = pcall(function()
			if tagInvoker then return (tagInvoker :: any)("show", choice) end
			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net")) :: any
			return Net.Get("TagRF"):InvokeServer("show", choice)
		end)
		if not ok or type(res) ~= "table" then return end
		if res.msg and api and api.Toast then
			pcall(api.Toast, tostring(res.msg), if res.ok then Theme.OkGreen else Theme.FailRed)
		end
	end)
end

-- MUSIC / SFX volume sliders (Client/Audio.SetVolume); small, styled like the row buttons
local audioMod: any = nil
local function getAudio(): any
	if audioMod == nil then
		local ok, mod = pcall(function()
			local m = script.Parent.Parent:FindFirstChild("Audio")
			return if m then require(m) else nil
		end)
		audioMod = if ok and mod then mod else false
	end
	return if audioMod == false then nil else audioMod
end

local SLIDER_H = 36

local function volumeSlider(parent: Instance, label: string, kind: string, pos: UDim2, size: UDim2, color: string)
	local A = getAudio()
	local value = if A then (tonumber(A.GetVolume(kind)) or 1) else 1
	local pal = Gloss.Palette(color)
	local box = Gloss.Card({ Name = label .. "Slider", Parent = parent, Position = pos, Size = size, AnchorPoint = Vector2.new(0, 1), Radius = 14, ZIndex = Z + 1 }).Holder
	local LABEL = 100 -- px
	local pct = Theme.Text({ Text = label, Size = UDim2.new(0, LABEL - 8, 1, -8), Position = UDim2.new(0, 10, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		XAlign = "Left", Max = 17, Stroke = 2, StrokeColor = INK, ZIndex = Z + 2, Parent = box })
	local track = Gloss.Well({ Name = "Track", Parent = box, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, LABEL + 12, 0.5, 0), Size = UDim2.new(1, -LABEL - 28, 0, 14),
		Radius = UDim.new(0.5, 0), ZIndex = Z + 2 }).Holder
	local fill = New("Frame", { Name = "Fill", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(value, 1),
		ZIndex = Z + 3, Parent = track })
	Theme.Corner(fill, UDim.new(1, 0))
	Theme.Gradient(fill, pal.hi, pal.low, 90)
	local knob = Gloss.Bubble({ Name = "Knob", Parent = track, AnchorPoint = MID, Position = UDim2.fromScale(value, 0.5), Size = UDim2.fromOffset(26, 26), Color = "white",
		Radius = UDim.new(0.5, 0), Glint = false, Shadow = false, ZIndex = Z + 4 }).Holder
	-- invisible hit area (a finger high; it reaches up into the help rows, not down onto the buttons)
	local hitH = math.max(SLIDER_H + 6, touchMin())
	local hit = New("TextButton", { Name = "Hit", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, -14, 0.5, SLIDER_H / 2 + 4), Size = UDim2.new(1, 28, 0, hitH), ZIndex = Z + 8, Parent = track })
	local function show(v: number)
		fill.Size = UDim2.fromScale(v, 1)
		knob.Position = UDim2.fromScale(v, 0.5)
		pct.Text = label .. " " .. math.floor(v * 100 + 0.5) .. "%"
	end
	show(value)
	local function setFromX(x: number)
		local w = track.AbsoluteSize.X
		if w <= 0 then return end
		value = math.clamp((x - track.AbsolutePosition.X) / w, 0, 1)
		value = math.floor(value * 20 + 0.5) / 20 -- 5 % steps
		show(value)
		local Au = getAudio()
		if Au then pcall(Au.SetVolume, kind, value) end
	end
	local UIS = game:GetService("UserInputService")
	local dragging = false
	local conns: { RBXScriptConnection } = {}
	table.insert(conns, hit.InputBegan:Connect(function(input: InputObject)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end))
	table.insert(conns, UIS.InputChanged:Connect(function(input: InputObject)
		if not dragging then return end
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
			setFromX(input.Position.X)
		end
	end))
	table.insert(conns, UIS.InputEnded:Connect(function(input: InputObject)
		local t = input.UserInputType
		if dragging and (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch) then
			dragging = false
			Theme.Sound("tab") -- preview at the new level
		end
	end))
	box.Destroying:Connect(function()
		for _, cn in ipairs(conns) do cn:Disconnect() end
	end)
	return box
end

function M.Help(content: Frame, _snap: any, c: any, api: any)
	-- one strip of pictures (two rows where it is narrow), then REPLAY TUTORIAL
	local RH = 58
	local avail = c.ch - 80 - (SLIDER_H + 8) - (RH + 12)
	local cols = if c.cw < 480 then 3 else #STEPS
	local rows = math.ceil(#STEPS / cols)
	local gap = 8
	local tw = math.floor((c.cw - 20 - gap * (cols - 1)) / cols)
	local th = math.clamp(math.floor((avail - gap * (rows - 1)) / rows), 84, math.max(100, math.floor(tw * 1.2)))
	local top = math.max(4, math.floor((avail - th * rows - gap * (rows - 1)) / 2))
	for i, st in ipairs(STEPS) do
		local pal = Gloss.Palette(st[2])
		local r, k = (i - 1) // cols, (i - 1) % cols
		local inRow = if r == rows - 1 then #STEPS - r * cols else cols
		local x0 = (c.cw - inRow * tw - (inRow - 1) * gap) / 2
		local tile = Gloss.Tile({ Name = "Step", Parent = content, Size = UDim2.fromOffset(tw, th), Position = UDim2.fromOffset(x0 + k * (tw + gap), top + r * (th + gap)), Color = st[2], Radius = 18, ZIndex = Z })
		local d = math.min(tw * 0.8, th - 50)
		if st[1] == "die" then
			Art.Die(tile.Content, 2, d * 0.84, UDim2.new(0.5, 0, 0, 10 + d / 2), MID, Z + 3, -8, 5)
		else
			Widgets.Icon(st[1], tile.Content, UDim2.fromOffset(d, d * 0.91), UDim2.new(0.5, 0, 0, 10 + d / 2), MID, Z + 3)
		end
		Theme.Text({ Name = "Words", Text = st[3], Size = UDim2.new(1, -10, 0, 28), Position = UDim2.new(0.5, 0, 1, -8), AnchorPoint = Vector2.new(0.5, 1), Max = 23, Stroke = 2.8, StrokeColor = pal.ink,
			ZIndex = Z + 4, Parent = tile.Content })
	end
	local rw = math.min(c.cw - 20, 380)
	bubble({ Parent = content, Name = "Replay", Color = "gold", Text = "REPLAY TUTORIAL", Max = 27, Size = UDim2.fromOffset(rw, RH), AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -74 - SLIDER_H - 10), ZIndex = Z + 1, OnClick = function()
			api.Close()
			if api.Fire then api.Fire("Replay") end
		end }, rw)
	-- SOUND ON/OFF toggle (left) + MY TAG (middle, only with tags) + PLAY! (right)
	local hasTags = #TagArt.OwnedOf(TagArt.Me()) > 0
	local sbw = if hasTags then math.clamp(math.floor(c.cw * 0.3), 110, 180) else math.clamp(math.floor(c.cw * 0.34), 120, 200)
	local sb: any = nil
	local BH = 58
	local function soundLabel(): string
		return if Theme.SoundMuted() then "SOUND: OFF" else "SOUND: ON"
	end
	sb = bubble({ Parent = content, Name = "SoundToggle", Color = if Theme.SoundMuted() then "grey" else "blue", Text = soundLabel(), Max = 23,
		Size = UDim2.fromOffset(sbw, BH), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -8), ZIndex = Z + 1, Sound = false,
		OnClick = function()
			local nowMuted = not Theme.SoundMuted()
			if nowMuted then Theme.Sound("click") end
			Theme.SetSoundMuted(nowMuted)
			if not nowMuted then Theme.Sound("click") end
			pcall(function()
				sb:SetText(soundLabel())
				sb:SetColor(if nowMuted then "grey" else "blue")
			end)
		end }, sbw)
	local tagW = 0
	if hasTags then
		tagW = sbw
		local tb: any = nil
		local function paint(choice: string)
			pcall(function()
				tb:SetText(tagButtonText(choice))
				local def = TagArt.Def(choice)
				local cols = def and def.colors
				tb:SetColor(if cols and typeof(cols[1]) == "Color3" then cols[1]:Lerp(if typeof(cols[2]) == "Color3" then cols[2] else cols[1], 0.4) else "grey")
			end)
		end
		tb = bubble({ Parent = content, Name = "TagPick", Color = "purple", Text = tagButtonText(currentChoice()), Max = 22,
			Size = UDim2.fromOffset(tagW, BH), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10 + sbw + 10, 1, -8), ZIndex = Z + 1,
			OnClick = function()
				local opts = tagOptions()
				local i = table.find(opts, currentChoice()) or 1
				local nextChoice = opts[i % #opts + 1]
				tagChoice = nextChoice
				paint(nextChoice)
				sendTagChoice(nextChoice, api)
			end }, tagW)
		paint(currentChoice())
	end
	-- MUSIC + SFX volume sliders: one slim row right above the SOUND / PLAY buttons
	-- (v13: + the EFFECTS quality button: Auto / Full / Lite / Off, Client/FxTier.luau)
	local FxTier: any = nil
	pcall(function()
		FxTier = require(script.Parent.Parent:WaitForChild("FxTier", 2)) :: any
	end)
	local fxw = if FxTier then math.clamp(math.floor(c.cw * 0.26), 96, 200) else -10
	local function fxLabel(): string
		return (string.gsub(FxTier.Label(), "EFFECTS", "FX")) -- short, so it can be drawn big enough
	end
	local sw = math.floor((c.cw - 40 - fxw) / 2)
	if FxTier then
		local fb: any = nil
		fb = bubble({ Parent = content, Name = "FxQuality", Color = "purple", Text = fxLabel(), Max = 17,
			Size = UDim2.fromOffset(fxw, SLIDER_H), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -74), ZIndex = Z + 1,
			OnClick = function()
				FxTier.Cycle()
				pcall(function()
					fb:SetText(fxLabel())
				end)
			end }, fxw)
	end
	volumeSlider(content, "MUSIC", "Music", UDim2.new(0, 10, 1, -74), UDim2.fromOffset(sw, SLIDER_H), "purple")
	volumeSlider(content, "SFX", "SFX", UDim2.new(0, 20 + sw, 1, -74), UDim2.fromOffset(sw, SLIDER_H), "blue")
	local playOff = sbw + 30 + (if hasTags then tagW + 10 else 0)
	bubble({ Parent = content, Name = "Play", Color = "green", Text = "PLAY!", Max = 34, Deep = true, Size = UDim2.new(1, -playOff, 0, BH),
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -8), ZIndex = Z + 1, OnClick = function() api.Close() end }, 400)
	return nil
end

return M
