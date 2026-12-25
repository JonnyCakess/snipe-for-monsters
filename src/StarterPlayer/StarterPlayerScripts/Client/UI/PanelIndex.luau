-- Snipe for Monsters :: "Index" panel. One row per zone (zone tile with two of its monsters, eight cells, progress bar),
-- next to it the selected monster, the zone reward and its LOCKED / ACTIVE plate; the total sits in the window header.
-- v19: bubble look (target picture: research/renders/v19_index_target.png). Cells keep their rarity colour while the monster is
-- missing, only its shape is dark. The columns follow the text: nothing that must be read gets below 11 real pixels.
-- Rows are built when they scroll near (Kit.LazyList).
local Theme = require(script.Parent:WaitForChild("Theme"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))

local Config = Kit.Config
local New = Theme.New

local M = {}
local Z = 4
local C = Gloss.Colors

local state = { sel = nil :: number?, scrollY = nil :: number? }

local function biomeCount(snap: any, b: number): (number, number)
	local per = Kit.SpeciesPer()
	local n = 0
	for slot = 1, per do
		local s = Kit.SpeciesIndex(b, slot)
		if Config.Species[s] and Kit.Caught(snap, s) then n += 1 end
	end
	return n, per
end

local function zoneColor(b: number): Color3
	return C.Zone[(b - 1) % #C.Zone + 1]
end

local function zoneName(b: number): string
	return tostring(Config.Biomes[b] and Config.Biomes[b].name or ("Zone " .. b))
end

local function rarityOf(s: number): (number, any, Color3)
	local sp = Config.Species[s]
	local r = tonumber(sp and sp.rarity) or 1
	local rar = Kit.Rarity(r)
	return r, rar, C.Rarity[tostring(rar.name)] or Kit.RarityColor(r)
end

function M.IndexSig(snap: any, _c: any): string
	local parts = { tostring(Kit.Unlocked(snap)) }
	for s = 1, #Config.Biomes * Config.SpeciesPerBiome do
		table.insert(parts, if Kit.Caught(snap, s) then "1" else "0")
	end
	for b = 1, #Config.Biomes do -- (v23 trophies)
		table.insert(parts, if type(snap.trophies) == "table" and snap.trophies[b] == true then "t" else "-")
	end
	return table.concat(parts, "")
end

-- "3/144" pill in the window header (kept across rebuilds)
local function headerTotal(c: any, n: number, total: number)
	local header = c.win and c.win.Header
	if not header then return end
	local text = n .. "/" .. total
	local old = header:FindFirstChild("IndexTotal")
	local lbl = old and old:FindFirstChild("Label")
	if lbl and lbl:IsA("TextLabel") then
		lbl.Text = text
		return
	end
	Gloss.Pill({ Parent = header, Name = "IndexTotal", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -56, 0.5, -2), Size = UDim2.fromOffset(134, 32),
		ZIndex = header.ZIndex + 4, Text = text, IconColor = "white", IconMake = function(parent: Instance, z: number)
			Widgets.Icon("pawblue", parent, UDim2.fromScale(0.72, 0.66), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), z)
		end })
end

function M.Index(content: Frame, snap: any, c: any, api: any)
	local cw, ch = c.cw, c.ch
	local nb = #Config.Biomes
	local unlocked = math.max(1, Kit.Unlocked(snap))
	local per = Kit.SpeciesPer()
	if c.firstBuild then
		state.sel = nil
		state.scrollY = nil
		local b0 = tonumber(c.arg)
		if b0 then state.sel = Kit.SpeciesIndex(math.clamp(b0, 1, nb), 1) end
	end
	if not state.sel or not Config.Species[state.sel] then
		-- first caught monster, else the first of the current biome
		for s = 1, #Config.Biomes * Config.SpeciesPerBiome do
			if Kit.Caught(snap, s) then
				state.sel = s
				break
			end
		end
		state.sel = state.sel or Kit.SpeciesIndex(math.min(unlocked, nb), 1)
	end

	local fs = Kit.TextSize(content, 10, 11.6) -- cell text
	local fsBig = math.max(15, fs)

	------------------------------------------------------------------ layout
	-- narrow window (portrait phone): the detail column lies on its side under the list
	local below = cw < 660
	local side = if below then 168 else math.floor(math.clamp(cw * 0.215, 150, 190))
	local listW = if below then cw else cw - side - 10
	local listH = if below then ch - side - 10 else ch
	local bw = math.floor(math.max(100, fs * 7.4))
	local gap = 7
	local areaW = listW - 14 - 8 - bw - 9
	local cols, tile = 2, 0
	for _, n in ipairs({ per, math.ceil(per / 2), math.ceil(per / 4) }) do
		cols, tile = n, math.floor((areaW - gap * (n - 1)) / n)
		if tile >= fs * 5.36 + 3 then break end -- "Uncommon" fits on one line
	end
	local tileH = if cols == per then math.floor(tile * 1.2) else math.floor(math.clamp(tile * 0.78, 72, 96))
	local rows = math.ceil(per / cols)
	local barH = math.max(20, math.floor(fs * 1.5))
	local gridH = rows * (tileH + gap) - gap
	local rowH = gridH + 8 + barH
	local rowGap = 12

	------------------------------------------------------------------ detail: selected monster, reward, plate
	local right = New("Frame", { Name = "Right", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, -2),
		Size = if below then UDim2.new(1, 0, 0, side) else UDim2.new(0, side, 1, -4), ZIndex = Z, Parent = content })
	local opening = c.firstBuild == true
	local tiles: { [number]: any } = {}
	local zones: { [number]: any } = {}
	local shown: number? = nil

	local function renderRight(chosen: boolean?)
		for _, x in ipairs(right:GetChildren()) do x:Destroy() end
		local s = state.sel :: number
		local sp = Config.Species[s]
		local b = tonumber(sp and sp.biome) or math.ceil(s / per)
		local caught = Kit.Caught(snap, s)
		local r, rar, rc = rarityOf(s)
		local n, total = biomeCount(snap, b)
		local done = total > 0 and n >= total
		local rw = if below then math.floor((cw - 10) * 0.45) else side
		local rh = if below then side else ch - 4
		local plateH = 50

		-- selected monster
		local cardH = if below then rh else math.floor((rh - plateH - 20) * 0.6)
		local card = Gloss.Card({ Parent = right, Name = "Selected", Size = UDim2.fromOffset(rw, cardH), ZIndex = Z })
		local textH = fsBig * 1.3 + 30
		local th = math.floor(math.min(rw - 20, cardH - textH - 18))
		local p = Gloss.CellPalette(rc, if caught then "caught" else "missing")
		local box = Gloss.Tile({ Parent = card.Holder, Name = "Picture", Size = UDim2.fromOffset(rw - 20, th), Position = UDim2.new(0.5, 0, 0, 9), AnchorPoint = Vector2.new(0.5, 0),
			Color = p, Radius = 16, ZIndex = Z + 1 })
		Kit.Rays(box.Holder, Z + 1, 7, 0.84)
		if sp then
			Thumbs.Make({ Parent = box.Holder, s = s, m = 1, silhouette = if caught then nil else p.ink, spin = caught, Now = true, Size = UDim2.fromOffset(th, th),
				Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = Z + 3 })
		else
			Theme.Text({ Text = "?", Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.5, 0.48), AnchorPoint = Vector2.new(0.5, 0.5),
				Max = 90, Stroke = 4, StrokeColor = p.ink, ZIndex = Z + 3, Parent = box.Holder })
		end
		Theme.Text({ Name = "MonsterName", Text = if caught and sp then tostring(sp.name) else "???", Size = UDim2.new(1, -14, 0, fsBig * 1.3), Position = UDim2.new(0.5, 0, 0, th + 12),
			AnchorPoint = Vector2.new(0.5, 0), Max = fsBig * 1.25, Stroke = 2.5, ZIndex = Z + 2, Parent = card.Holder })
		local pill = Gloss.Pill({ Parent = card.Holder, Name = "Rarity", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(math.min(rw - 24, fs * 7.6), 24),
			Text = tostring(rar.name or "?"), Max = math.max(15, fs), Color = rc, ZIndex = Z + 2 })
		if rar.rainbow or rar.color2 then Kit.RarityLabel(pill.Label, r) end

		if chosen then Theme.Enter(box.Holder, { from = 0.8, feel = "bouncy" }) end

		-- zone reward
		local rewX = if below then rw + 10 else 0
		local rewW = if below then cw - rw - 10 else rw
		local rewH = if below then rh - plateH - 12 else rh - cardH - plateH - 20
		local hue = if done then "green" else "purple"
		local ink = Gloss.Ink(hue)
		local rew = Gloss.Card({ Parent = right, Name = "Reward", Size = UDim2.fromOffset(rewW, rewH), Position = UDim2.fromOffset(rewX, if below then 0 else cardH + 10),
			Fill = hue, Color = hue, ZIndex = Z })
		-- three lines, the picture gets what is left
		local line = math.max(16, fs * 1.25)
		Theme.Text({ Text = zoneName(b), Size = UDim2.new(1, -12, 0, line), Position = UDim2.new(0.5, 0, 0, 7), AnchorPoint = Vector2.new(0.5, 0), Max = math.max(15, fs),
			Stroke = 2, StrokeColor = ink, ZIndex = Z + 2, Parent = rew.Holder })
		local art = rewH - line * 3.5 - 18
		if art >= 26 then
			Widgets.Icon("money", rew.Holder, UDim2.fromOffset(art * 1.12, art), UDim2.new(0.5, 0, 0, 9 + line), Vector2.new(0.5, 0), Z + 2)
		end
		Theme.Text({ Name = "Bonus", Text = Kit.IndexBonusText(b), Size = UDim2.new(1, -12, 0, line * 1.4), Position = UDim2.new(0.5, 0, 1, -(line + 6)), AnchorPoint = Vector2.new(0.5, 1),
			Max = 22, Stroke = 2.5, StrokeColor = if done then ink else Gloss.Ink("green"), Color = if done then Theme.GoldText else Color3.fromHex("a8ff5e"), ZIndex = Z + 3, Parent = rew.Holder })
		Theme.Text({ Name = "Found", Text = if done then "All " .. total .. " found!" else (total - n) .. " more to find", Size = UDim2.new(1, -12, 0, line), Position = UDim2.new(0.5, 0, 1, -7),
			AnchorPoint = Vector2.new(0.5, 1), Max = math.max(13, fs), Stroke = 2, StrokeColor = ink, ZIndex = Z + 2, Parent = rew.Holder })

		-- plate: sunken while locked, a green bubble when the reward runs
		local plate = { Parent = right, Name = "Claim", Size = UDim2.fromOffset(rewW, plateH - 4), Position = UDim2.new(0, rewX, 1, -4), AnchorPoint = Vector2.new(0, 1), ZIndex = Z + 1 } :: any
		if done then
			plate.Color, plate.Text, plate.Max = "buy", "CLAIMED", 26
			plate.OnClick = function() api.Toast("Reward active: " .. Kit.IndexBonusText(b), Theme.OkGreen) end
			local cb = Gloss.BubbleButton(plate)
			Gloss.Touch(cb.Btn, nil, plateH - 4)
			if shown ~= b then
				Theme.Bounce(cb.Holder, 1.08)
				cb:Sweep()
			end
		else
			plate.Radius = 16
			local well = Gloss.Well(plate)
			Widgets.Icon("lock", well.Holder, UDim2.fromOffset(28, 26), UDim2.new(0.5, -50, 0.5, 0), Vector2.new(0.5, 0.5), Z + 2)
			Theme.Text({ Name = "Label", Text = "LOCKED", Size = UDim2.fromOffset(92, 30), Position = UDim2.new(0.5, 16, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5), Max = 22, Stroke = 2.5,
				ZIndex = Z + 2, Parent = well.Holder })
			local hit = New("TextButton", { Name = "Btn", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 4, Parent = well.Holder })
			Gloss.Touch(hit, nil, plateH - 4)
			hit.Activated:Connect(function()
				Theme.Sound("err")
				api.Toast("Find every monster in " .. zoneName(b) .. " to unlock!", Theme.FailRed)
			end)
		end
		shown = b
		-- highlight selection
		for si, t in pairs(tiles) do
			if (t.Selected == true) ~= (si == s) then t:SetSelected(si == s) end
		end
		for bi, z in pairs(zones) do
			if (z.Selected == true) ~= (bi == b) then z:SetSelected(bi == b) end
		end
	end

	------------------------------------------------------------------ one zone
	local function buildZone(b: number, row: Frame)
		local open = unlocked >= b
		local n, total = biomeCount(snap, b)
		local zc = zoneColor(b)
		local zp = if open then Gloss.Palette(zc) else Gloss.CellPalette(zc, "missing")
		local zt = Gloss.Tile({ Parent = row, Name = "Zone", Size = UDim2.fromOffset(bw, rowH), H = rowH, Color = zp, Radius = 18, ZIndex = Z })
		zones[b] = zt
		-- two monsters of this zone stand in front of it: caught ones in colour, else their shapes
		local pick = {}
		for slot = per, 1, -1 do
			local s = Kit.SpeciesIndex(b, slot)
			if #pick < 2 and Kit.Caught(snap, s) then table.insert(pick, { s, true }) end
		end
		for _, slot in ipairs({ 2, 6 }) do
			if #pick < 2 then table.insert(pick, { Kit.SpeciesIndex(b, slot), false }) end
		end
		local lines = if Theme.TextWidth(zoneName(b), fs) > bw - 10 then 2 else 1
		local nameH = math.max(13, fs) * 1.2 * lines + 2
		local free = rowH - nameH - 34 -- between the name and the percentage
		local tall = free > bw -- a tall tile stacks them, a square one puts them side by side
		local d = if tall then math.min(bw * 0.96, free * 0.62) else math.min(bw * 0.72, free + 14)
		for i, q in ipairs(pick) do
			Thumbs.Make({ Parent = zt.Holder, s = q[1], m = 1, silhouette = if q[2] then nil else zp.ink, Size = UDim2.fromOffset(d, d),
				Position = UDim2.new(if i == 1 then 0.65 else 0.35, 0, 0, nameH + 6 + free / 2 + (if i == 1 then -1 else 1) * (if tall then free * 0.22 else 4)), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = Z + (if i == 1 then 1 else 2) })
		end
		Theme.Text({ Name = "ZoneName", Text = zoneName(b), Size = UDim2.new(1, -8, 0, nameH), Position = UDim2.new(0.5, 0, 0, 7), AnchorPoint = Vector2.new(0.5, 0), Max = math.max(13, fs), Stroke = 2,
			StrokeColor = zp.ink, ZIndex = Z + 4, Parent = zt.Holder })
		if open then
			Gloss.Pill({ Parent = zt.Holder, Name = "Percent", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -9), Size = UDim2.fromOffset(math.max(50, fs * 4), math.max(20, fs * 1.5)), Max = math.max(13, fs),
				Text = (if total > 0 then math.floor(n / total * 100 + 0.5) else 0) .. "%", Color = zc, ZIndex = Z + 4 })
		else
			Widgets.Icon("lock", zt.Holder, UDim2.fromOffset(32, 30), UDim2.new(0.5, 0, 1, -8), Vector2.new(0.5, 1), Z + 4)
		end

		for slot = 1, per do
			local s = Kit.SpeciesIndex(b, slot)
			local sp = Config.Species[s]
			local r, rar, rc = rarityOf(s)
			local caught = sp ~= nil and Kit.Caught(snap, s)
			local cp = Gloss.CellPalette(rc, if caught then "caught" elseif open then "missing" else "locked")
			local t = Gloss.Tile({ Parent = row, Name = "Tile", Button = true, Color = cp, Size = UDim2.fromOffset(tile, tileH), Radius = math.floor(math.min(tile, tileH) * 0.18), ZIndex = Z,
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(bw + 9 + ((slot - 1) % cols) * (tile + gap) + tile / 2, ((slot - 1) // cols) * (tileH + gap) + tileH / 2) })
			Theme.Press(t.Btn, t.Holder, 1.07, 0.9)
			tiles[s] = t
			if state.sel == s then t:SetSelected(true) end
			local text = if caught then tostring(sp.name) else tostring(rar.name or "")
			local two = caught and string.find(text, " ") ~= nil and Theme.TextWidth(text, fs) > tile - 4
			local lh = fs * (if two then 2.35 else 1.25)
			if sp then
				local e = math.min(tile, tileH - lh * 0.55) * 1.02
				Thumbs.Make({ Parent = t.Holder, s = s, m = 1, silhouette = if caught then nil else cp.ink, Size = UDim2.fromOffset(e, e),
					Position = UDim2.new(0.5, 0, 0, (tileH - lh * 0.75) / 2), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = Z + 1 })
			end
			local l = Theme.Text({ Text = text, Size = UDim2.new(1, -2, 0, lh), Position = UDim2.new(0.5, 0, 1, -4), AnchorPoint = Vector2.new(0.5, 1), Max = fs, Stroke = 1.8, StrokeColor = cp.ink,
				ZIndex = Z + 2, Parent = t.Holder })
			if caught and (rar.rainbow or rar.color2) then Kit.RarityLabel(l, r) end
			t.Btn.Activated:Connect(function()
				if state.sel ~= s then
					state.sel = s
					Theme.Sound("tab")
					renderRight(true)
				end
			end)
		end
		-- completion bar in the zone's colour (gold when complete = reward earned)
		local bar = Gloss.Bar({ Parent = row, Position = UDim2.fromOffset(bw + 9, rowH - barH), Size = UDim2.fromOffset(cols * (tile + gap) - gap, barH), ZIndex = Z,
			Value = if total > 0 then n / total else 0, Text = n .. "/" .. total, Max = math.max(14, fs), Color = if total > 0 and n >= total then "gold" else zc })
		if opening then bar:FillUp(0.16) end
		local selB = math.ceil((state.sel :: number) / per)
		if selB == b then zt:SetSelected(true) end
	end

	------------------------------------------------------------------ v23: the 18 weekly bosses (first row)
	local bossCols = if cols == per then 9 else 6
	local bossTile = math.floor((areaW - gap * (bossCols - 1)) / bossCols)
	local bossRows = math.ceil(nb / bossCols)
	local bossGrid = bossRows * (bossTile + gap) - gap
	local bossH = bossGrid + 8 + barH
	local function buildBosses(row: Frame)
		local won = if type(snap.trophies) == "table" then snap.trophies else {}
		local n = Config.TrophyCount(won)
		local this = Config.BossOfWeek(Config.BossWeek(Kit.Now()))
		local zt = Gloss.Tile({ Parent = row, Name = "Bosses", Size = UDim2.fromOffset(bw, bossH), H = bossH, Color = Gloss.Palette("red"), Radius = 18, ZIndex = Z })
		local ink = Gloss.Ink("red")
		local lh = math.max(15, fs) * 2.5
		Theme.Text({ Text = "Weekly Bosses", Size = UDim2.new(1, -8, 0, lh), Position = UDim2.new(0.5, 0, 0, 7), AnchorPoint = Vector2.new(0.5, 0), Max = math.max(16, fs * 1.1), Stroke = 2.2,
			StrokeColor = ink, ZIndex = Z + 4, Parent = zt.Holder }).TextWrapped = true
		local d = math.min(bw * 0.95, bossH - lh - 34)
		Thumbs.Make({ Parent = zt.Holder, s = Config.BossSpecies(this), m = 1, Size = UDim2.fromOffset(d, d), Position = UDim2.new(0.5, 0, 0, lh + 6 + d / 2), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = Z + 1 })
		Gloss.Pill({ Parent = zt.Holder, Name = "Bonus", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -9), Size = UDim2.fromOffset(bw - 14, math.max(22, fs * 1.6)), Max = math.max(13, fs),
			Text = "+" .. math.floor(n * Config.Boss.trophy * 100 + 0.5) .. "% cash", Color = "green", ZIndex = Z + 4 })
		for b = 1, nb do
			local has = won[b] == true
			local cp = if b == this and not has then Gloss.CellPalette(C.Rarity.Legendary or Color3.fromRGB(255, 194, 26), "missing") else Gloss.CellPalette(zoneColor(b), if has then "caught" else "missing")
			local t = Gloss.Tile({ Parent = row, Name = "Boss" .. b, Color = cp, Size = UDim2.fromOffset(bossTile, bossTile), Radius = math.floor(bossTile * 0.2), ZIndex = Z,
				Position = UDim2.fromOffset(bw + 9 + ((b - 1) % bossCols) * (bossTile + gap), ((b - 1) // bossCols) * (bossTile + gap)) })
			Thumbs.Make({ Parent = t.Holder, s = Config.BossSpecies(b), m = 1, silhouette = if has then nil else cp.ink, Size = UDim2.fromOffset(bossTile, bossTile),
				Position = UDim2.fromScale(0.5, 0.47), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = Z + 1 })
			if b == this then
				Gloss.Pill({ Parent = t.Holder, Name = "Now", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.fromOffset(bossTile - 4, math.max(17, fs * 1.35)), Max = math.max(12, fs),
					Text = if has then "DONE" else "NOW", Color = if has then "green" else "red", ZIndex = Z + 4 })
			end
		end
		local bar = Gloss.Bar({ Parent = row, Position = UDim2.fromOffset(bw + 9, bossH - barH), Size = UDim2.fromOffset(bossCols * (bossTile + gap) - gap, barH), ZIndex = Z,
			Value = n / nb, Text = n .. "/" .. nb .. " trophies", Max = math.max(14, fs), Color = "gold" })
		if opening then bar:FillUp(0.12) end
	end

	local scroll = Kit.Scroll(content, UDim2.new(), UDim2.fromOffset(listW, listH), Z, rowGap)
	local list = Kit.LazyList(scroll, listH, rowGap)
	list:Add(bossH, buildBosses, "Bosses")
	for b = 1, nb do
		list:Add(rowH, function(row) buildZone(b, row) end, "Biome" .. b)
	end

	local totalCaught, total = 0, 0
	for b = 1, nb do
		local n, t = biomeCount(snap, b)
		totalCaught += n
		total += t
	end
	headerTotal(c, totalCaught, total)

	-- keep the scroll position across rebuilds; first open scrolls to the selected zone
	local start = if c.firstBuild or state.scrollY == nil then (if (state.sel :: number) <= per then 0 else list:Y(math.ceil((state.sel :: number) / per) + 1)) else state.scrollY :: number
	list:Start(start)
	opening = false -- (rows that scroll in later are full at once)
	renderRight()
	list:Hold(start)
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		state.scrollY = scroll.CanvasPosition.Y / list:Ratio()
	end)
	return nil
end

return M
