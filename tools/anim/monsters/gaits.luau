local Motion = MOD("MonsterMotion")
local VS = MOD("VoxelSizes")
local C = MOD("Config")
local list = GLIST
for f = 0, NF - 1 do
  local t = f / FPS
  print("F " .. fcf(CFrame.lookAt(Vector3.new(0, 6, 62), Vector3.new(0, -1.5, 0))))
  for i, s in ipairs(list) do
    local h = VS[s][1] local k = h / EXT[s][2]
    local foot = math.max(EXT[s][1], EXT[s][3]) * k
    local vf = math.max(VS[s][2], VS[s][3]) * 1.35 if foot > vf then k *= vf / foot end
    k = math.min(k * 1, 7.5 / math.max(EXT[s][2], EXT[s][3])) h = EXT[s][2] * k
    local w, d = EXT[s][1] * k, EXT[s][3] * k
    local m = Motion.New(s, C.Species[s].feat, i * 77, h, w / 2, d / 2, 1.2)
    local x, z, y0 = ((i - 1) % 4 - 1.5) * 15, 0, if i > 4 then -15 else 0
    local lift, side, surge, pitch, yaw, roll, sy
    if MODE == "walk" then lift, side, surge, pitch, yaw, roll, sy = Motion.Pose(m, t * 9, t)
    elseif MODE == "idle" then lift, side, surge, pitch, yaw, roll, sy = Motion.Idle(m, t + 20, nil, false)
    elseif MODE == "act" then lift, side, surge, pitch, yaw, roll, sy = Motion.Act(m, m.t.act, t % 1.5, 1)
    else lift, side, surge, pitch, yaw, roll, sy = Motion.Panic(m, t % 2.6, 1, 1) end
    lift += Motion.Stand(m, pitch, roll)
    local sxz = 1 / math.sqrt(sy)
    local cf = CFrame.new(x, lift + y0, z) * CFrame.Angles(0, -math.pi / 2 - 0.35, 0) * CFrame.new(side, 0, -surge) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll) * CFrame.new(0, h / 2 * sy, 0)
    print(string.format("M %d %s %.4f %.4f %.4f 0", s, fcf(cf), w * sxz, h * sy, d * sxz))
  end
  for r = 0, 1 do local z = 0
    for j = -9, 9 do
      local x = j * 6 - (if MODE == "walk" then (t * 9) % 12 else 0)
      local c = if j % 2 == 0 then ".25 .55 .22" else ".30 .62 .27"
      print("B " .. fcf(CFrame.new(x, -0.5 - 15 * r, z)) .. " 6 1 11 " .. c)
    end end
end
