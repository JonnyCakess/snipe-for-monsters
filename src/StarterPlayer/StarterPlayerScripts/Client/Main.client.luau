-- Snipe for Monsters :: client entry point.
-- Requires Store, UI, Effects, WildRenderer, ModeController, Cinematic and calls Init in SPEC order.
-- Each module is loaded/initialised inside pcall so one failure doesn't stop the others.
local Client = script.Parent

local function load(name: string)
	local ok, mod = pcall(function()
		local inst = Client:WaitForChild(name, 20)
		if not inst then
			error("module " .. name .. " not found")
		end
		return require(inst)
	end)
	if not ok then
		warn("[SFM] failed to load " .. name .. ": " .. tostring(mod))
		return nil
	end
	return mod
end

local function init(name: string, mod)
	if type(mod) ~= "table" or type(mod.Init) ~= "function" then
		warn("[SFM] " .. name .. " has no Init; skipped")
		return false
	end
	local ok, err = pcall(mod.Init)
	if not ok then
		warn("[SFM] " .. name .. ".Init failed: " .. tostring(err))
		return false
	end
	return true
end

init("FxTier", load("FxTier")) -- v13 WP1: FULL / LITE / OFF effects tier (read by Audio, Ambience ...)
local Store = load("Store") -- connects the State listener as early as possible
local UI = load("UI")
local Effects = load("Effects")
local WildRenderer = load("WildRenderer")
local ModeController = load("ModeController")
local Cinematic = load("Cinematic")

local uiOk = init("UI", UI)
init("Effects", Effects)
init("WildRenderer", WildRenderer)
if not uiOk then
	warn("[SFM] UI failed; ModeController will run without UI feedback")
end
init("ModeController", ModeController)
init("Cinematic", Cinematic) -- binds UI "RollStage" (in-world catch sequence)
init("PromptUI", load("PromptUI")) -- v9e: small fixed-size custom prompt pills
init("PadSigns", load("PadSigns")) -- gamepad: X buys at the dummy / pen signs (they are click / tap only)
init("PenEggs", load("PenEggs")) -- v14: bought eggs standing in the pens
init("HunterMark", load("HunterMark")) -- v9e: red "!" over the Monster Hunter while a quest reward is waiting
init("HoldPet", load("HoldPet")) -- v20: monsters held in the hands (everybody sees them)
init("Tutorial", load("Tutorial")) -- v21: the moving tutorial (trail, hands, check marks) over the server's steps
init("Winter", load("Winter")) -- v25: snow and fireworks
init("BossShow", load("BossShow")) -- v23: the weekly boss over the lane
init("TagDisplay", load("TagDisplay")) -- v11: player tags above heads + before names in chat
init("PenLod", load("PenLod")) -- v16: far pen monsters are cheap
init("DetailLod", load("DetailLod")) -- v18: small world detail by distance (tag SFMDetail)
init("Ambience", load("Ambience")) -- v13 WP1: living world (decor motion, particles, critters, tunnel eyes)
do -- v18: pen upgrade + new zone effects follow the server snapshot
	local Vfx = load("Vfx")
	if Vfx and Store then
		pcall(Vfx.Watch, Store)
	end
end
init("Grade", load("Grade")) -- v13 WP3: colour grade (lobby / per-biome / beats), target rim, figure-ground pass

if not Store then
	warn("[SFM] Store failed to load; HUD will not update")
end

----------------------------------------------------------------------------
-- Server announcements -> Roblox chat system lines (TextChatService only), e.g.
-- "A <Cosmic Thunder Dragon> is spawning in <Myth>!" / "name caught <RUBY COSMIC MAMMOTH> (1 in 231,347)"
----------------------------------------------------------------------------
do
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local TextChatService = game:GetService("TextChatService")

	local okCfg, Config = pcall(function()
		return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
	end)
	if not okCfg then
		Config = nil
	end

	local function esc(s: string): string
		return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub("\"", "&quot;"):gsub("'", "&apos;"))
	end

	local function hex(c: Color3): string
		return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
	end

	local function paint(s: string, c: Color3?): string
		if not c then
			return esc(s)
		end
		return '<font color="' .. hex(c) .. '">' .. esc(s) .. "</font>"
	end

	local function biomeColor(name: string): Color3?
		if type(Config) ~= "table" or type(Config.Biomes) ~= "table" then
			return nil
		end
		local lower = string.lower(name)
		for _, b in ipairs(Config.Biomes) do
			if type(b.name) == "string" and string.lower(b.name) == lower then
				local ok, c = pcall(Color3.fromHex, tostring(b.ground or "ffffff"))
				if ok then
					return c
				end
			end
		end
		return nil
	end

	local SYSTEM_WHITE = Color3.fromRGB(235, 235, 235)

	local function format(text: string, color: Color3?, kind: string?): string
		if kind == "admin" then
			-- admin announcement (already filtered by the server): always escaped, never treated as rich text
			return paint("[ANNOUNCEMENT] ", Color3.fromRGB(255, 214, 77)) .. paint(text, Color3.fromRGB(255, 244, 200))
		end
		if string.find(text, "<font", 1, true) then
			return text -- server already sent rich text
		end
		local col = color or Color3.fromRGB(255, 210, 60)
		-- "A(n) <name> is spawning in <biome>!"
		local art, name, mid, biome, tail = string.match(text, "^(An? )(.-)( [Ii][Ss] [Ss][Pp][Aa][Ww][Nn][Ii][Nn][Gg] [Ii][Nn] )(.-)(!*)$")
		if art then
			return paint(art, SYSTEM_WHITE) .. paint(name, col) .. paint(mid, SYSTEM_WHITE)
				.. paint(biome, biomeColor(biome) or col) .. paint(tail, SYSTEM_WHITE)
		end
		-- "<player> caught (a) <pet>! (1 in N)"
		local who, verb, pet, rest = string.match(text, "^(.-)( [Cc][Aa][Uu][Gg][Hh][Tt] )(.-)(!? ?%(1 [Ii][Nn] .-%).*)$")
		if who then
			local a, petName = string.match(pet, "^([Aa][Nn]? )(.+)$")
			if not a then
				a, petName = "", pet
			end
			return paint(who .. verb .. a, SYSTEM_WHITE) .. paint(petName, col) .. paint(rest, SYSTEM_WHITE)
		end
		return paint(text, col)
	end

	local systemChannel = nil
	local function getChannel()
		if systemChannel and systemChannel.Parent then
			return systemChannel
		end
		local ok, ch = pcall(function()
			if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
				return nil
			end
			local channels = TextChatService:WaitForChild("TextChannels", 15)
			return channels and channels:WaitForChild("RBXSystem", 15)
		end)
		if ok and ch and ch:IsA("TextChannel") then
			systemChannel = ch
			return ch
		end
		return nil
	end

	task.spawn(function()
		local okNet, Net = pcall(function()
			return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
		end)
		if not okNet then
			warn("[SFM] chat announcements disabled:", Net)
			return
		end
		local okEv, ev = pcall(function()
			return Net.Get("Announce")
		end)
		if not okEv or not ev then
			return
		end
		ev.OnClientEvent:Connect(function(text, color, kind)
			task.spawn(function()
				pcall(function()
					local ch = getChannel()
					if not ch then
						return
					end
					local msg = format(tostring(text), if typeof(color) == "Color3" then color else nil, if type(kind) == "string" then kind else nil)
					ch:DisplaySystemMessage(msg)
				end)
			end)
		end)
	end)
end
