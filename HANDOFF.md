# HANDOFF: read this first when continuing in a new chat

Roblox game "Snipe for Monsters": a sniping game in the style of "Snipe For Animals" with our own name, monsters, guns and art.
Repo: JonnyCakess/snipe-for-monsters (main). Update this file every time a version ships or the user decides something.

## v33 (Dec 27): THE BONES ARE IN. All 150 imported in Studio (with the user's permission), first seen walking in real Roblox (S005 S013 S098 S021)
- Studio hangs all bones of a pack under one RootPart. `tools/titan/place.py saved.rbxlx out.rbxlx` moves them into each monster's MeshPart and removes the old bone-less mesh (far copy _LO kept). NEVER skip it after an import.
- NEW MODEL SOURCE for merge_models.py: models/saved/SnipeForMonsters_v33_bones.rbxlx.gz (instead of v25). It must print kept {'G': 84, 'D': 92, 'P': 432, 'M': 750} (M 1350 the first time, with the empty shells).
- The command bar in Studio asks the user to type "I trust this code": his to answer, so work through saved files instead.

## v32 (Dec 27): PROJECT TITAN, everything that can be done without Studio (user: "finish it alll then I will review everything")
- State of every phase: research/titan/REPORT.md; per monster: SPECIES_REPORT.csv.
- MonsterMotion: HABITS (14 idle moves), `Motion.Signature(s)` one favourite per species, naps, `m.mood` = what head / jaw / arms / tail / wings / one foot do (CreatureRig reads it).
- EggShow `_entrance`: eight ways out of the egg by gait, same times as before. Cinematic: the caught monster digs in, then the vortex pulls it up and spins it faster.
- PenLod: with bones it steps when it turns. PenEggs: Rainbow floats and turns, Monster Egg is knocked from inside.
- OPEN: import test in Studio by the user (TITAN_test_4.glb), then the six packs; phone frame time; his review.

## v31 (Dec 27): the user: "I want the screen to move farther back the bigger the egg is to give it that suspenseful effect"
- EggShow `_pull`: PULL 0.88 * size ^ 0.62 (Titanic = 1.63 x as far as size 1). Hit slams to ~90 % of the screen, 0.12 s later the camera backs away for 0.5 s; the egg at rest still climbs 44 -> 63 %.
  A ray keeps it out of walls behind it. Reduced motion: camera still. This replaces the old rule "camera never moves between landing and hatch" (tests/egggrow updated).

## v30 (Dec 27): claws through the shell, footsteps, held things (user: "Just keep working on everything else" = did not say yes to taking over Studio)
- EggShow `_claws/_clawPose`: at crack 2 and 3 a hand of three claws comes through the hole, hooks and pulls. Same claws for every egg (no spoiler). Works with the OLD meshes too.
- `Client/Footfall.luau`: thud + dust on the beat of the feet (max 9 a second, near and heavy first; sounds mon_stomp / mon_step / mon_patter in Audio). Works with the old meshes too.
- skin.py `held()`: what a hand holds moves with the hand (club, balloons, ball); far bone monsters move their limbs every other frame.
- All 150 packs: `for r in 1-25 26-50 51-75 76-100 101-125 126-150: skin.py TITAN_pack_$r.glb $r` (needs /tmp/titan from dump_parts + rig). Not sent to the user yet: first the test with TITAN_test_4.glb.
- Rollback of the bones: commit 6d5e056 = v28.1 (the git tag could not be pushed).

## v29 PROJECT TITAN: bones (Dec 27; the user's spec = "Ultimate creature animation overhaul", phases TITAN-0..11)
- Finding: every monster was ONE stiff mesh, so legs could not move. All 150 came from our own Blender scripts, so the joints were recovered from there.
- Tools (tools/titan): `dump_parts.py` (runs the build scripts, saves parts to /tmp/titan/parts), `rig.py` + `rig_fix.py` (joints, corrections per species), `sheet.py` (colour sheets = debug view),
  `skin.py OUT.glb 1-150` (same mesh and texture as in the game packs + bones; also writes Shared/CreatureProfiles.luau when all 150 are made), `film.py` (films/strips of walking).
- Runtime: `Client/CreatureRig.luau` on top of MonsterMotion. Foot planting is analytic (distance walked), two-bone legs, no rays. Pose / Flail (shot, held) / Curl (in the egg) / Scale / Of(model).
  Used by WildRenderer, PenLod, HoldPet, EggShow, BossShow. NO BONES IN THE MESH = everything exactly as v28.1 (that is the rollback: do not import, or Config.UseMeshes; git tag v28.1-before-titan).
- Tests: tests/titan/run.sh (150 species walk + stand, + real lane code with bones). research/titan/{rigs.json,SPECIES_REPORT.csv}.
- STATE: the game still has the OLD meshes. Test packs TITAN_test_1.glb / TITAN_test_4.glb are in the user's folder. UNKNOWN until imported in Studio: does File > Import 3D keep bones from this GLB, also with several
  rigs in one file; do bones scale with MeshPart.Size (code sets them itself either way); real cost on a phone.
- Next: import test -> pack all 150 (skin.py ranges, ~108 MB total, split in 4+) -> import -> save place -> new merge source. Then TITAN-6 (claws through the shell first), 7 audio footsteps, 9 performance.

## TIKTOK 3 "one run of the whole game" (Dec 25): real game screens in 9:16 (gun drop, shot, dice board, egg, training, 4 mini games, flight through 18 zones). tools/trailer/{cut3.py,audio3.py,dice.py,cut.sh}, research/renderer/guifilm/scene_mini.luau

## TIKTOK 2 "What is hiding in ZONE 18?" (Dec 24): `tools/trailer/cut2.py` + `audio2.py` (run from /tmp/film), hatch part = tools/anim/hatch/film.py --aspect 0.5625. Race through all zones, reveal at the end, 26 s.

## v28 BETTER ANIMATIONS (four animators, Dec 24; brief: tools/anim/TEAM.md)
- Hatch (EggShow, Cinematic, Dice, Card): layered light rays; a zig-zag crack races round the shell, the lid lifts; big shell pieces with an inside, black silhouette of the monster in the light, it slams down, words land one after the other, it lunges at the camera and keeps breathing. EGG_SHOW is 0.15 s longer than v27.
- Monsters: new `Client/MonsterMotion.luau` (maths only): eight gaits (table GAITS, one letter per species, new species get one from size and feat), idle, panic, struggle. Used by WildRenderer, HoldPet, BossShow. Offsets are visual only; tests/perf and tests/hit check that what you see is what you hit. Script time on the bench: +1 % to +22 % by scene (scope +17 %).
- Guns: BulletCam impact beat, scope kick, SO CLOSE! at a near miss, training dummy whips back and COMBO, gun drop catch.
- Menus: one shared spring in `UI/Theme` (Spring / Punch / Shake / Enter / Leave / Burst / Nudge), flying money, popups one at a time. tests/motion.
- Robux shop: jump to a section uses real pixels now.
- Film tools of the animators: tools/anim/{hatch,monsters,guns}, UI films research/renderer/guifilm (they expect their working folders in /tmp/team and /tmp/guifilm).
- Not seen in real Roblox by Claude.
- v28.1: the GAMES button was hidden until the tutorial was done (tutorial >= 5), so it was missing with a fresh save (every new local file). Now it is there for everybody who trains. Checked in tests/motion.

## v27 THE NEW HATCH (research/EGG_HATCH_VIDEOS.md)
- `EggShow`: soft light rays (`_rayPose`, Beams, own part) from the settled egg to the end of the reveal; the egg rocks; 3 glowing cracks with a hop and light beams (`_leak`); swell, white hot (`_heat`), implosion, burst. Rarity >= 5 or z >= 5: ball of light for 1.15 s (`_coreStart` / `_corePose`), `EggShow.HatchTiming(rarity, z)` = seconds from burst to reveal. Camera leans in at the cracks, cuts under the white, face first for rare ones. `fx.rays` = 14 PC / 10 phone / 8 LITE / 0 OFF.
- `UI/Dice.white` draws the white screen under the words. `Card` has no 2D rays any more when the monster is staged; `Vfx.Reveal` has no frame brackets.
- `MonsterBuilder.BuildEgg`: 13 layers of 3 crossed blocks, the monster's own pattern (patches / stripes / half), horns, ears or spikes by feat.top. Part order never depends on the mutation.
- Times: planTail gap 0.26 / burst 0.95 (quick 0.15 / 0.5, tap 0.14 / 0.5). `GameService.EGG_SHOW` and `showSeconds(s, ...)` follow (tests/egggrow compares).
- Not yet seen in real Roblox by Claude. Pictures: `research/renderer/egg/grow_strip.py`.

## v26 MINI GAMES while training
- GAMES button on the training screen (after the tutorial) -> window on the left (not a panel, the dummy keeps being shot): whack, run, memory, catch. `UI/MiniGames.luau`, rules + star scores + prizes in `Config.Mini`, server `MiniService.luau` (Actions MiniStart / MiniEnd; prize = 5/15/30/60 dummy hits by stars, never more than 2 hits a second, no prize when not training). Best scores in d.mini.
- Pictures and bots: hud_shots.py --snaps mini-pick,mini-whack,mini-run,mini-memory,mini-catch,mini-done,mini-bots. Test: tests/social/test_mini.luau.

## TIKTOK TRAILER (Dec 23): `tools/trailer` (runs from /tmp/film)
- film.c = fast software camera (1080x1920, about 1 s a frame), eng.py loads the real world dump (/tmp/dw.txt = research/renderer/bundle.py + EventService.Dress) and the .glb models, cut.py = the 13 shots (`cut.py still hook@1 ...` for test pictures, `cut.py go` renders one mp4 per shot, `cut.py go plot` one shot), audio.py = original beat + sounds (150 bpm, 0.4 s a beat), eggs.py = 3D eggs. Join with ffmpeg concat -c copy.

## v25 WINTER EVENT "Nightmare Winter" (Dec 23 2026 - Jan 11 2027 New York time)
- All numbers in `Config.Event` (dates, monsters, candy, shop). Species 145-150 (event = true) are appended behind the 144: never reorder or remove them. They are not in the Index; pet.x (Config.EventX) makes them worth the zone they were caught in.
- `Server/EventService.luau` (candy in d.ev, Action EventBuy, snowy lobby Dress on/off, New Year), `Client/Winter.luau` (snow, fireworks), `UI/PanelEvent.luau`, WINTER button in Hud. Every second boss fight is Krampus (fight.boss = 19, attribute SFM_BossEvent); first win gives the Krampus monster.
- Admin events: KRAMPUS FIGHT, +1000 CANDY. Name tag FROSTBITTEN (Config.Tags FROST, d.frostTag). No candy cane gun skin was made.
- Meshes: `models/packs/SFM_winter_monsters.glb`. The user must import it once in Studio (File > Import 3D). Until then the six are brick models. Done on Dec 23.
- Tests: tests/social/test_event.luau. After adding species run `tests/perf/run.sh --dims`.
- v25.1 (Dec 23, tested by Claude in his Studio: snow, Krampus fight, shop, import all work): he has imported the winter pack; the merge source is now `models/saved/SnipeForMonsters_v25.rbxlx.gz` (M 750), NOT v21. Fixed: an exact hit on a monster lost the shot (castCenter asked a RaycastResult for .boss; tests/hit/test_cast.py), ZoneDress clamp error in zone 2, aim up to 45 degrees. Monster Egg in the event shop: 2500 candy, one a day (item.daily, ev.last). Glossy cards + 3D items in PanelEvent (Look.Jelly / Look.Picture), used by PanelRewards too. Event monsters get no crown.
- [SHOP CHECK] in his Studio showed Cash Pack 18 instead of 20 and Cash Pile 44 instead of 48 on Roblox (perhaps more): told him, prices are his.
- v25.2: code KRAMPUS = 100 candy canes, ends with the event.
- Next event: new Config.Event id + dates, append new species, change EventService.Dress.

## START HERE in a new chat (written Dec 23, 2026, 10:40 ET)
Latest file sent to the user: **v24.1** (aim fix) on top of v24 (rewards window: login streak + group gift, badges, like card, 4 more codes, GIFT button hidden; v23 = weekly boss, friends, quit tracking). Pushed. Nothing is half-built and no builder is running.
Setup of a fresh workspace:
1. Attach the repo JonnyCakess/snipe-for-monsters with push access, clone it, and work in a copy at `/home/claude/sfm` (tests and renderers have that path written in).
2. Luau tools go in `/tmp/luau/` (luau, luau-compile, luau-analyze): release zip `luau-ubuntu.zip` from github.com/luau-lang/luau/releases. Compile check with ABSOLUTE paths:
   `/tmp/luau/luau-compile --null $PWD/<file>`.
3. Build a file for the user: `python3 pack.py`, then
   `gunzip -k models/saved/SnipeForMonsters_v21.rbxlx.gz` and
   `python3 tools/merge_models.py SnipeForMonsters.rbxlx models/saved/SnipeForMonsters_v21.rbxlx SnipeForMonsters_vNN.rbxlx`
   Must print `kept {'G': 84, 'D': 92, 'P': 432, 'M': 720} left out []`. That puts all 144 monsters, guns, dummies and scenery in, so the user imports nothing.
4. Run every `tests/*/run.sh`, `python3 tests/props/run.py`, `research/renderer/bullet` (bundle.py test_bulletcam.luau, then run /tmp/bctest/bundle.luau). All passed at v21.
5. Push: commit as Claude <noreply@anthropic.com>, `git -c push.negotiate=true push origin main`. Then send the .rbxlx in the chat with a short plain-words message.
Preview pictures of the UI: research/renderer/gui/gui_render.py (SFM_GUI_FONT = path of FredokaOne-Regular.ttf, SFM_THUMBS=1), hud_shots.py; long renders one at a time.

Waiting on the user (never seen in real Roblox by either of us):
- v21 tutorial: arrows flat and pointing right, hand on the buttons. The user can replay it with Admin > SERVER > REPLAY TUTORIAL (only the asked action is practice, the rest is real).
- Does the gun fall from the sky on the line; how holding a monster looks; egg growth; "EGG +250%" tag; egg monsters keeping up; daily chest; are the easier hits right, or easier/harder.
- After publishing to the experience the Robux products were made in: server output should say `[SHOP CHECK] done: 22 right, 0 to look at`.
- Performance numbers (client memory was about 4 GB in Studio), and max players 6 before going public.
- v23: the boss fight (Admin > SERVER > Weather Event > START BOSS FIGHT starts one), its size and difficulty, the INVITE window (only works in the published game), funnel numbers in the Creator Hub.
- v24 needs from the user: the 5 badge ids (Config.Badges, pictures research/art/badges) and the Roblox group (Config.GroupId; 0 = the group that owns the game, hidden if there is none).
- Decided to wait until after launch: trading, gifting, full controller support.
Open notes: Banshee Baroness could be bigger and scarier (Lich Wyrm outshines her); Ashen Archon rivals Volcanus; rainbow egg says LIMITED without an end date;
Pressure Puff, Glowgulp and Tide Serpent may be shrunk by the size limit; icon and thumbnails (research/art) wait for the user to upload them.

Dec 23, 12:48 ET: the user sent a TikTok and asked for research on what top devs advise, as a checklist: https://claude.ai/artifact/4w4rFNpUQLRC6wbY1EyXtW
All five gaps it found in our code are built in v23 (user: "Implement all these please").

Rules that never change:
- NO REBIRTHS, never offer them. No automatic pen swapping. Never change Robux prices or product ids unless asked.
- Never handle the user's passwords, codes or keys. Studio's "I trust this code" prompt and full-screen control are the user's to approve, every time.
- Ask before spending money or publishing. Otherwise keep going without waiting. The user likes parallel builders ("swarm it"); there is a 5-hour usage limit that stops them.
- Talk in short, plain words. Say what has not been seen in real Roblox.
Lessons: avatars use AnimationConstraint joints, so find joints by the parts they connect; use Weld with an explicit C0, not WeldConstraint, on copies outside the workspace;
when a builder is mid-way in src, ship fixes from a snapshot of the last clean version.
User's computer: v19 with all imports is C:\Users\ajvic\Downloads\SnipeForMonsters_v19.rbxlx; v18 is in C:\Users\ajvic\Documents\SnipeForMonsters.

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
- v22 (Dec 23, user asked): the game's owner is on none of the 3 leaderboards and has no Cash / Range in Roblox's player list (the name itself stays in that list). Config.HideOwnerOnBoards, Config.HiddenOnBoards (more UserIds); tests in tests/balance. A place file tested in Studio hides everyone.
- v24.1 (Dec 23, user: "it wont let me shoot the last zone monsters"): the forgiving aim of v20.6 could give the shot to a monster of the next, locked zone standing behind the one aimed at
  (about 1 in 8 near shots -> TOO FAR). Now monsters of open zones win (NearRay maxB, castCenter); locked ones show "NEED 7.5T RANGE". Not confirmed by the user yet; the server itself takes shots in all 18 zones.
- v24 (Dec 23, user asked): Server/RewardService, UI/PanelRewards, UI/LikeCard, REWARDS button in Hud. Login streak Config.Streak (7 days, day 7 = 1 Rainbow Egg, a missed day = day 1 again, turns
  with the daily quests), group gift Config.GroupGift (3 Lucky Snipes + 15 min of cash, membership checked on the server), 5 badges Config.Badges (id 0 = skipped, retried, given to old players on join),
  one "like and favorite" card per player for good (Config.LikeCard, gives nothing), codes SNIPER BOSSFIGHT SPOOKY WELCOME (Config.Codes: cash / lucky / boost / ends). GIFT button hidden (Config.GiftEnabled).
  Tests: tests/social/test_rewards.luau. Badge pictures: tools/make_badges.py, tools/render_monster.py.
- v23 (Dec 23, user asked): (1) Weekly boss: Server/BossService, Client/BossShow, Config.Boss. A 40-stud zone boss on a flying rock at the start of the lane every 30 min
  (at :15 and :45), 4 min, one health bar for the server (2500 per player), another boss each week (18). Win = 3 min of income; first win of a week = 30 min of income + 1 Lucky Snipe
  + a trophy (+2 % cash for good, shown in the Index, first row). (2) Friends: Server/FriendService, +10 % cash per friend in the server, at most +50 %; INVITE button left of the lucky card.
  (3) Server/FunnelService: Roblox analytics (onboarding funnel Config.Funnel, zones and guns as progression, custom events incl. "Left Game" with the step). Not sent from Studio.
  (4) SELL ALL asks first and shows the rarest monster that would go (Kit.Ask). (5) The LIMITED label on the Rainbow Egg is gone.
  GameService got On / CashBonus / SnapExtra / Api for these services. Tests: tests/social. Pictures: research/renderer/boss_view.py, gui/scene_v23.luau.
- Icon and thumbnails (made by the ChatGPT helper): research/art. Version 3 of Dec 23 has no scope ring and no aimed guns, because Roblox's rules forbid firearm crosshairs and guns pointed at a character. thumb3 is version 4 (Roblox hands). The user wanted a better icon: the user picked C (monster and shocked player) on Dec 23: research/art/ICON_FINAL.png. Not uploaded yet. The launch checklist on Jetpost is read.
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
- Dec 28: THE NAME IS "Snipe for Monsters" AGAIN (user; "Shoot A Monster" was only for one evening). No player-visible text in src has the old name; DataService STORE_NAME "SnipeForMonsters_v1" must NEVER change (it would lose every save).
  New TikTok: tools/trailer/cut5.py + audio5.py (164 bpm, 64 beats, no words but the name; s_fly = bullet through all 18 zones, one per beat). Egg film first: tools/anim/hatch/film.py (NOGUI=1 --bones), never load all its frames at once (memory).
  New thumbnails + icon: tools/thumbs/ (kit.py), pictures research/art/v34. Rule kept: no crosshair, no gun pointed at a character.
- Dec 27 late: user rejected the Blender thumbnails (research/art/v34, do not use). Good look = ChatGPT paints from tools/trailer/ref.py pictures (real models). In thumbnails the PLAYER HUNTS, monsters never chase him. The icon he chose for the end of the TikTok: research/art/ICON_santa_sniper.png. Reminder Dec 28 23:25 for the 3 new pictures.
- Dec 28: THE VIDEO STYLE THE USER WANTS (his example: "ROLL A DICE" trailer by tvastudios, 30 s, 1024x576 with cinema bars): one story, 118 bpm, cuts on beats (4 beats = 2.03 s per calm shot),
  0-14 s calm with soft music (item close-up, player seen from behind over the lane, training, row of items, shop, player walks to camera, camera circles him), drop exactly on the throw/shot, projectile through zones
  (cuts of 1-2 beats, golden speed lines), impact, big boss, three monsters each in the light of its zone, player with his monsters, glossy logo at the right, "ON ROBLOX", fade out.
  Ours: tools/trailer/cinema (film7.c = engine + contact shadows + depth blur, base7.py = player model hero(), zone lights ZL, film7.py = shots, audio7.py = music, go7.sh = render). Copy to /tmp/film7 and /tmp/film to run.
