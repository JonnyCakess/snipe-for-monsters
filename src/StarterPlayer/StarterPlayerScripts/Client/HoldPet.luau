-- Snipe for Monsters :: a player holds one of their monsters in both hands to show it (v20, drawing only).
-- WHAT is held is decided by the server (Server/HoldService): attribute SFM_Hold = "id:species:size:mutation" on the Player.
-- Every client builds, welds and poses it for itself, for every player that is close enough; nothing else is sent.
--
-- The monster hangs on the chest part with one explicit Weld (C0), its own parts hang on its Root the same way: no loops, no
-- collisions, no mass. Because it cannot move against the chest, the arm pose is one constant set of joint Transforms, written
-- in PreSimulation after the Animator (Motor6D or AnimationConstraint, R15 or R6; C0 / C1 are never touched). Normal, Big and
-- Large are held in front of the chest, Huge and up are heaved over the head. If the arm joints are not found the monster
-- simply floats in front of the chest.
-- Nothing runs while nobody holds anything: the frame connection exists only from the first pick-up to the last put-away.
-- H (or gamepad Y) puts it away, H again takes the last one out.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local MonsterBuilder = require(Shared:WaitForChild("MonsterBuilder"))
local Client = script.Parent
local function optional(parent: Instance, name: string): any
	local ok, m = pcall(function()
		return require(parent:WaitForChild(name, 10) :: any)
	end)
	return if ok and type(m) == "table" then m else nil
end
local MM = optional(Shared, "MonsterMeshes")
local FxTier = optional(Client, "FxTier")
local Effects = optional(Client, "Effects")
local UI = optional(Client, "UI")
local Rig: any = nil -- (Client/CreatureRig)
local Motion: any = nil -- (Client/MonsterMotion; without it the monster hangs still)
pcall(function()
	Motion = require(Client:FindFirstChild("MonsterMotion") :: ModuleScript)
	Rig = require(Client:FindFirstChild("CreatureRig") :: ModuleScript)
end)

local HoldPet = {}
HoldPet.ATTR = "SFM_Hold"

local rad, sin = math.rad, math.sin
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local ID = CFrame.new()
local X = V3(1, 0, 0)

-- longest side in studs per size (Config.Sizes: Normal .. Titanic)
local STUDS = { 2.9, 3.2, 3.5, 3.8, 4.1, 4.4, 4.7, 5 }
local OVERHEAD = 4 -- from this size on (Huge) it is carried over the head
local DIST = { FULL = 130, LITE = 90, OFF = 55 } -- studs from the camera
local FAR_DIST = 55 -- low-triangle version beyond this
local TAG_DIST = 75
local SLACK = 1.12
local ARMS_T, POP_T, HEAVE_T, AWAY_T = 0.18, 0.3, 0.4, 0.2

local me = Players.LocalPlayer
local sessions: { [Player]: any } = {}
local leaving: { any } = {} -- put-away animations still running
local want: { [Player]: string } = {}
local conns: { [Player]: { any } } = {}
local stepConn: any = nil
local lookT = 0
local lastId: number? = nil -- our own last one, for the H key
local step: (number) -> ()

local function tier(): string
	return FxTier and FxTier.Get() or "FULL"
end

local function parse(v: any): any
	if type(v) ~= "string" then
		return nil
	end
	local id, s, z, m, b = string.match(v, "^(%d+):(%d+):(%d+):(%d+):?(%d*)$")
	local sp = tonumber(s) :: any
	if not id or not Config.Species[sp] then
		return nil
	end
	return { id = tonumber(id), s = sp, z = math.clamp(tonumber(z) :: any, 1, #Config.Sizes), m = math.clamp(tonumber(m) :: any, 1, #Config.Mutations),
		b = tonumber(b) }
end

----------------------------------------------------------------------------
-- arms: joints by the two parts they connect (names differ between Motor6D and the Avatar Joint Upgrade)
----------------------------------------------------------------------------
local PAIR = {
	["UpperTorso>RightUpperArm"] = "RS", ["RightUpperArm>RightLowerArm"] = "RE", ["RightLowerArm>RightHand"] = "RW",
	["UpperTorso>LeftUpperArm"] = "LS", ["LeftUpperArm>LeftLowerArm"] = "LE", ["LeftLowerArm>LeftHand"] = "LW",
	["Torso>Right Arm"] = "RS", ["Torso>Left Arm"] = "LS", ["UpperTorso>Head"] = "Neck", ["Torso>Head"] = "Neck",
}

local function getArms(char: Model): any
	local J: { [string]: any } = {}
	for _, d in ipairs(char:GetDescendants()) do
		local p0, p1, c0, c1
		if d:IsA("Motor6D") then
			p0, p1, c0, c1 = d.Part0, d.Part1, d.C0, d.C1
		elseif d.ClassName == "AnimationConstraint" then
			local a0, a1 = (d :: any).Attachment0, (d :: any).Attachment1
			if a0 and a1 then
				p0, p1, c0, c1 = a0.Parent, a1.Parent, a0.CFrame, a1.CFrame
			end
		end
		local key = p0 and p1 and PAIR[p0.Name .. ">" .. p1.Name]
		if key and p0:IsDescendantOf(char) and not (J[key] and J[key].motor) then
			J[key] = { inst = d, c0 = c0, c1 = c1, c0ri = c0.Rotation:Inverse(), c1r = c1.Rotation, motor = d:IsA("Motor6D") }
		end
	end
	local neck = J.Neck
	J.Neck = nil
	local r15 = char:FindFirstChild("UpperTorso") ~= nil
	for _, key in ipairs(if r15 then { "RS", "RE", "RW", "LS", "LE", "LW" } else { "RS", "LS" }) do
		if not J[key] then
			return nil, neck
		end
	end
	local function bone(from: any, to: Vector3): any -- from joint `from` (inside its part) to a point of that part
		local v = to - from.c1.Position
		return { x = v.X, y = v.Y, z = v.Z, len = math.sqrt(v.Y * v.Y + v.Z * v.Z) }
	end
	local arms: any = { J = J, r15 = r15 }
	for _, k in ipairs({ "R", "L" }) do
		local S = J[k .. "S"]
		if r15 then
			local E, W = J[k .. "E"], J[k .. "W"]
			local palm = W.c0.Position + (V3(0, -0.15, 0) - W.c1.Position)
			arms[k] = { bone(S, E.c0.Position), bone(E, palm) }
		else
			arms[k] = { bone(S, V3(0, -1, 0)) }
		end
	end
	arms.reach = arms.R[1].len + (if r15 then arms.R[2].len else 0)
	return arms, neck
end

-- joint Transform that turns the child by `q` (parent axes); works with rotated C0 (R6)
local function toTransform(j: any, q: CFrame): CFrame
	return j.c0ri * q * j.c1r
end

-- rotation that points a bone (local offset b) along `dir` with the part's X axis on `x`
local function aimBone(b: any, x: Vector3, dir: Vector3): CFrame
	local l = math.max(b.len, 1e-4)
	local uy, uz = b.y / l, b.z / l
	return CFrame.fromMatrix(Vector3.zero, x, -dir, x:Cross(-dir)) * CFrame.fromMatrix(Vector3.zero, X, V3(0, -uy, -uz), V3(0, uz, -uy))
end

-- one or two bones from S to W, X axes as parallel to `ex` as possible, elbow bends back / down
local function limb(b: any, S: Vector3, W: Vector3, ex: Vector3): (CFrame, CFrame)
	local one = b[2] == nil
	local U = b[1].x + (if one then 0 else b[2].x)
	local x, dir, dist = ex, V3(0, -1, 0), 0
	for _ = 1, 6 do
		local v = W - S - x * U
		dist = v.Magnitude
		if dist > 1e-3 then
			dir = v / dist
		end
		local p = ex - dir * ex:Dot(dir)
		if p.Magnitude > 0.05 then
			x = p.Unit
		end
	end
	if one then
		return aimBone(b[1], x, dir), ID
	end
	local a, c = b[1].len, b[2].len
	dist = math.clamp(dist, math.abs(a - c) + 0.02, a + c - 1e-4)
	local ca = math.clamp((a * a + dist * dist - c * c) / (2 * a * dist), -1, 1)
	local d1 = dir * ca + dir:Cross(x) * math.sqrt(1 - ca * ca)
	return aimBone(b[1], x, d1), aimBone(b[2], x, (dir * dist - d1 * a).Unit)
end

-- both hands (chest space) -> Transforms
local function armPose(arms: any, right: Vector3, left: Vector3): { [string]: CFrame }
	local J, T = arms.J, {}
	for _, k in ipairs({ "R", "L" }) do
		local r1, r2 = limb(arms[k], J[k .. "S"].c0.Position, if k == "R" then right else left, ANG(0, 0, rad(if k == "R" then 10 else -10)) * X)
		T[k .. "S"] = toTransform(J[k .. "S"], r1)
		if arms.r15 then
			T[k .. "E"] = toTransform(J[k .. "E"], r1:Inverse() * r2)
			T[k .. "W"] = toTransform(J[k .. "W"], ID)
		end
	end
	return T
end

local function nearCF(a: CFrame, b: CFrame): boolean
	return (a.Position - b.Position).Magnitude < 1e-3 and (a.LookVector - b.LookVector).Magnitude < 1e-3 and (a.UpVector - b.UpVector).Magnitude < 1e-3
end

-- write the arms: w = our share, the rest is the Animator's
local function writeArms(s: any, T: { [string]: CFrame }, w: number)
	for key, j in pairs(s.arms.J) do
		local cur = j.inst.Transform
		if not (j.last and nearCF(cur, j.last)) then
			j.base = cur -- the Animator wrote this frame; otherwise keep what it wrote last
		end
		local out = if w >= 1 then T[key] else j.base:Lerp(T[key], w)
		j.inst.Transform = out
		j.last = out
	end
end

local function freeArms(s: any)
	if not s.arms then
		return
	end
	for _, j in pairs(s.arms.J) do
		if j.last and j.base then
			pcall(function() -- a joint the Animator does not drive would keep our pose
				if nearCF(j.inst.Transform, j.last) then
					j.inst.Transform = j.base
				end
			end)
		end
		j.last = nil
	end
end

----------------------------------------------------------------------------
-- the monster
----------------------------------------------------------------------------
local NO_SIZE = { Aura = true, Halo = true, Ring = true, CrownBand = true, CrownProng = true, CrownGem = true, Root = true }

-- -> { model, root, parts = { { part, size, off } }, k = final scale, feet (root space), w, h, d, cx, cz, top }
local function buildMonster(pet: any): any
	local ok, model = pcall(MonsterBuilder.Build, pet.s, pet.m, true)
	if not ok or typeof(model) ~= "Instance" then
		warn("[HoldPet] monster build failed:", model)
		return nil
	end
	model.Name = "HeldMonster"
	local root = model.PrimaryPart :: BasePart
	if not root then
		model:Destroy()
		return nil
	end
	local fx = tier()
	for _, d in ipairs(model:GetDescendants()) do
		if d.Name == "Aura" or d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Light") then
			d:Destroy()
		elseif d:IsA("ParticleEmitter") then
			if fx ~= "FULL" then
				d:Destroy()
			else
				d.Rate *= 0.4 -- (close to a face: far fewer than in the pen)
			end
		end
	end
	local pivot = model:GetPivot()
	local R = root.CFrame
	local lo, hi, top = V3(math.huge, math.huge, math.huge), V3(-math.huge, -math.huge, -math.huge), 0
	local parts = {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			table.insert(parts, { part = p, size = p.Size, off = R:ToObjectSpace(p.CFrame) })
			if p.Transparency < 0.99 then
				local c = pivot:ToObjectSpace(p.CFrame)
				local h = p.Size / 2
				local r, u, l = c.RightVector, c.UpVector, c.LookVector
				local e = V3(math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z, math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(l.Y) * h.Z,
					math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z)
				top = math.max(top, c.Y + e.Y)
				if not NO_SIZE[p.Name] then
					local a, b = c.Position - e, c.Position + e
					lo = V3(math.min(lo.X, a.X), math.min(lo.Y, a.Y), math.min(lo.Z, a.Z))
					hi = V3(math.max(hi.X, b.X), math.max(hi.Y, b.Y), math.max(hi.Z, b.Z))
				end
			end
		end
	end
	if lo.X > hi.X then
		lo, hi = V3(-2, 0, -2), V3(2, 4, 2)
	end
	local size = hi - lo
	local rig = if MM then MM.FarRig(model) else nil
	return { model = model, root = root, parts = parts, feet = R:ToObjectSpace(pivot), lo = lo, size = size, center = (lo + hi) / 2, top = top,
		long = math.max(size.X, size.Y, size.Z * 0.9, 0.5), rig = rig }
end

local function scaleTo(b: any, k: number)
	if b.k == k then
		return
	end
	if b.bones == nil then -- PROJECT TITAN: it kicks with its own legs
		b.bones = Rig and Rig.Of(b.model) or false
	end
	b.k = k
	if b.bones then
		Rig.Scale(b.bones, k)
	end
	for _, e in ipairs(b.parts) do
		e.part.Size = e.size * k
		if e.weld then
			e.weld.C0 = CF(e.off.Position * k) * e.off.Rotation
		end
	end
end

-- weld everything to the Root and the Root to the chest (all explicit C0, safe outside the workspace)
local function hang(b: any, chest: BasePart, c0: CFrame)
	for _, e in ipairs(b.parts) do
		local p = e.part
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, false, true
		p.RootPriority = -127 -- never the root of the character's assembly
		if p ~= b.root then
			local w = Instance.new("Weld")
			w.Name = "HoldWeld"
			w.C0 = e.off
			w.Part0, w.Part1 = b.root, p
			w.Parent = p
			e.weld = w
		end
	end
	local w = Instance.new("Weld")
	w.Name = "HoldGrip"
	w.C0 = c0
	w.Part0, w.Part1 = chest, b.root
	w.Parent = b.root
	b.grip = w
end

----------------------------------------------------------------------------
-- name tag: MUTATION SIZE / Name / [Rare  -  1 in 1,234]
----------------------------------------------------------------------------
local function commas(n: number): string
	if n >= 1e7 then
		return Config.Format(n)
	end
	local s = tostring(math.floor(n + 0.5))
	while true do
		local t, k = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2")
		s = t
		if k == 0 then
			return s
		end
	end
end

local Look: any = nil
local function look(): any
	if Look == nil then
		local ui = Client:WaitForChild("UI")
		local ok, l = pcall(function()
			return { Theme = require(ui:WaitForChild("Theme")) :: any, Gloss = require(ui:WaitForChild("Gloss")) :: any, Kit = require(ui:WaitForChild("PanelKit")) :: any,
				TagArt = require(ui:WaitForChild("TagArt")) :: any }
		end)
		Look = if ok then l else false
	end
	return Look or nil
end

local TAG_W = 230
local function makeTag(pet: any, adornee: BasePart, up: number, gap: number): any
	local L = look()
	local pg = me and me:FindFirstChildOfClass("PlayerGui")
	if not L or not pg then
		return nil
	end
	local Theme, Gloss, Kit = L.Theme, L.Gloss, L.Kit
	local sp = Config.Species[pet.s]
	local rar = Kit.Rarity(sp.rarity)
	local color = Gloss.Colors.Rarity[tostring(rar.name)] or Kit.RarityColor(sp.rarity)
	local special = {}
	local egg = Config.EggBonus(pet)
	if egg then
		table.insert(special, '<font color="#ffd84a">EGG ' .. egg .. "</font>")
	end
	if pet.m > 1 then
		table.insert(special, if Kit.IsRainbowMut(pet.m) then Kit.RainbowRich(Kit.MutName(pet.m)) else '<font color="#' .. Kit.MutHex(pet.m) .. '">' .. Kit.MutName(pet.m) .. "</font>")
	end
	if pet.z > 1 then
		table.insert(special, '<font color="#' .. Color3.new(1, 1, 1):Lerp((Kit.SizeStyle(pet.z)), 0.45):ToHex() .. '">' .. Kit.SizeName(pet.z) .. "</font>")
	end
	local first = if #special > 0 then 18 else 0
	local h = first + 26 + 24
	local g = Instance.new("BillboardGui")
	g.Name = "HeldTag"
	g.Adornee = adornee
	g.Size = UDim2.fromOffset(TAG_W, h + gap)
	g.SizeOffset = Vector2.new(0, 0.5) -- stands on its anchor point
	g.StudsOffsetWorldSpace = V3(0, up, 0)
	g.MaxDistance = TAG_DIST
	g.LightInfluence = 0
	g.ResetOnSpawn = false
	g.ClipsDescendants = false
	local ink = Gloss.Colors.Window.Outline
	if first > 0 then
		local t = Theme.Text({ Name = "Special", Text = table.concat(special, "  "), Size = UDim2.fromOffset(TAG_W, 19), Max = 16, Stroke = 2, StrokeColor = ink, ZIndex = 2, Parent = g })
		t.RichText = true
	end
	Theme.Text({ Name = "Name", Text = tostring(sp.name), Size = UDim2.fromOffset(TAG_W, 26), Position = UDim2.fromOffset(0, first), Max = 23, Stroke = 2.6, StrokeColor = Gloss.Palette(color).ink,
		ZIndex = 2, Parent = g })
	local text = tostring(rar.name) .. "  1 in " .. commas(Config.Odds(pet))
	local pw = math.min(TAG_W - 8, math.ceil(Theme.TextWidth(text, 14)) + 26)
	local pill = Gloss.Pill({ Name = "Odds", Parent = g, Text = text, Max = 14, Color = color, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(pw, 21), Position = UDim2.new(0.5, 0, 0, first + 27),
		ZIndex = 2 })
	if rar.rainbow or rar.color2 then
		Kit.RarityLabel(pill.Label, sp.rarity)
	end
	g.Parent = pg
	return g
end

local function buildTag(...): any
	local ok, g = pcall(makeTag, ...)
	if not ok then
		warn("[HoldPet] tag failed:", g)
	end
	return if ok then g else nil
end

----------------------------------------------------------------------------
-- sessions
----------------------------------------------------------------------------
local folder: Folder? = nil
local function getFolder(): Folder
	if not folder or not folder.Parent then
		local f = Instance.new("Folder")
		f.Name = "ClientHeld"
		f.Parent = workspace
		folder = f
	end
	return folder :: Folder
end

local function wake()
	if not stepConn then
		stepConn = RunService.PreSimulation:Connect(step)
	end
end

local function place(at: Vector3, b: any, k: number): CFrame -- Root in chest space with the feet centre at `at`
	return CF(at) * CF(-V3(b.center.X, 0, b.center.Z) * k) * CF(b.feet.Position * k):Inverse()
end

-- where the monster and the hands go (chest space)
local function plan(s: any)
	local b, chest = s.b, s.chest
	local av = math.clamp(chest.Size.X / 2, 0.75, 1.35) -- big and small avatars
	local k = STUDS[s.pet.z] / b.long * math.min(av, 1.12) -- (never huge in front of the camera)
	local w, h, d = b.size.X * k, b.size.Y * k, b.size.Z * k
	local shoulder = if s.arms then s.arms.J.RS.c0.Position else V3(chest.Size.X / 2, chest.Size.Y * 0.3, 0)
	local sx, sy = math.abs(shoulder.X), shoulder.Y
	s.full, s.h = k, h
	s.over = s.pet.z >= OVERHEAD and s.arms ~= nil
	-- in front of the chest, the middle a little under the shoulders
	local z = -(chest.Size.Z / 2 + 0.12 * av + d / 2)
	local front = V3(0, sy - 0.55 * av - h / 2, z)
	local reach = if s.arms then s.arms.reach else 1.8 * av
	local hx = math.min(w / 2 + 0.12 * av, sx + 0.75 * av)
	local gy = -0.45 * av - 0.12 * h -- hands below its middle, so they carry
	local gz = math.sqrt(math.max(0.3, (reach * 0.97) ^ 2 - (hx - sx) ^ 2 - (gy) ^ 2))
	s.front, s.frontHand = front, V3(hx, sy + gy, math.max(-gz, z + d * 0.12))
	-- over the head
	local headTop = chest.Size.Y / 2 + 1.25 * av
	local head = s.char:FindFirstChild("Head")
	if s.neck and head then
		headTop = s.neck.c0.Position.Y - s.neck.c1.Position.Y + head.Size.Y / 2
	end
	local up = math.max(headTop + 0.2 * av, sy + reach * 0.8)
	s.above = V3(0, up, 0)
	s.aboveHand = V3(math.clamp(w * 0.36, 0.7 * av, sx + 0.35 * av), up - 0.12 * av, -0.1 * av)
	s.rest = if s.over then s.above else s.front
	s.hand = if s.over then s.aboveHand else s.frontHand
	if s.arms then
		s.T = armPose(s.arms, s.hand, V3(-s.hand.X, s.hand.Y, s.hand.Z))
	end
end

local function destroySession(s: any)
	s.dead = true
	freeArms(s)
	if s.tag then
		s.tag:Destroy()
	end
	s.b.model:Destroy()
end

local function sound(s: any, name: string, pitch: number?, vol: number?)
	if not Effects then
		return
	end
	if s.player == me then
		Effects.Sound(name, pitch, vol)
	elseif s.chest and s.chest.Parent then
		Effects.PlayAt(name, s.chest.Position, pitch, (vol or 1) * 0.6)
	end
end

local function start(p: Player, value: string, fresh: boolean)
	local pet = parse(value)
	local char = p.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local chest = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or hrp)
	if not pet or not hrp or not chest or not char:IsDescendantOf(workspace) then
		return
	end
	local b = buildMonster(pet)
	if not b then
		return
	end
	local arms, neck = getArms(char)
	local s: any = { player = p, value = value, pet = pet, char = char, chest = chest, root = hrp, b = b, arms = arms, neck = neck, t = 0, born = os.clock(), d = 0 }
	plan(s)
	s.quick = not fresh or tier() == "OFF" -- (came into view: it was already in the hands)
	s.grow = not s.quick and #b.parts <= 90
	hang(b, chest, ID)
	if s.quick then
		s.t = 10
	end
	scaleTo(b, if s.grow then s.full * 0.3 else s.full)
	b.grip.C0 = place(if s.quick then s.rest else s.front, b, b.k)
	b.root.CFrame = chest.CFrame * b.grip.C0
	for _, e in ipairs(b.parts) do
		if e.weld then
			e.part.CFrame = b.root.CFrame * e.weld.C0
		end
	end
	b.model.Parent = getFolder()
	-- the tag stands over the monster, but never on the holder's own name and tag pill
	if s.over then
		s.tag = buildTag(pet, chest, s.above.Y + b.top * s.full + 0.3, 0)
	else
		local head = char:FindFirstChild("Head")
		local L = look()
		local pill = L ~= nil and L.TagArt.ShownOf(p) ~= nil
		s.tag = buildTag(pet, head or chest, if head then 2.35 else 3.6, if pill then 46 else 14)
	end
	sessions[p] = s
	if fresh then
		sound(s, "egg_hop", if s.over then 0.8 else 1.05, 0.8)
	end
	wake()
end

local function stop(p: Player, animate: boolean)
	local s = sessions[p]
	if not s then
		return
	end
	sessions[p] = nil
	if s.tag then
		s.tag:Destroy()
		s.tag = nil
	end
	if animate and tier() ~= "OFF" and s.d < 80 and s.chest.Parent and not s.char:FindFirstChildOfClass("Tool") then
		s.away = 0
		s.from = s.at or s.rest
		s.grow = #s.b.parts <= 90
		table.insert(leaving, s)
		sound(s, "bubble", 0.8, 0.8)
	else
		if animate then
			sound(s, "bubble", 0.8, 0.8)
		end
		destroySession(s)
	end
end

local function io(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function back(k: number, over: number): number -- ease out past 1 and back
	k = math.clamp(k, 0, 1) - 1
	return k * k * ((over + 1) * k + over) + 1
end

local function pose(s: any, dt: number)
	s.t += dt
	local t, b = s.t, s.b
	local total = if s.over then POP_T + HEAVE_T + 0.12 else POP_T + 0.12
	local at, hand, k, w = s.rest, s.hand, s.full, 1
	local moving = t < total
	if moving then
		w = io(t / ARMS_T)
		local pop = back(t / POP_T, 2.2)
		k = if s.grow then s.full * (0.3 + 0.7 * pop) else s.full
		if s.over then -- first into the arms, a short dip to gather strength, then up in front of the face and back over the head
			local u = (t - POP_T) / HEAVE_T
			local dip = sin(math.clamp(t / POP_T, 0, 1) * math.pi) * 0.25
			local y, zz = back(u, 1.1), io((u - 0.45) / 0.55)
			if u <= 0 then
				y = 0
			end
			local function mix(a: Vector3, c: Vector3): Vector3
				return V3(a.X + (c.X - a.X) * zz, a.Y + (c.Y - a.Y) * y - dip, a.Z + (c.Z - a.Z) * zz)
			end
			at, hand = mix(s.front, s.above), mix(s.frontHand, s.aboveHand)
		else
			local drop = (1 - back(t / (POP_T + 0.1), 1.6)) * 0.7
			at, hand = s.front - V3(0, drop, 0), s.hand - V3(0, drop, 0)
		end
	elseif not s.settled then
		s.settled = true
		if not s.quick then
			sound(s, if s.over then "egg_land" else "equip", if s.over then 1.1 else 0.9, if s.over then 0.7 else 0.6)
		end
	end
	s.at = at
	if s.arms then
		local T = s.T
		if moving then
			T = armPose(s.arms, hand, V3(-hand.X, hand.Y, hand.Z))
		end
		if s.d < 90 then
			writeArms(s, T, w)
		elseif s.posed then
			freeArms(s)
		end
		s.posed = s.d < 90
	end
	if moving or not s.still then
		scaleTo(b, k)
		b.grip.C0 = place(at, b, k)
		s.still = not moving
	elseif s.wriggle and Motion then
		-- v28 alive: it fights the grip hard, tires, hangs there breathing and looking round, and starts to kick again now and then.
		-- It turns about its middle, where the hands are; they give a little with it
		local m = s.motion
		if not m then
			m = Motion.New(s.pet.s, (Config.Species[s.pet.s] :: any).feat, (s.pet.id or 0) * 7 + s.pet.s, s.h, b.size.X * k / 2, b.size.Z * k / 2, 0.1)
			s.motion = m
		end
		local lift, side, pitch, yaw, roll = Motion.Struggle(m, if s.quick then 60 + t else t - total, os.clock())
		if s.calm then
			lift, side, pitch, yaw, roll = 0, 0, pitch * 0.1, yaw * 0.25, 0
		end
		if s.over then -- (over the head there is less room under it)
			pitch, roll = pitch * 0.6, roll * 0.7
		end
		if b.bones and not (b.rig and b.rig.on) then
			local kick = math.clamp(math.abs(yaw) * 3.5 + math.abs(roll) * 3 + math.abs(pitch) * 2, 0, 1)
			s.kick = (s.kick or 0) + (kick - (s.kick or 0)) * math.min(1, dt * 8)
			Rig.Flail(b.bones, m, os.clock(), if s.calm then 0 else s.kick)
		end
		local mid = CF(0, s.h / 2, 0)
		b.grip.C0 = CF(at + V3(side, lift, 0)) * mid * ANG(0, yaw * 0.7, 0) * ANG(pitch, 0, roll) * mid:Inverse() * CF(-at) * place(at, b, k)
		s.turned = true
		if s.arms and s.d < 45 and (lift > 0.02 or math.abs(side) > 0.01 or s.gave) then
			s.gave = lift > 0.02 or math.abs(side) > 0.01
			local h = hand + V3(0, lift * 0.8, 0)
			local T = if s.gave then armPose(s.arms, h + V3(side, 0, 0), V3(-h.X + side, h.Y, h.Z)) else s.T
			writeArms(s, T, 1)
		end
	elseif s.turned then
		s.turned = false
		b.grip.C0 = place(at, b, k)
	end
end

local function poseAway(s: any, dt: number): boolean
	s.away += dt
	local u = s.away / AWAY_T
	if u >= 1 or not s.chest.Parent or s.char:FindFirstChildOfClass("Tool") then
		return false
	end
	local e = u * u
	local to = V3(0, s.front.Y + s.h * 0.3, -s.chest.Size.Z * 0.5) -- back to the chest while it shrinks
	local k = if s.grow then s.full * (1 - 0.92 * e) else s.full
	scaleTo(s.b, k)
	s.b.grip.C0 = place(s.from:Lerp(to, e), s.b, k)
	if s.arms then
		writeArms(s, s.T, 1 - io(u))
	end
	return true
end

local function setHidden(s: any, on: boolean)
	if s.hidden == on then
		return
	end
	s.hidden = on
	if s.b.rig and not on then
		s.b.rig.on = nil -- (LocalTransparencyModifier is shared with the far version: set it again)
	end
	for _, e in ipairs(s.b.parts) do
		e.part.LocalTransparencyModifier = if on then 1 else 0
	end
	if s.tag then
		s.tag.Enabled = not on
	end
end

-- four times a second: who is near enough, which version, hidden or not
local function lookAround()
	local cam = workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else Vector3.zero
	local fx = tier()
	local max = DIST[fx] or DIST.FULL
	for p, value in pairs(want) do
		local char = p.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local s = sessions[p]
		local d = if hrp then (hrp.Position - eye).Magnitude else math.huge
		if s and (d > max * SLACK or s.char ~= char or not s.chest:IsDescendantOf(workspace)) then
			stop(p, false)
		elseif not s and d < max then
			start(p, value, false)
			s = sessions[p]
		end
		s = sessions[p]
		if s then
			s.d = d
			if not s.arms and os.clock() - s.born < 6 then -- the character was still arriving
				s.arms, s.neck = getArms(s.char)
				if s.arms then
					plan(s)
					s.still = false
				end
			end
			s.wriggle = fx ~= "OFF" and d < 60
			pcall(function()
				s.calm = (game:GetService("GuiService") :: any).ReducedMotionEnabled == true
			end)
			-- never in front of the holder's own camera (first person, camera pushed in by a wall), gone with a hidden body
			local head = s.char:FindFirstChild("Head")
			local hide = head ~= nil and head.LocalTransparencyModifier > 0.5
			if p == me and not hide then
				local mid = s.chest.CFrame:PointToWorldSpace(s.rest + V3(0, s.h / 2, 0))
				hide = (mid - eye).Magnitude < STUDS[s.pet.z] * 0.75 + (if s.hidden then 1.6 else 1)
			end
			setHidden(s, hide)
			if s.b.rig and not hide then
				MM.ShowFar(s.b.rig, d > FAR_DIST * (if s.b.rig.on then 1 else SLACK))
			end
		end
	end
	-- sniping or training: gone at once, without waiting for the server
	if sessions[me] and UI and UI.GetMode and UI.GetMode() ~= "base" then
		HoldPet.PutAway()
	end
end

function step(dt: number)
	lookT += dt
	if lookT >= 0.25 then
		lookT = 0
		local ok, err = pcall(lookAround)
		if not ok then
			warn("[HoldPet]", err)
			lookT = -5
		end
	end
	for p, s in pairs(sessions) do
		if s.chest.Parent then
			local ok, err = pcall(pose, s, dt)
			if not ok then
				warn("[HoldPet] pose error:", err)
				stop(p, false)
				want[p] = nil
			end
		else
			stop(p, false)
		end
	end
	for i = #leaving, 1, -1 do
		local s = leaving[i]
		local ok, more = pcall(poseAway, s, dt)
		if not ok or not more then
			table.remove(leaving, i)
			destroySession(s)
		end
	end
	if next(want) == nil and next(sessions) == nil and #leaving == 0 and stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
end

----------------------------------------------------------------------------
-- following the attribute
----------------------------------------------------------------------------
local function refresh(p: Player)
	local value = p:GetAttribute(HoldPet.ATTR)
	local pet = parse(value)
	if want[p] == value and pet then
		return
	end
	stop(p, true)
	want[p] = if pet then value :: any else nil
	if pet then
		if p == me then
			lastId = pet.id
		end
		local cam = workspace.CurrentCamera
		local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if hrp and (not cam or (hrp.Position - cam.CFrame.Position).Magnitude < (DIST[tier()] or DIST.FULL)) then
			start(p, value :: any, true)
			local s = sessions[p]
			if s and cam then
				s.d = (hrp.Position - cam.CFrame.Position).Magnitude
			end
		end
		wake() -- (lookAround builds it later if it is too far away now)
	end
end

local function watch(p: Player)
	if conns[p] then
		return
	end
	conns[p] = {
		p:GetAttributeChangedSignal(HoldPet.ATTR):Connect(function()
			refresh(p)
		end),
		p.CharacterRemoving:Connect(function()
			stop(p, false)
		end),
	}
	refresh(p)
end

local function unwatch(p: Player)
	want[p] = nil
	stop(p, false)
	for _, c in ipairs(conns[p] or {}) do
		c:Disconnect()
	end
	conns[p] = nil
end

----------------------------------------------------------------------------
-- public
----------------------------------------------------------------------------
function HoldPet.Held(): number?
	local pet = parse(me:GetAttribute(HoldPet.ATTR))
	return pet and pet.id
end

function HoldPet.PutAway()
	stop(me, true) -- at once; the server's answer (attribute gone) finds nothing left to do
	want[me] = nil
	if HoldPet.Held() and UI then
		UI.Action("HoldPet", false, function()
			task.delay(1, refresh, me) -- (shown again if the server never heard us)
		end)
	end
end

function HoldPet.Init()
	for _, p in ipairs(Players:GetPlayers()) do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(unwatch)
	UserInputService.InputBegan:Connect(function(input, gpe)
		if gpe or not UI or UI.GetMode() ~= "base" or UI.IsBusy() then
			return
		end
		local pad = input.KeyCode == Enum.KeyCode.ButtonY
		if input.KeyCode ~= Enum.KeyCode.H and not pad then
			return
		end
		if HoldPet.Held() then
			HoldPet.PutAway()
		elseif lastId and not pad then
			UI.Action("HoldPet", lastId)
		end
	end)
end

HoldPet._test = { buildTag = buildTag, sessions = sessions, leaving = leaving, getArms = getArms, armPose = armPose, running = function()
	return stepConn ~= nil
end, STUDS = STUDS }

return HoldPet
