-- sizes of all block monsters, for Shared/VoxelSizes.luau
local MB = MOD("MonsterBuilder")
for s = 1, #MOD("Config").Species do
  local d = MB.VoxelDims(s)
  print(string.format("DIM %d %.17g %.17g %.17g %s", s, d.h, d.w, d.d, MB.ShapeKey(s)))
end
