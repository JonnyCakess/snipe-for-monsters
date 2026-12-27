"""What the automatic sorting gets wrong, looked up by eye on the colour sheets (sheet.py). Per species:
nolegs, keep=[clusters that are real feet], drop=[...], stub=[feet that do not climb], hip=how high a hip may be, foot=how tall a foot may be,
nohead, nojaw, arms=n per side, mid=feet near the middle count, core=part number, set={region: [part numbers]}"""
N=dict(nolegs=1)
FIX=dict(S007=dict(stub=[0]),S011=dict(keep=[0,1]),S021=N,S022=dict(foot=.2),S025=N,S031=dict(stub=[0,1]),S034=dict(stub=[0]),S037=dict(stub=[2]),S045=dict(hip=-.1),S048=N,S050=N,
 S054=dict(stub=[0]),S056=dict(keep=[0,1]),S062=N,S064=dict(nojaw=1,nohead=1),S065=dict(stub=[2]),S066=dict(nohead=1),S067=N,S068=dict(drop=[2]),S070=dict(stub=[0]),S078=dict(drop=[2]),S079=N,S082=N,
 S086=dict(stub=[0]),S087=N,S088=dict(foot=.2),S092=dict(keep=[0,1]),S095=N,S096=N,S101=dict(stub=[0]),S102=dict(keep=[0,1]),S108=dict(drop=[2]),S110=N,S111=N,S112=N,S113=dict(keep=[0,1]),
 S124=N,S125=N,S126=dict(keep=[0,1,2]),S131=N,S133=N,S134=dict(drop=[4]),S138=N,S139=N,S140=dict(hip=.1),S141=dict(mid=1),S146=dict(stub=[0]),S017=dict(nohead=1),S019=dict(nohead=1),S104=dict(nohead=1),S116=dict(nohead=1),S128=dict(nohead=1),S144=dict(nohead=1),S150=dict(drop=[2]),S147=dict(foot=.5),S109=dict(foot=.62),S114=dict(foot=.8,floor=.2))
