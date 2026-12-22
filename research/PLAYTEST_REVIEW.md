# Playtest review, 22 Dec 2026

> **Update, same day:** A1 (slower game) and A4 (guide after the tutorial) are built, see README "How fast the game goes" and "The guide
> line at the top". The numbers in this file describe the game before that; the new ones are in `balance_v16.csv` and `balance_v16.png`.
> The final ladder was retuned step by step, so it differs from the factors in A1. A3 (wall before the last zone) is smaller but still there after zone 17.
> Range packs were then set to 0.13, 0.35 and 0.65 of the way to the next zone, so B3's 0.7 and 1.3 are out of date.

How it was checked: all server code, and the client code for the first 30 minutes, was read. The economy was simulated with the real `Config` numbers
and roll functions, and the fixes were run against the real server code in a mocked Roblox. **Nothing here was played in
Roblox itself**, so feel, frame rate and the exact seconds per catch still need a real test.

- Run the tests: `tests/balance/run.sh`. Run the simulation: `tests/balance/run.sh sim` (now writes `balance_v16.csv` and `balance_v16.png`).
- Assumptions of the simulation (`tests/balance/sim.luau`): 18 s per catch for a good player, 30 s for a weak one; 4 training taps per
  second for a good player, the game's own auto-fire for a weak one; time = active play only, no offline cash, no quests, no codes.
  "Speedrun" trains whenever the next zone is near. If real catches take longer, all times stretch, but the shape stays.

## A. Decisions for you, biggest effect first (nothing here was changed)

| # | Problem | Evidence | Proposed value |
|---|---|---|---|
| 1 | **The whole game is over in one or two sessions.** | Sensible player: zone 5 at 5 min, zone 12 at 23 min, every dummy at 29 min, best gun at 74 min, last zone at 2.8 h. Even the weak player has the best gun at 6.4 h. 40% of all new things arrive within 30 s of the previous one, so nobody enjoys them. | From zone 4 on multiply the range needed by 1.3, 1.3x1.3 and so on (Cosmic Void 20T); guns from the 4th x1.6 per step; dummies from the 3rd x1.35 per step; pens from the 2nd x4 per step. Simulated: zone 9 at 44 min, zone 12 at 1.8 h, last zone at 27 h, best gun at 43 h. The first 5 minutes stay as they are. |
| 2 | **Nothing to do after the last gun.** There is no rebirth or other long goal. | No such code exists. After zone 18 only the index and bigger numbers are left. | Rebirth: reset cash, guns, dummies and range, keep monsters found, get +25% cash and range each time. Needs your design. |
| 3 | **Wall before Cosmic Void.** | Sensible: zone 17 at 48 min, zone 18 at 2.8 h; after the last gun 1.6 h with nothing new. Weak: 18 h. The last dummy (Void, 60M) comes long before the 2T needed. | With change 1 the range grows in smaller steps; also add 2 more dummies (200M and 700M per hit). |
| 4 | **After the tutorial the game says nothing.** The 4 steps are done after 1 to 2 minutes, then the top line is empty. | `Config.Tutorial.steps` ends at "BUY A NEW GUN!". Quests, the free chest and EQUIP BEST are never pointed at. | 4 more steps with the same arrow: OPEN THE FREE CHEST, FILL YOUR PEN, TALK TO THE MONSTER HUNTER, REACH JELLY JUNGLE. |
| 5 | **From catch 9 on, new monsters earn nothing by themselves.** They wait in the backpack until the player finds EQUIP BEST. | `StartCap = 8`. The card now says so (fix 5), but a child may still miss it. | If the new monster is better than the weakest one in the pen, swap them automatically. |
| 6 | **The free Lucky Snipe is too rare to be felt.** | 1 per 200 catches. The simulated players make 118 and 63 catches in hour 1, so the first one comes after about 1.7 h and 3.2 h. | First one after 10 catches, then every 50. You set 200 yourself, so your call. |
| 7 | **Tapping trains up to 4 times faster than holding still.** Bad for hands and unfair on phones; auto-clickers win. | Auto-fire 0.45 s, taps accepted every 0.11 s. | Auto 0.3 s, taps 0.2 s. |
| 8 | **Zones fill up with common monsters.** A monster never leaves until it is shot, players take the rare ones, 6 players share 8 per zone. | `newWild` is only called after a catch. | Replace a monster that was not shot for 90 s. |
| 9 | **SELL ALL has no question.** One tap sells a 1-in-a-million monster in the backpack. | `Actions.SellAll`, no confirm in `PanelAnimals`. | Ask "Sell your LEGENDARY too?" when there is a Legendary or better. |
| 10 | **Paid dice lose their use.** 8 dice at most, and Solar Lance already has 8 gold ones (33 min for a sensible player today). | `diceSet` drops the weakest dice. Useless ones are no longer sold (fix 2), but old purchases still fade. | Let bought dice sit on top of the 8, or upgrade a gun die instead. |
| 11 | **"LIMITED" on the Rainbow Egg is not true.** No date and no stock exist. | `limited = true` is only a label. | Remove it, or give it a real end date. |
| 12 | **x2 Cash pass does not count for offline cash.** | `onJoin`: offline = income x index x 0.5. The pass text says "Double cash from every monster". | Count the pass offline too. |
| 13 | **Outer plots walk longer after every catch.** | Plots 1 and 6 are about 150 studs from the strip (5.8 s), plots 3 and 4 about 42 (1.6 s). | Put everybody back at the same distance, or give plots 3 and 4 out first. |
| 14 | **Controller is only half supported.** | No hints for shoot (R2) or zoom (D-pad); the Lucky switch, Shop and Pets buttons have no controller button. | Decide if console is supported at launch. If not, switch it off in the game settings. |
| 15 | One thing has three names: "Pets" (button), "My Monsters" (window), "Backpack". | `Hud`, `Panels`, `PanelAnimals`. | "Monsters" everywhere. |
| 16 | The server does not check that a shooter stands on the strip or a trainer at the dummy. | `onShoot`, `onTrainHit`. A cheat can still train from anywhere at up to 12 hits per second. | Add a distance check after it was tested in real Roblox; a wrong check would block honest players. |

## B. Fixed (each with a test in `tests/balance` or the older test sets)

1. **Paid random items now follow Roblox's rules.** The game never asked `PolicyService`, and dice, Lucky Snipes, x2 Luck and the Rainbow Egg showed
   no percentages at all; the Monster Egg showed its monsters but not sizes and mutations. Now the server asks Roblox for every player. Players who may
   not buy random items do not see eggs, dice, Lucky Snipes or x2 Luck; the rest of the shop stays. Unknown answer = not shown. Every one of these items has an ODDS button that opens
   a window with all outcomes in percent, before buying, following active boosts. The shown numbers were compared with 60,000 real rolls per case.
2. **Dice that do nothing are not sold.** With 8 equal or better dice the button now says NOT NEEDED.
3. **Bigger range packs were worse value** although they say "Good Value" and "Most Value": 4 small packs (128 Robux) gave as much as the big one (144).
   They now give 0.7 and 1.3 of the way to the next zone (before 0.5 and 1). Prices and ids were not touched.
4. **A purchase could be lost.** If saving failed and Roblox asked again, the purchase was confirmed without a save. Now it is confirmed only after a real save.
   The same if the live DataStore is down.
5. **Pen full is now said on the catch card**: "PEN FULL! OPEN PETS AND PRESS EQUIP BEST".
6. **Full backpack sold the new catch, even a super rare one.** Now the weakest monster is sold and the player is told which.
7. **Cheats**: a script could catch almost 3 monsters per second; now one per 2 s (honest play is far slower). Buttons are limited to 12 calls per second
   (one player could make the server redraw a pen hundreds of times for everybody).
8. **Fast server change** could load an old save and lose the last minute. The new server now waits (15 s at most) for the old one.
9. **Quest rewards were lost at midnight UTC** (7 pm in New York) if not collected. They are now given automatically.
10. **"Catch 2 HUGE monsters" on day one** needed about 48 catches for each with the first gun. The quest now asks for a size the player's dice can reach (BIG, 1 in 3).
11. **Controller players were stuck at step 2**: the dummy sign only took clicks and taps. X now buys there, with a small hint.
12. **SELL on a pen monster failed when the backpack was full.** Fixed.
13. Text: "1000K" is now "1M"; "bounties" are "quests"; the quest reward "2x Train" is "2x Cash + Range" (what it really gives); a shop item without an id
    says "Coming soon!" instead of a developer message; "LEAVE (B)" on controllers. No player text still says Animals.

## C. The first 30 minutes, step by step

| Moment | What happens | Verdict |
|---|---|---|
| Spawn | A window with 5 rows of text covers the screen. Nothing works until it is closed. | Works, but long to read. Consider only "SHOOT A MONSTER!" and the arrow. |
| First shot | Text on top, arrow at the strip, walk on, gun drops, scope opens, arrows over monsters. | Clear. |
| First roll | Dice, card, back to the plot. $6 or more per second at once. | Clear. Nobody says what the dice numbers do except the window at spawn. |
| First purchase | Arrow to the dummy sign, $1. | Clear with mouse and touch; was impossible with a controller (fixed). |
| Training to 25 | 6 to 11 seconds. | Clear. |
| First gun ($30) | Popup with BUY, and an arrow to the shop. | Clear. |
| After that | Top line empty. | **The hole of the first session** (A4). |
| Pen full, catch 9 | Money stops growing with new catches. | Was silent, now on the card; see A5. |
| First quest | Only if the player walks to the Monster Hunter. A red "!" appears only when a reward is ready. | Never pointed at (A4). |
| First egg | Third quest reward, or bought. | Fine once quests are found. |

## D. Numbers late in the game

- No overflow: the highest cash in 150 simulated hours is far below the last suffix. Admin gifts beyond it now show as "1.0e300".
- Luck cannot pass 100%: every step is capped at 45%. With the best paid dice the common sizes fade away and Titanic comes in about a third of catches.
- Skips: the speedrunner buys 33 of 42 guns and dummies, the weak player 28; the rest are jumped over.

## E. Simulation today (median active time, in brackets how many of 5 runs got it)

![Zones over time](balance.png)

```
milestone                              speedrun       sensible         casual         passes
dummy Straw                              2m (5)         1m (3)         3m (2)         1m (2)
dummy Stone                              4m (3)         2m (5)         4m (2)         1m (3)
dummy Cactus                             6m (3)         2m (5)          - (0)         2m (4)
dummy Knight                             5m (1)         3m (5)         9m (2)         2m (4)
dummy Pirate                             6m (1)         4m (5)        15m (4)         3m (4)
dummy Gold                               7m (1)         4m (5)        17m (3)         4m (5)
dummy Candy                             10m (2)         5m (5)        32m (2)         5m (5)
dummy Ice                               10m (4)         6m (5)        38m (3)         6m (5)
dummy Coral                             13m (3)         8m (5)        46m (1)         7m (5)
dummy Zappy                             15m (5)         9m (5)        52m (4)         8m (5)
dummy Tiki                              16m (4)        10m (5)        67m (5)         9m (5)
dummy Obsidian                          23m (3)        14m (5)        73m (5)        10m (4)
dummy Pumpkin                           20m (3)        15m (5)       1.5h (3)        10m (4)
dummy Fire                              24m (4)        16m (5)       1.6h (3)        12m (5)
dummy Samurai                           24m (3)        18m (5)       1.7h (4)        13m (5)
dummy Robot                             29m (2)        21m (4)       2.0h (3)        14m (4)
dummy Crystal                           29m (5)        22m (5)       1.9h (3)        15m (5)
dummy Toxic                             30m (4)        23m (5)       2.2h (4)        17m (5)
dummy Space                             34m (5)        25m (5)       2.3h (1)        18m (5)
dummy Dragon                            34m (5)        26m (5)       2.2h (3)        19m (5)
dummy Galaxy                            34m (3)        27m (5)       2.7h (2)        21m (5)
dummy Void                              38m (5)        29m (5)       3.6h (5)        22m (5)
gun Goo Slinger                          1m (5)         1m (5)         1m (2)         1m (3)
gun Boomblob                             2m (5)         2m (5)         3m (4)         1m (5)
gun Hayloader                            6m (2)         2m (5)         7m (3)         2m (5)
gun Clawshot                              - (0)         4m (5)        16m (5)         3m (5)
gun Thornscope                           9m (5)         4m (5)        31m (3)         4m (5)
gun Spinecracker                        11m (4)         6m (5)        34m (3)         6m (5)
gun Tuskhorn                            15m (5)         8m (5)        57m (5)         8m (5)
gun Tidal Bubbler                       21m (5)        12m (5)        75m (4)        10m (5)
gun Frostbite Fang                      24m (4)        16m (5)       1.6h (1)        12m (5)
gun Thunderpuff                         28m (5)        20m (5)       1.8h (5)        13m (5)
gun Toxic Stinger                       29m (5)        23m (5)       2.1h (4)        15m (5)
gun Hexwisp                             34m (4)        25m (5)       2.3h (4)        19m (5)
gun Turbo Zapper                        35m (5)        27m (5)       2.6h (2)        21m (5)
gun Magma Muncher                       39m (5)        29m (5)       2.7h (3)        22m (5)
gun Solar Lance                         43m (5)        33m (5)       3.1h (4)        23m (5)
gun Blazewing                           48m (5)        35m (5)       3.4h (5)        25m (5)
gun Wyrmspitter                        1.7h (5)        40m (5)       4.1h (4)        27m (5)
gun Void Gobbler                       1.7h (5)        44m (5)       4.5h (4)        30m (5)
gun Moonmaw                            1.8h (5)        51m (5)       5.0h (5)        33m (5)
gun Saucer Snatcher                    1.9h (5)        74m (5)       6.4h (5)        47m (5)
pen 10 slots                             8m (5)         2m (5)         7m (5)         2m (5)
pen 12 slots                            12m (5)         8m (5)        40m (5)         6m (5)
pen 14 slots                            25m (5)        17m (5)       1.6h (5)        12m (5)
pen 16 slots                            31m (5)        25m (5)       2.2h (5)        17m (5)
pen 18 slots                            40m (5)        31m (5)       2.8h (5)        23m (5)
rarity Common                             - (0)          - (0)         1m (4)          - (0)
rarity Uncommon                          1m (2)         1m (2)         3m (4)         1m (2)
rarity Rare                              1m (4)         1m (4)         6m (4)         1m (3)
rarity Epic                              5m (1)         3m (5)        13m (4)         3m (5)
rarity Legendary                        10m (5)         6m (5)        44m (5)         5m (5)
rarity Mythic                           21m (3)        13m (5)        65m (4)         8m (4)
rarity Secret                           25m (2)        15m (5)       1.6h (4)        12m (4)
rarity Ancient                          29m (5)        22m (5)       2.2h (5)        15m (5)
rarity Divine                           38m (4)        29m (5)       2.7h (4)        22m (5)
rarity Ethereal                        1.7h (5)        34m (4)       3.4h (4)        27m (2)
rarity Cosmic                          1.8h (3)        51m (5)       4.7h (5)        31m (5)
rarity Eternal                         1.9h (5)       3.3h (5)      25.3h (5)       2.1h (5)
roll Gold or better                     12m (5)         2m (5)         6m (5)         2m (5)
roll Huge or bigger                     14m (5)         4m (5)        17m (5)         3m (5)
start spawn                              0m (5)         0m (5)         0m (5)         0m (5)
zone Mushroom Woods                      1m (5)         1m (5)         1m (5)         1m (5)
zone Jelly Jungle                        2m (5)         2m (5)        10m (5)         2m (5)
zone Slime Swamp                         4m (5)         4m (5)        19m (5)         4m (5)
zone Candy Canyon                        6m (5)         5m (5)        34m (5)         5m (5)
zone Dusty Dunes                         9m (5)         7m (5)        49m (5)         6m (5)
zone Frostbite Peaks                    11m (5)         9m (5)        63m (5)         8m (5)
zone Bubble Lagoon                      16m (5)        11m (5)        78m (5)        10m (5)
zone Abyssal Trench                     21m (5)        15m (5)        86m (5)        11m (5)
zone Crystal Caverns                    23m (5)        17m (5)       1.8h (5)        13m (5)
zone Toybox Carnival                    26m (5)        21m (5)       2.1h (5)        15m (5)
zone Haunted Hollow                     28m (5)        23m (5)       2.3h (5)        16m (5)
zone Lava Lands                         30m (5)        25m (5)       2.4h (5)        18m (5)
zone Blossom Bluffs                     33m (5)        27m (5)       2.6h (5)        20m (5)
zone Neon City                          37m (5)        29m (5)       3.2h (5)        22m (5)
zone Cloud Kingdom                      41m (5)        33m (5)       4.3h (5)        24m (5)
zone Rune Ruins                         47m (5)        48m (5)       6.6h (5)        30m (5)
zone Cosmic Void                       1.7h (5)       2.8h (5)      24.9h (5)       1.5h (5)

speedrun  longest gap 52m (gun Blazewing -> zone Cosmic Void); 39% of new things come within 30 s of the last one; 33 of 42 guns+dummies ever bought; 14 catches in hour 1
sensible  longest gap 1.6h (gun Saucer Snatcher -> zone Cosmic Void); 40% of new things come within 30 s of the last one; 41 of 42 guns+dummies ever bought; 118 catches in hour 1
casual    longest gap 18.2h (gun Saucer Snatcher -> zone Cosmic Void); 3% of new things come within 30 s of the last one; 28 of 42 guns+dummies ever bought; 63 catches in hour 1
passes    longest gap 43m (gun Saucer Snatcher -> zone Cosmic Void); 49% of new things come within 30 s of the last one; 39 of 42 guns+dummies ever bought; 121 catches in hour 1
```

## F. Roblox rules used

- Paid random items (odds in percent before buying, luck boosts explained in numbers, restricted players):
  https://create.roblox.com/docs/production/monetization/paid-random-items (read as a summary of the page on 22 Dec 2026; read the original once before launch).
- Before publishing: set the server size to 6 in the game settings. A 7th player finds no plot and is kicked.
