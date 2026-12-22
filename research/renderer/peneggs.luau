-- v14 renderer fixture (SFM_PEN_EGGS=1): Monster Egg / Rainbow Egg / Monster Egg on plot 1's egg spots
PENEGGS = function()
  local C, EM = MODS.Config, MODS.EggModels
  local kinds = { "Scaled", "Rainbow", "Scaled" }
  MODS.PlotService.RenderEggs(1, kinds)
  for i, s in ipairs(C.EggSpots) do
    local g = C.PlotOrigin(1) * CFrame.lookAt(s, Vector3.new(s.X * 0.45, s.Y, s.Z - 20))
    local n, e = EM.BuildNest(kinds[i]), EM.Build(kinds[i])
    n:PivotTo(g) e:PivotTo(g * CFrame.new(0, EM.NEST_H, 0) * CFrame.Angles(0.02, 0, 0.04))
    if kinds[i] == "Rainbow" then
      for k = 1, 14 do
        local p = Instance.new("Part") p.Material = Enum.Material.Neon p.Name = "Ring"
        p.Size = Vector3.new(6.2832 * 3.35 / 14 * 0.9, 0.12, 0.42) p.Color = Color3.fromHSV(k / 14, 0.7, 1) p.Transparency = 0
        p.CFrame = g * CFrame.Angles(0, k / 14 * 6.2832, 0) * CFrame.new(0, 0.07, -3.35)
      end
      for k = 1, 4 do
        local a = k * 1.57 + 0.5
        local p = Instance.new("Part") p.Material = Enum.Material.Neon p.Size = Vector3.new(0.34, 0.34, 0.34) p.Color = Color3.fromHSV(k / 4, 0.45, 1) p.Transparency = 0
        p.CFrame = g * CFrame.new(math.cos(a) * 2.9, 3 + (k % 2) * 0.9, math.sin(a) * 2.9) * CFrame.Angles(0.8, k, 0.8)
      end
    end
  end
end
