-- the four mini games played by a bot, 1.3 s each (TikTok 3)
local Hud, MG = require(CLIENT.UI.Hud), require(CLIENT.UI.MiniGames)
Hud.SetMode("train") WAIT(0.6) MG.Open() WAIT(0.6)
local rng = Random.new(7)
local react, seen, nxt = {}, {}, 0
local function bot(id)
	local g, T = MG._run().g, NOW
	if id == "whack" then
		for _, o in ipairs(g.targets()) do local k = o.i if not react[k] then react[k] = T + 0.3 end if T >= react[k] and T >= nxt then react[k] = nil nxt = T + 0.1 if not o.bad then o.hit() end end end
	elseif id == "run" then local d, y = g.look() if d > 0 and d < 75 and y == 0 then g.tap() end
	elseif id == "memory" then
		if T >= nxt then local open for _, c in ipairs(g.cards) do if c.up and not c.done then open = open and "two" or c end end if open == "two" then return end nxt = T + 0.3
			local pick for _, c in ipairs(g.cards) do if not c.done and not c.up and (not open or c.s == open.s) then pick = c break end end if pick then pick.pick() end end
	elseif id == "catch" then if T >= nxt then nxt = T + 0.05 local b for _, o in ipairs(g.fall) do if o.k ~= "bomb" and o.y < g.h - 60 and (not b or o.y > b.y) then b = o end end if b then g.point(b.x) end end end
end
T0 = NOW
for _, id in ipairs({ "whack", "run", "memory", "catch" }) do
	FILMING = false
	MG.Play(id) table.clear(react) nxt = 0
	local t, lead = 0, ({ whack = 4, run = 4.5, memory = 1.2, catch = 4.5 })[id]
	while t < lead + 1.5 do FILMING = t >= lead local a = NOW TICK() t += NOW - a if MG._run() and MG._run().g.live() then bot(id) end end
end
FILMING = false
