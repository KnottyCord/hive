# Plays hive.lua in a small simulated world: pip install lupa; python3 test/test_hive.py
import json,os,random
from lupa import lua52
H=os.path.dirname(os.path.abspath(__file__))+'/'
code=open(H+'../hive.lua').read()
RECS='(function() '+open(H+'recipes.lua').read()+' end)()'
lua=lua52.LuaRuntime(unpack_returned_tuples=True)
def q(s): return json.dumps(s)
TAGS={'c:ingots/iron':['minecraft:iron_ingot'],'c:ingots/gold':['minecraft:gold_ingot'],'c:gems/diamond':['minecraft:diamond'],'c:stones':['minecraft:stone'],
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
    return w.run(a,secs,stop)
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
assert planted(w,M+'iron_crop')==74 and planted(w,M+'inferium_growth_accelerator')==222, 'iron from nothing but raw materials'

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
print('ok')
