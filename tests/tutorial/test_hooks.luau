-- the hooks in the real ModeController: practice shots and training never reach the server, Aimed(), the old arrow
local pass, fail = 0, 0
local function check(c, what) if c then pass += 1 else fail += 1 print("FAIL: " .. what) end end
local calls, trained = 0, 0
INVOKE = function(n) if n == "Shoot" then calls += 1 end return { ok = false, reason = "COOLDOWN" } end
local model = Instance.new("Model") model:SetAttribute("WildId", 7)
local part = Instance.new("Part") part.Parent = model
local w = { id = 7, s = 1, b = 1, pos = Vector3.new(0, 0, -50), model = model }
local WR = require(Client.WildRenderer) WR.Get = function(id) return if id == 7 then w else nil end
local folder = Instance.new("Folder") model.Parent = folder folder.Parent = workspace WR.GetFolder = function() return folder end
RAYCAST = function() return { Position = Vector3.new(0, 3, -50), Instance = part } end
local arrows = nil WR.SetTutorialArrows = function(on) arrows = on end
local St = require(Client.Store) St.Get = function() return { range = 100, gun = 1, dum = 1, objective = { text = "SHOOT A MONSTER!", target = "snipe" } } end
local added = 0 St.AddRange = function(n) added += n end
local Inst = getmetatable(Instance.new("Folder")) function Inst:FireServer() if self.Name == "TrainHit" then trained += 1 end end
MC.Init()
LOCAL_PLAYER:SetAttribute("PlotIndex", 3)
local char = SPAWN("R15", 0, 4)
LOCAL_PLAYER.Character = char
MC.SetMode("snipe") RUN(3) check(MC.GetMode() == "snipe", "in the scope: " .. MC.GetMode())
check(MC.Aimed() == model, "Aimed") check(arrows == true, "old arrows without the tutorial")
MC.SetGuideArrow(false) RUN(0.1) check(arrows == false, "off while the tutorial is awake")
local asked = {}
MC.SetPractice(function(n) table.insert(asked, n) return true end)
binds.Shoot() RUN(0.5) check(calls == 0 and asked[1] == "Shoot", "practice shot: not sent") check(MC.GetMode() == "snipe", "still in the scope")
MC.SetPractice(function() return false end) RUN(1) binds.Shoot() RUN(0.5) check(calls == 1, "refused by the tutorial: a real shot") RUN(1)
MC.SetPractice(function() error("x") end) binds.Shoot() RUN(0.5) check(calls == 2, "an error never blocks a real shot") RUN(1)
MC.SetPractice(nil) binds.Shoot() RUN(0.5) check(calls == 3, "real shot") MC.SetMode("base") RUN(1)
local plots = Instance.new("Folder") plots.Name = "Plots" plots.Parent = workspace
local pm = Instance.new("Model") pm.Name = "Plot3" pm.Parent = plots local dm = Instance.new("Model") dm.Name = "Dummy" dm.Parent = pm
MC.SetPractice(function(n) return n == "Train" end) MC.SetMode("train") RUN(2) check(trained == 0 and added == 0, "practice training: nothing sent, no range")
MC.SetPractice(nil) RUN(1) check(trained > 0 and added == trained, "real training again: " .. trained)
-- WildRenderer.TutorialTarget (its own code, see run.sh)
CAM = { CFrame = CFrame.new(0, 13, -3), Position = nil } 
local E = { [1] = { pos = Vector3.new(30, 0, -20), h = 6, b = 1, model = model }, [2] = { pos = Vector3.new(4, 0, -60), h = 6, b = 1, model = model }, [3] = { pos = Vector3.new(0, 0, -50), h = 6, b = 2, model = model }, [4] = { pos = Vector3.new(0, 0, -50), h = 6, b = 1, model = model, hidden = true }, [5] = { pos = Vector3.new(39, 0, -60), h = 6, b = 1, model = model } }
local WT = TARGET_FN(E, 40, function() return 1 end)
workspace.CurrentCamera.CFrame = CFrame.new(0, 13, -3)
check(WT.TutorialTarget(nil) == E[2], "smallest turn, only what he can catch and see") check(WT.TutorialTarget(E[1]) == E[1], "keeps its choice") E[1].removed = true check(WT.TutorialTarget(E[1]) == E[2], "until it is gone")
check(#TASK_ERRORS == 0, "errors " .. tostring(TASK_ERRORS[1]))
print(("tutorial hooks test: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("failed") end
