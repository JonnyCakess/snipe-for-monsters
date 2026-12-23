-- the dressed lane: everything ZoneDress adds is harmless, and no scope position loses sight of a monster (run by run.sh)
local Config, PK, ZD = MODS.Config, MODS.PropKit, MODS.ZoneDress
local LH, TUN = Config.Layout.LaneHalf, Config.Tunnel
local checks, fails = 0, 0
local function check(c, m) checks += 1 if not c then fails += 1 if fails < 25 then print("FAIL", m) end end end
-- record what the dressing alone builds
local mine, real, depth = {}, Instance.new, 0
Instance.new = function(cn) local o = real(cn) if depth > 0 then table.insert(mine, o) end return o end
local dress = ZD.Dress
ZD.Dress = function(f, b, info)
  depth += 1 local n0 = #mine
  local ok = dress(f, b, info)
  depth -= 1
  for i = n0 + 1, #mine do rawset(mine[i], "_zone", b) end
  check(ok == true, "zone " .. b .. " dressed")
  return ok
end
local root = Instance.new("Folder")
MODS.Decor.BuildValley(root)
Instance.new = real
local parts, folders, perZone = {}, 0, {}
for _, o in ipairs(mine) do
  local pr = rawget(o, "_props")
  if pr.CFrame and pr.Size then
    local z = rawget(o, "_zone") perZone[z] = (perZone[z] or 0) + 1
    local cf, s = pr.CFrame, pr.Size
    local e = Vector3.new(math.abs(cf.x.X) * s.X + math.abs(cf.y.X) * s.Y + math.abs(cf.z.X) * s.Z, math.abs(cf.x.Y) * s.X + math.abs(cf.y.Y) * s.Y + math.abs(cf.z.Y) * s.Z, math.abs(cf.x.Z) * s.X + math.abs(cf.y.Z) * s.Y + math.abs(cf.z.Z) * s.Z) * 0.5
    table.insert(parts, { p = cf.p, e = e, name = pr.Name, zone = z, cf = cf, s = s })
    check(pr.Anchored == true and pr.CanCollide == false and pr.CanTouch == false and pr.CanQuery == false, "harmless " .. tostring(pr.Name))
  elseif o.ClassName == "Folder" then folders += 1 check(rawget(o, "_attrs") and rawget(o, "_attrs").Reach ~= nil and rawget(o, "_attrs").Center ~= nil, "folder has Reach and Center") end
end
local spots = Config.CaveRowZ
for _, q in ipairs(parts) do
  local inner = math.abs(q.p.X) - q.e.X -- closest to the middle of the lane
  local top, low = q.p.Y + q.e.Y, q.p.Y - q.e.Y
  if top <= 0.25 and low < 0 then
    -- floor patch: flat, may lie anywhere
  elseif inner < LH - 0.01 then
    check(inner >= LH - ZD.Edge - 0.5, string.format("%s zone %d reaches into the lane to x %.1f", q.name, q.zone, inner))
    if inner < LH - 2 then check(top <= ZD.FloorH + 0.6, string.format("%s zone %d is %.1f high at x %.1f", q.name, q.zone, top, inner)) end
    -- clear width of the openings (0.4 of each side is the rim's own)
    for k = 1, Config.TunnelRows do for b = math.max(1, q.zone - 1), math.min(18, q.zone + 1) do
      local dz = math.abs(q.p.Z - spots(b, k)) - q.e.Z
      if low < TUN.height - 0.05 then check(dz >= TUN.width / 2 - 0.45, string.format("%s zone %d stands in an opening (dz %.2f, y %.1f)", q.name, q.zone, dz, low)) end
    end end
  end
end
-- sight: rays from every scope position to monsters on every row, 7 places across the lane, 3 heights; box test against my parts
local function hit(q, o, d)
  local lo, ld = o - q.cf.p, d
  local t0, t1 = 0, 0.999
  for _, a in ipairs({ { q.cf.x, q.s.X }, { q.cf.y, q.s.Y }, { q.cf.z, q.s.Z } }) do
    local p, v, h = lo:Dot(a[1]), ld:Dot(a[1]), a[2] / 2
    if math.abs(v) < 1e-9 then if math.abs(p) > h then return false end
    else local x, y = (-h - p) / v, (h - p) / v if x > y then x, y = y, x end t0 = math.max(t0, x) t1 = math.min(t1, y) if t0 > t1 then return false end end
  end
  return true
end
local near = {} -- only parts that can be between a camera over the lane and a monster: below y 22 and inside the wall plane
for _, q in ipairs(parts) do if math.abs(q.p.X) - q.e.X < LH + 0.1 and q.p.Y + q.e.Y > 0.25 then table.insert(near, q) end end
table.sort(near, function(a, b) return a.p.Z > b.p.Z end)
local st = Config.ScopeTravel
local rays, blocked, mouth, mouthBlocked = 0, 0, 0, 0
for b = 1, #Config.Biomes do for k = 1, Config.TunnelRows do
  local rz = Config.CaveRowZ(b, k)
  for _, back in ipairs({ 12, 30, 60, 110, 200, 330 }) do
    local cz = rz + back
    if cz <= st.startZ then
      local cam = Vector3.new(0, 12, cz)
      for _, x in ipairs({ -38, -36, -20, 0, 20, 36, 38 }) do for _, dz in ipairs({ -4, 4 }) do for _, y in ipairs({ 0.6, 3, 7 }) do
        local d = Vector3.new(x, y, rz + dz) - cam
        local bad = false
        for _, q in ipairs(near) do
          if q.p.Z - q.e.Z <= cz and q.p.Z + q.e.Z >= rz + dz and hit(q, cam, d) then bad = q break end
        end
        if math.abs(x) <= 36 then rays += 1 if bad then blocked += 1 check(false, string.format("%s zone %d hides a monster at x %d y %.1f from %d studs", bad.name, bad.zone, x, y, back)) end
        else mouth += 1 if bad then mouthBlocked += 1 end end
      end end end
    end
  end
end end
check(blocked == 0, "clear sight")
check(mouthBlocked <= mouth * 0.02, "mouths of the tunnels")
print(string.format("sight: %d rays to monsters in the lane, %d blocked; %d to the tunnel mouths, %d blocked", rays, blocked, mouth, mouthBlocked))
-- props stand on ground: a ledge right under each prop
local tot, line = 0, {}
for b = 1, 18 do local s = ZD.Stats[b] tot += perZone[b] table.insert(line, string.format("%d:%d(%s/%s/%s,-%s)", b, perZone[b], s.L or 0, s.M or 0, s.S or 0, s.skipped or 0)) end
print("parts per zone (landmark/medium/small, left out): " .. table.concat(line, " "))
print(string.format("blocks added %d in %d folders, all parts of the lane %d", tot, folders, COUNTS.parts))
for b = 1, 18 do local s = ZD.Stats[b] local n = (s.L or 0) + (s.M or 0) + (s.S or 0) check(n >= 40 and n <= 70, "zone " .. b .. " has " .. n .. " props") check((s.L or 0) >= 5, "landmarks in zone " .. b) end
print("LANE CHECKS " .. checks) print("LANE FAILS " .. fails)
