local PS = MODS.PlotService
local ok, err = pcall(PS.Init)
io_lines = {}
local function out(s) print(s) end
print("#INIT", ok, err)
if PENEGGS then local okE, eE = pcall(PENEGGS) print("#PENEGGS", okE, eE) end
if PENFILL then local okF, eF = pcall(PENFILL) print("#PENFILL", okF, eF) end
local ids = {}
local nid = 0
for _, o in ipairs(COUNTS.inst) do nid += 1 ids[o] = nid end
local function f(x) return string.format("%.3f", x or 0) end
local function col(c) if not c then return "0.639,0.635,0.647" end return f(c.R)..","..f(c.G)..","..f(c.B) end
local function cfs(cf) return table.concat({f(cf.p.X),f(cf.p.Y),f(cf.p.Z),f(cf.x.X),f(cf.x.Y),f(cf.x.Z),f(cf.y.X),f(cf.y.Y),f(cf.y.Z),f(cf.z.X),f(cf.z.Y),f(cf.z.Z)}, ",") end
local function ud(u) if type(u) ~= "table" or u.__t ~= "UDim2" then return "0,0,0,0" end return f(u.xs)..","..f(u.xo)..","..f(u.ys)..","..f(u.yo) end
local function str(s) s = tostring(s or "") return (string.gsub(s, "[|\n]", " ")) end
local function pathOf(o)
  local t = {} local n = o
  for _ = 1, 4 do local p = rawget(n, "_parent") if not p or not rawget(p, "_props") then break end table.insert(t, 1, p._props.Name) n = p end
  return table.concat(t, "/") .. ":" .. tostring(o._props.Name)
end
for _, o in ipairs(COUNTS.inst) do
  local pr = rawget(o, "_props")
  local cn = o.ClassName
  local par = rawget(o, "_parent")
  local pid = par and ids[par] or 0
  if cn == "Part" or cn == "WedgePart" or cn == "CornerWedgePart" or cn == "SpawnLocation" then
    if pr.CFrame and pr.Size then
      out(table.concat({"P", ids[o], pid, cn, str(pr.Shape), cfs(pr.CFrame), f(pr.Size.X), f(pr.Size.Y), f(pr.Size.Z), col(pr.Color), f(pr.Transparency), str(pr.Material), str(pr.TopSurface), str(pr.FrontSurface), pathOf(o), str(pr.BottomSurface), str(pr.BackSurface), str(pr.LeftSurface), str(pr.RightSurface), tostring(ids[o])}, "|"))
    end
  elseif cn == "SpecialMesh" then
    out(table.concat({"M", ids[o], pid, str(pr.MeshType)}, "|"))
  elseif cn == "Model" then
    if rawget(o, "_pivotTo") then out("V|"..ids[o].."|"..pid.."|"..cfs(rawget(o, "_pivotTo"))) end
    out(table.concat({"O", ids[o], pid, "Model", str(pr.Name)}, "|"))
  elseif cn == "Folder" then
    out(table.concat({"O", ids[o], pid, "Folder", str(pr.Name)}, "|"))
  elseif cn == "SurfaceGui" then
    local ad = pr.Adornee and ids[pr.Adornee] or pid
    out(table.concat({"S", ids[o], ad, str(pr.Face), f(pr.PixelsPerStud or 50), str(pr.SizingMode), tostring(pr.Enabled ~= false), str(pr.Name), tostring(par ~= nil)}, "|"))
  elseif cn == "BillboardGui" then
    local ad = pr.Adornee and ids[pr.Adornee] or pid
    local so = pr.StudsOffset or Vector3.new(0,0,0)
    local eo = pr.StudsOffsetWorldSpace or Vector3.new(0,0,0)
    out(table.concat({"B", ids[o], ad, ud(pr.Size), f(so.X), f(so.Y), f(so.Z), f(eo.X), f(eo.Y), f(eo.Z), f(pr.MaxDistance or 1e9), tostring(pr.Enabled ~= false)}, "|"))
  elseif cn == "Frame" or cn == "TextLabel" or cn == "TextButton" or cn == "ImageLabel" or cn == "ImageButton" then
    out(table.concat({"F", ids[o], pid, cn, ud(pr.Position), ud(pr.Size), col(pr.BackgroundColor3 or Color3.new(1,1,1)), f(pr.BackgroundTransparency), col(pr.TextColor3), str(pr.Text), tostring(pr.Visible ~= false), pr.AnchorPoint and (f(pr.AnchorPoint.X)..","..f(pr.AnchorPoint.Y)) or "0,0", col(pr.ImageColor3), f(pr.ImageTransparency), tostring(pr.RichText == true), str(pr.TextXAlignment)}, "|"))
  elseif cn == "UIGradient" then
    local kp = {}
    local tr = pr.Transparency
    if type(tr) == "table" and tr.kp then for _, k in ipairs(tr.kp) do table.insert(kp, f(k.Time)..":"..f(k.Value)) end end
    local ckp = {}
    local c = pr.Color
    if type(c) == "table" then
      if c[1] and type(c[1]) == "table" and c[1][1] then for _, k in ipairs(c[1]) do if k[2] and k[2].R then table.insert(ckp, f(k[1])..":"..col(k[2])) end end
      elseif c[1] and c[1].R then table.insert(ckp, "0:"..col(c[1])) table.insert(ckp, "1:"..col(c[2] or c[1])) end
    end
    out(table.concat({"U", ids[o], pid, table.concat(kp, ";"), f(pr.Rotation), table.concat(ckp, ";")}, "|"))
  end
end

for i = 1, 6 do print("W|" .. i .. "|" .. cfs(MODS.Config.PlotOrigin(i))) end
print("#END")
