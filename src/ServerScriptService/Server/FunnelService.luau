-- Snipe for Monsters :: v23 WHERE DO PLAYERS QUIT. Sends the first steps of every NEW player to Roblox's own analytics
-- (Creator Hub > the game > Analytics > Funnel / Custom / Economy pages). Nothing personal is sent, and it never changes the game.
--   Onboarding funnel   the steps in Config.Funnel, each once per player (d.fun = last step sent, saved)
--   Progression         every zone and gun, the first time
--   Custom events       "Left Game" (value = minutes played, with the step they were on), "Skip Tutorial", "Friend Bonus", "Boss Win", "Invite"
-- Players from before v23 are not counted in the funnel. Tests in Studio are not sent.
local AnalyticsService = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local GameService = require(script.Parent:WaitForChild("GameService"))

local Funnel = {}
local joinedAt: { [Player]: number } = {}
local warned = false
local on = not RunService:IsStudio()

local function send(method: string, player: Player, ...)
	if not on then return end
	local args = table.pack(...)
	local ok, err = pcall(function()
		local s: any = AnalyticsService
		s[method](s, player, table.unpack(args, 1, args.n))
	end)
	if not ok and not warned then
		warned = true
		warn("[SFM] analytics: " .. tostring(err))
	end
end

local function zones(d): number
	local n = 0
	for _, b in ipairs(Config.Biomes) do
		if d.range >= b.range then n += 1 end
	end
	return n
end

-- how far this player has come (1 = joined). The first five are the tutorial's own steps, so they always come in order.
function Funnel.Reached(d): number
	local t = math.clamp(d.tutorial, 1, 5)
	if t < 5 then return t end
	local z = zones(d)
	return if z >= 5 then 7 elseif z >= 3 then 6 else 5
end

function Funnel.Check(player: Player)
	local st = GameService.Api.State(player)
	if not st then return end
	local d = st.data
	local to = Funnel.Reached(d)
	while d.fun < to do
		d.fun += 1
		send("LogOnboardingFunnelStepEvent", player, d.fun, Config.Funnel[d.fun])
	end
end

function Funnel.Init()
	for _, p in ipairs(game:GetService("Players"):GetPlayers()) do -- (here before this service)
		joinedAt[p] = os.clock()
		task.defer(Funnel.Check, p)
	end
	GameService.On("Loaded", function(player: Player)
		joinedAt[player] = os.clock()
		Funnel.Check(player)
	end)
	GameService.On("Tutorial", Funnel.Check)
	GameService.On("Zone", function(player: Player, b: number)
		Funnel.Check(player)
		send("LogProgressionCompleteEvent", player, "Zones", b, Config.Biomes[b].name)
	end)
	GameService.On("Gun", function(player: Player, i: number)
		send("LogProgressionCompleteEvent", player, "Guns", i, Config.Guns[i].name)
	end)
	GameService.On("SkipTutorial", function(player: Player) send("LogCustomEvent", player, "Skip Tutorial") end)
	GameService.On("Invite", function(player: Player) send("LogCustomEvent", player, "Invite") end)
	GameService.On("Friend", function(player: Player, n: number) send("LogCustomEvent", player, "Friend Bonus", n) end)
	GameService.On("BossWin", function(player: Player) send("LogCustomEvent", player, "Boss Win") end)
	task.spawn(function() -- (a step can also be reached without a hook, e.g. the $1 dummy)
		while true do
			task.wait(3)
			for _, p in ipairs(game:GetService("Players"):GetPlayers()) do
				pcall(Funnel.Check, p)
			end
		end
	end)
	GameService.On("Leaving", function(player: Player, d)
		local t = joinedAt[player]
		joinedAt[player] = nil
		if t then
			local step = Config.Funnel[Funnel.Reached(d)]
			send("LogCustomEvent", player, "Left Game", math.max(1, math.ceil((os.clock() - t) / 60)),
				{ [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = "Step: " .. step })
		end
	end)
end

return Funnel
