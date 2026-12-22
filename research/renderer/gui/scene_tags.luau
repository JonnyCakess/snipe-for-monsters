-- Scene (v11 TAGS): TAGS tab ("tags" owner view, "tags_admin" admin/offline view), "overhead" (pills above heads,
-- chat lines, leaderboard row) and "help" (How to Play with the MY TAG button). Based on scene_admin.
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
		{ userId = 101, name = "hamishdown5", display = "Hamish", plot = 1, cash = 4.53e21, range = 2.4e9, lucky = 3, eggs = 0, pen = 12, cap = 14, bag = 9, gun = 14, admin = true, tags = "OWNER,ADMIN", tagShown = "OWNER" },
		{ userId = 202, name = "BlueSniper_99", display = "BlueSniper", plot = 2, cash = 1.2e6, range = 812, lucky = 0, eggs = 1, pen = 8, cap = 8, bag = 2, gun = 3, admin = false, tags = "DEV,OG", tagShown = "DEV" },
		{ userId = 303, name = "xX_MonsterQueen_Xx", display = "Monster Queen", plot = 4, cash = 77.1e12, range = 3.1e6, lucky = 12, eggs = 0, pen = 10, cap = 10, bag = 33, gun = 9, tags = "CREATOR,VIP", tagShown = "CREATOR" },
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

local VIEW_OWNER = { userId = 202, name = "BlueSniper_99", display = "BlueSniper", online = true, tags = { "DEV", "CREATOR", "OG" },
	auto = { "OG" }, config = { "CREATOR" }, manual = { "DEV" }, choice = "", shown = "DEV", owner = true, stored = true, studio = false }
local VIEW_ADMIN = { userId = 9009, name = "OfflineGuy", display = nil, online = false, tags = { "MOD", "TESTER" },
	auto = {}, config = {}, manual = { "MOD", "TESTER" }, choice = "TESTER", shown = "TESTER", owner = false, stored = true, studio = false }
PanelAdmin.SetInvoker(function(cmd, args)
	if cmd == "Info" then return { ok = true, data = INFO } end
	return { ok = true, msg = "ok", data = VIEW_OWNER }
end)
local api = {}
function api.Toast(t) print("#TOAST " .. tostring(t)) end
local LIVE = {}
function api.Live(fn) table.insert(LIVE, fn) end
function api.Close() end
function api.Refresh() end
local scroll = nil
local Theme = require(UI:FindFirstChild("Theme"))
local TagArt = require(UI:FindFirstChild("TagArt"))
local New = Theme.New
if SCENE.snap == "tags" or SCENE.snap == "tags_admin" then
	PanelAdmin.SetState({ tab = "tags", tagView = if SCENE.snap == "tags" then VIEW_OWNER else VIEW_ADMIN, tagQuery = if SCENE.snap == "tags" then "" else "OfflineGuy" })
	local w = math.min(W - 24, 740)
	local h = if portrait then math.min(H - 200, 900) else math.min(H - 30, 540)
	h = math.max(300, h)
	local c = { name = "Admin", w = w, h = h, cw = w - 24, ch = h - (Kit.HEADER_H + 18), live = {}, firstBuild = true, alive = true }
	c.win = Kit.Window(panelLayer, { title = "Admin Panel", header = "purple", w = w, h = h, onClose = function() end })
	INFO.tagOwner = SCENE.snap == "tags"
	PanelAdmin.Admin(c.win.Content, SNAP, c, api)
	for _, f in ipairs(LIVE) do pcall(f) end
	for _, f in ipairs(DEFERRED) do pcall(f) end
	scroll = PanelAdmin.CurrentScroll()
elseif SCENE.snap == "help" then
	Players.LocalPlayer:SetAttribute("SFM_Tags", "DEV,OG")
	Players.LocalPlayer:SetAttribute("SFM_TagShown", "DEV")
	local PQ = require(UI:FindFirstChild("PanelQuests"))
	local w = math.min(W - 30, 640)
	local h = math.min(H - 40, 540)
	local c = { name = "Help", w = w, h = h, cw = w - 24, ch = h - (Kit.HEADER_H + 18), live = {}, alive = true }
	c.win = Kit.Window(panelLayer, { title = "How to Play", header = "blue", w = w, h = h, onClose = function() end })
	PQ.Help(c.win.Content, SNAP, c, api)
	for _, f in ipairs(DEFERRED) do pcall(f) end
else -- overhead
	local bg = New("Frame", { Name = "Sky", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = root })
	Theme.Gradient(bg, Kit.Hex("8fd3ff"), Kit.Hex("d9f2ff"), 90)
	local ground = New("Frame", { Name = "Ground", BackgroundColor3 = Kit.Hex("5cc45a"), BorderSizePixel = 0, Position = UDim2.fromScale(0, 0.62), Size = UDim2.fromScale(1, 0.38), Parent = root })
	local _ = ground
	local people = { { "OWNER", "Hamish" }, { "DEV", "BlueSniper" }, { "ADMIN", "ModKing" }, { "MOD", "Helper" }, { "CREATOR", "Monster Queen" }, { "OG", "OldTimer" }, { "VIP", "Rich_Kid" }, { "TESTER", "BugHunter" } }
	local n = #people
	local slot = (W - 40) / n
	for i, pr in ipairs(people) do
		local cx = 20 + slot * (i - 0.5)
		-- blocky character stand-in
		local headY = H * 0.5
		local body = Kit.Box(root, UDim2.fromOffset(46, 70), UDim2.fromOffset(cx - 23, headY + 30), 2, { Radius = 6, Stroke = 2, Top = Kit.Hex("3a7bd5"), Bottom = Kit.Hex("2a5bb0") })
		local head = Kit.Box(root, UDim2.fromOffset(36, 34), UDim2.fromOffset(cx - 18, headY - 6), 3, { Radius = 8, Stroke = 2, Color = Kit.Hex("ffd24a") })
		local _b, _h = body, head
		-- Roblox name (default overhead) + our pill above it (same pixel spacing as TagDisplay: 22 px pill, 12 px gap)
		local nm = Theme.Text({ Text = pr[2], Size = UDim2.fromOffset(slot - 6, 18), Position = UDim2.fromOffset(cx, headY - 18), AnchorPoint = Vector2.new(0.5, 0.5),
			Max = 15, Stroke = 1, StrokeColor = Color3.new(0, 0, 0), ZIndex = 4, Parent = root })
		local _n = nm
		TagArt.Pill({ Tag = pr[1], Height = 22, Position = UDim2.fromOffset(cx, headY - 18 - 9 - 3), AnchorPoint = Vector2.new(0.5, 1), ZIndex = 5, Parent = root })
	end
	-- chat window
	local chat = Kit.Box(root, UDim2.fromOffset(math.min(520, W - 40), 150), UDim2.fromOffset(16, 16), 6, { Radius = 8, Color = Color3.new(0, 0, 0), Transparency = 0.45 })
	local lines = {
		{ "OWNER", "Hamish", "double luck weekend starts now!" },
		{ "DEV", "BlueSniper", "new biome next update" },
		{ "CREATOR", "Monster Queen", "recording a video here :)" },
		{ nil, "noob1234", "how do i get range" },
		{ "OG", "OldTimer", "train at the dummy" },
	}
	for i, l in ipairs(lines) do
		local pre = if l[1] then (TagArt.ChatPrefix(l[1]) or "") .. " " else ""
		local t = New("TextLabel", { BackgroundTransparency = 1, RichText = true, Font = Theme.Font, TextSize = 17, TextColor3 = Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(8, 8 + (i - 1) * 27), ZIndex = 7,
			Text = pre .. '<font color="#E0A3FF">' .. TagArt.Esc(l[2]) .. ':</font> ' .. TagArt.Esc(l[3]), Parent = chat })
		Theme.Stroke(t, 1, Color3.new(0, 0, 0), false)
	end
	-- leaderboard row (PlotSigns.SetBoard rich text)
	local lb = Kit.Box(root, UDim2.fromOffset(300, 120), UDim2.new(1, -316, 0, 16), 6, { Radius = 10, Stroke = 3, Color = Kit.Hex("1b2347") })
	Theme.Text({ Text = "MOST CASH", Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 6), Max = 22, Stroke = 2, ZIndex = 7, Parent = lb })
	local rows = { { "OWNER", "Hamish", "$4.53Sx" }, { "DEV", "BlueSniper", "$1.2M" }, { nil, "noob1234", "$312" } }
	for i, r in ipairs(rows) do
		local def = r[1] and TagArt.Def(r[1])
		local nmT = if def then string.format('<font color="%s">[%s]</font> %s', TagArt.Hex(TagArt.ChatColor(def)), def.text, r[2]) else r[2]
		local t = New("TextLabel", { BackgroundTransparency = 1, RichText = true, Font = Theme.Font, TextSize = 17, TextColor3 = Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.68, 0, 0, 24), Position = UDim2.fromOffset(10, 34 + (i - 1) * 27), ZIndex = 7, Text = "#" .. i .. "  " .. nmT, Parent = lb })
		Theme.Stroke(t, 1.5, Color3.new(0, 0, 0), false)
		Theme.Text({ Text = r[3], Size = UDim2.new(0.3, -10, 0, 22), Position = UDim2.new(0.7, 0, 0, 35 + (i - 1) * 27), XAlign = "Right", Max = 17, Stroke = 1.5,
			Color = Kit.Hex("8dff5a"), ZIndex = 7, Parent = lb })
	end
	-- big pills
	local x = 24
	for _, def in ipairs(TagArt.All()) do
		local p = TagArt.Pill({ Tag = def.id, Height = 34, Position = UDim2.new(0, x, 1, -60), ZIndex = 6, Parent = root })
		if p then x += p.Size.X.Offset + 12 end
	end
end
SCROLL_ID = scroll and rawget(scroll, "_id") or 0
gui_dump(screen, '{"scroll":' .. SCROLL_ID .. ',"vw":' .. SCENE.vw .. ',"vh":' .. SCENE.vh .. "}")
