# Meshy guns, dummies and exclusive eggs

Prompts for the 21 blasters, the 23 training dummies and the 2 exclusive eggs, in the same toy style as the monsters
(`MESHY_HEROES.md`). Importing: README, "3D gun and dummy meshes".

```
tools/meshy_batch.sh --list tools/meshy_guns.tsv --dry-run     # plan + estimate, spends nothing
tools/meshy_batch.sh --list tools/meshy_guns.tsv --only 2,18   # some ids
tools/meshy_batch.sh --list tools/meshy_dummies.tsv
tools/meshy_batch.sh --list tools/meshy_eggs.tsv
```

The lists in `tools/` are what the script sends; the tables below are copies, so change both. The sent prompt is
description + ", " + style suffix. Every one stays under Meshy's 600 characters, also when the CLI has no
`--negative-prompt` flag and the script adds a short "Avoid: ..." line.

Settings are the same as for the monsters: text-to-3d preview -> refine (PBR, 2K) -> remesh to triangles -> GLB + FBX.

## Guns (3000-5000 triangles)

Reject a preview when:
- it looks like a real firearm. It must read as a fantasy toy at first sight.
- a hand, stand or lettering is part of the model, or it is more than one object.
- it is not clearly longer than tall. The game fits the LENGTH to the current gun, so a stubby model comes out huge.
- the pistol grip is not at the bottom, about two thirds back. That is where the hand closes.

Style suffix:

> fantasy toy blaster, collectible pet game style, toy-like rounded chunky proportions, clean hand-painted solid colors, simple color blocking, bright and playful, clearly a toy, single object, full side view, barrel pointing left, no hands, no base, no background, low poly stylized game asset

Negative prompt:

> realistic firearm, military weapon, real gun, photorealistic, scary, gore, blood, hands, arms, person, character holding it, thin fragile parts, tiny noisy details, text, logo, letters, numbers, watermark, base, stand, ground plane, background scene, multiple objects, loose bullets, cropped, cut off

| # | File name | Colour | Tris | Description (the style suffix is added after it) |
|---|---|---|---|---|
| 1 | `Pip_Popper` | `#3aa0ff` | 3000 | a tiny round bubble-popping hand blaster, sky blue (#3aa0ff) body with white trim, one big clear bubble dome on top full of little balls, a short wide cork-stopped barrel, a fat rounded grip |
| 2 | `Goo_Slinger` | `#8fdc3a` | 3000 | a stubby slime blaster, lime green (#8fdc3a) body, a fat see-through drum filled with bubbling goo, green slime dripping from the wide barrel, a brown wooden grip |
| 3 | `Boomblob` | `#ff8a3a` | 3500 | a double-barrel jelly blob blaster, orange (#ff8a3a) body with cream trim, two fat round barrels like trumpet bells, an orange jelly blob sitting on top, a chunky wooden stock and pump |
| 4 | `Hayloader` | `#d9a066` | 3500 | a farm hay launcher blaster, straw tan (#d9a066) body wrapped in rope, a small hay bale loaded on top, a wide funnel barrel with straw sticking out, a red barn-wood stock |
| 5 | `Clawshot` | `#5bd85b` | 3500 | a monster paw blaster, bright green (#5bd85b) furry-looking smooth body, the muzzle is a big round paw with three cream claws, darker green stripes, a chunky cream stock |
| 6 | `Thornscope` | `#3f8f3a` | 4000 | a long plant blaster, leaf green (#3f8f3a) body made of thick curled vines, big rounded thorns along the barrel, a pink rose at the muzzle, a flower-shaped scope on top, a chunky stock |
| 7 | `Spinecracker` | `#c4e538` | 4000 | a long cactus-spine blaster, yellow-green (#c4e538) body, a row of rounded cream spikes along the top, a barrel of stacked round vertebra rings, a big round scope, a chunky dark stock |
| 8 | `Tuskhorn` | `#f2e6c9` | 4000 | a long tusk blaster, ivory cream (#f2e6c9) body with brown leather wraps, two thick curved tusks framing the muzzle, a horn-shaped barrel, a round brass scope, a chunky brown stock |
| 9 | `Tidal_Bubbler` | `#5ee0ff` | 4000 | a long ocean bubble blaster, aqua blue (#5ee0ff) body with white wave shapes, a glass water tank with bubbles, a seashell muzzle, a coral scope on top, a fish-tail stock |
| 10 | `Frostbite_Fang` | `#9fd8ff` | 4000 | a long ice fang blaster, pale ice blue (#9fd8ff) body with white frosting snow on top, chunky ice crystals along the barrel, a muzzle like an open mouth with two big fangs, a round scope, a chunky stock |
| 11 | `Thunderpuff` | `#ffe14d` | 4000 | a long storm cloud blaster, yellow (#ffe14d) body, a fluffy white cloud wrapped around the middle, a big lightning bolt on each side, a coil-ring barrel with a round spark ball tip, a round scope |
| 12 | `Toxic_Stinger` | `#39ff6a` | 4500 | a long wasp blaster, toxic green (#39ff6a) and black striped body, a thick rounded stinger at the muzzle, a glowing green venom tank, two short stubby wings at the back, a round bug-eye scope |
| 13 | `Hexwisp` | `#a64dff` | 4500 | a long witch magic blaster, violet (#a64dff) body with gold trim, a purple ghost flame curling around the barrel, a small witch hat on the round crystal scope, a glowing orb muzzle, a curled stock |
| 14 | `Turbo_Zapper` | `#00f0ff` | 4500 | a long electric racer blaster, cyan (#00f0ff) and white body like a toy race car, three thick glowing coil rings around the barrel, two exhaust pipes, a lightning fin, a round scope |
| 15 | `Magma_Muncher` | `#ff5a1f` | 4500 | a long lava monster blaster, orange-red (#ff5a1f) and dark rock body with glowing lava cracks, the muzzle is a wide grinning monster mouth with rounded teeth, a small volcano on top, a round scope |
| 16 | `Solar_Lance` | `#ffc21a` | 4500 | a long sun lance blaster, golden yellow (#ffc21a) and white body, a big sun disc with chunky rays around the barrel, a thick glowing cone-shaped lance tip, an orange gem scope, a chunky stock |
| 17 | `Blazewing` | `#ff3d2e` | 5000 | a long phoenix blaster, flame red (#ff3d2e) body with orange and yellow feather shapes, two chunky fire wings on the sides, a bird-beak muzzle, a tail-feather stock, a round gold scope |
| 18 | `Wyrmspitter` | `#d11f1f` | 5000 | a long dragon blaster, crimson red (#d11f1f) scaly body, the muzzle is a cute dragon head with an open mouth and two small horns, rounded gold back spikes, folded wings, a curled tail stock, a round scope |
| 19 | `Void_Gobbler` | `#5a2bd6` | 5000 | a long black-hole blaster, deep purple (#5a2bd6) body with tiny stars, the muzzle is a round hungry mouth with a swirling dark vortex, two thick floating-look rings on the barrel, one big eye as scope |
| 20 | `Moonmaw` | `#c9a6ff` | 5000 | a long moon blaster, pale lilac (#c9a6ff) body with moon craters, a big crescent moon forming a jaw around the muzzle, a glowing pearl between its tips, small stars on the stock, a round scope |
| 21 | `Saucer_Snatcher` | `#6bff8f` | 5000 | a long alien saucer blaster, mint green (#6bff8f) and silver body, a small flying saucer with a glass dome at the muzzle, a green tractor-beam cone tip, rainbow lights along the side, an antenna, a round scope |

## Dummies (4000-6000 triangles)

Reject a preview when:
- the X eyes or the small round base are missing (the feet or base stand on the ground).
- the arms spread wider than about 80 % of the height. The game then shrinks the whole dummy to fit its plot.
- the chest is covered by a shield or prop. The shots hit the chest.

Style suffix:

> friendly training target dummy, big head with two stitched X eyes and a small smile, short legs, arms slightly out, standing on a small round base, collectible pet game style, toy-like rounded chunky proportions, clean hand-painted solid colors, simple color blocking, full body, facing front, symmetrical, no background, low poly stylized game asset

Negative prompt:

> realistic, photorealistic, scary, horror, gore, blood, human skin, weapons, thin spindly limbs, tiny noisy details, text, logo, letters, numbers, watermark, large scenery, ground plane, background scene, multiple characters, cropped, cut off, lying down, sitting, square pedestal

| # | File name | Colour | Tris | Description (the style suffix is added after it) |
|---|---|---|---|---|
| 1 | `Wood_Dummy` | `#9b6a3c` | 4000 | a cute training dummy made of warm brown (#9b6a3c) wooden planks and logs with simple wood rings, a rope belt, a small sprouting leaf on its head |
| 2 | `Straw_Dummy` | `#e8c46a` | 4500 | a cute training dummy stuffed with golden straw (#e8c46a), a wide straw hat with a red band, straw tufts at the hands, a stitched patch on the chest |
| 3 | `Stone_Dummy` | `#9aa3ad` | 4000 | a cute training dummy built from smooth grey (#9aa3ad) boulders, small moss patches on the shoulders, a round pebble belt |
| 4 | `Cactus_Dummy` | `#4fae4a` | 4500 | a cute training dummy, a green (#4fae4a) cactus with chunky rounded spines, curved cactus arms, a pink flower on its head |
| 5 | `Knight_Dummy` | `#b8c2cc` | 5500 | a cute training dummy in shiny silver (#b8c2cc) knight armor, an open helmet with a red plume, a small round shield with a gold rim on one arm |
| 6 | `Pirate_Dummy` | `#7a4a2a` | 5500 | a cute training dummy dressed as a pirate, brown (#7a4a2a) body, a black pirate hat with a plain gold trim, a red sash, a rounded hook hand |
| 7 | `Gold_Dummy` | `#ffc93a` | 4500 | a cute training dummy made of polished gold (#ffc93a), a chunky gold crown with one red gem, a gold belt |
| 8 | `Candy_Dummy` | `#ff8fc8` | 5000 | a cute training dummy made of pink (#ff8fc8) candy, red and white striped legs, a big swirl lollipop on its head, sprinkles on the shoulders |
| 9 | `Ice_Dummy` | `#bfe9ff` | 4500 | a cute training dummy carved from pale blue (#bfe9ff) ice, chunky ice crystals on the shoulders, white snow on the head, icicle fingers |
| 10 | `Coral_Dummy` | `#ff7a8a` | 5000 | a cute training dummy made of coral pink (#ff7a8a) reef, branching rounded corals on its head, a starfish on the chest, small shells on the base |
| 11 | `Zappy_Dummy` | `#ffe600` | 4500 | a cute training dummy with a bright yellow (#ffe600) body, two lightning bolt antennas on its head, a big bolt shape on the chest, coil rings on the arms |
| 12 | `Tiki_Dummy` | `#b5733a` | 5000 | a cute training dummy, a brown (#b5733a) wooden tiki totem with a carved mask face, glowing orange X eyes, a crown of green leaves, a grass skirt |
| 13 | `Obsidian_Dummy` | `#2a2233` | 4500 | a cute training dummy made of dark purple-black (#2a2233) volcanic glass with big flat facets, glowing violet cracks, crystal shoulder shards |
| 14 | `Pumpkin_Dummy` | `#ff8c1a` | 4500 | a cute training dummy with a big orange (#ff8c1a) carved pumpkin head, glowing yellow X eyes and a stitched smile, a green stem, a vine scarf, a straw body |
| 15 | `Fire_Dummy` | `#ff4a1f` | 5000 | a cute training dummy made of red-orange (#ff4a1f) lava rock, a chunky flame on its head, small flames at the hands, glowing yellow cracks |
| 16 | `Samurai_Dummy` | `#e8e8e8` | 6000 | a cute training dummy in white (#e8e8e8) samurai armor with red shoulder plates, a black helmet with a gold crescent crest, a red cloth belt |
| 17 | `Robot_Dummy` | `#8a9bb0` | 5500 | a cute training dummy, a steel blue-grey (#8a9bb0) boxy robot, a cyan visor with glowing X eyes, a red bulb antenna, round bolts at the ears |
| 18 | `Crystal_Dummy` | `#7fe0ff` | 5000 | a cute training dummy made of light cyan (#7fe0ff) crystal with big facets, a cluster of crystals on its head, crystal shoulder spikes |
| 19 | `Toxic_Dummy` | `#6bff3a` | 5000 | a cute training dummy, a bright green (#6bff3a) slime-covered figure, thick goo dripping from the head and arms, a round hazard barrel as body |
| 20 | `Space_Dummy` | `#2b3a7a` | 5500 | a cute training dummy in a navy blue (#2b3a7a) astronaut suit with white trim, a round clear bubble helmet, a small jetpack, one green antenna |
| 21 | `Dragon_Dummy` | `#c4223a` | 6000 | a cute training dummy dressed as a dragon, crimson red (#c4223a) scaly body, two cream horns, small wings on the back, a pale yellow belly |
| 22 | `Galaxy_Dummy` | `#7a3cff` | 6000 | a cute training dummy with a violet (#7a3cff) body full of stars and pink nebula swirls, one thick planet ring around the waist, a small yellow planet on its head |
| 23 | `Void_Dummy` | `#1a0b2e` | 5500 | a cute training dummy with a near-black purple (#1a0b2e) body, glowing magenta swirl on the chest, thick curling shadow wisps at the shoulders, glowing white X eyes |

## Exclusive eggs (5000 triangles)

Closed, whole eggs without a nest or base. They go into `ReplicatedStorage/EggMeshes`. Reject a preview with a face,
an opening or a hatching creature.

Style suffix:

> closed whole egg, single object, standing upright, collectible pet game style, toy-like rounded chunky proportions, clean hand-painted solid colors, simple color blocking, facing front, symmetrical, glossy, no nest, no base, no background, low poly stylized game asset

Negative prompt:

> realistic, photorealistic, scary, gore, broken open egg, hatched, hole, creature, face, eyes, nest, straw, base, stand, pedestal, ground plane, background scene, multiple eggs, thin fragile parts, tiny noisy details, text, logo, letters, watermark, cropped, cut off

| # | File name | Colour | Tris | Description (the style suffix is added after it) |
|---|---|---|---|---|
| 1 | `MonsterEgg` | `#3fae4a` | 5000 | a chunky dragon-style monster egg, thick raised overlapping scales in leaf green (#3fae4a) and dark green with orange (#ff8a1f) scale tips, two small rounded cream horns on top, wide glowing neon green (#7cff3a) cracks between the scales |
| 2 | `RainbowEgg` | `#fff4fb` | 5000 | a magical rainbow egg, smooth pearly white (#fff4fb) shell with wide soft rainbow bands in pink (#ff7ad9), yellow, mint and blue, a chunky gold (#ffc93a) crown band around the upper part, small raised gold stars |
