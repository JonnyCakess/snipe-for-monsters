CASTL = { 24, 42, 58, 71, 34, 96, 48, 102, 104, 4, 116, 74 }
NF = 210 FOV = 28 T0 = 2
CAM = function(t) return CFrame.lookAt(Vector3.new(0, 13, -3), Vector3.new(4 - 8 * math.min(1, t / 5) ^ 2, 3.5, -52)) end
EVENTS = { [0] = function(W) W.Remove(5, false) W.Remove(1, false) end, [26] = function(W) W.Flinch(2, 1) W.Flinch(6, 0.8) end, [150] = function(W) W.Flinch(3, 1) W.Remove(7, true) end }
