-- Snipe for Monsters :: "Index" panel (SFA "Animal Index"): per-biome rows (biome card + animal tiles + n/8 pill),
-- right column with the selected animal card + biome reward card + LOCKED/CLAIMED, footer "Unlocked: x/144".
local Theme = require(script.Parent:WaitForChild("Theme"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))

local Config = Kit.Config
local New = Theme.New
local hex = Kit.Hex

local M = {}
local Z = 4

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

local function biomeColor(b: number): Color3
	local bi = Config.Biomes[b]
	local ok, c = pcall(function()
		return Color3.fromHex(bi.ground)
	end)
	return if ok and typeof(c) == "Color3" then c else hex("5ec43c")
end

function M.IndexSig(snap: any, _c: any): string
	local parts = { tostring(Kit.Unlocked(snap)) }
	for s = 1, #Config.Species do
		table.insert(parts, if Kit.Caught(snap, s) then "1" else "0")
	end
	return table.concat(parts, "")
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
		for s = 1, #Config.Species do
			if Kit.Caught(snap, s) then
				state.sel = s
				break
			end
		end
		state.sel = state.sel or Kit.SpeciesIndex(math.min(unlocked, nb), 1)
	end

	local footerH = 40
	local rw = math.floor(math.clamp(cw * 0.24, 130, 180))
	local lw = cw - rw - 10

	------------------------------------------------------------------ right column
	local right = New("Frame", { Name = "Right", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, rw, 1, -(footerH + 8)), ZIndex = Z, Parent = content })
	local rightH = ch - footerH - 8
	local tiles: { [number]: any } = {}
	local cards: { [number]: any } = {}

	local function renderRight()
		for _, x in ipairs(right:GetChildren()) do x:Destroy() end
		local s = state.sel :: number
		local sp = Config.Species[s]
		local b = tonumber(sp and sp.biome) or math.ceil(s / per)
		local caught = Kit.Caught(snap, s)
		local r = tonumber(sp and sp.rarity) or 1
		local cardH = math.floor(rightH * 0.5)
		local selCard = Kit.Card(right, UDim2.new(1, 0, 0, cardH), nil, Z, { Top = hex("4a4f5c"), Bottom = hex("2c2f37") })
		local th = math.min(rw - 16, cardH - 52)
		local selTop, selBot = hex("8fd8ff"), hex("3a8fd6")
		if caught then selTop, selBot = Theme.CardTint(Kit.RarityColor(r), 0.55) end
		local thumbBox = Kit.Box(selCard, UDim2.fromOffset(th, th), UDim2.new(0.5, 0, 0, 8), Z + 1, { Anchor = Vector2.new(0.5, 0), Radius = 10,
			Stroke = 2.5, Top = selTop, Bottom = selBot })
		Kit.Rays(thumbBox, Z + 1, 8, 0.8)
		Theme.Gloss(thumbBox, Z + 1, UDim.new(0, 10), 0.4, 0.6)
		if sp and (caught or unlocked >= b) then
			Thumbs.Make({ Parent = thumbBox, s = s, m = 1, silhouette = not caught, spin = caught, Size = UDim2.fromScale(1, 1), ZIndex = Z + 2 })
		else
			Theme.Text({ Text = "?", Size = UDim2.fromScale(0.6, 0.6), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
				Max = 48, Stroke = 3, ZIndex = Z + 2, Parent = thumbBox })
		end
		Theme.Text({ Text = if caught and sp then tostring(sp.name) else "???", Size = UDim2.new(1, -10, 0, 22), Position = UDim2.new(0.5, 0, 1, -42),
			AnchorPoint = Vector2.new(0.5, 0), Max = 20, Stroke = 2.5, ZIndex = Z + 2, Parent = selCard })
		local rl = Theme.Text({ Text = tostring(Kit.Rarity(r).name or "?"), Size = UDim2.new(1, -10, 0, 16), Position = UDim2.new(0.5, 0, 1, -20),
			AnchorPoint = Vector2.new(0.5, 0), Max = 15, Stroke = 2, ZIndex = Z + 2, Parent = selCard })
		Kit.RarityLabel(rl, r)

		-- reward card (sunburst grey) + LOCKED / CLAIMED
		local n, total = biomeCount(snap, b)
		local done = total > 0 and n >= total
		local rewH = rightH - cardH - 8 - 48
		local rew = Kit.Card(right, UDim2.new(1, 0, 0, rewH), UDim2.fromOffset(0, cardH + 8), Z, { Top = hex("5a5f6c"), Bottom = hex("33363f"),
			Rays = true, RayCount = 10, RayAlpha = 0.86 })
		Theme.Text({ Text = tostring(Config.Biomes[b] and Config.Biomes[b].name or "Biome") .. " Reward", Size = UDim2.new(1, -12, 0, 18),
			Position = UDim2.new(0.5, 0, 0.5, -16), AnchorPoint = Vector2.new(0.5, 1), Max = 15, Stroke = 2, ZIndex = Z + 2, Parent = rew })
		local hl = Kit.HList(rew, UDim2.new(0, 0, 0.5, -12), UDim2.new(1, 0, 0, 28), 4, Z + 2, "Center")
		local rt = Theme.Text({ Text = Kit.IndexBonusText(b), Size = UDim2.fromOffset(0, 26), Max = 22, Stroke = 2.5, Color = Theme.CashGreen,
			LayoutOrder = 1, ZIndex = Z + 2, Parent = hl })
		rt.TextScaled = false
		rt.TextSize = 20
		rt.AutomaticSize = Enum.AutomaticSize.X
		Widgets.Icon("coin", hl, UDim2.fromOffset(24, 22), nil, nil, Z + 2).LayoutOrder = 2
		Theme.Text({ Text = n .. "/" .. total .. " found", Size = UDim2.new(1, -12, 0, 16), Position = UDim2.new(0.5, 0, 0.5, 22),
			AnchorPoint = Vector2.new(0.5, 0), Max = 14, Stroke = 2, Color = Kit.Dark, ZIndex = Z + 2, Parent = rew })
		Kit.Button({ Parent = right, Name = "Claim", Color = if done then "buy" else "grey", Text = if done then "CLAIMED" else "LOCKED", Max = 24,
			Size = UDim2.new(1, -4, 0, 42), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Radius = 10, ZIndex = Z + 1,
			OnClick = function()
				if done then
					api.Toast("Reward active: " .. Kit.IndexBonusText(b), Theme.OkGreen)
				else
					Theme.Sound("err")
					api.Toast("Find every monster in " .. tostring(Config.Biomes[b] and Config.Biomes[b].name or "this biome") .. " to unlock!", Theme.FailRed)
				end
			end })
		-- highlight selection
		for si, t in pairs(tiles) do
			local st = t:FindFirstChildOfClass("UIStroke")
			if st then
				st.Color = if si == s then Color3.new(1, 1, 1) else Kit.Ink
				st.Thickness = if si == s then 3 else 2.5
			end
		end
		for bi, cd in pairs(cards) do
			local st = cd:FindFirstChildOfClass("UIStroke")
			if st then st.Color = if bi == b then Color3.new(1, 1, 1) else Kit.Ink end
		end
	end

	------------------------------------------------------------------ left: biome rows
	local scroll = Kit.Scroll(content, UDim2.new(), UDim2.new(0, lw, 1, -(footerH + 8)), Z, 8)
	local bw = 96
	local tile = 58
	local gap = 6
	local areaW = lw - 8 - 8 - 14 - bw - 10
	local cols = math.max(2, math.floor((areaW + gap) / (tile + gap)))
	if cols > per then cols = per end
	tile = math.min(70, math.floor((areaW - gap * (cols - 1)) / cols))
	local rows = math.ceil(per / cols)
	local tilesH = rows * (tile + gap) - gap
	local rowH = math.max(bw, tilesH + 6 + 20)

	for b = 1, nb do
		local biome = Config.Biomes[b]
		local open = unlocked >= b
		local n, total = biomeCount(snap, b)
		local row = New("Frame", { Name = "Biome" .. b, BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, rowH), LayoutOrder = b, ZIndex = Z, Parent = scroll })
		local bc = biomeColor(b)
		local card = Kit.Card(row, UDim2.fromOffset(bw, rowH), nil, Z, { Top = Theme.Lighter(bc, 0.2), Bottom = Theme.Darker(bc, 0.6), Rays = true, RayAlpha = 0.88 })
		cards[b] = card
		Theme.Text({ Text = tostring(biome.name or ("Biome " .. b)), Size = UDim2.new(1, -8, 0, 36), Position = UDim2.new(0.5, 0, 0, 6),
			AnchorPoint = Vector2.new(0.5, 0), Max = 16, Stroke = 2.5, ZIndex = Z + 3, Parent = card })
		if not open then
			Widgets.Icon("lock", card, UDim2.fromOffset(30, 28), UDim2.fromScale(0.5, 0.55), Vector2.new(0.5, 0.5), Z + 3)
		end
		local pct = if total > 0 then math.floor(n / total * 100 + 0.5) else 0
		Theme.Text({ Text = "(" .. pct .. "%)", Size = UDim2.new(1, -8, 0, 18), Position = UDim2.new(0.5, 0, 1, -6), AnchorPoint = Vector2.new(0.5, 1),
			Max = 16, Stroke = 2, ZIndex = Z + 3, Parent = card })

		local grid = New("Frame", { Name = "Tiles", BackgroundTransparency = 1, Position = UDim2.fromOffset(bw + 10, 0), Size = UDim2.fromOffset(cols * (tile + gap) - gap, tilesH),
			ZIndex = Z, Parent = row })
		New("UIGridLayout", { CellSize = UDim2.fromOffset(tile, tile), CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
		for slot = 1, per do
			local s = Kit.SpeciesIndex(b, slot)
			local sp = Config.Species[s]
			local r = tonumber(sp and sp.rarity) or 1
			local caught = sp ~= nil and Kit.Caught(snap, s)
			local rc = Kit.RarityColor(r)
			if r == 7 then rc = hex("3a3a44") end
			local t = New("TextButton", { Name = "Tile", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
				LayoutOrder = slot, ZIndex = Z + 1, Parent = grid })
			Theme.Corner(t, 8)
			Theme.Stroke(t, 2.5, Kit.Ink, true)
			-- v13: caught = toned-down rarity tint (the colour is earned), open-but-missing = calm slate with a silhouette,
			-- locked = dark. The selected tile gets a white rim (renderRight).
			if caught then
				local tt, tb = Theme.CardTint(rc, 0.55)
				Theme.Gradient(t, tt, tb, 90)
				Theme.Gloss(t, Z + 1, UDim.new(0, 8), 0.42, 0.62)
			elseif open then
				Theme.Gradient(t, hex("55607e"), hex("2f3550"), 90)
			else
				Theme.Gradient(t, hex("2e3244"), hex("1c1f2c"), 90)
			end
			tiles[s] = t
			if sp and (caught or open) then
				Thumbs.Make({ Parent = t, s = s, m = 1, silhouette = not caught, Size = UDim2.fromScale(0.86, 0.86), Position = UDim2.fromScale(0.5, 0.54),
					AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = Z + 2 })
			end
			Theme.Text({ Text = if caught then tostring(sp.name) else "???", Size = UDim2.new(1, -4, 0, 12), Position = UDim2.new(0.5, 0, 0, 2),
				AnchorPoint = Vector2.new(0.5, 0), Max = 11, Stroke = 1.5, ZIndex = Z + 3, Parent = t })
			local rl = Theme.Text({ Text = tostring(Kit.Rarity(r).name or ""), Size = UDim2.new(1, -4, 0, 11), Position = UDim2.new(0.5, 0, 1, -2),
				AnchorPoint = Vector2.new(0.5, 1), Max = 10, Stroke = 1.5, ZIndex = Z + 3, Parent = t })
			local rdef = Kit.Rarity(r)
			if caught and (rdef.rainbow or rdef.color2) then Kit.RarityLabel(rl, r) else rl.TextColor3 = if caught then Color3.new(1, 1, 1) else hex("c9d2ea") end
			t.Activated:Connect(function()
				if state.sel ~= s then
					state.sel = s
					Theme.Sound("tab")
					renderRight()
				end
			end)
		end
		-- v13: per-biome completion bar (gold when complete = reward earned)
		local bar, fill = Kit.Bar(row, UDim2.new(0, bw + 10, 1, -20), UDim2.new(1, -(bw + 10), 0, 20), if total > 0 then n / total else 0,
			n .. "/" .. total, if total > 0 and n >= total then "gold" else "slate", Z)
		local _ = bar
		local _f = fill
	end

	renderRight()

	------------------------------------------------------------------ footer
	local totalCaught, total = 0, 0
	for b = 1, nb do
		local n, t = biomeCount(snap, b)
		totalCaught += n
		total += t
	end
	local foot = New("Frame", { Name = "Footer", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, footerH), ZIndex = Z, Parent = content })
	Kit.Bar(foot, UDim2.new(0, 22, 0.5, -14), UDim2.new(1, -24, 0, 28), if total > 0 then totalCaught / total else 0,
		"Unlocked: " .. totalCaught .. "/" .. total, "green", Z)
	Widgets.Icon("bookblue", foot, UDim2.fromOffset(42, 40), UDim2.new(0, 0, 0.5, 0), Vector2.new(0, 0.5), Z + 4)

	-- keep scroll position across rebuilds; first open scrolls to the selected biome
	local sel = state.sel :: number
	local selB = math.ceil(sel / per)
	local wantY = if c.firstBuild or state.scrollY == nil then math.max(0, (selB - 1) * (rowH + 8)) else state.scrollY
	task.defer(function()
		task.wait()
		if scroll.Parent then scroll.CanvasPosition = Vector2.new(0, wantY :: number) end
	end)
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		state.scrollY = scroll.CanvasPosition.Y
	end)
	return nil
end

return M
