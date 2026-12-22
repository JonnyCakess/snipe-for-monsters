-- renderer prelude: tagged UDim2s + instance registry
UDim2 = {
  new = function(a, b, c, d) return { xs = a or 0, xo = b or 0, ys = c or 0, yo = d or 0, __t = "UDim2" } end,
  fromScale = function(a, b) return { xs = a or 0, xo = 0, ys = b or 0, yo = 0, __t = "UDim2" } end,
  fromOffset = function(a, b) return { xs = 0, xo = a or 0, ys = 0, yo = b or 0, __t = "UDim2" } end,
}
COUNTS.inst = {}
local _new2 = Instance.new
Instance.new = function(cn)
  local o = _new2(cn)
  table.insert(COUNTS.inst, o)
  local pr = rawget(o, "_props")
  pr.IsA = function(self, c) return self.ClassName == c or (c == "BasePart" and (self.ClassName == "Part" or self.ClassName == "WedgePart" or self.ClassName == "CornerWedgePart")) end
  pr.PivotTo = function(self, cf)
    -- move all descendant parts rigidly by (cf * pivot:Inverse())
    rawset(self, "_pivotTo", cf)
  end
  pr.GetPivot = function(self) return rawget(self, "_pivotTo") or CFrame.new() end
  return o
end
-- CFrame inverse / PivotTo support (for ModelKit dummies)
do
  local Cm = getmetatable(CFrame.new())
  Cm.Inverse = function(c)
    local x, y, z = c.x, c.y, c.z
    -- transpose rotation
    local nx = Vector3.new(x.X, y.X, z.X)
    local ny = Vector3.new(x.Y, y.Y, z.Y)
    local nz = Vector3.new(x.Z, y.Z, z.Z)
    local p = c.p
    local np = -(nx * p.X + ny * p.Y + nz * p.Z)
    return CFrame.fromMatrix(np, nx, ny, nz)
  end
  Cm.ToWorldSpace = function(a, b) return a * b end
  Cm.ToObjectSpace = function(a, b) return a:Inverse() * b end
  Cm.PointToWorldSpace = function(a, v) return a * v end
  Cm.VectorToWorldSpace = function(a, v) return a.x * v.X + a.y * v.Y + a.z * v.Z end
  Cm.Lerp = function(a, b, t) return b end
end
local function descendantsParts(m)
  local out = {}
  for _, o in ipairs(COUNTS.all) do
    local n = rawget(o, "_parent")
    while n do if n == m then table.insert(out, o) break end n = rawget(n, "_parent") end
  end
  return out
end
local _new3 = Instance.new
Instance.new = function(cn)
  local o = _new3(cn)
  local pr = rawget(o, "_props")
  if (cn == "Part" or cn == "WedgePart" or cn == "CornerWedgePart") and pr.Transparency == nil then
    pr.Transparency = 0 -- v9: Roblox default (MonsterBuilder reads it with math.max)
  end
  if cn == "Model" then
    pr.GetPivot = function(self)
      local pp = rawget(self, "_props").PrimaryPart
      if pp and rawget(pp, "_props").CFrame then
        -- v9: honour the PrimaryPart's PivotOffset (MonsterBuilder: pivot = feet centre) like Roblox does
        local po = rawget(pp, "_props").PivotOffset
        if po then return rawget(pp, "_props").CFrame * po end
        return rawget(pp, "_props").CFrame
      end
      return CFrame.new()
    end
    pr.PivotTo = function(self, cf)
      local cur = self:GetPivot()
      local delta = cf * cur:Inverse()
      for _, p in ipairs(descendantsParts(self)) do
        local pp = rawget(p, "_props")
        if pp.CFrame then pp.CFrame = delta * pp.CFrame end
      end
    end
    pr.ScaleTo = function() end
    pr.GetScale = function() return 1 end
    pr.GetDescendants = function(self) return descendantsParts(self) end
    -- v9: axis-aligned bounds of the descendant parts (pen tags use the top height)
    pr.GetBoundingBox = function(self)
      local lo, hi = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
      for _, p in ipairs(descendantsParts(self)) do
        local pp = rawget(p, "_props")
        local cf, sz = pp.CFrame, pp.Size
        if cf and sz then
          for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz2 in ipairs({ -1, 1 }) do
            local c = cf * Vector3.new(sx * sz.X / 2, sy * sz.Y / 2, sz2 * sz.Z / 2)
            lo = Vector3.new(math.min(lo.X, c.X), math.min(lo.Y, c.Y), math.min(lo.Z, c.Z))
            hi = Vector3.new(math.max(hi.X, c.X), math.max(hi.Y, c.Y), math.max(hi.Z, c.Z))
          end end end
        end
      end
      if lo.X > hi.X then return CFrame.new(), Vector3.zero end
      return CFrame.new((lo + hi) * 0.5), hi - lo
    end
  end
  return o
end
-- module-level script.Parent lookups for optional modules (MonsterMeshes ...): not in this bundle
script = script or {Parent={FindFirstChild=function() return nil end}}
