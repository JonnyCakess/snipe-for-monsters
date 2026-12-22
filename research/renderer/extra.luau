local Sig = {Connect=function() return {Disconnect=function() end} end}
local stub = setmetatable({}, {__index=function(t,k) return Sig end})
LIGHT_PROPS = {}
SVC = {
  ReplicatedStorage = {WaitForChild=function(self) return {WaitForChild=function() return {} end} end},
  Players = {PlayerRemoving=Sig, GetUserThumbnailAsync=function() return "" end},
  RunService = {Heartbeat=Sig},
  -- v13 WP3: records Lighting properties (LIGHT_PROPS) so lightdump.luau can report Server/Atmosphere.Apply()
  Lighting = setmetatable({}, {__index=function(_, k) if k == "GetChildren" then return function() return {} end end return LIGHT_PROPS[k] end, __newindex=function(_, k, v) LIGHT_PROPS[k] = v end}),
}
workspace = {FindFirstChild=function() return nil end}
ColorSequence = {new=function(...) return {...} end}
ColorSequenceKeypoint = {new=function(...) return {...} end}
Vector2 = {new=function(x,y) return {X=x,Y=y} end}
NumberRange = {new=function(...) return {...} end}
local _new = Instance.new
Instance.new = function(cn) local o = _new(cn) rawget(o,"_props").GetChildren = function() return {} end rawget(o,"_props").WaitForChild = function() return nil end rawget(o,"_props").FindFirstChildOfClass = function() return nil end return o end
local _NS = NumberSequence.new
NumberSequence.new = function(a, b) if type(a) == "number" then return {a, b} end return _NS(a) end
