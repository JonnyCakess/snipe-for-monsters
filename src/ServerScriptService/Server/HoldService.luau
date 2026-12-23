-- Snipe for Monsters :: HOLDING a monster in the hands to show it to people (v20, server side). Only for show: nothing here
-- touches income, inventory or the save. What a player holds lives in st.hold and in one attribute on the Player, which every
-- client reads (Client/HoldPet.luau builds and poses it locally):
--   SFM_Hold = "id:species:size:mutation[:egg percent]"   (nil = empty hands)
-- The client sends only the id (Action "HoldPet", id | false). The monster is put away when the player shoots, trains, takes
-- the blaster in hand, dies or respawns, and when it is sold, put into the pen or leaves the inventory in any other way.
-- API (GameService): Watch(st) after joining, Set(st, id | false) -> ok, msg, Check(st) after inventory changes, Drop(st)
local Hold = {}
Hold.ATTR = "SFM_Hold"
local GAP = 0.35 -- seconds between two pick-ups (putting away is never refused)

-- pet, "bag" | "pen"
local function find(d: any, id: number): (any, string?)
	for _, p in ipairs(d.bag) do
		if p.id == id then
			return p, "bag"
		end
	end
	for i = 1, d.cap do
		local p = d.pen[i]
		if p and p.id == id then
			return p, "pen"
		end
	end
	return nil, nil
end

local function aliveChar(player: Player): (Model?, Humanoid?)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return nil, nil
	end
	return char, hum
end

function Hold.Drop(st: any)
	if st.hold then
		st.hold = nil
		st.player:SetAttribute(Hold.ATTR, nil)
	end
end

function Hold.Set(st: any, id: any): (boolean, string?)
	if id == nil or id == false then
		Hold.Drop(st)
		return true, nil
	end
	if type(id) ~= "number" or id ~= id then
		return false, "Invalid monster."
	end
	local pet, where = find(st.data, id)
	if not pet then
		return false, "You don't have that monster any more."
	end
	if st.hold and st.hold.id == id then
		return true, nil
	end
	local char, hum = aliveChar(st.player)
	if not char or not hum then
		return false, "Wait until you are back on your feet!"
	end
	local now = os.clock()
	if now - (st.holdAt or -math.huge) < GAP then
		return false, "Slow down a little!"
	end
	st.holdAt = now
	pcall(function()
		hum:UnequipTools() -- both hands are needed
	end)
	st.hold = { id = id, where = where }
	st.player:SetAttribute(Hold.ATTR, string.format("%d:%d:%d:%d", id, pet.s, pet.z, pet.m) .. (if pet.b then ":" .. pet.b else ""))
	return true, nil
end

-- after anything that can change the inventory: still there, and not just put into the pen?
function Hold.Check(st: any)
	local h = st.hold
	if not h then
		return
	end
	local pet, where = find(st.data, h.id)
	if not pet or (where == "pen" and h.where == "bag") then
		Hold.Drop(st)
	else
		h.where = where
	end
end

function Hold.Watch(st: any)
	local player = st.player
	local function clear()
		for _, c in ipairs(st.holdConns or {}) do
			c:Disconnect()
		end
		st.holdConns = {}
	end
	local function onChar(char: Model)
		Hold.Drop(st)
		clear()
		table.insert(st.holdConns, char.ChildAdded:Connect(function(c)
			if c:IsA("Tool") then -- blaster out: snipe strip, training, hotbar slot 1
				Hold.Drop(st)
			end
		end))
		local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 10)
		if hum and hum:IsA("Humanoid") and player.Character == char then
			table.insert(st.holdConns, hum.Died:Connect(function()
				Hold.Drop(st)
			end))
		end
	end
	player:SetAttribute(Hold.ATTR, nil)
	table.insert(st.conns, player.CharacterAdded:Connect(onChar))
	table.insert(st.conns, { Disconnect = clear })
	if player.Character then
		task.spawn(onChar, player.Character)
	end
end

return Hold
