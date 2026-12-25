-- Snipe for Monsters :: v24 "Rewards" window: the 7-day login streak and the gift for joining the Roblox group.
-- Rules and amounts: Server/RewardService.luau, Config.Streak, Config.GroupGift.
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Art = require(script.Parent:WaitForChild("ShopArt"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local Look = require(script.Parent:WaitForChild("PanelEvent")) -- v25.1: the same glossy cards and 3D items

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

local function tick(parent: Instance, size: number, pos: UDim2, z: number): Frame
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
	return b.Holder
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
	local cols = if cw < 620 or not group then 4 else n -- two rows: day 7 takes the last two places
	local tw = math.floor((cw - gap * (cols - 1)) / cols)
	local rows = math.ceil(n / cols)
	local top = 36
	local anim = Art.Animator(content)
	local th = math.floor(math.clamp((ch - top - btnH - 24 - (if group then groupH + 12 else 0) - gap * (rows - 1)) / rows, 96, 210))

	Theme.Text({ Name = "Hint", Text = "Come back every day!", Size = UDim2.new(1, 0, 0, 28), Position = UDim2.new(0.5, 0, 0, 2), AnchorPoint = Vector2.new(0.5, 0), Max = 25, Stroke = 3,
		Color = Theme.GoldText, ZIndex = Z + 2, Parent = content })
	for i, r in ipairs(Config.Streak) do
		local done = i < s.day or (i == s.day and not s.ready)
		local now = i == s.day and s.ready
		local wide = cols == 4 and i == n
		local w = if wide then tw * 2 + gap else tw
		local t, pal = Look.Jelly(content, "Day" .. i, if i == n then "gold" elseif now then "green" elseif done then "indigo" else ({ cash = "cyan", boost = "red", lucky = "purple" })[r.kind] or "blue", w, th,
			((i - 1) % cols) * (tw + gap), top + ((i - 1) // cols) * (th + gap), anim, i, done)
		if now then Theme.Stroke(t, 4, Color3.new(1, 1, 1), true) end
		local ink = pal.ink
		Theme.Text({ Name = "Day", Text = "DAY " .. i, Size = UDim2.new(1, -6, 0, 26), Position = UDim2.new(0.5, 0, 0, 6), AnchorPoint = Vector2.new(0.5, 0), Max = 22, Stroke = 2.6, StrokeColor = ink,
			ZIndex = Z + 6, Parent = t })
		Look.Picture(t, r, math.min(w - 16, th - 62), UDim2.new(0.5, 0, 0.5, 0), Z + 4, t)
		Theme.Text({ Name = "What", Text = words(r), Size = UDim2.new(1, -6, 0, 26), Position = UDim2.new(0.5, 0, 1, -7), AnchorPoint = Vector2.new(0.5, 1), Max = math.max(18, fs), Stroke = 2.4,
			StrokeColor = ink, ZIndex = Z + 40, Parent = t })
		local card = t.Parent :: any
		local mark = if done then tick(t, math.min(46, tw * 0.55), UDim2.fromScale(0.5, 0.5), Z + 44) else nil
		if c.claimed and not s.ready then
			if i == c.claimed then Kit.Stamp(card, mark, Theme.GoldText) elseif i == c.claimed + 1 then Kit.Wake(card, t, 0.5) end
		end
	end

	local fresh = c.claimed ~= nil and not s.ready -- (claimed a moment ago)
	if fresh then c.claimed = nil end

	local y = top + rows * (th + gap) + 6
	local claim = Gloss.BubbleButton({ Parent = content, Name = "Claim", Color = if s.ready then "buy" else "grey", Text = if s.ready then "CLAIM DAY " .. s.day .. "!" else "", Max = 30,
		Size = UDim2.fromOffset(math.min(300, cw), btnH), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), ZIndex = Z + 2, OnClick = function()
			if s.ready then
				Theme.Sound("claim")
				c.claimed = s.day
				task.delay(3, function() c.claimed = nil end) -- (the server said no)
				api.Action("StreakClaim")
			else
				api.Toast("Already claimed! Come back tomorrow.", Theme.FailRed)
			end
		end })
	Gloss.Touch(claim.Btn, nil, btnH)
	if s.ready then
		Theme.Nudge(claim.Holder, 1.2, 4.5, function()
			claim:Sweep()
			return true
		end)
	else
		local function wait()
			local left = math.max(0, (tonumber(snap.questsReset) or 0) - Kit.Now())
			claim:SetText(string.format("NEXT IN %dh %02dm", left // 3600, left % 3600 // 60))
		end
		wait()
		api.Live(wait)
		if fresh then Theme.Enter(claim.Holder, { from = 0.8 }) end
	end

	if group then
		local g = Gloss.Card({ Parent = content, Name = "Group", Size = UDim2.fromOffset(cw, groupH), Position = UDim2.fromOffset(0, ch - groupH - 2), Fill = "purple", Color = "purple", ZIndex = Z })
		local ink = Gloss.Ink("purple")
		Look.Picture(g.Holder, { kind = "monster" }, 84, UDim2.fromOffset(58, groupH / 2), Z + 3, g.Holder)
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
			if not s.ready then Theme.Nudge(b.Holder, 2.5, 6) end -- (one call at a time: first the daily reward)
		end
	end
	return nil
end

return M
