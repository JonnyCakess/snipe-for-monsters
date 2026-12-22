# SPEC6: scope travel, crossing monsters, lobby/plots pass

User feedback on v5 (screenshot research/sfa/../sfa2 + their message):
"aiming must be exactly like Snipe for Animals, this is way too crowded, I can't see what I'm shooting at.
In SFA when I zoom in I travel through zones. Animals should walk across like in their game.
Also the lobby and plots must mimic their game."

New reference frames: /home/claude/sfm/research/sfa2/ (look at ALL of them), old ones in research/sfa/,
visual spec research/REFERENCE.md. Our v5 crowded scope: research/sfa2/OUR_V5_scope_crowded.png.

## What SFA does (from frames)
- scope_zoom_min_lane_start_one_label.jpg: zoom slider at the BOTTOM = camera at the lane start, LOW
  (about 8-12 studs above the floor), wide FOV (~70), looking straight down the lane. Lane walls tower on
  both sides; caves at floor level along the walls. Only 3-5 animals visible nearby, spread out.
- scope_zoom_max_travelled_to_far_zone_max_range.jpg: zoom slider at the TOP = the CAMERA HAS TRAVELLED
  down the lane to the far zone the player can reach; the red "MAX RANGE" marker is just ahead. Close-up,
  big animals. So zoom is a DOLLY along the lane, not a FOV telephoto.
- scope_zoomed_zone_animals_crossing_4frames.jpg: animals walk SIDEWAYS ACROSS the lane (wall to wall),
  a few per zone, popping out of / into the wall caves. Only ONE small label is shown: the rarity (CAPS,
  rarity colour) of the animal under/near the crosshair. No name labels, no label pile.
- ledge_firstperson_gun_then_scope_min_max.jpg: sequence ledge -> scope min -> scope max.

## Ownership (do not edit files you don't own; ask the lead via your report if needed)
- SCOPE agent: Client/ModeController.luau, Client/Cinematic.luau, Client/UI/* (Hud zoom slider).
- WILDS agent: Shared/WildPath.luau, Client/WildRenderer.luau, Server GameService.luau (herd/spawn/shoot
  parts only), Config.WildPerBiome.
- WORLD agent: Server PlotService, PlotSigns, Build, Decor, DecorExtra, Atmosphere + a preview renderer.
- Shared contract (Config, lead-owned, already added): Config.ScopeTravel (see Config.luau).
