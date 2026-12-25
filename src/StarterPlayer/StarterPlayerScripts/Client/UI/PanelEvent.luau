-- Snipe for Monsters :: v25 window of the running event: the event monsters (caught or not) and the candy cane shop.
-- Everything in it comes from Config.Event; the server (EventService) decides.
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Art = require(script.Parent:WaitForChild("ShopArt"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Config = Kit.Config
local Shop3D: any = nil
pcall(function() Shop3D = require(script.Parent:WaitForChild("Shop3D", 5) :: any) end)

local M = {}
local Z = 4
local MID = Vector2.new(0.5, 0.5)

-- red and white candy cane out of rounded blocks
function M.Cane(parent: Instance, size: number, pos: UDim2, z: number)
	local a = Theme.New("Frame", { Name = "Cane", BackgroundTransparency = 1, AnchorPoint = MID, Position = pos, Size = UDim2.fromOffset(size, size), Rotation = 14, ZIndex = z, Parent = parent })
	local P = { { 0.36, 0.9 }, { 0.36, 0.73 }, { 0.36, 0.56 }, { 0.36, 0.39 }, { 0.41, 0.23 }, { 0.55, 0.14 }, { 0.69, 0.2 }, { 0.74, 0.35 } }
	for pass = 1, 2 do
		for i, p in ipairs(P) do
			local g = if pass == 1 then 0.1 else 0
			local f = Theme.New("Frame", { BackgroundColor3 = if pass == 1 then Color3.fromRGB(70, 8, 24) elseif i % 2 == 1 then Color3.fromRGB(238, 44, 62) else Color3.new(1, 1, 1), BorderSizePixel = 0,
				AnchorPoint = MID, Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromScale(0.2 + g, 0.2 + g), ZIndex = z + pass, Parent = a })
			Theme.Corner(f, UDim.new(0.4, 0))
			if pass == 2 and i > 1 then -- wet shine
				local w = Theme.New("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = if i % 2 == 1 then 0.35 else 0.1, BorderSizePixel = 0, AnchorPoint = MID,
					Position = UDim2.fromScale(0.3, 0.32), Size = UDim2.fromScale(0.26, 0.4), ZIndex = z + 3, Parent = f })
				Theme.Corner(w, UDim.new(0.5, 0))
			end
		end
	end
	return a
end

function M.TimeLeft(left: number): string
	if left >= 86400 then return left // 86400 .. "d " .. left % 86400 // 3600 .. "h" end
	return string.format("%dh %02dm", left // 3600, left % 3600 // 60)
end

function M.EventSig(snap: any): string
	local e = snap.ev
	if type(e) ~= "table" then return "-" end
	local t = { tostring(e.candy), tostring(e.boss) }
	for _, it in ipairs(Config.Event.shop) do table.insert(t, tostring((e.buys or {})[it.key] or 0)) end
	for i = 0, Config.Event.count - 1 do table.insert(t, if (snap.idx or {})[Config.IdxKey(Config.Event.first + i)] then "x" else ".") end
	return table.concat(t, "|")
end

-- one colour per item (green is only for buying), and its 3D model from the Robux shop
local HUE = { lucky = "gold", boost = "red", tag = "blue", monster = "pink", egg = "purple" }
local KEY3D = { lucky = "Lucky1", boost = "x2Range", monster = "Gift", cash = "Money2" }

local function flat(parent: Instance, it: any, size: number, pos: UDim2, z: number): GuiObject
	if it.kind == "lucky" then
		return Widgets.Icon("clover", parent, UDim2.fromOffset(size * 0.95, size * 0.88), pos, MID, z)
	elseif it.kind == "boost" then
		local a = Art.Canvas(parent, size, pos, MID, z, "Boost")
		Art.Target(a, 42, 44, 74, z, size)
		Art.X2(a, 66, 74, 66, z + 10, size)
		return a
	elseif it.kind == "cash" then
		return Art.ProductIcon(parent, "Money", 2, size, pos, z)
	elseif it.kind == "egg" then
		return Art.Egg(parent, size, pos, MID, z, it.egg)
	end
	return Widgets.Icon("gift", parent, UDim2.fromOffset(size * 0.92, size * 0.9), pos, MID, z)
end

local function picture(parent: Instance, it: any, size: number, pos: UDim2, z: number, hover: GuiObject)
	if it.kind == "tag" then -- the name tag with snow on it
		local w, h = size * 1.12, size * 0.4
		local pill = Gloss.Pill({ Parent = parent, Name = "Tag", AnchorPoint = MID, Position = pos, Size = UDim2.fromOffset(w, h), Text = Config.TagById[it.tag].text, Max = size * 0.2, Color = "cyan", ZIndex = z })
		for _, q in ipairs({ { 0.2, 0.26, 0.3 }, { 0.4, 0.3, 0.38 }, { 0.62, 0.3, 0.32 }, { 0.81, 0.22, 0.26 } }) do
			local f = Theme.New("Frame", { Name = "Snow", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = MID, Position = UDim2.new(q[1], 0, 0, 0), Size = UDim2.fromOffset(w * q[2], h * q[3]), ZIndex = z + 8, Parent = pill.Holder })
			Theme.Corner(f, UDim.new(0.5, 0))
			Theme.New("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 226, 255)), Parent = f })
		end
		return
	end
	local key = if it.kind == "egg" then it.egg else KEY3D[it.kind]
	if Shop3D and key and pcall(Shop3D.Mount, { Parent = parent, Key = key, Size = UDim2.fromOffset(size * 1.12, size * 1.12), Position = pos, AnchorPoint = MID, ZIndex = z, Hover = hover,
		Fallback = function() return flat(parent, it, size, pos, z) end }) then
		return
	end
	flat(parent, it, size, pos, z)
end

-- glossy jelly card: body with rays and rim (ShopArt), a big soft shine over the upper half and a small window reflection
local function jelly(content: Frame, name: string, color: any, w: number, h: number, x: number, y: number, anim: any, i: number, dim: boolean?): (Frame, any)
	local body, _, _, pal = Art.CardShell(content, UDim2.fromOffset(w, h), UDim2.fromOffset(x, y), Z, { Name = name, Color = color, Radius = 18, Lip = 6, Anim = anim, Phase = i * 23, RayAlpha = if dim then 0.86 else 0.66,
		GlowAlpha = if dim then 0.93 else 0.84 })
	local shine = Art.Gloss(body, Z + 2, UDim.new(0, 15), 0.4, if dim then 0.45 else 0.25)
	shine.Position, shine.Size = UDim2.fromOffset(4, 4), UDim2.new(1, -8, 0.4, 0)
	local g = Theme.New("Frame", { Name = "Glint", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1, BorderSizePixel = 0, AnchorPoint = MID, Position = UDim2.fromOffset(17, 13), Size = UDim2.fromOffset(15, 6), Rotation = -24,
		ZIndex = Z + 3, Parent = body })
	Theme.Corner(g, UDim.new(0.5, 0))
	return body, pal
end

M.Jelly, M.Picture = jelly, picture -- (the Rewards window uses them too)

function M.Event(content: Frame, snap: any, c: any, api: any)
	local E = Config.Event
	local cw, ch = c.cw, c.ch
	local ev = if type(snap.ev) == "table" then snap.ev else { candy = 0, buys = {} }
	local buys = ev.buys or {}
	local idx = snap.idx or {}
	local gap = 8
	local tall = cw < 620
	local anim = Art.Animator(content)

	-- candy + time
	local bal = Gloss.Pill({ Parent = content, Name = "Candy", Size = UDim2.fromOffset(170, 38), Position = UDim2.fromOffset(24, 2), Text = Kit.Commas(ev.candy or 0), Max = 27, Color = "red", ZIndex = Z })
	M.Cane(bal.Holder, 50, UDim2.new(0, 2, 0.5, 0), Z + 8)
	local time = Gloss.Pill({ Parent = content, Name = "Time", Size = UDim2.fromOffset(if tall then 158 else 200, 36), Position = UDim2.new(1, -3, 0, 3), AnchorPoint = Vector2.new(1, 0), Text = "Ends in", Max = if tall then 18 else 21, Color = "indigo", ZIndex = Z })
	local function clock() time:SetText("Ends in " .. M.TimeLeft(math.max(0, E.to - Kit.Now()))) end
	clock()
	api.Live(clock)

	-- monsters
	local n = E.count
	local cols = if tall then 3 else n
	local rows = math.ceil(n / cols)
	local top = 48
	local sCols = if tall then 3 else #E.shop
	local sRows = math.ceil(#E.shop / sCols)
	local free = ch - top - 12 - gap * (rows - 1) - gap * (sRows - 1)
	local tw = math.floor((cw - gap * (cols - 1)) / cols)
	local mh = math.floor(math.min(free * 0.42 / rows, tw + 26))
	for i = 1, n do
		local s = E.first + i - 1
		local sp = Config.Species[s]
		local has = idx[Config.IdxKey(s)] ~= nil
		local pal = Gloss.CellPalette(Kit.RarityColor(sp.rarity), "caught")
		local t = jelly(content, "M" .. i, if s == E.boss then Color3.fromRGB(214, 40, 58) else pal.mid, tw, mh, ((i - 1) % cols) * (tw + gap), top + ((i - 1) // cols) * (mh + gap), anim, i, not has)
		local d = math.min(tw, mh - 16)
		Thumbs.Make({ Parent = t, s = s, m = 1, silhouette = if has then nil elseif s == E.boss then Color3.fromRGB(70, 6, 18) else pal.ink, Size = UDim2.fromOffset(d, d), Position = UDim2.new(0.5, 0, 0.5, -11), AnchorPoint = MID, ZIndex = Z + 5 })
		Theme.Text({ Name = "Name", Text = if s == E.boss and not has then "BOSS" else sp.name, Size = UDim2.new(1, -6, 0, 23), Position = UDim2.new(0.5, 0, 1, -6), AnchorPoint = Vector2.new(0.5, 1), Max = 19, Stroke = 2.4,
			StrokeColor = pal.ink, ZIndex = Z + 30, Parent = t })
	end

	-- shop
	local y0 = top + rows * (mh + gap) + 4
	local sw = math.floor((cw - gap * (sCols - 1)) / sCols)
	local sh = math.floor((ch - y0 - 2 - gap * (sRows - 1)) / sRows)
	for i, it in ipairs(E.shop) do
		local got = buys[it.key] or 0
		local top1 = if it.daily then 1 else it.max -- (daily: the server sends 1 = bought today)
		local out = top1 ~= nil and got >= top1
		local can = not out and (ev.candy or 0) >= it.price
		local card, pal = jelly(content, "Shop_" .. it.key, HUE[it.kind] or "blue", sw, sh, ((i - 1) % sCols) * (sw + gap), y0 + ((i - 1) // sCols) * (sh + gap), anim, i)
		local ink = pal.ink
		Theme.Text({ Name = "Name", Text = it.name, Size = UDim2.new(1, -8, 0, 25), Position = UDim2.new(0.5, 0, 0, 6), AnchorPoint = Vector2.new(0.5, 0), Max = 21, Stroke = 2.5, StrokeColor = ink,
			ZIndex = Z + 24, Parent = card })
		local bh = 44
		picture(card, it, math.max(40, math.min(sw - 24, sh - bh - (if top1 then 62 else 46))), UDim2.new(0.5, 0, 0, 33 + (sh - bh - 46 - (if top1 then 16 else 0)) / 2), Z + 4, card)
		if top1 then
			Theme.Text({ Name = "Left", Text = if it.daily then "1 A DAY" else got .. "/" .. it.max, Size = UDim2.new(1, -8, 0, 17), Position = UDim2.new(0.5, 0, 1, -bh - 11), AnchorPoint = Vector2.new(0.5, 1), Max = 16, Stroke = 2, StrokeColor = ink,
				Color = Theme.GoldText, ZIndex = Z + 24, Parent = card })
		end
		local b = Gloss.BubbleButton({ Parent = card, Name = "Buy", Color = if out then "grey" elseif can then "buy" else "red", Text = if out then (if it.daily then "TOMORROW" else "GOT IT") else (if it.price >= 1000 then "       " else "    ") .. Kit.Commas(it.price), Max = 22,
			Size = UDim2.new(1, -14, 0, bh - 4), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -9), ZIndex = Z + 24, OnClick = function()
				if out then return end
				if not can then
					Kit.Refuse(card.Parent :: any, bal.Holder)
					api.Toast("You need " .. it.price - (ev.candy or 0) .. " more candy canes!", Theme.FailRed)
					return
				end
				Theme.Sound("purchase")
				c.bought, c.boughtAt = it.key, got
				api.Action("EventBuy", it.key)
			end })
		-- bought just now: the card is stamped
		if c.bought == it.key and got > (c.boughtAt or 0) then
			c.bought = nil
			Kit.Stamp(card.Parent :: any, b.Holder)
			Theme.Punch(bal.Holder, -0.1)
		end
		if not out then M.Cane(b.Holder, 28, UDim2.new(0, 19, 0.5, -2), Z + 34) end
		Gloss.Touch(b.Btn, nil, bh)
	end
	return nil
end

return M
