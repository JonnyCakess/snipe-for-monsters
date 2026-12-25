ME:SetAttribute("SFMFxMode", TIER or "Full")
GO(Config.PlotFrontCFrame(PLOT).Position, 0)
if CALM then GS.ReducedMotionEnabled = true end
UI.Guided = true
LAYOUT() UI.Init() LAYOUT()
PUSH()
WAIT(3.2)
local function close() CLICK(FIND("PanelOverlay", "Close", "Btn"), 0.3) end
local function hudBtn(col, n) return FIND("Hud", col, n, "Btn") end
local Config = Config
S = {}
function S.windows()
	CLICK(hudBtn("Left", "Index"), 0.3) WAIT(0.6)
	close() WAIT(0.15)
	CLICK(hudBtn("Right", "Backpack"), 0.25) WAIT(0.6)
	close() WAIT(0.15)
	UI.OpenPanel("Quests") WAIT(0.8)
	close() WAIT(0.3)
end
function S.claim()
	CLICK(FIND("Hud", "Rewards", "Btn"), 0.3) WAIT(0.55)
	CLICK(FIND("PanelOverlay", "Claim", "Btn"), 0.3) WAIT(1.7)
	close() WAIT(0.3)
end
function S.buy()
	UI.OpenPanel("Guns") WAIT(0.6)
	CLICK(FIND("PanelOverlay", "Gun6", "Action", "Btn"), 0.25) WAIT(0.75)
	CLICK(FIND("PanelOverlay", "Gun5", "Action", "Btn"), 0.25) WAIT(1.1)
	close() WAIT(0.3)
end
function S.money()
	ME_CASH += 5.2e6 PUSH() WAIT(1.6)
end
function S.popup()
	UI.ShowUnlock("dummy", 6) WAIT(1.3)
	CLICK(FIND("Unlock", "Close", "Btn"), 0.3) WAIT(0.5)
end
function S.caught()
	table.insert(BAG, 1, { id = 77, s = 46, z = 3, m = 3 }) PUSH()
	UI.CaughtBanner({ pet = { id = 77, s = 46, z = 3, m = 3 }, odds = 48210 }, 1.7) WAIT(2.3)
end
T0 = NOW
FILMING = true
