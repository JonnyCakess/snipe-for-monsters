-- Snipe for Monsters :: menu windows (look: UI/Gloss.luau through Kit.Window; one header colour per window).
-- Panels: Shop (Robux shop), Guns, Animals (right-side, alias Bag), Sell, Index, Quests, Lucky, Help, Pet(slot).
-- Builders live in Panel*.luau modules; this file owns the window, routing, refresh and live timers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Store = require(script.Parent.Parent:WaitForChild("Store"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local PanelShop = require(script.Parent:WaitForChild("PanelShop"))
local PanelAnimals = require(script.Parent:WaitForChild("PanelAnimals"))
local PanelBackpack = require(script.Parent:WaitForChild("PanelBackpack"))
local PanelIndex = require(script.Parent:WaitForChild("PanelIndex"))
local PanelQuests = require(script.Parent:WaitForChild("PanelQuests"))
local PanelRobux = require(script.Parent:WaitForChild("PanelRobux"))
local PanelEvent = require(script.Parent:WaitForChild("PanelEvent"))
local PanelRewards = require(script.Parent:WaitForChild("PanelRewards"))
local PanelOdds = require(script.Parent:WaitForChild("PanelOdds"))
local PanelAdmin = require(script.Parent:WaitForChild("PanelAdmin"))

local Config = Kit.Config
local New = Theme.New
local Panels = {}

local ctx: any = nil
local api: any = {}
local cur: any = nil -- { name, arg, win, scroll, sig, w, h, cw, ch, live, firstBuild, alive }
local building: any = nil
local codeBox: TextBox? = nil

-- name -> definition. header = Gloss palette name (the shared list is Gloss.Colors.Header), icon = Widgets.Icon name (else by title)
local REG: { [string]: any } = {
	Shop = { title = "Shop", header = "purple", size = "shop", build = PanelRobux.Shop, sig = PanelRobux.ShopSig, gift = true },
	Guns = { title = "Gun Shop", header = "green", size = "guns", build = PanelShop.Guns, sig = PanelShop.GunsSig },
	Animals = { title = "My Monsters", header = "cyan", size = "side", build = PanelAnimals.Animals, sig = PanelAnimals.AnimalsSig, side = true },
	-- v20: all monsters, pick one to hold in the hands
	Backpack = { title = "Backpack", header = "orange", icon = "backpack", size = "big", build = PanelBackpack.Backpack, sig = PanelBackpack.BackpackSig },
	Sell = { title = "Sell", header = "red", size = "mid", build = PanelAnimals.Sell, sig = PanelAnimals.SellSig },
	Pet = { title = "Your Monster", header = "cyan", size = "pet", build = PanelAnimals.Pet, sig = PanelAnimals.PetSig },
	Index = { title = "Monster Index", header = "blue", size = "big", build = PanelIndex.Index, sig = PanelIndex.IndexSig },
	Quests = { title = "Daily Quests", header = "orange", size = "quests", build = PanelQuests.Quests, sig = PanelQuests.QuestsSig },
	Event = { title = Config.Event.name, header = "cyan", icon = "gift", size = "mid", build = PanelEvent.Event, sig = PanelEvent.EventSig }, -- v25
	Rewards = { title = "Rewards", header = "gold", icon = "gift", size = "mid", build = PanelRewards.Rewards, sig = PanelRewards.RewardsSig }, -- v24
	Lucky = { title = "Lucky Snipe", header = "gold", size = "lucky", build = PanelQuests.Lucky, sig = PanelQuests.LuckySig },
	-- exact odds of a paid random item / luck boost (arg "Scaled" | "Rainbow" | "Die2".."Die5" | "Lucky" | "x2Luck"), opened by the shop's ODDS buttons
	Odds = { title = "Odds", header = "purple", size = "mid", build = PanelOdds.Odds, sig = PanelOdds.OddsSig },
	Help = { title = "How to Play", header = "blue", size = "help", build = PanelQuests.Help, sig = PanelQuests.HelpSig, noSnap = true },
	-- v10: admins only (server-checked); the panel refreshes itself, never rebuilt by snapshots
	Admin = { title = "Admin Panel", header = "purple", icon = "gear", size = "admin", build = PanelAdmin.Admin, sig = PanelAdmin.AdminSig, noSnap = true },
}

local ALIAS: { [string]: string } = {
	shop = "Shop", store = "Shop", robux = "Shop", robuxshop = "Shop", gamepasses = "Shop", codes = "Shop", code = "Shop",
	guns = "Guns", gun = "Guns", gunshop = "Guns", blasters = "Guns", blaster = "Guns",
	animals = "Animals", bag = "Animals", myanimals = "Animals", pets = "Animals", monsters = "Animals", mymonsters = "Animals",
	backpack = "Backpack", hold = "Backpack",
	sell = "Sell",
	pet = "Pet",
	index = "Index",
	quests = "Quests", quest = "Quests", bounty = "Quests", bountyhunter = "Quests", daily = "Quests", dailyquests = "Quests",
	lucky = "Lucky", luckysnipe = "Lucky", details = "Lucky",
	event = "Event", winter = "Event",
	rewards = "Rewards", reward = "Rewards", streak = "Rewards", dailyrewards = "Rewards", group = "Rewards",
	help = "Help",
	admin = "Admin", adminpanel = "Admin",
}

local function canonical(name: any): string?
	if type(name) ~= "string" then return nil end
	if REG[name] then return name end
	local key = string.lower((name:gsub("[%s_%-]", "")))
	return ALIAS[key]
end

----------------------------------------------------------------------------
-- api for the builders
----------------------------------------------------------------------------
local Net: any = nil
local function fallbackAction(name: string, arg: any, cb: ((any) -> ())?)
	task.spawn(function()
		local ok, res = pcall(function()
			if not Net then
				Net = require(Shared:WaitForChild("Net"))
			end
			return Net.Get("Action"):InvokeServer(name, arg)
		end)
		if not ok then
			warn("[UI] Action failed", name, res)
			api.Toast("Something went wrong!", Theme.FailRed)
			if cb then pcall(cb, nil) end
			return
		end
		if type(res) == "table" and res.msg and res.msg ~= "" then
			api.Toast(tostring(res.msg), if res.ok then Theme.OkGreen else Theme.FailRed)
		end
		if cb then
			local ok2, err = pcall(cb, res)
			if not ok2 then warn("[UI] Action callback error", err) end
		end
	end)
end

function api.Action(name: string, arg: any?, cb: ((any) -> ())?)
	if ctx and type(ctx.Action) == "function" then
		ctx.Action(name, arg, cb)
	else
		fallbackAction(name, arg, cb)
	end
end

function api.Toast(text: string, color: Color3?)
	if ctx and type(ctx.Toast) == "function" then
		ctx.Toast(text, color)
	else
		warn("[UI]", text)
	end
end

function api.ShowRoll(roll: any)
	if type(roll) ~= "table" then return end
	if ctx and type(ctx.ShowRoll) == "function" then
		ctx.ShowRoll(roll)
		return
	end
	-- fallback: play it ourselves on the roll layer
	task.spawn(function()
		local layer = ctx and ctx.root and ctx.root:FindFirstChild("Roll") or (ctx and ctx.panelLayer)
		if not layer then return end
		local okD, Dice = pcall(require, script.Parent:WaitForChild("Dice") :: any)
		local okC, Card = pcall(require, script.Parent:WaitForChild("Card") :: any)
		if okD then pcall(Dice.Play, layer, roll, ctx) end
		if okC then pcall(Card.Show, layer, roll, ctx) end
	end)
end

function api.Live(fn: () -> ())
	local c = building or cur
	if c and c.live then
		table.insert(c.live, fn)
	end
end

function api.SetCodeBox(box: TextBox)
	codeBox = box
end

function api.Refresh(force: boolean?)
	Panels.Refresh(force)
end

-- a UI.Bind of the client ("Replay" = Client/Tutorial)
function api.Fire(name: string, ...)
	if ctx and type(ctx.Fire) == "function" then ctx.Fire(name, ...) end
end

function api.Close()
	Panels.Close()
end

function api.Open(name: string, arg: any?)
	Panels.Open(name, arg)
end

----------------------------------------------------------------------------
-- window
----------------------------------------------------------------------------
local HEADER_H = Kit.HEADER_H

local function panelSize(def: any): (number, number)
	local W, H = (ctx and ctx.W) or 1000, (ctx and ctx.H) or 560
	local portrait = ctx and ctx.portrait
	if def.size == "side" then
		local top = math.max(40, tonumber(ctx and ctx.topInset) or 40)
		return math.min(W - 20, 330), math.max(300, math.min(H - top - 24, 560))
	elseif def.size == "pet" then
		return math.min(W - 30, 380), math.min(H - 40, 440)
	elseif def.size == "lucky" then
		return math.min(W - 30, 580), math.min(H - 40, 380)
	elseif def.size == "help" then
		return math.min(W - 30, 640), math.min(H - 40, 540)
	elseif def.size == "guns" then
		local w = math.min(W - 24, 840)
		local h = if portrait then math.min(H - 220, 460) else math.min(H - 40, 430)
		return w, math.max(300, h)
	elseif def.size == "shop" or def.size == "admin" then
		local w = math.min(W - 24, 740)
		local h = if portrait then math.min(H - 200, 900) else math.min(H - 30, 540)
		return w, math.max(300, h)
	elseif def.size == "quests" then
		return math.min(W - 24, 700), math.max(300, if portrait then math.min(H - 220, 620) else math.min(H - 30, 520))
	elseif def.size == "mid" then
		local w = math.min(W - 24, 700)
		local h = if portrait then math.min(H - 220, 900) else math.min(H - 30, 520)
		return w, math.max(300, h)
	end
	local w = math.min(W - 24, 860)
	local h = if portrait then math.min(H - 220, 900) else math.min(H - 30, 540)
	return w, math.max(300, h)
end

local function newCurrent(name: string, arg: any, firstBuild: boolean)
	local def = REG[name]
	local w, h = panelSize(def)
	local c: any = { name = name, arg = arg, w = w, h = h, cw = w - 24, ch = h - (HEADER_H + 18), live = {}, firstBuild = firstBuild, alive = true }
	local sideY = 0
	if def.side and ctx then
		local top = math.max(40, tonumber(ctx.topInset) or 40)
		local H = tonumber(ctx.H) or 560
		-- centre the panel in the space under the top bar
		sideY = math.floor(top / 2) - 4
		if h + top + 12 > H then sideY = math.floor((H - h) / 2) end
	end
	c.win = Kit.Window(ctx.panelLayer, {
		title = def.title, header = def.header, icon = def.icon, w = w, h = h, side = def.side, sideY = sideY, still = not firstBuild,
		onClose = function() Panels.Close() end,
		gift = if def.gift and Config.GiftEnabled then function() PanelRobux.Gift(api) end else nil,
	})
	return c
end

local function destroyCurrent()
	if cur then
		local c = cur
		cur = nil
		c.alive = false
		codeBox = nil
		c.win.Overlay:Destroy()
	end
end

----------------------------------------------------------------------------
-- public
----------------------------------------------------------------------------
function Panels.Init(c: any)
	ctx = c
	-- give the catch overlay access to ctx.Stage etc. (init calls Dice.Play without ctx)
	pcall(function()
		local Dice = require(script.Parent:WaitForChild("Dice") :: any)
		if type(Dice.SetContext) == "function" then Dice.SetContext(c) end
	end)
	-- live timers (chest / 2x train / quest reset) without rebuilding
	task.spawn(function()
		while true do
			task.wait(0.25)
			local cc = cur
			if cc and cc.live then
				for _, fn in ipairs(cc.live) do
					local ok, err = pcall(fn)
					if not ok then
						warn("[UI] live update failed", err)
						break
					end
				end
			end
		end
	end)
end

-- Roblox's own player list (top right) draws over our windows and swallows clicks on their X: hide it while one is open
local listHidden = false
local function hidePlayerList(hide: boolean)
	if listHidden == hide then return end
	listHidden = hide
	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not hide)
	end)
end

function Panels.IsOpen(): boolean
	return cur ~= nil
end

-- a centred (dimmed) window is open; the right-docked My Animals panel does not count
function Panels.IsModal(): boolean
	return cur ~= nil and not (REG[cur.name] and REG[cur.name].side)
end

-- close the right-docked side panel (My Animals) if it is the open one
function Panels.CloseSide()
	if cur and REG[cur.name] and REG[cur.name].side then
		Panels.Close()
	end
end

function Panels.Current(): string?
	return cur and cur.name
end

function Panels.Open(name: string, arg: any)
	if not ctx then return end
	local cname = canonical(name)
	if not cname then
		warn("[UI] unknown panel", name)
		return
	end
	if cur and cur.name == cname and cur.arg == arg then
		if REG[cname].side then
			-- the paw button toggles the right-side My Animals panel
			Panels.Close()
			return
		end
		Panels.Refresh(true)
		return
	end
	if cur and cur.name == "Help" and cname ~= "Help" then
		api.Action("Seen")
	end
	destroyCurrent()
	if cname == "Quests" then
		local snap = Store.Get()
		if snap and type(snap.objective) == "table" and snap.objective.target == "hunter" then api.Action("QuestsSeen") end
	end
	cur = newCurrent(cname, arg, true)
	hidePlayerList(true)
	Theme.Sound("open")
	Panels.Refresh(true)
end

function Panels.Close()
	if not cur then return end
	local c = cur
	cur = nil
	c.alive = false
	codeBox = nil
	hidePlayerList(false)
	Theme.Sound("close")
	if c.name == "Help" then
		api.Action("Seen")
	end
	local overlay = c.win.Overlay
	pcall(function() overlay.Interactable = false end) -- (the world can be used again right away)
	overlay.Active = false
	local holder = c.win.Holder
	if Theme.Calm() then
		overlay:Destroy()
	elseif c.win.Side then
		Theme.Tween(holder, 0.13, { Position = Theme.Rest(holder, "Position") + UDim2.fromOffset(c.w + 40, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.14, function() overlay:Destroy() end)
	else
		Theme.Tween(overlay, 0.13, { BackgroundTransparency = 1 })
		Theme.Leave(holder, 0.13, function() overlay:Destroy() end, 0, 40, Enum.EasingStyle.Quad)
	end
end

function Panels.Refresh(force: boolean?)
	local c = cur
	if not c then return end
	-- never rebuild while the player is typing a code
	if codeBox and codeBox.Parent and codeBox:IsFocused() then return end
	local def = REG[c.name]
	local snap = Store.Get()
	local sig = "nil"
	if snap or def.noSnap then
		local ok, s = pcall(def.sig, snap or {}, c)
		sig = if ok then tostring(s) else "err" .. tostring(os.clock())
		if not ok then warn("[UI] panel sig failed", c.name, s) end
	end
	if not force and sig == c.sig then return end
	c.sig = sig

	local oldPos = nil
	if c.scroll and c.scroll.Parent then
		oldPos = c.scroll.CanvasPosition
	end
	c.scroll = nil
	c.live = {}
	codeBox = nil
	for _, ch in ipairs(c.win.Content:GetChildren()) do
		ch:Destroy()
	end
	if not snap and not def.noSnap then
		Kit.Note(c.win.Content, "Loading...", 1, 4)
		return
	end
	building = c
	Kit.Opened = nil
	local first, slide = c.firstBuild, c.slide
	c.slide = nil
	local ok, res = pcall(def.build, c.win.Content, snap or {}, c, api)
	building = nil
	c.firstBuild = false
	if not ok then
		warn("[UI] panel build failed", c.name, res)
		return
	end
	if cur ~= c then return end
	if first or slide then
		local okA, err = pcall(Kit.Arrive, c.win.Content, c.cw, c.ch, if first then nil else slide)
		if not okA then warn("[UI] opening motion failed", c.name, err) end
	end
	if typeof(res) == "Instance" and res:IsA("ScrollingFrame") then
		c.scroll = res
		if oldPos then
			local sc = res
			sc.CanvasPosition = oldPos -- (now, or the start of the list flashes up; and again when its size is known)
			task.defer(function()
				task.wait()
				if sc.Parent then
					sc.CanvasPosition = oldPos
				end
			end)
		end
	end
end

-- rebuild the current panel at a new size (viewport change)
function Panels.Relayout()
	if not cur or not ctx then return end
	local def = REG[cur.name]
	local w, h = panelSize(def)
	if w ~= cur.w or h ~= cur.h then
		local name, arg = cur.name, cur.arg
		local oldPos = if cur.scroll and cur.scroll.Parent then cur.scroll.CanvasPosition else nil
		destroyCurrent()
		cur = newCurrent(name, arg, false)
		Panels.Refresh(true)
		if oldPos and cur and cur.scroll then
			local sc = cur.scroll
			task.defer(function()
				task.wait()
				if sc.Parent then sc.CanvasPosition = oldPos end
			end)
		end
	end
end

return Panels
