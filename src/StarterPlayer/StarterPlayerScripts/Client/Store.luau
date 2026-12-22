-- Snipe for Monsters :: client state store. Holds the latest server snapshot.
local Net = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Net"))

local Store = {}
local snap = nil
local recvAt = 0
local changed = Instance.new("BindableEvent")
Store.Changed = changed.Event -- fires (snap) after every new snapshot

-- clock offset so os.time()-based server stamps (boostEnd, chestAt) can be compared
Store.ServerOffset = 0

function Store.Get()
	return snap
end

-- cash predicted between snapshots
function Store.Cash(): number
	if not snap then return 0 end
	return snap.cash + snap.income * (os.clock() - recvAt)
end

function Store.ServerNow(): number
	return os.time() + Store.ServerOffset
end

-- optimistic local range bump while training (server snapshot corrects it)
function Store.AddRange(n: number)
	if snap then snap.range += n end
end

Net.Get("State").OnClientEvent:Connect(function(s)
	snap = s
	recvAt = os.clock()
	if s.serverTime then Store.ServerOffset = s.serverTime - os.time() end
	changed:Fire(s)
end)

return Store
