-- Snipe for Monsters :: admin menu backend (v10). See README.md "Admin menu".
-- Who is an admin (decided HERE on the server, never by the client):
--   * Studio (RunService:IsStudio()): every local tester.
--   * game.CreatorId when the place is owned by a user.
--   * group-owned place: the group owner (rank 255) and members with rank >= Config.AdminMinRank.
--   * any UserId listed in Config.Admins.
-- Remotes: AdminRF (RemoteFunction, C->S: (cmd: string, args: table?) -> { ok, msg, data }) and AdminEvent
-- (RemoteEvent, S->C admins only: ("log", line)). Every AdminRF call is re-validated (admin check, argument types and
-- ranges), rate-limited and logged (print + the admin activity feed; + other servers if Config.AdminLogAllServers).
-- Cross-server (MessagingService topic "SFM_Admin"): server luck and global messages. The current global luck is also
-- stored in DataStore "SFM_Admin" key "GlobalLuck" so servers that start later pick it up until it expires.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MessagingService = game:GetService("MessagingService")
local DataStoreService = game:GetService("DataStoreService")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(Shared:WaitForChild("Net"))
local GameService = require(script.Parent:WaitForChild("GameService"))
local TagService = require(script.Parent:WaitForChild("TagService")) -- v11 player tags (TAGS tab; see TagService.luau)

local AdminService = {}

local TOPIC = "SFM_Admin"
local STORE_NAME = "SFM_Admin"
local LUCK_KEY = "GlobalLuck"
local IS_STUDIO = RunService:IsStudio()
local JOB = game.JobId
local MSG_MAX = 200            -- characters in a global message
local LUCK_MAX = 1000          -- highest server luck multiplier
local LUCK_MAX_MINUTES = 1440  -- longest server luck (24 h)
local BUCKET_MAX = 15          -- rate limit: burst of calls ...
local BUCKET_RATE = 2          -- ... refilled at this many calls per second
local BROADCAST_GAP = 5        -- seconds between two global messages from one admin
local LOG_KEEP = 40

local GOLD = Color3.fromRGB(255, 214, 77)
local LUCK_GREEN = Color3.fromRGB(110, 255, 120)

local initialized = false
local admins: { [Player]: boolean } = {}      -- server-side truth
local buckets: { [Player]: { n: number, t: number } } = {}
local lastBroadcast: { [Player]: number } = {}
local deniedWarn: { [Player]: number } = {}
local recentLog: { string } = {}
local startedAt = os.time()
local crossServer = false
local luckStore: DataStore? = nil
local luckWasOn = false

local AdminRF: RemoteFunction
local AdminEvent: RemoteEvent
local AnnounceRemote: RemoteEvent

----------------------------------------------------------------------------
-- helpers
----------------------------------------------------------------------------
local function isInt(v: any, lo: number, hi: number): boolean
	return type(v) == "number" and v == v and v % 1 == 0 and v >= lo and v <= hi
end

local function finite(v: any): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function clockText(): string
	local t = os.date("!*t")
	return string.format("%02d:%02d:%02d", t.hour, t.min, t.sec)
end

local function fmtMult(m: number): string
	return Config.Format(m)
end

local function minutesText(secs: number): string
	local m = math.max(1, math.floor(secs / 60 + 0.5))
	if m >= 120 and m % 60 == 0 then
		return (m // 60) .. " HOURS"
	end
	return m .. " MIN"
end

----------------------------------------------------------------------------
-- admin check
----------------------------------------------------------------------------
local function listedAdmin(uid: number): boolean
	local list = Config.Admins
	if type(list) ~= "table" then return false end
	for k, v in pairs(list) do
		if (type(v) == "number" and v == uid) or (k == uid and v == true) then
			return true
		end
	end
	return false
end

local function computeAdmin(player: Player): boolean
	if IS_STUDIO then
		return true
	end
	local uid = player.UserId
	if uid <= 0 then
		return false
	end
	if listedAdmin(uid) then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return game.CreatorId > 0 and uid == game.CreatorId
	elseif game.CreatorType == Enum.CreatorType.Group and game.CreatorId > 0 then
		local minRank = math.clamp(math.floor(tonumber(Config.AdminMinRank) or 255), 1, 255)
		for attempt = 1, 3 do
			local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
			if ok and type(rank) == "number" then
				return rank >= 255 or rank >= minRank
			end
			if player.Parent ~= Players then return false end
			warn("[SFM ADMIN] GetRankInGroup failed (attempt " .. attempt .. "): " .. tostring(rank))
			task.wait(2 * attempt)
		end
	end
	return false
end

local function isAdmin(player: any): boolean
	return typeof(player) == "Instance" and player:IsA("Player") and admins[player] == true and player.Parent == Players
end

----------------------------------------------------------------------------
-- logging
----------------------------------------------------------------------------
local function pushLog(line: string)
	table.insert(recentLog, line)
	while #recentLog > LOG_KEEP do
		table.remove(recentLog, 1)
	end
	for p in pairs(admins) do
		if p.Parent == Players then
			AdminEvent:FireClient(p, "log", line)
		end
	end
end

local function publish(data: { [string]: any }): (boolean, string?)
	if IS_STUDIO then
		-- a Studio test must never change live servers
		return false, "Studio test: other servers are not contacted"
	end
	local ok, err = pcall(function()
		MessagingService:PublishAsync(TOPIC, data)
	end)
	if not ok then
		warn("[SFM ADMIN] MessagingService publish failed: " .. tostring(err))
		return false, tostring(err)
	end
	return true, nil
end

local function log(admin: Player, text: string)
	print("[SFM ADMIN] " .. admin.Name .. " (" .. admin.UserId .. "): " .. text)
	local line = clockText() .. " " .. admin.DisplayName .. ": " .. text
	pushLog(line)
	if Config.AdminLogAllServers == true and not IS_STUDIO then
		task.spawn(publish, { k = "log", t = string.sub("[" .. string.sub(JOB, 1, 8) .. "] " .. line, 1, 300), j = JOB })
	end
end

----------------------------------------------------------------------------
-- rate limit (token bucket per player)
----------------------------------------------------------------------------
local function takeToken(player: Player): boolean
	local now = os.clock()
	local b = buckets[player]
	if not b then
		b = { n = BUCKET_MAX, t = now }
		buckets[player] = b
	end
	b.n = math.min(BUCKET_MAX, b.n + (now - b.t) * BUCKET_RATE)
	b.t = now
	if b.n < 1 then
		return false
	end
	b.n -= 1
	return true
end

----------------------------------------------------------------------------
-- server luck + messages (local apply; shared by commands and MessagingService)
----------------------------------------------------------------------------
local function applyLuck(mult: number, endsAt: number, global: boolean, announce: boolean)
	local wasMult = GameService.Admin.GetServerLuck()
	GameService.Admin.SetServerLuck(mult, endsAt, global)
	local m, e = GameService.Admin.GetServerLuck()
	luckWasOn = m > 1
	if not announce then return end
	if m > 1 then
		AnnounceRemote:FireAllClients("SERVER LUCK x" .. fmtMult(m) .. " FOR " .. minutesText(e - os.time()) .. "!", LUCK_GREEN, "event")
	elseif wasMult > 1 then
		AnnounceRemote:FireAllClients("SERVER LUCK HAS ENDED!", LUCK_GREEN, "event")
	end
end

local function saveGlobalLuck(mult: number, endsAt: number)
	local store = luckStore
	if not store or IS_STUDIO then return end -- a Studio test must never change live servers
	task.spawn(function()
		local ok, err = pcall(function()
			store:SetAsync(LUCK_KEY, { m = mult, e = endsAt })
		end)
		if not ok then
			warn("[SFM ADMIN] could not store the global luck: " .. tostring(err))
		end
	end)
end

local function showMessage(text: string)
	AnnounceRemote:FireAllClients(text, GOLD, "admin")
end

-- Roblox requires filtering any player-written text shown to others. nil on failure (never send unfiltered text).
local function filterBroadcast(text: string, fromUserId: number): string?
	local ok, res = pcall(function()
		return TextService:FilterStringAsync(text, fromUserId, Enum.TextFilterContext.PublicChat)
	end)
	if not ok or not res then
		warn("[SFM ADMIN] FilterStringAsync failed: " .. tostring(res))
		return nil
	end
	local ok2, out = pcall(function()
		return res:GetNonChatStringForBroadcastAsync()
	end)
	if not ok2 or type(out) ~= "string" then
		warn("[SFM ADMIN] GetNonChatStringForBroadcastAsync failed: " .. tostring(out))
		return nil
	end
	return out
end

local function onMessage(message: any)
	local data = type(message) == "table" and message.Data or nil
	if type(data) ~= "table" or data.j == JOB then
		return -- not ours / sent by this server (already applied here)
	end
	local kind = data.k
	if kind == "luck" then
		local m, e = data.m, data.e
		if finite(m) and finite(e) then
			applyLuck(math.clamp(m, 1, LUCK_MAX), e, true, true)
		end
	elseif kind == "msg" then
		local t = data.t
		if type(t) == "string" and #t > 0 and #t <= MSG_MAX * 4 then
			showMessage(t) -- already filtered for broadcast by the sending server
		end
	elseif kind == "log" then
		if type(data.t) == "string" and #data.t <= 300 then
			pushLog(data.t)
		end
	elseif kind == "tags" then
		TagService.OnMessage(data) -- v11: a player's tags changed in another server
	end
end

----------------------------------------------------------------------------
-- argument parsing
----------------------------------------------------------------------------
-- target spec: "me" | "all" | userId | { userId, ... } | name / display-name prefix
local function resolveTargets(admin: Player, spec: any): ({ Player }?, string?)
	local out = {}
	local function addP(p: Player?)
		if p and p.Parent == Players and GameService.Admin.IsLoaded(p) and not table.find(out, p) then
			table.insert(out, p)
		end
	end
	if spec == "me" then
		addP(admin)
	elseif spec == "all" then
		for _, p in ipairs(Players:GetPlayers()) do
			addP(p)
		end
	elseif isInt(spec, 1, 1e13) then
		addP(Players:GetPlayerByUserId(spec))
	elseif type(spec) == "table" then
		if #spec < 1 or #spec > 50 then return nil, "Pick 1-50 players." end
		for i = 1, #spec do
			local id = spec[i]
			if not isInt(id, 1, 1e13) then return nil, "Invalid player list." end
			addP(Players:GetPlayerByUserId(id))
		end
	elseif type(spec) == "string" and #spec >= 1 and #spec <= 40 then
		local q = string.lower(spec)
		local exact, prefix = {}, {}
		for _, p in ipairs(Players:GetPlayers()) do
			local n, d = string.lower(p.Name), string.lower(p.DisplayName)
			if n == q or d == q then
				table.insert(exact, p)
			elseif string.sub(n, 1, #q) == q or string.sub(d, 1, #q) == q then
				table.insert(prefix, p)
			end
		end
		local found = if #exact > 0 then exact else prefix
		if #found > 1 then
			local names = {}
			for i = 1, math.min(4, #found) do names[i] = found[i].Name end
			return nil, #found .. " players match \"" .. spec .. "\": " .. table.concat(names, ", ")
		end
		addP(found[1])
	else
		return nil, "Pick a player first."
	end
	if #out == 0 then
		return nil, "No matching player is online (or still loading)."
	end
	return out, nil
end

local function targetText(list: { Player }): string
	if #list == 1 then return list[1].DisplayName end
	return #list .. " players"
end

----------------------------------------------------------------------------
-- commands: fn(admin, args) -> (ok, msg, data?)
----------------------------------------------------------------------------
local Commands = {}

function Commands.Info(admin: Player, _args)
	local rows = GameService.Admin.PlayerRows()
	for _, r in ipairs(rows) do
		local p = Players:GetPlayerByUserId(r.userId)
		r.admin = p ~= nil and admins[p] == true
		-- v11 tags (TAGS tab player list)
		local tags = p and p:GetAttribute("SFM_Tags")
		local shown = p and p:GetAttribute("SFM_TagShown")
		r.tags = if type(tags) == "string" then tags else ""
		r.tagShown = if type(shown) == "string" then shown else ""
	end
	local events = GameService.Admin.EventInfo()
	table.insert(events.list, { id = "WeeklyBoss", name = "BOSS FIGHT", seconds = Config.Boss.seconds }) -- v23
	if Config.EventOn(os.time()) then -- v25
		table.insert(events.list, { id = "EventBoss", name = string.upper(Config.Species[Config.Event.boss].name) .. " FIGHT", seconds = Config.Boss.seconds })
		table.insert(events.list, { id = "EventCandy", name = "+1000 CANDY", seconds = 0 })
	end
	local m, e, g = GameService.Admin.GetServerLuck()
	local logCopy = table.clone(recentLog)
	return true, nil, {
		players = rows,
		uptime = os.time() - startedAt,
		serverTime = os.time(),
		jobId = if JOB == "" then "studio" else JOB,
		placeVersion = game.PlaceVersion,
		maxPlayers = Players.MaxPlayers,
		luck = { mult = m, endsAt = e, global = g },
		events = events,
		crossServer = crossServer,
		studio = IS_STUDIO,
		log = logCopy,
		me = admin.UserId,
		tagOwner = TagService.IsOwnerLevel(admin), -- v11: may give/remove OWNER / ADMIN / DEV tags
	}
end

local GIVE_KINDS = { cash = true, range = true, lucky = true, dice = true, egg = true, pet = true, pass = true }

function Commands.Give(admin: Player, args)
	local kind = args.kind
	if type(kind) ~= "string" or not GIVE_KINDS[kind] then return false, "Unknown item." end
	-- validate everything BEFORE touching anyone
	local amount = args.amount
	if kind == "cash" or kind == "range" then
		if not finite(amount) or amount == 0 or math.abs(amount) > 1e300 then return false, "Enter an amount (max 1e300)." end
	elseif kind == "lucky" then
		if not isInt(amount, -100000, 100000) or amount == 0 then return false, "Amount must be a whole number (1 - 100000)." end
	elseif kind == "dice" then
		if not isInt(args.dice, 1, #Config.Dice) then return false, "Pick a dice type." end
		local mx = Config.DiceUpMax or 8
		if not isInt(amount, -mx, mx) or amount == 0 then return false, "Dice amount must be 1 - " .. mx .. "." end
	elseif kind == "egg" then
		if type(args.egg) ~= "string" or not (Config.Eggs and Config.Eggs[args.egg]) then return false, "Pick an egg." end
		if not isInt(amount, 1, 100) then return false, "Egg amount must be 1 - 100." end
	elseif kind == "pet" then
		if not isInt(args.s, 1, #Config.Species) then return false, "Pick a monster." end
		if not isInt(args.z, 1, #Config.Sizes) then return false, "Pick a size." end
		if not isInt(args.m, 1, #Config.Mutations) then return false, "Pick a mutation." end
		if not isInt(amount, 1, 20) then return false, "Monster amount must be 1 - 20." end
	elseif kind == "pass" then
		local okKey = false
		for _, gp in ipairs(Config.Gamepasses or {}) do
			if gp.key == args.key then okKey = true end
		end
		if not okKey then return false, "Pick a game pass." end
		if type(args.on) ~= "boolean" then return false, "Invalid state." end
	end
	local targets, err = resolveTargets(admin, args.target)
	if not targets then return false, err end

	local A = GameService.Admin
	local okN, lastMsg, firstErr = 0, "", nil
	for _, p in ipairs(targets) do
		local ok, msg
		if kind == "cash" then
			ok, msg = A.GiveCash(p, amount)
		elseif kind == "range" then
			ok, msg = A.GiveRange(p, amount)
		elseif kind == "lucky" then
			ok, msg = A.GiveLucky(p, amount)
		elseif kind == "dice" then
			ok, msg = A.GiveDice(p, args.dice, amount)
		elseif kind == "egg" then
			ok, msg = A.GiveEggs(p, args.egg, amount)
		elseif kind == "pet" then
			ok, msg = A.GivePet(p, args.s, args.z, args.m, amount)
		else
			ok, msg = A.SetPass(p, args.key, args.on)
		end
		if ok then
			okN += 1
			lastMsg = tostring(msg)
		elseif not firstErr then
			firstErr = p.DisplayName .. ": " .. tostring(msg)
		end
	end
	if okN == 0 then
		return false, firstErr or "Nothing was given."
	end
	local text = lastMsg .. " -> " .. (if okN == #targets then targetText(targets) else okN .. "/" .. #targets .. " players")
	log(admin, "GIVE " .. kind .. " " .. text .. (if firstErr then " (" .. firstErr .. ")" else ""))
	return true, "Gave " .. text .. (if firstErr then " (" .. firstErr .. ")" else "")
end

function Commands.Reset(admin: Player, args)
	if args.confirm ~= "RESET" then return false, "Reset needs confirmation." end
	if not isInt(args.userId, 1, 1e13) then return false, "Pick a player." end
	local p = Players:GetPlayerByUserId(args.userId)
	if not p then return false, "That player left." end
	if admins[p] and p ~= admin then return false, "You can't reset another admin." end
	local ok, msg = GameService.Admin.ResetData(p)
	if not ok then return false, p.DisplayName .. ": " .. tostring(msg) end
	log(admin, "RESET DATA of " .. p.Name .. " (" .. p.UserId .. ")")
	return true, "Reset " .. p.DisplayName .. "'s progress."
end

function Commands.Kick(admin: Player, args)
	if not isInt(args.userId, 1, 1e13) then return false, "Pick a player." end
	local p = Players:GetPlayerByUserId(args.userId)
	if not p then return false, "That player left." end
	if p == admin then return false, "You can't kick yourself." end
	if admins[p] then return false, "You can't kick another admin." end
	log(admin, "KICK " .. p.Name .. " (" .. p.UserId .. ")")
	p:Kick("You were removed from this server by an admin.")
	return true, "Kicked " .. p.DisplayName .. "."
end

function Commands.Luck(admin: Player, args)
	local mult, minutes, scope = args.mult, args.minutes, args.scope
	if scope ~= "server" and scope ~= "all" then return false, "Pick THIS SERVER or ALL SERVERS." end
	if not finite(mult) or mult < 1 or mult > LUCK_MAX then return false, "Luck must be x1 - x" .. LUCK_MAX .. "." end
	mult = math.floor(mult * 100 + 0.5) / 100
	local endsAt = 0
	if mult > 1 then
		if not finite(minutes) or minutes < 1 or minutes > LUCK_MAX_MINUTES then
			return false, "Duration must be 1 - " .. LUCK_MAX_MINUTES .. " minutes."
		end
		endsAt = os.time() + math.floor(minutes * 60 + 0.5)
	else
		mult = 1
	end
	local global = scope == "all"
	applyLuck(mult, endsAt, global, true)
	local what = if mult > 1 then "x" .. fmtMult(mult) .. " for " .. math.floor(minutes * 60 + 0.5) // 60 .. " min" else "OFF"
	if global then
		saveGlobalLuck(mult, endsAt)
		local ok, err = publish({ k = "luck", m = mult, e = endsAt, j = JOB })
		log(admin, "SERVER LUCK " .. what .. " (ALL SERVERS" .. (if ok then "" else ", publish failed") .. ")")
		if not ok then
			return true, "Luck " .. what .. " here, but other servers didn't get it: " .. string.sub(tostring(err), 1, 80)
		end
		return true, "Server luck " .. what .. " in ALL servers!"
	end
	log(admin, "SERVER LUCK " .. what .. " (this server)")
	return true, "Server luck " .. what .. "!"
end

function Commands.Message(admin: Player, args)
	local scope = args.scope
	if scope ~= "server" and scope ~= "all" then return false, "Pick THIS SERVER or ALL SERVERS." end
	local text = args.text
	if type(text) ~= "string" or #text > MSG_MAX * 4 then return false, "Message too long." end
	local n = utf8.len(text)
	if not n then return false, "Invalid characters in the message." end
	text = string.gsub(text, "[%c]", " ")
	text = string.gsub(text, "%s+", " ")
	text = string.match(text, "^%s*(.-)%s*$") or ""
	n = utf8.len(text) or 0
	if n < 1 then return false, "Type a message first." end
	if n > MSG_MAX then return false, "Message too long (max " .. MSG_MAX .. ")." end
	local now = os.clock()
	if now - (lastBroadcast[admin] or -math.huge) < BROADCAST_GAP then
		return false, "Wait a few seconds between messages."
	end
	lastBroadcast[admin] = now
	local filtered = filterBroadcast(text, admin.UserId)
	if not filtered then
		return false, "Roblox's text filter is unavailable right now - message NOT sent. Try again."
	end
	showMessage(filtered)
	if scope == "all" then
		local ok, err = publish({ k = "msg", t = filtered, j = JOB })
		log(admin, "MESSAGE (ALL SERVERS" .. (if ok then "" else ", publish failed") .. "): " .. filtered)
		if not ok then
			return true, "Shown here, but other servers didn't get it: " .. string.sub(tostring(err), 1, 80)
		end
		return true, "Message sent to ALL servers!"
	end
	log(admin, "MESSAGE (this server): " .. filtered)
	return true, "Message sent!"
end

-- v11 tags: TagLookup { query | userId }, TagSet { userId, tag, on }, TagShow { userId, tag ("" auto / "NONE" / id) }
for name, fn in pairs(TagService.Commands) do
	Commands[name] = fn
end

function Commands.Event(admin: Player, args)
	local id = args.id
	if id == "stop" then
		local ok = GameService.Admin.EndEvent()
		if ok then log(admin, "WEATHER EVENT ended") end
		return ok, if ok then "Weather event ended." else "No weather event is running."
	end
	if type(id) ~= "string" or #id > 40 then return false, "Pick an event." end
	if id == "EventCandy" and Config.EventOn(os.time()) then -- v25: for the admin who presses it
		local st = GameService.Api.State(admin)
		if not st then return false, "Not loaded." end
		require(script.Parent:WaitForChild("EventService", 5) :: any).AddCandy(st, 1000)
		return true, "+1000 candy canes for you."
	end
	if id == "WeeklyBoss" or (id == "EventBoss" and Config.EventOn(os.time())) then -- v23
		local okB, started = pcall(function()
			return require(script.Parent:WaitForChild("BossService", 5) :: any).Start(nil, id == "EventBoss")
		end)
		if okB and started then log(admin, "BOSS FIGHT started") end
		return okB and started == true, if okB and started then "The boss is here!" else "A boss fight is already running."
	end
	local ok, msg = GameService.Admin.StartEvent(id)
	if ok then log(admin, "WEATHER EVENT " .. tostring(msg)) end
	return ok, if ok then tostring(msg) .. "!" else "Unknown event."
end

----------------------------------------------------------------------------
-- remote entry
----------------------------------------------------------------------------
local function onInvoke(player: Player, cmd: any, args: any)
	if not isAdmin(player) then
		local now = os.clock()
		if now - (deniedWarn[player] or -math.huge) > 30 then
			deniedWarn[player] = now
			warn("[SFM ADMIN] refused AdminRF call from non-admin " .. player.Name .. " (" .. player.UserId .. ")")
		end
		return { ok = false, msg = "Not allowed." }
	end
	if not takeToken(player) then
		return { ok = false, msg = "Slow down a little!" }
	end
	if type(cmd) ~= "string" or #cmd > 20 then
		return { ok = false, msg = "Invalid command." }
	end
	local fn = Commands[cmd]
	if not fn then
		return { ok = false, msg = "Invalid command." }
	end
	if args == nil then
		args = {}
	elseif type(args) ~= "table" then
		return { ok = false, msg = "Invalid arguments." }
	end
	local okCall, ok, msg, data = pcall(fn, player, args)
	if not okCall then
		warn("[SFM ADMIN] " .. cmd .. " error: " .. tostring(ok))
		return { ok = false, msg = "Server error - check the output." }
	end
	return { ok = ok == true, msg = msg, data = data }
end

----------------------------------------------------------------------------
-- players
----------------------------------------------------------------------------
local function onJoin(player: Player)
	local ok, res = pcall(computeAdmin, player)
	if not ok then
		warn("[SFM ADMIN] admin check failed for " .. player.Name .. ": " .. tostring(res))
		return
	end
	if res == true and player.Parent == Players then
		admins[player] = true
		player:SetAttribute("SFM_Admin", true) -- the client only uses this to show the button; the server never trusts it
		print("[SFM ADMIN] " .. player.Name .. " (" .. player.UserId .. ") is an admin" .. (if IS_STUDIO then " (Studio)" else ""))
		pcall(TagService.SetAdmin, player, true) -- v11: automatic ADMIN tag (same rule, decided only here)
	end
end

local function onLeave(player: Player)
	admins[player] = nil
	buckets[player] = nil
	lastBroadcast[player] = nil
	deniedWarn[player] = nil
end

----------------------------------------------------------------------------
-- public
----------------------------------------------------------------------------
function AdminService.Init()
	if initialized then return end
	initialized = true

	AdminRF = Net.Get("AdminRF")
	AdminEvent = Net.Get("AdminEvent")
	AnnounceRemote = Net.Get("Announce")
	AdminRF.OnServerInvoke = onInvoke

	-- v11 player tags (before the player loop below, so admins found there get the ADMIN tag)
	local okTags, errTags = pcall(TagService.Init, { log = log, publish = publish })
	if not okTags then
		warn("[SFM TAGS] TagService.Init failed: " .. tostring(errTags))
	end

	-- start with luck off (attributes exist so the HUD can read them)
	GameService.Admin.SetServerLuck(1, 0, false)

	Players.PlayerAdded:Connect(onJoin)
	Players.PlayerRemoving:Connect(onLeave)
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(onJoin, p)
	end

	-- cross-server messages (needs a published place with API access; Studio may refuse)
	task.spawn(function()
		local ok, err = pcall(function()
			MessagingService:SubscribeAsync(TOPIC, onMessage)
		end)
		crossServer = ok
		if not ok then
			warn("[SFM ADMIN] cross-server admin messages unavailable: " .. tostring(err))
		end
	end)

	-- global luck that is still running (set by an admin in another server before this one started)
	task.spawn(function()
		local okStore, store = pcall(function()
			return DataStoreService:GetDataStore(STORE_NAME)
		end)
		if not okStore or not store then return end
		luckStore = store
		local ok, data = pcall(function()
			return store:GetAsync(LUCK_KEY)
		end)
		if not ok then
			if not IS_STUDIO then warn("[SFM ADMIN] could not read the global luck: " .. tostring(data)) end
			return
		end
		if type(data) == "table" and finite(data.m) and finite(data.e) and data.m > 1 and data.e > os.time() then
			local m = GameService.Admin.GetServerLuck()
			if m <= 1 then -- nothing set locally meanwhile
				applyLuck(math.clamp(data.m, 1, LUCK_MAX), data.e, true, false)
				print("[SFM ADMIN] global server luck x" .. fmtMult(data.m) .. " picked up (" .. (data.e - os.time()) .. " s left)")
			end
		end
	end)

	-- expiry: announce + clear the attributes when the luck runs out
	task.spawn(function()
		while true do
			task.wait(1)
			if luckWasOn then
				local m = GameService.Admin.GetServerLuck()
				if m <= 1 then
					luckWasOn = false
					GameService.Admin.SetServerLuck(1, 0, false)
					AnnounceRemote:FireAllClients("SERVER LUCK HAS ENDED!", LUCK_GREEN, "event")
				end
			end
		end
	end)
end

function AdminService.IsAdmin(player: Player): boolean
	return isAdmin(player)
end

return AdminService
