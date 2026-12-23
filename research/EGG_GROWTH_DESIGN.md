# Egg growth: build sheet (v1, Dec 22)

Owner: "i visually want to see them getting bigger and bigger" and "study how snipe for animals does it and apply it to our game".
Base: `EGG_GROWTH_SFA.md` (frame study of Snipe For Animals, "SFA"). This sheet turns its rhythm into numbers for our game.
SEEN = in the SFA frames. READ = on a web page. INFERRED = my conclusion. DESIGN = our choice. All screen heights are calculated
for our block egg (6.55 studs, FOV 50, 16:9); nothing here has been watched in Roblox yet.

## 1. The rule in six lines
1. Every egg arrives plain, at **Normal** size, 40% of the screen height. No size word yet, odds of the plain monster only.
2. Then it takes one **hit per size** it really has: tint, size word, egg jump, odds counting up. Big has 1 hit, Titanic has 7.
3. The camera is **locked** from landing to the first crack. No pull-back, no zoom. All change is in the egg.
4. Every hit peaks higher than the last, and every rest is taller than the last.
5. The last hit sinks to rest **before** the first crack.
6. The server has already decided. The animation reads `pet.z` and `result.odds`, and never shows a size or number above them.

## 2. Size ladder
Scale is exactly `Config.Sizes[z].scale`, so egg, monster and pen agree. The locked camera makes these scales enough.

| Size | Scale | Egg studs | Height at rest | Height at peak | Peak scale (before stretch) | Hit time | Word and tint colour |
|---|---|---|---|---|---|---|---|
| landing | 0.42 > 0.62 > 0.82 > 1 | 2.8 to 6.5 | 17 > 25 > 33 > 40% | - | - | -0.40 to 0 | - |
| Normal | 1.00 | 6.5 | **40%** | 47% (heartbeat) | 1.18 | - | none |
| Big | 1.18 | 7.7 | **47%** | 81% | 2.02 | 0.65 | 35c42a green |
| Large | 1.30 | 8.5 | **51%** | 85% | 2.15 | 1.45 | 2f7bff blue |
| Huge | 1.45 | 9.5 | **57%** | 90% | 2.29 | 2.15 | 9a3cf0 purple |
| Massive | 1.65 | 10.8 | **65%** | 96% | 2.39 | 2.81 | ffb21a amber |
| Gigantic | 1.85 | 12.1 | **72%** | 103% | 2.61 | 3.47 | e8202f red |
| Colossal | 2.05 | 13.4 | **79%** | 112% | 2.89 | 4.17 | `Theme.RainbowSeq`, tint ff7ad9 |
| Titanic | 2.30 | 15.1 | **87%** | 124% | 3.27 | 5.02 | `Theme.RainbowSeq`, tint ff7ad9 |

- t = 0 is the moment the egg settles on the pedestal. Hit times are the same for every catch, so the timing gives nothing away.
- While it climbs, the lowest point between hits also rises: 39, 49, 54, 60, 67, 74, 79, then 88% (Titanic, almost at rest).
- SFA's BIG peaks at 84% (SEEN). Ours peaks at 81%, because six more peaks must fit above it. Below Gigantic the egg stays in the picture;
  from Gigantic on its top leaves the picture for a moment. That is wanted.
- Rest steps are only 4 to 8 points. That is why the 23 to 45 point jump on each hit matters: on a 390 px high phone it is 90 to 175 px.

### Locked camera
- Look direction: `rotY(toCam, 14 deg)` as today. Distance **18.9** studs from the egg axis, **3.2** studs above the ground, pitched **15 deg up**, FOV **50**, roll 0.
- The egg's foot stays at 93% of the way down the picture (99% once the pedestal is flat), so growth goes up and sideways.
- Reach this pose with the plop pull-back; be there by t = -0.15. `camSpeed` follows smoothly, so snap the last 2% at t = 0.
- Shake: position only, at most 0.10 studs (Big) to 0.28 (Titanic), decay 0.12 s, no roll. SFA has no strong shake (SEEN).
- One exception: a 0.6 stud knock on the Colossal hit that comes straight back, section 5.

### Fixed references beside the egg (none of them may scale)
- **Pedestal**: 6.4 studs wide, 1.0 high, 20% of the picture width. Always built at scale 1.
- **The small monster** that laid the egg: scale 1, 7 studs to the side and 1 stud behind the egg axis, about 27% high for a 5 stud monster.
  Today it poofs right after the plop. Keep it until the hatch: it is the best ruler we have. It poofs in the burst.
- **Tunnel mouth**: 13 studs high (`Config.Tunnel`). Colossal (13.4) really is taller than it. **Trees and props** stay as they are.
- Do not put anything between camera and egg; hide wild monsters inside that wedge on this client only while the show runs.

## 3. One hit, frame by frame
S0 = scale at that moment, S1 = new scale, P = peak scale from the table. a = seconds after the hit. Volume is kept only in the squash
(`x = z = 1/sqrt(y)`); the swell itself adds volume. The current `squash()` uses `1 + 0.8q`; use the exact root here.

| a (s) | Scale | Squash y | Effects | Sound |
|---|---|---|---|---|
| -0.40 (first hit), -0.28 (others) | heartbeat: x1.18 first, x1.10 others, up in 0.06, sinks with time constant 0.16 / 0.12 | 1 | none | `egg_bounce`, pitch 0.7, vol 0.5 |
| -0.18 to 0 | keeps sinking | down to 0.94: the crouch | two short ink arcs hug the foot | `egg_strain`, pitch of this hit |
| **0.00** | S0 | 0.94 to 1 | full-screen tint 45%, both words on, odds start counting | hit chord, section 7 |
| 0.03 | past half way | 1.05 | ink star behind the egg | |
| **0.08** | **P** (Quad Out from S0) | 1.08 | side word largest, star held | |
| 0.18 | S1 x (1 + (P/S1 - 1) x 0.75) | 0.95 landing squash | tint gone (0.20) | `egg_land`, falling pitch |
| 0.35 | x 0.46 of the overshoot left | 1, one soft wobble | star strokes fly off | |
| 0.50 | x 0.30 | 1 | odds stop on this size's number | `luck_tick`, note of this hit |
| 0.85 | x 0.11 | 1 | side word gone | |
| 1.20 | **S1** (blend the last 2% to be exact) | 1 | bottom word stays | |

After 0.08: `scale = S1 * (1 + (P/S1 - 1) * exp(-(a - 0.08) / 0.35))`. This is SFA's fast-up, slow-sink curve (SEEN, constant INFERRED).
SFA shows no squash. Ours is an extra of at most 8% that changes no time. If it looks rubbery on the studs, set it to 0.
Tilt is roll in degrees, side changes on every hit (3 to 6 deg), back to 0 in 0.5 s. The egg also turns slowly, 12 deg per second, like SFA.

## 4. Three full runs

### Common catch: Normal, 2.55 s in all
Landing already grows: three bounces at 17, 25 and 33%, then 40%. Then one heartbeat, a rest and the hatch.
| t (s) | Beat | Egg scale x / y / z | Tilt | Egg height on screen |
|---|---|---|---|---|
| 0.00 | settled, plain | 1.00 / 1.00 / 1.00 | 0 | **40%** |
| 0.31 | heartbeat | 1.18 / 1.18 / 1.18 | 1 | **47%** |
| 0.45 | sinking | 1.08 / 1.08 / 1.08 | 0 | **43%** |
| 0.80 | at rest, cracks may start | 1.01 / 1.01 / 1.01 | 0 | **40%** |

### Medium catch: Huge, 5.1 s in all
| t (s) | Beat | Egg scale x / y / z | Tilt | Egg height on screen |
|---|---|---|---|---|
| 0.00 | settled, plain | 1.00 / 1.00 / 1.00 | 0 | **40%** |
| 0.31 | heartbeat | 1.18 / 1.18 / 1.18 | 1 | **47%** |
| 0.64 | crouch before BIG | 1.06 / 0.96 / 1.06 | -1 | **39%** |
| 0.73 | **BIG hit**, peak | 1.94 / 2.18 / 1.94 | 3 | **81%** |
| 1.00 | sinking | 1.57 / 1.57 / 1.57 | -2 | **60%** |
| 1.44 | crouch before LARGE | 1.35 / 1.23 / 1.35 | 1 | **49%** |
| 1.53 | **LARGE hit**, peak | 2.06 / 2.32 / 2.06 | -4 | **85%** |
| 1.80 | sinking | 1.69 / 1.69 / 1.69 | 2 | **65%** |
| 2.14 | crouch before HUGE | 1.52 / 1.38 / 1.52 | -1 | **54%** |
| 2.23 | **HUGE hit**, peak | 2.20 / 2.47 / 2.20 | 4 | **90%** |
| 2.50 | sinking | 1.84 / 1.84 / 1.84 | -2 | **70%** |
| 3.00 | nearly at rest | 1.54 / 1.54 / 1.54 | 0 | **60%** |
| 3.35 | at rest, cracks may start | 1.48 / 1.48 / 1.48 | 0 | **58%** |

### Luckiest catch: Titanic, 8.8 s in all
| t (s) | Beat | Egg scale x / y / z | Tilt | Egg height on screen |
|---|---|---|---|---|
| 0.00 | settled, plain | 1.00 / 1.00 / 1.00 | 0 | **40%** |
| 0.31 | heartbeat | 1.18 / 1.18 / 1.18 | 1 | **47%** |
| 0.64 | crouch before BIG | 1.06 / 0.96 / 1.06 | -1 | **39%** |
| 0.73 | **BIG hit**, peak | 1.94 / 2.18 / 1.94 | 3 | **81%** |
| 1.00 | sinking | 1.57 / 1.57 / 1.57 | -2 | **60%** |
| 1.44 | crouch before LARGE | 1.35 / 1.23 / 1.35 | 1 | **49%** |
| 1.53 | **LARGE hit**, peak | 2.06 / 2.32 / 2.06 | -4 | **85%** |
| 1.80 | sinking | 1.69 / 1.69 / 1.69 | 2 | **65%** |
| 2.14 | crouch before HUGE | 1.52 / 1.38 / 1.52 | -1 | **54%** |
| 2.23 | **HUGE hit**, peak | 2.20 / 2.47 / 2.20 | 4 | **90%** |
| 2.50 | sinking | 1.84 / 1.84 / 1.84 | -2 | **70%** |
| 2.80 | crouch before MASSIVE | 1.69 / 1.54 / 1.69 | 1 | **60%** |
| 2.89 | **MASSIVE hit**, peak | 2.30 / 2.58 / 2.30 | -5 | **96%** |
| 3.16 | sinking | 1.99 / 1.99 / 1.99 | 2 | **77%** |
| 3.46 | crouch before GIGANTIC | 1.88 / 1.72 / 1.88 | -1 | **68%** |
| 3.55 | **GIGANTIC hit**, peak | 2.51 / 2.82 / 2.51 | 5 | **103%** |
| 3.82 | sinking | 2.20 / 2.20 / 2.20 | -2 | **84%** |
| 4.16 | crouch before COLOSSAL | 2.08 / 1.90 / 2.08 | 1 | **74%** |
| 4.25 | **COLOSSAL hit**, peak | 2.78 / 3.12 / 2.78 | -6 | **112%** |
| 4.52 | sinking | 2.44 / 2.44 / 2.44 | 2 | **92%** |
| 5.01 | crouch before TITANIC | 2.25 / 2.05 / 2.25 | -1 | **79%** |
| 5.10 | **TITANIC hit**, peak | 3.14 / 3.53 / 3.14 | 6 | **124%** |
| 5.37 | sinking | 2.75 / 2.74 / 2.75 | -2 | **101%** |
| 5.87 | nearly at rest | 2.41 / 2.41 / 2.41 | 0 | **91%** |
| 6.22 | at rest, cracks may start | 2.34 / 2.34 / 2.34 | 0 | **88%** |

Camera is 18.9 studs, FOV 50, in every row (the Colossal knock is not counted in). For the other sizes stop at the matching hit and use the last three rows' curve.

### Total time, plop included

| | Normal | Big | Large | Huge | Massive | Gigantic | Colossal | Titanic |
|---|---|---|---|---|---|---|---|---|
| Plop (was 2.26) | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 |
| Settled to last hit | 0 | 0.65 | 1.45 | 2.15 | 2.81 | 3.47 | 4.17 | 5.02 |
| Sink, 3 cracks, burst | 1.25 | 1.65 | 1.65 | 1.65 | 1.65 | 1.65 | 1.65 | 2.45 |
| **Total** | **2.55** | **3.6** | **4.4** | **5.1** | **5.8** | **6.4** | **7.1** | **8.8** |

- Today: 4.1 s for every common, 4.7 s for the rarest. SFA: 2.9 s from egg to hatch for a LARGE, about 4 s for MASSIVE (SEEN).
- Plop at 1.3 s: drop 0.15, wiggle 0.15, squat 0.20, pop and turn 0.20, hop 0.20, bounces 0.17 + 0.13 + 0.10.
- Cracks: 1.20, 1.35, 1.50 after the last hit, burst at 1.65. Normal: 0.80, 0.95, 1.10, burst at 1.25. Titanic holds 0.8 s more for its eye.
- Rarity no longer sets the crack timing. It still sets how big the burst is (`Intensity`).
- **Mutation** comes after size: if `m > 1`, repaint the egg at the last rest (one ink wipe, 0.25 s) and count to the final odds. Add 0.45 s.

## 5. One idea per size
Each idea starts at its hit and stays, so a Titanic plays all of them in order. They add no time, except the eye.

| Hit | Idea | Build |
|---|---|---|
| (Normal) | **Clicks into its seat.** Four studs on the pedestal are pressed in as the egg sits, four dry clicks. | 4 parts, 0.05 s apart |
| Big | **Studs pop up.** Eight studs on the shell jump out like buttons and stay out. | 8 parts, 0.35 studs, 0.02 s apart from the foot up |
| Large | **Pedestal bends.** The egg (6.2 studs wide) covers the plate; the corners dip. | four top plates tilt 9 deg outward, 0.1 s, then 7 deg |
| Huge | **Shell strains.** Bands slide apart, dark gaps show between them. | shell layers above the band move up 0.10 studs each, dark core inside; pedestal splits in two |
| Massive | **Pedestal gives way.** Crushed flat, the egg drops 0.75 studs onto the floor and the floor cracks. | ped height 0.25 in 0.08 s; `paths("flat")` cracks; 6 stone bricks |
| Gigantic | **Neighbours make room.** The shell shoves the small monster aside; nearest trees lean away. | monster slides 7 to 10 studs, two hops, looks up; at most 6 trees lean 8 deg |
| Colossal | **It hits the camera.** The lens is knocked back and returns. | camera 18.9 to 19.5 in 0.08 s, back to 18.9 by 0.50 s; one ink star at the touch point. The peak then reads a few points lower than the table, still above Gigantic's; the rest height is untouched |
| Titanic | **It does not fit.** 124% at the peak, top out of the picture, its shadow covers the small monster. Then a shell plate slides open and **one eye** looks at you, blinks, shuts. | no camera knock this time; eye opens at last hit + 1.2, 0.8 s, before the cracks; use the species' own eye colour |

- Leaning trees are server parts: turn them on this client only, store the old CFrame, put it back in `Destroy()`. If that is not safe, lean only our own copies.
- **After the hatch**, from Massive up: a high wide shot with the tunnels in view, 0.6 s, while the monster lands. SFA uses that view during growth (SEEN);
  we move it to the reveal, because the owner wants to see the egg grow and a distant camera hides that.

## 6. A small result must still feel good
- Normal has its own growth (17 to 40%), a crisp seat click and the shortest run. No grey colour, no sad sound, no "only".
- A Normal of a rare monster still gets its rarity burst and the big name. First catch of a kind: "NEW!" on the card as today.
- After the last hit, nothing teases. Honest signals: **a crouch always ends in a hit**, and no crouch means the size is final.
- Every egg has the same first heartbeat. It is the egg being alive, not a promise; keep it soft and without tint, word or rising sound.

## 7. Words, odds, sound, colour
**Words** (SEEN in SFA): one at the bottom that stays, one tilted 8 deg beside the egg with "!" that goes after 0.8 s. New word replaces old one on the hit.
Side word 1.6x at 0.08 s, bottom word 1.5x at 0.02 s, so they pulse in turn. Keep the side word at 74% of the width, inside the phone's safe area.

**Odds**
- Start: `Config.Odds` with z = 1 and m = 1. On hit k: count to the same with z = k, 0.5 s, ease out, never past the target. After the mutation: `result.odds`.
- Common monster, for example: 2 > 20 > 80 > 300 > 1,400 > 7,000 > 30,000 > 160,000.
- The last number must equal `result.odds`. If it does not, print `result.odds` without counting.
- "X36 LUCK!" stays small under the odds during growth and thumps on each hit (1.15x, 0.12 s). Do not write that luck *gave* the size: luck raises the chance only.

**Sound**, all from the existing bank

| Hit | Note: `luck_tick` pitch multiplier | Weight: `egg_land` pitch | Extra |
|---|---|---|---|
| Big | 1.00 | 0.95 | four stud ticks |
| Large | 1.12 | 0.88 | `egg_pedestal` 0.9 |
| Huge | 1.26 | 0.80 | `egg_crack` 0.6, quiet |
| Massive | 1.50 | 0.72 | `egg_burst` 0.8 |
| Gigantic | 1.68 | 0.65 | `egg_hop` 0.7 (monster shoved) |
| Colossal | 2.00 | 0.58 | `dice_void` 1.0 |
| Titanic | 2.24 | 0.50 | `egg_burst` 0.6; music ducked 0.8 s |

The note climbs (luck), the thud falls (weight). `egg_strain` may not repeat within 0.3 s in the bank, which fits the 0.66 s gaps.

**Colour**: size colour only in tint, words and the star's inner strokes. Egg keeps the monster's colours; ink is always (17, 12, 26); stone and floor stay as they are.
Tint is one flat frame, 45% to 0 in 0.20 s. No Neon on egg, pedestal or cracks during growth, no light spokes, no sparkles, no confetti. SFA's white sparkles become 6 to 10 studded chips.
Flashes: the closest hits are 0.66 s apart, so 1.5 per second. Never more than 3 per second in any mode.

## 8. The 100th catch
- **Tap 1** during plop or growth: jump to the true size with one full hit (word, tint, final odds), rest after 0.45 s. **Tap 2**: hatch. A tap never hides the size.
- **Hold**: everything runs 2.5x; only the last hit keeps its tint, to respect the flash limit.
- **Quick run**, automatic, for a size up to Huge seen 10 times this session: plop 0.7, hit times and gaps x 0.6, heartbeats off, sink 0.7, cracks 0.3.
  Normal 1.2 s, Big 2.1 s, Large 2.6 s, Huge 3.0 s. Tint only on the last hit. Massive and up always play in full.
- Hard limit 8.8 s (plus 0.45 with a mutation). Text at the bottom: "TAP TO SKIP" on touch, "CLICK TO SKIP" on a mouse.
- Move the black bars out at t = 0: they cover about 20% of the height and would hide the growth. Keep the skip text.

## 9. Phones and reduced effects
| | FULL | FULL on phone | LITE | OFF | System "reduce motion" |
|---|---|---|---|---|---|
| Egg scale steps, words, odds | yes | yes | yes | yes | yes |
| Overshoot | full | full | full | half | none: S0 to S1 in 0.25 s |
| Tint | 45% | 45% | 30% | none | none |
| Ink strokes per hit | 45 | 28 | 18 | 0 | 12, held still |
| Chips per hit | 10 | 6 | 3 | 0 | 0 |
| Shake, lens knock | yes | yes | half | none | none |
| Trees lean, floor cracks | yes | 3 trees | cracks only | none | cracks only |

- Pools in `Vfx` are 230 / 140 / 90 / 24 strokes; the last hit's strokes must be gone before the next (life 0.5 s at most).
- `poseRig` resizes every egg part each frame. That is about 45 parts, as today. Pose popped studs and crack blocks in the same `BulkMoveTo`. New parts in all: 40 at most.
- Check on 16:9, 19.5:9 and 4:3. On 4:3 a Titanic at rest is over 90% of the picture width; keep the small monster at 7 studs there.

## 10. Build steps
1. `Cinematic.begin / stageEgg`: stop using the final `sizeScale` for vortex, stand-in, egg, small monster, pedestal and camera. Pass scale 1 and `z`. **Today the final size is given away before the egg lands.**
2. `EggShow`: add `EggShow.GrowPlan(z, quick)`, returning hits, rest, cracks and burst times (one table, used by both files); `show:Grow(k, now)`; growing scale in `_eggPose`;
   the locked camera in `Camera`. Crack blocks, crack effect radius, debris and burst must read the current scale, not `sc`.
3. `UI/Dice`: stages `grow2` to `grow8` between `settle` and `crack1`; odds and size word per hit; remove the final odds and word shown at the start; skip rules of section 8.
4. `Vfx.EggGrow(pos, r, z, ground)`: star behind the egg, arcs at the foot, per-size extras. The tint is one `Frame` in `UI/Dice`.
5. `MonsterBuilder.BuildEgg(s, 1)` first, mutation repaint after the last hit.
6. `GameService`: the server-wide "X caught ..." text is sent 3 s after the shot and can appear before the egg has finished. Send it when the show is over (dice time + total above), or hold it on the catcher's screen.
7. Reveal: monster at `Config.Sizes[z].scale` as today, `sizeReveal` brackets shorter, since the size is already known.
- **Bought egg in the pen (nest)**: same hits, starts at its own size and 40% height; no pedestal, no tree lean; keep the camera inside the fence. Its size minimum just means it has at least that many hits.
- **Quest egg (walk mode)**: same as a shot egg.

### Accept when
- For all 8 sizes, screen height at each peak and each rest is higher than at the one before (test: sample `GrowPlan` and the camera, no Roblox needed).
- Egg scale at the first crack equals `Config.Sizes[pet.z].scale` within 3%, the word equals `pet.z`, the odds equal `result.odds`; same after a tap at any moment.
- Camera CFrame is constant within 0.3 studs between t = 0 and the first crack, except the 0.5 s Colossal knock.
- A muted, phone-size screen recording lets somebody count the hits.

## 11. Not allowed
No strain that fails, no size word or number that is not reached, no slowing down "just before" a bigger size, no different timing by result, no offer to buy luck during or right after the show, no "so close".

## 12. What the research gave
- **SFA** (SEEN, `EGG_GROWTH_SFA.md`): steps not smooth growth, 0.1 s up and 1.2 s down, camera still, tint + two words + odds count. Difference: SFA's T-Rex skips to MASSIVE; the owner wants every size shown.
- **Dice and luck** (READ, [allthings.how](https://allthings.how/snipe-for-animals-luck-and-mutations-how-dice-rolls-work/)): dice multiply into luck, luck improves the odds of size, the egg animation can be skipped. So growth follows size, not dice (INFERRED).
- **Chop a Tree and Grow an Egg** (READ, [allthings.how](https://allthings.how/chop-a-tree-and-grow-an-egg-how-fruit-mutations-and-giant-sizes-boost-pets/)): a giant fruit shows its number the moment it lands, for example "GIANT +180%!". We tie each number to a hit in the same way.
- **Grow a Garden 2** (READ, [fan wiki](https://gag2-wiki.pages.dev/pets/sizes/), partly unverified): size is rolled once, at the hatch. The page does not describe the picture.
- **Pet Simulator 99, Steal a Brainrot, Fisch**: searched, but found no page that describes the hatch or catch animation, and I watched no video. Nothing here is based on them.
- **Hearthstone and Overwatch** (READ, [PC Gamer](https://www.pcgamer.com/behind-the-addictive-psychology-and-seductive-art-of-loot-boxes/?target=blank)): Hearthstone's designers aimed at about two seconds so many packs in a row do not drag; colour announces rarity first. The article also explains why slot-style near misses are harmful. Hence sections 8 and 11.
- **Card reveals** (READ, [N3TWORK](https://medium.com/n3twork/choreographed-emotion-6-steps-to-a-great-card-reveal-ux-a6e6bb8487dd)): keep common cards quick, celebrate the top ones, do not rely on colour alone. Hence a word with every tint.
- **Squash and stretch** (READ, [EVL, University of Illinois](https://www.evl.uic.edu/ralph/508S99/squash.html)): volume stays constant however far a shape is squashed; how much it squashes shows how rigid it is. A studded shell gets 8% at most (DESIGN).
