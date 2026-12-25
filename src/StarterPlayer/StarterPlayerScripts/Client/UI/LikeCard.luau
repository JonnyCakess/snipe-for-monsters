-- Snipe for Monsters :: v24 one small "do you like the game?" card. Shown once per player, for good, back in the lobby after a
-- really good catch (Config.LikeCard). It gives nothing for liking and never says that it does.
local Store = require(script.Parent.Parent:WaitForChild("Store"))
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))

local Like = {}
local New = Theme.New
local L = Config.LikeCard
local MID = Vector2.new(0.5, 0.5)

-- thumbs up out of rounded blocks (white with a dark rim)
local function thumb(parent: Instance, size: number, z: number)
	local a = New("Frame", { Name = "Thumb", BackgroundTransparency = 1, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(size, size), Rotation = -8, ZIndex = z, Parent = parent })
	local ink = Gloss.Ink("blue")
	for pass = 1, 2 do
		local g = if pass == 1 then 0.1 else 0
		for _, b in ipairs({ { 0.16, 0.66, 0.2, 0.5, 0 }, { 0.62, 0.66, 0.6, 0.5, 0 }, { 0.5, 0.32, 0.22, 0.52, 14 }, { 0.82, 0.5, 0.26, 0.14, 0 } }) do
			local f = New("Frame", { BackgroundColor3 = if pass == 1 then ink else Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = MID, Position = UDim2.fromScale(b[1], b[2]),
				Size = UDim2.fromScale(b[3] + g, b[4] + g), Rotation = b[5], ZIndex = z + pass, Parent = a })
			Theme.Corner(f, UDim.new(0.28, 0))
		end
	end
end

function Like.Show(ctx: any, layer: Instance)
	local w, h = 400, 128
	local card = Gloss.Card({ Parent = layer, Name = "LikeCard", Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, (ctx.topInset or 64) + 8), Radius = 22, ZIndex = 20 })
	local hd = card.Holder
	local box = Gloss.Tile({ Parent = hd, Name = "Box", Color = Gloss.Palette("blue"), Size = UDim2.fromOffset(96, 96), Position = UDim2.fromOffset(16, 16), Radius = 20, ZIndex = 21 })
	thumb(box.Holder, 66, 23)
	Theme.Text({ Name = "Title", Text = "Having fun?", Size = UDim2.new(1, -140, 0, 34), Position = UDim2.fromOffset(126, 12), XAlign = "Left", Max = 30, Stroke = 3, ZIndex = 24, Parent = hd })
	Theme.Text({ Name = "Text", Text = "Like and favorite us!", Size = UDim2.new(1, -140, 0, 24), Position = UDim2.fromOffset(126, 46), XAlign = "Left", Max = 21, Stroke = 2.4, Color = Theme.GoldText,
		ZIndex = 24, Parent = hd })
	local shut = false
	local function close()
		if shut then return end
		shut = true
		Theme.Leave(hd, 0.17, nil, 0, -60)
	end
	local ok = Gloss.BubbleButton({ Parent = hd, Name = "Ok", Color = "buy", Text = "OK!", Max = 24, Size = UDim2.fromOffset(120, 42), Position = UDim2.fromOffset(126, 74), ZIndex = 24, OnClick = close })
	Gloss.Touch(ok.Btn, 120, 42)
	Theme.Enter(hd, { from = 0.6, dy = -(h + 80), feel = "window" })
	if not Theme.Calm() then -- the thumb goes up a beat later
		Theme.Enter(box.Holder, { from = 0.3, delay = 0.1, feel = "bouncy" })
		Theme.Enter(ok.Holder, { from = 0.4, delay = 0.18, feel = "bouncy" })
	end
	Theme.Sound("toast")
	task.delay(L.show, close)
end

-- may it come now?
function Like.Due(snap: any, played: number, busy: boolean): boolean
	return snap ~= nil and snap.likeAsked == false and (tonumber(snap.tutorial) or 1) >= 5 and played >= L.played and (tonumber(snap.bestOdds) or 0) >= L.odds and not busy
end

function Like.Init(ctx: any, layer: Instance, mode: () -> string)
	local t0 = os.clock()
	local calm = 0
	task.spawn(function()
		while true do
			task.wait(1)
			local snap = Store.Get()
			if snap and snap.likeAsked == true then return end
			local due = Like.Due(snap, os.clock() - t0, mode() ~= "base" or ctx.IsBusy() or (ctx.TopBusy ~= nil and ctx.TopBusy()))
			calm = if due then calm + 1 else 0
			if calm >= 4 then -- (a few quiet seconds in the lobby)
				ctx.Action("LikeAsked")
				Like.Show(ctx, layer)
				return
			end
		end
	end)
end

return Like
