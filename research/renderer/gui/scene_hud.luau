-- Scene (v19): the HUD as the player sees it. SCENE.snap = walk (guide line + plot tag + character) | event | train |
-- snipe | far (too far, lucky off) | world (prompts, pad sign, tags, reward mark, toasts). Run it through hud_shots.py.
-- The character and the plot tag stand where the default camera shows them (12.5 studs behind the head, 10 degrees down,
-- player at Config.PlotFrontCFrame). #CLEAR lines: does the guide line cover the plot tag / name tag, for many camera pitches.
local UI = CLIENT_UI
local Theme = require(UI:FindFirstChild("Theme"))
local Config = require(SHARED_FOLDER:FindFirstChild("Config"))
local Hud = require(UI:FindFirstChild("Hud"))
local Gloss = UI:FindFirstChild("Gloss") and require(UI:FindFirstChild("Gloss"))
local New, U, S = Theme.New, UDim2.fromOffset, UDim2.fromScale
local Players, UIS = game:GetService("Players"), game:GetService("UserInputService")
local mode, A = SCENE.snap, Vector2.new(SCENE.vw, SCENE.vh)
local phone = A.Y < 500 or A.X < 500
CAMERA.ViewportSize = A
if phone then
	UIS.TouchEnabled, UIS.KeyboardEnabled, UIS.MouseEnabled = true, false, false
	function UIS:GetLastInputType() return Enum.UserInputType.Touch end
end
function UIS:IsKeyDown(k) return mode == "snipe" and k == Enum.KeyCode.W end
local bp = Instance.new("Backpack") bp.Parent = Players.LocalPlayer
local char = Instance.new("Model") char.Name = "Char" rawget(Players.LocalPlayer, "_props").Character = char
local tool = Instance.new("Tool") tool.Name = "Blaster" tool.Parent = char

local portrait = A.Y > A.X
local s = math.clamp(if portrait then math.min(A.X / 620, A.Y / 1000) else math.min(A.X / 1000, A.Y / 560), 0.6, 1.25)
local W, H = A.X / s, A.Y / s
local screen = Instance.new("ScreenGui")
local world = New("Frame", { Name = "World", BackgroundTransparency = 1, Size = S(1, 1), ZIndex = 0, Parent = screen })
local full = New("Frame", { Name = "Full", BackgroundTransparency = 1, Size = S(1, 1), ZIndex = 1, Parent = screen })
local root = New("Frame", { Name = "Root", BackgroundTransparency = 1, Size = U(W, H), ZIndex = 2, Parent = screen })
New("UIScale", { Scale = s, Parent = root })

local now = os.time()
local function pet(sp, m) return { id = sp * 10 + m, s = sp, z = 2, m = m } end
local new = mode == "walk"
SNAP = {
	range = if new then 12 else 1.4e5, unlocked = if new then 1 else 6, cash = 121e3, income = 100, dum = 4, gun = 3, guns = { true, true, true }, ownedGuns = 3, cashMul = 2, rangeMul = 2,
	luckyCharges = if mode == "walk" or mode == "event" then 0 else 3, lucky = 4, luckyN = if mode == "event" then 200 else 20, luckyOn = mode ~= "far", cap = 10, pen = {}, idx = {},
	bag = if mode == "event" then { pet(6, 1), pet(12, 5), pet(21, 3), pet(30, 2), pet(39, 4), pet(48, 1), pet(47, 6) } else { pet(2, 1), pet(6, 3) },
	eggs = if mode == "event" then { Scaled = 3, Rainbow = 1 } else {}, eggSlots = {}, objective = { text = "Train to 25 range!", target = "train", n = 3 },
	nextEvent = { id = "Blizzard", at = now + 209 }, seen = true, quests = {}, ev = { candy = 512, buys = {} },
}
if mode == "event" then SNAP.event = { id = "Blizzard", name = "BLIZZARD", endsAt = now + 192 } SNAP.objective = { text = "PEN FULL! OPEN PETS, PRESS EQUIP BEST!", target = "pets", n = 5 } end
if mode == "train" then SNAP.train2xEnd = now + 272 end

do local RS = game:GetService("ReplicatedStorage")
	pcall(function() RS:SetAttribute("SFM_BossAt", now + 754) if mode == "event" or mode == "train" then RS:SetAttribute("SFM_Boss", "8:1:" .. now + 100 .. ":5000") RS:SetAttribute("SFM_BossHp", 3100) SNAP.friends = 2 end end)
end
SNAP.streak = { day = 2, ready = true } SNAP.tutorial = 5
local ctx: any = { root = root, full = full, s = s, W = W, H = H, portrait = portrait, topInset = 64 / s, topFreeL = 170 / s, topFreeR = 70 / s, Fire = function() end,
	Action = function() end, Toast = function() end, OpenPanel = function() end, IsBusy = function() return false end }
Hud.Init(ctx)
Hud.SetMode(if mode == "train" then "train" elseif mode == "snipe" or mode == "far" then "snipe" else "base")
Hud.Layout(W, H, s, A, portrait)
Hud.SetZoom(if mode == "snipe" then 0.62 else 0)
Hud.SetBiome(if mode == "far" then 5 else 2)
for _ = 1, 3 do Hud.Step(0.2, SCENE_MODAL) end
if mode == "far" then Hud.SetAim({ tooFar = true, need = 45000 }) end
local hud = root:FindFirstChild("Hud")
for _, n in ipairs({ "Top", "Bottom", "Left", "Right" }) do -- (20000 px frames are too much for the renderer)
	local f = full:FindFirstChild("Scope"):FindFirstChild(n)
	f.Size = U(math.min(f.Size.X.Offset, 1500), math.min(f.Size.Y.Offset, 1500))
end
if mode == "train" then hud:FindFirstChild("Train2x").Visible = true end
if A.X > 1000 or mode == "event" then -- the ADMIN button of PanelAdmin
	Players.LocalPlayer:SetAttribute("SFM_Admin", true)
	rawget(Players.LocalPlayer, "_props").GetAttributeChangedSignal = function() return NEW_SIGNAL() end
	local spawn0 = task.spawn
	task.spawn = function() end -- (its luck banner loop never ends in the mock)
	print("#SIG admin", pcall(function() require(UI:FindFirstChild("PanelAdmin")).Init(ctx) end))
	task.spawn = spawn0
	Hud.Layout(W, H, s, A, portrait) -- (ChildAdded does not fire here)
end

-- Roblox top bar + phone controls
local function dot(x, y, w, h, a) local f = New("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = a or 0.35, BorderSizePixel = 0, Position = U(x, y), Size = U(w, h), ZIndex = 9, Parent = screen }) Theme.Corner(f, UDim.new(0.5, 0)) end
dot(16, 12, 44, 44) dot(68, 12, 96, 44)
if phone and not (mode == "snipe" or mode == "far") then dot(A.X - 95, A.Y - 90, 70, 70, 0.6) end

local function face(parent, x, y, k) -- blocky player
	local function b(c, bx, by, w, h) New("Frame", { BackgroundColor3 = Color3.fromHex(c), BorderSizePixel = 0, Position = U(x + bx * k, y + by * k), Size = U(w * k, h * k), Parent = parent }) end
	b("2a5bb0", -1, 1.2, 2, 2) b("ffcc4d", -2, 1.2, 1, 2) b("ffcc4d", 1, 1.2, 1, 2) b("2d8a3a", -1, 3.2, 2, 2) b("ffcc4d", -0.6, 0, 1.2, 1.2)
end
-- plot tag in the default camera: focus = head (0, 17, -6 + 0), looking at +z with pitch p; returns centre and px per stud
local function tagAt(p)
	local px = A.Y / 2 / math.tan(math.rad(35))
	local fy, fz = 17, -6 -- (camera focus, plot-local)
	local cy, cz = fy + 12.5 * math.sin(p), fz - 12.5 * math.cos(p)
	local dy, dz = 36 - cy, 42 - cz
	local depth = dz * math.cos(p) - dy * math.sin(p)
	local up = dz * math.sin(p) + dy * math.cos(p)
	return A.Y / 2 - up / depth * px, px / depth
end
if mode == "walk" or mode == "event" then
	local pill = hud:FindFirstChild("ObjectivePill")
	local cy = pill.Position.Y.Offset * s
	local hh = pill.Size.Y.Offset * s / 2 + 6
	local bad = 0
	for deg = -25, 60, 5 do
		local y, k = tagAt(math.rad(deg))
		if y - 7.5 * k < cy + hh and y + 7.5 * k > cy - hh then bad += 1 print("#SIG guide line over the plot tag at pitch " .. deg) end
	end
	local headTop = A.Y / 2 - 60
	print(string.format("#SIG CLEAR %dx%d: guide line at %.0f-%.0f px, bad pitches %d, feet at %.0f px, clear of the character %s", A.X, A.Y, cy - hh, cy + hh, bad,
		A.Y / 2 + 3.9 / 12.5 * A.Y / 2 / math.tan(math.rad(35)), tostring(cy - hh > headTop + 60)))
	local k0 = A.Y / 2 / math.tan(math.rad(35)) / 12.5
	face(world, A.X / 2, A.Y / 2 - 0.6 * k0, k0)
	local y, k = tagAt(math.rad(10))
	local board = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = U(A.X / 2, y), Size = U(16 * k, 15 * k), Parent = world })
	Theme.Text({ Text = "BakedCake", Size = S(0.8, 0.12), Position = S(0.1, 0), Max = 60, Stroke = 2, Parent = board })
	local r = New("Frame", { BackgroundColor3 = Color3.fromHex("9fd8ff"), AnchorPoint = Vector2.new(0.5, 0), Position = S(0.5, 0.14), Size = S(0.54, 0.58), Parent = board })
	Theme.Corner(r, UDim.new(0.5, 0)) Theme.Stroke(r, 4, Color3.fromHex("3fe03f"), true) Theme.Text({ Text = "picture", Max = 16, Stroke = 1, Parent = r })
	Theme.Text({ Text = "$121/s (x2)", Size = S(1, 0.24), Position = S(0, 0.74), Color = Color3.fromHex("6dff5a"), Max = 80, Stroke = 3, Parent = board })
end

pcall(function() for _ = 1, 30 do game:GetService("RunService").Heartbeat:Fire(1 / 60) game:GetService("RunService").RenderStepped:Fire(1 / 60) end end) -- (Thumbs fills its pictures per frame)
local PG = Players.LocalPlayer:FindFirstChild("PlayerGui")
local function mount(g, x, y, bw, bh) -- show a BillboardGui as a frame
	local f = New("Frame", { BackgroundTransparency = 1, Position = U(x, y), Size = if bw then U(bw, bh) else g.Size, ZIndex = 5, Parent = screen })
	for _, c in ipairs(g:GetChildren()) do c.Parent = f end
end
if mode == "world" then
	hud:FindFirstChild("ObjectivePill").Visible = false
	local PPS = SERVICE_PPS
	local PromptUI = require(CLIENT:FindFirstChild("PromptUI"))
	PromptUI.Init()
	for i, p in ipairs({ { "Open", "Gun Shop" }, { "Sell", "Sell Monsters" }, { "Talk", "Monster Hunter" }, { "Manage", "My Monsters" }, { "Snipe!", "Snipe Zone" } }) do
		local part = Instance.new("Part")
		local pr = Instance.new("ProximityPrompt")
		pr.Parent = part
		pr.Style, pr.ActionText, pr.ObjectText = Enum.ProximityPromptStyle.Custom, p[1], p[2]
		pr.KeyboardKeyCode, pr.GamepadKeyCode = { Name = "E", Value = 101 }, { Name = "ButtonX" }
		pr.PromptButtonHoldBegan, pr.PromptButtonHoldEnded, pr.Triggered = NEW_SIGNAL(), NEW_SIGNAL(), NEW_SIGNAL()
		PPS.PromptShown:Fire(pr, if phone then Enum.ProximityPromptInputType.Touch else Enum.ProximityPromptInputType.Keyboard)
		local g = PG:FindFirstChild("Prompt")
		mount(g, A.X * 0.17 + ((i - 1) % 3) * 160, A.Y * 0.32 + ((i - 1) // 3) * 84)
		g.Parent = nil
	end
	rawset(PG, "ClassName", "PlayerGui")
	local TD = require(CLIENT:FindFirstChild("TagDisplay"))
	local list = {}
	function Players:GetPlayers() return list end
	for i, def in ipairs(Config.Tags) do
		local p = Instance.new("Folder")
		rawget(p, "_props").UserId = i
		p:SetAttribute("SFM_TagShown", def.id)
		local c = Instance.new("Model") local h = Instance.new("Part") h.Name = "Head" h.Parent = c
		rawget(p, "_props").Character = c
		rawget(p, "_props").GetAttributeChangedSignal = function() return NEW_SIGNAL() end
		p.CharacterAdded, p.CharacterRemoving = NEW_SIGNAL(), NEW_SIGNAL()
		table.insert(list, p)
	end
	TD.Init()
	local x = A.X * 0.17
	for i = 1, #Config.Tags do
		local g = PG:FindFirstChild("Tag_" .. i)
		if g then local w = g.Size.X.Offset mount(g, x, A.Y * 0.24) x += w + 6 end
	end
	local HM = require(CLIENT:FindFirstChild("HunterMark"))
	SNAP.questsDone = 1
	local head = Instance.new("Part") head.Name = "Head"
	local m = Instance.new("Model") m.Name = "BountyHunter" head.Parent = m
	function workspace:GetDescendants() return { m } end
	HM.Init()
	local g = PG:FindFirstChild("HunterRewardMark")
	mount(g, A.X * 0.6, A.Y * 0.34, 90, 90)
	mount({ GetChildren = function() return {} end }, 0, 0, 1, 1)
	if Gloss and not SCENE_BEFORE then
		local h = New("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0.5, -240, 0, H * 0.62), Size = U(480, 150), Parent = root })
		New("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), Parent = h })
		for i, t in ipairs({ { "Blizzard starts in 1:00", "blue", "i", "gold" }, { "Quest complete! +$1.2M", "green", "!", "gold" }, { "Not enough cash!", "red", "!", "gold" } }) do
			Gloss.Toast({ Parent = h, Text = t[1], Color = t[2], Icon = t[3], IconColor = t[4], Max = 22, Size = U(Theme.TextWidth(t[1], 22) + 90, 44), LayoutOrder = i })
		end
	end
end
print("#SIG hud instances " .. #screen:GetDescendants())
gui_dump(screen, '{"vw":' .. SCENE.vw .. ',"vh":' .. SCENE.vh .. "}")
