-- Snipe for Monsters :: server entry point.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
require(Shared:WaitForChild("Net")) -- creates the remotes before anything else

local Server = script.Parent
local PlotService = require(Server:WaitForChild("PlotService"))
local DataService = require(Server:WaitForChild("DataService"))
local GameService = require(Server:WaitForChild("GameService"))
local _ = DataService -- required here so load order is explicit; GameService initialises it

-- v15: models imported with File > Import 3D, wherever they were left
pcall(function()
	require(Shared:WaitForChild("ModelImport")).Adopt()
end)

-- v12: 3D monster mesh packs (Config.MeshPackAssetIds) -> ReplicatedStorage.MonsterMeshes before any monster is built
pcall(function()
	require(Shared:WaitForChild("MonsterMeshes")).LoadPacks()
end)
-- same for the gun and dummy meshes
pcall(function()
	require(Shared:WaitForChild("GearMeshes")).LoadPacks()
end)

-- Build the static world (may yield). Never let a world-building error stop the game logic.
local ok, err = pcall(PlotService.Init)
if not ok then
	warn("[SFM] PlotService.Init failed: " .. tostring(err))
end

-- Starts data, remotes, income loop and handles players who joined while the world was building.
GameService.Init()

-- v23: weekly boss, friend bonus, "where do players quit" (each on its own: one that fails does not stop the others)
for _, name in ipairs({ "FriendService", "FunnelService", "BossService", "RewardService", "EventService", "MiniService" }) do
	local okS, errS = pcall(function()
		require(Server:WaitForChild(name)).Init()
	end)
	if not okS then
		warn("[SFM] " .. name .. ".Init failed: " .. tostring(errS))
	end
end

-- v10: admin menu backend (admin check, AdminRF commands, server luck, cross-server messages)
local okAdmin, errAdmin = pcall(function()
	require(Server:WaitForChild("AdminService")).Init()
end)
if not okAdmin then
	warn("[SFM] AdminService.Init failed: " .. tostring(errAdmin))
end
