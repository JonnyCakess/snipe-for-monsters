-- stubs + helpers shared by test_gundrop.luau and research/renderer/gundrop/record.luau
Client = Instance.new("Folder")
Client.Name = "Client"
MODULE(SHARED, "Config", "Config")
MODULE(SHARED, "GearMeshes", "GearMeshes")
MODULE(SHARED, "ModelKit", "ModelKit")
STUB(SHARED, "Net", { Get = function(name) local r = Instance.new("RemoteFunction") r.Name = name return r end })
GUN = 1
STUB(Client, "Store", { Changed = NEW_SIGNAL(), Get = function() return { range = 1e12, gun = GUN } end, AddRange = function() end })
SOUNDS, LOOPS = {}, {}
STUB(Client, "Effects", setmetatable({ SoundBank = {}, Sound = function(n) table.insert(SOUNDS, { n, FAKE_T }) end,
	Loop = function(n, l) LOOPS[n] = l end, PlayAt = function(n) table.insert(SOUNDS, { "@" .. n, FAKE_T }) end,
	DownArrow = function() return Instance.new("BillboardGui") end }, { __index = function() return function() end end }))
STUB(Client, "WildRenderer", { GetFolder = function() return nil end, Get = function() end, Remove = function() end, SetMode = function() end, SetTutorialArrows = function() end })
binds, UIMODE = {}, "base"
STUB(Client, "UI", { Bind = function(n, f) binds[n] = f end, SetMode = function(m) UIMODE = m end, IsBusy = function() return false end })
STUB(Client, "BulletCam", { Abort = function() end, Active = function() return false end })
STUB(Client, "Grade", {})
MODULE(Client, "FxTier", "FxTier")
MODULE(Client, "GunDrop", "GunDrop")
MODULE(Client, "ModeController", "ModeController")
Config = require(SHARED.Config)
MK = require(SHARED.ModelKit)
do
	local build = MK.BuildBlaster
	MK.BuildBlaster = function(g) return RECORD(build(g)) end
end
FxTier = require(Client.FxTier)
FxTier.Set("Full")
GD = require(Client.GunDrop)
MC = require(Client.ModeController)

function GIVE(player, char, gun) -- like GameService.giveBlaster
	local bag = player.Backpack
	local equipped = char:FindFirstChild("Blaster")
	if equipped then
		char:FindFirstChildOfClass("Humanoid"):UnequipTools()
	end
	if bag:FindFirstChild("Blaster") then bag.Blaster:Destroy() end
	local tool = MK.BuildBlaster(gun)
	tool.Parent = bag
	if equipped then char:FindFirstChildOfClass("Humanoid"):EquipTool(tool) end
end
function SPAWN(kind, x, z, yaw, scale)
	local char, hum, root = MAKE_CHAR(kind, scale)
	local up = if kind == "R15" then hum.HipHeight + root.Size.Y / 2 else 3
	root.CFrame = CFrame.new(x or 0, 12 + up, z or 4) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	char.Parent = workspace
	CHARS[char] = true
	return char, hum, root
end
