CASTL = { 24, 42, 58, 71, 34, 96, 48, 102, 104, 4, 116, 74 }
NF = 1 FOV = 30 T0 = 12
CAM = function(t) return CFrame.lookAt(Vector3.new(0, 13, -3), Vector3.new(0 + math.sin(t * 0.6) * 4, 3.5, -62)) end
EVENTS = {}
