import subprocess,sys,os
subprocess.check_call([sys.executable,'/tmp/team/monsters/film/bundle2.py',sys.argv[1],sys.argv[2]])
C='/home/claude/sfm/src/StarterPlayer/StarterPlayerScripts/Client/'
s=open(sys.argv[2]).read(); i=s.index(open(sys.argv[1]).read()); add=''.join("DEFMOD('%s', CLIENT, function(script)\n%s\nend)\n"%(n,open(C+n+'.luau').read()) for n in ('PenLod',)); open(sys.argv[2],'w').write(s[:i]+add+s[i:])
