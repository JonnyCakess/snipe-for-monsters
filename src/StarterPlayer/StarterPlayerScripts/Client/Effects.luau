-- Snipe for Monsters :: client visual + audio effects (tracers, confetti bursts, sounds).
-- API: Init(), Tracer(fromPos, toPos, color?), Bullet(fromPos, toPos, color?, duration?) (yields until it
-- lands), Flash(pos, diameter?, color?) (big white impact flash), Burst(pos, color?, scale?),
-- Sound(name, pitchMul?, volMul?), Loop(name, level, pitchMul?, fadeRate?), Ambient(biome?), SetMuted(on), IsMuted(),
-- DownArrow(size, withShaft?) -> BillboardGui (yellow tutorial arrow)
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Effects = {}

----------------------------------------------------------------------------
-- SOUND BANK
-- Only Roblox BUILT-IN client sounds are used (content/sounds, verified against the Roblox client file
-- manifest, Dec 2026). The legacy files this module used before (button.wav, clickfast.wav,
-- electronicpingshort.wav, swordlunge.wav, collide.wav) are NOT shipped any more, so they were replaced.
-- Every named sound reuses one of these few files with its own pitch / volume / jitter, optional pitch
-- sequence (a little "jingle" built from the UI tick) and optional extra layers.
--
-- Override any entry with your own Creator Store sound: Config.SoundIds[name] = "rbxassetid://123"
-- (or { id = "rbxassetid://123", pitch = 1, volume = 0.5 }). An override plays once, no jingle/layers.
--
-- Sound names (also listed in README.md "Sounds"):
--   UI      click hover open close tab err buy robux equip sell claim upgrade toast announce unlock quest
--           lucky_on lucky_off tutorial bubble bubble_claim
--   Snipe   shoot hit miss too_far too_slow scope_in scope_out travel(loop) strip_on strip_off teleport
--           drop_whoosh drop_catch
--   Train   train pop
--   Catch   vortex(loop) vortex_hit luck_tick dice_roll dice_land dice_gold dice_rainbow egg_crack egg_hatch
--           reveal reveal_rare reveal_epic card_close caught cash cash_tick
--   Egg     egg_land egg_step egg_wiggle egg_strain egg_hop egg_plop egg_bounce egg_poof egg_pedestal egg_burst
--           (EggShow: the monster "plops" the egg out; comedic layers of the same built-in files)
--   Ambient amb_wind(loop) amb_water(loop)
--   Legacy aliases (older call sites): win die land
--
-- Entry fields: id, pitch, volume, jitter (+-fraction, default 0.04), seq (pitch multipliers played one
-- after another), step (seconds between seq notes), also ({ name } layers played together), gap (min
-- seconds between two plays of this name, default 0.05), loop (true = continuous, use Effects.Loop).
----------------------------------------------------------------------------
local FILE = {
	tick   = "rbxasset://sounds/volume_slider.ogg",       -- short UI blip
	hop    = "rbxasset://sounds/action_jump.mp3",         -- airy whoosh / hop
	thud   = "rbxasset://sounds/action_jump_land.mp3",    -- soft thud
	rustle = "rbxasset://sounds/action_get_up.mp3",       -- cloth rustle
	wind   = "rbxasset://sounds/action_falling.ogg",      -- wind loop
	water  = "rbxasset://sounds/action_swim.mp3",         -- water loop
	splash = "rbxasset://sounds/impact_water.mp3",        -- splash
	boom   = "rbxasset://sounds/impact_explosion_03.mp3", -- explosion
}

local MAJOR = { 1, 1.26, 1.5, 2 }

local SOUNDS: { [string]: any } = {
	-- UI ------------------------------------------------------------------
	click        = { id = FILE.tick, pitch = 1.0, volume = 0.5 },
	hover        = { id = FILE.tick, pitch = 1.7, volume = 0.1, gap = 0.08 },
	open         = { id = FILE.hop, pitch = 1.55, volume = 0.3, also = { "click" } },
	close        = { id = FILE.hop, pitch = 1.2, volume = 0.22 },
	tab          = { id = FILE.tick, pitch = 1.3, volume = 0.42 },
	err          = { id = FILE.tick, pitch = 0.5, volume = 0.6, seq = { 1, 0.75 }, step = 0.09, also = { "thud_low" } },
	buy          = { id = FILE.tick, pitch = 1.1, volume = 0.5, seq = { 1, 1.26, 1.5, 2 }, step = 0.06, also = { "thud_hi" } },
	robux        = { id = FILE.tick, pitch = 1.2, volume = 0.45, seq = { 1, 1.5 }, step = 0.07 },
	equip        = { id = FILE.thud, pitch = 2.2, volume = 0.55, also = { "tick_lo" } },
	sell         = { id = FILE.tick, pitch = 1.3, volume = 0.45, seq = { 1, 1.19, 1.5, 1.78, 2 }, step = 0.045 },
	claim        = { id = FILE.tick, pitch = 1.0, volume = 0.55, seq = { 1, 1.26, 1.5, 2, 2.52 }, step = 0.065, also = { "bubble" } },
	upgrade      = { id = FILE.tick, pitch = 0.9, volume = 0.55, seq = { 1, 1.33, 1.78, 2.37 }, step = 0.075, also = { "thud_hi" } },
	toast        = { id = FILE.tick, pitch = 1.8, volume = 0.25, gap = 0.12 },
	announce     = { id = FILE.tick, pitch = 0.9, volume = 0.45, seq = { 1.5, 1, 1.5, 2 }, step = 0.09, gap = 0.5 },
	unlock       = { id = FILE.tick, pitch = 0.85, volume = 0.6, seq = { 1, 1.26, 1.5, 2, 2.52, 3 }, step = 0.09, also = { "boom_soft" }, gap = 0.5 },
	quest        = { id = FILE.tick, pitch = 1.05, volume = 0.55, seq = { 1, 1.5, 2 }, step = 0.08 },
	lucky_on     = { id = FILE.tick, pitch = 1.2, volume = 0.5, seq = { 1, 1.26, 1.5, 1.89 }, step = 0.05 },
	lucky_off    = { id = FILE.tick, pitch = 1.0, volume = 0.4, seq = { 1.5, 1 }, step = 0.07 },
	tutorial     = { id = FILE.tick, pitch = 1.15, volume = 0.5, seq = MAJOR, step = 0.06, gap = 0.3 },
	bubble       = { id = FILE.hop, pitch = 2.3, volume = 0.3 },
	bubble_claim = { id = FILE.tick, pitch = 1.1, volume = 0.55, seq = { 1, 1.5, 2, 3 }, step = 0.05, also = { "bubble" } },

	-- snipe / train ---------------------------------------------------------
	shoot        = { id = FILE.boom, pitch = 2.6, volume = 0.3, jitter = 0.05, also = { "thud_hi" } },
	hit          = { id = FILE.thud, pitch = 1.5, volume = 0.7, also = { "tick_ding" } },
	miss         = { id = FILE.hop, pitch = 1.9, volume = 0.22, jitter = 0.08 },
	too_far      = { id = FILE.tick, pitch = 0.45, volume = 0.6, seq = { 1, 0.7 }, step = 0.11, gap = 0.3 },
	too_slow     = { id = FILE.tick, pitch = 0.8, volume = 0.45, seq = { 1, 0.8, 0.6 }, step = 0.08, also = { "miss" }, gap = 0.3 },
	scope_in     = { id = FILE.rustle, pitch = 1.45, volume = 0.45, also = { "tick_lo" } },
	scope_out    = { id = FILE.rustle, pitch = 1.1, volume = 0.35 },
	travel       = { id = FILE.wind, pitch = 0.8, volume = 0.35, loop = true },
	strip_on     = { id = FILE.tick, pitch = 0.9, volume = 0.4, seq = { 1, 1.5 }, step = 0.06, gap = 0.4 },
	strip_off    = { id = FILE.tick, pitch = 0.9, volume = 0.32, seq = { 1.5, 1 }, step = 0.06, gap = 0.4 },
	teleport     = { id = FILE.hop, pitch = 0.6, volume = 0.5, also = { "poof" }, gap = 0.3 },
	drop_whoosh  = { id = FILE.hop, pitch = 0.75, volume = 0.5 },
	drop_catch   = { id = FILE.thud, pitch = 2.0, volume = 0.6, also = { "tick_lo" } },
	train        = { id = FILE.thud, pitch = 1.7, volume = 0.38, jitter = 0.07, also = { "boom_tiny" }, gap = 0.06 },
	pop          = { id = FILE.tick, pitch = 2.2, volume = 0.18, jitter = 0.08, gap = 0.06 },

	-- catch sequence --------------------------------------------------------
	vortex       = { id = FILE.wind, pitch = 1.3, volume = 0.5, loop = true },
	vortex_hit   = { id = FILE.boom, pitch = 1.2, volume = 0.35 },
	luck_tick    = { id = FILE.tick, pitch = 1.4, volume = 0.28, jitter = 0, gap = 0.035 },
	dice_roll    = { id = FILE.thud, pitch = 2.6, volume = 0.3, jitter = 0.15, gap = 0.06 },
	dice_land    = { id = FILE.thud, pitch = 1.2, volume = 0.7, also = { "tick_lo" }, gap = 0.04 },
	dice_gold    = { id = FILE.tick, pitch = 1.4, volume = 0.5, seq = MAJOR, step = 0.05, gap = 0.1 },
	dice_rainbow = { id = FILE.tick, pitch = 1.3, volume = 0.55, seq = { 1, 1.26, 1.5, 2, 2.52, 3 }, step = 0.045, also = { "boom_soft" }, gap = 0.1 },
	egg_crack    = { id = FILE.thud, pitch = 2.4, volume = 0.6, also = { "rustle_hi" }, gap = 0.08 },
	egg_hatch    = { id = FILE.boom, pitch = 1.5, volume = 0.35, also = { "bubble", "tick_ding" } },
	reveal       = { id = FILE.tick, pitch = 1.2, volume = 0.45, seq = { 1, 1.5 }, step = 0.07, also = { "bubble" } },
	reveal_rare  = { id = FILE.tick, pitch = 1.0, volume = 0.55, seq = MAJOR, step = 0.07, also = { "boom_soft" } },
	reveal_epic  = { id = FILE.tick, pitch = 0.85, volume = 0.6, seq = { 1, 1.26, 1.5, 2, 2.52, 3, 4 }, step = 0.06, also = { "boom_big" } },
	card_close   = { id = FILE.hop, pitch = 1.3, volume = 0.3 },
	-- egg plop + hatch scene (EggShow) --------------------------------------
	egg_land     = { id = FILE.thud, pitch = 0.9, volume = 0.6, also = { "thud_low" }, gap = 0.1 },
	egg_step     = { id = FILE.thud, pitch = 2.2, volume = 0.22, jitter = 0.08, gap = 0.05 },
	egg_wiggle   = { id = FILE.tick, pitch = 1.5, volume = 0.22, seq = { 1, 1.26, 1, 1.26 }, step = 0.08, gap = 0.3 },
	egg_strain   = { id = FILE.rustle, pitch = 0.75, volume = 0.35, seq = { 1, 1.12, 1.26 }, step = 0.07, gap = 0.3 },
	egg_hop      = { id = FILE.hop, pitch = 1.5, volume = 0.28, gap = 0.1 },
	egg_plop     = { id = FILE.thud, pitch = 0.55, volume = 0.8, jitter = 0.03, also = { "plop_low", "bubble" }, gap = 0.3 },
	egg_bounce   = { id = FILE.thud, pitch = 1.3, volume = 0.5, gap = 0.06 },
	egg_poof     = { id = FILE.hop, pitch = 0.9, volume = 0.32, also = { "poof", "bubble" }, gap = 0.3 },
	egg_pedestal = { id = FILE.thud, pitch = 0.75, volume = 0.45, also = { "tick_lo" }, gap = 0.3 },
	egg_burst    = { id = FILE.boom, pitch = 1.1, volume = 0.4, also = { "thud_low" }, gap = 0.3 },
	caught       = { id = FILE.tick, pitch = 1.0, volume = 0.5, seq = { 1, 1.5, 2 }, step = 0.07, also = { "thud_low" }, gap = 0.3 },
	cash         = { id = FILE.tick, pitch = 1.6, volume = 0.45, seq = { 1, 1.5 }, step = 0.04 },
	cash_tick    = { id = FILE.tick, pitch = 2.0, volume = 0.12, jitter = 0.05, gap = 0.07 },

	-- ambience (loops, Effects.Ambient) -------------------------------------
	amb_wind     = { id = FILE.wind, pitch = 0.7, volume = 0.1, loop = true },
	amb_water    = { id = FILE.water, pitch = 0.75, volume = 0.12, loop = true },

	-- legacy aliases ---------------------------------------------------------
	win          = { id = FILE.tick, pitch = 1.0, volume = 0.55, seq = MAJOR, step = 0.07 },
	die          = { id = FILE.thud, pitch = 1.4, volume = 0.5 },
	land         = { id = FILE.thud, pitch = 1.0, volume = 0.6 },

	-- internal layers (used through `also`) -----------------------------------
	thud_low     = { id = FILE.thud, pitch = 0.7, volume = 0.45, gap = 0 },
	thud_hi      = { id = FILE.thud, pitch = 1.9, volume = 0.35, gap = 0 },
	tick_lo      = { id = FILE.tick, pitch = 0.75, volume = 0.35, gap = 0 },
	tick_ding    = { id = FILE.tick, pitch = 2.0, volume = 0.45, gap = 0 },
	rustle_hi    = { id = FILE.rustle, pitch = 2.0, volume = 0.4, gap = 0 },
	poof         = { id = FILE.splash, pitch = 1.9, volume = 0.18, gap = 0 },
	plop_low     = { id = FILE.hop, pitch = 0.55, volume = 0.4, gap = 0 },
	boom_tiny    = { id = FILE.boom, pitch = 3.2, volume = 0.1, gap = 0 },
	boom_soft    = { id = FILE.boom, pitch = 1.8, volume = 0.22, gap = 0 },
	boom_big     = { id = FILE.boom, pitch = 1.0, volume = 0.45, gap = 0 },
}
Effects.SoundBank = SOUNDS

local POOL_SIZE = 3 -- voices per name (round robin, reused)
local SEQ_POOL_SIZE = 5
local MAX_VOICES = 16 -- simultaneous one-shot voices across all names
local DEFAULT_GAP = 0.05

local overrides: { [string]: any } = {}
pcall(function()
	local Config = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Config", 10))
	if type(Config) == "table" and type(Config.SoundIds) == "table" then
		overrides = Config.SoundIds
	end
end)

local pools: { [string]: { sounds: { Sound }, i: number } } = {}
local soundFolder: Folder? = nil
local soundGroup: SoundGroup? = nil
local lastPlay: { [string]: number } = {}
local muted = false
local fxFolder: Folder? = nil
local rng = Random.new()

local function ensureFolder(): Folder?
	if soundFolder and soundFolder.Parent then
		return soundFolder
	end
	pcall(function()
		local f = SoundService:FindFirstChild("SFMSounds")
		if not f then
			f = Instance.new("Folder")
			f.Name = "SFMSounds"
			f.Parent = SoundService
		end
		local g = SoundService:FindFirstChild("SFMSoundGroup")
		if not (g and g:IsA("SoundGroup")) then
			g = Instance.new("SoundGroup")
			g.Name = "SFMSoundGroup"
			g.Parent = SoundService
		end
		(g :: SoundGroup).Volume = if muted then 0 else 1
		soundFolder = f :: Folder
		soundGroup = g :: SoundGroup
		pools = {}
	end)
	return soundFolder
end

-- resolved definition: bank entry with Config.SoundIds override applied
local function resolve(name: string): any
	local def = SOUNDS[name]
	local ov = overrides[name]
	if ov ~= nil and ov ~= "" and ov ~= 0 then
		local id, pitch, vol
		if type(ov) == "table" then
			id, pitch, vol = ov.id, ov.pitch, ov.volume
		else
			id = ov
		end
		if type(id) == "number" then
			id = "rbxassetid://" .. tostring(id)
		end
		if type(id) == "string" and id ~= "" then
			return {
				id = id,
				pitch = tonumber(pitch) or 1,
				volume = tonumber(vol) or (def and def.volume) or 0.5,
				jitter = def and def.jitter,
				gap = def and def.gap,
				loop = def and def.loop,
				override = true,
			}
		end
	end
	return def
end

local function getPool(name: string, def: any)
	local pool = pools[name]
	if pool then
		return pool
	end
	local folder = ensureFolder()
	if not folder then
		return nil
	end
	local list = {}
	local n = if def.seq and not def.override then SEQ_POOL_SIZE else POOL_SIZE
	for k = 1, n do
		pcall(function()
			local snd = Instance.new("Sound")
			snd.Name = name .. k
			snd.SoundId = def.id
			snd.Volume = def.volume
			snd.PlaybackSpeed = def.pitch
			snd.SoundGroup = soundGroup
			snd.Parent = folder
			table.insert(list, snd)
		end)
	end
	pool = { sounds = list, i = 0 }
	pools[name] = pool
	return pool
end

local function voicesPlaying(): number
	local n = 0
	for _, p in pairs(pools) do
		for _, s in ipairs(p.sounds) do
			if s.IsPlaying and not s.Looped then
				n += 1
			end
		end
	end
	return n
end

local function playOnce(name: string, def: any, speed: number, volMul: number)
	local pool = getPool(name, def)
	if not pool or #pool.sounds == 0 then
		return
	end
	pool.i = pool.i % #pool.sounds + 1
	local s = pool.sounds[pool.i]
	s.PlaybackSpeed = math.clamp(speed, 0.05, 10)
	s.Volume = math.clamp(def.volume * volMul, 0, 3)
	s.TimePosition = 0
	s:Play()
end

local play: (string, number?, number?, boolean?) -> ()
play = function(name: string, pitchMul: number?, volMul: number?, isLayer: boolean?)
	if muted then
		return
	end
	local def = resolve(name)
	if not def or def.loop then
		return
	end
	local now = os.clock()
	local gap = def.gap or DEFAULT_GAP
	if gap > 0 and now - (lastPlay[name] or -1) < gap then
		return -- throttle identical sounds
	end
	if not isLayer and voicesPlaying() >= MAX_VOICES then
		return -- global voice cap
	end
	lastPlay[name] = now
	local j = def.jitter or 0.04
	local base = def.pitch * (pitchMul or 1) * (if j > 0 then rng:NextNumber(1 - j, 1 + j) else 1)
	local vm = volMul or 1
	if def.seq and not def.override then
		local seq = def.seq
		local step = def.step or 0.07
		playOnce(name, def, base * seq[1], vm)
		if #seq > 1 then
			task.spawn(function()
				for k = 2, #seq do
					task.wait(step)
					if muted then
						return
					end
					pcall(playOnce, name, def, base * seq[k], vm)
				end
			end)
		end
	else
		playOnce(name, def, base, vm)
	end
	if def.also and not def.override then
		for _, layer in ipairs(def.also) do
			play(layer, pitchMul, volMul, true)
		end
	end
end

-- Effects.Sound(name, pitchMul?, volumeMul?) - fire-and-forget, throttled, never errors
function Effects.Sound(name: string, pitchMul: number?, volMul: number?)
	pcall(play, tostring(name), tonumber(pitchMul), tonumber(volMul))
end

----------------------------------------------------------------------------
-- loops: Effects.Loop(name, level 0..1, pitchMul?) fades a looped bank sound toward level * volume
----------------------------------------------------------------------------
local loops: { [string]: any } = {}
local loopConn: RBXScriptConnection? = nil

local function loopStep(dt: number)
	local any = false
	for name, L in pairs(loops) do
		local s: Sound = L.snd
		if not s.Parent then
			loops[name] = nil
			continue
		end
		local target = if muted then 0 else L.target
		local a = 1 - math.exp(-dt * L.rate)
		L.cur += (target - L.cur) * a
		L.pitch += (L.pitchTarget - L.pitch) * (1 - math.exp(-dt * 6))
		s.Volume = L.cur * L.volume
		s.PlaybackSpeed = math.clamp(L.pitch, 0.05, 10)
		if target <= 0 and L.cur < 0.01 then
			L.cur = 0
			if s.IsPlaying then
				s:Stop()
			end
		else
			any = true
			if not s.IsPlaying then
				s:Play()
			end
		end
	end
	if not any and loopConn then
		loopConn:Disconnect()
		loopConn = nil
	end
end

function Effects.Loop(name: string, level: number?, pitchMul: number?, fadeRate: number?)
	pcall(function()
		local lv = math.clamp(tonumber(level) or 0, 0, 2)
		local L = loops[name]
		if not L then
			if lv <= 0 then
				return
			end
			local def = resolve(name)
			local folder = ensureFolder()
			if not def or not folder then
				return
			end
			local s = Instance.new("Sound")
			s.Name = "Loop_" .. name
			s.SoundId = def.id
			s.Looped = true
			s.Volume = 0
			s.PlaybackSpeed = def.pitch
			s.SoundGroup = soundGroup
			s.Parent = folder
			L = { snd = s, cur = 0, target = 0, volume = def.volume, basePitch = def.pitch, pitch = def.pitch,
				pitchTarget = def.pitch, rate = 4 }
			loops[name] = L
		end
		L.target = lv
		L.pitchTarget = L.basePitch * (tonumber(pitchMul) or 1)
		L.rate = tonumber(fadeRate) or 4
		if lv > 0 and not loopConn then
			loopConn = RunService.Heartbeat:Connect(loopStep)
		end
	end)
end

function Effects.StopLoops()
	for name in pairs(loops) do
		Effects.Loop(name, 0)
	end
end

----------------------------------------------------------------------------
-- biome ambience while sniping: Effects.Ambient(biomeIndex | nil)
----------------------------------------------------------------------------
-- biome name keyword -> { loop, pitchMul, level }
local AMBIENT = {
	{ "lagoon", "amb_water", 1.0, 1 }, { "trench", "amb_water", 0.6, 1 }, { "swamp", "amb_water", 0.8, 0.9 },
	{ "lava", "amb_wind", 0.5, 1.2 }, { "cavern", "amb_wind", 0.55, 0.9 }, { "haunt", "amb_wind", 0.6, 1.1 },
	{ "frost", "amb_wind", 1.15, 1.3 }, { "peak", "amb_wind", 1.15, 1.3 }, { "dune", "amb_wind", 0.95, 1.2 },
	{ "bluff", "amb_wind", 1.05, 1 },
}
local ambientKey: string? = nil
local biomeNames: { [number]: string }? = nil

function Effects.Ambient(biome: number?)
	pcall(function()
		if not biomeNames then
			biomeNames = {}
			pcall(function()
				local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
				for i, b in ipairs(Config.Biomes) do
					(biomeNames :: any)[i] = string.lower(tostring(b.name or ""))
				end
			end)
		end
		local key = if biome then tostring(biome) else nil
		if key == ambientKey then
			return
		end
		ambientKey = key
		local loopName, pitch, level = "amb_wind", 0.75, 0.7 -- default: soft breeze
		if biome then
			local nm = (biomeNames :: any)[biome] or ""
			for _, a in ipairs(AMBIENT) do
				if string.find(nm, a[1], 1, true) then
					loopName, pitch, level = a[2], a[3], a[4]
					break
				end
			end
		end
		for _, n in ipairs({ "amb_wind", "amb_water" }) do
			if biome and n == loopName then
				Effects.Loop(n, level, pitch, 1.5)
			else
				Effects.Loop(n, 0, nil, 1.5)
			end
		end
	end)
end

----------------------------------------------------------------------------
-- mute (Help panel SOUND ON/OFF button)
----------------------------------------------------------------------------
function Effects.SetMuted(on: boolean)
	muted = on == true
	pcall(function()
		local g = soundGroup or SoundService:FindFirstChild("SFMSoundGroup")
		if g and g:IsA("SoundGroup") then
			g.Volume = if muted then 0 else 1
		end
		local plr = game:GetService("Players").LocalPlayer
		if plr then
			plr:SetAttribute("SFMSoundOff", muted)
		end
		-- un-muted: resume loops that still want to play (the fader stops itself while muted)
		if not muted and not loopConn then
			for _, L in pairs(loops) do
				if L.target > 0 then
					loopConn = RunService.Heartbeat:Connect(loopStep)
					break
				end
			end
		end
	end)
end

function Effects.IsMuted(): boolean
	return muted
end

pcall(function()
	local plr = game:GetService("Players").LocalPlayer
	if plr and plr:GetAttribute("SFMSoundOff") == true then
		muted = true
	end
end)

local function getFxFolder(): Folder
	if fxFolder and fxFolder.Parent then
		return fxFolder
	end
	local f = workspace:FindFirstChild("ClientFX")
	if not f then
		f = Instance.new("Folder")
		f.Name = "ClientFX"
		f.Parent = workspace
	end
	fxFolder = f :: Folder
	return fxFolder :: Folder
end

local function newPart(): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

function Effects.Init()
	ensureFolder()
	getFxFolder()
end

local function muzzleFlash(folder: Folder, pos: Vector3)
	local f = newPart()
	f.Name = "Flash"
	f.Shape = Enum.PartType.Ball
	f.Size = Vector3.new(0.9, 0.9, 0.9)
	f.CFrame = CFrame.new(pos)
	f.Color = Color3.new(1, 1, 0.85)
	f.Transparency = 0.1
	f.Parent = folder
	TweenService:Create(f, TweenInfo.new(0.1), { Transparency = 1, Size = Vector3.new(0.1, 0.1, 0.1) }):Play()
	Debris:AddItem(f, 0.25)
end

local function impactSpark(folder: Folder, pos: Vector3, col: Color3, grow: number)
	local s = newPart()
	s.Name = "Impact"
	s.Shape = Enum.PartType.Ball
	s.Size = Vector3.new(0.4, 0.4, 0.4)
	s.CFrame = CFrame.new(pos)
	s.Color = col
	s.Transparency = 0.1
	s.Parent = folder
	TweenService:Create(s, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Transparency = 1,
		Size = Vector3.new(grow, grow, grow),
	}):Play()
	Debris:AddItem(s, 0.3)
end

-- Big glowing flash ball (white by default) that pops and fades. `diameter` = final size in studs.
function Effects.Flash(pos: Vector3, diameter: number?, color: Color3?)
	pcall(function()
		local folder = getFxFolder()
		local dia = math.clamp(tonumber(diameter) or 6, 0.5, 200)
		local col = color or Color3.new(1, 1, 1)
		local core = newPart()
		core.Name = "FlashCore"
		core.Shape = Enum.PartType.Ball
		core.Size = Vector3.one * (dia * 0.25)
		core.CFrame = CFrame.new(pos)
		core.Color = col
		core.Transparency = 0
		core.Parent = folder
		TweenService:Create(core, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
			Size = Vector3.one * dia,
		}):Play()
		Debris:AddItem(core, 0.4)
		local halo = newPart()
		halo.Name = "FlashHalo"
		halo.Shape = Enum.PartType.Ball
		halo.Size = Vector3.one * (dia * 0.5)
		halo.CFrame = CFrame.new(pos)
		halo.Color = col
		halo.Transparency = 0.55
		halo.Parent = folder
		TweenService:Create(halo, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
			Size = Vector3.one * (dia * 1.6),
		}):Play()
		Debris:AddItem(halo, 0.5)
		local light = Instance.new("PointLight")
		light.Color = col
		light.Brightness = 6
		light.Range = math.clamp(dia * 2, 8, 60)
		light.Parent = core
		TweenService:Create(light, TweenInfo.new(0.3), { Brightness = 0 }):Play()
	end)
end

function Effects.Tracer(fromPos: Vector3, toPos: Vector3, color: Color3?)
	pcall(function()
		local d = toPos - fromPos
		local len = d.Magnitude
		if len < 0.05 or len ~= len then
			return
		end
		local col = color or Color3.fromRGB(255, 240, 120)
		local folder = getFxFolder()

		-- beam
		local p = newPart()
		p.Name = "Tracer"
		p.Size = Vector3.new(0.22, 0.22, len)
		p.CFrame = CFrame.lookAt(fromPos + d / 2, toPos)
		p.Color = col
		p.Transparency = 0.05
		p.Parent = folder
		TweenService:Create(p, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
			Size = Vector3.new(0.03, 0.03, len),
		}):Play()
		Debris:AddItem(p, 0.3)

		muzzleFlash(folder, fromPos)
		impactSpark(folder, toPos, col, math.clamp(len / 80, 1.2, 6))
	end)
end

-- Fast glowing bullet with a trail flying from -> to over `duration` seconds (default 0.18).
-- Yields until the bullet lands (also when something fails, so callers can rely on the timing).
function Effects.Bullet(fromPos: Vector3, toPos: Vector3, color: Color3?, duration: number?)
	local dur = math.clamp(tonumber(duration) or 0.18, 0.03, 1)
	local t0 = os.clock()
	pcall(function()
		local d = toPos - fromPos
		local len = d.Magnitude
		if len < 0.05 or len ~= len then
			return
		end
		local col = color or Color3.fromRGB(255, 240, 120)
		local folder = getFxFolder()
		local dir = d / len
		muzzleFlash(folder, fromPos)

		local b = newPart()
		b.Name = "Bullet"
		b.Size = Vector3.new(0.3, 0.3, 1.8)
		b.Color = col:Lerp(Color3.new(1, 1, 1), 0.35)
		b.CFrame = CFrame.lookAt(fromPos, toPos)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.15, 0)
		a0.Parent = b
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.15, 0)
		a1.Parent = b
		local tr = Instance.new("Trail")
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.FaceCamera = true
		tr.LightEmission = 1
		tr.Lifetime = math.max(0.08, dur * 0.6)
		tr.MinLength = 0
		tr.Color = ColorSequence.new(Color3.new(1, 1, 1), col)
		tr.Transparency = NumberSequence.new(0.05, 1)
		tr.WidthScale = NumberSequence.new(1, 0.15)
		tr.Parent = b
		b.Parent = folder
		Debris:AddItem(b, dur + 1)

		local cam = workspace.CurrentCamera
		while true do
			local t = math.min((os.clock() - t0) / dur, 1)
			local pos = fromPos + d * t
			-- keep it visible on screen at any distance / zoom
			local w = 0.3
			if cam then
				local tanHalf = math.tan(math.rad(cam.FieldOfView) / 2)
				w = math.clamp(0.008 * (pos - cam.CFrame.Position).Magnitude * tanHalf, 0.3, 6)
			end
			b.Size = Vector3.new(w, w, w * 6)
			a0.Position = Vector3.new(0, w * 0.5, 0)
			a1.Position = Vector3.new(0, -w * 0.5, 0)
			b.CFrame = CFrame.lookAt(pos, pos + dir)
			if t >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
		b.Transparency = 1
		impactSpark(folder, toPos, col, math.clamp(len / 60, 1.5, 9))
		-- big white impact flash, sized to stay chunky on screen at any zoom
		local dia = 5
		if cam then
			local tanHalf = math.tan(math.rad(cam.FieldOfView) / 2)
			dia = math.clamp(0.16 * 2 * (toPos - cam.CFrame.Position).Magnitude * tanHalf, 4, 80)
		end
		Effects.Flash(toPos, dia)
	end)
	local left = dur - (os.clock() - t0)
	if left > 0.01 then
		task.wait(left)
	end
end

-- Yellow "down arrow" BillboardGui (tutorial marker) built from stacked frames (no font/image dependency):
-- a dark outline arrow with a yellow arrow on top. withShaft = big arrow with a stem; otherwise a plain
-- triangle. The caller sets Adornee/offset/Parent. Returns the BillboardGui.
local ARROW_YELLOW = Color3.fromRGB(255, 221, 40)
local ARROW_DARK = Color3.fromRGB(40, 30, 10)

local function arrowShape(parent: Instance, color: Color3, inset: number, withShaft: boolean, z: number)
	-- shape in a unit box: shaft top part (0..0.42 high when withShaft), triangle head below
	local headTop = withShaft and 0.4 or 0
	local rows = 9
	local headH = 1 - headTop
	if withShaft then
		local shaft = Instance.new("Frame")
		shaft.Name = "Shaft"
		shaft.BorderSizePixel = 0
		shaft.BackgroundColor3 = color
		shaft.AnchorPoint = Vector2.new(0.5, 0)
		shaft.Position = UDim2.fromScale(0.5, inset)
		shaft.Size = UDim2.fromScale(0.42 - inset * 2, headTop - inset + 0.02)
		shaft.ZIndex = z
		shaft.Parent = parent
	end
	for i = 1, rows do
		local t = (i - 1) / rows
		local w = (1 - t) - inset * 2.2
		if w <= 0.02 then
			break
		end
		local r = Instance.new("Frame")
		r.Name = "Row" .. i
		r.BorderSizePixel = 0
		r.BackgroundColor3 = color
		r.AnchorPoint = Vector2.new(0.5, 0)
		r.Position = UDim2.fromScale(0.5, headTop + t * headH + (i == 1 and inset * 0.6 or 0))
		r.Size = UDim2.fromScale(w, headH / rows + 0.004 - (i == 1 and inset * 0.6 or 0))
		r.ZIndex = z
		r.Parent = parent
	end
end

function Effects.DownArrow(size: UDim2, withShaft: boolean?): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Name = "TutorialArrow"
	bb.Size = size
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.MaxDistance = 100000
	bb.ClipsDescendants = false
	local holder = Instance.new("Frame")
	holder.Name = "Arrow"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = bb
	arrowShape(holder, ARROW_DARK, 0, withShaft == true, 1)
	arrowShape(holder, ARROW_YELLOW, 0.07, withShaft == true, 2)
	return bb
end

function Effects.Burst(pos: Vector3, color: Color3?, scale: number?)
	pcall(function()
		local sc = scale or 1
		local folder = getFxFolder()
		local count = math.clamp(math.floor(12 * sc + 0.5), 4, 16)
		local base = color or Color3.fromRGB(255, 220, 80)
		local bh, bs, bv = base:ToHSV()
		for _ = 1, count do
			local c = newPart()
			c.Name = "Confetti"
			local sz = rng:NextNumber(0.35, 0.75) * math.max(sc, 0.35)
			c.Size = Vector3.new(sz, sz, sz)
			c.CFrame = CFrame.new(pos) * CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), 0)
			-- mix the base colour with some bright confetti hues
			if rng:NextNumber() < 0.6 then
				c.Color = Color3.fromHSV((bh + rng:NextNumber(-0.06, 0.06)) % 1, math.clamp(bs, 0.3, 1), math.max(bv, 0.8))
			else
				c.Color = Color3.fromHSV(rng:NextNumber(), 0.75, 1)
			end
			c.Parent = folder
			local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.3, 1.3), rng:NextNumber(-1, 1))
			if dir.Magnitude < 0.01 then
				dir = Vector3.yAxis
			end
			dir = dir.Unit * rng:NextNumber(3, 7) * sc
			local t = rng:NextNumber(0.45, 0.75)
			local goal = CFrame.new(pos + dir) * CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28))
			TweenService:Create(c, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = goal }):Play()
			TweenService:Create(c, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Size = Vector3.new(0.05, 0.05, 0.05),
				Transparency = 0.6,
			}):Play()
			Debris:AddItem(c, t + 0.1)
		end
		-- sparkle pop
		local holder = newPart()
		holder.Name = "BurstEmitter"
		holder.Transparency = 1
		holder.Size = Vector3.new(0.2, 0.2, 0.2)
		holder.CFrame = CFrame.new(pos)
		holder.Parent = folder
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(base, Color3.new(1, 1, 1))
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2 * sc), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new(0, 1)
		pe.Lifetime = NumberRange.new(0.4, 0.8)
		pe.Speed = NumberRange.new(6 * sc, 14 * sc)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Drag = 4
		pe.Rate = 0
		pe.Enabled = false
		pe.Parent = holder
		pe:Emit(math.floor(20 * sc + 0.5))
		Debris:AddItem(holder, 1.2)
	end)
end

return Effects
