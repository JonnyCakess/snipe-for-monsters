SENT = {}
FRIENDS = {}
SERVICES.AnalyticsService = setmetatable({}, { __index = function(_, m) return function(_, p, ...) table.insert(SENT, { m = m, p = p, a = { ... } }) end end })
