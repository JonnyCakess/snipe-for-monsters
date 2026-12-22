# Meshy hero monsters (round 1: 18 heroes, one per biome)

The first Meshy round replaces the LEGO voxel model of ONE showcase species per biome: the biome's slot-8 "boss"
(its rarest, most iconic monster). Every other species keeps its voxel model until a later round. The game uses a
mesh automatically once it is imported into `ReplicatedStorage.MonsterMeshes` (README, "3D monster meshes").

Generate all 18 with `tools/meshy_batch.sh` (dry run first: `tools/meshy_batch.sh --dry-run`). The prompts below
are the ones the script sends (from `tools/meshy_heroes.tsv`); keep both in sync if you edit one. Meshy limits a
prompt to 600 characters: description (<= 220) + style suffix (300) stays under it.

The gait column is the game's default for the species (from its voxel features: no legs -> float, two legs ->
waddle, four / six legs -> hop), so the generated body MUST match it (or set the `Gait` attribute on the import).

## One family: shared art direction

Every prompt = species description + the SAME style suffix, so the 18 read as one family:

> cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

Negative prompt (sent as `--negative-prompt` when the CLI has it, otherwise appended as "Avoid: ..."):

> realistic, photorealistic, scary, horror, gore, blood, thin spindly limbs, tiny noisy details, fur strands, text, logo, letters, watermark, base, pedestal, platform, ground plane, background scene, multiple characters, cropped, cut off, lying down, sitting, T-pose, weapons, rider, human

Art-style rules for reviewing the previews (reject and re-roll a preview that breaks them, before paying for refine):
- Chunky toy proportions: head about 40-50 % of the height, short legs, no thin parts (thin horns, tails or
  wings vanish at sniping distance and alias badly).
- Colour: the species' main colour (hex below = the colour of its voxel model and its Index card) must dominate
  at least 60 % of the surface, one accent colour, a lighter belly. No realistic textures, no noise.
- Face: big readable eyes facing the front. The game turns the mesh so its face looks along the walking
  direction; a mesh facing sideways is fixed with the `Yaw` attribute (README).
- Silhouette must read at 64 px (Index thumbnails) and at 200 studs (scope).
- Floaters (gait "float") have NO legs: a wispy tail / skirt; the game hovers them.
- Two-legged ("waddle") and four-legged ("hop") must match the gait column - the game animates them as a whole
  (hop, lean, waddle, squash), there are no bones.

## Technical targets

| Setting | Value |
|---|---|
| Route | text-to-3d preview -> refine (PBR on, 2K textures) -> remesh (triangles) -> GLB (+ FBX) |
| Triangles | 5-8K per hero (column below); never above 10K (pens show up to 18 pets x 6 plots) |
| Textures | 2048 (2K) PBR from refine; 1024 is fine for the small ones |
| Pose | standing, facing front, NOT an A/T pose (no rig) |
| Output | `meshy_output/<Species_Name>.glb` (name = species name -> picked up automatically) |

## The 18 heroes

| # | Species id | Name | Biome | Colour | Gait | Tris |
|---|---|---|---|---|---|---|
| 1 | 8 | Clovergeist | Mossy Meadow | `#3dffb0` | float | 5000 |
| 2 | 16 | Mycelord | Mushroom Woods | `#ff3df2` | hop | 6000 |
| 3 | 24 | Gelatitan | Jelly Jungle | `#38e0c0` | hop | 6000 |
| 4 | 32 | Swamp Sovereign | Slime Swamp | `#00ff9c` | hop | 6000 |
| 5 | 40 | Sprinkle Sphinx | Candy Canyon | `#ffb3e6` | hop | 6000 |
| 6 | 48 | Sultan Sandwyrm | Dusty Dunes | `#ffd700` | float | 6000 |
| 7 | 56 | Blizzard Lord | Frostbite Peaks | `#00e5ff` | waddle | 6000 |
| 8 | 64 | Pearlmaw Titan | Bubble Lagoon | `#1a2a4a` | waddle | 7000 |
| 9 | 72 | Abyssal Hydrake | Abyssal Trench | `#0b0b1f` | waddle | 7000 |
| 10 | 80 | Diamond Behemoth | Crystal Caverns | `#ffffff` | hop | 7000 |
| 11 | 88 | Carousel Colossus | Toybox Carnival | `#ffc21a` | waddle | 7000 |
| 12 | 96 | Banshee Baroness | Haunted Hollow | `#d6c2ff` | float | 6000 |
| 13 | 104 | Volcanus | Lava Lands | `#ffe14d` | waddle | 7000 |
| 14 | 112 | Blossom Empress | Blossom Bluffs | `#ff4f9a` | float | 7000 |
| 15 | 120 | Neon Overlord | Neon City | `#ff3355` | hop | 7000 |
| 16 | 128 | Sky Titan | Cloud Kingdom | `#ffd700` | waddle | 8000 |
| 17 | 136 | Runeforged Colossus | Rune Ruins | `#ffc21a` | hop | 8000 |
| 18 | 144 | Void Emperor | Cosmic Void | `#ffffff` | float | 8000 |

## Prompts

### 8 Clovergeist (Mossy Meadow)

- File / Studio name: `Clovergeist` (or `S008_Clovergeist`)
- Gait: **float**, target 5000 triangles
- Prompt:

  > a friendly floating clover ghost spirit, mint green (#3dffb0) body with darker green stripes, a big four-leaf clover sprouting on its head, two small leaf-shaped wings, a soft wispy ghost tail instead of legs, hovering, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 16 Mycelord (Mushroom Woods)

- File / Studio name: `Mycelord` (or `S016_Mycelord`)
- Gait: **hop**, target 6000 triangles
- Prompt:

  > a regal four-legged mushroom stag, hot magenta (#ff3df2) body with a darker purple belly, a wide spotted mushroom cap on its back like a saddle, small glowing mushroom sprouts as antlers, sturdy little hooves, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 24 Gelatitan (Jelly Jungle)

- File / Studio name: `Gelatitan` (or `S024_Gelatitan`)
- Gait: **hop**, target 6000 triangles
- Prompt:

  > a big friendly four-legged jelly titan, teal (#38e0c0) wobbly gelatin body with lighter highlights, two rounded jelly ears, three cute eyes, a jungle leaf stuck on its head, a short fin-like tail, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 32 Swamp Sovereign (Slime Swamp)

- File / Studio name: `Swamp_Sovereign` (or `S032_Swamp_Sovereign`)
- Gait: **hop**, target 6000 triangles
- Prompt:

  > a royal four-legged swamp crocodile-frog king, bright slime green (#00ff9c) body with a pale yellow-green belly, a row of rounded back spikes, glowing green crystal bumps on its back, a small lily-pad crown, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 40 Sprinkle Sphinx (Candy Canyon)

- File / Studio name: `Sprinkle_Sphinx` (or `S040_Sprinkle_Sphinx`)
- Gait: **hop**, target 6000 triangles
- Prompt:

  > a candy sphinx cat standing on four short legs, pastel pink (#ffb3e6) frosting body covered in colorful candy sprinkles, a fluffy whipped-cream lion mane, two small candy-cane horns, a lollipop-tipped tail, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 48 Sultan Sandwyrm (Dusty Dunes)

- File / Studio name: `Sultan_Sandwyrm` (or `S048_Sultan_Sandwyrm`)
- Gait: **float**, target 6000 triangles
- Prompt:

  > a chubby floating golden sand dragon, gold (#ffd700) body with a sandy orange belly, a small purple sultan turban with a jewel, little bat wings, rounded back spikes, a curled serpent tail, no legs, hovering, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 56 Blizzard Lord (Frostbite Peaks)

- File / Studio name: `Blizzard_Lord` (or `S056_Blizzard_Lord`)
- Gait: **waddle**, target 6000 triangles
- Prompt:

  > a chubby two-legged yeti ice lord, icy cyan (#00e5ff) fluffy body with a white snowy belly, a crown of ice crystals, small frosty feathered wings, big round feet, stubby arms, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 64 Pearlmaw Titan (Bubble Lagoon)

- File / Studio name: `Pearlmaw_Titan` (or `S064_Pearlmaw_Titan`)
- Gait: **waddle**, target 7000 triangles
- Prompt:

  > a big-mouthed two-legged clam titan, deep navy blue (#1a2a4a) shell body with light blue trim, a wide smiling mouth holding a glowing white pearl, one big cyclops eye, a fin crest on top, a short fishy tail, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 72 Abyssal Hydrake (Abyssal Trench)

- File / Studio name: `Abyssal_Hydrake` (or `S072_Abyssal_Hydrake`)
- Gait: **waddle**, target 7000 triangles
- Prompt:

  > a two-legged deep-sea baby dragon, near-black navy (#0b0b1f) body with glowing cyan bioluminescent spots and stripes, one big glowing eye, anglerfish lure antennae with glowing bulbs, small fin wings, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 80 Diamond Behemoth (Crystal Caverns)

- File / Studio name: `Diamond_Behemoth` (or `S080_Diamond_Behemoth`)
- Gait: **hop**, target 7000 triangles
- Prompt:

  > a round four-legged diamond golem beast, white (#ffffff) faceted crystal body with pale ice-blue shading, one big cyclops eye, two glowing crystal antennae, small crystal wings on its back, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 88 Carousel Colossus (Toybox Carnival)

- File / Studio name: `Carousel_Colossus` (or `S088_Carousel_Colossus`)
- Gait: **waddle**, target 7000 triangles
- Prompt:

  > a two-legged carousel toy colossus, golden yellow (#ffc21a) body with red and white candy stripes, three cute eyes, a striped carousel canopy roof as a hat with a ring of light bulbs, a pony tail, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 96 Banshee Baroness (Haunted Hollow)

- File / Studio name: `Banshee_Baroness` (or `S096_Banshee_Baroness`)
- Gait: **float**, target 6000 triangles
- Prompt:

  > an elegant floating ghost lady creature, soft lavender (#d6c2ff) flowing body with a darker purple ruffled collar, one big cute eye, two curly antennae with tiny lanterns, a wispy ghost tail instead of legs, hovering, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 104 Volcanus (Lava Lands)

- File / Studio name: `Volcanus` (or `S104_Volcanus`)
- Gait: **waddle**, target 7000 triangles
- Prompt:

  > a chubby two-legged volcano golem, dark charcoal rock body with glowing yellow (#ffe14d) and orange lava cracks, a small erupting volcano crater on its head with a lava fin crest, one big eye, stubby rock arms, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 112 Blossom Empress (Blossom Bluffs)

- File / Studio name: `Blossom_Empress` (or `S112_Blossom_Empress`)
- Gait: **float**, target 7000 triangles
- Prompt:

  > a floating cherry blossom empress creature, hot pink (#ff4f9a) petal body with a light pink belly, a crown of cherry blossom flowers, one big cute eye, flowing petal skirt instead of legs, hovering, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 120 Neon Overlord (Neon City)

- File / Studio name: `Neon_Overlord` (or `S120_Neon_Overlord`)
- Gait: **hop**, target 7000 triangles
- Prompt:

  > a tall four-legged cyber neon beast, glossy neon red (#ff3355) armored body with glowing cyan neon light strips and spots, a glowing mohawk fin, cute visor-like eyes, chunky robot paws, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 128 Sky Titan (Cloud Kingdom)

- File / Studio name: `Sky_Titan` (or `S128_Sky_Titan`)
- Gait: **waddle**, target 8000 triangles
- Prompt:

  > a tall two-legged cloud titan, golden (#ffd700) armor body with fluffy white cloud shoulders and belly, one big cyclops eye, a golden fin crest helmet, a short cloud tail, stubby arms, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 136 Runeforged Colossus (Rune Ruins)

- File / Studio name: `Runeforged_Colossus` (or `S136_Runeforged_Colossus`)
- Gait: **hop**, target 8000 triangles
- Prompt:

  > a tall four-legged ancient stone golem, warm gold (#ffc21a) and sandstone body with glowing cyan rune carvings, big cute round eyes, two glowing antennae stones on its head, mossy patches, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

### 144 Void Emperor (Cosmic Void)

- File / Studio name: `Void_Emperor` (or `S144_Void_Emperor`)
- Gait: **float**, target 8000 triangles
- Prompt:

  > a floating cosmic emperor creature, white (#ffffff) body filled with purple and pink galaxy star patterns, one big glowing eye, a star-shaped fin crown, a flowing nebula cape-tail instead of legs, hovering, cute chunky stylized Roblox pet creature, collectible pet game style, toy-like rounded proportions, big head, big glossy eyes, short stubby limbs, clean hand-painted solid colors, simple color blocking, full body, standing, facing front, symmetrical, no base, no background, low poly stylized game asset

- Negative prompt (all): see above.
