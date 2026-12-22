local Net = {}
function Net.Get(n) return { OnClientEvent = { Connect = function(_, f) if n == "WildSpawn" then SPAWN_CB = f else REMOVE_CB = f end end } } end
return Net
