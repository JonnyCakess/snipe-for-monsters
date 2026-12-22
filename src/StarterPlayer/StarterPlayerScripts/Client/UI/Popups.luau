-- Snipe for Monsters :: unlock popups ("NEW GUN UNLOCKED!" / "NEW DUMMY UNLOCKED!") + server-wide announce banner.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Store = require(script.Parent.Parent:WaitForChild("Store"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local New = Theme.New
local C: any = Config
local Popups = {}

local ctx: any
local layer: Frame? = nil
local annLayer: Frame? = nil
local queue: { { kind: string, index: number } } = {}
local current: Frame? = nil
local annQueue: { any } = {}
local annShowing = false
local annY = 112

----------------------------------------------------------------------------
-- v13 toasts (init.luau UI.Toast builds through here): colour role chip (reward = warm gold/green tick, info = cool
-- blue "i", error = red "!"), navy glass body with a role-coloured rim, slide-down + fade in, newest at the bottom,
-- max 3 (the oldest shrinks away), 2.6 s life.
----------------------------------------------------------------------------
local toastList: { Frame } = {}
local toastOrder = 0

local function toastRole(color: Color3?): (string, Color3)
	if typeof(color) ~= "Color3" then return "info", Theme.Role.Info end
	local h, sat, v = color:ToHSV()
	if sat < 0.2 then return "info", Theme.Role.Info end
	if h < 0.04 or h > 0.93 then return "error", Theme.Role.Cant end
	if h >= 0.08 and h <= 0.45 then return "reward", color end -- yellow..green = reward
	if h > 0.45 and h < 0.75 then return "info", color end
	return "reward", color
end

local function toastChip(parent: Instance, role: string, col: Color3, z: number)
	local chip = New("Frame", { Name = "Chip", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 7, 0.5, 0), Size = UDim2.fromOffset(28, 28), ZIndex = z, Parent = parent })
	Theme.Corner(chip, UDim.new(1, 0))
	Theme.Stroke(chip, 2, Theme.Ink, true)
	Theme.Gradient(chip, Theme.Lighter(col, 0.3), Theme.Darker(col, 0.8), 90)
	if role == "reward" then
		for _, a in ipairs({ { 0.36, 0.6, 0.18, 0.42, -45 }, { 0.6, 0.48, 0.18, 0.72, 40 } }) do
			local f = New("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(a[1], a[2]), Size = UDim2.fromScale(a[3], a[4]), Rotation = a[5], ZIndex = z + 1, Parent = chip })
			Theme.Corner(f, UDim.new(1, 0))
		end
	else
		Theme.Text({ Text = if role == "error" then "!" else "i", Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5), Max = 22, Stroke = 2, ZIndex = z + 1, Parent = chip })
	end
end

function Popups.Toast(holder: Instance, text: string, color: Color3?, W: number?)
	if not holder then return end
	toastOrder += 1
	local role, col = toastRole(color)
	local tsz = 22
	local w = math.min((W or 1000) - 40, 480, Theme.TextWidth(tostring(text), tsz) + 70)
	w = math.max(w, 160)
	local f = New("Frame", { Name = "Toast", BackgroundTransparency = 1, Size = UDim2.fromOffset(w, 40), LayoutOrder = toastOrder, ZIndex = 1 })
	local body = New("Frame", { Name = "Body", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
		ZIndex = 1, Parent = f })
	Theme.Corner(body, 14)
	local st = Theme.Stroke(body, 2.5, col:Lerp(Theme.Ink, 0.35), true)
	local g = Theme.Gradient(body, Color3.fromHex("252c46"), Color3.fromHex("121626"), 90)
	local _ = g
	body.BackgroundTransparency = 0.08
	Theme.Gloss(body, 1, UDim.new(0, 14), 0.45, 0.8)
	toastChip(body, role, col, 2)
	local lbl = Theme.Text({ Text = tostring(text), Size = UDim2.new(1, -52, 1, -10), Position = UDim2.new(0, 42, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5), Max = tsz, Stroke = 2.5, Color = if role == "info" and typeof(color) ~= "Color3" then Theme.White else col,
		XAlign = "Left", ZIndex = 3, Parent = body })
	if role == "error" then lbl.TextColor3 = Color3.fromHex("ff8a8f") end -- readable on navy
	if role == "reward" then lbl.TextColor3 = Theme.White:Lerp(col, 0.75) end
	f.Parent = holder
	-- slide down + scale in
	local sc = Theme.ScaleOf(f)
	sc.Scale = 0.6
	body.Position = UDim2.fromOffset(0, -14)
	Theme.Tween(sc, 0.28, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	Theme.Tween(body, 0.22, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	table.insert(toastList, f)
	while #toastList > 3 do
		local old = table.remove(toastList, 1)
		if old then
			Theme.Tween(Theme.ScaleOf(old), 0.15, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.16, function() old:Destroy() end)
		end
	end
	task.delay(2.6, function()
		if not f.Parent then return end
		Theme.Tween(sc, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		Theme.Tween(st, 0.2, { Transparency = 1 })
		task.wait(0.2)
		local i = table.find(toastList, f)
		if i then table.remove(toastList, i) end
		f:Destroy()
	end)
	return f
end

----------------------------------------------------------------------------
-- unlock popups
----------------------------------------------------------------------------
local function owned(kind: string, index: number): boolean
	local snap = Store.Get()
	if not snap then return false end
	if kind == "gun" then
		if type(snap.guns) == "table" and snap.guns[index] ~= nil then
			return snap.guns[index] == true
		end
		return (tonumber(snap.ownedGuns) or tonumber(snap.gun) or 1) >= index
	end
	return (tonumber(snap.dum) or 1) >= index
end

-- simple blaster silhouette from frames, tinted with the gun colour
local function gunGlyph(parent: Instance, color: Color3, z: number)
	local a = New("Frame", { Name = "Gun", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(110, 54), ZIndex = z, Parent = parent })
	local function b(x, y, w, h, c, r)
		local f = New("Frame", { BackgroundColor3 = c, BorderSizePixel = 0, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
			ZIndex = z, Parent = a })
		Theme.Corner(f, r or 4)
		Theme.Stroke(f, 2.5, Theme.Ink, true)
		return f
	end
	b(6, 14, 70, 18, color, 6)                          -- body
	b(70, 18, 36, 9, Theme.Darker(color, 0.75), 3)      -- barrel
	b(26, 4, 34, 9, Color3.fromHex("2b3140"), 4)         -- scope
	b(14, 28, 14, 22, Theme.Darker(color, 0.6), 4)      -- grip
	b(0, 16, 10, 14, Theme.Darker(color, 0.6), 3)       -- stock
	b(40, 18, 18, 6, Theme.Lighter(color, 0.5), 3)      -- shine
	return a
end

local function close(f: Frame)
	if current ~= f then return end
	current = nil
	Theme.Sound("close")
	if ctx.SetTopHidden then ctx.SetTopHidden(false, "unlock") end
	Theme.Tween(Theme.ScaleOf(f), 0.18, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.delay(0.2, function()
		f:Destroy()
	end)
end

-- SFA "NEW DUMMY UNLOCKED!" card (research/sfa/popup_new_dummy_unlocked.png): top centre, dark navy body, purple
-- striped header with white title + red X, blue icon tile, "YOU CAN NOW BUY" grey caps, item name in blue,
-- money stack + price in green, green BUY, thin yellow timer bar that runs out.
local LIFE = 12
local function build(kind: string, index: number)
	if not layer then return end
	local isGun = kind == "gun"
	local item = if isGun then C.Guns[index] else C.Dummies[index]
	if not item then return end
	local Z = 2
	local W, Hh, HEAD = 340, 132, 40
	local f = New("Frame", { Name = "Unlock", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(W, Hh), ZIndex = Z, Parent = layer })
	current = f
	if ctx.SetTopHidden then ctx.SetTopHidden(true, "unlock") end
	Theme.Shadow(f, UDim2.fromScale(1, 1), UDim2.new(), nil, Z, UDim.new(0, 12), 0.55, 5)
	local body = New("Frame", { Name = "Body", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
		ZIndex = Z, Parent = f })
	Theme.Corner(body, 12)
	Theme.Stroke(body, 3, Theme.NavyDark, true)
	Theme.Gradient(body, Color3.fromHex("262c46"), Theme.NavyDark, 90)

	-- header (rounded top, square bottom)
	local head = New("Frame", { Name = "Header", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, HEAD),
		ZIndex = Z + 1, Parent = body })
	Theme.Corner(head, 12)
	Theme.Gradient(head, Color3.fromHex("c04dff"), Color3.fromHex("8a2be2"), 90)
	local sq = New("Frame", { Name = "Square", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 12), ZIndex = Z + 1, Parent = head })
	Theme.Gradient(sq, Color3.fromHex("9a35ec"), Color3.fromHex("8a2be2"), 90)
	Theme.Stripes(head, Z + 2, 0.88, 3)
	Theme.Gloss(head, Z + 2, UDim.new(0, 12), 0.5, 0.6)
	New("Frame", { Name = "Line", BackgroundColor3 = Theme.NavyDark, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 2), ZIndex = Z + 2, Parent = head })
	Theme.Text({ Name = "Title", Text = if isGun then "NEW GUN UNLOCKED!" else "NEW DUMMY UNLOCKED!", Size = UDim2.new(1, -66, 1, -10),
		Position = UDim2.new(0, 12, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), Max = 24, Stroke = 3, XAlign = "Left",
		ZIndex = Z + 4, Parent = head })
	Widgets.Button({ Parent = head, Name = "Close", Color = "red", Text = "X", Max = 20, Radius = 7,
		Size = UDim2.fromOffset(32, 30), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -7, 0.5, -2), ZIndex = Z + 5,
		OnClick = function() close(f) end })

	-- icon tile
	local tile = New("Frame", { Name = "Tile", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Position = UDim2.fromOffset(10, HEAD + 8),
		Size = UDim2.fromOffset(66, 66), ZIndex = Z + 1, Parent = body })
	Theme.Corner(tile, 8)
	Theme.Stroke(tile, 2, Theme.NavyDark, true)
	Theme.Gradient(tile, Color3.fromHex("6fc0ff"), Color3.fromHex("2a7fe0"), 90)
	Theme.Gloss(tile, Z + 1, UDim.new(0, 8), 0.45, 0.6)
	local name: string
	if isGun then
		name = tostring(item.name)
		local g = gunGlyph(tile, item.color or Color3.fromHex("3aa0ff"), Z + 2)
		Theme.ScaleOf(g).Scale = 0.55
	else
		name = tostring(item.name) .. " Dummy"
		Widgets.Icon("dummy", tile, UDim2.fromOffset(54, 50), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), Z + 2)
	end

	Theme.Text({ Name = "Sub", Text = "YOU CAN NOW BUY", Size = UDim2.fromOffset(170, 15), Position = UDim2.fromOffset(86, HEAD + 8),
		Max = 14, Stroke = 1.5, Color = Color3.fromHex("c9cfdc"), XAlign = "Left", ZIndex = Z + 3, Parent = body })
	Theme.Text({ Name = "Name", Text = name, Size = UDim2.fromOffset(240, 26), Position = UDim2.fromOffset(86, HEAD + 24),
		Max = 24, Stroke = 2.5, Color = Theme.NameBlue, XAlign = "Left", ZIndex = Z + 3, Parent = body })
	Widgets.Icon("money", body, UDim2.fromOffset(26, 23), UDim2.fromOffset(86, HEAD + 54), nil, Z + 3)
	Theme.Text({ Name = "Price", Text = Config.Format(tonumber(item.cost) or 0), Size = UDim2.fromOffset(110, 22), Position = UDim2.fromOffset(116, HEAD + 55),
		Max = 20, Stroke = 2.5, Color = Theme.HudCash, XAlign = "Left", ZIndex = Z + 3, Parent = body })

	Widgets.Button({ Parent = body, Name = "Buy", Color = "buy", Text = "BUY", Max = 22, Radius = 9,
		Size = UDim2.fromOffset(90, 36), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, HEAD + 40), ZIndex = Z + 4,
		OnClick = function()
			-- success / fail sounds come from UI.Action (buy / upgrade / err)
			ctx.Action(if isGun then "BuyGun" else "BuyDummy", index)
			close(f)
		end })

	-- timer bar
	local bar = New("Frame", { Name = "Timer", BackgroundColor3 = Color3.fromHex("f5b335"), BorderSizePixel = 0,
		Position = UDim2.new(0, 10, 1, -9), Size = UDim2.new(1, -20, 0, 5), ZIndex = Z + 3, Parent = body })
	Theme.Corner(bar, UDim.new(1, 0))
	Theme.Tween(bar, LIFE, { Size = UDim2.new(0, 0, 0, 5) }, Enum.EasingStyle.Linear)

	Theme.Pop(f, 0.35, 0.5)
	Theme.Sound("reveal")
	task.delay(LIFE, function()
		if f.Parent then close(f) end
	end)
end

function Popups.ShowUnlock(kind: string, index: number)
	kind = if kind == "dummy" then "dummy" else "gun"
	index = tonumber(index) or 0
	local list = if kind == "gun" then C.Guns else C.Dummies
	if type(list) ~= "table" or not list[index] then return end
	-- replace a queued popup of the same kind (only the newest matters)
	for i = #queue, 1, -1 do
		if queue[i].kind == kind then table.remove(queue, i) end
	end
	table.insert(queue, { kind = kind, index = index })
end

function Popups.IsOpen(): boolean
	return current ~= nil
end

function Popups.CloseAll()
	table.clear(queue)
	if current then close(current) end
end

----------------------------------------------------------------------------
-- announce banner (top, below the HUD stack)
----------------------------------------------------------------------------
-- "A Cosmic Thunder Dragon is spawning in Myth!" -> rich text: rarity+name in the rarity colour, biome in its colour
local function esc(t: string): string
	return (t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function biomeHex(name: string): string
	for _, b in ipairs(Config.Biomes) do
		if string.lower(b.name) == string.lower(name) then
			local ok, c = pcall(function()
				return if typeof(b.ground) == "Color3" then b.ground else Color3.fromHex(tostring(b.ground))
			end)
			if ok and typeof(c) == "Color3" then
				local _, _, v = c:ToHSV()
				if v < 0.75 then c = c:Lerp(Color3.new(1, 1, 1), 0.3) end
				return "#" .. c:ToHex()
			end
		end
	end
	return "#7dff6e"
end

local function spawnRich(text: string, color: Color3?): string
	if string.find(text, "<font", 1, true) then return text end
	local art, who, mid, biome, tail = string.match(text, "^(An?%s+)(.-)(%s+is spawning in%s+)(.-)([!%.]*)$")
	if not art then return esc(text) end
	local col = "#" .. (color or Theme.GoldText):ToHex()
	return esc(art) .. "<font color=\"" .. col .. "\">" .. esc(who) .. "</font>" .. esc(mid)
		.. "<font color=\"" .. biomeHex(biome) .. "\">" .. esc(biome) .. "</font>" .. esc(tail)
end

-- SFA spawn announcement: big white text with a dark stroke at the top centre for 4 s (no backing)
local function showSpawn(item)
	if not annLayer then return end
	annShowing = true
	local w = math.min((ctx.W or 1000) - 40, 620)
	local y = if ctx.HudTop then ctx.HudTop() + 2 else annY
	local l = Theme.Text({ Name = "SpawnAnnounce", Text = spawnRich(tostring(item.text), item.color), Size = UDim2.fromOffset(w, 66),
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Max = 30, Stroke = 3, ZIndex = 3, Parent = annLayer })
	l.RichText = true
	l.TextWrapped = true
	l.TextYAlignment = Enum.TextYAlignment.Top
	pcall(function() (l :: any).Interactable = false end)
	Theme.Pop(l, 0.3, 0.7)
	Theme.Sound("announce")
	task.delay(4, function()
		Theme.Tween(l, 0.25, { TextTransparency = 1 })
		local st = l:FindFirstChildOfClass("UIStroke")
		if st then Theme.Tween(st, 0.25, { Transparency = 1 }) end
		task.wait(0.3)
		l:Destroy()
		annShowing = false
	end)
end

-- v10 admin ANNOUNCEMENT: big crowned banner (PanelAdmin.Banner) for 8 s; falls back to the normal banner
local function showAdmin(item): boolean
	if not annLayer then return false end
	local W = ctx.W or 1000
	local w = math.min(W - 30, 680)
	if not ctx.portrait then
		-- landscape: stay clear of the top-right column (LUCKY SNIPE card + SERVER LUCK banner, 236 wide + margins)
		w = math.min(w, math.max(440, W - 2 * 270))
	end
	local ok, f = pcall(function()
		local PanelAdmin = require(script.Parent:WaitForChild("PanelAdmin")) :: any
		return PanelAdmin.Banner(nil, tostring(item.text), w, 3)
	end)
	if not ok or typeof(f) ~= "Instance" then
		warn("[UI] admin banner error", f)
		return false
	end
	annShowing = true
	local y = (if ctx.HudTop then ctx.HudTop() else annY) + 6
	f.AnchorPoint = Vector2.new(0.5, 0)
	f.Position = UDim2.new(0.5, 0, 0, y)
	pcall(function() (f :: any).Interactable = false end)
	f.Parent = annLayer
	Theme.Pop(f, 0.4, 0.4)
	Theme.Sound("announce")
	task.delay(8, function()
		if f.Parent then
			Theme.Tween(Theme.ScaleOf(f), 0.22, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			task.wait(0.24)
			f:Destroy()
		end
		annShowing = false
	end)
	return true
end

local function showAnnounce(item)
	if not annLayer then return end
	if item.kind == "spawn" then
		showSpawn(item)
		return
	end
	if item.kind == "admin" and showAdmin(item) then
		return
	end
	annShowing = true
	local w = math.min((ctx.W or 1000) - 40, 640)
	if ctx.HudTop then annY = ctx.HudTop() + 2 end
	local f = New("Frame", { Name = "Announce", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, annY - 60), Size = UDim2.fromOffset(w, 40), ZIndex = 1, Parent = annLayer })
	Theme.Corner(f, 12)
	Theme.Stroke(f, 3, Theme.Ink, true)
	local col: Color3 = item.color or Theme.GoldText
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("10162a")),
		ColorSequenceKeypoint.new(0.5, Theme.Darker(col, 0.45)),
		ColorSequenceKeypoint.new(1, Color3.fromHex("10162a")),
	})
	g.Parent = f
	f.BackgroundTransparency = 0.1
	Theme.Gloss(f, 1, UDim.new(0, 12), 0.45, 0.75)
	local l = Theme.Text({ Text = tostring(item.text), Size = UDim2.new(1, -20, 1, -6), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Max = 24, Stroke = 3, Color = col, ZIndex = 2, Parent = f })
	Theme.Sound("announce") -- server-wide banner (rare catch / weather event)
	Theme.Tween(f, 0.35, { Position = UDim2.new(0.5, 0, 0, annY) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	task.delay(4.6, function()
		Theme.Tween(f, 0.25, { BackgroundTransparency = 1 })
		Theme.Tween(l, 0.25, { TextTransparency = 1 })
		local st = l:FindFirstChildOfClass("UIStroke")
		if st then Theme.Tween(st, 0.25, { Transparency = 1 }) end
		local fs = f:FindFirstChildOfClass("UIStroke")
		if fs then Theme.Tween(fs, 0.25, { Transparency = 1 }) end
		task.wait(0.3)
		f:Destroy()
		annShowing = false
	end)
end

function Popups.Announce(text: string, color: Color3?, kind: string?)
	if #annQueue >= 4 then
		-- drop the oldest non-admin item (admin announcements are never dropped)
		for i = 1, #annQueue do
			if annQueue[i].kind ~= "admin" then
				table.remove(annQueue, i)
				break
			end
		end
	end
	local item = { text = text, color = color, kind = kind }
	if kind == "admin" then
		-- jump ahead of queued catch / spawn banners (after other admin messages)
		local at = 1
		while annQueue[at] and annQueue[at].kind == "admin" do at += 1 end
		table.insert(annQueue, at, item)
	else
		table.insert(annQueue, item)
	end
end

-- y (design units) where the announce banner sits
function Popups.SetTop(y: number)
	annY = y
end

----------------------------------------------------------------------------
-- YOU CAUGHT banner (top centre, after the in-world catch cinematic)
----------------------------------------------------------------------------
local caughtFrame: Frame? = nil
local caughtToken = 0

function Popups.CaughtBanner(result: any, seconds: number?)
	if not annLayer or type(result) ~= "table" then return end
	local pet = result.pet
	if type(pet) ~= "table" or not C.Species[pet.s] then return end
	if caughtFrame then caughtFrame:Destroy() caughtFrame = nil end
	caughtToken += 1
	local token = caughtToken
	local W = math.min(440, (ctx.W or 1000) - 140)
	local f = New("Frame", { Name = "YouCaught", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 20, 0, 4), Size = UDim2.fromOffset(W, 96), ZIndex = 5, Parent = annLayer })
	caughtFrame = f
	local main = New("Frame", { Name = "Main", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
		ZIndex = 5, Parent = f })
	Theme.Corner(main, 14)
	Theme.Stroke(main, 4, Theme.Ink, true)
	Theme.Gradient(main, Theme.Colors.mint[1], Theme.Colors.mint[2], 90)
	Theme.Gloss(main, 5, UDim.new(0, 14), 0.45, 0.55)
	-- v13: inner rim in the monster's rarity colour (rarity colour = UI colour everywhere)
	do
		local sp = C.Species[pet.s]
		local _, rar = Theme.Rarity(tonumber(sp and sp.rarity) or 1)
		local rim = New("Frame", { Name = "RarityRim", BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6),
			ZIndex = 6, Parent = main })
		Theme.Corner(rim, 11)
		local rs = Theme.Stroke(rim, 3, if typeof(rar.color) == "Color3" then rar.color else Color3.new(1, 1, 1), true)
		if rar.rainbow or rar.color2 then
			local gg = Instance.new("UIGradient")
			gg.Color = if rar.rainbow then Theme.RainbowSeq() else ColorSequence.new(rar.color, rar.color2)
			gg.Parent = rs
		end
		pcall(function() (rim :: any).Interactable = false end)
	end
	Widgets.Icon("clover", f, UDim2.fromOffset(96, 87), UDim2.new(0, -48, 0.5, 0), Vector2.new(0, 0.5), 8)

	Theme.Text({ Name = "Head", Text = "YOU CAUGHT", Size = UDim2.new(1, -70, 0, 20), Position = UDim2.new(0.5, 18, 0, 6), AnchorPoint = Vector2.new(0.5, 0),
		Max = 20, Stroke = 1.5, StrokeColor = Color3.fromHex("eafff2"), Color = Color3.fromHex("1f3a2c"), ZIndex = 7, Parent = main })
	local okName, full = pcall(Config.FullName, pet)
	local nameL = Theme.Text({ Name = "Name", Text = string.upper(if okName then full else "???"), Size = UDim2.new(1, -70, 0, 38),
		Position = UDim2.new(0.5, 18, 0, 25), AnchorPoint = Vector2.new(0.5, 0), Max = 36, Stroke = 4, ZIndex = 7, Parent = main })
	Theme.ApplyMutation(nameL, pet.m)
	local odds = tonumber(result.odds)
	if not odds then
		local ok, o = pcall(Config.Odds, pet)
		odds = if ok then o else 1
	end
	Theme.Text({ Name = "Odds", Text = "1 in " .. Theme.Commas(odds :: number), Size = UDim2.new(1, -70, 0, 24), Position = UDim2.new(0.5, 18, 0, 64),
		AnchorPoint = Vector2.new(0.5, 0), Max = 24, Stroke = 3, ZIndex = 7, Parent = main })

	Theme.Pop(f, 0.35, 0.4)
	Theme.Sound("caught")
	if ctx.SetTopHidden then ctx.SetTopHidden(true) end
	task.delay(seconds or 4, function()
		if token ~= caughtToken or not f.Parent then return end
		Theme.Tween(Theme.ScaleOf(f), 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.22)
		if token == caughtToken then
			if ctx.SetTopHidden then ctx.SetTopHidden(false) end
			caughtFrame = nil
		end
		f:Destroy()
	end)
end

----------------------------------------------------------------------------
function Popups.Init(c: any, popupLayer: Frame, announceLayer: Frame)
	ctx = c
	layer = popupLayer
	annLayer = announceLayer
end

-- call every frame. busy = a roll/card/panel is open (popups wait for it)
function Popups.Step(busy: boolean)
	if not annShowing and #annQueue > 0 then
		local item = table.remove(annQueue, 1)
		local ok, err = pcall(showAnnounce, item)
		if not ok then
			annShowing = false
			warn("[UI] announce error", err)
		end
	end
	if current or busy or #queue == 0 then return end
	local item = table.remove(queue, 1)
	if owned(item.kind, item.index) then return end
	local ok, err = pcall(build, item.kind, item.index)
	if not ok then
		current = nil
		warn("[UI] unlock popup error", err)
	end
end

return Popups
