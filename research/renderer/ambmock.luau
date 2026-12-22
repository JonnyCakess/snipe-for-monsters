-- v13 WP1 (opt-in, SFM_AMB_DUMP=1): CollectionService + attribute recording so Ambience tags can be dumped/tested
AMB_TAGS = {} -- inst -> { tag = true }
AMB_ATTRS = setmetatable({}, { __mode = "k" })
do
  local mt = getmetatable(Instance.new("Folder"))
  local idx = mt.__index
  mt.__index = function(t, k)
    if k == "SetAttribute" then return function(self, a, v) local at = AMB_ATTRS[self] or {} AMB_ATTRS[self] = at at[a] = v end end
    if k == "GetAttribute" then return function(self, a) local at = AMB_ATTRS[self] return at and at[a] end end
    return idx(t, k)
  end
end
SVC.CollectionService = {
  AddTag = function(_, inst, tag) local s = AMB_TAGS[inst] or {} AMB_TAGS[inst] = s s[tag] = true end,
  GetTagged = function(_, tag) local out = {} for i, s in pairs(AMB_TAGS) do if s[tag] then table.insert(out, i) end end return out end,
}
-- real GetChildren (the default mock returns {}) so PlotService's tree / awning tagging can be checked
do
  local Cm = getmetatable(CFrame.new())
  Cm.PointToObjectSpace = function(a, v) return a:Inverse() * v end
  local _newA = Instance.new
  Instance.new = function(cn)
    local o = _newA(cn)
    rawget(o, "_props").GetChildren = function(self)
      local out = {}
      for _, c in ipairs(COUNTS.inst) do if rawget(c, "_parent") == self then table.insert(out, c) end end
      return out
    end
    return o
  end
end
