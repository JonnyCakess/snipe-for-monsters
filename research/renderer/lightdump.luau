-- v13 WP3: run Server/Atmosphere.Apply() against the recording Lighting mock (extra.luau LIGHT_PROPS) and print
-- L|<owner>|<prop>|<value> lines: owner = Lighting or the effect's ClassName. render.py reads them.
local okA, errA = pcall(MODS.Atmosphere.Apply)
if not okA then print("#LIGHT_ERR", errA) end
local function v2s(v)
  if type(v) == "number" then return string.format("%.4f", v) end
  if type(v) == "table" and v.R then return string.format("%.4f,%.4f,%.4f", v.R, v.G, v.B) end
  if type(v) == "boolean" then return tostring(v) end
  return nil
end
for k, v in pairs(LIGHT_PROPS) do
  local s = v2s(v)
  if s then print("L|Lighting|" .. k .. "|" .. s) end
end
for _, o in ipairs(COUNTS.inst) do
  if rawget(o, "_parent") == SVC.Lighting then
    for k, v in pairs(rawget(o, "_props")) do
      local s = v2s(v)
      if s then print("L|" .. o.ClassName .. "|" .. k .. "|" .. s) end
    end
  end
end
