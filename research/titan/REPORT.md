# PROJECT TITAN: state of every phase (v32, Dec 27)
"Tested" = automated tests on the real game scripts outside Roblox. Nothing here has been seen in real Roblox by Claude.

| Phase | State |
|---|---|
| 0 audit | done (HANDOFF v29, SPECIES_REPORT.csv) |
| 1 rigs | made and tested for 150 of 150: 69 full legs, 28 mixed, 23 short feet, 30 legless with a spine. NEEDS THE IMPORT IN STUDIO. Debug view: workspace attribute TitanDebug = true (Studio), colour sheets: tools/titan/sheet.py |
| 2 walking | done, needs bones: planted feet, two-bone legs, stride fitted to the leg, steps when turning on the spot |
| 3 gaits | done: stomper, walker, runner, hopper, stalker, scuttler, slider, floater |
| 4 personality | done: 14 idle moves, one signature per species, naps; quiet about two thirds of the time |
| 5 secondary motion | done: head, jaw, tail, arms, wings, spine (bones); hit, near miss, held |
| 6 capture | done: digs in, is pulled up, tips, spins faster; how long it resists depends on its kind |
| 7 egg hatching | done: camera backs away by size, claws through the shell; rarity, size and mutation looks were there already and are kept |
| 8 own entrances | done: eight, by the way it walks; all on the same times |
| 9 world | done: footsteps, pen pets, the two pen eggs act differently, boss stands on its legs |
| 10 performance | distance levels in place: full / limbs every other frame / whole body only / still. Real frame times on a phone: NOT MEASURED, needs Roblox |
| 11 regression | all suites pass; the look in Roblox is the owner's review |

Known limits: 24 of 150 have a jaw that opens; no eyelids or ears of their own; a few short-legged ones slip a little (1 % of the way on average).
Rollback: commit 6d5e056 = v28.1. Without the bone meshes every monster moves as a whole body.
Import order: TITAN_test_4.glb first; then the six TITAN_pack files.
