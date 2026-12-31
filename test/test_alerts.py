# Alerts only for what a person has to do: python3 test/test_alerts.py [other hive.lua]
import os,sys
H=os.path.dirname(os.path.abspath(__file__))+'/'
__file__=H+'test_hive.py'
exec(open(__file__).read().split("\nM='mysticalagriculture:'")[0]) # the simulator and its helpers
if len(sys.argv)>1: code=open(sys.argv[1]).read()

# the lumber turtle: a branch is left above the trunk, so it looks at its roof again, with no cobblestone on board
def tree(roof,inv=(),leaf=None,**k):
    w=world([('oak_sapling',8)]+list(inv),**k); w.label='x'
    for y in range(6): w.blocks['3,1,%d'%y]=lua.eval('{name="minecraft:oak_log",mc={["minecraft:logs"]=true}}')
    for y in [6]+([8] if leaf else []): w.blocks['3,1,%d'%y]=lua.eval('{name="minecraft:oak_leaves",mc={["minecraft:leaves"]=true}}')
    if roof: w.blocks['3,1,8']=lua.eval('{name="minecraft:cobblestone"}')
    return w
def roofed(w): v=w.blocks['3,1,8']; return bool(v) and v.name=='minecraft:cobblestone'
def log(w): return w.files['hive.log'] or ''
def grown(w): return bool(w.last) and 'Growing 1/1' in w.last.state
def st(w): return lua.execute('return '+w.files['hive.state'])
w=tree(True,bridge='nil'); assert go(w,['tree','1'],250,grown)=='stop',w.last.state
assert 'roof' not in log(w),('the roof is there',log(w))
assert roofed(w) and st(w).roof[1] and w.blocks['3,1,0'].name=='minecraft:oak_sapling'
w=tree(False,bridge='nil'); go(w,['tree','1'],250,grown); assert '8 cobblestone' in log(w), 'really missing'
w.T.inv[9]=lua.eval('{name="minecraft:cobblestone",count=8}'); go(w,['resume'],400); assert roofed(w) and st(w).roof[1] and not st(w).bare
w=tree(False,[('cobblestone',8)],leaf=True,bridge='nil'); go(w,['tree','1'],250); assert roofed(w) and 'roof' not in log(w), 'leaves are no roof'
w=tree(False,net={'minecraft:cobblestone':100,'minecraft:charcoal':200}); go(w,['tree','1'],700); assert roofed(w) and 'roof' not in log(w),('from the storage',log(w))

# the storage chest: full, but the network empties it
w=tree(True,net={'minecraft:charcoal':200}); w.blocks['-1,0,0'].inv=lua.eval('(function() local t={} for i=1,27 do t[i]={name="minecraft:dirt",count=64} end return t end)()')
go(w,['tree','1'],250); assert 'full' not in log(w),log(w)
w=tree(True,bridge='nil'); w.blocks['-1,0,0'].inv=lua.eval('(function() local t={} for i=1,27 do t[i]={name="minecraft:dirt",count=64} end return t end)()')
go(w,['tree','1'],250); assert 'Storage chest is full' in w.last.state,w.last.state

# the control room: when it rings, for states of (seconds, text)
def bells(states):
    w=world([],bridge='nil',extra='bells={}'); w.T.inv=lua.eval('{}'); w.wide=51; w.pocket=False; w.turtle=False
    w.files['hive.lua']='x'; ev=[]; at=0
    for secs,text in states:
        for _ in range(max(1,secs//2)): ev.append('{"rednet_message",3,{state=%s,name="Tree-3",job="tree",fuel=1500,version=1,order="go",boss=7},"hive",wait=2}'%q(text))
    w.events=lua.eval('{%s}'%','.join(ev)); go(w,['base'],sum(max(2,s) for s,_ in states)+5)
    return [round(b[1]) for b in w.bells.values() if b[2]==18]
OAK='! Oak needs a roof: put 8 cobblestone in me'
b=bells([(4,OAK),(300,'Growing 8/8')]*6); assert len(b)==1,('a note that comes back every round',b)
b=bells([(4,OAK),(1300,'Growing 8/8'),(4,OAK)]); assert len(b)==2,('it was gone for long',b)
b=bells([(30,'! Blocked by turtle normal'),(200,'Tunnel 1/9')]); assert not b,('the other turtle moved on',b)
b=bells([(30,'! Blocked by chest'),(10,'Coming home')]*5); assert len(b)==1 and 85<b[0]<130,('really blocked',b)
NF='! Needs fuel (coal, lava, anything that burns)'
assert not bells([(60,NF),(200,'Tree 1/8')]), 'the tanker came'
b=bells([(400,NF),(100,'Tree 1/8'),(400,NF)]); assert len(b)==2,('stood still twice',b)
b=bells([(20,'! Lost: put me back on my dock (1 ahead, 0 right, 0 down from its dock)'),(20,'! Lost: put me back on my dock (2 ahead, 0 right, 0 down from its dock)')]); assert len(b)==1 and b[0]<5,b
print('alerts ok')
