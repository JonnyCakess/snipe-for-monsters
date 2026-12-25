local function mark(n) print("# == " .. n .. string.format(" %.2f", NOW - T0)) end
WAIT(0.15)
mark("index") CLICK(FIND("Hud", "Left", "Index", "Btn"), 0.25) WAIT(0.75)
CLICK(FIND("PanelOverlay", "Close", "Btn"), 0.3) WAIT(0.1)
mark("rewards") CLICK(FIND("Hud", "Rewards", "Btn"), 0.3) WAIT(0.4)
CLICK(FIND("PanelOverlay", "Claim", "Btn"), 0.3) WAIT(1.75)
CLICK(FIND("PanelOverlay", "Close", "Btn"), 0.3) WAIT(0.2)
mark("guns") UI.OpenPanel("Guns") WAIT(0.6)
do local sc = FIND("PanelOverlay", "Cards") local a = sc.CanvasPosition.X
	for i = 1, 18 do local k = i / 18 sc.CanvasPosition = Vector2.new(a + 300 * k * k * (3 - 2 * k), 0) TICK() end end
CLICK(FIND("PanelOverlay", "Gun6", "Action", "Btn"), 0.25) WAIT(0.55)
CLICK(FIND("PanelOverlay", "Gun5", "Action", "Btn"), 0.25) WAIT(1.1)
CLICK(FIND("PanelOverlay", "Close", "Btn"), 0.25) WAIT(0.2)
mark("popup") MOVE(Vector2.new(700, 420), 0.4) UI.ShowUnlock("gun", 6) WAIT(1.5) CLICK(FIND("Unlock", "Close", "Btn"), 0.25) WAIT(0.3)
mark("caught") table.insert(BAG, 1, { id = 77, s = 46, z = 3, m = 3 }) PUSH()
UI.CaughtBanner({ pet = { id = 77, s = 46, z = 3, m = 3 }, odds = 48210 }, 1.6) MOVE(Vector2.new(820, 470), 0.5) WAIT(2.1)
mark("end")
