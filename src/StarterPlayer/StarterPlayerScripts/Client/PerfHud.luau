-- Snipe for Monsters :: small performance readout for admins (v16). Admin menu > SERVER > PERFORMANCE READOUT.
-- Only on the admin's own screen, nothing is sent anywhere and nothing runs while it is off. A number the client can't
-- read shows as "-".
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StatsService = game:GetService("Stats")

local PerfHud = {}
local gui: ScreenGui? = nil
local label: any = nil
local conn: any = nil
local frames, slowest, since = 0, 0, 0

local function stat(name: string, scale: number?, fmt: string?): string
	local ok, v = pcall(function()
		return (StatsService :: any)[name]
	end)
	return if ok and type(v) == "number" then string.format(fmt or "%.0f", v * (scale or 1)) else "-"
end

local function memory(tag: string?): string
	local ok, v = pcall(function()
		return if tag then StatsService:GetMemoryUsageMbForTag((Enum.DeveloperMemoryTag :: any)[tag]) else StatsService:GetTotalMemoryUsageMb()
	end)
	return if ok and type(v) == "number" then string.format("%.0f", v) else "-"
end

local function sibling(name: string): any
	local m = script.Parent:FindFirstChild(name)
	local ok, mod = pcall(require, m)
	return if m and ok then mod else nil
end

function PerfHud.Text(fps: number, worstMs: number): string
	local wr, pens, fx = sibling("WildRenderer"), sibling("PenLod"), sibling("FxTier")
	local w = if wr then wr.Stats() else {}
	local p = if pens then pens.Stats() else {}
	local cam = workspace.CurrentCamera
	return table.concat({
		string.format("FPS %.0f   slowest frame %.0f ms   effects %s", fps, worstMs, if fx then fx.Get() else "-"),
		string.format("scripts+physics %s ms   render CPU %s  GPU %s ms", stat("HeartbeatTime", 1000, "%.1f"), stat("RenderCPUFrameTime", 1000, "%.1f"), stat("RenderGPUFrameTime", 1000, "%.1f")),
		string.format("wild monsters: %s on screen, %s moved, %.2f ms", tostring(w.seen), tostring(w.posed), w.ms or 0),
		string.format("models: %s wild (%s in tunnels, %s far, %s ready, %s waiting)", tostring(w.total), tostring(w.tunnel), tostring(w.low), tostring(w.early), tostring(w.waiting)),
		string.format("pen monsters: %s (%s far)", tostring(p.pets), tostring(p.low)),
		string.format("triangles %sk + shadows %sk + pictures %sk", stat("SceneTriangleCount", 0.001), stat("ShadowsTriangleCount", 0.001), stat("UI3DTriangleCount", 0.001)),
		string.format("draw calls %s + shadows %s + pictures %s", stat("SceneDrawcallCount"), stat("ShadowsDrawcallCount"), stat("UI3DDrawcallCount")),
		string.format("memory %s MB, textures %s MB, meshes %s MB", memory(), memory("GraphicsTexture"), memory("GraphicsMeshParts")),
		string.format("instances %s   screen %.0f x %.0f", stat("InstanceCount"), if cam then cam.ViewportSize.X else 0, if cam then cam.ViewportSize.Y else 0),
	}, "\n")
end

function PerfHud.IsOn(): boolean
	return conn ~= nil
end

function PerfHud.Set(on: boolean)
	local lp = Players.LocalPlayer
	on = on and lp ~= nil and lp:GetAttribute("SFM_Admin") == true
	if on == PerfHud.IsOn() then
		return
	end
	if not on then
		conn:Disconnect()
		conn = nil
		if gui then
			gui:Destroy()
		end
		gui, label = nil, nil
		return
	end
	local g = Instance.new("ScreenGui")
	g.Name = "SFMPerf"
	g.ResetOnSpawn = false
	g.DisplayOrder = 200
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.Position = UDim2.new(0, 8, 0, 60)
	t.Size = UDim2.fromOffset(400, 158)
	t.BackgroundColor3 = Color3.new(0, 0, 0)
	t.BackgroundTransparency = 0.35
	t.BorderSizePixel = 0
	t.Font = Enum.Font.Code
	t.TextSize = 13
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.Active = false -- taps go through
	t.Text = " measuring..."
	t.Parent = g
	g.Parent = lp:WaitForChild("PlayerGui")
	gui, label = g, t
	frames, slowest, since = 0, 0, 0
	conn = RunService.RenderStepped:Connect(function(dt)
		frames += 1
		since += dt
		slowest = math.max(slowest, dt)
		if since >= 0.5 then
			if lp:GetAttribute("SFM_Admin") ~= true then
				PerfHud.Set(false)
				return
			end
			local ok, text = pcall(PerfHud.Text, frames / since, slowest * 1000)
			label.Text = if ok then text else "readout error: " .. tostring(text)
			frames, slowest, since = 0, 0, 0
		end
	end)
end

return PerfHud
