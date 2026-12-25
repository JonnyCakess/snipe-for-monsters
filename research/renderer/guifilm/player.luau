-- a mid-game player
D.tutorial, D.tutSkip, D.seen = 5, true, true
RANGE, ME_CASH, ME_INC = 1.4e5, 9.4e6, 1.2e3
STREAK = { day = 4, ready = true }
QUESTS = { { text = "Catch 5 monsters", kind = "catch", goal = 5, progress = 5, done = true }, { text = "Get 50K range", kind = "train", goal = 50, progress = 32 }, { text = "Earn $1M", kind = "earn", goal = 100, progress = 71, rerolled = true } }
local function pet(id, s, z, m) return { id = id, s = s, z = z, m = m } end
BAG = { pet(1, 11, 1, 1), pet(2, 19, 2, 3), pet(3, 30, 1, 1) }
GUN, DUM, QCL = 4, 4, { false, false, false }
IDX = {} for i = 1, 40 do if i % 3 ~= 1 then IDX[Config.IdxKey(i)] = 1 end end
function SERVER_SNAP()
	local now = os.time()
	return { cash = ME_CASH, income = ME_INC, range = RANGE, unlocked = 6, gun = GUN, ownedGuns = GUN, guns = table.create(GUN, true), dum = DUM, cashMul = 1, rangeMul = 1, luckyCharges = 0, lucky = 60, luckyN = 200, luckyOn = true, cap = 10,
		pen = {}, bag = table.clone(BAG), idx = IDX, eggs = {}, eggSlots = {}, objective = nil, nextEvent = { id = "Blizzard", at = now + 209 }, seen = true, quests = QUESTS, questRewards = table.clone(QCL), questsDone = 1, questsReset = now + 5 * 3600 + 700,
		ev = { candy = 512, buys = {} }, streak = table.clone(STREAK), group = { id = 1, done = false }, tutorial = STEP or 5, tutSkip = true, passes = {}, codes = {}, boostEnd = 0, chestAt = 0, diceUp = {}, productAmounts = {}, plot = 3, paidRandom = true, mini = {}, likeAsked = true, trophies = {}, friends = 0 }
end
function SERVER(remoteName, name, arg)
	table.insert(SENT, { remoteName, name, arg })
	if remoteName ~= "Action" then return { ok = true } end
	task.wait(0.06)
	if name == "BuyGun" then ME_CASH -= Config.Guns[arg].cost GUN = arg PUSH()
	elseif name == "StreakClaim" then STREAK = { day = 4, ready = false } ME_CASH += 2.4e6 PUSH() return { ok = true, msg = "Day 4 claimed!" }
	elseif name == "QuestClaim" then QCL[arg] = true ME_CASH += 1.1e6 PUSH()
	elseif name == "EquipGun" then GUN = arg PUSH() end
	return { ok = true }
end
Theme.Sound = function(n) table.insert(SOUNDS, n) print("# sound " .. n .. string.format(" %.2f", NOW - (T0 or NOW))) end
