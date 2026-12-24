-- Snipe for Monsters :: player TAGS (v11). See README.md "Tags" and Config.Tags / Config.TagAssignments.
-- The SERVER decides every tag; clients only draw what the player attributes say:
--   SFM_Tags     = "OWNER,ADMIN,OG"  every tag the player owns, highest priority first
--   SFM_TagShown = "OWNER"           the tag drawn in chat / above the head / on the leaderboards ("" = none)
-- Where tags come from:
--   * automatic: OWNER (place owner; group owner = rank 255 in the owning group), ADMIN (AdminService's admin rule,
--     pushed in with TagService.SetAdmin - the rule itself lives only in AdminService), VIP (owns a pass from
--     Config.VipTagPasses or a pass with key "VIP"), OG (first join before Config.OGCutoff; 0 = off).
--   * Config.TagAssignments[userId] (permanent, edited in Config).
--   * manual: given/removed in the admin menu TAGS tab. Stored in DataStore "SFM_Tags" key "u_<userId>" as
--     { t = { "DEV", ... }, s = "DEV" | "NONE" | nil } - SEPARATE from the player's save, so a data reset never
--     touches tags. They never expire: they stay until an admin removes them. s = the shown tag the player (or an
--     admin) picked; "NONE" = show nothing; nil / not owned any more = the highest-priority tag.
-- Rules: only the OWNER may give/remove tags with ownerOnly = true (OWNER, ADMIN, DEV); every admin may give/remove
-- the rest; nobody can remove an automatic or Config tag from the menu. A manual ADMIN/OWNER tag is cosmetic only.
-- Roblox Studio never writes the live DataStore: changes made there only last for that test session (memory).
-- Cross-server: after a change the new record is published on the admin topic ({ k = "tags", u, t, s }) so a server
-- where that player is online updates the attributes at once.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Net = require(Shared:WaitForChild("Net"))
local GameService = require(script.Parent:WaitForChild("GameService"))

local TagService = {}

local STORE_NAME = "SFM_Tags"
local KEY_PREFIX = "u_"
local IS_STUDIO = RunService:IsStudio()
local MAX_STORED = 32     -- tag ids kept per player record
local WRITE_TRIES = 3
local LOAD_TRIES = 3
local LOAD_RETRY = 30     -- seconds between retries while a player's record could not be read
local SHOW_GAP = 1.5      -- seconds between two shown-tag changes from one player

local initialized = false
local store: DataStore? = nil
local hooks: { [string]: any } = {}
local records: { [number]: { t: { string }, s: string? } } = {} -- stored manual record (online players; Studio: everyone touched)
local loaded: { [number]: boolean } = {}   -- records[uid] really came from the store (or Studio memory)
local ver: { [number]: number } = {}       -- bumped by every write / remote update (a slower load never overwrites it)
local locks: { [number]: boolean } = {}    -- one write per user at a time
local auto: { [Player]: { [string]: boolean } } = {}
local lastShow: { [Player]: number } = {}
local groupOwnerUid: number? = nil

----------------------------------------------------------------------------
-- helpers
----------------------------------------------------------------------------
local function isInt(v: any, lo: number, hi: number): boolean
	return type(v) == "number" and v == v and v % 1 == 0 and v >= lo and v <= hi
end

local function validId(v: any): boolean
	return type(v) == "string" and #v >= 1 and #v <= 24 and string.match(v, "^[%u%d_]+$") ~= nil
end

local function tagDef(id: any): any
	return if type(id) == "string" and Config.TagById then Config.TagById[id] else nil
end

local function priority(id: string): number
	local d = tagDef(id)
	return if d then tonumber(d.priority) or 0 else -math.huge
end

local function restricted(id: string): boolean
	local d = tagDef(id)
	return d ~= nil and d.ownerOnly == true
end

-- any stored value -> a clean record { t = {unique ids}, s = id | "NONE" | nil }. Unknown ids are KEPT (a tag removed
-- from Config and added back later still works); they are simply not shown.
local function sanitize(raw: any): { t: { string }, s: string? }
	local out = { t = {}, s = nil }
	if type(raw) ~= "table" then
		return out
	end
	local seen = {}
	if type(raw.t) == "table" then
		for i = 1, math.min(#raw.t, 64) do
			local id = raw.t[i]
			if validId(id) and not seen[id] and #out.t < MAX_STORED then
				seen[id] = true
				table.insert(out.t, id)
			end
		end
	end
	if validId(raw.s) then
		out.s = raw.s
	end
	return out
end

local function copyRec(r: any): { t: { string }, s: string? }
	return sanitize(r)
end

local function configTags(uid: number): { string }
	local list = Config.TagAssignments
	if type(list) ~= "table" then return {} end
	local v = list[uid]
	if v == nil then v = list[tostring(uid)] end
	if type(v) == "string" then v = { v } end
	local out = {}
	if type(v) == "table" then
		for _, id in ipairs(v) do
			if type(id) == "string" then
				local up = string.upper(id)
				if tagDef(up) then table.insert(out, up) end
			end
		end
	end
	return out
end

local function ownerUid(): number?
	if game.CreatorType == Enum.CreatorType.User then
		return if game.CreatorId > 0 then game.CreatorId else nil
	end
	return groupOwnerUid
end

-- everything a user owns: list (highest priority first) + sources { [id] = { auto, config, manual } }
local function ownedOf(uid: number, player: Player?, rec: any): ({ string }, { [string]: { [string]: boolean } })
	local src: { [string]: { [string]: boolean } } = {}
	local function add(id: string, kind: string)
		if not tagDef(id) then return end
		src[id] = src[id] or {}
		src[id][kind] = true
	end
	local a = player and auto[player]
	if a then
		for id, on in pairs(a) do
			if on then add(id, "auto") end
		end
	elseif not player and uid == ownerUid() then
		add("OWNER", "auto") -- offline view: only OWNER is known without the player in the server
	end
	for _, id in ipairs(configTags(uid)) do add(id, "config") end
	if rec then
		for _, id in ipairs(rec.t) do add(id, "manual") end
	end
	local list = {}
	for id in pairs(src) do table.insert(list, id) end
	table.sort(list, function(x, y)
		local px, py = priority(x), priority(y)
		if px ~= py then return px > py end
		return x < y
	end)
	return list, src
end

local function shownOf(list: { string }, rec: any): string
	local s = rec and rec.s
	if s == "NONE" then return "" end
	if s and table.find(list, s) then return s end
	return list[1] or ""
end

-- online player -> attributes (server only; clients never write them)
local function apply(player: Player)
	if player.Parent ~= Players then return end
	local uid = player.UserId
	local list = ownedOf(uid, player, records[uid])
	local shown = shownOf(list, records[uid])
	local joined = table.concat(list, ",")
	local oldShown = player:GetAttribute("SFM_TagShown")
	if player:GetAttribute("SFM_Tags") ~= joined then
		player:SetAttribute("SFM_Tags", joined)
	end
	if oldShown ~= shown then
		player:SetAttribute("SFM_TagShown", shown)
		pcall(GameService.RefreshLeaderboardsSoon)
	end
end

local function setAuto(player: Player, id: string, on: boolean)
	if player.Parent ~= Players then return end
	local a = auto[player]
	if not a then
		a = {}
		auto[player] = a
	end
	if (a[id] == true) ~= on then
		a[id] = if on then true else nil
		apply(player)
	end
end

----------------------------------------------------------------------------
-- store
----------------------------------------------------------------------------
-- reads a record (yields). (ok, rec) - ok = false when the store could not be read.
local function readRecord(uid: number): (boolean, any)
	local ds = store
	if not ds then
		if IS_STUDIO then return true, copyRec(records[uid]) end
		return false, "DataStore unavailable"
	end
	local lastErr = nil
	for attempt = 1, LOAD_TRIES do
		local ok, res = pcall(function()
			return ds:GetAsync(KEY_PREFIX .. uid)
		end)
		if ok then
			return true, sanitize(res)
		end
		lastErr = res
		if IS_STUDIO then break end
		if attempt < LOAD_TRIES then task.wait(attempt) end
	end
	if IS_STUDIO then
		return true, copyRec(records[uid]) -- no API access in this Studio test: memory only
	end
	return false, lastErr
end

-- loads an online player's record into the cache (retries every LOAD_RETRY s until it works or they leave)
local function loadFor(player: Player)
	local uid = player.UserId
	if not store and not IS_STUDIO then return end -- no DataStore at all (warned once in Init)
	while player.Parent == Players and not loaded[uid] do
		local v0 = ver[uid] or 0
		local ok, rec = readRecord(uid)
		if player.Parent ~= Players then return end
		if ok then
			if (ver[uid] or 0) == v0 and not loaded[uid] then
				-- Studio keeps whatever was given this session (memory) on top of what the store had
				if IS_STUDIO and records[uid] then
					local merged = copyRec(records[uid])
					for _, id in ipairs(rec.t) do
						if not table.find(merged.t, id) then table.insert(merged.t, id) end
					end
					merged.s = merged.s or rec.s
					rec = merged
				end
				records[uid] = rec
			end
			loaded[uid] = true
			apply(player)
			return
		end
		warn("[SFM TAGS] could not read the tags of " .. player.Name .. " (" .. uid .. "): " .. tostring(rec) .. " - retrying")
		task.wait(LOAD_RETRY)
	end
end

-- atomic change of a user's stored record. transform(rec) edits and returns the record.
-- (ok, newRec | errText, studioOnly)
local function writeRecord(uid: number, transform: (any) -> any): (boolean, any, boolean)
	local t0 = os.clock()
	while locks[uid] do
		if os.clock() - t0 > 30 then return false, "busy - try again", false end
		task.wait(0.1)
	end
	locks[uid] = true
	local ok, res, studioOnly = false, nil, false
	if IS_STUDIO then
		-- Studio never writes the live DataStore (same rule as AdminService): memory for this test only
		local okT, out = pcall(transform, copyRec(records[uid]))
		if okT then
			ok, res, studioOnly = true, sanitize(out), true
		else
			res = out
		end
	elseif not store then
		res = "the tag DataStore is unavailable"
	else
		local ds = store :: DataStore
		for attempt = 1, WRITE_TRIES do
			local okCall, out = pcall(function()
				return ds:UpdateAsync(KEY_PREFIX .. uid, function(old)
					return sanitize(transform(sanitize(old))), { uid }
				end)
			end)
			if okCall then
				ok, res = true, sanitize(out)
				break
			end
			res = out
			if attempt < WRITE_TRIES then task.wait(attempt) end
		end
	end
	if ok then
		ver[uid] = (ver[uid] or 0) + 1
		local p = Players:GetPlayerByUserId(uid)
		if IS_STUDIO or p then
			records[uid] = res
			loaded[uid] = true
		end
		if p then apply(p) end
	else
		warn("[SFM TAGS] could not save the tags of " .. uid .. ": " .. tostring(res))
	end
	locks[uid] = nil
	return ok, res, studioOnly
end

----------------------------------------------------------------------------
-- automatic tags
----------------------------------------------------------------------------
local function computeOwner(player: Player): boolean
	local uid = player.UserId
	if uid <= 0 then return false end
	if game.CreatorType == Enum.CreatorType.User then
		return game.CreatorId > 0 and uid == game.CreatorId
	elseif game.CreatorType == Enum.CreatorType.Group and game.CreatorId > 0 then
		for attempt = 1, 3 do
			local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
			if ok and type(rank) == "number" then
				return rank >= 255 -- only the group owner has rank 255
			end
			if player.Parent ~= Players then return false end
			task.wait(2 * attempt)
		end
	end
	return false
end

local function checkOG(player: Player)
	local cutoff = tonumber(Config.OGCutoff) or 0
	if cutoff <= 0 then return end
	local d = GameService.GetData(player)
	local fj = d and tonumber(d.firstJoin)
	if fj and fj >= 1 and fj < cutoff then
		setAuto(player, "OG", true)
	end
end

local function checkFrost(player: Player) -- v25: bought in the winter event shop
	local d = GameService.GetData(player)
	if d and d.frostTag then setAuto(player, "FROST", true) end
end
GameService.On("FrostTag", checkFrost)
GameService.On("Loaded", checkFrost)

local function vipPass(key: any): boolean
	if key == "VIP" then return true end
	local list = Config.VipTagPasses
	return type(list) == "table" and table.find(list, key) ~= nil
end

local function onJoin(player: Player)
	if auto[player] == nil then auto[player] = {} end
	task.spawn(function()
		local ok, isOwner = pcall(computeOwner, player)
		if ok and isOwner then
			setAuto(player, "OWNER", true)
			if game.CreatorType == Enum.CreatorType.Group then groupOwnerUid = player.UserId end
		end
	end)
	task.spawn(loadFor, player)
	if GameService.Admin and GameService.Admin.IsLoaded(player) then
		checkFrost(player)
		checkOG(player) -- profile loaded before TagService started
	end
	apply(player)
end

local function onLeave(player: Player)
	local uid = player.UserId
	auto[player] = nil
	lastShow[player] = nil
	if not IS_STUDIO and not locks[uid] then
		-- the DataStore is the truth; drop the cache (Studio keeps it: memory is all it has)
		records[uid] = nil
		loaded[uid] = nil
	end
end

----------------------------------------------------------------------------
-- player remote: pick the shown tag
----------------------------------------------------------------------------
local function onTagRF(player: Player, cmd: any, id: any)
	if cmd ~= "show" then return { ok = false, msg = "Invalid request." } end
	if id ~= "" and id ~= "NONE" and not validId(id) then return { ok = false, msg = "Invalid tag." } end
	local now = os.clock()
	if now - (lastShow[player] or -math.huge) < SHOW_GAP then
		return { ok = false, msg = "Slow down a little!" }
	end
	lastShow[player] = now
	local uid = player.UserId
	if id ~= "" and id ~= "NONE" then
		local list = ownedOf(uid, player, records[uid])
		if not table.find(list, id) then return { ok = false, msg = "You don't have that tag." } end
	end
	local cur = records[uid] and records[uid].s or ""
	if cur == id then
		return { ok = true, msg = nil }
	end
	local ok, res = writeRecord(uid, function(r)
		r.s = if id == "" then nil else id
		return r
	end)
	if not ok then return { ok = false, msg = "Couldn't save - try again in a moment." } end
	local _ = res
	if id == "" then return { ok = true, msg = "Showing your best tag." } end
	if id == "NONE" then return { ok = true, msg = "Tag hidden." } end
	local d = tagDef(id)
	return { ok = true, msg = "Showing [" .. tostring(d and d.text or id) .. "]" }
end

----------------------------------------------------------------------------
-- admin commands (called by AdminService AFTER its admin check, rate limit and arg-table check)
----------------------------------------------------------------------------
local Commands = {}
TagService.Commands = Commands

local function isOwnerLevel(player: Player): boolean
	if IS_STUDIO then return true end -- Studio testers act as the owner (memory only, nothing is saved)
	local a = auto[player]
	return a ~= nil and a.OWNER == true
end

local function log(admin: Player, text: string)
	if type(hooks.log) == "function" then pcall(hooks.log, admin, text) end
end

local function publishRec(uid: number, rec: any)
	if type(hooks.publish) == "function" and not IS_STUDIO then
		task.spawn(function()
			pcall(hooks.publish, { k = "tags", u = uid, t = rec.t, s = rec.s, j = game.JobId })
		end)
	end
end

-- "12345" / 12345 / "Name" -> (userId, name?, display?) or (nil, error)
local function resolveUser(q: any): (number?, any, string?)
	if isInt(q, 1, 1e13) then
		local p = Players:GetPlayerByUserId(q)
		return q, p and p.Name, p and p.DisplayName
	end
	if type(q) ~= "string" or #q > 60 then return nil, "Type a username or UserId." end
	q = string.match(q, "^%s*@?(.-)%s*$") or ""
	if q == "" then return nil, "Type a username or UserId." end
	if string.match(q, "^%d+$") then
		local n = tonumber(q)
		if n and isInt(n, 1, 1e13) then
			local p = Players:GetPlayerByUserId(n)
			return n, p and p.Name, p and p.DisplayName
		end
		return nil, "Invalid UserId."
	end
	local lq = string.lower(q)
	for _, p in ipairs(Players:GetPlayers()) do
		if string.lower(p.Name) == lq or string.lower(p.DisplayName) == lq then
			return p.UserId, p.Name, p.DisplayName
		end
	end
	if #q < 3 or #q > 20 or not string.match(q, "^[%w_]+$") then
		return nil, "\"" .. string.sub(q, 1, 24) .. "\" isn't a valid username."
	end
	local ok, uid = pcall(function()
		return Players:GetUserIdFromNameAsync(q)
	end)
	if not ok or not isInt(uid, 1, 1e13) then
		return nil, "No Roblox user named \"" .. q .. "\"."
	end
	return uid, q, nil
end

local function nameOf(uid: number): string?
	local p = Players:GetPlayerByUserId(uid)
	if p then return p.Name end
	local ok, n = pcall(function()
		return Players:GetNameFromUserIdAsync(uid)
	end)
	return if ok and type(n) == "string" then n else nil
end

-- the record to show / check for a user: online = cache (loaded), offline = a fresh read
local function recordFor(uid: number): (boolean, any)
	local p = Players:GetPlayerByUserId(uid)
	if p and loaded[uid] then return true, copyRec(records[uid]) end
	if IS_STUDIO and records[uid] then return true, copyRec(records[uid]) end
	return readRecord(uid)
end

local function view(admin: Player, uid: number, name: string?, display: string?, rec: any, readOk: boolean)
	local p = Players:GetPlayerByUserId(uid)
	local list, src = ownedOf(uid, p, rec)
	local auto_, config_, manual_ = {}, {}, {}
	for _, id in ipairs(list) do
		if src[id].auto then table.insert(auto_, id) end
		if src[id].config then table.insert(config_, id) end
		if src[id].manual then table.insert(manual_, id) end
	end
	return {
		userId = uid,
		name = name or (p and p.Name) or nil,
		display = display or (p and p.DisplayName) or nil,
		online = p ~= nil,
		tags = list,
		auto = auto_,
		config = config_,
		manual = manual_,
		choice = if rec and rec.s then rec.s else "",
		shown = shownOf(list, rec),
		owner = isOwnerLevel(admin),
		stored = readOk,
		studio = IS_STUDIO,
	}
end

function Commands.TagLookup(admin: Player, args)
	local uid, name, display = resolveUser(if args.userId ~= nil then args.userId else args.query)
	if not uid then return false, tostring(name) end
	name = name or nameOf(uid)
	local ok, rec = recordFor(uid)
	if not ok then
		return true, "Couldn't read the saved tags right now (showing what is known).", view(admin, uid, name, display, nil, false)
	end
	return true, nil, view(admin, uid, name, display, rec, true)
end

function Commands.TagSet(admin: Player, args)
	local uid, id, on = args.userId, args.tag, args.on
	if not isInt(uid, 1, 1e13) then return false, "Pick a player." end
	if not validId(id) or not tagDef(id) then return false, "Unknown tag." end
	if type(on) ~= "boolean" then return false, "Invalid state." end
	local d = tagDef(id)
	if restricted(id) and not isOwnerLevel(admin) then
		return false, "Only the game owner can give or remove [" .. tostring(d.text) .. "]."
	end
	local p = Players:GetPlayerByUserId(uid)
	-- pre-check with what we know (the write itself re-checks atomically)
	local okR, cur = recordFor(uid)
	if okR then
		local _, src = ownedOf(uid, p, cur)
		local s = src[id]
		if on and s and s.manual then return false, "They already have [" .. tostring(d.text) .. "]." end
		if not on and not (s and s.manual) then
			if s and (s.auto or s.config) then
				return false, "[" .. tostring(d.text) .. "] is " .. (if s.config then "set in Config.TagAssignments" else "automatic") .. " - it can't be removed here."
			end
			return false, "They don't have [" .. tostring(d.text) .. "]."
		end
	end
	local ok, res, studioOnly = writeRecord(uid, function(r)
		local i = table.find(r.t, id)
		if on then
			if not i then table.insert(r.t, id) end
		else
			if i then table.remove(r.t, i) end
			if r.s == id then r.s = nil end -- shown tag removed: back to the highest one
		end
		return r
	end)
	if not ok then return false, "Couldn't save the tag (" .. string.sub(tostring(res), 1, 60) .. "). Nothing changed - try again." end
	publishRec(uid, res)
	local who = (if p then p.Name else (nameOf(uid) or "?")) .. " (" .. uid .. ")"
	log(admin, "TAG " .. (if on then "+" else "-") .. id .. " " .. who .. (if studioOnly then " [Studio, not saved]" else ""))
	local name = if p then p.DisplayName else tostring(nameOf(uid) or uid)
	local msg = if on then "Gave [" .. tostring(d.text) .. "] to " .. name .. "." else "Removed [" .. tostring(d.text) .. "] from " .. name .. "."
	if studioOnly then msg ..= " (Studio test: not saved)" end
	return true, msg, view(admin, uid, nil, nil, res, true)
end

function Commands.TagShow(admin: Player, args)
	local uid, id = args.userId, args.tag
	if not isInt(uid, 1, 1e13) then return false, "Pick a player." end
	if id ~= "" and id ~= "NONE" and not (validId(id) and tagDef(id)) then return false, "Unknown tag." end
	local okR, cur = recordFor(uid)
	if not okR then return false, "Couldn't read their tags right now - try again." end
	local p = Players:GetPlayerByUserId(uid)
	local list = ownedOf(uid, p, cur)
	if id ~= "" and id ~= "NONE" and not table.find(list, id) then return false, "They don't have that tag." end
	if uid ~= admin.UserId and not isOwnerLevel(admin) then
		local now = shownOf(list, cur)
		if now ~= "" and restricted(now) then
			return false, "Only the game owner can change the tag shown for a [" .. tostring(tagDef(now).text) .. "]."
		end
	end
	local ok, res, studioOnly = writeRecord(uid, function(r)
		r.s = if id == "" then nil else id
		return r
	end)
	if not ok then return false, "Couldn't save (" .. string.sub(tostring(res), 1, 60) .. "). Try again." end
	publishRec(uid, res)
	log(admin, "TAG SHOWN " .. (if id == "" then "AUTO" else id) .. " for " .. tostring(nameOf(uid) or "?") .. " (" .. uid .. ")")
	return true, "Shown tag set" .. (if studioOnly then " (Studio test: not saved)." else "."), view(admin, uid, nil, nil, res, true)
end

----------------------------------------------------------------------------
-- public
----------------------------------------------------------------------------
-- AdminService: o = { log = fn(admin, text), publish = fn(data) }
function TagService.Init(o: { [string]: any }?)
	if initialized then return end
	initialized = true
	if type(o) == "table" then hooks = o end

	local okStore, st = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if okStore and st then
		store = st
	elseif not IS_STUDIO then
		warn("[SFM TAGS] DataStore unavailable: manual tags can't be loaded or changed (" .. tostring(st) .. ")")
	end

	GameService.Hooks.Loaded = function(player: Player)
		checkOG(player)
	end
	GameService.Hooks.PassOwned = function(player: Player, key: string)
		if vipPass(key) then setAuto(player, "VIP", true) end
	end

	Net.Get("TagRF").OnServerInvoke = onTagRF

	if game.CreatorType == Enum.CreatorType.Group and game.CreatorId > 0 then
		task.spawn(function()
			local ok, info = pcall(function()
				return game:GetService("GroupService"):GetGroupInfoAsync(game.CreatorId)
			end)
			if ok and type(info) == "table" and type(info.Owner) == "table" and isInt(info.Owner.Id, 1, 1e13) then
				groupOwnerUid = groupOwnerUid or info.Owner.Id
			end
		end)
	end

	Players.PlayerAdded:Connect(onJoin)
	Players.PlayerRemoving:Connect(onLeave)
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(onJoin, p)
	end
end

-- AdminService: the admin rule decided this player is (not) an admin -> automatic ADMIN tag
function TagService.SetAdmin(player: Player, isAdmin: boolean)
	if auto[player] == nil then
		if player.Parent ~= Players then return end
		auto[player] = {}
	end
	setAuto(player, "ADMIN", isAdmin == true)
end

-- AdminService: cross-server update ({ k = "tags", u, t, s, j }) from another server
function TagService.OnMessage(data: any)
	if type(data) ~= "table" or not isInt(data.u, 1, 1e13) then return end
	local uid = data.u
	local p = Players:GetPlayerByUserId(uid)
	if not p then return end -- not here: nothing cached, the store has it
	records[uid] = sanitize({ t = data.t, s = data.s })
	loaded[uid] = true
	ver[uid] = (ver[uid] or 0) + 1
	apply(p)
end

function TagService.IsOwnerLevel(player: Player): boolean
	return isOwnerLevel(player)
end

return TagService
