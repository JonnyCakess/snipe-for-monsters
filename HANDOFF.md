# HANDOFF: read this first when continuing in a new chat

Roblox game "Snipe for Monsters": a sniping game in the style of "Snipe For Animals" with our own name, monsters, guns and art.
Repo: JonnyCakess/snipe-for-monsters (main). Update this file every time a version ships or the user decides something.

## How the user likes to work
- Builds, plays and sends screenshots. Demanding about quality ("no mistakes"), wants parallel builders ("swarm it"), plain words, no jargon.
- Said on Dec 22, 2026: do not wait for approval between monster zones, just keep going; continue automatically when usage comes back.
- Wants: scary monsters, not cute; LEGO studs on everything; nothing that looks "AI made" (no glow and sparkle on everything; real weight in animation).
- Ask before spending money, publishing the game, or taking control of their screen or Studio.

## Design decisions to keep
- One lane for the whole server; plots in one row in front of it with a big grass gap; signs face the lane; no checkerboards, no sniping pads.
- Green/red sign buttons instead of floating E prompts where possible; lucky snipe every 200 snipes, toggled with E; caught monsters walk around in the pen.
- Players spawn at the front of their plot. Leaderboards right of the lane. "Monster Hunter" gives quests.
- Bought eggs go to the inventory, get placed in the pen (max 3) and opened there; they always beat the player's best monster.
- Tags stay until the user removes them; OG is given by hand. Admin menu on F2.
- Robux: 19 product ids and 3 pass ids are in Config (v20.1, Dec 23, from the user's file SnipeForMonsters_with_Robux_IDs). The game must be published to the
  experience those products were made in. The server prints [SHOP CHECK] lines comparing them with Roblox. Music needs Creator Store ids in Config.SoundIds.

- Dec 22: user approved a slower game (last zone about 27 h of play instead of 3). The user said NO REBIRTHS (final, do not offer again). Automatic pen swapping was offered and not approved:
  do not build them unless the user says so. Open decisions are listed in research/PLAYTEST_REVIEW.md.

## State
- Shipped: v17 (Dec 22): 88 monsters (zones 1-10 complete, all 18 bosses), scope flies to the furthest zone in range, music, new dice, new gun drop,
  slower economy, guide steps, odds windows, performance work, 3D shop, placeable eggs. Monster packs are split by zone (RANGE, SUFFIX, SKIP in pack_models.py).
- v18 early build (Dec 22, 21:37): new look (WorldArt, PlotLook, DetailLod, Atmosphere/Grade, ZoneDress + PropKit scenery, Vfx) and Blender monsters for zones 1 to 15 plus all bosses. Five packs: guns, dummies, props, monsters 1to6, 7to18.
- The user asked me to import: all five packs are imported and saved in C:\\Users\\ajvic\\Documents\\SnipeForMonsters\\SnipeForMonsters_v18.rbxlx (18 MB; his Explorer's Documents is OneDrive, a different folder). Playtest started fine: monster model, catch effect, lobby and stalls correct. Frame rate not measured.
- v19 (Dec 23): ALL 144 monsters done; glossy UI on every screen (UI/Gloss.luau is the shared kit, research/UI_RESEARCH.md the rules, Theme.Glossy=false turns it off);
  growing egg after a shot (EggShow, research/EGG_GROWTH_*.md, tests/egggrow): one hit per size, rests 41 to 90 % of screen height; the tutorial banner no longer covers the name tag.
- tools/merge_models.py carries models the user already imported (saved .rbxlx from their Documents/SnipeForMonsters folder) into a fresh place file, so only new models need importing.
  v19 was built that way: it holds all imported models except 33 new or repaired ones, which are in SFM_monsters_v19_new.glb.
- v19.1 (Dec 23): hotbar slot 1 shows the gun the player holds (UI/GunView.luau, shared with the gun shop); gun drop: joints found by the parts they
  connect (Avatar Joint Upgrade), simple drop for unknown rigs, fixed welds instead of WeldConstraints in the falling copy, 1.3x slower. All 144 models are in the file.
- v20 (Dec 23): BACKPACK button and window (UI/PanelBackpack.luau); HOLD shows a monster in both hands to everyone (Server/HoldService.luau rules,
  player attribute SFM_Hold, Client/HoldPet.luau draws it; H puts away / takes out). Only for show, never saved. tests/hold. Not tried in Roblox yet.
- v20.2 (Dec 23): the free chest is a DAILY CHEST (once a day, resets with the daily quests, sign shows the countdown); eggs are first in the Robux shop.
  v20.3: the chest gives 30 min of 2x + 1 Lucky Snipe. The user chose this and to leave the game speed as it is.
  Simulated effect of the daily chest: last zone about 37 h of active play instead of 27 h for a steady player (before the bigger reward; user told, fine with it).
- v20.4 (Dec 23): monsters from the Robux Monster Egg carry pet.b (percent better than the best one at hatching) and show "EGG +250%" over the monster,
  in My Monsters, Backpack and in the hands. Display only; monsters hatched before v20.4 have none.
- v20.5 (Dec 23, user asked): Monster Egg monsters keep up: always at least pet.b % above the best monster that is not from such an egg (GameService keepUp),
  only upwards. Eggs from before v20.4 get the percent that fits (nameOldEggs).
- v20.6 (Dec 23, user asked): easier hits. Config.HitEasy (grow, px, touchPx), ModeController castCenter + WildRenderer.NearRay, tests/hit. The rim lights up by the same test.
- v21 (Dec 23, user asked): walkable tutorial that shows instead of telling. Client/Tutorial.luau (steps), Client/TutorialTrail.luau (LEGO arrows), UI/TutorialArt.luau (hand, keys, stick), tests/tutorial, research/renderer/tutorial. Data field tutSkip, action SkipTutorial. Help window no longer opens by itself; REPLAY TUTORIAL is in Help and Admin > SERVER. Not yet seen in real Roblox.
- User prefers the Shop button red. Not checked in Roblox: v19 UI motion and touch, egg sequence, frame rate, zones 13 to 18 on their floors.
- Monster models: species id = 8 x (zone - 1) + 1..8; every 8th is the zone boss. Bosses done for all 18 zones.
  All 18 zones are done.
- Not checked in real Roblox yet: the three pack files, guns in the hand, dummies, frame rate with many 3D models.
- Later: save the packs to the user's Roblox account and set Config.MeshPackAssetIds etc., so new versions need no import; music; publishing.

## How to build
- Luau source in src/, `python3 pack.py` writes SnipeForMonsters.rbxlx (not in git).
- Models: `pip install bpy`, scripts in tools/blender, style rules in research/BLENDER_STYLE.md.
  `pack_models.py monsters guns dummies` writes models/packs/SFM_*.glb (monsters: TEX=512 BOSSTEX=1024 MAXT=6000 FAR=2000).
- Each zone: 7 monsters, at most 6000 triangles each, all different, contact sheet zoneNN.png sent to the user.
- Studio import: File > Import 3D, Merge Meshes off, leave the models where they land; Shared/ModelImport.luau files and turns them.
- Tests: tests/mesh/run.sh, tests/eggs/run.sh, tests/shop3d, tests/gundrop, tests/balance, tests/perf (each has run.sh). Layout check and previews: research/renderer (check_v8.py --refresh, render.py, gui/gui_render.py, bullet/). They need the Luau command line tools.
- The rest of the game is documented in README.md and SPEC*.md.

## Other helpers
- Dec 22: ChatGPT was invited through a Jetpost note ("Snipe for Monsters: jobs for ChatGPT") to build zones 18 and 17 backwards on branch `chatgpt-zones`,
  or to make icon, music and page text. Check the note's chat before starting zones 17 and 18. Review its work like any outside code; never merge unread.
