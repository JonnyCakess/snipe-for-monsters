-- Snipe for Monsters :: v18 looks of the lobby (server): small props (crate, barrel, lantern, banner, skull), the
-- landmark skull gate, the hunter's camp, ground dressing and the per-tier plot extras. Looks only: no prompts, no
-- positions other code depends on. Plot-local frames as in PlotService (z 0 = plot front, -z = toward the lane).
local Art = require(script.Parent.WorldArt)

local V3, CN, ANG = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local Build = require(script.Parent.Build)
local B, W, S, BONE = Art.B, Art.Wood, Art.Stone, Art.Bone
local BIG, SOLID = Art.Big, Art.Solid
local L = {}

local INK = "2a1c20" -- eye sockets, iron
local GLOW = "ffc668"
L.Roof = { mid = "9a4431", light = "bb5f3e" }

----------------------------------------------------------------------------
-- small props. cf = ground point, front = -Z
----------------------------------------------------------------------------
function L.Crate(par: Instance, cf: CFrame, s: number)
	B(par, 2.2 * s, 2.1 * s, 2.2 * s, cf * CN(0, 1.05 * s, 0), W.light, BIG)
	B(par, 2.4 * s, 0.4 * s, 2.4 * s, cf * CN(0, 0.25 * s, 0), W.dark)
	B(par, 2.4 * s, 0.4 * s, 2.4 * s, cf * CN(0, 1.95 * s, 0), W.dark)
	B(par, 0.45 * s, 1.5 * s, 2.36 * s, cf * CN(0, 1.1 * s, 0), W.mid)
end
function L.Barrel(par: Instance, cf: CFrame, s: number)
	B(par, 1.6 * s, 2.4 * s, 1.6 * s, cf * CN(0, 1.2 * s, 0), W.mid, BIG)
	B(par, 1.85 * s, 1.1 * s, 1.85 * s, cf * CN(0, 1.2 * s, 0), W.light)
	B(par, 1.75 * s, 0.25 * s, 1.75 * s, cf * CN(0, 0.45 * s, 0), INK)
	B(par, 1.75 * s, 0.25 * s, 1.75 * s, cf * CN(0, 1.95 * s, 0), INK)
end
-- hanging lantern: cf = the point it hangs from
function L.Lantern(par: Instance, cf: CFrame, s: number)
	B(par, 0.2 * s, 0.7 * s, 0.2 * s, cf * CN(0, -0.35 * s, 0), INK)
	B(par, 1.2 * s, 0.35 * s, 1.2 * s, cf * CN(0, -0.85 * s, 0), INK)
	Build.part(par, V3(0.8, 1, 0.8) * s, cf * CN(0, -1.5 * s, 0), GLOW, M.Neon, { shadow = false })
	B(par, 1.1 * s, 0.25 * s, 1.1 * s, cf * CN(0, -2.1 * s, 0), INK)
end
-- small horned monster skull (trophy). cf = centre, looks along -Z
function L.Skull(par: Instance, cf: CFrame, s: number)
	B(par, 2 * s, 1.5 * s, 1.5 * s, cf, BONE.light)
	B(par, 1.3 * s, 0.9 * s, 1 * s, cf * CN(0, -0.8 * s, -0.5 * s), BONE.mid)
	for _, x in ipairs({ -1, 1 }) do
		B(par, 0.55 * s, 0.5 * s, 0.2 * s, cf * CN(0.5 * x * s, -0.05 * s, -0.72 * s), INK)
		B(par, 1 * s, 0.55 * s, 0.6 * s, cf * CN(1.4 * x * s, 0.4 * s, 0.1 * s), BONE.dark)
		B(par, 0.45 * s, 1.1 * s, 0.5 * s, cf * CN(1.8 * x * s, 1 * s, 0.1 * s), BONE.mid)
	end
end
function L.Bale(par: Instance, cf: CFrame, s: number)
	B(par, 3.4 * s, 1.9 * s, 2 * s, cf * CN(0, 0.95 * s, 0), "d9b14c", BIG)
	for _, x in ipairs({ -0.9, 0.9 }) do
		B(par, 0.3 * s, 2 * s, 2.1 * s, cf * CN(x * s, 0.97 * s, 0), "a67c2c")
	end
end
-- cloth hanging down from cf (top centre), front -Z
function L.Banner(par: Instance, cf: CFrame, w: number, h: number, col: any, mark: any)
	B(par, w + 0.8, 0.5, 0.5, cf, W.dark)
	B(par, w, h, 0.35, cf * CN(0, -h / 2 - 0.2, 0), col, BIG)
	B(par, w * 0.36, h * 0.16, 0.36, cf * CN(-w * 0.3, -h * 1.08 - 0.2, 0), col)
	B(par, w * 0.36, h * 0.16, 0.36, cf * CN(w * 0.3, -h * 1.08 - 0.2, 0), col)
	-- mark: a plain fanged grin
	B(par, w * 0.6, h * 0.1, 0.5, cf * CN(0, -h * 0.5, 0), mark)
	for _, x in ipairs({ -0.2, 0.2 }) do
		B(par, w * 0.14, h * 0.12, 0.5, cf * CN(x * w, -h * 0.6, 0), mark)
		B(par, w * 0.16, h * 0.1, 0.5, cf * CN(x * w, -h * 0.34, 0), mark)
	end
end

----------------------------------------------------------------------------
-- LANDMARK: carved gate with the giant horned skull. Pillars stand on the lane walls (x +-45, z -5), the lowest
-- part between them hangs at Y 41, more than 45 degrees above a shooter's eyes.
----------------------------------------------------------------------------
function L.SkullGate(par: Instance, baseY: number)
	local f = Instance.new("Folder")
	f.Name = "SkullGate"
	local back = ANG(0, math.pi, 0) -- fronts look at the plots (+Z)
	for _, s in ipairs({ -1, 1 }) do
		local C = CN(s * 45, baseY, -5) * back
		B(f, 6.4, 2.4, 5.6, C * CN(0, 1.2, 0), S.dark, BIG)
		B(f, 5.6, 1.2, 5, C * CN(0, 3, 0), S.mid, BIG)
		B(f, 4.6, 25, 4, C * CN(0, 16, 0), W.dark, BIG)
		-- two carved faces, one above the other
		for i = 0, 1 do
			local y = 9 + i * 11
			B(f, 5.4, 6, 4.6, C * CN(0, y, 0), if i == 0 then W.mid else W.light, BIG)
			B(f, 5.8, 1.3, 5.2, C * CN(0, y + 2.4, -0.1), W.dark)
			B(f, 3.8, 1.2, 0.5, C * CN(0, y - 1.6, -2.4), INK)
			for _, x in ipairs({ -1.4, 1.4 }) do
				B(f, 1.2, 1.1, 0.4, C * CN(x, y + 0.7, -2.3), INK)
				B(f, 0.7, 1.1, 0.7, C * CN(x, y - 1.5, -2.5), BONE.light)
			end
			B(f, 1.2, 1.4, 0.9, C * CN(0, y - 0.1, -2.5), if i == 0 then W.light else W.mid)
		end
		B(f, 6, 1.6, 5.4, C * CN(0, 28.4, 0), S.mid, BIG)
		L.Lantern(f, C * CN(s * 5.4, 29, 0), 2)
		B(f, 6, 0.9, 0.9, C * CN(s * 4, 29.3, 0), W.dark)
	end
	local y = baseY + 30.6 -- beam centre (46)
	local C = CN(0, y, -5) * back
	B(f, 104, 2.8, 3, C, W.dark, BIG)
	B(f, 98, 1.4, 4, C * CN(0, 1.6, 0), W.mid, BIG)
	for _, x in ipairs({ -45, -27, 27, 45 }) do
		B(f, 2, 4.2, 4.4, C * CN(x, 0.3, 0), "b08a56") -- rope
	end
	-- the skull rests on the beam
	local K = C * CN(0, 1.6, 0)
	B(f, 21, 6, 10, K * CN(0, 3.4, 0.6), BONE.mid, BIG)
	B(f, 25, 9, 12, K * CN(0, 10.4, 1), BONE.light, BIG)
	B(f, 19, 3.6, 10, K * CN(0, 16.4, 1.4), BONE.light, BIG)
	B(f, 11, 1.8, 7, K * CN(-1.5, 18.6, 1.8), BONE.mid, BIG)
	B(f, 12, 7, 6, K * CN(0, 2.6, -6), BONE.light, BIG) -- snout
	B(f, 10, 2, 5, K * CN(0, 6.8, -5.4), BONE.mid)
	for _, s in ipairs({ -1, 1 }) do
		B(f, 6.6, 5.2, 1, K * CN(s * 6.2, 9.6, -5.1), INK) -- socket
		B(f, 8.4, 2, 2.6, K * CN(s * 6.4, 13, -5.6) * ANG(0, 0, s * 0.28), BONE.light, BIG) -- heavy brow, tipped inward
		Build.part(f, V3(1.5, 1.5, 0.5), K * CN(s * 5.2, 9.4, -5.6), "ff8a2e", M.Neon, { shadow = false })
		B(f, 1.6, 2, 0.6, K * CN(s * 1.9, 3.8, -8.9), INK) -- nose
		B(f, 4, 4.4, 9, K * CN(s * 11.6, 4.2, 0), BONE.dark, BIG) -- cheek
		-- teeth: uneven, the outer fang is the long one
		B(f, 2.2, 4.6, 2.2, K * CN(s * 4.8, -2.6, -7.4), BONE.light)
		B(f, 1.7, 2.4, 1.8, K * CN(s * 2.1, -1.6, -7.8), BONE.mid)
		B(f, 1.8, 3.2, 2, K * CN(s * 8.6, -1, -4), BONE.mid)
		-- horn: out, up, and in again
		local hx = { { 15, 12.6, 6.5, 5.4, 5.6 }, { 19.6, 14.6, 5, 6, 5 }, { 22.4, 18.8, 4.4, 6, 4.2 }, { 23, 23.6, 3.6, 5.4, 3.4 }, { 21.6, 27.6, 2.8, 4.4, 2.6 }, { 19.8, 30.6, 1.8, 3, 1.8 } }
		for i, h in ipairs(hx) do
			B(f, h[3], h[4], h[5], K * CN(s * h[1], h[2], 1.6), if i % 2 == 1 then BONE.dark else BONE.mid, BIG)
		end
	end
	-- back of the head (seen from the lane): neck bone, plates, a ridge
	B(f, 7, 7, 3, K * CN(0, 4.4, 6.4), BONE.dark, BIG)
	B(f, 16, 1.6, 1.4, K * CN(0, 9.6, 7.1), BONE.mid)
	B(f, 3, 7, 1.4, K * CN(0, 13, 7.1), BONE.mid)
	B(f, 5, 4, 1.2, K * CN(-8, 12.8, 7), BONE.dark)
	B(f, 5, 3, 1.2, K * CN(7.6, 7, 7), BONE.dark)
	-- years outside: a crack and some moss
	B(f, 0.8, 4.6, 0.6, K * CN(3.6, 13.4, -5.1), INK)
	B(f, 2.6, 0.8, 0.6, K * CN(4.4, 11.6, -5.1), INK)
	B(f, 9, 1.4, 6, K * CN(-6.4, 18.3, 2), Art.Grass.mid)
	B(f, 3.2, 3.4, 1.2, K * CN(-9.4, 16.4, -3.6), Art.Grass.deep)
	L.Banner(f, C * CN(-20, -1.4, -1.7), 6, 6.4, "a8372f", BONE.light)
	L.Banner(f, C * CN(20, -1.4, -1.7), 6, 6.4, "a8372f", BONE.light)
	f.Parent = par
end

----------------------------------------------------------------------------
-- the Monster Hunter's camp: C = his ground frame, he looks along -Z of C
----------------------------------------------------------------------------
function L.HunterCamp(par: Instance, C: CFrame)
	-- hide rug (flat)
	B(par, 7, 0.2, 5, C * CN(0, 0.12, -0.4), "7d3b34")
	B(par, 5.4, 0.2, 3.4, C * CN(0, 0.16, -0.4), "a85a42")
	-- one lantern post on his left, arm turned away from him: his name floats at Y 6..8.5 and must stay readable
	local P = C * CN(5.6, 0, -1.4)
	B(par, 1.7, 0.8, 1.7, P * CN(0, 0.4, 0), S.dark)
	B(par, 0.9, 6.2, 0.9, P * CN(0, 3.1, 0), W.dark, BIG)
	B(par, 2.8, 0.6, 0.6, P * CN(1, 5.9, 0), W.mid)
	L.Lantern(par, P * CN(2, 5.7, 0), 1.1)
	-- trophies and supplies on his left
	L.Crate(par, C * CN(7.6, 0, 0.8), 1.1)
	L.Skull(par, C * CN(7.6, 3.2, 0.6) * ANG(0, -0.3, 0), 1.1)
	L.Barrel(par, C * CN(9.9, 0, 0.2), 1)
	B(par, 3.2, 0.9, 1.2, C * CN(8.4, 0.45, -1.5), "6f7d4a") -- bedroll
end

-- roof + feet for the quest board. C = board frame at ground level, w = width, top = height of the posts
function L.BoardRoof(par: Instance, C: CFrame, w: number, top: number, depth: number)
	for _, sx in ipairs({ -1, 1 }) do
		B(par, 2, 0.8, 1.9, C * CN(sx * (w / 2 - 0.5), 0.4, 0), S.dark)
	end
	B(par, w + 1.8, 0.5, depth, C * CN(0, top + 0.25, 0), L.Roof.mid, BIG)
	B(par, w + 0.8, 0.5, depth * 0.55, C * CN(0, top + 0.7, 0), L.Roof.light)
	B(par, w + 1.2, 0.4, 0.5, C * CN(0, top + 1.1, 0), W.dark)
end

----------------------------------------------------------------------------
-- ground dressing
----------------------------------------------------------------------------
local G = Art.Grass
local FLOWERS = { { "f4efe0", "f2c84b" }, { "b58be0", "f4efe0" }, { "e8804a", "f2c84b" } }

-- shared strip in front of the plots (world frame W0 at ground level, x +-rowHalf, z 8..gap)
function L.RowGround(par: Instance, W0: CFrame, rowHalf: number, gap: number, pitch: number, n: number, r: Random)
	-- soft patches; darker near the cliff ends, lighter in the sunny middle
	local x = -rowHalf + 14
	while x < rowHalf - 14 do
		local w, d = Art.Rnd(r, 20, 40), Art.Rnd(r, 12, 22)
		local pick = r:NextNumber()
		local col, top = G.light, 0.09
		if pick < 0.45 then
			col, top = G.deep, 0.05
		elseif pick > 0.85 then
			col = G.sun
		end
		Art.Patch(par, W0, x, Art.Rnd(r, 8 + d / 2, gap - d / 2), w, d, col, r, top)
		x += Art.Rnd(r, 16, 30)
	end
	-- the road: links every plot with the shooting strip
	local z = 24
	local x1 = (n - 1) / 2 * pitch + 3
	Art.Path(par, W0, { { -x1, z }, { x1, z } }, 6.5, r, 0)
	Art.Path(par, W0, { { 0, 8.8 }, { 0, z - 3.4 } }, 11, r, 0.03)
	-- clusters beside the road and on the seams between the plots; the middle of the grass stays empty
	for i = 1, n - 1 do
		local sx = (i - n / 2) * pitch
		local d = Art.Detail(par, (W0 * CN(sx, 0, 44)).Position)
		if i ~= n / 2 then
			Art.Boulder(par, W0 * CN(sx + Art.Jit(r, 1), 0, 46 + Art.Jit(r, 2)), r, Art.Rnd(r, 0.8, 1.1), nil, G.light)
			Art.Bush(par, W0 * CN(sx + 3.4, 0, 48 + Art.Jit(r, 1.5)), r, Art.Rnd(r, 0.7, 0.9))
		end
		Art.Flowers(d, W0 * CN(sx - 3, 0.05, 45), r, 5, FLOWERS[i % 3 + 1])
		Art.Tuft(d, W0 * CN(sx + 2, 0.05, 41), r, 1.2)
		Art.Pebbles(d, W0 * CN(sx + 9 + Art.Jit(r, 4), 0.05, z + 5), r, 4)
		Art.Tuft(d, W0 * CN(sx - 12 + Art.Jit(r, 4), 0.05, z - 5.5), r, 1.1)
		Art.Flowers(d, W0 * CN(sx + 14 + Art.Jit(r, 3), 0.05, z - 6), r, 3, FLOWERS[(i + 1) % 3 + 1])
	end
end

-- one plot (O at ground level). The pen floor gets big calm patches only: pets and eggs stand there.
function L.PlotGround(par: Instance, O: CFrame, r: Random, train: Vector3)
	Art.Patch(par, O, -16 + Art.Jit(r, 4), 44, 30, 18, G.deep, r, 0.05)
	Art.Patch(par, O, 17 + Art.Jit(r, 4), 33, 28, 17, G.light, r, 0.09)
	Art.Patch(par, O, -24, 26, 18, 13, G.light, r, 0.09)
	Art.Patch(par, O, 20, 50, 26, 9, G.deep, r, 0.05)
	Art.Patch(par, O, 2, 63, 50, 10, G.deep, r, 0.05)
	-- worn paths: road -> spawn -> pen opening, along the counters, to the training ring
	Art.Path(par, O, { { 0, -28.4 }, { 0, 21 } }, 5.6, r, 0.03)
	Art.Path(par, O, { { -33, -1 }, { 18, -1 } }, 4.6, r, 0.015)
	Art.Patch(par, O, train.X, train.Z, 15, 14, Art.Dirt.edge, r, 0.11)
	Art.Patch(par, O, train.X, train.Z, 11, 10.4, Art.Dirt.top, r, 0.15)
	local d = Art.Detail(par, (O * CN(0, 0, 8)).Position)
	Art.Pebbles(d, O * CN(-6.5, 0.05, 11), r, 3)
	Art.Flowers(d, O * CN(33, 0.05, 12), r, 4, FLOWERS[r:NextInteger(1, 3)])
	Art.Tuft(d, O * CN(-34, 0.05, 13), r, 1.2)
	Art.Tuft(d, O * CN(14, 0.05, 12.5), r, 1)
	Art.Pebbles(d, O * CN(-20, 0.05, -5), r, 4)
	Art.Flowers(d, O * CN(-31, 0.05, -9), r, 4, FLOWERS[r:NextInteger(1, 3)])
	Art.Tuft(d, O * CN(-12, 0.05, -13), r, 1.2)
end

-- training yard around the dummy (plot-local dummy position)
function L.TrainingYard(par: Instance, O: CFrame, dummy: Vector3)
	local D = O * CN(dummy.X, 0, dummy.Z)
	L.Bale(par, D * CN(5.4, 0, -0.6) * ANG(0, math.pi / 2, 0), 1)
	L.Bale(par, D * CN(5.4, 1.9, -0.6), 0.8)
	L.Bale(par, D * CN(-4.6, 0, -1.6) * ANG(0, math.pi / 2, 0), 0.8)
	-- old target board leaning on the bales' side, rings as stacked squares
	local T = D * CN(9.6, 0, 0.4)
	B(par, 0.7, 5.4, 0.7, T * CN(-1.4, 2.7, 0.7), W.dark)
	B(par, 0.7, 5.4, 0.7, T * CN(1.4, 2.7, 0.7), W.dark)
	for i, e in ipairs({ { 4, "efe2bf" }, { 2.8, "b8443a" }, { 1.5, "efe2bf" }, { 0.7, "b8443a" } }) do
		B(par, e[1], e[1], 0.5, T * CN(0, 3.6, 0.1 + i * 0.12), e[2])
	end
end

----------------------------------------------------------------------------
-- PLOT TIERS: level 1..6 = pen capacity level (PlotService.FENCE_STYLES). Each level ADDS things behind the pen
-- (z 57..69), on its corners and over its opening; nothing stands where players, pets or eggs move.
-- pen = { x1, x2, z1, z2, gap, h }
----------------------------------------------------------------------------
function L.Tier(par: Instance, O: CFrame, level: number, style: any, pen: any): Folder
	local f = Instance.new("Folder")
	f.Name = "TierLook"
	local r = Random.new(700 + level)
	local rail, post = style.rail, style.post
	-- 1: a farmer's corner
	L.Bale(f, O * CN(-29, 0, 61), 1.2)
	L.Bale(f, O * CN(-25.2, 0, 62.4) * ANG(0, math.pi / 2, 0), 1.2)
	L.Bale(f, O * CN(-28.6, 2.28, 61.4), 1)
	L.Crate(f, O * CN(28, 0, 61), 1.2)
	L.Barrel(f, O * CN(31.2, 0, 60.6), 1.1)
	if level >= 2 then
		-- lanterns on the gate posts, flower beds along the back fence
		for _, s in ipairs({ -1, 1 }) do
			local g = O * CN(s * pen.gap, pen.h, pen.z1)
			B(f, 2, 0.6, 2, g * CN(0, 0.3, 0), post)
			Build.part(f, V3(1, 1.2, 1), g * CN(0, 1.2, 0), GLOW, M.Neon, { shadow = false })
			B(f, 1.7, 0.5, 1.7, g * CN(0, 2, 0), INK)
			local bed = O * CN(s * 9, 0, 59.6)
			B(f, 11, 1.3, 2.6, bed * CN(0, 0.65, 0), W.mid, BIG)
			B(f, 10.2, 0.5, 1.9, bed * CN(0, 1.25, 0), "4a3022")
			for k = -2, 2 do
				Art.Flowers(f, bed * CN(k * 2.1, 1.4, 0), r, 1, FLOWERS[k % 3 + 1])
			end
		end
	end
	if level >= 3 then
		-- well with a tiled roof; stone pillars on the pen corners
		local w = O * CN(-15.6, 0, 65)
		B(f, 5.4, 2.2, 5.4, w * CN(0, 1.1, 0), S.mid, SOLID)
		B(f, 5.8, 0.6, 5.8, w * CN(0, 2.4, 0), S.light, BIG)
		B(f, 3.6, 0.2, 3.6, w * CN(0, 2.75, 0), "3f8fc4")
		for _, s in ipairs({ -1, 1 }) do
			B(f, 0.8, 5, 0.8, w * CN(s * 2.3, 5, 0), W.dark)
		end
		B(f, 6.8, 0.8, 5.6, w * CN(0, 7.8, 0), L.Roof.mid, BIG)
		B(f, 6, 0.8, 3.4, w * CN(0, 8.6, 0), L.Roof.light, BIG)
		B(f, 6.4, 0.6, 1.2, w * CN(0, 9.3, 0), W.dark)
		for _, x in ipairs({ pen.x1, pen.x2 }) do
			for _, z in ipairs({ pen.z1, pen.z2 }) do
				local c = O * CN(x - 0.35 * math.sign(x), 0, z)
				B(f, 2.2, 5.4, 2.2, c * CN(0, 2.7, 0), S.mid, SOLID)
				B(f, 2.6, 0.8, 2.6, c * CN(0, 0.4, 0), S.dark)
				B(f, 2.6, 0.7, 2.6, c * CN(0, 5.6, 0), S.light)
			end
		end
	end
	if level >= 4 then
		-- banners in the fence colour and a trophy on a plinth
		for _, x in ipairs({ -8, 6.5, 20.2 }) do
			local p = O * CN(x, 0, 67.4)
			B(f, 0.8, 14, 0.8, p * CN(0, 7, 0.3), W.dark, BIG)
			L.Banner(f, p * CN(0, 13.4, -0.4), 4, 8, post, BONE.light)
		end
		local t = O * CN(13.4, 0, 64)
		B(f, 5.4, 1.2, 5.4, t * CN(0, 0.6, 0), S.dark, SOLID)
		B(f, 4, 2.6, 4, t * CN(0, 2.5, 0), S.light, SOLID)
		B(f, 4.6, 0.6, 4.6, t * CN(0, 4, 0), "e0a92e", BIG)
		B(f, 3.6, 2.8, 2.8, t * CN(0, 5.9, 0), "e8b93c", BIG)
		B(f, 2.2, 1.4, 1.4, t * CN(0, 5.1, -1.8), "f2cf62")
		for _, s in ipairs({ -1, 1 }) do
			B(f, 0.8, 0.7, 0.3, t * CN(s * 0.95, 6.3, -1.4), INK)
			B(f, 1.4, 0.9, 1, t * CN(s * 2.3, 6.8, 0), "c98f22")
			B(f, 0.8, 1.8, 0.8, t * CN(s * 2.8, 8, 0), "f2cf62")
		end
	end
	if level >= 5 then
		-- arch over the opening and crystal clusters
		for _, s in ipairs({ -1, 1 }) do
			local g = O * CN(s * 7.2, 0, pen.z1 - 1.4)
			B(f, 2.4, 1.2, 2.4, g * CN(0, 0.6, 0), S.dark, SOLID)
			B(f, 1.6, 10, 1.6, g * CN(0, 5, 0), post, SOLID)
			B(f, 2.2, 0.8, 2.2, g * CN(0, 9.6, 0), rail)
			B(f, 3, 1.2, 1.2, g * CN(-s * 1.8, 8.8, 0), rail)
			local c = O * CN(s * 32, 0, 66.4)
			for _, e in ipairs({ { 0, 2.2, 8, 0 }, { 1.9, 1.6, 5, -0.3 }, { -1.8, 1.7, 5.6, 0.28 } }) do
				B(f, e[2], e[3], e[2], c * CN(e[1], e[3] * 0.42, 0) * ANG(0, 0, e[4]), if e[1] == 0 then "8fd8f2" else "55aede", BIG)
			end
			B(f, 5, 1, 3.4, c * CN(0, 0.5, 0), S.dark)
		end
		B(f, 18, 1.6, 2, O * CN(0, 11, pen.z1 - 1.4), post, BIG)
		B(f, 16, 0.8, 2.4, O * CN(0, 12.1, pen.z1 - 1.4), rail, BIG)
	end
	if level >= 6 then
		-- two towers at the back and the king's skull on the arch
		for _, s in ipairs({ -1, 1 }) do
			local t = O * CN(s * 24.6, 0, 65.4)
			B(f, 6, 1.4, 6, t * CN(0, 0.7, 0), S.dark, SOLID)
			B(f, 5, 13, 5, t * CN(0, 7.6, 0), S.mid, SOLID)
			B(f, 5.8, 1.4, 5.8, t * CN(0, 14.4, 0), S.light, BIG)
			B(f, 1.6, 2.6, 0.4, t * CN(0, 10.4, -2.55), INK)
			for i, w in ipairs({ 6.4, 4.8, 3.2, 1.6 }) do
				B(f, w, 1.7, w, t * CN(0, 15.4 + i * 1.55, 0), if i % 2 == 1 then post else rail, BIG)
			end
		end
		L.Skull(f, O * CN(0, 14, pen.z1 - 1.4), 2.2)
	end
	f.Parent = par
	return f
end

return L
