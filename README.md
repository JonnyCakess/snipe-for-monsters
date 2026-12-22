# Snipe for Monsters (Roblox)

## Play it in Studio
1. Open Roblox Studio on a computer.
2. File > Open from File > `SnipeForMonsters.rbxlx`.
3. Press Play. The map builds itself from code on start (a few seconds).

## Saving
Game Settings > Security > turn on "Enable Studio Access to API Services". Without it the game runs but doesn't save.

## Set up the Robux shop (your own products)
Robux purchases need products created on YOUR game:
1. Publish the place (File > Publish to Roblox).
2. Creator Hub (create.roblox.com) > your experience > Monetization:
   - Developer Products: create one per entry in `Config.Products` (Money1-4, Range1-3, DiceGold/Rainbow/Void/Glitch,
     Lucky1/3/10, Scaled1/3/10, Rainbow1/3) with the listed Robux price.
   - Passes: create x2 Cash, x2 Range, x2 Luck.
3. Copy each ID into the matching `id = 0` field in ReplicatedStorage > Shared > Config
   (`Config.Products` and `Config.Gamepasses`), then publish again.
Until an ID is set, the button shows a reminder in the live game. In Studio it grants the item for free so you can test.

## Admin menu
A crown **ADMIN** button (right side, under the paw button) opens the admin panel; on a computer **F2** also toggles it.
The button only appears for admins, and the server checks every admin request again, so other players can't use it.

Who is an admin:
- If the game belongs to your Roblox account: you (the owner).
- If the game belongs to a group: the group owner, plus members whose group rank is at least `Config.AdminMinRank`
  (default 255 = owner only; e.g. set 254 to include the rank below the owner).
- Anyone whose UserId is in `Config.Admins`.
- In Roblox Studio, everyone who presses Play (so you can test it).

To add admins, open ReplicatedStorage > Shared > Config and fill in `Config.Admins`, e.g.
`Config.Admins = { 12345678, 87654321 }` (the number in someone's profile link, roblox.com/users/**12345678**/profile).
Then publish again.

Tabs:
- **PLAYERS**: everyone in the server with cash, range and plot. Tap players to select them for GIVE. **KICK** and
  **RESET** (wipes all of that player's progress except their tags; asks for confirmation). Admins can't kick or reset other admins.
- **GIVE**: choose who gets it (ME, ALL, the players you selected, or type part of a name), then give cash, range,
  Lucky Snipe charges, dice upgrades, Monster Eggs / Rainbow Eggs (they hatch automatically), a specific monster
  (search by name or biome, pick size and mutation; it goes into the backpack, or the pen if the backpack is full), or
  turn the x2 Cash / x2 Range / x2 Luck game pass effects on/off for this session (not saved). Amounts accept 5M,
  2.5B, 1e15 and so on; a negative amount takes cash or range away.
- **LUCK**: server luck x2 to x1000 for 1 minute to 24 hours, for THIS SERVER or ALL SERVERS. Every catch's luck is
  multiplied (on top of dice, Lucky Snipes and x2 Luck). Everyone sees a green SERVER LUCK banner with a countdown.
  Starting new luck replaces the old one. STOP LUCK turns it off.
- **BROADCAST**: a message (up to 200 characters) shown to everyone as a big ANNOUNCEMENT banner and as a chat
  line, in this server or all servers. It always goes through Roblox's text filter first; if the filter is down,
  the message is not sent.
- **SERVER**: uptime, player count, current luck, weather, server version, start GOLDEN SUN / BLIZZARD now or end the
  current weather event, and a log of recent admin actions.
- **TAGS**: give or remove player tags (see "Tags" below) for anyone in the server (tap them) or for someone who is
  offline (type their username or UserId and press FIND), and choose which of their tags is shown.

ALL SERVERS (luck and messages) uses MessagingService, so it only works in the published game (Studio tests only
change the Studio server). A global luck is also saved (DataStore `SFM_Admin`), so servers that start later still
get it until it ends; that needs "Enable Studio Access to API Services" / a published game like saving does. Every
admin action is printed in the server output as `[SFM ADMIN] ...`; set `Config.AdminLogAllServers = true` to also
send the activity log to admins in other servers.

## Tags
Players can wear a tag like **[OWNER]**, **[DEV]**, **[ADMIN]**, **[MOD]**, **[CREATOR]** (content creator), **[TESTER]**,
**[OG]** or **[VIP]**. Everyone sees it as a small coloured pill above the player's head, before their name in chat
and on the leaderboards. If a player has several, the highest one is shown (OWNER > DEV > ADMIN > MOD > CREATOR >
TESTER > OG > VIP) unless they pick another one: the **TAG** button in the How to Play window (gear icon) cycles
BEST / each tag they have / HIDDEN.

Who gets which tag:
- **Automatic**: OWNER = you (or the group owner if the game belongs to a group). ADMIN = everyone the admin menu
  counts as an admin (in Studio that is every tester). VIP = players who own a game pass listed in
  `Config.VipTagPasses` (e.g. `{ "x2Cash", "x2Luck" }`; empty by default) or a pass with key `VIP`. OG: see below.
- **Admin menu > TAGS**: tap a player (or type a username / UserId for someone offline, then FIND) and tap a tag to
  give it or take it away. Tags given here are saved (DataStore `SFM_Tags`), work in every server, have no end date
  and stay until an admin removes them, even if the player's progress is reset. Only the OWNER can give or remove
  OWNER, ADMIN and DEV; any admin can give the others. Automatic tags and tags from Config can't be removed here.
  A manual ADMIN or OWNER tag is only a name tag: it does NOT give admin powers (use `Config.Admins` for that).
- **In Config**: `Config.TagAssignments = { [12345678] = { "DEV" }, [87654321] = { "CREATOR", "TESTER" } }`
  (UserIds), then publish. These can only be removed by editing Config.

OG: to hand it out yourself, just give it in the TAGS tab. There is also an automatic option, OFF by default:
set `Config.OGCutoff` to a date as an os.time() number (UTC seconds, e.g. `1767225600` = 1 Jan 2026) and every
player whose first visit was before that date gets OG. Careful: a date in the future gives OG to EVERYONE who joins
until then. First visits are recorded from this update on; players from before it count from their last visit
(never earlier), so nobody gets OG by accident.

New tags: add a line to `Config.Tags` (id, text, colours, chat colour, priority, `ownerOnly`). Never rename the id of a
tag you have handed out (saved tags use the id). In Studio, tags given from the menu are only kept for that test
(Studio never changes the live tag DataStore); the published game saves them.

## Controls
- Follow the orange path to the sniping ledge at the head of the canyon and stand on your own pad (it shows your name), or use its Snipe prompt. Step into the white dashed ring on your plot to train. You can't walk while sniping or training.
- PC: move the mouse to aim (the cursor is locked to the crosshair), left click or Space to shoot. W/S, the wheel or the left slider zoom: the scope glides down the lane through the zones up to your MAX RANGE. Hold Left Alt or the right mouse button to free the cursor for the UI. Q or LEAVE exits. Keys 1-0 use the hotbar.
- Phone: drag to aim, the slider (or pinch) to zoom, tap or SHOOT to fire.
- Training: a 2X TRAIN bubble pops up every 10-15 seconds and stays for 4-5 seconds. Tap it for 15 seconds of double rewards.
- Wooden signs buy dummy and pen upgrades. The Monster Hunter on the sniping ledge gives daily quests. The Gun Shop sells blasters.
- Codes (bottom of the Shop): MONSTERS, LUCKY, BOOST.

## Sounds
All game sounds live in one table, `SOUNDS` in `StarterPlayer/StarterPlayerScripts/Client/Effects.luau`. They use only
Roblox's built-in sound files (the ones every Roblox client ships: `volume_slider.ogg`, `action_jump.mp3`,
`action_jump_land.mp3`, `action_get_up.mp3`, `action_falling.ogg`, `action_swim.mp3`, `impact_water.mp3`,
`impact_explosion_03.mp3`), re-pitched to make different sounds. Short "jingles" are the UI tick played at rising pitches.
To use your own sounds, add Creator Store IDs to `Config.SoundIds` (ReplicatedStorage > Shared > Config), e.g.
`Config.SoundIds = { shoot = "rbxassetid://123", reveal_epic = { id = "rbxassetid://456", volume = 0.6 } }`.
Players can turn sound off with the SOUND button in the How to Play window (gear icon).

Sound names:
- UI: `click`, `hover`, `open`, `close`, `tab`, `err`, `buy`, `robux`, `equip`, `sell`, `claim`, `upgrade`, `toast`,
  `announce`, `unlock`, `quest`, `lucky_on`, `lucky_off`, `tutorial`, `bubble`, `bubble_claim`
- Sniping: `shoot`, `hit`, `miss`, `too_far`, `too_slow`, `scope_in`, `scope_out`, `travel` (loop while the scope glides),
  `strip_on`, `strip_off`, `teleport`, `drop_whoosh`, `drop_catch`
- Training: `train`, `pop`
- Catch: `vortex` (loop), `vortex_hit`, `luck_tick`, `dice_roll`, `dice_land`, `dice_gold`, `dice_rainbow`, `egg_crack`,
  `egg_hatch`, `reveal`, `reveal_rare`, `reveal_epic`, `card_close`, `caught`, `cash`, `cash_tick`
- Ambience while sniping (quiet loops, chosen per zone): `amb_wind`, `amb_water`

## Editing the code
All scripts live in `src/` (Rojo layout, `default.project.json`). Rebuild the place with `python3 pack.py`.
