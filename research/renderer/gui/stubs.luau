-- stub client modules for the GUI renderer: Store (snapshot = SNAP), Thumbs (placeholder ViewportFrame tagged with the
-- species colours, drawn as a cartoon blob by gui_render.py)
local StoreStub = { Changed = NEW_SIGNAL(), ServerOffset = 0 }
function StoreStub.Get() return SNAP end
function StoreStub.Cash() return SNAP and SNAP.cash or 0 end
function StoreStub.ServerNow() return os.time() end
function StoreStub.AddRange() end
stubModule(CLIENT, "Store", StoreStub)

local ThumbsStub = {}
function ThumbsStub.Template() return nil end
function ThumbsStub.Make(opts)
	local Cfg = require(SHARED_FOLDER:FindFirstChild("Config"))
	local v = Instance.new("ViewportFrame")
	v.Name = opts.Name or "Thumb"
	v.BackgroundTransparency = 1
	v.Size = opts.Size or UDim2.fromScale(1, 1)
	v.Position = opts.Position or UDim2.new()
	v.AnchorPoint = opts.AnchorPoint or Vector2.zero
	v.ZIndex = opts.ZIndex or 1
	local sp = Cfg.Species[opts.s or 0]
	if sp and not opts.silhouette then
		rawget(v, "_props").ThumbColor = sp.color
		rawget(v, "_props").ThumbColor2 = sp.color2 or sp.color
	elseif sp then
		rawget(v, "_props").ThumbColor = Color3.new(0, 0, 0)
	end
	if opts.Parent then v.Parent = opts.Parent end
	return v
end
if not REAL_THUMBS then stubModule(CLIENT_UI, "Thumbs", ThumbsStub) end
