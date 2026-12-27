-- Snipe for Monsters :: PROJECT TITAN. The thud and dust of a monster's feet, exactly when MonsterMotion / CreatureRig set them down.
-- Works with and without bones (both land on the same beat). Never more than RATE sounds a second, the near and heavy ones first.
-- Step(who, m, walked, surge, at, h, dist): who = any table of the monster (keeps its beat), at = ground under it, dist = from the camera
local Footfall = {}

local floor, clamp = math.floor, math.clamp
local RATE, FAR, DUST_FAR = 9, 100, 75
local left, last = RATE, 0

local Effects: any, Ambience: any = nil, nil
pcall(function()
	Effects = require(script.Parent:FindFirstChild("Effects") :: ModuleScript)
end)
task.spawn(function() -- (Ambience is big and may still be loading)
	pcall(function()
		Ambience = require(script.Parent:FindFirstChild("Ambience") :: ModuleScript)
	end)
end)

-- which step it is on: goes up by one whenever a foot (or both) comes down
function Footfall.Beat(m: any, walked: number, surge: number): number?
	local g = m.gait
	if g == "F" or g == "L" then
		return nil
	elseif g == "K" or g == "C" then
		return floor((walked + surge) / m.stride)
	elseif g == "T" then -- hind feet, front feet
		return floor(2 * (walked / m.stride + m.u0))
	end
	return floor(walked / m.stride + m.u0)
end

function Footfall.Step(who: any, m: any, walked: number, surge: number, at: Vector3, h: number, dist: number): boolean
	if dist > FAR then
		who.beat = nil
		return false
	end
	local b = Footfall.Beat(m, walked, surge)
	local was = who.beat
	who.beat = b
	if not b or not was or b <= was or b > was + 2 then
		return false
	end
	local now = os.clock()
	left = math.min(RATE, left + math.max(0, now - last) * RATE)
	last = now
	local heavy = clamp((h - 4) / 12, 0, 1) * (if m.gait == "S" then 1 elseif m.gait == "H" then 0.85 else 0.6)
	local near = 1 - dist / FAR
	-- the fewer sounds are left, the more a step must matter
	if left < 1 or heavy + near < 0.9 - 0.6 * left / RATE then
		return false
	end
	left -= 1
	if Effects then
		if h < 5 or m.gait == "C" then
			Effects.PlayAt("mon_patter", at, 1.25 - 0.04 * math.min(h, 10), 0.6 + 0.4 * near)
		else
			Effects.PlayAt(if heavy > 0.6 then "mon_stomp" else "mon_step", at, 1.15 - 0.45 * heavy, 0.45 + 0.55 * heavy)
		end
	end
	if Ambience and dist < DUST_FAR and heavy > 0.2 then
		Ambience.OnFootstep(at, nil, if heavy > 0.6 then 4 else 2)
	end
	return true
end

return Footfall
