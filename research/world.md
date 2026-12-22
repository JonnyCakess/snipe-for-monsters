# Snipe For Animals (Marde Studios): Game World and Game Feel Research

Researched 2026-12-12. Purpose: a reference for building an original-art look-alike in Roblox with the same layout, loop and feel.

## How to read this file
- **[C] CONFIRMED** means it is stated in a first-party source (the Roblox API or game page) or in a hands-on guide that describes screenshots it took. The best of these are the allthings.how series and ggrecon. Several such sources agreeing is the strongest case.
- **[L] LIKELY** means one decent guide says it, or several fan wikis agree. Many fan "wiki" domains (snipeforanimals*.wiki/.net/.com/.org, bloxron, cavecasualties, etc.) are SEO sites that look partly AI-written and contradict each other.
- **[I] INFERRED** means my own reasoning, or the usual conventions of the "X For Animals" genre. It has not been seen in this game.
- **Limitation:** I could not see any image. Every image fetch failed: Roblox CDN thumbnails, progameguides, allthings.how static and ggrecon all returned errors, and the sandbox blocks direct downloads. YouTube also blocked fetches. So every visual detail below comes from screenshot captions and alt text written by guide authors, not from viewing pixels. Before building the art, a developer should watch 2–3 gameplay videos, e.g. "NOOB TO PRO in Snipe For Animals! (1 HOUR)" https://www.youtube.com/watch?v=oCf3Y00XP7A and "Snipe for Animals on Roblox - Gameplay Walkthrough" https://www.youtube.com/watch?v=EYZEjBGNN6A.

### Key sources
- S1 Roblox games API: https://games.roblox.com/v1/games?universeIds=10776692342 (universe 10776692342, place 134649509355224)
- S2 Roblox page: https://www.roblox.com/games/134649509355224
- S3 Rolimons: https://www.rolimons.com/game/134649509355224
- S4 allthings.how Starter Guide (Savanna to Desert): https://allthings.how/snipe-for-animals-starter-guide-savanna-to-desert/ (24 captioned screenshots, best layout source)
- S5 allthings.how Luck Rolls and Range Training: https://allthings.how/snipe-for-animals-guide-how-luck-rolls-and-range-training-work/ (23 captioned screenshots, late game)
- S6 allthings.how Guns and Dummies: https://allthings.how/snipe-for-animals-guns-and-dummies-guide-every-price-and-range-gain/
- S7 allthings.how Rarities, Sizes and Mutations: https://allthings.how/snipe-for-animals-guide-rarities-sizes-and-mutations/
- S8 progameguides Beginner's Guide: https://progameguides.com/roblox/complete-snipe-for-animals-beginners-guide/
- S9 rosenberryrooms Beginner Guide: https://www.rosenberryrooms.com/complete-snipe-for-animals-beginners-guide/
- S10 rosenberryrooms Range Guide: https://www.rosenberryrooms.com/snipe-for-animals-range-guide-range-train-faster
- S11 ggrecon codes: https://www.ggrecon.com/guides/snipe-for-animals-codes-2x-money-and-train/
- S12 beebom All Animals: https://beebom.com/all-animals-in-snipe-for-animals/
- S13 robscript script feature list (shows game internals): https://robscript.com/snipe-for-animals-scripts/
- S14 snipeforanimalscodes.com map: https://snipeforanimalscodes.com/snipe-for-animals-map/
- S15 cavecasualties wiki: https://cavecasualties.org/snipe-for-animals/
- S16 endgametools charts (Dec 12 13:17 UTC): https://endgametools.com/en/roblox/charts
- S17 rblxstat deep dive (Dec 5): https://rblxstat.com/blog/snipe-for-animals-roblox-deep-dive-2026-12-05
- S18 snipeforanimalswiki.com update log: https://snipeforanimalswiki.com/guides/update-log
- S19 snipeforanimals.net (+ /value-list): https://www.snipeforanimals.net/
- S20 snipeforanimals.com/guns: https://snipeforanimals.com/guns
- S21 snipeforanimalsdb.wiki: https://snipeforanimalsdb.wiki/
- S22 eldorado.gg admin abuse: https://www.eldorado.gg/blog/snipe-for-animals/snipe-for-animals-admin-abuse-time/
- S23 rosenberryrooms admin abuse: https://www.rosenberryrooms.com/snipe-for-animals-admin-abuse-all-timezone-and-what-time/
- S24 robloxdatabase: https://robloxdatabase.com/games/snipe-for-animals/
- S25 destructoid codes: https://www.destructoid.com/snipe-for-animals-codes/
- S26 olagg guide: https://olagg.io/en/novedades/guia-de-snipe-for-animals-en-roblox-como-jugar-y-cazar-animales
- S27 Throw Food For Animals namuwiki: https://en.namu.wiki/w/Throw%20Food%20For%20Animals
- S28 throwfoodforanimals.net similar games: https://throwfoodforanimals.net/similar-games
- S29 allthings.how Wake Up An Animal "Sniper Echo" (a similar genre game, for comparison): https://allthings.how/?p=380463
- S30 snipeforanimals.org: https://snipeforanimals.org/
- S31 snipefor-animals.wiki (thumbnail alt text): https://snipefor-animals.wiki/
- S32 ofzenandcomputing animals: https://www.ofzenandcomputing.com/all-animals-in-snipe-for-animals/

---

## 0. Identity and stats
- **Game:** "Snipe For Animals" by Marde Studios (Roblox group, verified badge). Universe 10776692342, place 134649509355224. Created 2026-11-14T19:03Z. **maxPlayers 6.** Genre: Simulation > Tycoon. [C] S1, S3
- **Official description (paraphrased):** "Welcome to Snipe for Animals!" Snipe animals from long range, keep them in your pen to earn money, buy better guns to catch rarer animals, train on dummy stands to increase Range, and unlock new areas with stronger animals. [C] S1, S2
- **Size snapshots:**
  - Dec 5: about 201.5K CCU, a record at the time. 31.3M visits, 96% likes, weekly average up 644%. [L] S17
  - Dec 6: peak of **851,693** after the Winter Update plus Admin Abuse. [L] S18, a fan wiki
  - Dec 12 13:17 UTC: **#2 Most Played** with 1,019,303 players, behind Steal An Egg (1.12M), during the "Rise of the Goblins" update/admin window. Also **#1 Trending** and #4 Up-and-coming. [L] S16, one chart site
  - Off-peak Dec 12: Roblox API showed 226K playing, 131.8M visits and 2.62M favorites. [C] S1, S3
  - The brief's "#14 global" figure is plausible at off-peak hours. During update windows the game reached the top 2.
- **Server population:** 6 players per server, each with a personal plot. All 6 **share one lane and one herd**, so players compete for the same animals. [C] S1; [L] S13, S5 ("other players share the same space")

---

## 1. World layout (base, hub, ledge, lane)

### 1.1 Macro shape
- **One long valley or corridor.** The player plots and a shared hub sit at the near end. A raised shooting ledge looks down a long lane, and the biomes are stacked one behind another, getting farther away as you go. There is no separate map screen. [L] S14 (from screenshots); [C] S5: "Your base has a raised shooting ledge at its near end, with a glowing edge line. Animals walk along biome paths at the far end of a long lane. The farther down the lane an animal is, the more Range you need."
- Fan-art and thumbnail alt texts repeat the same picture: "stepped" biome platforms receding into the distance (Grassland, Desert, Ice, Lava, Celestial), seen from a lookout. A thumbnail shows "a rainbow bullet flies over five biomes toward a Cloud Dragon earning $1,250,000B/s." [L] S15, S21, S18. Biomes most likely step down or step away in sequence along a single straight axis. [I]
- One store thumbnail alt text mentions "a dark crowned animal and a rainbow rifle in a **brick lane**." [L] S31. This hints that the walking path is a paved or brick track running through each biome. [I]

### 1.2 Player plot (base)
Each player owns a plot. Contents from screenshots:
- **Pen / animal slots.**
  - 8 slots at start. Upgrades: 8→10 for $20K, 10→12 for $40M, 12→14 for $50B, 14→16 for $30T (S5) or $50T (S15), 16→18 for $10Qa. [C] S4, S5
  - Buying 8→10 pops "**NEW FENCE UNLOCKED!**" (Fence Level 2). [C] S4. So the pen is a **fenced enclosure** whose fence visibly upgrades with level. [L]
  - Placed animals stand on the plot **with their income floating above each one** (a billboard showing $X/s). [C] S5 ("Animals placed on the plot, each with income floating above it, next to a red $250B button")
  - Exact slot geometry (pedestals vs. open floor) is NOT documented. "Slots" plus "PICK UP" buttons suggest **fixed slot positions**, each a small pad or tile where one animal stands idle or wanders slightly. [I] Recommended look-alike: a fenced grass pen with N marked floor pads in a grid (2 rows of 4 at level 1), one animal per pad, and a BillboardGui above each with name, mutation/size and $/s. [I]
  - A **red button with a price ($250B)** is next to the placed animals. [C] S5. It is most likely a buy/upgrade button for that plot element (perhaps a capacity or "farm" upgrade). Scripts list both "auto upgrade pen" and "auto upgrade farm" [C] S13, so there are probably two separate upgrade lines. [I]
- **Capacity sign.** An **orange sign with a paw-print icon** reads "10 > 12" with a price ($40M). The late-game board shows "14 > 16 $30T". [C] S5. Stand next to it and press the button (or walk up and interact) to buy. [L]
- **Dummy upgrade signs** sit beside the capacity sign:
  - Format "WOOD > STRAW $1.5K", "PIRATE > GOLD $1M", "PUMPKIN > FIRE $60B", "FIRE > SAMURAI $250B". [C] S4, S5, S6
  - Each sign has a **green price button** ("The green $5K button buys the Stone Dummy"). [C] S4
- **Training station.** A "practice/training table" with the dummy, **inside a white dashed circle** on the ground, on or beside your plot. [C] S4, S6, S10
- **Plot income display.** Income readouts on the plot (e.g. "$33.8K/s" → "$60.9K/s" after equipping). Other players' plots show **income displays along a yellow path**. [C] S4. These are likely big billboards at each plot entrance showing that player's total $/s. [I]

### 1.3 Shared hub (between plots)
- **Gun Shop stall/counter** with rifles on display. Walk up to it to open the weapon menu. [C] S4, S6
- **Free Chest**, orange, right beside the Gun Shop:
  - Label "Ready to claim!" → "Verify & Claim" → "Free gift claimed!" / "CLAIMED".
  - Reward: 2x Money + 2x Range for 10 min. Requires liking the game and joining the group. [C] S4, S14
  - The Gun Shop's chest is also marked "FREE". [C] S5
- **SELL booth** under a **large "SELL" sign**, near the training dummies:
  - Menu shows total backpack value, a **SELL ALL** button, and per-animal income and sale price.
  - Backpack holds ~30 animals; 30 animals sold for $278M in one example. [C] S5
  - Sell price ≈ 60 s of the animal's income. [L] S19
- **Event board / billboard.** The "Winter Is Coming" board had a countdown; tapping it shows a "Join Event" popup with **Notify Me**. A base poster reads "2X TRAIN • 5 MIN FREE!" [C] S4, S5
- **Bounty Hunter NPC** with a floating "Daily Quests" label. Press **E Talk** to open a 3-quest panel with Free Reroll. It sits **on the orange path between the hub/Gun Shop and the sniping ledge**, and players are often shown shooting "under the Bounty Hunter Daily Quests sign". [C] S5, S6, S7. Unlocks at Desert (15K Range); the reward for all 3 quests is a Mystery Egg. [C] S8
- **Yeti NPC + Frost Machine** in the hub. Added by the Winter Update (Dec 5–6) along with a snowy hub reskin. [C] S7 ("Snow-covered hub during the Blizzard, where the Yeti and Frost Machine sit")

### 1.4 Paths and colored floor coding
- **Yellow path** runs past other players' plots and their income displays. [C] S4
- **Orange path** runs from the Gun Shop to the sniping ledge, past the Bounty Hunter. [C] S6
- **Green shooting lane / green zone.** Entering it shows the "SHOOT AN ANIMAL!" banner and scope. [C] S4. It is probably a green floor strip or zone on the ledge that triggers sniping mode when you stand in it. [I]
- **Glowing ledge edge.** A glowing line marks the edge of the shooting platform. [C] S5. Its color is not stated. [I] Use a neon strip (green or white) to match the green lane.
- **Spawn:** not documented. Most likely each player spawns on their own plot (tycoon convention). [I]

### 1.5 Six-plot arrangement
- No source documents the exact arrangement. Here is what is known: plots are separate, the hub is "between plots", a yellow path passes other plots, and all plots fire down **one shared lane**. [C] S4, S13
- Most plausible layout: 6 plots in a row (or 3+3 facing a central path/hub), all on the near end of the valley. Each plot or the shared hub opens onto a common ledge that faces the lane. [I] One structure that fits every fact:
  ```
  [far end: Alien Planet ... Myth ... Ocean ... Desert ... Savanna ... Forest ... Farm]   <- one shared lane, herd walks along it
                         ^ glowing ledge edge (green zone) ^
     [P1][P2][P3]  ==yellow path / hub (Gun Shop, Chest, SELL, Bounty, Yeti)==  [P4][P5][P6]
  ```

---

## 2. The lane, biomes and gates

### 2.1 Animals in the lane
- A **herd walks a shared lane**. Animals are physical models in a workspace "herd" folder, each with an id attribute, and all 6 players see and shoot the same herd. [C] S13 (script analysis). Rare spawns trigger **server-wide notices**. [C] S7
- Animals "walk along biome paths at the far end of a long lane". [C] S5. Each biome holds its own 8 species. **Your shot distance decides which biome's herd you hit**: closer distances reach earlier biomes and longer ones reach later biomes. [L] bloxron
- A large animal can block a smaller one behind it. [L] S9. So hits are physical raycasts. [I]
- An animal can walk out of the reticle before the shot lands. [L] S19. This implies bullet travel time or a short cinematic. [I]
- Mystery animals show as **black silhouettes** until caught. [C] S15 thumbnail alt ("fires at a black silhouette of a mystery bird"), S4 ("Mystery targets")

### 2.2 Biomes and gates (Range thresholds)
18 biomes, 8 animals each, in order from nearest to farthest. [C/L] S8, S12, S14:

| # | Biome | Range gate | Trail on Index completion |
|---|---|---|---|
| 1 | Farm | 0 | Hay Trail +2% money |
| 2 | Forest | 25 (disputed) | |
| 3 | Savanna | 750 [C] | Stampede +4% money |
| 4 | Jungle | 3K [C] | |
| 5 | Desert | 15K [C] (Bounty Hunter unlocks) | |
| 6 | Snow | 50K [C] (Frost Machine) | Blizzard +6% Range |
| 7 | Swamp | 200K | |
| 8 | Ocean | 750K | |
| 9 | Deep Sea | 2.5M | Abyss +10% |
| 10 | Dino | 10M [C] ("DINO 2.51M / 10M") | |
| 11 | Circus | 40M | |
| 12 | Spooky | 200M | |
| 13 | Volcano | 750M | |
| 14 | Sakura | 3B | |
| 15 | Robot City | 15B | |
| 16 | Kingdom | 75B | |
| 17 | Myth | 300B | Legend +18% |
| 18 | Alien Planet | 2T | |

- Gates grow roughly x3–x5 per biome. This exponential pace matches the cash curve (K → M → B → T → Qa → Qi). [C] S14 math
- **What a gate looks like is NOT documented.** The known UI is:
  - a **progress bar at the top of the screen** showing current Range against the next gate ("NEXT: SAVANNA 351/750", "DINO 2.51M / 10M"). [C] S4, S5, S10
  - In the scope, a **red "MAX RANGE" marker** shows where your reach ends. Targets past it show "**Too Far!**". [C] S4
  - So the gate is mainly a **distance limit**, not a physical door. [L] A look-alike can add physical arches between biomes, each with a sign like "SAVANNA – 750 RANGE" (locked = red/grey, unlocked = green). That is an addition of mine, not confirmed. [I]
- Biome distance in studs is unknown. [I] Suggestion for Roblox scale: 300–600 studs per biome so 18 biomes span about 6–10K studs. That needs streaming and LOD, plus impostor or simple models for far herds. Or compress it: put a "distance" stat on each biome and visually place biomes 150–250 studs apart, using fog and scope zoom to sell the depth.

### 2.3 Weather and world events (change how the lane looks)
- **Blizzard** (Winter Update, Dec 5–6):
  - A "BLIZZARD IN" countdown appears, then a top banner "WEATHER EVENT – BLIZZARD: FROST SHARDS". [C] S7
  - The map turns snowy and the blizzard **freezes 3 zones**. **Frost Moths** fly over them; shoot them for Frost Shards. [C] S7; [L] S19
  - Runs every 30 min (at :15/:45 per S21/snipeforanimalsgame.wiki). [L]
- **Golden Sun:** every 30 min for 5 min, at least half of catches are Gold or better. [L] S32, S18
- **Admin Abuse:**
  - Weekly, Saturdays 13:00–15:00 UTC, usually alongside the weekly update. [L] S22, S23
  - Effects: server-wide luck/money/train boosts, waves of rare or mutated spawns, special weather, live codes.
  - The "Blizzard Golem" server boss appeared in an admin show. [L] S15
- **Arena Portal** (XMAS): open at :15/:45 with a Nutcracker Boss. [L] S21
- **"Rise of the Goblins"** update on Dec 12 13:00 UTC; the code GOBLINS12 was tied to it. [L] S30

---

## 3. Sniping: camera, rifle, shot, hit

### 3.1 Camera and controls
- You walk around in **third person**. When you enter the green lane/ledge zone, the game switches to a **scope view** with a "**SHOOT AN ANIMAL!**" header banner. [C] S4, S5
  - S5 caption: "Avatar holds a blue sniper rifle aiming down the lane" (third-person over the shoulder), then "Scope view, SHOOT AN ANIMAL! header, crosshair on a RARE animal at MAX RANGE."
- **Zoom:** W zooms in, S zooms out while scoped (on PC). [C] S4
- **Red crosshair.** The animal under the crosshair shows a **rarity label** (UNCOMMON, RARE …). [C] S4, S5
- A **power meter that decays** is part of the scoped shot ("always use full scope power" is a script feature). [C] S13. A charge or timing element probably fills a power bar, and a higher power at release presumably helps reach or roll better. Exact effect unknown. [I]
- There is a "**cinematic**" on the normal shot ("Silent Snipe fires without the scope or cinematic"). [C] S13. Most likely a short follow-the-bullet camera (bullet cam) to the animal. [I] Thumbnail art shows a "rainbow bullet" flying across biomes, which supports a visible, colored bullet. [L] S15
- Mobile: HUD fire and scope buttons plus a virtual joystick. [L] S21
- Reference from a very similar game (Wake Up An Animal "Sniper Echo", S29):
  - round scope with crosshair
  - segmented power meter at the bottom
  - prompts "AIM AT AN ANIMAL!" / "TARGET LOCKED!"
  - a glowing multicolored ring/starburst along the path as the shot passes
  - a short cinematic beam for the rarest results

  This is the genre template, and Snipe For Animals very probably follows it. [I]

### 3.2 Rifles (Gun Shop)
- 21 rifles in total. The top one is the Abductor/"Cosmic Abductor" at $300Qi (5 Rainbow + 3 Gold dice). [L] S18, S20
- Early list [C] S4, S20:

  | Rifle | Price | Dice |
  |---|---|---|
  | Sidekick | free | 1 Normal |
  | Bandit Six | $30 | 1 Golden |
  | Thumper | $2K | 1 Golden + 1 Normal |
  | Prairie Lever | $25K | 2 Golden |
  | Talon | $300K | 2 Golden + 1 Normal |
  | Bushwhacker | $1.5M | 3 Golden; **first gun with a built-in sniper scope** |
  | Ridgeback | $20M | |
  | Longhorn | $300M | |

  Later rifles [C] S6: Riptide $3B, Glacier $40B, Stormcaller $500B, Venomfang $6T, Hexblade $75T, Overdrive $750T, Magma Core $6Qa, …
- Rifle tiers by rarity: Common, Uncommon, Rare, Epic, Legendary, Mythic, Cosmic. [L] S9
- **Visuals:**
  - Screenshots show a "blue sniper rifle", a "green-glowing rifle", a "purple rifle/weapon" and a "large blue blaster". [C] S4, S5, S7
  - Thumbnails show a **rainbow rifle** and a **gold rifle**. [L] S30, S31
  - So the rifles are colorful, stylized and themed by name: lever-action and western names early, elemental (glacier, storm, venom, magma) later, sci-fi at the end (Abductor). [I] Higher tiers glow (neon parts or particles). [L]
- Buying a gun pops "**NEW GUN UNLOCKED!**". [C] S4. Equip it from the Gun Shop menu (an "Equip" button). [C] S7

### 3.3 What happens on hit
Sequence confirmed from screenshots (S4, S5, S6, S7):
1. Fire at the animal. (A bullet cinematic is likely. [I])
2. **Luck dice roll.**
   - **Three dice (or as many as the gun has) spin across the screen.** A counter starts at "Luck x1" and climbs as each die lands; the results are **multiplied** (4×5×6 = 120x). [C] S5, S8
   - A "**CLICK TO SKIP**" option is available. [C] S6, S7
   - Dice types: Normal 1–6, Golden 2–6, Rainbow 3–6, Void 4–6, Glitch 5–6. [C] S8
   - Multipliers seen: x80 … x1,620 mid-game, and up to x108,000 late. [C] S5, S7
3. **Egg hatch reveal.**
   - The catch "**hatches from a glowing icy egg labeled with its odds**, such as [1 in 8]". [C] S4
   - Winter-themed eggs appeared during the event. [C] S7
4. **Result card / banner.**
   - "**YOU CAUGHT** SILVER MASSIVE WEREWOLF 1 in 7,827", with a luck tag of **NICE / AMAZING / INSANE LUCK!** [C] S7
   - The card shows name, size (Big/Large/Huge/Colossal…), rarity, odds [1 in N] and income per second. [C] S5
   - A Ruby result can trigger a special "**RUBY EMPEROR!**" cutscene. [C] S7
5. The animal goes **into your backpack/hotbar** ("Silver Werewolf selected in the hotbar"). You **place** it in the pen, or use EQUIP BEST, or sell it. [C] S5, S7
   - So the hit animal does **not** physically fly to your base. [L] The animal in the lane presumably disappears or poofs on hit, and the reward comes through UI (dice, egg, card). [I]
- The game seems to roll rarity, size and mutation **at hit time from the dice**, not from the walking animal. The walking animal decides the species and base odds; the dice roll sets size/mutation (and possibly bumps rarity). [L] S4: "The roll sets rarity and size tag"; S8: "rolls dice, which can give a Mutation or Size".
- **Lucky Snipe:**
  - A Robux/code consumable that guarantees Gold-or-better plus at least Huge size. [C] S8
  - A **LUCKY SNIPE banner** with a counter and a **DETAILS** button stays at the top of the HUD while you aim and walk. [C] S5
  - It can be spent on a chosen rarity. [L] S13

---

## 4. Animals: models, sizes, mutations, billboards
- **Model style:** fan and store-thumbnail descriptions repeatedly call the animals "**voxel creatures**" and describe a "crowned purple voxel dragon" and a "crowned red voxel T-Rex". [L] S21, S30. They are probably blocky/low-poly, cute and chunky (Roblox "brainrot-era" simulator style: simple shapes, bright colors). **Crowned** variants appear in key art (rarer tiers or "Emperor" names like Chick Emperor and Peacock Emperor). [L]
  - Late-game species are fantasy (dragons, kraken, mecha, alien) on top of real animals. [C] S12
  - Recommended look-alike: low-poly, slightly chibi animals (big head, short legs), solid colors with simple texture. Give the top rarity tiers crowns or auras.
- **Rarity ladder:** Common, Uncommon, Rare, Epic, Legendary, Mythic, Secret, Ancient, Divine, Ethereal, Cosmic, Eternal. [C] S7, S12. Rarity colors are NOT documented. [I] Use the standard Roblox sim palette: grey, green, blue, purple, gold, red, black/white, etc.
- **Sizes:**
  - Ladder: Normal 1x, Big 2x, Large 3x, Huge 5x, Massive 10x, Gigantic 20x, Colossal 30x, Titanic 40x. [L] S8
  - Giant, Gigantic and Colossal were added in the Winter Update. [L] S15
  - Size presumably **scales the model** visually (larger at Huge, and so on), but no source confirms the scale factors. [I] Use roughly 1.0 / 1.15 / 1.3 / 1.5 / 1.75 / 2.0 / 2.3 / 2.6 model scale.
- **Mutations:**
  - Ladder: Normal 1x, Silver 1.5x, Gold 3x, Ruby 5x, Rainbow 10x, Frost 15x. [L] S8 (S19 says Frost is 4x; S18 says the stacking is additive: Base × (Size + Mutation)). **The formula is disputed.** progameguides implies multiplicative and S18 additive.
  - Visuals are NOT described in text. The PGG screenshot alt text is "Chicken with Gold mutation". [C] S8. So a mutation **recolors the whole model**: Silver = metallic grey, Gold = shiny gold, Ruby = deep red glossy, Rainbow = cycling hue, Frost = icy blue/white with ice crystals. That last part is a standard convention [I], and it matches Grow a Garden and Steal a Brainrot mutation visuals.
  - Frost comes from the Yeti's Frost Machine, which spends 1K/2K/5K shards for 8/16/40% (or 30–100%) odds. [L] S15, snipeforanimalsgame.wiki
- **Billboards:**
  - In the lane, a **rarity label** shows over the targeted animal. [C] S4
  - In the pen, an **income ($/s) label** floats above each placed animal. [C] S5
  - Names on catch: "SILVER MASSIVE WEREWOLF" (format: MUTATION SIZE NAME). [C] S7
  - Recommended pen billboard, 3 lines: "[Mutation] [Size] Name" / rarity (colored) / "$1.2K/s" in green. [I]
- **Scaled Eggs** (Robux): Gecko, Pangolin, Frilled Lizard, Ankylosaurus, Ember Phoenix, Jade Dragon. Their income is a % of your best animal (75%–600%), and they cannot be sold. [C] S12

---

## 5. Training (Range)
- **Physical flow:**
  1. Walk into the **white dashed circle** around the practice table/dummy on your plot.
  2. Interact (sit at the table). Your avatar **locks onto the dummy and fires on its own (auto-fire)**.
  3. Each hit pops a **floating "+N" number** ("+4", "+25", "+50 boosted", "+150", "+10K").
  4. A **LEAVE** button exits.

  [C] S4, S5, S6, S10
- **HUD while training:**
  - A Range counter that rises with every shot.
  - The top progress bar toward the next gate.
  - A **2X TRAIN** button, purple with a hand icon. Range then shows like "808K x2". There is a 2x tap boost with a 2.5 s cooldown. [C] S5, S10; [L] S13
  - Dummies hit "glowing structures" with a per-shot readout. [C] S5
- **Range only increases at the dummy.** Rifles never add Range. [L] S19, S13
- **Dummy ladder** (cost, Range/shot) [C] S4, S6, S5, S10:

  | Dummy | Cost | Range per shot |
  |---|---|---|
  | Wood | free | +1 |
  | Straw | $1.5K | |
  | Stone | $5K | +2 |
  | Cactus | $15K | +10 |
  | Knight | $60K | +15 |
  | Pirate | $250K | +25 |
  | Gold | $1M | +50 |
  | Candy | $4M | +100 |
  | Ice | $15M | +150 |
  | Coral | $60M | +250 |
  | Electric | $250M | |
  | … | | |
  | Obsidian → Pumpkin | $15B | |
  | Pumpkin → Fire | $60B | Fire = +10K |
  | Fire → Samurai | $250B | |
  | Robot | $1T | +15K |
  | Crystal | $3T | +25K |
  | Toxic | $10T | |

  The data shows 14+ tiers. Each new tier triggers a "**NEW DUMMY UNLOCKED!**" popup with a BUY button.
- **Visual:** each dummy is themed (straw scarecrow, stone, cactus, armored knight, pirate, gold, candy, ice, coral, electric, pumpkin, fire, samurai, robot, crystal, toxic). Higher tiers **glow**. [C] S5 ("glowing dummy"). Build each as a pole-mounted humanoid target on a stand. [I]
- Training is often AFK. Scripts and the "train when nothing matches" option show that players idle-train. [C] S13. Offline earnings exist (a x2 Offline pass; an 8 h cap is mentioned by one wiki). [L]

---

## 6. UI and HUD inventory (all confirmed unless noted)
- **Left side:** a **red Shop button**. The shop holds Lucky Snipes, gamepasses, eggs and dice, with **Codes** at the bottom ("Enter code here" + REDEEM; green "Redeemed!" / red "Invalid code"). [C] S11, S25
- **Top:**
  - Range progress bar to the next biome. [C] S4, S10
  - **Lucky Snipe** banner + DETAILS. [C] S5
  - Event banners ("WEATHER EVENT – BLIZZARD: FROST SHARDS", "BLIZZARD IN" countdown). [C] S7
- **Center popups:**
  - "SHOOT AN ANIMAL!"
  - "Too Far!"
  - "NEW GUN UNLOCKED!" / "NEW DUMMY UNLOCKED!" / "NEW FENCE UNLOCKED!"
  - "Free gift claimed!"
  - "YOU CAUGHT …" + luck tag (NICE / AMAZING / INSANE LUCK!)
  - "RUBY EMPEROR!" cutscene
  - Dice roll with Luck xN and CLICK TO SKIP
  - Egg hatch with [1 in N]

  [C] S4–S7
- **Side panel:** "**My Animals**" with **EQUIP BEST** and **PICK UP**. [C] S4, S6
- **Bottom:** hotbar (1–9) holding the rifle and caught animals. [C] S6 ("hotbar visible"), S26
- **Other menus:** Animal Index (stages of 8, locked slots hidden, trails), Daily Quests (Bounty), Gun Shop menu, SELL menu, Frost Machine cards. [C]
- **Prompts:** "E Talk" at the Bounty Hunter (ProximityPrompt). [C] S7

---

## 7. Game feel (sound, juice, pacing)
- **Sounds:** no source describes audio. [I] Genre-standard choices to build:
  - a meaty rifle crack with a distant echo tail
  - a scope-in "whoosh/click"
  - a dice rattle and per-die "clack" with rising pitch as the multiplier climbs
  - an egg crack and sparkle
  - a fanfare scaled by rarity, with a bigger stinger and screen flash for Mythic+
  - a cash "cha-ching" tick on plot income
  - a soft thud plus "+N" pop on each dummy hit
- **Juice confirmed:**
  - floating "+N" numbers on dummy hits
  - floating $/s labels over animals
  - spinning dice with a rising multiplier counter
  - a glowing egg hatch
  - big all-caps banners
  - luck-tier tags
  - a rarity cutscene (Ruby Emperor)
  - server-wide rare-spawn and catch announcements
  - "NEW … UNLOCKED!" popups at each purchase
  - glowing dummies and rifles

  [C] S4–S7, S13
- **Camera shake / slow-mo:** not documented. A shot cinematic exists [C] S13. Add a small recoil shake on fire, a bullet-cam to the target, and a short hit-stop/zoom on impact. [I]
- **Pacing:**
  - Very fast early (first gun upgrade at $30, Savanna at 750 Range), then exponential (gates x3–5, prices x10–15 per tier) into K/M/B/T/Qa/Qi number suffixes. [C] numbers from S4, S6, S14, S20
  - The loop is three alternating timers: train (AFK-able), snipe (active, luck), and place/sell/upgrade (walk around the plot).
  - The dummy upgrade usually beats the rifle upgrade in value, per tips. [L] S9
- **Fun hooks players cite:**
  - Each shot is a gacha roll on a skill-based snipe.
  - Seeing huge multipliers.
  - Mystery silhouettes.
  - Bragging badges (Lucky Shot <1/25,000, One in a Million, Big Game Hunter for Colossal+). [C] S15, S24
  - 96% like ratio. [C] S3
  - No direct review quotes could be retrieved (YouTube and Reddit blocked).

---

## 8. Monetization (Robux) [L] S9, S15, S24, cross-checked
- Gamepasses:
  - **x2 Cash/Money**: 99 R$ at first, 149 after Dec 5
  - **x2 Range** (formerly labeled "x2 Scope"): 149 R$
  - **x2 Offline Earnings**: 39 R$
  - **New Bounties**: 29 R$
  - **Gift passes**: 149 R$ each
- Consumables and packs:
  - **Super Lucky Snipe**: 14 / 39 / 119–123 / 269 R$
  - **Scaled Egg**: 79 / 199 / 599–649 R$
  - **Rainbow Egg**: 99 / 249 R$
  - **Dice packs**: Gold 27, Rainbow 69, Void 299, Glitch 499 R$
  - **Range Packs**: 39 / 99 / 179 R$
  - **Money Packs**: 24 / 59 / 79 / 199 R$
  - **2x Frost Chance**: 49 R$
- **Free engagement monetization:**
  - Free Chest (like + join the group for a 10 min 2x/2x boost)
  - Codes released with every update
  - Weekly Admin Abuse
  - Notify Me on events

---

## 9. Why it went viral, and what makes a sniping "X For Animals" game work
### 9.1 Context (confirmed or likely)
- It belongs to the late-2026 "**[Verb] For Animals**" wave:
  - Throw Food For Animals (Goofy Chupacabra, released Sept 19 2026, 630M visits, 5-player servers, "push-up stand" training, same loop: throw farther → rarer animals → base income; Pokedex → Trail). [C] S27, S16
  - Shoot Arrows For Animals (bench press training) [C] S28
  - Jump for Animals [C] S28
  - Fish For Sea Animals [C] S28
  - Wake Up An Animal (with its "Sniper Echo" scope mode) [C] S29
  - Lasso Animals / Raise Animals [C] search results
- Snipe For Animals took the **genre template** (train a stat at a stand → reach farther zones → catch rarer animals → pen income → upgrade) and swapped throwing for **sniping with a scope**. It added a **visible per-shot dice gacha** and a **shared lane where you compete in a 6-player server**. [I, built on C facts]
- Growth: launched Nov 14; about 200K CCU by Dec 5 (+644% week over week); 851K peak on Dec 6 with the Winter Update + Admin Abuse; ~1.02M and #2 on Dec 12 during the Goblins update; #1 Trending. [L] S16, S17, S18

### 9.2 Concrete features and retention hooks it uses (checklist for the rebuild)
1. **Two-stat progression with a physical gate:** Range (train at the dummy) sets *where* you can shoot; Cash (the pen) buys guns, dummies and slots. Each is useful to the other. [C]
2. **A visible distance goal:** the top progress bar "NEXT: SAVANNA 351/750", plus the MAX RANGE line and "Too Far!" in the scope, so you can *see* the next biome before you can reach it. [C]
3. **Gacha on every action:** dice multiply → egg with [1 in N] → size/mutation/rarity → a luck tag (NICE/AMAZING/INSANE). Bigger numbers come from dice quality, which you buy through guns or Robux. [C]
4. **An AFK-friendly stat grind** (auto-fire training) plus offline earnings, so play time keeps climbing even while idle. [C/L]
5. **An idle income tycoon:** pen slots × $/s, EQUIP BEST, fence/capacity upgrades with "NEW FENCE UNLOCKED!". [C]
6. **A collection index:** 8 animals per biome, with permanent % trails as completion rewards and Mystery silhouettes. [C]
7. **Daily quests** (Bounty Hunter: 3 quests, reroll, Mystery Egg). [C]
8. **Badges as bragging rights**, with very low-odds badges (1-in-a-million). [C]
9. **Social pressure:** a shared herd and shared lane (6 players), other plots' income billboards along the path, and server-wide rare-spawn and catch announcements. [C]
10. **Live ops:**
    - weekly Saturday 13:00 UTC update + Admin Abuse (scheduled appointment play)
    - 30-minute timed events (Golden Sun, Blizzard, Arena Portal) that pull players back every half hour
    - event currencies (Frost Shards) → an NPC machine (Yeti) for a top mutation

    [C/L]
11. **Free boosts that drive social actions:** Free Chest for like + group join; codes every update; "Notify Me" event subscription. [C]
12. **Exponential numbers** (K → Qi) and constant "NEW X UNLOCKED!" popups, for dopamine every 1–3 minutes early on. [C]
13. **Thumbnail/icon formula:** a blocky hero with a rainbow or gold rifle, a crowned rare beast, a huge "$1,250,000B/s" number, and a rainbow bullet over stepped biomes. [L] S15, S21, S31
14. Comparison with Grow a Garden and Steal a Brainrot [I, general genre knowledge]:
    - Grow a Garden: idle base income, mutations recolor models, weather events grant mutations, appointment events.
    - Steal a Brainrot: rarity ladder, floating $/s billboards over every unit on your base, Admin Abuse culture, crowned/rainbow variants.

    Snipe For Animals reuses all of these on top of a skill-flavored aim moment.

---

## 10. Look-alike build spec (INFERRED synthesis; original art)
- **World axis:** a single straight corridor along -Z. Plots and hub at Z=0. The ledge edge is a raised platform (+20 studs) with a neon strip and a green "shoot zone" floor where entering triggers scope mode. 18 biome segments follow. Each has its own ground material and props (Farm hay and barns; Savanna acacia; Desert dunes; Snow; Swamp; Ocean water lane; …), a paved/brick walking track down the middle, and an optional archway sign "BIOME – RANGE X". Use fog and atmosphere to fade the far biomes.
- **Herd:** server-spawned animals (Folder "Herd", attribute Id) walk a looping waypoint path inside their biome segment. Each has a small rarity billboard that shows while scoped (or only on the targeted one). Mystery animals render as black silhouettes.
- **Plot:** fenced pen with slot pads (8 → 18), a BillboardGui of $/s over each animal, an orange paw capacity sign "8 > 10 $20K" with a green buy button, a dummy upgrade sign "WOOD > STRAW $1.5K", a training table with a white dashed ring decal and a ProximityPrompt, a dummy on a stand, and an income billboard at the plot entrance facing the yellow path.
- **Hub:** Gun Shop counter with rifles on a wall rack, orange Free Chest beside it, SELL booth under a big sign, event billboard, Bounty Hunter NPC on the orange path to the ledge with an "E Talk" prompt and a floating "DAILY QUESTS" label.
- **Shot:** scope overlay (round vignette, red crosshair, W/S zoom, decaying power meter), fire, colored tracer bullet (color by gun tier, rainbow for top), optional bullet-cam of about 0.6 s, the animal poofs, then the dice UI (N dice by gun, rising "Luck xN", CLICK TO SKIP), then an egg hatch with [1 in N], then the "YOU CAUGHT [MUT] [SIZE] NAME" card with a luck tag. The animal goes to the backpack, ready to place.
- **Training:** a ring trigger seats the player, auto-fire every ~0.5 s, "+N" floating numbers, a Range bar at the top, a LEAVE button, and a purple 2X TRAIN button.

## 11. Open questions (could not verify; check by watching video)
1. Exact plot arrangement for 6 players and the spawn location.
2. Pen display style (pads/pedestals vs. free roam) and animal idle animation.
3. Whether gates are physical arches or signs, and how far each biome is in studs.
4. Bullet tracer color/effect, bullet-cam length, and camera shake.
5. Rarity label colors, and how each mutation looks visually (beyond "Gold chicken").
6. Whether the model visibly scales with size.
7. All audio.
8. Whether the size/mutation formula is multiplicative or additive.
