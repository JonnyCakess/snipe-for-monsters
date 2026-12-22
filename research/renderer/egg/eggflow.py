# v14 egg flow client test: python3 egg/eggflow.py
import subprocess
S='/home/claude/sfm/src/'; C='StarterPlayer/StarterPlayerScripts/Client/'; B='/home/claude/sfm/research/renderer/'
files={'Config':'ReplicatedStorage/Shared/Config.luau','WildPath':'ReplicatedStorage/Shared/WildPath.luau','EggModels':'ReplicatedStorage/Shared/EggModels.luau',
 'ModeController':C+'ModeController.luau','Cinematic':C+'Cinematic.luau','EggShow':C+'EggShow.luau','PenEggs':C+'PenEggs.luau','UIinit':C+'UI/init.luau'}
out=['SOURCES = {}']+['SOURCES["%s"] = [=====[\n%s]=====]'%(k,open(S+f).read()) for k,f in files.items()]
out+=[open(B+'bullet/mock_client.luau').read(),open(B+'egg/test_eggflow.luau').read()]
open('/tmp/eggflow.luau','w').write('\n'.join(out))
r=subprocess.run(['/tmp/luau/luau','/tmp/eggflow.luau'],capture_output=True,text=True); print(r.stdout[-5000:],r.stderr[-1500:])
