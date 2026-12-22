# SPEC4 — ONE shared lane for the whole server (+ "make it better")

The user played v3 (screenshot: research/sfa/OUR_GAME_V3.png) and said: "didn't I say no mistakes? I want there
to be only 1 lane for the whole server not 1 for each player. make this better". Problems visible in the
screenshot: six parallel lanes; the whole map is a flat slab floating on an endless flat green plane (no
surroundings); lanes look like stripes; the world reads as thin and empty.

Real game (research/sfa/ledge_edge_view_lane.jpg, plots_overview_player_billboards.jpg,
research/sfa/plots_row_ledge_side.jpg): ONE valley; the players' plots sit in a row on the rim at the head of
the valley; the rim has a glowing orange/yellow ledge line; everyone shoots into the same valley and the same
herd of animals.

## New layout (already written in Shared/Config.luau and Shared/WildPath.luau — read both)
- Plots unchanged: Config.PlotOrigin(i) = (i-3.5)*140 on X, z 0..120, plateau top Y = 12 (plot-local Layout).
- The valley is now in WORLD coordinates and shared: floor top Y = 0 from z = Layout.LaneStart (-8) to
  Config.LaneEndZ() (≈ -1988). Floor half-width = Config.LaneHalfAt(z): 430 at the mouth (covers all six plot
  fronts) narrowing linearly over Layout.FunnelLen (330) to Layout.LaneHalf (60), then constant.
  Biomes: Config.BiomeZ(b) / Config.BiomeAt(z) unchanged numbers (now world z).
- Terraced walls climb from the floor edge to Layout.WallTop (34) on both sides, following the funnel (angled
  wall segments in the funnel). Beyond the rim: surrounding studded voxel highlands/cliffs/mountains so there
  is NO endless flat plane visible anywhere (also behind and beside the plot row and past the valley end).
- Wild monsters are a SHARED server herd: Config.WildPerBiome (5) per biome for the whole server.
  WildSpawn payload is now `{ id, s, b, seed, t0 }` (t0 = workspace:GetServerTimeNow() at spawn) sent to ALL
  players (full list on join, singles on respawn). Positions are computed on every client with
  WildPath.At(w, workspace:GetServerTimeNow()) — identical for everybody. WildRemove(id) goes to ALL players
  when anyone captures it. Shoot(wildId): first valid request wins; others get {ok=false, reason="GONE"}.
  Range gating per shooter as before. Spawn announcements (Mythic+) go to ALL players.
- Sniping: each player snipes from their own plot's ledge (plot-local SnipeCam) but the camera's default
  yaw/pitch looks at Config.ValleyFocus (valley centre), and yaw limits are centred on that direction.
- MAX RANGE marker: one per client at the far edge of the client's last unlocked biome, centred at x = 0.

## Ownership
- VALLEY: Server/Decor.luau, DecorExtra.luau (new entry `Decor.BuildValley(parent)` building the whole
  shared valley once, and `Decor.BuildWorld(parent)` = surroundings). Keep v3 per-lane builders unused or
  delete them.
- PLOTS: Server/PlotService.luau, PlotSigns.luau, Build.luau (add-only), Atmosphere.luau — call
  Decor.BuildValley once (not per plot), plot fronts become the valley rim: one continuous cliff face from the
  plateau (Y 12) down to the valley floor (Y 0) along z ≈ -8..0 across the whole plot row, one continuous
  glowing ledge line, no per-plot lane mouths/banks. SetRange no longer drives anything per plot (keep no-op).
- SERVER: Server/GameService.luau (+ DataService if needed): shared herd per above.
- CLIENT: Client/WildRenderer.luau, ModeController.luau, Cinematic.luau, Effects.luau, Main.client.luau:
  render the shared herd with WildPath (world coords), WildRemove from anyone, snipe camera focus, MAX RANGE,
  tutorial arrows over nearby wilds, Cinematic uses world positions.
- Shared/Config.luau and Shared/WildPath.luau are DONE (lead). Don't edit them except to fix a real bug (say so).
Every edited file must pass `/tmp/luau/luau-compile --null <abs path>` (run from /tmp).
