-- Snipe for Monsters :: FX tier (v13, LIVING_WORLD.md "Quality scaling" decision). ONE source of truth for how much
-- optional eye candy the client may run: "FULL" / "LITE" / "OFF" (Get() returns these uppercase strings).
-- Mode (player setting, session attribute "SFMFxMode" on the LocalPlayer, like SFMSoundOff):
--   "Auto" (default): measured from OUR OWN frame time (rolling average of Heartbeat dt), not SavedQualityLevel
--                     (Roblox advises against scripting effects on it: it fights automatic quality scaling).
--                     FULL while the average frame is <= 1/45 s, LITE between, OFF when it stays > 1/24 s.
--                     Going down needs 3 s of slow frames, going up 8 s of fast ones (hysteresis, no flicker).
--   "Full" / "Lite" / "Off": forced by the player (e.g. an "Effects: AUTO/FULL/LITE/OFF" button in the Help panel).
-- API (any module, safe to call before Init):
--   FxTier.Get() -> "FULL" | "LITE" | "OFF"         current effective tier (UPPERCASE: Audio.luau contract)
--   FxTier.Scale() -> 1 | 0.5 | 0                   handy multiplier (emitter Rate, radii ...)
--   FxTier.Changed:Connect(fn(tier, mode))          fires when the effective tier changes
--   FxTier.Set(mode) / FxTier.GetMode() / FxTier.Cycle() -> new mode / FxTier.Label() -> "EFFECTS: AUTO (FULL)"
--   FxTier.FrameMs() -> rolling average frame time in ms
--   FxTier.Init()                                   starts the frame-time sampler (Main.client)
local FxTier = {}

local MODES = { "Auto", "Full", "Lite", "Off" }
local VALID = { Auto = true, Full = true, Lite = true, Off = true }
local ATTR = "SFMFxMode"

local FULL_DT = 1 / 45 -- average frame at or below this -> Full
local OFF_DT = 1 / 24 -- average frame above this (sustained) -> Off
local DOWN_HOLD = 3 -- seconds a worse tier must persist before we drop to it
local UP_HOLD = 8 -- seconds a better tier must persist before we climb back
local EMA_K = 1.2 -- EMA time constant (seconds)

local mode = "Auto"
local autoTier = "FULL"
local tier = "FULL"
local avgDt = 1 / 60
local pendingTier: string? = nil
local pendingFor = 0
local started = false

-- tiny signal (no BindableEvent: callbacks run synchronously, errors are isolated)
local listeners: { (string, string) -> () } = {}
FxTier.Changed = {
	Connect = function(_self, fn: (string, string) -> ())
		table.insert(listeners, fn)
		return {
			Disconnect = function()
				local i = table.find(listeners, fn)
				if i then
					table.remove(listeners, i)
				end
			end,
		}
	end,
}

local function fire()
	for _, fn in ipairs(table.clone(listeners)) do
		local ok, err = pcall(fn, tier, mode)
		if not ok then
			warn("[FxTier] listener error:", err)
		end
	end
end

local function recompute()
	local new = if mode == "Auto" then autoTier else string.upper(mode)
	if new ~= tier then
		tier = new
		fire()
	end
end

local RANK = { OFF = 0, LITE = 1, FULL = 2 }

-- one frame of the auto sampler (exported for tests as FxTier._Step)
local function step(dt: number)
	dt = math.clamp(dt, 0, 0.5)
	avgDt += (dt - avgDt) * math.clamp(dt / EMA_K, 0, 1)
	local want = if avgDt <= FULL_DT then "FULL" elseif avgDt > OFF_DT then "OFF" else "LITE"
	if want == autoTier then
		pendingTier, pendingFor = nil, 0
		return
	end
	if want ~= pendingTier then
		pendingTier, pendingFor = want, 0
	end
	pendingFor += dt
	local hold = if RANK[want] < RANK[autoTier] then DOWN_HOLD else UP_HOLD
	if pendingFor >= hold then
		-- climb one step at a time (Off -> Lite -> Full) so a short good patch never jumps straight to Full
		if RANK[want] > RANK[autoTier] then
			want = if autoTier == "OFF" then "LITE" else "FULL"
		end
		autoTier = want
		pendingTier, pendingFor = nil, 0
		recompute()
	end
end
FxTier._Step = step

function FxTier.Get(): string
	return tier
end

function FxTier.Scale(): number
	return if tier == "FULL" then 1 elseif tier == "LITE" then 0.5 else 0
end

function FxTier.GetMode(): string
	return mode
end

function FxTier.FrameMs(): number
	return avgDt * 1000
end

function FxTier.Set(m: string)
	if type(m) ~= "string" then
		return
	end
	-- accept any case ("full", "LITE")
	local fixed = string.upper(string.sub(m, 1, 1)) .. string.lower(string.sub(m, 2))
	if not VALID[fixed] then
		return
	end
	mode = fixed
	pcall(function()
		local plr = game:GetService("Players").LocalPlayer
		if plr then
			plr:SetAttribute(ATTR, mode)
		end
	end)
	-- a forced mode applies at once; back to Auto starts from the measured tier
	recompute()
end

function FxTier.Cycle(): string
	local i = table.find(MODES, mode) or 1
	FxTier.Set(MODES[i % #MODES + 1])
	return mode
end

function FxTier.Label(): string
	if mode == "Auto" then
		return "EFFECTS: AUTO (" .. tier .. ")"
	end
	return "EFFECTS: " .. string.upper(mode)
end

-- restore the session setting (survives a respawn / script reload)
pcall(function()
	local plr = game:GetService("Players").LocalPlayer
	local v = plr and plr:GetAttribute(ATTR)
	if type(v) == "string" and VALID[v] then
		mode = v
		tier = if mode == "Auto" then autoTier else string.upper(mode)
	end
end)

function FxTier.Init()
	if started then
		return
	end
	started = true
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		step(dt)
	end)
end

return FxTier
