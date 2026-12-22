# Brief for a zone builder (Blender, headless)
Make the 7 monsters of one zone (the 8th, the boss, is done) for the Roblox game in /home/claude/sfm.
User's words: "more scarier, not cute monsters", "everything to have the lego studded textures". They love zones 1 and 2.

Read first: research/BLENDER_STYLE.md, tools/blender/legokit.py, helpers_zone.py, scripts sporepuff.py, morelbeast.py, truffle_troll.py and
your zone's boss. Look at research/renders/blender/zone*.png and heroes.png. Species data: Config.luau (colours, rarity, gait), block versions
in MonsterBuilder.luau, sizes in tools/stud_sizes.json. Keep each monster's identity and main colours.
- Mean: glowing eyes, jagged teeth, claws, strong silhouettes. Rarer = more impressive; the boss stays the most impressive.
- Each has its own silhouette, body plan and face. No repeats of designs, mouths or brows from other zones (list in BLENDER_STYLE.md).
- No blood or gore (kids' platform). Original designs only, nothing that resembles a known character.
- Front = -Y, up = +Z, opaque, at most 6000 triangles after finish(). Real studs on most big surfaces, none on eyes and mouths.
- One script each: tools/blender/<name>.py, kit name "S033_Gumdrop_Gob" style (3-digit id, underscores).
  k.finish(R+'/models/monsters',light=.7); k.shots(...) to research/renders/blender/<name>.png.
Work: iterate with FAST=1, LOOK at every picture, fix black overlap patches, floating parts, buried eyes, missing studs, weak shapes; two or
more critical passes each. Then one full-quality run each, through the shared queue so that only one runs on this 2-core machine:
  flock /tmp/sfm_render.lock timeout 900 python3 tools/blender/<name>.py      (run it in the background and wait for it)
Use your own temp folder. Do not edit legokit.py except for a clear bug (small, backward compatible).
End: add a short section for your zone to BLENDER_STYLE.md (designs, mouths and brows used, new traps); make a labelled contact sheet
research/renders/blender/zoneNN.png (8 monsters with the boss, 4 columns, names under each) and look at the set.
Do not edit game code, run pack.py or pack_models.py, push to git, use a browser or control the user's computer.
Report briefly: triangles and studs per model, weak ones, what you could not verify.
