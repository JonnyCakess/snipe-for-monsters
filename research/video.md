# Snipe For Animals — findings from REAL gameplay footage (user-supplied video, 45 s, 1920x1032)
Frames: /home/claude/sfm/research/frames/ (sheet2.jpg = 1 frame/s with timestamps; hi_*.jpg and z_*.jpg = full-res
key frames). LOOK AT THE FRAMES YOURSELF with the Read tool (it shows images): hi_18 (catch reveal), hi_21 (pen +
YOU CAUGHT banner + HUD), hi_22/23/25 (training HUD), hi_31 (dice), hi_40 (reveal), z_11.5 (luck counter + biome
banner), z_14 (egg), z_27 (scope), z_35 (special catch), z_41 (Gun Shop). THIS OVERRIDES the text research where
they disagree.

## Typography (IMPORTANT correction)
- NOT all caps. Mixed case where the game uses it: "Shop", "Index", "Gun Shop", "Luck x1", rarity names
  ("Uncommon", "Rare", "Secret"), biome banner "Farm", gun names "Longhorn". ALL CAPS only for: "RANGE:", "NEXT:",
  biome name after NEXT ("CIRCUS"), "SHOOT AN ANIMAL!", "LEAVE", "DETAILS", "EQUIP", "EQUIPPED", "FREE",
  "LUCKY SNIPE", "MAX RANGE", "YOU CAUGHT", caught-name ("GOLD LARGE COW"), size words ("BIG", "LARGE",
  "MASSIVE"), "BIG!" popups.
- Font: rounded heavy (Fredoka One look). Every text has a thick DARK outline (near-black/dark navy, ~3px) and
  often a gradient fill.

## HUD (normal / training)
- TOP CENTRE, three lines:
  1. red crosshair icon + "RANGE: 10.8M" — "RANGE:" white, number RED (ff3b3b→c41f1f gradient), when 2x train
     active append " x2" in red. Large (~44px at 1080p).
  2. "NEXT: CIRCUS" — "NEXT:" white, biome name RED. (~32px)
  3. progress bar: wide (~33% screen width) pill, near-black fill (#1d1d26) with dark outline, RED fill bar
     growing from the left (rounded), white centred text "10.8M / 40M".
- 2X TRAIN: a PURPLE CIRCLE button (~90px) with a yellow pointing-hand glyph and white "x2" at its bottom-right;
  in training it floats right of centre below the bar (≈ x 62%, y 40%).
- TOP RIGHT: Lucky Snipe card: purple gradient banner (8a3cff→c05bff) with a big green four-leaf clover icon
  overlapping its left edge, text "LUCKY SNIPE" white; under it a small dark pill "◎ 14" (counter); under that a
  blue rounded "DETAILS" button (5ab0ff→2a7fe0, dark outline).
- LEFT, vertically centred: two square icon buttons stacked (~95px): "Shop" (red shopping basket icon, label
  "Shop" under the icon in white with dark stroke) and "Index" (blue book icon, label "Index"). Buttons have a
  dark rounded-square backing with a thin green rim.
- RIGHT, vertically centred: one square button, orange/yellow rounded square with a BLUE PAW icon (= my
  animals / pets).
- BOTTOM LEFT: red crosshair icon + range number in red ("10.8M", "0 (x2)") + a grey gear icon (settings).
- BOTTOM CENTRE (training/sniping): wide red-pink rounded button "LEAVE" (white text, dark stroke), half off
  the bottom edge.
- Floating training numbers: red "+258K" with a small red crosshair icon to its left, rising above the dummy.
- No visible cash counter on screen in any frame (cash lives in leaderstats).
- Pen animal labels (BillboardGui, small): "Cow" / "BIG" / "$12/s"; "Chick" / "$2.1/s" — white/green text with
  dark stroke, no background.
- Other players: billboard with circular avatar head-shot, name above, "$388T/s" below.
- World "MAX RANGE" billboard: red crosshair icon + "MAX RANGE" red gradient text, in the lane.
- Lane biome banner: dark translucent rounded bar with small icons either side and biome name ("Farm").

## Scope view (z_27)
- Everything outside a big circle is PURE BLACK; circle has a thin dark rim; thin black crosshair lines span the
  whole circle (horizontal + vertical), no red dot. Scene inside slightly darkened.
- "SHOOT AN ANIMAL!" big white text with dark stroke at the very top centre.
- World labels on animals show their rarity ("SECRET") in rarity colours, "MAX RANGE" marker red.

## Catch sequence (THE BIG ONE — happens in the 3D world, not in a window)
1. Shot: big white muzzle flash / impact flash; camera cuts to a view of the hit animal in the lane.
2. Dice phase (hi_31, z_11.5): a swirling white/dark portal vortex around the animal; top centre: clover icon +
   "Luck x1" + clover icon (green text "Luck", value grows; big values like "x144,000" get a RAINBOW gradient);
   a ROW of chunky pixel-style dice across the lower-middle of the screen (rainbow dice, gold dice, white dice;
   ~90px, slightly rotated, with pixel highlight); new dice tumble in and land; each landed die pops a purple
   "x5" (its value) above it. The world stays visible (only slightly darkened).
3. Egg phase (z_14): the animal becomes a big VOXEL EGG sitting on the ground at that spot, patterned in the
   animal's colours (cow → white with black patches), light rays behind it, sparkles. Text: "[1 in 68]" above
   it (light-blue fill, dark stroke, big), size word below it ("BIG" green), and small "BIG!" popups beside.
   Egg wobbles, then bursts in a white flash.
4. Reveal (hi_18, hi_40): the actual animal model stands where the egg was, with rays and confetti. Text:
   big mutation+name at the top ("GOLD COW" gold gradient, "RUBY T-REX" pink gradient; normal = white),
   rarity under it in rarity colour ("Uncommon" green, "Secret" grey), "+$126/s" white near the bottom, size
   word BIG at the very bottom ("LARGE" blue gradient, "MASSIVE" yellow→orange gradient).
5. After: back to normal view; a TOP-CENTRE banner remains a few seconds: mint-green rounded panel with dark
   outline, big clover icon overlapping its left side, "YOU CAUGHT" small dark text, "GOLD LARGE COW" big in the
   mutation colour, "1 in 3,333" white. (hi_21)
6. Very rare catches get a cinematic: camera flies along the lane, huge "RUBY EMPEROR!" text, "MASSIVE!!".

## Gun Shop window (z_41)
- Window: dark body (#1f2a22-ish near black) with dark outline and rounded corners; GREEN header bar with
  diagonal light stripes, title "Gun Shop" (white, dark stroke) on the left, red square X button on the right.
- Horizontal scrolling row of tall cards (~3 visible), scrollbar pill under them.
- Card: background = rarity gradient (Uncommon green, Rare blue, Legendary orange, Epic/Mythic purple), name on
  top (white, dark stroke), rarity word under it, a big 3D render of the gun (ViewportFrame), a dark pill with
  the dice icons (gold dice / white dice icons), and a wide button: white "EQUIP", blue "EQUIPPED", price for
  not-owned (green). Selected/equipped card has a white border.

## World look
- Roblox STUDS everywhere (Lego look): use Part.TopSurface = Enum.SurfaceType.Studs (works on Plastic/
  SmoothPlastic) — ground, walls, trees.
- Ground is a 2-tone CHECKERBOARD (bright green #3fe03f / #2fc42f tiles, ~8 studs), sand biome yellow
  checker, etc. Lane walls: brown dirt brick blocks with grass tops; dark cave arches outlined in light blue.
- Trees: voxel (block canopies), palm trees in sand biome, candy-cane props.
- Pen: wooden fence around animals; pedestals not obvious (animals stand on the stud floor).
- Gun Shop: wooden stall with GREEN/WHITE striped awning, guns on wall racks.
- Free chest: gold/orange voxel chest with "FREE" label and "Ready to claim!".
- Training: dark navy table with yellow edge trim; player stands behind it shooting the dummy.
