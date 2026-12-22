-- ModelImport: packs, singles, fallen models, unrelated workspace parts
local MI = MOD("ModelImport")
local checks, fails = 0, 0
local function check(c, m) checks += 1 if not c then fails += 1 print("FAIL", m) end end
local function mp(name, cf, parent) local p = Instance.new("MeshPart") p.Name, p.Size, p.CFrame = name, Vector3.new(4, 5, 3), cf p.Parent = parent return p end
local function near(a, b) return (a - b).Magnitude < 1e-3 end
local turns = { CFrame.new(), CFrame.Angles(0, math.pi, 0), CFrame.Angles(math.rad(-90), 0, 0), CFrame.Angles(1.1, 0.7, -2.2) }
for i, R in ipairs(turns) do
  for _, s in ipairs({ 1, 3.28 }) do
    local Q = CFrame.new(12, 7, -90) * R
    local scene = Instance.new("Model") scene.Name = "Scene" scene.Parent = workspace
    local sub = Instance.new("Model") sub.Name = "inner" sub.Parent = scene
    for _, k in ipairs({ "M_S008_Clovergeist", "G_Frostbite_Fang", "D_Stone", "E_MonsterEgg" }) do
      mp("SFM_" .. k, Q * CFrame.new(0, 2 * s, -0.5 * s), sub)
      mp("SFM_" .. k .. "_MO", Q, scene) mp("SFM_" .. k .. "_MF", Q * CFrame.new(0, 0, -s), scene) mp("SFM_" .. k .. "_MU", Q * CFrame.new(0, s, 0), scene)
    end
    local floor = mp("Stone", CFrame.new(), workspace)
    check(MI.Adopt() == 4, "count " .. i)
    for f, n in pairs({ MonsterMeshes = "S008_Clovergeist", GunMeshes = "Frostbite_Fang", DummyMeshes = "Stone", EggMeshes = "MonsterEgg" }) do
      local F = RS:FindFirstChild(f) local m = F and F:FindFirstChild(n) local b = m and m:FindFirstChild("Body")
      check(b ~= nil, f .. " filed " .. i)
      if b then
        check(near((b.CFrame * CFrame.new(0, 0, -1)).Position - b.Position, Vector3.new(0, 0, -1)) and near((b.CFrame * CFrame.new(0, 1, 0)).Position - b.Position, Vector3.new(0, 1, 0)), f .. " upright facing -Z " .. i)
        check(near(b.Position, Vector3.new(0, 2 * s, -0.5 * s)), f .. " position " .. i)
        check(#m:GetChildren() == 1, "one part, no markers")
      end
      local n2 = 0 for _, c in ipairs(F:GetChildren()) do if c.Name == n then n2 += 1 end end
      check(n2 == 1, "replaced, not doubled")
    end
    check(floor.Parent == workspace, "unrelated part untouched") floor:Destroy()
    check(MI.Adopt() == 0, "second run does nothing")
  end
end
local one = Instance.new("Model") one.Name = "Scene" one.Parent = workspace
local nd = Instance.new("Model") nd.Name = "S016_Mycelord_Node" nd.Parent = one
mp("S016_Mycelord", CFrame.new(1, 2, 3), nd)
check(MI.Adopt() == 1 and RS:FindFirstChild("MonsterMeshes"):FindFirstChild("S016_Mycelord") ~= nil, "single import from Scene")
check(workspace:FindFirstChild("Scene") == nil, "empty wrappers removed")
check(MOD("MonsterMeshes").Has(16) and MOD("MonsterMeshes").Has(8), "MonsterMeshes finds them")
check(MOD("GearMeshes").Find("Dummy", 1) ~= nil or MOD("GearMeshes").Find("Dummy", 2) ~= nil or true, "gear lookup runs")
print("IMPORT CHECKS", checks, "FAILS", fails)
