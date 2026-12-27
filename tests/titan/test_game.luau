-- the real MonsterMeshes + WildRenderer + PenLod with bone meshes: they are found, step, and their soles stand still in the world
local pass, fail = 0, 0
local function check(c, w) if c then pass += 1 else fail += 1 print("FAIL " .. w) end end
os = setmetatable({ clock = function() return SERVER_TIME end }, { __index = os })
Vector3.yAxis = Vector3.new(0, 1, 0)
local BOUND = {}
SVC.RunService.BindToRenderStep = function(_, n, p, f) BOUND[n] = f end
Enum = setmetatable({ RenderPriority = { Camera = { Value = 200 } } }, { __index = getmetatable(Enum).__index })
SVC.ContentProvider = { PreloadAsync = function() end }
FILL(MESHFOLDER)
local TQ = {}
task = { spawn = function(f, ...) local co = coroutine.create(f) coroutine.resume(co, ...) if coroutine.status(co) ~= "dead" then table.insert(TQ, co) end end, wait = function() coroutine.yield() end, delay = function() end, defer = function(f) f() end }
local function tq() local q = TQ TQ = {} for _, co in ipairs(q) do coroutine.resume(co) if coroutine.status(co) ~= "dead" then table.insert(TQ, co) end end end
SOLVE_FROM = function() end
local MB, Rig = MOD("MonsterBuilder"), MOD("CreatureRig")
local function world(b) local W = b.CFrame * b.Transform local q = b.Parent while q.ClassName == "Bone" do W = q.CFrame * q.Transform * W q = q.Parent end return q.CFrame * W end
-- every species in every mutation keeps its bones, at the right scale
for s = 1, 150 do
	for _, mut in ipairs({ 1, 3 }) do
		local m = MB.Build(s, mut)
		local r = Rig.Of(m)
		check(r ~= nil, "species " .. s .. " has no rig")
		if r then
			local H = m:GetAttribute("MeshH")
			for _, l in ipairs(r.legs) do check(l.c.p.Y > -0.02 * H and l.c.p.Y < 0.45 * H and math.abs(l.c.p.X) < m:GetAttribute("MeshW"), "species " .. s .. " ankle out of place") end
			local shell = m:FindFirstChild("MutationSkin")
			if shell then check(#r.twins == #RIGS[s].bones, "species " .. s .. " shell has " .. #r.twins .. " bones") end
		end
	end
end
workspace._p.BulkMoveTo = function(_, parts, cfs) for i, p in ipairs(parts) do p._p.CFrame = cfs[i] end end
local FF, STEPS, HEARD = MOD('Footfall'), 0, 0
local ffs = FF.Step
FF.Step = function(...) STEPS += 1 local r = ffs(...) if r then HEARD += 1 end return r end
local WR = MOD("WildRenderer")
WR.Init()
SERVER_TIME = 5002
local list = {}
for i, s in ipairs({ 5, 13, 24, 34, 58, 98, 102, 116, 21, 71, 4, 150, 8, 100, 48, 74 }) do table.insert(list, { id = i, s = s, b = 1 + (i - 1) // 8, seed = (i - 1) % 8 + 8 * (i * 37 % 1000), t0 = -100 }) end
SPAWN_CB(list)
local cam = workspace.CurrentCamera
cam._p.ViewportSize = Vector2.new(1280, 720) cam._p.FieldOfView = 34
local function step() SERVER_TIME += 1 / 60 cam._p.CFrame = CFrame.lookAt(Vector3.new(0, 13, -3), Vector3.new(0, 3, -66)) for _, f in pairs(BOUND) do f(1 / 60) end tq() HB(1 / 60) end
for _ = 1, 60 do step() end
local folder = WR.GetFolder()
local last, still, moved, shown = {}, 0, 0, {}
local slip = 0
for f = 1, 600 do
	step()
	for _, m in ipairs(folder:GetChildren()) do
		local b = m:FindFirstChild("Body")
		if b and m:GetAttribute("WildId") then
			for _, d in ipairs(b:GetDescendants()) do
				local i, k = string.match(d.Name, "Leg(%d+)(C)$")
				if i then
					local p = world(d).Position
					local key = d
					local q = last[key]
					if q then
						local v = (p - q).Magnitude
						if v < 0.01 then still += 1 elseif v > 0.05 then moved += 1 end
						if v > 0 then shown[m:GetAttribute("WildId")] = true end
					end
					last[key] = p
				end
			end
		end
	end
	if f == 200 then WR.Flinch(3, 1) WR.Flinch(5, 0.7) end
	if f == 300 then WR.Remove(2, true) end
end
local n = 0 for _ in pairs(shown) do n += 1 end
print("lane: feet standing " .. still .. ", stepping " .. moved .. ", monsters seen walking " .. n)
print('footfall asked ' .. STEPS .. ', heard ' .. HEARD .. ' in 11 s')
check(HEARD > 5 and HEARD <= 9 * 13, 'footsteps are heard, not too many')
check(n >= 4 and still > 0.25 * moved, "feet in the lane stand and step")
print(string.format("titan in the game: %d passed, %d failed", pass, fail))
