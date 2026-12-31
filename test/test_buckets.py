# Empty buckets go back to the fuel chest, and a tanker without any comes to get them: python3 test/test_buckets.py [other hive.lua]
import os,subprocess,sys
H=os.path.dirname(os.path.abspath(__file__))+'/'
__file__=H+'test_hive.py'
exec(open(__file__).read().split("\nM='mysticalagriculture:'")[0]) # the simulator and its helpers
if len(sys.argv)>1: code=open(sys.argv[1]).read()
def tally(inv,name): return sum(i.count for i in inv.values() if i.name=='minecraft:'+name)
def planted(w,name): return sum(1 for v in w.blocks.values() if v and v.name==name)
def top(w,name): return tally(w.blocks['0,0,1'].inv,name)
FARM=[('diamond_hoe',1),('wheat_seeds',64),('water_bucket',1),('water_bucket',1),('dirt',32),('torch',16)]

# what Shawn saw: 18 empty buckets on a farm that waits for fuel
w=world(FARM+[('bucket',16),('bucket',2)],bridge='nil',extra='gps=true'); w.T.fuel=50
go(w,['farm','wheat','1'],120)
assert 'Needs fuel' in w.last.state and w.last.need,w.last.state
assert (tally(w.T.inv,'bucket'),top(w,'bucket'),w.last.cans)==(2,16,16),(tally(w.T.inv,'bucket'),top(w,'bucket'),w.last.cans)
# lava that the tanker brings lies behind the empty ones
for s in (4,5,6): w.blocks['0,0,1'].inv[s]=lua.eval('{name="minecraft:lava_bucket",count=1}')
go(w,['resume'],150); assert w.T.fuel>1000 and 'fuel' not in w.last.state,w.last.state
go(w,['resume'],5000); assert tally(w.T.inv,'bucket')<=4 and planted(w,'minecraft:wheat')==74,(tally(w.T.inv,'bucket'),w.last.state,w.T.fuel,planted(w,'minecraft:wheat'),D(w.ground))
assert tally(w.T.inv,'bucket')+top(w,'bucket')+tally(w.blocks['-1,0,0'].inv,'bucket')+top(w,'lava_bucket')>=21,'no bucket is lost'

# coal behind empty buckets and wood
w=world([],fuel=[('bucket',16),('oak_log',64)],bridge='nil',extra='gps=true'); w.T.fuel=50
w.blocks['0,0,1'].inv[3]=lua.eval('{name="minecraft:coal",count=30}'); go(w,['ranch','sheep','4'],60); assert w.T.fuel>1000 and top(w,'bucket')==16,(w.T.fuel,top(w,'bucket'))
# with enough fuel, every job; without room on top they go into the storage chest
for args,keep in ((['farm','wheat','1'],2),(['mine','8','20','40'],2),(['tree','4'],0),(['ranch','sheep','4'],0)):
    for full in (False,True):
        w=world((FARM if args[0]=='farm' else [])+[('bucket',16),('bucket',2)],fuel=[('stone',64)]*27 if full else [],bridge='nil')
        go(w,args,40); where=tally(w.blocks['-1,0,0'].inv,'bucket') if full else top(w,'bucket')
        assert where==18-keep and keep<=tally(w.T.inv,'bucket')<=keep+(2 if args[0]=='farm' else 0),(args,full,where,tally(w.T.inv,'bucket'))
# with a bridge they go into the storage
w=world(FARM+[('bucket',16),('bucket',2)],net={'charcoal':500}); go(w,['farm','wheat','1'],100)
assert top(w,'bucket')==0 and w.last.cans is None and w.net['minecraft:bucket']>=14,D(w.net)

# the tanker: far from a farm, a tank in front, no buckets
def tanker(inv,cans,call,lava=20000,chest=()):
    w=world(inv,chest=list(chest),bridge='nil',extra='gps=true'); w.label='Tanker'
    w.blocks['1,0,0']=lua.eval('{name="tank",fixed=true,lava=%d,fluid="minecraft:lava"}'%lava)
    w.blocks['20,5,1']=lua.eval('{name="minecraft:chest",fixed=true,size=27,inv={%s}}'%('{name="minecraft:bucket",count=%d}'%cans if cans else ''))
    w.mail=lua.eval('{{order="go"},%s}'%','.join(['{call={id=4,name="Farm-4",x=20,y=70,z=5,%s}}'%call]*60)); return w
def there(w,name): return tally(w.blocks['20,5,1'].inv,name)
w=tanker([],16,'need=false,cans=16'); go(w,['tank'],400)
have=tally(w.T.inv,'bucket')+tally(w.T.inv,'lava_bucket')+tally(w.blocks['-1,0,0'].inv,'bucket')+tally(w.blocks['-1,0,0'].inv,'lava_bucket')
assert there(w,'bucket')==0 and have==16 and w['blocks']['1,0,0'].lava<20000,(there(w,'bucket'),have,w.last.state)
w=tanker([],16,'need=true,cans=16'); go(w,['tank'],1500)
w.mail=lua.eval('{%s}'%','.join(['{call={id=4,name="Farm-4",x=20,y=70,z=5,need=true}}']*60)); go(w,['resume'],400)
assert there(w,'lava_bucket')>=2,'and then it brings the lava: '+w.last.state
w=tanker([('bucket',12)],16,'need=false,cans=16'); go(w,['tank'],200); assert there(w,'bucket')==16,'has buckets: stays at home'
w=tanker([],0,'need=true'); go(w,['tank'],100); assert 'Out of' in w.last.state,w.last.state
w=tanker([('bucket',6)],0,''); go(w,['tank'],400); assert there(w,'lava_bucket')==2,'a control room of before'

# the control room passes it on
def seen(farm):
    w=world([],bridge='nil'); w.wide=51; w.mail=lua.eval('{}')
    rep=lambda i,job,x:'{"rednet_message",%d,{state="Docked",name="%s-%d",job="%s",fuel=5000,version=1,order="go",home={x=1,y=2,z=3}%s},"hive"}'%(i,job,i,job,x)
    w.events=lua.eval('{%s,%s}'%(rep(3,'tank',''),rep(4,'farm',farm))); go(w,['base'],10)
    return [m[2].call for m in (w.sent or lua.eval('{}')).values() if m[1]==3 and m[2].call]
c=seen(',cans=7'); assert len(c)==1 and c[0].cans==7 and c[0].need is False
c=seen(',need=true'); assert len(c)==1 and c[0].need is True
assert not seen('')

# the update itself, from version 59 in the middle of the trouble
if len(sys.argv)<2:
    v59=subprocess.run(['git','-C',H,'show','c175367:hive.lua'],capture_output=True,text=True).stdout
    w=world(FARM+[('bucket',16),('bucket',2)],bridge='nil'); w.T.fuel=50; w.code=v59
    go(w,['farm','wheat','1'],100); assert tally(w.T.inv,'bucket')>2,'version 59 holds on to them'
    w.mail=lua.table_from([lua.table_from({'code':code})])
    assert go(w,['resume'],300)=='reboot' and w.files['hive.lua']==code
    w.code=code; go(w,['resume'],100); assert (tally(w.T.inv,'bucket'),top(w,'bucket'))==(2,14),(tally(w.T.inv,'bucket'),top(w,'bucket'),tally(w.blocks['-1,0,0'].inv,'bucket'),w.last.state)
print('buckets ok')
