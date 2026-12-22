# SPEC3 — "make it look exactly like Snipe For Animals" (v3)

Read in this order: /home/claude/sfm/research/REFERENCE.md (and OPEN the reference images for your area with
the Read tool — they are real gameplay frames), SPEC2.md, then your files. The user rejected v2 as "AI slop".
Match the reference images as closely as Roblox parts/GUI allow. When in doubt, copy what the image shows;
remove anything the reference doesn't have. Keep our own name/monsters/gun names (no copied logos/images).
v2 code is integrated and compiles — keep public APIs working unless this spec changes them. Every file must
pass `/tmp/luau/luau-compile --null <abs path>` (run from /tmp). Nobody can run Studio.

## New contracts
### Robux (Config — SERVER owns Config edits for this section)
`Config.Products` = array of developer products, each
`{ key="Range1", section="Range"|"Money"|"Dice"|"Lucky"|"Egg", name="Range Pack", robux=32, id=0,
   amount=..., dice=diceTypeIndex?, tag="Good Value"|"Most Value"|nil, egg="Scaled"|"Rainbow"|nil }`
(id = 0 placeholder: the developer pastes real IDs from Creator Hub). Range/Money amounts scale with the
player's progress (server computes: e.g. Money = income × seconds, Range = current next-biome gap × k).
`Config.Gamepasses` = `{ {key="x2Cash", name="x2 Cash", desc="Double cash from every animal", robux=149, id=0},
{key="x2Range", ..}, {key="x2Luck"?..} }`. `Config.GiftEnabled = false` (GIFT! button shows "Coming soon").
Server: MarketplaceService.ProcessReceipt grants products (idempotent by PurchaseId stored in profile);
UserOwnsGamePassAsync on join + PromptGamePassPurchaseFinished. Client: if id == 0 show a toast "Set this
product's ID in Config.Products" instead of prompting. Remote/Action: client prompts directly via
MarketplaceService:PromptProductPurchase(player, id) / PromptGamePassPurchase.
Dice upgrades: snapshot `diceUp = {0,0,0,0,0}` counts per Config.Dice type (max 8 each); extra dice are
ADDED to the gun's dice set when rolling (total dice capped at Config.MaxDice = 8 → highest types win).
Lucky Snipe: snapshot `luckyCharges` (number). Every Config.LuckyN catches grants +1 charge; Robux packs add
charges; when luckyCharges > 0 the next catch consumes one (x3 luck, "LUCKY SNIPE!" banner during the roll).
HUD shows "⊙ N" (charges); "N READY" when > 0. Keep snapshot `lucky` (progress to next free charge).
Eggs (Scaled/Rainbow): grant a roll like the quest egg (ShowRoll result with dice = {}).
### Tutorial objective
Snapshot `objective = { text = "SHOOT AN ANIMAL!", target = "snipe"|"dummySign"|"gunShop"|"train"|"pen"|nil }`
from a server-side step machine (1 shoot an animal → 2 buy a training dummy → 3 train to 25 range → 4 buy a
new gun → done (nil)). Persist `tutorial` step in profile. Client HUD shows the text top centre in base mode
and CONTROLS draws a bouncing yellow arrow above the world target (PlotService gives targets as plot parts
named "ObjSnipe","ObjDummySign","ObjGunShop","ObjTrain","ObjPen" — WORLD must create these anchors).
### Chat + announcements
Server fires `Announce` (existing) with kind "spawn" when a Mythic+ wild spawns ("A Cosmic Thunder Dragon is
spawning in Myth!") and kind "catch" for rare catches. CONTROLS posts every Announce into chat with
TextChatService (TextChannels.RBXSystem:DisplaySystemMessage with rich text colour); HUD shows kind "spawn"
as big white text top centre for 4 s.
### Hotbar (custom)
HUD disables CoreGui Backpack and draws the custom hotbar: slot 1 = Blaster (equips the tool), slots 2..10 =
first 9 bag animals (icon + "$X/s"); clicking/number key on an animal slot calls Action "Place"(petId).
### Plot billboard
WORLD: BillboardGui over each owned plot with avatar head-shot ImageLabel (Players:GetUserThumbnailAsync,
HeadShot, Size420x420 — pcall), name, "$X/s" — SERVER calls `PlotService.SetPlotIncome(plotIndex, incomePerSec,
mult)` once per second when it changes.
### Pen
Pen pets stand freely inside the fenced pen: PlotService.RenderPen places up to cap models on a jittered grid
inside the pen rectangle (no pads), each with the stacked small BillboardGui (mutation caps / name / size caps /
$/s). Fence style by cap tier as v2.
### Remove
Gates, barriers, gate signs, biome arches over the lane, lamp posts, paths, pad tiles, sphere hills, the 2X
TRAIN poster clutter (2X TRAIN stays as the purple circle button in the training HUD only), any decor not in
the reference.

## Ownership
- WORLD-PLOT: Server/PlotService.luau, PlotSigns.luau, Build.luau (add-only helpers), Atmosphere.luau
- WORLD-LANE: Server/Decor.luau, DecorExtra.luau (lane valley, biome props, surroundings/cliffs)
- SERVER: Server/GameService.luau, DataService.luau, Main.server.luau, Shared/Config.luau (Products/
  Gamepasses/MaxDice/tutorial additions only — keep everything else)
- HUD: Client/UI/init.luau, Hud.luau, Popups.luau, Theme.luau, Widgets.luau (add-only), Thumbs.luau, new
  Client/UI/Hotbar.luau
- MENUS: Client/UI/Panels.luau, PanelKit.luau, PanelShop.luau, PanelAnimals.luau, PanelIndex.luau,
  PanelQuests.luau, Dice.luau, Card.luau, + new Client/UI/PanelRobux.luau
- CONTROLS: Client/Main.client.luau, ModeController.luau, WildRenderer.luau, Effects.luau, Cinematic.luau
- MODELS: Shared/MonsterBuilder.luau, ModelKit.luau
