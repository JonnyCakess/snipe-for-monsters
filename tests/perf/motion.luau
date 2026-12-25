-- v28: what is drawn must stay inside what counts as a hit (WildRenderer.NearRay with Config.HitEasy)
SOLVE_FROM = function() end
local checks, fails = 0, 0
local WHY = nil
local function check(c, m) checks += 1 if not c then fails += 1 print("FAIL", m) end end
local Config, Motion, VS = MOD("Config"), MOD("MonsterMotion"), MOD("VoxelSizes")
local grow = Config.HitEasy.grow
local gaits, worst, worstS, bad = {}, 0, 0, 0
for s = 1, #Config.Species do
  local h, w, d = VS[s][1], VS[s][2], VS[s][3]
  local m = Motion.New(s, Config.Species[s].feat, s * 13, h, w / 2, d / 2, 1.3)
  gaits[m.gait] = (gaits[m.gait] or 0) + 1
  local W = math.max(w, d) / 2
  local px, pn = nil, nil
  for i = 0, 1500 do
    local t = i / 60
    local lift, side, surge, pitch, yaw, roll, sy = Motion.Pose(m, t * 9, t)
    if not (lift > -0.01 and lift == lift and sy > 0.7 and sy < 1.25 and math.abs(yaw) < 0.6 and math.abs(pitch) < 0.35 and math.abs(roll) < 0.35) then bad += 1 end
    if math.abs(surge) > m.slack + 1e-6 or math.abs(side) > 0.07 * h then bad += 1 WHY = 'side' .. s .. m.gait end
    if px and math.abs(sy - px) > 0.22 then bad += 1 WHY = 'sy ' .. s .. m.gait .. ' ' .. px .. ' ' .. sy end -- no jumps between two frames
    if pn and math.abs(yaw - pn) > 0.16 then bad += 1 WHY = 'yaw ' .. s .. m.gait end
    px, pn = sy, yaw
    lift += Motion.Stand(m, pitch, roll)
    -- (the game adds 26 px on top) the middle of the drawn body and the middles of its six sides, as seen by the hit test (side / height, 1 = edge)
    local sxz = 1 / math.sqrt(sy)
    local T = CFrame.new(side, lift, -surge) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll)
    for _, q in ipairs({ { 0, 0.5, 0 }, { 0, 1, 0 }, { 0, 0, 0 }, { 0.5, 0.5, 0 }, { -0.5, 0.5, 0 }, { 0, 0.5, 0.5 }, { 0, 0.5, -0.5 } }) do
      local p = T * Vector3.new(q[1] * w * sxz, q[2] * h * sy, q[3] * d * sxz)
      -- seen from the ledge the walking axis (Z of the model) lies across the screen
      local score = math.max(math.abs(p.Z) / (W * grow), math.abs(p.Y - h / 2) / (h / 2 * grow))
      if score > worst then worst, worstS = score, s end
    end
  end
end
local n = 0
for _ in pairs(gaits) do n += 1 end
check(n == 8, "all eight gaits are used: " .. n)
check(bad == 0, bad .. " (" .. tostring(WHY) .. ") poses out of bounds or with a jump")
check(worst < 1.06, string.format("the drawn body leaves its hit area (%.2f, species %d)", worst, worstS))
-- a herd is never in step: same species, same place on the path, other seed
local a, b = Motion.New(24, nil, 3, 9, 4, 4, 1), Motion.New(24, nil, 11, 9, 4, 4, 1)
local dif = 0
for i = 1, 200 do dif += math.abs((Motion.Pose(a, i * 0.3, 0)) - (Motion.Pose(b, i * 0.3, 0))) end
check(dif > 5, "two of a kind walk in step")
for _, name in ipairs({ "stomp", "jump", "lunge", "swoop", "twitch" }) do -- starts and ends at rest
  for _, t in ipairs({ 0, Motion.ActTime[name] }) do
    local l, sd, su, p, y, r, sy = Motion.Act(a, name, t, 1)
    check(math.abs(l) + math.abs(sd) + math.abs(su) + math.abs(p) + math.abs(y) + math.abs(r) + math.abs(sy - 1) < 0.08, name .. " starts and ends at rest " .. t)
  end
end
print(string.format("drawn body uses at most %.0f %% of its hit area", worst * 100))
print("MOTION CHECKS " .. checks) print("MOTION FAILS " .. fails)
