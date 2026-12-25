import subprocess,sys
subprocess.check_call([sys.executable,'/home/claude/sfm/tests/mesh/bundle.py',sys.argv[1],sys.argv[2]])
s=open(sys.argv[2]).read(); s=s.replace("DEFMOD('MonsterBuilder'","DEFMOD('VoxelSizes', SHARED, function(script)\n%s\nend)\nDEFMOD('MonsterBuilder'"%open('/home/claude/sfm/src/ReplicatedStorage/Shared/VoxelSizes.luau').read(),1); open(sys.argv[2],'w').write(s)
