-- Snipe for Monsters :: toasts, unlock popups ("NEW GUN UNLOCKED!" / "NEW DUMMY UNLOCKED!"), YOU CAUGHT banner and the
-- server-wide announce banner. Look: UI/Gloss.luau (v19).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Store = require(script.Parent.Parent:WaitForChild("Store"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local New = Theme.New
local C: any = Config
local Popups = {}

local ctx: any
local layer: Frame? = nil
local annLayer: Frame? = nil
local queue: { { kind: string, index: number, life: number? } } = {}
local current: Frame? = nil
local currentItem: any = nil -- what it shows: { kind, index, since }
local annQueue: { any } = {}
local annShowing = false
local annY = 112

----------------------------------------------------------------------------
-- toasts (init.luau UI.Toast builds through here): a Gloss.Toast in the colour of its meaning (reward = green / warm,
-- info = blue "i", error = red "!") with a white or gold icon bubble, newest at the bottom, max 3 (the oldest shrinks
-- away), 2.6 s life.
----------------------------------------------------------------------------
local toastList: { any } = {}
local toastOrder = 0
local toastHolder: Instance? = nil
local caughtFrame: Frame? = nil -- YOU CAUGHT banner

-- while a popup or the YOU CAUGHT banner is on top, the toasts line up below it instead of covering its button
local function placeToasts()
	local h = toastHolder
	if not h or not h.Parent then return end
	local pad = h:FindFirstChildOfClass("UIPadding") or New("UIPadding", { Parent = h })
	local need = if current then 154 elseif caughtFrame then 122 else 0
	pad.PaddingTop = UDim.new(0, math.max(0, need - (h :: Frame).Position.Y.Offset))
end

local function toastRole(color: Color3?): (string, Color3)
	if typeof(color) ~= "Color3" then return "info", Theme.Role.Info end
	local h, sat, v = color:ToHSV()
	if sat < 0.2 then return "info", Theme.Role.Info end
	if h < 0.04 or h > 0.93 then return "error", Theme.Role.Cant end
	if h >= 0.08 and h <= 0.45 then return "reward", color end -- yellow..green = reward
	if h > 0.45 and h < 0.75 then return "info", color end
	return "reward", color
end

local MID = Vector2.new(0.5, 0.5)

local function bar(parent: Instance, x: number, y: number, w: number, h: number, rot: number, color: Color3, z: number)
	local f = New("Frame", { Name = "Bar", BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = MID, Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h), Rotation = rot, ZIndex = z, Parent = parent })
	Theme.Corner(f, UDim.new(0.5, 0))
end

-- drawn check mark: outline first, white on top
local function check(ink: Color3): (Instance, number) -> ()
	return function(parent: Instance, z: number)
		for pass = 1, 2 do
			local grow = if pass == 1 then 0.13 else 0
			local c = if pass == 1 then ink else Theme.White
			bar(parent, 0.36, 0.59, 0.16 + grow, 0.36 + grow, -42, c, z + pass - 1)
			bar(parent, 0.58, 0.49, 0.16 + grow, 0.62 + grow, 38, c, z + pass - 1)
		end
	end
end

function Popups.Toast(holder: Instance, text: string, color: Color3?, W: number?)
	if not holder then return end
	toastHolder = holder
	placeToasts()
	for _, o in ipairs(toastList) do -- the same words again: the one on screen jumps instead of a pile of them
		if o.Words == text and o.Row.Parent == holder then
			o.At = os.clock()
			Theme.Punch(o.Holder, 0.1)
			return o.Row
		end
	end
	toastOrder += 1
	local role, col = toastRole(color)
	local H, tsz, left = 44, 22, 15 -- left = room for the icon that pokes out
	local w = math.clamp(Theme.TextWidth(tostring(text), tsz) + 86, 170, math.min((W or 1000) - 40, 480))
	local f = New("Frame", { Name = "Toast", BackgroundTransparency = 1, Size = UDim2.fromOffset(w, H), LayoutOrder = toastOrder, ZIndex = 1, Parent = holder })
	-- green and red are the kit's own candy colours; anything warm in between keeps its own hue
	local h = col:ToHSV()
	local paint: any = if role == "error" then "red" elseif role == "info" and typeof(color) ~= "Color3" then "blue"
		elseif role == "reward" and h > 0.22 then "green" else col
	local t = Gloss.Toast({ Name = "Body", Parent = f, Position = UDim2.fromOffset(left, 0), Size = UDim2.new(1, -left, 0, H), H = H, Color = paint, Time = 0,
		Text = tostring(text), Max = tsz, Icon = if role == "error" then "!" elseif role == "info" then "i" else nil,
		IconMake = if role == "reward" then check(Gloss.Ink("gold")) else nil, IconColor = if role == "reward" then "gold" else "white" })
	local function leave()
		local i = table.find(toastList, t)
		if i then table.remove(toastList, i) end
		t:Dismiss()
		if not Theme.Calm() then Theme.Tween(f, 0.16, { Size = UDim2.fromOffset(w, 0) }) end -- (the ones below close up)
		task.delay(0.18, function() f:Destroy() end)
	end
	t.Leave, t.Words, t.Row, t.At = leave, text, f, os.clock()
	table.insert(toastList, t)
	while #toastList > 3 do toastList[1].Leave() end
	local life = if role == "error" then math.clamp(1 + #tostring(text) * 0.045, 1.6, 2.6) else 2.6 -- (a short "no" does not hang around)
	local function timeUp()
		if not f.Parent or not table.find(toastList, t) then return end
		local more = life - (os.clock() - t.At)
		if more > 0.05 then task.delay(more, timeUp) else leave() end
	end
	task.delay(life, timeUp)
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

-- the real gun / dummy model as a still picture. nil if it cannot be built
local function modelPicture(parent: Instance, kind: string, index: number, z: number): ViewportFrame?
	local ok, view = pcall(function()
		local MK = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelKit", 5) :: ModuleScript) :: any
		local isGun = kind == "gun"
		local src = if isGun then MK.BuildBlaster(index) else MK.BuildDummy(index)
		local m = Instance.new("Model")
		for _, ch in ipairs(src:GetChildren()) do ch.Parent = m end
		src:Destroy()
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true
			elseif d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Sound") or d:IsA("BaseScript") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("BillboardGui") then
				d:Destroy()
			end
		end
		local vpf = New("ViewportFrame", { Name = "Picture", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = MID, Ambient = Color3.fromRGB(190, 190, 200), LightColor = Theme.White, LightDirection = Vector3.new(-0.5, -1, -0.7), ZIndex = z })
		local world = Instance.new("WorldModel")
		world.Parent = vpf
		m.Parent = world
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		cam.Parent = vpf
		vpf.CurrentCamera = cam
		local bcf, size = m:GetBoundingBox()
		local centre = bcf.Position
		local span = math.max(size.X, size.Y, size.Z)
		-- gun: side view of its longest axis, muzzle up. dummy: from the front, a bit from the left and above
		local dir = if not isGun then Vector3.new(-0.45, 0.28, 1) elseif size.X >= size.Z then Vector3.new(0.15, 0.2, 1) else Vector3.new(1, 0.2, 0.15)
		local dist = span * 0.5 / math.tan(math.rad(15)) * (if isGun then 1.02 else 1.12)
		cam.CFrame = CFrame.lookAt(centre + dir.Unit * dist, centre) * CFrame.Angles(0, 0, math.rad(if isGun then -22 else 0))
		vpf.Parent = parent
		return vpf
	end)
	if not ok then
		warn("[UI] unlock picture failed", kind, index, view)
		return nil
	end
	return view
end

-- shared by the popups at the top of the screen: they drop in from above, the picture lands on them a beat later, then they hold
-- still; they leave the way they came. One at a time (Popups.Step, tuckAway).
local function dropIn(f: Frame, tile: GuiObject, H: number)
	Theme.Enter(f, { from = 0.7, dy = -(H + 50), feel = "window" })
	if Theme.Reduced() then return end -- (faded in with the card)
	Theme.Enter(tile, { from = 1.75, turn = 22, feel = { 4.2, 0.4 }, delay = 0.1 })
	if not Theme.Calm() then
		task.delay(0.2, function() -- it hits
			if f.Parent then Theme.Punch(f, -0.05) end
		end)
	end
end

local function flyOut(f: Frame, H: number, done: (() -> ())?)
	pcall(function() (f :: any).Interactable = false end)
	local fin = done or function() f:Destroy() end
	if Theme.Calm() then
		if Theme.Reduced() then Theme.Fade(f, false, 0.12) end
		task.delay(0.13, fin)
		return
	end
	local at = Theme.Rest(f, "Position")
	Theme.Tween(f, 0.24, { Position = at - UDim2.fromOffset(0, H + 60) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.delay(0.25, fin)
end

local function close(f: Frame)
	if current ~= f then return end
	current, currentItem = nil, nil
	placeToasts()
	Theme.Sound("close")
	if ctx.SetTopHidden then ctx.SetTopHidden(false, "unlock") end
	flyOut(f, 140)
end

-- a window opens or a monster was caught while an unlock popup is up: it goes, and comes back later if there was no time to read it
local function tuckAway()
	local f, item = current, currentItem
	if not f then return end
	close(f)
	if item and os.clock() - item.since < 3 then
		table.insert(queue, 1, { kind = item.kind, index = item.index, life = 7 })
	end
end

-- "NEW GUN UNLOCKED!": indigo card with a purple header, the real model in a tilted tile that breaks out of the card,
-- its name, one big green BUY button with the price in it, thin gold bar that runs out.
local LIFE = 12
local function build(kind: string, index: number, life: number?)
	if not layer then return end
	local isGun = kind == "gun"
	local item = if isGun then C.Guns[index] else C.Dummies[index]
	if not item then return end
	local Z = 2
	local W, Hh, HEAD, PIC = 392, 134, 38, 112
	local f = New("Frame", { Name = "Unlock", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, if ctx.portrait then -80 else 6, 0, 8), Size = UDim2.fromOffset(W, Hh), ZIndex = Z, Parent = layer })
	current, currentItem = f, { kind = kind, index = index, since = os.clock() }
	placeToasts()
	if ctx.SetTopHidden then ctx.SetTopHidden(true, "unlock") end
	local card = Gloss.Card({ Name = "Body", Parent = f, Size = UDim2.fromScale(1, 1), H = Hh, ZIndex = Z, Color = "purple", Radius = 20 })
	local body = card.Holder
	local pal = Gloss.Palette("purple")
	local head = Gloss.Header({ Name = "Header", Parent = body, Size = UDim2.new(1, 0, 0, HEAD), ZIndex = Z + 1, Color = "purple", Radius = 20, Pattern = false }).Holder
	local x0 = PIC + 14
	Gloss.Title({ Name = "Title", Parent = head, Text = if isGun then "NEW GUN UNLOCKED!" else "NEW DUMMY UNLOCKED!", Size = UDim2.new(1, -x0 - 38, 1, -8),
		Position = UDim2.fromOffset(x0, 2), XAlign = "Left", Max = 24, TextStroke = 3, Ink = pal.ink, ZIndex = Z + 4 })
	local x = Gloss.Close({ Parent = f, Diameter = 40, AnchorPoint = MID, Position = UDim2.new(1, -8, 0, 10), ZIndex = Z + 12, OnClick = function() close(f) end })
	Gloss.Touch(x.Btn, 40, 40, ctx.s)

	-- picture: background in the item's rarity (gun) or a warm straw colour (dummy)
	local rar = if isGun then C.Rarities[tonumber(item.rarity) or 1] else nil
	local tint: any = if rar then (Gloss.Colors.Rarity[rar.name] or rar.color) else "gold"
	local tile = Gloss.Bubble({ Name = "Tile", Parent = f, Size = UDim2.fromOffset(PIC, PIC), Position = UDim2.fromOffset(-10, 8), Color = tint, Radius = 26,
		Glint = false, ZIndex = Z + 6 })
	tile.Holder.Rotation = -4
	if not modelPicture(tile.Content, kind, index, Z + 10) then
		Widgets.Icon(if isGun then "rifle" else "dummy", tile.Content, UDim2.fromScale(0.8, 0.74), UDim2.fromScale(0.5, 0.5), MID, Z + 10)
	end

	Theme.Text({ Name = "Name", Text = if isGun then tostring(item.name) else tostring(item.name) .. " Dummy", Size = UDim2.fromOffset(W - x0 - 16, 28),
		Position = UDim2.fromOffset(x0, HEAD + 5), Max = 25, Stroke = 3, StrokeColor = Gloss.Colors.Window.Outline, XAlign = "Left", ZIndex = Z + 3, Parent = body })

	local bw, bh = W - x0 - 14, 48
	local spot = New("Frame", { Name = "BuySpot", BackgroundTransparency = 1, AnchorPoint = MID, Position = UDim2.fromOffset(x0 + bw / 2, HEAD + 36 + bh / 2),
		Size = UDim2.fromOffset(bw, bh), ZIndex = Z + 4, Parent = body })
	local buy = Gloss.BubbleButton({ Parent = spot, Name = "Buy", Color = "green", Size = UDim2.fromOffset(bw, bh), ZIndex = Z + 4, OnClick = function()
		-- success / fail sounds come from UI.Action (buy / upgrade / err)
		ctx.Action(if isGun then "BuyGun" else "BuyDummy", index)
		close(f)
	end })
	Gloss.Touch(buy.Btn, bw, bh, ctx.s)
	-- "BUY [money] 9B", centred as one group
	local price = Config.Format(tonumber(item.cost) or 0)
	local wBuy, wPrice = Theme.TextWidth("BUY", 28) + 6, Theme.TextWidth(price, 26) + 6
	local x1 = (bw - wBuy - 40 - wPrice) / 2
	for _, t in ipairs({ { "BUY", x1, wBuy, 28, Theme.White }, { price, x1 + wBuy + 40, wPrice, 26, Color3.fromHex("f4ffb0") } }) do
		Theme.Text({ Name = t[1], Text = t[1], Size = UDim2.new(0, t[3], 1, -6), Position = UDim2.new(0, t[2], 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), Max = t[4],
			Stroke = 3, StrokeColor = buy.Pal.ink, Color = t[5], ZIndex = Z + 8, Parent = buy.Content })
	end
	Widgets.Icon("money", buy.Content, UDim2.fromOffset(34, 30), UDim2.new(0, x1 + wBuy + 19, 0.5, 0), MID, Z + 8)

	-- timer bar
	local left = New("Frame", { Name = "Timer", BackgroundColor3 = Color3.fromHex("ffd23a"), BorderSizePixel = 0,
		Position = UDim2.new(0, x0, 1, -9), Size = UDim2.new(1, -x0 - 14, 0, 4), ZIndex = Z + 3, Parent = body })
	Theme.Corner(left, UDim.new(1, 0))
	local T = life or LIFE
	Theme.Tween(left, T, { Size = UDim2.new(0, 0, 0, 4) }, Enum.EasingStyle.Linear)

	dropIn(f, tile.Holder, Hh)
	if not Theme.Reduced() then Theme.Enter(spot, { from = 0.4, delay = 0.2 }) end -- the button comes last: that is what to press
	Theme.Nudge(spot, 2.2, 4, function()
		buy:Sweep()
		return true
	end)
	Theme.Sound("reveal")
	task.delay(T, function()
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

-- spawn announcement: big white text with a dark blue outline at the top centre for 4 s (no backing)
local function showSpawn(item)
	if not annLayer then return end
	annShowing = true
	local w = math.min((ctx.W or 1000) - 40, 620)
	local y = if ctx.HudTop then ctx.HudTop() + 2 else annY
	local l = Theme.Text({ Name = "SpawnAnnounce", Text = spawnRich(tostring(item.text), item.color), Size = UDim2.fromOffset(w, 66),
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Max = 30, Stroke = 3.5, StrokeColor = Gloss.Colors.Window.Outline,
		ZIndex = 3, Parent = annLayer })
	l.RichText = true
	l.TextWrapped = true
	l.TextYAlignment = Enum.TextYAlignment.Top
	pcall(function() (l :: any).Interactable = false end)
	Theme.Enter(l, { from = 0.5, dy = -16 })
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
	Theme.Enter(f, { from = 0.6, dy = -120, feel = "window" })
	Theme.Sound("announce")
	task.delay(8, function()
		if f.Parent then
			flyOut(f, 180)
			task.wait(0.26)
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
	if ctx.HudTop then annY = ctx.HudTop() + 2 end
	if current then annY = math.max(annY, 154) end -- (under the unlock popup, not on it)
	local text = tostring(item.text)
	local H = 42
	local w = math.clamp(Theme.TextWidth(text, 23) + 84, 240, math.min((ctx.W or 1000) - 40, 640))
	-- candy bar in the colour of the news, white text in that colour's own dark outline
	local b = Gloss.Bubble({ Name = "Announce", Parent = annLayer, Size = UDim2.fromOffset(w, H), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, annY),
		Color = item.color or "gold", Text = text, Max = 23, Radius = 16, Lip = 4, TextStroke = 3, ZIndex = 1 })
	local f = b.Holder
	pcall(function() (f :: any).Interactable = false end)
	Theme.Sound("announce") -- server-wide banner (rare catch / weather event)
	Theme.Enter(f, { from = 0.6, dy = -(annY + 50), feel = "window" })
	task.delay(0.5, function() Gloss.Sweep(b.Face, b.Radius, 2) end)
	task.delay(4.6, function()
		Theme.Leave(f, 0.18, nil, 0, -20)
		task.wait(0.2)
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
local caughtToken = 0

function Popups.CaughtBanner(result: any, seconds: number?)
	if not annLayer or type(result) ~= "table" then return end
	local pet = result.pet
	if type(pet) ~= "table" or not C.Species[pet.s] then return end
	tuckAway()
	local old = caughtFrame
	if old then -- the next one is here already: the old one makes room
		caughtFrame = nil
		flyOut(old, 110)
	end
	caughtToken += 1
	local token = caughtToken
	local W, H = math.min(440, (ctx.W or 1000) - 140), 96
	local f = New("Frame", { Name = "YouCaught", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 24, 0, 8), Size = UDim2.fromOffset(W, H), ZIndex = 5, Parent = annLayer })
	caughtFrame = f
	placeToasts()
	-- rarity colour = UI colour everywhere: the whole banner is a bubble in it, the caught monster sits in a white tile
	local sp = C.Species[pet.s]
	local _, rar = Theme.Rarity(tonumber(sp and sp.rarity) or 1)
	local main = Gloss.Bubble({ Name = "Main", Parent = f, Size = UDim2.fromScale(1, 1), H = H, Radius = 26, ZIndex = 5, Glint = false,
		Color = Gloss.Colors.Rarity[rar.name] or (if typeof(rar.color) == "Color3" then rar.color else "blue") })
	local ink = main.Pal.ink
	if rar.rainbow or rar.color2 then
		-- top rarities also wear their colours as the outline
		main.Outline.Color = Theme.White
		main.Outline.Thickness = 5
		New("UIGradient", { Color = if rar.rainbow then Theme.RainbowSeq() else ColorSequence.new(rar.color, rar.color2), Parent = main.Outline })
	end
	local PIC = 104
	local tile = Gloss.Bubble({ Name = "Tile", Parent = f, Size = UDim2.fromOffset(PIC, PIC), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -42, 0.5, 0),
		Color = "white", Radius = 26, Glint = false, ZIndex = 9 })
	tile.Holder.Rotation = -5
	Thumbs.Make({ Parent = tile.Content, s = pet.s, m = pet.m, Now = true, Size = UDim2.fromScale(1.04, 1.04), Position = UDim2.fromScale(0.5, 0.48), AnchorPoint = MID, ZIndex = 13 })

	local tx, tw = PIC - 42 + 10, W - (PIC - 42) - 26
	local function row(name: string, text: string, y: number, h: number, max: number, stroke: number): TextLabel
		return Theme.Text({ Name = name, Text = text, Size = UDim2.fromOffset(tw, h), Position = UDim2.fromOffset(tx, y), Max = max, Stroke = stroke, StrokeColor = ink,
			ZIndex = 9, Parent = main.Content })
	end
	row("Head", "YOU CAUGHT", 6, 21, 19, 2.5)
	local okName, full = pcall(Config.FullName, pet)
	local nameL = row("Name", string.upper(if okName then full else "???"), 26, 38, 35, 4)
	Theme.ApplyMutation(nameL, pet.m)
	local odds = tonumber(result.odds)
	if not odds then
		local ok, o = pcall(Config.Odds, pet)
		odds = if ok then o else 1
	end
	local oddsL = row("Odds", "1 in " .. Theme.Commas(odds :: number), 63, 24, 21, 3)

	dropIn(f, tile.Holder, H)
	if not Theme.Calm() then
		for i, l in ipairs({ nameL, oddsL }) do -- who it is, then how rare: one after the other
			Theme.Enter(l, { from = 0.55, feel = "part", delay = 0.12 + i * 0.09 })
		end
		task.delay(0.17, function() -- the picture hits the banner
			if f.Parent then
				Theme.Burst(tile.Holder, UDim2.fromScale(0.5, 0.5), 5, { main.Pal.mid, main.Pal.hi, Theme.White }, 12, 92)
			end
		end)
	end
	Theme.Sound("caught")
	if ctx.SetTopHidden then ctx.SetTopHidden(true) end
	task.delay(seconds or 4, function()
		if token ~= caughtToken or not f.Parent then return end
		flyOut(f, H)
		task.wait(0.22)
		if token == caughtToken then
			if ctx.SetTopHidden then ctx.SetTopHidden(false) end
			caughtFrame = nil
			placeToasts()
		end
	end)
end

----------------------------------------------------------------------------
function Popups.Init(c: any, popupLayer: Frame, announceLayer: Frame)
	ctx = c
	ctx.TopBusy = function(): boolean return current ~= nil or caughtFrame ~= nil or #queue > 0 end -- (LikeCard waits for it)
	layer = popupLayer
	annLayer = announceLayer
end

-- call every frame. busy = a roll/card/panel is open (popups wait for it)
function Popups.Step(busy: boolean)
	-- (news waits while YOU CAUGHT is up; an announcement of the owner does not)
	if not annShowing and #annQueue > 0 and (caughtFrame == nil or annQueue[1].kind == "admin") then
		local item = table.remove(annQueue, 1)
		local ok, err = pcall(showAnnounce, item)
		if not ok then
			annShowing = false
			warn("[UI] announce error", err)
		end
	end
	if current and busy then tuckAway() end
	if current or busy or caughtFrame or #queue == 0 then return end
	local item = table.remove(queue, 1)
	if owned(item.kind, item.index) then return end
	local ok, err = pcall(build, item.kind, item.index, item.life)
	if not ok then
		current, currentItem = nil, nil
		warn("[UI] unlock popup error", err)
	end
end

return Popups
