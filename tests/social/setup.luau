SENT = {}
FRIENDS = {}
SERVICES.AnalyticsService = setmetatable({}, { __index = function(_, m) return function(_, p, ...) table.insert(SENT, { m = m, p = p, a = { ... } }) end end })
GROUPS, INGROUP, BADGES, BADGE_DOWN = {}, {}, {}, false
SERVICES.GroupService = { GetGroupsAsync = function(_, id) if GROUPS[id] == "down" then error("down") end return GROUPS[id] or {} end }
SERVICES.BadgeService = { UserHasBadgeAsync = function(_, u, b) if BADGE_DOWN then error("down") end return BADGES[u .. ":" .. b] ~= nil end,
	AwardBadgeAsync = function(_, u, b) BADGES[u .. ":" .. b] = (BADGES[u .. ":" .. b] or 0) + 1 end }
