-- Snipe for Monsters :: ADMIN panel (v10). Opened by the crown ADMIN button (HUD, right column, admins only) or F2.
-- Tabs: PLAYERS (pick / kick / reset) · GIVE (cash, range, Lucky Snipes, dice, eggs, a specific monster, game passes)
--       · LUCK (server luck multiplier + duration, this server or all servers) · BROADCAST (filtered message banner)
--       · SERVER (uptime, players, weather events, admin activity log)
--       · TAGS (v11: give / remove player tags like DEV, MOD, OG for online or offline players, pick the shown tag).
-- Everything goes through the AdminRF remote; the SERVER (AdminService) decides who is an admin and re-validates
-- every argument, so nothing here is trusted. The client only shows the button when the server set the player
-- attribute SFM_Admin. Also owns the SERVER LUCK HUD banner every player sees (ReplicatedStorage attributes
-- SFM_ServerLuck / SFM_ServerLuckEnd / SFM_ServerLuckGlobal) and the big ANNOUNCEMENT banner art (M.Banner, used
-- by Popups for Announce kind "admin").
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Art = require(script.Parent:WaitForChild("ShopArt"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local TagArt = require(script.Parent:WaitForChild("TagArt"))

local Config: any = Kit.Config
local New = Theme.New
local hex = Kit.Hex
local INK = Kit.Ink
local WHITE = Color3.new(1, 1, 1)

local M = {}
local Z = 4
local SB = 8 -- scrollbar
local PAD = 6
local INFO_EVERY = 4 -- seconds between automatic server-info refreshes while the panel is open
local MSG_MAX = 200

local COL = {
	green = { hex("7df25f"), hex("25a93a") },
	red = { hex("ff7a7a"), hex("d42a2a") },
	darkred = { hex("c4404f"), hex("7a1622") },
	gold = { hex("ffe46b"), hex("f2a516") },
	blue = { hex("6cc8ff"), hex("2a7ee8") },
	purple = { hex("c58bff"), hex("7a35e0") },
	pink = { hex("ff8fd0"), hex("e0369a") },
	orange = { hex("ffb648"), hex("ec6a12") },
	teal = { hex("6ff5d0"), hex("1aa58a") },
	dark = { hex("4a4f5c"), hex("2a2d36") },
}

local TABS = {
	{ id = "players", text = "PLAYERS", cols = COL.blue },
	{ id = "give", text = "GIVE", cols = COL.gold },
	{ id = "luck", text = "LUCK", cols = COL.green },
	{ id = "broadcast", text = "BROADCAST", cols = COL.orange },
	{ id = "server", text = "SERVER", cols = COL.purple },
	{ id = "tags", text = "TAGS", cols = COL.pink },
}

-- persistent panel state (survives rebuilds / closing)
local S = {
	tab = "players",
	selected = {} :: { [number]: boolean },
	targetMode = "me", -- "me" | "all" | "selected" | "name"
	targetName = "",
	playerSearch = "",
	info = nil :: any,
	infoAt = -100,
	fetching = false,
	log = {} :: { string },
	cashText = "1M",
	rangeText = "10K",
	luckyText = "10",
	dice = 2,
	diceAmt = 1,
	egg = "Scaled",
	eggAmt = 1,
	petSearch = "",
	petBiome = 1,
	petS = 1,
	petZ = 1,
	petM = 1,
	petAmt = 1,
	luckText = "10",
	luckMinText = "15",
	luckScope = "server",
	msgText = "",
	msgScope = "server",
	busy = {} :: { [string]: boolean },
	tagQuery = "",
	tagView = nil :: any, -- last TagLookup / TagSet / TagShow result (server data)
}

local view: any = nil -- { c, api, content, body, scroll, live = {}, onInfo }
local TS = 0 -- extra text size on small screens (set per build, like the shop)
local invoker: ((string, any) -> any)? = nil
local ctxRef: any = nil

----------------------------------------------------------------------------
-- utils
----------------------------------------------------------------------------
local function textW(text: string, size: number): number
	local ok, v = pcall(function()
		return TextService:GetTextSize(text, size, Theme.Font, Vector2.new(100000, 1000))
	end)
	if ok and typeof(v) == "Vector2" then return v.X end
	return #text * size * 0.6
end

local function fitSize(text: string, maxSize: number, minSize: number, avail: number): number
	local s = maxSize
	while s > minSize and textW(text, s) > avail do s -= 1 end
	return s
end

local function clip(text: string, size: number, avail: number): string
	if textW(text, size) <= avail then return text end
	local out = text
	while #out > 1 and textW(out .. "...", size) > avail do
		out = string.sub(out, 1, #out - 1)
	end
	return out .. "..."
end

local SUFFIX: { [string]: number } = { k = 1e3, m = 1e6, b = 1e9, t = 1e12, qa = 1e15, qi = 1e18, sx = 1e21, sp = 1e24, oc = 1e27, no = 1e30, dc = 1e33 }

-- "5M" / "2.5qa" / "1e15" / "-3k" / "1,000" -> number (nil if invalid)
function M.ParseAmount(text: string?): number?
	local s = string.lower((string.gsub(tostring(text or ""), "[%s,_%$]", "")))
	s = string.gsub(s, "^x", "")
	if s == "" then return nil end
	local num, suf = string.match(s, "^([%+%-]?%d*%.?%d+e?[%+%-]?%d*)(%a*)$")
	if not num then return nil end
	local n = tonumber(num)
	if not n then return nil end
	if suf ~= "" then
		local mul = SUFFIX[suf]
		if not mul then return nil end
		n *= mul
	end
	if n ~= n or n == math.huge or n == -math.huge then return nil end
	return n
end
local parse = M.ParseAmount

local function fmt(n: number): string
	return Kit.Fmt(n)
end

local function localPlayer(): Player?
	return Players.LocalPlayer
end

function M.IsAdmin(): boolean
	local lp = localPlayer()
	return lp ~= nil and lp:GetAttribute("SFM_Admin") == true
end

-- server luck currently running (ReplicatedStorage attributes set by the server)
local function luckNow(): (number, number, boolean)
	local m = tonumber(ReplicatedStorage:GetAttribute("SFM_ServerLuck")) or 1
	local e = tonumber(ReplicatedStorage:GetAttribute("SFM_ServerLuckEnd")) or 0
	local g = ReplicatedStorage:GetAttribute("SFM_ServerLuckGlobal") == true
	if m > 1 and e > Kit.Now() then
		return m, e, g
	end
	return 1, 0, false
end

----------------------------------------------------------------------------
-- remote
----------------------------------------------------------------------------
-- test hook (GUI renderer): fn(cmd, args) -> result table
function M.SetInvoker(fn: ((string, any) -> any)?)
	invoker = fn
end

local function call(cmd: string, args: any, cb: ((any) -> ())?)
	task.spawn(function()
		local ok, res = pcall(function()
			if invoker then
				return (invoker :: any)(cmd, args)
			end
			local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net")) :: any
			return Net.Get("AdminRF"):InvokeServer(cmd, args)
		end)
		if not ok or type(res) ~= "table" then
			if not ok then warn("[ADMIN] " .. cmd .. " failed: " .. tostring(res)) end
			res = { ok = false, msg = "No answer from the server." }
		end
		if cb then
			local ok2, err = pcall(cb, res)
			if not ok2 then warn("[ADMIN] callback error: " .. tostring(err)) end
		end
	end)
end

local function toast(text: string, good: boolean)
	if view and view.api then
		view.api.Toast(text, if good then Theme.OkGreen else Theme.FailRed)
	end
end

local renderTab: () -> () -- forward

local function fetchInfo(force: boolean?)
	if S.fetching then return end
	if not force and os.clock() - S.infoAt < INFO_EVERY then return end
	S.fetching = true
	call("Info", nil, function(res)
		S.fetching = false
		S.infoAt = os.clock()
		if res.ok and type(res.data) == "table" then
			S.info = res.data
			if type(res.data.log) == "table" then
				S.log = table.clone(res.data.log)
			end
			-- forget selections of players who left
			local present = {}
			for _, r in ipairs(res.data.players or {}) do present[r.userId] = true end
			for id in pairs(S.selected) do
				if not present[id] then S.selected[id] = nil end
			end
			if view and view.onInfo and view.c.alive then
				local ok, err = pcall(view.onInfo)
				if not ok then warn("[ADMIN] refresh error: " .. tostring(err)) end
			end
		end
	end)
end

-- run an admin command with a busy guard, toast + sound, then refresh the server info
local function run(cmd: string, args: any, onOk: ((any) -> ())?)
	local key = cmd
	if S.busy[key] then return end
	S.busy[key] = true
	call(cmd, args, function(res)
		S.busy[key] = nil
		local good = res.ok == true
		if res.msg and res.msg ~= "" then
			toast(tostring(res.msg), good)
		end
		Theme.Sound(if good then "buy" else "err")
		if good and onOk then onOk(res) end
		fetchInfo(true)
	end)
end

----------------------------------------------------------------------------
-- art
----------------------------------------------------------------------------
-- gold crown (frames only)
function M.Crown(parent: Instance, size: number, pos: UDim2?, anchor: Vector2?, z: number): Frame
	local cv = Art.Canvas(parent, size, pos, anchor or Vector2.new(0.5, 0.5), z, "Crown")
	Art.Blob(cv, size, {
		{ 50, 70, 80, 24, 0.25 },
		{ 50, 56, 72, 28, 0.1 },
		{ 18, 40, 20, 20, 0.15, 45 },
		{ 50, 30, 24, 24, 0.15, 45 },
		{ 82, 40, 20, 20, 0.15, 45 },
	}, z, { Top = hex("fff3a0"), Bottom = hex("f2a516"), Ink = math.max(1.6, size * 0.06) })
	local st = math.max(1, size * 0.03)
	Art.Box(cv, 18, 25, 13, 13, z + 3, { Top = hex("fff7c0"), Bottom = hex("f2b030"), R = 0.5, Stroke = st })
	Art.Box(cv, 50, 12, 14, 14, z + 3, { Top = hex("fff7c0"), Bottom = hex("f2b030"), R = 0.5, Stroke = st })
	Art.Box(cv, 82, 25, 13, 13, z + 3, { Top = hex("fff7c0"), Bottom = hex("f2b030"), R = 0.5, Stroke = st })
	Art.Box(cv, 50, 70, 15, 15, z + 3, { Top = hex("ff7a8a"), Bottom = hex("d4143a"), R = 0.5, Stroke = st })
	Art.Box(cv, 27, 70, 10, 10, z + 3, { Top = hex("8fd8ff"), Bottom = hex("2a7ee8"), R = 0.5, Stroke = st })
	Art.Box(cv, 73, 70, 10, 10, z + 3, { Top = hex("8fd8ff"), Bottom = hex("2a7ee8"), R = 0.5, Stroke = st })
	Art.Box(cv, 32, 53, 6, 14, z + 3, { Color = WHITE, T = 0.4, R = 0.5, Rot = 15 })
	return cv
end
local crown = M.Crown

-- glossy button with a centred label (fits the text into the button width)
local function button(parent: Instance, o: { [string]: any }): any
	local size: UDim2 = o.Size
	local ts = o.TextSize or 20
	if size.X.Scale == 0 then
		ts = fitSize(tostring(o.Text), ts, 9, size.X.Offset - 14)
	end
	return Art.PriceButton({ Parent = parent, Name = o.Name or "Button", Text = tostring(o.Text), Size = size, Position = o.Position,
		AnchorPoint = o.Anchor, ZIndex = o.Z or (Z + 6), TextSize = ts, Colors = o.Colors or COL.green, OnClick = o.OnClick,
		Sound = o.Sound, Radius = o.Radius or 10, LayoutOrder = o.Order })
end

-- row(s) of equal chips inside `parent` from (x, y) over `w`. items = { { text, selected, onClick, cols? } }.
-- Returns the height used.
local function chipRows(parent: Instance, x: number, y: number, w: number, items: { any }, h: number, minW: number, z: number, ts: number?): number
	local gap = 6
	local n = #items
	if n == 0 then return 0 end
	local perRow = math.max(1, math.min(n, math.floor((w + gap) / (minW + gap))))
	local rows = math.ceil(n / perRow)
	perRow = math.ceil(n / rows)
	local cw = math.floor((w - gap * (perRow - 1)) / perRow)
	for i, it in ipairs(items) do
		local r = (i - 1) // perRow
		local c = (i - 1) % perRow
		local cols = if it[2] then (it[4] or COL.purple) else COL.dark
		local b = button(parent, { Name = "Chip", Text = it[1], Size = UDim2.fromOffset(cw, h), Position = UDim2.fromOffset(x + c * (cw + gap), y + r * (h + gap + 4)),
			Colors = cols, TextSize = (ts or 16) + TS, Z = z, Radius = 8, OnClick = it[3] })
		if it[2] then
			local ring = New("Frame", { Name = "SelRing", BackgroundTransparency = 1, Size = UDim2.new(1, 6, 1, 6), Position = UDim2.fromOffset(-3, -3),
				ZIndex = z, Parent = b.Holder })
			New("UICorner", { CornerRadius = UDim.new(0, 11), Parent = ring })
			local rs = Theme.Stroke(ring, 2, WHITE, true)
			rs.Transparency = 0.2
		end
	end
	return rows * h + (rows - 1) * (gap + 4)
end

-- dark text input
local function input(parent: Instance, o: { [string]: any }): TextBox
	local multi = o.Multi == true
	local box = New("TextBox", {
		Name = o.Name or "Input",
		BackgroundColor3 = hex("15161c"),
		BorderSizePixel = 0,
		Size = o.Size,
		Position = o.Position or UDim2.new(),
		AnchorPoint = o.Anchor or Vector2.zero,
		Font = Theme.Font,
		Text = o.Text or "",
		PlaceholderText = o.Placeholder or "",
		PlaceholderColor3 = hex("7d8596"),
		TextColor3 = WHITE,
		TextScaled = not multi,
		TextSize = o.TextSize or 20,
		TextWrapped = multi,
		MultiLine = multi,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = if multi then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center,
		ClearTextOnFocus = false,
		ZIndex = o.Z or (Z + 6),
		Parent = parent,
	})
	Theme.Corner(box, 10)
	Theme.Stroke(box, 3, INK, true)
	if not multi then
		New("UITextSizeConstraint", { MaxTextSize = o.Max or 20, MinTextSize = 8, Parent = box })
	end
	New("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, if multi then 10 else 7),
		PaddingBottom = UDim.new(0, if multi then 10 else 7), Parent = box })
	local maxLen = o.MaxLen
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local t = box.Text
		if maxLen then
			local n = utf8.len(t)
			if n and n > maxLen then
				local cut = utf8.offset(t, maxLen + 1)
				if cut then
					box.Text = string.sub(t, 1, cut - 1)
					return
				end
			end
		end
		if o.OnChange then o.OnChange(box.Text) end
	end)
	box.FocusLost:Connect(function(enter)
		if enter and o.OnEnter then o.OnEnter(box.Text) end
	end)
	return box
end

-- section banner (shop style) with an icon
local SECTION_ICON = {
	money = function(cv, size, z) Art.BillStack(cv, 50, 52, 84, 3, z, size) end,
	range = function(cv, size, z) Art.Target(cv, 50, 50, 84, z, size) end,
	lucky = function(cv, size, z) Art.Clover(cv, 50, 50, 92, z, size, 0) end,
	dice = function(cv, size, z) Art.Die(cv, 2, size * 0.82, UDim2.fromScale(0.5, 0.5), nil, z, -8, 5) end,
	egg = function(cv, size, z) Art.Egg(cv, size * 0.92, UDim2.fromScale(0.5, 0.5), nil, z, "Scaled") end,
	passes = function(cv, size, z) Art.X2(cv, 50, 50, 80, z, size) end,
	crown = function(cv, size, z) crown(cv, size * 0.9, UDim2.fromScale(0.5, 0.52), nil, z) end,
}
local PAL = {
	money = Art.Pal.money, range = Art.Pal.range, lucky = Art.Pal.lucky, dice = Art.Pal.dice, egg = Art.Pal.egg, passes = Art.Pal.passes,
	gold = Art.Pal.gold, codes = Art.Pal.codes,
	monster = { hex("ff8fd0"), hex("c42a8a"), hex("7a1456") },
	admin = { hex("b682ff"), hex("5a22c8"), hex("2e0f6e") },
}

local function section(scroll: Instance, title: string, pal: { Color3 }, icon: string?, order: number)
	Art.Section(scroll, title, pal, order, Z, if icon then SECTION_ICON[icon] else nil)
end

-- glossy dark card in the scroll; returns body, holder
local function card(scroll: Instance, h: number, order: number, top: Color3?, bottom: Color3?): (Frame, Frame)
	local body, holder = Art.CardShell(scroll, UDim2.new(1, 0, 0, h), nil, Z, { Top = top or hex("3e3a58"), Bottom = bottom or hex("24212f"),
		Rays = false, Hover = false, Order = order, Radius = 14 })
	return body, holder
end

local function label(parent: Instance, text: string, x: number, y: number, w: number, h: number, o: { [string]: any }?): TextLabel
	local op = o or {}
	return Theme.Text({ Name = op.Name or "Label", Text = text, Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, y),
		AnchorPoint = op.Anchor, XAlign = op.XAlign or "Left", YAlign = op.YAlign, Max = (op.Max or 20) + TS, Stroke = op.Stroke or 2.5,
		Color = op.Color, ZIndex = op.Z or (Z + 6), Parent = parent })
end

local function makeScroll(parent: Instance, y: number): ScrollingFrame
	local sf = New("ScrollingFrame", {
		Name = "Scroll", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 1, -y),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = SB, ScrollBarImageColor3 = hex("c9b4ff"), ScrollBarImageTransparency = 0.1,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar, ZIndex = Z, Parent = parent,
	})
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = sf })
	New("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 16), PaddingLeft = UDim.new(0, PAD), PaddingRight = UDim.new(0, PAD), Parent = sf })
	return sf
end

----------------------------------------------------------------------------
-- big ANNOUNCEMENT banner (Popups kind "admin" + BROADCAST preview). Returns the holder (w x height).
----------------------------------------------------------------------------
function M.Banner(parent: Instance?, text: string, w: number, z: number): Frame
	local ts = 24
	local tw = w - 44
	local single = textW(text, ts)
	local lines = math.clamp(math.ceil(single * 1.06 / math.max(1, tw)), 1, 6)
	local th = lines * math.floor(ts * 1.2)
	local bodyH = th + 50
	local f = New("Frame", { Name = "AdminBanner", BackgroundTransparency = 1, Size = UDim2.fromOffset(w, bodyH + 16), ZIndex = z })
	local shadow = New("Frame", { Name = "Shadow", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, bodyH), ZIndex = z, Parent = f })
	New("UICorner", { CornerRadius = UDim.new(0, 16), Parent = shadow })
	local body = New("Frame", { Name = "Body", BackgroundColor3 = WHITE, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 16),
		Size = UDim2.new(1, 0, 0, bodyH), ZIndex = z + 1, Parent = f })
	New("UICorner", { CornerRadius = UDim.new(0, 16), Parent = body })
	Theme.Stroke(body, 4, INK, true)
	New("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, hex("4a2a8a")),
		ColorSequenceKeypoint.new(0.55, hex("2a1856")),
		ColorSequenceKeypoint.new(1, hex("170d33")),
	}), Parent = body })
	-- gold inner rim
	local rim = New("Frame", { Name = "Rim", BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ZIndex = z + 2, Parent = body })
	New("UICorner", { CornerRadius = UDim.new(0, 13), Parent = rim })
	local rs = Theme.Stroke(rim, 2.5, hex("ffd84a"), true)
	rs.Transparency = 0.15
	Art.Gloss(body, z + 2, UDim.new(0, 16), 0.4, 0.8)
	Art.Rays(body, z + 1, nil, { Alpha = 0.92, CY = 0.0, Count = 12, GlowAlpha = 0.85, GlowColor = hex("ffd84a") })
	-- ribbon
	local rw = 236
	local rib = New("Frame", { Name = "Ribbon", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 10, 0, 16), Size = UDim2.fromOffset(rw, 32), ZIndex = z + 4, Parent = f })
	New("UICorner", { CornerRadius = UDim.new(0, 10), Parent = rib })
	Theme.Stroke(rib, 3, INK, true)
	New("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, hex("fff07a")),
		ColorSequenceKeypoint.new(0.5, hex("ffc93a")),
		ColorSequenceKeypoint.new(0.52, hex("f8b020")),
		ColorSequenceKeypoint.new(1, hex("e98a10")),
	}), Parent = rib })
	Art.Gloss(rib, z + 4, UDim.new(0, 10), 0.45, 0.55)
	Theme.Text({ Name = "Head", Text = "ANNOUNCEMENT", Size = UDim2.new(1, -40, 1, -8), Position = UDim2.new(0.5, 14, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
		Max = 20, Stroke = 2.5, ZIndex = z + 6, Parent = rib })
	crown(f, 46, UDim2.new(0.5, 10 - rw / 2 + 6, 0, 10), Vector2.new(0.5, 0.5), z + 7).Rotation = -12
	Art.Sparkle(f, 14, UDim2.new(0.5, 10 + rw / 2 + 14, 0, 8), z + 7, hex("fff3a0"), 10)
	Art.Sparkle(f, 9, UDim2.new(0.5, 10 + rw / 2 + 30, 0, 24), z + 7, WHITE, 0)
	local t = Theme.Text({ Name = "Message", Text = text, Size = UDim2.new(1, -44, 0, th), Position = UDim2.new(0.5, 0, 0, 16 + 32),
		AnchorPoint = Vector2.new(0.5, 0), Max = ts, Stroke = 3, ZIndex = z + 6, Parent = f })
	t.TextWrapped = true
	if parent then f.Parent = parent end
	return f
end

----------------------------------------------------------------------------
-- confirmation dialog (inside the window)
----------------------------------------------------------------------------
local function confirm(title: string, text: string, yesText: string, yesCols: { Color3 }, onYes: () -> ())
	if not view or not view.c or not view.c.win then return end
	local main = view.c.win.Main
	local old = main:FindFirstChild("Confirm")
	if old then old:Destroy() end
	local dim = New("TextButton", { Name = "Confirm", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35,
		BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 60, Parent = main })
	New("UICorner", { CornerRadius = UDim.new(0, 18), Parent = dim })
	local w = math.min(440, (view.c.w or 600) - 40)
	local h = 210
	local body, holder = Art.CardShell(dim, UDim2.fromOffset(w, h), UDim2.fromScale(0.5, 0.5), 61, { Anchor = Vector2.new(0.5, 0.5),
		Top = hex("4a2f6e"), Bottom = hex("221836"), Rays = false, Hover = false, Radius = 16, Stroke = 4 })
	Theme.Text({ Name = "Title", Text = title, Size = UDim2.new(1, -30, 0, 34), Position = UDim2.new(0.5, 0, 0, 14), AnchorPoint = Vector2.new(0.5, 0),
		Max = 28, Stroke = 3.5, Color = hex("ffe066"), ZIndex = 70, Parent = body })
	local t = Theme.Text({ Name = "Text", Text = text, Size = UDim2.new(1, -36, 0, 72), Position = UDim2.new(0.5, 0, 0, 52), AnchorPoint = Vector2.new(0.5, 0),
		Max = 19, Stroke = 2.5, ZIndex = 70, Parent = body })
	t.TextWrapped = true
	local bw = math.floor((w - 48) / 2)
	local function close()
		if dim.Parent then dim:Destroy() end
	end
	button(body, { Name = "Cancel", Text = "CANCEL", Size = UDim2.fromOffset(bw, 46), Position = UDim2.new(0, 16, 1, -64), Colors = COL.dark, Z = 70,
		TextSize = 21, OnClick = close })
	button(body, { Name = "Yes", Text = yesText, Size = UDim2.fromOffset(bw, 46), Position = UDim2.new(1, -16 - bw, 1, -64), Colors = yesCols, Z = 70,
		TextSize = 21, OnClick = function()
			close()
			onYes()
		end })
	Theme.Pop(holder, 0.25, 0.7)
end

----------------------------------------------------------------------------
-- target helpers (GIVE)
----------------------------------------------------------------------------
local function infoPlayers(): { any }
	return if S.info and type(S.info.players) == "table" then S.info.players else {}
end

local function selectedIds(): { number }
	local out = {}
	for _, r in ipairs(infoPlayers()) do
		if S.selected[r.userId] then table.insert(out, r.userId) end
	end
	return out
end

local function targetArg(): any?
	if S.targetMode == "all" then return "all" end
	if S.targetMode == "me" then return "me" end
	if S.targetMode == "name" then
		local n = string.match(S.targetName, "^%s*(.-)%s*$") or ""
		if n == "" then return nil end
		return n
	end
	local ids = selectedIds()
	if #ids == 0 then return nil end
	return ids
end

local function targetDesc(): string
	if S.targetMode == "all" then return "ALL PLAYERS (" .. #infoPlayers() .. ")" end
	if S.targetMode == "me" then return "YOU" end
	if S.targetMode == "name" then return "\"" .. S.targetName .. "\"" end
	local names = {}
	for _, r in ipairs(infoPlayers()) do
		if S.selected[r.userId] then table.insert(names, tostring(r.display)) end
	end
	if #names == 0 then return "nobody selected" end
	if #names <= 2 then return table.concat(names, ", ") end
	return names[1] .. ", " .. names[2] .. " +" .. (#names - 2)
end

local function give(args: { [string]: any })
	local t = targetArg()
	if t == nil then
		toast(if S.targetMode == "name" then "Type a player name first." else "Select players in PLAYERS (or pick ME / ALL).", false)
		Theme.Sound("err")
		return
	end
	args.target = t
	run("Give", args)
end

----------------------------------------------------------------------------
-- tab: PLAYERS
----------------------------------------------------------------------------
local function avatar(parent: Instance, userId: number, name: string, size: number, x: number, y: number, z: number)
	local hue = (userId % 360) / 360
	local circ = New("Frame", { Name = "Avatar", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(x, y),
		ZIndex = z, Parent = parent })
	New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = circ })
	Theme.Stroke(circ, 2.5, INK, true)
	New("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHSV(hue, 0.45, 1), Color3.fromHSV(hue, 0.75, 0.75)), Parent = circ })
	Theme.Text({ Text = string.upper(string.sub(name, 1, 1)), Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		Max = 40, Stroke = 2.5, ZIndex = z + 1, Parent = circ })
	if userId > 0 then
		local img = New("ImageLabel", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 2,
			Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(userId) .. "&w=150&h=150", Parent = circ })
		New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = img })
	end
	return circ
end

local function buildPlayers(body: Frame, cw: number)
	-- top bar: search + ALL / NONE / REFRESH
	local bar = New("Frame", { Name = "Bar", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), ZIndex = Z, Parent = body })
	local bw = if cw >= 640 then 100 else 82
	local sw = cw - 3 * (bw + 8) - 4
	local list: ScrollingFrame
	local function rebuild()
		for _, ch in ipairs(list:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		local iw = cw - SB - 2 * PAD
		local rows = infoPlayers()
		if not S.info then
			Kit.Note(list, "Loading players...", 1, Z + 2)
			return
		end
		local q = string.lower(S.playerSearch)
		local n = 0
		local me = tonumber(S.info.me) or 0
		for _, r in ipairs(rows) do
			local dn, un = tostring(r.display), tostring(r.name)
			if q == "" or string.find(string.lower(dn), q, 1, true) or string.find(string.lower(un), q, 1, true) then
				n += 1
				local sel = S.selected[r.userId] == true
				local rh = 70
				local b, holder = card(list, rh, n, if sel then hex("7a4fd6") else hex("3e3a58"), if sel then hex("3d1f8a") else hex("24212f"))
				local _ = holder
				-- whole row toggles the selection
				local hit = New("TextButton", { Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 5, Parent = b })
				hit.Activated:Connect(function()
					S.selected[r.userId] = if S.selected[r.userId] then nil else true
					if next(S.selected) then
						S.targetMode = "selected"
						S.targetName = ""
					elseif S.targetMode == "selected" then
						S.targetMode = "me"
					end
					Theme.Sound("tab")
					rebuild()
				end)
				-- checkbox
				local cb = New("Frame", { Name = "Check", BackgroundColor3 = if sel then hex("5fe05a") else hex("15161c"), BorderSizePixel = 0,
					Size = UDim2.fromOffset(26, 26), Position = UDim2.new(0, 12, 0.5, -13), ZIndex = Z + 6, Parent = b })
				New("UICorner", { CornerRadius = UDim.new(0, 7), Parent = cb })
				Theme.Stroke(cb, 2.5, INK, true)
				if sel then
					-- check mark from two bars
					Kit.Box(cb, UDim2.fromOffset(4, 9), UDim2.fromOffset(8, 15), Z + 7, { Radius = 2, Color = WHITE, Rotation = -45, Anchor = Vector2.new(0.5, 0.5) })
					Kit.Box(cb, UDim2.fromOffset(4, 16), UDim2.fromOffset(15, 12), Z + 7, { Radius = 2, Color = WHITE, Rotation = 40, Anchor = Vector2.new(0.5, 0.5) })
				end
				avatar(b, r.userId, dn, 48, 46, 11, Z + 6)
				-- names
				local right = 96 + 128 + 14
				local nameW = math.max(80, iw - 104 - right)
				local nm = label(b, clip(dn, 22, nameW - 60), 104, 8, nameW, 26, { Max = 22, Stroke = 3 })
				local tagX = 104 + math.min(nameW - 56, textW(nm.Text, 22) + 8)
				if r.admin then
					local tg = Widgets.Tag({ Text = "ADMIN", Color = hex("ffc21a"), Height = 20, Width = 58, Position = UDim2.fromOffset(tagX, 11), ZIndex = Z + 6 })
					tg.Parent = b
				elseif r.userId == me then
					local tg = Widgets.Tag({ Text = "YOU", Color = hex("3aa0ff"), Height = 20, Width = 46, Position = UDim2.fromOffset(tagX, 11), ZIndex = Z + 6 })
					tg.Parent = b
				end
				local sub = "@" .. un .. "  ·  PLOT " .. tostring(r.plot or "?") .. "  ·  " .. tostring(r.pen or 0) .. "/" .. tostring(r.cap or 0) .. " PEN"
				label(b, clip(sub, 14, nameW), 104, 36, nameW, 18, { Max = 14, Stroke = 2, Color = hex("c9c2e6") })
				-- stats
				local sx = iw - right + 6
				label(b, Kit.Money(tonumber(r.cash) or 0), sx, 10, 124, 24, { Max = 20, Stroke = 2.5, Color = Theme.HudCash, XAlign = "Right" })
				label(b, Kit.Fmt(tonumber(r.range) or 0) .. " RANGE", sx, 36, 124, 20, { Max = 16, Stroke = 2.5, Color = Theme.HudRed, XAlign = "Right" })
				-- KICK / RESET
				local uid, dname = r.userId, dn
				button(b, { Name = "Kick", Text = "KICK", Size = UDim2.fromOffset(84, 26), Position = UDim2.new(1, -94, 0, 8), Colors = COL.red, Z = Z + 8,
					TextSize = 16, Radius = 8, OnClick = function()
						confirm("KICK " .. string.upper(dname) .. "?", dname .. " will be removed from this server (they can rejoin).", "KICK", COL.red, function()
							run("Kick", { userId = uid })
						end)
					end })
				button(b, { Name = "Reset", Text = "RESET", Size = UDim2.fromOffset(84, 26), Position = UDim2.new(1, -94, 0, 38), Colors = COL.darkred, Z = Z + 8,
					TextSize = 16, Radius = 8, OnClick = function()
						confirm("RESET " .. string.upper(dname) .. "?", "This wipes ALL of " .. dname .. "'s progress (cash, range, monsters, guns, eggs). It cannot be undone!",
							"YES, RESET", COL.red, function()
								run("Reset", { userId = uid, confirm = "RESET" })
							end)
					end })
			end
		end
		if n == 0 then
			Kit.Note(list, if q ~= "" then "No player matches \"" .. S.playerSearch .. "\"." else "No players loaded yet.", 1, Z + 2)
		end
		local selN = #selectedIds()
		Kit.Note(list, if selN > 0 then selN .. " selected - open GIVE to send them things." else "Tap players to select them for GIVE.", n + 1, Z + 2, 24)
	end
	input(bar, { Name = "Search", Size = UDim2.fromOffset(sw, 38), Position = UDim2.fromOffset(0, 1), Placeholder = "Search players...", Text = S.playerSearch,
		Max = 18, MaxLen = 30, OnChange = function(t)
			S.playerSearch = t
			if list then rebuild() end
		end })
	button(bar, { Name = "All", Text = "ALL", Size = UDim2.fromOffset(bw, 36), Position = UDim2.fromOffset(sw + 8, 1), Colors = COL.purple, TextSize = 17, OnClick = function()
		for _, r in ipairs(infoPlayers()) do S.selected[r.userId] = true end
		if next(S.selected) then
			S.targetMode = "selected"
			S.targetName = ""
		end
		rebuild()
	end })
	button(bar, { Name = "None", Text = "NONE", Size = UDim2.fromOffset(bw, 36), Position = UDim2.fromOffset(sw + 8 + bw + 8, 1), Colors = COL.dark, TextSize = 17, OnClick = function()
		table.clear(S.selected)
		if S.targetMode == "selected" then S.targetMode = "me" end
		rebuild()
	end })
	button(bar, { Name = "Refresh", Text = "REFRESH", Size = UDim2.fromOffset(bw, 36), Position = UDim2.fromOffset(sw + 8 + 2 * (bw + 8), 1), Colors = COL.blue, TextSize = 17,
		OnClick = function() fetchInfo(true) end })
	list = makeScroll(body, 48)
	view.scroll = list
	view.onInfo = rebuild
	rebuild()
end

----------------------------------------------------------------------------
-- tab: GIVE
----------------------------------------------------------------------------
local function amountCard(scroll: Instance, order: number, iw: number, o: { [string]: any })
	-- o: iconKind, title, hint, placeholder, get(), set(t), chips { {label, value} }, onGive(n), colors
	local b, holder = card(scroll, 140, order)
	local icon = Art.ProductIcon(b, o.iconKind, 1, 70, UDim2.fromOffset(46, 62), Z + 6)
	local _ = icon
	local x0 = 92
	local w = iw - x0 - 14
	label(b, o.title, x0, 10, w - 150, 26, { Max = 24, Stroke = 3 })
	label(b, o.hint, x0, 36, w, 16, { Max = 14, Stroke = 2, Color = hex("c9c2e6") })
	local gw = 128
	local box = input(b, { Name = "Amount", Size = UDim2.fromOffset(w - gw - 10, 40), Position = UDim2.fromOffset(x0, 58), Text = o.get(), Placeholder = o.placeholder or "amount",
		Max = 22, MaxLen = 24, OnChange = o.set })
	button(b, { Name = "Give", Text = "GIVE", Size = UDim2.fromOffset(gw, 40), Position = UDim2.fromOffset(x0 + w - gw, 58), Colors = o.colors or COL.green, TextSize = 22,
		OnClick = function()
			local n = parse(box.Text)
			if not n or n == 0 then
				toast("Enter an amount like 5M, 2.5B or 1e15.", false)
				Theme.Sound("err")
				return
			end
			o.onGive(n)
		end })
	-- quick-amount chips fill the box (the box shows the value, so no selection ring)
	local items = {}
	for _, ch in ipairs(o.chips) do
		table.insert(items, { ch[1], false, function()
			o.set(ch[1])
			box.Text = ch[1]
		end })
	end
	local h = chipRows(b, x0, 106, w, items, 28, 58, Z + 6, 15)
	holder.Size = UDim2.new(1, 0, 0, 106 + h + 12)
end

local function buildGive(body: Frame, cw: number)
	-- target strip
	local strip, sholder = Art.CardShell(body, UDim2.new(1, 0, 0, 50), nil, Z, { Top = hex("4a2f6e"), Bottom = hex("2a1d42"), Rays = false, Hover = false, Radius = 12 })
	local _ = sholder
	label(strip, "TO:", 12, 12, 40, 26, { Max = 20, Stroke = 3, Color = hex("ffe066") })
	local selN = #selectedIds()
	local chipW = { 58, 58, 118 }
	local x = 52
	local modes = { { "ME", "me" }, { "ALL", "all" }, { "SELECTED (" .. selN .. ")", "selected" } }
	local selBtn: any = nil
	for i, md in ipairs(modes) do
		local on = S.targetMode == md[2]
		local b = button(strip, { Name = "Target", Text = md[1], Size = UDim2.fromOffset(chipW[i], 32), Position = UDim2.fromOffset(x, 9),
			Colors = if on then COL.gold else COL.dark, TextSize = 16, Radius = 8, OnClick = function()
				if md[2] == "selected" and #selectedIds() == 0 then
					toast("Select players in the PLAYERS tab first.", false)
					Theme.Sound("err")
					return
				end
				S.targetMode = md[2]
				S.targetName = ""
				renderTab()
			end })
		if md[2] == "selected" then selBtn = b end
		x += chipW[i] + 6
	end
	local nameW = cw - x - 14
	input(strip, { Name = "TargetName", Size = UDim2.fromOffset(nameW, 32), Position = UDim2.fromOffset(x + 2, 9), Text = S.targetName,
		Placeholder = "or type a name...", Max = 16, MaxLen = 30, OnChange = function(t)
			S.targetName = t
			local trimmed = string.match(t, "^%s*(.-)%s*$") or ""
			if trimmed ~= "" then
				S.targetMode = "name"
			elseif S.targetMode == "name" then
				S.targetMode = if #selectedIds() > 0 then "selected" else "me"
			end
			if view and view.targetLabel then view.targetLabel.Text = "GIVING TO: " .. targetDesc() end
		end })
	local tl = label(body, "GIVING TO: " .. targetDesc(), 4, 54, cw - 8, 18, { Max = 15, Stroke = 2, Color = hex("ffe9a8"), XAlign = "Center" })
	view.targetLabel = tl
	view.onInfo = function()
		if tl.Parent then tl.Text = "GIVING TO: " .. targetDesc() end
		if selBtn and selBtn.Label and selBtn.Label.Parent then
			local t = "SELECTED (" .. #selectedIds() .. ")"
			selBtn.Label.Text = t
			selBtn.Label.TextSize = fitSize(t, 16, 9, chipW[3] - 14)
		end
	end

	local scroll = makeScroll(body, 76)
	view.scroll = scroll
	local iw = cw - SB - 2 * PAD
	local order = 0
	local function nextO(): number
		order += 1
		return order
	end

	-- Cash
	section(scroll, "Cash", PAL.money, "money", nextO())
	amountCard(scroll, nextO(), iw, { iconKind = "Money", title = "CASH", hint = "5M, 2.5B, 1e15... (negative removes)", placeholder = "e.g. 5M",
		get = function() return S.cashText end, set = function(t) S.cashText = t end,
		chips = { { "1K", 1e3 }, { "1M", 1e6 }, { "1B", 1e9 }, { "1T", 1e12 }, { "1Qa", 1e15 }, { "1Qi", 1e18 }, { "1Sx", 1e21 } },
		onGive = function(n) give({ kind = "cash", amount = n }) end })
	-- Range
	section(scroll, "Range", PAL.range, "range", nextO())
	amountCard(scroll, nextO(), iw, { iconKind = "Range", title = "RANGE", hint = "unlocks biomes: 25 / 750 / 3K / 15K ... 2T", placeholder = "e.g. 10K",
		chips = { { "100", 100 }, { "10K", 1e4 }, { "1M", 1e6 }, { "1B", 1e9 }, { "100B", 1e11 }, { "2T", 2e12 } },
		get = function() return S.rangeText end, set = function(t) S.rangeText = t end, colors = COL.red,
		onGive = function(n) give({ kind = "range", amount = n }) end })
	-- Lucky Snipes
	section(scroll, "Lucky Snipes", PAL.lucky, "lucky", nextO())
	amountCard(scroll, nextO(), iw, { iconKind = "Lucky", title = "LUCKY SNIPE CHARGES", hint = "each = x3 luck on one catch", placeholder = "e.g. 10",
		chips = { { "1", 1 }, { "3", 3 }, { "10", 10 }, { "50", 50 }, { "100", 100 } },
		get = function() return S.luckyText end, set = function(t) S.luckyText = t end,
		onGive = function(n)
			if n % 1 ~= 0 then
				toast("Lucky Snipes must be a whole number.", false)
				return
			end
			give({ kind = "lucky", amount = n })
		end })

	-- Dice upgrades
	section(scroll, "Dice Upgrades", PAL.dice, "dice", nextO())
	do
		local b, holder = card(scroll, 200, nextO())
		local x0 = 14
		local w = iw - 28
		label(b, "EXTRA DICE ON EVERY ROLL", x0, 10, w, 24, { Max = 20, Stroke = 3 })
		local types = {}
		for t = 2, #Config.Dice do table.insert(types, t) end
		local tw = math.floor((w - 8 * (#types - 1)) / math.max(1, #types))
		for i, t in ipairs(types) do
			local on = S.dice == t
			local tile, th = Art.CardShell(b, UDim2.fromOffset(tw, 86), UDim2.fromOffset(x0 + (i - 1) * (tw + 8), 40), Z + 6, {
				Top = if on then hex("b47bff") else hex("3b3f4c"), Bottom = if on then hex("5b24c4") else hex("23252d"), Rays = false, Hover = true, Radius = 12 })
			local _ = th
			Art.Die(tile, t, 46, UDim2.new(0.5, 0, 0, 32), nil, Z + 10, -8, 5)
			local def = Kit.DiceDef(t)
			Theme.Text({ Text = string.upper(tostring(def.name or "Dice")), Size = UDim2.new(1, -8, 0, 20), Position = UDim2.new(0.5, 0, 1, -6), AnchorPoint = Vector2.new(0.5, 1),
				Max = 16, Stroke = 2.5, Color = Kit.DiceTint[t], ZIndex = Z + 12, Parent = tile })
			local hit = New("TextButton", { Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 14, Parent = tile })
			hit.Activated:Connect(function()
				Theme.Sound("tab")
				S.dice = t
				renderTab()
			end)
		end
		local mx = tonumber(Config.DiceUpMax) or 8
		local items = {}
		for _, v in ipairs({ 1, 2, 4, mx, -1 }) do
			table.insert(items, { (if v > 0 then "+" else "") .. v .. (if v == mx then " MAX" else ""), S.diceAmt == v, function()
				S.diceAmt = v
				renderTab()
			end, COL.purple })
		end
		local gw = 150
		local ch = chipRows(b, x0, 138, w - gw - 10, items, 34, 52, Z + 6, 15)
		button(b, { Name = "Give", Text = "GIVE DICE", Size = UDim2.fromOffset(gw, 40), Position = UDim2.fromOffset(x0 + w - gw, 135), Colors = COL.purple, TextSize = 20,
			OnClick = function() give({ kind = "dice", dice = S.dice, amount = S.diceAmt }) end })
		holder.Size = UDim2.new(1, 0, 0, 138 + math.max(ch, 40) + 14)
	end

	-- Eggs
	section(scroll, "Eggs", PAL.egg, "egg", nextO())
	do
		local b, holder = card(scroll, 200, nextO())
		local x0 = 14
		local w = iw - 28
		label(b, "EGGS GO TO THE INVENTORY: PLACE THEM IN THE PEN TO OPEN", x0, 10, w, 22, { Max = 18, Stroke = 3 })
		local kinds = { "Scaled", "Rainbow" }
		local tw = math.floor((w - 8) / 2)
		for i, k in ipairs(kinds) do
			local on = S.egg == k
			local def = Config.Eggs and Config.Eggs[k] or {}
			local tile = Art.CardShell(b, UDim2.fromOffset(tw, 84), UDim2.fromOffset(x0 + (i - 1) * (tw + 8), 38), Z + 6, {
				Top = if on then hex("ffb44a") else hex("3b3f4c"), Bottom = if on then hex("c2501a") else hex("23252d"), Rays = false, Hover = true, Radius = 12 })
			Art.Egg(tile, 66, UDim2.new(0, 44, 0.5, 0), nil, Z + 10, k)
			Theme.Text({ Text = string.upper(tostring(def.name or k)), Size = UDim2.new(1, -92, 0, 26), Position = UDim2.fromOffset(84, 16), XAlign = "Left",
				Max = 21, Stroke = 3, ZIndex = Z + 12, Parent = tile })
			Theme.Text({ Text = if k == "Rainbow" then "Rainbow MASSIVE monster" else "beats their best monster", Size = UDim2.new(1, -92, 0, 18),
				Position = UDim2.fromOffset(84, 46), XAlign = "Left", Max = 14, Stroke = 2, Color = hex("ffe9d0"), ZIndex = Z + 12, Parent = tile })
			local hit = New("TextButton", { Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 14, Parent = tile })
			hit.Activated:Connect(function()
				Theme.Sound("tab")
				S.egg = k
				renderTab()
			end)
		end
		local items = {}
		for _, v in ipairs({ 1, 3, 10, 25 }) do
			table.insert(items, { "x" .. v, S.eggAmt == v, function()
				S.eggAmt = v
				renderTab()
			end, COL.orange })
		end
		local gw = 150
		local ch = chipRows(b, x0, 134, w - gw - 10, items, 34, 52, Z + 6, 16)
		button(b, { Name = "Give", Text = "GIVE EGGS", Size = UDim2.fromOffset(gw, 40), Position = UDim2.fromOffset(x0 + w - gw, 131), Colors = COL.orange, TextSize = 20,
			OnClick = function() give({ kind = "egg", egg = S.egg, amount = S.eggAmt }) end })
		holder.Size = UDim2.new(1, 0, 0, 134 + math.max(ch, 40) + 14)
	end

	-- Monster
	section(scroll, "Monster", PAL.monster, "crown", nextO())
	do
		local b, holder = card(scroll, 400, nextO())
		local x0 = 14
		local w = iw - 28
		local y = 10
		-- search + biome stepper
		local stepW = math.min(300, math.floor(w * 0.52))
		local results: Frame
		local refreshResults: () -> ()
		input(b, { Name = "Search", Size = UDim2.fromOffset(w - stepW - 10, 38), Position = UDim2.fromOffset(x0, y), Text = S.petSearch,
			Placeholder = "Search monster or biome...", Max = 18, MaxLen = 30, OnChange = function(t)
				S.petSearch = t
				if refreshResults then refreshResults() end
			end })
		local bx = x0 + w - stepW
		local biome = Config.Biomes[S.petBiome] or Config.Biomes[1]
		button(b, { Name = "Prev", Text = "<", Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(bx, y), Colors = COL.pink, TextSize = 22, OnClick = function()
			S.petBiome = (S.petBiome - 2) % #Config.Biomes + 1
			S.petSearch = ""
			renderTab()
		end })
		button(b, { Name = "Next", Text = ">", Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(bx + stepW - 38, y), Colors = COL.pink, TextSize = 22, OnClick = function()
			S.petBiome = S.petBiome % #Config.Biomes + 1
			S.petSearch = ""
			renderTab()
		end })
		local bcol = hex(tostring(biome.ground or "ffffff"))
		local _, _, bv = bcol:ToHSV()
		if bv < 0.7 then bcol = bcol:Lerp(WHITE, 0.4) end
		label(b, string.upper(biome.name) .. " (" .. S.petBiome .. ")", bx + 42, y + 4, stepW - 84, 30, { Max = 17, Stroke = 2.5, Color = bcol, XAlign = "Center" })
		y += 48
		-- results grid
		results = New("Frame", { Name = "Results", BackgroundTransparency = 1, Position = UDim2.fromOffset(x0, y), Size = UDim2.fromOffset(w, 80), ZIndex = Z + 6, Parent = b })
		local resultsH = 0
		local after: Frame -- everything under the results (moved when the result count changes)
		local function speciesList(): { number }
			local q = string.lower(string.match(S.petSearch, "^%s*(.-)%s*$") or "")
			local out = {}
			if q == "" then
				local per = Kit.SpeciesPer()
				for slot = 1, per do
					local s = Kit.SpeciesIndex(S.petBiome, slot)
					if Config.Species[s] then table.insert(out, s) end
				end
			else
				for s, sp in ipairs(Config.Species) do
					local bn = Config.Biomes[sp.biome] and Config.Biomes[sp.biome].name or ""
					if string.find(string.lower(sp.name), q, 1, true) or string.find(string.lower(bn), q, 1, true) then
						table.insert(out, s)
						if #out >= 16 then break end
					end
				end
			end
			return out
		end
		local layoutAfter: () -> ()
		refreshResults = function()
			for _, ch in ipairs(results:GetChildren()) do ch:Destroy() end
			local list = speciesList()
			local gap = 6
			local cols = math.max(2, math.min(4, math.floor((w + gap) / (150 + gap))))
			local tw = math.floor((w - gap * (cols - 1)) / cols)
			local th = 34
			for i, s in ipairs(list) do
				local sp = Config.Species[s]
				local r = (i - 1) // cols
				local c = (i - 1) % cols
				local on = S.petS == s
				local tile = New("TextButton", { Name = "Species", Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, BorderSizePixel = 0,
					Size = UDim2.fromOffset(tw, th), Position = UDim2.fromOffset(c * (tw + gap), r * (th + gap)), ZIndex = Z + 7, Parent = results })
				New("UICorner", { CornerRadius = UDim.new(0, 8), Parent = tile })
				Theme.Stroke(tile, if on then 3 else 2.5, if on then WHITE else INK, true)
				New("UIGradient", { Rotation = 90, Color = if on then ColorSequence.new(hex("ff8fd0"), hex("b0207a")) else ColorSequence.new(hex("3b3f4c"), hex("23252d")), Parent = tile })
				local dot = New("Frame", { Name = "Dot", BackgroundColor3 = Kit.RarityColor(sp.rarity), BorderSizePixel = 0, Size = UDim2.fromOffset(12, 12),
					Position = UDim2.new(0, 9, 0.5, -6), ZIndex = Z + 8, Parent = tile })
				New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = dot })
				Theme.Stroke(dot, 1.5, INK, true)
				local nl = Theme.Text({ Text = sp.name, Size = UDim2.new(1, -30, 1, -8), Position = UDim2.fromOffset(26, 4), XAlign = "Left", Max = 15, Stroke = 2,
					ZIndex = Z + 8, Parent = tile })
				if not on then Kit.RarityLabel(nl, sp.rarity) end
				tile.Activated:Connect(function()
					Theme.Sound("tab")
					S.petS = s
					renderTab()
				end)
			end
			local rows = math.ceil(#list / cols)
			resultsH = if #list == 0 then 26 else rows * th + (rows - 1) * gap
			if #list == 0 then
				Theme.Text({ Text = "No monster matches.", Size = UDim2.new(1, 0, 0, 24), Max = 16, Stroke = 2, Color = Kit.Dark, ZIndex = Z + 7, Parent = results })
			end
			results.Size = UDim2.fromOffset(w, resultsH)
			if layoutAfter then layoutAfter() end
		end
		-- selected monster: preview + size + mutation + amount + GIVE
		after = New("Frame", { Name = "After", BackgroundTransparency = 1, Position = UDim2.fromOffset(x0, y + 80), Size = UDim2.fromOffset(w, 10), ZIndex = Z + 6, Parent = b })
		local sp = Config.Species[S.petS] or Config.Species[1]
		local pet = { s = S.petS, z = S.petZ, m = S.petM }
		local ay = 10
		local pv = Art.CardShell(after, UDim2.fromOffset(w, 96), UDim2.fromOffset(0, ay), Z + 6, { Top = hex("5a2f6e"), Bottom = hex("2a1838"), Rays = false, Hover = false, Radius = 12 })
		local okT, thumb = pcall(Thumbs.Make, { s = pet.s, m = pet.m, Size = UDim2.fromOffset(84, 84), Position = UDim2.fromOffset(8, 6), ZIndex = Z + 10, spin = true, Parent = pv })
		local _ = okT and thumb
		local okN, full = pcall(Config.FullName, pet)
		local nm = Theme.Text({ Text = string.upper(if okN then full else sp.name), Size = UDim2.new(1, -110, 0, 30), Position = UDim2.fromOffset(100, 8), XAlign = "Left",
			Max = 24, Stroke = 3, ZIndex = Z + 10, Parent = pv })
		Theme.ApplyMutation(nm, pet.m)
		local rar = Kit.Rarity(sp.rarity)
		local rl = Theme.Text({ Text = string.upper(tostring(rar.name)) .. "  ·  " .. string.upper(Config.Biomes[sp.biome] and Config.Biomes[sp.biome].name or ""),
			Size = UDim2.new(1, -110, 0, 20), Position = UDim2.fromOffset(100, 40), XAlign = "Left", Max = 16, Stroke = 2.5, ZIndex = Z + 10, Parent = pv })
		Kit.RarityLabel(rl, sp.rarity)
		local okO, odds = pcall(Config.Odds, pet)
		Theme.Text({ Text = "1 in " .. Kit.Commas(if okO then odds else 1) .. "   ·   " .. Kit.Money(Kit.Income(pet)) .. "/s",
			Size = UDim2.new(1, -110, 0, 20), Position = UDim2.fromOffset(100, 64), XAlign = "Left", Max = 16, Stroke = 2.5, Color = Theme.HudCash, ZIndex = Z + 10, Parent = pv })
		ay += 106
		label(after, "SIZE", 0, ay, 120, 20, { Max = 16, Stroke = 2.5, Color = hex("ffe9a8") })
		ay += 22
		local sizeItems = {}
		for zi, sz in ipairs(Config.Sizes) do
			table.insert(sizeItems, { string.upper(sz.name), S.petZ == zi, function()
				S.petZ = zi
				renderTab()
			end, COL.blue })
		end
		ay += chipRows(after, 0, ay, w, sizeItems, 30, 76, Z + 6, 14) + 10
		label(after, "MUTATION", 0, ay, 120, 20, { Max = 16, Stroke = 2.5, Color = hex("ffe9a8") })
		ay += 22
		local mutItems = {}
		for mi, mu in ipairs(Config.Mutations) do
			local mc = if typeof(mu.color) == "Color3" then mu.color else WHITE
			table.insert(mutItems, { string.upper(mu.name), S.petM == mi, function()
				S.petM = mi
				renderTab()
			end, { Theme.Lighter(mc, 0.25), Theme.Darker(mc, 0.7) } })
		end
		ay += chipRows(after, 0, ay, w, mutItems, 30, 76, Z + 6, 14) + 12
		local amtItems = {}
		for _, v in ipairs({ 1, 5, 10 }) do
			table.insert(amtItems, { "x" .. v, S.petAmt == v, function()
				S.petAmt = v
				renderTab()
			end, COL.pink })
		end
		local gw = math.min(230, math.floor(w * 0.45))
		local ch = chipRows(after, 0, ay + 3, w - gw - 10, amtItems, 34, 50, Z + 6, 16)
		button(after, { Name = "Give", Text = "GIVE MONSTER", Size = UDim2.fromOffset(gw, 42), Position = UDim2.fromOffset(w - gw, ay), Colors = COL.pink, TextSize = 21,
			OnClick = function() give({ kind = "pet", s = S.petS, z = S.petZ, m = S.petM, amount = S.petAmt }) end })
		ay += math.max(ch + 3, 42) + 4
		after.Size = UDim2.fromOffset(w, ay)
		layoutAfter = function()
			after.Position = UDim2.fromOffset(x0, y + resultsH)
			holder.Size = UDim2.new(1, 0, 0, y + resultsH + ay + 12)
		end
		refreshResults()
	end

	-- Game passes (session)
	section(scroll, "Game Passes", PAL.passes, "passes", nextO())
	do
		local passes = Config.Gamepasses or {}
		local rh = 52
		local b, holder = card(scroll, 40 + #passes * (rh + 6), nextO())
		local x0 = 14
		local w = iw - 28
		label(b, "FOR THIS SESSION ONLY (NOT SAVED)", x0, 10, w, 20, { Max = 16, Stroke = 2.5, Color = hex("c9e6ff") })
		for i, gp in ipairs(passes) do
			local y = 36 + (i - 1) * (rh + 6)
			local row = Kit.Box(b, UDim2.fromOffset(w, rh), UDim2.fromOffset(x0, y), Z + 6, { Radius = 10, Stroke = 2.5, Top = hex("2f4a7a"), Bottom = hex("1b2a4a") })
			local cv = Art.Canvas(row, 40, UDim2.new(0, 26, 0.5, 0), Vector2.new(0.5, 0.5), Z + 8, "X2")
			Art.X2(cv, 50, 50, 84, Z + 8, 40)
			Theme.Text({ Text = string.upper(tostring(gp.name)), Size = UDim2.new(1, -250, 0, 24), Position = UDim2.fromOffset(52, 5), XAlign = "Left", Max = 20, Stroke = 2.5,
				ZIndex = Z + 8, Parent = row })
			Theme.Text({ Text = tostring(gp.desc or ""), Size = UDim2.new(1, -250, 0, 16), Position = UDim2.fromOffset(52, 30), XAlign = "Left", Max = 13, Stroke = 2,
				Color = hex("c9e6ff"), ZIndex = Z + 8, Parent = row })
			local key = gp.key
			button(row, { Name = "On", Text = "ON", Size = UDim2.fromOffset(82, 34), Position = UDim2.new(1, -180, 0.5, -17), Colors = COL.green, TextSize = 18, Z = Z + 10,
				Radius = 8, OnClick = function() give({ kind = "pass", key = key, on = true }) end })
			button(row, { Name = "Off", Text = "OFF", Size = UDim2.fromOffset(82, 34), Position = UDim2.new(1, -90, 0.5, -17), Colors = COL.red, TextSize = 18, Z = Z + 10,
				Radius = 8, OnClick = function() give({ kind = "pass", key = key, on = false }) end })
		end
		holder.Size = UDim2.new(1, 0, 0, 36 + #passes * (rh + 6) + 8)
	end
end

----------------------------------------------------------------------------
-- tab: LUCK
----------------------------------------------------------------------------
local function scopeToggle(parent: Instance, x: number, y: number, w: number, get: () -> string, set: (string) -> ()): number
	local bw = math.floor((w - 10) / 2)
	local cur = get()
	local opts = { { "THIS SERVER", "server", COL.blue }, { "ALL SERVERS", "all", COL.pink } }
	for i, o in ipairs(opts) do
		local on = cur == o[2]
		button(parent, { Name = "Scope", Text = o[1], Size = UDim2.fromOffset(bw, 44), Position = UDim2.fromOffset(x + (i - 1) * (bw + 10), y),
			Colors = if on then o[3] else COL.dark, TextSize = 20, OnClick = function()
				set(o[2])
				renderTab()
			end })
		if on then
			local ring = New("Frame", { Name = "SelRing", BackgroundTransparency = 1, Size = UDim2.fromOffset(bw + 8, 52), Position = UDim2.fromOffset(x + (i - 1) * (bw + 10) - 4, y - 4),
				ZIndex = Z + 5, Parent = parent })
			New("UICorner", { CornerRadius = UDim.new(0, 14), Parent = ring })
			Theme.Stroke(ring, 2.5, WHITE, true)
		end
	end
	return 44
end

local function luckValues(): (number?, number?)
	local m = parse(S.luckText)
	local mins = parse(S.luckMinText)
	return m, mins
end

local function buildLuck(body: Frame, cw: number)
	local scroll = makeScroll(body, 0)
	view.scroll = scroll
	local iw = cw - SB - 2 * PAD
	local order = 0
	local function nextO(): number
		order += 1
		return order
	end
	-- status
	do
		local b, holder = card(scroll, 112, nextO(), hex("3b3f4c"), hex("23252d"))
		local _ = holder
		local grad = b:FindFirstChildOfClass("UIGradient")
		local rays = Art.Rays(b, Z + 1, nil, { Alpha = 0.85, CX = 0.12, CY = 0.5, Count = 10 })
		local cv = Art.Canvas(b, 84, UDim2.new(0, 62, 0.5, 0), Vector2.new(0.5, 0.5), Z + 6, "Clover")
		Art.Clover(cv, 50, 50, 92, Z + 6, 84, 0)
		local head = label(b, "SERVER LUCK", 118, 12, iw - 132, 22, { Max = 18, Stroke = 2.5, Color = Theme.LuckyText })
		local big = label(b, "OFF", 118, 34, iw - 132, 44, { Max = 40, Stroke = 4 })
		local sub = label(b, "", 118, 80, iw - 132, 20, { Max = 16, Stroke = 2.5, Color = hex("e6ffe0") })
		local lastOn: boolean? = nil
		local function tick()
			local m, e, g = luckNow()
			local on = m > 1
			if on ~= lastOn then
				lastOn = on
				if grad then
					grad.Color = if on then ColorSequence.new(hex("4fd65a"), hex("167a34")) else ColorSequence.new(hex("3b3f4c"), hex("23252d"))
				end
				rays.Visible = on
			end
			if on then
				head.Text = if g then "SERVER LUCK - ALL SERVERS" else "SERVER LUCK - THIS SERVER"
				big.Text = "x" .. fmt(m) .. "  ·  " .. Theme.Clock(e - Kit.Now())
				sub.Text = "multiplies every catch's luck (stacks with dice, Lucky Snipe, x2 Luck)"
			else
				head.Text = "SERVER LUCK"
				big.Text = "OFF"
				sub.Text = "pick a multiplier + duration below and press START"
			end
		end
		tick()
		table.insert(view.live, tick)
	end
	-- multiplier
	section(scroll, "Multiplier", PAL.lucky, "lucky", nextO())
	do
		local b, holder = card(scroll, 130, nextO())
		local x0 = 14
		local w = iw - 28
		local cur = parse(S.luckText)
		local items = {}
		for _, v in ipairs({ 2, 3, 5, 10, 25, 100 }) do
			table.insert(items, { "x" .. v, cur == v, function()
				S.luckText = tostring(v)
				renderTab()
			end, COL.green })
		end
		local h = chipRows(b, x0, 12, w, items, 38, 64, Z + 6, 19)
		label(b, "CUSTOM  x", x0, 12 + h + 14, 110, 30, { Max = 18, Stroke = 2.5, Color = hex("ffe9a8") })
		input(b, { Name = "Mult", Size = UDim2.fromOffset(math.min(220, w - 120), 38), Position = UDim2.fromOffset(x0 + 112, 12 + h + 10), Text = S.luckText,
			Placeholder = "1 - 1000", Max = 20, MaxLen = 8, OnChange = function(t)
				S.luckText = t
				if view and view.startBtn then view.startBtn() end
			end })
		holder.Size = UDim2.new(1, 0, 0, 12 + h + 10 + 38 + 14)
	end
	-- duration
	section(scroll, "Duration", PAL.gold, nil, nextO())
	do
		local b, holder = card(scroll, 130, nextO())
		local x0 = 14
		local w = iw - 28
		local cur = parse(S.luckMinText)
		local items = {}
		for _, v in ipairs({ { "5 MIN", 5 }, { "15 MIN", 15 }, { "30 MIN", 30 }, { "1 HOUR", 60 }, { "3 HOURS", 180 }, { "24 HOURS", 1440 } }) do
			table.insert(items, { v[1], cur == v[2], function()
				S.luckMinText = tostring(v[2])
				renderTab()
			end, COL.gold })
		end
		local h = chipRows(b, x0, 12, w, items, 38, 84, Z + 6, 17)
		label(b, "MINUTES", x0, 12 + h + 14, 110, 30, { Max = 18, Stroke = 2.5, Color = hex("ffe9a8") })
		input(b, { Name = "Minutes", Size = UDim2.fromOffset(math.min(220, w - 120), 38), Position = UDim2.fromOffset(x0 + 112, 12 + h + 10), Text = S.luckMinText,
			Placeholder = "1 - 1440", Max = 20, MaxLen = 6, OnChange = function(t)
				S.luckMinText = t
				if view and view.startBtn then view.startBtn() end
			end })
		holder.Size = UDim2.new(1, 0, 0, 12 + h + 10 + 38 + 14)
	end
	-- where + start/stop
	section(scroll, "Where", PAL.passes, nil, nextO())
	do
		local b, holder = card(scroll, 196, nextO())
		local x0 = 14
		local w = iw - 28
		scopeToggle(b, x0, 14, w, function() return S.luckScope end, function(v) S.luckScope = v end)
		label(b, if S.luckScope == "all" then "Every running server gets it now; servers that start later pick it up until it ends."
			else "Only the players in this server get it.", x0, 66, w, 18, { Max = 14, Stroke = 2, Color = hex("c9e6ff"), XAlign = "Center" })
		local bw = math.floor((w - 10) * 0.64)
		local start = button(b, { Name = "Start", Text = "START", Size = UDim2.fromOffset(bw, 56), Position = UDim2.fromOffset(x0, 96), Colors = COL.green, TextSize = 26,
			OnClick = function()
				local m, mins = luckValues()
				if not m or m < 1 or m > 1000 then
					toast("Multiplier must be 1 - 1000.", false)
					Theme.Sound("err")
					return
				end
				if not mins or mins < 1 or mins > 1440 then
					toast("Duration must be 1 - 1440 minutes.", false)
					Theme.Sound("err")
					return
				end
				local args = { mult = m, minutes = mins, scope = S.luckScope }
				if S.luckScope == "all" then
					confirm("LUCK x" .. fmt(m) .. " EVERYWHERE?", "Start x" .. fmt(m) .. " server luck in ALL servers for " .. fmt(mins) .. " minutes?", "START", COL.green, function()
						run("Luck", args)
					end)
				else
					run("Luck", args)
				end
			end })
		local function startText()
			local m, mins = luckValues()
			local t = if m and mins then "START x" .. fmt(m) .. " · " .. fmt(mins) .. " MIN" else "START"
			start.Label.Text = t
			start.Label.TextSize = fitSize(t, 24, 10, bw - 20)
		end
		startText()
		view.startBtn = startText
		button(b, { Name = "Stop", Text = "STOP LUCK", Size = UDim2.fromOffset(w - bw - 10, 56), Position = UDim2.fromOffset(x0 + bw + 10, 96), Colors = COL.red, TextSize = 22,
			OnClick = function()
				local args = { mult = 1, minutes = 0, scope = S.luckScope }
				if S.luckScope == "all" then
					confirm("STOP LUCK EVERYWHERE?", "Turn server luck OFF in ALL servers?", "STOP", COL.red, function()
						run("Luck", args)
					end)
				else
					run("Luck", args)
				end
			end })
		label(b, "Stacks with dice, Lucky Snipes and x2 Luck. The newest command replaces the old luck.", x0, 160, w, 18,
			{ Max = 13, Stroke = 2, Color = hex("b9b2d6"), XAlign = "Center" })
		holder.Size = UDim2.new(1, 0, 0, 190)
	end
end

----------------------------------------------------------------------------
-- tab: BROADCAST
----------------------------------------------------------------------------
local function buildBroadcast(body: Frame, cw: number)
	local scroll = makeScroll(body, 0)
	view.scroll = scroll
	local iw = cw - SB - 2 * PAD
	local order = 0
	local function nextO(): number
		order += 1
		return order
	end
	section(scroll, "Send To", PAL.passes, nil, nextO())
	do
		local b, holder = card(scroll, 92, nextO())
		local w = iw - 28
		scopeToggle(b, 14, 14, w, function() return S.msgScope end, function(v) S.msgScope = v end)
		label(b, if S.msgScope == "all" then "Every server shows it (needs a published game)." else "Only this server shows it.", 14, 66, w, 18,
			{ Max = 14, Stroke = 2, Color = hex("c9e6ff"), XAlign = "Center" })
		holder.Size = UDim2.new(1, 0, 0, 94)
	end
	section(scroll, "Message", PAL.codes, "crown", nextO())
	local preview: Frame
	local previewHolder: Frame
	do
		local b, holder = card(scroll, 220, nextO())
		local x0 = 14
		local w = iw - 28
		local counter = label(b, "", x0, 120, w, 18, { Max = 15, Stroke = 2, Color = hex("c9c2e6"), XAlign = "Right" })
		local function count(t: string)
			counter.Text = (utf8.len(t) or #t) .. " / " .. MSG_MAX
		end
		input(b, { Name = "Message", Multi = true, Size = UDim2.fromOffset(w, 104), Position = UDim2.fromOffset(x0, 12), Text = S.msgText,
			Placeholder = "Type your announcement... (shown as a big banner + a chat line for everyone)", TextSize = 20, MaxLen = MSG_MAX,
			OnChange = function(t)
				S.msgText = t
				count(t)
				if preview and previewHolder and previewHolder.Parent then
					preview:Destroy()
					local txt = if string.match(t, "%S") then t else "Your message will look like this!"
					preview = M.Banner(previewHolder, txt, w, Z + 6)
					preview.Position = UDim2.fromOffset(0, 0)
					previewHolder.Size = UDim2.new(1, 0, 0, preview.Size.Y.Offset + 4)
				end
			end })
		count(S.msgText)
		label(b, "Roblox's text filter checks every message (required). Max " .. MSG_MAX .. " characters.", x0, 140, w, 18,
			{ Max = 14, Stroke = 2, Color = hex("b9b2d6"), XAlign = "Left" })
		local send = function()
			local t = string.match(S.msgText, "^%s*(.-)%s*$") or ""
			if t == "" then
				toast("Type a message first.", false)
				Theme.Sound("err")
				return
			end
			local args = { text = t, scope = S.msgScope }
			local function go()
				run("Message", args, function()
					S.msgText = ""
					renderTab()
				end)
			end
			if S.msgScope == "all" then
				confirm("SEND TO ALL SERVERS?", "Every player in every server will see your message.", "SEND", COL.orange, go)
			else
				go()
			end
		end
		button(b, { Name = "Send", Text = "SEND MESSAGE", Size = UDim2.fromOffset(w, 52), Position = UDim2.fromOffset(x0, 164), Colors = COL.orange, TextSize = 24, OnClick = send })
		holder.Size = UDim2.new(1, 0, 0, 230)
	end
	section(scroll, "Preview", PAL.gold, nil, nextO())
	previewHolder = New("Frame", { Name = "Preview", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 100), LayoutOrder = nextO(), ZIndex = Z, Parent = scroll })
	local txt = if string.match(S.msgText, "%S") then S.msgText else "Your message will look like this!"
	preview = M.Banner(previewHolder, txt, iw - 28, Z + 6)
	previewHolder.Size = UDim2.new(1, 0, 0, preview.Size.Y.Offset + 4)
	-- centre the preview card under the message card
	local padF = New("UIPadding", { PaddingLeft = UDim.new(0, 14), Parent = previewHolder })
	local _ = padF
end

----------------------------------------------------------------------------
-- tab: SERVER
----------------------------------------------------------------------------
local function buildServer(body: Frame, cw: number)
	local scroll = makeScroll(body, 0)
	view.scroll = scroll
	local iw = cw - SB - 2 * PAD
	local order = 0
	local function nextO(): number
		order += 1
		return order
	end
	section(scroll, "This Server", PAL.admin, "crown", nextO())
	local statsHolder: Frame
	local weatherHolder: Frame
	local logHolder: Frame
	local function info(): any
		return S.info or {}
	end
	local function buildStats()
		for _, ch in ipairs(statsHolder:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		local I = info()
		local ev = type(I.events) == "table" and I.events or {}
		local now = tonumber(I.serverTime) or Kit.Now()
		local m, e, g = luckNow()
		local cur = ev.current
		local nx = ev.nextEvent
		local tiles = {
			{ "UPTIME", if I.uptime then Theme.Clock(tonumber(I.uptime) or 0) else "...", COL.blue },
			{ "PLAYERS", #infoPlayers() .. " / " .. tostring(I.maxPlayers or Config.MaxPlayers or "?"), COL.green },
			{ "SERVER LUCK", if m > 1 then "x" .. fmt(m) .. (if g then " ALL" else "") .. " " .. Theme.Clock(e - Kit.Now()) else "OFF", COL.green },
			{ "WEATHER", if type(cur) == "table" then string.upper(tostring(cur.name)) .. " " .. Theme.Clock((tonumber(cur.endsAt) or 0) - now)
				elseif type(nx) == "table" then "next " .. Theme.Clock((tonumber(nx.at) or 0) - now) else "-", COL.gold },
			{ "CROSS-SERVER", if I.crossServer then "ONLINE" elseif I.crossServer == false then "OFF" else "...", if I.crossServer then COL.teal else COL.red },
			{ "VERSION", tostring(I.placeVersion or "?") .. (if I.studio then " (STUDIO)" else ""), COL.purple },
		}
		local gap = 8
		local cols = if iw >= 600 then 3 else 2
		local tw = math.floor((iw - gap * (cols - 1)) / cols)
		local th = 58
		for i, t in ipairs(tiles) do
			local r = (i - 1) // cols
			local c = (i - 1) % cols
			local tile = Kit.Box(statsHolder, UDim2.fromOffset(tw, th), UDim2.fromOffset(c * (tw + gap), r * (th + gap)), Z + 2,
				{ Radius = 12, Stroke = 3, Top = Theme.Darker(t[3][1], 0.55), Bottom = Theme.Darker(t[3][2], 0.4) })
			Theme.Text({ Text = t[1], Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(10, 6), XAlign = "Left", Max = 14, Stroke = 2, Color = t[3][1],
				ZIndex = Z + 3, Parent = tile })
			Theme.Text({ Text = t[2], Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(10, 24), XAlign = "Left", Max = 22, Stroke = 3, ZIndex = Z + 3, Parent = tile })
		end
		local rows = math.ceil(#tiles / cols)
		local hgt = rows * th + (rows - 1) * gap
		local jid = tostring(I.jobId or "")
		local idl = Theme.Text({ Text = "SERVER ID: " .. (if #jid > 18 then string.sub(jid, 1, 18) .. "..." else jid), Size = UDim2.new(1, 0, 0, 18),
			Position = UDim2.fromOffset(0, hgt + 6), Max = 14, Stroke = 2, Color = hex("b9b2d6"), ZIndex = Z + 2, Parent = statsHolder })
		local _ = idl
		statsHolder.Size = UDim2.new(1, 0, 0, hgt + 28)
	end
	statsHolder = New("Frame", { Name = "Stats", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 140), LayoutOrder = nextO(), ZIndex = Z, Parent = scroll })
	buildStats()
	button(scroll, { Name = "Refresh", Text = "REFRESH", Size = UDim2.fromOffset(180, 40), Colors = COL.blue, TextSize = 19, Order = nextO(), OnClick = function()
		fetchInfo(true)
	end })
	-- v16: small on-screen readout (this screen only)
	local perfMod = script.Parent.Parent:FindFirstChild("PerfHud")
	if perfMod then
		local perf: any
		local function perfText(): string
			return "PERFORMANCE READOUT: " .. (if perf and perf.IsOn() then "ON" else "OFF")
		end
		local okP, res = pcall(require, perfMod)
		perf = if okP then res else nil
		local pb
		pb = button(scroll, { Name = "Perf", Text = perfText(), Size = UDim2.fromOffset(320, 40), Colors = COL.teal, TextSize = 19, Order = nextO(), OnClick = function()
			if perf then
				perf.Set(not perf.IsOn() and M.IsAdmin())
				for _, d in ipairs(pb.Holder:GetDescendants()) do
					if d:IsA("TextLabel") and string.find(d.Text, "PERFORMANCE", 1, true) then
						d.Text = perfText()
					end
				end
			end
		end })
	end

	-- v18: sliders for light, sky and colours (this screen only, see Client/LookTune)
	if script.Parent.Parent:FindFirstChild("LookTune") then
		button(scroll, { Name = "LightTuner", Text = "LIGHT TUNER", Size = UDim2.fromOffset(320, 40), Colors = COL.teal, TextSize = 19, Order = nextO(), OnClick = function()
			local ok, tune = pcall(require, script.Parent.Parent.LookTune)
			if ok then
				(tune :: any).Set(not (tune :: any).IsOn() and M.IsAdmin())
			else
				warn("[SFM] LookTune: " .. tostring(tune))
			end
		end })
	end

	section(scroll, "Weather Event", PAL.gold, nil, nextO())
	weatherHolder = New("Frame", { Name = "Weather", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60), LayoutOrder = nextO(), ZIndex = Z, Parent = scroll })
	local function buildWeather()
		for _, ch in ipairs(weatherHolder:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		local ev = type(info().events) == "table" and info().events or {}
		local list = if type(ev.list) == "table" and #ev.list > 0 then ev.list else ((Config.Events and Config.Events.list) or {})
		local items = {}
		local evCols = { GoldenSun = COL.gold, Blizzard = COL.blue }
		for _, e in ipairs(list) do
			local id = tostring(e.id)
			local nm = string.upper(tostring(e.name or id))
			table.insert(items, { "START " .. nm, true, function()
				confirm("START " .. nm .. "?", "Starts the " .. nm .. " weather event now for this server (replaces a running one).", "START", evCols[id] or COL.gold, function()
					run("Event", { id = id })
				end)
			end, evCols[id] or COL.gold })
		end
		table.insert(items, { "END EVENT", true, function()
			run("Event", { id = "stop" })
		end, COL.red })
		local h = chipRows(weatherHolder, 0, 4, iw, items, 44, 150, Z + 2, 18)
		-- chips draw a selection ring; not wanted here
		for _, d in ipairs(weatherHolder:GetDescendants()) do
			if d.Name == "SelRing" then d:Destroy() end
		end
		weatherHolder.Size = UDim2.new(1, 0, 0, h + 10)
	end
	buildWeather()

	section(scroll, "Admin Activity", PAL.admin, nil, nextO())
	logHolder = New("Frame", { Name = "Log", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60), LayoutOrder = nextO(), ZIndex = Z, Parent = scroll })
	local function buildLog()
		for _, ch in ipairs(logHolder:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		local box = Kit.Box(logHolder, UDim2.new(1, 0, 1, 0), nil, Z + 1, { Radius = 12, Stroke = 3, Top = hex("1c1a28"), Bottom = hex("15141d") })
		local lines = S.log
		local n = math.min(#lines, 30)
		local lh = 20
		if n == 0 then
			Theme.Text({ Text = "No admin actions yet.", Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 10), Max = 16, Stroke = 2, Color = Kit.Dark,
				ZIndex = Z + 2, Parent = box })
			logHolder.Size = UDim2.new(1, 0, 0, 44)
			return
		end
		for i = 1, n do
			local line = lines[#lines - i + 1]
			local t = Theme.Text({ Text = line, Size = UDim2.new(1, -20, 0, lh), Position = UDim2.fromOffset(10, 8 + (i - 1) * lh), XAlign = "Left", Max = 14, Stroke = 1.5,
				Color = if i == 1 then hex("ffe9a8") else hex("d6d0f0"), ZIndex = Z + 2, Parent = box })
			t.TextTruncate = Enum.TextTruncate.AtEnd
			t.TextScaled = false
			t.TextSize = 14
		end
		logHolder.Size = UDim2.new(1, 0, 0, 16 + n * lh)
	end
	buildLog()
	view.onInfo = function()
		buildStats()
		buildWeather()
		buildLog()
	end
	view.onLog = buildLog
	local acc = 0
	table.insert(view.live, function()
		acc += 1
		if acc % 4 == 0 and statsHolder.Parent then buildStats() end -- once a second: timers
	end)
end

----------------------------------------------------------------------------
-- tab: TAGS (v11)
----------------------------------------------------------------------------
local function tagLookup(args: { [string]: any })
	if S.busy.TagLookup then return end
	S.busy.TagLookup = true
	call("TagLookup", args, function(res)
		S.busy.TagLookup = nil
		if res.ok and type(res.data) == "table" then
			S.tagView = res.data
			Theme.Sound("tab")
			if res.msg then toast(tostring(res.msg), false) end
			if view and view.c and view.c.alive and S.tab == "tags" then renderTab() end
		else
			toast(tostring(res.msg or "Not found."), false)
			Theme.Sound("err")
		end
	end)
end

local function tagRun(cmd: string, args: { [string]: any })
	run(cmd, args, function(res)
		if type(res.data) == "table" then
			S.tagView = res.data
			if view and view.c and view.c.alive and S.tab == "tags" then renderTab() end
		end
	end)
end

local function buildTags(body: Frame, cw: number)
	-- top bar: username / UserId + FIND
	local bar = New("Frame", { Name = "Bar", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), ZIndex = Z, Parent = body })
	local fw = 120
	local function find()
		local q = string.match(S.tagQuery, "^%s*(.-)%s*$") or ""
		if q == "" then
			toast("Type a username or UserId (or tap an online player).", false)
			Theme.Sound("err")
			return
		end
		tagLookup({ query = q })
	end
	input(bar, { Name = "TagSearch", Size = UDim2.fromOffset(cw - fw - 8, 38), Position = UDim2.fromOffset(0, 1), Text = S.tagQuery,
		Placeholder = "Username or UserId (works for offline players too)", Max = 18, MaxLen = 40,
		OnChange = function(t) S.tagQuery = t end, OnEnter = function() find() end })
	button(bar, { Name = "Find", Text = "FIND", Size = UDim2.fromOffset(fw, 36), Position = UDim2.fromOffset(cw - fw, 1), Colors = COL.pink, TextSize = 19, OnClick = find })

	local scroll = makeScroll(body, 48)
	view.scroll = scroll
	local iw = cw - SB - 2 * PAD
	local order = 0
	local function nextO(): number
		order += 1
		return order
	end

	-- online players (tap to open)
	section(scroll, "Online Players", PAL.admin, nil, nextO())
	local online = New("Frame", { Name = "Online", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60), LayoutOrder = nextO(), ZIndex = Z, Parent = scroll })
	local function buildOnline()
		for _, ch in ipairs(online:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		local rows = infoPlayers()
		if #rows == 0 then
			Theme.Text({ Text = if S.info then "No players loaded yet." else "Loading players...", Size = UDim2.new(1, 0, 0, 26), Max = 17, Stroke = 1.5,
				Color = Kit.Dark, ZIndex = Z + 2, Parent = online })
			online.Size = UDim2.new(1, 0, 0, 30)
			return
		end
		local gap = 8
		local cols = if iw >= 560 then 3 else 2
		local tw = math.floor((iw - gap * (cols - 1)) / cols)
		local th = 58
		local selId = S.tagView and S.tagView.userId
		for i, r in ipairs(rows) do
			local rr = (i - 1) // cols
			local cc = (i - 1) % cols
			local sel = selId == r.userId
			local tile = Kit.Box(online, UDim2.fromOffset(tw, th), UDim2.fromOffset(cc * (tw + gap), rr * (th + gap)), Z + 2,
				{ Radius = 12, Stroke = 3, Top = if sel then hex("ff8fd0") else hex("3e3a58"), Bottom = if sel then hex("a8266f") else hex("24212f") })
			Art.Gloss(tile, Z + 3, UDim.new(0, 12), 0.45, 0.85)
			avatar(tile, r.userId, tostring(r.display), 40, 8, 9, Z + 4)
			local nx = 56
			Theme.Text({ Text = clip(tostring(r.display), 18, tw - nx - 10), Size = UDim2.fromOffset(tw - nx - 8, 22), Position = UDim2.fromOffset(nx, 6), XAlign = "Left",
				Max = 18, Stroke = 2.5, ZIndex = Z + 4, Parent = tile })
			local shownId = tostring(r.tagShown or "")
			if TagArt.Def(shownId) then
				TagArt.Pill({ Tag = shownId, Height = 20, Position = UDim2.fromOffset(nx, 31), ZIndex = Z + 4, Parent = tile })
			else
				Theme.Text({ Text = "no tag", Size = UDim2.fromOffset(tw - nx - 8, 18), Position = UDim2.fromOffset(nx, 32), XAlign = "Left", Max = 14, Stroke = 1.5,
					Color = hex("b9b2d6"), ZIndex = Z + 4, Parent = tile })
			end
			local hit = New("TextButton", { Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 6, Parent = tile })
			local uid = r.userId
			hit.Activated:Connect(function()
				tagLookup({ userId = uid })
			end)
		end
		local nr = math.ceil(#rows / cols)
		online.Size = UDim2.new(1, 0, 0, nr * th + (nr - 1) * gap + 4)
	end
	buildOnline()
	view.onInfo = buildOnline

	local V = S.tagView
	if type(V) ~= "table" then
		Kit.Note(scroll, "Pick a player above, or type a username / UserId for someone who is offline.", nextO(), Z + 2, 40)
		return
	end
	local function has(list: any, id: string): boolean
		return type(list) == "table" and table.find(list, id) ~= nil
	end
	local isOwner = V.owner == true
	local display = tostring(V.display or V.name or ("User " .. tostring(V.userId)))

	-- player card + preview
	section(scroll, "Player", PAL.monster, "crown", nextO())
	do
		local b, holder = card(scroll, 118, nextO())
		local _ = holder
		avatar(b, tonumber(V.userId) or 0, display, 64, 14, 14, Z + 6)
		local x0 = 92
		local w = iw - x0 - 14
		local nm = label(b, clip(display, 24, w - 110), x0, 10, w - 110, 28, { Max = 24, Stroke = 3 })
		local _n = nm
		local st = Widgets.Tag({ Text = if V.online then "ONLINE" else "OFFLINE", Color = if V.online then hex("3fc44a") else hex("6a6f80"), Height = 22, Width = 96,
			Position = UDim2.new(1, -110, 0, 13), ZIndex = Z + 6 })
		st.Parent = b
		local sub = (if V.name then "@" .. tostring(V.name) .. "  ·  " else "") .. "ID " .. tostring(V.userId)
		label(b, clip(sub, 15, w), x0, 40, w, 18, { Max = 15, Stroke = 2, Color = hex("c9c2e6") })
		-- how it looks: pill + name, and the chat line
		local shownId = tostring(V.shown or "")
		local px = x0
		if TagArt.Def(shownId) then
			local pill = TagArt.Pill({ Tag = shownId, Height = 26, Position = UDim2.fromOffset(px, 66), ZIndex = Z + 6, Parent = b })
			if pill then px += pill.Size.X.Offset + 8 end
		end
		local chat = New("TextLabel", { Name = "ChatPreview", BackgroundTransparency = 1, RichText = true, Font = Theme.Font, TextSize = 17 + TS,
			TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(iw - px - 14, 26), Position = UDim2.fromOffset(px, 66),
			Text = (if TagArt.Def(shownId) then (TagArt.ChatPrefix(shownId) or "") .. " " else "") .. TagArt.Esc(display) .. ": hi!", ZIndex = Z + 6, Parent = b })
		Theme.Stroke(chat, 2, INK, false)
		if not TagArt.Def(shownId) then
			chat.Text = TagArt.Esc(display) .. ": (no tag shown)"
		end
		label(b, if V.stored == false then "Saved tags couldn't be read - try again in a moment." elseif V.studio then "Studio test: changes are NOT saved."
			elseif not V.online then "Offline: automatic tags (ADMIN, OG, VIP) show when they join." else "",
			x0, 96, w, 16, { Max = 13, Stroke = 2, Color = if V.stored == false then hex("ff9a9a") else hex("ffe9a8") })
	end

	-- tag tiles
	section(scroll, "Tags", PAL.gold, nil, nextO())
	do
		local b, holder = card(scroll, 200, nextO())
		local x0, w = 12, iw - 24
		local defs = TagArt.All()
		local gap = 8
		local cols = math.max(2, math.min(4, math.floor((w + gap) / (130 + gap))))
		local tw = math.floor((w - gap * (cols - 1)) / cols)
		local th = 78
		for i, def in ipairs(defs) do
			local id = def.id
			local rr = (i - 1) // cols
			local cc = (i - 1) % cols
			local isAuto, isCfg, isMan = has(V.auto, id), has(V.config, id), has(V.manual, id)
			local owned = isAuto or isCfg or isMan
			local locked = def.ownerOnly == true and not isOwner
			local tile = Kit.Box(b, UDim2.fromOffset(tw, th), UDim2.fromOffset(x0 + cc * (tw + gap), 12 + rr * (th + gap)), Z + 6,
				{ Radius = 12, Stroke = 3, Top = if isMan then hex("3f8f4a") elseif owned then hex("4a4f7a") else hex("33364a"),
					Bottom = if isMan then hex("1d4a26") elseif owned then hex("262a46") else hex("1e2030") })
			TagArt.Pill({ Tag = id, Height = 26, Position = UDim2.new(0.5, 0, 0, 10), AnchorPoint = Vector2.new(0.5, 0), ZIndex = Z + 8, Dim = not owned, Parent = tile })
			local status, scol
			if isMan then
				status, scol = if locked then "ON · OWNER ONLY" else "ON · TAP TO REMOVE", hex("8dff7a")
			elseif isAuto then
				status, scol = "AUTOMATIC", hex("9fd8ff")
			elseif isCfg then
				status, scol = "IN CONFIG", hex("9fd8ff")
			elseif locked then
				status, scol = "OWNER ONLY", hex("ff9a9a")
			else
				status, scol = "OFF · TAP TO GIVE", hex("c9c2e6")
			end
			if isMan and (isAuto or isCfg) then status = "ON (+" .. (if isAuto then "AUTO" else "CONFIG") .. ")" end
			Theme.Text({ Name = "Status", Text = status, Size = UDim2.new(1, -10, 0, 18), Position = UDim2.new(0.5, 0, 1, -8), AnchorPoint = Vector2.new(0.5, 1),
				Max = 13 + TS, Stroke = 2, Color = scol, ZIndex = Z + 8, Parent = tile })
			if isMan then
				local ring = New("Frame", { Name = "SelRing", BackgroundTransparency = 1, Size = UDim2.new(1, 6, 1, 6), Position = UDim2.fromOffset(-3, -3), ZIndex = Z + 6, Parent = tile })
				New("UICorner", { CornerRadius = UDim.new(0, 14), Parent = ring })
				Theme.Stroke(ring, 2.5, hex("8dff7a"), true)
			end
			local hit = New("TextButton", { Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 10, Parent = tile })
			hit.Activated:Connect(function()
				if locked then
					toast("Only the game owner can give or remove [" .. tostring(def.text) .. "].", false)
					Theme.Sound("err")
					return
				end
				if not isMan and (isAuto or isCfg) then
					toast("[" .. tostring(def.text) .. "] is " .. (if isCfg then "set in Config.TagAssignments." else "automatic."), false)
					Theme.Sound("err")
					return
				end
				local args = { userId = V.userId, tag = id, on = not isMan }
				if isMan then
					confirm("REMOVE [" .. string.upper(tostring(def.text)) .. "]?", "Take the " .. tostring(def.text) .. " tag away from " .. display .. "?", "REMOVE", COL.red,
						function() tagRun("TagSet", args) end)
				elseif id == "ADMIN" or id == "OWNER" then
					confirm("GIVE [" .. tostring(def.text) .. "]?", "This is only a name tag - it does NOT give admin powers (use Config.Admins for that).",
						"GIVE TAG", COL.pink, function() tagRun("TagSet", args) end)
				else
					tagRun("TagSet", args)
				end
			end)
		end
		local nr = math.ceil(#defs / cols)
		local hgt = 12 + nr * th + (nr - 1) * gap
		label(b, "Tags stay until you remove them (saved, every server). OWNER / ADMIN / DEV: owner only.", x0, hgt + 8, w, 16,
			{ Max = 13, Stroke = 2, Color = hex("b9b2d6"), XAlign = "Center" })
		holder.Size = UDim2.new(1, 0, 0, hgt + 32)
	end

	-- shown tag
	section(scroll, "Shown Tag", PAL.passes, nil, nextO())
	do
		local b, holder = card(scroll, 120, nextO())
		local x0, w = 14, iw - 28
		local choice = tostring(V.choice or "")
		local items = { { "BEST (AUTO)", choice == "", function() tagRun("TagShow", { userId = V.userId, tag = "" }) end, COL.blue } }
		for _, id in ipairs(type(V.tags) == "table" and V.tags or {}) do
			local def = TagArt.Def(id)
			if def then
				local c1, c2 = def.colors and def.colors[1], def.colors and def.colors[2]
				table.insert(items, { tostring(def.text), choice == id, function() tagRun("TagShow", { userId = V.userId, tag = id }) end,
					if typeof(c1) == "Color3" then { c1, if typeof(c2) == "Color3" then c2 else c1 } else COL.purple })
			end
		end
		table.insert(items, { "HIDE", choice == "NONE", function() tagRun("TagShow", { userId = V.userId, tag = "NONE" }) end, COL.dark })
		local h = chipRows(b, x0, 12, w, items, 36, 96, Z + 6, 16)
		label(b, "Players can also pick this themselves (How to Play window).", x0, 12 + h + 8, w, 16, { Max = 13, Stroke = 2, Color = hex("b9b2d6"), XAlign = "Center" })
		holder.Size = UDim2.new(1, 0, 0, 12 + h + 34)
	end
end

----------------------------------------------------------------------------
-- window / tabs
----------------------------------------------------------------------------
local BUILDERS = {
	players = buildPlayers,
	give = buildGive,
	luck = buildLuck,
	broadcast = buildBroadcast,
	server = buildServer,
	tags = buildTags,
}

local function polishHeader(win: any)
	local header = win and win.Header
	if not header or header:FindFirstChild("AdminPolish") then return end
	local z = header.ZIndex
	New("Folder", { Name = "AdminPolish", Parent = header })
	local gl = Art.Gloss(header, z + 1, UDim.new(0, 16), 0.5, 0.62)
	gl.Name = "HeaderGloss"
	local g = header:FindFirstChildOfClass("UIGradient")
	if g then
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, hex("9a6bff")),
			ColorSequenceKeypoint.new(0.55, hex("5a2fd0")),
			ColorSequenceKeypoint.new(1, hex("2e1688")),
		})
	end
	local filler = header:FindFirstChild("Filler")
	if filler and filler:IsA("Frame") then filler.BackgroundColor3 = hex("2e1688") end
	local anim = Art.Animator(header)
	Art.Shine(header, UDim.new(0, 16), z + 1, anim, { Alpha = 0.6, Period = 5, Sweep = 1.2, Phase = 2.4, Rot = 15 })
	local title = win.Title
	if title then
		title.Position = UDim2.fromOffset(66, 6)
		local st = title:FindFirstChildOfClass("UIStroke")
		if st then st.Thickness = 4 end
		New("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("fff6c9"), hex("ffd24a")), Parent = title })
	end
	local cv = crown(header, 46, UDim2.fromOffset(36, Kit.HEADER_H / 2 - 3), Vector2.new(0.5, 0.5), z + 4)
	cv.Rotation = -10
	local tx = 66 + math.min(textW(if title then title.Text else "Admin Panel", 34), 300) + 10
	Art.Sparkle(header, 12, UDim2.new(0, tx, 0, 14), z + 3, hex("fff3a0"), 10)
	Art.Sparkle(header, 8, UDim2.new(0, tx + 20, 0, 38), z + 3, WHITE, 0)
end

local function buildTabs(content: Frame, cw: number)
	local bar = New("Frame", { Name = "Tabs", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), ZIndex = Z, Parent = content })
	local gap = 6
	local tw = math.floor((cw - gap * (#TABS - 1)) / #TABS)
	for i, t in ipairs(TABS) do
		local on = S.tab == t.id
		local b = button(bar, { Name = "Tab_" .. t.id, Text = t.text, Size = UDim2.fromOffset(tw, if on then 42 else 38), Position = UDim2.fromOffset((i - 1) * (tw + gap), if on then 0 else 3),
			Colors = if on then t.cols else { Theme.Darker(t.cols[1], 0.45), Theme.Darker(t.cols[2], 0.35) }, TextSize = if on then 20 else 17, Radius = 10,
			Sound = "tab", OnClick = function()
				if S.tab == t.id then return end
				S.tab = t.id
				local c = view and view.c
				if c then
					for _, ch in ipairs(content:GetChildren()) do
						if ch.Name == "Tabs" then ch:Destroy() end
					end
					buildTabs(content, cw)
				end
				renderTab()
				fetchInfo(false)
			end })
		if on then
			local ring = New("Frame", { Name = "SelRing", BackgroundTransparency = 1, Size = UDim2.new(1, 6, 1, 6), Position = UDim2.fromOffset(-3, -3), ZIndex = Z + 5,
				Parent = b.Holder })
			New("UICorner", { CornerRadius = UDim.new(0, 13), Parent = ring })
			Theme.Stroke(ring, 2.5, WHITE, true)
		end
	end
end

renderTab = function()
	local v = view
	if not v or not v.body or not v.body.Parent then return end
	local oldPos = if v.scroll and v.scroll.Parent then v.scroll.CanvasPosition else nil
	local sameTab = v.lastTab == S.tab
	for _, ch in ipairs(v.body:GetChildren()) do
		ch:Destroy()
	end
	if v.c and v.c.win and v.c.win.Main then
		local cf = v.c.win.Main:FindFirstChild("Confirm")
		if cf then cf:Destroy() end
	end
	v.scroll = nil
	v.onInfo = nil
	v.onLog = nil
	v.startBtn = nil
	v.targetLabel = nil
	v.live = {}
	v.lastTab = S.tab
	local fn = BUILDERS[S.tab] or buildPlayers
	local ok, err = pcall(fn, v.body, v.cw)
	if not ok then
		warn("[ADMIN] tab build failed: " .. tostring(err))
		Kit.Note(v.body, "Something went wrong building this tab.", 1, Z + 2)
	end
	if sameTab and oldPos and v.scroll then
		local sc = v.scroll
		task.defer(function()
			task.wait()
			if sc.Parent then sc.CanvasPosition = oldPos end
		end)
	end
end

function M.AdminSig(_snap: any, _c: any): string
	return "admin" -- the panel refreshes itself (server info + live timers), never from the player snapshot
end

function M.Admin(content: Frame, _snap: any, c: any, api: any)
	local cw = c.cw
	view = { c = c, api = api, content = content, cw = cw, live = {} }
	TS = 0
	pcall(function()
		local vp = workspace.CurrentCamera.ViewportSize
		if math.min(vp.X, vp.Y) < 500 then TS = 2 end
	end)
	polishHeader(c.win)
	-- backdrop
	local back = New("Frame", { Name = "Backdrop", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z - 1, Parent = content })
	New("UICorner", { CornerRadius = UDim.new(0, 12), Parent = back })
	New("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("2c2940"), hex("1c1b27")), Parent = back })
	if not M.IsAdmin() then
		Theme.Text({ Text = "Admins only.", Size = UDim2.new(1, -40, 0, 40), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
			Max = 30, Stroke = 3, ZIndex = Z + 2, Parent = content })
		return nil
	end
	buildTabs(content, cw)
	local body = New("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), ZIndex = Z, Parent = content })
	view.body = body
	view.lastTab = nil
	renderTab()
	api.Live(function()
		if view == nil or view.c ~= c then return end
		for _, fn in ipairs(view.live) do
			local ok, err = pcall(fn)
			if not ok then
				warn("[ADMIN] live update failed: " .. tostring(err))
				break
			end
		end
		if S.tab == "players" or S.tab == "server" or S.tab == "give" or S.tab == "tags" then
			fetchInfo(false)
		end
	end)
	fetchInfo(os.clock() - S.infoAt > 1.5)
	return nil
end

-- renderer / tests: the current tab's scroll (nil on tabs without one)
function M.CurrentScroll(): ScrollingFrame?
	return view and view.scroll
end

-- renderer / tests: set panel state (tab, selections, info...)
function M.SetState(t: { [string]: any })
	for k, v in pairs(t) do
		S[k] = v
	end
end

----------------------------------------------------------------------------
-- HUD: crown ADMIN button (admins only), F2, SERVER LUCK banner (everyone), admin log feed
----------------------------------------------------------------------------
local adminBtn: any = nil

local function togglePanel()
	if not ctxRef then return end
	if view and view.c and view.c.alive and view.api then
		view.api.Close()
	else
		ctxRef.OpenPanel("Admin")
	end
end

local function makeAdminButton()
	if adminBtn or not ctxRef or not ctxRef.root then return end
	local hud = ctxRef.root:FindFirstChild("Hud")
	local right = hud and hud:FindFirstChild("Right")
	local parent = right or hud or ctxRef.root
	local b = Widgets.Button({ Parent = parent, Name = "Admin", Color = "purple", Text = "", Size = UDim2.fromOffset(60, 60), Radius = 12, ZIndex = 2,
		Position = if right then UDim2.fromOffset(0, 70) else UDim2.new(1, -70, 0.5, 70), OnClick = togglePanel })
	b.Label.Visible = false
	Kit.Recolor(b, hex("a46bff"), hex("4a1fb0"))
	crown(b.Btn, 42, UDim2.new(0.5, 0, 0, 22), Vector2.new(0.5, 0.5), 6)
	Theme.Text({ Name = "Caption", Text = "ADMIN", Size = UDim2.new(1, 4, 0, 18), Position = UDim2.new(0.5, 0, 1, -3), AnchorPoint = Vector2.new(0.5, 1),
		Max = 15, Stroke = 2.5, ZIndex = 9, Parent = b.Btn })
	local kb = Theme.Text({ Name = "Key", Text = "F2", Size = UDim2.fromOffset(26, 16), Position = UDim2.new(1, 4, 0, -6), AnchorPoint = Vector2.new(1, 0),
		Max = 13, Stroke = 2, Color = hex("ffe066"), ZIndex = 9, Parent = b.Btn })
	kb.Visible = UserInputService.KeyboardEnabled
	adminBtn = b
	Theme.Pop(b.Holder, 0.35, 0.4)
end

local luckGui: any = nil

local function buildLuckBanner(root: Instance)
	local f = New("Frame", { Name = "ServerLuck", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 146),
		Size = UDim2.fromOffset(236, 62), ZIndex = 3, Visible = false, Parent = root })
	local sc = Theme.ScaleOf(f)
	local shadow = New("Frame", { Name = "Shadow", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = f })
	New("UICorner", { CornerRadius = UDim.new(0, 14), Parent = shadow })
	local body = New("Frame", { Name = "Body", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = f })
	New("UICorner", { CornerRadius = UDim.new(0, 14), Parent = body })
	Theme.Stroke(body, 3.5, INK, true)
	New("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, hex("7df25f")),
		ColorSequenceKeypoint.new(0.5, hex("3fc44a")),
		ColorSequenceKeypoint.new(0.52, hex("2fae3f")),
		ColorSequenceKeypoint.new(1, hex("167a34")),
	}), Parent = body })
	Art.Gloss(body, 4, UDim.new(0, 14), 0.45, 0.6)
	local anim = Art.Animator(f)
	Art.Shine(body, UDim.new(0, 14), 4, anim, { Alpha = 0.55, Period = 3.4, Sweep = 0.9 })
	local cv = Art.Canvas(f, 56, UDim2.new(0, 32, 0.5, 0), Vector2.new(0.5, 0.5), 6, "Clover")
	Art.Clover(cv, 50, 50, 92, 6, 56, -12)
	local head = Theme.Text({ Name = "Head", Text = "SERVER LUCK", Size = UDim2.new(1, -72, 0, 18), Position = UDim2.fromOffset(62, 6), XAlign = "Left",
		Max = 16, Stroke = 2.5, Color = Theme.LuckyText, ZIndex = 8, Parent = f })
	local val = Theme.Text({ Name = "Value", Text = "x1", Size = UDim2.new(1, -72, 0, 32), Position = UDim2.fromOffset(62, 24), XAlign = "Left",
		Max = 30, Stroke = 3.5, ZIndex = 8, Parent = f })
	pcall(function()
		(f :: any).Interactable = false
	end)
	luckGui = { frame = f, scale = sc, head = head, val = val, anim = anim }
	return luckGui
end

-- renderer / tests: draw the banner with given values
function M.LuckBannerPreview(root: Instance, mult: number, secsLeft: number, global: boolean)
	local g = buildLuckBanner(root)
	g.frame.Visible = true
	g.head.Text = if global then "GLOBAL SERVER LUCK" else "SERVER LUCK"
	g.val.Text = "x" .. fmt(mult) .. "  " .. Theme.Clock(secsLeft)
	return g.frame
end

local function placeLuckBanner()
	local g = luckGui
	if not g or not ctxRef then return end
	local root = ctxRef.root
	local hud = root and root:FindFirstChild("Hud")
	local lucky = hud and hud:FindFirstChild("LuckyCard")
	local s = tonumber(ctxRef.s) or 1
	local H = tonumber(ctxRef.H) or 560
	local top = tonumber(ctxRef.topInset) or 60
	if lucky and lucky:IsA("GuiObject") and lucky.Visible then
		if ctxRef.portrait then
			-- portrait: under the Shop / Index column on the left (top centre holds the objective / training stack)
			local left = hud:FindFirstChild("Left")
			if left and left:IsA("GuiObject") and left.Visible and root then
				local y = (left.AbsolutePosition.Y + left.AbsoluteSize.Y - root.AbsolutePosition.Y) / s + 14
				if y > 0 and y + 70 < H - 90 then
					g.frame.AnchorPoint = Vector2.new(0, 0)
					g.frame.Position = UDim2.fromOffset(10, y)
					return
				end
			end
			g.frame.AnchorPoint = Vector2.new(1, 0)
			g.frame.Position = UDim2.new(1, -8, 0, (if ctxRef.HudTop then ctxRef.HudTop() else top) + 48)
			return
		end
		-- under the LUCKY SNIPE card (6..118), below where the normal announce banner can reach (HudTop + 2 + 40 <= 140)
		g.frame.AnchorPoint = Vector2.new(1, 0)
		g.frame.Position = UDim2.new(1, -8, 0, 146)
	else
		-- scope / cinematic: top right, under the announce banner row (topInset + 2 .. + 42)
		g.frame.AnchorPoint = Vector2.new(1, 0)
		g.frame.Position = UDim2.new(1, -8, 0, top + 48)
	end
end

local function luckLoop()
	local lastOn = false
	local t0 = os.clock()
	while true do
		task.wait(0.25)
		local g = luckGui
		if g then
			local ok, err = pcall(function()
				local m, e, glob = luckNow()
				local on = m > 1
				if on then
					g.head.Text = if glob then "GLOBAL SERVER LUCK" else "SERVER LUCK"
					g.val.Text = "x" .. fmt(m) .. "  " .. Theme.Clock(e - Kit.Now())
					placeLuckBanner()
					g.scale.Scale = 1 + 0.03 * math.sin((os.clock() - t0) * 4)
				end
				if on ~= lastOn then
					lastOn = on
					g.frame.Visible = on
					if on then
						Theme.Pop(g.frame, 0.4, 0.4)
						Theme.Sound("lucky_on")
					end
				end
			end)
			if not ok then warn("[ADMIN] luck banner error: " .. tostring(err)) end
		end
	end
end

function M.Init(ctx: any)
	ctxRef = ctx
	-- SERVER LUCK banner for everybody
	local hud = ctx.root and ctx.root:FindFirstChild("Hud")
	buildLuckBanner(hud or ctx.root)
	task.spawn(luckLoop)

	local lp = localPlayer()
	if not lp then return end
	local function check()
		if M.IsAdmin() then
			makeAdminButton()
		elseif adminBtn then
			adminBtn.Holder:Destroy()
			adminBtn = nil
		end
	end
	lp:GetAttributeChangedSignal("SFM_Admin"):Connect(check)
	check()
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then return end
		if input.KeyCode == Enum.KeyCode.F2 and M.IsAdmin() then
			togglePanel()
		end
	end)
	-- admin activity feed (server pushes to admins only)
	task.spawn(function()
		local ok, ev = pcall(function()
			local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net")) :: any
			return Net.Get("AdminEvent")
		end)
		if not ok or not ev then return end
		ev.OnClientEvent:Connect(function(kind, line)
			if kind == "log" and type(line) == "string" then
				table.insert(S.log, line)
				while #S.log > 60 do table.remove(S.log, 1) end
				if view and view.onLog and view.c and view.c.alive then
					pcall(view.onLog)
				end
			end
		end)
	end)
end

return M
