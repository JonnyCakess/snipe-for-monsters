-- Snipe for Monsters :: the moving tutorial (v21). Nothing to read: it SHOWS the one thing to do next, in the world (trail of
-- brick arrows, Client/TutorialTrail) and on the screen (hands and controls, UI/TutorialArt). Only a picture over the server's
-- steps (Config.Tutorial, Config.Guide): it never does anything for the player, never blocks a click, never holds the camera
-- or the legs, and waits quietly while the player does something else.
--
-- What is shown comes fresh from the server's snapshot, so a rejoin goes on at the right step:
--   objective.target  snipe | dummySign | train | gunShop | chest | pets | hunter      tutSkip = SKIP was pressed, for good
-- and out of that, ten times a second, ONE scene (decide):
--   walk    trail + big arrow + ring; no step for 3 s: the real controls move (keys / thumb on the stick / left stick)
--   press   hand on the sign's button, or E / tap / X on the prompt pill
--   look    arrived, but the button is out of the picture: which way to turn
--   ui      hand on a button of a window, the rest a little darker (clicks still go everywhere)
--   aim     ring closing round the monster that needs the smallest turn, the control moves that way; shoot = it is in the cross
--   train   hand taps the dummy, a flag on the bar marks 25      leave = hand on LEAVE when the training is done
--   luck    first catches: points at the dice total, then beside the growing egg (never on top of it, no time added)
--   earn    after the first catch: coins fly from the monster in the pen to the cash
--   wait    not enough cash yet: a bar with the price
-- A finished step gets one check mark (0.8 s). REPLAY (Help, Admin > SERVER) shows all steps again: practice, the actions of
-- the shown step are played but not sent to the server (UI.SetGate, ModeController.SetPractice), so nothing changes.
-- Asleep = no connections per frame, no parts, no gui. Words: Config.TutorialWords.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
local Client = script.Parent
local Store = require(Client:WaitForChild("Store")) :: any
local FxTier = require(Client:WaitForChild("FxTier")) :: any
local UI = require(Client:WaitForChild("UI")) :: any
local Mode = require(Client:WaitForChild("ModeController")) :: any
local Wild = require(Client:WaitForChild("WildRenderer")) :: any
local Trail = require(Client:WaitForChild("TutorialTrail")) :: any
local UIF = Client:WaitForChild("UI")
local Theme = require(UIF:WaitForChild("Theme")) :: any
local Gloss = require(UIF:WaitForChild("Gloss")) :: any
local Widgets = require(UIF:WaitForChild("Widgets")) :: any
local Hud = require(UIF:WaitForChild("Hud")) :: any
local Panels = require(UIF:WaitForChild("Panels")) :: any
local Art = require(UIF:WaitForChild("TutorialArt")) :: any

local Tutorial = {}
local player = Players.LocalPlayer
local New = Theme.New
local WORDS = Config.TutorialWords
local L = Config.Layout
local MID = Vector2.new(0.5, 0.5)

local IDLE = 3 -- seconds without a step until the controls are shown (1.2 when the target is out of sight)
local SIGN_REACH = 15
local EARN_T, LUCK_T = 2.8, 3.6

-- objective target -> where it is and what is pressed there
local SPOTS: { [string]: any } = {
	snipe = { anchor = "ObjSnipe" },
	dummySign = { anchor = "ObjDummySign", sign = "SignPanel_BuyDummySign", action = "BuyDummySign" },
	train = { anchor = "ObjTrain" },
	gunShop = { anchor = "ObjGunShop", prompt = "Prompt_Guns", panel = "Guns" },
	chest = { anchor = "ObjChest", prompt = "Prompt_Chest" },
	pets = { panel = "Animals" },
	hunter = { anchor = "ObjHunter", prompt = "Prompt_Quests", panel = "Quests" },
}
local GUIDE = { chest = true, equip = true, hunter = true }

----------------------------------------------------------------------------
-- state
----------------------------------------------------------------------------
local step: string? = nil -- target of the shown step
local lastN: number? = nil
local lastStep: string? = nil
local awake = false
local renderConn: RBXScriptConnection? = nil
local scene, sceneArg, sceneAt = "none", nil :: any, 0
local lastDecide = 0
local stampAt: number? = nil
local stamps = 0
local earnLeft = false -- the first monster has just been caught: show the coins once
local caught = 0 -- catches seen while the tutorial was awake
local trainedHere = false -- the training step ended while the player still stands in the circle
local donePanel: string? = nil -- the window of a finished step is still open
local movedAt, lastPos = 0, nil :: Vector3?
local target: any = nil -- wild to aim at
local aimedAt = 0
local sure = -100 -- SKIP pressed once at this time
local replay: any = nil -- { i, list, hits, at }
local padPicked: any = nil

local W: { [string]: any } = {} -- widgets
local gui: ScreenGui? = nil
local root: Frame? = nil
local trail: any = nil

----------------------------------------------------------------------------
-- small helpers
----------------------------------------------------------------------------
local function clock(): number
	return os.clock()
end

local function device(): string
	local n = UserInputService:GetLastInputType().Name
	if string.sub(n, 1, 7) == "Gamepad" then return "pad" end
	if n == "Touch" or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) then return "touch" end
	if n == "None" and UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then return "pad" end
	return "mouse"
end

-- "ButtonX" -> what is printed on this gamepad
local PAD_TEXT: { [string]: string } = { ButtonCross = "X", ButtonSquare = "[]", ButtonCircle = "O", ButtonTriangle = "/\\", ButtonR2 = "R2", ButtonRT = "RT" }
local function padText(key: Enum.KeyCode): string
	local s = ""
	pcall(function() s = UserInputService:GetStringForKeyCode(key) end)
	if s == "" then s = key.Name end
	return PAD_TEXT[s] or (string.gsub(s, "^Button", ""))
end

local function viewport(): Vector2
	local cam = workspace.CurrentCamera
	return if cam then cam.ViewportSize else Vector2.new(1280, 720)
end

-- pixels per design unit, the same rule as UI/init layout()
local function unit(): number
	local v = viewport()
	return math.clamp(if v.Y > v.X then math.min(v.X / 620, v.Y / 1000) else math.min(v.X / 1000, v.Y / 560), 0.6, 1.25)
end

local function body(): (BasePart?, Vector3?)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or hum.Health <= 0 or not hrp or not hrp:IsA("BasePart") then return nil, nil end
	return hrp, hrp.Position
end

local function plotModel(): Instance?
	local i = player:GetAttribute("PlotIndex")
	local plots = workspace:FindFirstChild("Plots")
	return if plots and type(i) == "number" then plots:FindFirstChild("Plot" .. i) else nil
end

-- world objects of the steps, looked up at most twice a second
local cache: { [string]: { at: number, inst: Instance? } } = {}
local function find(name: string, shared: boolean?): Instance?
	local c = cache[name]
	if c and ((c.inst and c.inst.Parent) or clock() - c.at < 0.5) then return c.inst end
	local base = if shared then workspace else plotModel()
	local inst = base and base:FindFirstChild(name, true)
	cache[name] = { at = clock(), inst = inst }
	return inst
end

local function screen(name: string): Instance?
	local pg = player:FindFirstChild("PlayerGui")
	local g = pg and pg:FindFirstChild("SnipeUI")
	return g and g:FindFirstChild(name, true)
end

-- pixels in our own gui: centre x, y and size of a gui object; nil when it is not on the screen
local function rect(o: Instance?): (number?, number, number, number)
	if not o or not root or not o:IsA("GuiObject") then return nil, 0, 0, 0 end
	local p: Instance? = o
	while p and p:IsA("GuiObject") do
		if not p.Visible then return nil, 0, 0, 0 end
		p = p.Parent
	end
	if not p then return nil, 0, 0, 0 end
	local s = o.AbsoluteSize
	if s.X < 2 or s.Y < 2 then return nil, 0, 0, 0 end
	local at = o.AbsolutePosition - root.AbsolutePosition
	return at.X + s.X / 2, at.Y + s.Y / 2, s.X, s.Y
end

-- world point -> pixels; on = in front of the camera and inside the picture
local function project(p: Vector3): (number, number, boolean, number)
	local cam = workspace.CurrentCamera
	if not cam then return 0, 0, false, 1 end
	local v = cam:WorldToViewportPoint(p)
	local s = cam.ViewportSize
	return v.X, v.Y, v.Z > 0.5 and v.X > 20 and v.Y > 20 and v.X < s.X - 20 and v.Y < s.Y - 20, v.Z
end

-- direction in the picture (x right, y down) to a point of the world, also when it is behind the camera
local function towards(p: Vector3): Vector2
	local cam = workspace.CurrentCamera
	local r = (cam :: Camera).CFrame:PointToObjectSpace(p)
	local d = Vector2.new(r.X, -r.Y)
	if r.Z > -1 then d = Vector2.new(if r.X >= 0 then 1 else -1, 0) end
	return if d.Magnitude > 1e-3 then d / d.Magnitude else Vector2.new(1, 0)
end

-- a catch is being shown (dice, egg, card); an open window alone does not count
local function rolling(): boolean
	return Mode.IsCinematic() or (UI.IsBusy() and not Panels.IsModal())
end

local function ease(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

----------------------------------------------------------------------------
-- layer and widgets (made when first needed, all gone when the tutorial sleeps)
----------------------------------------------------------------------------
local function make(name: string, fn: () -> any): any
	if not W[name] then
		W[name] = fn()
		if W[name].Holder then Art.Quiet(W[name].Holder) end
	end
	return W[name]
end

local used: { [string]: boolean } = {}
local function show(name: string, fn: () -> any): any
	local w = make(name, fn)
	used[name] = true
	w.Holder.Visible = true
	return w
end
local function place(w: any, x: number, y: number)
	w.Holder.Position = UDim2.fromOffset(x, y)
end

local function hand(): any
	return show("hand", function() return Art.Hand(root, math.floor(92 * unit()), 40) end)
end

-- the two buttons of the tutorial: SKIP (press twice) and, during a replay, NEXT
local advance: () -> ()
local stopReplay: () -> ()

local function skip()
	if clock() - sure > 3 then
		sure = clock()
		return
	end
	sure = -100
	if replay then
		stopReplay()
	else
		UI.Action("SkipTutorial")
		local snap = Store.Get()
		if snap then snap.tutSkip = true end -- (the next snapshot says the same)
		Tutorial._refresh(snap)
	end
end

local function smallButton(name: string, text: string, color: string, fn: () -> ()): any
	return make(name, function()
		local h = New("Frame", { Name = name, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(10, 10), ZIndex = 30, Visible = false, Parent = root })
		local scale = Theme.ScaleOf(h)
		scale.Scale = unit()
		local b = Gloss.BubbleButton({ Name = "Button", Parent = h, Color = color, Text = text, Max = 19, Size = UDim2.fromOffset(74, 36), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5),
			Radius = 13, Glint = false, Shadow = false, ZIndex = 30, OnClick = fn })
		Gloss.Touch(b.Btn, nil, 36, unit())
		return { Button = b, Frame = h }
	end)
end

local function layButtons(now: number)
	local dev = device()
	local u = unit()
	local mode = Mode.GetMode()
	local x, y, w = rect(screen("ObjectivePill"))
	if not x then
		x, y, w = rect(screen("Leave"))
		if not x or (not replay) then x = nil end
	end
	local on = x ~= nil and not Mode.IsCinematic() and not UI.IsBusy() and not UI.IsPanelOpen() and (mode == "base" or replay ~= nil)
	local b = smallButton("skip", WORDS.skip, "white", skip)
	local asking = now - sure < 3
	local label = if asking then WORDS.sure else WORDS.skip
	if dev == "pad" then label = "< " .. label end
	if b.text ~= label then
		b.text = label
		b.Button:SetText(label)
		b.Button:SetColor(if asking then "red" else "white")
		b.Button.Label.TextColor3 = if asking then Color3.new(1, 1, 1) else Gloss.Palettes.white.ink
		local st = b.Button.Label:FindFirstChildOfClass("UIStroke")
		if st then st.Enabled = asking end
	end
	b.Frame.Visible = on
	local left = if x then x + w / 2 + 8 * u else 0
	if on then b.Frame.Position = UDim2.fromOffset(left + (if replay then 92 * u else 0), y) end
	if replay then
		local n = smallButton("next", WORDS.next, "green", function() advance() end)
		local t = if dev == "pad" then WORDS.next .. " >" elseif dev == "mouse" then WORDS.next .. " (N)" else WORDS.next
		if n.text ~= t then
			n.text = t
			n.Button:SetText(t)
			n.Button.Holder.Size = UDim2.fromOffset(86, 36)
		end
		n.Frame.Visible = on
		if on then n.Frame.Position = UDim2.fromOffset(left, y) end
	elseif W.next then
		W.next.Frame.Visible = false
	end
end

----------------------------------------------------------------------------
-- scenes: draw(now, t = seconds since it began)
----------------------------------------------------------------------------
local Draw: { [string]: (number, number, any) -> () } = {}

-- the real controls, moving: d = which way to walk in the picture (x right, y down)
local function walkControls(now: number, d: Vector2)
	local v, u, dev = viewport(), unit(), device()
	local beat = now % 1.1
	local push = if beat < 0.7 then 1 else 0
	if dev == "mouse" then
		local px = math.floor(50 * u)
		local cx, cy = v.X * 0.5 - 205 * u, v.Y * 0.62
		for _, k in ipairs({ { "W", 0, -1, d.Y < -0.38 }, { "A", -1, 0, d.X < -0.38 }, { "S", 0, 0, d.Y > 0.38 }, { "D", 1, 0, d.X > 0.38 } }) do
			local key = show("key" .. k[1], function() return Art.Key(root, "Key" .. k[1], k[1] :: string, px, 34) end)
			place(key, cx + (k[2] :: number) * px * 1.12, cy + (k[3] :: number) * px * 1.12)
			key:Press((k[4] :: boolean) and push == 1)
		end
	else
		local px = math.floor((if dev == "touch" then 124 else 104) * u)
		local portrait = v.Y > v.X
		local x, y = if dev == "touch" then v.X * (if portrait then 0.3 else 0.24) else v.X * 0.5 - 205 * u, v.Y * (if portrait then 0.7 else 0.64)
		local s = show("stick" .. dev, function() return Art.Stick(root, px, 34, if dev == "pad" then "L" else nil) end)
		local go = d * (if beat < 0.3 then ease(beat / 0.3) elseif beat < 0.85 then 1 else ease((1.1 - beat) / 0.25))
		place(s, x, y)
		s:Set(go)
		if dev == "touch" then
			local h = hand()
			h:Down()
			place(h, x + go.X * px * 0.3, y + go.Y * px * 0.3)
		end
	end
end

function Draw.walk(now: number, _t: number, arg: any)
	local _, pos = body()
	local cam = workspace.CurrentCamera
	if not pos or not cam then return end
	if not trail then trail = Trail.new(workspace) end
	trail:Aim(arg.spot, arg.ring, arg.tip)
	used.trail = true
	trail:Step(now, pos, cam.CFrame.Position, FxTier.Get())
	local _, _, seen = project(arg.tip or arg.spot)
	local h = trail:Heading()
	if h and now - movedAt > (if seen then IDLE else 1.2) and trail:Length() > 2 then
		local f = cam.CFrame.LookVector
		local fwd = Vector3.new(f.X, 0, f.Z)
		fwd = if fwd.Magnitude > 0.05 then fwd.Unit else Vector3.new(0, 0, -1)
		local right = Vector3.new(-fwd.Z, 0, fwd.X)
		walkControls(now, Vector2.new(h:Dot(right), -h:Dot(fwd)))
	end
end

function Draw.press(now: number, t: number, arg: any)
	local x, y = arg.x, arg.y
	if arg.part then
		x, y = project(if arg.sign then (arg.part :: BasePart).CFrame * arg.offset else arg.part.Position)
	end
	local dev, u = device(), unit()
	if arg.sign then
		if dev == "pad" then
			local k = show("pad", function() return Art.Key(root, "PadX", padText(Enum.KeyCode.ButtonX), math.floor(64 * u), 36, true, "blue") end)
			place(k, x, y)
			k:Press(t % 1 > 0.5)
		else
			local h = hand()
			place(h, x, y)
			h:Tap(t)
		end
		return
	end
	-- the prompt pill stands on its point: TOP 20 + the button (PromptUI)
	if dev == "touch" then
		local h = hand()
		place(h, x + 8, y - 20)
		h:Tap(t)
		return
	end
	local px = math.floor(62 * u)
	local k = if dev == "pad"
		then show("pad", function() return Art.Key(root, "PadX", padText(Enum.KeyCode.ButtonX), math.floor(64 * u), 36, true, "blue") end)
		else show("keyE", function() return Art.Key(root, "KeyE", "E", px, 36) end)
	local cy = y + px * 0.62
	place(k, x, cy)
	if dev == "pad" then
		k:Press(t % 1 > 0.5)
	else
		local h = hand()
		place(h, x + px * 0.27, cy + px * 0.26)
		k:Press(h:Tap(t))
	end
end

-- arrived, but the button is outside the picture: three arrow heads at the edge, the way the camera has to turn
function Draw.look(now: number, _t: number, arg: any)
	local v, u = viewport(), unit()
	local side = if towards(arg.part.Position).X >= 0 then 1 else -1
	local s = 58 * u
	local w = show("look", function()
		local o = New("Frame", { Name = "Look", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 32, Visible = false, Parent = root })
		local l = {}
		for i = 1, 3 do l[i] = Art.Chevron(o, math.floor(s), 32) end
		return { Holder = o, List = l }
	end)
	for i, f in ipairs(w.List) do
		local k = (now * 0.8 + i / 3) % 1
		f.Visible = true
		f.Rotation = if side > 0 then 0 else 180
		f.Position = UDim2.fromOffset(v.X * 0.5 + side * (s * 1.6 + math.min(v.X * 0.2, 190 * u) * k), v.Y * 0.4)
	end
end

-- everything but the button a little darker: four sheets round it that let every click through
local function dimAround(x: number, y: number, w: number, h: number)
	local v, m = viewport(), 7 * unit()
	local d = make("dim", function()
		local f = { Sheets = {} }
		for i = 1, 4 do
			f.Sheets[i] = New("Frame", { Name = "Dim" .. i, BackgroundColor3 = Color3.fromRGB(8, 8, 30), BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 5, Visible = false, Parent = root })
			Art.Quiet(f.Sheets[i])
		end
		return f
	end)
	local x0, x1, y0, y1 = x - w / 2 - m, x + w / 2 + m, y - h / 2 - m, y + h / 2 + m
	for i, r in ipairs({ { 0, 0, v.X, y0 }, { 0, y1, v.X, v.Y - y1 }, { 0, y0, x0, y1 - y0 }, { x1, y0, v.X - x1, y1 - y0 } }) do
		local s = d.Sheets[i]
		s.Position, s.Size, s.Visible = UDim2.fromOffset(r[1], r[2]), UDim2.fromOffset(math.max(0, r[3]), math.max(0, r[4])), true
	end
	used.dim = true
end

function Draw.ui(_now: number, t: number, arg: any)
	local x, y, w, h = rect(arg.button)
	if not x then return end
	if arg.dim then dimAround(x, y, w, h) end
	local u = unit()
	if device() == "pad" then
		local k = show("padA", function() return Art.Key(root, "PadA", padText(arg.key or Enum.KeyCode.ButtonA), math.floor(58 * u), 36, true, if arg.key then "gold" else "green") end)
		k:SetText(padText(arg.key or Enum.KeyCode.ButtonA))
		place(k, x + (if arg.left then -1 else 1) * (w / 2 + 34 * u), y)
		k:Press(t % 1 > 0.5)
		if arg.dim and padPicked ~= arg.button and GuiService.SelectedObject == nil then
			padPicked = arg.button -- (once: the stick has something to start from)
			local b = if arg.button:IsA("GuiButton") then arg.button else arg.button:FindFirstChildWhichIsA("GuiButton", true)
			if b then GuiService.SelectedObject = b end
		end
		return
	end
	local g = hand()
	-- (from above at the lower edge of the screen, where the hand would hang out of the picture)
	local low = y + 100 * u > viewport().Y
	place(g, x + math.min(w * 0.16, 26 * u) * (if low or x + 110 * u > viewport().X then -1 else 1), y + h * (if low then -0.1 else 0.12))
	g:Tap(t, nil, low)
end

local function wildMid(e: any): Vector3
	return e.pos + Vector3.new(0, (e.h or 7) * 0.5, 0)
end

local function wildRadius(e: any, depth: number): number
	local cam = workspace.CurrentCamera :: Camera
	local k = cam.ViewportSize.Y / (2 * math.max(depth, 1) * math.tan(math.rad(cam.FieldOfView) / 2))
	return math.max(26 * unit(), (e.h or 7) * 0.72 * k)
end

function Draw.aim(now: number, _t: number, e: any)
	local v, u, dev = viewport(), unit(), device()
	local mid = wildMid(e)
	local x, y, on, depth = project(mid)
	local c = v / 2
	local lens = math.min(v.Y * 0.445, v.X * 0.45)
	local ring = make("ring", function() return Art.Ring(root, 20, Color3.fromRGB(255, 226, 52), math.max(3, 5 * u)) end)
	if on and (Vector2.new(x, y) - c).Magnitude < lens - 10 then
		local a = (now % 1.3) / 1.3
		local r = wildRadius(e, depth)
		ring:Set(x, y, r * (1 + 1.6 * (1 - ease(a / 0.6))), if a < 0.12 then 1 - a / 0.12 elseif a > 0.9 then (a - 0.9) * 10 else 0)
		used.ring = true
	end
	-- the control goes the way the scope has to go, comes back and does it again
	local d = towards(mid)
	local a = (now % 1.4) / 1.4
	local go = if a < 0.62 then ease(a / 0.62) else 1
	local at = Vector2.new(c.X, c.Y + lens * (if dev == "touch" then 0.32 else 0.55)) -- (clear of LEAVE)
	local reach = 84 * u
	if dev == "pad" then
		local s = show("stickR", function() return Art.Stick(root, math.floor(104 * u), 30, "R") end)
		place(s, at.X, at.Y)
		s:Set(d * (if a < 0.8 then ease(a / 0.3) else ease((1 - a) / 0.2)))
		return
	end
	local p = at + d * (reach * (go - 0.5))
	if dev == "touch" then
		local h = hand()
		h:Down()
		place(h, p.X, p.Y)
	else
		local m = show("mouse", function() return Art.Mouse(root, math.floor(96 * u), 30) end)
		m:Press(false)
		place(m, p.X, p.Y)
	end
	-- three arrow heads run from the cross to the monster
	local r = if on then wildRadius(e, depth) else 0
	local len = if on then math.min((Vector2.new(x, y) - c).Magnitude - r, lens) else lens * 0.9
	local s = 34 * u
	local ch = show("chevrons", function()
		local o = New("Frame", { Name = "Way", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 21, Visible = false, Parent = root })
		local l = {}
		for i = 1, 3 do l[i] = Art.Chevron(o, math.floor(s), 21) end
		return { Holder = o, List = l }
	end)
	for i, f in ipairs(ch.List) do
		local k = (now * 0.9 + i / 3) % 1
		local q = c + d * (s * 0.8 + math.max(0, len - s * 1.4) * k)
		f.Visible = len > s * (0.6 + i)
		f.Position, f.Rotation = UDim2.fromOffset(q.X, q.Y), math.deg(math.atan2(d.Y, d.X))
	end
end

function Draw.shoot(now: number, t: number, e: any)
	local v, u, dev = viewport(), unit(), device()
	local c = v / 2
	if e then
		local x, y, on, depth = project(wildMid(e))
		if on then
			local ring = make("ringHit", function() return Art.Ring(root, 20, Color3.fromRGB(110, 240, 80), math.max(4, 6 * u)) end)
			ring:Set(x, y, wildRadius(e, depth) * (1.05 + 0.06 * math.sin(now * 10)), 0)
			used.ringHit = true
		end
	end
	local lens = math.min(v.Y * 0.445, v.X * 0.45)
	if dev == "touch" then
		local x, y = rect(screen("Shoot"))
		local h = hand()
		local low = x ~= nil and y + 90 * u > v.Y
		place(h, x or c.X, if x then y - 14 * u else c.Y)
		h:Tap(t, 0.7, low)
	elseif dev == "pad" then
		local k = show("padR", function() return Art.Key(root, "PadR2", padText(Enum.KeyCode.ButtonR2), math.floor(66 * u), 30, false, "red") end)
		place(k, c.X, c.Y + lens * 0.55)
		k:Press(t % 0.7 < 0.35)
	else
		local m = show("mouse", function() return Art.Mouse(root, math.floor(96 * u), 30) end)
		place(m, c.X, c.Y + lens * 0.55)
		m:Press(t % 0.7 < 0.35)
	end
end

function Draw.train(_now: number, t: number)
	local plot = plotModel()
	local dummy = plot and plot:FindFirstChild("Dummy")
	local at = dummy and dummy:FindFirstChild("Target", true)
	local u, dev = unit(), device()
	local pos: Vector3? = if at and at:IsA("Attachment") then at.WorldPosition elseif dummy then ((dummy :: any):GetPivot().Position + Vector3.new(0, 4, 0)) else nil
	if pos then
		local x, y, on = project(pos)
		if on then
			if dev == "pad" then
				local k = show("padR", function() return Art.Key(root, "PadR2", padText(Enum.KeyCode.ButtonR2), math.floor(66 * u), 30, false, "red") end)
				place(k, x + 60 * u, y + 40 * u)
				k:Press(t % 0.7 < 0.35)
			else
				local h = hand()
				place(h, x + 6 * u, y + 4 * u)
				h:Tap(t, 0.7)
			end
		end
	end
	-- the goal: a flag on the end of the range bar
	local x, y, w, h = rect(screen("RangeBar"))
	if x then
		local f = show("flag", function()
			local px = 46 * u
			local o = New("Frame", { Name = "Goal", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.12, 0.85), Size = UDim2.fromOffset(px, px), ZIndex = 30, Visible = false, Parent = root })
			for pass = 1, 2 do
				local g = if pass == 1 then 5 * u else 0
				local ink = Gloss.Palettes.red.ink
				for _, b in ipairs({ { 0.12, 0.5, 0.1, 1, if pass == 1 then ink else Color3.new(1, 1, 1) }, { 0.52, 0.3, 0.72, 0.5, if pass == 1 then ink else Color3.fromRGB(255, 70, 80) } }) do
					local q = New("Frame", { Name = "Bit", BackgroundColor3 = b[5], BorderSizePixel = 0, AnchorPoint = MID, Position = UDim2.fromScale(b[1] :: number, b[2] :: number),
						Size = UDim2.new(b[3] :: number, g, b[4] :: number, g), ZIndex = 30 + pass, Parent = o })
					Theme.Corner(q, UDim.new(0, 3 * u + g / 2))
				end
			end
			Theme.Text({ Name = "N", Text = tostring((Config.Tutorial and Config.Tutorial.range) or 25), Size = UDim2.fromScale(0.62, 0.44), Position = UDim2.fromScale(0.52, 0.3), AnchorPoint = MID, Max = 40, Stroke = 0,
				ZIndex = 34, Parent = o })
			return { Holder = o }
		end)
		place(f, x + w / 2 + 9 * u, y + h * 0.5)
		f.Holder.Rotation = 7 * math.sin(t * 3.2)
	end
end

local function callout(): any
	return show("callout", function()
		local u = unit()
		local o = New("Frame", { Name = "Callout", BackgroundTransparency = 1, AnchorPoint = MID, Size = UDim2.fromOffset(10, 10), ZIndex = 30, Visible = false, Parent = root })
		local s = Theme.ScaleOf(o)
		s.Scale = u
		local b = Gloss.Bubble({ Name = "Bubble", Parent = o, Color = "gold", Size = UDim2.fromOffset(196, 100), AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Radius = 22, Glint = false, ZIndex = 30 })
		Widgets.DieIcon(2, { Parent = b.Content, Size = 44, Value = 5, Position = UDim2.fromOffset(40, 33), AnchorPoint = MID, ZIndex = 36 })
		local ch = Art.Chevron(b.Content, 28, 36)
		ch.Position, ch.Visible = UDim2.fromOffset(88, 33), true
		local egg = Widgets.Icon("egg", b.Content, UDim2.fromOffset(58, 52), UDim2.fromOffset(143, 60), Vector2.new(0.5, 1), 36)
		Theme.Text({ Name = "Words", Text = WORDS.luck, Size = UDim2.new(1, -14, 0, 26), Position = UDim2.new(0.5, 0, 1, -5), AnchorPoint = Vector2.new(0.5, 1), Max = 19, Stroke = 2.4,
			StrokeColor = b.Pal.ink, ZIndex = 37, Parent = b.Content })
		local tail = Art.Chevron(o, 40, 40)
		return { Holder = o, Scale = s, Egg = Theme.ScaleOf(egg), Bubble = b, Tail = tail }
	end)
end

function Draw.luck(now: number, t: number, arg: any)
	local v, u = viewport(), unit()
	local w = callout()
	w.Egg.Scale = 0.55 + 0.55 * ease((t % 1.2) / 0.5)
	-- the arrow head runs out of the bubble to what it is about: the total / the egg
	local tall = v.Y > v.X
	local under = arg.phase == "dice" and tall
	local run = 12 * ease((t % 0.8) / 0.4)
	w.Tail.Visible = not arg.demo
	w.Tail.Rotation = if under then -90 elseif tall then 90 else 0
	w.Tail.Position = if under then UDim2.fromOffset(0, -68 - run) elseif tall then UDim2.fromOffset(0, 70 + run) else UDim2.fromOffset(118 + run, 0)
	if arg.demo then
		place(w, v.X * 0.5, v.Y * 0.36)
		w.Scale.Scale = u * 1.5
		return
	end
	w.Scale.Scale = u
	if arg.phase == "dice" then
		-- the total stands on the plate under the dice: the bubble sits beside it, its arrow side towards the number
		local x, y, pw = rect(arg.label)
		if not x then
			w.Holder.Visible = false
			return
		end
		-- (beside the tray; under it on a screen that is higher than wide)
		if v.Y > v.X then place(w, v.X * 0.5, y + 136 * u) else place(w, math.min(116 * u, x - pw / 2 - 120 * u), y - 34 * u) end
	else
		-- left of the egg, under "X12 LUCK!"
		local x, y = rect(arg.label)
		local portrait = v.Y > v.X
		place(w, if x and not portrait then math.max(116 * u, x) else 116 * u, (if x then y else v.Y * 0.16) + 76 * u)
	end
	local hop = math.max(0, 1 - (now % 1.2) / 0.25)
	w.Holder.Rotation = -4 + 3 * hop
end

local waves = 0
function Draw.earn(_now: number, t: number)
	local n = math.floor(t / 0.8) + 1
	if n > waves and t < EARN_T - 0.7 then
		waves = n
		local pen = find("PenMonsters")
		local best, bestZ = nil, -1
		for _, m in ipairs(if pen then pen:GetDescendants() else {}) do
			if m:IsA("Model") and m.PrimaryPart then
				local _, _, on, z = project(m.PrimaryPart.Position)
				if on and (bestZ < 0 or z < bestZ) then best, bestZ = m, z end
			end
		end
		local from: Vector2? = nil
		if best then
			local x, y = project((best :: any).PrimaryPart.Position)
			from = Vector2.new(x, y) / unit()
		end
		local snap = Store.Get()
		Hud.FlyCoins(from, 6, math.max(1, (snap and snap.income) or 1))
		Theme.Sound("cash_tick")
	end
end

function Draw.wait(_now: number, _t: number, arg: any)
	local x, y = rect(screen("ObjectivePill"))
	if not x then return end
	local u = unit()
	local w = show("meter", function()
		local o = New("Frame", { Name = "Meter", BackgroundTransparency = 1, AnchorPoint = MID, Size = UDim2.fromOffset(10, 10), ZIndex = 30, Visible = false, Parent = root })
		Theme.ScaleOf(o).Scale = u
		local bar = Gloss.Bar({ Name = "Price", Parent = o, Color = "green", AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(230, 30), Text = " ", Max = 20, ZIndex = 30 })
		Widgets.Icon("coin", o, UDim2.fromOffset(48, 44), UDim2.new(0.5, -118, 0.5, 0), MID, 36)
		Widgets.Icon(arg.icon, o, UDim2.fromOffset(54, 49), UDim2.new(0.5, 122, 0.5, 0), MID, 36)
		return { Holder = o, Bar = bar }
	end)
	place(w, x, y - 48 * u)
	local text = Config.Money(math.floor(arg.have)) .. " / " .. Config.Money(arg.cost)
	if w.text ~= text then
		w.text = text
		w.Bar:Set(arg.have / arg.cost, text, true)
	end
end

----------------------------------------------------------------------------
-- which scene
----------------------------------------------------------------------------
local function shortOf(): any
	if replay then return nil end
	local cost, icon
	if step == "dummySign" then
		cost, icon = (Config.Tutorial and Config.Tutorial.dummyCost) or 1, "dummy"
	elseif step == "gunShop" then
		local snap = Store.Get()
		local g = Config.Guns[((snap and tonumber(snap.ownedGuns)) or 1) + 1]
		cost, icon = g and g.cost, "rifle"
	end
	local have = Store.Cash()
	return if cost and have < cost then { have = have, cost = cost, icon = icon } else nil
end

-- the button to press in the open window
local function windowButton(name: string): GuiObject?
	local win = screen("Panels")
	if not win then return nil end
	if name == "Animals" then
		return win:FindFirstChild("EquipBest", true) :: GuiObject?
	elseif name == "Guns" then
		local snap = Store.Get() or {}
		local own, gun = tonumber(snap.ownedGuns) or 1, tonumber(snap.gun) or 1
		local cards = win:FindFirstChild("Cards", true)
		if not cards then return nil end
		local cx, _, cw = rect(cards)
		for _, i in ipairs({ own + 1, gun + 1, gun - 1, gun + 2 }) do
			local g = Config.Guns[i]
			local card = g and cards:FindFirstChild("Gun" .. i)
			local b = card and card:FindFirstChild("Action", true)
			local x, _, w = rect(b)
			if x and cx and (i <= own or Store.Cash() >= g.cost) and x - w / 2 > cx - cw / 2 and x + w / 2 < cx + cw / 2 then return b :: GuiObject end
		end
	end
	return nil
end

local function promptShown(part: Instance): boolean
	local pg = player:FindFirstChild("PlayerGui")
	for _, g in ipairs(if pg then pg:GetChildren() else {}) do
		if g.Name == "Prompt" and g:IsA("BillboardGui") and g.Adornee == part then return true end
	end
	return false
end

local function free(p: Vector3): Vector3
	return Trail.Near(p)
end

-- where the step is in the world: { spot, ring, tip, part?, sign? }
local function place3D(id: string, pos: Vector3): any
	local d = SPOTS[id]
	local i = player:GetAttribute("PlotIndex")
	if not d or not d.anchor or type(i) ~= "number" then return nil end
	local anchor = find(d.anchor)
	local tip = if anchor and anchor:IsA("BasePart") then anchor.Position else nil
	local o: CFrame = Config.PlotOrigin(i)
	if id == "snipe" then
		local st = Config.ShootStrip
		-- the nearest part of the strip, kept while the player walks there
		local x = math.clamp(pos.X, st.xMin + 6, st.xMax - 6)
		if sceneArg and scene == "walk" and sceneArg.id == id and math.abs(sceneArg.spot.X - x) < 12 then x = sceneArg.spot.X end
		return { id = id, spot = Vector3.new(x, st.y, (st.zMin + st.zMax) / 2), ring = 3.4, tip = Vector3.new(x, st.y + 6, (st.zMin + st.zMax) / 2) }
	elseif id == "train" then
		return { id = id, spot = o * L.TrainZone, ring = (L.TrainZoneRadius or 5) + 1.2, tip = tip }
	elseif d.sign then
		local s: Vector3 = L.DummySign
		local side = if (o:PointToObjectSpace(pos)).Z >= s.Z then 1 else -1
		return { id = id, spot = free(o * (s + Vector3.new(0, 0, side * 7))), ring = 3, tip = tip, part = find(d.sign), sign = true, offset = Vector3.new(1.3 * side, -1.75, side * 0.5) }
	end
	local part = find(d.prompt, id == "hunter")
	if not part or not part:IsA("BasePart") then return nil end
	return { id = id, spot = free(part.Position), ring = 3, tip = tip or part.Position + Vector3.new(0, 7, 0), part = part, range = 12 }
end

local function luckScene(): any
	local st = UI.Stage
	if not st or caught > 2 or caught < 1 then return nil end
	if st.name == "done" or st.name == "hatch" or st.name == "reveal" or string.sub(st.name, 1, 5) == "crack" then return nil end
	local layer = screen("DiceLayer")
	if not layer then return nil end
	if st.name == "start" then
		local l = layer:FindFirstChild("Luck")
		-- the plate still says LUCK while the dice roll; a number = the total so far
		if l and l:IsA("TextLabel") and string.find(l.Text, "%d") then return { phase = "dice", label = l } end
		return nil
	elseif st.name == "egg" then
		return nil -- (the egg is just being laid: nothing beside it)
	end
	return { phase = "egg", label = layer:FindFirstChild("LuckWord") }
end

local function decide(now: number): (string, any)
	-- the catch: only the small callout, never in its way
	if UI.Stage and UI.Stage.name ~= "done" and rolling() then
		local l = luckScene()
		if l then return "luck", l end
		return "none", nil
	end
	if Mode.IsCinematic() or stampAt then return "none", nil end
	local open = if UI.IsPanelOpen() then Panels.Current() else nil
	if open ~= donePanel then donePanel = nil end
	local d = step and SPOTS[step]
	local mode = Mode.GetMode()

	if open then
		if donePanel then
			local win = screen("Panels")
			local x = win and win:FindFirstChild("Close", true)
			return if x then "ui" else "none", { button = x, dim = false, left = true, key = Enum.KeyCode.ButtonB }
		end
		if d and d.panel == open and open ~= "Quests" then
			local b = windowButton(open)
			if b then return "ui", { button = b, dim = true } end
		end
		return "none", nil
	end
	if UI.IsBusy() then return "none", nil end

	if mode == "snipe" then
		if step ~= "snipe" then return "none", nil end
		local aimed = if Mode.Aimed then Mode.Aimed() else nil
		target = Wild.TutorialTarget(target)
		if aimed then
			local e = Wild.Get(aimed:GetAttribute("WildId"))
			if e and target and e.b <= math.max(1, target.b) then
				target, aimedAt = e, now
			end
		end
		if target and now - aimedAt < 0.25 then return "shoot", target end
		return if target then "aim" else "none", target
	elseif mode == "train" then
		if step == "train" then
			trainedHere = true
			return "train", nil
		elseif trainedHere then
			local b = screen("Leave")
			if b then return "ui", { button = b, dim = false, key = Enum.KeyCode.ButtonB } end
		end
		return "none", nil
	elseif mode ~= "base" then
		return "none", nil
	end
	trainedHere = false

	if earnLeft or (replay and step == "earn") then return "earn", nil end
	if step == "luck" then return "luck", { demo = true } end
	if not d then return "none", nil end
	if step == "pets" then
		local b = screen("Animals")
		return if b then "ui" else "none", { button = b, dim = false, left = true, key = Enum.KeyCode.ButtonY }
	end

	local _, pos = body()
	if not pos then return "none", nil end
	local p = place3D(step :: string, pos)
	if not p then return "none", nil end
	local short = shortOf()
	if p.part then
		local near = Vector3.new(p.part.Position.X - pos.X, 0, p.part.Position.Z - pos.Z).Magnitude
		local x, y, on = project(if p.sign then p.part.CFrame * p.offset else p.part.Position)
		local ready = if p.sign then near < SIGN_REACH else promptShown(p.part)
		if near < SIGN_REACH and short then return "wait", short end
		if ready and on then
			p.x, p.y = x, y
			return "press", p
		end
		if ready and Vector3.new(p.spot.X - pos.X, 0, p.spot.Z - pos.Z).Magnitude < 4.5 then return "look", p end
	end
	return "walk", p
end

local function sameScene(a: string, aa: any, b: string, bb: any): boolean
	if a ~= b then return false end
	if a == "ui" then return aa.button == bb.button end
	return true
end

----------------------------------------------------------------------------
-- frame
----------------------------------------------------------------------------
local function hideUnused()
	for name, w in pairs(W) do
		if not used[name] and name ~= "skip" and name ~= "next" then
			if name == "dim" then
				for _, s in ipairs(w.Sheets) do s.Visible = false end
			elseif w.Hide then
				w:Hide()
			elseif w.Holder and w.Holder.Visible then
				w.Holder.Visible = false
			end
		end
	end
	if trail and not used.trail then trail:Hide() end
end

local function drawStamp(now: number)
	if stamps > 0 and not stampAt and not rolling() then
		stamps = 0 -- (several at once: one mark)
		stampAt = now
		local v = viewport()
		local s = Art.Stamp(root, math.floor(132 * unit()), 60)
		Art.Quiet(s.Holder)
		s.Holder.Position = UDim2.fromOffset(v.X * 0.5, v.Y * 0.4)
		Tutorial._stamp = s
		Theme.Sound("tutorial")
		Theme.Sound("thud_hi")
	end
	if stampAt and not Tutorial._stamp:Pose(now - stampAt, FxTier.Get() == "OFF") then
		Tutorial._stamp:Destroy()
		Tutorial._stamp = nil
		stampAt = nil
		movedAt = now
	end
end

local function idleCheck(now: number)
	local _, pos = body()
	if pos and (not lastPos or (pos - lastPos).Magnitude > 1) then
		lastPos, movedAt = pos, now
	end
end

local function frame()
	local now = clock()
	idleCheck(now)
	drawStamp(now)
	if now - lastDecide > 0.1 or scene == "none" then
		lastDecide = now
		local s, a = decide(now)
		if not sameScene(scene, sceneArg, s, a) then
			sceneAt = now
			if not replay then -- the line says it too while the coins fly
				if s == "earn" then Hud.Line = { text = WORDS.earn } elseif scene == "earn" then Hud.Line = nil end
			end
			if s == "earn" then waves = 0 end
			if s == "walk" then movedAt = math.max(movedAt, now - 1.5) end
		end
		scene, sceneArg = s, a
		layButtons(now)
	end
	table.clear(used)
	local t = now - sceneAt
	if Draw[scene] then Draw[scene](now, t, sceneArg) end
	hideUnused()
	if scene == "earn" and t >= EARN_T then
		earnLeft = false
		if not replay then Hud.Line = nil end
		if replay and step == "earn" then advance() end
	elseif scene == "luck" and replay and step == "luck" and t >= LUCK_T then
		advance()
	end
	if replay then Tutorial._replayTick(now) end
	if not step and not stampAt and stamps == 0 and not earnLeft then Tutorial._sleep() end
end

----------------------------------------------------------------------------
-- awake / asleep
----------------------------------------------------------------------------
local lastWarn = -100
local function wake()
	if awake then return end
	awake = true
	cache = {}
	movedAt, lastPos, scene, sceneArg, sceneAt, lastDecide = clock(), nil, "none", nil, clock(), 0
	local g = New("ScreenGui", { Name = "SnipeTutorial", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 6 })
	pcall(function() (g :: any).ScreenInsets = Enum.ScreenInsets.None end)
	gui = g
	root = New("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Active = false, Parent = g })
	g.Parent = player:WaitForChild("PlayerGui")
	Hud.OwnSound = true
	pcall(Mode.SetGuideArrow, false)
	renderConn = RunService.RenderStepped:Connect(function()
		local ok, err = pcall(frame)
		if not ok and clock() - lastWarn > 5 then
			lastWarn = clock()
			warn("[Tutorial]", err)
		end
	end)
end

function Tutorial._sleep()
	if not awake then return end
	awake = false
	if renderConn then renderConn:Disconnect() end
	renderConn = nil
	if trail then trail:Destroy() end
	trail = nil
	if gui then gui:Destroy() end
	gui, root = nil, nil
	table.clear(W)
	table.clear(used)
	Tutorial._stamp = nil
	stampAt, stamps, target, scene, sceneArg, earnLeft, trainedHere, donePanel, padPicked = nil, 0, nil, "none", nil, false, false, nil, nil
	Hud.OwnSound = false
	Hud.Line = nil
	UI.Guided = false
	pcall(Mode.SetGuideArrow, true)
end

-- the picture is scaled with the screen: made again after a change
local function rebuild()
	if not awake or not root then return end
	for name, w in pairs(W) do
		if w.Sheets then
			for _, s in ipairs(w.Sheets) do s:Destroy() end
		else
			for _, k in ipairs({ "Holder", "Dark", "Frame" }) do
				if w[k] then w[k]:Destroy() end
			end
		end
		W[name] = nil
	end
end

----------------------------------------------------------------------------
-- the server's steps
----------------------------------------------------------------------------
local function finished(id: string?)
	stamps += 1
	if id and SPOTS[id] and SPOTS[id].panel and UI.IsPanelOpen() and Panels.Current() == SPOTS[id].panel then
		donePanel = SPOTS[id].panel
	end
end

local function stepOf(snap: any): (string?, number)
	local o = snap and snap.objective
	if type(o) ~= "table" or snap.tutSkip == true or not SPOTS[o.target or ""] then return nil, 0 end
	if type(o.step) == "number" or GUIDE[o.step] then return o.target, tonumber(o.n) or 0 end
	return nil, 0 -- the next gun / zone: the line and the small arrow are enough
end

function Tutorial._refresh(snap: any)
	if replay then return end
	local id, n = stepOf(snap)
	local seenN = tonumber(type(snap.objective) == "table" and snap.objective.n) or (if lastN and not snap.objective then lastN + 1 else nil)
	if awake and lastStep and id ~= lastStep then
		if snap.tutSkip ~= true and seenN and lastN and seenN > lastN then
			finished(lastStep)
			if lastStep == "snipe" then earnLeft = true end
		end
		target = nil
	end
	step = id
	lastStep = id
	if id then lastN = n end
	UI.Guided = id ~= nil and type(snap.objective.step) == "number"
	if id then
		wake()
	elseif awake and stamps == 0 and not stampAt and not earnLeft then
		Tutorial._sleep()
	elseif awake and snap.tutSkip == true then
		Tutorial._sleep()
	end
end

----------------------------------------------------------------------------
-- replay: practice for this player only
----------------------------------------------------------------------------
local LIST = { "snipe", "luck", "earn", "dummySign", "train", "gunShop", "chest", "pets", "hunter" }

local function wordsOf(id: string): string
	if id == "luck" then return WORDS.luck elseif id == "earn" then return WORDS.earn end
	for _, s in ipairs(Config.Tutorial.steps) do
		if s.target == id then return s.text end
	end
	for _, s in pairs(Config.Guide.steps) do
		if s.target == id then return s.text end
	end
	return ""
end

local function setReplayStep()
	step = LIST[replay.i]
	replay.at, replay.hits, replay.nearAt = clock(), 0, nil
	target, sure = nil, -100
	Hud.Line = { text = wordsOf(step :: string), target = step, n = nil, range = if step == "train" then 0 else nil }
end

function advance()
	if not replay then return end
	if step ~= "luck" and step ~= "earn" then finished(step) end
	replay.i += 1
	if replay.i > #LIST then
		stopReplay()
	else
		setReplayStep()
	end
end

function stopReplay()
	if not replay then return end
	replay = nil
	step, lastStep, sure = nil, nil, -100
	Hud.Line = nil
	UI.SetGate(nil)
	pcall(Mode.SetPractice, nil)
	UI.Guided = false
	local snap = Store.Get()
	if snap then Tutorial._refresh(snap) end
end

local GATE = { dummySign = { BuyDummySign = true, BuyDummy = true }, gunShop = { BuyGun = true, EquipGun = true }, pets = { EquipBest = true }, chest = { Chest = true }, hunter = { QuestsSeen = true } }

function Tutorial.Replay()
	if replay then
		replay.i = 1
		setReplayStep()
		return
	end
	if Mode.GetMode() ~= "base" then Mode.SetMode("base") end
	if UI.IsPanelOpen() then UI.ClosePanel() end
	wake()
	stamps, earnLeft, donePanel = 0, false, nil
	replay = { i = 1, hits = 0, at = clock() }
	UI.Guided = true
	-- the actions the shown step asks for are played, not sent
	UI.SetGate(function(action: string): boolean
		if not replay or not step or not GATE[step] or not GATE[step][action] then return false end
		if step ~= "hunter" then task.defer(advance) end
		return true
	end)
	Mode.SetPractice(function(what: string): boolean
		if not replay then return false end
		if what == "Shoot" and step == "snipe" then
			if not replay.shot then
				replay.shot = true
				task.delay(1.1, function()
					if not replay then return end
					replay.shot = nil
					if step == "snipe" then
						if Mode.GetMode() == "snipe" then Mode.ReturnToPlot() end
						advance()
					end
				end)
			end
			return true
		elseif what == "Train" and step == "train" then
			replay.hits += 1
			local goal = Config.Tutorial.range or 25
			Hud.Line.range = math.min(goal, replay.hits * goal / 12)
			if replay.hits >= 12 then task.defer(advance) end
			return true
		elseif what == "Chest" and step == "chest" then
			task.defer(advance)
			return true
		end
		return false
	end)
	setReplayStep()
end

-- things that are finished by being there: the hunter's window, and a sign that has nothing left to sell
function Tutorial._replayTick(now: number)
	if step == "hunter" and UI.IsPanelOpen() and Panels.Current() == "Quests" then
		advance()
	elseif step == "dummySign" then
		local part = find("SignPanel_BuyDummySign")
		local cd = part and part:FindFirstChildOfClass("ClickDetector")
		local _, pos = body()
		if cd and pos and cd.MaxActivationDistance <= 0 and ((part :: BasePart).Position - pos).Magnitude < SIGN_REACH then
			replay.nearAt = replay.nearAt or now
			if now - replay.nearAt > 1.5 then advance() end
		end
	end
end

function Tutorial.IsReplay(): boolean
	return replay ~= nil
end

----------------------------------------------------------------------------
function Tutorial.Init()
	UI.Bind("Replay", function()
		local ok, err = pcall(Tutorial.Replay)
		if not ok then warn("[Tutorial] replay:", err) end
	end)
	-- a catch of ours begins: the first two get the luck callout
	local function onSnap(snap)
		if type(snap) ~= "table" then return end
		local n = 0
		for _ in pairs(if type(snap.idx) == "table" then snap.idx else {}) do n += 1 end
		caught = if awake or stepOf(snap) then math.max(1, n) else 99
		local ok, err = pcall(Tutorial._refresh, snap)
		if not ok then warn("[Tutorial]", err) end
	end
	Store.Changed:Connect(onSnap)
	local snap = Store.Get()
	if snap then onSnap(snap) end
	UserInputService.InputBegan:Connect(function(input, gpe)
		if not awake or UserInputService:GetFocusedTextBox() then return end
		local k = input.KeyCode
		if k == Enum.KeyCode.N and replay and not gpe then
			advance()
		elseif k == Enum.KeyCode.DPadRight and replay then
			advance()
		elseif k == Enum.KeyCode.DPadLeft and Mode.GetMode() == "base" and not UI.IsPanelOpen() then
			skip()
		end
	end)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(rebuild)
	local cam = workspace.CurrentCamera
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(rebuild) end
end

Tutorial._test = {
	state = function() return { step = step, scene = scene, arg = sceneArg, awake = awake, replay = replay and replay.i, stamps = stamps, stampAt = stampAt, W = W, gui = gui, root = root, trail = trail, earn = earnLeft } end,
	forget = function() lastStep, lastN, step = nil, nil, nil end,
	advance = function() advance() end, skip = skip, device = device,
}
return Tutorial
