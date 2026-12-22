# LIVING WORLD + COLOUR: design doc for Snipe for Monsters

Research pass, Dec 2026. Goal: make the lobby and the 18-biome lane feel alive (ambient motion, particles,
sound, details that react to the player) and use Pixar-style colour to guide the eye, **without hurting
performance**. Each section ends in concrete numbers. Section (d) is the work list for the specialist agents.

Current state (from the code and research/renders/v9f_overhead.png, v8w_scope0.png, v9_shop_desktop_1.png,
v9_egg_sheet_hatch.png):
- The world is **static**: Decor.luau/DecorExtra.luau build anchored studded parts. Nothing moves except monsters
  (WildRenderer: BulkMoveTo, lazy builds, CULL_DIST), clouds (Terrain Clouds) and the pen pets.
- Lighting is one fixed daylight (Atmosphere.luau: Density 0.1, Haze 0.6, Bloom 0.2, CC Saturation 0.05). The far
  zones of the lane are almost as crisp and saturated as the near ones, so the lane has little depth.
- **Value/saturation are flat.** Plot grass, lane floor, canyon terraces and many monsters share the same very
  saturated green (~H 103, S 85-90%, V 85-90%). Green monsters (Blobbit 9be15d, Clovercub 7be07a, Vineling 5fd35f...)
  sit on a green floor of the same value, so the eye has nothing to lock onto (figure-ground problem).
- Audio: Effects.luau builds every sound from 8 built-in files; ambience = 2 loops (amb_wind, amb_water) picked per
  biome by Effects.Ambient(). Config.SoundIds overrides any name with a Creator Store id.
- `StreamingEnabled = false` (default.project.json), so every server-built part exists on every client. That
  makes client-side animation of server decor easy (no streaming checks), but means every new part costs memory
  on every phone; keep new geometry client-side and local to the camera.

---------------------------------------------------------------------------------------------------------------

## (a) Living-world techniques catalogue

### Ground rules from the sources (apply to every technique below)
- **Do visuals on the client.** Roblox's performance guide: "the server only needs to know the location to determine
  the outcome, while the clients can create visuals locally", and tween objects on the client, not the server
  ([Improve performance](https://create.roblox.com/docs/performance-optimization/improve)). Duvall Drive runs its
  rotating objects from one LocalScript "to reduce client-server bandwidth and give smoother motion"
  ([Develop a moving world](https://create.roblox.com/docs/resources/the-mystery-of-duvall-drive/develop-a-moving-world)).
- **One driver, many tagged objects.** Duvall Drive rotates everything tagged `LocalSpaceRotation` from a single
  Heartbeat loop with per-object attributes (axis, speed, delay). Wind Shake shakes everything with a `WindShake`
  tag, culls past `RenderDistance` (150 studs default), caps updates with `MaxRefreshRate`, and moves parts with
  `BulkMoveTo` plus an octree; its author reports 77,750 leaf meshes at 220+ FPS
  ([Wind Shake](https://devforum.roblox.com/t/1039806)).
- **Event-driven before per-frame**, split long work over frames, cache results; the whole frame is 16.67 ms at
  60 FPS ([Design for performance](https://create.roblox.com/docs/performance-optimization/design)).
- **Pool, don't destroy.** "Instead of destroying an NPC completely, send the NPC to a pool of inactive NPCs"
  ([Improve performance](https://create.roblox.com/docs/performance-optimization/improve)).
- **Decor parts:** anchored; CanCollide/CanTouch/CanQuery = false; CastShadow = false on small/distant parts; Box
  collision fidelity ([Improve performance](https://create.roblox.com/docs/performance-optimization/improve)).
- **Transparency:** avoid values other than 0 and 1 on overlapping parts (overdraw)
  ([Design for performance](https://create.roblox.com/docs/performance-optimization/design)).
- **Particles:** keep `Rate` low and use Size for the look; big particles cost fill-rate; overlapping transparent
  layers add overdraw; flipbooks cost memory and low-memory phones may drop them; for big effects (rain/snow) use
  several small emitters with low Rate and short Lifetime; Rate max is 400/emitter (100 on mobile)
  ([Particle emitters](https://create.roblox.com/docs/effects/particle-emitters)). "Property changes to
  ParticleEmitters can have a dramatic impact on performance"
  ([Improve performance](https://create.roblox.com/docs/performance-optimization/improve)) → set properties once,
  then only toggle `Enabled` or call `:Emit(n)`.
- **Quality scaling:** a DevForum thread scales `Rate` by `UserSettings().GameSettings.SavedQualityLevel`
  ([VFX at low graphics](https://devforum.roblox.com/t/how-to-optimize-vfx-and-retain-quality-at-low-graphics/2804870)),
  **but** the official guide says not to script effects on SavedQualityLevel because it fights automatic scaling
  ([Design for performance](https://create.roblox.com/docs/performance-optimization/design)). **Decision for SFM:**
  measure our own frame time (rolling average of Heartbeat dt) and pick an `FX tier` (FULL / LITE / OFF), plus an
  "Effects: Full / Lite" toggle in the Help panel next to the existing sound toggle.
- **Juice restraint:** "the more common an action, the simpler the juice"; match the tone; linear motion looks
  tasteless, ease-out for UI entrances; sine/cosine for sway and flicker; hit-stop ("hold") on impacts
  ([GameAnalytics: Squeezing more juice](https://www.gameanalytics.com/blog/squeezing-more-juice-out-of-your-game-design)).

### Shared engine: `Ambience` client module (new, owned by WORLD-AMBIENCE)
```
-- Client/Ambience.luau (sketch)
-- Server builders set tags + attributes on decor; client animates only what is near the camera.
-- Tags: "AmbSway" (attrs AmbAmp deg, AmbFreq Hz, AmbPhase), "AmbBob" (AmbAmp studs, AmbFreq),
--       "AmbSpin" (AmbAxis, AmbSpeed), "AmbPulse" (Color lerp A->B, AmbFreq), "AmbFlutter" (awnings/flags),
--       "AmbBounce" (reactive: tufts/bushes/mushrooms that squash when a player or bullet comes near)
-- Every tagged model is cached once: { parts = {...}, rest = {CFrame...}, pivot, kind, params }.
-- Update loop: 30 Hz (accumulate dt), only entries within R studs of the CAMERA (R = 140 FULL, 80 LITE, 0 OFF),
--   spatial bucket by biome index (Config.BiomeAt(z)) / plot index so the near set is found without scanning all.
-- Writes: build two arrays (parts, cframes) and call workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
--   once per tick. Colour pulses: at 10 Hz, only on <= 40 parts.
-- Budget guard: os.clock() around the tick; if > 0.35 ms for 30 ticks, halve R; if < 0.15 ms, grow back.
```
Why this shape: it is exactly the Duvall Drive pattern (one LocalScript, tags + attributes) plus the Wind Shake
pattern (distance cull, refresh cap, BulkMoveTo). WildRenderer already uses BulkMoveTo, so the team knows it.

### Catalogue

| # | Technique | Who uses it (source) | Roblox/Luau implementation for SFM | Cost & mitigation |
|---|---|---|---|---|
| A1 | **Tree/foliage sway** (sine rotation about the trunk base) | Wind Shake ([DevForum](https://devforum.roblox.com/t/1039806)); Duvall Drive animates its trees with one shared animation ([Roblox docs](https://create.roblox.com/docs/resources/the-mystery-of-duvall-drive/develop-a-moving-world)); procedural sine sway ([GameAnalytics](https://www.gameanalytics.com/blog/squeezing-more-juice-out-of-your-game-design)) | DecorExtra `V.tree/V.pine/V.palm/V.kelp/V.shroom` tag the canopy parts `AmbSway` (amp 1.5-3°, freq 0.25-0.4 Hz, phase = hash of position). Trunk stays still; canopy rotates about the trunk top. Kelp (Trench) and coral use slower 0.15 Hz, larger 5° amp ("underwater"). Add a global **gust**: every 8-14 s, amp x1.8 travelling down the lane at 60 studs/s (phase offset by z) so the whole canyon ripples. | Only within R of the camera; BulkMoveTo once per tick. Voxel trees are 2-4 parts each, so ~60 trees near camera = ~200 parts at 30 Hz: ~0.1-0.2 ms. |
| A2 | **Ambient floating particles** (pollen, spores, fireflies, snow, embers, bubbles, sparkles) | Duvall Drive: rain/fog/debris emitters in invisible volumes in a grid; Squash stretches rain ([Roblox docs](https://create.roblox.com/docs/resources/the-mystery-of-duvall-drive/develop-a-moving-world)); SFA Blizzard: snow over every lane ([allthings.how](https://allthings.how/snipe-for-animals-blizzard-and-the-frost-machine-winter-event/)) | **Camera-local emitters, not world-wide**: one invisible anchored 60x30x60 box part that follows the camera (client), holding 1-2 emitters whose look is swapped per biome (table below). In scope mode re-centre it on the scope camera's look point every 0.25 s. Particles: LightInfluence 1 for dust/snow/pollen (they take scene light), LightEmission 1 only for fireflies/embers/sparkles. Rate 4-12, Lifetime 4-8, Size 0.15-0.5, Transparency NumberSequence 1 → 0.3 → 1 (fade in/out, no pop). | 1-2 emitters total instead of one per biome. Swapping Texture/Color on biome change is a property change: do it only when the biome changes, never per frame. Total on-screen particles ≤ ~120. |
| A3 | **Day mood shift / sky life** (cloud drift, soft sun change; not full night) | Grow a Garden "Night" lasts ~10 min with moon, Blood Moon turns sky red ([Beebom](https://beebom.com/grow-a-garden-weather-events/amp)); Sol's RNG "Time" biome cycles day/night constantly ([Pro Game Guides](https://progameguides.com/roblox/all-biomes-and-weathers-in-sols-rng-and-what-they-offer-roblox/)); Fisch has a day/night cycle and starts events at its boundaries ([Fisch weather](https://vg247om.pages.dev/posts/roblox-fisch-weather-and-events)) | Readability matters more than realism in a sniping game, so **no dark night**. Client loop (1 Hz): ClockTime drifts 12.5 → 16.0 → 12.5 over 24 min (sine), Clouds.Cover 0.45-0.6, Clouds drift via workspace.GlobalWind (e.g. Vector3.new(6,0,-3)). Optional "Golden hour" every 4th cycle: ColorShift_Top warmer (FFE2B8). | Lighting writes at 1 Hz are free. Shadows move slowly so ShadowMap cost is unchanged. |
| A4 | **Weather / server events that change the world** | Grow a Garden: Rain, Thunderstorm, Frost, Meteor Shower, Aurora, Windy etc., each with a mutation ([Beebom](https://beebom.com/grow-a-garden-weather-events/amp)); Fisch: Aurora Borealis = 6x server luck ([Fisch weather](https://vg247om.pages.dev/posts/roblox-fisch-weather-and-events)); Sol's RNG: Windy/Snowy/Rainy weathers + rare biomes unlock auras ([Pro Game Guides](https://progameguides.com/roblox/all-biomes-and-weathers-in-sols-rng-and-what-they-offer-roblox/)); SFA Blizzard banner + snow on every lane ([allthings.how](https://allthings.how/snipe-for-animals-blizzard-and-the-frost-machine-winter-event/)) | **Tie weather to our existing Server Luck** (AdminService/LUCK tab + green SERVER LUCK banner): while server luck is on, clients run "Lucky Skies": golden sparkle emitter (A2 swap), Atmosphere.Color → warm FFE9A8, faint aurora Beams over the canyon (3 Beams, Texture scrolling, Transparency 0.6), clover-leaf particles on the plots. x10+ luck: add slow rainbow hue cycle on the aurora (reuse WildRenderer's rainbow cycler). Later: random free weather (Rain = +10% mutation, Snow = Frost mutation) using the same hook. | All client-side, keyed off the replicated luck attribute; 3 Beams + 1 emitter swap. |
| A5 | **Water / lava / neon surface motion** | Duvall Drive storm clouds: stacked meshes spinning at different speeds ([Roblox docs](https://create.roblox.com/docs/resources/the-mystery-of-duvall-drive/develop-a-moving-world)); Bee Swarm star flowers glow at night ([BSS Wiki](https://bee-swarm-simulator.fandom.com/wiki/Flowers)) | Lagoon path (Glass), Swamp mud pools, Lava cracks (CrackedLava/Neon), Neon City signs: tag `AmbPulse` (Color lerp between two biome colours at 0.3-0.6 Hz, random phase); Neon signs flicker (random 0.05-0.15 s off every 3-9 s, the Doors-style flicker cue, [Endsights](https://endsights.com/horror-game-design)). Water: a `Texture` with OffsetStudsU/V scrolled at 10 Hz on ≤ 10 parts. Lava: 1 ember emitter per lava pool near camera (Rate 2). | Pulses at 10 Hz on ≤ 40 parts. Textures reuse one asset id. |
| A6 | **Critters** (butterflies on the plots, birds on the canyon rim, bats in Haunted, fish in Lagoon, fireflies in Woods) | Grow a Garden "Safari Nocturnal": fireflies, owl hoots, crickets ([Beebom](https://beebom.com/grow-a-garden-weather-events/amp)); Bee Swarm bees fly from the hive ([Beebom](https://beebom.com/grow-a-garden-weather-events/amp)) | Client pool of **≤ 12 critters** (2-part voxel butterflies/birds = 2 wing parts + 1 body, wing flap = rotate ±40° at 6 Hz). Each follows a Lissajous loop around a home point (x = a·sin(ωt), y = b·sin(2ωt)), home points = plot flower beds and rim trees near the camera. Recycle the farthest critter to a new home when the camera moves. | 36 parts, one BulkMoveTo per frame (only these need 60 Hz). Hidden when FX tier = OFF. |
| A7 | **Tunnel anticipation** (glinting eyes + dust before a monster comes out) | Doors: each entity has an audio/light cue before it appears ([Endsights](https://endsights.com/horror-game-design)); "lead the eye" (section c) | WildPath is deterministic (server time), so WildRenderer knows **when** a wild will exit a tunnel. 0.6 s before exit: two small Neon eye squares (rarity colour, Legendary+: white core) blink in the tunnel's dark mouth, then a dust puff `:Emit(6)` at the opening (biome dust colour) as it steps out. This is the single best "alive + guides the eye" detail for the scope view. | Eyes: pool of 8 eye pairs; dust: one shared emitter moved to the opening, `:Emit()` only. ~0 per-frame cost. |
| A8 | **Reactive tufts / bushes / mushrooms** (squash + wobble when a player walks through or a bullet lands near) | Interactive grass: hitbox near character pushes grass, tween back ([DevForum tutorial](https://devforum.roblox.com/t/how-to-make-interactive-grass/2088712)); SkinnedGrass/BaseGrass ([DevForum](https://devforum.roblox.com/t/skinnedgrass-performant-interactive-foliage/3364812)) | Our voxel style suits **squash-and-wobble** better than bending: tag `AmbBounce` on V.tuft, V.bush, V.shroom, plot flower beds, pen fence posts. Client checks only the local character + the last bullet impact against a spatial grid (8-stud cells) every 0.1 s; a hit plays a damped spring (scale Y 0.75 → 1.08 → 1, 0.35 s) by moving parts via the Ambience BulkMoveTo list, plus 3 leaf/petal particles via `:Emit(3)`. Other players' characters also trigger (cheap: ≤ 6 characters). | Grid lookup, not Touched events (Duvall uses point-in-box tests instead of touch, which fails when players sit: [Roblox docs](https://create.roblox.com/docs/resources/the-mystery-of-duvall-drive/develop-a-moving-world)). Max 10 active springs. |
| A9 | **Shot reactions in the world** (the core verb should shake the world a little) | Hit-stop, trails that vanish on hit, particles on collision ([GameAnalytics](https://www.gameanalytics.com/blog/squeezing-more-juice-out-of-your-game-design)) | On each shot (Effects.Bullet lands): (1) impact puff in the **biome dust colour** on a miss, (2) birds on the nearest rim tree scatter (A6 critters switch to "flee" path for 2 s), (3) 2-3 leaves fall from the nearest tree (`:Emit(3)` on one shared leaf emitter), (4) nearby wilds within 10 studs do a 0.2 s flinch hop (WildRenderer: add a y-offset spring per wild; no server change). | All `:Emit()` on pooled emitters; flinch is a number added to the existing per-frame placement. |
| A10 | **Plot details that breathe**: awnings flutter, FREE chest bobs + sparkles when ready, upgrade signs nudge when affordable, leaderboard header shimmer | PS99 currency pop/fly-to-player ([DevForum](https://devforum.roblox.com/t/how-to-i-achieve-this-currency-effect-like-pet-simulator-99/3137676)); Bee Swarm/PS99-style "ready" cues | Tags: awning stripes `AmbFlutter` (alternate stripes rotate ±2° at 1.2 Hz with phase per stripe = wave), chest `AmbBob` (0.4 studs, 0.5 Hz) + 1 sparkle emitter Rate 3 enabled only when "Ready to claim!"; upgrade sign whose price button turns GREEN: one 0.25 s scale "nudge" every 6 s (only on the LOCAL player's plot). | Only the local plot + the 2 neighbours animate. |
| A11 | **Footstep dust / landing puffs** for players on the plots | Dust on land/run ([GameAnalytics](https://www.gameanalytics.com/blog/squeezing-more-juice-out-of-your-game-design)) | One emitter attached to each nearby character's HumanoidRootPart (bottom attachment), `:Emit(2)` every 0.3 s while Humanoid.MoveDirection.Magnitude > 0 and FloorMaterial ≠ Air; `:Emit(6)` on Landed state. Colour = darker plot grass (3F9E2A) on plots, biome ground colour in the lane. | Up to 6 characters; Emit only. |
| A12 | **Ambient "always something in the distance"** | Duvall Drive keeps an intriguing sound or sight in range at all times to pull players to explore ([Design dark soundscapes](https://create.roblox.com/docs/resources/the-mystery-of-duvall-drive/design-dark-soundscapes)); Beyond the Dark spot ambiences pull attention ([Sound design](https://create.roblox.com/docs/resources/beyond-the-dark/sound-design)) | For SFM: the **rare-monster beacon** (section c, VFX): Legendary+ wilds get a faint vertical light column visible from the lobby ledge, so the player always has a target "over there". | 1 Beam per active Legendary+ wild (there are few). |

### Per-biome living kit (what A1/A2/A5/A6 should look like in each of the 18 zones)
One ambient emitter preset per biome (camera-local box from A2), one idle motion, one reactive/surprise detail.
Colours are hex; Rate is FULL tier (LITE = half, OFF = 0).

| # | Biome | Ambient particle (Color, Rate, Size, LightEmission) | Idle motion | Reactive / surprise detail |
|---|---|---|---|---|
| 1 | Mossy Meadow | dandelion seeds FFFDF0, 6/s, 0.25, 0 | tree sway, butterflies (A6) | birds scatter on shot |
| 2 | Mushroom Woods | glowing spores B8FFD9, 8/s, 0.2, 1 | mushroom caps bob 0.15 studs | shroom squash + spore puff when hit/near (A8) |
| 3 | Jelly Jungle | humid motes E8FFE0, 5/s, 0.3, 0 | palms/vines sway 3° | jelly blocks wobble (scale spring) when bullet lands near |
| 4 | Slime Swamp | marsh flies 2B2B1A, 4/s, 0.12, 0 + bubbles from mud (Emit 2 every 1.5 s) | mud pools AmbPulse 6aa84f↔8fdc3a | bubble pop puff on shot |
| 5 | Candy Canyon | sprinkles (ff6fb5 / 7fd8ff / ffe066 ColorSequence), 6/s, 0.18, 0 | lollipops spin slowly (AmbSpin 20°/s) | candy canes ring (tiny "tick" sfx) when shot near |
| 6 | Dusty Dunes | blowing sand E8C47A, 10/s, 0.35, Squash 0.6, horizontal Speed 12 | cacti still; tumbleweed rolls across every 20 s | dust devil (spinning emitter) once per minute |
| 7 | Frostbite Peaks | snow FFFFFF, 12/s, 0.2, 0 | pines sway less (1°) | snow puff off pine when shot near |
| 8 | Bubble Lagoon | bubbles rising D9F6FF, 6/s, 0.3, 0.3 | coral sway, glass path shimmer (texture scroll) | fish school (6 critters) dart away from impact |
| 9 | Abyssal Trench | marine snow C8E0FF, 8/s, 0.12, 0.5 | kelp sway 5° at 0.15 Hz | angler lights blink in tunnels (A7 eyes stronger here) |
| 10 | Crystal Caverns | glints FFFFFF, 3/s, 0.4 Flipbook sparkle, 1 | crystals AmbPulse (biome palette, 0.25 Hz) | crystal chime + flash when shot near |
| 11 | Toybox Carnival | confetti (palette), 3/s, 0.25, 0 | carousel/balloons bob, flags flutter | balloon pop (part hides for 8 s, confetti Emit 8) |
| 12 | Haunted Hollow | ghost wisps E8E8F0, 3/s, 1.2, Transparency 0.7, 0.4 | lanterns flicker (A5), bats (A6) | candle blows out + bats flee on shot |
| 13 | Lava Lands | embers FF7B2E→FFE14D, 6/s, 0.15, 1, upward | lava cracks AmbPulse ff3d2e↔ffc12e | ember burst at impact |
| 14 | Blossom Bluffs | petals FFB7D5, 7/s, 0.3, 0, spin (RotSpeed) | blossom trees sway, lanterns bob | petal burst off tree on shot |
| 15 | Neon City | digital rain / motes 00F0FF + FF2BD6, 5/s, 0.15, 1 | neon signs flicker (A5) | sign glitch (Color → white 0.1 s) on shot |
| 16 | Cloud Kingdom | cloud puffs F4F8FF, 2/s, 3.0, Transparency 0.75, 0 | floating islands bob 0.5 studs | sun glint sparkle on golden props |
| 17 | Rune Ruins | rune motes FFF4B0, 3/s, 0.25, 1 | runes AmbPulse 3fd9a8↔7df9ff at 0.2 Hz | rune lights up (Neon 0.4 s) when shot near |
| 18 | Cosmic Void | stars FFFFFF + C9A6FF, 6/s, 0.12, 1 + 1 shooting star Beam every 10 s | void props AmbSpin slowly | gravity ripple: nearby props float up 1 stud then settle |

---------------------------------------------------------------------------------------------------------------

## (b) Ambient audio plan

### What the sources say
- **Base bed + spot ambiences:** a 2D omnipresent soundbed plus 3D "spot ambiences" on objects that pull attention
  as you explore; Beyond the Dark shipped 1 bed, 3 music tracks, 10 scripted events, 50 3D sounds
  ([Sound design](https://create.roblox.com/docs/resources/beyond-the-dark/sound-design)).
- **Free variety from loop lengths:** layered loops only repeat at their least common multiple (6 s + 5 s loop =
  unique for 30 s) ([Sound design](https://create.roblox.com/docs/resources/beyond-the-dark/sound-design)).
- **Ducking:** nested SoundGroups; a CompressorSoundEffect on the low-priority group sidechained to the
  high-priority group ducks ambience when important sounds play
  ([Design dark soundscapes](https://create.roblox.com/docs/resources/the-mystery-of-duvall-drive/design-dark-soundscapes)).
- **Area sound:** a Sound on a BasePart sized to an area + `SoundService.VolumetricAudio` → surround inside,
  directional outside; RollOffMinDistance 15 / RollOffMaxDistance 60 as an example
  ([Design dark soundscapes](https://create.roblox.com/docs/resources/the-mystery-of-duvall-drive/design-dark-soundscapes)).
- The newer AudioPlayer/AudioEmitter/AudioListener + Wire objects are now preferred and Sound/SoundGroup are
  "discouraged" ([Audio objects](https://create.roblox.com/docs/audio/objects)). **SFM keeps legacy `Sound`** for
  now (Effects.luau is built on it, it works, and switching is a separate refactor); new code should not depend on
  anything that blocks a later move.

### Plan
Constraint: only Roblox built-in files (the 8 in Effects.FILE) or Creator Store ids the owner pastes into
`Config.SoundIds`. Every new slot below must **work silently or with a built-in fallback** when no id is set
(Effects.resolve already handles overrides; add the new names to the SOUNDS table with a built-in fallback or
`id = nil` = skip).

Mix bus (SoundGroups under SoundService): `Master` → `Music` (0.35), `Ambience` (0.5), `SFX` (1.0), `UI` (0.8).
Compressor on `Ambience` and `Music` sidechained to `SFX` (Threshold -20 dB, Ratio 4, Attack 0.01, Release 0.3) so
shots, dice, reveals duck the bed.

Layers:
1. **Bed (2D loop, per area)**: lobby bed while on plots; biome bed while sniping (crossfade 1.2 s when the scope
   crosses a biome boundary; Effects.Ambient(b) is already called from ModeController line ~989: extend it).
2. **Sweeteners (random one-shots)**: every 4-12 s (random), a one-shot from the biome's set, random pitch ±8%,
   volume ±20%, panned via a temporary Sound on an invisible part 20-40 studs from the camera at a random angle.
   Max 1 at a time. This is what makes a bed feel alive.
3. **Spot emitters (3D, positional)**: ≤ 6 nearest from a list (FREE chest hum when ready, pen pets chatter,
   lava pools, waterfalls/lagoon, neon signs buzz, tunnel mouths "breath" for Legendary+). RollOffMin 8,
   RollOffMax 45, InverseTapered. Pool 6 Sound objects and reassign them to the nearest emitters every 0.5 s.
4. **Music stems**: lobby theme, scope/hunt layer (adds over lobby theme when in scope), rare stinger on
   Legendary+ spawn alert / catch; music Volume 0.25-0.35 max.

Budget: ≤ 2 bed loops (crossfading), ≤ 1 sweetener, ≤ 6 spot emitters, ≤ 2 music = **≤ 11 ambient voices** on top
of SFX. Effects already caps voices (voicesPlaying()); keep ambience in its own cap.

### Named sound slots (add to Effects SOUNDS + README "Sounds"; owner fills Config.SoundIds)
Search terms are for the Creator Store **Audio** tab (use Roblox-uploaded / "Roblox" creator results where
possible; they are free and licensed).

| Slot | Kind | Built-in fallback | Creator Store search terms |
|---|---|---|---|
| amb_lobby | bed loop | amb_wind pitch 0.8 vol 0.06 | "meadow ambience", "countryside birds loop", "summer day ambience" |
| amb_meadow | bed loop | amb_wind 0.75 | "forest birds ambience", "spring meadow" |
| amb_woods | bed loop | amb_wind 0.6 | "mystical forest ambience", "enchanted forest loop" |
| amb_jungle | bed loop | amb_water 0.9 low | "jungle ambience", "rainforest loop" |
| amb_swamp | bed loop | amb_water 0.8 | "swamp ambience frogs", "bog night" |
| amb_candy | bed loop | (none) | "whimsical ambience", "music box ambience" |
| amb_desert | bed loop | amb_wind 0.95 | "desert wind loop", "sandstorm light" |
| amb_snow | bed loop | amb_wind 1.15 | "arctic wind loop", "snowstorm ambience" |
| amb_lagoon | bed loop | amb_water 1.0 | "beach waves loop", "tropical shore ambience" |
| amb_deep | bed loop | amb_water 0.6 | "underwater ambience", "deep sea drone" |
| amb_cave | bed loop | amb_wind 0.55 | "cave ambience drips", "crystal cave" |
| amb_carnival | bed loop | (none) | "carnival ambience", "fairground distant" |
| amb_haunt | bed loop | amb_wind 0.6 | "haunted forest ambience", "spooky wind loop" |
| amb_lava | bed loop | amb_wind 0.5 | "lava ambience", "volcano rumble loop" |
| amb_blossom | bed loop | amb_wind 1.05 | "japanese garden ambience", "zen garden wind chimes" |
| amb_city | bed loop | (none) | "cyberpunk city ambience", "neon hum loop" |
| amb_sky | bed loop | amb_wind 1.2 | "high altitude wind", "heavenly ambience" |
| amb_ruins | bed loop | amb_wind 0.7 | "ancient temple ambience", "ruins wind" |
| amb_void | bed loop | (none) | "space ambience drone", "cosmic ambience" |
| sw_bird | sweetener set | hover tick pitch 2.2 | "bird chirp", "songbird" (upload 2-3) |
| sw_frog / sw_owl / sw_bat | sweetener | (none) | "frog croak", "owl hoot", "bat squeak" |
| sw_chime / sw_drip / sw_bubble | sweetener | click pitch 2 / splash pitch 1.6 | "wind chime single", "water drip cave", "bubble pop" |
| sw_ember / sw_crackle / sw_zap | sweetener | (none) | "fire crackle", "electric buzz short" |
| sw_whoosh_far / sw_star | sweetener | hop pitch 0.6 | "distant whoosh", "magic shimmer" |
| spot_chest_ready | 3D loop | (none) | "magic sparkle loop", "treasure shimmer" |
| spot_lava / spot_water / spot_neon | 3D loop | amb_wind/amb_water | "lava bubbling", "stream loop", "neon buzz" |
| spot_tunnel_breath | 3D one-shot | thud pitch 0.5 | "monster breath", "creature growl low" |
| tunnel_peek | 3D one-shot (A7) | rustle pitch 0.8 | "creature rustle", "bush rustle" |
| critter_flee | one-shot (A9) | hop pitch 1.8 | "birds flying away", "wings flap" |
| bounce_soft | one-shot (A8) | thud pitch 1.4 vol 0.2 | "boing soft", "jelly wobble" |
| weather_lucky | 2D loop (A4) | (none) | "magical aura loop", "lucky sparkle ambience" |
| music_lobby | music loop | (none) | "happy adventure loop", "simulator game music" |
| music_hunt | music layer | (none) | "tense adventure loop", "hunting music" |
| stinger_rare | music one-shot | announce | "epic reveal stinger", "legendary item fanfare" |

---------------------------------------------------------------------------------------------------------------

## (c) Pixar colour principles → application plan for THIS game

### Principles (with sources)
1. **Colour follows emotion/intensity; one plan for the whole film (the colour script).** Lasseter on Eggleston's
   Toy Story pastels: "I could see how the colors got more intense when the emotions were more intense"; somber
   moments were very muted; Pixar made a colour script for every film after that
   ([MoMA audio, Pixar: 20 Years](https://www.moma.org/audio/playlist/192/2581)). Eggleston: "A Color Script is a
   shorthand version of the film that covers the emotions of the film in color and light", tracking global shifts
   in "color and lighting and contrast" ([AWN](https://www.awn.com/animationworld/ralph-eggleston-talks-inside-out)).
   Up's script: saturated opening, colour drains after Ellie, returns with adventure; adventure bright, danger dark
   ([/Film on Lou Romano](https://www.slashfilm.com/503975/cool-stuff-lou-romanos-color-script-for-pixars-up/));
   Romano: the colour script is "part inspiration and part continuity" around "tent-pole" images
   ([Thunderchunky](https://www.thunderchunky.co.uk/articles/pixar-colour-and-tent-poles-with-lou-romano/)).
   → **For SFM:** our "film" is the gameplay loop. Write a game colour script (below): calm lobby → focused scope →
   peak at the catch/dice/egg → calm again. Intensity (saturation + contrast + bloom) rises only at the peaks.
2. **Withhold a colour, then spend it.** WALL-E's designers avoided green entirely so the first plant hits hard
   (Danielle Feinberg, [TED Ideas](https://www.ted.com/ideas/how-color-helps-a-movie-tell-its-story/amp/)).
   → Reserve the **rainbow/hue-cycling** and **pure white glow** for Secret+ catches and the hatch. Reserve
   **gold** for luck/premium. Never use them on ordinary UI chrome or decor.
3. **Reduce contrast with distance ("murk") and let light fall off away from the subject.** Finding Nemo's "murk"
   light lowers contrast on far objects; Brave lets light fall off outside a small area around the characters
   (Feinberg, [Business Insider](https://www.businessinsider.in/4-genius-ways-pixar-uses-lighting-to-tell-breathtaking-stories/articleshow/50114232.cms)).
   Classic lighting: unimportant areas fall into shadow so they don't distract; contrast separates the figure from
   the ground; warm light reads as safe/good, cold blue as danger (Blain Brown, *Cinematography: Theory and
   Practice*, ["Lighting as Storytelling"](https://booksite.elsevier.com/samplechapters/9780240805009/9780240805009.PDF)).
   → Atmospheric perspective down the lane; darker canyon walls; lit monsters.
4. **Colour cues character.** Toy Story 3 gives Lotso a yellow-green tint as a hint; The Incredibles' office is
   dull grey for depression (Feinberg, [TED Ideas](https://www.ted.com/ideas/how-color-helps-a-movie-tell-its-story/amp/)).
   → Rarity has one fixed colour language across world, UI and VFX.
5. **Value first; the important thing must be the highest-contrast thing; if everything shouts nothing is heard.**
   Desaturate a screenshot to check values; key gameplay elements should be the brightest/highest-contrast areas;
   "Too much contrast in too many places is equally confusing"
   ([Reducing visual confusion](https://icewyrmgames.github.io/research/reducing-visual-confusion-in-your-game)).
   → Grayscale test on every render (renderer can output a grey copy).
6. **Colour scripts set the tone per scene** ([StudioBinder](https://www.studiobinder.com/blog/what-is-a-color-script-definition/)).
   → Per-biome grade table below.

### SFM colour script (the loop, as "scenes")
| Beat | Mood | Saturation (CC.Saturation) | Contrast | Bloom Intensity | Key colour |
|---|---|---|---|---|---|
| Lobby / plots | calm, safe, warm | 0.00 | 0.05 | 0.15 | warm sunlight FFF4E0, greens |
| Scope idle (dolly down lane) | focus, curiosity | biome grade (table) | 0.08 | 0.2 | biome colour, cool haze far |
| Target acquired (crosshair on a wild) | tension | +0.05 on top | 0.12 | 0.2 | red crosshair FF3B4A, target rim |
| Shot / hit | impact | flash +0.15 for 0.12 s | 0.2 | 0.6 spike | warm white FFF4C2 |
| Catch cinematic / dice | excitement | +0.10 | 0.12 | 0.35 | rarity colour |
| Egg hatch reveal (Legendary+) | peak | +0.2, everything else dims (Brightness -0.1 on world, see VFX) | 0.15 | 0.5 | rarity colour; rainbow only Secret+ |
| Back to plot | relief | return to lobby over 1.0 s | | | |

Implement as a client `Grade` module (COLOR/LIGHTING): one ColorCorrectionEffect + Bloom + Atmosphere owned by the
client (server Atmosphere.luau keeps creating the base; client tweens properties, never creates/destroys at
runtime). `Grade.Set(beatName, biome?)` tweens over 0.4-1.0 s (Sine Out). Changes to Lighting from a LocalScript
only affect that player.

### Lobby / plots
Today everything is the same bright green value (v9f_overhead.png). Fix with **value steps, not new hues**
(keep the SFA reference look):
- **Plot ground** (the stage): keep the bright brand green 4CE01C-ish (HSV ~103°, 85-88%, 85-88%).
- **Canyon terraces around the plots** (background): each tier upward / farther away shifts toward the sky:
  tier k colour = plotGreen:Lerp(Color3.fromHex("9fc9a8"), 0.07·k), and value -3%·k. Dirt faces: from 8A5A35
  toward 7a6a60 by 0.06·k. Result: the plot row is the most saturated area in the overhead shot.
- **Trees on terraces**: canopy S -10% vs. the plot trees.
- **Interactive props pop by complement and value**: red/white and green/white awnings, gold chest, wooden signs
  with green/red price buttons are already the high-contrast items: keep the floor around them clean.
  Affordable upgrade sign: price button 2FD64A (HSV 130°, 78%, 84%) + white text + a 1.5-stud soft white glow
  (SurfaceLight Brightness 0.6, Range 6, Color FFF6D8) on the local plot only. Unaffordable: C8343F at V 70%
  (not 100%), so "can buy" is the brightest button on the plot.
- **Player billboard** cash/s text 8DFF5A with dark stroke already reads; keep.
- **Warm key light on the plots, cool shadows**: Lighting.ColorShift_Top FFF1DC, OutdoorAmbient 8c96a8 (slightly
  blue) instead of neutral 8c8c91, so shadow sides of props read cool and lit tops warm (Pixar warm/cool split).

### Lane biomes and depth
- **Atmospheric perspective toward the far zones.** Atmosphere (client-tuned in lobby view): Density 0.22-0.26,
  Offset 0.25, Haze 1.2, Color C9DFF5, Decay 9CB8E0, Glare 0.15. The Atmosphere doc: Density 0-0.35 typical,
  higher Density hides distant objects; low Offset blends far objects into the sky; `StartDistance` (low hundreds
  of studs) keeps the foreground crisp ([Atmospheric effects](https://create.roblox.com/docs/environment/atmosphere)).
  Use **StartDistance 120** so the first 1-2 biomes stay clear and the far 16 melt toward the sky; this gives the
  lane real depth (v8w_scope0.png currently reads almost flat). In **scope** mode the camera dollies near the target,
  so the target stays crisp; set StartDistance 60 and Density 0.3 there so biomes **behind** the target fade (Brave
  "falloff around the subject").
- **Lane floor vs. monsters (figure-ground).** Lane floor value/saturation down a step: in each biome, floor =
  biome ground with S ×0.85 and V ×0.9 (Decor `look().topCol`). Walls (dirt) V 40-55%. Monsters keep full
  saturation (S ≥ 70%, V ≥ 80%) and get a **soft rim**: one Highlight on the targeted wild only (OutlineColor
  1B2034 navy at OutlineTransparency 0.35, FillTransparency 1, DepthMode Occluded). Move the one Highlight by
  changing `Adornee` (property change is cheap; adding/removing Highlights can rebuild geometry; first highlight
  costs up to ~1 ms GPU on mobile: [Highlighting objects](https://create.roblox.com/docs/effects/highlighting)).
  Green species on green floors: MonsterBuilder should push any species colour within 25° hue and 15% value of its
  biome floor up by +12% V and add a dark belly/feet band so the silhouette separates.
- **Tunnel mouths** are already black frames around the monsters (good Pixar framing). Keep them the darkest value
  in the lane; never light the inside except for A7 eyes.
- **Per-biome grade** (client Grade, blended by scope camera z; tween 0.8 s on crossing):

| # | Biome | CC.TintColor | CC.Saturation | CC.Contrast | Atmosphere.Color | Bloom |
|---|---|---|---|---|---|---|
| 1 | Mossy Meadow | FFF8EC | 0.05 | 0.05 | C7E0FA | 0.15 |
| 2 | Mushroom Woods | F4FFF0 | 0.00 | 0.08 | B8D9C2 | 0.2 |
| 3 | Jelly Jungle | F0FFF4 | 0.08 | 0.06 | A8E0C8 | 0.2 |
| 4 | Slime Swamp | EEF5DC | -0.05 | 0.08 | 9DB38A | 0.15 |
| 5 | Candy Canyon | FFF0F6 | 0.08 | 0.04 | FFD6EC | 0.2 |
| 6 | Dusty Dunes | FFF1DC | 0.00 | 0.10 | F2DCA8 | 0.15 |
| 7 | Frostbite Peaks | EAF4FF | -0.10 | 0.06 | DCEBFF | 0.2 |
| 8 | Bubble Lagoon | EAFBFF | 0.06 | 0.05 | A8E6F5 | 0.2 |
| 9 | Abyssal Trench | C8DCFF | -0.05 | 0.10 | 1A3D66 (Density +0.1) | 0.3 |
| 10 | Crystal Caverns | EDE6FF | 0.06 | 0.08 | 6C5A99 | 0.35 |
| 11 | Toybox Carnival | FFF4E6 | 0.10 | 0.06 | FFE6C2 | 0.2 |
| 12 | Haunted Hollow | D8E0FF | -0.25 | 0.12 | 4A5A4A | 0.25 |
| 13 | Lava Lands | FFE2CC | 0.05 | 0.12 | 7A3A28 | 0.35 |
| 14 | Blossom Bluffs | FFF0F4 | 0.05 | 0.04 | FFE0EA | 0.2 |
| 15 | Neon City | E6E0FF | 0.10 | 0.10 | 2C2A45 | 0.5 (Threshold 1.2) |
| 16 | Cloud Kingdom | FFFBEF | -0.05 | 0.03 | FFF4D6 | 0.2 |
| 17 | Rune Ruins | F4F0E0 | -0.08 | 0.08 | B8AD8A | 0.25 |
| 18 | Cosmic Void | E0D6FF | 0.10 | 0.10 | 26124D | 0.5 (Threshold 1.2) |

Rule: dark biomes (9, 12, 13, 15, 18) are where rare monsters glow brightest; desaturated biomes (7, 12, 17)
make saturated monsters pop. Never grade so hard that a rarity colour changes name (check Epic purple stays
purple in Haunted).

### Focal accents on monsters / rare ones (rarity light ladder)
"Withhold then spend": the higher the rarity, the more light and colour it is allowed to emit. Index = Config.Rarities.

| Rarity | Model | World VFX (wild, in lane) | Light | Visible from lobby? |
|---|---|---|---|---|
| Common-Uncommon (1-2) | plain studs | none | none | no |
| Rare (3) | plain | none | none | no |
| Epic (4) | eyes Neon | 2 sparkles/s, rarity colour, LightEmission 0.5 | none | no |
| Legendary (5) | eyes Neon + 1 accent Neon | sparkles 4/s (no ground aura disc: the user removed it in v9b) | PointLight Range 8, Brightness 1, rarity colour | thin Beam column (A12), Transparency 0.75 |
| Mythic-Secret (6-7) | + glow parts | sparkles 6/s + slow rising motes | PointLight Range 10 | Beam column 0.6, server spawn alert |
| Ancient-Ethereal (8-10) | + emissive pattern | 2 emitters (sparkle + motes) | Range 12, Brightness 1.5 | column 0.5 + pulse |
| Cosmic-Eternal (11-12) | rainbow/hue-cycle (WildRenderer cycler) | 2 emitters + orbiting Beam ring | Range 14 | column 0.4 + rainbow, music stinger |

Cap: lights + emitters only on wilds within BUILD_DIST and at most 6 rare VFX sets alive at once (pool them).

### UI hierarchy
Principle: **one brightest thing per screen**, and it is the thing to press or to look at.
- **Chrome is calm:** panel bodies navy 1B2034 / 10131F (S ≤ 35%, V ≤ 25%), headers can be saturated (purple
  8A3CFF is fine) because they are thin. Card backgrounds at **S 30-45%, V 85-92%** (tinted), price/CTA buttons at
  **S 70-80%, V 80-90%** with a 2-3 px darker stroke and a top shine. In v9_shop_desktop_1.png the cards
  are as saturated as their buttons (green on green), so the price buttons don't stand out: drop card S to ~40%
  (e.g. green card 9fe39a → b9ecb4 tint with sunburst at 0.85 transparency).
- **Colour meanings (never mix):** green 2FD64A = buy/affordable/money; red C8343F = can't/close/danger;
  Robux price = green button with Robux icon (keep); gold FFC21A = premium/luck/Lucky Snipe; blue 3AA0FF = info
  badge ("Good Value"); rainbow gradient = only "Most Value" badge and Secret+ items.
- **HUD while sniping:** the brightest/most saturated HUD element must be the crosshair (HudRed FF3B4A) and the
  target's rarity word; range/cash text sit at V 90% with strokes but no glow. Dim non-essential HUD to 70% opacity
  while scoped (Hud: tween GroupTransparency 0 → 0.3 on scope in).
- **Notifications:** warm (gold/green) = reward, cool (blue/cyan) = info, red only for errors. SERVER LUCK banner
  green with gold multiplier text.
- **Grayscale test** each panel render: the CTA must still be the lightest-or-darkest high-contrast block.

### VFX colour language
- **Warm hits, cool ambience:** hit flash FFF4C2 → rarity colour; muzzle flash FFD27A; miss puff = biome dust colour
  at LightEmission 0; ambient particles LightInfluence 1, Transparency ≥ 0.3, never additive white except
  fireflies/embers/stars.
- **Rarity colour = VFX colour** everywhere: tracer tint (Effects.Bullet colour arg), dice glow, egg crack light,
  card frame, catch confetti. Use Config.Rarities[r].color; Cosmic/Eternal use color→color2 ColorSequence.
- **Dimming the world at the reveal** (Brave falloff): during the egg hatch reveal for Legendary+, tween
  CC.Brightness -0.08 and CC.Saturation -0.2 on the world for 1.2 s while the monster gets a PointLight + rim;
  restore after the card. Commons: no dim (restraint).
- **Bloom budget:** only Neon/emissive parts above Threshold should bloom; keep global Bloom ≤ 0.35 except
  Neon City / Void / reveal peaks.

---------------------------------------------------------------------------------------------------------------

## (d) Prioritized implementation backlog (work packages)

Priorities: **P0** = biggest visible win per hour, **P1** = next, **P2** = polish. Packages are independent;
file ownership avoids two agents editing the same file. Shared rule for all: everything visual is client-side,
pooled, behind the FX tier (FULL/LITE/OFF), and checked with the renderer (research/renderer) + a grayscale render.

### Global performance budget (whole game, phone target 30+ FPS, PC 60)
- New client parts total ≤ 400 (Ambience critters, eyes, beacons, emitter hosts). New server parts ≤ 150 (tags only
  on existing decor preferred).
- Active ParticleEmitters ≤ 24 at once (FULL), ≤ 10 (LITE); sum of Rate ≤ 80/s (FULL), ≤ 30/s (LITE); on-screen
  particles ≤ 250.
- Lights added ≤ 10 PointLights/SurfaceLights at once, Shadows = false on all.
- Highlights: 1 (targeted wild) + 1 (catch/reveal).
- Per-frame Lua for all new systems ≤ 0.8 ms on a mid phone (sum of package budgets below); every loop measures
  itself with os.clock() and self-throttles.

### WP1 WORLD-AMBIENCE (environment animation + particles + reactive details) — P0
Owns: **new** `Client/Ambience.luau` (+ `Client/Critters.luau` if split); server tagging edits in
`Server/DecorExtra.luau` (V.* builders: add CollectionService tags + attributes only) and `Server/Decor.luau`
(tunnel opening attachments, rim tree tags) and `Server/PlotService.luau` (awnings, chest, signs, fences: tags only).
Hook to WildRenderer only through a tiny API WildRenderer exposes (`WildRenderer.OnTunnelExit(cb)`,
`WildRenderer.Flinch(id, amount)`) — coordinate with WP5 who owns WildRenderer.
Tasks (in order):
1. Ambience engine (tags, 30 Hz loop, camera radius, BulkMoveTo, self-throttle, FX tier). P0
2. A1 sway on trees/pines/palms/kelp/shrooms + travelling gust. P0
3. A2 camera-local ambient emitter with the 18-biome preset table + lobby preset (pollen FFFDF0 4/s). P0
4. A10 plot details (awning flutter, chest bob + sparkle when ready, affordable-sign nudge on the local plot). P0
5. A7 tunnel eyes + exit dust puff. P0
6. A8 reactive squash (tufts, bushes, shrooms, fence posts) for characters and bullet impacts. P1
7. A6 critters pool (butterflies on plots, birds on rim, fish/bats per biome) + flee on shot (A9). P1
8. A5 pulses/flicker/texture scroll (lava, neon, crystal, runes, lagoon). P1
9. A4 Lucky Skies when server luck is active (reads the existing luck attribute/banner state). P1
10. A11 footstep dust. P2
Budget: ≤ 0.35 ms/frame, ≤ 250 client parts, ≤ 6 emitters (2 camera-local + pools for Emit bursts), ≤ 12 critters.
Done when: overhead + scope renders show motion frames (render 3 frames 0.3 s apart), FPS unchanged in Studio
microprofiler with 6 players, OFF tier = zero cost.

### WP2 AUDIO — P0 (beds) / P1 (sweeteners, spots, music)
Owns: `Client/Effects.luau` (sound bank, Ambient(), new `Effects.Sweeteners`, `Effects.Spot*`, SoundGroups +
compressor), `Shared/Config.luau` **only** the `Config.SoundIds` comment block listing new slot names, README
"Sounds" section.
Tasks: SoundGroup bus + sidechain ducking (P0); per-biome bed slots with built-in fallbacks and 1.2 s crossfade,
lobby bed (P0); random sweeteners every 4-12 s, positioned around the camera (P1); 6-voice pooled spot emitters
(chest, lava, water, neon, tunnel breath) (P1); music_lobby/music_hunt layering + stinger_rare (P1); hooks for
WP1 one-shots (`critter_flee`, `bounce_soft`, `tunnel_peek`) (P1).
Budget: ≤ 11 ambient voices, ≤ 0.05 ms/frame (timers, no per-frame work except crossfade tween), no new
server code. Every new slot silent-safe without an id.

### WP3 COLOR/LIGHTING — P0
Owns: `Server/Atmosphere.luau` (base values), **new** `Client/Grade.luau` (beats + per-biome grade +
reveal dim), colour constants in `Server/Decor.luau` `look()` / terrace tiers (floor S×0.85 V×0.9, terrace lerp)
and `Shared/MonsterBuilder.luau` colour separation rule (coordinate with the monster/Meshy agent: only the colour
helper, not the model code).
Tasks: atmospheric perspective (Density/Offset/StartDistance per mode) (P0); lobby warm/cool split (ColorShift,
OutdoorAmbient) (P0); lane floor/wall value step + terrace tiers (P0); per-biome grade table, blended by scope
camera z (P1); beat grades (target/shot/catch/reveal) called from ModeController/Cinematic/EggShow via
`Grade.Beat(name)` (P1); single targeted-wild Highlight (P1, with WP5 for the target id); rare light ladder lights
+ lobby beacon Beams (P1, coordinate with WP1 pools); grayscale check script in research/renderer (P2).
Budget: 1 CC + 1 Bloom + 1 Atmosphere + 1 SunRays (no new post effects; DepthOfField only on FULL tier in scope,
FarIntensity 0.15, InFocusRadius 40: optional P2); ≤ 0.05 ms/frame; ≤ 10 lights.

### WP4 UI/HUD polish — P1
Owns: `Client/UI/Theme.luau` (colour roles: add `Theme.Role.Buy/Cant/Premium/Info/Rainbow`, card tint helper,
`Theme.Press/Hover` with UIScale), `Client/UI/Hud.luau`, `Client/UI/Widgets.luau`, `Client/UI/PanelShop.luau`,
`Client/UI/ShopArt.luau`, `Client/UI/Popups.luau`, `Client/UI/Card.luau`.
Tasks: card backgrounds desaturated to S 30-45% with saturated CTA buttons (shop, robux, upgrades) (P1); hover =
UIScale 1 → 1.05 (0.12 s Quad Out), press = 0.94 (0.06 s) → 1 (0.18 s Back Out), AnchorPoint 0.5,0.5 (pattern from
[DevForum button thread](https://devforum.roblox.com/t/how-do-i-get-these-silky-smooth-button-animations/2917473))
(P1); number pops: cash counter rolls up over 0.4 s with a 1.15 scale pop, "+$" floaters rise 40 px and fade
(PS99-style, [DevForum](https://devforum.roblox.com/t/how-to-i-achieve-this-currency-effect-like-pet-simulator-99/3137676)),
pooled TextLabels (≤ 12) (P1); HUD dims to 70% while scoped, crosshair stays full (P1); notification colour rules
(P2); grayscale check of each panel render (P2).
Budget: no per-frame loops except one shared 30 Hz UI clock; ≤ 20 concurrent tweens; pooled floaters.

### WP5 GAMEPLAY feel (feedback/juice on the core loop) — P1
Owns: `Client/ModeController.luau`, `Client/WildRenderer.luau`, `Client/Cinematic.luau`, `Client/EggShow.luau`,
`Client/UI/Dice.luau`, effect visuals in `Client/Effects.luau` **below the sound bank** (Tracer/Bullet/Flash/Burst
only; WP2 owns the sound section; merge carefully or split Effects into Effects + EffectsVFX first).
Tasks: hit-stop 0.06 s (TimeScale-free: hold camera + freeze the wild's placement) on hit (P1); tracer/flash in
rarity colour, warm hit flash, biome-coloured miss puff (P1); wild flinch hop + `OnTunnelExit` hooks for WP1 (P1);
targeted-wild id → WP3 Highlight (P1); camera kick on shot (0.4° up, 0.12 s spring back) and small screen shake on
Legendary+ hit only (P1); reveal dim + rarity light ladder at the hatch (with WP3 Grade) (P2); rare beacon
columns for Legendary+ wilds (with WP1) (P2).
Budget: ≤ 0.2 ms/frame added to WildRenderer; all bursts via Emit on pooled emitters; ≤ 6 rare VFX sets alive.

### Order of work / dependencies
1. In parallel: WP1 tasks 1-3, WP2 bus + beds, WP3 atmosphere + value steps, WP4 Theme roles.
2. Then: WP5 hooks (OnTunnelExit, Flinch, target id) → WP1 tasks 5-7 and WP3 Highlight consume them.
3. Integration (lead agent): one FX tier source of truth (`Client/FxTier.luau`, tiny module: frame-time average →
   FULL/LITE/OFF + Help-panel toggle) that every package reads; final renders: overhead, scope at biomes 1/9/12/15/18,
   shop, hatch; grayscale copies; Studio microprofiler capture.

---------------------------------------------------------------------------------------------------------------

## Sources
Roblox docs and DevForum
- Develop a moving world (Mystery of Duvall Drive): https://create.roblox.com/docs/resources/the-mystery-of-duvall-drive/develop-a-moving-world
- Design dark soundscapes (Duvall Drive): https://create.roblox.com/docs/resources/the-mystery-of-duvall-drive/design-dark-soundscapes
- Sound design (Beyond the Dark): https://create.roblox.com/docs/resources/beyond-the-dark/sound-design
- Audio objects: https://create.roblox.com/docs/audio/objects
- Particle emitters: https://create.roblox.com/docs/effects/particle-emitters
- Atmospheric effects: https://create.roblox.com/docs/environment/atmosphere
- Highlighting objects: https://create.roblox.com/docs/effects/highlighting
- Design for performance: https://create.roblox.com/docs/performance-optimization/design
- Improve performance: https://create.roblox.com/docs/performance-optimization/improve
- Wind Shake (high-performance foliage wind): https://devforum.roblox.com/t/1039806
- How to make interactive grass: https://devforum.roblox.com/t/how-to-make-interactive-grass/2088712
- SkinnedGrass, performant interactive foliage: https://devforum.roblox.com/t/skinnedgrass-performant-interactive-foliage/3364812
- Optimize VFX at low graphics: https://devforum.roblox.com/t/how-to-optimize-vfx-and-retain-quality-at-low-graphics/2804870
- PS99 currency effect: https://devforum.roblox.com/t/how-to-i-achieve-this-currency-effect-like-pet-simulator-99/3137676
- Smooth button animations: https://devforum.roblox.com/t/how-do-i-get-these-silky-smooth-button-animations/2917473

Roblox games
- Grow a Garden weather events: https://beebom.com/grow-a-garden-weather-events/amp
- Fisch weather and events: https://vg247om.pages.dev/posts/roblox-fisch-weather-and-events
- Sol's RNG biomes and weathers: https://progameguides.com/roblox/all-biomes-and-weathers-in-sols-rng-and-what-they-offer-roblox/
- Snipe For Animals Blizzard event: https://allthings.how/snipe-for-animals-blizzard-and-the-frost-machine-winter-event/
- Doors horror design: https://endsights.com/horror-game-design
- Bee Swarm Simulator flowers: https://bee-swarm-simulator.fandom.com/wiki/Flowers

Colour / Pixar / game feel
- MoMA audio, Pixar: 20 Years of Animation (Eggleston colour scripts, Lasseter quote): https://www.moma.org/audio/playlist/192/2581
- Ralph Eggleston talks Inside Out (AWN): https://www.awn.com/animationworld/ralph-eggleston-talks-inside-out
- How color helps a movie tell its story (Danielle Feinberg, TED Ideas): https://www.ted.com/ideas/how-color-helps-a-movie-tell-its-story/amp/
- 4 ways Pixar uses lighting (Feinberg; Nemo murk, Brave falloff): https://www.businessinsider.in/4-genius-ways-pixar-uses-lighting-to-tell-breathtaking-stories/articleshow/50114232.cms
- Lou Romano's colour script for Up (/Film): https://www.slashfilm.com/503975/cool-stuff-lou-romanos-color-script-for-pixars-up/
- Pixar colour and tent poles with Lou Romano: https://www.thunderchunky.co.uk/articles/pixar-colour-and-tent-poles-with-lou-romano/
- What is a color script (StudioBinder): https://www.studiobinder.com/blog/what-is-a-color-script-definition/
- Blain Brown, Lighting as Storytelling (sample chapter): https://booksite.elsevier.com/samplechapters/9780240805009/9780240805009.PDF
- Reducing visual confusion in your game: https://icewyrmgames.github.io/research/reducing-visual-confusion-in-your-game
- Squeezing more juice out of your game design (GameAnalytics): https://www.gameanalytics.com/blog/squeezing-more-juice-out-of-your-game-design

Notes on evidence: the per-biome kits, the colour values and the budgets are design proposals derived from these
principles and from this codebase, not values published by the games above. Sharon Calahan's SIGGRAPH '96
"Storytelling through Lighting" course notes (Pixel Cinematography) were found but not readable online, so the
lighting principles cite Feinberg/Brown instead. Pages of other games (Adopt Me, Blox Fruits, Dress to Impress, PS99
world ambience) gave no technical detail worth citing and were left out.
