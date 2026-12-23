-- Snipe for Monsters :: remotes. Server creates them; clients wait for them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

Net.Defs = {
	State = "RemoteEvent",      -- S->C  (snapshot: see SPEC.md "State snapshot")
	WildSpawn = "RemoteEvent",  -- S->C  ({ {id,s,b,seed,t0}, ... })  shared herd (v4): full list on join, singles to ALL on respawn
	WildRemove = "RemoteEvent", -- S->C ALL (id)  anyone captured it
	Notify = "RemoteEvent",     -- S->C  (text: string, color: Color3?)
	Announce = "RemoteEvent",   -- S->C ALL (text: string, color: Color3?, kind: string?)  server-wide banner (rare catch, event start)
	TrainHit = "RemoteEvent",   -- C->S  ()
	Shoot = "RemoteFunction",   -- C->S  (wildId: number) -> ShootResult
	Action = "RemoteFunction",  -- C->S  (name: string, arg: any) -> { ok: boolean, msg: string? }
	AdminRF = "RemoteFunction", -- C->S  (cmd: string, args: table?) -> { ok, msg, data }  admin menu; AdminService re-checks the caller
	AdminEvent = "RemoteEvent", -- S->C  admins only: ("log", line: string)  admin activity feed
	BossHit = "RemoteFunction", -- C->S  () -> { ok, dmg, crit, hp }  v23: one shot that hit the weekly boss (BossService)
	TagRF = "RemoteFunction",   -- C->S  ("show", tagId: string) -> { ok, msg }  v11: pick which owned tag is shown ("" = auto, "NONE" = hide)
}

local folder: Folder
if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes") :: Folder
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for name, class in pairs(Net.Defs) do
		if not folder:FindFirstChild(name) then
			local r = Instance.new(class)
			r.Name = name
			r.Parent = folder
		end
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

function Net.Get(name: string): any
	assert(Net.Defs[name], "Unknown remote " .. tostring(name))
	if RunService:IsServer() then
		return folder:FindFirstChild(name)
	end
	return folder:WaitForChild(name)
end

return Net
