-- the Backpack window on the real UI kit: what it lists, sorting, what HOLD sends, live marks, text and finger sizes on a phone
local pass, fail = 0, 0
local function check(c, what) if c then pass += 1 else fail += 1 print("FAIL: " .. what) end end
local Kit = require(CLIENT_UI:FindFirstChild("PanelKit"))
local PB = require(CLIENT_UI:FindFirstChild("PanelBackpack"))
local Config = require(SHARED_FOLDER:FindFirstChild("Config"))
local me = game:GetService("Players").LocalPlayer
local attr = NEW_SIGNAL()
rawget(me, "_props").GetAttributeChangedSignal = function() return attr end
local function pet(id, s, z, m) return { id = id, s = s, z = z or 1, m = m or 1 } end
local snap = { pen = { pet(1, 47, 4, 5), false, pet(2, 3) }, bag = { pet(3, 10), pet(4, 8, 8), pet(5, 20, 1, 4), pet(6, 2) } }
local sent, closed, opened, holder = {}, 0, nil, nil
local build
local c: any
local api = { Action = function(n, arg, cb) table.insert(sent, { n, arg }) if cb then cb({ ok = true }) end end, Close = function() closed += 1 end, Open = function(n) opened = n end, Refresh = function() build() end }
local screen = Instance.new("ScreenGui")
local scale = Instance.new("UIScale")
local root = Instance.new("Frame") root.Parent = screen scale.Parent = root
local function window(s, w, h) scale.Scale = s c = { cw = w - 24, ch = h - 72, w = w, h = h, live = {}, firstBuild = true, alive = true, win = Kit.Window(root, { title = "Backpack", header = "orange", icon = "backpack", w = w, h = h, onClose = function() end }) } end
function build() for _, x in ipairs(c.win.Content:GetChildren()) do x:Destroy() end local r = PB.Backpack(c.win.Content, snap, c, api) c.firstBuild = false return r end
local function find(n) return c.win.Content:FindFirstChild(n, true) end
local function btn(n) return find(n):FindFirstChild("Btn", true) end
local function order() local t = {} for _, r in ipairs(find("Scroll"):GetChildren()) do if r.Name == "Row" then for _, x in ipairs(r:GetChildren()) do table.insert(t, tonumber(string.sub(x.Name, 4))) end end end return t end
local function hold(v) me:SetAttribute("SFM_Hold", v) attr:Fire() end

window(1.25, 860, 540) build()
check(#order() == 6, "all six are there: " .. #order())
local prev = math.huge
local by = {} for _, l in ipairs({ snap.pen, snap.bag }) do for _, p in ipairs(l) do if p then by[p.id] = p end end end
for _, id in ipairs(order()) do local i = Config.PetIncome(by[id]) check(i <= prev, "best first") prev = i end
check(find("Pet1"):FindFirstChild("Pen") ~= nil and find("Pet3"):FindFirstChild("Pen") == nil, "pen ones are marked")
btn("Sortnew").Activated:Fire() local o = order() check(o[1] == 6 and o[6] == 1, "newest first")
btn("Sortrare").Activated:Fire() prev = math.huge for _, id in ipairs(order()) do local i = Config.Odds(by[id]) check(i <= prev, "rarest first") prev = i end
btn("Showpen").Activated:Fire() check(#order() == 2, "only the pen") btn("Showbag").Activated:Fire() check(#order() == 4, "only the backpack") btn("Showall").Activated:Fire()

find("Pet5").Activated:Fire()
check(find("MonsterName").Text == Config.Species[20].name, "tile shows its monster")
check(find("Hold"):FindFirstChild("Label", true).Text == "HOLD", "HOLD")
btn("Hold").Activated:Fire()
check(sent[1] and sent[1][1] == "HoldPet" and sent[1][2] == 5 and closed == 1, "HOLD sends only the id and closes")
hold("5:20:1:4")
check(find("Hold"):FindFirstChild("Label", true).Text == "PUT AWAY" and find("Pet5"):FindFirstChild("InHands") ~= nil, "button and mark follow the hands")
btn("Hold").Activated:Fire() check(sent[2][2] == false and closed == 1, "PUT AWAY sends false and stays open")
find("Pet3").Activated:Fire() check(find("Hold"):FindFirstChild("Label", true).Text == "HOLD", "another one: HOLD again")
hold(nil) check(find("Pet5"):FindFirstChild("InHands") == nil, "mark gone")
btn("MyMonsters").Activated:Fire() check(opened == "Animals", "link to My Monsters")
check(PB.BackpackSig(snap) ~= PB.BackpackSig({ pen = snap.pen, bag = {} }), "signature follows the inventory")
-- the shown one is sold
table.remove(snap.bag, 1) build() check(find("MonsterName") ~= nil and find("Pet3") == nil, "sold: another one is shown")
hold("4:8:8:1") c.firstBuild = true build() check(find("MonsterName").Text == Config.Species[8].name, "opens on the one in the hands") hold(nil)

-- phone 844 x 390
c.win.Overlay:Destroy() window(390 / 560, 860, 530) build()
for _, d in ipairs(c.win.Content:GetDescendants()) do
	if d:IsA("TextLabel") and d.Text ~= "" then
		local k = d:FindFirstChildOfClass("UITextSizeConstraint")
		check((if k then k.MaxTextSize else d.TextSize) * scale.Scale >= 11, "text size of " .. d.Name .. " " .. d.Text)
	end
end
for _, n in ipairs({ "Hold", "MyMonsters", "Sortbest", "Showpen" }) do
	local h, b = find(n), btn(n)
	check((h.Size.Y.Offset * b.Size.Y.Scale + b.Size.Y.Offset) * scale.Scale >= 43.5, n .. " is a finger high")
end
snap = { pen = { false, false }, bag = {} } build()
check(find("Go") ~= nil and find("Chosen") == nil, "empty state") btn("Go").Activated:Fire() check(closed == 2, "GO SNIPE closes")
build() snap.bag = { pet(9, 1) } build() btn("Showpen").Activated:Fire() check(find("Note") ~= nil, "friendly note for an empty filter")
print(("backpack window test: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("failed") end
