-- Snipe for Monsters :: v25 SEASON EVENTS (Config.Event: dates, monsters, candy, shop). Reusable: a new event = new Config.Event.
--   * event monsters walk in every zone (GameService newWild), worth as much as the zone they are caught in (Config.EventX)
--   * every catch drops candy (d.candy); the event shop (Actions.EventBuy) takes it. A new event id starts at 0 again.
--   * every second boss fight is the event boss (BossService); the first win gives that boss as a monster
--   * the lobby is dressed while the event runs and put back afterwards (Dress); snow + fireworks: Client/Winter.luau
--   * New Year: countdown, fireworks every full hour of that night, one Lucky Snipe for everyone who plays that day
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(Shared:WaitForChild("Net"))
local GameService = require(script.Parent:WaitForChild("GameService"))

local Event = {}
local E = Config.Event
local api: any = nil
local GOLD, ICE = Color3.fromRGB(255, 205, 60), Color3.fromRGB(150, 225, 255)
local STUDS = Enum.SurfaceType.Studs

----------------------------------------------------------------------------
-- profile
----------------------------------------------------------------------------
local function profile(d): any
	if d.ev.id ~= E.id then
		d.ev = { id = E.id, candy = 0, buys = {}, last = {}, boss = false, year = d.ev.year }
	end
	return d.ev
end
Event.Profile = profile

local function unlocked(d): number
	local n = 1
	for b, z in ipairs(Config.Biomes) do
		if d.range >= z.range then n = b end
	end
	return n
end

local function addCandy(st, n: number)
	local p = profile(st.data)
	p.candy = math.min(1e9, p.candy + n)
	api.Dirty(st)
end
Event.AddCandy = addCandy

----------------------------------------------------------------------------
-- shop
----------------------------------------------------------------------------
local function buy(st, key)
	local item
	for _, it in ipairs(E.shop) do
		if it.key == key then item = it end
	end
	if not item then return false, "?" end
	if not Config.EventOn(os.time()) then return false, "The event is over!" end
	local d = st.data
	local p = profile(d)
	local n = p.buys[key] or 0
	if item.max and n >= item.max then return false, "You already have " .. (if item.max == 1 then "it!" else "all of them!") end
	if item.daily and p.last[key] == api.Day() then return false, "One a day! Come back tomorrow." end
	if p.candy < item.price then return false, "Not enough candy canes!" end
	local text
	if item.kind == "lucky" then
		d.luckyCharges += item.n
		text = item.n .. " LUCKY SNIPE" .. (if item.n == 1 then "" else "S")
	elseif item.kind == "boost" then
		d.boostEnd = math.max(os.time(), d.boostEnd) + item.seconds
		text = "2X CASH & RANGE for " .. item.seconds // 60 .. " MIN"
	elseif item.kind == "egg" then
		d.eggs[item.egg] = math.min(1e4, (d.eggs[item.egg] or 0) + 1)
		text = string.upper(Config.Eggs[item.egg].name)
	elseif item.kind == "monster" then
		if #d.bag >= Config.BagMax then return false, "Your backpack is full!" end
		local s = Config.RollEventSpecies(st.rng)
		local res = api.Gift(st, s, unlocked(d), { z = item.z, m = item.m })
		text = string.upper(Config.FullName(res.pet))
	elseif item.kind == "tag" then
		d.frostTag = true
		api.Hook("FrostTag", st.player)
		text = "THE " .. Config.TagById[item.tag].text .. " TAG"
	end
	p.candy -= item.price
	p.buys[key] = n + 1
	if item.daily then p.last[key] = api.Day() end
	return true, "YOU GOT " .. text .. "!"
end

----------------------------------------------------------------------------
-- the lobby
----------------------------------------------------------------------------
local changed: { [BasePart]: Color3 } = {}
local dress: Folder? = nil

-- grass and tree tops of the lobby (z > 0) turn into snow. Signs, awnings and other small green things stay.
function Event.SnowColor(size: Vector3, pos: Vector3, c: Color3): Color3?
	if pos.Z < 0.5 or size.X * size.Z < 30 then return nil end
	local h, s, v = c:ToHSV()
	if h < 0.2 or h > 0.45 or s < 0.35 then return nil end
	if size.X <= 16 and size.Z <= 16 and size.Y >= 1.5 then -- a tree top: most are white, some keep a dark green
		return if (math.floor(pos.X * 1.7 + pos.Z * 2.3) % 5) < 3 then Color3.fromRGB(236, 245, 252) else Color3.fromRGB(38, 104, 72)
	end
	return Color3.fromRGB(200, 219, 238):Lerp(Color3.fromRGB(232, 242, 251), math.clamp(v, 0, 1) * 0.6)
end

local function brick(size: Vector3, cf: CFrame, color: Color3, neon: boolean?): BasePart
	local p = Instance.new("Part")
	p.Size, p.Color, p.CFrame = size, color, cf
	p.Material = if neon then Enum.Material.Neon else Enum.Material.Plastic
	if not neon then
		p.TopSurface, p.BottomSurface, p.FrontSurface, p.BackSurface, p.LeftSurface, p.RightSurface = STUDS, STUDS, STUDS, STUDS, STUDS, STUDS
	end
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, not neon
	p.Parent = dress
	return p
end

local RED, WHITE, GREEN = Color3.fromRGB(214, 32, 46), Color3.fromRGB(246, 246, 250), Color3.fromRGB(30, 120, 66)
local BULBS = { Color3.fromRGB(255, 70, 60), Color3.fromRGB(255, 205, 60), Color3.fromRGB(70, 190, 255), Color3.fromRGB(100, 235, 110), Color3.fromRGB(255, 90, 210) }

local function cane(at: Vector3, side: number)
	for i = 0, 7 do
		brick(Vector3.new(1.6, 1.6, 1.6), CFrame.new(at + Vector3.new(0, 0.8 + i * 1.6, 0)), if i % 2 == 0 then RED else WHITE)
	end
	for i, o in ipairs({ { 0.5, 13.6 }, { 1.9, 14.5 }, { 3.5, 14.3 }, { 4.4, 13.0 } }) do
		brick(Vector3.new(1.6, 1.6, 1.6), CFrame.new(at + Vector3.new(o[1] * side, o[2], 0)) * CFrame.Angles(0, 0, -side * math.rad(i * 32 - 16)), if i % 2 == 1 then RED else WHITE)
	end
end

local function lights(a: Vector3, b: Vector3, n: number, k: number)
	for i = 1, n do
		local t = i / (n + 1)
		local p = a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * 3, 0)
		brick(Vector3.new(0.7, 0.9, 0.7), CFrame.new(p), BULBS[(i + k) % #BULBS + 1], true)
	end
end

local function tree(at: Vector3)
	brick(Vector3.new(2, 3, 2), CFrame.new(at + Vector3.new(0, 1.5, 0)), Color3.fromRGB(104, 66, 40))
	for i = 0, 4 do
		local w = 11 - i * 2.1
		brick(Vector3.new(w, 2.4, w), CFrame.new(at + Vector3.new(0, 4 + i * 2.8, 0)), GREEN)
		brick(Vector3.new(w - 1, 0.5, w - 1), CFrame.new(at + Vector3.new(0, 5.4 + i * 2.8, 0)), WHITE)
		for q = 0, 3 do
			local a = q * math.pi / 2 + i * 0.8
			local x, z = math.cos(a), math.sin(a)
			local m = w / 2 / math.max(math.abs(x), math.abs(z)) + 0.15
			brick(Vector3.new(0.9, 0.9, 0.9), CFrame.new(at + Vector3.new(x * m, 3.9 + i * 2.8, z * m)), BULBS[(q + i) % #BULBS + 1], true)
		end
	end
	brick(Vector3.new(2, 2, 0.8), CFrame.new(at + Vector3.new(0, 18, 0)) * CFrame.Angles(0, 0, math.pi / 4), Color3.fromRGB(255, 210, 60), true)
	for i, g in ipairs({ { -6.5, -3, 2.6, RED }, { 6.4, -2.4, 2.2, Color3.fromRGB(60, 130, 240) }, { 3.2, -6.4, 1.9, Color3.fromRGB(150, 70, 220) } }) do
		local s = g[3] :: number
		local cf = CFrame.new(at + Vector3.new(g[1] :: number, s / 2, g[2] :: number)) * CFrame.Angles(0, i, 0)
		brick(Vector3.new(s, s, s), cf, g[4] :: Color3)
		brick(Vector3.new(s + 0.1, s + 0.1, 0.5), cf, Color3.fromRGB(255, 205, 60))
	end
end

function Event.Dress(on: boolean)
	if on == (dress ~= nil) then return end
	if not on then
		for p, c in pairs(changed) do
			if p.Parent then p.Color = c end
		end
		table.clear(changed);
		(dress :: Folder):Destroy()
		dress = nil
		return
	end
	local L = Config.Layout
	local f = Instance.new("Folder")
	f.Name = "SFMEvent"
	dress = f
	local n = 0
	for _, p in ipairs(workspace:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.5 then
			local c = Event.SnowColor(p.Size, p.Position, p.Color)
			if c then
				changed[p] = p.Color
				p.Color = c
			end
		end
		n += 1
		if n % 4000 == 0 then task.wait() end
	end
	-- a candy cane on every seam between two plots, lights from one to the next, two big trees
	local y, z = L.RimY, L.FrontGap - 3
	for i = 0, #(Config :: any).PlotSeams - 1 do
		local x = Config.PlotSeams[i + 1]
		cane(Vector3.new(x, y, z), if i % 2 == 0 then 1 else -1)
		if i > 0 then lights(Vector3.new(Config.PlotSeams[i], y + 12.5, z), Vector3.new(x, y + 12.5, z), 13, i) end
	end
	tree(Vector3.new(-78, y, 27))
	tree(Vector3.new(78, y, 27))
	f.Parent = workspace
end

----------------------------------------------------------------------------
-- New Year
----------------------------------------------------------------------------
local said: { [number]: boolean } = {}
local function announce(text: string)
	Net.Get("Announce"):FireAllClients(text, GOLD, "event")
end

function Event.YearTick(now: number)
	local left = E.newYear - now
	for _, w in ipairs({ { 600, "10 MINUTES" }, { 60, "1 MINUTE" } }) do
		if left <= w[1] and left > (w[1] :: number) - 20 and not said[w[1] :: number] then
			said[w[1] :: number] = true
			announce("NEW YEAR IN " .. w[2] .. "! LOOK UP AT THE SKY!")
		end
	end
	if left <= 0 and left > -60 and not said[0] then
		said[0] = true
		announce("HAPPY NEW YEAR! A LUCKY SNIPE FOR EVERYONE!")
	end
	-- fireworks: the first minutes of every full hour from the evening before until the next morning
	local show = now >= E.newYear - 7 * 3600 and now < E.newYear + 12 * 3600 and (now - E.newYear) % 3600 < (if now >= E.newYear and left > -3600 then 300 else 60)
	if ReplicatedStorage:GetAttribute("SFM_Fireworks") ~= show then ReplicatedStorage:SetAttribute("SFM_Fireworks", show) end
	if now >= E.newYear and now < E.newYear + 86400 then
		for _, p in ipairs(Players:GetPlayers()) do
			local st = api.State(p)
			if st and st.data.ev.year ~= E.newYear then
				st.data.ev.year = E.newYear
				st.data.luckyCharges += 1
				api.Dirty(st)
				api.Notify(p, "HAPPY NEW YEAR! +1 LUCKY SNIPE!", GOLD)
			end
		end
	end
end

----------------------------------------------------------------------------
local lastDay: any = nil
local function tick()
	local now = os.time()
	local on = Config.EventOn(now)
	local day = api.Day()
	if day ~= lastDay then -- the daily items are back
		lastDay = day
		for _, p in ipairs(Players:GetPlayers()) do
			local st = api.State(p)
			if st then api.Dirty(st) end
		end
	end
	if ReplicatedStorage:GetAttribute("SFM_Event") ~= on then
		ReplicatedStorage:SetAttribute("SFM_Event", on)
		for _, p in ipairs(Players:GetPlayers()) do
			local st = api.State(p)
			if st then api.Dirty(st) end
		end
	end
	if on ~= (dress ~= nil) then Event.Dress(on) end
	if on then Event.YearTick(now) end
end

function Event.Init()
	api = GameService.Api
	GameService.Actions.EventBuy = buy
	table.insert(GameService.SnapExtra, function(st, out)
		if Config.EventOn(os.time()) then
			local p = profile(st.data)
			local buys = table.clone(p.buys)
			for _, it in ipairs(E.shop) do -- a daily item: 1 = bought today
				if it.daily then buys[it.key] = if p.last[it.key] == api.Day() then 1 else 0 end
			end
			out.ev = { candy = p.candy, buys = buys, boss = p.boss, tag = st.data.frostTag }
		else
			out.ev = false
		end
	end)
	GameService.On("Caught", function(player: Player, s: number)
		local st = api.State(player)
		if not st or not Config.EventOn(os.time()) then return end
		local sp = Config.Species[s]
		local n = E.candy + (if sp and sp.event then E.candyOf[s - E.first + 1] else 0)
		addCandy(st, n)
		if sp and sp.event then
			task.delay(3, function() api.Notify(player, "+" .. n .. " CANDY CANES!", ICE) end)
		end
	end)
	GameService.On("Candy", function(player: Player, n: number) -- codes
		local st = api.State(player)
		if st then addCandy(st, n) end
	end)
	GameService.On("EventBoss", function(player: Player)
		local st = api.State(player)
		if not st then return end
		local p = profile(st.data)
		addCandy(st, E.candyBoss)
		task.delay(2.6, function() api.Notify(player, "+" .. E.candyBoss .. " CANDY CANES!", ICE) end)
		if not p.boss then
			p.boss = true
			local res = api.Gift(st, E.boss, unlocked(st.data), { z = 1, m = 1 })
			task.delay(4, function()
				if api.State(player) == st then api.Notify(player, string.upper(Config.FullName(res.pet)) .. " IS YOURS NOW!", GOLD) end
			end)
		end
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(tick)
			if not ok then warn("[SFM] event: " .. tostring(err)) end
			task.wait(1)
		end
	end)
end

return Event
