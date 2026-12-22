# Snipe For Animals (Roblox, Marde Studios) — Menus, Popups & Game Data Research

Compiled 2026-12-12 for a look-alike UI rebuild (original art, same layout/style).

## 0. Read this first — what is and isn't known

**Method.** WebSearch + WebFetch over ~40 pages (guide sites, fan wikis, Rolimons). **No screenshot could be viewed directly.**
- WebFetch returned SERVER_ERROR / rate-limit on every image URL tried: allthings.how `.webp`/`.png`, progameguides `.jpg`, beebom `.png`, i.ytimg thumbnails.
- The sandbox proxy blocks `static.allthings.how` for curl.
- YouTube watch pages redirect to a Google captcha.

So every visual statement below comes from one of two places:
- **(a) screenshot alt text / captions** written by guide authors (mostly allthings.how). These are short but literal: button labels, popup titles, numbers.
- **(b) prose** in guides.

Exact colors, fonts, pixel positions and dice art are **not documented anywhere in text**. Where I give them, they are marked **INFERRED** design guesses based on standard Roblox "simulator" UI conventions. Verify against the screenshot URLs listed in §15 (open them in a normal browser).

**Confidence legend**
- **[C-high]**: confirmed. It appears in a screenshot caption or alt text, or several independent sources agree.
- **[C-med]**: confirmed by one source in prose, or sources agree with small discrepancies.
- **[LOW]**: only one fan wiki says it, or sources conflict.
- **[INFERRED]**: my design inference. Not sourced.

---

## 1. Game identity

| Fact | Value | Source | Conf |
|---|---|---|---|
| Place ID | 134649509355224 | rolimons.com/game/134649509355224 | C-high |
| Creator | Marde Studios (Roblox group; joining it is a Free Chest task) | Rolimons, allthings starter guide | C-high |
| Created | Sat Nov 14, 2026 | Rolimons; cavecasualties.org | C-high |
| Max players / server | 6 | Rolimons; snipeforanimals.org | C-high |
| Description bullets | "Snipe animals from long range / Keep captured animals in a pen to earn money / Buy better guns to catch rarer animals / Train on dummy stands to increase your range / Unlock new areas with stronger and rarer animals." Tip: "Snipe an animal from as far as you can." | roblox.com game page, Rolimons | C-high |
| Badges (8, added Dec 1) | Rookie Hunter, Mystery Solved, One in a Million (catch rarer than 1 in 1,000,000), Collector (complete an Index stage), Chasing Rainbows, Big Game Hunter, Lucky Shot (rarer than 1 in 25,000), Master Hunter (complete every stage) | Rolimons; rbxmeta; snipeforanimalscodes.com/wiki | C-high |

**Update timeline**

| Date | Event | Source | Conf |
|---|---|---|---|
| Nov 19 | Store and passes | cavecasualties.org/snipe-for-animals/ | C-med |
| Nov 26 | Bounties added | cavecasualties.org/snipe-for-animals/ | C-med |
| Nov 28 | "UPDATE 1 + ADMIN ABUSE!" | cavecasualties.org; snipeforanimals.org/updates | C-med |
| Dec 5 13:00 UTC | "Winter is Coming!" (Frost Machine, Yeti, Blizzard, Blizzard Golem admin show, gift passes, Giant/Gigantic/Colossal sizes) | cavecasualties.org; allthings next-update article | C-med |
| Dec 12 | Christmas Update / "Rise of the Goblins" event listing (Xmas Pass, Candy Canes, Arena Portal, Nutcracker boss) | progameguides Christmas guide; ofzenandcomputing; snipeforanimals.org | C-med |
| Dec 19 13:00–23:55 UTC | "XMAS Part 2 + New Zone!" scheduled | snipeforanimals.org/updates | C-med |

---

## 2. Core loop & the full catch flow (sequence of popups)

1. **Shooting lane.** Walk to the glowing ledge / "glowing start line" at the edge of the base and equip a rifle.
   - On scoped rifles the screen shows a **"SHOOT AN ANIMAL!"** header at top.
   - Zoom uses **W/S** on PC, with a **zoom slider**.
   - Each animal in view has a **rarity tag** above it (e.g. "UNCOMMON", "RARE", "EPIC", "LEGENDARY", "Mythic").
   - Animals at your reach show a **"MAX RANGE"** marker on or near the reticle.
   - Out-of-reach targets give a red **"Too Far!"** warning.
   - Sources: allthings luck-rolls guide, guns-and-dummies guide, luck-and-mutations guide, practice-ranges guide. [C-high]
   - Conflict: rosenberryrooms says MAX RANGE marks animals *beyond* range. allthings (several captions) says MAX RANGE = hittable at the farthest point and "Too Far!" = unreachable. Trust allthings. [C-med]
   - A **gear icon beside the Range readout** opens a **MIN–MAX range slider**, used to choose which zone you shoot into (revisit lower zones). Sources: snipeforanimals.app; snipeforanimalswiki.com. [C-med]
2. **Hit → Luck roll (§3).** Dice appear and spin. A "Luck x1" counter climbs, with a **"CLICK TO SKIP"** prompt. [C-high]
3. **Egg reveal.** The hit animal hatches from an **egg**. Caption: "Hatch reveal showing a **large blue egg labeled BIG at 1 in 16 odds**." Another: "**Winter-themed egg** hatching into a Huge animal, 1 in 210". Another: "Large hatch reveal: black-and-orange animal, tagged **LARGE**, **1 in 60** odds". The odds format in-game is **"[1 in N]"** with square brackets. Sources: allthings next-update; allthings rarities guide; cavecasualties; snipeforanimals.org/animals/rare. [C-high]
4. **"YOU CAUGHT" banner / result** (§4). E.g. "YOU CAUGHT RUBY BIG WENDIGO", "You Caught Silver Massive Werewolf", "YOU CAUGHT … Silver Huge Snowman, 1 in 1,550". Luck tags **NICE LUCK! / AMAZING LUCK! / INSANE LUCK!** may appear. [C-high]
5. The animal goes to **My Animals** (backpack/inventory). Place it in the pen with **EQUIP BEST** or individually, or **SELL** it. [C-high]
6. Pen animals pay **$/s** continuously, including while training and while offline. Income floats above each animal on the plot. [C-high]

---

## 3. Luck roll (dice) UI

### Confirmed

| Fact | Source | Conf |
|---|---|---|
| A hit starts a roll with your gun's dice, e.g. **three dice** on a 3-dice gun. The **counter starts at "Luck x1" and climbs as each die lands**. Final values multiply together. | allthings luck-rolls guide (caption: "three spinning dice, counter at Luck x1") | C-high |
| A **"CLICK TO SKIP"** prompt shows during the roll (caption: "Dice rolling on a 'Luck x1' counter with a CLICK TO SKIP prompt"). | allthings guns-and-dummies | C-high |
| Luck text format: **"Luck x6,000"**, **"Luck x36,000"**, **"Luck x10,368"**. Lowercase "x", comma thousands separators. It shows on the HUD while firing in the lane. | allthings winter event captions | C-high |
| Each die gives a face value; the product is the Luck multiplier. Example: 4·5·6 = 120x. | progameguides | C-high |
| Dice types and face ranges: **Normal 1–6, Golden 2–6, Rainbow 3–6, Void 4–6, Glitch 5–6**. | progameguides; snipeforanimals.app/shop (Gold 2–6, Rainbow 3–6, Void 4–6, Glitch 5–6) | C-high |
| Robux dice (Gold, Rainbow, Void, Glitch) **replace your weakest die**, max 8 dice. | snipeforanimals.app/shop | LOW/med |
| Observed luck values: x1, x12, x72, x80, x200, x216, x240, x288, x324, x400, x576, x600, x1,440, x1,500, x1,620, x1,728, x2,160, x3,600, x5,400, x5,760, x19,200, x36,000, x108,000. | allthings (several) | C-high |
| Stormcaller "rolls 6 dice with **electric effects**". Dice can carry gun-themed VFX. | allthings luck-and-mutations | C-med |
| Luck text "might flash prismatic or golden hues" on big rolls. | snipe-for-animals-wiki.wiki | LOW |
| Higher Luck raises the odds of bigger sizes and rarer mutations; it does not guarantee them. | many | C-high |

### INFERRED build spec (no visual description found)

- **Layout:** dice in a horizontal row, centered on screen, roughly 40–50% from top. Each die about 80–110 px (Scale ≈ 0.06–0.08 of screen height), spaced about 12 px apart.
- **Counter:** below the dice. "Luck x1" in a heavy cartoon font (Fredoka One / Luckiest Guy style), white fill, thick black UIStroke (3–4 px). Tween scale-pop (1.0→1.25→1.0) each time a die lands and the counter updates.
- **Skip prompt:** "CLICK TO SKIP" in small white text near the bottom center, pulsing transparency.
- **Die skins:**
  - Normal: white die, black pips.
  - Golden: gold gradient (#FFD54A→#E8A317), dark pips.
  - Rainbow: animated UIGradient rotating hue.
  - Void: black/deep purple with purple glow.
  - Glitch: cyan/magenta RGB-split flicker.
- **Tags:** after the roll, show NICE LUCK! / AMAZING LUCK! / INSANE LUCK! above the number. Suggested colors: green / orange / rainbow-red.
- With 8 dice, consider two rows of 4.

---

## 4. Catch result ("YOU CAUGHT") card

### Confirmed

| Fact | Source | Conf |
|---|---|---|
| It is a **banner** reading **"YOU CAUGHT"** + `[Mutation] [Size] [Animal]`. It appears over the plot/world (captions: "'YOU CAUGHT' banner for a Silver Huge Snowman over the plot near the $50B sign"; "'YOU CAUGHT RUBY BIG WENDIGO' notice beside the 12-to-14 paw upgrade board"). | allthings guns-and-dummies, winter event | C-high |
| Card fields: **name, size (Big/Large/Huge/Colossal…), rarity, odds in brackets, income per second**. | allthings luck-rolls guide | C-high |
| Odds format: **"[1 in 60]"**, "[1 in 30]", "[1 in 12]". Bracketed, with comma thousands ("1 in 108,880"). | allthings; snipeforanimals.org/animals/rare | C-high |
| Income format: **"+$6.6M/s"**, "+$1.98M/s", "+$22.4M/s", "+$1.4B/s", "+$86.4B/s", "+$7.912B/s". Leading plus sign, `$`, abbreviated suffix, `/s`. | allthings | C-high |
| Size and mutation appear as **tags** on the card. Size tags seen: LARGE, BIG. A SILVER tag is also seen. | snipeforanimals.org/animals/rare; allthings | C-high |
| A **Ruby** result can trigger a **special cutscene**. | allthings rarities guide | C-med |
| Furthest-tier animals (Eternal/Cosmic) trigger **server-wide notices** announcing their spawn. | allthings rarities guide | C-med |

**Example lines:**
- "Gold Whale, Large, 1 in 60 (x80), +$6.6M/s"
- "Orca, Epic, Large, 1 in 40 (x216), +$1.98M/s"
- "Colossal Jester Monkey (Mythic) 1 in 19,961 +$14.4B/s"

### INFERRED build spec

- Top-center banner, about 60% screen width.
- Line 1: "YOU CAUGHT" (white, black stroke).
- Line 2: full name. The mutation word is colored with the mutation color; the animal name is in the rarity color.
- Line 3: rarity label pill + size pill + "[1 in N]".
- Line 4: "+$X/s" in green (#5BE35B) with dark stroke.
- Background: dark translucent panel (rgba(0,0,0,0.55)) with a rarity-colored glow or rays.
- Animation: drop in with an elastic tween, hold about 2.5 s, fade up.
- Optional: rotating sunburst behind it for Secret and above.

---

## 5. Inventory — "My Animals" panel (backpack)

| Fact | Source | Conf |
|---|---|---|
| Panel name: **"My Animals"**. It is a **list with rows**; each row has **Pick Up** and **Sell** buttons. **Equip Best** sits **at the bottom**. Captions: "My Animals panel with Pick Up and Sell buttons and Equip Best at the bottom"; "PICK UP button on a Wendigo row in My Animals"; "My Animals panel with PICK UP, SELL, and EQUIP BEST buttons". | allthings guns-and-dummies; winter event | C-high |
| **EQUIP BEST** is a **green** button (caption: "Green Equip Best button in the My Animals panel"). It fills pen slots with the highest $/s. Example: income $77.1M/s → $121M/s after use. | allthings | C-high |
| **PICK UP** removes a placed animal from its pen slot back to the backpack. | allthings luck-rolls | C-high |
| Extra animals sit in the **backpack**. Example: a full **30-animal backpack** was worth $278M (so the backpack holds at least 30). SELL ALL sold 45 animals once, so the cap is at least 45 or grows. | allthings luck-rolls; ?p=382152 | C-med |
| Hotbar: the selected animal shows in the hotbar (caption: "Silver Werewolf selected in the hotbar"). Weapons are in hotbar slots ("first hotbar slot selected"). | allthings | C-high |
| Scaled animals **cannot be sold**. | beebom, games.gg | C-high |
| Santa Hats can be equipped on pets (+10% permanent). | progameguides Xmas | C-med |
| Filters, sort options, capacity counter text | not documented | — |

**INFERRED:**
- Centered modal about 55% × 65% of the screen, with a rounded frame (UICorner 16) and a thick dark outline.
- Title "MY ANIMALS" top-left, red "X" close button top-right.
- Scrolling list of rows: animal icon, then name (rarity-colored), then size/mutation tags, then "+$X/s". **PICK UP** (orange/yellow) and **SELL** (red) buttons sit on the right side of each row.
- Footer: capacity "Backpack 23/30", green **EQUIP BEST**, and an optional **SELL ALL**.

---

## 6. SELL stall / menu

| Fact | Source | Conf |
|---|---|---|
| A physical **SELL booth/stall** on the map near the training dummies; the Bounty Hunter NPC stands beside it. A glowing path leads to it. | allthings (several) | C-high |
| **SELL ALL** with a count. Example: "SELL ALL showed 45 animals sold for $4.29B". | allthings ?p=382152 | C-high |
| Per-animal sell example: Big Witch ($828K/s) sells for **$49.6M**. That is **60 × $/s**, so sell value ≈ 60 seconds of income. | allthings luck-rolls | C-high (number); INFERRED (formula) |
| Total backpack value shown. Example: 30 animals = $278M. | allthings | C-med |

**INFERRED:** stepping on the booth opens a panel. Header "SELL". Large total "$278M" with a green **SELL ALL (30)** button. The list below shows each animal with its price and a small SELL button.

---

## 7. Gun Shop

### Confirmed

- **Location and form.** It is a physical **Gun Shop counter** in the hub, "rifles on shelves" / "Gun Shop weapon display". Pay with in-game cash only. Source: allthings. [C-high]
- **Gun Shop menu.** Caption: "Gun Shop menu: **Equip** button showing for the Common Thumper". [C-high]
  - Owned guns show **Equip**; unowned show a price/Buy button.
  - "Sidekick through Stormcaller can be equipped once owned."
- **Listing.** One wiki says the shop lists guns with **price, dice counts and scopes**. The rbxmeta and snipeforanimalsdb dice notation ("3G + 1N") suggests that each card shows dice icons by type. [C-med]
- **"NEW GUN UNLOCKED!" popup.** It appears when Range/progress unlocks a gun. Caption: "NEW GUN UNLOCKED pop-up offering the Venomfang for 6T with a Buy button near the Gun Shop". Longhorn also triggers it. Source: allthings practice-ranges; snipeforanimals-guide.wiki. [C-high]
- **Rifle rarities.** Gun rarity follows the same ladder as animals: Common, Uncommon, Rare, Epic, Legendary, Mythic, Cosmic. [C-high]
- **FREE chest (orange).** It sits next to the Gun Shop.
  - Reward: **2x Money + 2x Range for 10 minutes**.
  - Unlock tasks: (1) Like the game, (2) Join the Marde Studios group.
  - After claiming it shows "**Claimed**" (caption: "Free chest marked Claimed").
  - Sources: allthings starter; games.gg; snipeforanimals.com; allthings next-update. [C-high]

### Full rifle list (21 shop rifles)

Main source: snipeforanimalsdb.wiki/guns and rbxmeta tier list, which agree. Prices are cross-checked with allthings.

| # | Gun | Rarity | Price | Dice | Scope | Conf |
|---|---|---|---|---|---|---|
| 1 | Sidekick | Common | Free (starter, pistol) | 1 Normal | No | C-high |
| 2 | Bandit Six | Common | $30 | 1 Golden | No | C-med |
| 3 | Thumper | Common | $2K (shotgun) | 1 Golden + 1 Normal | No | C-high |
| 4 | Prairie Lever | Common | $25K | 2 Golden | No | C-high |
| 5 | Talon | Uncommon | $300K | 2 Golden + 1 Normal | No | C-high |
| 6 | Bushwhacker | Uncommon | $1.5M | 3 Golden | **Yes (first scope)** | C-high |
| 7 | Ridgeback | Uncommon | $20M | 3 Golden + 1 Normal | Yes | C-high |
| 8 | Longhorn | Uncommon | $300M | 4 Golden | Yes | C-high |
| 9 | Riptide | Rare | $3B | 4 Golden + 1 Normal | Yes | C-high |
| 10 | Glacier | Rare | $40B | 5 Golden | Yes | C-high |
| 11 | Stormcaller | Rare | $500B | 5 Golden + 1 Normal (6 dice, electric FX) | Yes | C-high |
| 12 | Venomfang | Epic | $6T | 6 Golden | Yes | C-high |
| 13 | Hexblade | Epic | $75T | 6 Golden + 1 Normal | Yes | C-high |
| 14 | Overdrive | Epic | $750T | 7 Golden | Yes | C-high |
| 15 | Magma Core | Legendary | $6Qa | 7 Golden + 1 Normal | Yes | C-high |
| 16 | Sunspear | Legendary | $40Qa | 8 Golden | Yes | C-high |
| 17 | Phoenix | Legendary | $300Qa | 7 Golden + 1 Rainbow | Yes | C-med |
| 18 | Dragonborne (also spelled Dragonbone) | Mythic | $1.5Qi | 6 Golden + 2 Rainbow | Yes | C-med |
| 19 | Void Reaper | Mythic | $6Qi | 5 Golden + 3 Rainbow | Yes | C-med |
| 20 | Celestial Eclipse | Mythic | $20Qi (one wiki says $200Qi) | 4 Golden + 4 Rainbow | Yes | LOW (price) |
| 21 | Abductor | Cosmic | $300Qi | 3 Golden + 5 Rainbow | Yes | C-med |

Notes on the rifle list:
- The pattern is clean: each step adds a Normal die, or upgrades a Normal die to Golden. From Phoenix on, Golden dice become Rainbow.
- Gun colors seen in captions: blue sniper, green Venomfang, purple rifle. [C-high]
- **Christmas update:** **10 Christmas guns**, obtainable **only from Arena Portal** kills. They are not in the shop and their names are not published. Sources: progameguides Xmas; snipeforanimalsdb. [C-med]

### INFERRED shop UI

- Modal with a left scrolling list of gun cards and a right detail pane, or a single grid of cards.
- Each card has:
  - a gun render
  - a name in the rarity color
  - a rarity label
  - a row of mini dice icons (white/gold/rainbow) showing the dice set
  - a scope icon if the gun has a scope
  - price "$1.5M" on a green **BUY** button, or a blue **EQUIP** / grey **EQUIPPED** button
- Locked guns are greyed, with a padlock.

---

## 8. Plot signs: dummy upgrades, pen capacity, training UI

### 8a. Dummy upgrade sign [C-high]

- **What it is.** A physical sign beside the plot's practice stand. Text format **"WOOD > STRAW"** with price **"$1.5K"**; also "PUMPKIN > FIRE $60B", "FIRE > SAMURAI $250B", "SAMURAI > ROBOT" (with a **red $1T buy button**), "CORAL > ELECTRIC $250M", "ROBOT > CRYSTAL $3T", "Toxic > Space $50T".
- **Wording.** The sign shows your current tier → the next tier, and the price.
- **Look.** Captions: "red $250B button"; "upgrade sign … on grass".
- **"NEW DUMMY UNLOCKED!" popup.** Shows when you reach a Range threshold. It names the dummy with its price and has a **green BUY button**.
  - Examples: Candy 4M; Ice 15M; Electric 250M; Robot; Crystal 3T; Space 50T; Dragon 200T.
  - Note that the popup price has **no "$"** ("Candy Dummy for 4M", "15M", "3T"), while the signs use "$".
- **Sources:** allthings guns-and-dummies; practice-ranges; next-update; winter event; luck-and-mutations.

### 8b. Pen capacity sign [C-high]

- **What it is.** Orange board with a **paw icon**. Text **"10 > 12"** with price **"$40M"**.

| Upgrade | Price | Conf |
|---|---|---|
| 8 > 10 | $20K | C-med |
| 10 > 12 | $40M | C-high |
| 12 > 14 | $50B | C-high |
| 14 > 16 | $30T | C-high; beatcop says $50T |
| 16 > 18 | $10Qa | C-med |

- **Source:** allthings luck-rolls ("orange sign reading 10 > 12 for $40M"; "paw-icon board, $30T purchase button").

### 8c. Training mode [C-high]

| Fact | Source | Conf |
|---|---|---|
| Step into the **white (dashed / glowing) circle/ring** by the dummy and interact. You sit at a "practice table". | allthings; rosenberryrooms | C-high |
| A **LEAVE** button exits. Caption: "large LEAVE button and 2x TRAIN countdown". | allthings | C-high |
| Each hit floats a gain number: "**+150**" (red), "+250", "+10K", "+50K", "+100K", "+500K". A sign above the dummy reads "+50K per shot". | allthings | C-high |
| Top progress bar: **"NEXT: CIRCUS"**, "NEXT: VOLCANO", "NEXT: SNOW 44.4K / 50K". Captions: "39.4M of 40M toward Circus"; "Range bar at 304M of 750M". The **RANGE** meter reads e.g. "171M out of 200M". | allthings; cavecasualties | C-high |
| A **purple hand button** (with an "x2" label) toggles the x2 training multiplier. Caption: "purple x2 button beside it [the range bar]". The plot board advertised "**2X TRAIN 5 MIN FREE!**". A "2X TRAIN" countdown shows. | allthings; rosenberryrooms range guide | C-high |
| **Range is permanent**. The pen keeps earning during training. | many | C-high |
| Gain per shot doubles with the 2x boost; 4x when stacked with the x2 Range pass. | snipeforanimalsdb | C-med |

### Full dummy list

32 dummies are said to exist in total (snipeforanimals.app, LOW).

| # | Dummy | Price | Range/shot (base) | Conf |
|---|---|---|---|---|
| 1 | Wood | Free | +1 | C-high |
| 2 | Straw | $1.5K | +2 | C-med |
| 3 | Stone | $5K | +2 (cavecasualties) / +5 (snipeforanimalsdb) | LOW |
| 4 | Cactus | $15K | +10 | C-med |
| 5 | Knight | $60K | +15 | C-med |
| 6 | Pirate | $250K | +25 | C-high |
| 7 | Gold | $1M | +50 | C-high |
| 8 | Candy | $4M | +100 | C-high |
| 9 | Ice | $15M | +150 | C-high |
| 10 | Coral (pink) | $60M | +250 | C-high |
| 11 | Electric | $250M | ? | C-high (price) |
| 12 | Tiki | $1B | +1,000 | LOW |
| 13 | Obsidian | $4B | +1,500 | LOW |
| 14 | Pumpkin | $15B | ? | C-high (price) |
| 15 | Fire | $60B | +10K (allthings luck-rolls guide; possibly confused with Samurai) | LOW |
| 16 | Samurai (black-and-white) | $250B | +10K | C-high |
| 17 | Robot | $1T | +15K | C-high |
| 18 | Crystal | $3T | +25K | C-high |
| 19 | Toxic (green) | $10T | +50K | C-high |
| 20 | Space | $50T | ? (+100K seen at around 300M Range) | C-med |
| 21 | Dragon | $200T | ? | C-high (price) |
| … | Galaxy, Supernova, … Void ($400Qi, last) | ? | ? | LOW |

- Starter dummy: the guns-and-dummies article says "Pirate (free)" because that author had already progressed. The true starter is Wood.

---

## 9. Biomes / range gates

Range gates have strong cross-source agreement (progameguides, snipeforanimalsdb, beebom, cavecasualties, snipeforanimalscodes wiki).

| # | Zone | Range gate | Conf |
|---|---|---|---|
| 1 | Farm | 0 | C-high |
| 2 | Forest | 25 | C-high |
| 3 | Savanna | 750 | C-high |
| 4 | Jungle | 3K | C-high |
| 5 | Desert | 15K (also unlocks Bounty Hunter) | C-high |
| 6 | Snow | 50K (also Frost Machine) | C-high |
| 7 | Swamp | 200K | C-high |
| 8 | Ocean | 750K (progameguides: 600K) | C-high |
| 9 | Deep Sea | 2.5M (progameguides: 2M) | C-high |
| 10 | Dino | 10M (progameguides: 8M) | C-high |
| 11 | Circus | 40M (pg: 32M) | C-high (40M seen on bar) |
| 12 | Spooky | 200M (pg: 150M) | C-high (200M seen on bar) |
| 13 | Volcano | 750M | C-high (seen on bar) |
| 14 | Sakura | 3B (pg: 2B) | C-med |
| 15 | Robot City | 15B (pg: 5B) | C-med |
| 16 | Kingdom | 75B | C-high |
| 17 | Myth | 300B | C-high |
| 18 | Alien Planet | 2T | C-high |
| + | New zone | XMAS Part 2, Dec 19 | C-med |

- progameguides' numbers look like an older or alternate snapshot; prefer the others.
- Range cap noted as 13.3T (cavecasualties, LOW).

---

## 10. Animals per biome

Main source: beebom.com/all-animals-in-snipe-for-animals (matches ofzen, rosenberry and roonby). Income is as listed by beebom; some values are clearly for a sized catch, not the base. Confidence: [C-med] overall.

| Biome | Animals (rarity, $/s) |
|---|---|
| **Farm (0)** | Chick (Common, $6), Bunny (C, $30), Pig (C, $8), Sheep (Uncommon, $12), Horse (U, $60), Cow (U, $10), Scarecrow (Rare, $180), Bull (Rare, $500) |
| **Forest (25)** | Mushroom Man (C, $13), Fox (C, $10), Owl (U, $56), Deer (U, $77), Boar (U, $38), Bear (R, $416), Moose (R, $288), Forest Stag (Epic, $2.4K) |
| **Savanna (750)** | Meerkat (C, $82), Zebra (U, $123), Hyena (U, $205), Rhino (U, $1.64K), Rhino Guard (R, $246), Giraffe (R, $410), Lion (Epic, $1.23K), Elephant (Epic, $2.05K) |
| **Jungle (3K)** | Monkey (U, $520), Sloth (U, $780), Tapir (U, $1.95K), Tiki Man (R, $1.04K), Jaguar (R, $4.68K), Gorilla (Epic, $5.2K), Peacock Emperor (Epic, $3.9K), Feathered Serpent (Legendary, $32.5K) |
| **Desert (15K)** | Fennec (U, $5.1K), Vulture (U, $12.7K), Mummy (R, $8.5K), Cobra (R, $6.8K), Mummy Croc (Epic, $20.4K), Sandworm (Epic, $51K), Scorpion King (Leg, $51K), Anubis (Leg, $127K) |
| **Snow (50K)** | Walrus (U, $55K Huge), Snowman (R, $49.5K), Polar Bear (R, $96.2K), Mammoth (Epic, $88K), Sabertooth (Epic, $330K), Wendigo (Leg, $220K), Glacier Bear (Leg, $495K), Yeti (Mythic, ?) |
| **Swamp (200K)** | Troll (R, $138K), Anaconda (R, $310K), Crocodile (Epic, $345K), Plague Doctor (Epic, $552K), Witch (Leg, $1.24M), Swamp Thing (Leg, $1.38M), Basilisk (Mythic, $2.07M), Bone Centipede (Mythic, $3.45M) |
| **Ocean (750K)** | Dolphin (R), Orca (Epic, $3.3M), Whale (Epic, $5.5M), Coral Whale (Leg, $3.52M), Sea Serpent (Leg, $7.92M), Star Jelly (Mythic, $8.8M), Ghost Pirate (Mythic, $52.8M), World Serpent (Secret, $55M) |
| **Deep Sea (2.5M)** | Pufferfish (Epic, $8.4M), Anglerfish (Epic, $27.3M), Shark (Leg, $56M), Narwhal (Leg, $56M), Sea King (Mythic, $33.6M), Void Angler (Mythic, $56M), Kraken (Secret, $126M), Leviathan (Secret, $350M) |
| **Dino (10M)** | Raptor (Epic, $54M), Triceratops (Leg, $81M), Stegosaurus (Leg, $135M), Stego Fortress (Mythic, $144M), Bone Chief (Mythic, $324M), Pterodactyl (Secret, $540M), T-Rex (Secret, $4.05B), Brachiosaurus (Ancient, $18B) |
| **Circus (40M)** | Jack-in-the-Box (Leg, $360M), Circus Seal (Leg, $1.8B), Boxer Kangaroo (Mythic, $900M), Jester Monkey (Mythic, $1.44B), Strongman Gorilla (Secret, $3.24B), Clown Lion (Secret, $6B), Puppet Master (Ancient, $5.4B), Balloon Hydra (Ancient, $15B) |
| **Spooky (200M)** | Skeleton Horse (Leg, $2.22B), Werewolf (Mythic, $5.55B), Skeleton King (Mythic, $8.32B), Headless Horseman (Secret, $17.7B), Spider Queen (Secret, $44.4B), Bone Dragon (Ancient, $37B), Vampire (Divine, $55.5B), Nightmare (Divine, ?) |
| **Volcano (750M)** | Lava Bull (Mythic), Volcano Turtle (Mythic, $216B), Lava Titan (Secret, $120B), Fire Demon (Secret, $57.6B), Demon Bull (Ancient, $86.4B), Hellhound (Ancient, $720B), Magma Dragon (Divine, $2.52T), Demon King (Divine, $1.56T) |
| **Sakura (3B)** | Mountain Ram (Mythic, $600B), Paper Tiger (Secret, $225B), Samurai (Secret, $487B), Lucky Cat (Ancient, $360B), Hoard Dragon (Ancient, $540B), Kirin (Divine, $1.5T), Kitsune (Divine, $6.75T), Cloud Dragon (Ethereal, $11.2T) |
| **Robot City (15B)** | Drill Mole (Secret, $2.85T), UFO Cow (Secret), Saw Mantis (Ancient, $2.37T), Rocket Rhino (Ancient, $3.8T), Mecha Gorilla (Divine, $5.7T), Mecha Rex (Divine, $5.7T), Clockwork Owl (Ethereal, $8.55T), Laser Shark (Ethereal) |
| **Kingdom (75B)** | War Boar (Secret), Fenrir (Ancient), Unicorn (Ancient, $30T), Wyvern (Divine, $24T), Dragon (Divine, $36T), Chick Emperor (Ethereal, $96T), Dragon Knight (Ethereal, $90T), Shadow Dragon (Cosmic, $150T) |
| **Myth (300B)** | Centaur (Ancient), Griffin (Ancient), Minotaur (Divine, $130T), Cerberus (Divine, $96T), Hydra (Ethereal, $384T), Pegasus (Ethereal, $240T), Three-Headed Dragon (Cosmic, $600T), Thunder Dragon (Cosmic, $1Qa) |
| **Alien Planet (2T)** | Float Beast (Ancient), Alien Hound (Divine, $229T), Hammer Raptor (Divine, $637T), Six-Arm Ape (Ethereal, $1.02Qa), Nebula Ray (Ethereal, $1.53Qa), Acid Rex (Cosmic, $1.53Qa), Plasma Dragon (Cosmic, $9.94Qa), Antenna Elk (Eternal, $16.5Qa) |

**Other animal groups**
- **Mystery group** (separate Index tab, 12–18 slots, black silhouettes with "?"): Zombie Cow (250), Ostrich Rider (25.6K), Genie (1.06M), Mermaid (55M), Hologram Dragon (712T), Comet Dragon (6.375Qa), Six-Wing Angel, Gargoyle, Oni, Phoenix, Gold Wizard Owl (allthings). Sources: ofzenandcomputing; snipeforanimals.org. [C-med]
- **Scaled group** (from Scaled Eggs; income is a percentage of your best animal; Normal size, no mutation, unaffected by Luck, not sellable): Gecko 40%/75%, Pangolin 27%/100%, Frilled Lizard 18%/125%, Ankylosaurus 10%/200%, Ember Phoenix 4%/350%, Jade Dragon 1%/600% (hatch chance / income %). Completing all 6 gives **Scaled Trail +18% Range**. [C-high]
- **Event animals:**
  - Huge Frost Blizzard Yeti (Yeti Egg, ~$750B/s)
  - Frost Golem and Crimson Dragon (Winter)
  - 6 Aurora Egg Christmas animals (unnamed)
  - Sources: ofzen; snipeforanimals.app. [C-med]

**Index totals** are reported as 145 / 159 / 162 depending on snapshot. The in-game header shows "x/159" (snipeforanimals.org). [C-med]

---

## 11. Rarity, size, mutation systems

### 11a. Rarity ladder (12 tiers) [C-high]

Common → Uncommon → Rare → Epic → Legendary → Mythic → Secret → Ancient → Divine → Ethereal → Cosmic → Eternal.
- Plus special groups: **Mystery** and **Scaled**.
- Sources: snipeforanimalsdb; games.gg; rosenberryrooms; beebom.

**Rarity colors are NOT documented by any text source.** snipeforanimals.org mentions an in-game "Index colour legend" but doesn't give the colors. Suggested scheme [INFERRED, the usual Roblox-sim convention]:

| Rarity | Suggested color |
|---|---|
| Common | #B5B5B5 grey |
| Uncommon | #5BD85B green |
| Rare | #3AA0FF blue |
| Epic | #A64DFF purple |
| Legendary | #FFC21A gold/orange |
| Mythic | #FF3B5C red-pink |
| Secret | #1A1A1A black text with white stroke, or dark with a glitch effect |
| Ancient | #C8A26B bronze/tan |
| Divine | #FFF4B0 pale gold with glow |
| Ethereal | #7DF9FF cyan, translucent |
| Cosmic | #6B2BFF→#FF2BD6 gradient |
| Eternal | animated rainbow/white |

### 11b. Size tags

Confirmed order and multipliers (progameguides; snipeforanimals.app; snipeforanimalsdb):

| Size | Cash multiplier |
|---|---|
| Normal / Standard | 1x |
| Big | 2x |
| Large | 3x |
| Huge | 5x |
| Massive | 10x |
| Gigantic | 20x |
| Colossal | 30x |
| Titanic | 40x (~1 in 15,000) |

- "Giant" is also mentioned as a Winter-update size (cavecasualties) [LOW].
- **Verified arithmetically from screenshots:**
  - Coral Whale Big $3.52M vs Large $5.28M → ratio 1.5 = 3/2 ✓
  - Bone Chief Large $324M vs Rainbow Large $1.4B → 13/3 ✓

  [C-high]

### 11c. Mutations

| Mutation | Cash multiplier | Conf |
|---|---|---|
| (none) | +0 | |
| Silver | 1.5x | C-med |
| Gold | 3x | C-high |
| Ruby | 5x | C-high |
| Rainbow | 10x | C-high |
| Frost | 15x (Frost Machine, event) | C-high |

- **Stacking is ADDITIVE:** income = base × (size + mutation). [C-high] Verified:
  - Ruby Big = 5+2 = 7x
  - Rainbow Large = 10+3 = 13x
  - Gold Big Coral Whale $8.8M = 5 × 1.76M ✓
  - Frost Huge vs Rainbow Huge Fire Demon $384B/$288B = 20/15 ✓
  - Gold Huge Vampire $88.8B → Frost $222B = 20/8 ✓
  - Max = Frost Titanic 55x.
- **Conflicts:**
  - snipeforanimals.com lists a different system (Diamond / Emerald, Big 1.5x, …). It contradicts the screenshot math → treat as wrong [LOW].
  - Early guides say Frost is 4x → superseded.
- **Lucky Snipe** (Robux "Super Lucky Snipe", or from codes) guarantees at least **Gold** and at least **Huge** size on one shot (progameguides). A **"Lucky Snipe" banner with a "Details" button** stays on the HUD. [C-high for the banner; C-med for the effect]
- **Weather events:**
  - **Golden Sun** (5 min, +50% Gold chance; board shows "WEATHER EVENT … Golden Sun 50% Gold") [C-high]
  - **Blizzard** (Frost Shards) [C-high]

### 11d. Dice types — see §3

- Dice tiers and faces: Normal (white) 1–6, Golden 2–6, Rainbow 3–6, Void 4–6, Glitch 5–6.
- Void and Glitch are Robux-only.

---

## 12. Other menus & popups

### 12a. Left-side HUD buttons [C-med]

- **Shop** — basket icon, left side (games.gg; snipeforanimals.com; destructoid).
- **Index** — left side (snipeforanimals.org).
- **My Animals** (wording from captions).
- **Xmas Pass** — event button (progameguides).
- Other confirmed HUD pieces:
  - top progress bar "NEXT: ZONE cur/gate"
  - Range readout with gear → MIN–MAX slider
  - "Lucky Snipe" banner + **Details**
  - hotbar at the bottom
  - "Bounty Hunter Daily Quests" progress bar on screen
  - **blue number above Range** = Frost Shards / ice crystals (cavecasualties)
- **INFERRED:** a vertical column of square buttons, ~70 px, on the left-middle edge. Each has a colored rounded background, a white icon and a small label underneath: Shop (green basket), Animals (paw), Index (book), Settings (gear), Xmas Pass (red/green).

### 12b. Shop (Robux) + Codes

- **Codes box:** at the **bottom of the Shop window** (scroll down). A text box plus a **green "REDEEM" button**. [C-high]
- **"GIFT!" button** at the top of the Shop window. [C-med]
- **Item list** (snipeforanimals.app/shop) [C-med]:
  - **Gamepasses:**
    - x2 Money ("x2 Cash"): 149R on Rolimons and two wikis; one site says 99R.
    - x2 Range ("x2 Scope" internally): 149R.
    - Christmas Pass Premium: 499R. Christmas Pass Plus: 1,299R.
  - **Eggs:** Scaled Egg 79 / 3x 199 / 10x 649 (or 599). Rainbow Egg 99 / 3x 249 (guaranteed Rainbow Massive from your top 2 biomes).
  - **Dice:** Gold 27 (later off-sale), Rainbow 69, Void 299, Glitch 499.
  - **Super Lucky Snipe:** 14 / 3x 39 / 10x 123 (119) / 25x 269.
  - **Money Packs:** 24 / 59 / 79 / 199. Scale with progress.
  - **Range Packs:** 39 (+25%) / 99 (+50%) / 179 (+100%).
  - **x2 Offline Earnings:** 39R.
  - **Bounty Reroll:** 9R.
  - **New Bounties:** 29R.
  - **2x Frost Chance:** 49R.
  - **Gift x2 Money / Gift x2 Range.**
- **INFERRED layout:** vertical scroll with section headers (GAMEPASSES, EGGS, DICE, LUCKY SNIPES, PACKS, CODES). Cards come in 2–3 columns with an icon, name and a green Robux price button.

### 12c. Codes

| Code | Reward | Status |
|---|---|---|
| GOBLINS12 | 2x Money 5 min | active (Dec 8–12) |
| R4NG3 | 2x Training 5 min | active |
| LUCKYY111, LUCKYY123 | 1 Lucky Snipe | Dec 12, bloxradar, LOW |
| BOTH123 | Rainbow Egg + Lucky Snipe | Dec 12, bloxradar, LOW |
| RAINBOWEGG123 | Rainbow Egg | Dec 12, bloxradar, LOW |
| RAINBOW22 | 1 Rainbow Egg | disputed |
| RAINBOW111 | ? | unconfirmed |
| WINTERLUCK | ? | unconfirmed |
| WINTERISCOMING | 2x Money 5 min | expired |
| 100KCCU | 1 Lucky Snipe | expired |
| CRIMSON | 1 Lucky Snipe | expired |

- Sources: pockettactics, destructoid, games.gg, dexerto, bloxradar, snipeforanimals.com.
- Codes are entered in capitals.

### 12d. Daily Bounties / Bounty Hunter [C-high]

- **NPC.** Cowboy-style "Bounty Hunter". Unlocks at Desert (15K). Stands beside the SELL booth.
  - Prompt: **"E Bounty Hunter Talk"**.
  - The first talk plays an **intro cinematic with "CLICK TO SKIP"** at the bottom.
  - A billboard reads "Bounty Hunter Daily Quests".
- **Menu.** Title "Daily Quests". **3 quests**, each with **FREE REROLL**. Also a **SKIP TIMER** option (Robux "New Bounties").
  - A **reward bar** shows rewards by number of quests done:
    - 1 = Cash (sack; 10 min of income)
    - 2 = x2 Range / "x2 Aim" booster (10-min 2x Training)
    - 3 = **Mystery Egg**
  - Example quests: "Snipe 40 animals", "Catch 8 Secret or better animals", "Catch 6x Meerkat in Savanna", "catch 3 Huge or bigger", "catch 4 Huge with a mutation", "catch 6 Trolls in Swamp".
  - Reset: 13:00 UTC.
  - Progress shows as an on-screen bar during play.
  - Sources: allthings (several); progameguides; beatcop.
- **INFERRED layout:** panel with 3 stacked quest rows. Each row has:
  - an icon
  - the description
  - a progress bar "12/40"
  - a small **FREE REROLL** button (blue)

  Below the rows: a 3-node reward track with icons (cash bag, x2, egg) and a "Resets in 05:12:33" timer.

### 12e. Index [C-med]

- Opened from a left-side **Index** button.
- **Tabs per area** (Farm … Alien Planet) plus **Mystery** and **Scaled** tabs. Each tab shows "0/8".
- The header shows a total "x/159".
- Locked slots are shown as locked/silhouettes, with the name hidden.
- A rarity colour legend is present.
- Completing a tab's 8 animals awards a permanent **Trail** (cosmetic trail behind the avatar plus a bonus). Bonuses alternate Money/Range and rise from +2% to +18%:

| Trail | Area | Bonus |
|---|---|---|
| Hay | Farm | +2% Money |
| Leaf | Forest | +2% Range |
| Stampede | Savanna | Money |
| … | … | … |
| Legend | Myth | +18% Money |
| Plasma | Alien Planet | +18% Range |
| Mystic | Mystery | +20% Money |
| Scaled | Scaled | +18% Range |

- Sources: progameguides; snipeforanimalsdb; rbxmeta; snipeforanimals.org.
- **INFERRED layout:** left vertical tab list; right 4×2 grid of square cards. Each card has an animal icon (black silhouette if locked), the name, and a rarity-colored border. Footer: "Complete for: Hay Trail +2% Money" with a progress bar.

### 12f. Eggs

- **Egg types:** Mystery Egg, Scaled Egg, Rainbow Egg, Yeti Egg (Blizzard Yeti Egg after 30 Frost Machine uses), Aurora Egg (3,000 Candy Canes).
- **Hatch reveal:** a large egg labeled with a size and "[1 in N]". See §2. [C-high for the hatch; INFERRED for the shake/crack animation]

### 12g. Frost Machine (Winter event) [C-med]

- **Access.** Talk to the **Yeti** NPC (left edge of the plots area / hub; needs 50K Range).
- **Freeze menu.**
  - Lists your pen animals as **cards**. Each card shows its **success chance (30%–100% or 8–55%) and projected earnings** (current $/s → frozen $/s).
  - Tier tabs/buttons: **1K / 2K / 5K Frost Shards**. Chances scale 1:2:5.
  - Press **FREEZE**. A failed attempt keeps the animal; only the shards are lost.
- **Milestone track** (uses):
  - 1 = 2x Frost Chance
  - 3 = 500 Shards
  - 5 = 15 min of cash
  - 10 = 3 Lucky Snipes
  - 20 = Mystery Egg
  - 30 = Blizzard Yeti Egg
- **"ENDS IN" countdown** (days/hours) above the machine.
- Sources: cavecasualties; beatcop; snipeforanimals.app/frost-machine; allthings winter.

### 12h. Event banners [C-high]

| Banner | Source |
|---|---|
| **"WEATHER EVENT"** board/banner across the top: "BLIZZARD: FROST SHARDS"; "Golden Sun 50% Gold" | allthings |
| Admin show: **"THE BLIZZARD GOLEM: SHOOT IT DOWN TOGETHER!"** with a damage readout | cavecasualties |
| Plot billboard: **"WINTER IS COMING! IN"** + days/hours/minutes, with **"2X TRAIN 5 MIN FREE!"** beneath, beside "Pet Slot Upgrade" and "Dummy Upgrades" | allthings; beatcop |
| A lobby board with **"Notify Me"** (Roblox event RSVP style). One allthings article mentions it; another says it isn't there. | allthings | LOW |

- **Blizzard timing:** XX:00 / XX:30, 5 min. One wiki says :15 / :45 → conflict.
- **Arena Portal:** XX:15 / XX:45, 5 min.

### 12i. Christmas (Dec 12–27) [C-med]

- **"Xmas Pass" button**:
  - Free + Premium tracks
  - **Quests** tab (hourly/daily, give XP)
  - **Shop** button → **Candy Cane Shop**
- **Candy Cane Shop items:**

| Item | Candy Canes |
|---|---|
| Aurora Egg | 3,000 |
| Mystery Egg | 2,500 |
| 500 Pass XP | 2,000 |
| 2x Training 10 min | 1,000 |
| 2x Money 10 min | 1,000 |
| +24K Range Pack | 500 |
| +$178M Money Pack | 500 |

- **Arena Portal** in the plots area: wave fights. **Nutcracker Boss** every 5th wave (500 Canes each). **Santa Hats** (+10% pet income).
- Sources: progameguides; ofzenandcomputing.

### 12j. Offline earnings

- The pen earns while offline. One calculator caps it at **8 h** [LOW].
- **x2 Offline Earnings** (39R) doubles **one** payout claim, which implies a **"welcome back / offline earnings" claim popup** with a Robux x2 option [INFERRED from the product's "1 claim" wording].
- **INFERRED layout:** centered popup "WELCOME BACK!", "You earned $X while away (Hh Mm)", a green **CLAIM** button and a gold **CLAIM x2 (R$39)** button.

### 12k. Settings

- **Not documented anywhere.**
- **INFERRED:** gear button opens toggles for Music, SFX, Skip Dice Animation, Hide Other Players' Pets, Low Graphics.

### 12l. Notifications / toasts

Confirmed text strings:
- "NEW DUMMY UNLOCKED!"
- "NEW GUN UNLOCKED!"
- "YOU CAUGHT …"
- "Too Far!" (red)
- "+10K" floaters
- "$610B/shot" readout
- NICE / AMAZING / INSANE LUCK!
- server-wide rare-spawn announcement

[C-high]

---

## 13. Number formatting

Suffixes seen:
- K, M, B, T, **Qa** (quadrillion), **Qi** (quintillion)
- One decimal or up to three significant digits: "$1.5K", "$6.6M/s", "$7.912B/s", "$86.4B/s".
- Popups omit "$" ("4M", "3T"); signs include "$" ("$40M").

[C-high]

---

## 14. Quick rebuild checklist

Synthesis of the confirmed items above:

1. **HUD**
   - Top-center range progress bar "NEXT: SNOW 44.4K / 50K".
   - Range readout + gear (MIN–MAX slider).
   - Cash display with "$X/s".
   - Frost Shards (blue) counter.
   - Left button column (Shop basket, My Animals, Index, Xmas Pass).
   - Lucky Snipe banner + Details.
   - Bounty progress bar.
   - Bottom hotbar.
2. **Scope overlay**: "SHOOT AN ANIMAL!", zoom slider, reticle, rarity tag + "MAX RANGE" above the target, "Too Far!" in red.
3. **Dice roll**: N dice, "Luck xN" counter, CLICK TO SKIP.
4. **Egg reveal** with size tag + "[1 in N]", then the **YOU CAUGHT** banner with rarity, size/mutation tags and "+$X/s".
5. **My Animals** list (PICK UP, SELL, green EQUIP BEST).
6. **SELL stall** (SELL ALL count/value).
7. **Gun Shop** list (rarity, dice icons, scope, price, BUY/EQUIP) + NEW GUN UNLOCKED popup + orange FREE chest (Like + Join tasks, Claimed state).
8. **World signs** "WOOD > STRAW $1.5K" (red buy button) and paw "10 > 12 $40M" (orange). NEW DUMMY UNLOCKED popup with green BUY.
9. **Training**: white ring, LEAVE, purple x2 hand button, "+N" floaters, NEXT bar.
10. **Daily Quests** (3 rows, FREE REROLL, reward track 1/2/3, SKIP TIMER).
11. **Index** (area tabs, 8-slot grid, x/159, trails).
12. **Shop**: Robux sections + GIFT! + Codes box with green REDEEM.
13. **Event UIs**: WEATHER EVENT banner, Frost Machine freeze menu, Xmas Pass, Candy Cane Shop.

---

## 15. Screenshot URLs to inspect manually

They could not be fetched in this environment. Open in a normal browser.

**allthings.how** (base `https://static.allthings.how/wp-content/uploads/`)

- **2026/12/snipe-for-animals-8374667625-5.webp** — three dice, "Luck x1" ← **most important for the dice look**
- 2026/11/snipe-for-animals-guns-and-dummies-1870838772-12.webp — dice + CLICK TO SKIP
- 2026/12/snipe-for-animals-animals-guide-5097215278-6.webp — LARGE hatch reveal, 1 in 60
- 2026/12/snipe-for-animals-next-update-3339236493-5.webp — blue egg BIG 1 in 16
- 2026/12/snipe-for-animals-animals-guide-5097215278-7.webp — winter egg hatch
- 2026/12/snipe-for-animals-animals-guide-5097215279.webp — YOU CAUGHT Silver Massive Werewolf
- 2026/11/snipe-for-animals-guns-and-dummies-1870838772-15.webp / -18.webp — YOU CAUGHT banners
- 2026/11/snipe-for-animals-guns-and-dummies-1870838772-5.webp / -9.webp / -10.webp — **My Animals panel**, EQUIP BEST, PICK UP
- 2026/12/snipe-for-animals-winter-event-7735305759-6.webp — My Animals panel
- 2026/12/snipe-for-animals-animals-guide-5097215278-11.webp — **Gun Shop menu** (Equip on Thumper)
- 2026/12/snipe-for-animals-guns-and-practice-ranges-2672519129-5.webp — NEW GUN UNLOCKED (Venomfang 6T)
- 2026/11/snipe-for-animals-guns-and-dummies-1870838772-2.webp / -3 / -4 — NEW DUMMY UNLOCKED popups
- 2026/12/snipe-for-animals-8374667625-1.webp / -6.webp — paw capacity signs
- 2026/12/snipe-for-animals-animals-guide-5097215278-13.webp — training LEAVE + 2X TRAIN
- 2026/12/snipe-for-animals-winter-event-7735305759-4.webp — range bar + purple x2 button
- 2026/12/snipe-for-animals-animals-guide-5097215278-1.webp — **Daily Quest panel**
- 2026/12/snipe-for-animals-animals-guide-5097215278-2.webp — WEATHER EVENT Blizzard banner
- 2026/12/snipe-for-animals-guns-and-practice-ranges-2672519129-8.webp — Golden Sun weather board
- 2026/12/snipe-for-animals-luck-and-mutations-1835901327.webp — scope "SHOOT AN ANIMAL!"

**progameguides** (`https://progameguides.com/wp-content/uploads/2026/12/`)
- Snipe-for-Animals-Luck.jpg, -Bounty-Hunter.jpg, -Biomes.jpg, -Range.jpg, -Progress.jpg, -Mutations.jpg, -Frost-Machine.jpg

**beebom** (`https://static.beebom.com/wp-content/uploads/2026/12/`)
- Farm-Biome.png … Alien-Planet-Biome.png and Scaled-Egg.png. These are likely Index-tab screenshots, so they are the **best source for Index layout and rarity colors**.

**Pages for codes-box screenshots:** destructoid, pockettactics, dexerto.

---

## 16. Source list

- https://allthings.how/snipe-for-animals-guide-how-luck-rolls-and-range-training-work/
- https://allthings.how/snipe-for-animals-guide-rarities-sizes-and-mutations/
- https://allthings.how/snipe-for-animals-starter-guide-savanna-to-desert/
- https://allthings.how/snipe-for-animals-guns-and-dummies-guide-every-price-and-range-gain/
- https://allthings.how/snipe-for-animals-luck-and-mutations-how-dice-rolls-work/
- https://allthings.how/?p=382211 (guns & practice ranges)
- https://allthings.how/?p=382152
- https://allthings.how/?p=382446
- https://allthings.how/?p=376858
- https://allthings.how/snipe-for-animals-next-update-winter-is-coming-release-time/
- https://allthings.how/snipe-for-animals-blizzard-and-the-frost-machine-winter-event/
- https://progameguides.com/roblox/complete-snipe-for-animals-beginners-guide/
- https://progameguides.com/roblox/complete-snipe-for-animals-christmas-update-guide/
- https://beebom.com/all-animals-in-snipe-for-animals/
- https://www.rolimons.com/game/134649509355224
- https://www.roblox.com/games/134649509355224
- https://snipeforanimalsdb.wiki/guns
- https://snipeforanimalsdb.wiki/dummies
- https://snipeforanimalsdb.wiki/animals-and-zones
- https://rbxmeta.com/games/snipe-for-animals/tier-list
- https://cavecasualties.org/snipe-for-animals/
- https://cavecasualties.org/snipe-for-animals/guns/
- https://snipeforanimals-guide.wiki/guns/
- https://snipeforanimals.app/shop
- https://snipeforanimals.app/frost-machine
- https://snipeforanimals.app/
- https://snipeforanimals.org/
- https://snipeforanimals.org/updates/
- https://snipeforanimals.org/animals/
- https://snipeforanimals.org/animals/rare/
- https://snipeforanimalswiki.com/
- https://snipeforanimalscodes.com/wiki/
- https://snipeforanimalsgame.wiki/
- https://snipeforanimals.com/
- https://www.snipe-for-animals-wiki.wiki/mutations/snipe-for-animals-mutations
- https://www.pockettactics.com/snipe-for-animals-codes
- https://www.destructoid.com/snipe-for-animals-codes/
- https://www.dexerto.com/roblox/snipe-for-animals-codes-3433267/
- https://games.gg/roblox/guides/snipe-for-animals-codes/
- https://games.gg/roblox/guides/all-animals-in-snipe-for-animals/
- https://bloxradar.com.br/en/snipe-for-animals
- https://www.rosenberryrooms.com/complete-snipe-for-animals-beginners-guide/
- https://www.rosenberryrooms.com/snipe-for-animals-range-guide-range-train-faster/
- https://www.rosenberryrooms.com/all-animals-in-snipe-for-animals/
- https://www.ofzenandcomputing.com/all-animals-in-snipe-for-animals/
- https://www.ofzenandcomputing.com/complete-snipe-for-animals-christmas-update-guide
- https://beatcopgame.com/complete-snipe-for-animals-beginners-guide/
- https://beatcopgame.com/snipe-for-animals-frost-machine-guide/
- https://beatcopgame.com/snipe-for-animals-winter-is-coming-update/
- https://robloxdatabase.com/games/snipe-for-animals/
- https://bloxron.com/snipe-for-animals
- https://snipeforanima.wiki/guides/eggs-and-dice/

**Failed or not useful:**
- sportskeeda: robots-disallowed
- bo3.gg: metadata only
- YouTube: captcha
- roblox.com/events: client error
- all image URLs: server error
