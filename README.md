# Snipe for Monsters (Roblox)

## Effects (v18)
All effects are drawn by `Client/Vfx.luau`: flat shapes with a dark ink edge made of untextured Beams, discs and studded bricks. No images, particles or lights.
- Look of each gun's shot: table `GUNS`. How a dummy breaks: `DUMMY`. Catch by rarity: `Vfx.Catch`. Size and mutation reveals: `sizeReveal`, `MUT`.
- Limits per device: `POOLS` (FULL, PHONE, LITE, OFF). Other players' effects may use 35 % of it. The parts are deleted after 12 s without effects.
- "Reduce motion" in the Roblox settings turns off everything that covers the screen.
- Test: `tests/vfx/run.sh`. Pictures: `python3 research/renderer/vfx/strip.py catch NAME --arg '{1,5,8}'` -> `research/renders/v18_vfx_*.png`.

## Play it in Studio
1. Open Roblox Studio on a computer.
2. File > Open from File > `SnipeForMonsters.rbxlx`.
3. Press Play. The map builds itself from code on start (a few seconds).

## Saving
Game Settings > Security > turn on "Enable Studio Access to API Services". Without it the game runs but doesn't save.

## Set up the Robux shop (your own products)
Robux purchases need products created on YOUR game:
1. Publish the place (File > Publish to Roblox).
2. Creator Hub (create.roblox.com) > your experience > Monetization:
   - Developer Products: create one per entry in `Config.Products` (Money1-4, Range1-3, DiceGold/Rainbow/Void/Glitch,
     Lucky1/3/10, Scaled1/3/10, Rainbow1/3) with the listed Robux price.
   - Passes: create x2 Cash, x2 Range, x2 Luck.
3. Copy each ID into the matching `id = 0` field in ReplicatedStorage > Shared > Config
   (`Config.Products` and `Config.Gamepasses`), then publish again.
Until an ID is set, the button shows a reminder in the live game. In Studio it grants the item for free so you can test.

### 3D shop items
Every item in the Robux shop is a small studded brick model that turns slowly and jumps when you point at it or tap it
(`Client/UI/Shop3D.luau`). Nothing is uploaded: the models are built from parts, the two eggs from `Shared/EggModels.luau`.
- Each product or pass has its own function named after its `key` (`B.Money1`, `B["x2Cash"]`). A new product without one
  gets the closest existing model, or a gift box.
- Models are built when they are about to scroll into view and kept for the next time. Only items on screen move. With
  Effects: LITE only the eggs and the touched item move, with OFF nothing does. If a model fails, the old 2D icon stays.
- The egg rows in My Monsters use a still 3D egg.
- Test: `tests/shop3d/run.sh`. Pictures: `research/renders/v15_shop_*.png`, made with `research/renderer/gui/gui_render.py`
  (`--scene scene_shop3d.luau` shows all models on one sheet; `SFM_THUMBS=1` also draws the real monsters).

### Random items and Roblox's rules
- The server asks Roblox (`PolicyService`) whether a player may buy random items. If not, or while the answer is unknown, the shop hides
  eggs, dice, Lucky Snipes and x2 Luck for that player. Everything else stays.
- Every random item has an ODDS button (`UI/PanelOdds`, numbers from `Shared/Odds`). Rules:
  https://create.roblox.com/docs/production/monetization/paid-random-items
- Range packs give 13 %, 35 % or 65 % of the way to the next zone (`k`), cash packs a number of seconds of income (`seconds`).

## How fast the game goes (v16)
Prices of guns, dummies and pens and the ranges of the zones belong together (`Config.Guns`, `Dummies`, `Caps`, `Biomes`).
Simulated active play time (not measured in Roblox):

| | Sensible player | Weak player | Sensible + 3 passes |
|---|---|---|---|
| Zone 5 | 8 min | 58 min | 6 min |
| Zone 9 | 1.0 h | 5.6 h | 30 min |
| Zone 12 | 4.4 h | 19 h | 2.2 h |
| Zone 17 | 20 h | 73 h | 11 h |
| Zone 18 (last) | 27 h | 135 h | 15 h |
| Last gun | 44 h | 155 h | 25 h |

- Changing one number moves the others: run `tests/balance/run.sh sim` afterwards (table on screen, `research/balance_v16.csv` and `.png`).
- Saves from before v16 keep their guns, dummies, pen, monsters and cash. Their range is lifted once so every zone they had stays open.

## The guide line at the top
After the four tutorial steps the line shows one more step at a time: open the free chest, EQUIP BEST once the pen is full and a better
monster waits, talk to the Monster Hunter, then the next gun or zone as a goal. A step already done is skipped. A step ignored for 3 minutes
never comes back; a goal nobody works on for 5 minutes stays away until the next new gun or zone. All of it is saved.
Texts and times: `Config.Guide`, logic: `Server/Guide.luau`. Controller in the lobby: Y opens Pets with EQUIP BEST selected, X buys at a
sign, B closes a window.

Tests for all of this: `tests/balance/run.sh`.

## Exclusive eggs (Monster Egg, Rainbow Egg)
- A bought (or admin-given) egg goes into the player's inventory. Nothing opens by itself. A red number on the **Pets**
  button shows how many eggs are waiting.
- **Place** it with PLACE in My Monsters (EGGS section at the top), PLACE (n) in the shop, or a click on the egg in the
  hotbar. It drops into the first free of 3 spots inside the pen (`Config.EggSpots`). Eggs don't use pen space. PICK UP
  in My Monsters takes one back.
- **Open** it by walking up to it (only the owner sees the prompt). It hatches right there. If the pen and the backpack
  are both full, the egg is not used.
- Eggs from daily quests still hatch at once, as before.
- Saves: `eggs` counts every unopened egg, placed or not. `eggsPlaced` only remembers where they stand. Eggs from older
  saves show up in the inventory.
- Looks: built from studded bricks in `Shared/EggModels.luau` and animated by `Client/PenEggs.luau` (fewer effects on slow
  devices or with Effects: LITE / OFF). To use 3D models instead, put a model named `MonsterEgg` or `RainbowEgg` into
  `ReplicatedStorage > EggMeshes`; the size is adjusted automatically. If it looks the wrong way, add the attribute `Yaw`
  (also `Pitch`, `Roll`, `Scale`, `Y`). There is no asset-pack setting for eggs: insert the models again after the place
  file is rebuilt.
- Tests: `tests/eggs/run.sh`. Pictures: `research/renders/v14_eggs_*.png`.

## Admin menu
A crown **ADMIN** button (right side, under the paw button) opens the admin panel; on a computer **F2** also toggles it.
The button only appears for admins, and the server checks every admin request again, so other players can't use it.

Who is an admin:
- If the game belongs to your Roblox account: you (the owner).
- If the game belongs to a group: the group owner, plus members whose group rank is at least `Config.AdminMinRank`
  (default 255 = owner only; e.g. set 254 to include the rank below the owner).
- Anyone whose UserId is in `Config.Admins`.
- In Roblox Studio, everyone who presses Play (so you can test it).

To add admins, open ReplicatedStorage > Shared > Config and fill in `Config.Admins`, e.g.
`Config.Admins = { 12345678, 87654321 }` (the number in someone's profile link, roblox.com/users/**12345678**/profile).
Then publish again.

Tabs:
- **PLAYERS**: everyone in the server with cash, range and plot. Tap players to select them for GIVE. **KICK** and
  **RESET** (wipes all of that player's progress except their tags; asks for confirmation). Admins can't kick or reset other admins.
- **GIVE**: choose who gets it (ME, ALL, the players you selected, or type part of a name), then give cash, range,
  Lucky Snipe charges, dice upgrades, Monster Eggs / Rainbow Eggs (they go to the inventory; the player places and opens them), a specific monster
  (search by name or biome, pick size and mutation; it goes into the backpack, or the pen if the backpack is full), or
  turn the x2 Cash / x2 Range / x2 Luck game pass effects on/off for this session (not saved). Amounts accept 5M,
  2.5B, 1e15 and so on; a negative amount takes cash or range away.
- **LUCK**: server luck x2 to x1000 for 1 minute to 24 hours, for THIS SERVER or ALL SERVERS. Every catch's luck is
  multiplied (on top of dice, Lucky Snipes and x2 Luck). Everyone sees a green SERVER LUCK banner with a countdown.
  Starting new luck replaces the old one. STOP LUCK turns it off.
- **BROADCAST**: a message (up to 200 characters) shown to everyone as a big ANNOUNCEMENT banner and as a chat
  line, in this server or all servers. It always goes through Roblox's text filter first; if the filter is down,
  the message is not sent.
- **SERVER**: uptime, player count, current luck, weather, server version, start GOLDEN SUN / BLIZZARD now or end the
  current weather event, and a log of recent admin actions.
- **TAGS**: give or remove player tags (see "Tags" below) for anyone in the server (tap them) or for someone who is
  offline (type their username or UserId and press FIND), and choose which of their tags is shown.

ALL SERVERS (luck and messages) uses MessagingService, so it only works in the published game (Studio tests only
change the Studio server). A global luck is also saved (DataStore `SFM_Admin`), so servers that start later still
get it until it ends; that needs "Enable Studio Access to API Services" / a published game like saving does. Every
admin action is printed in the server output as `[SFM ADMIN] ...`; set `Config.AdminLogAllServers = true` to also
send the activity log to admins in other servers.

## Tags
Players can wear a tag like **[OWNER]**, **[DEV]**, **[ADMIN]**, **[MOD]**, **[CREATOR]** (content creator), **[TESTER]**,
**[OG]** or **[VIP]**. Everyone sees it as a small coloured pill above the player's head, before their name in chat
and on the leaderboards. If a player has several, the highest one is shown (OWNER > DEV > ADMIN > MOD > CREATOR >
TESTER > OG > VIP) unless they pick another one: the **TAG** button in the How to Play window (gear icon) cycles
BEST / each tag they have / HIDDEN.

Who gets which tag:
- **Automatic**: OWNER = you (or the group owner if the game belongs to a group). ADMIN = everyone the admin menu
  counts as an admin (in Studio that is every tester). VIP = players who own a game pass listed in
  `Config.VipTagPasses` (e.g. `{ "x2Cash", "x2Luck" }`; empty by default) or a pass with key `VIP`. OG: see below.
- **Admin menu > TAGS**: tap a player (or type a username / UserId for someone offline, then FIND) and tap a tag to
  give it or take it away. Tags given here are saved (DataStore `SFM_Tags`), work in every server, have no end date
  and stay until an admin removes them, even if the player's progress is reset. Only the OWNER can give or remove
  OWNER, ADMIN and DEV; any admin can give the others. Automatic tags and tags from Config can't be removed here.
  A manual ADMIN or OWNER tag is only a name tag: it does NOT give admin powers (use `Config.Admins` for that).
- **In Config**: `Config.TagAssignments = { [12345678] = { "DEV" }, [87654321] = { "CREATOR", "TESTER" } }`
  (UserIds), then publish. These can only be removed by editing Config.

OG: to hand it out yourself, just give it in the TAGS tab. There is also an automatic option, OFF by default:
set `Config.OGCutoff` to a date as an os.time() number (UTC seconds, e.g. `1767225600` = 1 Jan 2026) and every
player whose first visit was before that date gets OG. Careful: a date in the future gives OG to EVERYONE who joins
until then. First visits are recorded from this update on; players from before it count from their last visit
(never earlier), so nobody gets OG by accident.

New tags: add a line to `Config.Tags` (id, text, colours, chat colour, priority, `ownerOnly`). Never rename the id of a
tag you have handed out (saved tags use the id). In Studio, tags given from the menu are only kept for that test
(Studio never changes the live tag DataStore); the published game saves them.

## Controls
- Follow the orange path to the sniping ledge at the head of the canyon and stand on your own pad (it shows your name), or use its Snipe prompt. Step into the white dashed ring on your plot to train. You can't walk while sniping or training.
- PC: move the mouse to aim (the cursor is locked to the crosshair), left click or Space to shoot. W/S, the wheel or the left slider zoom: the scope glides down the lane through the zones up to your MAX RANGE. When you start aiming, the scope flies by itself to the furthest zone your Range reaches (`Config.ScopeTravel.auto`). Hold Left Alt or the right mouse button to free the cursor for the UI. Q or LEAVE exits. Keys 1-0 use the hotbar.
- Phone: drag to aim, the slider (or pinch) to zoom, tap or SHOOT to fire.
- Training: a 2X TRAIN bubble pops up every 10-15 seconds and stays for 4-5 seconds. Tap it for 15 seconds of double rewards.
- Wooden signs buy dummy and pen upgrades. The Monster Hunter on the sniping ledge gives daily quests. The Gun Shop sells blasters.
- Codes (bottom of the Shop): MONSTERS, LUCKY, BOOST.

## Gun drop (stepping onto the yellow strip)
`Client/GunDrop.luau` plays it in 0.6-1.2 s, all by code (no animation uploads), for R15 and R6 characters, block and
imported 3D guns: the player looks up and reaches while a shadow grows on the strip, the gun tumbles down into the hand,
the knees give in under the weight (heavier gun = deeper, sand and studs jump up), the second hand slaps onto the
barrel and the gun snaps to the shoulder. Guns 1-4 are tossed and flipped, 5-13 spin once round the hand, 14-21 buck
and roar until the player pulls them level. The same gun again within 25 seconds plays a 0.6 s version. LEAVE throws the
gun back into the sky. Other players see a short version (off with EFFECTS: OFF). To change it: the pose tables
`AIM`, `REACH` and `profileFor` in that file (angles in degrees, times in seconds; `AIM` is the pose held while sniping).
Test: `tests/gundrop/run.sh`. Pictures: `python3 research/renderer/gundrop/strip.py late --gun 18 --mesh`.

## Luck dice (the roll after a hit)
A studded monster-jaw tray drops in, the dice are thrown over its back rim from the side of the monster, bounce, knock into each
other and come to rest one after another; the best die of the set comes last. Every die that falls onto its last side knocks its number
into the brick plate; the last one stops the picture for 3-6 frames and throws the plate off its rack: it turns over and slams down
with the final luck. One die takes about 1.8 s, eight up to 3.5 s (the old roll: 2.05 and 6.7 s). Tap = the dice lie, the plate is down;
tap again = on to the egg.
- `UI/DiceSim.luau`: the physics (small cube solver, same result on every device). The throw is worked out before it is shown, then the
  SKIN of each die is turned on its body so that the server's number ends up on top. Nothing is swapped, steered or snapped. `TAKES` = the
  hand-picked throws per dice count. After ANY change to gravity, bounce or tray size run `research/renderer/dice/takes.sh` and paste its lines.
- `UI/Dice3D.luau`: the dice. Normal = worn ivory toy with a red 1, Golden = cast block with a crown edge, Rainbow = six coloured plates,
  Void = eight horns and an eye as the 1 (looks at the player), Glitch = three slabs that slip in flight and click back on landing.
- `UI/DiceTray.luau`: tray, camera, sounds, plate. `STEP` = what each luck step looks like: below 50 ivory and quick, 50+ yellow, 1,000+
  red with loose bricks flying, 10,000+ black and gold with a double turn. Green tab = Lucky Snipe x3, blue tab = x2 Luck.
- `UI/Dice.luau`: clock, skip, clean-up, then the egg text. Effects LITE: fewer parts, no loose bricks. OFF: also no camera kick.
- Tests: `cd research/renderer/dice && python3 test_run.py && python3 test_play.py`. Pictures: `python3 run.py strip NAME '{...}'` (see run.py)
  -> `research/renders/v16_dice_*.png`.

## Sounds
All audio lives in `StarterPlayer/StarterPlayerScripts/Client/Audio.luau` (the `SOUNDS` bank, mix, ambience, music).
`Effects.Sound / Loop / Ambient / SetMuted` still work and simply call Audio. Built-in sounds use only Roblox's
built-in files (the ones every Roblox client ships: `volume_slider.ogg`, `action_jump.mp3`,
`action_jump_land.mp3`, `action_get_up.mp3`, `action_falling.ogg`, `action_swim.mp3`, `impact_water.mp3`,
`impact_explosion_03.mp3`), re-pitched to make different sounds. Short "jingles" are the UI tick played at rising pitches.
To use your own sounds, add Creator Store IDs to `Config.SoundIds` (ReplicatedStorage > Shared > Config), e.g.
`Config.SoundIds = { shoot = "rbxassetid://123", reveal_epic = { id = "rbxassetid://456", volume = 0.6 } }`.
Players can turn sound off with the SOUND button in the How to Play window (gear icon), and set MUSIC and SFX
volume with the two sliders above it. The EFFECTS button next to them switches the extra eye candy: AUTO (follows the
frame rate), FULL, LITE or OFF.

Mix: `SoundService > SFMMaster` (mute) holds the groups `Music` (0.35), `Ambience`, `SFX`, `UI` and `Stinger`.
The MUSIC slider scales Music + Stinger; the SFX slider scales SFX, UI and Ambience. Shots, dice, big reveals and
the rare stinger duck (lower) the ambience and music for a moment, so the important sound always cuts through.

Sound names:
- UI: `click`, `hover`, `open`, `close`, `tab`, `err`, `buy`, `robux`, `equip`, `sell`, `claim`, `upgrade`, `toast`,
  `announce`, `unlock`, `quest`, `lucky_on`, `lucky_off`, `tutorial`, `bubble`, `bubble_claim`
- Sniping: `shoot`, `hit`, `miss`, `too_far`, `too_slow`, `scope_in`, `scope_out`, `travel` (loop while the scope glides),
  `strip_on`, `strip_off`, `teleport`, `drop_whoosh`, `drop_whistle` (loop), `drop_catch`, `drop_stomp`, `drop_toss`, `drop_spin`,
  `drop_roar`, `drop_slap`, `drop_ready`, `drop_throw` (the gun falling into your hand), `bullet_whoosh` (loop), `bullet_impact`
- Training: `train`, `pop`
- Catch: `vortex` (loop), `vortex_hit`, `luck_tick`, `dice_roll`, `dice_land`, `dice_gold`, `dice_rainbow`,
  `dice_toss`, `dice_bounce`, `dice_void`, `dice_glitch`, `luck_result`, `egg_crack`, `egg_hatch`, `reveal`,
  `reveal_rare`, `reveal_epic`, `card_close`, `caught`, `cash`, `cash_tick`
- Egg scene: `egg_land`, `egg_step`, `egg_wiggle`, `egg_strain`, `egg_hop`, `egg_plop`, `egg_bounce`, `egg_poof`,
  `egg_pedestal`, `egg_burst`
- Generic ambience loops: `amb_wind`, `amb_water`

### Living-world slots (fill these in `Config.SoundIds`)
How it plays: one **bed** loop per area crossfades (1.2 s) as the scope camera flies down the lane (the next zone's
bed blends in near each border) and, in the lobby, the meadow bed fades in as you walk to the sniping ledge. Every
4-12 s a **sweetener** (a far-off bird, drip, owl...) plays somewhere 20-40 studs around the camera. Up to 6
**spot** loops play in 3D at the nearest tagged places. **Music** plays `music_lobby`, and while you are scoped
`music_hunt` is layered on top (both start together, so make them the same length/tempo).
"Built-in" = what plays until you set an id; "silent" = nothing plays until you set an id.

Search the Creator Store **Audio** tab (Roblox-uploaded results are free and licensed). Loops must loop seamlessly.

| Slot | What it is | Until you set an id | Creator Store search terms |
|---|---|---|---|
| `amb_lobby` | lobby / plots bed | built-in (soft wind) | "meadow ambience", "countryside birds loop", "summer day ambience" |
| `amb_meadow` | Mossy Meadow bed | built-in | "forest birds ambience", "spring meadow" |
| `amb_woods` | Mushroom Woods bed | built-in | "mystical forest ambience", "enchanted forest loop" |
| `amb_jungle` | Jelly Jungle bed | built-in (water) | "jungle ambience", "rainforest loop" |
| `amb_swamp` | Slime Swamp bed | built-in (water) | "swamp ambience frogs", "bog night" |
| `amb_candy` | Candy Canyon bed | built-in (soft breeze) | "whimsical ambience", "music box ambience" |
| `amb_desert` | Dusty Dunes bed | built-in | "desert wind loop", "sandstorm light" |
| `amb_snow` | Frostbite Peaks bed | built-in | "arctic wind loop", "snowstorm ambience" |
| `amb_lagoon` | Bubble Lagoon bed | built-in (water) | "beach waves loop", "tropical shore ambience" |
| `amb_deep` | Abyssal Trench bed | built-in (water) | "underwater ambience", "deep sea drone" |
| `amb_cave` | Crystal Caverns bed | built-in | "cave ambience drips", "crystal cave" |
| `amb_carnival` | Toybox Carnival bed | built-in (soft breeze) | "carnival ambience", "fairground distant" |
| `amb_haunt` | Haunted Hollow bed | built-in | "haunted forest ambience", "spooky wind loop" |
| `amb_lava` | Lava Lands bed | built-in | "lava ambience", "volcano rumble loop" |
| `amb_blossom` | Blossom Bluffs bed | built-in | "japanese garden ambience", "zen garden wind chimes" |
| `amb_city` | Neon City bed | built-in (soft breeze) | "cyberpunk city ambience", "neon hum loop" |
| `amb_sky` | Cloud Kingdom bed | built-in | "high altitude wind", "heavenly ambience" |
| `amb_ruins` | Rune Ruins bed | built-in | "ancient temple ambience", "ruins wind" |
| `amb_void` | Cosmic Void bed | built-in (low wind) | "space ambience drone", "cosmic ambience" |
| `sw_bird` | sweetener: bird chirp | built-in (tick chirp) | "bird chirp", "songbird" |
| `sw_frog` | sweetener (jungle, swamp) | silent | "frog croak" |
| `sw_owl` | sweetener (woods, haunted) | silent | "owl hoot" |
| `sw_bat` | sweetener (haunted) | silent | "bat squeak" |
| `sw_chime` | sweetener (woods, candy, caverns, blossom...) | built-in | "wind chime single" |
| `sw_drip` | sweetener (jungle, swamp, trench, caverns) | built-in (splash) | "water drip cave" |
| `sw_bubble` | sweetener (swamp, candy, lagoon, trench) | built-in | "bubble pop" |
| `sw_ember` | sweetener (lava) | silent | "fire crackle", "ember pop" |
| `sw_crackle` | sweetener (lava) | silent | "fire crackle" |
| `sw_zap` | sweetener (neon city) | silent | "electric buzz short" |
| `sw_whoosh_far` | sweetener (open zones) | built-in | "distant whoosh" |
| `sw_star` | sweetener (carnival, sky, void) | silent | "magic shimmer" |
| `spot_chest_ready` | 3D loop at the FREE chest when ready | silent | "magic sparkle loop", "treasure shimmer" |
| `spot_lava` | 3D loop at lava pools | built-in (low wind) | "lava bubbling" |
| `spot_water` | 3D loop at water | built-in (water) | "stream loop" |
| `spot_neon` | 3D loop at neon signs | silent | "neon buzz" |
| `spot_tunnel_breath` | 3D one-shot: Legendary+ in a tunnel | built-in (low thud) | "monster breath", "creature growl low" |
| `tunnel_peek` | 3D one-shot: eyes in a tunnel | built-in (rustle) | "creature rustle", "bush rustle" |
| `critter_flee` | birds scatter on a shot | built-in (whoosh) | "birds flying away", "wings flap" |
| `bounce_soft` | bush/shroom squash | built-in (thud) | "boing soft", "jelly wobble" |
| `weather_lucky` | loop while SERVER LUCK is on | silent | "magical aura loop", "lucky sparkle ambience" |
| `music_lobby` | lobby music loop | silent | "happy adventure loop", "simulator game music" |
| `music_hunt` | layer added while scoped | silent | "tense adventure loop", "hunting music" |
| `stinger_rare` | short fanfare for Legendary+ | plays `announce` | "epic reveal stinger", "legendary item fanfare" |

Spot sounds are placed by tagging a part, attachment or model with the CollectionService tag `SFMAudioSpot` and the
attribute `SFMSound = "spot_lava"` (optional `SFMSoundOn = false` to silence it, e.g. the chest when not ready).

## 3D monster meshes
Monsters can use real 3D models made with Meshy instead of the LEGO blocks. A species with a mesh uses it
everywhere (wild herd, pens, egg reveal, catch cinematic, Index / backpack thumbnails); every species without one
keeps its block model. The meshes are not rigged: the game animates the whole model (hop, lean into the walk, side
waddle, squash on landing, floaters hover, idle breathing and looking around).

The first round is 18 heroes, one per biome. Their prompts are in `research/MESHY_HEROES.md`.

**1. Generate** (on a computer with internet, Node.js 22.12+ and a Meshy account with credits):
```
tools/meshy_batch.sh --dry-run     # plan + credit estimate, spends nothing
tools/meshy_batch.sh               # all 18 (asks before spending); --only 8,16 for some
```
You get `meshy_output/<Species_Name>.glb` (+ `.fbx` and `.preview.png`). Look at the previews first. If you run
the script again, it carries on where it stopped and doesn't pay twice for a finished step.

**2. Import into Studio**, once per file:
1. In the Explorer, check that `ReplicatedStorage` has a Folder called `MonsterMeshes` (it comes with the place;
   if it's missing, create it).
2. Avatar tab (or Home) > **Import 3D**, pick the `.glb`. In the importer: Rig General > Rig Type **No Rig**,
   keep "Import Only As Model" on, Anchored doesn't matter. Import.
3. Drag the new model into `ReplicatedStorage > MonsterMeshes`.
4. **Name** the model like the species: `Clovergeist`, `S008_Clovergeist` or `Swamp_Sovereign` (case, spaces and
   `_` don't matter). The file name already is the right name. A model can also carry a `Species` attribute (the
   number or the name) instead.
5. Select every MeshPart in it and set **CollisionFidelity = Box** and **RenderFidelity = Automatic**. Box gives
   cheap physics and easy-to-hit scope shots. Scripts can't change these, so you have to set them here.

Recommended budget: 3-8K triangles (the script remeshes to 5-8K), 1024-2048 px textures (the script uses 2K PBR).
More than 10K triangles per monster will hurt full pens on phones.

**3. Check it**:
- Command bar: `print(require(game.ReplicatedStorage.Shared.MonsterMeshes).Report())` lists every species that
  found a mesh (and the heroes still missing one). It shows the size after the first time the monster was built.
- Press Play. The game sizes the mesh to the height of its block version and puts its feet on the ground.
  Walk to the lane and watch the hero's biome. In Studio you can also give yourself the monster from the admin
  menu (GIVE > monster) to see it in your pen and in the egg reveal.
- **Walks backwards or sideways?** Add an attribute on the imported model: `Yaw` (number) = `180` (or `90` / `-90`).
  Other attributes: `Scale` (e.g. `1.1` = 10 % bigger), `Y` (studs up / down), `Pitch` / `Roll` (degrees, for a
  tilted import), `Gait` (`hop`, `waddle` or `float`), `CrownZ` / `CrownY` (where the Legendary+ crown floats).
  The same keys also work in `Config.MeshFix[speciesId]`. If ALL your imports face the same wrong way, set
  `Config.MeshFixDefault = { yaw = 180 }` once.
- `Config.UseMeshes = false` turns every mesh off (quick before / after comparison).

**4. Keep them when the place file is rebuilt.** `pack.py` makes a fresh place without your imports. Save them once
as an asset: right-click `MonsterMeshes` > **Save to Roblox**. If Studio only offers that for models: select the
meshes, group them (Ctrl+G), name the group `MonsterMeshes`, save the group, then ungroup it (Ctrl+U). Then put the
asset id in `Config.MeshPackAssetIds = { 1234567890 }`. The server loads it on start into
`ReplicatedStorage.MonsterMeshes`. The asset must belong to the same account or group as the game. A wild monster
that was already on screen before the pack arrived keeps its blocks until it respawns. Or keep a local copy with
right-click > Save to File and insert it again after a rebuild.

How the game uses a mesh (`src/ReplicatedStorage/Shared/MonsterMeshes.luau`):
- The mesh is made the same height as the block version (rarity size included). Its footprint is kept to at most
  1.25x the block version's, so it still fits the lane tunnels.
- Mutations: PBR meshes (SurfaceAppearance) get a colour tint over their own texture, so studs in the texture and
  normal map stay visible; for Rainbow the tint cycles. Meshes with a plain texture get a see-through coloured shell.
  Separate parts named `Eye`, `Pupil`, `Mouth`, `Teeth` or `Tongue` keep their colour. Sparkles and lights are the
  same as before.
- Rarity: the gold crown (Legendary+) floats above the head, Divine adds the halo, Mythic+ the aura and particles,
  and Ethereal makes the mesh see-through.

## 3D gun and dummy meshes
The blasters and training dummies can use Meshy models too, the same way as the monsters. One with a mesh uses it
everywhere (in the hand, the gun drop, the Gun Shop cards, the dummy on the plot). Without one it keeps its block
model. Prompts and what to check in the previews: `research/MESHY_GEAR.md`.

**1. Generate**
```
tools/meshy_batch.sh --list tools/meshy_guns.tsv --dry-run     # plan + credit estimate, spends nothing
tools/meshy_batch.sh --list tools/meshy_guns.tsv               # 21 guns
tools/meshy_batch.sh --list tools/meshy_dummies.tsv            # 23 dummies
```

**2. Import into Studio** as for the monsters (Import 3D, Rig Type **No Rig**), then:
1. Drag guns into `ReplicatedStorage > GunMeshes` and dummies into `ReplicatedStorage > DummyMeshes`.
2. **Name** the model like the item. The file name is already right: `Goo_Slinger`, `Straw_Dummy`. `Goo Slinger`,
   `G02_Goo_Slinger`, `G02`, `Straw` and `D02_Straw` work too, or a `Gun` / `Dummy` attribute (number or name).
3. Select the MeshParts and set **CollisionFidelity = Box** and **RenderFidelity = Automatic**.

**3. Check it**
- Command bar: `print(require(game.ReplicatedStorage.Shared.GearMeshes).Report())` lists what has a mesh.
- Import ONE gun and ONE dummy first and press Play. If they face the wrong way, the others probably do too: set
  `Config.GunMeshFixDefault = { yaw = 180 }` or `Config.DummyMeshFixDefault = { yaw = 180 }` once.
- To fix a single model, add attributes on it (number values). Stop and press Play again to see the change.

| Attribute | What it does |
|---|---|
| `Yaw` | turns it (degrees). `180` for a gun that points at you or a dummy that shows its back |
| `Pitch`, `Roll` | for a model that was imported tilted |
| `Scale` | `1.1` = 10 % bigger |
| `Y` | studs up / down. For a gun: moves the grip in the hand |
| `Z` (guns) | studs back / forward (minus = forward) |
| `MuzzleX`, `MuzzleY`, `MuzzleZ` (guns) | move the point the shot comes from: right, up, back (studs) |
| `AutoTurn` = false (guns) | don't lay the longer side along the barrel by itself (only for a gun that is wider than long) |

The same keys work in `Config.GunMeshFix[number]` and `Config.DummyMeshFix[number]` (lower-case first letter).
`Config.UseGearMeshes = false` turns them all off.

**4. Keep them when the place file is rebuilt**: save each folder to Roblox like `MonsterMeshes` (step 4 above) and
put the ids in `Config.GunMeshPackAssetIds` and `Config.DummyMeshPackAssetIds`.

How the game uses them (`src/ReplicatedStorage/Shared/GearMeshes.luau`): a gun is made as long as its block version,
its bottom sits where the bottom of the old grip was, and the shot starts at the front end, 60 % of the way up. A
dummy is made as tall as its block version and stands on the ground. If it would be more than 1.25x as wide as the
block version, it is made smaller. Lights and particles of the block version stay.

## World look (v18)

- `Server/WorldArt.luau`: trees, bushes, rocks, cliff faces, ground patches and dirt paths. The colours are at the top of the file.
- `Server/PlotLook.luau`: skull gate, hunter's camp, training yard, and the extras each pen upgrade adds (`Tier`, levels 1 to 6).
- `Server/Decor.luau` builds hills and lane walls, then lets `Server/ZoneDress.luau` dress each zone. If that fails, Decor plants its own props.
- `Client/DetailLod.luau` hides folders tagged `SFMDetail` when they are far away. Never put anything that collides or carries logic in them.
- After a change run `python3 research/renderer/check_v8.py --refresh`. It must say PASS.

## Performance (v16)
What the game does to stay smooth with 3D models (tests: `tests/perf/run.sh`, about 4 minutes):
- **Wild monsters** (`WildRenderer`): near ones move every frame, far ones as soon as they would be one pixel off, those off screen are
  hardly touched, those deep in a tunnel sleep. Whatever the crosshair could touch is exact in every frame, so shots hit as before.
  Models further down the lane are built early and hidden, up to 6 biomes past the player's last one.
- **Pen monsters** (`Client/PenLod`): six full pens are 108 monsters. Far ones lose particles, lights and shadows, and use the low-triangle
  version if the pack has one. Standing pets send fewer updates to the players.
- **Pictures** (`UI/Thumbs`): Index, bag and hotbar pictures are filled in when they scroll into view, then stand still.
- `Shared/VoxelSizes.luau` stores the block monsters' sizes. After changing a block monster run `tests/perf/run.sh --dims`.

**Low-triangle versions** need a new pack. Settings of `tools/blender/pack_models.py` (try them with `OUT=/tmp/test` first):
```
TEX=512 BOSSTEX=1024 MAXT=6000 FAR=2000 python3 tools/blender/pack_models.py monsters
```
`FAR` adds a copy of each monster with that many triangles, `MAXT` limits the full ones, `TEX` / `BOSSTEX` are the texture sizes. Then import
the pack as usual. Packs without `FAR` still work, they just always show the full monster up close.

**Budgets**: normal monster 5,000 triangles (6,000 at most), boss 6,000 (8,000 at most), far version 1,500-2,000, gun 4,000, dummy 5,000. One
texture and one material each: 512 px, bosses 1024. Whole view on a phone: under 500,000 triangles and 500 draw calls, under 1.3 GB memory.

**Readout for admins**: admin menu > SERVER > **PERFORMANCE READOUT**. A small box on your own screen shows FPS, the slowest frame, script time,
monsters on screen, triangles, draw calls and memory ("-" = the game can't read that number). Press it again to remove it. Good places for a
screenshot: the lobby with full pens, the scope at zoom 0 and at full zoom, the Index just after opening it.

## Light, sky and zone moods (v18)
Deep blue sky, warm sun from the left, cool shade, clear air near and soft blue distance; each of the 18 zones has its own mood in the scope.
**All numbers are estimates made without Roblox: tune them once on screen.** Admin menu (F2) > SERVER > **LIGHT TUNER**: sliders change only your screen,
`<` `>` show the lobby and all 18 zones, PRINT writes the numbers to the box and the console (F9). Send them back, or paste them yourself:
lobby and zones into `Client/GradeData.luau`; lobby and "world" values also into `Server/Atmosphere.luau`, `pack.py` and `default.project.json`.
- Two settings can only be changed in Studio, not by scripts: **Lighting > LightingStyle = Realistic** and **PrioritizeLightingQuality = on**. New place files
  from `pack.py` have them; in a place you already saved, set them by hand once. If weak phones run badly, try PrioritizeLightingQuality off first.
- Tests: `tests/look/run.sh`. Pictures of all zones: `research/renderer/lightzones.py`. Notes for artists: `research/look/light_notes.md`.

## Editing the code
All scripts live in `src/` (Rojo layout, `default.project.json`). Rebuild the place with `python3 pack.py`.
Mesh tests for monsters, guns and dummies (mock Roblox, no Studio): `tests/mesh/run.sh`.

## Lane props (v18)
- `Shared/PropKit.luau`: 108 props, six per zone (landmark, two medium, three small), as blocks or as imported 3D models. The zone colours at its top are also
  read by the Blender scripts. `Server/ZoneDress.luau`: where they stand (COMP = the four hand-made layouts, PLAN = which zone uses which).
- 3D versions: import `models/packs/SFM_props.glb` like the other packs. Without it the block versions are used.
- Rebuild: `python3 tools/blender/props_a.py` (zones 1-6), `props_b.py` (7-12), `props_c.py` (13-18), then `pack_models.py props`. `FAST=1` = quick preview.
- Tests: `python3 tests/props/run.py` (nothing in the way of shots or views, import, budgets). Pictures: `tests/props/sheet.py`, `tests/props/world.py`.

## Importing the 3D models (v15)

1. Open the place in Studio, then **File > Import 3D**.
2. Import `models/packs/SFM_monsters_zones1to6.glb`, `SFM_monsters_zones7to12.glb`, `SFM_monsters_zones13to18.glb`, then `SFM_guns.glb`, `SFM_dummies.glb` and `SFM_props.glb`. Leave "Merge Meshes" off.
3. Leave the imported models wherever they land and save the place. When the game starts, `Shared/ModelImport` files each model,
   stands it upright and turns it the right way (every model carries three tiny marker parts for this). No renaming or dragging.

Anything without a 3D model keeps its block version. A new place file from `pack.py` does not contain the imported models: import again,
or save each pack as a Roblox model once and put its id in `Config.MeshPackAssetIds` / `GunMeshPackAssetIds` / `DummyMeshPackAssetIds`.
Models are built by the scripts in `tools/blender` (`pip install bpy`); `pack_models.py` makes the packs.
