-- Snipe for Monsters :: v24 "Rewards" window: the 7-day login streak and the gift for joining the Roblox group.
-- Rules and amounts: Server/RewardService.luau, Config.Streak, Config.GroupGift.
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Art = require(script.Parent:WaitForChild("ShopArt"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Config = Kit.Config

local M = {}
local Z = 4
local MID = Vector2.new(0.5, 0.5)

local function words(r: any): string
	if r.kind == "cash" then return "Cash" end
	if r.kind == "boost" then return "2x " .. r.seconds // 60 .. " min" end
	if r.kind == "lucky" then return r.n .. " Lucky" end
	return Config.Eggs[r.egg].name
end

local function picture(parent: Instance, r: any, size: number, pos: UDim2, z: number)
	if r.kind == "boost" then
		local a = Art.Canvas(parent, size, pos, MID, z, "Boost")
		Art.Target(a, 42, 44, 74, z, size)
		Art.X2(a, 66, 74, 66, z + 10, size)
	elseif r.kind == "egg" then
		Art.Egg(parent, size, pos, MID, z, r.egg)
	elseif r.kind == "lucky" then
		Widgets.Icon("clover", parent, UDim2.fromOffset(size * 0.95, size * 0.88), pos, MID, z)
	else
		Art.ProductIcon(parent, "Money", 2, size, pos, z)
	end
end

local function tick(parent: Instance, size: number, pos: UDim2, z: number)
	local b = Gloss.Bubble({ Name = "Done", Parent = parent, Color = "green", Size = UDim2.fromOffset(size, size), Radius = UDim.new(0.5, 0), AnchorPoint = MID, Position = pos,
		Glint = false, Shadow = false, ZIndex = z })
	for pass = 1, 2 do
		for _, q in ipairs({ { 0.34, 0.6, 0.15, 0.36, -42 }, { 0.58, 0.48, 0.15, 0.6, 38 } }) do
			local g = if pass == 1 then 0.1 else 0
			local f = Theme.New("Frame", { BackgroundColor3 = if pass == 1 then b.Pal.ink else Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = MID, Position = UDim2.fromScale(q[1], q[2]),
				Size = UDim2.fromScale(q[3] + g, q[4] + g), Rotation = q[5], ZIndex = z + 4 + pass, Parent = b.Holder })
			Theme.Corner(f, UDim.new(0.5, 0))
		end
	end
end

function M.RewardsSig(snap: any): string
	local s, g = snap.streak or {}, snap.group
	return table.concat({ tostring(s.day), tostring(s.ready), if type(g) == "table" then g.id .. tostring(g.done) else "-" }, "|")
end

function M.Rewards(content: Frame, snap: any, c: any, api: any)
	local cw, ch = c.cw, c.ch
	local s = snap.streak or { day = 1, ready = false }
	local group = if type(snap.group) == "table" then snap.group else nil
	local fs = Kit.TextSize(content, 13, 11.6)

	local groupH = if group then 116 else 0
	local btnH = 58
	local n = #Config.Streak
	local gap = 8
	local cols = if cw < 620 then 4 else n -- portrait phone: two rows, day 7 takes the last two places
	local tw = math.floor((cw - gap * (cols - 1)) / cols)
	local rows = math.ceil(n / cols)
	local top = 36
	local th = math.floor(math.clamp((ch - top - btnH - 24 - (if group then groupH + 12 else 0) - gap * (rows - 1)) / rows, 96, 210))

	Theme.Text({ Name = "Hint", Text = "Come back every day!", Size = UDim2.new(1, 0, 0, 28), Position = UDim2.new(0.5, 0, 0, 2), AnchorPoint = Vector2.new(0.5, 0), Max = 25, Stroke = 3,
		Color = Theme.GoldText, ZIndex = Z + 2, Parent = content })
	for i, r in ipairs(Config.Streak) do
		local done = i < s.day or (i == s.day and not s.ready)
		local now = i == s.day and s.ready
		local wide = cols == 4 and i == n
		local w = if wide then tw * 2 + gap else tw
		local t = Gloss.Tile({ Parent = content, Name = "Day" .. i, Color = Gloss.Palette(if i == n then "gold" elseif now then "green" elseif done then "indigo" else "blue"),
			Size = UDim2.fromOffset(w, th), Position = UDim2.fromOffset(((i - 1) % cols) * (tw + gap), top + ((i - 1) // cols) * (th + gap)), Radius = 18, ZIndex = Z })
		if now then t:SetSelected(true) end
		local ink = t.Pal and t.Pal.ink or Gloss.Ink("blue")
		Theme.Text({ Name = "Day", Text = "DAY " .. i, Size = UDim2.new(1, -6, 0, 26), Position = UDim2.new(0.5, 0, 0, 6), AnchorPoint = Vector2.new(0.5, 0), Max = 22, Stroke = 2.6, StrokeColor = ink,
			ZIndex = Z + 6, Parent = t.Holder })
		picture(t.Holder, r, math.min(w - 10, th - 66), UDim2.new(0.5, 0, 0.5, 2), Z + 2)
		Theme.Text({ Name = "What", Text = words(r), Size = UDim2.new(1, -6, 0, 26), Position = UDim2.new(0.5, 0, 1, -7), AnchorPoint = Vector2.new(0.5, 1), Max = math.max(18, fs), Stroke = 2.4,
			StrokeColor = ink, ZIndex = Z + 40, Parent = t.Holder })
		if done then tick(t.Holder, math.min(46, tw * 0.55), UDim2.fromScale(0.5, 0.5), Z + 44) end
	end

	local y = top + rows * (th + gap) + 6
	local claim = Gloss.BubbleButton({ Parent = content, Name = "Claim", Color = if s.ready then "buy" else "grey", Text = if s.ready then "CLAIM DAY " .. s.day .. "!" else "", Max = 30,
		Size = UDim2.fromOffset(math.min(300, cw), btnH), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), ZIndex = Z + 2, OnClick = function()
			if s.ready then
				Theme.Sound("claim")
				api.Action("StreakClaim")
			else
				api.Toast("Already claimed! Come back tomorrow.", Theme.FailRed)
			end
		end })
	Gloss.Touch(claim.Btn, nil, btnH)
	if s.ready then
		task.delay(0.5, function() if claim.Holder.Parent then claim:Sweep() end end)
	else
		local function wait()
			local left = math.max(0, (tonumber(snap.questsReset) or 0) - Kit.Now())
			claim:SetText(string.format("NEXT IN %dh %02dm", left // 3600, left % 3600 // 60))
		end
		wait()
		api.Live(wait)
	end

	if group then
		local g = Gloss.Card({ Parent = content, Name = "Group", Size = UDim2.fromOffset(cw, groupH), Position = UDim2.fromOffset(0, ch - groupH - 2), Fill = "purple", Color = "purple", ZIndex = Z })
		local ink = Gloss.Ink("purple")
		Widgets.Icon("gift", g.Holder, UDim2.fromOffset(78, 74), UDim2.fromOffset(58, groupH / 2), MID, Z + 3)
		local bw = math.min(190, cw * 0.32)
		local tx = 108
		Theme.Text({ Name = "Title", Text = "Join our group!", Size = UDim2.new(1, -tx - bw - 28, 0, 36), Position = UDim2.fromOffset(tx, 18), XAlign = "Left", Max = 30, Stroke = 3, StrokeColor = ink,
			ZIndex = Z + 3, Parent = g.Holder })
		local gifts = {}
		for _, r in ipairs(Config.GroupGift) do
			table.insert(gifts, if r.kind == "lucky" then r.n .. " Lucky Snipes" else words(r))
		end
		Theme.Text({ Name = "Gift", Text = table.concat(gifts, " + "), Size = UDim2.new(1, -tx - bw - 28, 0, 30), Position = UDim2.fromOffset(tx, 60), XAlign = "Left", Max = 22, Stroke = 2.6, StrokeColor = ink,
			Color = Theme.GoldText, ZIndex = Z + 3, Parent = g.Holder })
		if group.done then
			tick(g.Holder, 62, UDim2.new(1, -20 - bw / 2, 0.5, 0), Z + 3)
		else
			local b
			b = Gloss.BubbleButton({ Parent = g.Holder, Name = "Join", Color = "buy", Text = "GET IT!", Max = 28, Size = UDim2.fromOffset(bw, 60), AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -16, 0.5, -1), ZIndex = Z + 3, OnClick = function()
					if c.joining then return end
					c.joining = true
					task.spawn(function()
						-- Roblox's own "join group" window; players who are members already skip it. The server checks for itself.
						local ok, res = pcall(function()
							return (game:GetService("GroupService") :: any):PromptJoinAsync(group.id)
						end)
						c.joining = false
						local name = if ok and typeof(res) == "EnumItem" then res.Name else ""
						if name == "JoinRequestPending" then
							api.Toast("Request sent! Get your gift when you are in.", Theme.GoldText)
						else
							api.Action("GroupClaim")
						end
					end)
				end })
			Gloss.Touch(b.Btn, nil, 60)
		end
	end
	return nil
end

return M
