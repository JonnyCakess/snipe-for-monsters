# SPEC7: plots in FRONT of the lane, tunnels, more monsters

User feedback on v6:
"I want the pets to walk through the tunnels just like the other game and there needs to be more pets in
each zone, 3 isn't going to cut it. Also I hate the plots on the side of the lane, fix that, they should be
in the front of the lane."

Reference frames: research/sfa/ (plots_overview_player_billboards.jpg, ledge_head_view_narrow_canyon.jpg,
tutorial_hunt_first_animal_head_ledge.jpg, plots_*, rim_path_*), research/sfa2/ (plot_ledge_path_players_
sniping_from_ledge.jpg: players stand on the orange ledge in front of their plot; lower ground in front with
caves in the dirt face; scope_* frames: animals come out of / go into wall caves). Renderer:
research/renderer (python3 render.py ..., see its README/report) – USE IT, look at your renders vs references.

## Layout (Config.luau, lead-owned, ALREADY UPDATED – read Config.Layout, PlotOrigin, SnipeSpot, CaveRowZ, Tunnel)
- World units: lane floor top Y 0, plot plateau top Y 12 (RimY). Lane runs toward -Z.
- PLOTS: 6 in ONE ROW, side by side along X, all facing -Z (down the lane). Plot i origin =
  CFrame.new((i-3.5)*136, 0, 0), NOT rotated. Plot-local: x -63..63, z 0 = front edge (ledge), plateau z 0..110,
  back cliff z 110..128. Plots 3 and 4 leave a 10-stud gap at x = -5..5 (centre of the row = lane axis).
- LEDGE: one continuous orange checker path with the glowing white/yellow edge along the whole row front
  (world z 0..8, x -400..400), like SFA. Each player snipes from their OWN plot: snipe pad at the plot's front
  centre = Config.SnipeSpot(i) (plot-local (0, 12, 5)). The shared Bounty Hunter stands on the ledge at
  world (0, 12, 5) in the gap between plots 3 and 4 (PlotIndex 0).
- FRONT TRENCH: lower ground (floor Y 0, studded checker grass) in front of the whole row: z -24..0,
  x -400..400. Its back face is the plots' plateau front (z = 0, Y 0..12, dirt-brick + grass drips, with SFA
  caves). Its front face (z = -24) rises as terraced hills/cliffs for |x| > 40; at |x| < 40 the LANE leaves it.
  Ends at x = ±400 closed by cliffs.
- LANE: x -40..40, from z = -24 (LaneStart) to Config.LaneEndZ() (-2004). Terraced walls on BOTH sides along
  the WHOLE lane (no plots beside it any more), Decor style (first step top 12, up to 34, highlands behind).
- TUNNELS: biome b has Config.WildPerBiome (= 7) tunnel rows; row k at world z = Config.CaveRowZ(b, k).
  At each row there is a cave OPENING in the left wall (x = -40) AND in the right wall (x = +40): width
  Config.Tunnel.width (along z) = 12, height 13, a real hole (no wall part across it), dark tunnel interior
  going Config.Tunnel.depth = 16 studs into the wall (dark/black box walls, so a monster walking in vanishes into
  darkness), light-blue studded rim around the opening like SFA. No other caves on the lane walls (props must
  keep clear of the openings).
- SCOPE camera starts in the lane mouth (Config.ScopeTravel.startZ = -26) and dollies down the lane (v6).

## Ownership
- WORLD-PLOT: Server PlotService.luau, PlotSigns.luau, Build.luau, Atmosphere.luau. Builds: plots row, ledge
  path (whole row), plateau front face z = 0 (Y 0..12) across x ±400 incl. a few decorative caves, gap fillers,
  pads, Bounty Hunter, back cliffs behind the row (z 128.. ~150, x ±400), side ends of the plateau at x = ±400.
  Remove the v5 head plaza / rim / canyon-face code. Keep all exported APIs (SpawnCFrame etc.).
- VALLEY: Server Decor.luau, DecorExtra.luau. Builds: trench floor z -24..0 x ±400 (Y 0) and the trench front
  hills (z ≤ -24, |x| > 40) and trench end walls (|x| ≥ 400, z -24..0), the lane floor + walls with the tunnel
  rows, highlands, mountain ring all around (behind the plots too, beyond z 150 / |x| 400).
- WILDS: Shared WildPath.luau, Client WildRenderer.luau, GameService herd parts.
- CLIENT: Client ModeController, Cinematic, UI/*.
Boundaries above are exact; do not build in another owner's region. Compile with /tmp/luau/luau-compile --null.
