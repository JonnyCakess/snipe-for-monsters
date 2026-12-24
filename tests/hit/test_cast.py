# v25.1: the real castCenter with a RaycastResult that is as strict as Roblox (unknown member = error)
import re,subprocess,sys,os
D=os.path.dirname(os.path.abspath(__file__)); s=open(D+'/../../src/StarterPlayer/StarterPlayerScripts/Client/ModeController.luau').read()
i=s.index('local function castCenter'); f=s[i:s.index('\nend\n',i)+5]
f=re.sub(r'\(cam: Camera\)','(cam)',f)
open('/tmp/sfm_cast.luau','w').write("""
local function strict(t) return setmetatable({}, { __index = function(_, k) if t[k] == nil then error("'" .. k .. "' is not a valid member of RaycastResult") end return t[k] end }) end
local HIT local Config = { HitEasy = { px = 1, touchPx = 1, grow = 1 } } local RAY_LEN = 1 local rayParams = {}
local workspace = { Raycast = function() return HIT end }
local WildRenderer = { GetFolder = function() end, Get = function() return { b = 1 } end, NearRay = function() return nil end }
local UserInputService = {} local function maxBiome() return 1 end local function boss() return nil end local function wildIdFrom(x) return x end
local cam = { ViewportSize = { X = 1, Y = 1 }, FieldOfView = 70, ViewportPointToRay = function() return { Origin = 1, Direction = setmetatable({ Unit = 1 }, { __mul = function() return 1 end }) } end }
""" + f + """
HIT = strict({ Instance = 7, Position = 8 })
local r = castCenter(cam) assert(r.boss == nil and r.Instance == 7 and r.Position == 8)
HIT = nil assert(castCenter(cam) == nil) print("cast test passed")
""")
sys.exit(subprocess.call([os.environ.get('LUAU','/tmp/luau/luau'),'/tmp/sfm_cast.luau']))
