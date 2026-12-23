-- Snipe for Monsters :: "Odds" window: every outcome of a paid random item / luck boost in percent, before it is bought.
-- arg: "Scaled" | "Rainbow" (eggs) | "Die<type>" | "Lucky" | "x2Luck". The numbers come from Shared/Odds (the server's own
-- roll rules) and follow what is active right now: owned dice, x2 Luck, server luck, Blizzard, highest unlocked zone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Art = require(script.Parent:WaitForChild("ShopArt"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local Odds: any = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Odds"))

local Config: any = Kit.Config
local M = {}
local Z = 4
local New = Theme.New
local WHITE = Color3.new(1, 1, 1)

local BACK = { Scaled = "Monster Egg", Rainbow = "Rainbow Egg", Lucky = "Lucky", x2Luck = "Gamepasses" } -- shop section to return to

local function serverLuck(): number
	local m = tonumber(ReplicatedStorage:GetAttribute("SFM_ServerLuck")) or 1
	local e = tonumber(ReplicatedStorage:GetAttribute("SFM_ServerLuckEnd")) or 0
	return if m > 1 and e > Kit.Now() then m else 1
end

local function frostLuck(snap: any): number
	local ev = snap.event
	if type(ev) == "table" and (tonumber(ev.endsAt) or 0) > Kit.Now() then
		for _, def in ipairs((Config.Events and Config.Events.list) or {}) do
			if def.id == ev.id then return tonumber(def.frostLuck) or 1 end
		end
	end
	return 1
end

local function hasLuckPass(snap: any): boolean
	return type(snap.passes) == "table" and snap.passes.x2Luck == true
end

local function diceSet(snap: any): { number }
	return if type(snap.diceSet) == "table" and #snap.diceSet > 0 then snap.diceSet else { 1 }
end

function M.OddsSig(snap: any, c: any): string
	return table.concat({ tostring(c.arg), table.concat(diceSet(snap), ""), tostring(hasLuckPass(snap)), tostring(serverLuck()), tostring(frostLuck(snap)),
		tostring(Kit.Unlocked(snap)) }, ",")
end

function M.Odds(content: Frame, snap: any, c: any, api: any)
	local arg = tostring(c.arg or "Scaled")
	local cw = c.cw
	local sl, fl = serverLuck(), frostLuck(snap)
	local S = Kit.Scale(content)
	local function T(size: number): number -- never under 11 real pixels
		return math.max(size, math.ceil(11 / S))
	end
	local ink = Gloss.Colors.Window.Outline
	local backH = math.max(50, math.ceil(44 / S)) -- a full finger target on phones
	Art.PolishHeader(c.win, function(cv, z)
		Art.Die(cv, 1, 42, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), z, 0, 5)
	end)
	local scroll = Kit.Scroll(content, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 1, -backH - 12), Z, 5)
	local order = 0
	local function note(text: string, h: number?)
		order += 1
		Theme.Text({ Name = "Note", Text = text, Size = UDim2.new(1, -24, 0, h or 28), Max = T(19), Stroke = 2.5, StrokeColor = ink, LayoutOrder = order, ZIndex = Z, Parent = scroll })
	end
	local inner = cw - 30
	local ROW = 34
	-- one line: name left, one or two percent columns right. head = the coloured plate above a table, else a sunken row whose
	-- fill shows the chance (`share` 0..1, one-column tables only)
	local function rowOf(name: string, color: Color3, a: string, b: string?, sub: string?, head: any?, share: number?)
		order += 1
		local row: Frame
		if head then
			local p = Gloss.Palette(head)
			row = New("Frame", { Name = "Head", BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.new(1, -12, 0, 38), LayoutOrder = order, ZIndex = Z, Parent = scroll })
			New("UICorner", { CornerRadius = UDim.new(0, 13), Parent = row })
			New("UIGradient", { Rotation = 90, Color = ColorSequence.new(p.mid, p.low), Parent = row })
			Theme.Stroke(row, 2.5, p.ink, true)
			Gloss.Rim(row, 2)
		else
			row = New("Frame", { Name = "Row", BackgroundColor3 = Gloss.Colors.Window.Well[if order % 2 == 0 then 1 else 2], BorderSizePixel = 0, Size = UDim2.new(1, -12, 0, ROW),
				LayoutOrder = order, ZIndex = Z, Parent = scroll })
			New("UICorner", { CornerRadius = UDim.new(0, 11), Parent = row })
			if share and not b and share * inner > 6 then -- (true to scale: the tiny ones show none)
				local fill = New("Frame", { Name = "Share", BackgroundColor3 = color, BackgroundTransparency = 0.45, BorderSizePixel = 0, Size = UDim2.fromScale(math.min(share, 1), 1),
					ZIndex = Z, Parent = row })
				New("UICorner", { CornerRadius = UDim.new(0, 11), Parent = fill })
			end
			local dot = New("Frame", { Name = "Dot", BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0),
				Size = UDim2.fromOffset(16, 16), ZIndex = Z + 1, Parent = row })
			New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = dot })
			Gloss.Rim(dot, 1.5)
		end
		local stroke = if head then Gloss.Ink(head) else ink
		local colW = if b then math.floor(inner * 0.22) else math.floor(inner * 0.26)
		local x0 = if head then 16 else 38
		local left = inner - 12 - x0 - colW * (if b then 2 else 1)
		local size = if head then 23 else T(19)
		Theme.Text({ Name = "Name", Text = name .. (if sub then "  " .. sub else ""), Size = UDim2.fromOffset(left, 28), Position = UDim2.new(0, x0, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5), XAlign = "Left", Max = size, Stroke = 2.5, StrokeColor = stroke, Color = if head then WHITE else color:Lerp(WHITE, 0.72), ZIndex = Z + 1, Parent = row })
		Theme.Text({ Name = "A", Text = a, Size = UDim2.fromOffset(colW, 28), Position = UDim2.new(1, -14 - (if b then colW else 0), 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5), XAlign = "Right", Max = size, Stroke = 2.5, StrokeColor = stroke, Color = WHITE, ZIndex = Z + 1, Parent = row })
		if b then
			Theme.Text({ Name = "B", Text = b, Size = UDim2.fromOffset(colW, 28), Position = UDim2.new(1, -14, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5), XAlign = "Right", Max = size, Stroke = 2.5, StrokeColor = stroke, Color = Theme.CashGreen, ZIndex = Z + 1, Parent = row })
		end
	end
	local function tiers(title: string, tbl: { any }, now: { number }, after: { number }?, colorOf: (number) -> Color3, headA: string?, headB: string?)
		rowOf(title, WHITE, headA or "", headB, nil, if title == "SIZE" then "blue" else "pink")
		for i = 1, #tbl do
			if now[i] > 0 or (after and after[i] > 0) then
				rowOf(tbl[i].name, colorOf(i), Odds.Percent(now[i]), if after then Odds.Percent(after[i]) else nil, nil, nil, now[i])
			end
		end
	end
	local function sizeColor(z: number): Color3
		return if z == 1 then Theme.White else Color3.new(1, 1, 1):Lerp((Kit.SizeStyle(z)), 0.4)
	end
	local function mutColor(m: number): Color3
		return if m == 1 then Theme.White else Kit.MutColor(m)
	end

	if arg == "Scaled" or arg == "Rainbow" then
		local b = math.clamp(Kit.Unlocked(snap), 1, #Config.Biomes)
		local o = Odds.Egg(arg, b, sl, fl)
		note(string.upper(Config.Eggs[arg].name) .. " - " .. Config.Biomes[b].name .. " (your furthest zone)")
		rowOf("MONSTER", WHITE, "Chance", nil, nil, "orange")
		for _, e in ipairs(o.species) do
			local sp = Config.Species[e.s]
			local rar = Config.Rarities[sp.rarity]
			rowOf(sp.name, Gloss.Colors.Rarity[rar.name] or Kit.RarityColor(sp.rarity), Odds.Percent(e.chance), nil, "(" .. rar.name .. ")", nil, e.chance)
		end
		tiers("SIZE", Config.Sizes, o.sizes, nil, sizeColor, "Chance")
		tiers("MUTATION", Config.Mutations, o.mutations, nil, mutColor, "Chance")
		if arg == "Scaled" then
			note("It always earns more than your best monster: +" .. Config.Eggs.Scaled.beat[1] .. "% or more. Catch a better one and it grows with you!")
		end
	else
		local set = diceSet(snap)
		local mult = sl * (if hasLuckPass(snap) then 2 else 1)
		local now = Odds.Catch(set, mult, false, fl)
		local after, head
		local t = tonumber(string.match(arg, "^Die(%d+)$"))
		if t and Config.Dice[t] then
			local name = Config.Dice[t].name
			after, head = Odds.Catch(Odds.WithDie(set, t), mult, false, fl), "+1 die"
			note(string.upper(name) .. " DICE: +1 die on every catch, up to " .. Config.MaxDice .. " dice.")
			note("It rolls " .. (Config.Dice[t].min or 1) .. " to 6, each number " .. Odds.Percent(1 / (7 - (Config.Dice[t].min or 1))) .. ". Your luck is multiplied by it.")
		elseif arg == "x2Luck" then
			after, head = Odds.Catch(set, sl * 2, false, fl), "x2 Luck"
			note("X2 LUCK: the luck of every catch is doubled.")
		else
			after, head = Odds.Catch(set, mult, true, fl), "Lucky"
			note("LUCKY SNIPE: x3 luck on one catch, and it is always BIG or larger.")
		end
		if arg == "x2Luck" then now = Odds.Catch(set, sl, false, fl) end
		tiers("SIZE", Config.Sizes, now.sizes, after.sizes, sizeColor, "Now", head)
		tiers("MUTATION", Config.Mutations, now.mutations, after.mutations, mutColor, "Now", head)
	end
	note("Size and mutation are rolled separately. Numbers are rounded, so a list can add up to 99.9% or 100.1%.", 34)
	if sl > 1 or fl > 1 then note("Includes the luck event that is running now.") end

	Kit.Button({ Parent = content, Name = "Back", Color = "info", Text = "BACK TO SHOP", Max = 24, Size = UDim2.new(1, -12, 0, backH),
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), ZIndex = Z + 1,
		OnClick = function() api.Open("Shop", BACK[arg] or "Dice") end })
	return scroll
end

return M
