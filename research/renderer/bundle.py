import re, os
D=os.path.dirname(os.path.abspath(__file__))
S=os.environ.get('SFM_SRC','/home/claude/sfm/src/')
V=S+'ServerScriptService/Server/'
mods=[('Config',S+'ReplicatedStorage/Shared/Config.luau'),('MonsterBuilder',S+'ReplicatedStorage/Shared/MonsterBuilder.luau'),('ModelKit',S+'ReplicatedStorage/Shared/ModelKit.luau'),('PropKit',S+'ReplicatedStorage/Shared/PropKit.luau'),('Build',V+'Build.luau'),('WorldArt',V+'WorldArt.luau'),('DecorExtra',V+'DecorExtra.luau'),('ZoneDress',V+'ZoneDress.luau'),('Decor',V+'Decor.luau'),('PlotLook',V+'PlotLook.luau'),('PlotSigns',V+'PlotSigns.luau'),('Atmosphere',V+'Atmosphere.luau'),('PlotService',V+'PlotService.luau')]
rd=lambda p: open(os.path.join(D,p)).read()
out=[rd('mock.luau'),rd('extra.luau'),rd('prelude.luau')]
if os.environ.get('SFM_AMB_DUMP'):
    out.append(rd('ambmock.luau'))  # v13 WP1: record CollectionService tags + attributes
out.append('local MODS={}\nSVC.ReplicatedStorage.FindFirstChild = SVC.ReplicatedStorage.FindFirstChild or function() end')
for name,path in mods:
    if not os.path.exists(path): continue  # optional modules
    src=open(path).read()
    if name=='Decor': src=src.replace('script.Parent:FindFirstChild("ZoneDress")','MODS.ZoneDress').replace('pcall(require, inst)','true, inst')
    src=re.sub(r'require\(ReplicatedStorage:WaitForChild\("Shared"\):WaitForChild\("Config"\)\)','MODS.Config',src)
    src=re.sub(r'require\(Shared:WaitForChild\("Config"\)\)','MODS.Config',src)
    src=re.sub(r'require\(script\.Parent\.(\w+)\)',r'MODS.\1',src)
    src=re.sub(r'require\(script\.Parent:WaitForChild\("(\w+)"\)\)',r'MODS.\1',src)
    src=re.sub(r'require\(Shared:WaitForChild\("(\w+)"\)( :: ModuleScript)?\)',r'MODS.\1',src)
    src=re.sub(r'game:GetService\("(\w+)"\)',r'SVC.\1',src)
    out.append('MODS.%s = (function()\n%s\nend)()'%(name,src))
if os.environ.get('SFM_NO_WORLD'):
    out.append('MODS.Decor.BuildWorld = function() end')
if os.environ.get('SFM_NO_VALLEY'):
    out.append('MODS.Decor.BuildValley = function() end')
out.append(rd('testsign.luau'))  # v8 fixture: 'ABC' test signs at y = 600 (folder RenderTest)
if os.environ.get('SFM_PEN_FILL'):
    # v9 fixture: after Init fill plot 1's pen with 18 pets (mixed species / sizes) to judge the slot spacing
    out.append('PENSTEP = %s' % float(os.environ.get('SFM_PEN_STEP', '0') or 0))
    out.append(rd('penfill.luau'))
if os.environ.get('SFM_PEN_EGGS'):
    # v14 fixture: 3 placed eggs in plot 1's pen, posed like Client/PenEggs builds them
    em=re.sub(r'game:GetService\("(\w+)"\)',r'SVC.\1',open(S+'ReplicatedStorage/Shared/EggModels.luau').read())
    out.append('SVC.ReplicatedStorage.FindFirstChild = function() end\nMODS.EggModels = (function()\n%s\nend)()'%em)
    out.append(rd('peneggs.luau'))
out.append(rd('dump.luau'))
out.append(rd('lightdump.luau'))  # v13 WP3: L| lines (Lighting + Atmosphere / CC / Bloom) for render.py
if os.environ.get('SFM_AMB_DUMP'):
    out.append(rd('ambdump.luau'))
open(os.environ.get('SFM_BUNDLE','/tmp/sfm_render_bundle.luau'),'w').write('\n'.join(out))
