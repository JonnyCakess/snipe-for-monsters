-- props pack: import (turned, scaled, fallen over) -> ModelImport -> PropKit.Make; and the block version without a pack
local MI, PK = MOD("ModelImport"), MOD("PropKit")
local checks, fails = 0, 0
local function check(c, m) checks += 1 if not c then fails += 1 if fails < 20 then print("FAIL", m) end end end
local function near(a, b, e) return (a - b).Magnitude < (e or 2e-3) end
local function mp(name, cf, size, parent) local p = Instance.new("MeshPart") p.Name, p.Size, p.CFrame, p.TextureID = name, size, cf, "tex" p.CollisionFidelity = "Default" p.Parent = parent return p end
-- 1. without a pack: blocks
local par = Instance.new("Folder") par.Parent = workspace
local G = CFrame.lookAt(Vector3.new(52, 23, -160), Vector3.new(40, 23, -155))
check(PK.Make(1, "CloverTree", par, G, 1.2) == true and #par:GetChildren() == 17, "block version")
for z = 1, 18 do
  check(#PK.List[z] == 6 and PK.List[z][1].kind == "L" and PK.List[z][2].kind == "M" and PK.List[z][3].kind == "M" and PK.List[z][6].kind == "S", "kit of zone " .. z)
  for _, d in ipairs(PK.List[z]) do
    local f = Instance.new("Folder") local n = PK.Blocks(z, d, f, CFrame.new(), 1)
    check(n >= 2 and n <= ({ S = 13, M = 24, L = 42 })[d.kind], "parts of " .. d.name .. " " .. n)
    for _, p in ipairs(f:GetChildren()) do
      check(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch, "harmless") check(p.CastShadow == (d.kind ~= "S") or p.Material == Enum.Material.Neon, "shadow " .. d.name)
      check(not (p.Color.R > 0.99 and p.Color.G < 0.01 and p.Color.B > 0.99), "colour missing in palette: " .. d.name)
    end
  end
end
-- 2. with a pack
for i, R in ipairs({ CFrame.new(), CFrame.Angles(0, math.pi, 0), CFrame.Angles(math.rad(-90), 0, 0), CFrame.Angles(1.1, 0.7, -2.2) }) do
  for _, u in ipairs({ 1, 3.28, 0.01 }) do
    local Q = CFrame.new(12, 7, -90) * R
    local scene = Instance.new("Model") scene.Name = "Scene" scene.Parent = workspace
    local size = Vector3.new(16, 20, 11)
    for z = 1, 18 do for _, d in ipairs(PK.List[z]) do
      local n = "SFM_P_" .. PK.MeshName(z, d.name)
      mp(n, Q * CFrame.new(0.5 * u, 10 * u, -0.4 * u), size * u, scene)
      mp(n .. "_MO", Q, Vector3.new(1, 1, 1) * 0.05 * u, scene) mp(n .. "_MF", Q * CFrame.new(0, 0, -u), Vector3.new(1, 1, 1), scene) mp(n .. "_MU", Q * CFrame.new(0, u, 0), Vector3.new(1, 1, 1), scene)
    end end
    check(MI.Adopt() == 108, "108 props filed " .. i)
    check(workspace:FindFirstChild("Scene") == nil, "import wrapper gone")
    local f = Instance.new("Folder") f.Parent = workspace
    check(PK.Make(1, "CloverTree", f, G, 1.2) == true, "made")
    local c = f:GetChildren()
    check(#c == 1 and c[1].ClassName == "MeshPart", "one mesh part")
    if c[1] then
      check(near(c[1].Size, size * 1.2, 0.01), "modelled size whatever the import scale")
      check(near(c[1].Position, G * Vector3.new(0.6, 12, -0.48), 0.01), "stands on the spot " .. i)
      check(near((c[1].CFrame * CFrame.new(0, 0, -1)).Position - c[1].Position, G.LookVector), "faces the lane")
      check(c[1].Anchored and not c[1].CanCollide and not c[1].CanQuery and not c[1].CanTouch and c[1].CastShadow, "harmless mesh")
    end
    PK.Make(1, "MushroomRock", f, G, 1) check(f:GetChildren()[2].CastShadow == false, "small mesh without shadow")
    local s = Instance.new("Folder") PK.Make(1, "CloverTree", s, G, 1, true) check(#s:GetChildren() == 17, "far tier stays blocks")
    f:Destroy()
  end
end
print("PROP IMPORT CHECKS", checks) print("PROP IMPORT FAILS " .. fails)
