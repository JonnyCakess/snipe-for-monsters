-- Snipe for Monsters :: UI root module (agent E). See SPEC.md "UI".
-- Builds ScreenGui "SnipeUI" (HUD, panels, dice, card, toasts) plus a helper ScreenGui "SnipeUIScope"
-- (no safe-area insets) for the things that must line up with the camera: scope vignette, crosshair, floats.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local GuiService = game:GetService("GuiService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(Shared:WaitForChild("Net"))
local Store = require(script.Parent:WaitForChild("Store"))

local Theme = require(script:WaitForChild("Theme"))
local Widgets = require(script:WaitForChild("Widgets"))
local Thumbs = require(script:WaitForChild("Thumbs"))
local Hud = require(script:WaitForChild("Hud"))
local Dice = require(script:WaitForChild("Dice"))
local Card = require(script:WaitForChild("Card"))
local Panels = require(script:WaitForChild("Panels"))
local Popups = require(script:WaitForChild("Popups"))

local New = Theme.New

local UI = {}
UI.Thumbs = Thumbs
UI.Widgets = Widgets
UI.Theme = Theme

local inited = false
local binds: { [string]: (...any) -> () } = {}
local ctx: any = {}
local gui: ScreenGui? = nil
local scopeGui: ScreenGui? = nil
local root: Frame? = nil
local rootScale: UIScale? = nil
local full: Frame? = nil
local toastHolder: Frame? = nil
local rollLayer: Frame? = nil
local eggBusy = false -- an OpenEgg action/roll is running
local eggFailAt = -100 -- os.clock() of the last OpenEgg that did not play (auto-open backs off 10 s)
local eggSeen = -1 -- total unopened eggs at the last snapshot (-1 = no snapshot yet)
local shownGun: { [number]: boolean } = {}
local shownDum: { [number]: boolean } = {}

local mode = "base"
local rolling = false
local rollQueue: { any } = {}
local toasts: { Frame } = {}
local toastOrder = 0
local floats: { any } = {}
local lastUnlocked: number? = nil
local lastCash: number? = nil
local lastCashAt = 0
local helpShown = false
local camConn: RBXScriptConnection? = nil

----------------------------------------------------------------------------
-- helpers exposed to child modules through ctx
----------------------------------------------------------------------------
local function fire(name: string, ...)
	local fn = binds[name]
	if fn then
		local ok, err = pcall(fn, ...)
		if not ok then
			warn("[UI] bind '" .. name .. "' failed:", err)
		end
	elseif name == "Mode" then
		UI.SetMode((...))
	end
end

function UI.Toast(text: string, color: Color3?)
	if not toastHolder then return end
	-- v13: styled + stacked by Popups.Toast (role chip, slide-in, max 3); the code below is the fallback
	if type(Popups.Toast) == "function" then
		local ok = pcall(Popups.Toast, toastHolder, text, color, ctx.W)
		if ok then return end
	end
	toastOrder += 1
	local w = math.min((ctx.W or 1000) - 40, 480)
	local f = New("Frame", {
		Name = "Toast",
		BackgroundColor3 = Color3.fromHex("10162a"),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(w, 40),
		LayoutOrder = toastOrder,
		ZIndex = 1,
	})
	Theme.Corner(f, 14)
	Theme.Stroke(f, 2.5, Theme.Ink, true)
	Theme.Text({ Text = tostring(text), Size = UDim2.new(1, -20, 1, -8), Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5), Max = 24, Stroke = 2.5, Color = color or Theme.White, ZIndex = 2, Parent = f })
	f.Parent = toastHolder
	Theme.Pop(f, 0.3, 0.5)
	table.insert(toasts, f)
	while #toasts > 3 do
		local old = table.remove(toasts, 1)
		if old then old:Destroy() end
	end
	task.delay(2.6, function()
		if not f.Parent then return end
		Theme.Tween(Theme.ScaleOf(f), 0.2, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.2)
		local i = table.find(toasts, f)
		if i then table.remove(toasts, i) end
		f:Destroy()
	end)
end

-- success sound per Action name (failures play "err"); OpenEgg/QuestClaim rolls play their own reveal sounds
local ACTION_SOUND: { [string]: string } = {
	BuyGun = "buy", EquipGun = "equip", BuyDummy = "upgrade", BuyCap = "upgrade", BuyDummySign = "upgrade",
	BuyCapSign = "upgrade", Place = "equip", PickUp = "close", Sell = "sell", SellAll = "sell", EquipBest = "equip",
	Chest = "claim", Code = "claim", Train2x = "bubble_claim", QuestReroll = "tab", QuestClaim = "quest", DevGrant = "buy",
}

function UI.Action(name: string, arg: any?, cb: ((any) -> ())?)
	task.spawn(function()
		local ok, res = pcall(function()
			return Net.Get("Action"):InvokeServer(name, arg)
		end)
		if not ok then
			warn("[UI] Action failed", name, res)
			UI.Toast("Something went wrong!", Theme.FailRed)
			Theme.Sound("err")
			-- still call back (res = nil) so callers can release their in-flight guards immediately
			if cb then
				local ok2, err = pcall(cb, nil)
				if not ok2 then warn("[UI] Action callback error", err) end
			end
			return
		end
		if type(res) == "table" then
			if res.msg and res.msg ~= "" then
				UI.Toast(tostring(res.msg), if res.ok then Theme.OkGreen else Theme.FailRed)
			end
			if not res.ok then
				Theme.Sound("err")
			elseif ACTION_SOUND[name] then
				Theme.Sound(ACTION_SOUND[name])
			end
		end
		if cb then
			local ok2, err = pcall(cb, res)
			if not ok2 then warn("[UI] Action callback error", err) end
		end
	end)
end

----------------------------------------------------------------------------
-- layout / scaling
----------------------------------------------------------------------------
local function layout()
	if not gui or not root or not rootScale or not full or not scopeGui then return end
	local cam = Workspace.CurrentCamera
	local vp = scopeGui.AbsoluteSize
	if vp.X < 2 or vp.Y < 2 then
		vp = if cam then cam.ViewportSize else Vector2.new(1000, 560)
	end
	local A = gui.AbsoluteSize
	if A.X < 2 or A.Y < 2 then A = vp end
	local portrait = A.Y > A.X
	local s
	if portrait then
		s = math.min(A.X / 620, A.Y / 1000)
	else
		s = math.min(A.X / 1000, A.Y / 560)
	end
	s = math.clamp(s, 0.6, 1.25)
	local W, H = A.X / s, A.Y / s
	rootScale.Scale = s
	root.Size = UDim2.fromOffset(W, H)
	ctx.s, ctx.W, ctx.H, ctx.portrait = s, W, H, portrait

	-- Roblox top bar: height of its button row and the free span between its left and right buttons (pixels)
	local rootPos = root.AbsolutePosition
	local barH, freeL, freeR = 58, 170, 70
	pcall(function()
		local y = GuiService:GetGuiInset().Y
		if y > 0 then barH = y end
	end)
	pcall(function()
		local r: Rect = (GuiService :: any).TopbarInset
		if r and r.Max.X > r.Min.X + 10 then
			freeL = r.Min.X - rootPos.X + 8
			freeR = math.max(0, vp.X - r.Max.X) + 8
			if r.Height > 0 then barH = r.Height + r.Min.Y end
		end
	end)
	ctx.topInset = (barH + 6 - math.max(0, rootPos.Y)) / s
	ctx.topFreeL = freeL / s
	ctx.topFreeR = freeR / s
	ctx.hotbar = ctx.hotbar or 56 -- custom hotbar band (Hud.Layout sets the real value)
	ctx.rootOffsetY = rootPos.Y

	Hud.Layout(W, H, s, vp, portrait)
	local tb = Hud.TopBottom()
	Popups.SetTop(tb + 2)
	if toastHolder then
		toastHolder.AnchorPoint = Vector2.new(0.5, 0)
		toastHolder.Position = UDim2.new(0.5, 0, 0, tb + 48)
		toastHolder.Size = UDim2.fromOffset(math.min(480, W - 40), 150)
	end
	Panels.Relayout()
end

local function bindCamera()
	if camConn then
		camConn:Disconnect()
		camConn = nil
	end
	local cam = Workspace.CurrentCamera
	if cam then
		camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	end
	layout()
end

----------------------------------------------------------------------------
-- snapshot handling
----------------------------------------------------------------------------
local function onSnap(snap)
	if type(snap) ~= "table" then return end
	local u = tonumber(snap.unlocked)
	if u then
		if lastUnlocked and u > lastUnlocked then
			-- the server already sends a Notify toast ("NEW BIOME UNLOCKED: ...") on unlock; only play the sound here
			if Config.Biomes[u] then
				Theme.Sound("unlock")
			end
		end
		lastUnlocked = u
	end
	-- cash tick: a lump gain beyond passive income (sale, chest, quest, code...)
	local cashNow = tonumber(snap.cash) or 0
	local inc = math.max(0, tonumber(snap.income) or 0)
	if lastCash and cashNow > lastCash + 1 + inc * ((os.clock() - lastCashAt) * 1.5 + 2) then
		Theme.Sound("cash_tick")
	end
	lastCash = cashNow
	lastCashAt = os.clock()
	-- "NEW GUN / DUMMY UNLOCKED!" popups: first time this session an item above the current one is affordable
	local cash = tonumber(snap.cash) or 0
	local C: any = Config
	local function scan(list: any, cur: number, shown: { [number]: boolean }, kind: string)
		if type(list) ~= "table" then return end
		local best = nil
		for i = cur + 1, #list do
			local cost = tonumber(list[i].cost) or math.huge
			if cost <= cash and not shown[i] then
				best = i
			end
		end
		if best then
			for i = cur + 1, best do shown[i] = true end
			UI.ShowUnlock(kind, best)
		end
	end
	-- guns: compare against the highest OWNED gun (snap.gun is the equipped one and can be lower after EquipGun)
	local ownedHi = tonumber(snap.ownedGuns) or tonumber(snap.gun) or 1
	if type(snap.guns) == "table" then
		for i = #C.Guns, 1, -1 do
			if snap.guns[i] == true then ownedHi = math.max(ownedHi, i) break end
		end
	end
	scan(C.Guns, ownedHi, shownGun, "gun")
	scan(C.Dummies, tonumber(snap.dum) or 1, shownDum, "dummy")

	-- bought-but-unopened eggs (Robux Scaled/Rainbow): open them one at a time and play the roll
	if type(snap.eggs) == "table" then
		local total = 0
		for _, n in pairs(snap.eggs) do total += math.max(0, tonumber(n) or 0) end
		if total > 0 and not eggBusy and (total > eggSeen or os.clock() - eggFailAt > 10) then
			UI.OpenEggs()
		end
		eggSeen = total
	end

	if snap.seen == false and not helpShown then
		helpShown = true
		UI.OpenPanel("Help")
	elseif snap.seen then
		helpShown = true
	end
	Panels.Refresh(false)
end

----------------------------------------------------------------------------
-- rolls
----------------------------------------------------------------------------
local function runRolls()
	if rolling then return end
	rolling = true
	task.spawn(function()
		while #rollQueue > 0 do
			local item = table.remove(rollQueue, 1)
			if rollLayer and type(item.result) == "table" then
				-- the catch plays in the world: close any open window (e.g. Quests after claiming the egg reward)
				if Panels.IsOpen() then Panels.Close() end
				-- in-world catch cinematic (CONTROLS binds "RollStage"): "start" before the dice, "done" after the card
				ctx.Stage("start", item.result)
				local ok, err = pcall(Dice.Play, rollLayer, item.result, ctx)
				if not ok then warn("[UI] dice error", err) end
				ok, err = pcall(Card.Show, rollLayer, item.result, ctx)
				if not ok then warn("[UI] card error", err) end
				-- never leave a full-screen input-sinking overlay behind after an error
				for _, ch in ipairs(rollLayer:GetChildren()) do
					if ch.Name == "DiceLayer" or ch.Name == "CardOverlay" then ch:Destroy() end
				end
				ctx.Stage("done", item.result)
				UI.CaughtBanner(item.result)
			end
			if item.cb then
				local ok, err = pcall(item.cb)
				if not ok then warn("[UI] onClosed error", err) end
			end
		end
		rolling = false
	end)
end

----------------------------------------------------------------------------
-- per-frame
----------------------------------------------------------------------------
local function step(dt: number)
	Hud.Step(dt)
	Popups.Step(rolling or Panels.IsModal())
	if #floats > 0 then
		local cam = Workspace.CurrentCamera
		for i = #floats, 1, -1 do
			local f = floats[i]
			f.t += dt
			if f.t >= 0.9 or not f.lbl.Parent or not cam then
				f.lbl:Destroy()
				table.remove(floats, i)
			else
				local v, onScreen = cam:WorldToViewportPoint(f.pos)
				if not onScreen or v.Z <= 0 then
					f.lbl.Visible = false
				else
					local s = ctx.s or 1
					local k = f.t / 0.9
					f.lbl.Visible = true
					f.lbl.Position = UDim2.fromOffset(v.X, v.Y - 70 * s * k)
					local a = math.clamp((k - 0.5) / 0.5, 0, 1)
					if f.group then
						f.lbl.GroupTransparency = a
					else
						f.lbl.TextTransparency = a
						if f.stroke then f.stroke.Transparency = a end
					end
				end
			end
		end
	end
end

----------------------------------------------------------------------------
-- public API
----------------------------------------------------------------------------
function UI.Init()
	if inited then return end
	inited = true
	local player = Players.LocalPlayer
	local pg = player:WaitForChild("PlayerGui")
	for _, n in ipairs({ "SnipeUI", "SnipeUIScope" }) do
		local old = pg:FindFirstChild(n)
		if old then old:Destroy() end
	end

	scopeGui = New("ScreenGui", {
		Name = "SnipeUIScope",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 4,
	})
	pcall(function()
		local g: any = scopeGui
		g.ScreenInsets = Enum.ScreenInsets.None
	end)
	full = New("Frame", { Name = "Full", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = scopeGui })

	gui = New("ScreenGui", {
		Name = "SnipeUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 5,
	})
	-- stay inside the device safe area (notches) but use the top-bar row: the range bar sits centred between
	-- Roblox's top-bar buttons, the left column starts below them (see layout()). Scope/crosshair/floats live
	-- in SnipeUIScope (no insets).
	pcall(function()
		local g: any = gui
		g.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)
	root = New("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromOffset(1000, 560), Parent = gui })
	rootScale = New("UIScale", { Parent = root })

	local panelLayer = New("Frame", { Name = "Panels", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = root })
	rollLayer = New("Frame", { Name = "Roll", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = root })
	local popupLayer = New("Frame", { Name = "Popups", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = root })
	local announceLayer = New("Frame", { Name = "Announce", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = root })
	pcall(function()
		(popupLayer :: any).Interactable = true
	end)
	toastHolder = New("Frame", { Name = "Toasts", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 96), Size = UDim2.fromOffset(480, 150), ZIndex = 10, Parent = root })
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6), Parent = toastHolder })

	ctx.root = root
	ctx.full = full
	ctx.panelLayer = panelLayer
	ctx.s, ctx.W, ctx.H, ctx.portrait = 1, 1000, 560, false
	ctx.Fire = fire
	ctx.Action = UI.Action
	ctx.Toast = UI.Toast
	ctx.OpenPanel = function(name, arg) UI.OpenPanel(name, arg) end
	ctx.ShowRoll = function(result, onClosed) UI.ShowRoll(result, onClosed) end
	ctx.ShowUnlock = function(kind, index) UI.ShowUnlock(kind, index) end
	ctx.Announce = function(text, color, kind) UI.Announce(text, color, kind) end
	ctx.IsBusy = function() return UI.IsBusy() end
	ctx.Stage = function(stage, result) fire("RollStage", stage, result) end
	ctx.HasStage = function() return binds["RollStage"] ~= nil end
	ctx.SetTopHidden = function(on, key) Hud.SetTopHidden(on, key) end
	ctx.HudTop = function() return Hud.TopBottom() end
	ctx.CaughtBanner = function(result, seconds) UI.CaughtBanner(result, seconds) end
	ctx.OpenEggs = function(kind) UI.OpenEggs(kind) end

	Hud.Init(ctx)
	Popups.Init(ctx, popupLayer, announceLayer)
	Panels.Init(ctx)
	-- v10: SERVER LUCK banner (everyone) + crown ADMIN button / F2 (admins only, server-decided)
	local okAdm, errAdm = pcall(function()
		require(script:WaitForChild("PanelAdmin")).Init(ctx)
	end)
	if not okAdm then
		warn("[UI] admin HUD init failed:", errAdm)
	end

	scopeGui.Parent = pg
	gui.Parent = pg

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	scopeGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
	bindCamera()
	task.defer(layout)

	RunService.RenderStepped:Connect(step)
	Store.Changed:Connect(onSnap)
	task.spawn(function()
		local ok, ev = pcall(function() return Net.Get("Notify") end)
		if ok and ev then
			ev.OnClientEvent:Connect(function(text, color)
				Theme.Sound("toast")
				UI.Toast(tostring(text), if typeof(color) == "Color3" then color else nil)
			end)
		end
		local ok2, ann = pcall(function() return Net.Get("Announce") end)
		if ok2 and ann then
			ann.OnClientEvent:Connect(function(text, color, kind)
				UI.Announce(tostring(text), if typeof(color) == "Color3" then color else nil, if type(kind) == "string" then kind else nil)
			end)
		end
	end)
	-- a snapshot may already have arrived before Init
	local snap = Store.Get()
	if snap then
		task.defer(onSnap, snap)
	end
end

function UI.Bind(name: string, fn: (...any) -> ())
	binds[name] = fn
end

function UI.SetMode(m: string)
	if m ~= "base" and m ~= "snipe" and m ~= "train" and m ~= "drop" then return end
	mode = m
	Hud.SetMode(m)
	if m ~= "base" and inited then
		-- snipe/train take over the screen: close My Animals (and any window opened via a prompt)
		if Panels.IsOpen() then Panels.Close() end
	end
end

function UI.GetMode(): string
	return mode
end

-- v6: frac = scope travel fraction 0..1 (camera dolly down the lane; slider knob at the bottom = 0)
function UI.SetZoom(frac: number)
	Hud.SetZoom(tonumber(frac) or 0)
end

-- v6: biome the scope camera is in (pill under "SHOOT A MONSTER!"), nil hides it
function UI.SetBiome(b: number?)
	Hud.SetBiome(tonumber(b))
end

function UI.SetCinematic(on: boolean)
	Hud.SetCinematic(on == true)
end

function UI.SetScope(on: boolean)
	Hud.SetScope(on == true)
end

function UI.SetAim(info: any)
	Hud.SetAim(info)
end

function UI.HitMarker()
	Hud.HitMarker()
end

function UI.Float(worldPos: Vector3, text: string, color: Color3?)
	if not full or typeof(worldPos) ~= "Vector3" then return end
	if #floats >= 30 then
		local old = table.remove(floats, 1)
		if old then old.lbl:Destroy() end
	end
	local s = ctx.s or 1
	local str = tostring(text)
	if mode == "train" and string.sub(str, 1, 1) == "+" then
		-- SFA training float: red crosshair icon + red "+100"
		local grp = New("CanvasGroup", { Name = "Float", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(200 * s, 40 * s), ZIndex = 5, Visible = false, Parent = full })
		New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 3 * s), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grp })
		local ic = Widgets.Icon("crosshair", grp, UDim2.fromOffset(32 * s, 29 * s), nil, nil, 6)
		ic.LayoutOrder = 1
		local t = Theme.Text({ Text = str, Size = UDim2.fromOffset(0, 38 * s), Max = 200, Stroke = 3 * s, Color = Theme.HudRed, ZIndex = 6, LayoutOrder = 2, Parent = grp })
		t.TextScaled = false
		t.TextSize = math.floor(34 * s)
		t.AutomaticSize = Enum.AutomaticSize.X
		table.insert(floats, { lbl = grp, pos = worldPos, t = 0, group = true })
		return
	end
	local lbl = Theme.Text({ Name = "Float", Text = str, Size = UDim2.fromOffset(240 * s, 46 * s), AnchorPoint = Vector2.new(0.5, 0.5),
		Max = math.floor(40 * s), Stroke = 3, Color = color or Theme.GoldText, ZIndex = 5, Visible = false, Parent = full })
	table.insert(floats, { lbl = lbl, pos = worldPos, t = 0, stroke = lbl:FindFirstChildOfClass("UIStroke") })
end

function UI.ShowRoll(result: any, onClosed: (() -> ())?)
	table.insert(rollQueue, { result = result, cb = onClosed })
	runRolls()
end

function UI.OpenPanel(name: string, arg: any?)
	if not inited then return end
	if name == "Bag" then name = "Animals" end
	Panels.Open(name, arg)
end

-- server-wide banner at the top ("X CAUGHT A SECRET ...!"). kind: "catch" | "event" | nil
function UI.Announce(text: string, color: Color3?, kind: string?)
	if not inited then return end
	Popups.Announce(tostring(text), color, kind)
end

-- top-centre "YOU CAUGHT <MUTATION SIZE NAME> 1 in N" banner (shown automatically after each roll)
function UI.CaughtBanner(result: any, seconds: number?)
	if not inited then return end
	local ok, err = pcall(Popups.CaughtBanner, result, seconds)
	if not ok then warn("[UI] caught banner error", err) end
end

-- "NEW GUN UNLOCKED!" / "NEW DUMMY UNLOCKED!" popup with BUY (Action BuyGun/BuyDummy index) and X
function UI.ShowUnlock(kind: string, index: number)
	if not inited then return end
	if kind == "gun" then shownGun[index] = true elseif kind == "dummy" then shownDum[index] = true end
	Popups.ShowUnlock(kind, index)
end

-- open every pending egg (snapshot.eggs) via Action "OpenEgg"(kind) and play res.roll, one at a time.
-- Single in-flight guard shared by the HUD auto-open (onSnap) and the Shop's OPEN (n) buttons (ctx.OpenEggs).
-- prefer: kind to open first ("Scaled" | "Rainbow"), if any are stored.
function UI.OpenEggs(prefer: string?)
	if eggBusy then return end
	eggBusy = true
	task.spawn(function()
		local okLoop, errLoop = pcall(function()
		local first = true
		for _ = 1, 50 do
			local snap = Store.Get()
			local kind: string? = nil
			if snap and type(snap.eggs) == "table" then
				if first and type(prefer) == "string" and (tonumber(snap.eggs[prefer]) or 0) > 0 then
					kind = prefer
				else
					for k, n in pairs(snap.eggs) do
						if (tonumber(n) or 0) > 0 then kind = k break end
					end
				end
			end
			first = false
			if not kind then break end
			local done = false
			local played = false
			local answered = false
			UI.Action("OpenEgg", kind, function(res)
				answered = true
				if type(res) == "table" and res.ok ~= false and type(res.roll) == "table" then
					played = true
					UI.ShowRoll(res.roll, function() done = true end)
				else
					done = true
				end
			end)
			local t0 = os.clock()
			-- UI.Action never calls back when the remote errors: give up after 15 s without an answer
			while not done and os.clock() - t0 < 120 and (answered or os.clock() - t0 < 15) do task.wait(0.2) end
			if not played then
				eggFailAt = os.clock()
				break
			end
			-- wait for the next snapshot to reflect the opened egg
			task.wait(0.5)
		end
		end)
		if not okLoop then warn("[UI] OpenEggs error", errLoop) end
		eggBusy = false -- always release the shared in-flight guard
	end)
end

function UI.ClosePanel()
	Panels.Close()
end

-- true while the roll/card overlay runs or a centred modal window is open. The right-docked My Animals side
-- panel does NOT count (in SFA it stays open while walking around; zones/shooting/prompts keep working).
function UI.IsBusy(): boolean
	return rolling or Panels.IsModal()
end

return UI
