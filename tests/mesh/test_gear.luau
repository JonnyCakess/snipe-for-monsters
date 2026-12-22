-- Gun + dummy mesh tests (GearMeshes via ModelKit.BuildBlaster / BuildDummy, and their real callers).
local Config = MOD("Config")
local MK = MOD("ModelKit")
local GM = MOD("GearMeshes")

local checks, fails = 0, 0
local function check(cond, msg)
  checks += 1
  if not cond then fails += 1 print("FAIL", msg) end
end
local function near(a, b, eps) return math.abs(a - b) <= (eps or 1e-3) end
local function nearV(a, b, eps) return near(a.X, b.X, eps) and near(a.Y, b.Y, eps) and near(a.Z, b.Z, eps) end

local function visBox(m)
  local lo, hi = m:GetBoundingBoxMinMax(true)
  return lo, hi, hi - lo
end
local function partBox(p)
  local w = Instance.new("Model")
  p:Clone().Parent = w
  return w:GetBoundingBoxMinMax(true)
end
local function named(m, name)
  for _, d in ipairs(m:GetDescendants()) do if d.Name == name then return d end end
  return nil
end
local function count(m, cn)
  local n = 0
  for _, d in ipairs(m:GetDescendants()) do if d.ClassName == cn then n += 1 end end
  return n
end

-- every property / attribute / child of a tree as text (instance references by name)
local function val(v)
  if type(v) == "table" then
    if rawget(v, "_inst") then return "<" .. v.Name .. ">" end
    local t = rawget(v, "__t")
    if t == "Vector3" then return string.format("%.4f,%.4f,%.4f", v.X, v.Y, v.Z) end
    if t == "Color3" then return string.format("%.4f,%.4f,%.4f", v.R, v.G, v.B) end
    if t == "CFrame" then return val(v.p) .. "/" .. val(v.x) .. "/" .. val(v.y) .. "/" .. val(v.z) end
    return "table"
  end
  return tostring(v)
end
function DUMP(o)
  local out = {}
  local function walk(n, ind)
    local t = {}
    for k, v in pairs(n._p) do table.insert(t, k .. "=" .. val(v)) end
    for k, v in pairs(n._attr) do table.insert(t, "@" .. k .. "=" .. val(v)) end
    table.sort(t)
    table.insert(out, ind .. n.ClassName .. " " .. table.concat(t, " "))
    for _, c in ipairs(n._children) do walk(c, ind .. " ") end
  end
  walk(o, "")
  return table.concat(out, "\n")
end
local dump = DUMP

local function mp(name, size, cf, parent)
  local p = Instance.new("MeshPart")
  p.Name, p.Size, p.CFrame = name, size, cf
  p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, true, true, true
  p.Parent = parent
  return p
end
local ODD = CFrame.new(41, -17, 93)
local rad = math.rad

-- gun in Handle space: total length 1 (z -0.5 .. 0.5), "Tip" = barrel at the -Z end; Q = import transform
local function fakeGun(name, Q, u)
  local m = Instance.new("Model")
  m.Name = name
  mp("Handle", Vector3.new(0.7, 0.4, 0.2) * u, Q * CFrame.new(Vector3.new(0, 0.3, 0.15) * u) * CFrame.Angles(0, rad(90), 0), m)
  local tip = mp("Tip", Vector3.new(0.1, 0.1, 0.3) * u, Q * CFrame.new(Vector3.new(0, 0.32, -0.35) * u), m)
  tip:SetAttribute("Tip", true)
  local grip = mp("Grip", Vector3.new(0.1, 0.3, 0.1) * u, Q * CFrame.new(Vector3.new(0, 0, 0.2) * u), tip) -- nested part
  local w = Instance.new("WeldConstraint")
  w.Part0, w.Part1 = tip, grip
  w.Parent = tip
  mp("Collider", Vector3.new(9, 9, 9) * u, Q, tip).Transparency = 1
  Instance.new("Script").Parent = tip
  return m
end
-- dummy facing -Z, feet at y = 0, height 1; "Nose" marks the face
local function fakeDummy(name, Q, u, wide)
  local m = Instance.new("Model")
  m.Name = name
  mp("Base", Vector3.new(wide or 0.6, 0.12, 0.6) * u, Q * CFrame.new(Vector3.new(0, 0.06, 0) * u), m)
  mp("Torso", Vector3.new(0.88, 0.4, 0.25) * u, Q * CFrame.new(Vector3.new(0, 0.56, 0) * u) * CFrame.Angles(0, 0, rad(90)), m)
  mp("Nose", Vector3.new(0.05, 0.05, 0.05) * u, Q * CFrame.new(Vector3.new(0, 0.8, -0.15) * u), m):SetAttribute("Nose", true)
  return m
end
local function marked(m, attr)
  for _, d in ipairs(m:GetDescendants()) do if d:GetAttribute(attr) then return d end end
  return nil
end
local function reset()
  for _, f in ipairs({ GUNFOLDER, DUMMYFOLDER }) do
    for _, c in ipairs(table.clone(f:GetChildren())) do c:Destroy() end
  end
  GM.Clear()
end

----------------------------------------------------------------------------
-- 1. empty folders / switched off / broken asset: exactly the voxel builds
----------------------------------------------------------------------------
local gunRef, dumRef = {}, {}
for g = 1, #Config.Guns do gunRef[g] = dump(MK.VoxelBlaster(g)) check(dump(MK.BuildBlaster(g)) == gunRef[g], "gun fallback " .. g) end
for d = 1, #Config.Dummies do dumRef[d] = dump(MK.VoxelDummy(d)) check(dump(MK.BuildDummy(d)) == dumRef[d], "dummy fallback " .. d) end
check(dump(MK.BuildBlaster(99)) == gunRef[#Config.Guns] and dump(MK.BuildDummy(0)) == dumRef[1], "index clamp")
fakeGun("Pip Popper", ODD, 1).Parent = GUNFOLDER
fakeDummy("Wood", ODD, 1).Parent = DUMMYFOLDER
Config.UseGearMeshes = false
check(dump(MK.BuildBlaster(1)) == gunRef[1] and dump(MK.BuildDummy(1)) == dumRef[1], "UseGearMeshes = false")
Config.UseGearMeshes = true
check(MK.BuildBlaster(1):GetAttribute("IsMesh") and MK.BuildDummy(1):GetAttribute("IsMesh"), "meshes on")
check(dump(MK.BuildBlaster(2)) == gunRef[2] and dump(MK.BuildDummy(2)) == dumRef[2], "neighbours keep the blocks")
reset()
for name, f in pairs({ Boomblob = GUNFOLDER, Stone = DUMMYFOLDER }) do
  local empty = Instance.new("Model")
  empty.Name = name
  empty.Parent = f
end
print("(the next two WARN lines are expected)")
check(dump(MK.BuildBlaster(3)) == gunRef[3] and dump(MK.BuildDummy(3)) == dumRef[3], "broken asset falls back")
reset()

----------------------------------------------------------------------------
-- 2. names
----------------------------------------------------------------------------
for name, id in pairs({ ["Goo Slinger"] = 2, ["goo_slinger"] = 2, ["G02_Goo_Slinger"] = 2, ["G21"] = 21, ["7"] = 7 }) do
  local a = fakeGun(name, ODD, 1)
  a.Parent = GUNFOLDER
  check(GM.Find("Gun", id) == a, "gun name " .. name)
  reset()
end
for name, id in pairs({ ["Straw"] = 2, ["Straw_Dummy"] = 2, ["D02_straw dummy"] = 2, ["D23"] = 23, ["Zappy Dummy"] = 11 }) do
  local a = fakeDummy(name, ODD, 1)
  a.Parent = DUMMYFOLDER
  check(GM.Find("Dummy", id) == a, "dummy name " .. name)
  reset()
end
do
  local sub = Instance.new("Folder")
  sub.Parent = GUNFOLDER
  local a = fakeGun("Mesh1", ODD, 1)
  a:SetAttribute("Gun", "Moonmaw")
  a.Parent = sub
  check(GM.Find("Gun", 20) == a, "Gun attribute in a sub-folder")
  reset()
end

----------------------------------------------------------------------------
-- 3. guns: every index, several import transforms
----------------------------------------------------------------------------
local IMPORTS = { -- import transform, import scale, attributes that undo it
  { CFrame.new(), 1, {} },
  { ODD, 0.013, {} },
  { ODD * CFrame.Angles(0, rad(-90), 0), 2.4, {} }, -- barrel along +X: turned automatically
  { ODD * CFrame.Angles(0, rad(90), 0), 60, { Yaw = 180 } }, -- barrel along -X
  { ODD * CFrame.Angles(0, rad(180), 0), 1.9, { Yaw = 180 } }, -- backwards
  { ODD * CFrame.Angles(rad(-90), 0, 0), 3, { Pitch = 90 } }, -- barrel pointing down
  { ODD * CFrame.Angles(0, 0, rad(90)), 3, { Roll = -90 } }, -- lying on its side
}
local function checkGun(g, label)
  local ref = MK.VoxelBlaster(g)
  local rlo, _, rs = visBox(ref)
  local ok, tool = pcall(MK.BuildBlaster, g)
  check(ok, label .. " build: " .. tostring(tool))
  if not ok then return end
  local lo, hi, s = visBox(tool)
  check(tool:IsA("Tool") and tool:GetAttribute("IsMesh") == true, label .. " is a mesh Tool")
  check(tool.Name == "Blaster" and tool.RequiresHandle and not tool.CanBeDropped and tool:GetAttribute("GunIndex") == g
    and tool.ToolTip == ref.ToolTip and val(tool.Grip) == val(ref.Grip), label .. " Tool API")
  check(math.abs(s.Z / rs.Z - 1) < 0.05, label .. (" length %.2f vs %.2f"):format(s.Z, rs.Z))
  check(near(lo.Z, rlo.Z) and near((lo.X + hi.X) / 2, 0), label .. " front end + centred")
  local handle = tool:FindFirstChild("Handle")
  check(handle and handle.Transparency == 1 and nearV(handle.Position, Vector3.zero), label .. " Handle")
  local hand = tool.Grip.Position
  check(hand.Y > lo.Y and hand.Y < hi.Y and hand.Z > lo.Z and hand.Z < hi.Z, label .. " hand inside the mesh")
  local tlo, thi = partBox(marked(tool, "Tip"))
  check(near(tlo.Z, lo.Z), label .. " barrel points along -Z")
  check((tlo.Y + thi.Y) / 2 > (lo.Y + hi.Y) / 2, label .. " upright")
  local mz = handle:FindFirstChild("Muzzle")
  local gap = lo.Z - mz.Position.Z
  check(mz:IsA("Attachment") and near(mz.Position.X, 0) and gap > 0 and gap < 0.05 * s.Z, label .. " muzzle at the front end")
  check(math.abs(mz.Position.Y - (tlo.Y + thi.Y) / 2) < 0.2 * s.Y, label .. " muzzle at the barrel height")
  local n = 0
  for _, d in ipairs(tool:GetDescendants()) do
    if d:IsA("BasePart") then
      check(not d.Anchored and d.Massless and not d.CanCollide and not d.CanTouch and not d.CanQuery, label .. " flags " .. d.Name)
      if d ~= handle then
        n += 1
        local wc = d:FindFirstChildOfClass("WeldConstraint")
        check(d.Parent == tool and wc and wc.Part0 == handle and wc.Part1 == d and count(d, "WeldConstraint") == 1, label .. " weld")
      end
    end
  end
  check(n == 3 and count(tool, "Script") == 0, label .. " mesh parts " .. n)
  for _, cn in ipairs({ "PointLight", "ParticleEmitter" }) do
    check(count(tool, cn) == count(ref, cn), label .. " keeps " .. cn)
  end
end
for g = 1, #Config.Guns do
  for i, imp in ipairs(IMPORTS) do
    local a = fakeGun(Config.Guns[g].name, imp[1], imp[2])
    for k, v in pairs(imp[3]) do a:SetAttribute(k, v) end
    a.Parent = GUNFOLDER
    checkGun(g, ("gun %d import %d"):format(g, i))
    reset()
  end
end

do -- fixes: Config table, attributes win, scale, y, z, muzzle offsets, AutoTurn, own Muzzle attachment
  local function build(attrs, setup)
    local a = fakeGun("Tuskhorn", ODD, 2)
    for k, v in pairs(attrs) do a:SetAttribute(k, v) end
    if setup then setup(a) end
    a.Parent = GUNFOLDER
    local t = MK.BuildBlaster(8)
    reset()
    local lo, _, s = visBox(t)
    return t, lo, s, t:FindFirstChild("Handle"):FindFirstChild("Muzzle").Position
  end
  local _, lo0, s0, m0 = build({})
  local _, lo1, s1 = build({ Scale = 1.2, Y = 0.5, Z = -0.3 })
  check(near(s1.Z, s0.Z * 1.2) and near(lo1.Y, lo0.Y + 0.5) and near(lo1.Z, lo0.Z - 0.3), "gun Scale / Y / Z")
  local _, _, _, m1 = build({ MuzzleX = 0.1, MuzzleY = -0.2, MuzzleZ = 0.3 })
  check(nearV(m1, m0 + Vector3.new(0.1, -0.2, 0.3)), "MuzzleX / Y / Z")
  Config.GunMeshFix[8] = { scale = 2, y = 1 }
  local _, lo2, s2 = build({ Scale = 0.5 })
  check(near(s2.Z, s0.Z * 0.5) and near(lo2.Y, lo0.Y + 1), "Config.GunMeshFix, attribute wins")
  Config.GunMeshFix[8] = nil
  local t3 = build({ AutoTurn = false, Yaw = 90 })
  local _, _, s3 = visBox(t3)
  check(s3.X > s3.Z, "AutoTurn = false leaves the turn to Yaw")
  local t4, _, _, m4 = build({}, function(a)
    local at = Instance.new("Attachment")
    at.Name = "Muzzle"
    at.Position = Vector3.new(0, 0, -0.3)
    at.Parent = named(a, "Tip")
  end)
  check(nearV(m4, Vector3.new(0, marked(t4, "Tip").Position.Y, lo0.Z)), "own Muzzle attachment")
end

----------------------------------------------------------------------------
-- 4. dummies
----------------------------------------------------------------------------
TweenInfo = TweenInfo or { new = function() return {} end }
local callers = CALLERS(MK, {}, "train", function() return 8 end, function() return Color3.new(1, 1, 1) end,
  { Create = function() return { Play = function() end, Cancel = function() end } end })
local DIMPORTS = {
  { CFrame.new(), 1, {} },
  { ODD, 0.02, {} },
  { ODD * CFrame.Angles(0, rad(180), 0), 70, { Yaw = 180 } },
  { ODD * CFrame.Angles(0, rad(90), 0), 3, { Yaw = -90 } },
  { ODD * CFrame.Angles(rad(90), 0, 0), 3, { Pitch = -90 } },
}
for d = 1, #Config.Dummies do
  local voxel = MK.VoxelDummy(d)
  local _, _, rs = visBox(voxel)
  for i, imp in ipairs(DIMPORTS) do
    local label = ("dummy %d import %d"):format(d, i)
    local a = fakeDummy(Config.Dummies[d].name .. "_Dummy", imp[1], imp[2])
    for k, v in pairs(imp[3]) do a:SetAttribute(k, v) end
    a.Parent = DUMMYFOLDER
    local ok, m = pcall(MK.BuildDummy, d)
    check(ok, label .. " build: " .. tostring(m))
    if ok then
      local lo, hi, s = visBox(m)
      check(m:GetAttribute("IsMesh") == true and m:GetAttribute("DummyIndex") == d and m.Name == voxel.Name, label .. " attributes")
      check(math.abs(s.Y / rs.Y - 1) < 0.05 and near(lo.Y, 0), label .. (" height %.2f vs %.2f, feet %.2f"):format(s.Y, rs.Y, lo.Y))
      check(near((lo.X + hi.X) / 2, 0) and near((lo.Z + hi.Z) / 2, 0) and math.max(s.X, s.Z) <= math.max(rs.X, rs.Z) * 1.25 + 1e-3, label .. " footprint")
      check(marked(m, "Nose").Position.Z > 0.05, label .. " faces +Z")
      local base = m.PrimaryPart
      check(base and base.Name == "Base" and base.Transparency == 1 and nearV(m:GetPivot().Position, Vector3.zero), label .. " Base + pivot")
      local t = m:FindFirstChild("Target", true)
      local tp = t.Parent.CFrame * t.Position
      check(t:IsA("Attachment") and t.Parent.Name == "Torso" and nearV(tp, Vector3.new(0, 4, 0.85), 0.05), label .. " Target on the chest")
      for _, p in ipairs(m:GetDescendants()) do
        if p:IsA("BasePart") then
          check(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch, label .. " flags " .. p.Name)
        end
      end
      check(count(m, "PointLight") == count(voxel, "PointLight") and count(m, "Fire") == count(voxel, "Fire"), label .. " keeps the glow")
      -- like PlotService.SetDummy: rename + PivotTo; then two flashes share one Highlight
      m.Name = "Dummy"
      local at = CFrame.new(24, 12.6, -20) * CFrame.Angles(0, rad(90), 0)
      m:PivotTo(at)
      check(nearV(t.Parent.CFrame * t.Position, at * tp, 0.01), label .. " PivotTo moves the target")
      callers.flashDummy(m)
      callers.flashDummy(m)
      local h = m:FindFirstChild("SFMFlash")
      check(count(m, "Highlight") == 1 and h.Adornee == m and h.FillTransparency == 0.3, label .. " flash")
    end
    reset()
  end
end
do -- very wide mesh: footprint capped, target lowered with it
  local _, _, rs = visBox(MK.VoxelDummy(1))
  fakeDummy("Wood", ODD, 1, 3).Parent = DUMMYFOLDER
  local m = MK.BuildDummy(1)
  local lo, _, s = visBox(m)
  local t = m:FindFirstChild("Target", true)
  check(near(s.X, 1.25 * math.max(rs.X, rs.Z), 0.01) and near(lo.Y, 0), "wide dummy capped")
  check(near((t.Parent.CFrame * t.Position).Y / s.Y, 4 / rs.Y, 0.01), "wide dummy target on the chest")
  reset()
end

do -- textures survive untouched
  for _, c in ipairs({ { fakeGun("Tuskhorn", ODD, 2), GUNFOLDER, MK.BuildBlaster, 8 }, { fakeDummy("Wood", ODD, 2), DUMMYFOLDER, MK.BuildDummy, 1 } }) do
    for _, p in ipairs(c[1]:GetDescendants()) do
      if p:IsA("BasePart") then
        p.TextureID, p.Color, p.Material = "rbxassetid://7", Color3.new(0.2, 0.4, 0.6), "KeepMe"
        local sa = Instance.new("SurfaceAppearance")
        sa.ColorMap, sa.NormalMap, sa.Color = "rbxassetid://8", "rbxassetid://9", Color3.new(1, 1, 1)
        sa.Parent = p
      end
    end
    c[1].Parent = c[2]
    local n = 0
    for _, p in ipairs(c[3](c[4]):GetDescendants()) do
      if p:GetAttribute("MeshSkin") then
        n += 1
        local sa = p:FindFirstChildOfClass("SurfaceAppearance")
        check(p.TextureID == "rbxassetid://7" and p.Color.B == 0.6 and p.Material == "KeepMe" and p.Transparency == 0, "gear part look kept")
        check(sa and sa.ColorMap == "rbxassetid://8" and sa.NormalMap == "rbxassetid://9" and sa.Color.R == 1, "gear SurfaceAppearance kept")
      end
    end
    check(n == 3, "gear textured parts")
    reset()
  end
end

do -- the block guns and dummies are studded on every face (Neon and the X eyes excepted)
  local F = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }
  local function studded(m, what)
    for _, p in ipairs(m:GetDescendants()) do
      if p:IsA("BasePart") and p.Material ~= Enum.Material.Neon and p.Name ~= "EyeX" then
        local ok = p.Material == Enum.Material.Plastic
        for _, f in ipairs(F) do ok = ok and p[f] == Enum.SurfaceType.Studs end
        check(ok, what .. " studded: " .. p.Name)
      end
    end
  end
  for g = 1, #Config.Guns do studded(MK.VoxelBlaster(g), "gun " .. g) end
  for d = 1, #Config.Dummies do studded(MK.VoxelDummy(d), "dummy " .. d) end
end

----------------------------------------------------------------------------
-- 5. real gun callers: drop animation, shop preview; clones are independent
----------------------------------------------------------------------------
fakeGun("Tuskhorn", ODD, 2).Parent = GUNFOLDER
local model, handle, grip = callers.buildDropGun(8)
check(handle.Name == "Handle" and handle.Anchored and model.PrimaryPart == handle and model:FindFirstChild("GunMesh"), "gun drop")
check(nearV(grip.Position, MK.VoxelBlaster(8).Grip.Position), "gun drop grip")
local thumb = callers.gunTemplate(8)
check(thumb and thumb:FindFirstChild("GunMesh") and thumb:FindFirstChild("GunMesh").Anchored, "shop preview")
local a, b = MK.BuildBlaster(8), MK.BuildBlaster(8)
check(a ~= b and dump(a) == dump(b), "builds are separate and equal")
a:Destroy()
check(#MK.BuildBlaster(8):GetChildren() == 4, "3 meshes + Handle after destroying a build")
check(string.find(GM.Report(), "GunMeshes: 1 of 21", 1, true) ~= nil, "Report")
reset()

print("GEAR CHECKS " .. checks .. "  FAILS " .. fails)
if fails > 0 then error("gear mesh tests failed") end
