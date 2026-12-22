# Snipe For Animals (Marde Studios, Roblox) — HUD research

Researched 2026-12-12. Game: https://www.roblox.com/games/134649509355224/Snipe-For-Animals
(created 2026-11-14 by Marde Studios, group 943135088; ~125M visits by 12 Dec per https://www.rolimons.com/game/134649509355224).

## 0. READ FIRST — limits of this research

- **No screenshot pixels could be inspected.** Every attempt to WebFetch an image (progameguides.com
  jpgs, static.allthings.how webp, robloxdatabase png, beebom jpg, r2.bloxron.com, tr.rbxcdn.com
  thumbnail, i.ytimg.com, cavecasualties jpg) returned SERVER_ERROR, and curl to those hosts is
  blocked by the sandbox proxy (403). YouTube pages redirect to a Google captcha. Fandom, Reddit,
  Sportskeeda and Baidu returned nothing usable or were robots-blocked. No official Trello or
  patch notes exist (snipeforanimalscodes.com update log says "no official patch notes exist").
- Consequently **all "confirmed" facts below come from guide-site TEXT, captions and alt text**
  (mainly allthings.how, which writes detailed per-screenshot alt text, plus code-guide sites).
  Those confirm **text strings, which elements exist, a few colors, and a few coarse positions**
  ("top of screen", "left side"). They do NOT give pixel positions, fonts, hex colors, corner
  radii or the exact left/right button stack.
- Many "wiki" domains (snipeforanimals.wiki, snipeforanimalswiki.wiki, snipeforanima.wiki,
  snipe--for--animals.wiki, etc.) are low-quality AI-generated SEO sites; I ignored claims from them
  that conflict with screenshot-based sources (e.g. snipeforanimals.wiki's "Coins", "Starter Rifle
  2x zoom" are fabricated).
- Section 9 gives a concrete **inferred** layout spec (genre conventions of 2025-26 Roblox
  "brainrot/egg tycoon"-style sims that this game clearly follows) so a developer has something
  buildable. Treat everything in section 9 as design guesses, not facts.

Confidence legend: **[C-high]** several independent sources quote it; **[C]** one reliable source
(screenshot caption/alt text); **[C-low]** single low-quality source; **[I]** inferred.

---

## 1. Top-of-screen HUD (walking around base)

### 1.1 Range progress bar to next biome  — **confirmed, top of screen**
- Position: "the progress bar at the top of your screen always shows the next biome requirement"
  [C-high] — https://www.rosenberryrooms.com/complete-snipe-for-animals-beginners-guide ,
  "the bar across the top of your screen" https://beatcopgame.com/complete-snipe-for-animals-beginners-guide/ ,
  progameguides "a progress bar at the top of the screen showing Range progress and the requirement
  for the next biome" https://progameguides.com/roblox/complete-snipe-for-animals-beginners-guide/ ,
  cavecasualties "Shown at the top of the screen" https://cavecasualties.org/snipe-for-animals/
- Text formats quoted from screenshots [C-high]:
  - `NEXT: SNOW 44.4K / 50K`, `NEXT: OCEAN 388K / 750K`, `NEXT: MYTH 196B / 300B` (cavecasualties)
  - `NEXT: DESERT 3.06K / 15K` (https://cavecasualties.org/snipe-for-animals/guns/)
  - `NEXT: SAVANNA` with `351/750` / `496 / 750` (allthings starter guide; snipeforanimals.org/range-and-areas/)
  - `NEXT: VOLCANO` with `304M` / `365M` of `750M` (https://allthings.how/snipe-for-animals-blizzard-and-the-frost-machine-winter-event/)
  - `DINO 2.51M / 10M` (allthings luck guide, described as "gate text"/readout) [C]
  - At cap: `MAX RANGE!` at 13.3T (cavecasualties) [C]
  - So the label is `NEXT: <BIOME UPPERCASE>` + `<current> / <gate>` using K/M/B/T/Qa suffixes,
    1–3 significant digits ("44.4K", "2.51M", "196B"). Some screenshots show the label without
    "NEXT:" ("DINO 2.51M / 10M") — likely the biome name sits on/above the bar and "NEXT:" is a
    small prefix. [I]
- **Purple "x2" hand button next to the Range bar** [C]: "The Range bar at 365M of 750M toward
  Volcano, with the purple x2 button next to it." / alt "Range bar at 365M of 750M toward Volcano
  with a purple x2 hand button on screen" (allthings blizzard article). Rosenberryrooms range guide:
  "the purple hand button … doubles training gain while active"
  https://www.rosenberryrooms.com/snipe-for-animals-range-guide-range-train-faster
  - This is the **2X TRAIN** control. allthings luck guide: 'a "2X TRAIN" button' on the HUD and
    'A "2X TRAIN" countdown timer at the top of the screen' (rarities guide). Base poster reads
    `2X TRAIN • 5 MIN FREE!` [C-high]. Script hubs list "Auto tap x2 / Press the x2 taps, boost every
    cooldown" (https://robscript.com/snipe-for-animals-scripts/) → it is a free, cooldown-gated
    tap-to-activate 5-minute boost; when active it shows a countdown. [C-low/I]
  - Icon: a hand (likely pointing/tapping hand, "tap") on purple; label "x2". [C for color+hand]
- Range value during training shows multiplier: `808K x2` [C] (allthings luck guide) — i.e. when the
  boost is active the range number is suffixed with "x2".

### 1.2 LUCKY SNIPE banner + counter + DETAILS — **confirmed, top of screen**
- "A `LUCKY SNIPE` banner sits at the top of the screen with a counter beside it and a `DETAILS`
  button. It stays visible while aiming and walking." [C-high]
  https://allthings.how/snipe-for-animals-guide-how-luck-rolls-and-range-training-work/
- Also referred to as "Lucky Snipe event panel with a Details button" (starter guide), "Lucky Snipe
  panel and a Details button on the HUD" (rarities guide), visible while running back to the plot,
  while aiming near other players, by the Gun Shop, in the green shooting lane. [C-high]
- Counter meaning: "how many Lucky Snipe uses remain" (https://snipeforanimals.info/wiki) [C-low].
  "Open Details in-game to see the odds" [C-low]. Lucky Snipe effect = guaranteed Gold mutation +
  minimum Huge size (rosenberryrooms) [C-low].
- Purchasable as "Super Lucky Snipe" 1/3/10 (14/39/123 R$) — so DETAILS likely opens a popup
  explaining + buy buttons. [I]
- Relative position to the Range bar is not stated. Since both are "top of the screen", most
  likely: Range bar top-center, Lucky Snipe banner just below it (or top-right). [I]

### 1.3 Cash display / income per second / luck display
- **No source describes a total-cash counter, an income/s HUD readout, or a luck stat readout on
  the HUD.** cavecasualties explicitly: "Cash and income display formatting [not described]";
  allthings starter: "Luck and cash counters are not described as labeled HUD elements";
  snipeforanimals.org: "per-second pen income ("$6/s") but no total cash label".
- Income IS shown on world billboards (`$33.8K/s`, `$60.9K/s`) — see §4. [C]
- Luck is shown only transiently during the dice roll (`Luck x1` → `Luck x6,000`, `x10,368`,
  `x36,000` "on the HUD") — see §3.3. [C-high]
- A Roblox sim of this type virtually always has a cash pill (bottom-center or left-middle) — see
  §9 for the inferred placement. [I]

### 1.4 Event / weather banners & timers (top)
- `WEATHER EVENT` banner with `BLIZZARD: FROST SHARDS` "across the top of the screen" [C]
  (allthings rarities guide caption 11; frost-machine article).
- `BLIZZARD IN 24:32` countdown when no blizzard is active (mm:ss) — position not stated [C].
  Blizzard every 30 min (sources disagree :00/:30 vs :15/:45), lasts ~5 min.
- Frost shards: "the blue ice-crystal number above Range" (cavecasualties) [C-low] → a blue
  frost-shard currency counter sits directly above the Range bar during the winter event.
- Server-wide spawn alert text: `An Eternal Antenna Elk is spawning in Alien Planet!` [C]
  (likely chat/system message or top toast).
- Boss text: `THE BLIZZARD GOLEM: SHOOT IT DOWN TOGETHER!` [C-low] (cavecasualties).
- Free-chest boost timers (2X MONEY, 2X RANGE, 10 min) — sources only say "check the HUD for active
  multiplier icons"; no layout described. [C-low]

---

## 2. Side menu buttons

### Confirmed
- **Shop** — LEFT side of screen [C-high: destructoid, ofzenandcomputing, dexerto, pocketgamer,
  techwiser, games.gg, snipeforanimals.net, allthings "Shop button on the left of the screen (in a
  screenshot)"]. **Red** button [C: techwiser "red Shop button on the left side", snipeforanimals.org
  "Red, on the left edge"]. **Basket icon** [C: games.gg "the basket icon", snipeforanimalsdb
  "left basket icon", snipeforanimals.com].
- **Index** — LEFT side, **blue**, directly **beneath** the Shop button [C: snipeforanimals.org/codes/how-to-redeem/
  "The blue button beneath it is the Animal Index"; snipeforanimals.org/animals "Index from the left
  side of the screen"; snipeforanimals.net "Animal Index also opens from the left"].
- **My Animals** — a panel ("side menu"/"panel") with EQUIP BEST [C-high]; the opener button
  location is not stated. Console bumper prompts for "Shop and My Animals" (beatcopgame) suggests
  these two are the primary HUD buttons. [C-low]
- **No Codes button** — codes are at the bottom of the Shop ("there is no separate Codes button")
  [C]. No Settings / Rebirth / Quests button is described anywhere. Daily Quests come from the
  Bounty Hunter NPC (world prompt `E Talk`), not a HUD button [C-high]. No rebirth system exists
  in any source [C-high by absence].
- **Hotbar** along the bottom (standard Roblox backpack: gun in slot 1, caught animals as tools)
  [C: "hotbar at the bottom", "weapon slot 1 selected", "Animals sit in the hotbar before placement"].
- **LEAVE** button appears while standing in the training circle [C-high] (position not stated;
  likely bottom-center or right). 

### Not found
- Right-side stack contents, any gift/free-reward HUD button (the Free Chest is a WORLD object
  beside the Gun Shop, not a HUD button), Robux store shortcut buttons, settings gear.

---

## 3. Scope view (scoped in at the shooting ledge)

### 3.1 Confirmed elements
- Header text **`SHOOT AN ANIMAL!`** across the top [C-high: allthings x4, snipeforanimals.org
  "across the top and a crosshair in the middle"].
- **Red crosshair / reticle** centered [C-high: "red crosshair", "A red reticle marks the target"].
- **"Scope crosshair with zoom sliders"** [C] (allthings frost-machine article) → a vertical
  zoom slider is drawn in the scope view.
- **Zoom: W = zoom in, S = zoom out** shown on screen as "W and S zoom controls" [C-high]
  (alt text: "SHOOT AN ANIMAL scope view aimed at an Uncommon animal with W and S zoom controls
  shown"). So the slider is labeled with W (top) / S (bottom) key hints on PC. [C for hints, I for
  orientation]
- **Red `MAX RANGE` marker/line** showing the edge of your reach in the lane [C-high]; also used as a
  tag over an animal at the edge ("Crosshair on a rare animal tagged MAX RANGE").
- **`Too Far!`** warning when the target is beyond your Range [C-high].
- **Rarity label above each animal** while aiming: `UNCOMMON`, `RARE`, `LEGENDARY`, `ANCIENT`…
  [C-high]. Colors not given.
- **No numeric distance readout** [C: allthings "Distance is not shown as a number"].
- Mystery animals appear as **black silhouettes** with a "Mystery" label [C].
- Script hubs reference "Full scope power / Auto Max Scope Power" [C-low] → there may be a
  scope "power"/zoom level value (the slider). 
- Rarity order: Common, Uncommon, Rare, Epic, Legendary, Mythic, Secret, Ancient, Divine,
  Ethereal, Cosmic, Eternal (+ Mystery, Event, Scaled) [C-high: beebom, rosenberryrooms].

### 3.2 Catch flow (after hit)
- Egg appears with odds label `[1 in 8]`, `[1 in 32]`, `[1 in 420]` (square brackets) [C-high].
- **Dice roll**: three dice spin on screen, counter `Luck x1` climbs as they land; `CLICK TO SKIP`
  prompt [C-high]. Dice types: Normal, Golden, Rainbow (+Void, Glitch in shop).
- **Catch banner**: `YOU CAUGHT SILVER MASSIVE WEREWOLF` + `1 in 7,827` + luck tag
  `NICE LUCK!` / `AMAZING LUCK!` / `INSANE LUCK!`; `CLICK TO CONTINUE` [C]. Card shows name, size,
  rarity, odds, $/s [C]. Word order: MUTATION SIZE NAME (e.g. `GOLD HUGE VAMPIRE`, `RUBY BIG WENDIGO`).
- Special cutscene `RUBY EMPEROR!` [C-low].
- Sizes: Big, Large, Huge, Massive; Giant, Gigantic, Colossal (+Titanic) [C]. Mutations: Silver,
  Gold, Ruby, Rainbow, Frost [C-high].

### 3.3 Mobile
- Sources only say: virtual joystick, "Tap Shoot / Aim Button on HUD", "fire/scope HUD buttons",
  jump button bottom-right (standard Roblox) [C-low]. Nothing specific about zoom +/- buttons on
  mobile; since PC shows W/S hints on the slider, mobile very likely shows tappable +/- (or
  draggable slider) in the same place. [I]

---

## 4. Over-head / world billboards

- **Pen animal labels**: income above each placed animal, format `$6/s`, `$5.28M/s`, `$33.8K/s`
  [C-high]. Labels also show name and size/mutation tags `LARGE`, `BIG`, `SILVER` and sometimes
  rarity [C: snipeforanimals.org/animals]. Exact stacking unknown; inferred stack (top→bottom):
  mutation/size tag, NAME, rarity (colored), `$X/s` (green/yellow). [I]
- **Other players' plot income** displays line the yellow path ("Income displays for other
  players' plots line the yellow path") [C].
- **Upgrade signs** (world SurfaceGuis on the plot): dummy `WOOD > STRAW $1.5K`, `FIRE > SAMURAI`
  `$250B`; capacity signs with **paw icon** `10 > 12 $40M`, `14 > 16 $30T` (first one **orange**);
  price shown on a **green** buy button (one red `$250B` button seen) [C-high].
- Training dummy floating numbers: `+250K / shot`, `+150` in **red** [C].
- NPC labels: Bounty Hunter "Daily Quests", Yeti `Roll Frost on your animals`, prompts `E Talk`,
  `E Upgrade` (Roblox ProximityPrompt) [C].
- Free Chest: **orange**, `Ready to claim!` → `Verify & Claim` → `CLAIMED`; toast `Free gift claimed!` [C-high].
- Hub board: `WINTER IS COMING! IN` + days/hours/minutes countdown [C].
- Tutorial: `STEP ON THE CIRCLE!`; white dashed circle around training table [C].
- Popups: `NEW GUN UNLOCKED!`, `NEW DUMMY UNLOCKED!` + `YOU CAN NOW BUY Fire Dummy 60B` with green
  `BUY`, `NEW FENCE UNLOCKED!` [C-high].

## 5. Menus (for completeness)
- **Shop window: purple** [C: snipeforanimals.org]. Top has a `GIFT!` button next to close [C-low x2].
  Gamepass cards first: x2 Cash "Double cash from every animal!", x2 Range "Double range from every
  training session!". Bottom Codes box: header "Got a code? Type it in for free rewards!",
  placeholder `Enter code here`, **green** `REDEEM` → header becomes `Redeemed!` [C-high].
- **My Animals**: rows with `PICK UP` and `SELL`, **green** `EQUIP BEST` at bottom,
  `ON YOUR PLOT 16/16` [C].
- **Sell Animals**: total value at top, `SELL ALL (n)`, `SURE?` confirm [C].
- **Index**: area tabs, total `x / 159`, locked slots, trail rewards (`Mystic Trail +20%`) [C].
- **Gun Shop** (world counter → menu): `EQUIP`, `EQUIPPED`, `Owned`, rarity Common→Legendary [C].
- **Frost Machine**: tabs `1K`/`2K`/`5K`, `FREEZE 1K` per card, `2x CHANCE 49`, `ODDS`, `0/30` [C].

## 6. Colors confirmed (from captions)
Shop button red; Index button blue; x2 train button purple with hand icon; Shop window purple;
REDEEM/EQUIP BEST/BUY green; crosshair red; MAX RANGE marker red; Free Chest orange; first paw
capacity sign orange; frost shard number blue; training circle white dashed; shooting lane green;
plot path yellow (hub path orange per another article). No hex values available anywhere.

## 7. Fonts / style
- No source names a font. **[I]** Marde Studios-style sims use Roblox built-in **FredokaOne**
  (or "Fredoka"/BuilderSans Heavy) with thick black UIStroke on white/colored text, ALL CAPS for
  labels (all quoted strings are caps: `SHOOT AN ANIMAL!`, `NEW GUN UNLOCKED!`, `EQUIP BEST`),
  which is consistent with that look. Luckiest Guy is less common in this genre.
- Icons: [I] 3D-rendered PNG icons (basket, book/paw for index, hand for x2) on chunky rounded
  buttons with gradient + dark stroke — standard for 2025-26 sims; not confirmed.

## 8. Mobile vs PC — confirmed only
- PC: W/S zoom hints in scope; E proximity prompts; click to fire; hotbar keys 1-9.
- Mobile: joystick, jump bottom-right, on-screen fire/scope buttons, tap prompts. Shop/Index on
  left edge "on every device" (snipeforanimals.org/how-to-play). Nothing else confirmed.

---

## 9. INFERRED buildable layout spec  (all [I] — design guess consistent with the confirmed facts)

Screen anchors as Roblox UDim2 (scale), 1920x1080 reference. Use UIScale/UIAspectRatioConstraint.

**Top-center stack (AnchorPoint 0.5,0):**
1. (winter only) Frost-shard counter: blue crystal icon + `12.4K` white text, blue stroke, y=0.01.
2. **Range bar**: Position (0.5,0,0.035,0), Size (0.32,0,0.045,0). Dark rounded track
   (#1E1E2E, CornerRadius 0.5 → pill, UIStroke 3px #000), fill gradient green→lime
   (#3BD14A→#9BF04A) or cyan. Text centered over bar: `NEXT: VOLCANO  365M / 750M`, FredokaOne,
   white, 2px black stroke. Left end: small biome icon in a circle overlapping the bar.
3. **2X TRAIN button**: immediately right of the bar, square ~ (0,64,0,64), purple gradient
   (#A24BFF→#6B1FD1), black stroke 3px, CornerRadius 12px, hand icon + `x2` text; when active shows
   `4:59` countdown under/inside it; when on cooldown greyed with timer.
4. **LUCKY SNIPE banner** below the bar: Position (0.5,0,0.095,0), Size ~ (0.22,0,0.05,0);
   gold/rainbow gradient pill (#FFD43B→#FF8A00) with `LUCKY SNIPE` text, a round counter badge
   (`3`) on its left/right, and a small green `DETAILS` button on its right.
5. Event banner slot (WEATHER EVENT / BLIZZARD IN 24:32) below that, transient.

**Left edge, vertically centered stack (AnchorPoint 0,0.5; x=0.01):** square ~80px buttons,
8–10px gap, label under each (caps, stroke): **SHOP** (red #FF3B3B→#C81E1E, basket icon) on top,
**INDEX** (blue #3BA4FF→#1E5FD1, book/paw icon) directly beneath; then likely MY ANIMALS
(green/orange, paw/backpack icon). Optional others (Gift, Settings) are NOT confirmed.

**Cash** (unconfirmed): pill bottom-left or left above the buttons: green `$` coin icon +
`$1.25T` big, `+$33.8K/s` smaller green under it.

**Bottom:** Roblox hotbar (gun slot 1 + animal tools). LEAVE button (red pill) bottom-center while
in training circle.

**Scope overlay:** full-screen black circular vignette (scope ring image), thin red crosshair
(+ with center gap / small dot) centered; `SHOOT AN ANIMAL!` big caps white with black stroke at
top-center (y≈0.08); vertical zoom slider on the right side with `W` key-cap at top and `S` at
bottom (mobile: `+`/`-` buttons); world-space red translucent `MAX RANGE` line/wall with label in
the lane; BillboardGui over each animal: rarity text colored by tier (Common grey, Uncommon green,
Rare blue, Epic purple, Legendary gold, Mythic red/pink, Secret black/white, Ancient …, Cosmic
gradient); `Too Far!` red text near crosshair when out of range. Mobile: large round red FIRE
button bottom-right above jump.

**Dice/catch:** three dice center-screen, `Luck x1` big text under them, `CLICK TO SKIP` bottom;
catch card center with `YOU CAUGHT`, `GOLD HUGE VAMPIRE`, `1 in 52,500`, luck tag
(`INSANE LUCK!`), `CLICK TO CONTINUE` bottom.

---

## 10. Source list
- https://allthings.how/snipe-for-animals-guide-how-luck-rolls-and-range-training-work/ (best: LUCKY SNIPE top, DINO 2.51M/10M, 2X TRAIN, scope labels)
- https://allthings.how/snipe-for-animals-starter-guide-savanna-to-desert/ (scope W/S, MAX RANGE, Too Far!, chest)
- https://allthings.how/snipe-for-animals-guide-rarities-sizes-and-mutations/ (2X TRAIN countdown top, weather banner top, catch banner)
- https://allthings.how/snipe-for-animals-blizzard-and-the-frost-machine-winter-event/ (purple x2 hand button next to Range bar)
- https://allthings.how/snipe-for-animals-what-does-the-frost-machine-do/ (Shop button left, zoom sliders, BLIZZARD IN)
- https://allthings.how/snipe-for-animals-guns-and-dummies-guide-every-price-and-range-gain/
- https://cavecasualties.org/snipe-for-animals/ and /guns/ (NEXT: X a / b formats, blue shard counter above Range)
- https://snipeforanimals.org/codes/how-to-redeem/ (red Shop, blue Index beneath, purple Shop window)
- https://snipeforanimals.org/how-to-play/ , /animals/ , /gamepasses/ , /range-and-areas/
- https://techwiser.com/snipe-for-animals-codes/ (red Shop left, green REDEEM)
- https://games.gg/roblox/guides/snipe-for-animals-codes/ (basket icon)
- https://www.destructoid.com/snipe-for-animals-codes/ , https://www.dexerto.com/roblox/snipe-for-animals-codes-3433267/ , https://www.pocketgamer.com/roblox/snipe-for-animals-codes/ , https://www.ofzenandcomputing.com/snipe-for-animals-codes/ , https://timesaver.gg/blog/snipe-for-animals-codes
- https://progameguides.com/roblox/complete-snipe-for-animals-beginners-guide/ , https://progameguides.com/roblox/snipe-for-animals-frost-machine-guide/
- https://www.rosenberryrooms.com/complete-snipe-for-animals-beginners-guide , https://www.rosenberryrooms.com/snipe-for-animals-range-guide-range-train-faster , https://www.rosenberryrooms.com/snipe-for-animals-winter-is-coming-update
- https://beatcopgame.com/complete-snipe-for-animals-beginners-guide/
- https://snipeforanimals.app/shop , https://snipeforanimals.info/wiki , https://snipeforanimalsdb.wiki/
- https://robscript.com/snipe-for-animals-scripts/ (feature names only: x2 taps cooldown, scope power)
- https://bloxgg.org/games/snipe-for-animals/biomes-and-range-guide/ (biome order/gates)
- Biome order: Farm 0, Forest 25, Savanna 750, Jungle 3K, Desert 15K, Snow 50K, Swamp 200K, Ocean
  600K/750K (sources differ), Deep Sea 2M, Dino 8M/10M, Circus 32M/40M, Spooky 150M/200M, Volcano 750M,
  Sakura 2B, Robot City 5B, Kingdom 75B, Myth 300B, Alien Planet 2T. (gates appear to have been
  rebalanced; in-game screenshots show 750K Ocean, 10M Dino, 40M Circus, 750M Volcano, 300B Myth.)
- Not usable: image URLs (all fetch failures), YouTube (captcha), sportskeeda/baidu (robots),
  fandom/reddit (no pages found), https://builtbybit.com/resources/snipe-for-animals.138839/ is a
  third-party clone template, NOT the real game.
