-- one minute of play with all 144 wilds, driven like Roblox does it: input (shot) -> render step (camera, catch-up) ->
-- picture -> Heartbeat. Prints one line per shot + totals; run.py runs it with the old, the new and an "exact" renderer
-- and compares. VARIANT and FAR are set by run.py.
local realClock = os.clock
os = setmetatable({ clock = function() return SERVER_TIME end }, { __index = os })
local Config = MOD("Config")
Vector3.yAxis = Vector3.new(0, 1, 0)
local DT = 1 / 60
local BOUND = {}
SVC.RunService.BindToRenderStep = function(_, n, p, f) BOUND[n] = f end
Enum = setmetatable({ RenderPriority = { Camera = { Value = 200 } } }, { __index = getmetatable(Enum).__index })
SVC.ContentProvider = { PreloadAsync = function(_, l) PRELOADED = (PRELOADED or 0) + #l end }

for s = 1, #Config.Species do
  local m = Instance.new("Model") m.Name = string.format("S%03d_x", s)
  m:SetAttribute("Species", s)
  local b = Instance.new("MeshPart") b.Name = "Body" b.Size = Vector3.new(4, 6, 4.5) b.TextureID = "rbxassetid://1" b.Parent = m
  if FAR then local f = Instance.new("MeshPart") f.Name = "Far" f.Size = Vector3.new(4, 6, 4.5) f.TextureID = "rbxassetid://1" f.Parent = m end
  m.Parent = MESHFOLDER
end
MOD("MonsterBuilder").Build(1, 1)
SOLVE_FROM = function() end -- wilds have no joints

local W = {} -- property writes per name
do
  local mt = getmetatable(Instance.new("Part"))
  local old = mt.__newindex
  mt.__newindex = function(o, k, v) W[k] = (W[k] or 0) + 1 return old(o, k, v) end
end
local bulk = 0
workspace._p.BulkMoveTo = function(_, parts, cfs) bulk += #parts for i, p in ipairs(parts) do p._p.CFrame = cfs[i] end end

local WR, WP = MOD("WildRenderer"), MOD("WildPath")
WR.Init()
local rng = Random.new(77)
local list, id = {}, 0
local ORDER = {}
for b = 1, 18 do for k = 0, 7 do
  id += 1
  table.insert(list, { id = id, s = (b - 1) * 8 + k + 1, b = b, seed = k + 8 * (id * 37 % 1000), t0 = -100 })
  ORDER[id] = true
end end
SERVER_TIME = 5000
SPAWN_CB(list)
local cam = workspace.CurrentCamera
cam._p.ViewportSize = Vector2.new(1280, 720)
cam._p.FieldOfView = 62
local function look(z, yaw, pitch) return CFrame.new(0, 12, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0) end

local function ray(o, d) -- nearest CanQuery box in ClientWild
  local best, bid = 1e9, nil
  for _, m in ipairs(WR.GetFolder():GetChildren()) do
    local wid = m:GetAttribute("WildId")
    if wid and (m.PrimaryPart.Position - o):Cross(d).Magnitude < 25 then
      for _, p in ipairs(m:GetChildren()) do
        if p:IsA("BasePart") and p.CanQuery ~= false then
          local cf = p.CFrame
          local lo, ld, s = cf:PointToObjectSpace(o), cf:VectorToObjectSpace(d), p.Size * 0.5
          local t0, t1 = 0, 1e9
          for _, ax in ipairs({ "X", "Y", "Z" }) do
            if math.abs(ld[ax]) < 1e-9 then if math.abs(lo[ax]) > s[ax] then t0 = 1e18 end
            else
              local a, c = (-s[ax] - lo[ax]) / ld[ax], (s[ax] - lo[ax]) / ld[ax]
              t0, t1 = math.max(t0, math.min(a, c)), math.min(t1, math.max(a, c))
            end
          end
          if t0 <= t1 and t0 < best then best, bid = t0, wid end
        end
      end
    end
  end
  return bid, best
end

-- where the player looks: every 25 frames another wild is picked and followed a little off its centre (hits and
-- near misses), with hard flicks in between; the camera also glides down the lane and back
local z, yaw, pitch, target, ox, oy = -3, 0, 0, nil, 0, 0
local T = { frames = 0, moves = 0, shots = 0, inview = 0, worstPx = 0, face = 0, popped = 0, late = 0 }
local seenBefore = {}
local MS = {}
local function frame(f, zWant, measure)
  SERVER_TIME += DT
  -- input: shot with last frame's camera
  local cf = cam._p.CFrame
  if measure then
    local hid, d = ray(cf.Position, cf.LookVector)
    print(string.format("SHOT %d %s %.3f", f, tostring(hid or "-"), hid and d or 0))
    T.shots += 1
  end
  -- render step
  z += (zWant - z) * (1 - math.exp(-DT * 4.5))
  if f % 25 == 0 then
    local ahead = {}
    for _, d in ipairs(list) do
      local e = d
      local p = WP.At(e, SERVER_TIME)
      if p.Z < z - 15 and p.Z > z - 580 and math.abs(p.X) < 38 then table.insert(ahead, e) end
    end
    target = ahead[rng:NextInteger(1, math.max(1, #ahead))]
    ox, oy = rng:NextNumber(-2.4, 2.4), rng:NextNumber(0.3, 6)
  elseif f % 25 == 20 then
    target = nil yaw = rng:NextNumber(-1.1, 1.1) -- flick away
  end
  if target then
    local p = WP.At(target, SERVER_TIME)
    local v = p + Vector3.new(ox, oy, 0) - Vector3.new(0, 12, z)
    yaw, pitch = math.atan2(-v.X, -v.Z), math.atan2(v.Y, math.sqrt(v.X * v.X + v.Z * v.Z))
  end
  cam._p.CFrame = look(z, yaw, pitch)
  local c0 = realClock()
  for _, fn in pairs(BOUND) do fn(DT) end
  local cu = realClock() - c0
  -- picture: every wild on screen must be (almost) where its path is, and none may appear in the open
  do
    local tan = math.tan(math.rad(31))
    local nowSeen = {}
    for _, m in ipairs(WR.GetFolder():GetChildren()) do
      local e = m:GetAttribute("WildId") and WR.Get(m:GetAttribute("WildId"))
      if e then
        local drawn = m.PrimaryPart.Position
        local s, on = cam:WorldToViewportPoint(drawn)
        if on and measure then
          T.inview += 1
          local want = WP.At(e, SERVER_TIME - DT) -- (the picture shows the last Heartbeat)
          local off = Vector3.new(drawn.X - want.X, 0, drawn.Z - want.Z).Magnitude
          local cur = WP.At(e, SERVER_TIME) -- (just posed by the catch-up: newer than the last Heartbeat)
          off = math.min(off, Vector3.new(drawn.X - cur.X, 0, drawn.Z - cur.Z).Magnitude)
          local _, dir, walking = WP.At(e, SERVER_TIME - DT)
          if walking and math.abs(want.X) < 40 then
            local l = m.PrimaryPart.CFrame.LookVector
            T.face = math.max(T.face, math.deg(math.acos(math.clamp(l:Dot(dir), -1, 1))))
          end
          local px = off * 720 / (2 * s.Z * tan)
          if px > (DBG or 1e9) then print("LAG", f, e.id, string.format("%.1fpx %.2f studs dist %.0f x %.1f half %.1f stale %s age %.3f moving %s wake %.2f gate", px, off, s.Z, want.X, e.half, tostring(e.stale), SERVER_TIME - e.lastNow, tostring(e.moving), (e.wake or 0) - SERVER_TIME)) end
          T.worstPx = math.max(T.worstPx, px)
          T.sumPx = (T.sumPx or 0) + px
        end
        nowSeen[e.id] = true
      end
    end
    for wid in pairs(nowSeen) do
      if measure and not seenBefore[wid] then
        local e = WR.Get(wid)
        local s, on = cam:WorldToViewportPoint(e.pos + Vector3.new(0, 3, 0))
        if on and math.abs(e.pos.X) - e.half < 39 then
          T.popped += 1
          if DBG then print('POP', f, wid, string.format('dist %.0f x %.1f half %.1f z %.0f cam %.0f', s.Z, e.pos.X, e.half, e.pos.Z, z)) end
          T.popDist = math.min(T.popDist or 1e9, s.Z)
        end
      end
    end
    seenBefore = nowSeen
  end
  -- Heartbeat
  local b0, c1 = bulk, realClock()
  HB(DT)
  if measure then
    table.insert(MS, realClock() - c1 + cu)
    T.moves += bulk - b0
    T.frames += 1
  end
end
cam._p.CFrame = look(z, 0, 0)
for f = 1, 200 do frame(f, -3, false) end
for k in pairs(W) do W[k] = nil end
bulk = 0
local STOPS = { -3, -3, -500, -1000, -1000, -1500, -1900, -1000, -3 }
local n = 0
for _, zw in ipairs(STOPS) do for _ = 1, FRAMES do n += 1 frame(n, zw, true) end end
table.sort(MS) -- (middle value: other programs on this computer don't count)
print(string.format("TOTAL frames=%d ms=%.4f parts=%.1f inview=%.1f worstPx=%.2f face=%.2f avgPx=%.3f popped=%d popDist=%.0f size=%.2f parent=%.3f preloaded=%d",
  T.frames, MS[#MS // 2] * 1000, T.moves / T.frames, T.inview / T.frames, T.worstPx, T.face, T.sumPx / math.max(1, T.inview), T.popped, T.popDist or -1,
  (W.Size or 0) / T.frames, (W.Parent or 0) / T.frames, PRELOADED or 0))
if WR.Stats then local s = WR.Stats() print(string.format("STATS total=%d early=%d waiting=%d low=%d", s.total, s.early, s.waiting, s.low)) end
-- a second minute standing still: views per camera
if VIEWS then
  for name, v in pairs({ scope = { look(-3, 0, -0.05) }, deep = { look(-900, 0, -0.05) }, side = { look(-900, 1.1, -0.05) },
    plot = { CFrame.lookAt(Vector3.new(-37, 24, 50), Vector3.new(-37, 12, 100)) }, lobby = { CFrame.lookAt(Vector3.new(0, 30, 120), Vector3.new(0, 0, -100)) } }) do
    cam._p.CFrame = v[1]
    for _ = 1, 30 do SERVER_TIME += DT HB(DT) end
    local b0, ms = bulk, {}
    for _ = 1, 240 do
      SERVER_TIME += DT
      local c0 = realClock()
      for _, fn in pairs(BOUND) do fn(DT) end HB(DT)
      table.insert(ms, realClock() - c0)
    end
    table.sort(ms)
    local c = { 0, 0, 0, 0 } -- monsters on screen: closer than 250 studs / 250-500 / further (= the engine's mesh detail steps); far versions
    for _, m in ipairs(WR.GetFolder():GetChildren()) do
      local e = m:GetAttribute("WildId") and WR.Get(m:GetAttribute("WildId"))
      if e then
        local s, on = cam:WorldToViewportPoint(m.PrimaryPart.Position)
        if on then local k = if e.low then 4 elseif s.Z < 250 then 1 elseif s.Z < 500 then 2 else 3 c[k] += 1 end
      end
    end
    print("BANDS", name, table.concat(c, " "))
    print(string.format("VIEW %s ms=%.4f parts=%.1f", name, ms[120] * 1000, (bulk - b0) / 240))
  end
end
-- leaks: catching and respawning
local function count() local k = 0 for _, m in ipairs(WR.GetFolder():GetChildren()) do k += 1 + #m:GetDescendants() end return k end
cam._p.CFrame = look(-3, 0, 0)
for r = 1, 40 do
  local w = list[r % 16 + 1]
  REMOVE_CB({ w.id })
  w = { id = 1000 + r, s = w.s, b = w.b, seed = w.seed, t0 = SERVER_TIME }
  list[r % 16 + 1] = w
  SPAWN_CB(w)
  for _ = 1, 20 do SERVER_TIME += DT HB(DT) end
end
local all = 0 for _ in pairs(WR.All()) do all += 1 end
print("LEAK entries " .. all .. " models " .. #WR.GetFolder():GetChildren())
