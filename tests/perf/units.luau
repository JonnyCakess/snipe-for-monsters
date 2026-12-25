-- parts of the v16 performance work on their own
local checks, fails = 0, 0
local function check(c, m) checks += 1 if not c then fails += 1 print("FAIL", m) end end
local Config, WP, MB, MM = MOD("Config"), MOD("WildPath"), MOD("MonsterBuilder"), MOD("MonsterMeshes")
SOLVE_FROM = function() end
SVC.CollectionService.RemoveTag = function(_, i) TAGS[i] = nil end

-- 1. a sleeping wild is really hidden all the time it sleeps, and wakes before its nose is out
local slept, n = 0, 0
for i = 1, 60 do
  local w = { seed = i * 13, b = 1 + i % 18, t0 = if i % 3 == 0 then 1000 + i else -50, half = 1.5 + (i % 9), halfW = 1 + (i % 5) }
  local t = 1000
  while t < 1060 do
    local wake = WP.HiddenUntil(w, t)
    if wake then
      check(wake > t, "wakes later than now")
      for k = 0, 10 do
        local p = WP.At(w, t + (wake - t) * k / 10)
        check(math.abs(p.X) - w.half > 40.25, "hidden while asleep")
      end
      slept += wake - t
      t = wake + 1e-4
    else
      t += 0.05
    end
  end
  n += 60
end
print(string.format("a wild sleeps %.0f %% of the time", slept / n * 100))

-- 2. stored block sizes = measured ones
local bad = 0
for s = 1, 150 do
  local a = MB.VoxelDims(s)
  local vs = MOD("VoxelSizes")[s]
  if not vs or vs[4] ~= MB.ShapeKey(s) then bad += 1 end
  local m = MB.BuildVoxel(s, 1)
  local lo, hi = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
  for _, d in ipairs(m:GetDescendants()) do
    if d:IsA("BasePart") and d.Transparency < 0.99 and not ({ Root = 1, Aura = 1, CrownBand = 1, CrownProng = 1, CrownGem = 1, Halo = 1 })[d.Name] then
      for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do
        local p = d.CFrame * Vector3.new(d.Size.X / 2 * x, d.Size.Y / 2 * y, d.Size.Z / 2 * z)
        lo = Vector3.new(math.min(lo.X, p.X), 0, math.min(lo.Z, p.Z)) hi = Vector3.new(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
      end end end
    end
  end
  check(math.abs(a.h - hi.Y) < 1e-6 and math.abs(a.w - (hi.X - lo.X)) < 1e-6 and math.abs(a.d - (hi.Z - lo.Z)) < 1e-6, "stored size of species " .. s)
end
check(bad == 0, bad .. " stored sizes are out of date: run tests/perf/run.sh --dims")

-- 3. packs with a far version: import, build, swap
local function mp(name, cf, par) local p = Instance.new("MeshPart") p.Name, p.Size, p.CFrame, p.TextureID = name, Vector3.new(4, 5, 3), cf, "tex" p.LocalTransparencyModifier = 0 p.CastShadow = true p.Parent = par return p end
local Q = CFrame.new(5, 6, 7) * CFrame.Angles(0.4, 1.2, 0)
for s = 1, 150 do
  local nm = string.format("SFM_M_S%03d_x", s)
  mp(nm, Q * CFrame.new(0, 2.5, 0), workspace)
  mp(nm .. "_LO", Q * CFrame.new(0, 2.5, 0.1), workspace)
  mp(nm .. "_MO", Q, workspace) mp(nm .. "_MF", Q * CFrame.new(0, 0, -1), workspace) mp(nm .. "_MU", Q * CFrame.new(0, 1, 0), workspace)
end
check(MOD("ModelImport").Adopt() == 150, "150 imported")
local a8 = MESHFOLDER:FindFirstChild("S008_x")
check(a8 and #a8:GetChildren() == 2 and a8:FindFirstChild("Far") ~= nil, "far version filed with its monster")
for m = 1, 6 do
  local plain = MB.Build(8, m)
  check(plain:FindFirstChild("Far") == nil and plain:FindFirstChild("FarSkin") == nil, "nobody gets the far version without asking")
  local x = MB.Build(8, m, true)
  local far, body = x:FindFirstChild("Far"), x:FindFirstChild("Body")
  check(far.Transparency == 1 and far.CanQuery == false and body.CanQuery == true, "far version hidden, not hit")
  check((far.Position - body.Position).Magnitude < 0.2, "same place")
  check((x:FindFirstChild("MutationSkin") ~= nil) == (x:FindFirstChild("FarSkin") ~= nil), "same mutation look " .. m)
  local rig = MM.FarRig(x)
  MM.ShowFar(rig, true)
  check(far.Transparency == 0 and body.LocalTransparencyModifier == 1 and body.Transparency == 0, "far shown")
  check(MM.FarRig(x).on == true, "state is read back from the model")
  MM.ShowFar(rig, false)
  check(far.Transparency == 1 and body.LocalTransparencyModifier == 0, "back to full")
end

-- 4. six full pens
local plots = Instance.new("Folder") plots.Name = "Plots" plots.Parent = workspace
local k = 0
for p = 1, 6 do
  local plot = Instance.new("Model") plot.Name = "Plot" .. p plot.Parent = plots
  local pen = Instance.new("Folder") pen.Name = "PenMonsters" pen.Parent = plot
  for i = 1, 18 do
    k += 1
    local m = MB.Build((k * 7) % 144 + 1, 1 + k % 6, true)
    m:PivotTo(CFrame.new((p - 3.5) * 74 + (i % 6) * 11 - 30, 12, 85 + (i // 6) * 13))
    for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.LocalTransparencyModifier = d.LocalTransparencyModifier or 0 end if d.Name == "Aura" then d:Destroy() end end
    m.Parent = pen
  end
end
local PL = MOD("PenLod")
SVC.RunService.Heartbeat = { Connect = function() end }
PL.Init()
local cam = workspace.CurrentCamera
cam._p.FieldOfView = 70
for name, cf in pairs({ ownPlot = CFrame.lookAt(Vector3.new(37, 26, 55), Vector3.new(37, 12, 100)), lobby = CFrame.lookAt(Vector3.new(0, 40, 10), Vector3.new(0, 12, 100)) }) do
  cam._p.CFrame = cf
  PL.Step() PL.Step()
  local s = PL.Stats()
  local full = s.pets - s.low
  print(string.format("pens, %s: %d monsters, %d full, %d far", name, s.pets, full, s.low))
  check(s.pets == 108 and full <= 36, "at most 36 full pen monsters")
  local before = s.low
  local writes = 0
  local mt = getmetatable(cam) local old = mt.__newindex
  mt.__newindex = function(o, key, v) writes += 1 return old(o, key, v) end
  for i = 1, 20 do cam._p.CFrame = cf + Vector3.new(0.3 * (i % 2), 0, 0) PL.Step() end
  mt.__newindex = old
  check(writes <= 4, "no flicker while standing (" .. writes .. " changes)")
end
-- 4b. v28: the nearest pets are drawn alive on this client (Weld C0 + mesh size); the Root stays the server's
do
  local solve = SOLVE_FROM
  cam._p.CFrame = CFrame.lookAt(Vector3.new(37, 26, 55), Vector3.new(37, 12, 100))
  PL.Step()
  check(PL.Stats().live > 8 and PL.Stats().live <= 20, "some pets are alive: " .. PL.Stats().live)
  local pet
  for _, m in ipairs(plots:FindFirstChild("Plot4"):FindFirstChild("PenMonsters"):GetChildren()) do
    local r = m.PrimaryPart.Position
    if not pet or (r - cam.CFrame.Position).Magnitude < (pet.PrimaryPart.Position - cam.CFrame.Position).Magnitude then pet = m end
  end
  local root, body = pet.PrimaryPart, pet:FindFirstChild("Body")
  local weld = body:FindFirstChild("BodyWeld")
  local c0, size, r0 = weld.C0, body.Size, root.CFrame
  local changed, far = 0, 0
  local t0 = os.clock()
  for i = 1, 240 do
    if i % 4 == 0 and i <= 120 then root.CFrame = root.CFrame * CFrame.new(0, 0, -5 / 15) end -- (the server walks it)
    local want = root.CFrame
    PL.Frame(1 / 60)
    check(root.CFrame == want, "the Root is never touched")
    if (weld.C0.Position - c0.Position).Magnitude > 0.01 then changed += 1 end
    far = math.max(far, ((root.CFrame * weld.C0).Position - (root.CFrame * c0).Position).Magnitude)
  end
  print(string.format("pens alive: %d pets, %.3f ms a frame, body up to %.2f studs from the server's pose", PL.Stats().live, (os.clock() - t0) * 1000 / 240, far))
  check(changed > 200, "it moves all the time")
  check(far < 3.5, "the body stays with its Root (prompt, name tag): " .. far)
  cam._p.CFrame = CFrame.new(0, 40, 900)
  PL.Step()
  check(PL.Stats().live == 0 and (weld.C0.Position - c0.Position).Magnitude < 1e-6 and (body.Size - size).Magnitude < 1e-6, "far away: the server's pose and size again")
end
plots:FindFirstChild("Plot1"):FindFirstChild("PenMonsters"):GetChildren()[1]:Destroy()
PL.Step()
check(PL.Stats().pets == 107, "sold monster forgotten")

-- 5. thumbnails: only what is in view, a few per frame, emptied when far away, nothing changes afterwards
local STEP
SVC.RunService.RenderStepped = { Connect = function(_, f) STEP = f return { Disconnect = function() STEP = nil end } end }
local Thumbs = MOD("Thumbs")
local gui = Instance.new("ScreenGui") gui.Parent = game
local sc = Instance.new("ScrollingFrame") sc._p.AbsolutePosition, sc._p.AbsoluteSize = Vector2.new(0, 0), Vector2.new(600, 400) sc.Parent = gui
local views = {}
for i = 0, 143 do
  local v = Thumbs.Make({ Parent = sc, s = i + 1, m = 1, silhouette = i % 2 == 0 })
  v._p.AbsoluteSize = Vector2.new(58, 58)
  views[i] = v
end
local function scroll(y) for i, v in pairs(views) do v._p.AbsolutePosition = Vector2.new((i % 8) * 64, (i // 8) * 90 - y) end end
scroll(0)
check(Thumbs._Stats().full == 0, "opening the Index builds nothing at once")
local most, prev = 0, 0
for _ = 1, 60 do STEP(1 / 60) local f = Thumbs._Stats().full most = math.max(most, f - prev) prev = f end
print(string.format("Index: %d of 144 pictures filled, at most %d per frame", prev, most))
check(prev >= 32 and prev <= 56, "only the rows in view")
local v0 = views[0]
check(v0.CurrentCamera ~= nil and v0:FindFirstChildOfClass("WorldModel") ~= nil, "filled")
local mon = v0:FindFirstChildOfClass("WorldModel"):GetChildren()[1]
check(mon:FindFirstChild("Body") == nil and mon:FindFirstChild("Far").Transparency == 0 and mon:FindFirstChild("Far").TextureID == "", "small picture: far version, silhouette without texture")
check(views[1]:FindFirstChildOfClass("WorldModel"):GetChildren()[1]:FindFirstChild("Far").TextureID == "tex", "caught monster keeps its texture")
local w0 = 0
local mt = getmetatable(cam) local old = mt.__newindex
mt.__newindex = function(o, key, v) w0 += 1 return old(o, key, v) end
for _ = 1, 60 do STEP(1 / 60) end
mt.__newindex = old
check(w0 == 0, "a filled picture is never touched again (" .. w0 .. ")")
scroll(17 * 90 - 300)
for _ = 1, 120 do STEP(1 / 60) end
check(views[143].CurrentCamera ~= nil and views[0].CurrentCamera == nil, "filled at the end, emptied at the top")
check(Thumbs._Stats().full <= 90, "never all at once")
for _, v in pairs(views) do v:Destroy() end
STEP(1 / 60)
check(STEP == nil and Thumbs._Stats().items == 0, "nothing runs after the panel is closed")
local newInst = Instance.new
Instance.new = function(c) local o = newInst(c) if c == "ViewportFrame" then o._p.Destroying = { Connect = function() end } end return o end
local spin = Thumbs.Make({ Parent = gui, s = 8, m = 5, spin = true })
check(spin.CurrentCamera ~= nil and spin:FindFirstChildOfClass("WorldModel"):GetChildren()[1]:FindFirstChild("Body") ~= nil, "the big turning picture is there at once, full mesh")

-- 6. readout: admins only, survives missing numbers
STATS = { SceneTriangleCount = 123456, GetTotalMemoryUsageMb = function() return 900 end }
SVC.Stats = STATS
local lp = Instance.new("Player")
local pg = Instance.new("PlayerGui") pg.Name = "PlayerGui" pg.Parent = lp
SVC.Players.LocalPlayer = lp
STEP = nil
local PH = MOD("PerfHud")
PH.Set(true)
check(not PH.IsOn() and #pg:GetChildren() == 0 and STEP == nil, "not for players who are no admin")
lp:SetAttribute("SFM_Admin", true)
PH.Set(true)
check(PH.IsOn() and #pg:GetChildren() == 1, "admin sees it")
for _ = 1, 40 do STEP(1 / 60) end
local text = pg:GetChildren()[1]:GetChildren()[1].Text
check(string.find(text, "FPS 60") and string.find(text, "triangles 123k") and string.find(text, "memory 900 MB") and string.find(text, "render CPU -", 1, true), "readout text")
print(text)
lp:SetAttribute("SFM_Admin", false)
for _ = 1, 40 do if STEP then STEP(1 / 60) end end
check(not PH.IsOn() and #pg:GetChildren() == 0 and STEP == nil, "gone when the admin right is gone")
print(string.format("UNIT CHECKS %d", checks))
print("UNIT FAILS " .. fails)
