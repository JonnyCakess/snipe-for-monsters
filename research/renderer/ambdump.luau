-- v13 WP1: dump tagged parts: T|id|tag1,tag2|attr=val;...
do
  local ids2 = {}
  local n = 0
  for _, o in ipairs(COUNTS.inst) do n += 1 ids2[o] = n end
  local function v(x)
    if type(x) == "table" and x.__t == "Vector3" then return string.format("V%.3f,%.3f,%.3f", x.X, x.Y, x.Z) end
    if type(x) == "table" and x.__t == "Color3" then return string.format("C%.3f,%.3f,%.3f", x.R, x.G, x.B) end
    return tostring(x)
  end
  for inst, s in pairs(AMB_TAGS) do
    local tags = {}
    for t in pairs(s) do table.insert(tags, t) end
    table.sort(tags)
    local at = {}
    for k, x in pairs(AMB_ATTRS[inst] or {}) do table.insert(at, k .. "=" .. v(x)) end
    table.sort(at)
    print("T|" .. tostring(ids2[inst]) .. "|" .. table.concat(tags, ",") .. "|" .. table.concat(at, ";"))
  end
end
