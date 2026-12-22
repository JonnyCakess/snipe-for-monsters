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
