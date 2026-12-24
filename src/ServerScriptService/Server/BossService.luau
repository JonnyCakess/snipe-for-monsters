-- Snipe for Monsters :: v23 WEEKLY BOSS. A giant zone boss stands over the start of the lane every Config.Boss.every seconds.
-- The whole server shoots it together: one shared health bar, everybody who hit it gets the reward. The boss is another one
-- each week (18 of them); the first win of a week also gives that boss's TROPHY (+2 % cash for good) and a Lucky Snipe.
-- State goes to the clients as attributes on ReplicatedStorage (late joiners get them for free):
--   SFM_Boss   "boss 1..18 : fight number : ends at : full health", "" = no fight      SFM_BossHp  health left
--   SFM_BossAt next fight (os.time)
-- Remote BossHit (C->S, RemoteFunction) -> { ok, dmg, crit, hp }: the damage is worked out here, never by the client.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(Shared:WaitForChild("Net"))
local GameService = require(script.Parent:WaitForChild("GameService"))

local Boss = {}
local B = Config.Boss
local api: any = nil
local rng = Random.new()

local fight: any = nil -- { n, boss, week, hp, max, endsAt, hits = { [userId] = shots that hit }, dmg = { [userId] = total } }
local fights = 0
local nextAt = 0
local warned = false
local lastHit: { [Player]: number } = {}

local RED = Color3.fromRGB(255, 70, 90)
local GOLD = Color3.fromRGB(255, 205, 60)
local GREY = Color3.fromRGB(190, 190, 205)

local function announce(text: string, color: Color3)
	Net.Get("Announce"):FireAllClients(text, color, "event")
end

local function name(b: number): string
	return Config.Species[Config.BossSpecies(b)].name
end

-- v25: every second fight is the event boss while an event runs
local function isEvent(at: number): boolean
	return Config.EventOn(at) and ((at - B.offset) // B.every) % 2 == 1
end

local function publish()
	ReplicatedStorage:SetAttribute("SFM_BossHp", if fight then fight.hp else 0)
	ReplicatedStorage:SetAttribute("SFM_Boss", if fight then string.format("%d:%d:%d:%d", fight.boss, fight.n, fight.endsAt, fight.max) else "")
	ReplicatedStorage:SetAttribute("SFM_BossAt", nextAt)
	ReplicatedStorage:SetAttribute("SFM_BossEvent", isEvent(nextAt))
end

local function schedule(now: number)
	nextAt = ((now - B.offset) // B.every + 1) * B.every + B.offset
	warned = false
end

-- what one player gets for a win -> cash, first win of this week?, new trophy?
function Boss.Reward(d, boss: number, week: number, income: number): (number, boolean, boolean)
	local first = d.bossWeek ~= week
	local trophy = first and d.trophies[boss] ~= true
	d.bossWeek = week
	d.bossWins += 1
	if first then d.luckyCharges += 1 end
	if trophy then d.trophies[boss] = true end
	local secs, least = B.cashSeconds, B.cashMin
	if first then secs, least = B.weekSeconds, B.weekMin end
	return math.max(least, math.floor(income * secs)), first, trophy
end

local function win(f)
	local best, most = nil, 0
	for _, p in ipairs(Players:GetPlayers()) do
		local n = f.dmg[p.UserId] or 0
		if n > most then best, most = p, n end
	end
	announce(string.upper(name(f.boss)) .. " IS BEATEN!" .. (if best then " TOP HUNTER: " .. best.DisplayName else ""), GOLD)
	for _, p in ipairs(Players:GetPlayers()) do
		local st = api.State(p)
		if st and (f.hits[p.UserId] or 0) >= B.minHits then
			local ok, err = pcall(function()
				if f.boss > #Config.Biomes then -- the event boss: cash + EventService (candy, the boss itself the first time)
					local c = math.max(B.cashMin, math.floor(api.Income(st.data) * B.cashSeconds))
					st.data.bossWins += 1
					api.AddCash(st.data, c)
					api.Dirty(st)
					task.delay(2.2, function() api.Notify(p, "BOSS REWARD: " .. Config.Money(c) .. "!", GOLD) end)
					api.Hook("EventBoss", p)
					return
				end
				local cash, first, trophy = Boss.Reward(st.data, f.boss, f.week, api.Income(st.data))
				api.AddCash(st.data, cash)
				api.Dirty(st)
				task.delay(2.2, function() -- after the fall
					api.Notify(p, "BOSS REWARD: " .. Config.Money(cash) .. (if first then " + 1 LUCKY SNIPE!" else "!"), GOLD)
					if trophy then
						api.Notify(p, "NEW BOSS TROPHY! +" .. math.floor(Config.Boss.trophy * 100 + 0.5) .. "% CASH FOREVER!", GOLD)
					end
				end)
				api.Hook("BossWin", p, f.boss, first)
			end)
			if not ok then warn("[SFM] boss reward failed: " .. tostring(err)) end
		end
	end
end

function Boss.Start(now: number?, event: boolean?): boolean
	local t = now or os.time()
	local n = #Players:GetPlayers()
	if fight or n == 0 then return false end
	fights += 1
	local week = Config.BossWeek(t)
	local hp = B.hp * n
	fight = { n = fights, boss = if event then #Config.Biomes + 1 else Config.BossOfWeek(week), week = week, hp = hp, max = hp, endsAt = t + B.seconds, hits = {}, dmg = {} }
	publish()
	announce("BOSS FIGHT! " .. string.upper(name(fight.boss)) .. " IS HERE! SHOOT IT TOGETHER!", RED)
	return true
end

function Boss.Active(): boolean
	return fight ~= nil
end

function Boss.Tick(now: number)
	if fight and now >= fight.endsAt then
		local f = fight
		fight = nil
		publish()
		announce(string.upper(name(f.boss)) .. " GOT AWAY! IT WILL BE BACK!", GREY)
	end
	if nextAt - now <= 60 and nextAt > now and not warned and not fight then
		warned = true
		if #Players:GetPlayers() > 0 then announce((if isEvent(nextAt) then string.upper(name(#Config.Biomes + 1)) .. " COMES" else "BOSS FIGHT") .. " IN 1 MINUTE! GO TO THE YELLOW LINE!", RED) end
	end
	if now >= nextAt then
		local ev = isEvent(nextAt)
		schedule(now)
		if not Boss.Start(now, ev) then publish() end
	end
end

local function onHit(player: Player): any
	local f = fight
	local st = api.State(player)
	if not f or not st then return { ok = false } end
	local t = os.clock()
	if t - (lastHit[player] or -math.huge) < B.minGap then return { ok = false, wait = true } end
	lastHit[player] = t
	local crit = rng:NextNumber() < B.crit
	local dmg = math.floor((B.damage + B.perGun * (st.data.gun - 1)) * rng:NextNumber(0.9, 1.1) * (if crit then B.critMul else 1) + 0.5)
	dmg = math.min(dmg, f.hp)
	f.hp -= dmg
	local id = player.UserId
	f.hits[id] = (f.hits[id] or 0) + 1
	f.dmg[id] = (f.dmg[id] or 0) + dmg
	if f.hp <= 0 then
		fight = nil
		publish()
		win(f)
	else
		ReplicatedStorage:SetAttribute("SFM_BossHp", f.hp)
	end
	return { ok = true, dmg = dmg, crit = crit, hp = f.hp }
end

function Boss.Init()
	api = GameService.Api
	-- +2 % cash for every trophy
	table.insert(GameService.CashBonus, function(d): number
		return 1 + B.trophy * Config.TrophyCount(d.trophies)
	end)
	table.insert(GameService.SnapExtra, function(st, out)
		out.trophies = table.clone(st.data.trophies)
		out.bossDone = st.data.bossWeek == Config.BossWeek(os.time()) -- this week's trophy fight is won
	end)
	Net.Get("BossHit").OnServerInvoke = onHit
	Players.PlayerRemoving:Connect(function(p) lastHit[p] = nil end)
	schedule(os.time())
	publish()
	task.spawn(function()
		while true do
			task.wait(0.5)
			local ok, err = pcall(Boss.Tick, os.time())
			if not ok then warn("[SFM] boss tick failed: " .. tostring(err)) end
		end
	end)
end

return Boss
