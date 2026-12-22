local A, F = TMODS.Ambience, TMODS.FxTier
local fails = 0
local function check(name, c, extra) if not c then fails += 1 end print(if c then "ok  " else "FAIL", name, extra or "") end
local function near(a, b) return (a - b).Magnitude < 1e-4 end
local REST, RCOL = {}, {}
for p in pairs(AMB_TAGS) do if p:IsA("BasePart") then REST[p] = p.CFrame RCOL[p] = p.Color end end
local function atRest() for p, cf in pairs(REST) do local c = p.CFrame if not (near(c.p, cf.p) and near(c.x, cf.x) and near(c.y, cf.y)) then return false end end return true end
local function colRest() for p, c in pairs(RCOL) do local d = p.Color if math.abs(d.R-c.R)+math.abs(d.G-c.G)+math.abs(d.B-c.B) > 1e-6 then return false end end return true end
local function cam(p, t) CAM.CFrame = CFrame.lookAt(p, t) end
local function run(sec, dt) dt = dt or 1/60 for _ = 1, math.floor(sec / dt + 0.5) do VT += dt HB:Fire(dt) end end
local V = Vector3.new

cam(V(-185, 22, 40), V(-185, 14, 100))
F.Init() A.Init()
local s = A.Stats()
check("tags picked up", s.tagged > 1000, s.tagged)
check("default tier FULL", F.Get() == "FULL" and s.running)
run(3)
s = A.Stats()
check("lobby animates", s.active > 0 and s.moved > 0 and s.critters == 12, `active={s.active} moved={s.moved} critters={s.critters}`)
check("active cap", s.active <= 450)
local far = 0
for p in pairs(MOVES) do if REST[p] and (REST[p].p - CAM.CFrame.p).Magnitude > 141 then far += 1 end end
check("nothing beyond radius 140 moved", far == 0)
check("ground pivots hold (rigid motion)", not atRest())

-- moving away restores the old area
local old = {} for p in pairs(MOVES) do if REST[p] then old[p] = true end end
cam(V(0, 13, -900), V(0, 11, -1000)) run(0.5)
local bad = 0
for p in pairs(old) do if (REST[p].p - CAM.CFrame.p).Magnitude > 145 and not near(p.CFrame.p, REST[p].p) then bad += 1 end end
check("parts left behind are back at rest", bad == 0, bad)

-- all 18 biomes: preset, critters, cost
local pc = A.Stats().presetChanges
local worst, wActive, wMoved, wEm, wRate = 0, 0, 0, 0, 0
for b = 1, 18 do
  local n, f = TMODS.Config.BiomeZ(b)
  cam(V(0, 13, n - 5), V(0, 11, n - 60)) local c0 = os.clock() run(2) local ms = (os.clock() - c0) * 1000 / 120
  s = A.Stats()
  local em, rate = 0, 0
  for _, e in ipairs(EMITTERS) do local r = rawget(e, "_props") if r.Enabled and rawget(e, "_parent").Name == "AmbientBox" then em += 1 rate += r.Rate end end
  worst = math.max(worst, ms) wActive = math.max(wActive, s.active) wMoved = math.max(wMoved, s.moved) wEm = math.max(wEm, em) wRate = math.max(wRate, rate)
  print(string.format("  biome %2d %-8s active=%3d moved=%3d colour=%2d critters=%2d rate=%.1f/s r=%.0f mock ms/frame=%.3f", b, A._PropKey(b), s.active, s.moved, s.colorActive, s.critters, rate, s.radius, ms))
end
check("preset swapped once per biome only", A.Stats().presetChanges - pc == 18, A.Stats().presetChanges - pc)
print("  WORST active", wActive, "moved", wMoved, "ambient emitters", wEm, "rate", wRate, "mock ms/frame (whole step)", worst)
local parts = 0
for _, o in ipairs(COUNTS.inst) do local n = o.Name if n == "Critter" or n == "CritterWing" or n == "TunnelEye" or n == "BurstHost" or n == "AmbientBox" or n == "AuroraHost" then parts += 1 end end
print("  client parts", parts, "emitters", #EMITTERS)
check("client budget (<=250 parts, <=6 emitters)", parts <= 250 and #EMITTERS <= 6)

-- throttling: every BulkMoveTo costs 1 ms of clock
cam(V(-185, 22, 40), V(-185, 14, 100)) run(12)
local r0 = A.Stats().radius
SLOW = 0.001 run(4) local r1 = A.Stats().radius SLOW = 0
check("throttle shrinks the radius", r1 < r0 and r1 >= 30, `{r0} -> {r1}`)

-- pet-the-world hooks
F.Set("Full")
cam(V(0, 13, -5), V(0, 11, -60)) run(3)
local tuft for p, t in pairs(AMB_TAGS) do if t.AmbBounce then tuft = AMB_ATTRS[p].AmbBase break end end
cam(tuft + V(0, 6, 25), tuft) run(1)
A.OnShot(tuft + V(1, 0, 0)) run(0.1)
check("shot kicks tufts", A.Stats().springs > 0 and SOUNDS.bounce_soft ~= nil, A.Stats().springs)
local n0 = A.Stats().shots A.OnShot(tuft + V(9, 0, 0)) A.OnShot(tuft + V(9, 0, 0))
check("duplicate shot ignored", A.Stats().shots == n0 + 1)
run(4) check("springs settle", A.Stats().springs == 0)
cam(V(0, 13, -5), V(0, 11, -60)) run(3) EMITS = {}
local hits, leaf, flee, shake = 0, 0, 0, 0
for i = 1, 60 do
  cam(V(0, 13, -30 * i), V(0, 11, -30 * i - 60)) run(2) EMITS = {} SOUNDS = {}
  A.OnShot(V((i * 13) % 70 - 35, 3, -30 * i - 45)) run(0.1)
  for _, e in ipairs(EMITS) do if e.name == "Leaves" then leaf += 1 end end
  if SOUNDS.critter_flee then flee += 1 end
  if A.Stats().springs > 0 then shake += 1 end
end
check("critters fled + leaves", flee > 30 and leaf > 25, `of 60 lane shots: critters flee {flee}, leaves {leaf}, wobble {shake}`)
EMITS = {}
A.OnFootstep(V(0, 12, 20)) A.OnFootstep(V(30, 12, 20)) run(1/60)
check("one dust burst per frame", #EMITS == 1) run(1/60)
check("second burst keeps its own position", #EMITS == 2 and EMITS[1].pos.X ~= EMITS[2].pos.X)

-- tunnel eyes: whole herd of biome 1, exit time vs WildPath
for k = 0, 7 do local w = { id = k, s = k + 1, b = 1, seed = k, t0 = VT - 500, half = 3, halfW = 2.4, h = 5 } w.pos = TMODS.WildPath.At(w, VT) WILDS[k] = w end
cam(V(0, 13, 0), V(0, 11, -60)) EMITS = {} local e0 = A.Stats().eyes local tS = VT
local exits, wasIn, lead, shownAt = 0, {}, 0, nil
local errMax = 0
for _ = 1, 60 * 40 do
  VT += 1/60
  for k, w in pairs(WILDS) do
    w.pos = TMODS.WildPath.At(w, VT)
    local inn = A._NoseX(w, VT) > 40
    if wasIn[k] and not inn and VT - tS > 0.7 then exits += 1 if A.Stats().eyesShown == 0 and #EMITS == 0 then print('  exit without eyes: wild', k, 'at t+', VT - tS) end end
    wasIn[k] = inn
  end
  HB:Fire(1/60)
  if A.Stats().eyesShown > 0 then lead += 1/60 end
end
local dust = 0 for _, e in ipairs(EMITS) do if e.name == "Dust" then dust += 1 errMax = math.max(errMax, math.abs(math.abs(e.pos.X) - 39.5)) end end
check("eyes for every tunnel exit", math.abs(A.Stats().eyes - e0 - exits) <= 1 and exits > 10, `exits={exits} eyes={A.Stats().eyes} dust={dust} peek={SOUNDS.tunnel_peek}`)
check("dust at the opening", dust >= exits - 2 and errMax < 0.01)
A.OnShot(WILDS[0].pos) check("flinch near a shot", FLINCH[0] ~= nil)

-- Lucky Skies
RSATTR.SFM_ServerLuck = 10 RSATTR.SFM_ServerLuckEnd = VT + 30 RSSIG.SFM_ServerLuckEnd:Fire()
check("lucky on + Grade pushed once", A.IsLuckySkies() and GRADE.n == 1 and A.Stats().aurora) run(5) check("still pushed once", GRADE.n == 1)
F.Set("Lite") check("LITE: no aurora", not A.Stats().aurora)
run(2) s = A.Stats() check("LITE limits", s.critters <= 6 and s.active <= 220 and s.radius <= 80, `r={s.radius} active={s.active}`)
run(30) check("lucky ends by itself", not A.IsLuckySkies() and GRADE.n == 0)

-- OFF = nothing runs
F.Set("Off")
check("OFF: Get() contract", F.Get() == "OFF")
check("OFF: no ambience loop", HB:Count() == 1, "only FxTier's sampler: " .. HB:Count())
check("OFF: every part at rest", atRest()) check("OFF: colours restored", colRest())
local on = 0 for _, e in ipairs(EMITTERS) do local r = rawget(e, "_props") if r.Enabled and (r.Rate or 0) > 0 then on += 1 end end
check("OFF: emitters off", on == 0)
local c0 = CALLS MOVES = {} EMITS = {} run(2) A.OnShot(V(0, 2, -50)) A.OnFootstep(V(0, 12, 20)) run(1)
check("OFF: zero moves / emits", CALLS == c0 and #EMITS == 0)
F.Set("auto") run(1) check("back to Auto runs again", A.Stats().running and A.Stats().active > 0, F.Label())

-- auto tier hysteresis
run(4, 1/30) check("30 fps -> LITE", F.Get() == "LITE", F.Get())
run(6, 1/15) check("15 fps -> OFF", F.Get() == "OFF", F.Get())
run(25, 1/60) check("recovers to FULL", F.Get() == "FULL", F.Get())
check("no warnings", WARNS == 0)

if FRAMES then
  local ids = {} for i, o in ipairs(COUNTS.inst) do ids[o] = i end
  local function cfs(c) return string.format("%.3f,%.3f,%.3f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f", c.p.X,c.p.Y,c.p.Z,c.x.X,c.x.Y,c.x.Z,c.y.X,c.y.Y,c.y.Z,c.z.X,c.z.Y,c.z.Z) end
  local function shoot(name, p, t, n)
    cam(p, t) run(3)
    for k = 1, n do
      if name == "eyes" then
        for _ = 1, 3000 do VT += 1/60 for _, w in pairs(WILDS) do w.pos = TMODS.WildPath.At(w, VT) end HB:Fire(1/60) if A.Stats().eyesShown >= (k == 1 and 1 or 0) then break end end
      else run(0.3) end
      print("@F|" .. name .. k .. "|" .. cfs(CAM.CFrame))
      for _, o in ipairs(COUNTS.inst) do
        local nm = o.Name
        local mine = nm == "Critter" or nm == "CritterWing" or nm == "TunnelEye"
        if (MOVES[o] and REST[o]) or (mine and o.CFrame.p.Y > -400 and (o.Transparency or 0) < 1) then
          local c = o.Color
          print("@P|" .. (mine and -1 or ids[o]) .. "|" .. cfs(o.CFrame) .. string.format("|%.3f,%.3f,%.3f|%.3f,%.3f,%.3f|%s", o.Size.X, o.Size.Y, o.Size.Z, c.R, c.G, c.B, tostring(o.Material)))
        end
      end
    end
  end
  F.Set("Full")
  shoot("lobby", V(-185, 20, 34), V(-185, 15, 66), 3)
  local n9 = TMODS.Config.BiomeZ(9)
  shoot("trench", V(0, 16, n9 - 5), V(44, 34, n9 - 75), 3)
  for k, w in pairs(WILDS) do w.t0 = VT - 500 end
  shoot("eyes", V(18, 6, -14), V(40, 4, -14), 1)
end
print("fails", fails) print("ALL DONE")
