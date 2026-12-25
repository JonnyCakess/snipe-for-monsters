-- Snipe for Monsters :: v26 MINI GAMES on the training screen: a GAMES button, a chooser and four small games in a window
-- on the left. It is NOT a panel: the dummy keeps being shot while it is open. Rules and prizes: Config.Mini, MiniService.
--   whack  tap the monsters, not the bombs        run    your best monster jumps over spikes (tap / Space)
--   memory find the pairs                         catch  move the basket (finger, mouse, A/D), bombs cost eggs
-- A game = Games[id](g) -> step(dt, t). g: field, w, h, rng, snap, add(n, x, y), over(). Only one RenderStepped, only while playing.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Store = require(script.Parent.Parent:WaitForChild("Store"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local Kit = require(script.Parent:WaitForChild("PanelKit"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))
local Thumbs = require(script.Parent:WaitForChild("Thumbs"))
local Art = require(script.Parent:WaitForChild("ShopArt"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local MiniGames = {}
local New = Theme.New
local MID = Vector2.new(0.5, 0.5)
local ROUND = UDim.new(0.5, 0)
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(24, 18, 66)
local Z = 12

local ctx: any = nil
local hudFrame: any = nil
local button: any = nil
local onOpen: any = nil
local mode = "base"
local allowed = false
local quiet = false -- a catch cinematic runs
local geo = { x = 14, y = 70, w = 400, h = 430 }
local win: any = nil      -- the open window
local run: any = nil      -- the running game
local conn: any = nil
local token = 0           -- grows whenever the window content changes: late callbacks of an old game do nothing

local function off(x: number, y: number): UDim2 return UDim2.fromOffset(x, y) end

local function box(parent: Instance, x: number, y: number, w: number, h: number, c: Color3, r: any?, z: number?): Frame
	local f = New("Frame", { BackgroundColor3 = c, BorderSizePixel = 0, Position = off(x, y), Size = off(w, h), ZIndex = z or Z, Parent = parent })
	if r then Theme.Corner(f, r) end
	return f
end

local function shade(o: Instance, a: Color3, b: Color3)
	New("UIGradient", { Rotation = 90, Color = ColorSequence.new(a, b), Parent = o })
end

-- distinct monsters out of the zones the player has opened
local function species(n: number, rng: Random): { number }
	local snap = Store.Get()
	local top = math.clamp(tonumber(snap and snap.unlocked) or 1, 1, #Config.Biomes) * Config.SpeciesPerBiome
	local list = {}
	for s = math.max(1, top - 23), top do table.insert(list, s) end
	for i = #list, 2, -1 do
		local j = rng:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
	local out = {}
	for i = 1, n do out[i] = list[(i - 1) % #list + 1] end
	return out
end

local function bestPet(): (number, number)
	local snap: any = Store.Get()
	local s, m, top = 1, 1, -1
	if snap then
		for _, list in ipairs({ snap.pen, snap.bag }) do
			if type(list) == "table" then
				for _, p in pairs(list) do
					if type(p) == "table" and Config.Species[p.s] then
						local ok, v = pcall(Config.PetIncome, p)
						if ok and v > top then s, m, top = p.s, p.m or 1, v end
					end
				end
			end
		end
	end
	return s, m
end

local function bomb(parent: Instance, size: number, z: number): Frame
	local a = New("Frame", { Name = "Bomb", BackgroundTransparency = 1, Size = off(size, size), AnchorPoint = MID, ZIndex = z, Parent = parent })
	local fuse = box(a, size * 0.62, size * 0.02, size * 0.1, size * 0.26, Color3.fromRGB(190, 140, 70), ROUND, z)
	fuse.Rotation = 28
	local spark = box(a, size * 0.68, -size * 0.06, size * 0.2, size * 0.2, Color3.fromRGB(255, 190, 40), ROUND, z + 3)
	Theme.Stroke(spark, 2, Color3.fromRGB(200, 60, 20), true)
	local b = box(a, size * 0.1, size * 0.18, size * 0.8, size * 0.8, Color3.fromRGB(52, 46, 70), ROUND, z + 1)
	Theme.Stroke(b, 3, INK, true)
	box(b, size * 0.13, size * 0.1, size * 0.22, size * 0.13, WHITE, ROUND, z + 2).BackgroundTransparency = 0.25
	for _, x in ipairs({ 0.22, 0.46 }) do box(b, size * x, size * 0.36, size * 0.12, size * 0.14, Color3.fromRGB(255, 70, 60), ROUND, z + 2) end
	return a
end

----------------------------------------------------------------------------
-- scenery: the studded look of the game world drawn flat (sky, sun, clouds, block trees, grass steps with studs)
----------------------------------------------------------------------------
local rgb = Color3.fromRGB
local GRASS, GRASS_HI, GRASS_LO = rgb(92, 206, 74), rgb(150, 238, 112), rgb(52, 150, 56)
local DIRT, DIRT_HI, DIRT_LO = rgb(140, 90, 52), rgb(176, 118, 70), rgb(92, 56, 34)

local function glow(parent: Instance, x: number, y: number, d: number, c: Color3, z: number)
	for i = 3, 1, -1 do
		local k = d * (1 + i * 0.42)
		box(parent, x - k / 2, y - k / 2, k, k, c, ROUND, z).BackgroundTransparency = 0.72 + i * 0.06
	end
	local core = box(parent, x - d / 2, y - d / 2, d, d, WHITE, ROUND, z + 1)
	shade(core, c:Lerp(WHITE, 0.75), c)
	return core
end

local function cloud(parent: Instance, x: number, y: number, w: number, z: number, tint: Color3?): Frame
	local a = New("Frame", { Name = "Cloud", BackgroundTransparency = 1, Position = off(x, y), Size = off(w, w * 0.5), ZIndex = z, Parent = parent })
	local c = tint or WHITE
	for _, q in ipairs({ { 0, 0.46, 0.46, 0.5 }, { 0.2, 0.08, 0.42, 0.84 }, { 0.44, 0.22, 0.38, 0.72 }, { 0.62, 0.48, 0.38, 0.48 }, { 0.12, 0.62, 0.76, 0.34 } }) do
		local f = box(a, w * q[1], w * 0.5 * q[2], w * q[3], w * 0.5 * q[4], WHITE, ROUND, z)
		shade(f, c, c:Lerp(rgb(150, 190, 236), 0.35))
	end
	return a
end

-- block tree like the ones beside the lane
local function tree(parent: Instance, x: number, base: number, h: number, z: number, c: Color3): Frame
	local w = h * 0.62
	local a = New("Frame", { Name = "Tree", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = off(x, base), Size = off(w, h), ZIndex = z, Parent = parent })
	shade(box(a, w * 0.4, h * 0.7, w * 0.2, h * 0.32, WHITE, 2, z), DIRT_HI, DIRT_LO)
	for i, q in ipairs({ { 0, 0.44, 1, 0.34 }, { 0.12, 0.2, 0.76, 0.32 }, { 0.26, 0, 0.48, 0.28 } }) do
		local f = box(a, w * q[1], h * q[2], w * q[3], h * q[4], WHITE, 4, z + i)
		shade(f, c:Lerp(WHITE, 0.22), c:Lerp(Color3.new(0, 0, 0), 0.22))
		box(f, 3, 2, w * q[3] - 6, 3, WHITE, ROUND, z + i).BackgroundTransparency = 0.6
	end
	return a
end

-- a step of studded grass over dirt: x, top y, width, height. Returns the frame
local function step_(parent: Instance, x: number, y: number, w: number, h: number, z: number, stud: number?): Frame
	local d = stud or 26
	for i = 0, math.ceil(w / d) - 1 do
		local f = box(parent, x + i * d + d * 0.2, y - 5, d * 0.6, 9, WHITE, 3, z)
		shade(f, GRASS_HI, GRASS)
	end
	local dirt = box(parent, x, y, w, h, WHITE, nil, z + 1)
	shade(dirt, DIRT, DIRT_LO)
	for i = 0, math.ceil(w / d) - 1 do
		box(dirt, i * d + (i % 2) * 7 + 4, 22 + (i % 3) * 8, d * 0.42, 6, if i % 2 == 0 then DIRT_HI else DIRT_LO, 2, z + 2).BackgroundTransparency = 0.35
	end
	local top = box(parent, x, y, w, math.min(15, h), WHITE, nil, z + 3)
	shade(top, GRASS_HI, GRASS)
	box(parent, x, y + math.min(15, h), w, 4, GRASS_LO, nil, z + 3)
	return dirt
end

local function flower(parent: Instance, x: number, y: number, c: Color3, z: number)
	box(parent, x - 1.5, y, 3, 11, GRASS_LO, nil, z)
	for _, q in ipairs({ { -5, -3 }, { 1, -3 }, { -5, 3 }, { 1, 3 } }) do box(parent, x + q[1] - 1, y + q[2] - 3, 6, 6, c, ROUND, z + 1) end
	box(parent, x - 2.5, y - 2.5, 5, 5, rgb(255, 222, 80), ROUND, z + 2)
end

-- pieces that fly from a point: g.burst(x, y, colours, n)
local function sparks(field: Instance): (any, any)
	local live, idle = {}, {}
	local function burst(x: number, y: number, cols: { Color3 }, n: number, up: number?)
		if Gloss.Tier() == "OFF" then return end
		for _ = 1, if Gloss.Tier() == "LITE" then math.ceil(n / 2) else n do
			if #live >= 60 then return end
			local o = table.remove(idle) or { f = box(field, 0, 0, 8, 8, WHITE, 2, Z + 12) }
			local a, v = math.random() * math.pi * 2, 60 + math.random() * 170
			o.x, o.y, o.vx, o.vy, o.t, o.s, o.r = x, y, math.cos(a) * v, math.sin(a) * v - (up or 90), 0, 5 + math.random() * 7, math.random() * 500 - 250
			o.f.AnchorPoint = MID
			o.f.BackgroundColor3 = cols[math.random(#cols)]
			o.f.Visible = true
			table.insert(live, o)
		end
	end
	local function move(dt: number)
		for i = #live, 1, -1 do
			local o = live[i]
			o.t += dt
			if o.t > 0.75 then
				o.f.Visible = false
				table.insert(idle, table.remove(live, i))
			else
				o.vy += 620 * dt
				o.x += o.vx * dt
				o.y += o.vy * dt
				o.f.Position = off(o.x, o.y)
				o.f.Rotation = o.r * o.t
				local k = math.max(1, o.s * (1 - (o.t / 0.75) ^ 2))
				o.f.Size = off(k, k)
			end
		end
	end
	return burst, move
end
local STARS = { rgb(255, 226, 84), rgb(255, 168, 40), WHITE }
local BOOM = { rgb(255, 120, 50), rgb(80, 70, 96), rgb(255, 214, 90), rgb(214, 50, 50) }
local PARTY = { rgb(255, 86, 104), rgb(255, 214, 70), rgb(92, 220, 110), rgb(86, 180, 255), rgb(206, 110, 255) }

local function mallet(parent: Instance, k: number, z: number): Frame
	local a = New("Frame", { Name = "Mallet", BackgroundTransparency = 1, Size = off(k, k), AnchorPoint = Vector2.new(0.9, 0.9), Visible = false, ZIndex = z, Parent = parent })
	local stick = box(a, k * 0.44, k * 0.34, k * 0.13, k * 0.66, rgb(240, 186, 110), 5, z)
	Theme.Stroke(stick, 3, rgb(84, 42, 18), true)
	local head = box(a, k * 0.1, k * 0.04, k * 0.8, k * 0.4, WHITE, 9, z + 1)
	shade(head, rgb(255, 118, 118), rgb(206, 30, 56))
	Theme.Stroke(head, 3, rgb(88, 8, 28), true)
	box(head, k * 0.07, k * 0.05, k * 0.66, k * 0.08, WHITE, ROUND, z + 2).BackgroundTransparency = 0.45
	for _, x in ipairs({ 0, 0.67 }) do box(head, k * x, 0, k * 0.13, k * 0.4, rgb(255, 214, 84), 6, z + 2) end
	return a
end

----------------------------------------------------------------------------
-- the games
----------------------------------------------------------------------------
local Games: { [string]: any } = {}

function Games.whack(g: any)
	local cw, ch = g.w / 3, g.h / 3
	local size = math.min(cw * 0.9, ch * 0.94)
	shade(g.field, rgb(70, 170, 255), rgb(206, 242, 255))
	glow(g.field, g.w - 40, 34, 34, rgb(255, 222, 92), Z + 1)
	cloud(g.field, 12, 12, 84, Z + 1)
	cloud(g.field, g.w * 0.45, 30, 60, Z + 1)
	for i, q in ipairs({ { 0.05, 58 }, { 0.17, 76 }, { 0.36, 54 }, { 0.62, 70 }, { 0.78, 56 }, { 0.95, 78 } }) do tree(g.field, g.w * q[1], ch - 26, q[2], Z + 1, if i % 2 == 0 then rgb(40, 150, 84) else rgb(86, 186, 74)) end
	for i = 0, 2 do -- three studded grass steps; the ground of each is lit at the back and darker towards the front
		local y = (i + 1) * ch - 34
		step_(g.field, 0, y - 4, g.w, 20, Z + 1)
		shade(box(g.field, 0, y + 2, g.w, if i == 2 then 40 else 28, WHITE, nil, Z + 2), rgb(126, 224, 94), rgb(74, 180, 66))
		if i < 2 then step_(g.field, 0, y + 28, g.w, ch - 28, Z + 1) end
		flower(g.field, cw - 2, y + 9, if i % 2 == 0 then WHITE else rgb(255, 150, 210), Z + 3)
		flower(g.field, cw * 2 + 2, y + 13, if i % 2 == 0 then rgb(255, 200, 80) else rgb(170, 200, 255), Z + 3)
	end
	local hammer = mallet(g.field, 58, Z + 13)
	local swing = 1
	local holes = {}
	local pool = {}
	for _, s in ipairs(species(4, g.rng)) do
		table.insert(pool, { pic = Thumbs.Make({ s = s, m = 1, Now = true, Size = off(size, size), AnchorPoint = Vector2.new(0.5, 0), ZIndex = Z + 5 }), bad = false })
	end
	for _ = 1, 2 do
		local b = bomb(nil :: any, size * 0.8, Z + 5)
		b.AnchorPoint = Vector2.new(0.5, 0)
		table.insert(pool, { pic = b, bad = true })
	end
	local function hit(h: any)
		local o = h.o
		if not o or o.gone then return end
		o.gone, o.t = true, math.max(o.t, o.life)
		if o.bad then
			Theme.Sound("err")
			g.add(-2, h.x, h.y - ch * 0.3)
			g.burst(h.x, h.y - ch * 0.35, BOOM, 18)
			g.shake()
		else
			Theme.Sound("hit")
			g.add(1, h.x, h.y - ch * 0.3)
			g.burst(h.x, h.y - ch * 0.4, STARS, 10)
		end
		swing = 0
		hammer.Position = off(h.x + 40, h.y - ch * 0.2)
	end
	for i = 0, 8 do
		local x, y = (i % 3 + 0.5) * cw, (i // 3 + 1) * ch - 14
		local hw = cw * 0.84
		box(g.field, x - hw / 2 - 3, y - 6, hw + 6, 20, Color3.new(0, 0, 0), ROUND, Z + 5).BackgroundTransparency = 0.78
		local rim = box(g.field, x - hw / 2, y - 19, hw, 31, WHITE, ROUND, Z + 5)
		shade(rim, DIRT_HI, DIRT)
		Theme.Stroke(rim, 3, rgb(66, 38, 22), true)
		local hole = box(rim, 6, 4, hw - 12, 20, WHITE, ROUND, Z + 3)
		shade(hole, rgb(18, 8, 12), rgb(74, 40, 30))
		-- front lip: covers the feet of whoever comes out
		local lip = box(g.field, x - hw / 2 + 8, y + 2, hw - 16, 9, WHITE, ROUND, Z + 7)
		shade(lip, DIRT_HI, DIRT)
		for k = -1, 1 do box(g.field, x + k * hw * 0.3 - 5, y - 1 + math.abs(k) * -3, 10, 7, if k == 0 then DIRT_HI else DIRT, 2, Z + 8) end
		local clip = New("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Position = off(x - cw / 2, y - ch), Size = off(cw, ch), ZIndex = Z + 6, Parent = g.field })
		local h: any = { x = x, y = y, clip = clip, o = nil }
		local b = New("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = off(x - cw / 2, y - ch + 14), Size = off(cw, ch), ZIndex = Z + 9, Parent = g.field })
		b.MouseButton1Down:Connect(function() hit(h) end)
		holes[i + 1] = h
	end
	g.targets = function() -- (tests: what is up now)
		local out = {}
		for i, h in ipairs(holes) do if h.o and not h.o.gone then table.insert(out, { i = i, bad = h.o.bad, hit = function() hit(h) end }) end end
		return out
	end
	local nextAt = 0.2
	return function(dt: number, t: number)
		local k = math.min(1, t / 26)
		if t >= nextAt then
			nextAt = t + 0.8 - 0.36 * k -- (a new one)
			local free, spare = {}, {}
			for _, h in ipairs(holes) do if not h.o then table.insert(free, h) end end
			local bad = g.rng:NextNumber() < 0.2
			for _, p in ipairs(pool) do if not p.used and p.bad == bad then table.insert(spare, p) end end
			if #free > 0 and #spare > 0 then
				local h, p = free[g.rng:NextInteger(1, #free)], spare[g.rng:NextInteger(1, #spare)]
				p.used = true
				p.pic.Parent = h.clip
				h.o = { p = p, bad = bad, t = 0, life = 1.35 - 0.5 * k, gone = false }
				if not bad then Theme.Sound("pop") end
			end
		end
		if swing < 1 then
			swing = math.min(1, swing + dt / 0.2)
			hammer.Visible = swing < 1
			hammer.Rotation = 50 - 95 * math.min(1, swing * 2.2)
		end
		for _, h in ipairs(holes) do
			local o = h.o
			if o then
				o.t += dt
				local up = math.min(1, o.t / 0.13)
				if o.t > o.life then up = 1 - (o.t - o.life) / 0.13 end
				if up <= 0 then
					o.p.pic.Parent = nil
					o.p.used = false
					h.o = nil
				else
					o.p.pic.Position = UDim2.new(0.5, if o.gone then math.sin(o.t * 90) * 3 else 0, 1, -size * 0.94 * up * (2 - up))
				end
			end
		end
	end, function() for _, p in ipairs(pool) do p.pic:Destroy() end end
end

function Games.run(g: any)
	shade(g.field, rgb(58, 160, 255), rgb(214, 244, 255))
	local ground = g.h - 48
	glow(g.field, g.w - 58, 48, 42, rgb(255, 222, 92), Z)
	-- layers that scroll: { frame, x at the start, share of the ground speed, length of the loop }
	local layers = {}
	local function layer(f: Frame, share: number, loop: number) table.insert(layers, { f = f, x = f.Position.X.Offset + f.AnchorPoint.X * f.Size.X.Offset, share = share, loop = loop, y = f.Position.Y.Offset }) end
	for i = 0, 3 do layer(cloud(g.field, i * 140, 18 + (i % 3) * 34, 70 + (i % 2) * 34, Z + 1), 0.05 + (i % 2) * 0.03, 560) end
	for i = 0, 4 do -- far mesas, hazy
		local h = 54 + (i % 3) * 30
		local f = box(g.field, i * 120, ground - h, 104, h + 4, WHITE, 6, Z + 1)
		shade(f, rgb(150, 200, 236), rgb(178, 222, 214))
		box(f, 0, 0, 104, 8, rgb(196, 232, 236), 4, Z + 1)
		layer(f, 0.1, 600)
	end
	for i = 0, 7 do layer(tree(g.field, i * 82, ground + 2, 58 + (i * 37 % 44), Z + 1, if i % 3 == 0 then rgb(40, 150, 84) elseif i % 3 == 1 then rgb(86, 186, 74) else rgb(58, 170, 120)), 0.34, 656) end
	local STUD = 28
	local studs = {}
	for i = 0, math.ceil(g.w / STUD) + 1 do
		local f = box(g.field, 0, ground - 5, STUD * 0.6, 10, WHITE, 3, Z + 3)
		shade(f, GRASS_HI, GRASS)
		studs[i + 1] = f
	end
	shade(box(g.field, 0, ground, g.w, 48, WHITE, nil, Z + 3), DIRT, DIRT_LO)
	shade(box(g.field, 0, ground, g.w, 14, WHITE, nil, Z + 4), GRASS_HI, GRASS)
	box(g.field, 0, ground + 14, g.w, 4, GRASS_LO, nil, Z + 4)
	local marks = {}
	for i = 0, 8 do
		marks[i + 1] = box(g.field, 0, ground + 25 + (i % 2) * 11, 24, 7, if i % 2 == 0 then DIRT_HI else DIRT_LO, 2, Z + 4)
	end
	local size = 78
	local s, m = bestPet()
	local px = 64
	local pet = Thumbs.Make({ Parent = g.field, s = s, m = m, Now = true, Size = off(size, size), AnchorPoint = Vector2.new(0.5, 1), Position = off(px, ground + 6), ZIndex = Z + 7 })
	local shadow = box(g.field, 0, ground + 2, 50, 8, Color3.new(0, 0, 0), ROUND, Z + 5)
	shadow.BackgroundTransparency = 0.7
	local y, v, nextAt, dist = 0, 0, 0.9, 0
	local wantAt = -1
	local list, spare = {}, {}
	local function jump() wantAt = 0.13 end -- (a tap just before landing still counts)
	g.tap = jump
	g.look = function() local o = list[1] return if o then o.x - px else math.huge, y end -- (tests)
	local function spike(): any
		local o = table.remove(spare)
		if not o then
			o = { f = New("Frame", { Name = "Spike", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), ZIndex = Z + 2, Parent = g.field }), x = 0, w = 0, h = 0 }
			for i = 1, 3 do -- three crystal spikes: turned squares, their lower half sits in the ground strip
				local d = New("Frame", { BackgroundColor3 = if i == 2 then Color3.fromRGB(255, 92, 110) else Color3.fromRGB(214, 44, 78), BorderSizePixel = 0, AnchorPoint = MID, Rotation = 45, ZIndex = Z + (if i == 2 then 2 else 1), Parent = o.f })
				Theme.Corner(d, 5)
				Theme.Stroke(d, 3, Color3.fromRGB(96, 10, 36), true)
				o[i] = d
			end
		end
		o.h = g.rng:NextInteger(30, 52)
		o.w = o.h * 1.15
		o.f.Size = off(o.w, o.h)
		for i, q in ipairs({ { 0.2, 0.62 }, { 0.5, 1 }, { 0.8, 0.62 } }) do
			local e = o.h * q[2] * 1.414 * 0.96
			o[i].Size, o[i].Position = off(e, e), UDim2.new(q[1], 0, 1, 0)
		end
		o.f.Visible = true
		return o
	end
	return function(dt: number, t: number)
		local speed = 235 + 165 * math.min(1, t / 40)
		dist += speed * dt
		wantAt -= dt
		if y >= 0 and v >= 0 then y, v = 0, 0 end
		if wantAt > 0 and y == 0 then
			v, wantAt = -720, -1
			Theme.Sound("bubble")
		end
		if y < 0 or v < 0 then
			v += 2150 * dt
			y = math.min(0, y + v * dt)
			if y == 0 then
				v = 0
				g.burst(px, ground + 2, { rgb(232, 214, 180), GRASS_HI }, 7, 40) -- landing dust
			end
		end
		if t >= nextAt then
			nextAt = t + (0.98 + g.rng:NextNumber() * 0.75) * (1 - 0.12 * math.min(1, t / 40))
			local o = spike()
			o.x, o.done = g.w + 30, false
			table.insert(list, o)
		end
		for i = #list, 1, -1 do
			local o = list[i]
			o.x -= speed * dt
			o.f.Position = off(o.x, ground + 4)
			if not o.done and o.x < px - 26 then
				o.done = true
				g.add(1, px + 20, ground + y - size)
				g.burst(px + 10, ground + y - size * 0.6, STARS, 6)
				Theme.Sound("pop")
			end
			-- (friendly: only the middle of the monster and of the spike count)
			if math.abs(o.x - px) < o.w * 0.3 + 15 and -y < o.h - 10 then
				Theme.Sound("miss")
				g.burst(px + 14, ground + y - 30, BOOM, 20)
				g.shake()
				g.over()
				return
			end
			if o.x < -40 then
				o.f.Visible = false
				table.insert(spare, table.remove(list, i))
			end
		end
		local hop = if y == 0 then math.abs(math.sin(dist * 0.045)) * 5 else 0
		pet.Position = off(px, ground + 6 + y - hop)
		pet.Rotation = if y == 0 then math.sin(dist * 0.045) * 4 else math.clamp(v * 0.018, -12, 12)
		shadow.Position = off(px - 25, ground + 2)
		for _, l in ipairs(layers) do l.f.Position = off((l.x - dist * l.share + 110) % l.loop - 110, l.y) end
		for i, h in ipairs(studs) do h.Position = off((i * STUD - dist) % (STUD * #studs) - STUD, ground - 5) end
		for i, h in ipairs(marks) do h.Position = off((i * 52 - dist) % (52 * 9) - 28, h.Position.Y.Offset) end
	end
end

function Games.memory(g: any)
	shade(g.field, rgb(140, 100, 250), rgb(58, 34, 150))
	Art.Rays(g.field, Z + 1, nil, { Inset = 0 })
	local cols = if g.w > g.h * 0.9 then 4 else 3
	local rows = 12 // cols
	local gap = 8
	local cw, ch = (g.w - gap * (cols + 1)) / cols, (g.h - gap * (rows + 1)) / rows
	local cards = {}
	local first: any = nil
	local lock, left = 0, 6
	local my = token
	local function show(c: any, face: boolean, fast: boolean?)
		c.up = face
		if fast or Gloss.Tier() == "OFF" then
			c.face.Visible, c.back.Visible = face, not face
			return
		end
		Theme.Tween(c.f, 0.09, { Size = off(4, ch) })
		task.delay(0.09, function()
			if token ~= my then return end
			c.face.Visible, c.back.Visible = face, not face
			Theme.Tween(c.f, 0.12, { Size = off(cw, ch) }, Enum.EasingStyle.Back)
		end)
	end
	local pending: any = nil
	local function pick(c: any)
		if c.up or c.done or lock > 0 or not g.live() then return end
		show(c, true)
		Theme.Sound("tab")
		if not first then first = c return end
		local a = first
		first = nil
		if a.s == c.s then
			a.done, c.done = true, true
			left -= 1
			g.add(1, c.x + cw / 2, c.y + ch / 2)
			g.burst(a.x + cw / 2, a.y + ch / 2, STARS, 10)
			g.burst(c.x + cw / 2, c.y + ch / 2, STARS, 10)
			Theme.Sound("claim")
			lock = 0.12
			pending = function()
				for _, q in ipairs({ a, c }) do q.stroke.Color = Color3.fromRGB(110, 255, 120) Theme.Bounce(q.f, 1.1) end
			end
			if left == 0 then
				lock = 0.75
				pending = function() g.deal() end
			end
		else
			lock = 0.7
			pending = function() show(a, false) show(c, false) end
		end
	end
	function g.deal()
		for _, c in ipairs(cards) do c.f:Destroy() end
		table.clear(cards)
		left, first = 6, nil
		local deck = {}
		for _, s in ipairs(species(6, g.rng)) do table.insert(deck, s) table.insert(deck, s) end
		for i = #deck, 2, -1 do
			local j = g.rng:NextInteger(1, i)
			deck[i], deck[j] = deck[j], deck[i]
		end
		for i, s in ipairs(deck) do
			local x, y = gap + ((i - 1) % cols) * (cw + gap), gap + ((i - 1) // cols) * (ch + gap)
			local f = New("Frame", { BackgroundTransparency = 1, AnchorPoint = MID, Position = off(x + cw / 2, y + ch / 2), Size = off(cw, ch), ClipsDescendants = false, ZIndex = Z + 2, Parent = g.field })
			local face = New("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = Z + 3, Parent = f })
			Theme.Corner(face, 13)
			local col = Kit.RarityColor(Config.Species[s].rarity)
			shade(face, col:Lerp(WHITE, 0.72), col:Lerp(WHITE, 0.12))
			local halo = box(face, cw / 2 - ch * 0.36, ch * 0.14, ch * 0.72, ch * 0.72, WHITE, ROUND, Z + 3)
			halo.BackgroundTransparency = 0.6
			box(face, 6, 4, cw - 12, 5, WHITE, ROUND, Z + 4).BackgroundTransparency = 0.3
			local st = Theme.Stroke(face, 3, INK, true)
			local d = math.min(cw, ch) - 6
			Thumbs.Make({ Parent = face, s = s, m = 1, Now = true, Size = off(d, d), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = MID, ZIndex = Z + 4 })
			local back = New("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = Z + 3, Parent = f })
			Theme.Corner(back, 13)
			shade(back, Color3.fromRGB(110, 214, 255), Color3.fromRGB(32, 118, 236))
			Theme.Stroke(back, 3, INK, true)
			local inner = box(back, 7, 7, cw - 14, ch - 14, rgb(20, 92, 214), 8, Z + 4)
			inner.BackgroundTransparency = 0.45
			Theme.Stroke(inner, 2, rgb(150, 226, 255), true)
			Widgets.Icon("pawblue", back, off(math.min(cw, ch) * 0.8, math.min(cw, ch) * 0.74), UDim2.fromScale(0.5, 0.5), MID, Z + 4)
			box(back, 6, 4, cw - 12, math.max(6, ch * 0.13), WHITE, ROUND, Z + 6).BackgroundTransparency = 0.45
			Theme.Text({ Text = "?", Size = UDim2.fromScale(1, 0.66), Position = UDim2.fromScale(0, 0.2), Max = 40, Stroke = 4, StrokeColor = Color3.fromRGB(12, 50, 130), ZIndex = Z + 5, Parent = back })
			local c: any = { f = f, face = face, back = back, stroke = st, s = s, x = x, y = y, up = false, done = false }
			local b = New("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 9, Parent = f })
			b.MouseButton1Down:Connect(function() pick(c) end)
			c.pick = function() pick(c) end
			table.insert(cards, c)
		end
	end
	g.deal()
	g.cards = cards
	return function(dt: number)
		if lock > 0 then
			lock -= dt
			if lock <= 0 and pending then
				local f = pending
				pending = nil
				f()
			end
		end
	end
end

function Games.catch(g: any)
	shade(g.field, rgb(34, 26, 104), rgb(236, 120, 190))
	glow(g.field, 58, 54, 44, rgb(255, 240, 190), Z)
	for _, q in ipairs({ { 48, 44, 9 }, { 62, 58, 12 }, { 50, 64, 6 } }) do box(g.field, q[1] - q[3] / 2, q[2] - q[3] / 2, q[3], q[3], rgb(232, 206, 140), ROUND, Z + 2).BackgroundTransparency = 0.45 end
	local twinkle = {}
	for i = 1, 20 do
		local d = 3 + i % 3
		twinkle[i] = box(g.field, g.rng:NextInteger(6, math.floor(g.w) - 10), g.rng:NextInteger(6, math.floor(g.h * 0.6)), d, d, WHITE, ROUND, Z + 1)
	end
	cloud(g.field, g.w * 0.52, 26, 104, Z + 1, rgb(214, 170, 240))
	cloud(g.field, g.w * 0.08, g.h * 0.32, 76, Z + 1, rgb(230, 170, 226))
	for i = 0, 6 do tree(g.field, i * g.w / 6, g.h - 26, 74 + (i * 41 % 50), Z + 1, rgb(78, 52, 140)) end
	for i = 0, 7 do tree(g.field, (i + 0.4) * g.w / 7, g.h - 24, 42 + (i * 29 % 30), Z + 1, rgb(46, 128, 104)) end
	step_(g.field, 0, g.h - 26, g.w, 30, Z + 2)
	local bx, want = g.w / 2, g.w / 2
	local basket = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Size = off(92, 58), Position = off(bx, g.h - 10), ZIndex = Z + 6, Parent = g.field })
	local body = box(basket, 6, 16, 80, 42, WHITE, 16, Z + 7)
	shade(body, rgb(240, 172, 88), rgb(168, 92, 40))
	Theme.Stroke(body, 3, Color3.fromRGB(84, 42, 18), true)
	for i = 0, 3 do box(body, 8 + i * 18, 8, 8, 28, Color3.fromRGB(168, 98, 42), 3, Z + 8) end
	Theme.Stroke(box(basket, 0, 10, 92, 14, Color3.fromRGB(240, 174, 92), ROUND, Z + 9), 3, Color3.fromRGB(84, 42, 18), true)
	local SIZE = 46
	local pool: { [string]: any } = { egg = {}, gold = {}, bomb = {} }
	local function make(k: string): Frame
		if k == "bomb" then return bomb(g.field, SIZE, Z + 4) end
		return Art.Egg(g.field, SIZE + (if k == "gold" then 8 else 0), UDim2.new(), MID, Z + 3, if k == "gold" then "Rainbow" else "Spotted")
	end
	local fall = {}
	g.point = function(x: number) want = math.clamp(x, 40, g.w - 40) end
	g.fall = fall
	local nextAt = 0.2
	return function(dt: number, t: number)
		local k = math.min(1, t / 26)
		if g.dir ~= 0 then want = math.clamp(want + g.dir * 520 * dt, 40, g.w - 40) end
		bx += (want - bx) * math.min(1, dt * 22)
		basket.Position = off(bx, g.h - 10)
		basket.Rotation = math.clamp((want - bx) * 0.12, -9, 9)
		for i, f in ipairs(twinkle) do f.BackgroundTransparency = 0.3 + 0.35 * math.sin(t * 3 + i * 1.7) end
		if t >= nextAt then
			nextAt = t + 0.62 - 0.27 * k
			local r = g.rng:NextNumber()
			local kind = if r < 0.2 then "bomb" elseif r < 0.29 then "gold" else "egg"
			local pic = table.remove(pool[kind]) or make(kind)
			pic.Visible = true
			table.insert(fall, { k = kind, pic = pic, x = g.rng:NextInteger(32, math.floor(g.w) - 32), y = -30, v = (150 + 130 * k) * (0.85 + 0.35 * g.rng:NextNumber()) })
		end
		for i = #fall, 1, -1 do
			local o = fall[i]
			local before = o.y
			o.y += o.v * dt
			o.pic.Position = off(o.x, o.y)
			o.pic.Rotation = math.sin(t * 5 + o.x) * 10
			local line = g.h - 52
			local got = before < line + 14 and o.y >= line and math.abs(o.x - bx) < 54
			if got then
				local n = if o.k == "bomb" then -3 elseif o.k == "gold" then 3 else 1
				g.add(n, o.x, line - 20)
				Theme.Sound(if n < 0 then "err" elseif n > 1 then "bubble_claim" else "pop")
				g.burst(o.x, line, if n < 0 then BOOM elseif n > 1 then PARTY else STARS, if n == 1 then 7 else 18)
				if n < 0 then g.shake() else Theme.Bounce(basket, 1.1) end
			end
			if got or o.y > g.h + 30 then
				o.pic.Visible = false
				table.insert(pool[o.k], o.pic)
				table.remove(fall, i)
			end
		end
	end
end

----------------------------------------------------------------------------
-- window
----------------------------------------------------------------------------
local pickView: () -> ()

local function stopRun()
	if conn then conn:Disconnect() conn = nil end
	local r = run
	run = nil
	if r and r.clean then pcall(r.clean) end
end

local function clear()
	stopRun()
	token += 1
	if win then
		for _, c in ipairs(win.Content:GetChildren()) do c:Destroy() end
	end
end

function MiniGames.Close()
	if not win then return end
	stopRun()
	token += 1
	local old = win
	win = nil
	if Theme.Calm() then
		old.Overlay:Destroy()
	else -- out the way it came
		pcall(function() (old.Overlay :: any).Interactable = false end)
		old.Holder.Active, old.Main.Active = false, false
		Theme.Tween(old.Holder, 0.13, { Position = Theme.Rest(old.Holder, "Position") - UDim2.fromOffset(geo.w + 40, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.14, function() old.Overlay:Destroy() end)
	end
	if onOpen then onOpen(false) end
	MiniGames.Refresh()
end

local function star(parent: Instance, x: number, y: number, size: number, on: boolean, z: number): TextLabel
	return Theme.Text({ Name = "Star", Text = "★", Size = off(size, size), Position = off(x, y), AnchorPoint = MID, Max = size, Stroke = 4, StrokeColor = if on then Color3.fromRGB(120, 60, 0) else INK,
		Color = if on then Theme.GoldText else Color3.fromRGB(96, 104, 176), ZIndex = z, Parent = parent })
end

local function finished(def: any, res: any)
	clear()
	if not win then return end
	local c, w, h = win.Content, win.w, win.h
	local s = type(res) == "table" and res or { score = 0, stars = 0, gain = 0, best = 0 }
	local mid = w / 2
	local k = math.clamp(h / 330, 0.6, 1.15)
	local card = New("Frame", { Name = "Result", BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true, Size = off(w, h - math.max(46, 54 * k) - 14), ZIndex = Z, Parent = c })
	Theme.Corner(card, 16)
	Theme.Stroke(card, 4, INK, true)
	shade(card, if s.stars > 0 then rgb(150, 96, 255) else rgb(96, 116, 214), if s.stars > 0 then rgb(62, 34, 160) else rgb(44, 54, 140))
	Art.Rays(card, Z + 1, nil, { Inset = 0 })
	if s.stars > 0 and Gloss.Tier() ~= "OFF" then -- confetti
		for i = 1, 12 + s.stars * 8 do
			local f = box(card, math.random(0, math.floor(w)), -20, 7 + i % 4, 11, PARTY[i % #PARTY + 1], 2, Z + 2)
			f.Rotation = math.random(0, 180)
			Theme.Tween(f, 1.3 + math.random() * 1.4, { Position = off(f.Position.X.Offset + math.random(-40, 40), h + 20), Rotation = f.Rotation + math.random(-400, 400) }, Enum.EasingStyle.Linear)
		end
	end
	Theme.Text({ Text = if s.stars >= 3 then "PERFECT!" elseif s.stars == 2 then "GREAT!" elseif s.stars == 1 then "NICE!" else "TRY AGAIN!", Size = off(w, 44 * k), Position = off(0, 4), Max = 40 * k, Stroke = 4, StrokeColor = INK,
		Color = Theme.GoldText, ZIndex = Z + 3, Parent = c })
	for i = 1, 3 do -- the stars slam in one after the other
		local x, y, size = mid + (i - 2) * 74 * k, 84 * k - (if i == 2 then 6 else 0), (if i == 2 then 74 else 62) * k
		star(c, x, y, size, false, Z + 3)
		if s.stars >= i then
			local at = 0.12 + i * 0.2
			local l = star(c, x, y, size, true, Z + 6)
			if not Theme.Calm() then
				l.Visible = false
				task.delay(at, function()
					if not l.Parent then return end
					l.Visible = true
					Theme.Enter(l, { from = 2, turn = -50, feel = { 4.5, 0.42 } })
					Theme.Sound("tab", 1 + i * 0.12)
					task.delay(0.09, function()
						if l.Parent then Theme.Burst(c, off(x, y), Z + 5, { Theme.GoldText, Theme.White }, 8, 58 * k) end
					end)
				end)
			end
		end
	end
	Theme.Text({ Text = "SCORE " .. s.score, Size = off(w, 32 * k), Position = off(0, 124 * k), Max = 29 * k, Stroke = 3, StrokeColor = INK, ZIndex = Z + 3, Parent = c })
	Theme.Text({ Text = if s.new then "NEW BEST!" elseif s.stars < 3 then "BEST " .. s.best .. "   ·   " .. def.stars[s.stars + 1] .. " FOR THE NEXT STAR" else "BEST " .. s.best, Size = off(w, 22 * k), Position = off(0, 157 * k),
		Max = 18 * k, Stroke = 2.5, StrokeColor = INK, Color = if s.new then Theme.OkGreen else Color3.fromRGB(206, 220, 255), ZIndex = Z + 3, Parent = c })
	if (s.gain or 0) > 0 then
		local pill = Gloss.Pill({ Parent = c, Name = "Gain", AnchorPoint = Vector2.new(0.5, 0), Position = off(mid, 186 * k), Size = off(math.min(w - 20, 270), 42 * k), Text = "+" .. Config.Format(s.gain) .. " RANGE", Max = 27 * k, Color = "red", ZIndex = Z + 3 })
		Theme.Enter(pill.Holder, { from = 0.4, delay = 0.2 + s.stars * 0.2, feel = "bouncy" })
	end
	local bh = math.max(46, 54 * k)
	Gloss.BubbleButton({ Parent = c, Name = "Again", Color = "green", Text = "PLAY AGAIN", Max = 26, Size = off(w * 0.56, bh), Position = off(0, h - bh - 4), ZIndex = Z + 3, OnClick = function() MiniGames.Play(def.id) end })
	Gloss.BubbleButton({ Parent = c, Name = "Other", Color = "blue", Text = "GAMES", Max = 24, Size = off(w * 0.4, bh), Position = off(w * 0.6, h - bh - 4), ZIndex = Z + 3, OnClick = function() pickView() end })
	Theme.Sound(if s.new or s.stars >= 2 then "unlock" elseif s.stars == 1 then "quest" else "lucky_off")
end

function MiniGames.Play(id: string)
	local def = Config.MiniById[id]
	if not win or not def then return end
	clear()
	win.Title.Text = def.name
	local c, w, h = win.Content, win.w, win.h
	local my = token
	local score, t, ready, over = 0, 0, 0.9, false
	local pts = Gloss.Pill({ Parent = c, Name = "Score", Size = off(118, 32), Position = off(2, 0), Text = "0", Max = 23, Color = "gold", ZIndex = Z + 3 })
	local clock = Gloss.Pill({ Parent = c, Name = "Clock", Size = off(96, 32), Position = off(w - 98, 0), Text = def.secs .. "s", Max = 21, Color = "indigo", ZIndex = Z + 3 })
	Theme.Text({ Text = def.help, Size = off(w - 228, 30), Position = off(114 + 8, 1), Max = 17, Stroke = 2.5, StrokeColor = INK, Color = Color3.fromRGB(214, 226, 255), ZIndex = Z + 3, Parent = c })
	local fh = h - 40
	local field = New("TextButton", { Name = "Field", Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true, Position = off(0, 38), Size = off(w, fh), ZIndex = Z, Parent = c })
	Theme.Corner(field, 16)
	Theme.Stroke(field, 4, INK, true)
	local g: any = { field = field, w = w, h = fh, rng = Random.new(), dir = 0 }
	local moveSparks
	g.burst, moveSparks = sparks(field)
	run = { id = id, g = g }
	g.live = function() return not over and ready <= 0 and token == my end
	g.over = function() over = true end
	g.shake = function()
		Theme.Shake(field, 8)
	end
	g.add = function(n: number, x: number, y: number)
		if over then return end
		score = math.max(0, score + n)
		pts:SetText(tostring(score))
		local l = Theme.Text({ Text = (if n > 0 then "+" else "") .. n, Size = off(70, 40), AnchorPoint = MID, Position = off(x, y), Max = 32, Stroke = 4, StrokeColor = INK, Color = if n > 0 then Theme.GoldText else Theme.FailRed, ZIndex = Z + 14, Parent = field })
		Theme.Spring(Theme.ScaleOf(l), { Scale = 1 }, "bouncy", { from = { Scale = 0.4 } })
		Theme.Punch(pts.Holder, if n > 0 then 0.08 else -0.08)
		Theme.Tween(l, 0.55, { Position = off(x, y - 34) })
		task.delay(0.55, function() l:Destroy() end)
	end
	run.score = function() return score end
	local ok, stepper, clean = pcall(Games[id], g)
	if not ok then
		warn("[UI] mini game " .. id .. ": " .. tostring(stepper))
		pickView()
		return
	end
	run.clean = clean
	local go = Theme.Text({ Name = "Ready", Text = "READY?", Size = off(w, 80), AnchorPoint = MID, Position = off(w / 2, fh / 2), Max = 62, Stroke = 6, StrokeColor = INK, Color = Theme.GoldText, ZIndex = Z + 15, Parent = field })
	Theme.Enter(go, { from = 0.4 })
	local function tap(input: InputObject)
		if not g.live() then return end
		if g.tap then g.tap() end
		if g.point then g.point((input.Position.X - field.AbsolutePosition.X) / math.max(1, field.AbsoluteSize.X) * w) end
	end
	field.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then tap(input) end
	end)
	field.InputChanged:Connect(function(input)
		if g.point and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then tap(input) end
	end)
	ctx.Action("MiniStart", id)
	local shown = def.secs
	local frame
	frame = function(dt: number)
		if token ~= my then return end
		if ctx.IsBusy ~= nil and ctx.IsBusy() == true then return end -- (a roll or a window: the game waits)
		dt = math.min(dt, 0.05)
		if ready > 0 then
			ready -= dt
			if ready <= 0.3 and go.Text ~= "GO!" then
				go.Text = "GO!"
				Theme.Sound("tab")
				Theme.Enter(go, { from = 1.7, feel = "bouncy" })
			end
			if ready <= 0 then go:Destroy() end
			return
		end
		t += dt
		local a = UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left)
		local d = UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right)
		g.dir = (if d then 1 else 0) - (if a then 1 else 0)
		moveSparks(dt)
		local okS, err = pcall(stepper, dt, t)
		if not okS then warn("[UI] mini game " .. id .. ": " .. tostring(err)) over = true end
		local left = math.max(0, math.ceil(def.secs - t))
		if left ~= shown then
			shown = left
			clock:SetText(left .. "s")
			if left <= 5 and left > 0 then Theme.Sound("tab") Theme.Bounce(clock.Holder, 1.15) end
		end
		if t >= def.secs then over = true end
		if over then
			stopRun()
			local n = score
			task.delay(0.55, function()
				if token ~= my then return end
				ctx.Action("MiniEnd", n, function(res)
					if token == my then finished(def, res and res.roll or { score = n, stars = 0, gain = 0, best = n }) end
				end)
			end)
		end
	end
	run.frame = frame
	conn = RunService.RenderStepped:Connect(frame)
end

-- small picture of each game on its card
local ICON: { [string]: any } = {
	whack = function(p, s, z, sp)
		Theme.Stroke(box(p, s * 0.06, s * 0.68, s * 0.88, s * 0.26, Color3.fromRGB(60, 32, 24), ROUND, z), 3, INK, true)
		Thumbs.Make({ Parent = p, s = sp, m = 1, Size = off(s * 0.86, s * 0.86), Position = off(s * 0.5, s * 0.4), AnchorPoint = MID, ZIndex = z + 2 })
	end,
	run = function(p, s, z, sp)
		Thumbs.Make({ Parent = p, s = sp, m = 1, Size = off(s * 0.7, s * 0.7), Position = off(s * 0.34, s * 0.34), AnchorPoint = MID, ZIndex = z + 2 }).Rotation = -12
		for i, x in ipairs({ 0.62, 0.8 }) do
			local d = box(p, s * x - s * 0.13, s * (0.72 - i * 0.02), s * 0.26, s * 0.26, if i == 1 then Color3.fromRGB(255, 92, 110) else Color3.fromRGB(214, 44, 78), 4, z + i)
			d.Rotation = 45
			Theme.Stroke(d, 3, Color3.fromRGB(96, 10, 36), true)
		end
		Theme.Stroke(box(p, 0, s * 0.86, s, s * 0.12, Color3.fromRGB(86, 200, 74), ROUND, z + 4), 3, INK, true)
	end,
	memory = function(p, s, z, sp)
		for i, r in ipairs({ -12, 10 }) do
			local d = box(p, s * (if i == 1 then 0.08 else 0.44), s * (if i == 1 then 0.12 else 0.18), s * 0.48, s * 0.68, if i == 1 then Color3.fromRGB(60, 160, 250) else Color3.fromRGB(255, 226, 150), 9, z + i * 2)
			d.Rotation = r
			Theme.Stroke(d, 3, INK, true)
			if i == 1 then Theme.Text({ Text = "?", Size = UDim2.fromScale(1, 0.9), Position = UDim2.fromScale(0, 0.05), Max = s * 0.44, Stroke = 3, StrokeColor = INK, ZIndex = z + 3, Parent = d })
			else Thumbs.Make({ Parent = d, s = sp, m = 1, Size = off(s * 0.5, s * 0.5), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = MID, ZIndex = z + 5 }) end
		end
	end,
	catch = function(p, s, z)
		Art.Egg(p, s * 0.52, off(s * 0.5, s * 0.28), MID, z + 1, "Rainbow")
		Theme.Stroke(box(p, s * 0.14, s * 0.62, s * 0.72, s * 0.34, Color3.fromRGB(206, 132, 62), 12, z + 30), 3, Color3.fromRGB(84, 42, 18), true)
		Theme.Stroke(box(p, s * 0.08, s * 0.56, s * 0.84, s * 0.13, Color3.fromRGB(240, 174, 92), ROUND, z + 31), 3, Color3.fromRGB(84, 42, 18), true)
	end,
}

pickView = function()
	if not win then return end
	clear()
	win.Title.Text = "Mini Games"
	local c, w, h = win.Content, win.w, win.h
	local snap: any = Store.Get()
	local best = if snap and type(snap.mini) == "table" then snap.mini else {}
	Theme.Text({ Text = "Play while you train and win bonus RANGE!", Size = off(w, 24), Max = 19, Stroke = 2.5, StrokeColor = INK, Color = Theme.GoldText, ZIndex = Z + 3, Parent = c })
	local gap, top = 10, 30
	local cw, ch = math.floor((w - gap) / 2), math.floor((h - top - gap - 2) / 2)
	local sp = species(4, Random.new())
	for i, def in ipairs(Config.Mini.games) do
		local card = Art.CardShell(c, off(cw, ch), off(((i - 1) % 2) * (cw + gap), top + ((i - 1) // 2) * (ch + gap)), Z, { Name = "Game_" .. def.id, Color = def.color, Radius = 18, Lip = 6 })
		local s = math.min(cw - 30, ch - 62)
		local pic = New("Frame", { Name = "Pic", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = off(s, s), ZIndex = Z + 3, Parent = card })
		local ok, err = pcall(ICON[def.id], pic, s, Z + 4, sp[i])
		if not ok then warn("[UI] mini icon: " .. tostring(err)) end
		Theme.Text({ Text = def.name, Size = UDim2.new(1, -8, 0, 25), Position = UDim2.new(0.5, 0, 1, -51), AnchorPoint = Vector2.new(0.5, 0), Max = 21, Stroke = 3, StrokeColor = INK, ZIndex = Z + 40, Parent = card })
		local n = tonumber(best[def.id]) or 0
		local stars = 0
		for k, need in ipairs(def.stars) do if n >= need then stars = k end end
		Theme.Text({ Text = if n > 0 then "BEST " .. n .. "  " .. string.rep("★", stars) else "NEW!", Size = UDim2.new(1, -8, 0, 19), Position = UDim2.new(0.5, 0, 1, -27), AnchorPoint = Vector2.new(0.5, 0), Max = 16, Stroke = 2.5,
			StrokeColor = INK, Color = Theme.GoldText, ZIndex = Z + 40, Parent = card })
		local b = New("TextButton", { Name = "Go", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 50, Parent = card })
		b.Activated:Connect(function()
			Theme.Sound("click")
			MiniGames.Play(def.id)
		end)
	end
end

function MiniGames.Open()
	if win or mode ~= "train" or not allowed then return end
	local w = Kit.Window(hudFrame, { title = "Mini Games", header = "pink", icon = "gamepad", w = geo.w, h = geo.h, side = true, from = "left", sideMargin = 0, onClose = function() MiniGames.Close() end })
	w.w, w.h = geo.w - 24, geo.h - (Kit.HEADER_H + 18)
	w.Overlay.Position, w.Overlay.Size, w.Overlay.ZIndex = off(geo.x, geo.y), off(geo.w, geo.h), 8
	w.Holder.Active = true -- (a tap on the window is not a shot at the dummy)
	w.Main.Active = true
	win = w
	Theme.Sound("open")
	if onOpen then onOpen(true) end
	MiniGames.Refresh()
	pickView()
end

function MiniGames.IsOpen(): boolean return win ~= nil end
function MiniGames._run(): any return run end
function MiniGames._win(): any return win end

function MiniGames.Refresh()
	if button then button.Holder.Visible = mode == "train" and allowed and not quiet and win == nil end
	if win then win.Overlay.Visible = not quiet end
end

function MiniGames.SetMode(m: string, cine: boolean)
	mode, quiet = m, cine
	if m ~= "train" then MiniGames.Close() end
	MiniGames.Refresh()
end

function MiniGames.SetAllowed(on: boolean)
	if on ~= allowed then
		allowed = on
		if not on then MiniGames.Close() end
		MiniGames.Refresh()
	end
end

-- button place; window rectangle (used by the next Open; an open window moves there)
function MiniGames.Layout(bx: number, by: number, x: number, y: number, w: number, h: number)
	geo = { x = x, y = y, w = w, h = h }
	if button then button.Holder.Position = off(bx, by) end
	if win and (math.abs(win.w + 24 - w) > 1 or math.abs(win.h + Kit.HEADER_H + 18 - h) > 1) then
		MiniGames.Close() -- the screen turned: start again in the new size
	elseif win then
		win.Overlay.Position = off(x, y)
	end
end

function MiniGames.Init(c: any, hud: any, opened: (boolean) -> ())
	ctx, hudFrame, onOpen = c, hud, opened
	button = Gloss.BubbleButton({ Name = "Games", Parent = hud, Color = "pink", Text = "", Size = off(158, 46), ZIndex = 4, Visible = false, OnClick = function() MiniGames.Open() end })
	Widgets.Icon("gamepad", button.Holder, off(44, 37), UDim2.new(0, 26, 0.5, -2), MID, 9)
	Theme.Text({ Name = "Label", Text = "GAMES", Size = off(96, 36), Position = UDim2.new(0, 52, 0.5, -3), AnchorPoint = Vector2.new(0, 0.5), Max = 26, Stroke = 3.5, StrokeColor = Gloss.Palette("pink").ink, ZIndex = 9, Parent = button.Holder })
	Gloss.Touch(button.Btn, nil, 46)
	UserInputService.InputBegan:Connect(function(input)
		local r = run
		if r and r.g.tap and r.g.live() and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.Up) then r.g.tap() end
	end)
end

return MiniGames
