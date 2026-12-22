# Snipe for Monsters — Roblox build spec (READ FULLY BEFORE WRITING CODE)

A Roblox tycoon/simulator in the style of "Snipe For Animals" (Marde Studios), re-themed with ORIGINAL
cute monsters. All art is built from Parts/MeshParts-free primitives in code (Block, Ball, Cylinder,
WedgePart, CornerWedgePart, Neon, materials, SurfaceGui/BillboardGui, ParticleEmitter, Beam, Highlight).
NO asset IDs (no rbxassetid:// decals/meshes/audio) because we cannot verify them. The only allowed
external content strings are `rbxasset://sounds/...` built-in sounds (wrap in pcall; failure is harmless)
and the default ParticleEmitter texture (leave Texture unset) or "rbxasset://textures/particles/sparkles_main.dds".

The game ships as a Rojo-style tree that we pack into a .rbxlx. Instance types by file name:
`X.server.luau` = Script, `X.client.luau` = LocalScript, `X.luau` = ModuleScript, a folder with `init.luau`
= ModuleScript with children. Plain folders = Folder.

```
src/ReplicatedStorage/Shared/            (Folder "Shared" in ReplicatedStorage)
    Config.luau        DONE  all data + layout + helpers (read it!)
    Net.luau           DONE  remotes (read it!)
    MonsterBuilder.luau      agent B
    ModelKit.luau            agent B  (blaster Tool, dummy model)
src/ServerScriptService/Server/          (Folder "Server")
    Main.server.luau         agent C
    DataService.luau         agent C
    GameService.luau         agent C
    PlotService.luau         agent A  (+ any helper modules A wants, e.g. Decor.luau, Lighting.luau)
src/StarterPlayer/StarterPlayerScripts/Client/   (Folder "Client")
    Main.client.luau         agent D
    Store.luau         DONE  (read it!)
    ModeController.luau      agent D
    WildRenderer.luau        agent D
    Effects.luau             agent D
    UI/init.luau             agent E  (+ child modules in UI/, e.g. Theme.luau, Hud.luau, Dice.luau, Card.luau, Panels.luau)
```

Requiring: server `require(game.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))`,
siblings via `script.Parent.X`. Client modules live in PlayerScripts.Client, so require siblings via `script.Parent`.
UI child modules: `require(script.Theme)` from UI/init.

Code rules: modern Luau (task.wait/task.spawn/task.delay, no wait()/spawn()/delay()); no deprecated APIs;
Enum.Font.FredokaOne for all text (Roblox simulator look) or Font.fromEnum(Enum.Font.FredokaOne);
pcall around DataStore and sounds; every connection cleaned up when the player leaves (server) or the
object is destroyed. Indices are 1-based everywhere. Nobody can run Roblox Studio here, so re-read your
code carefully for typos, nil access, wrong API names and wrong argument orders. Prefer simple, robust code.

## Core loop
1. SNIPE: from a glowing ledge at the front of your plot, aim a scoped blaster down a long lane of 12 biomes.
   Wild monsters wander in each biome. Hitting one in a biome you have Range for captures it.
   Biomes you lack Range for show "MAX RANGE" / red barrier and the hit is rejected.
2. LUCK ROLL: each capture rolls the gun's dice (`Config.Guns[g].dice` dice of type `diceType`, each die
   uniform in [Dice.min, 6]). luck = product of dice; Lucky Snipe (every `Config.LuckyN` hits) multiplies x3
   and guarantees at least size "Big". size = Config.RollTier(Config.Sizes, luck), mutation =
   Config.RollTier(Config.Mutations, luck). Client animates the dice landing one by one with the luck counter
   climbing, then shows a catch card (thumbnail via ViewportFrame, name, rarity, size/mutation tags,
   "[1 in N]" via Config.Odds, "+$X/s").
3. PEN: the catch goes into the first empty pen slot, else the backpack (max Config.BagMax), else auto-sold.
   Pen monsters stand on pedestals on your plot (visible to everyone) with a BillboardGui name + "$X/s",
   and earn cash every second. EQUIP BEST fills the pen with the highest earners. Sell stall sells backpack.
4. TRAIN: stand at the dummy; your blaster auto-fires every Config.TrainAutoGap, tapping fires faster.
   Each accepted hit adds `Dummies[dum].gain * rangeMul` Range. Range unlocks biomes (`Biomes[b].range`).
5. SHOP: blasters (more/better dice + zoom), dummies (more range per hit), pen slots (Config.Caps), codes
   (MONSTERS, LUCKY, BOOST). INDEX: catching all 6 species of a biome gives +15% cash permanently.
   FREE CHEST on the plot: 2x cash & 2x range for 10 min, 20 min cooldown. Offline earnings 50% up to 8h.

## World layout
6 plots side by side (Config.PlotOrigin(i), no rotation). Plot-local coordinates in Config.Layout.
Base plateau top Y=12 spanning x -60..60, z 0..120. Lane (Y=0 ground) runs from z=-8 toward -Z, 12 biomes
of 110 studs each (Config.BiomeZ(b)). Lane walkable band x -32..32; decorations x ±36..68.
Between neighbouring lanes: decorated scenery (shared band is fine). Each biome has a gate arch at its near
edge with a SurfaceGui sign ("CANDY CANYON — NEED 4K RANGE" / "OPEN") and a translucent red ForceField
barrier that disappears when the plot owner's range unlocks it.

## Remotes (Shared/Net.luau) and payloads
- `State` S->C snapshot (send on any change, max ~4/s, and at least every 1 s):
```
{ cash, income,          -- income = total $/s INCLUDING cashMul
  range, gun, dum, cap,
  pen = { Pet|false ... } (exactly `cap` entries; false = empty slot),
  bag = { Pet ... },
  idx = { ["s12"] = mutationBitmask, ... }   -- Config.IdxKey(s); bit (m-1) set when caught with mutation m
  lucky, boostEnd, chestAt,                  -- os.time() stamps
  cashMul, rangeMul, done,                   -- done = completed biome count
  unlocked,                                  -- number of biomes with range >= Biomes[b].range
  codes = { CODE = true }, seen = boolean, plot = plotIndex, serverTime = os.time() }
Pet = { id = number, s = species(1..72), z = size(1..8), m = mutation(1..6) }
```
- `WildSpawn` S->C: array of `{ id, s, b, x, z }` (plot-local spawn position on the lane). On join the
  server sends all of the player's wilds (Config.WildPerBiome per biome); after a capture it sends one
  replacement after Config.WildRespawn seconds (same biome).
- `WildRemove` S->C: id.
- `Notify` S->C: (text, Color3?) toast.
- `TrainHit` C->S: no args. Server accepts at most one per Config.TrainMinGap seconds per player.
- `Shoot` RemoteFunction C->S: (wildId) -> ShootResult
```
ok:   { ok=true, wildId, s, b, dice={int,...}, diceType, luck, lucky=bool, pet=Pet, first=bool,
        where="pen"|"bag"|"sold", soldFor=number|nil }
fail: { ok=false, reason="MAX_RANGE"|"COOLDOWN"|"GONE", need=number|nil }
```
  Server validates: wild exists and belongs to the player, player range >= biome range, cooldown
  (Config.ShotCooldown, allow 0.05 s slack). Client renders/moves wilds itself; server does not track positions.
- `Action` RemoteFunction C->S: (name, arg) -> `{ ok=bool, msg=string? }`
  names: "BuyGun"(gunIndex) "BuyDummy"(dummyIndex) "BuyCap"() "Place"(petId) "PickUp"(slot)
  "Sell"(petId) "SellAll"() "EquipBest"() "Chest"() "Code"(text) "Seen"()
  Place when pen full swaps out the weakest pen monster into the bag.
  BuyGun/BuyDummy may buy any tier above the current one.

## Server module APIs
PlotService (agent A):
- `PlotService.Init()` builds EVERYTHING static: Lighting (ShadowMap or Future, Atmosphere, Sky-less bright
  daytime is fine, Bloom, SunRays, ColorCorrection), Terrain Clouds, a huge ground under the map, all 6 plots
  with plateaus, ledges, pens (18 pedestals each; locked ones grey), booths (Gun Shop, Sell, Index) with
  striped awnings and signs, free chest, training range with dummy, plot sign with owner name, spawn
  locations, lanes with 12 detailed biomes, props, gates. Workspace folder `workspace.Plots` with
  `Plot1..Plot6` models/folders; each has attribute `Index`.
- `PlotService.Assign(player): number?` picks a free plot, sets `player:SetAttribute("PlotIndex", i)`,
  writes the owner name on the sign, and moves the player's RespawnLocation to that plot's SpawnLocation.
- `PlotService.Release(player)` clears the plot (sign, pen models, gates reset).
- `PlotService.RenderPen(plotIndex, pen, cap)` rebuilds pen monsters (MonsterBuilder.Build, scaled by
  Config.Sizes[z].scale * 1.0 on top of the base size), BillboardGui (name in rarity color, "$X/s" green,
  FredokaOne, UIStroke), pedestal colors (cap unlocked = bright, others grey + "LOCKED"). Slow idle spin is
  fine via a server-side heartbeat on the pen Root (or leave static; client may animate).
- `PlotService.SetDummy(plotIndex, dummyIndex)` swaps the dummy model (ModelKit.BuildDummy).
- `PlotService.SetChestReady(plotIndex, ready)` chest glow/sparkles on/off.
- `PlotService.SetRange(plotIndex, range)` updates that plot's gate signs/barriers.
- `PlotService.SpawnCFrame(plotIndex): CFrame`
- ProximityPrompts (built by A) carry attributes `Action` ("Shop"|"Sell"|"Index"|"Snipe"|"Train"|"Chest"|"Pen")
  and `PlotIndex`; pen pedestal prompts also `Slot`. Clients handle them locally
  (ProximityPromptService.PromptTriggered) and ignore prompts of other plots. Prompt HoldDuration 0,
  MaxActivationDistance ~12, RequiresLineOfSight false.

GameService / DataService / Main (agent C): Main requires PlotService, DataService, GameService, calls
PlotService.Init() then GameService.Init(). GameService owns per-player state (see snapshot), income ticks,
leaderstats (StringValues "Cash" and "Range" formatted with Config.Format), wild spawns, Shoot/TrainHit/Action
handlers, offline earnings on join, codes, chest, giving the blaster Tool (ModelKit.BuildBlaster(gun) into
Backpack AND StarterGear, replaced on upgrade, also on CharacterAdded), calling PlotService.RenderPen /
SetDummy / SetChestReady / SetRange. DataService: DataStoreService "SnipeForMonsters_v1", key "u_"..UserId,
load with retries, autosave every 60 s, save on PlayerRemoving and game:BindToClose; if DataStores are
unavailable (Studio without API access) keep playing in memory and warn once. Never trust client numbers.

## Shared models (agent B)
- `MonsterBuilder.Build(s, m): Model` — detailed blocky cute monster from Config.Species[s].feat and colors.
  Requirements: Model.PrimaryPart = part named "Root" (invisible, Transparency 1, size ~ footprint,
  bottom at the model's feet, pivot = Root.CFrame at FEET CENTER, front faces the Root's LookVector (-Z));
  ~7 studs tall at scale 1 (Mythic +30%, Legendary +15% baked in); Root.Anchored = true, every other part
  Anchored = false and welded into Root's assembly (WeldConstraint or Weld); all parts CanCollide=false,
  CanTouch=false, CanQuery=true, Massless=true, CastShadow true. Legs: parts named "Leg" each joined by a
  `Weld` named "LegWeld" (Part0 = body part, Part1 = leg) so the client can swing them by editing C0.
  Body group welded so that a part named "Body" exists (client bobs via a Weld named "BodyWeld",
  Part0=Root, Part1=Body; everything else above the legs welds to Body). Face: eyes with white sclera +
  black pupils + shine dot, mouth/teeth, blush, belly patch. Features per feat: ears, horns, antenna, spikes,
  tail, wings, spots. Legendary/Mythic wear a gold crown; Mythic gets a Neon aura ring and sparkle
  ParticleEmitter. Mutations: Silver (Metal, silver), Gold (Foil/ gold + light), Ruby (Glass red),
  Rainbow (tag every colored part with CollectionService tag "Rainbow"; client cycles hue), Galaxy (Neon
  deep purple + star ParticleEmitter). Mutations Gold+ get a ParticleEmitter on Root.
  Set attributes on the model: Species, Mutation. Must be cheap: <= ~35 parts.
- `MonsterBuilder.Scale(model, factor)` -> uses model:ScaleTo(model:GetScale()*factor).
- `ModelKit.BuildBlaster(gunIndex): Tool` named "Blaster", RequiresHandle, CanBeDropped=false, Handle +
  welded detail parts (barrel, scope, stock, Neon accent in Guns[g].color), Grip set so it's held like a rifle.
  Attachment named "Muzzle" in Handle at the barrel tip (client uses it for tracers).
- `ModelKit.BuildDummy(dummyIndex): Model` training dummy (post, body, head, bullseye) in Dummies[d] color
  and material, PrimaryPart "Base", pivot at ground, faces +Z, Attachment "Target" in the chest part.
- `ModelKit.BuildDie(diceType)`? not needed (dice are UI).

## Client APIs (agents D and E)
Client/Main.client.luau (D): requires Store, UI, Effects, WildRenderer, ModeController; calls
`UI.Init()`, `Effects.Init()`, `WildRenderer.Init()`, `ModeController.Init()` in that order.

UI (agent E) — Client/UI/init.luau, a ScreenGui "SnipeUI" (ResetOnSpawn=false, IgnoreGuiInset=true,
ZIndexBehavior Sibling) built in code, Roblox-simulator style (FredokaOne, thick black UIStroke on text and
buttons, UICorner, UIGradient, chunky bright buttons, bounce tweens), scaled for phones (UIScale from
viewport). Must work on touch and mouse. Listens to Store.Changed for HUD.
- `UI.Init()`
- `UI.Bind(name, fn)` — UI calls these: "Shoot"(), "Zoom"(factor:number), "Mode"(mode:string)
- `UI.SetMode(mode)` "base"|"snipe"|"train" — show snipe controls (big SHOOT button bottom-right, zoom +/-),
  train controls ("TAP TO TRAIN FASTER!", dummy upgrade button), base controls (EQUIP BEST).
  Mode tabs BASE / SNIPE / TRAIN at bottom centre call Bind "Mode".
- `UI.SetZoom(z, maxZ)`; `UI.SetScope(on)` full-screen scope vignette (black around a circle) + red crosshair.
  Crosshair also visible when not scoped in snipe mode.
- `UI.SetAim(info|nil)` info = { name, rarity, distance, locked, need } — label under crosshair
  (rarity pill colored) or red "MAX RANGE — Need X Range".
- `UI.HitMarker()`
- `UI.Float(worldPos: Vector3, text, color?)` floating text that rises and fades (project with camera).
- `UI.Toast(text, color?)`
- `UI.ShowRoll(result, onClosed)` dice animation + catch card (ViewportFrame thumbnail using
  MonsterBuilder.Build), buttons EQUIP BEST (Action) and NICE!; calls onClosed when dismissed.
- `UI.OpenPanel(name, arg)` names: "Bag", "Shop", "Sell", "Index", "Help", "Pet"(slot). Panels call the
  `Action` remote directly and show its msg. Help opens automatically when snapshot.seen == false (then Action "Seen").
- `UI.IsBusy(): boolean` true while a panel, roll or card is open.
- HUD: top-centre progress bar "NEXT: <BIOME> range / need", LUCKY SNIPE x/20 pill (glows when ready),
  cash ($ big green, "+$X/s" under it, predicted via Store.Cash()), Range, boost timer, left-side
  square buttons Bag / Shop / Index / Sell / Free chest timer. Toast when a new biome unlocks.
  ViewportFrame thumbnails are cached per (s,m).

ModeController (D): camera + input + modes.
- base: normal Roblox character control & default camera.
- snipe: teleport HRP to SnipePad facing -Z, anchor HRP locally, disable PlayerModule controls, equip
  Blaster, Camera Scriptable at plot-local SnipeCam, yaw/pitch from drag (touch & mouse; drag anywhere not on
  UI; sensitivity scales with 1/zoom), pinch / mouse wheel / UI zoom buttons, FieldOfView = 70/zoom clamped
  to [1, Guns[gun].zoom]. UI.SetScope(zoom >= 2). Every 0.1 s raycast from screen centre (RaycastParams
  whitelist WildRenderer.GetFolder()) -> UI.SetAim. Shoot (button, tap without drag, Space, mouse click):
  cooldown, Effects tracer from blaster Muzzle (or camera offset) to hit/far point, sound, then if a wild
  is hit -> Shoot remote -> ok: WildRenderer.Remove(id, true), UI.HitMarker, UI.ShowRoll; fail MAX_RANGE ->
  UI.Toast red. Escape/BASE exits: restore camera, controls, unanchor.
- train: teleport to TrainPad facing the dummy, controls disabled, Scriptable camera from TrainCam looking at
  TrainLook, equip Blaster, auto-fire every TrainAutoGap + tap/click/Space fire (min 0.11 s): TrainHit remote,
  Store.AddRange(gain*rangeMul), Effects tracer to dummy "Target", dummy wobble (local), UI.Float "+X".
- Prompts: handle ProximityPromptService.PromptTriggered for own plot: Shop/Sell/Index -> UI.OpenPanel,
  Snipe/Train -> mode, Chest -> Action "Chest", Pen -> UI.OpenPanel("Pet", slot) or "Bag" if empty.
- Respawn safe: rebind on CharacterAdded; leave snipe/train if character dies.

WildRenderer (D): listens WildSpawn/WildRemove; builds MonsterBuilder models (scale 1.0, already sized)
in a local Folder `workspace.ClientWild` at plotOrigin + (x,0,z); each model has attribute WildId; they wander
(random targets inside the biome: x in ±(LaneHalf-4), z within the biome inset 6), walk speed 4-9 studs/s,
face movement, swing legs (LegWeld C0), bob body (BodyWeld C0), pause sometimes. Hidden/removed on capture with
Effects.Burst. Also runs the "Rainbow" CollectionService hue cycler for every tagged part in the game.
API: `Init()`, `GetFolder()`, `Remove(id, burst)`, `Get(id) -> {s,b,model}`.

Effects (D): `Init()`, `Tracer(fromPos, toPos, color?)` (Neon part or Beam, fades 0.15 s),
`Burst(pos, color, scale)` (confetti cubes or ParticleEmitter:Emit), `Sound(name)` names
"shoot","hit","miss","die","land","cash","win","err","train","click" using rbxasset://sounds/ files
(e.g. electronicpingshort.wav, button.wav, swordlunge.wav, clickfast.wav, collide.wav), pcall-safe.
