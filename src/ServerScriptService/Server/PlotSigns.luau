-- Snipe for Monsters :: v3 plot features (server, used by PlotService). Matches the Snipe For Animals look:
-- subtle snipe zone, white dashed training ring + wooden table, wooden studded UPGRADE SIGNS (orange panel,
-- "WOOD >" / "STRAW", rounded green/red price button), Gun Shop + SELL stalls with NPCs, Bounty Hunter,
-- dark-navy leaderboards and the circular-avatar player billboard.
-- Every builder takes a parent and a CFrame (front = local -Z faces the viewer). Prompts carry Action +
-- PlotIndex (Build.prompt). v5: plots are rotated, so every builder composes ONLY via CFrame maths
-- (C * CFrame.new(local) / O * CFrame.lookAt(localA, localB)); no world-axis offsets anywhere.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Build = require(script.Parent.Build)
local Art = require(script.Parent.WorldArt)
local Look = require(script.Parent.PlotLook)

local P, VCyl = Build.part, Build.vcyl
local M = Enum.Material
local V3 = Vector3.new
local CN = CFrame.new
local ANG = CFrame.Angles
local NS = { shadow = false }
local COLLIDE = { collide = true }
-- v8 (SPEC8 LEGO look): Plastic + Studs on all six faces
local STUDS_NS = { shadow = false, studs = "all" }
local STUDS_COLLIDE = { collide = true, studs = "all" }

local Signs = {}

local GREEN_BTN = "3fdc3a"
local RED_BTN = "ff3b3b"
local GREY_BTN = "8a9099"
local GREEN_TXT = "5cff3a"
local WOOD_DARK = Art.Wood.dark
local WOOD = Art.Wood.mid
local WOOD_LIGHT = Art.Wood.light

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

local function label(parent: Instance, text: string, color: any, x: number, y: number, w: number, h: number, stroke: number?): TextLabel
	return Build.label(parent, text, color, UDim2.fromScale(x, y), UDim2.fromScale(w, h), stroke)
end

local function studs(size: Vector3, cf: CFrame, col: any, par: Instance, collide: boolean?): BasePart
	return P(par, size, cf, col, M.Plastic, { collide = collide == true, studs = "all" })
end

----------------------------------------------------------------------------
-- legacy path helpers (kept for compatibility; v3 plots draw no paths)
----------------------------------------------------------------------------
function Signs.Strip(par: Instance, O: CFrame, ax: number, az: number, bx: number, bz: number, width: number, y: number, color: string, mat: Enum.Material?): BasePart?
	local a = V3(ax, y - 0.1, az)
	local b = V3(bx, y - 0.1, bz)
	local len = (b - a).Magnitude
	if len < 0.1 then
		return nil
	end
	return P(par, V3(width, 0.2, len), O * CFrame.lookAt((a + b) / 2, b), color, mat or M.Plastic, STUDS_NS)
end

function Signs.Path(par: Instance, O: CFrame, pts: { Vector2 }, width: number, y: number, color: string, _edge: string?)
	for i = 1, #pts - 1 do
		Signs.Strip(par, O, pts[i].X, pts[i].Y, pts[i + 1].X, pts[i + 1].Y, width, y, color)
	end
end

----------------------------------------------------------------------------
-- SNIPE ZONE (subtle: faint green glow disc on the ledge area + thin ring)
----------------------------------------------------------------------------
function Signs.SnipeZone(par: Instance, O: CFrame, plotIndex: number, pos: Vector3, radius: number)
	local base = O * CN(pos.X, pos.Y, pos.Z)
	VCyl(par, 0.06, radius * 2, base * CN(0, 0.14, 0), "8dff6a", M.Neon, { shadow = false, transparency = 0.7, name = "SnipeZone" })
	-- thin dashed rim
	local n = 24
	local seg = (math.pi * 2 * radius / n) * 0.6
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local p = V3(pos.X + math.cos(a) * radius, pos.Y + 0.16, pos.Z + math.sin(a) * radius)
		local t = V3(-math.sin(a), 0, math.cos(a))
		P(par, V3(0.35, 0.08, seg), O * CFrame.lookAt(p, p + t), "c8ffb0", M.Neon, { shadow = false, transparency = 0.25 })
	end
	Build.prompt(par, base * CN(0, 2.5, 0), "Snipe", plotIndex, "Snipe!", "Snipe Zone", nil, radius + 3)
end

----------------------------------------------------------------------------
-- TRAINING: white dashed ring + small studded wooden table (light-blue trim) in front of the shooter
----------------------------------------------------------------------------
function Signs.TrainZone(par: Instance, O: CFrame, plotIndex: number, pos: Vector3, radius: number, faceZ: number)
	local cx, cz, y = pos.X, pos.Z, pos.Y
	local n = 22
	local segLen = (math.pi * 2 * radius / n) * 0.55
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local p = V3(cx + math.cos(a) * radius, y + 0.2, cz + math.sin(a) * radius)
		local t = V3(-math.sin(a), 0, math.cos(a))
		P(par, V3(0.7, 0.1, segLen), O * CFrame.lookAt(p, p + t), "ffffff", M.Neon, { shadow = false, transparency = 0.05 })
	end
	local dir = if faceZ < cz then -1 else 1
	local f = O * CN(cx, y, cz) * (if dir < 0 then CFrame.identity else ANG(0, math.pi, 0))
	-- table (non-colliding so it never blocks the train teleport)
	local tbl = f * CN(0, 0, -3)
	P(par, V3(7, 0.7, 2.6), tbl * CN(0, 2.9, 0), Art.Wood.pale, M.Plastic, { studs = "all" })
	P(par, V3(7.2, 0.4, 0.4), tbl * CN(0, 2.9, -1.35), WOOD_DARK, M.Plastic, STUDS_NS)
	P(par, V3(7.2, 0.4, 0.4), tbl * CN(0, 2.9, 1.35), WOOD_DARK, M.Plastic, STUDS_NS)
	for _, sx in ipairs({ -3, 3 }) do
		P(par, V3(0.9, 2.55, 2), tbl * CN(sx, 1.28, 0), WOOD, M.Plastic, { shadow = false, studs = "all" })
	end
	P(par, V3(5, 0.5, 0.5), tbl * CN(0, 0.7, 0.5), WOOD_DARK, M.Plastic, STUDS_NS)
	-- ammo box and a few loose rounds
	P(par, V3(1.7, 0.9, 1.1), tbl * CN(2.3, 3.7, -0.68), "59683f", M.Plastic, STUDS_NS)
	P(par, V3(1.8, 0.25, 1.2), tbl * CN(2.3, 4.2, -0.68), "77874f", M.Plastic, STUDS_NS)
	for k = 0, 2 do
		P(par, V3(0.25, 0.7, 0.25), tbl * CN(-2.6 + k * 0.5, 3.6, -0.5 - (k % 2) * 0.4), "dba640", M.Plastic, STUDS_NS)
	end
	Build.prompt(par, O * CN(cx, y + 2.5, cz), "Train", plotIndex, "Train!", "Training", nil, radius + 4)
end

-- small studded pedestal the dummy stands on; returns the top height above ground
function Signs.DummyPedestal(par: Instance, cf: CFrame): number
	studs(V3(5.6, 0.6, 5.6), cf * CN(0, 0.3, 0), Art.Stone.dark, par, true)
	studs(V3(4.6, 0.6, 4.6), cf * CN(0, 0.9, 0), Art.Stone.light, par, true)
	return 1.2
end

-- (v2) "+N PER SHOT" world tag -- v3 shows it in the HUD; kept as an invisible no-op holder
function Signs.PerShot(par: Instance, O: CFrame, dummyPos: Vector3): TextLabel
	local holder = P(par, V3(1, 1, 1), O * CN(dummyPos.X, dummyPos.Y + 10.5, dummyPos.Z), "ffffff", M.SmoothPlastic, { transparency = 1, shadow = false, name = "PerShotTag" })
	local bb = Build.billboard(holder, 9, 2.2, Vector3.zero, 110)
	bb.Enabled = false
	return label(bb, "", "ff5a5a", 0, 0, 1, 1, 3)
end

----------------------------------------------------------------------------
-- UPGRADE SIGN (sign_upgrade_storm_sun_closeup.png): chunky studded dark-wood frame, orange/gold studded
-- panel, line 1 white caps "WOOD >", line 2 green caps "STRAW", big rounded price button (green when
-- affordable, red when not, grey MAX).
----------------------------------------------------------------------------
export type ButtonSign = {
	line1: TextLabel,
	line2: TextLabel,
	button: Frame,
	price: TextLabel,
	prompt: ClickDetector, -- v9c: the clickable sign (was a ProximityPrompt)
	afford: boolean,
	maxed: boolean,
	-- v2 compatibility
	title: TextLabel,
	-- v8: both readable faces (front + back), see upgradeSign
	faces: { any }?,
}

local function paw(parent: Instance, pos: UDim2, size: UDim2): Frame
	local holder = Build.make("Frame", { BackgroundTransparency = 1, Position = pos, Size = size }, parent)
	Build.make("UIAspectRatioConstraint", { AspectRatio = 1 }, holder)
	local blue, rim = "2f8cff", "0d2a66"
	local function dot(x: number, y: number, w: number, h: number)
		Build.frame(holder, blue, UDim2.fromScale(x, y), UDim2.fromScale(w, h), 0.5, 2, rim)
	end
	dot(0.22, 0.45, 0.56, 0.46)
	dot(0.02, 0.28, 0.22, 0.26)
	dot(0.25, 0.04, 0.22, 0.28)
	dot(0.53, 0.04, 0.22, 0.28)
	dot(0.76, 0.28, 0.22, 0.26)
	return holder
end

-- one readable face of an upgrade sign: gradient, two text lines (+ paws), price button
type SignFace = { line1: TextLabel, line2: TextLabel, button: Frame, price: TextLabel }
local function signFace(panel: BasePart, face: Enum.NormalId, withPaws: boolean): SignFace
	local gui = Build.surfaceGui(panel, face, 50)
	gui.Name = if face == Enum.NormalId.Back then "SignGuiBack" else "SignGuiFront"
	gui.LightInfluence = 1
	local grad = Build.frame(gui, "ffffff", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 0)
	grad.BackgroundTransparency = 0.55
	Build.make("UIGradient", {
		Color = ColorSequence.new(hex("ffd24a"), hex("e07a10")),
		Rotation = 90,
	}, grad)
	local tx = if withPaws then 0.2 else 0.06
	local tw = 1 - tx - 0.06
	local line1 = label(gui, "", "ffffff", tx, 0.06, tw, 0.25, 4)
	local line2 = label(gui, "", GREEN_TXT, tx, 0.31, tw, 0.25, 4)
	line1.RichText = true
	line2.RichText = true
	if withPaws then
		paw(gui, UDim2.fromScale(0.05, 0.07), UDim2.fromScale(0.15, 0.23))
		paw(gui, UDim2.fromScale(0.05, 0.32), UDim2.fromScale(0.15, 0.23))
	end
	local button = Build.frame(gui, RED_BTN, UDim2.fromScale(0.16, 0.6), UDim2.fromScale(0.68, 0.33), 0.35, 4, "2a0d0d")
	local shine = Build.frame(button, "ffffff", UDim2.fromScale(0.06, 0.08), UDim2.fromScale(0.88, 0.28), 0.5)
	shine.BackgroundTransparency = 0.75
	local price = label(button, "", "ffffff", 0.06, 0.1, 0.88, 0.8, 4)
	return { line1 = line1, line2 = line2, button = button, price = price }
end

-- C: ground cframe, front (-Z of C) faces the main viewer. w x h = inner panel size.
-- v8: DOUBLE-SIDED: the same text on the panel's Front face (readable from C's -Z side) and Back face (readable
-- from C's +Z side); Roblox draws each face's SurfaceGui unmirrored from outside that face. ButtonSign keeps its
-- v3 fields (= the front face); every setter below updates both faces (sign.faces).
local SIGN_CLICK_DIST = 40 -- v9c: click/tap range for the upgrade signs (ClickDetector)
local function upgradeSign(par: Instance, C: CFrame, plotIndex: number, action: string, objectText: string, w: number, h: number, withPaws: boolean): ButtonSign
	-- v8: panel raised (bottom 3 studs up) so the back face still reads over the pen's front fence (3.8 high) from the spawn
	local base = 3
	local top = base + h
	-- posts + beams (chunky, studded on every face)
	for _, sx in ipairs({ -w / 2 - 0.7, w / 2 + 0.7 }) do
		studs(V3(1.4, top + 1.6, 1.4), C * CN(sx, (top + 1.6) / 2, 0), WOOD_DARK, par, true)
	end
	studs(V3(w + 2.8, 1.2, 1.2), C * CN(0, top + 0.6, 0), WOOD_DARK, par)
	studs(V3(w + 2.8, 1.2, 1.2), C * CN(0, base - 0.6, 0), WOOD_DARK, par)
	-- stone feet and a small tiled roof
	Look.BoardRoof(par, C, w + 2.4, top + 1.6, 2.8)
	-- inner orange/gold panel (studs show through the transparent gui)
	local panel = P(par, V3(w, h, 0.6), C * CN(0, base + h / 2, 0), "f2a01e", M.Plastic, { collide = true, studs = "all", name = "SignPanel_" .. action })
	local front = signFace(panel, Enum.NormalId.Front, withPaws)
	local back = signFace(panel, Enum.NormalId.Back, withPaws)
	-- v9c (user: "make the signs a green button on the sign and remove the floating press E ui"): no
	-- ProximityPrompt; the sign itself is CLICKED / TAPPED (ClickDetector on the panel, read by the client like a
	-- prompt: attributes Action + PlotIndex). The green button on each face is the call to action.
	local pr = Instance.new("ClickDetector")
	pr.Name = "SignClick_" .. action
	pr.MaxActivationDistance = SIGN_CLICK_DIST
	pr:SetAttribute("Action", action)
	pr:SetAttribute("PlotIndex", plotIndex)
	pr:SetAttribute("ObjectText", objectText)
	pr.Parent = panel
	-- ClickDetectors are found by the mouse raycast, which skips CanQuery = false parts (Build.part default)
	panel.CanQuery = true
	return {
		line1 = front.line1,
		line2 = front.line2,
		button = front.button,
		price = front.price,
		prompt = pr,
		afford = false,
		maxed = false,
		title = front.line1,
		faces = { front, back },
	}
end

local function eachFace(sign: ButtonSign): { SignFace }
	local f = (sign :: any).faces
	if type(f) == "table" then
		return f
	end
	return { { line1 = sign.line1, line2 = sign.line2, button = sign.button, price = sign.price } }
end

local function setLines(sign: ButtonSign, l1: string, l2: string)
	for _, f in ipairs(eachFace(sign)) do
		f.line1.Text = l1
		f.line2.Text = l2
	end
end

local function paint(sign: ButtonSign)
	-- v9c: GREEN when the player can afford it, RED when not, grey when maxed
	local col = if sign.maxed then GREY_BTN elseif sign.afford then GREEN_BTN else RED_BTN
	for _, f in ipairs(eachFace(sign)) do
		f.button.BackgroundColor3 = hex(col)
		local st = f.button:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = Build.shade(col, -0.7)
		end
	end
end

local function setButton(sign: ButtonSign, enabled: boolean, text: string)
	for _, f in ipairs(eachFace(sign)) do
		f.price.Text = text
	end
	sign.maxed = not enabled
	sign.prompt.MaxActivationDistance = if enabled then SIGN_CLICK_DIST else 0
	paint(sign)
end

-- affordability from the server (PlotService.SetSignAfford)
function Signs.SetAfford(sign: ButtonSign?, afford: boolean)
	if not sign then
		return
	end
	sign.afford = afford == true
	paint(sign)
end

local function costText(n: any): string
	local v = tonumber(n) or 0
	if v <= 0 then
		return "FREE"
	end
	return "$" .. Config.Format(v)
end

-- DUMMY sign ("BUY A DUMMY >" / "WOOD" on the very first one)
function Signs.DummySign(par: Instance, C: CFrame, plotIndex: number): ButtonSign
	return upgradeSign(par, C, plotIndex, "BuyDummySign", "Training Dummy", 8, 5, false)
end

function Signs.SetDummySign(sign: ButtonSign?, d: number)
	if not sign then
		return
	end
	local list = Config.Dummies or {}
	local cur = list[d]
	local nxt = list[d + 1]
	local curName = string.upper(tostring(cur and cur.name or "?"))
	if nxt then
		setLines(sign, curName .. " &gt;", string.upper(tostring(nxt.name or "?")))
		setButton(sign, true, costText(nxt.cost))
	else
		setLines(sign, curName, "MAXED!")
		setButton(sign, false, "MAX")
	end
end

-- tutorial override: "BUY A DUMMY >" / "WOOD" with a "$1"-style button
function Signs.SetDummyTutorial(sign: ButtonSign?, price: string?)
	if not sign then
		return
	end
	local list = Config.Dummies or {}
	setLines(sign, "BUY A DUMMY &gt;", string.upper(tostring(list[1] and list[1].name or "WOOD")))
	setButton(sign, true, price or "$1")
end

-- CAPACITY sign (blue paws, "8 >" / "10")
function Signs.CapSign(par: Instance, C: CFrame, plotIndex: number): ButtonSign
	return upgradeSign(par, C, plotIndex, "BuyCapSign", "Pen Capacity", 8, 5, true)
end

local function capEntry(e: any): (number?, number?)
	if type(e) ~= "table" then
		return nil, nil
	end
	return tonumber(e[1] or e.cap or e.slots), tonumber(e[2] or e.cost or e.price)
end

function Signs.NextCap(cap: number): (number?, number?)
	local best, bestCost = nil, nil
	for _, e in ipairs(Config.Caps or {}) do
		local c, cost = capEntry(e)
		if c and c > cap and (best == nil or c < best) then
			best, bestCost = c, cost
		end
	end
	return best, bestCost
end

function Signs.CapLevel(cap: number): number
	local lv = 1
	for _, e in ipairs(Config.Caps or {}) do
		local c = capEntry(e)
		if c and c <= cap and c > (tonumber(Config.StartCap) or 8) then
			lv += 1
		end
	end
	return lv
end

function Signs.SetCapSign(sign: ButtonSign?, cap: number)
	if not sign then
		return
	end
	local nxt, cost = Signs.NextCap(cap)
	if nxt then
		setLines(sign, tostring(cap) .. " &gt;", tostring(nxt))
		setButton(sign, true, costText(cost))
	else
		setLines(sign, tostring(cap), "MAXED!")
		setButton(sign, false, "MAX")
	end
end

-- (v2) 2X TRAIN poster: removed in v3 (the HUD has the purple 2X button). Kept as a no-op.
function Signs.Train2xSign(_par: Instance, _C: CFrame, _plotIndex: number) end

----------------------------------------------------------------------------
-- blocky R6-style NPC from parts. C = ground cframe at the feet, faces -Z.
-- col = { head, torso, arms, legs, hat?, hair? }
----------------------------------------------------------------------------
local lastNpcHead: BasePart? = nil -- head of the NPC built last (BountyHunter adorns its name billboard to it)
function Signs.Npc(par: Instance, C: CFrame, col: { [string]: string }, name: string?): Model
	local m = Instance.new("Model")
	m.Name = name or "NPC"
	P(m, V3(1, 2, 1), C * CN(-0.5, 1, 0), col.legs, M.Plastic, STUDS_COLLIDE)
	P(m, V3(1, 2, 1), C * CN(0.5, 1, 0), col.legs, M.Plastic, STUDS_COLLIDE)
	P(m, V3(2, 2, 1), C * CN(0, 3, 0), col.torso, M.Plastic, STUDS_COLLIDE)
	P(m, V3(1, 2, 1), C * CN(-1.5, 3, 0), col.arms, M.Plastic, STUDS_NS)
	P(m, V3(1, 2, 1), C * CN(1.5, 3, 0), col.arms, M.Plastic, STUDS_NS)
	-- head: studded except the Front face, which carries the face decal
	local head = P(m, V3(1.25, 1.2, 1.2), C * CN(0, 4.6, 0), col.head, M.Plastic, { shadow = false, name = "Head", studs = "all" })
	head.FrontSurface = Enum.SurfaceType.Smooth
	lastNpcHead = head
	local face = Instance.new("Decal")
	face.Face = Enum.NormalId.Front
	face.Texture = "rbxasset://textures/face.png"
	face.Parent = head
	if col.hair then
		P(m, V3(1.35, 0.45, 1.3), C * CN(0, 5.25, 0.02), col.hair, M.Plastic, STUDS_NS)
		P(m, V3(1.35, 0.9, 0.3), C * CN(0, 4.8, 0.62), col.hair, M.Plastic, STUDS_NS)
	end
	if col.hat then
		P(m, V3(2.1, 0.2, 2.1), C * CN(0, 5.25, 0), col.hat, M.Plastic, STUDS_NS)
		P(m, V3(1.3, 0.75, 1.3), C * CN(0, 5.7, 0), col.hat, M.Plastic, STUDS_NS)
	end
	m.Parent = par
	return m
end

----------------------------------------------------------------------------
-- STALL (wooden, studded, striped awning). C = ground centre; front (-Z) faces the customers.
----------------------------------------------------------------------------
local function stall(f: Instance, C: CFrame, a: string, b: string, w: number, d: number)
	local W = Art.Wood
	-- stone foot + plank floor
	studs(V3(w + 1.6, 0.45, d + 1.6), C * CN(0, 0.22, 0), Art.Stone.dark, f, true)
	studs(V3(w + 0.8, 0.5, d + 0.8), C * CN(0, 0.36, 0), W.light, f, true)
	-- back wall: three boards in different tones; sides are half high, so the stall reads as open
	for k, col in ipairs({ W.mid, W.light, W.mid }) do
		studs(V3(w - 0.4, 2.66, if k == 2 then 0.7 else 0.9), C * CN(0, 0.6 + (k - 0.5) * 2.66, d / 2 - 0.4), col, f, true)
	end
	for _, s in ipairs({ -1, 1 }) do
		studs(V3(0.7, 3.4, d - 1), C * CN(s * (w / 2 - 0.4), 2.3, 0.1), W.mid, f, true)
		studs(V3(1, 0.5, d - 0.6), C * CN(s * (w / 2 - 0.4), 4.1, 0.1), W.pale, f)
		studs(V3(0.8, 0.8, d), C * CN(s * (w / 2), 8.3, 0), W.dark, f)
		for _, z in ipairs({ -d / 2, d / 2 }) do
			studs(V3(1.1, 9, 1.1), C * CN(s * w / 2, 4.5, z), W.dark, f, true)
		end
		studs(V3(1.8, 1, 1.8), C * CN(s * w / 2, 0.75, -d / 2), Art.Stone.mid, f)
		-- short brace under the front beam
		studs(V3(1.7, 0.6, 0.6), C * CN(s * (w / 2 - 1.1), 7.3, -d / 2) * ANG(0, 0, s * -0.7), W.mid, f)
		Look.Lantern(f, C * CN(s * (w / 2 - 0.2), 7.6, -d / 2 - 0.95), 0.85)
	end
	studs(V3(w + 1.8, 0.9, 0.9), C * CN(0, 8.4, -d / 2), W.dark, f)
	-- counter: panel, two battens, thick top
	studs(V3(w - 1, 3, 1.5), C * CN(0, 2.1, -d / 2 + 1), W.light, f, true)
	for _, x in ipairs({ -w / 4, w / 4 }) do
		studs(V3(0.7, 2.9, 0.4), C * CN(x, 2.1, -d / 2 + 0.2), W.dark, f)
	end
	studs(V3(w - 0.3, 0.6, 2.4), C * CN(0, 3.8, -d / 2 + 0.95), W.pale, f, true)
	-- striped cloth: thick stripes sloping to the front, a hanging edge, a ridge log behind
	-- (PlotService.ambTagAwning finds them by height > 8.5 / hanging edge 1 high and < 0.5 deep)
	local n = 7
	local sw = (w + 2) / n
	local tilt = math.rad(-18)
	for k = 1, n do
		local x = -(w + 2) / 2 + (k - 0.5) * sw
		local col = if k % 2 == 1 then a else b
		local cf = C * CN(x, 9.8, 0.2) * ANG(tilt, 0, 0)
		P(f, V3(sw, if k % 2 == 1 then 0.95 else 0.8, d + 2.4), cf, col, M.Plastic, { studs = "all" })
		P(f, V3(sw - 0.1, 1, 0.45), cf * CN(0, -0.75, -(d + 2.4) / 2 + 0.2), if k % 2 == 1 then Build.shade(a, -0.18) else Build.shade(b, -0.1), M.Plastic, STUDS_NS)
	end
	studs(V3(w + 3, 0.9, 1.2), C * CN(0, 11.55, d / 2 + 0.9), W.dark, f)
	for _, s in ipairs({ -1, 1 }) do
		studs(V3(0.7, 1.5, 1.5), C * CN(s * (w / 2 + 1.5), 11.75, d / 2 + 0.9), W.pale, f)
	end
end

-- horizontal rifle; cf = rifle centre, barrel along cf's +X
local function rifle(f: Instance, cf: CFrame, col: any)
	P(f, V3(1.4, 0.6, 0.35), cf * CN(-1.6, -0.1, 0), "6b4226", M.Plastic, STUDS_NS)
	P(f, V3(1.9, 0.5, 0.4), cf, col, M.Plastic, STUDS_NS)
	P(f, V3(1.8, 0.22, 0.22), cf * CN(1.8, 0.08, 0), "2a2f3a", M.Plastic, STUDS_NS)
	P(f, V3(1, 0.3, 0.3), cf * CN(0.1, 0.4, 0), "16161d", M.Plastic, STUDS_NS)
end

local function gunColor(k: number, fallback: string): any
	local g = Config.Guns and Config.Guns[k]
	if type(g) == "table" and (typeof(g.color) == "Color3" or type(g.color) == "string") then
		return g.color
	end
	return fallback
end

local function bigText(holder: BasePart, text: string, color: string, w: number, h: number, yOff: number)
	local bb = Build.billboard(holder, w, h, V3(0, yOff, 0), 220)
	local l = label(bb, text, color, 0, 0, 1, 1, 5)
	local st = l:FindFirstChildOfClass("UIStroke")
	if st then
		st.Color = hex("1a0f0a")
	end
	return bb
end

-- GUN SHOP stall: green/white awning, rifles on shelves, shopkeeper behind the counter, "Gun Shop" text.
function Signs.GunShop(par: Instance, C: CFrame, plotIndex: number): BasePart
	local f = Instance.new("Folder")
	f.Name = "GunShop"
	local w, d = 12, 8
	stall(f, C, "3a9e4c", "efe8d8", w, d)
	Look.Barrel(f, C * CN(-7.3, 0, -2.6), 1)
	P(f, V3(0.4, 2.6, 0.4), C * CN(-7.5, 3, -2.5) * ANG(0, 0, 0.12), WOOD_DARK, M.Plastic, STUDS_NS)
	P(f, V3(0.3, 2.2, 0.3), C * CN(-7, 2.9, -2.8) * ANG(0, 0, -0.1), "2a2f3a", M.Plastic, STUDS_NS)
	-- two shelves on the back wall with rifles
	local cols = { "3aa0ff", "33dd66", "ffc21a", "ff66cc", "66ffee", "7a3cff" }
	local k = 0
	for row = 0, 1 do
		local y = 5 + row * 2.3
		studs(V3(w - 2, 0.4, 1.2), C * CN(0, y - 0.6, d / 2 - 1.2), WOOD_DARK, f)
		for c = -1, 1 do
			k += 1
			rifle(f, C * CN(c * 3.3, y, d / 2 - 1.2) * ANG(0, math.pi, 0), gunColor(k + row * 2, cols[k]))
		end
	end
	-- shopkeeper behind the counter (faces the customers)
	Signs.Npc(f, C * CN(-1.5, 0.6, 1), { head = "f5cd9b", torso = "7a2f22", arms = "7a2f22", legs = "3b2a22", hat = "4a3020" }, "Shopkeeper")
	rifle(f, C * CN(2.5, 4.35, -d / 2 + 1) * ANG(0, math.pi + 0.3, 0), gunColor(4, "ffc21a"))
	local holder = Build.anchor(f, "SignHolder", C * CN(0, 12, 0))
	bigText(holder, "Gun Shop", "ffffff", 16, 4, 1.5)
	Build.prompt(f, C * CN(0, 3, -d / 2 - 1.5), "Guns", plotIndex, "Open", "Gun Shop", nil, 12)
	f.Parent = par
	return holder
end

-- SELL stall: red/white awning, classic noob NPC, big red "SELL".
function Signs.SellBooth(par: Instance, C: CFrame, plotIndex: number): BasePart
	local f = Instance.new("Folder")
	f.Name = "SellBooth"
	local w, d = 10, 7
	stall(f, C, "cf3f39", "efe8d8", w, d)
	Look.Crate(f, C * CN(6.7, 0, -1.6), 1)
	Look.Skull(f, C * CN(6.7, 2.9, -1.7), 0.9)
	Look.Crate(f, C * CN(6.8, 0, 1.2), 1.1)
	-- money sack and coins on the counter
	P(f, V3(1.3, 1.2, 1), C * CN(3, 4.7, -d / 2 + 1), "b99763", M.Plastic, STUDS_NS)
	P(f, V3(0.6, 0.5, 0.5), C * CN(3, 5.5, -d / 2 + 1), "94733f", M.Plastic, STUDS_NS)
	P(f, V3(0.8, 0.5, 0.8), C * CN(1.8, 4.35, -d / 2 + 0.8), "f0bf3e", M.Plastic, STUDS_NS)
	Signs.Npc(f, C * CN(0, 0.6, 1), { head = "f5d23a", torso = "1e6fd9", arms = "f5d23a", legs = "4cb848" }, "Noob")
	local holder = Build.anchor(f, "SignHolder", C * CN(0, 12.5, 0))
	bigText(holder, "SELL", "ff3b3b", 11, 4.2, 1.5)
	Build.prompt(f, C * CN(0, 3, -d / 2 - 1.5), "Sell", plotIndex, "Sell", "Sell Monsters", nil, 12)
	f.Parent = par
	return holder
end

----------------------------------------------------------------------------
-- FREE chest (gold voxel). Returns { light, emitter, gui, glow }
----------------------------------------------------------------------------
function Signs.Chest(par: Instance, C: CFrame, plotIndex: number): any
	local f = Instance.new("Folder")
	f.Name = "Chest"
	local orange, gold, dark = "ffa41f", "ffd23a", "b8650c"
	local base = studs(V3(5.2, 2.6, 3.6), C * CN(0, 1.3, 0), orange, f, true)
	local lid = studs(V3(5.4, 1.5, 3.8), C * CN(0, 3.35, 0), gold, f, true)
	P(f, V3(5.5, 0.4, 3.9), C * CN(0, 2.65, 0), dark, M.Plastic, STUDS_NS)
	for _, x in ipairs({ -1.9, 1.9 }) do
		studs(V3(0.5, 4.16, 3.9), C * CN(x, 2.08, 0), dark, f) -- pokes 0.06 above the lid (no coplanar tops)
	end
	P(f, V3(1.2, 1.3, 0.3), C * CN(0, 2.65, -1.95), gold, M.Plastic, { reflectance = 0.15, studs = "all" })
	P(f, V3(0.3, 0.5, 0.1), C * CN(0, 2.55, -2.12), "1d1d24", M.Plastic, STUDS_NS)
	-- glow strip: studded Plastic, switched to Neon while the chest is ready (PlotService.SetChestReady)
	local glow = P(f, V3(4.4, 0.25, 0.25), C * CN(0, 2.9, -1.85), "fff3a0", M.Plastic, STUDS_NS)
	local lightObj = Build.make("PointLight", { Color = hex("ffd23f"), Range = 14, Brightness = 2, Shadows = false, Enabled = false }, base)
	local emitter = Build.make("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(hex("fff3a0"), hex("ffc21a")),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new(0.1),
		Lifetime = NumberRange.new(0.8, 1.4),
		Rate = 12,
		Speed = NumberRange.new(1.5, 3),
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = V3(0, 2, 0),
		Enabled = false,
	}, lid)
	local top = Build.billboard(lid, 7.5, 1.5, V3(0, 3.1, 0), 140)
	label(top, "DAILY CHEST", "ffd23f", 0, 0, 1, 1, 3)
	local gui = Build.billboard(lid, 5.5, 0.8, V3(0, 2, 0), 140)
	gui.Enabled = false
	local status = label(gui, "Ready to claim!", "fff3a0", 0, 0, 1, 1, 2)
	Build.prompt(f, C * CN(0, 2.5, -3), "Chest", plotIndex, "Open", "Daily Chest")
	-- loose coins beside the chest (outside its folder: the chest bobs, these do not)
	for _, e in ipairs({ { 3.4, -0.9, 0.9, 0.5 }, { 3.9, 0.3, 0.8, 0.9 }, { -3.5, -0.6, 0.8, 0.4 } }) do
		P(par, V3(e[3], e[4], e[3]), C * CN(e[1], e[4] / 2 + 0.1, e[2]), "f0bf3e", M.Plastic, STUDS_NS)
	end
	f.Parent = par
	return { light = lightObj, emitter = emitter, gui = gui, glow = glow, status = status }
end

----------------------------------------------------------------------------
-- BOUNTY HUNTER (dark clothes, yellow "Monster Hunter" name + small subtitle). v7: ONE shared hunter on the
-- ledge between plots 3 and 4, built with plotIndex = 0 (prompt PlotIndex 0 = shared, any player may use it).
----------------------------------------------------------------------------
function Signs.BountyHunter(par: Instance, C: CFrame, plotIndex: number)
	local m = Signs.Npc(par, C, { head = "f5cd9b", torso = "1d1d24", arms = "1d1d24", legs = "16161d", hair = "16161d" }, "BountyHunter")
	-- long dark coat tails
	P(m, V3(2.1, 1.4, 1.1), C * CN(0, 1.5, 0.02), "26262e", M.Plastic, STUDS_NS)
	local head = (lastNpcHead or m:FindFirstChild("Head")) :: BasePart
	local bb = Build.billboard(head, 9, 2, V3(0, 2.6, 0), 120)
	label(bb, "Monster Hunter", "ffd23f", 0, 0, 1, 0.62, 3)
	label(bb, "Daily quests & rewards", "ffffff", 0.08, 0.62, 0.84, 0.36, 2)
	Build.prompt(par, C * CN(0, 3, -2), "Quests", plotIndex, "Talk", "Monster Hunter", nil, 12)
end

----------------------------------------------------------------------------
-- LEADERBOARD: tall dark-navy board, gold header, 10 rank rows. C = ground centre, front faces -Z.
----------------------------------------------------------------------------
export type Board = { rows: { { name: TextLabel, value: TextLabel, sub: TextLabel } }, title: TextLabel }

local ROWS = 10
-- optional scale (v7: one shared, 1.5x set on the back cliff); the GUI keeps its pixel layout (PixelsPerStud / scale)
function Signs.Leaderboard(par: Instance, C: CFrame, title: string, headCol: string, valueCol: string, scale: number?): Board
	local sc = math.max(0.25, tonumber(scale) or 1)
	local w, h = 10 * sc, 15 * sc
	local post = 0.8 * sc
	for _, sx in ipairs({ -w / 2 - post / 2, w / 2 + post / 2 }) do
		studs(V3(post, h + 2.4 * sc, post), C * CN(sx, (h + 2.4 * sc) / 2, 0.2 * sc), "1a1f38", par, true)
		studs(V3(post * 1.9, 1.6 * sc, post * 2.2), C * CN(sx, 0.8 * sc, 0.2 * sc), Art.Stone.dark, par)
		studs(V3(post * 1.5, 0.7 * sc, post * 1.5), C * CN(sx, h + 2.6 * sc, 0.2 * sc), Art.Wood.pale, par)
	end
	-- carved head beam in the board's colour + a low tiled roof
	studs(V3(w + 1.6 * sc, 1.1 * sc, 1.5 * sc), C * CN(0, h + 2.6 * sc, 0.25 * sc), WOOD_DARK, par)
	studs(V3(w * 0.7, 0.7 * sc, 1.7 * sc), C * CN(0, h + 2.6 * sc, 0.25 * sc), headCol, par)
	studs(V3(w + 3 * sc, 0.6 * sc, 3 * sc), C * CN(0, h + 3.4 * sc, 0.4 * sc), Look.Roof.mid, par)
	studs(V3(w + 1.8 * sc, 0.6 * sc, 1.7 * sc), C * CN(0, h + 3.9 * sc, 0.4 * sc), Look.Roof.light, par)
	local board = P(par, V3(w, h, 0.8 * sc), C * CN(0, 2 * sc + h / 2, 0.2 * sc), "141a33", M.Plastic, { collide = true, studs = "all", name = "LeaderboardPanel" })
	local gui = Build.surfaceGui(board, Enum.NormalId.Front, 30 / sc)
	gui.LightInfluence = 1
	local bg = Build.frame(gui, "1b2347", UDim2.fromScale(0.025, 0.015), UDim2.fromScale(0.95, 0.97), 0.03, 5, headCol)
	local head = Build.frame(bg, headCol, UDim2.fromScale(0.04, 0.015), UDim2.fromScale(0.92, 0.1), 0.25, 3, "0c0f1f")
	local titleLbl = label(head, title, "ffffff", 0.04, 0.1, 0.92, 0.8, 4)
	local rows = {}
	local medal = { "ffd23a", "d9e2ec", "e08a3c" }
	for i = 1, ROWS do
		local y = 0.135 + (i - 1) * 0.085
		local row = Build.frame(bg, if i % 2 == 1 then "232d5a" else "1e2750", UDim2.fromScale(0.04, y), UDim2.fromScale(0.92, 0.075), 0.3)
		label(row, "#" .. i, medal[i] or "aab4d4", 0.02, 0.12, 0.14, 0.76, 2)
		local nm = label(row, "---", "ffffff", 0.17, 0.12, 0.48, 0.76, 2)
		nm.TextXAlignment = Enum.TextXAlignment.Left
		local sub = label(row, "", "ffd23f", 0.17, 0.58, 0.48, 0.4, 1)
		sub.TextXAlignment = Enum.TextXAlignment.Left
		local val = label(row, "", valueCol, 0.64, 0.12, 0.34, 0.76, 2)
		val.TextXAlignment = Enum.TextXAlignment.Right
		rows[i] = { name = nm, value = val, sub = sub }
	end
	return { rows = rows, title = titleLbl }
end

local function escRich(t: string): string
	return (t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub("\"", "&quot;"):gsub("'", "&apos;"))
end

function Signs.SetBoard(board: Board?, list: { any }?)
	if not board then
		return
	end
	local l = list or {}
	for i, row in ipairs(board.rows) do
		local e = l[i]
		local sub = if type(e) == "table" and e.sub ~= nil and tostring(e.sub) ~= "" then tostring(e.sub) else nil
		if type(e) == "table" then
			local nameText = tostring(e.name or e[1] or "?")
			-- v11: optional player tag (Config.Tags id) drawn in its colour before the name
			local tdef = if type(e.tag) == "string" and Config.TagById then Config.TagById[e.tag] else nil
			if tdef then
				local c = tdef.chat or (tdef.colors and tdef.colors[1]) or Color3.new(1, 1, 1)
				row.name.RichText = true
				row.name.Text = string.format('<font color="#%02X%02X%02X">[%s]</font> %s', math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5),
					math.floor(c.B * 255 + 0.5), escRich(tostring(tdef.text or e.tag)), escRich(nameText))
			else
				row.name.RichText = false
				row.name.Text = nameText
			end
			local v = e.text or e.value or e[2] or ""
			row.value.Text = if type(v) == "number" then Config.Format(v) else tostring(v)
		else
			row.name.RichText = false
			row.name.Text = "---"
			row.value.Text = ""
		end
		-- optional small yellow sub line (catch name on the luck board): name moves to the upper half
		row.sub.Text = sub or ""
		row.name.Size = UDim2.fromScale(0.48, if sub then 0.5 else 0.76)
		row.name.Position = UDim2.fromScale(0.17, if sub then 0.06 else 0.12)
	end
end

----------------------------------------------------------------------------
-- PLAYER BILLBOARD: name, circular avatar head-shot with a green ring, big green "$X/s (x2)"
----------------------------------------------------------------------------
export type PlayerBoard = { gui: BillboardGui, name: TextLabel, image: ImageLabel, income: TextLabel }

function Signs.PlayerBillboard(holder: BasePart): PlayerBoard
	local gui = Build.billboard(holder, 16, 15, Vector3.zero, 600)
	gui.Name = "PlayerBillboard"
	gui.Enabled = false
	local name = label(gui, "", "ffffff", 0.1, 0, 0.8, 0.12, 3)
	local ring = Build.frame(gui, "2a3a2a", UDim2.fromScale(0.5, 0.14), UDim2.fromScale(0.58, 0.58), 0.5, 6, "3fe03f")
	ring.AnchorPoint = Vector2.new(0.5, 0)
	Build.make("UIAspectRatioConstraint", { AspectRatio = 1 }, ring)
	local image = Build.make("ImageLabel", {
		BackgroundColor3 = hex("9fd8ff"),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Image = "",
		ScaleType = Enum.ScaleType.Crop,
	}, ring)
	Build.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, image)
	local income = label(gui, "", GREEN_TXT, 0, 0.74, 1, 0.24, 5)
	local st = income:FindFirstChildOfClass("UIStroke")
	if st then
		st.Color = hex("0d1a0d")
	end
	return { gui = gui, name = name, image = image, income = income }
end

return Signs
