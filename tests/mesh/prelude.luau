-- v12 mesh tests: services, instance tree (ReplicatedStorage.Shared / MonsterMeshes, client folder), require shim
local Sig = { Connect = function() return { Disconnect = function() end } end }
HB = nil
Vector3.one = Vector3.new(1, 1, 1)
Vector3.xAxis, Vector3.yAxis, Vector3.zAxis = Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, 0, 1)
local function mk(cn, name, parent)
  local o = Instance.new(cn)
  o._p.Name = name
  if parent then o.Parent = parent end
  return o
end
game._p.GetService = function(_, n) return SVC[n] end
workspace._p.BulkMoveTo = function(_, parts, cfs) for i, p in ipairs(parts) do p._p.CFrame = cfs[i] end end
workspace._p.FindFirstChild = nil

local cam = Instance.new("Camera")
cam._p.CFrame = CFrame.lookAt(Vector3.new(0, 13, -3), Vector3.new(0, 0, -60))
cam._p.FieldOfView = 30
cam._p.ViewportSize = Vector2.new(1280, 720)
cam._p.WorldToViewportPoint = function(self, p)
  local cf = self._p.CFrame
  local l = cf:PointToObjectSpace(p)
  local z = -l.Z
  local t = math.tan(math.rad(self._p.FieldOfView) / 2)
  local sx = 640 + (l.X / (z * t)) * 360
  local sy = 360 - (l.Y / (z * t)) * 360
  return Vector3.new(sx, sy, z), z > 0 and sx >= 0 and sx <= 1280 and sy >= 0 and sy <= 720
end
workspace._p.CurrentCamera = cam

RS = mk("ReplicatedStorage", "ReplicatedStorage", game)
SHARED = mk("Folder", "Shared", RS)
MESHFOLDER = mk("Folder", "MonsterMeshes", RS)
GUNFOLDER = mk("Folder", "GunMeshes", RS)
DUMMYFOLDER = mk("Folder", "DummyMeshes", RS)
CLIENT = mk("Folder", "Client", nil)
UI = mk("Folder", "UI", CLIENT)
TAGS = {}
SVC = {
  Players = { LocalPlayer = {} },
  RunService = { Heartbeat = { Connect = function(_, f) HB = f return {} end }, RenderStepped = Sig, IsServer = function() return false end },
  CollectionService = {
    AddTag = function(_, inst, tag) TAGS[inst] = tag end,
    GetTagged = function() return {} end,
    GetInstanceAddedSignal = function() return Sig end,
    GetInstanceRemovedSignal = function() return Sig end,
  },
  ReplicatedStorage = RS,
}
SPAWN_CB, REMOVE_CB = nil, nil

-- modules: MODSRC[name] = { folder, fn(script) }; require(ModuleScript) runs it once
MODSRC = {}
local loaded = {}
local scripts = {}
function DEFMOD(name, folder, fn)
  local ms = mk("ModuleScript", name, folder)
  scripts[name] = ms
  MODSRC[ms] = fn
end
require = function(ms)
  assert(type(ms) == "table" and MODSRC[ms], "require: unknown module " .. tostring(ms))
  if loaded[ms] == nil then
    loaded[ms] = MODSRC[ms](ms)
  end
  return loaded[ms]
end
function MOD(name) return require(scripts[name]) end
