os = setmetatable({ clock = function() return SERVER_TIME end }, { __index = os })
Vector3.yAxis = Vector3.new(0, 1, 0)
local BOUND = {}
SVC.RunService.BindToRenderStep = function(_, n, p, f) BOUND[n] = f end
Enum = setmetatable({ RenderPriority = { Camera = { Value = 200 } } }, { __index = getmetatable(Enum).__index })
SVC.ContentProvider = { PreloadAsync = function() end }
for s = 1, 150 do
  local m = Instance.new("Model") m.Name = string.format("S%03d_x", s) m:SetAttribute("Species", s)
  local b = Instance.new("MeshPart") b.Name = "Body" b.Size = Vector3.new(EXT[s][1], EXT[s][2], EXT[s][3]) b.TextureID = "x" b.Parent = m
  m.Parent = MESHFOLDER
end
function fcf(c) local p, x, y, z = c.Position, c.RightVector, c.UpVector, c.LookVector return string.format("%.4f %.4f %.4f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f %.5f", p.X, p.Y, p.Z, x.X, y.X, -z.X, x.Y, y.Y, -z.Y, x.Z, y.Z, -z.Z) end
function outBody(s, p, k) print(string.format("M %d %s %.4f %.4f %.4f %s", s, fcf(p.CFrame), p.Size.X, p.Size.Y, p.Size.Z, k or "0")) end
FPS = 30
function STEPBOUND(dt) for _, f in pairs(BOUND) do f(dt) end end
