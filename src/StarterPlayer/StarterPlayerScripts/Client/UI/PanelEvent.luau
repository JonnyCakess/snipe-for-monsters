-- Snipe for Monsters :: v25 window of the running event: the event monsters (caught or not) and the candy cane shop.
-- Everything in it comes from Config.Event; the server (EventService) decides.
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Art = require(script.Parent:WaitForChild("ShopArt"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Config = Kit.Config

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

local function picture(parent: Instance, it: any, size: number, pos: UDim2, z: number)
	if it.kind == "lucky" then
		Widgets.Icon("clover", parent, UDim2.fromOffset(size * 0.95, size * 0.88), pos, MID, z)
	elseif it.kind == "boost" then
		local a = Art.Canvas(parent, size, pos, MID, z, "Boost")
		Art.Target(a, 42, 44, 74, z, size)
		Art.X2(a, 66, 74, 66, z + 10, size)
	elseif it.kind == "egg" then
		Art.Egg(parent, size, pos, MID, z, it.egg)
	elseif it.kind == "monster" then
		Widgets.Icon("gift", parent, UDim2.fromOffset(size * 0.92, size * 0.9), pos, MID, z)
	else
		local def = Config.TagById[it.tag]
		local pill = Gloss.Pill({ Parent = parent, Name = "Tag", AnchorPoint = MID, Position = pos, Size = UDim2.fromOffset(size * 1.06, size * 0.34), Text = def.text, Max = size * 0.19, Color = "cyan", ZIndex = z })
		local _ = pill
	end
end

function M.Event(content: Frame, snap: any, c: any, api: any)
	local E = Config.Event
	local cw, ch = c.cw, c.ch
	local ev = if type(snap.ev) == "table" then snap.ev else { candy = 0, buys = {} }
	local buys = ev.buys or {}
	local idx = snap.idx or {}
	local gap = 8
	local tall = cw < 620

	-- candy + time
	local bal = Gloss.Pill({ Parent = content, Name = "Candy", Size = UDim2.fromOffset(170, 38), Position = UDim2.fromOffset(24, 2), Text = Kit.Commas(ev.candy or 0), Max = 27, Color = "red", ZIndex = Z })
	M.Cane(bal.Holder, 50, UDim2.new(0, 2, 0.5, 0), Z + 8)
	local time = Theme.Text({ Name = "Time", Text = "", Size = UDim2.new(1, -220, 0, 34), Position = UDim2.new(1, -4, 0, 4), AnchorPoint = Vector2.new(1, 0), XAlign = "Right", Max = 24, Stroke = 3,
		Color = Theme.GoldText, ZIndex = Z + 2, Parent = content })
	local function clock() time.Text = "Ends in " .. M.TimeLeft(math.max(0, E.to - Kit.Now())) end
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
		local pal = Gloss.CellPalette(Kit.RarityColor(sp.rarity), if has then "caught" else "missing")
		local t = Gloss.Tile({ Parent = content, Name = "M" .. i, Color = pal, Size = UDim2.fromOffset(tw, mh), Radius = 16, ZIndex = Z,
			Position = UDim2.fromOffset(((i - 1) % cols) * (tw + gap), top + ((i - 1) // cols) * (mh + gap)) })
		local d = math.min(tw, mh - 16)
		Thumbs.Make({ Parent = t.Holder, s = s, m = 1, silhouette = if has then nil else pal.ink, Size = UDim2.fromOffset(d, d), Position = UDim2.new(0.5, 0, 0.5, -11), AnchorPoint = MID, ZIndex = Z + 1 })
		Theme.Text({ Name = "Name", Text = if s == E.boss and not has then "BOSS" else sp.name, Size = UDim2.new(1, -6, 0, 23), Position = UDim2.new(0.5, 0, 1, -6), AnchorPoint = Vector2.new(0.5, 1), Max = 19, Stroke = 2.4,
			StrokeColor = pal.ink, ZIndex = Z + 30, Parent = t.Holder })
	end

	-- shop
	local y0 = top + rows * (mh + gap) + 4
	local sw = math.floor((cw - gap * (sCols - 1)) / sCols)
	local sh = math.floor((ch - y0 - 2 - gap * (sRows - 1)) / sRows)
	for i, it in ipairs(E.shop) do
		local got = buys[it.key] or 0
		local out = it.max ~= nil and got >= it.max
		local can = not out and (ev.candy or 0) >= it.price
		local card = Gloss.Tile({ Parent = content, Name = "Shop_" .. it.key, Color = Gloss.Palette("blue"), Size = UDim2.fromOffset(sw, sh), Radius = 18, ZIndex = Z,
			Position = UDim2.fromOffset(((i - 1) % sCols) * (sw + gap), y0 + ((i - 1) // sCols) * (sh + gap)) })
		local ink = Gloss.Ink("blue")
		Theme.Text({ Name = "Name", Text = it.name, Size = UDim2.new(1, -8, 0, 25), Position = UDim2.new(0.5, 0, 0, 6), AnchorPoint = Vector2.new(0.5, 0), Max = 21, Stroke = 2.5, StrokeColor = ink,
			ZIndex = Z + 24, Parent = card.Holder })
		local bh = 44
		picture(card.Holder, it, math.max(40, math.min(sw - 24, sh - bh - (if it.max then 62 else 46))), UDim2.new(0.5, 0, 0, 33 + (sh - bh - 46 - (if it.max then 16 else 0)) / 2), Z + 2)
		if it.max then
			Theme.Text({ Name = "Left", Text = got .. "/" .. it.max, Size = UDim2.new(1, -8, 0, 17), Position = UDim2.new(0.5, 0, 1, -bh - 11), AnchorPoint = Vector2.new(0.5, 1), Max = 16, Stroke = 2, StrokeColor = ink,
				Color = Theme.GoldText, ZIndex = Z + 24, Parent = card.Holder })
		end
		local b = Gloss.BubbleButton({ Parent = card.Holder, Name = "Buy", Color = if out then "grey" elseif can then "buy" else "red", Text = if out then "GOT IT" else "    " .. it.price, Max = 22,
			Size = UDim2.new(1, -14, 0, bh - 4), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -9), ZIndex = Z + 24, OnClick = function()
				if out then return end
				if not can then
					api.Toast("You need " .. it.price - (ev.candy or 0) .. " more candy canes!", Theme.FailRed)
					return
				end
				Theme.Sound("purchase")
				api.Action("EventBuy", it.key)
			end })
		if not out then M.Cane(b.Holder, 28, UDim2.new(0, 19, 0.5, -2), Z + 34) end
		Gloss.Touch(b.Btn, nil, bh)
	end
	return nil
end

return M
