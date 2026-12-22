-- v9 renderer fixture (SFM_PEN_FILL=1): fills plot 1's pen with 18 pets (sizes 1..8 mixed) after PlotService.Init.
-- SFM_PEN_STEP=<seconds> (via PENSTEP): then advances the v9 pen wander that long (PlotService.DebugStepPens) and
-- moves every pet's welded parts with its Root (the mock has no weld solver; Roblox does this itself).
PENFILL = function()
  local C = MODS.Config
  local list = {}
  local nS = #C.Species
  for i = 1, 18 do
    list[i] = { id = i, s = ((i * 7) % nS) + 1, z = ((i - 1) % #C.Sizes) + 1, m = 1 }
  end
  MODS.PlotService.RenderPen(1, list, 18)
  if not PENSTEP or PENSTEP <= 0 then return end
  -- every pen model (parent folder "PenMonsters"): remember each part relative to the Root
  local rigs = {}
  for _, o in ipairs(COUNTS.inst) do
    local pr = rawget(o, "_props")
    local par = rawget(o, "_parent")
    if o.ClassName == "Model" and par and rawget(par, "_props") and par._props.Name == "PenMonsters" then
      local root = pr.PrimaryPart
      if root then
        local rel = {}
        for _, p in ipairs(o:GetDescendants()) do
          if p ~= root and rawget(p, "_props").CFrame then
            rel[p] = root._props.CFrame:Inverse() * p._props.CFrame
          end
        end
        table.insert(rigs, { root = root, rel = rel })
      end
    end
  end
  MODS.PlotService.DebugStepPens(PENSTEP)
  for _, r in ipairs(rigs) do
    for p, c in pairs(r.rel) do p._props.CFrame = r.root._props.CFrame * c end
  end
  print("#PENSTEP", PENSTEP, #rigs)
end
