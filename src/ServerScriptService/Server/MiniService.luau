-- Snipe for Monsters :: v26 MINI GAMES while training (Config.Mini; the games themselves: Client/UI/MiniGames.luau).
-- The dummy keeps being hit while a player plays; a finished game pays a bonus worth some dummy hits (by stars).
-- The client only sends a score. The server knows when the game started, so a score can never be faster than the game
-- allows and a bonus can never be worth more than Config.Mini.perSecond hits for each second really played.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local GameService = require(script.Parent:WaitForChild("GameService"))

local Mini = {}
local M = Config.Mini
local api: any = nil
local TRAINING = 12 -- s since the last dummy hit that still count as "training" (as for the 2X bubble)

local function training(st): boolean
	return os.clock() - st.lastTrain <= TRAINING
end

-- (stars, bonus in dummy hits) for a score after `secs` seconds
function Mini.Judge(g: any, score: number, secs: number): (number, number, number)
	score = math.clamp(math.floor(score), 0, math.floor(math.min(secs, g.secs + 5) * g.rate) + 1)
	local stars = 0
	for i, need in ipairs(g.stars) do
		if score >= need then stars = i end
	end
	return score, stars, math.min(M.hits[stars + 1], math.floor(secs * M.perSecond))
end

function Mini.Init()
	api = GameService.Api
	GameService.Actions.MiniStart = function(st, id)
		local g = Config.MiniById[id]
		if not g then return false, "?" end
		if not training(st) then return false, "Train to play!" end
		st.mini = { id = id, at = os.clock() }
		return true
	end
	GameService.Actions.MiniEnd = function(st, score)
		local run = st.mini
		st.mini = nil
		if not run or type(score) ~= "number" or score ~= score or not training(st) then return false end
		local secs = os.clock() - run.at
		if secs < M.minSeconds then return true, nil, { score = 0, stars = 0, gain = 0, best = st.data.mini[run.id] or 0 } end
		local n, stars, hits = Mini.Judge(Config.MiniById[run.id], score, secs)
		local d = st.data
		local gain = Config.Dummies[d.dum].gain * api.RangeMul(d) * hits
		if n == 0 then gain = 0 end
		if gain > 0 then api.Range(st, d.range + gain) end
		local old = d.mini[run.id] or 0
		if n > old then d.mini[run.id] = n end
		return true, nil, { score = n, stars = stars, gain = gain, best = math.max(old, n), new = n > old }
	end
	table.insert(GameService.SnapExtra, function(st, out)
		out.mini = table.clone(st.data.mini)
	end)
end

return Mini
