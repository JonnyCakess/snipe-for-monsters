-- Snipe for Monsters :: "Odds" window: every outcome of a paid random item / luck boost in percent, before it is bought.
-- arg: "Scaled" | "Rainbow" (eggs) | "Die<type>" | "Lucky" | "x2Luck". The numbers come from Shared/Odds (the server's own
-- roll rules) and follow what is active right now: owned dice, x2 Luck, server luck, Blizzard, highest unlocked zone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Odds: any = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Odds"))

local Config: any = Kit.Config
local M = {}
local Z = 4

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
	local scroll = Kit.Scroll(content, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 1, -58), Z, 4)
	local order = 0
	local function note(text: string, h: number?)
		order += 1
		Kit.Note(scroll, text, order, Z, h or 26)
	end
	local inner = cw - 30
	-- one line: name left, one or two percent columns right
	local function rowOf(name: string, color: Color3, a: string, b: string?, sub: string?)
		order += 1
		local row = Kit.Row(scroll, order, 32, Z)
		local colW = if b then math.floor(inner * 0.24) else math.floor(inner * 0.3)
		local left = inner - 24 - colW * (if b then 2 else 1)
		Theme.Text({ Name = "Name", Text = name .. (if sub then "  " .. sub else ""), Size = UDim2.fromOffset(left, 24), Position = UDim2.new(0, 12, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5), XAlign = "Left", Max = 18, Stroke = 2, Color = color, ZIndex = Z + 1, Parent = row })
		Theme.Text({ Name = "A", Text = a, Size = UDim2.fromOffset(colW, 24), Position = UDim2.new(1, -12 - (if b then colW else 0), 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5), XAlign = "Right", Max = 18, Stroke = 2, Color = Theme.White, ZIndex = Z + 1, Parent = row })
		if b then
			Theme.Text({ Name = "B", Text = b, Size = UDim2.fromOffset(colW, 24), Position = UDim2.new(1, -12, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5), XAlign = "Right", Max = 18, Stroke = 2, Color = Theme.CashGreen, ZIndex = Z + 1, Parent = row })
		end
	end
	local function tiers(title: string, tbl: { any }, now: { number }, after: { number }?, colorOf: (number) -> Color3, headA: string?, headB: string?)
		rowOf(title, Theme.GoldText, headA or "", headB)
		for i = 1, #tbl do
			if now[i] > 0 or (after and after[i] > 0) then
				rowOf(tbl[i].name, colorOf(i), Odds.Percent(now[i]), if after then Odds.Percent(after[i]) else nil)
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
		rowOf("MONSTER", Theme.GoldText, "Chance")
		for _, e in ipairs(o.species) do
			local sp = Config.Species[e.s]
			rowOf(sp.name, Kit.RarityColor(if sp.rarity == 7 then 1 else sp.rarity), Odds.Percent(e.chance), nil, "(" .. Config.Rarities[sp.rarity].name .. ")")
		end
		tiers("SIZE", Config.Sizes, o.sizes, nil, sizeColor, "Chance")
		tiers("MUTATION", Config.Mutations, o.mutations, nil, mutColor, "Chance")
		if arg == "Scaled" then
			note("It always earns more than your best monster: +" .. Config.Eggs.Scaled.beat[1] .. "% or more.")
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

	Kit.Button({ Parent = content, Name = "Back", Color = "info", Text = "BACK TO SHOP", Max = 24, Size = UDim2.new(1, -4, 0, 48), Radius = 12,
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), ZIndex = Z + 1,
		OnClick = function() api.Open("Shop", BACK[arg] or "Dice") end })
	return scroll
end

return M
