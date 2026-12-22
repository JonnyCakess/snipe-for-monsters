-- Snipe for Monsters :: cheap pen monsters far away (v16, client only). Six full pens are 108 monsters, all of them
-- closer than the 250 studs at which the engine itself starts to simplify meshes. Two times a second this
--   * shows the low-triangle version (MonsterMeshes "Far", only in packs made with FAR=...) of every pet that is small
--     on screen, or not among the FULL_MAX nearest ones,
--   * switches particles, lights and shadows of pets beyond FX_DIST / SHADOW_DIST off.
-- The server owns and moves the models; only looks are changed here. Two limits everywhere, so nothing flickers.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PenLod = {}
local EVERY = 0.5
local FULL_MAX = 30 -- full meshes at once
local ALWAYS_FULL = 55 -- studs
local SMALL = 0.06 -- part of the screen height
local FX_DIST, SHADOW_DIST = 110, 130
local SLACK = 1.12

local recs: { [Instance]: any } = {}
local stats = { pets = 0, low = 0 }
local MM: any = nil

local function record(model: Instance): any
	local root = (model :: Model).PrimaryPart
	if not root then
		return nil -- not completely replicated yet
	end
	local r: any = { root = root, h = tonumber(model:GetAttribute("MeshH")) or 7, rig = MM.FarRig(model), fx = {}, casters = {}, fxOn = true, shadow = true }
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Light") then
			table.insert(r.fx, d)
		elseif d:IsA("BasePart") and d.CastShadow and d.Transparency < 0.99 then
			table.insert(r.casters, d)
		end
	end
	return r
end

function PenLod.Step()
	local cam = workspace.CurrentCamera
	local plots = workspace:FindFirstChild("Plots")
	if not cam or not plots then
		return
	end
	local pos = cam.CFrame.Position
	local tan = math.tan(math.rad(cam.FieldOfView) / 2)
	local list = {}
	for _, plot in ipairs(plots:GetChildren()) do
		local pen = plot:FindFirstChild("PenMonsters")
		for _, m in ipairs(if pen then pen:GetChildren() else {}) do
			local r = recs[m]
			if not r then
				-- (a model that is still arriving is read again next time)
				r = if m:IsA("Model") and #m:GetChildren() >= (m:GetAttribute("PartCount") or 1) - 1 then record(m) else nil
				recs[m] = r
			end
			if r then
				r.d = (r.root.Position - pos).Magnitude
				table.insert(list, r)
			end
		end
	end
	for m in pairs(recs) do
		if not m.Parent then -- (a hatch scene takes the pets out of the world for a while: they keep their record)
			recs[m] = nil
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	stats.pets, stats.low = #list, 0
	for i, r in ipairs(list) do
		local fx = r.d < FX_DIST * (if r.fxOn then SLACK else 1)
		if fx ~= r.fxOn then
			r.fxOn = fx
			for _, x in ipairs(r.fx) do
				x.Enabled = fx
			end
		end
		local shadow = r.d < SHADOW_DIST * (if r.shadow then SLACK else 1)
		if shadow ~= r.shadow then
			r.shadow = shadow
			for _, p in ipairs(r.casters) do
				p.CastShadow = shadow
			end
		end
		if r.rig then
			local on = r.rig.on
			local k = if on then 1 else SLACK -- (stays full a little longer than it takes to become full)
			local frac = r.h / (2 * math.max(r.d, 1) * tan)
			local low = r.d > ALWAYS_FULL * k and (frac < SMALL / k or i > FULL_MAX * k)
			MM.ShowFar(r.rig, low)
			if low then
				stats.low += 1
			end
		end
	end
end

function PenLod.Stats(): any
	return stats
end

function PenLod.Init()
	MM = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MonsterMeshes"))
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= EVERY then
			acc = 0
			local ok, err = pcall(PenLod.Step)
			if not ok then
				warn("[PenLod]", err)
				acc = -10
			end
		end
	end)
end

return PenLod
