# Snipe For Animals — VISUAL REFERENCE (from real gameplay; supersedes all earlier research)

All images are in /home/claude/sfm/research/sfa/ . OPEN THE ONES FOR YOUR AREA WITH THE Read TOOL (it shows
images) BEFORE WRITING CODE, and compare with our current build: sfa/OUR_GAME_CURRENT_bad.png (user called it
"AI slop" — everything in it that is not in the reference must go).

## What is wrong in our current build (OUR_GAME_CURRENT_bad.png)
- Plots are cluttered: lamp posts, paths, grey/beige pad tiles, many small signs, booths everywhere, smooth
  sphere hills, rows of black gate signs down the lane. The real plot is a CLEAN big flat studded green field.
- Range bar + 2X button are shown in BASE mode. In the real game the range stack only shows while TRAINING
  (and the RANGE line while sniping/after a catch). In base mode the top centre shows the tutorial objective.
- Huge "MAX RANGE" text floating near spawn. Real: a modest red crosshair icon + "MAX RANGE" label sitting in
  the lane at the range limit.
- Gates/arches/red barriers/gate signs do not exist in the real game. Remove them.
- Pen pads (grey/beige tiles) don't exist. Animals stand/walk freely on the grass inside a fence.

## WORLD
### Plot (sfa/plot_signs_fence_tutorial_buy_dummy.jpg, my_animals_panel_on_your_plot_signs_pen.jpg,
pen_full_of_pets_player_billboard_leaderboards.jpg, plot_pen_hotbar_animals_chat_catches.png,
plots_overview_player_billboards.jpg, plot_fence_winter_board.jpg, training_ring_dummy_sign_knight_pirate_per_shot.jpg)
- Ground: bright green (#4CE01C-ish) Roblox STUDS everywhere, with a very subtle 2-tone checker of big squares
  (~12–16 studs) in two close greens. Nothing else on the ground (no paths, no tiles).
- PEN: a large fenced rectangle (~60x45 studs) on the plot. Fence = chunky wooden posts (studded brown blocks)
  with 2 horizontal rails; fence upgrades change colour/material (wood → white picket → purple etc.).
  Animals stand/wander FREELY on the grass inside (no pedestals). Each animal has a stacked BillboardGui:
  tiny mutation word in caps in mutation colour ("SILVER", "GOLD", "RUBY", "RAINBOW"), name (mixed case, white
  with dark stroke or rarity colour), tiny size word in caps ("LARGE", "BIG"), "$2.8K/s" green. Small font.
- PLAYER BILLBOARD above each plot: big circular avatar head-shot (Players:GetUserThumbnailAsync HeadShot)
  with a green ring, name above, "$9.86K/s" or "$1.25Qi/s (x2.36)" big green text with dark stroke below.
- UPGRADE SIGNS (sign_upgrade_storm_sun_closeup.png): chunky wooden frame (studded dark-brown border posts),
  inner panel orange/gold gradient; text "KNIGHT >" white caps line 1, "PIRATE" green caps line 2; big rounded
  price button under it: GREEN when affordable, RED when not ("$250K"). Dummy sign at the training area; pen
  capacity sign has blue paw icons ("8 > 10"). The "BUY A DUMMY > WOOD $1" sign is the first one.
- TRAINING: a white dashed ring on the ground (~12 studs) with a dummy standing on a small pedestal at one
  side; the player stands in the ring (a small wooden/blue studded table in front in some frames). Top-left of
  the screen shows "+15 ⊕ / shot" (red number + crosshair icon + white "/ shot").
- GUN SHOP stall (gunshop_stall_leaderboards.jpg, gunshop_stall_free_chest.jpg): wooden studded stall with a
  GREEN/WHITE striped awning, rifles displayed on shelves inside, a shopkeeper NPC behind the counter, a
  "Gun Shop" sign. Next to it the gold voxel FREE chest ("FREE" yellow text + "Ready to claim!").
- LEADERBOARDS: 3 tall dark-navy boards with gold/blue headers (e.g. "LUCKIEST CATCH") on the plot's back
  area/wall (SurfaceGui lists of top players).
- SELL booth (training_hud_sell_booth.jpg): small wooden stall with RED/WHITE striped awning, a classic noob
  NPC inside, big red "SELL" text floating above.
- BOUNTY HUNTER: dark-clothed NPC with yellow "Bounty Hunter" name billboard and a small subtitle.
- Surroundings: plots are bordered by tall brown dirt-brick voxel cliffs with grass tops (studded), voxel
  trees (block canopies). No smooth spheres.
- Ledge (ledge_edge_view_lane.jpg): the plot's front edge has a thin glowing orange/yellow line; beyond it the
  ground drops into the lane valley.

### Lane / valley (lane_from_ledge_shoot_an_animal.jpg, lane_from_ledge_2.jpg, scope_*.jpg, catch_*.jpg,
rare_catch_cinematic_lane.jpg)
- A long straight valley. Floor: 2-tone checkerboard with studs (~8-stud tiles) in the biome colour.
- Walls: TALL terraced voxel hills (several big steps up, each ~6–8 studs) — dirt-brick sides (brown, or
  biome-tinted: pink, grey stone, sand) with grass/biome-coloured studded tops, 2-tone checker on the tops.
- Dark CAVE arches in the walls outlined with light-blue studded blocks.
- Voxel props per biome: block trees (brown trunk, green block canopy), palm trees (desert), pink mushroom
  trees, candy canes, coral, crystals, small rocks, white fence bits, grass tufts.
- Biome banner: when the camera is in a biome, a dark translucent pill shows "🚜 Farm 🚜" (icon + name).
- MAX RANGE marker: red crosshair icon + "MAX RANGE" red text with dark stroke floating in the lane at the
  player's range limit (moderate size).
- NO gates, NO barriers, NO arches across the lane, NO gate signs.
- Wild animals have small labels above them only when targeted/near the scope: rarity in CAPS in rarity
  colour ("EPIC"); tutorial uses a yellow down-arrow marker over targets.

## HUD (training_hud_*.jpg, hud_bottom_left_leave.png, plot_*.jpg, trailer_training_hud.jpg)
- LEFT middle: "Shop" (red basket) and "Index" (blue book) square icon buttons, label under icon, mixed case.
- RIGHT middle: gold/orange square button with blue paw (My Animals).
- TOP RIGHT: LUCKY SNIPE card (purple banner, big clover on its left, dark pill "⊙ 13" or "10 READY", blue
  DETAILS button).
- BOTTOM LEFT: two lines — red crosshair icon + red range ("2.38K", "(x2)" when boosted) + grey gear; then
  green money-stack icon + cash in white/green ("856K", "(x2)").
- BOTTOM RIGHT: small white "NEXT WEATHER EVENT IN 17:53".
- BOTTOM CENTRE: custom HOTBAR — dark rounded square slots with a slot number top-left: slot 1 = the gun,
  slots 2..10 = animals in the backpack (icon + tiny "$2.8K/s" above each slot). Not the Roblox default
  backpack look.
- TOP CENTRE in BASE mode: tutorial objective big white text with dark stroke ("SHOOT AN ANIMAL!",
  "BUY A TRAINING DUMMY!", "BUY A NEW GUN!") + yellow bouncing down-arrow over the target in the world.
- TOP CENTRE while TRAINING: crosshair + "RANGE: 10.1K" (red number), "NEXT: FOREST" (biome name in the
  biome's colour), dark pill bar with red fill and "23 / 25". LEAVE red button bottom centre.
- Floating training numbers: red "+1"/"+100" with crosshair icon above the dummy.
- Server announcements: big white text top centre "An Eternal Antenna Elk is spawning in Alien Planet!"
  (rarity/name coloured). Also Roblox chat system lines: "A Cosmic Thunder Dragon is spawning in Myth!",
  "hamishdown5 caught RUBY COSMIC MAMMOTH (1 in 231,347)".
- Popup "NEW DUMMY UNLOCKED!" (popup_new_dummy_unlocked.png): top centre, dark navy body with a purple header
  "NEW DUMMY UNLOCKED!" + red X; icon, "YOU CAN NOW BUY" small grey, item name in blue, money icon + "1.5K",
  green BUY button, thin yellow timer bar.

## SNIPE (scope_zoom_slider_chat_spawns.png, scope_full.jpg, trailer z_27)
- Full-screen black outside a big circle; circle rim dark teal/blue; thick BLACK crosshair lines across the
  whole circle with a small gap in the middle. "SHOOT AN ANIMAL!" big white top centre.
- LEFT side zoom control: "W" key cap + "ZOOM IN" at top, a vertical RED bar with a red crosshair knob,
  "S" key cap + "ZOOM OUT" at bottom.

## CATCH (catch_*.jpg, reveal_*.jpg, trailer_*.jpg)
1. Vortex swirl at the animal; "Luck x1" top centre (white "Luck", value grows; big values coloured/rainbow,
   clover icons both sides). Biome banner pill visible.
2. Dice row across the middle (pixel dice: rainbow, gold, white), each landed die pops "x5" (colour per die
   type) above it. Bottom black letterbox bar with "CLICK TO SKIP".
3. Egg in the world, "[1 in 68]" big above (white/light text with dark stroke), size word below in its
   colour (BIG green, LARGE blue, HUGE purple, MASSIVE gold, GIGANTIC red, COLOSSAL rainbow), optional
   "X36 LUCK!" yellow above the size word.
4. Reveal: animal in the world with rays; name in CAPS big at the top (mutation word coloured: "SILVER" grey,
   "GOLD" gold, "RAINBOW" rainbow, rest white), rarity mixed case in rarity colour ("Epic", "Mythic"),
   "+$46.8K/s" green-white, size word big at the bottom; bottom black bar "CLICK TO CONTINUE".

## WINDOWS (all: rounded dark charcoal body #2a2d35, thick dark outline, coloured header with diagonal light
stripes, title left in white with dark stroke, red rounded-square X right; section headers are dark pills with
white text; cards are rounded with thick dark borders)
- Gun Shop (gunshop_window_*.png/jpg): GREEN header. Horizontal row of tall cards, background = rarity colour
  (Rare blue, Epic purple, Mythic red, Cosmic violet), name + rarity at top, big 3D gun render, dark pill with
  up to 8 tiny dice icons, wide button: white EQUIP / blue EQUIPPED / price (green if affordable, red if not).
- Shop (shop_*.png/jpg): PURPLE header "Shop" + gold "GIFT!" button with gift icon + red X. Vertical scroll:
  top highlight banner pill ("+10 Lucky Snipes!"), sections: Money & Range (money-stack icons "+$650K", range
  crosshair bundles "+172M Range", tiers with "Good Value"/"Most Value" pills, green Robux price buttons with
  ⬡ robux glyph), Dice Upgrades (Gold/Rainbow/Void/Glitch dice cards in their colours, "ODDS" pill, "+1",
  "0/8" progress, robux price), Lucky Snipe (1/3/10 clover cards), Gamepasses (x2 Cash blue card, x2 Range
  purple card, descriptions), Scaled Egg (green card, odds strip of 6 animals with %, Buy x1/x3/x10),
  Rainbow Egg (LIMITED, rainbow card).
- Animal Index (animal_index_window.png): BLUE header. Left: per-biome rows — big biome card (biome colour,
  name, "(0%)") + grid of small animal tiles (teal, silhouettes "???", caught = coloured) + progress pill
  "0/6". Right column: selected animal card (thumbnail, name, rarity) and reward card ("Scaled Trail +18%"
  with icon) + grey LOCKED / green CLAIM button. Footer: book icon + "Unlocked: 3/162" progress bar.
- My Animals (my_animals_panel*.png/jpg): RIGHT side panel, ORANGE/GOLD header "My Animals"; "ON YOUR PLOT
  10/10"; rows = dark rounded row with thumbnail on rarity-coloured square, tiny mutation caps, name in rarity
  colour, tiny size caps, "$2.8K/s" green, buttons PICK UP (blue) and SELL (red); "BACKPACK 1" section with
  EQUIP (blue) + SELL; big green EQUIP BEST at the bottom.
