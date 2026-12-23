-- the name tag over a held monster, with the real UI kit. SCENE.snap = "species-size-mutation"
local HP = require(CLIENT:FindFirstChild("HoldPet"))
local s, z, m = string.match(SCENE.snap, "(%d+)-(%d+)-(%d+)")
local pg = Instance.new("PlayerGui") pg.Parent = game:GetService("Players").LocalPlayer
local head = Instance.new("Part")
local g = HP._test.buildTag({ id = 1, s = tonumber(s), z = tonumber(z), m = tonumber(m) }, head, 2, 0)
local screen = Instance.new("ScreenGui")
for _, c in ipairs(g:GetChildren()) do c.Parent = screen end
gui_dump(screen, '{"scroll":0}')
