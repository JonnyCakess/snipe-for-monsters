# Art direction v18: "the world must look as good as the monsters"
User, Dec 22: "I also need the whole look of the game while your playing to look better... look at top Roblox games like snipe for animals, I want my game to have that
same visuals. Our game looks plain like the graphics, I need those fixed."
References: research/look/sfa_*.jpg (Snipe For Animals, frames of the user's own video) and research/look/our_screens.jpg (the user's screenshots of OUR game in real
Roblox, oldest first; trust these over our offline renderer, which is prettier and paler than Roblox). Do not copy their assets, logos or map piece by piece: match the QUALITY.

## What is wrong today
1. Ground: one flat neon green everywhere, no value or hue variation, no paths, no edges, no detail at foot level.
2. Hills and walls: long bare steps with a few green boxes. SFA: slopes full of chunky trees, bushes, rocks and theme props, brown cliff with grass hanging over it.
3. Light: pale, low contrast, hazy sky. SFA: deep blue sky, crisp white clouds, warm sun, clear shadows, studs that catch light.
4. Props are single boxes with one colour. SFA: layered shapes, darker base and lighter top, big readable silhouettes.
5. Effects are small and thin. SFA: big graphic shapes, ink-like strokes, strong poses and colour.
## Rules
- LEGO studs on everything solid (Plastic + Studs), chunky toy shapes, no checkerboards, no smooth grey parts. Scary-fun monsters are the stars: the world is rich but calmer
  and slightly less saturated than them; monsters and signs must stay the most readable thing in every view, above all in the scope.
- Colour: each surface gets 3 steps (light top, mid, dark base) and a shift in hue (warm light, cool shade). Greens go from yellow-green to deep green, never neon.
- Composition: big shapes first (hill line, gate, landmark), then medium (trees, rocks, stalls), then small (flowers, pebbles, tufts) in clusters with empty space between.
- Nothing that looks AI-made: no glow or sparkle on everything, no even spacing, no random scatter.
- Fixed by the user: one lane; plots in one row with the big grass gap to the lane (keep it walkable, dress it lightly); no tunnels or caves on the front wall; no sniping pads;
  leaderboards right of the lane; signs face the lane; nothing may block signs, prompts, paths, shots, spawn, pets or eggs. research/renderer/check_v8.py --refresh must pass.
- Phones: whole view under 500k triangles including monsters, about 500 draw calls. Count parts before and after; share meshes and colours, no shadows on small things, detail
  tiers through Client/FxTier, nothing animated far away.
- Not possible: uploading images or using asset ids. Blender models are possible, through packs the user imports (Shared/ModelImport.luau); always with a good block fallback.
## Who owns what (re-read files before editing, keep edits in others' files tiny)
- LIGHT: Server/Atmosphere.luau, Client/Grade.luau, Client/GradeData.luau, lighting part of pack.py.
- WORLD: Server/Decor.luau, Server/DecorExtra.luau, looks (not layout or logic) in Server/PlotService.luau and Server/PlotSigns.luau.
- PROPS: new Shared/PropKit.luau, tools/blender/props*.py, models/props, prop kind in Shared/ModelImport.luau and pack_models.py; zone dressing of the lane (biome part of Decor: agree
  through a new Server/ZoneDress.luau that Decor calls).
- VFX: Client/Effects.luau visuals, new Client/Vfx.luau, impact and catch parts of BulletCam/Cinematic/EggShow, training hits, coins.
Everyone: compile with /tmp/luau/luau-compile --null <abs path>; run the suites in tests/ that touch your files; before/after renders from the player's real camera heights into
research/renders/v18_<name>_*.png, LOOK and improve at least three times; no pack.py output shipping, no git, no browser, no control of the user's computer; update README briefly.
