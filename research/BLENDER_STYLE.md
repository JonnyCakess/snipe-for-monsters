# Blender monster style: notes for the builders of zones 2 to 18

Start with `from helpers_zone import *`, `k=zsetup('S0NN_Name')`, build, `zdone(k)`. See `tools/blender/blobbit.py` (simplest)
and `mossmaw.py` / `dandelurk.py` (most parts). Zone 1 as a set: `research/renders/blender/zone01.png`.

## Look
- Scary, not cute: slanted eyes with thin slits on dark sockets, bone fangs of mixed length, dark claws, a forward lean. No blood or gore.
- Round eyes and small mouths look cute at once. Width : height about 2 : 1, tilt 20 to 28 degrees, mouth at least half the face width.
- Two or three body colours from the species palette, one hot eye colour that contrasts with the body, near-black ink tinted like the body, warm bone.
- Pick the silhouette first and check the zone sheet: no two alike. Zone 1 used: slumped blob / bulb with a mouth on a stalk /
  swatting furball / rearing locust grub / prowling bear / jaw on stilts / stooping mantis with a seed-clock head / winged ghost.
- Do not reuse a mouth or a brow. Used in zone 1: interlocked crescent grin; hinged flytrap; tall hiss with two sabres; ring mouth with
  sideways sickles; bear snarl; underbite scoop with tongue; mask with split chin; Clovergeist's square maw.
  "Brows": none (cut-out eyes), thorns, fur slabs, horned visor, bars, moss fringe, mask edge.
- Read the block version's `feat` (Config.Species is computed from a name hash) for eye count, leg count and extras: it keeps the identity.

## Helpers (tools/blender/helpers_zone.py)
- `Surf(parts)`: ray access to finished parts. Everything below places things ON the real surface, so nothing floats or gets buried.
- `decal(k,sf,outline,...)`: any flat shape draped over a round front (eyes, mouths, spots). Layers: lift .05, .10, .17. Never equal lifts.
  Outlines: `oval`, `poly` (use sub=2 so edges bend), `grin`. `teeth` roots a row of fangs on the surface.
- `seye` round lit eye turned with the surface; `wrap` stripes; `thorns` spikes and fur; `tufts` ragged fringes; `leaf`; `clawfoot`.
- Build a head level at the origin, facing -Y, then move it: `n=len(k.parts); ...; k.group(n,T(x,y,z,rx=8))`. Positive rx looks down.
- `zdone(k,spots=([colour],.38))` recolours a share of the studs: spots for free.
- `TOP=1` prints the parts with the most faces.

## Traps
- A decal across the seam of two overlapping blobs tears. Make the face area ONE mesh (`hb.lathe` pear, or one blob).
- Coplanar faces give black patches: offset by at least .04. Cones that graze another surface show as dark slivers: move the root outside.
- Studs need a fairly flat, steep or level surface. A blob with ev=.5 takes studs where ev=.75 takes none. pitch .57 to .68 for bodies 5 to 9 units high.
- Budget (6000): body 2100 to 4200 + 22 per stud. Blobs nu 18 to 22, nv 7 to 9; feet nu 12, nv 5; bone cones seg 5.
- Mirror doubles the cost. One asymmetric thing (raised paw, one big eye, crooked horn) adds a lot of life.
- FAST=1 takes about 1 minute, full quality 3 to 5 minutes when the machine is shared. FAST pictures are speckled; full ones are not.

## Zone 2 (Mushroom Woods), as a set: `research/renders/blender/zone02.png`
- Seven mushrooms, seven uses of a cap: crab shell (Capling) / no cap, puffball on star rays (Sporepuff) / tall bell whose rim is the upper
  lip (Shroomster) / frill behind the head, gills in front (Toadstoolie) / the head of a club (Truffle Troll) / honeycomb skull (Morelbeast) /
  classic roof (Glowcap Golem). For any one-theme zone: give each species another USE of the theme, not another colour.
- Bodies used: hexapod crab, ball on threads, gaunt biped, squat toad, hunchback with a club, boar, boulder golem.
- Mouths used: sideways pincers; vertical split with sideways teeth; cap rim over a loose jaw; down-turned toad slash; two-tusk underbite;
  boar snout with four tusks; glowing fault line with stone stumps. Brows: cap brim, V-shaped eye, ink tears, slab lid, crooked log,
  honeycomb ridges, joined visor.
- `patch(k,sf,origin,dir,outline,...)` is `decal` for any direction: warts on caps, spots on backs.
- One-eyed faces: keep the nose well below the eye, or it splits the iris and reads as two eyes. A horizontal pupil looks sleepy, a slit looks mean.
- A wide cap hides the face from the camera: tip it back 13 to 17 degrees (negative rx) and put a stem under it.
- Honeycomb (morelbeast.py): dark cone, ridges as 4-sided tubes; every other row is shifted half a cell, so centre eyes on a cell, not on a ridge.
- `leaf` tips with cup end blunt: cap them with a small dark claw whose root sits past the last quarter of the leaf.
- Accent colour: a body in shades of one hue (Truffle Troll) goes flat; one off-hue prop fixes it.
- Triangles are the same in FAST and full runs: settle pitch in FAST. +.05 pitch saves about 10 % of the studs.

## Zone 3 (Jelly Jungle), as a set: `research/renders/blender/zone03.png`
- Eight different bodies for one jelly theme: fluted jelly mould on stub legs (Jellybub) / raptor plaited from vines (Vineling) / knuckle-walking
  snail (Wobblewump) / cracked coconut on coil springs with frond wings (Cocoboing) / peel-hooded cobra (Bananaconda) / three crooked carved
  heads glued with jelly (Totem Tot) / winged ray on stinging threads (Jigglefang) / knuckle giant (Gelatitan). Jelly itself is a detail: drips,
  strings between teeth, glue between blocks, pale rims.
- Mouths used: slanting gash; hooked thorn beak; spade-shaped maw with a chin slit; broken shell edge as teeth; snake gape with two long fangs;
  saw-blade teeth; beak; hanging fangs; wide slot with two sabres. Brows: melted lids, crossed thorns, eye-stalk lids, husk splinters,
  brows that run on into horns, carved boards.
- `helpers_z3.py`: `curve` (smooth path, optional radius), `limb`, `twist` (vines on a rope, coil springs), `drip`.
- The stud grid starts at z=0: a model built round the origin gets NO studs below it. `k.group(0,T(0,0,h))` first, then the `nostuds` points.
- `decal` works on steep fronts only. On top of a snout or skull it smears: use `patch` with a direction, `k.eye`, or a Surf of the skull alone.
- A V-shaped mouth with corners up reads as a friendly grin, even with fangs: turn the corners down. A dark blob on a snout tip reads as a dog's nose.
- A tube that touches itself (coils, shell spiral) gives black specks: leave a gap of about .1 between turns, or cover the crease with a hub.
- Self-made bowls: delete the inside faces (cocoboing.py `shell`), it saves about 450 triangles.
- `SIDE=1` adds a side view to the picture (for checking only; leave it out of the full run).

## Zone 4 (Slime Swamp), as a set: `research/renders/blender/zone04.png`
- Bodies used: breaking wave of slime with a hollow mouth (Gloopy) / hippo barrel on mud pillars (Bogsnort) / stalking hound, rump up (Ooze Pup) /
  lungfish dragging itself on fin-arms (Murkfin) / six-legged stilt frog, knees above the head (Croakoze) / sludge hulk with a steel drum for a
  head (Sludge Golem) / witch boiling out of a cauldron on bird legs (Bogwitch Blob).
- Mouths used: cave between crest and pool with drip curtains; arch between two jowls; long muzzle with slime strings; needle rake standing
  outside the upper lip; dropped croak with corner fangs and hooked tongue; tin-can lid (torn edges are the teeth); lopsided hag grin.
  Brows: slime folds, stepped V slab, lid with a shallow V, zigzag forehead plate, dark eyelid shells, none (cut metal), lily-pad brim.
- `helpers_z4.py`: `puddle`, `runs` (slime down a surface), `string` (spit threads), `fan` (webbed fins and feet), `fishbone`. `limb`/`drip` come from helpers_z3.
- Opaque slime reads as wet through beads at the END of a drip, thin necks, strings, a puddle, and junk half swallowed (can, bones, tyre, gear).
- One wide pour out of a mouth reads as a trunk: use three thin streams of different length and leave the teeth free.
- One eye over a muzzle: a pupil that touches lid AND nose splits it into two eyes. Keep iris visible above and below the pupil.
- Warm metal + slanted eyes + jagged mouth = pumpkin lantern: cool metal and two unlike eyes fix it.
- Fish turn into frogs as soon as the eyes stand on top of the head: sink them in the sides, add gill fans.
- Shell-shaped eyelids (`blob` with z0=.1, tilted rx 13, ry -28) make round frog eyes mean.

## Zone 5 (Candy Canyon), as a set: `research/renders/blender/zone05.png`
- One sweet each, always broken, burnt or bitten: gumdrops strung into a scorpion (Gumdrop Gob) / starved hound with a cracked lollipop disc for a
  head and candy-cane ribs and shins (Lollipup) / rearing hammerhead toad pulled like taffy (Taffy Toad) / bitten chocolate hare full of caramel
  (Choco Chomper) / burning pack beast of marshmallows on skewers (Marshmonster) / two-armed lindworm of twisted rock candy (Sugar Wyrm) /
  spun-sugar kraken with paper-cone lances (Cotton Kraken).
- Mouths used: X-shaped rip with rock-sugar teeth; disc cracked across with a jaw that hangs from one side; jaws pulled apart with taffy strings;
  four chisel incisors with caramel; furnace grin (fire behind black teeth); needle snout with outward glass teeth; three hooked mandibles.
  Brows: glaze edge, one-piece bat-wing slab, wedge on an eye-stalk, chocolate squares, charred horn-brows, crystal V, rolls of cloud.
- `helpers_z5.py`: `cane` (striped bone), `glaze` (crust or icing over any pole of a body, ragged edge), `mallow`, `rope` (twisted, striped tube),
  `swirl` (pinwheel on a flat disc), `polar`.
- Off-white bodies look cute: put the face on a dark, charred area and light it from inside.
- `glaze` over a body with edges: lift .25 and 4+ rings, else the body pokes through in flecks.
- Open meshes (no back or end caps) get turned inside out at random and bake black: close every strip.
- A single eye above a long snout: tilt the head down less than 10 degrees and turn it 20 to 25 degrees, else the snout splits the eye.
- White patches on flat dark tops in the pictures are the preview sun's reflection, not a fault in the texture.

## Zone 6 (Dusty Dunes), as a set: `research/renders/blender/zone06.png`
- One material kit (bleached bone, cracked sandstone, obsidian spines `#33283f`), seven uses: armoured digger with a grab-ended trunk (Sandsnoot) /
  skull-faced jerboa on hopping legs (Dunehopper) / flat needle-trap toad with prickly pears on its back (Cactoad) / thornball with an ox skull stuck
  in it (Tumblebuddy) / upright scarab hurling a ruin stone (Scarab Scamp) / moth whose wings show a giant false face (Mirage Moth) / cyclops
  drake with a ruin ring on its neck and a column drum on its tail (Dune Drakelet).
- Mouths used: three-pronged grab on a trunk; split sabre incisors on a rodent skull; ear-to-ear arch of needles; unhinged ox jaw; ring of toothed
  stag pincers under a small fanged mouth; painted maw on the wings plus harpoon tongue; shut furnace jaw with heat between the fangs.
  Brows: stepped sandstone blocks, bone brow spikes, needle-fringed lids, skull ridge, scarab spade, drooping lid, brow that runs on into horns.
- `helpers_z6.py`: `pit` (direction from compass angle and height), `blade` (socket + iris + slit of any shape), `plate` (overlapping armour scale, 16
  triangles), `shards` (spines).
- Pictures on wings: thin slabs stacked .07 apart in front of the wing slab, built flat in one group, then turned. Cheap (12 to 30 triangles a layer).
- Big ears + buck teeth = rabbit (Choco Chomper has that): lay the ears out sideways and back, use a skull and fangs.
- A single eye above a snout: no nose horn, brow at least .3 above the eye, head tilt under 12 degrees, or it vanishes from the front.
- Two dark patches on a snout join into a frown or moustache: keep them narrow and .4 or more off the centre line.
- A stone ball with a band round top and bottom reads as a drum: use cracks instead.

## Zone 9 (Abyssal Trench), as a set: `research/renders/blender/zone09.png`
- Seven real deep-sea body plans, each pushed to a monster: gulper eel, all pouch, its own tail hung over its head as bait (Glowgulp) / crawler whose ribs
  grow out of its back and clutch a stolen light with a dead fish in it (Lanternbub) / vampire squid with its cloak flung open (Inkling Squib) / puffer
  squeezed by iron hoops, dragging a ball (Pressure Puff) / biped whose jaws shoot out on gum stalks, lit heart between bare ribs (Trenchtooth) / ray
  standing upright, pale underside as the face, wings as a cloak (Gloomray) / rearing sea louse with a lamp-lit belly and two scythes (Deepdweller).
- Mouths used: hinged pouch; portcullis of needles over a lit throat; four crooked fangs between parted arms; split parrot beak with corner tusks; jaw
  hoops on a sling; zigzag bolt with a fang at every corner; two crossing saw shears. Brows: fan of three quills, lantern hooks, torn-cloth lid, one fat lid
  and one flat, lid ending in a comb of spines, none (torn slashes), shield rim under a spine crown.
- `helpers_z9.py`: `lamp`/`lamps` (light organ, bead in a dark collar, 30 triangles), `bowl` (open pouch, outer and inner skin in two colours, studs outside
  only), `needle` (thin curved fang, 4-sided).
- "See-through": a near-black core, one glowing organ in front of it, pale rib tubes across that do not meet. Reads as glass, costs about 300 triangles.
- A glowing ball with pale spots reads as an egg or a globe: use a saturated colour and one dark shape inside.
- A long beak under two eyes reads as a trunk; two straight front plates read as dentures: one off-centre point, a crack and tusks at the corners fix it.
- A flat blade seen from its edge (snout, scythe) vanishes from the front: turn it 40 degrees or use spines. A raised, mirrored slab needs rx AND rz mirrored.
- Lights on the underside of a stalk are never seen: use a whole bead, not a `lamp`.
- For a membrane between limbs define `arm(angle,t)` first and let the web ask it: move an arm and the skin follows (inkling_squib.py).
- Leaning, faceted plates get almost no studs from the grid: set them by hand on the facet centres as closed tubes, 28 triangles each (deepdweller.py).
- Eye decals must end before the side of the head turns away, or the outer corner tears into a ragged fringe: keep outline x under .95 of the half width.

## Zone 8 (Bubble Lagoon), as a set: `research/renders/blender/zone08.png`
- Reef and shore, each with something it took from the sea floor: armoured seahorse on a curled tail (Bubblefin) / upright crab with coral antlers and one
  giant maul claw (Coral Crab) / octopus wedged in a broken lobster pot (Squishtopus) / four-legged reef shark, coral on its back (Reefjaw) / thing in a
  stolen murex shell with two club arms (Shellybop) / serpent whose neck, hump and tail break out of its own pool (Tide Serpent) / boat-sized stonefish that
  carries a wreck's mast as a rod and an anchor as the hook (Abyss Angler).
- Mouths used: horse's bared slab teeth; two shutter doors that slide sideways; hooked beak in a ring of hooks; shark gape with double rows of flat triangles;
  rasp tongue out of a shell opening; arched whale lip with a blade curtain and two sabres; upturned drawbridge jaw whose fangs pass the eyes.
  Brows: V slab, turret with horn slabs, rolls of flesh, flat fin slabs, none (lip claws as bars), breaking waves with foam claws, ship planks.
- `helpers_z8.py`: `coral` (forked branches, flat fan or bush), `barnacle`, `sharkteeth` (flat triangles, 6 triangles each), `bands` (rings round a limb), `foam`.
- Barnacles with a black hole read as googly eyes: brown hole, never in pairs near the face.
- A shark seen from the front turns into a toad: tip the snout up 25 degrees and more, pale underside, nostrils below, nose well past the teeth.
- A lure or prop in front of the face hides an eye in at least one view: hang it beside the head.
- Strip meshes along a curve (tongues): never flip the frame per step, or the skin twists and bakes black.

## Zone 7 (Frostbite Peaks), as a set: `research/renders/blender/zone07.png`
- Eight uses of cold: avalanche slabs on dead-branch legs (Snowpuff) / fallen icicle that woke up in its crater (Icicle Imp) / bear half out of its
  ice block (Brrrbear) / fur mat with one eye slung between two colossal feet (Shiverfoot) / leopard seal with a glacier on its back (Glacier
  Gnasher) / storm spirit out of a broken snow globe on brass legs (Snowglobe Sprite) / owl-faced bear with aurora curtains for wings (Aurora Owlbear).
- Mouths used: black hollow behind icicle bars (the eyes sit in it too); lance-long lower jaw with a saw edge; roar with a burst of ice breath;
  ear-to-ear clenched ice slabs; seal gape with three-pronged teeth; whirlpool with teeth on the spiral; hooked beak over a bear's maw.
  Brows: snow overhang, notched broken pane, rime swept up, fringe of matted locks, ice ledges, brow that curls into horns, feather horns.
- `helpers_z7.py`: `icicle`, `crust` (broken snow slab / floe), `tone` (second colour on chosen faces of a part, studs follow), `trident`,
  `dome` (broken glass bowl with its own inside colour), `curtain` (ruffled ribbon, one colour per row: 200 to 300 triangles).
- `QUICK=1 QUICK_DIR=/tmp/x FAST=1` (scripts that import helpers_z7): no bake, no export, plain colours; under a minute even on a busy machine and
  the triangle count is right. Set it inside the command each time: without it the script does a FULL run outside the queue.
- White snow burns out in the pictures: use `#f4f9ff` on top and a clear blue on the sides (`tone` with n.z<.25). A black hollow makes white scary.
- Glass must be opaque: a darker blue than the white creature, a dark inside and white glint strips, else the broken globe reads as an egg.
- One wide eye in a pale head read as sunglasses, then as a moustache: put it in a black ragged mask, keep the top edge nearly straight and let the slit run full height.
- A raised paw with short claws waves hello: claws long, hooked towards the front, paw above the ear.

## Zone 10 (Crystal Caverns), as a set: `research/renders/blender/zone10.png`
- Seven minerals, seven cuts, seven places for the crystal: flat-topped beryl columns, star-nosed mole (Gemling, star of fingers) / quartz points as
  feathers, terror bird (Quartzy) / flat selenite swords, low snapper (Shardback) / druse on the wing edges, hanging four-winged moth (Amethyst Moth) /
  crystal only INSIDE broken rock, rearing grub (Geode Grub) / whole body three-sided glass, perched wyvern with spectrum wings (Prism Drake) /
  smooth opals in cream flowstone, four-armed blindfolded seer (Opal Oracle). Boss: white diamond.
- Mouths used: six-sided maw in a star of gem fingers; saw-edged bill; slanting guillotine blade behind a hooked lip; two curtains of needles;
  open geode with agate bands and inward points; Y-shaped triple jaw with side shears; bars where stalactites met stalagmites.
  Brows: slate mask with blind white eyes; two crossed points; stepped slate lids; none (ore mask); crust slabs; one bent ore bar; slate blindfold.
- `helpers_z10.py`: `gem` (one crystal; cut = quartz, beryl, druse, tri; a list of colours runs from root to tip), `lath` (flat blade), `druse`, `geode` (hollow
  ball, one colour per ring), `prism` (three-sided body that still takes studs), `paint`, `crackline`.
- Dark root, body colour, pale tip on every crystal: they read as gems without any glow. Give each stone a non-gem rock colour (slate, ore, umber) as a base.
- Pale-tipped crystals that point at the camera look like loose white cubes: lean them sideways or drop the pale tip.
- A star or beak in front of the face hides the eyes: leave the top of the star empty, put a beak at least .5 below the eye.
- Opal: colours in patches over uneven triangles. Random colours on a regular ball look like a disco ball.

## Zone 11 (Toybox Carnival), as a set: `research/renders/blender/zone11.png`
- One broken toy or fairground thing each: roly-poly tin toy split at the seam, no legs (Windup Wobbler) / jelly jester on a spring out of a smashed box (Jester
  Jelly) / cracked porcelain head boiling over with popcorn, striped tub on four doll arms (Popcorn Poppet) / balloon animal full of pins under a floating
  head (Balloon Bloop) / walking ticket booth with punch-pliers for hands (Tickettooth) / tar blob in a burst ringmaster's coat with whip and burning hoop
  (Ringleader Blob) / marionette whose control bar grows out of its own skull, a small soldier on its fingers (Stringlord).
- Mouths used: tin rims with turning gears between them; sewn shut and tearing open on one side; hole in porcelain with its shards as teeth and butter
  running out; burst rubber with pins as teeth; service window with a jammed shutter and a ticket-strip tongue; coat front as a belly maw; dropped
  puppet jaw with chipped pegs. Brows: clock hands, hat band, one painted stroke, black tape, arrow signs with bulbs, hat brim over tusk moustache, scroll horns.
- `helpers_z11.py`: `spring`, `gear`, `key`, `jointed` (doll limb with ball joints), `stitch`, `pin`, `corn` (popcorn), `line`/`drawn` (cracks), `chips` (lost
  paint), `orient` (matrix that turns +z to a direction). It loads the helpers of zones 3 to 9 that toys need, `QUICK=1` included.
- One long ear and one torn ear on a toy animal looks like characters from known horror games: no ears at all, use another silhouette (pins, balloon head).
- A long flat wall that is twisted with `hb.warp` swallows its trim and loses its studs: cut rows into it first (`bisect_plane`, see tickettooth.py).
- Studs on narrow boards: board width at least 1.76 x pitch for two rows, else none fit.
- The game scales a mesh to the HEIGHT in stud_sizes.json: a tall, narrow model of a low, wide species ends up tiny. Popcorn Poppet was rebuilt from tall to a splayed crawl for this.
- A dark pupil at the lower edge of a single eye reads as a nose: a slim diamond in the middle with iris above and below it.

## Zone 12 (Haunted Hollow), as a set: `research/renders/blender/zone12.png`
- Seven haunted things, seven materials, no sheet ghosts: ectoplasm quadruped that swallowed an iron fence (Boo Blob) / billy goat grown from a pumpkin patch,
  hollow and burning inside (Pumpkid) / scarecrow on a broken stake with smoke for a tail (Wraithling) / stone gargoyle squatting on a grave and chewing the
  headstone (Gravegnaw) / crawling chandelier, iron arms go up to a candle and down to a claw (Candle Creep) / dead-forest stag rearing on two legs, light
  behind root ribs (Phantom Stag) / necromancer dragon with staff, crown and coffin-lid back plates (Lich Wyrm).
- Mouths used: howl full of fence spears; hanging carved jaw with a tongue of fire; ripped sack with stitches and straw splinters; stone underbite with a lump of
  headstone in it; melted mouth sliding down one side with wax strands and rusty nails; split bark jaw with teeth outside the lips; no lower jaw, a beard of
  green fire instead. Brows: fence rail with scrolls, stem wood, sewn seams, horns that meet over the eye, wax lids, antler roots, crown.
- `helpers_z12.py`: `flame` (painted by rings), `rag` (torn cloth, about 100 triangles), `spear`, `branch` (dead twigs, antlers), `gnarl`, `talons`,
  `gourd` (pumpkin ribs with dark grooves), `geye` (pair of eyes with a brow on the SIDES of a long head).
- `decal`/`blade` eyes tear and smear on a long sloping head or a squarish corner: `geye` lays them along their own direction and stays clean.
- Brow or lid points taken with `Surf.at(x,z)` beyond the edge of the body jump back to the front: keep |x| below the radius.
- A glowing ball in a mouth or chest reads as a lemon or an egg: use a flame shape. Fire of the body's own colour vanishes: put dark armour behind it.
- Antlers and wings make the picture small and the figure thin: scale the head up by 1.12 and give a rearing body long hind legs.

## Zone 13 (Lava Lands), as a set: `research/renders/blender/zone13.png`
- Seven materials, seven places for the fire: live coal with charred limbs, burning firewood on its back (Emberkin) / tick whose standing belly is a cooling
  lava bubble (Magmite) / pumice hound, coals behind bare ribs, ash-smoke wings, bitten-through iron muzzle (Cinder Hound) / gold bombardier beetle, abdomen
  bent over its back as a cannon (Scorch Beetle) / knapped volcanic glass, only the broken edges glow (Obsidigon) / red tyrant with a fire crown and slag back
  plates (Inferno Rex) / ash centaur on basalt-column legs, sun of columns behind it, cold blue fire inside (Ashen Archon). Boss: crater and furnace mouth.
- Mouths used: crooked crack that sinks to one side; barbed drill snout between tusks; dog muzzle in torn iron straps; saw-edged shears open flat; overlapping
  glass flakes that ARE the teeth; forged bear trap bolted on as the lower jaw; tragedy-mask arch with an ash beard. Brows: swept char wedges, dark horn
  slabs, one-piece slab V (hound), gold V, glass blades, slag slabs round a third eye, basalt slabs that run up into horns.
- `helpers_z13.py`: `cells` + `crustplates` (cooling-lava crust: Voronoi plates over a glowing body, about 20 triangles each, take studs), `fire` (faceted tongue, one
  colour per ring, any direction), `log` (charred stick, lit end), `hoop` (iron band), `rivets`, `cyc` (single big eye), `smoke` (lumpy tube).
- Black and orange everywhere goes flat: give each species its palette colour as the body and one cold or acid eye colour.
- A slit as high as the iris splits one big eye into two orange beans: `cyc` stops the slit short and puts a light core behind it.
- Smoke as lumpy tubes reads as balloons or chimneys: use swept, pointed `fire` tongues in greys with one ember ring at the root.
- Red sticks with bright ends read as dynamite: keep the wood black and only the end lit.
- Fire at the end of a cannon, crown or stick needs 3 colours in rings (dark, light, dark tip); one colour reads as a carrot.
- Wing cases seen edge-on vanish from the front: tip them up into a V and give the underside its own colour (`tone`).

## Zone 14 (Blossom Bluffs), as a set: `research/renders/blender/zone14.png`
- Seven uses of blossom, bark, paper and lacquer: goose in threat display, wings of petal blades on a bark neck (Petalpuff) / hooked branch-man whose head is
  a torn paper lantern, one-eyed lantern in its hand (Lanternling) / koi in a handstand, tail over its head, shell and skull bowl (Koi Kappa) / leaning trunk in
  a cracked pot, one root-claw arm, one deadwood lance (Bonsai Brute) / rearing bull folded from paper (Origami Ox) / masked moth inside a ring of four crescent
  wings (Moonpetal Moth) / long drake wound round a dead cherry trunk (Spiritbloom Drake). Boss: walking flower.
- Mouths used: hissing saw bill with a barbed tongue; lantern split at the hoop, bamboo splinters, fire inside; stretched koi lip with throat molars; slanting
  bark split; four-way folded paper trap; broken mask edge over four mandibles; lower jaw split into two swinging halves. Brows: petals swept into horns, none
  (burnt holes), flat lid slabs, two bark ridges, folded flap that runs into the horns, gold inlay, long wedges.
- `helpers_z14.py`: `petal` (notched knife-edged blade, 26 triangles), `blossom`, `bark` (knotty limb), `claws`, `loft` (creased paper body from half sections),
  `handstuds` (studs on facet centres), `moon` (crescent outline with pointed ends).
- Pink stays mean with black bark next to it and dark petal roots. Petals side by side in one colour melt into a lace collar: fewer, narrower, alternate two colour runs.
- Check width and depth against height with `foot / size` in stud_sizes.json before detailing: the ox on four legs was 1.4 times too deep, so it rears up.
- A slab thinner than .86 x pitch gets studs on ONE side only (the two faces block each other): make it thicker or raise the pitch.
- A jaw in the body colour in front of a coiled body cannot be read: give it its own colour.
- Thin folded plates with bent (non-flat) faces that cross themselves get inside-out faces: dark in the bake, holes in the game, and QUICK pictures do NOT show it.
  Build each plate as a closed shell with a flat back. `python3 tools/blender/check_backfaces.py` looks at finished GLBs from 24 sides; above 0.1 % is a fault.
- Leg sections must stand square to the leg: level stretches with flat sections turn inside out.
- `k.safe=1` right after zsetup: `decal` and `patch` pick a centre that sees every corner and slide points that miss the body back onto it (eyes that wrap round the
  side of a head tore before). `mouthstrip` is `decal` for a bent grin. Use both in new scripts.
- QUICK=1 only works in scripts that load helpers_z7 or later. In all older ones (zones 1 to 6, 8, 9) it is ignored and FAST=1 OVERWRITES the finished model with a low-quality one.
- `k.glow` on yellow (`#ffd23f`, `#fff2a0`) turns it lime in the baked picture (red clips, green rises): glow the eyes only, or orange.

## Zone 15 (Neon City), as a set: `research/renders/blender/zone15.png`
- Seven kinds of scrap, none from the same machine: smashed picture tube on three odd legs, one corner falling into blocks (Glitchbit) / long low hound of loose
  pixels, circuit board behind the missing ones (Pixel Pup) / prowling cat made of a synthesizer: piano-key teeth and spine, speaker-horn ears, jack-plug tail
  (Synth Cat) / tall road-digger lynx, saw blades as the ruff (Laser Lynx) / rearing beetle, key caps on the wing cases, cooling fans under them (Byte Beetle) /
  walking tower block with wrecking shears and broken signs on its back (Mecha Kaiju) / crashed projector with four heads of light and one of steel (Holo Hydra).
- Mouths used: glass splinters over a snapped bezel; jaws in stairs with stair-step fangs; piano keys, some snapped to points; guide bar with a chainsaw chain, all
  cutters raked one way; shredder drums with circuit board hanging out; excavator bucket as lower jaw; jaws cut into scan lines / lens in the throat.
  Brows: none (scan-line eyes), pixel bars, bent fader strips over half-moon dial eyes, one-piece slab over a lens, bumper V, slab over one eye and a lamp rack, rust slabs.
- `helpers_z15.py`: `vox` (pixel body, only outside faces, 2 triangles each; cell = pitch puts one stud in the middle of every face), `piston`, `cable`, `bolt` (joint),
  `exhaust`, `sawblade`, `panel` (scrap plate with rivets), `grab` (claw), `neon`, `slices` (hologram in slabs), `shard` (glass splinter, flat fang: 8 triangles).
- Machines stay dirty when every joint differs: rust, steel, dark, body colour in turn; left and right limb never the same part. `chips` in rust on the big panels.
- Keep neon to one or two thin lines a model; the eyes must stay the brightest thing.
- Glitched eyes: shifted slices with a second colour and broken pupils read as noise. Rows joined, one whole pupil, a very small slip.
- Grabs and claws aimed at the camera read as propellers: aim them up, down or sideways.
- A tube (`neon`) that doubles back on itself (arrow head and shaft in one path) turns inside out: use separate strokes, then run check_backfaces.py.
- `vox` with studs on every side blows the budget: limit with `only=`, and `stud_seg=6`.

## Zone 18 (Cosmic Void), as a set: `research/renders/blender/zone18.png`
- Seven things from the sky, seven places for them: meteor egg that walks on its hatchling's feet, one shard stuck on the skull (Stardust Sprite) / sprawling
  newt with nebula plumes for gills (Nebula Newt) / moray wound through a dead planet's broken ring (Orbit Eel) / hound that lands on two front paws, everything
  behind the ribs is a crystal comet tail (Comet Hound) / shutter-mouthed core on a tripod inside a saw-edged disc, three eye stalks, a beam at each pole (Quasar
  Quirk) / leviathan with a spiral galaxy standing on its back (Galaxy Leviathan) / slug whose back is a black hole, own flesh and rubble spiralling in
  (Singularity Slug). Boss: white emperor with star crown.
- Mouths used: four-pointed star; TWO lower jaws stacked under one skull; bowed jaws that never quite close; icicle zip outside a long muzzle; camera shutter;
  lower jaw = crescent moon with craters; hourglass pinched by two hooks. Brows: helmet shard, gas-horn bars, ring splinters that run on into horns, dark V
  slabs under blade ears, crown hoods on stalks, swept double horns, magenta blades on stalks.
- `helpers_z18.py`: `orbit` (flat planetary ring in bands, may end in broken steps), `twinkle` (3D star), `arm` (one spiral galaxy arm, colour per step), `meteor`,
  `crater`, `keel` (jagged two-colour fin along a tube path), `iris` (shutter mouth), `follow` (studs on painted crystals take the ring's colour).
- `FLOOR=1 QUICK=1` shows the model on the game's violet floor. Near-black bodies need a lit hem, a lit rim round every dark hole and a face one step lighter.
- A black mouth on a near-black face disappears: lighter face, bright lip.
- `k.eye` / `cyc` cost about 500 triangles with nu=14: pass nu=10, and lay small extra eyes with `patch` (60 triangles).
- A crumbled outer edge must never cut deeper than the inner edge of its band: the ring turns inside out and shows holes. Run `check_backfaces.py`.
- `geode` funnels: the body behind must not reach into the cavity, and studs grow inside it: add a `nostuds` point.
- Star or slit mouths: put fangs down from upper edges and up from lower edges. Fangs that all point to the middle read as a mess.
- A long body makes the picture small (camera follows the longest side): curl the tail and stand the showpiece up.

## Zone 17 (Rune Ruins), as a set: `research/renders/blender/zone17.png`
- Seven pieces of one ruin, each a different body: broken tablet worn as a face by a low four-legged crawler, the snapped-off strip is its jaw (Runeling) / rune gate
  gone feral, boulder skull wedged in a ring of arch stones, knuckle-walking (Glyph Golem) / obelisk broken into three turned drums, stone slabs as feathers
  (Obelisk Owl) / viper wound round a broken pillar with a rattle of rune stones (Sigil Snake) / crystal ball that is one eye, held in the teeth of a stone crescent
  (Oracle Orb) / book lying face down as the body, a second book as the head, torn pages as the mane (Tomebeast) / wingless wyrm standing on its coil, two pairs of
  arms, two rune gates riding on the body, five standing stones behind the head (Arcane Wyrmlord). Boss: walking temple of stacked blocks.
- Mouths used: zigzag fracture with the broken edge as teeth; lowest arch stones as a jaw; beak of three closing talons round a lit crystal; rake of five fangs fanned out
  over a dropped jaw; crescent that bites its own eye; two book covers with lines of writing and a ribbon tongue; caliper tusks that close in front of the chin.
  Brows: none (carved frame lines), two chipped blocks, gold wedges longer than the head, slate V across the snout, broken stone lid with teeth, brass lids that run into
  horns, gold blocks round an upright third eye.
- One rune colour per species, always different from the stone: violet, orange, blue, amber, cyan, gold, ice blue. The boss keeps teal on sandstone.
- `helpers_z17.py`: `rune` (six invented glyphs, `GLYPH`, inlaid on any surface along a ray), `stone` (chipped, tapered block, 12 to 30 triangles), `arch` (ring stones),
  `lit` (eye on a front), `lens` (eye out of domes, about 115 triangles), `hook3` (claw, tusk, hooked bill), `page`, `chain`.
- `k.eye` costs 340 to 400 triangles; three of them were a fifth of the Wyrmlord. Use `lens`.
- Slab brows: the OUTER end must go up. For the right side (x > 0) that is a negative `ry`; positive gives a sad roof shape.
- Brow slabs lying along a flat snake head read as a hat or as sad lids: lay them ACROSS, in front of the upper eye, as a V.
- A tongue, chain or tail tip below z=0 lifts the whole model in `finish()` and the feet hover: check the lowest points of the parts.
- A stone crescent as a closed circle hides the shape: let both ends stand free of the ball.
- An open hand facing the camera waves hello, also when it is made of stone: turn the palm down and hook the claws forward.
- A regular fan of pointed slabs behind a head reads as a feather headdress: few, unequal, broken-topped stones.

## Zone 16 (Cloud Kingdom), as a set: `research/renders/blender/zone16.png`
- Seven uses of storm, gilt and marble: shelf cloud that crawls, a wide wedge (Fluffling) / gale hound whose body is a striped windsock on iron hoops (Zephyr Pup) /
  upright battering ram, thunderhead fleece, anvil brow, one horn regrown as lightning (Thunder Ram) / owl mantling on a broken column, head wrenched round, sprung
  trap ring behind it (Halo Owl) / hollow armour on a twister (Nimbus Knight) / griffin with a shoebill's clog of a beak (Storm Griffin) / serpent with a sundial for
  a face that walks on four of its six blade wings (Sunbeam Seraph; no angel, no human figure). Boss: gold armour full of cloud.
- Mouths used: ear-to-ear scoop with lightning bolts among the fangs; lips blown back off bare gums, tongue streaming sideways; notched goat bellow with a bolt for a
  tongue; W-shaped rip along the lower rim of the face disc; a biting crack across a SHIELD (the helmet has none); toothed clog beak with a gilded nail; broken
  marble rim as upper teeth over a bronze jaw with fire in it. Brows: cloud ledge, swept slabs that meet at a third eye, anvil, feather V, drooping visor, split V, dial bars.
- `helpers_z16.py`: `cloud` (faceted lumps in three tones, studs follow), `bolt` (3D lightning), `ribbon` (cloth streaming in the wind, 8 triangles a step), `column`
  (broken fluted marble), `quills` (flight feathers), `flat` (face layers on a flat front).
- Clouds stay hard with flat-shaded `hb.rock` lumps (nu 7 to 10), white on top only, slate below, and a dark body under them. No smooth balls.
- `geye` with a wide outline tears on a small round skull: use `k.eye` with width 2.2 x height, `rim=1.2`, tilt 25, and let the brow slab cover its top edge.
- A gold V on a helmet's forehead looks like known robot characters: dark drooping brow and side horns instead.
- A flame tongue hanging out of a mouth reads as a carrot: keep it inside the jaw, three colours. A brow that stands more than .3 off the face hides the far eye from the side.
- Lightning as a normal tube with points that step back crosses itself (0.2 to 0.3 % inside-out faces): `bolt` keeps every section square to its axis and always moves
  forward. `ribbon` flips too when its `side` runs nearly along the path: use `lath` blades there (the knight's crest went from 0.9 % to 0.01 %).
