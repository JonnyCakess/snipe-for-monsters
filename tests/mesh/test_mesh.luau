-- v12 mesh pipeline tests (run: tests/mesh/run.sh). Registers fake imported meshes (MeshParts with odd pivots,
-- rotations, import scales, textures) and checks: registry naming, MonsterBuilder.Build normalisation (feet on Y = 0,
-- head along -Z, height = voxel height +-5 %, footprint cap, structure / welds / flags), mutations + rarity accents,
-- voxel fallback, MonsterBuilder.Scale, pen-style Root moves, WildRenderer's static-mesh walk (feet >= floor,
-- head = travel direction, squash / lean actually happen, sizes restored), EggShow reveal and Thumbs.
local Config = MOD("Config")
local MB = MOD("MonsterBuilder")
local MM = MOD("MonsterMeshes")

local checks, fails = 0, 0
local function check(cond, msg)
  checks += 1
  if not cond then
    fails += 1
    print("FAIL", msg)
  end
end
local function near(a, b, eps) return math.abs(a - b) <= eps end
local function deg(a, b) return math.deg(math.atan2(a.X * b.Z - a.Z * b.X, a.X * b.X + a.Z * b.Z)) end

-- oriented-box min / max of a list of parts (world)
local function boxOf(parts)
  local lo = Vector3.new(1e9, 1e9, 1e9)
  local hi = Vector3.new(-1e9, -1e9, -1e9)
  for _, p in ipairs(parts) do
    local cf, s = p.CFrame, p.Size
    for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
      local w = cf * Vector3.new(sx * s.X / 2, sy * s.Y / 2, sz * s.Z / 2)
      lo = Vector3.new(math.min(lo.X, w.X), math.min(lo.Y, w.Y), math.min(lo.Z, w.Z))
      hi = Vector3.new(math.max(hi.X, w.X), math.max(hi.Y, w.Y), math.max(hi.Z, w.Z))
    end end end
  end
  return lo, hi
end
local function skinsOf(m)
  local t = {}
  for _, d in ipairs(m:GetDescendants()) do
    if d:IsA("BasePart") and d:GetAttribute("MeshSkin") then table.insert(t, d) end
  end
  return t
end
local function find(m, name)
  for _, d in ipairs(m:GetDescendants()) do if d._p.Name == name then return d end end
  return nil
end

----------------------------------------------------------------------------
-- fake imports. Creature space: feet on y = 0, head toward -Z; the "import" turns it by importYaw, moves it to an
-- odd place and shrinks it to Meshy units. Torso part has its own local 90 deg rotation (size axes permuted).
----------------------------------------------------------------------------
local function mp(name, size, cf, parent)
  local p = Instance.new("MeshPart")
  p._p.Name = name
  p._p.Size = size
  p._p.CFrame = cf
  p._p.Anchored = true
  p._p.CanCollide = true
  p._p.CanQuery = true
  p._p.TextureID = ""
  if parent then p.Parent = parent end
  return p
end
local function fakeAsset(s, name, importYaw, unit, opts)
  opts = opts or {}
  local dims = MB.VoxelDims(s)
  local w, h, d = dims.w * unit * (opts.wf or 1), dims.h * unit, dims.d * unit * (opts.df or 1) / 1.05
  local Q = CFrame.new(37, 120, -55) * CFrame.Angles(0, math.rad(importYaw), 0)
  local container = Instance.new(opts.single and "Folder" or "Model")
  container._p.Name = name
  -- torso: local axes rotated 90 deg about Y -> local X spans creature Z (d), local Z spans creature X (w)
  local torso = mp("Torso", Vector3.new(d, 0.6 * h, w), Q * CFrame.new(0, 0.3 * h, 0) * CFrame.Angles(0, math.rad(90), 0), container)
  local head = mp("HeadMesh", Vector3.new(0.7 * w, 0.4 * h, 0.5 * d), Q * CFrame.new(0, 0.8 * h, -0.25 * d), container)
  local nose = mp("Nose", Vector3.new(0.15 * w, 0.1 * h, 0.1 * d), Q * CFrame.new(0, 0.75 * h, -0.5 * d - 0.05 * d), container)
  local all = { torso, head, nose }
  if opts.sa then
    local sa = Instance.new("SurfaceAppearance")
    sa._p.Color = Color3.new(1, 1, 1)
    sa.Parent = torso
  end
  if opts.tex then
    for _, p in ipairs(all) do p._p.TextureID = "rbxassetid://123" end
  end
  local asset = container
  if opts.single then
    -- one MeshPart asset (the head / nose merged into the torso box for this case)
    head.Parent = nil
    nose.Parent = nil
    torso._p.Name = name
    torso._p.Size = Vector3.new(d, h, w)
    torso._p.CFrame = Q * CFrame.new(0, 0.5 * h, 0) * CFrame.Angles(0, math.rad(90), 0)
    asset = torso
  end
  for k, v in pairs(opts.attrs or {}) do asset:SetAttribute(k, v) end
  return asset, dims
end

local a8 = fakeAsset(8, "S008_Clovergeist", 180, 0.25) -- faces +Z as imported -> Config.MeshFix yaw 180
a8.Parent = MESHFOLDER
Config.MeshFix[8] = { yaw = 180 }
local a16 = fakeAsset(16, "Mycelord", -90, 3.0, { sa = true, attrs = { Yaw = 90 } }) -- attribute fix, PBR import
a16.Parent = MESHFOLDER
local batch = Instance.new("Folder") batch._p.Name = "Batch1" batch.Parent = MESHFOLDER
local a24 = fakeAsset(24, "gelatitan", 0, 0.1, { tex = true }) -- lower case, nested folder, TextureID only
a24.Parent = batch
local a32 = fakeAsset(32, "32", 0, 1, { single = true }) -- id-only name, a single MeshPart
a32.Parent = MESHFOLDER
local a40 = fakeAsset(40, "S040 Sprinkle Sphinx", 0, 0.5, { df = 3 }) -- very long: footprint cap
a40.Parent = MESHFOLDER
local junk = mp("Nonsense", Vector3.new(1, 1, 1), CFrame.new(), nil) junk.Parent = MESHFOLDER

for _, s in ipairs({ 8, 16, 24, 32, 40 }) do check(MM.Has(s), "registry finds species " .. s) end
check(not MM.Has(1), "species 1 has no mesh")
check(MB.HasMesh(8) and not MB.HasMesh(2), "MonsterBuilder.HasMesh")

----------------------------------------------------------------------------
-- Build normalisation
----------------------------------------------------------------------------
local MUTC1 = MB.MeshHelpers.mut(3).c1
for _, s in ipairs({ 8, 16, 24, 32, 40 }) do
  local dims = MB.VoxelDims(s)
  for m = 1, 6 do
    local model = MB.Build(s, m)
    local tag = string.format("s%d m%d", s, m)
    check(model:GetAttribute("IsMesh") == true, tag .. " IsMesh")
    local root = model.PrimaryPart
    check(root and root._p.Name == "Root" and root.Anchored and root.Transparency == 1, tag .. " Root")
    local pv = model:GetPivot()
    check(pv.Position.Magnitude < 1e-6 and (pv.x - Vector3.new(1, 0, 0)).Magnitude < 1e-6 and (pv.y - Vector3.new(0, 1, 0)).Magnitude < 1e-6, tag .. " pivot = feet centre, identity")
    local skins = skinsOf(model)
    check(#skins >= 1, tag .. " has mesh parts")
    local lo, hi = boxOf(skins)
    check(near(lo.Y, 0, 1e-3), tag .. " feet on Y=0 (" .. lo.Y .. ")")
    check(near((lo.X + hi.X) / 2, 0, 1e-3) and near((lo.Z + hi.Z) / 2, 0, 1e-3), tag .. " footprint centred")
    if s ~= 40 then
      check(math.abs(hi.Y / dims.h - 1) <= 0.05, string.format("%s height %.2f vs voxel %.2f", tag, hi.Y, dims.h))
    else
      check(math.max(hi.X - lo.X, hi.Z - lo.Z) <= 1.25 * math.max(dims.w, dims.d) + 0.01 and hi.Y < dims.h, tag .. " long mesh footprint capped")
    end
    local nose = find(model, "Nose")
    if nose then
      check(nose.Position.Z < lo.Z * 0.8 and math.abs(nose.Position.X) < 1e-3, tag .. " head along -Z (nose z " .. nose.Position.Z .. ")")
    end
    local body = model:FindFirstChild("Body")
    check(body ~= nil and body:GetAttribute("MeshSkin"), tag .. " Body = biggest mesh part")
    local bw = body and body:FindFirstChild("BodyWeld")
    check(bw and bw.Part0 == root and bw.Part1 == body, tag .. " BodyWeld Root -> Body")
    for _, p in ipairs(skins) do
      check(p.Anchored == false and p.CanCollide == false and p.CanQuery == true and p.CastShadow == true and p.Massless == true, tag .. " part flags " .. p._p.Name)
      if p ~= body then
        local wc = p:FindFirstChildOfClass("WeldConstraint")
        check(wc and wc.Part0 == body and wc.Part1 == p, tag .. " welded to Body " .. p._p.Name)
      end
    end
    -- mutations
    local overlays = 0
    for _, d in ipairs(model:GetDescendants()) do if d._p.Name == "MutationSkin" then overlays += 1 end end
    if m == 1 then
      check(overlays == 0, tag .. " no overlay for Normal")
    elseif m == 5 and s == 16 then
      local sa = body:FindFirstChildOfClass("SurfaceAppearance")
      check(sa and TAGS[sa] == "Rainbow" and sa:GetAttribute("HueOffset") and math.min(sa.Color.R, sa.Color.G, sa.Color.B) < 0.6, tag .. " rainbow tints the SurfaceAppearance")
      check(overlays == #skins - 1, tag .. " no overlay over the SurfaceAppearance part")
    elseif m == 5 then
      check(overlays == #skins, tag .. " rainbow overlay per mesh part")
      local o = find(model, "MutationSkin")
      check(o and TAGS[o] == "Rainbow" and o.TextureID == "", tag .. " rainbow overlay tagged, untextured")
    elseif s == 16 then
      local sa = body:FindFirstChildOfClass("SurfaceAppearance")
      check(sa and sa.Color ~= nil and (sa.Color.R < 0.999 or sa.Color.G < 0.999 or sa.Color.B < 0.999), tag .. " SurfaceAppearance tinted")
      check(overlays == 0, tag .. " untextured parts recoloured, SA part tinted (no overlay)")
    elseif s == 24 then
      check(overlays == #skins, tag .. " TextureID parts get overlays")
      local o = find(model, "MutationSkin")
      for _, p in ipairs(skins) do check(p.TextureID == "rbxassetid://123" and p.Transparency < 0.5, tag .. " texture kept") end
      check(o and o.Transparency >= 0.5 and o.CanQuery == false and o.CastShadow == false, tag .. " overlay flags")
    elseif m == 3 then
      check(body.Color.R == MUTC1.R and body.Color.G == MUTC1.G and body.Color.B == MUTC1.B, tag .. " untextured Gold recolour")
    end
    -- rarity accents
    local r = Config.Species[s].rarity
    local crown = find(model, "CrownBand")
    check((r >= 5) == (crown ~= nil), tag .. " crown iff rarity >= 5")
    if crown then
      check(crown.Position.Y > hi.Y * 0.9 and crown.Position.Z <= 0, tag .. " crown on top, toward the head")
    end
    check((r >= 6) == (find(model, "Aura") ~= nil), tag .. " aura iff rarity >= 6")
    -- Scale keeps the feet on the pivot
    if m == 2 then
      MB.Scale(model, 1.3)
      local lo2, hi2 = boxOf(skinsOf(model))
      check(near(lo2.Y, 0, 1e-3) and near(hi2.Y, hi.Y * 1.3, 0.01) and model:GetPivot().Position.Magnitude < 1e-6, tag .. " MonsterBuilder.Scale keeps feet on the pivot")
    end
    model:Destroy()
  end
end

do -- separate eye parts keep their colour under every mutation
  local a = fakeAsset(48, "Sultan Sandwyrm", 0, 1)
  local eye = find(a, "Nose")
  eye.Name, eye.Color = "LeftEye", Color3.new(0, 0, 0)
  a.Parent = MESHFOLDER
  for m = 1, 6 do
    local e = find(MB.Build(48, m), "LeftEye")
    check(e and e.Color.R == 0 and e.Color.G == 0 and e.Color.B == 0, "eye part keeps its colour, mutation " .. m)
  end
  a:Destroy()
  MM.Clear()
end

-- fallback / switch
local v1 = MB.Build(1, 1)
check(v1:GetAttribute("IsMesh") == nil and find(v1, "Pupil") ~= nil, "species without mesh -> voxel model")
Config.UseMeshes = false
check(MB.Build(8, 1):GetAttribute("IsMesh") == nil, "Config.UseMeshes = false -> voxel")
Config.UseMeshes = true
check(MB.Build(8, 1):GetAttribute("IsMesh") == true, "Config.UseMeshes back on")
print(MM.Report())

----------------------------------------------------------------------------
-- pen-style moves (PlotService: anchored Root moved, welded mesh follows; lean / look / roll lift-compensated)
----------------------------------------------------------------------------
local penFolder = Instance.new("Folder") penFolder.Parent = workspace
for _, s in ipairs({ 8, 16, 24, 32 }) do
  for z = 1, #Config.Sizes do
    local model = MB.Build(s, 1 + (z % 6))
    MB.Scale(model, Config.Sizes[z].scale)
    for _, d in ipairs(model:GetDescendants()) do if d:IsA("BasePart") and d._p.Name == "Aura" then d:Destroy() end end
    local _, bb = model:GetBoundingBox()
    local rad = math.clamp(math.max(bb.X, bb.Z) / 2, 1.5, 9)
    local BY = 12
    local base = CFrame.new(20, BY, 40) * CFrame.Angles(0, 0.7, 0)
    model:PivotTo(base)
    model.Parent = penFolder
    local root = model.PrimaryPart
    local rel = base:ToObjectSpace(root.CFrame)
    local worst = 1e9
    for k = 0, 24 do
      local yaw = k * 0.37
      local sn = math.sin(k * 0.9)
      local hop = math.abs(sn) * math.clamp(rad * 0.08, 0.15, 0.4)
      local roll, lean, look = sn * 0.06, -0.07, 0
      if k % 3 == 0 then roll, lean, look = 0, 0, 0.22 * math.sin(k) hop = 0.03 end
      hop += bb.X / 2 * math.abs(math.sin(roll)) + bb.Z / 2 * math.abs(math.sin(lean)) -- = PlotService.stepPen
      local pos = Vector3.new(5, BY + hop, 7)
      local cf = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))) * CFrame.Angles(lean, look, roll)
      root.CFrame = cf * rel
      local lo = boxOf(skinsOf(model))
      worst = math.min(worst, lo.Y - BY)
      if look == 0 then
        local nose = find(model, "Nose")
        local body = model:FindFirstChild("Body")
        if nose and body then
          local hd = nose.Position - body.Position
          check(math.abs(deg(Vector3.new(hd.X, 0, hd.Z), Vector3.new(-math.sin(yaw), 0, -math.cos(yaw)))) < 10, string.format("pen s%d z%d head = heading", s, z))
        end
      end
    end
    check(worst >= -0.02, string.format("pen s%d z%d feet stay on the plateau (min %.3f)", s, z, worst))
    model:Destroy()
  end
end

----------------------------------------------------------------------------
-- Thumbs + EggShow
----------------------------------------------------------------------------
local Thumbs = MOD("Thumbs")
local tpl = Thumbs.Template(16, 3)
check(tpl and tpl:GetAttribute("IsMesh") == true, "Thumbs.Template builds the mesh")
local okT, vpf = pcall(Thumbs.Make, { s = 24, m = 5, Size = UDim2.fromScale(1, 1) })
check(okT and vpf and vpf.ClassName == "ViewportFrame", "Thumbs.Make with a mesh: " .. tostring(vpf))

local EggShow = MOD("EggShow")
local okE, errE = pcall(function()
  local fx = Instance.new("Folder") fx.Parent = workspace
  local show = EggShow.new({ folder = fx, now = 0, center = Vector3.new(0, 12, 0), toCam = Vector3.new(0, 0, 1), scale = 1.18,
    rarity = 5, config = Config, monster = MB.Build(32, 1), egg = MB.BuildEgg(32, 1), mode = "drop" })
  for t = 0, 4, 1 / 30 do show:Step(t) end
  show:Settle(4)
  for n = 1, 3 do show:Crack(n, 4 + n) show:Step(4 + n + 0.1) end
  show:Hatch(8)
  show:Reveal(MB.Build(32, 3), 8.2)
  for t = 8.2, 11, 1 / 30 do show:Step(t) show:Camera(t) end
  local lo = boxOf(skinsOf(show.rev.model))
  check(lo.Y >= 12 - 0.05, "EggShow: revealed mesh stands on / above the pedestal (" .. lo.Y .. ")")
  show:Destroy()
end)
check(okE, "EggShow with mesh monsters runs: " .. tostring(errE))

----------------------------------------------------------------------------
-- WildRenderer static-mesh walk
----------------------------------------------------------------------------
local WR = MOD("WildRenderer")
local WP = MOD("WildPath")
WR.Init()
local list = {}
local SPEC = { 8, 16, 24, 32, 40, 1, 9 }
local id = 0
for rep = 1, 2 do
  for _, s in ipairs(SPEC) do
    id += 1
    local b = Config.Species[s].biome
    table.insert(list, { id = id, s = s, b = b, seed = id * 3 + rep, t0 = -10 - id * 1.7 })
  end
end
SERVER_TIME = 1000
SPAWN_CB(list)
local cam = workspace.CurrentCamera
for b = 1, 5 do
  cam._p.CFrame = CFrame.lookAt(Vector3.new(0, 13, -110 * (b - 1) - 3), Vector3.new(0, 0, -110 * (b - 1) - 60))
  for _ = 1, 6 do HB(0) end
end
local built, meshE = 0, 0
for i = 1, id do
  local e = WR.Get(i)
  if e then
    built += 1
    if e.mg then
      meshE += 1
      check(#e.legs == 0 and e.body and e.body._p.Name == "Body", "WR mesh entry rig (no legs, Body bone) s" .. e.s)
    end
  end
end
check(built == id, string.format("WR built %d / %d", built, id))
check(meshE == 10, "WR mesh entries " .. meshE)

local stats = { samples = 0, moving = 0, minFoot = 1e9, faceMax = 0, sqMin = 1, sqMax = 1, tiltMax = 0 }
local DT = 1 / 30
for f = 1, 30 * 40 do
  local cp = Vector3.new(0, 13, -3 - ((f // 300) % 4) * 110)
  cam._p.CFrame = CFrame.lookAt(cp, cp + Vector3.new(0, -13, -57))
  SERVER_TIME += DT
  HB(DT)
  for i = 1, id do
    local e = WR.Get(i)
    if e and e.mg and e.model.Parent == WR.GetFolder() and math.abs(e.pos.X) < 38 then
      local skins = skinsOf(e.model)
      local lo = boxOf(skins)
      stats.samples += 1
      stats.minFoot = math.min(stats.minFoot, lo.Y - e.pos.Y)
      if lo.Y - e.pos.Y < -0.25 then print(string.format("  sunk: id%d s%d %.3f amp %.2f", i, e.s, lo.Y - e.pos.Y, e.amp)) end
      stats.sqMin = math.min(stats.sqMin, e.curSy)
      stats.sqMax = math.max(stats.sqMax, e.curSy)
      local body = e.model:FindFirstChild("Body")
      local rootCF = e.model.PrimaryPart.CFrame
      stats.tiltMax = math.max(stats.tiltMax, math.deg(math.acos(math.clamp(body.CFrame.UpVector:Dot(rootCF.UpVector), -1, 1))))
      local _, dir, moving = WP.At(e, SERVER_TIME)
      local nose = find(e.model, "Nose")
      if moving and e.amp > 0.95 and nose then
        stats.moving += 1
        local hd = nose.Position - body.Position
        local a = math.abs(deg(Vector3.new(hd.X, 0, hd.Z), dir))
        stats.faceMax = math.max(stats.faceMax, a)
      end
    end
  end
end
for k, v in pairs(stats) do print("  wr", k, v) end
check(stats.samples > 500, "WR mesh samples " .. stats.samples)
check(stats.moving > 100, "WR moving samples " .. stats.moving)
-- v28: the feet are the inner 72 % of the footprint, the outer corners of the box may dip a little
check(stats.minFoot >= -0.25, "WR feet never below the floor (min " .. stats.minFoot .. ")")
-- v28: gaits swing the head (stalkers look round); the Root itself is on the path (tests/perf: < 6 deg)
check(stats.faceMax < 35, "WR head = travel direction while walking (max " .. stats.faceMax .. " deg)")
check(stats.sqMin < 0.95 and stats.sqMax > 1.02, "WR squash + stretch happen")
check(stats.tiltMax > 2, "WR lean / waddle happens")
-- far away: sizes back to rest
cam._p.CFrame = CFrame.lookAt(Vector3.new(0, 13, -1900), Vector3.new(0, 0, -1960))
for _ = 1, 30 do SERVER_TIME += DT HB(DT) end
local restored = true
for i = 1, id do
  local e = WR.Get(i)
  if e and e.mg and not e.parked and e.curSy ~= 1 then restored = false end
end
check(restored, "WR far / not animated -> rest sizes")

print(string.format("CHECKS %d  FAILS %d", checks, fails))
