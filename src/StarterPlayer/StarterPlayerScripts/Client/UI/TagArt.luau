-- Snipe for Monsters :: player TAG art (v11). A glossy gradient pill for a Config.Tags entry, used by the overhead
-- tags (TagDisplay), the TAGS admin tab and the tag picker in How to Play. Also the chat prefix rich text.
-- Clients only DRAW tags: which tags a player has comes from the server-set attributes SFM_Tags / SFM_TagShown.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")

local Theme = require(script.Parent:WaitForChild("Theme"))
local Gloss = require(script.Parent:WaitForChild("Gloss"))

local Config: any = nil
pcall(function()
	Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
end)

local New = Theme.New
local WHITE = Color3.new(1, 1, 1)

local M = {}

function M.Def(id: any): any
	if type(id) ~= "string" or id == "" or type(Config) ~= "table" or type(Config.TagById) ~= "table" then
		return nil
	end
	return Config.TagById[id]
end

function M.All(): { any }
	return if type(Config) == "table" and type(Config.Tags) == "table" then Config.Tags else {}
end

-- "DEV,OG" -> { "DEV", "OG" } (only known tags, server order = highest priority first)
function M.Split(s: any): { string }
	local out = {}
	if type(s) ~= "string" then return out end
	for id in string.gmatch(s, "[^,]+") do
		if M.Def(id) then table.insert(out, id) end
	end
	return out
end

-- tags a player owns / shows (from the server attributes)
function M.OwnedOf(player: Player?): { string }
	return if player then M.Split(player:GetAttribute("SFM_Tags")) else {}
end

function M.ShownOf(player: Player?): string?
	if not player then return nil end
	local s = player:GetAttribute("SFM_TagShown")
	return if M.Def(s) then s else nil
end

local function colorsOf(def: any): (Color3, Color3)
	local c = type(def.colors) == "table" and def.colors or {}
	local top = if typeof(c[1]) == "Color3" then c[1] else WHITE
	local bottom = if typeof(c[2]) == "Color3" then c[2] else top
	return top, bottom
end

function M.ChatColor(def: any): Color3
	if typeof(def.chat) == "Color3" then return def.chat end
	return (colorsOf(def))
end

function M.Esc(s: string): string
	return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub("\"", "&quot;"):gsub("'", "&apos;"))
end

function M.Hex(c: Color3): string
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

-- '<font color="#5FE3FF">[DEV]</font>' (escaped; nil for unknown tags)
function M.ChatPrefix(id: any): string?
	local def = M.Def(id)
	if not def then return nil end
	return '<font color="' .. M.Hex(M.ChatColor(def)) .. '"><b>[' .. M.Esc(tostring(def.text or id)) .. "]</b></font>"
end

function M.Label(def: any): string
	local t = tostring(def.text or def.id or "?")
	if type(def.icon) == "string" and def.icon ~= "" then
		return def.icon .. " " .. t
	end
	return t
end

local function textW(text: string, size: number): number
	local ok, v = pcall(function()
		return TextService:GetTextSize(text, size, Theme.Font, Vector2.new(100000, 1000))
	end)
	if ok and typeof(v) == "Vector2" then return v.X end
	return #text * size * 0.62
end

-- pill width for a tag at a height (text + padding)
function M.Width(id: any, h: number): number
	local def = M.Def(id)
	if not def then return 0 end
	local ts = math.floor(h * 0.62)
	return math.ceil(textW(M.Label(def), ts) + h * 0.95)
end

-- glossy pill. o = { Tag, Height, Parent?, Position?, AnchorPoint?, ZIndex?, Width?, Dim? (greyed out), Stroke? }
-- returns the frame (nil for an unknown tag)
function M.Pill(o: { [string]: any }): Frame?
	local def = M.Def(o.Tag)
	if not def then return nil end
	local h = o.Height or 24
	local z = o.ZIndex or 1
	local w = o.Width or M.Width(o.Tag, h)
	local top, bottom = colorsOf(def)
	if o.Dim then
		top = top:Lerp(Gloss.Colors.Window.Sub[2], 0.72)
		bottom = bottom:Lerp(Gloss.Colors.Window.Well[1], 0.72)
	end
	local f = New("Frame", {
		Name = "TagPill_" .. tostring(def.id),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(w, h),
		Position = o.Position or UDim2.new(),
		AnchorPoint = o.AnchorPoint or Vector2.zero,
		ZIndex = z,
	})
	Theme.Corner(f, UDim.new(0.5, 0))
	-- outline and text stroke in the tag's own dark hue, one smooth gradient, light line inside the edge (candy pill)
	local ink = Gloss.Ink(if o.Dim then "indigo" else top:Lerp(bottom, 0.5))
	Theme.Stroke(f, o.Stroke or math.max(1.5, h * 0.09), ink, true)
	New("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Theme.Lighter(top, if o.Dim then 0.1 else 0.3)),
		ColorSequenceKeypoint.new(0.45, top:Lerp(bottom, 0.4)),
		ColorSequenceKeypoint.new(0.86, bottom),
		ColorSequenceKeypoint.new(1, Theme.Lighter(bottom, 0.2)),
	}), Parent = f })
	if not o.Dim then
		Gloss.Rim(f, math.clamp(h * 0.055, 1, 2))
		-- soft light along the upper edge
		local r = math.floor(h * 0.4)
		local gl = New("Frame", { Name = "Gloss", BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, math.max(2, math.floor(h * 0.13))), Size = UDim2.new(1, -r * 2, 0, math.max(1, math.floor(h * 0.1))), ZIndex = z + 1, Parent = f })
		Theme.Corner(gl, UDim.new(0.5, 0))
	end
	local t = Theme.Text({ Name = "Text", Text = M.Label(def), Size = UDim2.new(1, -math.floor(h * 0.6), 1, -math.floor(h * 0.22)),
		Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Max = math.floor(h * 0.62), Stroke = math.max(1.2, h * 0.08), StrokeColor = ink,
		Color = if o.Dim then Gloss.Colors.Window.SubText else WHITE, ZIndex = z + 2, Parent = f })
	local _ = t
	if o.Parent then f.Parent = o.Parent end
	return f
end

-- local player helper
function M.Me(): Player?
	return Players.LocalPlayer
end

return M
