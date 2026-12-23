-- Snipe for Monsters :: v24 free rewards.
--   LOGIN STREAK  Config.Streak, 7 days, one claim per game day (the day turns together with the daily quests). A missed day starts
--                 again at day 1; after day 7 it starts over. d.streak = last day claimed (0..7), d.streakDay = on which game day.
--   GROUP GIFT    Config.GroupGift, once per player, only for members of the Roblox group (Config.GroupId; 0 = the group that owns
--                 the game). Membership is always checked here, never believed from the client.
--   BADGES        Config.Badges; id = 0 -> not made on the Creator Hub yet, skipped. Old players get theirs when they join.
-- Client: UI/PanelRewards.luau (window), Hud (REWARDS button), UI/LikeCard.luau (the one "like" reminder; d.likeAsked).
local BadgeService = game:GetService("BadgeService")
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local GameService = require(script.Parent:WaitForChild("GameService"))

local Rewards = {}
local GOLD = Color3.fromRGB(255, 205, 60)
local api: any = nil

----------------------------------------------------------------------------
-- giving
----------------------------------------------------------------------------
-- gives one reward ({ kind, seconds / min / n / egg }) -> what it was, as text
function Rewards.Give(d, r: any, income: number): string
	if r.kind == "cash" then
		local amount = math.max(r.min or 0, math.floor(income * (r.seconds or 0)))
		api.AddCash(d, amount)
		return Config.Money(amount)
	elseif r.kind == "boost" then
		d.boostEnd = math.max(os.time(), d.boostEnd) + r.seconds
		return "2X CASH & RANGE for " .. r.seconds // 60 .. " MIN"
	elseif r.kind == "lucky" then
		d.luckyCharges += r.n
		return r.n .. " LUCKY SNIPE" .. (if r.n == 1 then "" else "S")
	elseif r.kind == "egg" then
		d.eggs[r.egg] = math.min(1e4, (d.eggs[r.egg] or 0) + (r.n or 1))
		return string.upper(Config.Eggs[r.egg].name)
	end
	return "?"
end

----------------------------------------------------------------------------
-- login streak
----------------------------------------------------------------------------
-- -> the day (1..7) that can be claimed now or was claimed today, can it be claimed?
function Rewards.StreakState(d, today: number): (number, boolean)
	if d.streakDay >= today then return math.max(1, d.streak), false end
	if d.streakDay == today - 1 then return d.streak % #Config.Streak + 1, true end
	return 1, true
end

local function claimStreak(st)
	local d = st.data
	local today = api.Day()
	local day, ready = Rewards.StreakState(d, today)
	if not ready then return false, "Already claimed! Come back tomorrow." end
	d.streak, d.streakDay = day, today
	d.streakBest = math.max(d.streakBest, day)
	local text = Rewards.Give(d, Config.Streak[day], api.Income(d))
	return true, "DAY " .. day .. "! " .. text .. "!"
end

----------------------------------------------------------------------------
-- group gift
----------------------------------------------------------------------------
function Rewards.GroupId(): number
	if Config.GroupId > 0 then return Config.GroupId end
	if game.CreatorType == Enum.CreatorType.Group and game.CreatorId > 0 then return game.CreatorId end
	return 0
end

-- Player:IsInGroup remembers its answer from the join on, so somebody who joins the group while playing is asked for fresh
local function isMember(player: Player, group: number): boolean?
	local ok, yes = pcall(function() return player:IsInGroup(group) end)
	if ok and yes then return true end
	local ok2, list = pcall(function() return GroupService:GetGroupsAsync(player.UserId) end)
	if not ok2 or type(list) ~= "table" then return nil end
	for _, g in ipairs(list) do
		if type(g) == "table" and g.Id == group then return true end
	end
	return false
end

local function claimGroup(st)
	local d = st.data
	local group = Rewards.GroupId()
	if group == 0 then return false, "Coming soon!" end
	if d.groupGift then return false, "You already have the group gift!" end
	if st.groupBusy then return false, "One moment..." end
	st.groupBusy = true
	local member = isMember(st.player, group) -- (yields)
	st.groupBusy = false
	if api.State(st.player) ~= st or d.groupGift then return false, nil end
	if member == nil then return false, "Roblox did not answer. Try again!" end
	if not member then return false, "Join the group first!" end
	d.groupGift = true
	local got = {}
	for _, r in ipairs(Config.GroupGift) do
		table.insert(got, Rewards.Give(d, r, api.Income(d)))
	end
	return true, "THANK YOU! " .. table.concat(got, " + ") .. "!"
end

----------------------------------------------------------------------------
-- badges
----------------------------------------------------------------------------
local function zoneDone(d): boolean
	for b = 1, #Config.Biomes do
		local all = true
		for slot = 1, Config.SpeciesPerBiome do
			if not d.idx[Config.IdxKey((b - 1) * Config.SpeciesPerBiome + slot)] then
				all = false
				break
			end
		end
		if all then return true end
	end
	return false
end

local EARNED: { [string]: (any) -> boolean } = {
	catch = function(d) return next(d.idx) ~= nil end,
	boss = function(d) return d.bossWins > 0 end,
	zone = zoneDone,
	void = function(d) return d.range >= Config.Biomes[#Config.Biomes].range end,
	streak = function(d) return d.streakBest >= #Config.Streak end,
}
Rewards.Earned = EARNED

local function award(player: Player, id: number): boolean -- true = no need to try again
	local ok, has = pcall(function() return BadgeService:UserHasBadgeAsync(player.UserId, id) end)
	if ok and has then return true end
	if not ok or player.Parent ~= Players then return false end
	return (pcall(function() BadgeService:AwardBadgeAsync(player.UserId, id) end))
end

function Rewards.CheckBadges(st)
	st.badges = st.badges or {}
	for _, b in ipairs(Config.Badges) do
		local seen = st.badges[b.key]
		if b.id > 0 and seen ~= true and (seen or 0) < 30 and EARNED[b.key] and EARNED[b.key](st.data) then
			local tries = (seen or 0) + 1
			st.badges[b.key] = true
			task.spawn(function()
				if not award(st.player, b.id) then st.badges[b.key] = tries end
			end)
		end
	end
end

----------------------------------------------------------------------------
function Rewards.Init()
	api = GameService.Api
	local A = GameService.Actions
	A.StreakClaim = claimStreak
	A.GroupClaim = claimGroup
	A.LikeAsked = function(st)
		st.data.likeAsked = true
		return true, nil
	end
	table.insert(GameService.SnapExtra, function(st, out)
		local d = st.data
		local day, ready = Rewards.StreakState(d, api.Day())
		out.streak = { day = day, ready = ready }
		local group = Rewards.GroupId()
		out.group = if group > 0 then { id = group, done = d.groupGift } else false
		out.likeAsked = d.likeAsked
	end)
	task.spawn(function()
		while true do
			task.wait(5)
			for _, p in ipairs(Players:GetPlayers()) do
				local st = api.State(p)
				if st then
					local ok, err = pcall(Rewards.CheckBadges, st)
					if not ok then warn("[SFM] badges: " .. tostring(err)) end
				end
			end
		end
	end)
	local missing = 0
	for _, b in ipairs(Config.Badges) do
		if b.id == 0 then missing += 1 end
	end
	if missing > 0 then print("[SFM] " .. missing .. " badges have no id yet (Config.Badges)") end
	if Rewards.GroupId() == 0 then print("[SFM] no Roblox group: the group gift is hidden (Config.GroupId)") end
end

return Rewards
