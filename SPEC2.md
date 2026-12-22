# Snipe for Monsters v2 — "match Snipe For Animals" rebuild spec

READ FIRST: /home/claude/sfm/SPEC.md (v1 contract, still valid unless changed here), then the research:
/home/claude/sfm/research/hud.md, menus.md, world.md (what the real game looks like; [C] = confirmed).
The user wants the game to look and play EXACTLY like Snipe For Animals (Marde Studios) — same layout,
same flows, same style — while keeping our own name ("Snipe for Monsters"), our own original monster
theme/names and our own art (no copied logos/images/names of their guns/animals). Where research is
silent, pick the most typical Roblox-simulator choice and keep it consistent.

The v1 code works and is integrated. Change it carefully: keep public function names/signatures listed
here so the other agents' code still fits. Every file must still pass `luau-compile --null`
(binary: /tmp/luau/luau-compile — you MAY run it on your own files: `/tmp/luau/luau-compile --null <file>`;
run it from /tmp, pass absolute paths). Nobody can run Roblox Studio; re-read your code.

## 1. Data changes (Config.luau — owner: DATA agent; everyone else reads these names)
Keep every existing Config function and field name working. Changes:
- `Config.Rarities` → 12 tiers in this order: Common, Uncommon, Rare, Epic, Legendary, Mythic, Secret,
  Ancient, Divine, Ethereal, Cosmic, Eternal. Fields {name, color: Color3, weight, mult, glow: boolean}.
  Use the research's suggested colors (menus.md §11a). `color2` optional for gradient tiers (Cosmic/Eternal).
- `Config.SpeciesPerBiome = 8`. `Config.Biomes` → 18 biomes, ranges (v16 ladder): 0, 25, 750, 4K, 12K, 30K, 80K,
  250K, 700K, 4M, 25M, 150M, 1.4B, 6.5B, 22B, 180B, 800B, 7.5T. Our OWN monster-themed biome names/colors/
  materials/prop types (reuse the 12 existing prop types; add new prop keys only if you also list them in
  Config.PropTypes so the WORLD agent knows: WORLD will implement any new key). Each biome: 8 species
  names (original cute monster names), `rarities = {8 rarity indices}` (rising like the real game: farm
  starts Common, Alien ends with an Eternal), palette of 8 hex colors.
- `Config.Species[s]`: s = (b-1)*8 + slot. Fields: name, biome, slot, rarity, color, color2, income, feat.
  feat gains more variety: body 0..4 (box, tall box, round, wide/low, long quadruped), eyes 0..3,
  top 0..6, extra 0..5, legs 0..2 (two, four, six/no-legs-floaty), plus `pattern` 0..3 (none, stripes,
  belly, two-tone). Income: escalate per biome ~×5 and per rarity so late game reaches Qa/s.
- Spawn weight of a species inside its biome = Config.Rarities[rarity].weight.
- Sizes unchanged (Normal..Titanic). Mutations → Normal, Silver 1.5, Gold 3, Ruby 5, Rainbow 10, Frost 15
  (Frost replaces Galaxy; Frost is boosted during the Blizzard event). Income formula (research: additive):
  `PetIncome = species.income * (size.mult + mutation.mult - 1)`. Odds unchanged in spirit.
- `Config.Guns` → 21 blasters with our own names, same progression as the research table (prices: own ladder since v16; dice
  sets, scope from #6 on, rarity name). Fields: {name, cost, dice = {diceTypeIndex,...} (e.g. {2,2,1}),
  zoom (no-scope guns zoom 3, scoped 8..40), scope: boolean, rarity: rarityIndex, color}.
  Remove `diceType`; keep a helper `Config.GunDice(g) -> {types}`.
- `Config.Dummies` → ~22 tiers (Wood free +1 … like research §8 dummy list, own names fine), fields
  {name, gain, cost, color, material}.
- `Config.StartCap = 8`; `Config.Caps = {{10,20e3},{12,2.2e9},{14,18e12},{16,140e15},{18,100e18}}` (v16 ladder, gun and dummy prices too: see Config.luau).
- `Config.LuckTags = { {odds=100,text="NICE LUCK!",color}, {odds=1000,text="AMAZING LUCK!",color},
  {odds=10000,text="INSANE LUCK!",color} }` (tag = highest whose odds <= Config.Odds(pet)).
- `Config.Announce = { minOdds = 5000 }` (server-wide "X caught a ..." banner above this).
- `Config.Train2x = { seconds = 300, cooldown = 1800 }` (free "2X TRAIN 5 MIN FREE!").
- `Config.Events = { every = 1800, list = { {id="GoldenSun", name="GOLDEN SUN", seconds=300, cash=2,
  color}, {id="Blizzard", name="BLIZZARD", seconds=300, frostLuck=5, color} } }` (alternate).
- `Config.Quests`: daily bounty system (3 quests). `templates = { {id, text="Catch %d monsters",
  kind="catch", base=10}, {kind="catchRarity" (rarity >= X)}, {kind="train" hits}, {kind="earn" cash scaled
  by income}, {kind="mutation"}, {kind="size"} }`, `rewards = { {kind="cash", seconds=600}, {kind="boost",
  seconds=600}, {kind="egg"} }` for completing 1/2/3, reset every 24h (os.time day), 1 free reroll each.
- `Config.Layout` additions (plot-local): `SnipeZone = Vector3.new(0,12,9)` (green zone, radius 7),
  `TrainZone = TrainPad` radius 5 (white dashed circle + table), `DummySign = Vector3.new(30,12,58)`,
  `CapSign = Vector3.new(0,12,74)`, `BountyHunter = Vector3.new(-24,12,12)`, `Train2xSign = Vector3.new(58,12,70)`.
  Biome length: keep 110 (18 biomes → lane ends at z≈-1988). Gate barrier stays.
- Keep `Config.IdxKey`, `Format` (extend suffixes up to at least Dc), `Money`, `FullName`, `RollTier`,
  `Odds`, `PlotOrigin`, `PedestalPos`, `BiomeZ`, `BiomeAt`, `SellPrice` (= income × 60).

## 2. Protocol changes (server ↔ client)
- New remote `Announce` (already in Net.luau): S->ALL (text, color, kind) kinds "catch", "event".
- State snapshot adds: `train2xEnd`, `train2xReadyAt`, `event = {id, name, endsAt} | false`,
  `nextEvent = {id, name, at}`, `quests = { {id, text, kind, goal, progress, done, rerolled}, x3 }`,
  `questsDone` (0..3), `questsReset` (os.time), `questRewards = {false|true, x3}` (claimed flags),
  `bestIncome`. `rangeMul` includes train2x (and chest). `cashMul` includes GoldenSun.
- ShootResult adds `odds` (Config.Odds(pet)), `tag` (luck tag text|nil), `tagColor`.
  `dice` = list of {type, value}. luck = product of values (× lucky 3).
- New Actions: "Train2x"() claim free 2x train; "QuestReroll"(i); "QuestClaim"(n) claim reward n (1..3)
  when questsDone >= n; "BuyDummySign"() = buy next dummy; "BuyCapSign"() = buy next cap (same as BuyCap).
  Existing Actions unchanged. New Notify-style popups: server fires Notify for "NEW GUN UNLOCKED!" is NOT
  needed — client UI decides when to show unlock popups from snapshot (gun affordable first time).
- Egg reward: grants a random monster from the player's highest unlocked biome (normal roll with luck 1),
  delivered like a catch (client shows it with UI.ShowRoll-compatible result where dice = {}).

## 3. Client UI (two UI agents). Target look (from research):
- ALL CAPS labels, FredokaOne, white text with thick black stroke, chunky rounded buttons with gradients.
- TOP CENTRE: range progress bar "NEXT: <BIOME> 20.1K / 30K" ("MAX RANGE!" at end); RIGHT next to it a
  purple square 2X TRAIN button (hand glyph + "x2"); when active shows countdown under it; when free shows
  "FREE". Above/under the bar: LUCKY SNIPE banner (gold) "LUCKY SNIPE 7/20" + small "DETAILS" button
  (opens "Lucky" panel). Event banner "WEATHER EVENT: GOLDEN SUN 4:32" / "BLIZZARD IN 24:32" small under it.
- LEFT: big red SHOP button (basket glyph, "SHOP"), blue INDEX button under it, then smaller buttons
  MY ANIMALS (green paw), QUESTS (orange scroll). Nothing else on the left.
- Cash: research shows no cash HUD; Roblox leaderstats (top-right) shows Cash & Range — keep leaderstats
  and ALSO show a compact cash counter bottom-left above the hotbar ("$1.23M" green + "+$4.5K/s").
- BOTTOM: Roblox default hotbar (Blaster in slot 1) — re-enable the CoreGui Backpack.
- NO BASE/SNIPE/TRAIN tabs. Modes are entered by walking into zones; a big red "LEAVE" button
  (bottom-centre) exits snipe/train.
- Scope: black vignette, red crosshair, header "SHOOT A MONSTER!", vertical zoom SLIDER on the right
  (drag; W/S hint on PC "W/S TO ZOOM"), big round SHOOT button bottom-right on touch only. Aim label:
  monster name + coloured rarity text; out of range → red "TOO FAR!" + "NEED 10M RANGE". No distance.
- Train: LEAVE button, "TAP TO SHOOT FASTER!" (touch) / "CLICK TO SHOOT FASTER!", red "+N" floats.
- Catch flow (UI.ShowRoll): (1) dice row centered, each die coloured by its type (Normal white, Golden
  gold, Rainbow animated gradient, Void dark, Glitch green), spinning then landing one by one, big
  "LUCK x1 → x324" counter; "CLICK TO SKIP" at bottom (tap skips to the end). (2) a glowing EGG (built from
  frames, rarity-coloured) wobbles, cracks, flashes; label "[1 IN 8]" and size word. (3) banner across the
  screen: "YOU CAUGHT" small + big "SILVER MASSIVE BLOBBIT" in rarity colour, rarity name, "1 IN 7,827",
  "+$6.6M/S", luck tag ("INSANE LUCK!") stamped with bounce, monster thumbnail spinning, "CLICK TO
  CONTINUE". No extra buttons (EQUIP BEST is in My Animals). Where-line small ("SENT TO BACKPACK").
- Popups: "NEW GUN UNLOCKED!" (when a not-owned gun first becomes affordable: name, dice icons, price,
  green BUY + X) and "NEW DUMMY UNLOCKED!" (price without "$", green BUY). Server-wide announce banner at
  top: "<Player> CAUGHT A SECRET VOID EMPEROR! (1 in 1.2M)". Toasts centre-top.
- Panels (purple header windows like the real Shop):
  * "Shop" (from SHOP button): purple window; boosts section (Free Chest status, 2X TRAIN), gun shortcut,
    and at the BOTTOM the codes box + green REDEEM.
  * "Guns" (opened from the Gun Shop counter prompt): list of 21 blaster cards: thumbnail-ish swatch,
    name in rarity colour, rarity label, row of mini dice icons, scope icon, BUY (green, price) /
    EQUIP (blue) / EQUIPPED (grey); locked/unaffordable greyed.
  * "Animals" (MY ANIMALS; "Bag" stays an alias): rows/cards with thumbnail, name, size/mutation, rarity,
    $/s, PICK UP / PLACE and SELL buttons, green EQUIP BEST at bottom, capacity "8/10".
  * "Sell" (Sell stall): total value + big SELL ALL (N); list with per-item SELL.
  * "Index": tabs per biome (18) with 8 slots each; caught = coloured thumbnail, uncaught = black
    silhouette "?"; header "52/144"; completing a biome tab shows its permanent reward "+15% CASH".
  * "Quests" (Bounty Hunter NPC / QUESTS button): 3 quest rows with progress bars and FREE REROLL, reward
    track 1/2/3 with CLAIM buttons, reset timer.
  * "Lucky" (DETAILS): explains Lucky Snipe + counter.
  * "Help", "Pet" stay.

## 4. Ownership (only edit your files!)
- DATA: src/ReplicatedStorage/Shared/Config.luau
- MODELS: Shared/MonsterBuilder.luau, Shared/ModelKit.luau
- SERVER: ServerScriptService/Server/GameService.luau, DataService.luau, Main.server.luau
- WORLD: ServerScriptService/Server/PlotService.luau, Decor.luau, Build.luau, Atmosphere.luau (+ new helpers there)
- UI-HUD: Client/UI/init.luau, Theme.luau, Widgets.luau, Hud.luau, Thumbs.luau, new Client/UI/Popups.luau
  (Theme/Widgets/Thumbs: you may ADD and restyle but must not remove/rename existing exports or change
  their signatures — UI-MENUS uses them).
- UI-MENUS: Client/UI/Dice.luau (`Dice.Play(parent, result)` yields until done, now also plays the egg),
  Client/UI/Card.luau (`Card.Show(parent, result, ctx)` yields until closed: the YOU CAUGHT banner),
  Client/UI/Panels.luau (same exports: Init, IsOpen, Current, Open, Close, Refresh, Relayout) + any new
  child modules under Client/UI/ named Panel*.luau (required from Panels via script.Parent.X).
- CONTROLS: Client/Main.client.luau, ModeController.luau, WildRenderer.luau, Effects.luau.

## 5. UI public API (init.luau) — v1 API plus:
- `UI.Bind` names: "Shoot"(), "Zoom"(factor), "ZoomSet"(absoluteZoom), "Mode"(mode) ("base" from LEAVE).
- `UI.SetMode(m)`: "base" | "snipe" | "train" (shows LEAVE in snipe/train; scope only in snipe).
- `UI.SetAim(info|nil)` info = { name, rarity, tooFar: boolean, need: number } (distance no longer shown;
  accept legacy `locked` as tooFar).
- `UI.SetZoom(z, maxZ)` drives the slider.
- `UI.Announce(text, color?, kind?)` (init also listens to the Announce remote).
- `UI.ShowUnlock(kind "gun"|"dummy", index)`.
- `UI.Float(worldPos, text, color?)` unchanged (training uses red).
- `UI.OpenPanel(name, arg)` names: Shop, Guns, Animals (alias Bag), Sell, Index, Quests, Lucky, Help, Pet.

## 6. World (WORLD agent) — what must exist on each plot (plot-local, Config.Layout)
- Green glowing SNIPE ZONE at SnipeZone (flat Neon green circle + "SNIPE" floor text) — CONTROLS enters
  snipe when the character stands in it (no prompt needed; keep a prompt as fallback, Action "Snipe").
- Training: white dashed ring (segments) + small table/stool at TrainZone; dummy as before; a sign above
  the dummy "+N PER SHOT" (update on SetDummy).
- Dummy upgrade SIGN at DummySign: "WOOD > STRAW" + "$1.5K" on a green/red button-looking panel, prompt
  Action "BuyDummySign"; `PlotService.SetDummy` also refreshes this sign ("MAX" at the end).
- Capacity SIGN (orange, paw glyph) at CapSign: "8 > 10" "$20K", prompt Action "BuyCapSign"; new API
  `PlotService.SetCap(plotIndex, cap)` refreshes it. Pen fence grows visibly with cap (pedestals).
- 2X TRAIN sign at Train2xSign: "2X TRAIN • 5 MIN FREE!" prompt Action "Train2x".
- Bounty Hunter NPC (blocky character, cowboy hat, built from parts) at BountyHunter, prompt
  ("E TALK", Action "Quests").
- Gun Shop counter (rifles on wall racks), Sell booth (big SELL sign), Index stand, orange Free Chest:
  keep, restyle to match. Gun Shop prompt Action "Guns". Paths: yellow path spawn→pen, orange path
  gun shop→ledge (flat parts).
- 18 biomes in the lane (Config.Biomes), gates as v1.
- Pen monsters labels: name in rarity colour + "$X/s" (and size/mutation).
New PlotService API additions: `SetCap(plotIndex, cap)`. Everything else as v1.

## 7. Controls (CONTROLS agent)
- Zone entry: each Heartbeat check HRP distance to plot SnipeZone/TrainZone (radius from Config); enter
  mode once per entry; LEAVE (UI Bind Mode "base") exits and steps the character 8 studs back out of the
  zone so it doesn't re-trigger until they walk in again.
- Re-enable CoreGui Backpack (hotbar). Remove 1/2/3 mode hotkeys. W/S (and wheel) zoom; slider ZoomSet.
- Wild monsters: BillboardGui over each with rarity name (coloured, caps) e.g. "LEGENDARY", and name;
  black silhouette "?" style for monsters never caught (Store idx) is a nice touch — optional.
- Client MAX RANGE marker: a red translucent Neon line across the lane at the far edge of the last unlocked
  biome + BillboardGui "MAX RANGE" (move it when range changes).
- Aim info → `{name, rarity, tooFar, need}`.
- Shot "cinematic" (cheap): fast Neon bullet part flying along the ray (0.12–0.25 s) before the request
  result is shown; small camera kick.
- Training: red "+N" floats; prompts for new actions: Guns → UI.OpenPanel("Guns"), Quests → "Quests",
  BuyDummySign / BuyCapSign / Train2x → UI.Action(name) (via `UI.Action` exported by init).
- Effects: unchanged API; add Effects.Bullet(from, to, color, duration) returning after landing.

## 8. Server (SERVER agent)
Implement §1/§2: dice sets, additive income (Config.PetIncome), 12 rarities, 18×8 species, StartCap 8,
quests, events loop (alternate every Config.Events.every; Announce at start and when 60s left?),
Blizzard boosts Frost odds, GoldenSun cash ×2, Train2x, egg rewards, luck tags + Announce for rare catches
(odds >= Config.Announce.minOdds) to all players, new Actions, PlotService.SetCap calls, save migration
from v1 saves (species index scheme changed: drop/convert old pets safely — simplest: convert old species
s(1..72, 6 per biome) to same biome & nearest rarity slot in the new table; galaxy mutation 6 → frost 6).
