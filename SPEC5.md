# SPEC5 — narrow canyon, plots on the rims, shared sniping ledge, mouse-aim (v5)

User feedback on v4 (screenshots: research/sfa/OUR_GAME_V4_lobby.png, OUR_GAME_V4_lobby2.png,
OUR_GAME_V4_scope.png): "I want the whole lobby to look like Snipe For Animals", "the lane is too wide, make it
match the other game", "why can I move when I aim down the sights?", "my mouse should move while sniping".

Real game (OPEN these with the Read tool): research/sfa/ledge_head_view_narrow_canyon.jpg (standing at the
canyon head: a NARROW canyon ~80 studs wide straight ahead, glowing orange ledge line across), 
rim_path_along_canyon_plots_right.jpg (the ledge line + orange path run ALONG the canyon rim, canyon with caves
on the left, plots/pens on the right, leaderboards ahead), tutorial_hunt_first_animal_head_ledge.jpg (tutorial
"HUNT YOUR FIRST ANIMAL!" sends you to the head ledge), plots_compact_billboards.jpg, training_table_sell_close.jpg,
pen_full_of_pets_player_billboard_leaderboards.jpg, my_animals_panel_on_your_plot_signs_pen.jpg. Also the v4
mistakes: OUR_GAME_V4_lobby*.png (huge 860-wide funnel, neon flat greens = SurfaceGuis with LightInfluence 0,
empty oversized plots, giant featureless highland slabs).

## Layout (Config.luau — DONE by lead, read the layout section)
- Canyon: x within ±Layout.LaneHalf (40), floor top Y 0, z from LaneStart (-8) to Config.LaneEndZ(). No funnel.
  Config.LaneHalfAt(z) returns 40 everywhere (WildPath uses it).
- Canyon HEAD plaza: z 0..Layout.HeadDepth (44), x ±Layout.HeadHalf (160), top Y = Layout.RimY (12). Its front
  edge (z = 0) is the shared SNIPING LEDGE with a glowing orange line; Config.SnipeSpot(i) gives the world stand
  position + camera position for plot i's sniper (six spots side by side, 11 studs apart, each a green glowing
  "snipe zone" pad of radius Config.SnipeSpotRadius).
- Plots: Config.PlotOrigin(i) is now ROTATED. Plots 1-3 on the left rim (world x < -40, facing +X), plots 4-6 on
  the right rim (facing -X); each occupies Layout.PlotRun (126) of rim along -Z starting at z = -6. Plot-local
  frame unchanged (local z = 0 = front edge on the canyon rim, local +z away from the canyon, local x ±60).
  ALL plot code must use CFrame maths (origin * localVec, origin * CFrame, origin:VectorToWorldSpace(dir)) —
  never origin.Position + local.
- Rim path: an orange studded path along both rims (behind the ledge line) from each plot to the head plaza.
- Behind/around everything: canyon walls/highlands that look like the reference (terraced voxel dirt with grass,
  trees, close and tall — not giant flat slabs), so no flat infinite plane is visible.

## Must-fix
- SurfaceGui LightInfluence = 1 on every world SurfaceGui (checkers etc.) — v4's 0 made everything neon/flat.
- Plots compact & dense like the reference: the pen takes most of the plot; signs, training ring, dummy, sell
  booth, gun shop stall, chest, bounty hunter close together; leaderboards against a tall dirt cliff/back wall.
  Less empty lawn.
- Sniping controls (PC): moving the mouse aims the scope directly (no click-drag): MouseBehavior.LockCenter
  + MouseIconEnabled=false while scoped and not in a cinematic/UI; left click shoots; holding Left Alt or
  Right mouse button frees the cursor (MouseBehavior.Default + icon) to click UI; Q leaves. Touch: drag-aim as
  before. Gamepad unchanged.
- No movement while scoped/training: Humanoid WalkSpeed 0 + JumpHeight/JumpPower 0 (restore exact previous
  values on leave), controls disabled, HRP anchored, and ContextActionService sinks W/A/S/D/arrow movement at
  high priority (W/S still zoom via UserInputService:IsKeyDown).

## Ownership
- WORLD-PLOT: Server/PlotService.luau, PlotSigns.luau, Build.luau (add-only), Atmosphere.luau
- VALLEY: Server/Decor.luau, DecorExtra.luau
- CLIENT: Client/ModeController.luau, Cinematic.luau, WildRenderer.luau, Effects.luau, Main.client.luau,
  and in UI/Hud.luau ONLY the LEAVE label (keyboard: show "LEAVE (Q)").
- SERVER: Server/GameService.luau (tutorial anchor/target names if needed, anything using plot origin maths).
- Lead owns Shared/Config.luau and Shared/WildPath.luau (report bugs, don't edit).
Every edited file must pass `/tmp/luau/luau-compile --null <abs path>` (run from /tmp).
