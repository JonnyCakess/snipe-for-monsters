-- Snipe for Monsters :: v23 FRIEND BONUS. +10 % cash for every Roblox friend in the same server (Config.FriendBonus), for both
-- of them. Counted here (never by the client): asked when somebody joins or leaves, and again every two minutes so new
-- friendships count too. The snapshot carries friends = how many are here.
local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local GameService = require(script.Parent:WaitForChild("GameService"))

local Friends = {}
local F = Config.FriendBonus
local count: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any -- profile table -> friends here
local known: { [string]: boolean } = {} -- "1:2" (smaller id first)
local running, again = false, false

local function key(a: number, b: number): string
	return math.min(a, b) .. ":" .. math.max(a, b)
end

function Friends.Mul(n: number): number
	return 1 + F.per * math.clamp(n, 0, F.max)
end

local function recount()
	local list = Players:GetPlayers()
	for _, p in ipairs(list) do
		local st = GameService.Api.State(p)
		if st then
			local n = 0
			for _, o in ipairs(list) do
				if o ~= p and known[key(p.UserId, o.UserId)] then n += 1 end
			end
			local before = count[st.data] or 0
			if n ~= before then
				count[st.data] = n
				GameService.Api.Dirty(st)
				if n > before then
					GameService.Api.Notify(p, "FRIEND BONUS! +" .. math.floor((Friends.Mul(n) - 1) * 100 + 0.5) .. "% CASH!", Color3.fromRGB(90, 230, 110))
					GameService.Api.Hook("Friend", p, n)
				end
			end
		end
	end
end

-- asks Roblox for every pair here that is not known to be friends (yields)
function Friends.Refresh()
	if running then
		again = true
		return
	end
	running = true
	repeat
		again = false
		local list = Players:GetPlayers()
		for i, a in ipairs(list) do
			for j = i + 1, #list do
				local b = list[j]
				local k = key(a.UserId, b.UserId)
				if not known[k] and a.UserId > 0 and b.UserId > 0 and a.Parent and b.Parent then
					local ok, yes = pcall(function()
						return (a :: any):IsFriendsWith(b.UserId)
					end)
					if ok and yes == true then known[k] = true end
				end
			end
		end
		recount()
	until not again
	running = false
end

function Friends.Init()
	table.insert(GameService.CashBonus, function(d): number
		return Friends.Mul(count[d] or 0)
	end)
	table.insert(GameService.SnapExtra, function(st, out)
		out.friends = count[st.data] or 0
	end)
	GameService.On("Loaded", function() Friends.Refresh() end)
	Players.PlayerRemoving:Connect(function(p)
		local id = tostring(p.UserId)
		for k in pairs(known) do
			local a, b = string.match(k, "^(%-?%d+):(%-?%d+)$")
			if a == id or b == id then known[k] = nil end
		end
		task.defer(recount)
	end)
	task.spawn(function()
		while true do
			task.wait(120)
			pcall(Friends.Refresh)
		end
	end)
	task.spawn(Friends.Refresh)
end

return Friends
