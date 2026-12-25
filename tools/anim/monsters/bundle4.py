import subprocess,sys,os
subprocess.check_call([sys.executable,'/tmp/team/monsters/film/bundle2.py',sys.argv[1],sys.argv[2]])
C='/home/claude/sfm/src/StarterPlayer/StarterPlayerScripts/Client/'
s=open(sys.argv[2]).read(); i=s.index(open(sys.argv[1]).read()); src=open((os.environ.get('SRC') or C)+'/BossShow.luau').read(); open(sys.argv[2],'w').write(s[:i]+"DEFMOD('BossShow', CLIENT, function(script)\n%s\nend)\n"%src+s[i:])
