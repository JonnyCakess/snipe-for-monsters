print("#INIT", ok, err)
do -- maths the base mock lacks
  local Cm = getmetatable(CFrame.new())
  Cm.__sub = function(a, v) return a + (-v) end
  local V0 = Vector3.new
  CFrame.fromAxisAngle = function(ax, t)
    local c, s, k = math.cos(t), math.sin(t), 1 - math.cos(t)
    local x, y, z = ax.X, ax.Y, ax.Z
    return CFrame.fromMatrix(V0(0,0,0), V0(c+x*x*k, y*x*k+z*s, z*x*k-y*s), V0(x*y*k-z*s, c+y*y*k, z*y*k+x*s), V0(x*z*k+y*s, y*z*k-x*s, c+z*z*k))
  end
end
VT = 1000 -- virtual clock only: mock vectors are far slower than Roblox's, so real time must not drive the throttle
TOS = { clock = function() return VT end, time = function() return VT end }
CAM = { CFrame = CFrame.new() }
MOVES, CALLS, SLOW, WARNS = {}, 0, 0, 0
warn = function(...) WARNS += 1 print("WARN", ...) end
TWS = { CurrentCamera = CAM, GlobalWind = Vector3.new(0,0,0),
  FindFirstChild = function() return nil end,
  GetServerTimeNow = function() return VT end,
  BulkMoveTo = function(_, ps, cfs)
    assert(#ps == #cfs)
    CALLS += 1
    VT += SLOW
    for i, p in ipairs(ps) do assert(cfs[i].p.X == cfs[i].p.X, "NaN") p.CFrame = cfs[i] MOVES[p] = true end
  end }
TTASK = { spawn = function() end, defer = function(f) f() end, wait = function() end, delay = function() end }
local function sig()
  local s = { fns = {} }
  s.Connect = function(_, f) s.fns[f] = true return { Disconnect = function() s.fns[f] = nil end } end
  s.Fire = function(_, ...) for f in pairs(table.clone(s.fns)) do f(...) end end
  s.Count = function() local n = 0 for _ in pairs(s.fns) do n += 1 end return n end
  return s
end
HB = sig()
RSATTR, RSSIG = {}, {}
local LP = { a = { PlotIndex = 1 } }
LP.GetAttribute = function(s, k) return s.a[k] end
LP.SetAttribute = function(s, k, v) s.a[k] = v end
LP.CharacterAdded = sig()
TAGSIG = {}
local CS0 = SVC.CollectionService
TSVC = {
  RunService = { Heartbeat = HB },
  Players = { LocalPlayer = LP, GetPlayers = function() return { LP } end, PlayerAdded = sig() },
  ReplicatedStorage = { WaitForChild = function() return nil end,
    GetAttribute = function(_, k) return RSATTR[k] end,
    GetAttributeChangedSignal = function(_, k) RSSIG[k] = RSSIG[k] or sig() return RSSIG[k] end },
  CollectionService = {
    GetTagged = CS0.GetTagged,
    HasTag = function(_, i, t) return AMB_TAGS[i] ~= nil and AMB_TAGS[i][t] == true end,
    GetInstanceAddedSignal = function(_, t) return sig() end,
    GetInstanceRemovedSignal = function(_, t) TAGSIG[t] = TAGSIG[t] or sig() return TAGSIG[t] end },
}
EMITS = {}
local new0 = Instance.new
Instance.new = function(cn)
  local o = new0(cn)
  if cn == "ParticleEmitter" then
    rawget(o, "_props").Emit = function(self, n) table.insert(EMITS, { name = self.Name, n = n, pos = rawget(self, "_parent").CFrame.p }) end
    EMITTERS = EMITTERS or {} table.insert(EMITTERS, o)
  end
  return o
end
-- the base mock lacks descendants / GetDescendants on folders and parts
do
  local kids
  local mt = getmetatable(new0("Folder"))
  local idx = mt.__index
  mt.__index = function(t, k)
    if k == "GetDescendants" then
      if not kids then
        kids = {}
        for _, c in ipairs(COUNTS.inst) do local p = rawget(c, "_parent") if p then kids[p] = kids[p] or {} table.insert(kids[p], c) end end
      end
      return function(self)
        local out = {}
        local function rec(n) for _, c in ipairs(kids[n] or {}) do table.insert(out, c) rec(c) end end
        rec(self) return out
      end
    end
    return idx(t, k)
  end
end
SOUNDS, GRADE, FLINCH, WILDS = {}, { n = 0 }, {}, {}
TMODS = {
  Config = MODS.Config,
  Effects = { PlayAt = function(n) SOUNDS[n] = (SOUNDS[n] or 0) + 1 end, Bullet = function() end },
  Grade = { Push = function(n) assert(n == "lucky") GRADE.n += 1 end, Pop = function() GRADE.n -= 1 end },
  WildRenderer = { Get = function(id) return WILDS[id] end, All = function() return WILDS end, Flinch = function(id, a) FLINCH[id] = a end },
}
TMOD = function(n) return assert(TMODS[n], n) end
script = { Parent = {} }
