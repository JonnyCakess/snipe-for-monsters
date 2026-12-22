import sys
SRC='/home/claude/sfm/src/'
C='StarterPlayer/StarterPlayerScripts/Client/'
files={'Config':'ReplicatedStorage/Shared/Config.luau','WildPath':'ReplicatedStorage/Shared/WildPath.luau',
 'BulletCam':C+'BulletCam.luau','GunDrop':C+'GunDrop.luau','ModeController':C+'ModeController.luau','Cinematic':C+'Cinematic.luau'}
def lstr(s):
    l=1
    while ('['+'='*l+'[') in s or (']'+'='*l+']') in s: l+=1
    return '['+'='*l+'[\n'+s+']'+'='*l+']'
out=['SOURCES = {}']
for k,f in files.items():
    out.append('SOURCES["%s"] = %s' % (k, lstr(open(SRC+f).read())))
out.append(open('/tmp/bctest/mock_client.luau').read())
out.append(open(sys.argv[1]).read())
open('/tmp/bctest/bundle.luau','w').write('\n'.join(out))
