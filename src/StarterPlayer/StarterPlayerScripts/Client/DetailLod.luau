-- Snipe for Monsters :: v18 small world detail by distance. The server puts tufts, flowers, pebbles, cliff blocks and
-- small zone props into folders tagged "SFMDetail" (attributes Center: Vector3, Reach: studs, optional). This module
-- takes a folder out of the world (local Parent = nil) while the camera is further than its reach, and puts it back
-- when the camera comes near. Looks only: nothing in these folders collides or is queried by the game.
-- FxTier: FULL = full reach, LITE = 60 %, OFF = 30 %.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local FxTier = require(script.Parent:WaitForChild("FxTier"))

local DetailLod = {}
local TAG = "SFMDetail"
local DEFAULT_REACH = 260
local SCALE = { FULL = 1, LITE = 0.6, OFF = 0.3 }
local TICK = 0.2 -- seconds between distance checks
local PER_FRAME = 2 -- folders moved per frame (no hitch when the scope camera flies down the lane)

type Rec = { inst: Instance, home: Instance, center: Vector3, reach: number, shown: boolean, want: boolean }
local recs: { [Instance]: Rec } = {}
local queue: { Rec } = {}

-- true = show. 8 % hysteresis so a folder on the border does not flip back and forth
function DetailLod.Wants(shown: boolean, dist: number, reach: number, scale: number): boolean
	local lim = reach * scale
	return dist < (if shown then lim * 1.08 else lim)
end

local function add(inst: Instance)
	local c, home = inst:GetAttribute("Center"), inst.Parent
	if recs[inst] or typeof(c) ~= "Vector3" or not home then
		return
	end
	local reach = inst:GetAttribute("Reach")
	recs[inst] = { inst = inst, home = home, center = c, reach = if type(reach) == "number" and reach > 0 then reach else DEFAULT_REACH, shown = true, want = true }
end

local function scan()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local p, scale = cam.CFrame.Position, SCALE[FxTier.Get()] or 1
	for inst, rec in pairs(recs) do
		if not rec.home:IsDescendantOf(workspace) then
			recs[inst] = nil -- its plot / zone was rebuilt
		else
			local want = DetailLod.Wants(rec.want, (rec.center - p).Magnitude, rec.reach, scale)
			if want ~= rec.want then
				rec.want = want
				table.insert(queue, rec)
			end
		end
	end
end

function DetailLod.Init()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	for _, inst in ipairs(CollectionService:GetTagged(TAG)) do
		add(inst)
	end
	local t = 0
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		if t >= TICK then
			t = 0
			scan()
		end
		local moved = 0
		while moved < PER_FRAME and #queue > 0 do
			local rec = table.remove(queue) :: Rec
			if rec.shown ~= rec.want and recs[rec.inst] == rec then
				rec.shown = rec.want
				pcall(function()
					rec.inst.Parent = if rec.want then rec.home else nil
				end)
				moved += 1
			end
		end
	end)
end

return DetailLod
