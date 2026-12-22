-- v8 renderer fixture: one sign per vertical face with the text "ABC", built with the REAL Build helpers, far above
-- the world (y = 600). Each must read "ABC" left-to-right when viewed from outside its gui face (render.py
-- views test_front / test_back / test_left / test_right / test_lookat).
do
  local B = MODS.Build
  local f = Instance.new("Folder")
  f.Name = "RenderTest"
  local specs = {
    { "Front", CFrame.new(0, 600, 0), Enum.NormalId.Front },
    { "Back", CFrame.new(40, 600, 0), Enum.NormalId.Back },
    { "Right", CFrame.new(80, 600, 0), Enum.NormalId.Right },
    { "Left", CFrame.new(120, 600, 0), Enum.NormalId.Left },
    -- the plot-sign idiom: CFrame.lookAt(pos, pos + (0,0,1)), gui on Front -> readable from +Z
    { "LookAt", CFrame.lookAt(Vector3.new(160, 600, 0), Vector3.new(160, 600, 1)), Enum.NormalId.Front },
  }
  for _, sp in ipairs(specs) do
    local size = if sp[1] == "Right" or sp[1] == "Left" then Vector3.new(1, 4, 8) else Vector3.new(8, 4, 1)
    local p = B.part(f, size, sp[2], "f2a01e", Enum.Material.Plastic, { studs = "all", name = "TestABC_" .. sp[1] })
    local g = B.surfaceGui(p, sp[3], 40)
    B.label(g, "ABC", "ffffff", UDim2.fromScale(0.05, 0.1), UDim2.fromScale(0.9, 0.8), 3)
  end
end
