PETS = { { 24, 1, -14, 34, 2.6 }, { 71, 1, 6, 30, 3.4 }, { 58, 1, 16, 38, 2.4 }, { 42, 1, -2, 42, 3 }, { 8, 1, -24, 44, 3.3 }, { 48, 1, 10, 50, 3 }, { 34, 1, -26, 26, 2.2 }, { 146, 1, 24, 28, 3.6 }, { 102, 1, 24, 48, 3 }, { 21, 1, -10, 50, 3.1 } }
FOV = 50 NF = 150 SEED = 5
CAM = function(t) return CFrame.lookAt(Vector3.new(-37 + 5 - t * 0.5, 19, 56 + 9 + t * 0.6), Vector3.new(-37 - 0.5, 14.8, 56 + 33)) end
HMOVE = function(t) return if t < 1.6 then 1 else 0 end
HERO = function(t) local q = math.min(math.max(t, 0), 1.6) return Vector3.new(-37 + 0.5, 15, 56 + 14 + 3.6 * q) end
