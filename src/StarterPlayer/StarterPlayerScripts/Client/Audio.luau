-- Snipe for Monsters :: client AUDIO (WP2). Sound bank, mix bus, ducking, ambience beds, sweeteners, positional
-- spot emitters, music stems. Effects.luau keeps its old sound API (Sound / Loop / StopLoops / Ambient /
-- SetMuted / IsMuted / SoundBank) as thin wrappers around this module, so every existing call site still works.
--
-- API
--   Audio.Init()                               build the bus, start the 4 Hz ambience timer (Effects.Init calls it)
--   Audio.Sound(name, pitchMul?, volMul?)      fire-and-forget 2D one-shot (throttled, voice-capped, never errors)
--   Audio.Loop(name, level 0..2, pitchMul?, fadeRate?)  fade a looped bank sound (old Effects.Loop)
--   Audio.StopLoops()
--   Audio.SetBiome(b | nil)                    scope camera over biome b (nil = back in the lobby). Effects.Ambient(b)
--                                              calls this. Crossfades the beds (1.2 s, equal power), switches the
--                                              sweetener set and adds the music_hunt layer while b ~= nil.
--   Audio.PlayAt(name, pos, pitchMul?, volMul?) positional one-shot (pool of 4) - critter_flee, bounce_soft,
--                                              tunnel_peek, spot_tunnel_breath ...
--   Audio.Duck(kind)                           "shot" | "dice" | "reveal" | "egg" | "stinger": dips Ambience + Music.
--                                              shoot/hit/bullet_impact/dice_*/reveal_rare/reveal_epic/egg_hatch/
--                                              unlock/stinger_rare duck automatically when played.
--   Audio.Stinger(name?)                       music stinger (default "stinger_rare"; falls back to "announce")
--   Audio.AddSpot(key, slot, where) / Audio.RemoveSpot(key) / Audio.SetSpotOn(key, on)
--                                              3D looped spot ambience; `where` = Vector3 | BasePart | Attachment |
--                                              Model. The 6 nearest audible spots get one of 6 pooled voices.
--                                              Also automatic: CollectionService tag "SFMAudioSpot" on a BasePart /
--                                              Attachment / Model with attribute SFMSound = "<slot>" (and optional
--                                              SFMSoundOn = false to silence it, e.g. chest not ready).
--   Audio.SetVolume("Music" | "SFX", 0..1) / Audio.GetVolume(kind)   player sliders (Help panel)
--   Audio.SetMuted(on) / Audio.IsMuted()
--
-- Mix bus (SoundService):  SFMMaster (mute) -> Music 0.35 | Ambience 1 | SFX 1 | UI 1 | Stinger 0.6
--   Music + Stinger follow the MUSIC slider; SFX, UI and Ambience follow the SFX slider.
--   A CompressorSoundEffect on Music and Ambience is side-chained to SFX (Threshold -20 dB, Ratio 4, Attack 0.01,
--   Release 0.3) and Audio.Duck adds a scripted envelope on top, so ducking works even for quiet SFX.
--   (The existing per-sound volumes were tuned with a group volume of 1, so Ambience/SFX/UI stay at 1.)
--
-- FX tier: if a Client/FxTier module exists (lead integration) its Get() -> "FULL" | "LITE" | "OFF" is read
--   every timer tick. FULL: 6 spot voices, sweetener every 4-12 s. LITE: 3 spots, sweetener every 8-20 s.
--   OFF: beds + music only (no sweeteners, no spots). Without the module: FULL.
--
-- Voice budget: <= 2 beds + 1 sweetener + 6 spots + 2 music stems + 1 weather loop (ambient), one-shots capped at
--   16. Per-frame work only while something fades (one Heartbeat connection that disconnects itself).
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Audio = {}

----------------------------------------------------------------------------
-- SOUND BANK
-- Only Roblox BUILT-IN client sounds are used (content/sounds, verified against the Roblox client file
-- manifest, Dec 2026). Every named sound reuses one of these few files with its own pitch / volume / jitter,
-- optional pitch sequence (a little "jingle" built from the UI tick) and optional extra layers.
--
-- Override any entry with your own Creator Store sound: Config.SoundIds[name] = "rbxassetid://123"
-- (or { id = "rbxassetid://123", pitch = 1, volume = 0.5 }). An override plays once, no jingle/layers.
-- Slots WITHOUT a built-in sound (id = nil) are silent until you give them an id (see README "Sounds").
--
-- Entry fields: id, pitch, volume, jitter (+-fraction, default 0.04), seq (pitch multipliers played one
-- after another), step (seconds between seq notes), also ({ name } layers played together), gap (min
-- seconds between two plays of this name, default 0.05), loop (true = continuous, use Loop / beds),
-- group ("Music" | "Ambience" | "SFX" | "UI" | "Stinger"; default from the name), fallback (another bank
-- name played instead while this slot has no id).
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
Audio.File = FILE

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
	-- v16 gun drop (GunDrop): falling whistle, feet hitting the strip, flip, spin, monster gun bucking, second hand, ready
	drop_whistle = { id = FILE.wind, pitch = 2.1, volume = 0.45, loop = true },
	-- monster feet (Client/Footfall)
	mon_stomp    = { id = FILE.thud, pitch = 0.7, volume = 0.5, gap = 0.09, jitter = 0.08 },
	mon_step     = { id = FILE.thud, pitch = 1.15, volume = 0.3, gap = 0.07, jitter = 0.08 },
	mon_patter   = { id = FILE.tick, pitch = 0.55, volume = 0.16, gap = 0.06, jitter = 0.1 },
	drop_stomp   = { id = FILE.thud, pitch = 0.75, volume = 0.75, gap = 0.1 },
	drop_toss    = { id = FILE.hop, pitch = 1.9, volume = 0.3, gap = 0.1 },
	drop_spin    = { id = FILE.tick, pitch = 1.1, volume = 0.22, seq = { 1, 1.1, 1.2, 1.35 }, step = 0.055, jitter = 0, gap = 0.2 },
	drop_roar    = { id = FILE.boom, pitch = 0.85, volume = 0.3, also = { "rustle_hi" }, gap = 0.2 },
	drop_slap    = { id = FILE.thud, pitch = 2.7, volume = 0.6, gap = 0.1 },
	drop_ready   = { id = FILE.rustle, pitch = 1.9, volume = 0.4, also = { "tick_lo" }, gap = 0.2 },
	drop_throw   = { id = FILE.hop, pitch = 1.25, volume = 0.45, gap = 0.2 },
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
	-- HD dice (UI/Dice + UI/Dice3D): toss whoosh, second touch-down, void implosion, glitch stutter, big luck result
	dice_toss    = { id = FILE.hop, pitch = 1.75, volume = 0.22, jitter = 0.08, gap = 0.08 },
	dice_bounce  = { id = FILE.thud, pitch = 1.9, volume = 0.32, jitter = 0.06, gap = 0.05 },
	dice_void    = { id = FILE.boom, pitch = 0.75, volume = 0.3, also = { "thud_low" }, gap = 0.1 },
	dice_glitch  = { id = FILE.tick, pitch = 0.6, volume = 0.4, seq = { 1, 1.9, 0.7, 2.4 }, step = 0.03, gap = 0.1 },
	luck_result  = { id = FILE.tick, pitch = 1.1, volume = 0.5, seq = { 1, 1.26, 1.5, 2 }, step = 0.05, also = { "boom_soft" }, gap = 0.3 },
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

	-- ambience: generic loops (old Effects.Ambient; still usable with Loop) --
	amb_wind     = { id = FILE.wind, pitch = 0.7, volume = 0.1, loop = true },
	amb_water    = { id = FILE.water, pitch = 0.75, volume = 0.12, loop = true },

	-- ambience BEDS (one per area, crossfaded by SetBiome / lobby position) --
	-- built-in fallbacks re-pitch the wind / water loops; the zones the doc left without a fallback
	-- (candy, carnival, city, void) keep the old default soft breeze so no zone goes dead-silent.
	amb_lobby    = { id = FILE.wind, pitch = 0.8,  volume = 0.06,  loop = true },
	amb_meadow   = { id = FILE.wind, pitch = 0.75, volume = 0.07,  loop = true },
	amb_woods    = { id = FILE.wind, pitch = 0.6,  volume = 0.075, loop = true },
	amb_jungle   = { id = FILE.water, pitch = 0.9, volume = 0.07,  loop = true },
	amb_swamp    = { id = FILE.water, pitch = 0.8, volume = 0.11,  loop = true },
	amb_candy    = { id = FILE.wind, pitch = 0.75, volume = 0.06,  loop = true },
	amb_desert   = { id = FILE.wind, pitch = 0.95, volume = 0.12,  loop = true },
	amb_snow     = { id = FILE.wind, pitch = 1.15, volume = 0.13,  loop = true },
	amb_lagoon   = { id = FILE.water, pitch = 1.0, volume = 0.12,  loop = true },
	amb_deep     = { id = FILE.water, pitch = 0.6, volume = 0.12,  loop = true },
	amb_cave     = { id = FILE.wind, pitch = 0.55, volume = 0.09,  loop = true },
	amb_carnival = { id = FILE.wind, pitch = 0.75, volume = 0.06,  loop = true },
	amb_haunt    = { id = FILE.wind, pitch = 0.6,  volume = 0.11,  loop = true },
	amb_lava     = { id = FILE.wind, pitch = 0.5,  volume = 0.12,  loop = true },
	amb_blossom  = { id = FILE.wind, pitch = 1.05, volume = 0.1,   loop = true },
	amb_city     = { id = FILE.wind, pitch = 0.75, volume = 0.06,  loop = true },
	amb_sky      = { id = FILE.wind, pitch = 1.2,  volume = 0.11,  loop = true },
	amb_ruins    = { id = FILE.wind, pitch = 0.7,  volume = 0.09,  loop = true },
	amb_void     = { id = FILE.wind, pitch = 0.4,  volume = 0.07,  loop = true },

	-- SWEETENERS (random positioned one-shots, 20-40 studs from the camera) ----
	sw_bird       = { id = FILE.tick, pitch = 2.2, volume = 0.1, seq = { 1, 1.12, 1, 1.26 }, step = 0.07, jitter = 0.08 },
	sw_frog       = { id = nil, volume = 0.4 },
	sw_owl        = { id = nil, volume = 0.4 },
	sw_bat        = { id = nil, volume = 0.35 },
	sw_chime      = { id = FILE.tick, pitch = 2.0, volume = 0.1, seq = { 1, 1.5 }, step = 0.12, jitter = 0.06 },
	sw_drip       = { id = FILE.splash, pitch = 1.6, volume = 0.07, jitter = 0.1 },
	sw_bubble     = { id = FILE.hop, pitch = 2.3, volume = 0.09, jitter = 0.1 },
	sw_ember      = { id = nil, volume = 0.35 },
	sw_crackle    = { id = nil, volume = 0.35 },
	sw_zap        = { id = nil, volume = 0.3 },
	sw_whoosh_far = { id = FILE.hop, pitch = 0.6, volume = 0.1, jitter = 0.08 },
	sw_star       = { id = nil, volume = 0.3 },

	-- SPOT emitters (3D loops, 6 pooled voices) + 3D one-shots -----------------
	spot_chest_ready   = { id = nil, volume = 0.5, loop = true },
	spot_lava          = { id = FILE.wind, pitch = 0.45, volume = 0.35, loop = true },
	spot_water         = { id = FILE.water, pitch = 1.0, volume = 0.35, loop = true },
	spot_neon          = { id = nil, volume = 0.3, loop = true },
	spot_tunnel_breath = { id = FILE.thud, pitch = 0.5, volume = 0.5, jitter = 0.08, gap = 0.4 },
	tunnel_peek        = { id = FILE.rustle, pitch = 0.8, volume = 0.45, jitter = 0.08, gap = 0.2 },
	critter_flee       = { id = FILE.hop, pitch = 1.8, volume = 0.3, jitter = 0.1, gap = 0.3 },
	bounce_soft        = { id = FILE.thud, pitch = 1.4, volume = 0.2, jitter = 0.1, gap = 0.08 },

	-- weather + MUSIC (silent until Config.SoundIds has an id) ----------------
	weather_lucky = { id = nil, volume = 0.35, loop = true, group = "Ambience" },
	music_lobby   = { id = nil, volume = 0.5, loop = true, group = "Music" },
	music_hunt    = { id = nil, volume = 0.5, loop = true, group = "Music" },
	stinger_rare  = { id = nil, volume = 0.6, gap = 2, group = "Stinger", fallback = "announce" },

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
Audio.SoundBank = SOUNDS -- other modules may add entries (BulletCam adds bullet_whoosh / bullet_impact)

-- area -> bed slot (biome index order of Config.Biomes)
local BIOME_BED = {
	"amb_meadow", "amb_woods", "amb_jungle", "amb_swamp", "amb_candy", "amb_desert", "amb_snow", "amb_lagoon",
	"amb_deep", "amb_cave", "amb_carnival", "amb_haunt", "amb_lava", "amb_blossom", "amb_city", "amb_sky",
	"amb_ruins", "amb_void",
}
Audio.BiomeBed = BIOME_BED
-- area -> sweetener set (index 0 = lobby)
local SWEET: { [number]: { string } } = {
	[0] = { "sw_bird", "sw_bird", "sw_whoosh_far" },
	{ "sw_bird", "sw_bird", "sw_whoosh_far" },  -- 1 Mossy Meadow
	{ "sw_owl", "sw_bird", "sw_chime" },        -- 2 Mushroom Woods
	{ "sw_bird", "sw_frog", "sw_drip" },        -- 3 Jelly Jungle
	{ "sw_frog", "sw_bubble", "sw_drip" },      -- 4 Slime Swamp
	{ "sw_chime", "sw_bubble" },                -- 5 Candy Canyon
	{ "sw_whoosh_far" },                        -- 6 Dusty Dunes
	{ "sw_whoosh_far", "sw_chime" },            -- 7 Frostbite Peaks
	{ "sw_bubble", "sw_bird" },                 -- 8 Bubble Lagoon
	{ "sw_bubble", "sw_drip" },                 -- 9 Abyssal Trench
	{ "sw_drip", "sw_chime" },                  -- 10 Crystal Caverns
	{ "sw_chime", "sw_star" },                  -- 11 Toybox Carnival
	{ "sw_owl", "sw_bat", "sw_whoosh_far" },    -- 12 Haunted Hollow
	{ "sw_ember", "sw_crackle" },               -- 13 Lava Lands
	{ "sw_chime", "sw_bird" },                  -- 14 Blossom Bluffs
	{ "sw_zap" },                               -- 15 Neon City
	{ "sw_whoosh_far", "sw_star", "sw_bird" },  -- 16 Cloud Kingdom
	{ "sw_chime", "sw_whoosh_far" },            -- 17 Rune Ruins
	{ "sw_star", "sw_whoosh_far" },             -- 18 Cosmic Void
}
Audio.Sweeteners = SWEET

local UI_NAMES = {}
for _, n in ipairs({ "click", "hover", "open", "close", "tab", "err", "buy", "robux", "equip", "sell", "claim", "upgrade",
	"toast", "announce", "unlock", "quest", "lucky_on", "lucky_off", "tutorial", "bubble", "bubble_claim", "cash",
	"cash_tick", "card_close" }) do
	UI_NAMES[n] = true
end

-- playing these names ducks the ambience / music bed automatically
local AUTO_DUCK = {
	shoot = "shot", hit = "shot", bullet_impact = "shot",
	dice_land = "dice", dice_gold = "dice", dice_rainbow = "dice",
	reveal_rare = "reveal", reveal_epic = "reveal", egg_hatch = "reveal", unlock = "reveal",
	stinger_rare = "stinger",
}

----------------------------------------------------------------------------
-- tuning
----------------------------------------------------------------------------
local POOL_SIZE = 3 -- voices per name (round robin, reused)
local SEQ_POOL_SIZE = 5
local MAX_VOICES = 16 -- simultaneous one-shot voices across all names
local DEFAULT_GAP = 0.05
local XFADE = 1.2 -- bed crossfade seconds (linear weight, equal-power gain)
local MUSIC_FADE = 2.0
local MAX_BEDS = 2
local SPOT_VOICES = { FULL = 6, LITE = 3, OFF = 0 }
local SPOT_MIN, SPOT_MAX = 8, 45
local POS_POOL = 4 -- positional one-shot voices (PlayAt)
local TICK = 0.25 -- ambience timer
local EDGE = 0.18 -- scope: fraction of a biome near its border where the neighbour bed blends in (max 50 %)

local GROUP_BASE = { Music = 0.35, Ambience = 1, SFX = 1, UI = 1, Stinger = 0.6 }
-- duck depth (gain at full duck) per kind and group
local DUCK = {
	shot    = { attack = 0.03, hold = 0.15, release = 0.6, Ambience = 0.55, Music = 0.7 },
	dice    = { attack = 0.05, hold = 0.2,  release = 0.5, Ambience = 0.6,  Music = 0.65 },
	reveal  = { attack = 0.08, hold = 1.2,  release = 1.0, Ambience = 0.4,  Music = 0.45 },
	egg     = { attack = 0.04, hold = 0.8, release = 0.6, Ambience = 0.5,  Music = 0.35 }, -- the last growth hit (Titanic)
	stinger = { attack = 0.1,  hold = 2.5,  release = 1.5, Ambience = 0.6,  Music = 0.15 },
}
Audio.DuckKinds = DUCK

----------------------------------------------------------------------------
-- state
----------------------------------------------------------------------------
local overrides: { [string]: any } = {}
local Config: any = nil
pcall(function()
	Config = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Config", 10))
	if type(Config) == "table" and type(Config.SoundIds) == "table" then
		overrides = Config.SoundIds
	end
end)

local rng = Random.new()
local muted = false
local userVol = { Music = 1, SFX = 1 }
local groups: { [string]: SoundGroup } = {}
local master: SoundGroup? = nil
local soundFolder: Folder? = nil
local emitFolder: Folder? = nil
local pools: { [string]: { sounds: { Sound }, i: number } } = {}
local lastPlay: { [string]: number } = {}
local inited = false

local function clock(): number
	return os.clock()
end

local function groupOf(name: string, def: any): string
	if def and def.group then
		return def.group
	end
	if UI_NAMES[name] then
		return "UI"
	end
	local p3, p4, p6 = string.sub(name, 1, 3), string.sub(name, 1, 4), string.sub(name, 1, 6)
	if p4 == "amb_" or p3 == "sw_" or string.sub(name, 1, 5) == "spot_" or string.sub(name, 1, 8) == "weather_" then
		return "Ambience"
	end
	if p6 == "music_" then
		return "Music"
	end
	if string.sub(name, 1, 8) == "stinger_" then
		return "Stinger"
	end
	return "SFX"
end
Audio._groupOf = groupOf

local function userMul(g: string): number
	return if g == "Music" or g == "Stinger" then userVol.Music else userVol.SFX
end

----------------------------------------------------------------------------
-- ducking envelope (pure maths; tested headless)
----------------------------------------------------------------------------
-- e(t) in 0..1 (0 = no duck, 1 = full duck): linear attack from e0, hold, linear release
local ducks: { [string]: { t0: number, e0: number } } = {}

local function envAt(kind: string, ev: { t0: number, e0: number }?, now: number): number
	if not ev then
		return 0
	end
	local d = DUCK[kind]
	local t = now - ev.t0
	if t < 0 then
		return ev.e0
	end
	if t < d.attack then
		return ev.e0 + (1 - ev.e0) * (t / d.attack)
	end
	t -= d.attack
	if t < d.hold then
		return 1
	end
	t -= d.hold
	if t < d.release then
		return 1 - t / d.release
	end
	return 0
end

local function duckGain(group: string, now: number): (number, boolean)
	local g, active = 1, false
	for kind, ev in pairs(ducks) do
		local d = DUCK[kind]
		if now - ev.t0 >= d.attack + d.hold + d.release then
			ducks[kind] = nil -- envelope finished
		else
			active = true
			local depth = d[group]
			if depth then
				g = math.min(g, 1 - envAt(kind, ev, now) * (1 - depth))
			end
		end
	end
	return g, active
end
Audio._duckGain = duckGain

local function applyGroupVolumes(now: number): boolean
	local any = false
	for name, sg in pairs(groups) do
		local g = 1
		if name == "Ambience" or name == "Music" then
			local dg, active = duckGain(name, now)
			g = dg
			any = any or active
		end
		pcall(function()
			sg.Volume = (GROUP_BASE[name] or 1) * userMul(name) * g
		end)
	end
	if master then
		pcall(function()
			(master :: SoundGroup).Volume = if muted then 0 else 1
		end)
	end
	return any
end

----------------------------------------------------------------------------
-- bus + folders
----------------------------------------------------------------------------
local function ensureBus(): Folder?
	if soundFolder and soundFolder.Parent and master and master.Parent then
		return soundFolder
	end
	pcall(function()
		local f = SoundService:FindFirstChild("SFMSounds")
		if not f then
			f = Instance.new("Folder")
			f.Name = "SFMSounds"
			f.Parent = SoundService
		end
		local m = SoundService:FindFirstChild("SFMMaster")
		if not (m and m:IsA("SoundGroup")) then
			m = Instance.new("SoundGroup")
			m.Name = "SFMMaster"
			m.Parent = SoundService
		end
		master = m :: SoundGroup
		for gname in pairs(GROUP_BASE) do
			local g = (m :: SoundGroup):FindFirstChild(gname)
			if not (g and g:IsA("SoundGroup")) then
				g = Instance.new("SoundGroup")
				g.Name = gname
				g.Parent = m
			end
			groups[gname] = g :: SoundGroup
		end
		-- side-chain compressors: SFX pushes Ambience + Music down
		for _, gname in ipairs({ "Ambience", "Music" }) do
			local g = groups[gname]
			if not g:FindFirstChild("Duck") then
				local c = Instance.new("CompressorSoundEffect")
				c.Name = "Duck"
				c.Threshold = -20
				c.Ratio = 4
				c.Attack = 0.01
				c.Release = 0.3
				c.GainMakeup = 0
				c.SideChain = groups.SFX
				c.Parent = g
			end
		end
		soundFolder = f :: Folder
		pools = {}
		applyGroupVolumes(clock())
	end)
	return soundFolder
end

local function ensureEmitFolder(): Folder?
	if emitFolder and emitFolder.Parent then
		return emitFolder
	end
	pcall(function()
		local f = workspace:FindFirstChild("SFMAudioEmitters")
		if not f then
			f = Instance.new("Folder")
			f.Name = "SFMAudioEmitters"
			f.Parent = workspace
		end
		emitFolder = f :: Folder
	end)
	return emitFolder
end

local function emitterPart(name: string): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Parent = ensureEmitFolder()
	return p
end

----------------------------------------------------------------------------
-- resolve: bank entry + Config.SoundIds override. Returns nil for silent slots.
----------------------------------------------------------------------------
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
				group = def and def.group,
				override = true,
			}
		end
	end
	if def and (type(def.id) ~= "string" or def.id == "") then
		return nil -- silent slot (no built-in fallback, no override)
	end
	return def
end
Audio.Resolve = resolve

-- like resolve, but follows `fallback` names for silent slots; returns (def, resolvedName)
local function resolveChain(name: string): (any, string)
	local n = name
	for _ = 1, 4 do
		local d = resolve(n)
		if d then
			return d, n
		end
		local raw = SOUNDS[n]
		if raw and type(raw.fallback) == "string" then
			n = raw.fallback
		else
			break
		end
	end
	return nil, name
end
Audio.ResolveChain = resolveChain

----------------------------------------------------------------------------
-- one-shots (2D)
----------------------------------------------------------------------------
local function getPool(name: string, def: any)
	local pool = pools[name]
	if pool then
		return pool
	end
	local folder = ensureBus()
	if not folder then
		return nil
	end
	local list = {}
	local n = if def.seq and not def.override then SEQ_POOL_SIZE else POOL_SIZE
	local g = groups[groupOf(name, def)]
	for k = 1, n do
		pcall(function()
			local snd = Instance.new("Sound")
			snd.Name = name .. k
			snd.SoundId = def.id
			snd.Volume = def.volume
			snd.PlaybackSpeed = def.pitch or 1
			snd.SoundGroup = g
			snd.Parent = folder
			table.insert(list, snd)
		end)
	end
	pool = { sounds = list, i = 0, id = def.id }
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
Audio._voicesPlaying = voicesPlaying

local function playOnce(name: string, def: any, speed: number, volMul: number)
	local pool = getPool(name, def)
	if not pool or #pool.sounds == 0 then
		return
	end
	pool.i = pool.i % #pool.sounds + 1
	local s = pool.sounds[pool.i]
	if s.SoundId ~= def.id then
		s.SoundId = def.id -- a bank entry was changed at runtime
	end
	s.PlaybackSpeed = math.clamp(speed, 0.05, 10)
	s.Volume = math.clamp(def.volume * volMul, 0, 3)
	s.TimePosition = 0
	s:Play()
end

local startFader: () -> ()

function Audio.Duck(kind: string)
	pcall(function()
		local k = tostring(kind)
		if not DUCK[k] then
			return
		end
		local now = clock()
		-- retrigger continues from the current envelope (no jump back up)
		ducks[k] = { t0 = now, e0 = envAt(k, ducks[k], now) }
		startFader()
	end)
end

local play: (string, number?, number?, boolean?) -> ()
play = function(name: string, pitchMul: number?, volMul: number?, isLayer: boolean?)
	if muted then
		return
	end
	local def, rname = resolveChain(name)
	if not def or def.loop then
		return
	end
	local now = clock()
	local gap = def.gap or DEFAULT_GAP
	if gap > 0 and now - (lastPlay[name] or -1) < gap then
		return -- throttle identical sounds
	end
	if not isLayer and voicesPlaying() >= MAX_VOICES then
		return -- global voice cap
	end
	lastPlay[name] = now
	if not isLayer and AUTO_DUCK[name] then
		Audio.Duck(AUTO_DUCK[name])
	end
	if rname ~= name then
		-- silent slot playing its fallback: let the fallback's own entry (jingle/layers) play
		lastPlay[rname] = nil
		play(rname, pitchMul, volMul, isLayer)
		return
	end
	local j = def.jitter or 0.04
	local base = (def.pitch or 1) * (pitchMul or 1) * (if j > 0 then rng:NextNumber(1 - j, 1 + j) else 1)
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

function Audio.Sound(name: string, pitchMul: number?, volMul: number?)
	pcall(play, tostring(name), tonumber(pitchMul), tonumber(volMul))
end

function Audio.Stinger(name: string?)
	Audio.Sound(name or "stinger_rare")
end

----------------------------------------------------------------------------
-- fader: one Heartbeat connection for loops, beds, music and ducking; disconnects when idle
----------------------------------------------------------------------------
local loops: { [string]: any } = {}
local beds: { [string]: any } = {} -- name -> { snd, w, target, id }
local music: { [string]: any } = {} -- name -> { snd, w, target, id }
local musicWant = { music_lobby = 0, music_hunt = 0 }
local faderConn: RBXScriptConnection? = nil

local function stepLoops(dt: number): boolean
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
	return any
end

-- equal-power gain for a linear crossfade weight
local function eqPower(w: number): number
	return math.sin(math.clamp(w, 0, 1) * math.pi / 2)
end
Audio._eqPower = eqPower

-- move linear weights toward their targets; returns true while still moving.
-- sync = music stems: they start together at 0 and a stem at weight 0 keeps running silently while any
-- other stem is audible (so the layers stay locked together).
local function stepWeights(set: { [string]: any }, dt: number, fade: number, sync: boolean?): boolean
	local moving = false
	if sync then
		local alive, playing = false, false
		for _, B in pairs(set) do
			if not muted and (B.target > 0 or B.w > 0) then
				alive = true
			end
			if B.snd and B.snd.IsPlaying then
				playing = true
			end
		end
		if alive and not playing then
			for _, B in pairs(set) do
				if B.snd and B.snd.Parent then
					B.snd.TimePosition = 0
					B.snd.Volume = 0
					B.snd:Play()
				end
			end
		end
		for _, B in pairs(set) do
			local target = if muted then 0 else B.target
			if B.w < target then
				B.w = math.min(target, B.w + dt / fade)
			elseif B.w > target then
				B.w = math.max(target, B.w - dt / fade)
			end
			if B.w ~= target then
				moving = true
			end
			local s: Sound = B.snd
			if s and s.Parent then
				s.Volume = B.volume * eqPower(B.w)
				if not alive and s.IsPlaying then
					s:Stop()
				end
			end
		end
		return moving
	end
	for _, B in pairs(set) do
		local target = if muted then 0 else B.target
		local stepW = dt / fade
		if B.w < target then
			B.w = math.min(target, B.w + stepW)
		elseif B.w > target then
			B.w = math.max(target, B.w - stepW)
		end
		if B.w ~= target then
			moving = true
		end
		local s: Sound = B.snd
		if s and s.Parent then
			s.Volume = B.volume * eqPower(B.w)
			if B.w <= 0 then
				if s.IsPlaying then
					s:Stop()
				end
			elseif not s.IsPlaying then
				s:Play()
			end
		end
	end
	return moving
end
Audio._stepWeights = stepWeights

local function faderStep(dt: number)
	local busy = stepLoops(dt)
	if stepWeights(beds, dt, XFADE) then
		busy = true
	end
	if stepWeights(music, dt, MUSIC_FADE, true) then
		busy = true
	end
	if applyGroupVolumes(clock()) then
		busy = true
	end
	if not busy and faderConn then
		faderConn:Disconnect()
		faderConn = nil
	end
end
Audio._faderStep = faderStep

startFader = function()
	if not faderConn then
		faderConn = RunService.Heartbeat:Connect(faderStep)
	end
end

local function loopSound(name: string, def: any, parent: Instance): Sound
	local s = Instance.new("Sound")
	s.Name = "Loop_" .. name
	s.SoundId = def.id
	s.Looped = true
	s.Volume = 0
	s.PlaybackSpeed = def.pitch or 1
	s.SoundGroup = groups[groupOf(name, def)]
	s.Parent = parent
	return s
end

function Audio.Loop(name: string, level: number?, pitchMul: number?, fadeRate: number?)
	pcall(function()
		local lv = math.clamp(tonumber(level) or 0, 0, 2)
		local L = loops[name]
		if not L then
			if lv <= 0 then
				return
			end
			local def = resolve(name)
			local folder = ensureBus()
			if not def or not folder then
				return
			end
			L = { snd = loopSound(name, def, folder), cur = 0, target = 0, volume = def.volume, basePitch = def.pitch or 1,
				pitch = def.pitch or 1, pitchTarget = def.pitch or 1, rate = 4 }
			loops[name] = L
		end
		L.target = lv
		L.pitchTarget = L.basePitch * (tonumber(pitchMul) or 1)
		L.rate = tonumber(fadeRate) or 4
		if lv > 0 then
			startFader()
		end
	end)
end

function Audio.StopLoops()
	for name in pairs(loops) do
		Audio.Loop(name, 0)
	end
end

----------------------------------------------------------------------------
-- beds: targets { [slot] = weight }; at most MAX_BEDS audible at once
----------------------------------------------------------------------------
local function bedEntry(set: { [string]: any }, name: string): any
	local B = set[name]
	local def = resolve(name)
	if not def then
		return nil
	end
	if B and B.id == def.id then
		return B
	end
	local folder = ensureBus()
	if not folder then
		return nil
	end
	if B and B.snd then
		B.snd:Destroy() -- id changed at runtime: rebuild
	end
	B = { snd = loopSound(name, def, folder), w = if B then B.w else 0, target = 0, volume = def.volume, id = def.id }
	B.snd.PlaybackSpeed = def.pitch or 1
	set[name] = B
	return B
end

local function setBedTargets(targets: { [string]: number })
	for name, B in pairs(beds) do
		B.target = 0
	end
	for name, w in pairs(targets) do
		if w > 0.001 then
			local B = bedEntry(beds, name)
			if B then
				B.target = math.clamp(w, 0, 1)
			end
		end
	end
	-- voice cap: keep the MAX_BEDS beds with the highest (target, current) weight audible
	local live = {}
	for name, B in pairs(beds) do
		if B.w > 0 or B.target > 0 then
			table.insert(live, { name = name, k = B.target * 10 + B.w })
		end
	end
	if #live > MAX_BEDS then
		table.sort(live, function(a, b)
			return a.k > b.k
		end)
		for i = MAX_BEDS + 1, #live do
			local B = beds[live[i].name]
			B.w, B.target = 0, 0
			if B.snd then
				B.snd.Volume = 0
				if B.snd.IsPlaying then
					B.snd:Stop()
				end
			end
		end
	end
	startFader()
end
Audio._setBedTargets = setBedTargets
Audio._beds = beds

local function bedOf(b: number): string
	return BIOME_BED[((b - 1) % #BIOME_BED) + 1]
end

-- scope: weights of the camera's biome and its neighbour near a border (pure; tested headless)
local function scopeWeights(z: number, fallbackB: number?): { [string]: number }
	local out: { [string]: number } = {}
	local L = Config and Config.Layout
	local nB = (Config and Config.Biomes and #Config.Biomes) or #BIOME_BED
	local b0 = Config and Config.BiomeAt and Config.BiomeAt(z)
	if not b0 or not L or not L.BiomeLen then
		if fallbackB then
			out[bedOf(fallbackB)] = 1
		end
		return out
	end
	if fallbackB and math.abs(b0 - fallbackB) > 1 then
		out[bedOf(fallbackB)] = 1
		return out
	end
	local near = (L.LaneStart or 0) - (b0 - 1) * L.BiomeLen
	local u = math.clamp((near - z) / L.BiomeLen, 0, 1)
	local nb, wn = nil, 0
	if u < EDGE and b0 > 1 then
		nb, wn = b0 - 1, 0.5 * (1 - u / EDGE)
	elseif u > 1 - EDGE and b0 < nB then
		nb, wn = b0 + 1, 0.5 * (1 - (1 - u) / EDGE)
	end
	local a = bedOf(b0)
	out[a] = 1 - wn
	if nb and wn > 0 then
		local bn = bedOf(nb)
		out[bn] = (out[bn] or 0) + wn
	end
	return out
end
Audio._scopeWeights = scopeWeights

-- lobby: the lane-head meadow bed blends in (up to 50 %) as the listener walks to the snipe ledge
local function lobbyWeights(pos: Vector3): { [string]: number }
	local L = Config and Config.Layout
	local half = (L and L.LaneHalf) or 40
	local head = (L and L.LaneStart) or 0
	local dx = math.max(math.abs(pos.X) - half, 0)
	local dz = math.max(pos.Z - head, 0)
	local d = math.sqrt(dx * dx + dz * dz)
	local wl = 0.5 * math.clamp((70 - d) / 60, 0, 1)
	local out = { amb_lobby = 1 - wl }
	if wl > 0 then
		out.amb_meadow = wl
	end
	return out
end
Audio._lobbyWeights = lobbyWeights

local function sameTargets(a: { [string]: number }?, b: { [string]: number }): boolean
	if not a then
		return false
	end
	for k, v in pairs(b) do
		if math.abs((a[k] or 0) - v) > 0.02 then
			return false
		end
	end
	for k, v in pairs(a) do
		if b[k] == nil and v > 0.02 then
			return false
		end
	end
	return true
end

----------------------------------------------------------------------------
-- music stems: lobby theme + hunt layer (started together so they stay in sync)
----------------------------------------------------------------------------
local function updateMusic()
	local any = false
	for name in pairs(musicWant) do
		if resolve(name) then
			any = true
		end
	end
	if not any then
		return
	end
	for name, want in pairs(musicWant) do
		local M = bedEntry(music, name)
		if M then
			M.target = want
		end
	end
	startFader() -- stepWeights(sync) starts all stems together and keeps silent ones running

end

----------------------------------------------------------------------------
-- area state: SetBiome (scope) / lobby
----------------------------------------------------------------------------
local scopeBiome: number? = nil
local lastTargets: { [string]: number }? = nil
local sweetNext = 0
local tierMod: any = nil
local tierTried = 0

local function fxTier(): string
	if tierMod == nil and clock() - tierTried > 5 then
		tierTried = clock()
		pcall(function()
			local m = script.Parent:FindFirstChild("FxTier")
			if m then
				tierMod = require(m)
			end
		end)
	end
	local t = "FULL"
	if type(tierMod) == "table" then
		pcall(function()
			local v = if type(tierMod.Get) == "function" then tierMod.Get() else tierMod.Tier
			if v == "FULL" or v == "LITE" or v == "OFF" then
				t = v
			end
		end)
	end
	return t
end

local function listenerPos(): Vector3?
	local cam = workspace.CurrentCamera
	if scopeBiome == nil then
		local plr = Players.LocalPlayer
		local ch = plr and plr.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			return hrp.Position
		end
	end
	return cam and cam.CFrame.Position
end

local function refreshBeds()
	local pos = listenerPos()
	local t
	if scopeBiome then
		t = scopeWeights(if pos then pos.Z else math.huge, scopeBiome)
	else
		t = if pos then lobbyWeights(pos) else { amb_lobby = 1 }
	end
	if not sameTargets(lastTargets, t) then
		lastTargets = t
		setBedTargets(t)
	end
end

function Audio.SetBiome(biome: number?)
	pcall(function()
		local b = tonumber(biome)
		if b == scopeBiome then
			return
		end
		local wasScope = scopeBiome ~= nil
		scopeBiome = b
		lastTargets = nil
		refreshBeds()
		-- two separate songs: swap them. Config.MusicLayers = true plays them together (stems of ONE song).
		local ids = type(Config) == "table" and Config.SoundIds
		local swap = b ~= nil and type(ids) == "table" and ids.music_hunt ~= nil and Config.MusicLayers ~= true
		musicWant.music_lobby = if swap then 0 else 1
		musicWant.music_hunt = if b then 1 else 0
		updateMusic()
		if wasScope ~= (b ~= nil) then
			sweetNext = clock() + rng:NextNumber(2, 5) -- new area: first sweetener soon
		end
	end)
end
Audio.Ambient = Audio.SetBiome

----------------------------------------------------------------------------
-- sweeteners (max 1 at a time, positioned 20-40 studs from the camera)
----------------------------------------------------------------------------
local sweetPart: Part? = nil
local sweetSnd: Sound? = nil

local function playEmitter(s: Sound, def: any, pitch: number, vol: number)
	if s.SoundId ~= def.id then
		s.SoundId = def.id
	end
	local hasSeq = def.seq and not def.override and #def.seq > 0
	s.Volume = math.clamp(def.volume * vol, 0, 3)
	s.PlaybackSpeed = math.clamp(pitch * (if hasSeq then def.seq[1] else 1), 0.05, 10)
	s.TimePosition = 0
	s:Play()
	if hasSeq and #def.seq > 1 then
		local seq, step = def.seq, def.step or 0.07
		task.spawn(function()
			for k = 2, #seq do
				task.wait(step)
				if muted then
					return
				end
				pcall(function()
					s.PlaybackSpeed = math.clamp(pitch * seq[k], 0.05, 10)
					s.TimePosition = 0
					s:Play()
				end)
			end
		end)
	end
end

local function fireSweetener()
	local area = scopeBiome or 0
	local set = SWEET[area] or SWEET[((area - 1) % 18) + 1]
	if not set or #set == 0 then
		return
	end
	local name = set[rng:NextInteger(1, #set)]
	local def = resolveChain(name)
	if not def or def.loop then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if not sweetPart or not sweetPart.Parent then
		sweetPart = emitterPart("Sweetener")
		local s = Instance.new("Sound")
		s.Name = "Sweetener"
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 25
		s.RollOffMaxDistance = 150
		s.SoundGroup = groups.Ambience
		s.Parent = sweetPart
		sweetSnd = s
	end
	local s = sweetSnd :: Sound
	if s.IsPlaying then
		return
	end
	local a = rng:NextNumber(0, math.pi * 2)
	local r = rng:NextNumber(20, 40)
	local p = cam.CFrame.Position + Vector3.new(math.cos(a) * r, rng:NextNumber(0, 10), math.sin(a) * r);
	(sweetPart :: Part).CFrame = CFrame.new(p)
	local j = def.jitter or 0.04
	playEmitter(s, def, (def.pitch or 1) * rng:NextNumber(0.92, 1.08) * rng:NextNumber(1 - j, 1 + j), rng:NextNumber(0.8, 1.2))
end

----------------------------------------------------------------------------
-- positional one-shots (PlayAt)
----------------------------------------------------------------------------
local posPool: { { part: Part, snd: Sound } } = {}
local posI = 0

function Audio.PlayAt(name: string, pos: Vector3, pitchMul: number?, volMul: number?)
	pcall(function()
		if muted or typeof(pos) ~= "Vector3" then
			return
		end
		local def = resolveChain(tostring(name))
		if not def or def.loop then
			return
		end
		local now = clock()
		local key = "@" .. tostring(name)
		local gap = def.gap or DEFAULT_GAP
		if gap > 0 and now - (lastPlay[key] or -1) < gap then
			return
		end
		lastPlay[key] = now
		if AUTO_DUCK[name] then
			Audio.Duck(AUTO_DUCK[name])
		end
		ensureBus()
		if #posPool < POS_POOL then
			local p = emitterPart("OneShot" .. (#posPool + 1))
			local s = Instance.new("Sound")
			s.Name = "OneShot"
			s.RollOffMode = Enum.RollOffMode.InverseTapered
			s.RollOffMinDistance = SPOT_MIN
			s.RollOffMaxDistance = 120
			s.Parent = p
			table.insert(posPool, { part = p, snd = s })
		end
		posI = posI % #posPool + 1
		local v = posPool[posI]
		v.snd.SoundGroup = groups[groupOf(tostring(name), def)]
		v.part.CFrame = CFrame.new(pos)
		local j = def.jitter or 0.04
		playEmitter(v.snd, def, (def.pitch or 1) * (tonumber(pitchMul) or 1) * rng:NextNumber(1 - j, 1 + j), tonumber(volMul) or 1)
	end)
end

----------------------------------------------------------------------------
-- spot emitters: sources registry + 6 pooled looped voices, reassigned to the nearest every 0.5 s
----------------------------------------------------------------------------
local spots: { [any]: { slot: string, where: any, on: boolean } } = {}
local spotVoices: { { part: Part, snd: Sound, key: any, id: string? } } = {}

local function wherePos(w: any): Vector3?
	local t = typeof(w)
	if t == "Vector3" then
		return w
	elseif t == "Instance" then
		if not w.Parent then
			return nil
		end
		if w:IsA("BasePart") then
			return w.Position
		elseif w:IsA("Attachment") then
			return w.WorldPosition
		elseif w:IsA("Model") then
			return w:GetPivot().Position
		end
	end
	return nil
end

function Audio.AddSpot(key: any, slot: string, where: any)
	if key == nil or type(slot) ~= "string" then
		return
	end
	spots[key] = { slot = slot, where = where, on = true }
end

function Audio.RemoveSpot(key: any)
	if key ~= nil then
		spots[key] = nil
	end
end

function Audio.SetSpotOn(key: any, on: boolean)
	local s = key ~= nil and spots[key]
	if s then
		s.on = on ~= false
	end
end

local function tagSpot(inst: Instance)
	local slot = inst:GetAttribute("SFMSound")
	if type(slot) == "string" then
		spots[inst] = { slot = slot, where = inst, on = inst:GetAttribute("SFMSoundOn") ~= false, tagged = true } :: any
	end
end

-- choose the nearest audible spots (pure-ish; tested headless)
local function pickSpots(lpos: Vector3, n: number): { any }
	local cand = {}
	if n <= 0 then
		return cand
	end
	for key, sp in pairs(spots) do
		local on = sp.on
		if (sp :: any).tagged and typeof(key) == "Instance" then
			on = key:GetAttribute("SFMSoundOn") ~= false
		end
		if on then
			local p = wherePos(sp.where)
			if p then
				local d = (p - lpos).Magnitude
				if d <= SPOT_MAX + 5 then
					local def = resolve(sp.slot)
					if def and def.loop then
						table.insert(cand, { key = key, d = d, pos = p, def = def, slot = sp.slot })
					end
				end
			elseif typeof(sp.where) == "Instance" and not (sp.where :: Instance).Parent then
				spots[key] = nil -- source destroyed
			end
		end
	end
	table.sort(cand, function(a, b)
		return a.d < b.d
	end)
	while #cand > n do
		table.remove(cand)
	end
	return cand
end
Audio._pickSpots = pickSpots
Audio._spots = spots

local function updateSpots(nVoices: number)
	local cam = workspace.CurrentCamera
	local lpos = if cam then cam.CFrame.Position else nil
	local want = if lpos and not muted then pickSpots(lpos, nVoices) else {}
	local byKey = {}
	for _, c in ipairs(want) do
		byKey[c.key] = c
	end
	-- release voices whose source is no longer wanted
	for _, v in ipairs(spotVoices) do
		if v.key ~= nil and not byKey[v.key] then
			v.key = nil
			v.snd.Volume = 0
			if v.snd.IsPlaying then
				v.snd:Stop()
			end
		end
	end
	-- keep / assign
	for _, c in ipairs(want) do
		local voice = nil
		for _, v in ipairs(spotVoices) do
			if v.key == c.key then
				voice = v
				break
			end
		end
		if not voice then
			for _, v in ipairs(spotVoices) do
				if v.key == nil then
					voice = v
					break
				end
			end
		end
		if not voice and #spotVoices < SPOT_VOICES.FULL then
			ensureBus()
			local p = emitterPart("Spot" .. (#spotVoices + 1))
			local s = Instance.new("Sound")
			s.Name = "Spot"
			s.Looped = true
			s.RollOffMode = Enum.RollOffMode.InverseTapered
			s.RollOffMinDistance = SPOT_MIN
			s.RollOffMaxDistance = SPOT_MAX
			s.SoundGroup = groups.Ambience
			s.Parent = p
			voice = { part = p, snd = s, key = nil, id = nil }
			table.insert(spotVoices, voice)
		end
		if voice then
			voice.key = c.key
			voice.part.CFrame = CFrame.new(c.pos)
			if voice.id ~= c.def.id then
				voice.id = c.def.id
				voice.snd.SoundId = c.def.id
			end
			voice.snd.PlaybackSpeed = c.def.pitch or 1
			voice.snd.Volume = c.def.volume
			if not voice.snd.IsPlaying then
				voice.snd.TimePosition = rng:NextNumber(0, 2) -- de-phase identical loops
				voice.snd:Play()
			end
		end
	end
end
Audio._updateSpots = updateSpots
Audio._spotVoices = spotVoices

----------------------------------------------------------------------------
-- ambience timer (4 Hz): bed blend, sweeteners, spots, lucky weather
----------------------------------------------------------------------------
local function luckActive(): boolean
	local m = tonumber(ReplicatedStorage:GetAttribute("SFM_ServerLuck")) or 1
	local e = tonumber(ReplicatedStorage:GetAttribute("SFM_ServerLuckEnd")) or 0
	if m <= 1 then
		return false
	end
	local now = os.time()
	pcall(function()
		now = workspace:GetServerTimeNow()
	end)
	return e > now
end

local tickN = 0
local function timerTick()
	tickN += 1
	local tier = fxTier()
	refreshBeds()
	if tickN % 2 == 0 then
		updateSpots(SPOT_VOICES[tier] or 0)
	end
	if tickN % 4 == 0 then
		Audio.Loop("weather_lucky", if luckActive() then 1 else 0, nil, 1)
	end
	local now = clock()
	if tier ~= "OFF" and not muted and now >= sweetNext then
		pcall(fireSweetener)
		sweetNext = now + (if tier == "LITE" then rng:NextNumber(8, 20) else rng:NextNumber(4, 12))
	end
end
Audio._timerTick = timerTick

function Audio.Init()
	if inited then
		return
	end
	inited = true
	ensureBus()
	ensureEmitFolder()
	pcall(function()
		for _, inst in ipairs(CollectionService:GetTagged("SFMAudioSpot")) do
			tagSpot(inst)
		end
		CollectionService:GetInstanceAddedSignal("SFMAudioSpot"):Connect(tagSpot)
		CollectionService:GetInstanceRemovedSignal("SFMAudioSpot"):Connect(function(inst)
			spots[inst] = nil
		end)
	end)
	musicWant.music_lobby = 1
	pcall(updateMusic)
	sweetNext = clock() + rng:NextNumber(3, 6)
	task.spawn(function()
		while true do
			pcall(timerTick)
			task.wait(TICK)
		end
	end)
end

----------------------------------------------------------------------------
-- mute + sliders
----------------------------------------------------------------------------
local function restartIfWanted()
	startFader()
	if not muted then
		pcall(updateMusic)
	end
end

function Audio.SetMuted(on: boolean)
	muted = on == true
	pcall(function()
		ensureBus()
		applyGroupVolumes(clock())
		local plr = Players.LocalPlayer
		if plr then
			plr:SetAttribute("SFMSoundOff", muted)
		end
		if muted then
			for _, v in ipairs(spotVoices) do
				v.key = nil
				if v.snd.IsPlaying then
					v.snd:Stop()
				end
			end
			if sweetSnd and sweetSnd.IsPlaying then
				sweetSnd:Stop()
			end
		end
		restartIfWanted() -- fader fades beds/loops/music out (muted) or back in
	end)
end

function Audio.IsMuted(): boolean
	return muted
end

function Audio.SetVolume(kind: string, v: number)
	pcall(function()
		local k = if string.lower(tostring(kind)) == "music" then "Music" else "SFX"
		userVol[k] = math.clamp(tonumber(v) or 1, 0, 1)
		applyGroupVolumes(clock())
		local plr = Players.LocalPlayer
		if plr then
			plr:SetAttribute(if k == "Music" then "SFMMusicVol" else "SFMSfxVol", userVol[k])
		end
	end)
end

function Audio.GetVolume(kind: string): number
	return if string.lower(tostring(kind)) == "music" then userVol.Music else userVol.SFX
end

pcall(function()
	local plr = Players.LocalPlayer
	if plr then
		if plr:GetAttribute("SFMSoundOff") == true then
			muted = true
		end
		local mv, sv = tonumber(plr:GetAttribute("SFMMusicVol")), tonumber(plr:GetAttribute("SFMSfxVol"))
		if mv then
			userVol.Music = math.clamp(mv, 0, 1)
		end
		if sv then
			userVol.SFX = math.clamp(sv, 0, 1)
		end
	end
end)

return Audio
