-- Scene: the ADMIN panel exactly as Panels.luau builds it (Kit.Window + PanelAdmin.Admin), with a fake AdminRF.
-- SCENE.snap = tab id ("players" | "give" | "luck" | "broadcast" | "server") or "hud" (SERVER LUCK banner + announcement)
local UI = CLIENT_UI
local Kit = require(UI:FindFirstChild("PanelKit"))
local PanelAdmin = require(UI:FindFirstChild("PanelAdmin"))
local Config = require(SHARED_FOLDER:FindFirstChild("Config"))
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

CAMERA.ViewportSize = Vector2.new(SCENE.vw, SCENE.vh)
Players.LocalPlayer:SetAttribute("SFM_Admin", true)

local A = Vector2.new(SCENE.vw, SCENE.vh)
local portrait = A.Y > A.X
local s = if portrait then math.min(A.X / 620, A.Y / 1000) else math.min(A.X / 1000, A.Y / 560)
s = math.clamp(s, 0.6, 1.25)
local W, H = A.X / s, A.Y / s

local screen = Instance.new("ScreenGui")
screen.Name = "SnipeUI"
local root = Instance.new("Frame")
root.Name = "Root"
root.BackgroundTransparency = 1
root.Size = UDim2.fromOffset(W, H)
root.Parent = screen
local rs = Instance.new("UIScale")
rs.Scale = s
rs.Parent = root
local panelLayer = Instance.new("Frame")
panelLayer.Name = "Panels"
panelLayer.BackgroundTransparency = 1
panelLayer.Size = UDim2.fromScale(1, 1)
panelLayer.ZIndex = 5
panelLayer.Parent = root

SNAP = { cash = 1e9, range = 1e4, unlocked = 3 }
local now = os.time()
RS:SetAttribute("SFM_ServerLuck", 10)
RS:SetAttribute("SFM_ServerLuckEnd", now + 299)
RS:SetAttribute("SFM_ServerLuckGlobal", true)

local INFO = {
	players = {
		{ userId = 101, name = "hamishdown5", display = "Hamish", plot = 1, cash = 4.53e21, range = 2.4e9, lucky = 3, eggs = 0, pen = 12, cap = 14, bag = 9, gun = 14, admin = true },
		{ userId = 202, name = "BlueSniper_99", display = "BlueSniper", plot = 2, cash = 1.2e6, range = 812, lucky = 0, eggs = 1, pen = 8, cap = 8, bag = 2, gun = 3, admin = false },
		{ userId = 303, name = "xX_MonsterQueen_Xx", display = "Monster Queen", plot = 4, cash = 77.1e12, range = 3.1e6, lucky = 12, eggs = 0, pen = 10, cap = 10, bag = 33, gun = 9 },
		{ userId = 404, name = "noob1234", display = "noob1234", plot = 5, cash = 312, range = 4, lucky = 0, eggs = 0, pen = 1, cap = 8, bag = 0, gun = 1 },
	},
	uptime = 3 * 3600 + 25 * 60 + 9, serverTime = now, jobId = "6f1c2a9e-4b7d-4c1e-9a3f-2d8e5b7c1a04", placeVersion = 42, maxPlayers = 6,
	luck = { mult = 10, endsAt = now + 299, global = true },
	events = { list = { { id = "GoldenSun", name = "GOLDEN SUN", seconds = 300 }, { id = "Blizzard", name = "BLIZZARD", seconds = 300 } },
		current = false, nextEvent = { id = "Blizzard", name = "BLIZZARD", at = now + 1234 } },
	crossServer = true, studio = false, me = 101,
	log = {
		"14:02:11 Hamish: GIVE cash +$1M -> BlueSniper",
		"14:03:40 Hamish: SERVER LUCK x10 for 5 min (ALL SERVERS)",
		"14:05:02 Hamish: MESSAGE (ALL SERVERS): Double luck weekend starts now!",
	},
}
PanelAdmin.SetInvoker(function(cmd, args)
	if cmd == "Info" then return { ok = true, data = INFO } end
	return { ok = true, msg = "ok" }
end)

local api = {}
function api.Action() end
function api.Toast(t) print("#TOAST " .. tostring(t)) end
function api.ShowRoll() end
function api.OpenEggs() return true end
local LIVE = {}
function api.Live(fn) table.insert(LIVE, fn) end
function api.SetCodeBox() end
function api.Refresh() end
function api.Close() end
function api.Open() end

local scroll = nil
CLICK_TEST = SCENE.snap == "click"
DEBUG_CLICK = false
if CLICK_TEST then SCENE.snap = "players" end
local c
if SCENE.snap == "hud" then
	-- HUD: SERVER LUCK banner under the lucky card + an admin announcement banner (top centre)
	local hud = Instance.new("Frame")
	hud.Name = "Hud"
	hud.BackgroundTransparency = 1
	hud.Size = UDim2.fromScale(1, 1)
	hud.Parent = root
	local lb = PanelAdmin.LuckBannerPreview(hud, 10, 299, true)
	-- same placement rules as PanelAdmin.placeLuckBanner / Popups.showAdmin (landscape, tutorial done)
	lb.Position = UDim2.new(1, -8, 0, 146)
	local card = Instance.new("Frame")
	card.Name = "LuckyCardStandIn"
	card.BackgroundColor3 = Color3.fromRGB(110, 40, 200)
	card.BackgroundTransparency = 0.5
	card.AnchorPoint = Vector2.new(1, 0)
	card.Position = UDim2.new(1, -8, 0, 6)
	card.Size = UDim2.fromOffset(200, 112)
	card.Parent = hud
	local bw = if portrait then math.min(W - 30, 680) else math.min(math.min(W - 30, 680), math.max(440, W - 2 * 270))
	local b = PanelAdmin.Banner(root, "Double luck weekend starts NOW! Server luck x10 for everyone - go catch a Cosmic!", bw, 3)
	b.AnchorPoint = Vector2.new(0.5, 0)
	b.Position = UDim2.new(0.5, 0, 0, 64 + 6)
	-- the crown button as it sits in the right column
	local Widgets = require(UI:FindFirstChild("Widgets"))
	local right = Instance.new("Frame")
	right.Name = "Right"
	right.BackgroundTransparency = 1
	right.AnchorPoint = Vector2.new(1, 0.5)
	right.Position = UDim2.new(1, -10, 0, 300)
	right.Size = UDim2.fromOffset(60, 60)
	right.Parent = hud
	local paw = Widgets.Button({ Parent = right, Name = "Animals", Color = "gold", Text = "", Size = UDim2.fromOffset(60, 60), Radius = 12, ZIndex = 2 })
	Widgets.Icon("pawblue", paw.Btn, UDim2.fromOffset(40, 36), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), 5)
	local Theme = require(UI:FindFirstChild("Theme"))
	local ab = Widgets.Button({ Parent = right, Name = "Admin", Color = "purple", Text = "", Size = UDim2.fromOffset(60, 60), Radius = 12, ZIndex = 2,
		Position = UDim2.fromOffset(0, 70) })
	ab.Label.Visible = false
	Kit.Recolor(ab, Kit.Hex("a46bff"), Kit.Hex("4a1fb0"))
	PanelAdmin.Crown(ab.Btn, 42, UDim2.new(0.5, 0, 0, 22), Vector2.new(0.5, 0.5), 6)
	Theme.Text({ Name = "Caption", Text = "ADMIN", Size = UDim2.new(1, 4, 0, 18), Position = UDim2.new(0.5, 0, 1, -3), AnchorPoint = Vector2.new(0.5, 1),
		Max = 15, Stroke = 2.5, ZIndex = 9, Parent = ab.Btn })
	Theme.Text({ Name = "Key", Text = "F2", Size = UDim2.fromOffset(26, 16), Position = UDim2.new(1, 4, 0, -6), AnchorPoint = Vector2.new(1, 0),
		Max = 13, Stroke = 2, Color = Kit.Hex("ffe066"), ZIndex = 9, Parent = ab.Btn })
else
	local st = { tab = SCENE.snap }
	if SCENE.snap == "players" or SCENE.snap == "give" then
		st.selected = { [202] = true, [303] = true }
		st.targetMode = "selected"
	end
	if SCENE.snap == "broadcast" then
		st.msgText = "Double luck weekend starts NOW! Server luck x10 for everyone - go catch a Cosmic!"
		st.msgScope = "all"
	end
	if SCENE.snap == "give" then
		st.petS = 7 * 8 + 6
		st.petZ = 4
		st.petM = 4
	end
	PanelAdmin.SetState(st)
	local w = math.min(W - 24, 740)
	local h = if portrait then math.min(H - 200, 900) else math.min(H - 30, 540)
	h = math.max(300, h)
	local HEADER_H = Kit.HEADER_H
	c = { name = "Admin", w = w, h = h, cw = w - 24, ch = h - (HEADER_H + 18), live = {}, firstBuild = true, alive = true }
	c.win = Kit.Window(panelLayer, { title = "Admin Panel", header = "purple", w = w, h = h, onClose = function() end })
	PanelAdmin.Admin(c.win.Content, SNAP, c, api)
	for _, f in ipairs(LIVE) do pcall(f) end
	for _, f in ipairs(DEFERRED) do pcall(f) end
	scroll = PanelAdmin.CurrentScroll()
end

-- CLICK TEST (SCENE.snap == "click"): press every button on every tab, answer every confirm dialog
if CLICK_TEST then
	local calls = {}
	PanelAdmin.SetInvoker(function(cmd, args)
		table.insert(calls, cmd)
		if cmd ~= "Info" then
			local parts = {}
			for k, v in pairs(args or {}) do
				local vs = if type(v) == "table" then "{" .. table.concat((function() local t = {} for _, x in ipairs(v) do table.insert(t, tostring(x)) end return t end)(), ",") .. "}" else tostring(v)
				table.insert(parts, k .. "=" .. vs)
			end
			table.sort(parts)
			print("#SIG CALL " .. cmd .. " " .. table.concat(parts, " "))
		end
		if cmd == "Info" then return { ok = true, data = INFO } end
		if string.sub(cmd, 1, 3) == "Tag" then
			return { ok = true, msg = "ok", data = { userId = 202, name = "BlueSniper_99", display = "BlueSniper", online = true, tags = { "DEV", "OG" },
				auto = { "OG" }, config = {}, manual = { "DEV" }, choice = "", shown = "DEV", owner = true, stored = true } }
		end
		return { ok = true, msg = "ok" }
	end)
	local nClicks, nErr = 0, 0
	local function press(btn)
		nClicks += 1
		if DEBUG_CLICK then print("#SIG PRESS " .. tostring(btn.Parent and btn.Parent.Name) .. "/" .. tostring(btn.Name)) end
		local ok, err = pcall(function() btn.Activated:Fire() end)
		if not ok then nErr += 1 print("CLICK ERROR " .. tostring(btn.Name) .. ": " .. tostring(err)) end
	end
	local function buttons()
		local out = {}
		for _, d in ipairs(screen:GetDescendants()) do
			if d.ClassName == "TextButton" and d.Parent and d.Name ~= "PanelOverlay" then table.insert(out, d) end
		end
		return out
	end
	for _, tab in ipairs({ "players", "give", "luck", "broadcast", "server", "tags" }) do
		PanelAdmin.SetState({ tab = tab, msgText = "hello everyone" })
		-- reopen the panel on this tab
		for _, ch in ipairs(c.win.Content:GetChildren()) do ch:Destroy() end
		PanelAdmin.Admin(c.win.Content, SNAP, c, api)
		local seen = {}
		local function keyOf(inst)
			local parts = {}
			local o = inst
			while o and o ~= screen do
				local p = o.Parent
				local idx = 0
				if p then
					for i, ch in ipairs(p:GetChildren()) do if ch == o then idx = i end end
				end
				table.insert(parts, 1, tostring(o.Name) .. "#" .. idx)
				o = p
			end
			if o ~= screen then return nil end -- detached
			return table.concat(parts, "/")
		end
		for _ = 1, 400 do
			local target, tkey = nil, nil
			for _, b in ipairs(buttons()) do
				local pn = b.Parent and b.Parent.Name or ""
				local k = keyOf(b)
				if k and not seen[k] and string.sub(pn, 1, 4) ~= "Tab_" and pn ~= "Close" and pn ~= "Yes" and pn ~= "Cancel" then
					target, tkey = b, k
					break
				end
			end
			if not target then break end
			seen[tkey] = true
			press(target)
			local cf = c.win.Main:FindFirstChild("Confirm")
			if cf then
				for _, d in ipairs(cf:GetDescendants()) do
					if d.ClassName == "TextButton" and d.Parent and d.Parent.Name == "Yes" then press(d) break end
				end
			end
		end
		for _, f in ipairs(LIVE) do pcall(f) end
	end
	local counts = {}
	for _, cmd in ipairs(calls) do counts[cmd] = (counts[cmd] or 0) + 1 end
	local parts = {}
	for k, v in pairs(counts) do table.insert(parts, k .. "=" .. v) end
	table.sort(parts)
	print("#CLICKS " .. nClicks .. " errors " .. nErr .. " calls: " .. table.concat(parts, " "))
end
SCROLL_ID = scroll and rawget(scroll, "_id") or 0
gui_dump(screen, '{"scroll":' .. SCROLL_ID .. ',"vw":' .. SCENE.vw .. ',"vh":' .. SCENE.vh .. "}")
