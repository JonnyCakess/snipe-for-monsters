# SPEC8: LEGO studs everywhere, signs facing right

User (v7 feedback): "plot signs need to be facing the correct way. and i want the lego textured floors and walls
not checkerboard. i want the monsters to be that lego texture too. I WANT NO MISTAKES THIS TIME!!!"

## LEGO look (no checkerboard)
- Remove EVERY checkerboard / two-tone tile overlay: the SurfaceGui checkers (Build.checkerGui, floorChecker,
  faceChecker, rowChecker, brick checkers, tile grids, lane floor checker, ledge strip two-tone checker, trench/plaza
  tiles) and any grid of alternating-colour tile parts used to fake a checker.
- Instead: solid-colour parts with Roblox STUDS: Material = Enum.Material.Plastic and
  TopSurface/BottomSurface/FrontSurface/BackSurface/LeftSurface/RightSurface = Enum.SurfaceType.Studs on every
  face a player can see (floors: top; walls/cliffs/steps: the visible side faces + top). Plain Studs surfaces are
  the classic LEGO texture in Roblox. Do NOT use SmoothPlastic on terrain/props that should look LEGO.
- Colours stay as they are now (one solid colour per part: grass green tops, brown dirt faces, orange shooting
  strip, biome colours along the lane). The two tones of a checker collapse to the base tone. A slight colour
  variation BETWEEN separate big parts (e.g. neighbouring wall segments) is fine; no tile pattern.
- Keep: glowing ledge edge line (Neon), tunnel dark interiors (black, SmoothPlastic ok), light-blue tunnel rims
  (studded), grass drips (studded), signs' text SurfaceGuis, billboards, leaderboards, UI.
- Monsters (MonsterBuilder / ModelKit, used by wild monsters, pen pets, training dummies, catch cards' 3D
  previews): every part Plastic + Studs on all six faces (eyes/neon accents/particles keep their special material).
  Guns may stay as they are unless they use the same helper.

## Signs
- Every sign on a plot (upgrade signs, dummy sign, pen capacity sign, gun shop boards, sell stall board, chest
  label, tutorial sign, quest board, leaderboards) must face where the player reads it from, with text NOT mirrored.
  Plots are unrotated (origin CFrame.new(x, 0, 36)); players spawn at plot-local (4, 15.5, 90) facing -Z and walk
  toward the lane (-Z). Decide per sign from the layout which side the player approaches from; check the SurfaceGui
  Face vs the part's orientation in code (a SurfaceGui on Face=Front reads correctly when the viewer looks along the
  part's -LookVector... verify with the renderer, which draws SurfaceGui text: add a check that renders each sign
  head-on from its intended viewing side and confirm the text is readable, not mirrored).

## Verification (mandatory)
- Renderer (research/renderer) must draw Studs surfaces (it already has a stud pattern for studded faces: make sure
  it reads all six surface types) and must show no checker overlays.
- Add a dump check script: count SurfaceGuis that are checkers (should be 0), count parts whose visible faces are
  not Studs (report by folder), and list every sign with its facing direction.
