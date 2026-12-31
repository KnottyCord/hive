# Plays hive.lua in a small simulated world: pip install lupa; python3 test/test_hive.py
import json,os,random,re
from lupa import lua52
H=os.path.dirname(os.path.abspath(__file__))+'/'
code=open(H+'../hive.lua').read()
import sys; sys.path.insert(0,H)
from locals import most
n,line=most(code)
print(n,'of the 200 local variables the game allows, most at line',line)
assert n<=200,'the game would refuse this file'
RECS='(function() '+open(H+'recipes.lua').read()+' end)()'
lua=lua52.LuaRuntime(unpack_returned_tuples=True)
def q(s): return json.dumps(s)
TAGS={'c:dyes':['minecraft:red_dye'],'c:ingots/iron':['minecraft:iron_ingot'],'c:ingots/gold':['minecraft:gold_ingot'],'c:gems/diamond':['minecraft:diamond'],'c:stones':['minecraft:stone'],
 'minecraft:planks':['minecraft:oak_planks'],'minecraft:wool':['minecraft:red_wool','minecraft:white_wool'],'c:dusts/redstone':['minecraft:redstone'],
 'mysticalagriculture:infusion_crystals':['mysticalagriculture:infusion_crystal','mysticalagriculture:master_infusion_crystal'],'c:storage_blocks/diamond':['minecraft:diamond_block'],'minecraft:logs':['minecraft:oak_log'],'c:storage_blocks/bronze':['alltheores:bronze_block']}
tags='{%s}'%','.join('[%s]={%s}'%(q(k),','.join('[%s]=true'%q(x) for x in v)) for k,v in TAGS.items())
MA='mysticalagriculture:'
inf=lambda r,e,m,b='prosperity',ns=MA:'{base="%s%s_seed_base",result="%s%s_seeds",essence="%s%s_essence",mat=%s}'%(MA,b,ns,r,ns,e,m)
infs='{%s}'%','.join([inf('iron','tertium','{tag="c:ingots/iron"}'),inf('cow','prudentium','{item=[[mysticalagriculture:soul_jar{"mysticalagriculture:soul_jar":{type:"mysticalagriculture:cow",souls:8.0d}}]]}','soulium'),inf('nether_star','insanium','{item="minecraft:nether_star"}','prosperity','mysticalagradditions:'),inf('dragon_egg','insanium','{item="mysticalagradditions:dragon_scale"}','prosperity','mysticalagradditions:'),inf('stone','inferium','{item="minecraft:stone"}'),inf('gold','imperium','{tag="c:ingots/gold"}')])
sim=lua.eval('function(s) return assert(load(s,"=sim")) end')(open(H+'sim.lua').read())
def world(inv,chest=None,fuel=None,net=None,patterns='{}',bridge='{0,0,-1}',extra=''):
    def L(d): return '{%s}'%','.join('[%d]={name=%s,count=%d}'%(n+1,q(k if ':' in k else 'minecraft:'+k),v) for n,(k,v) in enumerate(d))
    N='{%s}'%','.join('[%s]=%d'%(q(k if ':' in k else 'minecraft:'+k),v) for k,v in (net or {}).items())
    s='''return {T={a=0,b=0,y=0,h=0,sel=1,fuel=20000,left="computercraft:wireless_modem_advanced",right="minecraft:diamond_pickaxe",inv=%s},
     blocks={["-1,0,0"]={name="minecraft:chest",fixed=true,size=27,inv=%s},["0,0,1"]={name="minecraft:chest",fixed=true,size=27,inv=%s}},
     net=%s,patterns=%s,bridge=%s,log={},mail={{order="go"}},harvest={},crafted={},ordered={},infused={},files={},recipes=%s,tags=%s,infusions=%s,%s}'''%(L(inv),L(chest or []),L(fuel or []),N,patterns,bridge,RECS,tags,infs,extra)
    w=lua.execute(s)
    if bridge!='nil': w.blocks['0,0,-1']=lua.eval('{name="advancedperipherals:rs_bridge",fixed=true}')
    w.code=code
    return sim(w)
def go(w,args,secs,stop=None):
    a=lua.table_from(args)
    r=w.run(a,secs,stop)
    assert not w.unknown,'unknown name '+str(w.unknown)
    return r
def D(t): return dict(t.items())

M='mysticalagriculture:'; G='mysticalagradditions:'
NET={'crafting_table':1,'stone':4000,'iron_ingot':1000,'gold_ingot':200,'diamond':400,'oak_log':64,'charcoal':1000,'wheat_seeds':500,'white_wool':64,'red_dye':64,'dirt':200,
 M+'prosperity_shard':3000,M+'inferium_essence':20000,'bone':200,'water_bucket':2,M+'infusion_crystal':1}

def planted(w,name): return sum(1 for v in w.blocks.values() if v and v.name==name)

w=world([('diamond_hoe',1),('wheat_seeds',64),('water_bucket',1),('water_bucket',1),('dirt',32),('torch',16)],bridge='nil')
go(w,['farm','wheat','1'],6000)
assert planted(w,'minecraft:wheat')==74 and not D(w.ground), 'plain farm: everything planted, no seeds thrown away'

w=world([],net=NET)
go(w,['magic','iron','1'],5000)
assert planted(w,M+'iron_crop')>=72 and planted(w,M+'inferium_growth_accelerator')==222, 'iron from nothing but raw materials'

w=world([],net={**NET,'minecraft:nether_star':16,G+'withering_soul':8,M+'supremium_essence':300})
go(w,['magic','nether_star','1'],2500)
assert w.harvest[G+'nether_star_crop'] and w.net['minecraft:nether_star']>=4, 'tier 6, with its crux; the last 4 stars are kept'

w=world([],net=NET,extra='gps=true'); random.seed(1); w.label='x'
go(w,['magic','iron','1'],60)
for _ in range(40): go(w,['resume'],random.randint(3,90))
go(w,['resume'],5500)
assert planted(w,M+'iron_crop')>=72 and w.T.right!='minecraft:crafting_table' and not D(w.ground), 'power cuts at any moment'
w=world([],net={'minecraft:bucket':5,'minecraft:wheat':300,'minecraft:shears':1},extra='fluid=50000'); w.T.fuel=20
w.blocks['0,0,1']=lua.eval('{name="tank",fixed=true,lava=0}')
go(w,['ranch','sheep','4'],300)
assert w.fluid<50000 and w.T.fuel>2000 and w.last.linked and not w.last.need, 'fuels itself with lava from the storage, no tanker'

w=world([],net={'minecraft:lava_bucket':20}); w.T.fuel=20; w.mail=lua.eval('{{storage=false,order="go"}}')
go(w,['ranch','sheep','4'],100)
assert w.last.need and w.net['minecraft:lava_bucket']==20, 'switched off: leaves the storage alone and asks for the tanker'

# Miners: a bridge under the dock, the way down is one block further
def mine(**k): w=world([('bucket',1)],net={'minecraft:lava_bucket':20},**k); w.label='m'; return w
def home(w,secs=3000):
    w.mail=lua.eval('{{order="home"}}'); go(w,['resume'],secs,lua.eval('function() return false end'))
    return (w.T.a,w.T.b,w.T.y,w.T.h)==(0,0,0,0)
RS=lua.eval('{name="advancedperipherals:rs_bridge",fixed=true}')
w=mine()
go(w,['mine','8','20','40','all'],600)
assert w.blocks['1,0,-1']==False and w.blocks['0,0,-2'] is None and w.T.y<-15, 'digs down in front of the dock'
assert home(w) and w.net['minecraft:iron_ore'] and w.last.linked, 'comes home and unloads into the storage'

for gps in ('gps=true','gps=nil'):
    w=mine(bridge='nil',extra=gps)
    go(w,['mine','8','20','40','all'],3000,lua.eval("""function(w, bridge, cable) return function()
      if w.clock > 600 and not w.bridge and w.T.y < -10 then
        w.straight = w.blocks["0,0,-1"] == false
        w.blocks["0,0,-1"], w.blocks["0,0,-2"], w.bridge, w.mail = bridge, cable, {0,0,-1}, {{order="home"}}
      end end end""")(w,RS,lua.eval('{name="refinedstorage:cable",fixed=true}')))
    assert w.straight and (w.T.a,w.T.b,w.T.y)==(0,0,0) and w.last.linked, 'no bridge: straight down; then a bridge and cable put in its shaft while it was down there'

for gps in ('gps=true','gps=nil'):
    for seed in range(12):
        random.seed(seed); w=mine(extra=gps)
        go(w,['mine','8','20','40','all'],random.randint(3,400))
        for _ in range(12 if gps=='gps=true' else 1): go(w,['resume'],random.randint(3,200)) # without GPS, a second cut while it is looking for its dock can lose it
        assert home(w,6000), ('power cuts',gps,seed,w.T.a,w.T.b,w.T.y,w.last.state)

# broken and placed again: waits for a person, wherever it stands; a restart on the spot does not
def replace(w,at=(0,0,0,0)):
    w.T.inv=lua.eval('{}'); w.T.sel=1; w.T.a,w.T.b,w.T.y,w.T.h=at; w.mail=lua.eval('{{order="go"}}')
def still(w,secs=200):
    n=w.moves; a=(w.T.a,w.T.b,w.T.y,w.T.h); go(w,['resume'],secs); assert w.moves==n and (w.T.a,w.T.b,w.T.y,w.T.h)==a,w.last.state
    assert 'picked me up' in w.last.state,w.last.state
def press(w,secs): w.events=lua.eval('{{"key","enter"}}'); w.read=None; go(w,['resume'],secs); w.events=None; w.read=None
for gps in ('gps=true','gps=nil'):
    for at in ((0,0,0,0),(0,0,0,2),(30,9,0,1)):
        w=mine(extra=gps); go(w,['mine','8','20','40','all'],500); assert w.T.y<-10
        replace(w,at); still(w); still(w) # and again after a restart of the server
        old=w.moves; press(w,300)
        if at[0]: assert w.moves==old, 'no chest there: that is not its dock'
        else: assert w.moves>old and w.T.y<-10 and 'Lost' not in w.last.state, 'told that it is on its dock: works on'
w=mine(extra='gps=true'); go(w,['mine','8','20','40','all'],500); replace(w,(30,9,0,1)) # to a new dock, facing another way
w.blocks['30,8,0']=lua.eval('{name="minecraft:chest",fixed=true,size=27,inv={}}'); press(w,300)
st=lua.execute('return '+w.files['hive.state']); assert (st.home.x,st.home.z,st.home.h)==(30,9,1) and w.moves and w.T.a>20, 'learns where the new dock is'
for args in (['farm','wheat','1'],['tree','3'],['ranch','sheep','4']):
    w=world([('diamond_hoe',1),('wheat_seeds',64),('wheat',64),('shears',1),('oak_sapling',8),('dirt',32)],bridge='nil'); w.label='x'; go(w,args,150); assert w.moves
    go(w,['resume'],50); assert 'picked' not in w.last.state; replace(w); still(w)
# nothing on board and restarted in place: at the dock, and at any moment on the way
for cut in range(3,60,4):
    w=world([],bridge='nil'); w.label='m'; go(w,['mine','8','20','40','all'],cut); go(w,['resume'],20); assert 'picked' not in w.last.state,(cut,w.last.state)
# the update itself: the version before this one stays on an empty slot 1
w=world([],bridge='nil'); w.label='m'; w.mail=lua.eval('{}'); go(w,['mine','8','20','40','all'],30)
w.files['hive.state']=w.files['hive.state'].replace('rest','was'); w.T.sel=1; go(w,['resume'],60); assert 'picked' not in w.last.state,w.last.state

# --- the scout: finds rare ore with a Geo Scanner, digs none of it, and gives its real coordinates
def blank(**k):
    w=world([('diamond_hoe',1),('wheat_seeds',64),('water_bucket',1),('water_bucket',1),('dirt',32),('torch',16)],bridge='nil',**k); w.mail=lua.eval('{}'); return w

ATM='allthemodium:allthemodium_slate_ore'
def field(rows,cols,dock,turned,chunky=True,seed=1,**k):
    """one vein per chunk, in the chunks that the scout should cover, the first one around its dock"""
    rnd=random.Random(seed); x,y,z=dock; f,s=[((1,0),(0,1)),((0,1),(-1,0)),((-1,0),(0,-1)),((0,-1),(1,0))][turned]
    inv=[('minecraft:coal',64),('advancedperipherals:geo_scanner',1)]+([('advancedperipherals:chunk_controller',1)] if chunky else [])
    w=world(inv,fuel=[('coal',64)]*9,bridge='nil',extra='mining=%d,turned=%d'%(y,turned),**k); w.label='s'; veins=[]
    for i in range(rows):
        for j in range(cols):
            cx,cz=x//16+i*f[0]+j*s[0],z//16+i*f[1]+j*s[1]
            vx,vz,vy=cx*16+rnd.randint(0,14),cz*16+rnd.randint(0,14),int(rnd.triangular(65,128))
            cells=[(vx+p,vy+r_,vz+q_) for p,q_,r_ in [(0,0,0),(1,0,0),(0,1,0)]]; veins.append(cells)
            for c in cells:
                dx,dz=c[0]-x,c[2]-z
                w.blocks['%d,%d,%d'%(dx*f[0]+dz*f[1],dx*s[0]+dz*s[1],c[1]-y)]=lua.eval('{name="%s",fixed=true}'%ATM)
    return w,veins
def found(w): return sorted((v[1],v[2],v[3],v[4]) for v in w.last.rare.values())
def right(w,veins):
    got=found(w); assert sum(g[3] for g in got)==3*len(veins),(len(got),sum(g[3] for g in got),len(veins))
    allc={c for v in veins for c in v}; assert all(g[:3] in allc for g in got),got
ended=lua.eval('function(s) return s.last and s.last.state:find("^Done") ~= nil end')
for turned in range(4):
    for chunky in (True,False):
        w,v=field(3,2,(-37+5*turned,253,1000+turned),turned,chunky)
        go(w,['scout','3x2',str(-37+5*turned),'253',str(1000+turned)],20000,ended)
        assert w.last.state.startswith('Done'),w.last.state
        right(w,v); assert (w.T.a,w.T.b,w.T.y,w.T.h)==(0,0,0,0) and w.scans>=24, 'home again'
        assert (w.T.left=='advancedperipherals:chunk_controller')==chunky and w.last.quiet==(300 if chunky else None)
        if turned==0: print('scout 3x2 chunks:',round(w.clock/60),'min',w.moves,'moves, chunk controller' if chunky else 'moves')
# mined ones leave the list the next time, HOME is heard on the way, the scanner and pickaxe stay on board
gone=v[0]
for k in [k for k,b in w.blocks.items() if b and b.name==ATM][:3]: w.blocks[k]=False
w.mail=lua.eval('{{order="go"}}'); go(w,['resume'],200); go(w,['resume'],20000,ended); assert sum(g[3] for g in found(w))==15,found(w)
w,v=field(3,2,(8,253,8),0); go(w,['scout','3x2','8','253','8'],900); assert w.T.y<-100
w.mail=lua.eval('{{order="home"}}'); w.run(lua.table_from(['resume']),2000); assert (w.T.a,w.T.b,w.T.y)==(0,0,0) and w.last.state=='Docked',w.last.state
assert 'geo_scanner' in str([i.name for i in w.T.inv.values()]) and w.T.left.endswith('controller')
# power cuts, with no GPS there
for seed in range(12):
    random.seed(seed); w,v=field(2,2,(8,253,8),seed%4,seed%3>0,seed); go(w,['scout','2x2','8','253','8'],random.randint(3,1500))
    for _ in range(3): go(w,['resume'],random.randint(600,1500))
    go(w,['resume'],30000,ended); right(w,v); assert (w.T.a,w.T.b,w.T.y)==(0,0,0),(seed,w.last.state)
w,v=field(1,1,(0,253,0),0); w.gps=True; go(w,['scout','1'],3000,ended); right(w,v) # a GPS will do too
w,v=field(1,1,(8,253,8),0); go(w,['scout','1'],60); assert 'Where is my dock' in w.last.state,w.last.state
w,v=field(1,1,(8,253,8),0); w.T.inv[2]=None; go(w,['scout','1','8','253','8'],60); assert 'Geo Scanner' in w.last.state

w,v=field(1,1,(8,253,8),0); w.net['minecraft:lava_bucket']=9; w.net['minecraft:iron_ingot']=500; w.bridge=lua.eval('{0,0,-1}'); w.blocks['0,0,-1']=lua.eval('{name="advancedperipherals:rs_bridge",fixed=true}')
go(w,['scout','1','8','253','8'],9000,ended); right(w,v); assert w.last.linked and w.T.left.endswith('controller') and not w.net['advancedperipherals:geo_scanner'], 'with an RS Bridge under the dock'
w,v=field(3,1,(8,253,8),0); go(w,['scout','3x1','8','253','8'],400); assert w.T.y<-100
new=code.replace('local BUILD = ','local BUILD = 9'); w.mail=lua.table_from([lua.table_from({'code':new})]); assert go(w,['resume'],2000)=='reboot' and w.files['hive.lua']==new and (w.T.a,w.T.b,w.T.y)==(0,0,0), 'an update calls it home first'
w=blank(extra='wide=26'); w.open=True # the pocket computer
FIND=lambda: """{{where={{id="8 97 8",name="001 allthemodium x4",x=8,y=97,z=8,old=0,rare=true},{id="base",name="Main computer",x=0,y=70,z=0,old=0,spot=true},
 {id=3,name="Miner-3",x=1,y=2,z=3,old=0,state="Tunnel 3/9 Y2",fuel=1500,box=0.3,job="mine",order="go"},{id=4,name="Farm-4",x=90,y=70,z=3,old=2,state="! No room in the storage chest, please empty it",fuel=300,box=1,job="farm",order="home"},
 {id=5,name="Scout-5",x=5,y=90,z=3,old=200,quiet=300,state="Scanning",fuel=900,job="mine",order="go",away=true},{id=6,name="Old-6",x=40,y=60,z=3,old=9000},{id=7,name="Lost-7",old=1,state="! Lost: somebody picked me up. Put me on my dock, then press the button on my screen",fuel=5,job="tree",order="go"}%s},trusted=%s}}"""
def pocket(evs,more='',trusted='true',args=['find'],secs=9,**k):
    global w
    w=blank(extra=k.get('extra','gps=true')+',wide=26,tall=20'); w.open=True; w.mail=lua.eval(FIND()%(more,trusted)) if more is not None else lua.eval('{}')
    w.events=lua.eval('{%s}'%','.join(['{"timer",0}','{"timer",0}']+[x for e in evs for x in ('{"key",%s}'%q(e) if isinstance(e,str) else '{%s}'%','.join(q(x) if isinstance(x,str) else str(x) for x in e),'{"timer",0}')])); w.pocket=w.sent=None
    go(w,args,secs); t='\n'.join((w.screen[i] or '') for i in range(1,21)); assert all(len(l)<=26 for l in t.split('\n')),t
    if os.environ.get('SHOW'): print('---- pocket',evs); print(t)
    return t
sent=lambda: [dict(m[2].items()) for m in w.sent.values()] if w.sent else []
CL=lambda x,y:('mouse_click',1,x,y)
t=pocket([]); assert 'HELP 3' in t and re.search(r'>Miner-3 +\d+ ',t) and 'Tunnel 3/9' in t and 'allthemodium' not in t and re.search(r'Scout-5 +other dim',t),t
t=pocket(['right']); assert 'Storage' not in t and 'No room in the' in t and 'Silent for 3 hours' in t and 'Lost: somebody' in t and 'Miner-3' not in t and 'Scout-5' not in t,t
t=pocket(['left']); assert '001 allthemodium x4' in t and '8 97 8' in t and '>Main computer' in t,t
assert pocket([CL(12,1)])==pocket(['right']) and pocket([CL(20,2)])==pocket(['left']), 'a click does the same as a key'
t=pocket(['left','down','enter']); assert 'I MINED IT' in t and '8 97 8' in t,t
t=pocket(['left','down','enter','down','enter']); assert 'allthemodium' not in t and 'Main computer' in t and {'ask':'mined','id':'8 97 8'} in sent(),t
t=pocket(['enter']); assert 'Fuel 1500' in t and 'Chest 30%' in t and '> GUIDE ME THERE <' in t and 'CALL IT HOME' in t,t
t=pocket(['enter','down','enter']); assert sent()==[{'ask':'order','id':3,'order':'home'}] and 'Told it to come home' in t,(t,sent())
t=pocket(['enter','down','enter'],trusted='nil'); assert not sent() and 'within 16 blocks' in t,t
t=pocket(['right','down','enter','down','enter']); assert 'please empty it' in t and sent() and sent()[0]['order']=='go',(t,sent())
t=pocket(['right','enter','down','enter'])
assert {'ask':'forget','id':6} in sent() and 'Old-6' not in t and 'HELP 2' in t,(t,sent())
t=pocket(['enter','enter']); assert re.search(r'\d+ blocks',t) and '#' in t and '< BACK' in t,t
t=pocket(['enter','enter','backspace','backspace']); assert t==pocket([])
t=pocket([CL(3,1),CL(5,4),CL(9,13)]); assert re.search(r'\d+ blocks',t),t
t=pocket([],extra='gps=nil'); assert 'No GPS here' in t,t
w=blank(extra='gps=true,pocket={},wide=26,tall=20'); w.mail=lua.eval(FIND()%('','true')); go(w,[],5); assert 'TURTLES' in w.screen[1], 'hive alone on a pocket computer'
t=pocket([],more=None,secs=15); assert 'does not' in t and 'loaded?' in t,t
t=pocket([],more=None,secs=5); assert 'Asking' in t,t
MANY=''.join(',{id=%d,name="Miner-%d",x=%d,y=2,z=3,old=0,state="Docked",order="go"}'%(i,i,i) for i in range(100,120))
t=pocket([],MANY); assert '1-5/25 Q:quit' in t,t
t=pocket([CL(24,20)]*9,MANY); assert '21-25/25' in t,t
t=pocket([CL(24,20)]*9+[CL(2,19)]*9,MANY); assert '1-5/25' in t,t
# another HIVE on the server is not listened to, and an old control room says less
w=blank(extra='gps=true,wide=26,tall=20'); w.open=True; w.mail=lua.eval('{{from=1,where={{id=3,name="Mine-3",x=1,y=2,z=3,old=0}}},{from=2,where={{id=4,name="Theirs",x=1,y=2,z=3,old=0}}}}'); go(w,['find'],8)
t='\n'.join((w.screen[i] or '') for i in range(1,21)); assert 'Mine-3' in t and 'Theirs' not in t,t
# in another dimension the arrow would point nowhere
w=blank(extra='gps=true,wide=26,tall=20'); w.open=True; w.mail=lua.eval(FIND()%('','true')); w.events=lua.eval('{{"timer",0},{"timer",0},{"modem_message","back",65535,3,"x"},{"key","enter"},{"timer",0}}'); go(w,['find'],8)
t='\n'.join((w.screen[i] or '') for i in range(1,21)); assert 'Miner-3' not in t or 'other dim' in t or 'In another dimension' in t,t
# the finder before this version fetches the new one by itself
import subprocess
was=subprocess.run(['git','-C',H,'show','ef7b462:hive.lua'],capture_output=True,text=True).stdout
if was:
    w=blank(extra='gps=true,wide=26,tall=20'); w.open=True; w.code=was; w.mail=lua.table_from([lua.table_from({'where':lua.table_from([]),'code':code})]); go(w,['find'],8); assert w.files['hive.lua']==code
print('finder ok')

# --- the turtle's own screen
def scr(w): return '\n'.join((w.screen[i] or '').rstrip() for i in range(1,14))
def ev(e): return ('{"char",%s}'%q(e[1:]) if e[0]=="'" else '{%s}'%','.join(q(x) if isinstance(x,str) else str(x) for x in e) if isinstance(e,tuple) else '{"key",%s}'%q(e))
def keys(w,args,evs,secs=5):
    w.events=lua.eval('{%s}'%','.join(ev(e) for e in evs)); w.read=None
    r=go(w,args,secs); w.events=None; w.read=None; return r
def pick(w,args,path,secs=5,**k):
    """walk by the words on the screen: '>word' moves to that row, other entries are keys"""
    evs=[]
    for p in path:
        if p[0]=='>':
            for _ in range(60):
                keys(w,args,evs,3); lines=scr(w).split('\n')
                cur=[l for l in lines[1:] if l.startswith('>') and not l.startswith('> ') and p[1:].lower() in l.lower()]
                if cur: break
                evs.append('down')
            else: raise AssertionError('no row '+p+'\n'+scr(w))
        else: evs.append(p)
    return keys(w,args,evs,secs)

SHOW=os.environ.get('SHOW')
def shot(w,t):
    if SHOW: print('---- '+t); print(scr(w))
w=blank(extra='gps=true'); keys(w,[],[],3); shot(w,'first'); assert 'WHAT SHOULD I DO?' in scr(w) and w.label=='Turtle-7'
def step(evs,t): # one new process per page, always from the start: nothing is saved before START
    keys(w,['resume'],evs,4); shot(w,t); return scr(w)
A=['enter']
assert 'Crop' in step(A,'farm')
assert 'WHICH CROP?' in step(A+['enter'],'crops')
B=A+['enter',"'c","'a","'r","'r",'enter']; assert 'carrot' in step(B,'carrot')
B=A+['down',"'2",'down','right']; s=step(B,'2x2'); assert '< 2 >' in s
s=step(B+['down','enter'],'plots'); assert 'Plot 2 ahead, 2 right' in s
B+=['down','enter','down','enter',"'m","'e","'l",'enter','backspace']; assert 'mixed' in step(B,'mixed')
s=step(B+['down','right'],'seeds'); assert 'throw' in s
B+=['down']*4; s=step(B+['enter'],'dock'); assert 'BEFORE I START' in s
assert keys(w,['resume'],B+['enter','enter'],60)=='reboot' and 'hive setup' in w.files['startup.lua']
go(w,['setup'],100); st=lua.execute('return '+w.files['hive.state'])
assert (st.crops,st.order,w.label,w.files['hive.setup'])==('wheat melon wheat wheat','go','Farm-7',None) and 'hive resume' in w.files['startup.lua']
shot(w,'working'); go(w,['resume'],4000); shot(w,'later'); assert planted(w,'minecraft:wheat')>100 and w.last.edit

# settings of a running turtle: the wall accepts them, live ones need no restart, sizes do, and what it knows stays
s=(w.files['hive.state']); keys(w,['resume'],['down']); 
r=pick(w,['resume'],['>SETTINGS','enter','>Extra seeds','right','>SAVE','enter'],20); shot(w,'saved')
assert r=='time' and w.last.edit['set'].seeds is False and w.last.seeds is None
n=w.last.edit.n; w.mail=lua.eval('{{seeds=true},{took=%d}}'%n); go(w,['resume'],20)
assert w.last.edit is None and w.last.seeds is None, 'the old value of the wall is ignored until it knows the new one'
w.mail=lua.eval('{{seeds=true}}'); go(w,['resume'],20); assert w.last.seeds is True, 'later the wall can change it again'
old=lua.execute('return '+w.files['hive.state'])
r=pick(w,['resume'],['>SETTINGS','enter','>Plots to the right','right','>SAVE','enter'],400); assert r=='reboot'
go(w,['setup'],30); st=lua.execute('return '+w.files['hive.state'])
assert st.size==6 and st.crops=='wheat melon wheat wheat wheat wheat' and st.pond==old.pond and st.base==old.base and st.order=='go'
r=pick(w,['resume'],['>STOP','enter'],400); assert lua.execute('return '+w.files['hive.state']).order=='home' and 'START WORKING' in scr(w) and 'On my dock' in scr(w); shot(w,'home')
keys(w,['resume'],['down','down','down','enter'],5); shot(w,'problems'); assert 'NEWEST FIRST' in scr(w)

# COPY TO OTHER TURTLES: pick from a list, repeat until each one answers; each keeps its name, place and shift
def near(i,job,name,extra=''): return '{from=%d,state="Docked",job="%s",kind="%s",name="%s"%s}'%(i,'mine' if job=='scout' else job,job,name,extra)
CREW='{%s}'%','.join([near(5,'mine','Miner-5'),near(6,'none','Turtle-6'),near(8,'farm','Farm-8'),near(9,'mine','Other-9',',boss=99'),near(3,'scout','Scout-3'),near(4,'mine','Miner-4')])
def sender():
    w=world([('bucket',1)],net={'minecraft:lava_bucket':20}); w.label='Miner-7'
    w.mail=lua.eval('{{ores="tin@20@110 quartz"}}'); go(w,['mine','9','30','50','shift','14','all'],15); return w
class Hear: # the crew is heard again and again, whichever page is open; the ones in answers reply to the copy
    def __init__(s,w,answers={}): s.w,s.a,s.n=w,answers,0
    def __call__(s,_):
        for m in (list(s.w.sent.values())[s.n:] if s.w.sent else []):
            s.n+=1
            if m[2].copy and m[1] in s.a: s.w.mail=lua.eval('{{from=%d,copied=%d,answer="%s"}}'%(m[1],m[2].n,s.a[m[1]]))
        return False
def copying(path,secs,answers={}):
    w=sender(); real=go
    def heard(w,args,secs,stop=None): w.mail=lua.eval(CREW); w.sent=None; return real(w,args,secs,Hear(w,answers))
    globals()['go']=heard
    try: pick(w,['resume'],[('timer',0)]*24+path,secs)
    finally: globals()['go']=real
    return w
w=copying(['>COPY','enter'],5); s=scr(w); shot(w,'copy')
assert all(x in s for x in ('Miner-4','Miner-5','Turtle-6','no job yet','>[ ] ALL OF THEM','SEND TO 0')) and not any(x in s for x in ('Farm-8','Other-9','Scout-3')),s
w=copying(['>COPY','enter','>Miner-5','enter','>Turtle-6','enter','>SEND TO 2 TURTLES','enter'],40,{5:'done'}); s=scr(w); shot(w,'copied')
c=[m for m in w.sent.values() if m[2].copy]; assert {m[1] for m in c}=={5,6} and sum(m[1]==5 for m in c)<3<sum(m[1]==6 for m in c),[m[1] for m in c]
assert re.search('Miner-5 +done',s) and re.search('Turtle-6 +no answer',s),s
w=copying(['>COPY','enter','>ALL OF','enter','>SEND TO 3','enter'],5); assert {m[1] for m in w.sent.values() if m[2].copy}=={4,5,6}
COPY=[m[2] for m in w.sent.values() if m[2].copy][0]; ANSWERS=lambda w:[m[2].answer for m in w.sent.values() if m[2].copied==COPY.n]
state=lambda w:lua.execute('return '+w.files['hive.state'])
def receive(w,secs=400,wait=1): # twice, once it knows where it is
    w.mail=lua.eval('{}'); w.sent=None; at=[w.clock+wait]
    def send(_):
        if at and w.clock>at[0]: at.pop(); w.mail=lua.table_from([COPY,COPY])
        return False
    return go(w,['resume'],secs,send)
w=blank(); w.label='Turtle-6'; go(w,[],3); assert receive(w)=='reboot' and ANSWERS(w)[0]=='done'; w.mail=lua.eval('{}'); go(w,['setup'],100); st=state(w)
assert (st.job,st.size,st.depth,st.length,st.shift,st.all,st.ores,st.order,w.label)==('mine',9,30,50,0,True,'tin@20@110 quartz','home','Miner-7') and w.T.y==0, 'a new turtle gets the job and waits on its dock'
w=mine(); w.label='Digger'; go(w,['mine','16','20','64','shift','28'],600); was=state(w); assert receive(w,900,120)=='reboot' and ANSWERS(w)==['done','done'] and (w.T.a,w.T.b,w.T.y)==(0,0,0)
go(w,['setup'],400); st=state(w)
assert (st.size,st.depth,st.shift,st.all,st.ores,st.order,w.label)==(9,30,28,True,'tin@20@110 quartz','go','Digger') and w.T.y<-10 and w.last.edit['set'].ores==st.ores, 'one at work comes home for it and goes on, with its own name and shift'
w.mail=lua.eval('{{took=%d}}'%w.last.edit.n); go(w,['resume'],20); w.files['hive.state']=w.files['hive.state'].replace('tin@20@110 quartz','iron'); assert receive(w,200,120)=='time' and state(w).ores=='tin@20@110 quartz' and w.last.edit, 'only the ores differ: no need to come home'
w=blank(); go(w,['farm','wheat','1'],100); assert receive(w,40,20)=='time' and ANSWERS(w)[0]=='has another job' and state(w).job=='farm'
w=mine(extra='gps=nil'); go(w,['mine','8','20','40','all'],500); replace(w,(30,9,0,1)); assert receive(w,40,20)=='time' and ANSWERS(w)[0]=='busy, try later' and state(w).size==8, 'lost: it must not forget where it was'
w=mine(); w.mail=lua.eval('{}'); go(w,['mine','16'],15); w.files['hive.state']=w.files['hive.state'].replace('{','{ base = 5,',1); COPY.boss=99; assert receive(w,40,20)=='time' and ANSWERS(w)[0]=='has another boss' and state(w).size==16
# nether quartz by its full name
w=sender(); s=pick(w,['resume'],['>SETTINGS','enter','>Ores','enter']+["'"+c for c in 'nether q']) and scr(w); assert '[x] nether quartz' in s,s
w=sender(); s=pick(w,['resume'],['>SETTINGS','enter','>Ores','enter']+["'"+c for c in 'nether quartz']) and scr(w); assert '[x] nether quartz' in s and 'Add' not in s,s

# every job starts from its screen
for word,more,check in [('MINER',['enter',"'t","'i","'n",'enter','backspace'],lambda s:s.job=='mine' and s.ores.endswith(' tin@20@110')),('LUMBER',["'1","'2"],lambda s:s.job=='tree' and s.size==12),
  ('RANCH',['right','right'],lambda s:s.job=='ranch' and s.crop=='pig' and s.keepers==8),('TANKER',[],lambda s:s.job=='tank'),('SCOUT',["'5",'down','right','down','enter',"'8","' ","'2","'5","'3","' ","'-","'9",'enter'],lambda s:s.scout[1]==5 and s.scout[2]==4 and (s.dock.x,s.dock.y,s.dock.z)==(8,253,-9)),('MAGIC',['enter',"'i","'r","'o","'n",'enter'],lambda s:s.crops=='mysticalagriculture:iron_seeds')]:
    w=blank(); go(w,[],3)
    names=['FARM','MAGIC','LUMBER','MINER','SCOUT','RANCH','TANKER']
    evs=['down']*names.index(word)+['enter']+more
    keys(w,['resume'],evs+['up'] if not more else evs+['down'],4); shot(w,word)
    for k in range(20):
        keys(w,['resume'],evs,4)
        if any(l.startswith('>NEXT') for l in scr(w).split('\n')): break
        evs.append('down')
    assert keys(w,['resume'],evs+['enter','enter'],20)=='reboot',word; go(w,['setup'],3)
    assert check(lua.execute('return '+w.files['hive.state'])),word+w.files['hive.state']

# --- a miner with a Geo Scanner: finds the ores inside its area through rock, and takes only those that were chosen
SCAN=('advancedperipherals:geo_scanner',1)
def seer(turned=0,inv=(('bucket',1),SCAN),bridge='nil',fuel=9,extra='',**k):
    w=world(list(inv),fuel=[('coal',64)]*fuel,bridge=bridge,extra='turned=%d,%s'%(turned,extra),**k); w.label='m'; return w
over_=lua.eval('function(s) return s.last and s.last.state:find("^Done") ~= nil end')
def left(w,A,B,Y): # natural ores of the simulated rock that are still there
    return [(a,b,y) for a in A for b in B for y in Y if (a*7+b*13+y*5)%97==0 and w.blocks['%d,%d,%d'%(a,b,y)] is None]
def at(w): return (w.T.a,w.T.b,w.T.y,w.T.h)
IN=(range(1,41),range(0,16),range(-60,-19))
took={}
for scan in ([],['scan']):
    w=seer(); go(w,['mine','16','20','40','all']+scan,40000,over_); assert w.last.state.startswith('Done') and at(w)==(0,0,0,0),w.last.state
    n=len(left(w,*IN)); took[bool(scan)]=(270-n,w.moves,round(w.clock/60)); assert w.scans is None if not scan else n==0,(n,w.scans)
print('ores, moves, minutes: without a scanner',took[False],'with one',took[True])
assert not [k for k,b in w.blocks.items() if b==False and not k.startswith('0,0,') and int(k.split(',')[2])>-20], 'nothing dug above the depth asked for'
assert not [k for k,b in w.blocks.items() if b==False and not (0<=int(k.split(',')[0])<=43 and -3<=int(k.split(',')[1])<=18)], 'stays in its own area'
assert 'geo_scanner' in str([i.name for i in w.T.inv.values()]) and w.T.right=='minecraft:diamond_pickaxe', 'keeps its tools'
# only chosen ores; rare ones are reported with their place, never dug. Without GPS, whichever way it stands
def put(w,k,name,**o): w.blocks[k]=lua.eval('{name="%s"%s}'%(name,',tags=true' if o else ''))
for turned in range(4):
    for gps in ('','gps=true,'):
        if gps and turned: continue
        w=seer(turned,extra=gps); deep=-55 if not gps else -30
        put(w,'9,9,%d'%deep,'minecraft:deepslate_diamond_ore'); put(w,'9,10,%d'%deep,'minecraft:deepslate_diamond_ore'); put(w,'20,1,%d'%(deep-3),'mod:diamond_lump',tagged=1)
        put(w,'12,3,%d'%deep,'minecraft:copper_ore'); w.blocks['15,12,%d'%deep]=lua.eval('{name="allthemodium:allthemodium_ore",fixed=true}')
        put(w,'22,30,%d'%deep,'minecraft:deepslate_diamond_ore') # not ours
        w.mail=lua.eval('{{ores="%s",order="go"}}'%('diamond@20@60' if gps else 'diamond')); go(w,['mine','16','20','32','scan'],20000,over_)
        assert w.last.state.startswith('Done'),(turned,gps,w.last.state)
        assert [w.blocks[k%deep] for k in ('9,9,%d','9,10,%d')]==[False]*2 and w.blocks['20,1,%d'%(deep-3)]==False,(turned,gps)
        assert w.blocks['12,3,%d'%deep] and w.blocks['22,30,%d'%deep] and w.blocks['15,12,%d'%deep], 'left alone'
        assert 'allthemodium ore at' in str(list(w.last.finds.values())),turned
        assert ('15 fwd, 12 right, 55 down' if not gps else 'x 15 y 40 z 12') in w.last.finds[1],w.last.finds[1]
# power cuts, orders and a full chest at any moment
for seed in range(10):
    random.seed(seed); w=seer(seed%4,extra='gps=true' if seed%4==0 else 'gps=nil'); go(w,['mine','16','20','40','all','scan'],random.randint(3,900))
    for _ in range(12 if seed%4==0 else 1): go(w,['resume'],random.randint(3,300))
    assert home(w,6000),(seed,at(w),w.last.state)
    assert w.T.right=='minecraft:diamond_pickaxe' and 'geo_scanner' in str([i.name for i in w.T.inv.values()]),(seed,w.T.right)
    w.mail=lua.eval('{{order="go"}}'); go(w,['resume'],40000,over_); assert w.last.state.startswith('Done') and not left(w,*IN),(seed,w.last.state,len(left(w,*IN)))
# no scanner: says so and waits, starts by itself when it gets one; HOME still works; from the storage it takes its own
w=seer(inv=[('bucket',1)]); go(w,['mine','16','20','40','all','scan'],100); assert 'Give me a Geo Scanner' in w.last.state and w.T.y==0,w.last.state
w.T.inv[5]=lua.eval('{name="advancedperipherals:geo_scanner",count=1}'); go(w,['resume'],300); assert w.T.y<-15 and w.scans
w=seer(inv=[('bucket',1)],bridge='{0,0,-1}',net={'minecraft:lava_bucket':20,SCAN[0]:1}); go(w,['mine','16','20','40','all','scan'],400); assert w.scans and w.T.y<-15 and not w.net[SCAN[0]],w.last.state
assert home(w) and not w.net[SCAN[0]] and w.net['minecraft:iron_ore']
w=seer(); w.oddscan=lua.eval('{look=1,cost=2}'); go(w,['mine','16','20','40','all','scan'],200); assert 'it only knows cost, look' in w.last.state,w.last.state
# switched on and off on its own screen; copied to others like the rest
w=seer(); go(w,['mine','16','20','40','all'],300); assert not w.scans
w.mail=lua.eval('{}'); assert pick(w,['resume'],['>SETTINGS','enter','>Geo Scanner','right','>SAVE','enter'],900)=='reboot'; go(w,['setup'],400); assert w.scans and w.T.y<-15
assert pick(w,['resume'],['>SETTINGS','enter','>Geo Scanner','right','>SAVE','enter'],900)=='reboot'; n=w.scans; go(w,['setup'],400); assert w.scans==n and w.T.y<-15 and w.T.right=='minecraft:diamond_pickaxe'
# the update itself: a miner of version 57 at work gets this one, and goes on with the tunnel it was in
import subprocess
was=subprocess.run(['git','-C',H,'show','bc748ad:hive.lua'],capture_output=True,text=True).stdout
if was:
    w=seer(); w.code=was; go(w,['mine','16','20','40','all'],2500); n=w.last.state; assert w.T.y<-15
    w.mail=lua.table_from([lua.table_from({'code':code})]); assert go(w,['resume'],3000)=='reboot' and w.files['hive.lua']==code and at(w)==(0,0,0,0)
    w.code=code; w.mail=lua.eval('{}'); tunnel=lua.execute('return '+w.files['hive.state']).next; go(w,['resume'],300); st=lua.execute('return '+w.files['hive.state'])
    assert tunnel>1 and st.next>=tunnel and w.T.y<-15 and not w.scans,(tunnel,st.next)
# switched from the control room, on its way down, in the middle of a scan or docked: comes home first, then works the other way
def again(w,m): # the control room repeats itself after everything it hears, until the miner has changed over
    t=[0]
    def f(_):
        if w.clock>t[0]: t[0]=w.clock+2; w.mail=lua.eval(m)
        return False
    return f
for secs,order in ((300,'go'),(1500,'go'),(300,'home')):
    w=seer(extra='gps=true'); w.mail=lua.eval('{}'); go(w,['mine','16','20','40','all'],20); w.mail=lua.eval('{{order="%s",ores="iron"}}'%order); go(w,['resume'],secs); assert w.last.scan is False and not w.scans
    for want in (True,False):
        assert go(w,['resume'],3000,again(w,'{{scan=%s}}'%str(want).lower()))=='reboot' and at(w)==(0,0,0,0) and w.files['hive.setup'],w.last.state
        n=w.scans; assert go(w,['setup'],500,again(w,'{{scan=%s}}'%str(want).lower()))=='time' and w.last.scan is want and not w.last.edit and w.last.boss==1 and w.last.ores=='iron' and w.last.order==order,w.last.state
        assert (w.scans!=n)==(want and order=='go') and (w.T.y<-15)==(order=='go'),(want,order,w.T.y)
w=field(1,1,(8,253,8),0)[0]; assert go(w,['scout','1','8','253','8'],60,again(w,'{{scan=true}}'))=='time' and w.last.scan is None, 'a scout is no miner'
print('miner with a scanner ok')

# lost, then put back on the dock; and an update on the first screen
w=blank(); go(w,['farm','wheat','1'],20); s=w.files['hive.state']; w.mail=lua.eval('{{order="go"}}'); go(w,['resume'],100)
w.T.a,w.T.b,w.T.y,w.T.h=0,0,0,2; w.blocks['-1,0,0']=None; w.blocks['5,5,0']=lua.eval('{name="minecraft:chest",fixed=true,size=27,inv={}}')
go(w,['resume'],20); shot(w,'lost'); assert 'I AM ON MY DOCK' in scr(w)
assert go(w,['resume'],1)=='time'; w.T.a,w.T.b,w.T.y,w.T.h=6,5,0,1
keys(w,['resume'],['enter'],30); assert 'I AM ON MY DOCK' not in scr(w)
w=blank(); go(w,[],3); new=code.replace('local BUILD = ','local BUILD = 1'); w.mail=lua.table_from([lua.table_from({'code':new})]); assert go(w,['resume'],20)=='reboot' and w.files['hive.lua']==new
shot(w,'x')

# clicks of an advanced turtle: a row, the < and > of a value, the last line to go back
w=blank(); go(w,[],3); C=lambda x,y:('mouse_click',1,x,y)
keys(w,['resume'],[C(5,2),C(38,3),C(38,3),C(33,3)],4); shot(w,'clicks'); assert '< 2 >' in scr(w)
keys(w,['resume'],[C(5,2),C(5,13)],4); assert 'WHAT SHOULD I DO?' in scr(w)
# something in the way: TRY AGAIN on the screen
w=world([('wheat',64),('shears',1)],bridge='nil'); w.mail=lua.eval('{{order="go"}}')
for x,y,z in [(1,0,0),(0,1,0),(0,-1,0)]: w.blocks['%d,%d,%d'%(x,y,z)]=lua.eval('{name="minecraft:bedrock",fixed=true}')
go(w,['ranch','sheep','4'],200); shot(w,'stuck'); assert 'TRY AGAIN' in scr(w) and 'PROBLEMS (' in scr(w)

# --- a GPS where there is none: built by a turtle that then goes back to its old job
KIT=[('computercraft:computer_normal',4),('computercraft:wireless_modem_advanced',4),('computercraft:disk_drive',1),('computercraft:disk',1)]
def dark(dock,turned,kit=KIT,extra='',inv=(),**k):
    w=world(list(inv),chest=kit,fuel=[('coal',64)]*4,bridge=k.pop('bridge','nil'),extra='mining=%d,turned=%d,dock={%d,%d,%d},%s'%(dock[1],turned,*dock,extra),**k); w.label='g'; return w
def state(w): return lua.execute('return '+w.files['hive.state'])
G4=lambda w:[tuple(h[i] for i in (4,5,6)) for h in w.hosts.values()]
def built(w,dock):
    P=G4(w); assert len(P)==4,(P,w.last.state)
    assert len({(x//16,z//16) for x,y,z in P}|{(dock[0]//16,dock[2]//16)})==1,'all in the chunk of the dock'
    assert not any(b and 'disk_drive' in b.name for b in w.blocks.values()),'the disk drive comes along again'
    assert (w.T.a,w.T.b,w.T.y,w.T.h)==(0,0,0,0),(w.T.a,w.T.b,w.T.y,w.T.h,w.last.state)
    have=[i.name for i in w.T.inv.values()]+[i.name for i in w.blocks['-1,0,0'].inv.values() if not isinstance(i,int)]; assert 'computercraft:disk' in have and 'computercraft:disk_drive' in have,have
over=lua.eval('function(s) return s.last ~= nil and (s.last.state:find("^Done") ~= nil or s.last.state == "Docked" and next(s.hosts) ~= nil and s.last.order == "home" and s.files["hive.state"]:find("built..=4") ~= nil) end')
def through(w,args,secs=6000): # until it has nothing left to do, over restarts
    for _ in range(8):
        r=go(w,args,secs,over); args=['resume']
        if r!='reboot': return r
for turned in range(4):
    d=(-37+9*turned,253,1000+5*turned); w=dark(d,turned); assert through(w,['gps',*map(str,d)])=='stop',w.last.state; built(w,d)
    if turned==0: print('GPS:',round(w.clock/60),'min',w.moves,'moves')
# power cuts at any moment
for seed in range(20):
    random.seed(seed); d=(rx:=random.randint(-99,99),253,random.randint(-99,99)); w=dark(d,seed%4); go(w,['gps',*map(str,d)],random.randint(3,250))
    for _ in range(4): go(w,['resume'],random.randint(3,120))
    assert through(w,['resume'])=='stop',(seed,w.last.state); built(w,d)
# normal modems hang as high as the world allows; things in the way are never dug
d=(8,253,8)
for limit,high in ((66,286),(20,272)):
    w=dark(d,0,kit=[(n.replace('advanced','normal'),c) for n,c in KIT],extra='limit=%d'%limit); through(w,['gps','8','253','8']); built(w,d); assert max(p[1] for p in G4(w))==high,G4(w)
w=dark(d,1)
for a in range(-3,4):
    for b in range(-3,4): w.blocks['%d,%d,9'%(a,b)]=lua.eval('{name="minecraft:glass",fixed=true}')
through(w,['gps','8','253','8']); built(w,d)
w=dark(d,1)
for a in range(-60,61):
    for b in range(-60,61): w.blocks['%d,%d,5'%(a,b)]=lua.eval('{name="minecraft:glass",fixed=true}')
go(w,['gps','8','253','8'],9000,lua.eval('function(s) return s.last and s.last.state:find("open sky") ~= nil end')); assert 'open sky' in w.last.state,w.last.state
w=dark(d,0,extra='dead=true'); go(w,['gps','8','253','8'],1500); assert 'does not answer' in w.last.state,w.last.state
w.dead=False; through(w,['resume']); built(w,d) # tries again when it is told to, or after a restart
w=dark(d,0,kit=KIT[1:]); go(w,['gps','8','253','8'],100); assert '4 computers' in w.last.state,w.last.state
# all parts from raw materials in the storage
RAW={'stone':400,'redstone':100,'glass':64,'sugar_cane':64,'ender_pearl':64,'red_dye':64,'crafting_table':1,'lava_bucket':20}
w=dark(d,0,kit=[],bridge='{0,0,-1}',net=RAW); through(w,['gps','8','253','8']); P=G4(w); assert len(P)==4 and w.T.right=='minecraft:diamond_pickaxe',w.last.state
# a miner without GPS offers it on its screen, builds it, and goes on where it was
w=dark(d,2,inv=[('bucket',1)]); go(w,['mine','8','20','40','all'],700); assert w.last.nogps and w.T.y<-10; shot(w,'no gps')
assert home(w); before=state(w); w.mail=lua.eval('{}')
evs=['>BUILD A GPS','enter','enter']+["'"+c for c in '8 253 8']+['enter']
pick(w,['resume'],evs); shot(w,'gps settings'); assert '8 253 8' in scr(w)
pick(w,['resume'],evs+['>NEXT','enter']); shot(w,'gps start'); assert 'BEFORE I START' in scr(w) and '>START' in scr(w)
assert pick(w,['resume'],['>BUILD A GPS','enter','>NEXT','enter'])=='time' and 'WHERE IS MY DOCK' in scr(w)
assert pick(w,['resume'],evs+['>NEXT','enter','>START','enter'],600)=='reboot'
assert go(w,['setup'],6000)=='reboot'; st=state(w); assert (st.job,st.next,st.size,st.depth,st.order)==('mine',before.next,8,20,'home') and st.home.x==8 and st.home.z==8 and w.label=='g',w.files['hive.state']
built(w,d); w.mail=lua.eval('{{order="go"}}'); go(w,['resume'],900); assert w.T.y<-10 and not w.last.nogps and w.last.pos.y<240,w.last.state
assert 'bucket' in str([i.name for i in w.T.inv.values()]), 'kept its bucket'
# a scout keeps its chunk loaded meanwhile, and has its tools again afterwards
w,v=field(1,1,(8,253,8),1)
w.dock=lua.eval('{8,253,8}'); go(w,['scout','1','8','253','8'],30); n=0
for k,(i,c) in enumerate(KIT): w.blocks['-1,0,0'].inv[k+1]=lua.table_from({'name':i,'count':c})
w.mail=lua.eval('{{order="home"}}'); go(w,['resume'],600); w.mail=lua.eval('{}')
assert go(w,['gps','8','253','8'],6000)=='reboot',w.last.state; assert w.T.left.endswith('controller') and len(G4(w))==4
w.mail=lua.eval('{{order="go"}}'); go(w,['resume'],9000,ended); right(w,v)
# the control room says so once, for every world
N=lambda i,no:'{"rednet_message",%d,{state="Tunnel 1/9",name="Miner-%d",job="mine",fuel=5,version=1,order="go",boss=7,nogps=%s},"hive"}'%(i,i,no)
w=blank(); w.wide=51; w.files['hive.lua']='x'
w.events=lua.eval('{%s}'%','.join([N(5,'nil'),N(3,'true'),N(4,'true'),'{"timer",0}','{"mouse_click",1,36,2}','{"timer",0}'])); go(w,['base'],4)
t='\n'.join((w.screen[i] or '') for i in range(1,20)); assert t.count('finds no GPS. See its screen')==1 and 'Miner-3' in t,t
# nobody at home hears it: that is said among its problems
w=blank(); w.mail=lua.eval('{}'); go(w,[],3)
w.files['hive.setup']='{args={"tank"},set={storage=true},order="go"}'; go(w,['setup'],200); assert 'Ender Modem' in w.files['hive.log'],w.files['hive.log']
print('GPS ok')

# the update itself, from version 47 at work
import subprocess
v47=subprocess.run(['git','-C',H,'show','c3dc36a:hive.lua'],capture_output=True,text=True).stdout
if v47:
    w=world([('diamond_hoe',1),('wheat_seeds',64),('water_bucket',1),('water_bucket',1),('dirt',32),('torch',16)],bridge='nil'); w.code=v47
    go(w,['farm','wheat','1'],900); w.mail=lua.table_from([lua.table_from({'code':code})])
    assert go(w,['resume'],600)=='reboot' and w.files['hive.lua']==code
    w.code=code; go(w,['resume'],3000); assert planted(w,'minecraft:wheat')==74 and 'WHEAT' not in scr(w) and 'FARM' in scr(w); shot(w,'updated')

# the control room takes over what was chosen on a turtle
def base(events,files='{}'):
    w=blank(); w.wide=51; w.files=lua.eval(files); w.files['hive.lua']='x'
    w.events=lua.eval('{%s}'%','.join('{"rednet_message",9,%s,"hive"}'%e for e in events)); go(w,['base'],15); return w
rep='{state="Tunnel 1/9",name="Miner-9",job="mine",fuel=5,version=1,order="go",ores=%s,storage=%s,boss=%s,edit=%s}'
E9='{n=5,set={ores="iron tin@1@2",storage=false}}'
w=base([rep%('"iron tin@1@2"','false','7',E9),rep%('"iron tin@1@2"','false','7','nil')])
sent=[dict(m[2].items()) for m in w.sent.values() if m[1]==9]
o=lua.execute('return '+w.files['hive.ores'])
assert {'took':5} in sent and not any('ores' in m or 'storage' in m for m in sent) and o.own[9].storage is False and o.one[9]=='iron tin@1@2' and o.custom[1]=='tin@1@2', sent
w=base([rep%('"iron tin@1@2"','false','8',E9)]); assert not any('took' in dict(m[2].items()) for m in (w.sent or lua.eval('{}')).values()), 'the turtle of another control room'

# Water: from the storage as a fluid, from another farm's pond, or bucket by bucket from a person
DRY={k:v for k,v in NET.items() if k!='water_bucket'}
w=world([],net=DRY,extra='fluid=50000,waters=5000'); w.blocks['0,0,1']=lua.eval('{name="tank",fixed=true,lava=0}'); w.T.fuel=500
go(w,['magic','iron','1'],2500)
assert w.last.pond=='endless' and w.waters==3000 and w.T.fuel>1000, 'fills its own water buckets at the tank, which also gives lava'
go(w,['resume'],3000)
assert w.net['minecraft:water_bucket']==2, 'a farm with a pond keeps two water buckets in the storage'

w=world([],net=DRY)
go(w,['magic','iron','1'],60)
assert 'or in the storage' in w.last.state, w.last.state
w.net['minecraft:water_bucket']=2
go(w,['resume'],300)
assert w.last.pond=='endless', 'sees water that reaches the storage later'

# scrolling the turtle list: 14 turtles, 4 fit
def crowd(events=[],wall=None,secs=3,n=14,stuck=(),files='{}',farmer=False,scan='false'):
    w=blank(); w.wide=51; w.files=lua.eval(files); w.files['hive.lua']='x'
    if wall: w.wall=lua.table_from(wall)
    crew=['{"rednet_message",%d,{state=%s,name="Miner-%02d",job="mine",fuel=1500,version=1,order="go",boss=7,ores="iron",scan=%s,box=0.3},"hive"}'%(i,q('! Stuck' if i in stuck else 'Tunnel 3/9'),i,scan) for i in range(1,n+1)]
    if farmer: crew.append('{"rednet_message",15,{state="Docked",name="Farm-15",job="farm",fuel=1500,version=1,order="go",boss=7,crops="%s",cols=4,grow={},box=0.3},"hive"}'%' '.join(['wheat']*16))
    w.events=lua.eval('{%s}'%','.join(crew+[x for e in [('timer',0)]+list(events) for x in (ev(e),ev(('timer',0)))])) # the timers redraw
    go(w,['base'],secs); return w
def full(w): return [(w.screen[i] or '') for i in range(1,(w.wall[2] if w.wall else 19)+1)]
def shown(w): return [int(x) for x in re.findall(r'Miner-(\d+)','\n'.join(full(w)))]
import re
R=lambda a,b:list(range(a,b+1))
W=lambda n:('mouse_scroll',n,20,8)
w=crowd(); shot2=(lambda w,t:SHOW and print('---- '+t+'\n'+'\n'.join(full(w)))); shot2(w,'list'); assert shown(w)==R(1,4) and '1-4/14' in full(w)[17]
assert shown(crowd([W(1)]*2))==R(3,6)
assert shown(crowd([W(1)]*12))==R(11,14) and shown(crowd([W(1)]*12+[W(-1)]))==R(10,13), 'no dead turns of the wheel past the end'
for k,want in {'down':R(2,5),'pageDown':R(4,7),'end':R(11,14)}.items(): assert shown(crowd([k]))==want,k
assert '10-13/14' in full(crowd(['end','up']))[17]
assert shown(crowd(['end','up']))==R(10,13) and shown(crowd(['end','home']))==R(1,4) and shown(crowd(['end','pageUp']))==R(8,11)
assert shown(crowd([C(30,18)]))==R(4,7) and shown(crowd([C(30,18),C(30,18),C(16,18)]))==R(4,7), 'arrows'
assert shown(crowd([C(51,16)]))==R(11,14) and shown(crowd([C(51,16),C(51,6)]))==R(1,4), 'scroll bar'
w=crowd(['down',C(45,6)]); assert [dict(m[2].items()) for m in w.sent.values() if m[1]==2 and m[2].order]==[{'order':'home'}], 'the button belongs to the turtle on that line'
w=crowd(stuck=(12,)); assert w.ground[18][29]=='e' and w.ground[18][14]=='7', 'red arrow: somebody down there needs help'
w=crowd(n=4); assert shown(w)==R(1,4) and '/4' not in full(w)[17]; w=crowd([W(1)],n=3); assert shown(w)==R(1,3); crowd(n=0)
# ORES with many miners: step through them; ALL again after the first one
O=lambda *e: re.search('Choosing for: (.*?)  ',full(crowd([C(12,2)]+list(e)))[3])[1]
assert O()=='ALL MINERS' and O(C(45,6))=='Miner-01' and O(C(45,6),C(45,6))=='Miner-02' and O(C(18,6))=='Miner-14' and O(C(45,6),C(18,6))=='ALL MINERS'
# ORES > SCANNER: for one miner or for all; nothing is sent before somebody chooses, and a miner's own choice counts
scans=lambda w:{m[1]:m[2].scan for m in w.sent.values() if m[1] and m[2].scan is not None} if w.sent else {}
MINER='{"rednet_message",2,{state="Tunnel 3/9",name="Miner-02",job="mine",fuel=1500,version=1,order="go",ores="iron",scan=%s%s},"hive"}'
def says(scan,more=''): return MINER%(scan,more)
_ev=ev; ev=lambda e: e if isinstance(e,str) and e.startswith('{') else _ev(e)
P=[C(12,2)]; TWO=P+[C(45,6),C(45,6)]
w=crowd(P); shot2(w,'scanner'); assert 'SCANNER OFF' in full(w)[17] and not scans(w)
w=crowd(P,scan='true'); assert 'SCANNER ON' in full(w)[17] and not scans(w), 'it leaves alone what was chosen on the miners'
assert 'SCANNER' not in full(crowd(P,scan='nil'))[17]
w=crowd(TWO+[C(45,18),says('false',',boss=7')]); shot2(w,'scanner of one'); assert scans(w)=={2:True} and 'SCANNER ON' in full(w)[17],(scans(w),full(w)[17])
w=crowd(TWO+[C(45,18),says('false',',boss=7'),says('true',',boss=7'),C(45,18),says('true',',boss=7')]); assert scans(w)=={2:False} and 'SCANNER OFF' in full(w)[17]
w=crowd(P+[C(45,18)]+[says('false',',boss=7')]); assert scans(w)=={2:True} and w.files['hive.ores'].count('scan')==14
w=crowd(TWO+[C(45,18),says('false',',boss=7,edit={n=5,set={scan=false}}'),says('false',',boss=7')]); assert not scans(w), 'chosen on the miner afterwards'
w=crowd(TWO+[C(45,18),says('true',',run="new"'),says('false',',run="newer"')]); assert not scans(w), 'its job typed in again'
ev=_ev
# STATS > TURTLES scrolls too
S=[C(28,2),C(15,6)]; w=crowd(S); shot2(w,'stats'); assert shown(w)==R(1,11)
assert shown(crowd(S+[W(1)]*9))==R(4,14)
# the wall: shows everyone in turn by itself, follows the computer or a touch for a minute
T=lambda x,y:('monitor_touch','top',x,y)
assert shown(crowd(wall=(51,19)))==R(1,4)
w=crowd(wall=(51,19),secs=10); assert shown(w)==R(5,8); w=crowd(wall=(51,19),secs=18); assert shown(w)==R(9,12)
assert shown(crowd([W(1)]*2,wall=(51,19),secs=12))==R(3,6) and shown(crowd([T(30,18)],wall=(51,19),secs=12))==R(4,7)
assert shown(crowd([W(1)]*2,wall=(51,19),secs=74))==R(5,8)
w=crowd([W(1)]*8,wall=(79,38)); assert shown(w)==R(5,14)

# the control room installs this version by itself, once: from 48 (49 never started in the game) 50 and 52 to 66
for old in ['ac1a57d','fa8a092','57612b2','8dbddc6','3f9c7eb','e39f32e','e1ac0a6','bc748ad','e4b6628','c175367','d71ab51','17f3c93','ef7b462','2b736e4','60c39aa']:
    was=subprocess.run(['git','-C',H,'show',old+':hive.lua'],capture_output=True,text=True).stdout
    if not was: continue
    w=blank(); w.wide=51; w.code=was; w.web=code; w.files=lua.eval('{["hive.url"]="http://x",["hive.lua"]="x"}')
    assert go(w,['base'],90)=='reboot' and w.files['hive.lua']==code and w.files['hive.push'], old
    f=w.files; w=blank(); w.wide=51; w.files=f; w.web=code; assert go(w,['base'],90)=='time', 'installs once'
# CHECK UPDATE on the SETUP page: right away, past the 5 minutes that the plain link can be behind
LINK='https://raw.githubusercontent.com/KnottyCord/hive/main/hive.lua'; newer=re.sub(r'local BUILD = (\d+)',r'local BUILD = 9\1',code,count=1)
def press(api=None,web=None,link=LINK,secs=12,evs=None):
    w=blank(); w.wide=51; w.api,w.web=api,web; w.files['hive.lua']='x'
    if link: w.files['hive.url']=link
    w.events=lua.table_from([lua.table_from(e) for e in (evs if evs is not None else [C(44,2)]+[('timer',0)]*50+[C(25,14)])])
    return go(w,['base'],secs),w
r,w=press(newer,code); assert r=='reboot' and w.files['hive.lua']==newer and w.files['hive.push'], 'the plain link still has the old one'
assert w.asked[len(w.asked)]=='https://api.github.com/repos/KnottyCord/hive/contents/hive.lua?ref=main', list(w.asked.values())
assert w.clock<12, 'does not wait for the minute to pass'
r,w=press(newer,code,evs=[]); assert r=='time' and not [u for u in w.asked.values() if 'api.' in u], 'only the button asks the API'
assert press(newer,None,link=None)[0]=='reboot', 'works with automatic updates off'
assert press(None,newer,evs=[],secs=5)[0]=='reboot'
B=re.search(r'local BUILD = (\d+)',code)[1]
for api,web,say in [(code,code,'v%s is the newest'%B),(None,code,'try in 5 minutes'),(None,None,'No answer from GitHub'),(newer[:9000],code,'download is broken')]:
    r,w=press(api,web); assert r=='time' and say in '\n'.join(full(w)) and 'CHECK UPDATE' in '\n'.join(full(w)) and w.files['hive.lua']=='x',(say,'\n'.join(full(w)))
r,w=press(code,code,secs=90); assert 'is the newest' not in '\n'.join(full(w)), 'the answer goes away'
shot2(press(code,code)[1],'checked')


# where the control room is: every GPS answer to every turtle lands on the same channel
import math,time
HOSTS=[(0,200,0),(6,200,0),(0,200,6),(0,206,0)]
def heard(hosts,at=(3,70,-9),times=1,side='left',lie=0):
    w=blank(); w.wide=51; w.files['hive.lua']='x'
    w.events=lua.eval('{%s}'%','.join('{"modem_message",%s,65534,65534,{%d,%d,%d},%r}'%((q(side),)+h+(math.dist(h,at)+lie*(i%3),)) for i,h in enumerate(hosts*times)))
    t=time.time(); assert go(w,['base'],3+len(hosts)*times/20)=='time'
    return w.files['hive.pos'] and [lua.execute('return '+w.files['hive.pos'])[i] for i in (1,2,3)],time.time()-t
assert heard(HOSTS)[0]==[3,70,-9] and heard(HOSTS[:3])[0]==[3,70,-9]
assert not heard(HOSTS,lie=2)[0] and not heard(HOSTS[:2],times=50)[0]
assert not heard(HOSTS,side='right')[0], 'another modem measures another distance'
at,took=heard(HOSTS,times=60); assert at==[3,70,-9] and took<3,('too long without yielding',took)
at,took=heard([(x,200+x*z%7,z) for x in range(0,40,4) for z in range(0,40,4)],lie=2); assert not at and took<3,('a server full of hosts',took)

# rare ore: from the scout to the wall and to the pocket computer, and crossed off from there
RARE='{"rednet_message",3,{state="Done: 9 veins",name="Scout-3",job="mine",fuel=1500,version=1,run="r",order="home",boss=7,rare={%s}},"hive"}'%','.join('{%d,97,-20,4,"allthemodium"}'%(100*i) for i in range(1,10))
def rare(evs,**k): return crowd(evs,n=0,**k)
def tell(m): return ('rednet_message',9,lua.eval(m),'hive')
old_ev=ev; ev=lambda e: e if isinstance(e,str) and e.startswith('{') else old_ev(e)
RT=C(48,6); w=rare([RARE,C(28,2),RT]); shot2(w,'rare'); t='\n'.join(full(w)); assert '100    97    -20' in t and '4 allthemodium' in t and 'x' in full(w)[8]
w=rare([RARE,'{"rednet_message",9,{ask="mined",id="100 97 -20"},"hive"}',RARE,'{"rednet_message",9,{ask="where"},"hive"}',C(28,2),RT,C(47,9)]); t='\n'.join(full(w)); assert '100    97    -20' not in t and '200    97    -20' not in t and '300    97    -20' in t
m=[m[2] for m in w.sent.values() if m[1]==9][-1]; v=[x for x in m.where.values() if x.rare][0]; assert v.name=='001 allthemodium x4' and v.x==200
w=rare([RARE,C(36,2)]); assert 'Scout-3: Done' in '\n'.join(full(w)),full(w)

# hive find gives orders, but only from a pocket computer that stood next to the main computer once
def asks(msgs,dist,files='{}'):
    M2=lambda m:['{"modem_message","left",65535,9,{sProtocol="hive"},%s}'%dist,'{"rednet_message",9,%s,"hive"}'%m]
    T3='{"rednet_message",3,{state="Tunnel 3/9",name="Miner-3",job="mine",fuel=1500,version=1,order="go",boss=7,box=0.3,pos={x=1,y=2,z=3}},"hive"}'
    T4='{"rednet_message",4,{state="! Lost",name="Miner-4",job="mine",fuel=9,version=1,order="go",boss=7},"hive"}'
    return crowd([T3,T4]+[x for m in msgs for x in M2(m)],n=0,files=files)
def told(w,i=3): return [m[2].order for m in w.sent.values() if m[1]==i and m[2].order]
WH,CALL='{ask="where",build=%s}'%re.search(r'local BUILD = (\d+)',code)[1],'{ask="order",id=3,order="home"}'
answer=lambda w:[m[2] for m in w.sent.values() if m[1]==9][-1]
w=asks([WH],100); m=answer(w); e={x.id:x for x in m.where.values()}; assert not m.trusted and not m.code and e[3].state=='Tunnel 3/9' and e[3].x==1 and e[4].x is None and e[4].order=='go'
assert not told(asks([WH,CALL],100)) and not told(asks([WH,CALL],'nil')), 'a stranger far away or in another dimension'
w=asks([WH,CALL],9); assert told(w)==['home'] and answer(w).trusted and {x.id:x for x in answer(w).where.values()}[3].order=='home'
w=asks([WH,CALL],500,files='{["hive.ores"]=[[%s]]}'%w.files['hive.ores']); assert told(w)==['home'], 'known from then on, also after a restart'
w=asks([WH,'{ask="forget",id=4}'],9); assert [x.id for x in answer(w).where.values()]==[3]
w=asks([WH,'{ask="order",id=99,order="go"}','{ask="order",id=3,order="dance"}','{ask="forget"}'],9); assert not told(w) and not told(w,99)
w=asks(['{ask="where",build=59}'],100); assert answer(w).code, 'an older finder gets the new version'

# no two buttons may touch, on any page and size
def apart(w,what):
    m=[m[2] for m in w.sent.values() if m[1]==0][-1]; W=w.wall[1] if w.wall else 51
    B=[tuple(b[i] for i in (1,2,3,4)) for b in m.values() if b[1]!=W]; assert len(B)>6,what
    for i,p in enumerate(B):
        for q_ in B[:i]:
            if p[0]==q_[0] and p[1]-p[0]==3 and {p[2],q_[2]}=={(w.wall[2] if w.wall else 19)-1,(w.wall[2] if w.wall else 19)}: continue # an arrow is two rows
            side=p[0]>q_[1]+1 or q_[0]>p[1]+1; tall=min(p[3]-p[2],q_[3]-q_[2])>=2 # taller ones leave part of a row free
            assert side or p[2]>q_[3]+(0 if tall else 1) or q_[2]>p[3]+(0 if tall else 1),(what,p,q_)
real=code; code=code.replace('buttons[name] = mine','buttons[name] = mine; rednet.send(0, mine)'); assert code!=real
farm='{["hive.stats"]=[[{life={},by={},last={},lava={%s}}]]}'%','.join('{x=%d,y=1,z=0,n=5}'%(40*i) for i in range(14))
TAB=lambda i:C(4+8*i,2)
for wall in (None,(51,19),(79,38),(164,81)):
    for name,evs in {'turtles':[],'ores':[TAB(1)],'add':[TAB(1),C(5,18)],'farm':[TAB(2)],'crops':[TAB(2),C(48,9)],'stats':[TAB(3)],'lava':[TAB(3),C(30,6)],'rare':[RARE,TAB(3),C(48,6)],'setup':[TAB(5)]}.items():
        if wall and name in ('add','crops'): continue
        page={'lava':'STATS','rare':'STATS','crops':'FARM'}.get(name,name.upper())
        w=crowd(evs+([('monitor_touch','top',int(wall[0]*(.58 if name=='lava' else .94)),6)] if wall and name in ('lava','rare') else []),wall=wall,files=farm.replace('={life','={life') if not wall else farm[:-1]+',["hive.ores"]=[[{all="iron",one={},custom={},farm={},seen={},own={},wood="",wall="%s"}]]}'%page,farmer=True)
        shot2(w,name+str(wall)); apart(w,(name,wall))
code=real

# the FARM page: one square button per plot, laid out like the field; tap plots, choose a crop
def field(crops,cols,evs=[],secs=8):
    w=blank(); w.wide=51; w.files['hive.lua']='x'
    e=['{"rednet_message",15,{state="Docked",name="Farm-15",job="farm",fuel=1500,version=1,order="go",boss=7,crops=%s,cols=%d,grow={},box=0.3,pond="endless",seeds=true},"hive"}'%(q(' '.join(crops)),cols)]
    w.events=lua.eval('{%s}'%','.join(e+[x for z in [('timer',0),C(20,2)]+evs for x in (ev(z),ev(('timer',0)))]))
    go(w,['base'],secs); return w
def crops_sent(w): return [m[2].crops.split(' ') for m in w.sent.values() if m[1]==15 and m[2].crops] if w.sent else []
def buttons(w): return [tuple(b[i] for i in (1,2,3,4)) for b in [m[2] for m in w.sent.values() if m[1]==0][-1].values()]
SEED=lambda n:M+n+'_seeds'
nine=[SEED('inferium')]*9; CHANGE=C(30,9)
w=field(nine,3); shot2(w,'farm 3x3'); assert not crops_sent(w)
# plot 1 is the nearest one on the left: at the bottom; plot 9 is far right, at the top
w=field(nine,3,[C(4,17),C(18,6),CHANGE,"'i","'r","'o","'n",'enter']); assert crops_sent(w)[-1]==[SEED('iron')]+nine[1:8]+[SEED('iron')]
w=field(nine,3,[CHANGE,C(4,6)]); assert crops_sent(w)[-1]==['wheat']*9, 'no plot picked: all of them'
assert not crops_sent(field(nine,3,[C(4,17),CHANGE,C(45,18)])) and not crops_sent(field(nine,3,[C(4,17),CHANGE,C(12,2),C(20,2),"'i",'enter'])), 'CANCEL, or another page'
w=field(nine,3,[C(4,17),C(4,17),C(11,17),CHANGE]+["'"+c for c in 'croptopia:rice_seeds']+['enter'],12); assert crops_sent(w)[-1]==nine[:1]+['croptopia:rice_seeds']+nine[2:], 'a seed of another mod; a second tap lets go'
seen=set()
for n in range(13): # every icon can be drawn
    w=field(nine,3,[CHANGE]+[C(25,18)]*n,40); seen.add(re.search(r'NEXT (\d+/\d+)',full(w)[17])[1])
assert len(seen)==13 and '13/13' in seen,seen
if True: # each button lets us know where it is
    real=code; code=code.replace('buttons[name] = mine','buttons[name] = mine; rednet.send(0, mine)')
    for rows,cols in [(1,1),(2,2),(3,3),(4,1),(1,4),(12,1),(25,1),(1,25),(4,4),(5,5),(2,12),(8,3),(12,2),(6,6),(8,8),(10,10)]:
        n=rows*cols; w=field(['wheat']*n,cols); T=[b for b in buttons(w) if b[2]>=5 and b[1]<w.wide-18]; assert len(T)==n,(rows,cols,len(T))
        assert all(b[1]<=51 and b[3]<=19 for b in T) and len({(b[1]-b[0],b[3]-b[2]) for b in T})==1
        assert all(p[0]>r[1]+1 or r[0]>p[1]+1 or p[2]>r[3]+(rows<9) or r[2]>p[3]+(rows<9) for i,p in enumerate(T) for r in T[:i]),(rows,cols,'a column and a row between them')
        for k in {0,n-1}: # tapping any plot changes that plot
            b=sorted(T,key=lambda b:((b[2] if n>5 and 1 in (rows,cols) else -b[2]),b[0]))[k]
            w2=field(['wheat']*n,cols,[C(b[0],b[2]),C(48,9),"'g","'o","'l",'enter']); assert crops_sent(w2)[-1]==['wheat']*k+[SEED('gold')]+['wheat']*(n-k-1),(rows,cols,k)
    w=field(nine,3,[CHANGE]); apart(w,'crops')
    code=real
# inferium to iron, on a farm at work
w=world([],net=NET,extra='gps=true'); go(w,['magic','inferium','1'],3000); assert planted(w,M+'inferium_crop')>60
w.mail=lua.eval('{{crops="%s"}}'%SEED('iron')); go(w,['resume'],7000); assert planted(w,M+'iron_crop')>60,planted(w,M+'iron_crop')
w=blank(); go(w,['farm','wheat','10x10'],5); assert lua.execute('return '+w.files['hive.state']).size==100

print('ok')
