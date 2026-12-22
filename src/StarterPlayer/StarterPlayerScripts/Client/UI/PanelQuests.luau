-- Snipe for Monsters :: "Quests" (Bounty Hunter daily quests), "Lucky" (Lucky Snipe details) and "Help" panels
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local TagArt = require(script.Parent:WaitForChild("TagArt"))
local Art = require(script.Parent:WaitForChild("ShopArt"))

local Config = Kit.Config
local New = Theme.New

local M = {}
local Z = 4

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
	{ glyph = "$", text = "Cash (10 min)", color = Color3.fromHex("4fd84f") },
	{ glyph = "x2", text = "2x Cash + Range (10 min)", color = Color3.fromHex("9b4dff") },
	{ glyph = "EGG", text = "Mystery Egg", color = Color3.fromHex("ffb648") },
}

local function rewardInfo(n: number)
	local base = REWARDS[n] or REWARDS[1]
	local cfg = Config.Quests and Config.Quests.rewards and Config.Quests.rewards[n]
	if type(cfg) == "table" then
		local mins = math.floor((tonumber(cfg.seconds) or 600) / 60)
		if cfg.kind == "cash" then
			return { glyph = "$", text = "Cash (" .. mins .. " min)", color = base.color }
		elseif cfg.kind == "boost" then
			return { glyph = "x2", text = "2x Cash + Range (" .. mins .. " min)", color = base.color }
		elseif cfg.kind == "egg" then
			return { glyph = "EGG", text = "Mystery Egg", color = base.color }
		end
	end
	return base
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

	Theme.Text({ Name = "Sub", Text = "Monster Hunter", Size = UDim2.fromOffset(260, 30), Position = UDim2.fromOffset(4, 2), XAlign = "Left", Max = 26,
		Stroke = 3, Color = Theme.GoldText, ZIndex = Z, Parent = content })
	local reset = Theme.Text({ Name = "Reset", Text = "", Size = UDim2.new(1, -280, 0, 26), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4),
		XAlign = "Right", Max = 20, Stroke = 2.5, ZIndex = Z, Parent = content })
	local resetAt = nextReset(snap, now)
	local function updReset()
		reset.Text = "Resets in " .. Theme.Clock(resetAt - Kit.Now())
	end
	updReset()
	api.Live(updReset)

	local scroll = New("ScrollingFrame", { Name = "Scroll", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 36),
		Size = UDim2.new(1, 0, 1, -36), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 8, ScrollBarImageColor3 = Color3.fromHex("9aa6b4"), VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar, ZIndex = Z, Parent = content })
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = scroll })
	New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), Parent = scroll })

	if #list == 0 then
		Kit.Note(scroll, "No quests yet! Talk to the Monster Hunter.", 1, Z, 40)
	end
	for i, q in ipairs(list) do
		local goal = math.max(1, tonumber(q.goal) or 1)
		local prog = math.clamp(tonumber(q.progress) or 0, 0, goal)
		local done = q.done == true or prog >= goal
		local row = Kit.Row(scroll, i, 86, Z, if done then Color3.fromHex("3fae3f") else nil)
		local badge = New("Frame", { Name = "Num", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(54, 54), ZIndex = Z + 1, Parent = row })
		Theme.Corner(badge, UDim.new(1, 0))
		Theme.Stroke(badge, 2.5, Theme.Ink, true)
		local bp = if done then Kit.Headers.green else Kit.Headers.orange
		Theme.Gradient(badge, bp[1], bp[2], 90)
		Theme.Gloss(badge, Z + 1, UDim.new(1, 0), 0.5, 0.55)
		if done then
			-- check mark instead of "OK"
			local ck = New("Frame", { Name = "Check", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(30, 30), ZIndex = Z + 2, Parent = badge })
			for _, a in ipairs({ { 0.34, 0.62, 0.2, 0.5, -45 }, { 0.6, 0.48, 0.2, 0.82, 40 } }) do
				local f = New("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(a[1], a[2]), Size = UDim2.fromScale(a[3], a[4]), Rotation = a[5], ZIndex = Z + 3, Parent = ck })
				Theme.Corner(f, UDim.new(1, 0))
				Theme.Stroke(f, 2, Theme.Ink, true)
			end
		else
			Theme.Text({ Text = tostring(i), Size = UDim2.new(1, -10, 1, -12), Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5), Max = 28, Stroke = 2.5, ZIndex = Z + 2, Parent = badge })
		end
		local bw = math.clamp(math.floor(cw * 0.24), 130, 180)
		local tw = cw - 8 - 76 - bw - 46 -- clear of the scrollbar + reroll button
		Theme.Text({ Name = "Text", Text = questText(q), Size = UDim2.fromOffset(tw, 30), Position = UDim2.fromOffset(76, 8), XAlign = "Left", Max = 22,
			Stroke = 2.5, ZIndex = Z + 1, Parent = row })
		Kit.Bar(row, UDim2.fromOffset(76, 46), UDim2.fromOffset(tw, 28), prog / goal, Kit.Fmt(prog) .. "/" .. Kit.Fmt(goal), if done then "green" else "gold", Z + 1)
		if done then
			Theme.Text({ Text = "DONE!", Size = UDim2.fromOffset(bw, 44), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
				Max = 30, Stroke = 3, Color = Theme.CashGreen, ZIndex = Z + 1, Parent = row })
		elseif not q.rerolled then
			local idx = i
			Kit.Button({ Parent = row, Name = "Reroll", Color = "info", Text = "FREE REROLL", Max = 20, Size = UDim2.fromOffset(bw, 50),
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, -2), ZIndex = Z + 1, OnClick = function()
					api.Action("QuestReroll", idx)
				end })
		end
	end

	-- reward track
	local track = New("Frame", { Name = "Rewards", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.new(1, -8, 0, 196),
		LayoutOrder = 10, ZIndex = Z, Parent = scroll })
	Theme.Corner(track, 14)
	Theme.Stroke(track, 3, Theme.Ink, true)
	local trTop, trBot = Kit.RowColors(nil)
	Theme.Gradient(track, trTop, trBot, 90)
	Kit.Rays(track, Z, 10, 0.94)
	Theme.Text({ Text = "Rewards  (" .. doneCount .. "/3 done)", Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(12, 6), XAlign = "Left",
		Max = 22, Stroke = 2.5, ZIndex = Z + 1, Parent = track })
	local inner = cw - 8 - 24
	local nodeW = math.floor(math.min(190, (inner - 2 * 16) / 3))
	-- progress line behind the nodes
	Kit.Bar(track, UDim2.new(0.5, -(nodeW + 16), 0, 70), UDim2.fromOffset((nodeW + 16) * 2, 14), math.clamp((doneCount - 1) / 2, 0, 1), "", "green", Z + 1)
	for n = 1, 3 do
		local info = rewardInfo(n)
		local cx = (n - 2) * (nodeW + 16)
		local node = New("Frame", { Name = "Node" .. n, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, cx, 0, 38),
			Size = UDim2.fromOffset(nodeW, 150), ZIndex = Z + 2, Parent = track })
		local reached = doneCount >= n
		local icon = New("Frame", { Name = "Icon", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(64, 64), ZIndex = Z + 3, Parent = node })
		Theme.Corner(icon, 16)
		Theme.Stroke(icon, if reached then 3.5 else 2.5, if reached then Color3.new(1, 1, 1) else Theme.Ink, true)
		-- unreached rewards stay desaturated (withhold colour until earned)
		if reached then
			Theme.Gradient(icon, Theme.Lighter(info.color, 0.3), Theme.Darker(info.color, 0.7), 90)
		else
			local it, ib = Theme.CardTint(info.color, 0.45)
			Theme.Gradient(icon, it, ib, 90)
		end
		Theme.Gloss(icon, Z + 3, UDim.new(0, 16), 0.45, 0.6)
		if info.glyph == "EGG" then
			local egg = New("Frame", { BackgroundColor3 = Color3.fromHex("fff6e0"), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(34, 44), ZIndex = Z + 4, Parent = icon })
			Theme.Corner(egg, UDim.new(0.5, 0))
			Theme.Stroke(egg, 2.5, Theme.Ink, true)
			for _, sp in ipairs({ { 0.35, 0.4 }, { 0.65, 0.65 } }) do
				local d = New("Frame", { BackgroundColor3 = Color3.fromHex("ff9de2"), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(sp[1], sp[2]), Size = UDim2.fromOffset(9, 9), ZIndex = Z + 5, Parent = egg })
				Theme.Corner(d, UDim.new(1, 0))
			end
		else
			Theme.Text({ Text = info.glyph, Size = UDim2.new(1, -10, 1, -12), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
				Max = 34, Stroke = 3, ZIndex = Z + 4, Parent = icon })
		end
		Theme.Text({ Text = info.text, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 68), Max = 17, Stroke = 2, ZIndex = Z + 3, Parent = node })
		local text, color, fn
		if claimed(snap, n) then
			text, color, fn = "CLAIMED", "grey", nil
		elseif reached then
			text, color, fn = "CLAIM", "green", function()
				api.Action("QuestClaim", n, function(res)
					if type(res) == "table" and res.roll then
						api.ShowRoll(res.roll)
					end
				end)
			end
		else
			text, color, fn = n .. "/3", "grey", function() api.Toast("Finish " .. n .. " quest" .. (if n > 1 then "s" else "") .. " first!", Theme.FailRed) end
		end
		local cb = Kit.Button({ Parent = node, Name = "Claim", Color = if color == "green" then "buy" else color, Text = text, Max = 22, Size = UDim2.new(1, -8, 0, 48),
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 94), ZIndex = Z + 3, OnClick = fn })
		if color == "green" then
			-- claimable reward = the one CTA in the window: shine sweep + gentle breathing scale
			Art.Shine(cb.Btn, UDim.new(0, 14), Z + 4, Art.Animator(cb.Btn), { Alpha = 0.5, Period = 2.6, Sweep = 0.8 })
			local sc = Theme.ScaleOf(icon)
			local an = Art.Animator(icon)
			an:Add(function(t) sc.Scale = 1 + 0.05 * math.sin(t * 4) end)
		end
	end
	local _ = ch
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
	local card = Art.CardShell(content, UDim2.new(1, 0, 0, 120), UDim2.fromOffset(0, 2), Z, { Top = Kit.Hex("6be35a"), Bottom = Kit.Hex("1f8a3a"),
		Anim = Art.Animator(content), RayAlpha = 0.8, RayCY = 0.5, Hover = false, Radius = 14 })
	Kit.Clover(card, 96, UDim2.new(0, 14, 0.5, 0), Vector2.new(0, 0.5), Z + 2)
	Theme.Text({ Text = "LUCKY SNIPE", Size = UDim2.new(1, -140, 0, 40), Position = UDim2.fromOffset(124, 12), XAlign = "Left", Max = 36,
		Stroke = 3.5, ZIndex = Z + 3, Parent = card })
	local pill = Kit.DarkPill(card, if charges > 0 then charges .. " READY" else "0 charges", UDim2.fromOffset(170, 34), UDim2.fromOffset(124, 64), Z + 3,
		{ Max = 22, Color = if charges > 0 then Theme.GoldText else Color3.new(1, 1, 1) })
	local _ = pill
	Kit.Bar(content, UDim2.new(0.5, -math.floor(math.min(cw - 40, 420) / 2), 0, 136), UDim2.fromOffset(math.min(cw - 40, 420), 30), cur / n,
		"Next free: " .. cur .. "/" .. n, "green", Z)
	local lines = {
		"Every " .. n .. " catches gives a free Lucky Snipe.",
		"Each charge gives your next catch x3 Luck!",
	}
	for i, t in ipairs(lines) do
		Theme.Text({ Text = t, Size = UDim2.new(1, -16, 0, 26), Position = UDim2.new(0.5, 0, 0, 174 + (i - 1) * 28), AnchorPoint = Vector2.new(0.5, 0),
			Max = 20, Stroke = 2.5, Color = Theme.White, ZIndex = Z, Parent = content })
	end
	local bw = math.min(math.floor((cw - 30) / 2), 220)
	-- players who may not buy random items / luck (Roblox policy) only get the free Lucky Snipes
	local canBuy = snap.paidRandom == true
	if canBuy then Kit.Button({ Parent = content, Name = "More", Color = "buy", Text = "GET MORE", Max = 26, Size = UDim2.fromOffset(bw, 50), Radius = 12,
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.5, -6, 1, -8), ZIndex = Z + 1, OnClick = function() api.Open("Shop", "Lucky") end }) end
	Kit.Button({ Parent = content, Name = "Ok", Color = "info", Text = "OK", Max = 26, Size = UDim2.fromOffset(bw, 50), Radius = 12,
		AnchorPoint = Vector2.new(if canBuy then 0 else 0.5, 1), Position = UDim2.new(0.5, if canBuy then 6 else 0, 1, -8), ZIndex = Z + 1,
		OnClick = function() api.Close() end })
	return nil
end

----------------------------------------------------------------------------
-- Help
----------------------------------------------------------------------------
local STEPS = {
	{ "1", "red", "Snipe", "Walk onto the yellow strip at the head of the lane, aim down the lane and shoot a monster!" },
	{ "2", "gold", "Roll Luck", "Every catch rolls your dice. More Luck = bigger sizes and rare mutations!" },
	{ "3", "green", "Earn", "Monsters in your pen make cash every second, even while you're away." },
	{ "4", "blue", "Train", "Stand in the white circle and shoot the dummy to gain Range and unlock new areas." },
	{ "5", "orange", "Quests", "Talk to the Monster Hunter for daily quests and free rewards." },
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

local SLIDER_H = 30

local function volumeSlider(parent: Instance, label: string, kind: string, pos: UDim2, size: UDim2, color: string)
	local A = getAudio()
	local value = if A then (tonumber(A.GetVolume(kind)) or 1) else 1
	local box = New("Frame", { Name = label .. "Slider", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Position = pos,
		Size = size, AnchorPoint = Vector2.new(0, 1), ZIndex = Z + 1, Parent = parent })
	Theme.Corner(box, 10)
	Theme.Stroke(box, 2.5, Theme.Ink, true)
	Theme.Gradient(box, Kit.RowBg[1], Kit.RowBg[2], 90)
	local pct = Theme.Text({ Text = label, Size = UDim2.new(0.34, -6, 1, -8), Position = UDim2.new(0, 8, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		XAlign = "Left", Max = 18, Stroke = 2, ZIndex = Z + 2, Parent = box })
	local pair = Theme.Pair(color)
	local track = New("Frame", { Name = "Track", BackgroundColor3 = Kit.Slot, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0.34, 4, 0.5, 0), Size = UDim2.new(0.66, -20, 0, 10), ZIndex = Z + 2, Parent = box })
	Theme.Corner(track, UDim.new(1, 0))
	Theme.Stroke(track, 2, Theme.Ink, true)
	local fill = New("Frame", { Name = "Fill", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(value, 1),
		ZIndex = Z + 3, Parent = track })
	Theme.Corner(fill, UDim.new(1, 0))
	Theme.Gradient(fill, pair[1], pair[2], 90)
	local knob = New("Frame", { Name = "Knob", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(value, 0.5), Size = UDim2.fromOffset(20, 20), ZIndex = Z + 4, Parent = track })
	Theme.Corner(knob, UDim.new(1, 0))
	Theme.Stroke(knob, 2.5, Theme.Ink, true)
	Theme.Gradient(knob, Color3.new(1, 1, 1), pair[1], 90)
	-- invisible hit area (taller than the track, easy on touch)
	local hit = New("TextButton", { Name = "Hit", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -10, 0.5, 0), Size = UDim2.new(1, 20, 0, SLIDER_H + 6), ZIndex = Z + 5, Parent = track })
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
	local avail = c.ch - 80 - (SLIDER_H + 8)
	local nSteps = #STEPS
	local rowH = math.clamp(math.floor(avail / nSteps) - 6, 46, 80)
	for i, st in ipairs(STEPS) do
		local row = New("Frame", { Name = "Step", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, 4 + (i - 1) * (rowH + 6)), Size = UDim2.new(1, 0, 0, rowH), ZIndex = Z, Parent = content })
		Theme.Corner(row, 14)
		Theme.Stroke(row, 3, Theme.Ink, true)
		Theme.Gradient(row, Kit.RowBg[1], Kit.RowBg[2], 90)
		local pair = Theme.Pair(st[2])
		local num = New("Frame", { Name = "Num", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(rowH - 14, rowH - 14), ZIndex = Z + 1, Parent = row })
		Theme.Corner(num, UDim.new(1, 0))
		Theme.Stroke(num, 2.5, Theme.Ink, true)
		Theme.Gradient(num, pair[1], pair[2], 90)
		Theme.Text({ Text = st[1], Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
			Max = 30, Stroke = 2.5, ZIndex = Z + 2, Parent = num })
		Theme.Text({ Text = st[3], Size = UDim2.new(1, -(rowH + 10), 0.44, 0), Position = UDim2.new(0, rowH + 2, 0, 3), XAlign = "Left",
			Max = 22, Stroke = 2.5, Color = pair[1], ZIndex = Z + 1, Parent = row })
		Theme.Text({ Text = st[4], Size = UDim2.new(1, -(rowH + 10), 0.5, -4), Position = UDim2.new(0, rowH + 2, 0.46, 0), XAlign = "Left",
			Max = 17, Stroke = 1.5, Color = Kit.Dark, ZIndex = Z + 1, Parent = row })
	end
	-- SOUND ON/OFF toggle (left) + MY TAG (middle, only with tags) + PLAY! (right)
	local hasTags = #TagArt.OwnedOf(TagArt.Me()) > 0
	local sbw = if hasTags then math.clamp(math.floor(c.cw * 0.3), 110, 180) else math.clamp(math.floor(c.cw * 0.34), 120, 200)
	local sb: any = nil
	local function soundLabel(): string
		return if Theme.SoundMuted() then "SOUND: OFF" else "SOUND: ON"
	end
	sb = Kit.Button({ Parent = content, Name = "SoundToggle", Color = if Theme.SoundMuted() then "grey" else "blue", Text = soundLabel(), Max = 24,
		Size = UDim2.fromOffset(sbw, 58), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -8), ZIndex = Z + 1, Sound = false,
		OnClick = function()
			local nowMuted = not Theme.SoundMuted()
			if nowMuted then Theme.Sound("click") end
			Theme.SetSoundMuted(nowMuted)
			if not nowMuted then Theme.Sound("click") end
			pcall(function()
				sb:SetText(soundLabel())
				sb:SetColor(if nowMuted then "grey" else "blue")
			end)
		end })
	local tagW = 0
	if hasTags then
		tagW = sbw
		local tb: any = nil
		local function paint(choice: string)
			pcall(function()
				tb:SetText(tagButtonText(choice))
				local def = TagArt.Def(choice)
				local cols = def and def.colors
				if cols and typeof(cols[1]) == "Color3" then
					Kit.Recolor(tb, cols[1], if typeof(cols[2]) == "Color3" then cols[2] else cols[1])
				else
					Kit.Recolor(tb, Kit.Hex("8a8fa3"), Kit.Hex("4a4f5c"))
				end
			end)
		end
		tb = Kit.Button({ Parent = content, Name = "TagPick", Color = "purple", Text = tagButtonText(currentChoice()), Max = 22,
			Size = UDim2.fromOffset(tagW, 58), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10 + sbw + 10, 1, -8), ZIndex = Z + 1,
			OnClick = function()
				local opts = tagOptions()
				local i = table.find(opts, currentChoice()) or 1
				local nextChoice = opts[i % #opts + 1]
				tagChoice = nextChoice
				paint(nextChoice)
				sendTagChoice(nextChoice, api)
			end })
		paint(currentChoice())
	end
	-- MUSIC + SFX volume sliders: one slim row right above the SOUND / PLAY buttons
	-- (v13: + the EFFECTS quality button: Auto / Full / Lite / Off, Client/FxTier.luau)
	local FxTier: any = nil
	pcall(function()
		FxTier = require(script.Parent.Parent:WaitForChild("FxTier", 2)) :: any
	end)
	local fxw = if FxTier then math.clamp(math.floor(c.cw * 0.26), 96, 200) else -10
	local sw = math.floor((c.cw - 40 - fxw) / 2)
	if FxTier then
		local fb: any = nil
		fb = Kit.Button({ Parent = content, Name = "FxQuality", Color = "purple", Text = FxTier.Label(), Max = 16,
			Size = UDim2.fromOffset(fxw, SLIDER_H), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -74), ZIndex = Z + 1,
			OnClick = function()
				FxTier.Cycle()
				pcall(function()
					fb:SetText(FxTier.Label())
				end)
			end })
	end
	volumeSlider(content, "MUSIC", "Music", UDim2.new(0, 10, 1, -74), UDim2.fromOffset(sw, SLIDER_H), "purple")
	volumeSlider(content, "SFX", "SFX", UDim2.new(0, 20 + sw, 1, -74), UDim2.fromOffset(sw, SLIDER_H), "blue")
	local playOff = sbw + 30 + (if hasTags then tagW + 10 else 0)
	Kit.Button({ Parent = content, Name = "Play", Color = "green", Text = "PLAY!", Max = 34, Size = UDim2.new(1, -playOff, 0, 58),
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -8), ZIndex = Z + 1, OnClick = function() api.Close() end })
	return nil
end

return M
