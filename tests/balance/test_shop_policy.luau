-- The Robux shop for players who may / may not buy random items (Roblox policy), and dice that would not help.
local UI = CLIENT_UI
local Kit = require(UI:FindFirstChild("PanelKit"))
local PanelRobux = require(UI:FindFirstChild("PanelRobux"))
CAMERA.ViewportSize = Vector2.new(1280, 720)
local pass, fail = 0, 0
local function check(c, what) if c then pass += 1 else fail += 1 print("FAIL: " .. what) end end
local function build(paidRandom, set)
	local snap = { paidRandom = paidRandom, diceSet = set, range = 0, unlocked = 1, cash = 0, income = 0, productAmounts = {}, diceUp = {}, passes = {},
		luckyCharges = 0, eggs = {}, codes = {}, pen = { false }, bag = {} }
	SNAP = snap
	local root = Instance.new("Frame")
	local opened = {}
	local api = { Action = function() end, Toast = function() end, ShowRoll = function() end, Live = function() end, SetCodeBox = function() end,
		Refresh = function() end, Close = function() end, Open = function(n, a) table.insert(opened, n .. ":" .. tostring(a)) end }
	local c: any = { name = "Shop", w = 740, h = 540, cw = 716, ch = 468, live = {}, firstBuild = false, alive = true }
	c.win = Kit.Window(root, { title = "Shop", header = "purple", w = 740, h = 540, onClose = function() end })
	PanelRobux.Shop(c.win.Content, snap, c, api)
	local texts = {}
	for _, d in ipairs(c.win.Content:GetDescendants()) do
		if d:IsA("TextLabel") and type(d.Text) == "string" then texts[string.lower(d.Text)] = (texts[string.lower(d.Text)] or 0) + 1 end
	end
	local sig = PanelRobux.ShopSig(snap)
	return texts, sig
end
local yes, sigYes = build(true, { 1 })
for _, t in ipairs({ "dice upgrades", "lucky snipe", "monster egg", "rainbow egg", "x2 luck", "x2 cash" }) do check(yes[t], "allowed: shows " .. t) end
check((yes["odds"] or 0) >= 4 + 3 + 1 + 2, "allowed: an ODDS button on every dice, lucky, x2 luck and egg card, got " .. tostring(yes["odds"]))
check(yes["not needed"] == nil, "allowed: every die helps a new player")
for _, v in ipairs({ false, "nil" }) do
	local no, sigNo = build(if v == "nil" then nil else v, { 1 })
	for _, t in ipairs({ "dice upgrades", "lucky snipe", "monster egg", "rainbow egg", "x2 luck", "+10 lucky snipes!", "odds" }) do check(no[t] == nil, "restricted: hides " .. t) end
	check(no["x2 cash"] and no["x2 range"] and no["money & range"] and no["codes"], "restricted: the rest of the shop stays")
	check(sigNo ~= sigYes, "the open shop rebuilds when the answer arrives")
end
local full = build(true, { 3, 3, 3, 3, 3, 3, 3, 3 })
check(full["not needed"] == 2, "8 rainbow dice: gold and rainbow are not sold, got " .. tostring(full["not needed"]))
print(("shop policy test: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("failed") end
