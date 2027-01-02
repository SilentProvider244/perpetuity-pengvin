local Extended=if type(vise)=="table" then require("inperpetuity_extended")else require("./inperpetuity_extended")

local Upgrades=(function()
local U={}
local tracks={
{key="crewGear",label="Equipment",base="Street",
{name="Security",price=10000,arm=2,protection=8},
{name="FIB",price=45000,arm=3,protection=16},
{name="SWAT",price=145000,arm=4,protection=24},
{name="Military",price=500000,arm=4,protection=32}},
{key="crewAim",label="Training",base="Untrained",
{name="Range drills",price=5000,accuracy=60},
{name="Marksmen",price=25000,accuracy=75},
{name="Sharpshooters",price=100000,accuracy=90}},
{key="crewSlots",label="Recruiting",base="12 hires",
{name="20 hires",price=15000,slots=20},
{name="30 hires",price=60000,slots=30},
{name="40 hires",price=200000,slots=40}},
}
function U.valid(w)
for _,t in ipairs(tracks)do
local i=w[t.key]
if i~=nil and(type(i)~="number" or i%1~=0 or i<0 or i>#t)then return false end
end
return true
end
function U.capacity(w)
local tier=tracks[3][w and w.crewSlots]
return if tier then tier.slots else 12
end
function U.aim(w,prior)
local tier=tracks[2][w and w.crewAim]
return if tier then math.max(prior,tier.accuracy)else prior
end
function U.damage(w)
local tier=tracks[1][w and w.crewGear]
return if tier then(100-tier.protection)/100 else 1
end
function U.power(w)
return(w.crewGear or 0)+(w.crewAim or 0)
end
function U.issued(w,M,p)
local arm=p and p.arm
if arm and M.arms[arm]and M.arms[arm].hash and M.cost(p,arm)==0 then return M.arms[arm]end
local tier=tracks[1][w and w.crewGear]
return M.arms[if tier then tier.arm else 1]
end
function U.included(w,index)
local tier=tracks[1][w and w.crewGear]
return tier and tier.arm==index
end
function U.lock(w,rt)
if rt and(rt.noSave or rt.blocked)then return "Wait until the campaign can save." end
if w.transfer or rt and rt.awaiting then return "Wait for the current BuckMe payment to clear." end
end
function U.spend(w,S,C,rt,price,reason,save,apply,undo)
local why=U.lock(w,rt)
if why then return false,why end
local f=w.families[C.player]
if type(price)~="number" or price%1~=0 or price<=0 then return false,"Check the price again." end
if f.funds<price then return false,"Add to reserves in Funds first." end
local balance,change,last=f.funds,f.change,f.reason
S.bank.post(f,-price,reason)
local function commit()
if balance-f.funds~=price then return false end
apply()
return save(true)
end
local ok,saved=pcall(commit)
if ok and saved then return true,"Purchased." end
f.funds,f.change,f.reason=balance,change,last
undo()
return false,"Could not save. Nothing spent."
end
function U.quote(w,C,n)
local track=tracks[n]
if not track then return end
local level=w[track.key]or 0
local now,nextTier=track[level],track[level+1]
return{n=n,level=level,balance=w.families[C.player].funds,track=track,
current=if now then now.name else track.base,item=nextTier}
end
function U.purchase(w,S,C,rt,q,save)
local fresh=q and U.quote(w,C,q.n)
if not fresh or not fresh.item or q.level~=fresh.level or q.balance~=fresh.balance or q.item~=fresh.item then
return false,"Level or reserves changed. Review it again."
end
local k=fresh.track.key
local old=w[k]
local ok,msg=U.spend(w,S,C,rt,fresh.item.price,fresh.track.label,save,
function()w[k]=fresh.level+1 end,function()w[k]=old end)
if not ok then return false,msg end
return true,if q.n==3 then "Crew capacity increased to "..fresh.item.name.."." else fresh.item.name.." ready for the next deployment."
end

function U.field(w,C,M,s,a,me,call)
if not(w.crewGear or w.crewAim)or a.issued or not a.equipped or a.owner~=C.player
or a.resident or a.dog or a.down or a.unknown or a.h==me or a.prone or a.lastState=="Wounded"
or s.roster[a.h]~=a or not a.postModel or a.postModel==""
or not(a.role=="head" or a.role=="officer" or a.role=="guard" or a.role=="raider")then return end
local b=w.bases[s.i]
if not b or s.uid~=b.head.uid or(if a.role=="raider" then s.battle~=C.player else b.owner~=C.player)then return end
local h=a.h
local model=call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
if type(model)~="string" or model:upper()~=a.postModel then
a.issued=true a.issue=nil a.issueUntil=nil
return
end
if not a.issue then
a.issued=true
if call("PED::IS_PED_A_PLAYER","h->b",h)~=false
or call("PED::IS_PED_HUMAN","h->b",h)~=true
or call("PED::IS_PED_INCAPACITATED","h->b",h)~=false then return end
if w.crewAim then
local old=call("PED::GET_PED_ACCURACY","h->i32",h)
if type(old)=="number" and U.aim(w,old)>old then call("PED::SET_PED_ACCURACY","h,i32->",h,U.aim(w,old))end
end
if not w.crewGear then return end
call("PED::_SET_TOTAL_PED_DAMAGE_MODIFIER","h,f32->",h,U.damage(w))
local item=U.issued(w,M,a.identity)
if not item.hash then return end
local accepted=call("VISE::_GIVE_ITEM_TO_PED","h,u32,i32,i32->i32",h,item.hash,1,2)
if accepted~=1 and accepted~=true then return end
a.issue=item a.issueUntil=w.t+4 a.issued=nil
end
local item=a.issue
if call("WEAPON::HAS_PED_GOT_WEAPON","h,u32,i32,b->b",h,item.hash,0,false)==true then
call("WEAPON::SET_CURRENT_PED_WEAPON","h,u32,b,i32,b,b,i32->",h,item.hash,true,0,false,false,0)
local ammo=call("WEAPON::GET_PED_AMMO_TYPE_FROM_WEAPON","h,u32->u32",h,item.hash)
if not ammo or ammo==0 then ammo=call("WEAPON::_GET_DEFAULT_AMMO_TYPE_FOR_WEAPON","u32->u32",item.hash)end
if type(ammo)=="number" and ammo>0 then
call("WEAPON::SET_PED_AMMO_BY_TYPE","h,u32,i32,u32->",h,ammo,item.rounds,0xE5191663)
end
elseif w.t<a.issueUntil then return end
a.issued=true a.issue=nil a.issueUntil=nil
end
return U
end)()

local HomeProps=(function()
local H={}
local props={
{"bed","0x95758A55E86A7159","0xE8175E4066E81080"},-- vise-validate: model-hash prop_am_bed_double_nm16_apt_1_02a, prop_am_mattress_queen_megarig_01a
{"locker","0x905AF98C04C5668C"},-- vise-validate: model-hash prop_am_toolbox_05a
{"coffee","0xCA1EB949EE05B38A"},-- vise-validate: model-hash prop_am_vending_coffee_01a
{"snack","0xB82F4058E281CD4F"},-- vise-validate: model-hash prop_am_vending_snacks_01a
{"clothes","0x55D4C39A585BCD93","0x59F6316D9E608EB4"},-- vise-validate: model-hash prop_am_furnset02_wardrobe_01a, prop_am_locker_changing_01a
{"guns","0xBE5C4E13D5DF45FE"},-- vise-validate: model-hash prop_am_locker_02b
}
local beside={locker="bed",coffee="locker",snack="coffee",clothes="locker",guns="clothes"}
local zero=string.rep("\0",16)
local function number(x)return type(x)=="number" and math.abs(x)<50000 end
local function handle(h)return type(h)=="string" and#h==16 and h~=zero end
local function close(a,b,r)
return a and a.x and a.y and(a.x-b.x)^2+(a.y-b.y)^2<r*r
end
local function release(c,p)
if p.req then
c.call("VISE::_CREATE_RELEASE","u32->b",p.req)
p.req=nil
end
if p.stream then
c.call("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",p.model)
p.stream=nil
end
end

local function receive(c,p)
local state,h=c.call("VISE::_CREATE_RESULT","u32->i32,h",p.req)
if state==1 or state==nil then return end
if state==2 and handle(h)and h~=c.rt.me then p.h=h end
release(c,p)
return true
end
local function belongs(c,p)
if not p.h or p.h==c.rt.me or not c.exists(p.h)then return false end
local object=c.call("ENTITY::IS_ENTITY_AN_OBJECT","h->b",p.h)
if object~=true then return object end
local model=c.call("ENTITY::GET_ENTITY_MODEL","h->u64",p.h)
if type(model)~="string" then return nil end
if model:upper()~=p.model:upper()then return false end
local x,y,z=c.pos(p.h)
if not(number(x)and number(y)and number(z))then return nil end
return math.abs(x-p.px)<.24 and math.abs(y-p.py)<.24
and math.abs(z-p.pz)<(if p.settled then .2 else p.height+1)
end
local styles={clothes=0x7D199FA6,guns=0x63351D54}
local function attached(c,p)
return c.call("MAP::GET_BLIP_FROM_ENTITY","h,u32->i32",p.h,0)
end
local function unlink(c,p,ours)
local id=p.blip
if not id then return end
p.blip=nil
if ours and attached(c,p)==id then
c.call("ENTITY::_CLEAR_ENTITY_INTERACTION_BLIP","h->",p.h)
end
local x,y,z=c.call("MAP::GET_BLIP_COORDS","i32->v3",id)
if number(x)and number(y)and number(z)and(x~=0 or y~=0 or z~=0)
and(x-p.px)^2+(y-p.py)^2+(z-p.pz)^2>9 then return end
local cell=buffer.create(4)
buffer.writei32(cell,0,id)
c.call("MAP::REMOVE_BLIP","buf->",cell)
end
local function storage(c,p)
local rt=c.rt
if rt.car or math.abs(rt.z-p.z)>3 or not close(rt,p,if p.blip then 20 else 16)then
unlink(c,p,true)
return
end
local old=attached(c,p)
if type(old)~="number" then return end
if p.blip and old~=p.blip then
unlink(c,p,true)
p.retry=c.w.t+2
return
end
if old~=0 and old~=-1 or c.w.t<(p.retry or 0)then return end
p.retry=c.w.t+(if close(rt,p,4)then .35 else 1)
local hash=c.call("ENTITY::_GET_LINKED_INTERACTION_HASH_OF_ENTITY","h->u32",p.h)
local linked=type(hash)=="number" and hash>0 and hash<4294967295
if not linked then
if not close(rt,p,4)then return end
local focus=buffer.create(16)
if not c.call("PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY","i32,buf,b,b->b",0,focus,false,false)
or buffer.readstring(focus,0,16)~=p.h then return end
end
local id=c.call("MAP::BLIP_ADD_FOR_ENTITY","u32,h,u32,i32,v3,b->i32",
styles[p.key],p.h,0,0,0,0,0,false)
if type(id)~="number" or id==0 or id==-1 then return end
p.blip=id
if attached(c,p)~=id then unlink(c,p,false)return end
c.call("ENTITY::_SET_ENTITY_INTERACTION_BLIP","h,i32->",p.h,id)
if c.log then c.log("Stock interaction / "..p.key.." / native marker attached / "..p.model)end
end
local function dispose(c,p,last)
if p.req and not receive(c,p)and not last then return false end
release(c,p)
local ours=belongs(c,p)
if p.blip then unlink(c,p,ours==true)end
if ours~=true then return ours==false or last end
c.call("OBJECT::DELETE_OBJECT","buf->",buffer.fromstring(p.h))
p.tries=(p.tries or 0)+1
return last or p.tries>=3 or not c.exists(p.h)
end
local function retire(c,p)
if not p or dispose(c,p,false)then return end
local rt=c.rt
rt.propCleanup=rt.propCleanup or{}
p.delay=0
table.insert(rt.propCleanup,p)
end
function H.sweep(c)
local pending=c.rt.propCleanup
if not pending then return end
for i=#pending,1,-1 do
local p=pending[i]
p.delay+=c.dt
if dispose(c,p,p.delay>=15)then table.remove(pending,i)end
end
if#pending==0 then c.rt.propCleanup=nil end
end
function H.clear(c,s)
if not s then return end
local q=s.furniture
if not q then return end
s.furniture=nil
retire(c,q.work)
for _,p in pairs(q.installed)do retire(c,p)end
s.homeProps=nil
end
function H.shutdown(c)
H.clear(c,c.rt.scene)
for _,p in ipairs(c.rt.propCleanup or{})do dispose(c,p,true)end
c.rt.propCleanup=nil
end

local function vector()return buffer.create(32)end
local low,high,normal,ground=vector(),vector(),vector(),vector()
local function bounds(call,p)
buffer.fill(low,0,0)
buffer.fill(high,0,0)
call("MISC::GET_MODEL_DIMENSIONS","u64,buf,buf->",p.model,low,high)
local function axis(i)
local a,b=buffer.readf32(low,i),buffer.readf32(high,i)
return b-a,(a+b)*.5
end
local w,dx=axis(0)
local d,dy=axis(4)
local h=axis(8)
local dz=buffer.readf32(low,8)
if not(w>=.15 and w<=3.2 and d>=.15 and d<=3.2 and h>=.08 and h<=3.1
and math.abs(dx)<1.65 and math.abs(dy)<1.65 and math.abs(dz)<3)then return false end
if p.key=="bed" and math.min(w,d)<1 then return false end
p.rx,p.ry,p.height=w/2,d/2,h
p.dx,p.dy,p.dz=dx,dy,dz
p.margin=math.sqrt(p.rx*p.rx+p.ry*p.ry)+1.3
return true
end
local function floorAt(call,x,y,z)
buffer.writef32(normal,8,0)
if call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,buf->b",x,y,z+2,ground,normal)~=true
or not(buffer.readf32(normal,8)>=.988)then return end
local floor=buffer.readf32(ground,0)
if not number(floor)or call("PATH::IS_POINT_ON_ROAD","v3->b",x,y,floor)~=false
or call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",x,y,floor+.85)~=0 then return end
local water=call("WATER::GET_WATER_HEIGHT_NO_WAVES","v3,buf->b",x,y,floor+.5,ground)
if water==false or(water==true and buffer.readf32(ground,0)<floor-.15)then return floor end
end
local function reserved(c,s,q,p)
if close(c.rt,p,8)or close(s.center,p,4)or not close(s.center,p,26)then return true end
for _,a in pairs(q.installed)do
if math.abs(a.x-p.x)<a.rx+p.rx+.85 and math.abs(a.y-p.y)<a.ry+p.ry+2 then return true end
end
for _,a in ipairs(s.positions or{})do if close(a,p,p.margin+1.6)then return true end end
local D=c.rt.deployment
if D and D.plan then
local plan=D.plan(s)
for _,side in ipairs({plan[true],plan[false]})do
for _,a in ipairs(side)do if close(a,p,p.margin+1.6)then return true end end
end
end
return false
end
local ped,xout,yout=vector(),vector(),vector()
local function vacant(c,s,q,p)
if reserved(c,s,q,p)then return false end
local call,x,y,z=c.call,p.x,p.y,p.z
if close(c.rt,p,40)and call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD","v3,buf,buf->b",x,y,z+p.height*.5,xout,yout)~=false then return false end
if call("PED::GET_CLOSEST_PED","v3,f32,b,b,buf,b,b,b,b->b",x,y,z,p.margin,true,true,ped,true,true,true,true)~=false
or call("VEHICLE::GET_CLOSEST_VEHICLE","v3,f32,u64,i32->h",x,y,z,p.margin+1,0,0)~=zero then return false end
return true
end
local function candidate(c,s,q,p)
p.attempt+=1
local a=q.installed[beside[p.key]]
local i=p.attempt
if a and i<=4 then
local gap=a.rx+p.rx+(if i<=2 then 1.1 else 2.2)
p.x=a.x+(if i%2==1 then gap else -gap)
p.y=a.y
else
local turn=(i-1)*2.39996+s.i*1.13+q.index*.38
local r=({8,10,14,17,20})[1+math.floor((i-1)/5)]
p.x=s.center.x+math.cos(turn)*r
p.y=s.center.y+math.sin(turn)*r
end
if reserved(c,s,q,p)then return end
local z=floorAt(c.call,p.x,p.y,s.center.z)
if not z or math.abs(z-s.center.z)>2 then return end
p.z=z
if not vacant(c,s,q,p)then return end
local x,y=p.x,p.y-p.ry-1
buffer.fill(ground,0,0)
if c.call("PATH::GET_SAFE_COORD_FOR_PED","v3,b,buf,i32->b",x,y,z,true,ground,0)~=true then return end
local u,v,w=buffer.readf32(ground,0),buffer.readf32(ground,4),buffer.readf32(ground,8)
if(u-x)^2+(v-y)^2<=1.2^2 and math.abs(w-z)<=.35 then
p.side=-1
end
end

local impact,hit,point,norm=vector(),vector(),vector(),vector()
local function outside(call,p)
for _,k in ipairs({-1,1})do
local x,y=p.x+(p.rx+.08)*k,p.y+(p.ry+.08)*p.side
local edge=floorAt(call,x,y,p.z)
if not edge or math.abs(edge-p.z)>.075 then return end
end
if call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",p.x,p.y+(p.ry+1.6)*p.side,p.z+.85)~=0
or call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",p.x+(p.rx+1.6)*p.side,p.y,p.z+.85)~=0 then return end
return true
end
local function room(call,p)
local height=math.max(2.2,p.height+.25)
local id=call("SHAPETEST::START_SHAPE_TEST_BOX","v3,v3,v3,i32,i32,h,i32->i32",
p.x,p.y,p.z+.13+height/2,p.rx*2+1.5,p.ry*2+2.6,height,0,0,0,2,511,zero,0)
if type(id)=="number" and id>0 then p.shape=id p.delay=0 end
end
local function shape(c,p)
p.delay+=c.dt
buffer.writei32(hit,0,if p.h then 0 else 1)
buffer.fill(impact,0,0)
buffer.writef32(norm,8,0)
local state=c.call("SHAPETEST::GET_SHAPE_TEST_RESULT","i32,buf,buf,buf,buf,b->u32",
p.shape,hit,point,norm,impact,false)
if state==1 and p.delay<.8 then return end
p.shape=nil
if state~=2 then return false end
if not p.h then return buffer.readi32(hit,0)==0 end
if buffer.readi32(hit,0)~=1 or buffer.readstring(impact,0,16)~=p.h then return false end
local x,y,z=buffer.readf32(point,0),buffer.readf32(point,4),buffer.readf32(point,8)
if not(math.abs(x-p.x)<=.12 and math.abs(y-p.y)<=.12 and z>p.z+.09 and z<=p.z+1.25
and z<=p.z+p.height+.08 and buffer.readf32(norm,8)>.92)then return false end
p.restZ=z
return true
end
local function start(c,s,q,p)
if not vacant(c,s,q,p)then return end
p.px,p.py,p.pz=p.x-p.dx,p.y-p.dy,p.z-p.dz+.02
local id=c.call("VISE::_CREATE_OBJECT_TRACKED","u64,v3,b->u32",p.model,p.px,p.py,p.pz,false)
if type(id)=="number" and id>0 then p.req=id p.delay=0 return true end
return false
end
local function align(c,s,q,p)
if not belongs(c,p)or not vacant(c,s,q,p)then return false end
c.call("ENTITY::SET_ENTITY_HEADING","h,f32->",p.h,0)
c.call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET","h,v3,b,b,b,f32->",p.h,p.px,p.py,p.pz,false,false,false,0)
c.call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",p.h,true)
p.delay=0
p.align=true
return true
end
local function level(c,p)
if not belongs(c,p)then return false end
local angle=c.call("ENTITY::GET_ENTITY_HEADING","h->f32",p.h)
if not number(angle)or math.cos(angle)<.999 then return false end
local x,y,z=c.pos(p.h)
return number(x)and number(y)and number(z)
and math.abs(x-p.px)<.08 and math.abs(y-p.py)<.08 and math.abs(z-p.pz)<.055
end
local function install(c,p)
if not level(c,p)then return false end
if c.call("ENTITY::HAS_COLLISION_LOADED_AROUND_ENTITY","h->b",p.h)~=true then
p.delay+=c.dt
if p.delay<1.5 then return end
return false
end
p.heading=0
p.settled=true
p.align=nil
if p.key~="bed" then return true end
local id=c.call("SHAPETEST::START_SHAPE_TEST_LOS_PROBE","v3,v3,i32,h,i32->i32",
p.x,p.y,p.z+p.height+.4,p.x,p.y,p.z-.05,511,zero,0)
if type(id)~="number" or id<=0 then return false end
p.shape=id
p.delay=0
end
local function nextProp(c,s,q,success,alternate)
local p=q.work
q.work=nil
if success then
q.installed[p.key]=p
else
retire(c,p)
if alternate and props[q.index][q.choice+1]then
q.choice+=1
return
end
end
q.index+=1
q.choice=2
end
local function step(c,s,q)
local p=q.work
if not p then
local spec=props[q.index]
if not spec then return end
p={key=spec[1],model=spec[q.choice],attempt=0,delay=0}
q.work=p
if c.call("STREAMING::IS_MODEL_VALID","u64->b",p.model)~=true then return nextProp(c,s,q,false,true)end
c.call("STREAMING::REQUEST_MODEL","u64->",p.model)
p.stream=true
elseif p.req then
p.delay+=c.dt
if receive(c,p)then
if not p.h or not align(c,s,q,p)then nextProp(c,s,q,false,true)end
elseif p.delay>=10 then nextProp(c,s,q,false)end
elseif p.shape then
local ok=shape(c,p)
if ok==nil then return end
if p.h then
local ready=ok and level(c,p)
return nextProp(c,s,q,ready,not ready)
end
if ok and start(c,s,q,p)==false then nextProp(c,s,q,false)end
elseif p.align then
local ready=install(c,p)
if ready~=nil then nextProp(c,s,q,ready,not ready)end
elseif not p.rx then
p.delay+=c.dt
if c.call("STREAMING::HAS_MODEL_LOADED","u64->b",p.model)==true then
if not bounds(c.call,p)then nextProp(c,s,q,false,true)end
elseif p.delay>=5 then nextProp(c,s,q,false,true)end
elseif p.side then
if not outside(c.call,p)then p.side=nil
elseif p.side==-1 then p.side=1
else p.side=nil room(c.call,p)end
elseif p.attempt>=25 then nextProp(c,s,q,false)
else candidate(c,s,q,p)end
end
function H.valid(c,p)
return p and p.settled and(p.key~="bed" or p.restZ~=nil)and belongs(c,p)
end
function H.update(c,s)
local rt,w=c.rt,c.w
local b=s and w and w.bases[s.i]
if not b or rt.scene~=s or s.battle or s.handoff or s.owner~=c.C.player or b.owner~=s.owner
or not s.center or s.center.retired or not close(rt,s.center,65)then return H.clear(c,s)end
local q=s.furniture
if not q then
if rt.propCleanup then return end
q={installed={},index=1,choice=2,check=0,age=0}
s.furniture=q
s.homeProps=q.installed
end
step(c,s,q)
q.age+=c.dt
if q.age>=.1 then
q.age=0
q.check=q.check%#props+1
local key=props[q.check][1]
local p=q.installed[key]
if p then
local ours=H.valid(c,p)
if ours==false then
unlink(c,p,false)
q.installed[key]=nil
elseif ours and styles[key]then storage(c,p)end
end
end
end
return H
end)()

local Home=(function()
local props=HomeProps
local upgrades=Upgrades
if not props then
local loader=require
props=loader("./homeprops")
upgrades=loader("./upgrades")
end
local H={sweep=props.sweep,shutdown=props.shutdown}
local zero=string.rep("\0",16)
local breeds={
{"Rottweiler","0x3CD15BC7AE86F886","Tank"},
{"Pit bull","0x93E7B25792C942F7","Pepper"},
{"Doberman","0x72FA12A8666EFEF6","Scout"},
{"German shepherd","0x1CFE14F55D98CE23","Radar"},
{"Catahoula cur","0x757D29DD008C9A10","Gumbo"},
}
local names={locker="Site locker",manager="Site manager",bed="Sleep",coffee="Coffee",snack="Snack"}
local function breed(model)
for i,r in ipairs(breeds)do if model==r[2]then return i end end
return 0
end
local function dollars(n)
return "$"..(tostring(n):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function dist(a,b)
if not a or not b or not a.z or not b.z then return math.huge end
return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)
end
local function quiet(c,s)
local w,r=c.w,c.rt
local b=s and w.bases[s.i]
if not b or b.owner~=c.C.player or s.owner~=b.owner or b.vacantUntil or s.handoff or b.head.uid~=s.uid
or s.battle or w.claim or r.car or(w.war and w.war.site==s.i)
or w.t<(s.combatUntil or 0)or w.t<(r.calmAt or 0)then return false end
local h,n=r.me,c.call
return c.exists(h)and c.dead(h)==false and n("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",h)==0
and n("PED::IS_PED_IN_COMBAT","h,h->b",h,zero)==false
and n("PED::IS_PED_SHOOTING","h->b",h)==false and n("PED::IS_PED_IN_MELEE_COMBAT","h->b",h)==false
and n("PED::COUNT_PEDS_IN_COMBAT_WITH_TARGET_WITHIN_RADIUS","h,v3,f32,i32->i32",h,r.x,r.y,r.z,100,0)==0
end
local function onFoot(c)
return c.call("PED::IS_PED_ON_FOOT","h->b",c.rt.me)==true and
c.call("PED::IS_PED_USING_ANY_SCENARIO","h,b->b",c.rt.me,false)==false
end
local function station(c,s,k)
if k=="manager" then
local h=c.rt.focus
local p=h and s.roster[h]
if not p or p.role~="head" or p.down or p.prone or p.killed or p.owner~=s.owner or not p.identity or p.identity.uid~=s.uid
or not c.exists(h)or c.dead(h)~=false then return end
local x,y,z=c.pos(h)
if z then return{x=x,y=y,z=z,h=h}end
else
local p=s.homeProps and s.homeProps[k]
if p and(if props.valid then props.valid(c,p)else c.exists(p.h))then return p end
end
end
local function sight(c,p)
return c.call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",c.rt.me,p.h,true,false)==true
end
local function restReason(c)
local w=c.w
if w.war or w.plan or w.claim then return "A turf war is pending." end
if w.job and w.job.active then return "Finish your contract before sleeping." end
if w.event and w.event.approached then return "Finish the encounter first." end
if c.rt.noClock then return "The clock is unavailable." end
end
function H.clear(c,s)
local r=c.rt
r.homeHint=nil r.homeUse=nil r.homeAt=nil
r.homeNear=nil r.homeGuide=nil
if s then props.clear(c,s)end
end
local function begin(c,t,key)
local s,w,r=c.rt.scene,c.w,c.rt
local p=station(c,s,key)
local sleep=key=="bed"
if p and(dist(r,p)>2.9 or not sight(c,p))then
t.msg=names[key].."   /   "..math.ceil(dist(r,p)).." m"
r.homeGuide={key=key,h=p.h,site=s.i,expires=w.t+24}
return
end
if sleep then
t.msg=restReason(c)
if t.msg then return end
if t.confirm~="sleep" then t.confirm="sleep" return end
elseif r.refreshments and(r.refreshments[key]or 0)>w.t then
t.msg="Ready in "..math.ceil(r.refreshments[key]-w.t).."s"
return
end
if not onFoot(c)then t.msg="Stand up first." return end
local me=r.me
local anchor={x=r.x,y=r.y,z=r.z}
local duration=if sleep then 11500 else 6500
local hash=if sleep then 0xCFA764BC elseif key=="coffee" then 0x68AA60CB else 0xA399EA23
local started
if sleep and p and p.restZ then
if math.abs(p.restZ-r.z)>1.65 then t.msg="Move closer to the bed." return end
started=pcall(c.vise.native.call,"TASK::TASK_START_SCENARIO_AT_POSITION",
"h,u32,f32,f32,f32,f32,i32,b,b,i32,f32,b->",me,hash,p.x,p.y,p.restZ,p.heading or 0,duration,false,true,0,-1,false)
anchor=p
else
started=c.NPC.set_scenario(me,hash,{duration_ms=duration,play_enter_anim=true,keep_blocking=true})
end
if not started then t.msg="Activity unavailable." return end
r.homeHint=nil r.homeNear=nil r.homeGuide=nil
r.homeUse={key=key,h=me,start=w.t,anchor=anchor,site=s.i,hours=t.hours}
return true
end
local function complete(c,a)
local n,r,key=c.call,c.rt,a.key
if key=="bed" then
local before=n("CLOCK::_GET_SECONDS_SINCE_BASE_YEAR","->i32")
if not before or restReason(c)then return end
n("CLOCK::ADD_TO_CLOCK_TIME","i32,i32,i32->",a.hours,0,0)
local now=n("CLOCK::_GET_SECONDS_SINCE_BASE_YEAR","->i32")
if not now or now-before<a.hours*3600-5 then return end
end
if key~="coffee" then
local hp=n("ENTITY::GET_ENTITY_HEALTH","h->i32",a.h)
local cap=n("PED::GET_PED_MAX_HEALTH","h->i32",a.h)
if hp and cap and hp>0 and hp<cap then
local add=if key=="bed" then cap else math.max(1,math.floor(cap*.15))
n("ENTITY::SET_ENTITY_HEALTH","h,i32,u64,u64,b,b->",a.h,math.min(hp+add,cap),"0x0000000000000000","0x0000000000000000",false,false)
end
end
if key~="snack" then n("PED::CHANGE_PED_STAMINA","h,f32->b",a.h,100.0)end
r.refreshments=r.refreshments or{}
r.refreshments[key]=c.w.t+90
end
function H.update(c,s)
local r,w=c.rt,c.w
r.homeHint=nil
if not s or s.owner~=c.C.player or s.handoff or s.battle or w.bases[s.i].owner~=c.C.player or s.uid~=w.bases[s.i].head.uid then
if s and s.homeProps then props.clear(c,s)end
r.homeUse=nil r.homeNear=nil r.homeGuide=nil
return
end
if dist(r,s.center)<=65 then props.update(c,s)
elseif s.homeProps then props.clear(c,s)end
local a=r.homeUse
if a then
local now=w.t
if a.site~=s.i or a.h~=r.me or now-a.start>14 or dist(r,a.anchor)>3.2 or not quiet(c,s)
or(a.key=="bed" and restReason(c))then r.homeUse=nil return end
if c.call("TASK::IS_PED_ACTIVE_IN_SCENARIO","h,b->b",r.me,false)==true then
a.since=a.since or now
local wait=if a.key=="bed" then 7 else 3
if now-a.since>=wait then
r.homeUse=nil
complete(c,a)
else
r.homeHint={text=names[a.key],progress=(now-a.since)/wait}
end
elseif a.since or now-a.start>3 then r.homeUse=nil end
return
end
if c.ui.open or c.ui.talk or r.car or r.ask or(w.event and w.event.approached)then return end
if w.t<(r.homeAt or 0)then r.homeHint=r.homeNear return end
r.homeAt=w.t+.18
r.homeNear=nil
local best=2.85
for _,k in ipairs({"locker","coffee","snack","bed","manager"})do
if k~="manager" and dist(r,s.homeProps and s.homeProps[k])>=best then continue end
local p=station(c,s,k)
local d=dist(r,p)
if d<best and sight(c,p)then
best=d
r.homeNear={text=names[k],site=s.i,key=k,h=p.h}
end
end
if r.homeNear then
for _,key in ipairs({"clothes","guns"})do
local cabinet=s.homeProps and s.homeProps[key]
if cabinet and dist(r,cabinet)<best and props.valid(c,cabinet)and sight(c,cabinet)then
r.homeNear=nil
break
end
end
if r.homeNear and not(quiet(c,s)and onFoot(c))then r.homeNear=nil end
end
local g=r.homeGuide
if g then
local target=station(c,s,g.key)
if w.t>=g.expires or g.site~=s.i or not target or target.h~=g.h or s.battle or w.claim then
r.homeGuide=nil
elseif r.homeNear and r.homeNear.h==g.h then
r.homeGuide=nil
else
local dx,dy=target.x-r.x,target.y-r.y
local direction=(if math.abs(dy)>.42*math.abs(dx)then(if dy>=0 then "N" else "S")else "")
..(if math.abs(dx)>.42*math.abs(dy)then(if dx>=0 then "E" else "W")else "")
g.x,g.y,g.z=target.x,target.y,target.z+(target.height or .8)+.35
g.text=names[g.key].."   /   "..direction.."   "..math.ceil(dist(r,target)).." m"
r.homeNear=g
end
end
r.homeHint=r.homeNear
end

local function numbers(c,t,outside)
local w,r=c.w,c.rt
t.normal,t.live,t.target=outside.guardCount(w,r)
t.held=w.families[c.C.player].funds
t.income=c.S.crew.rate(w,t.i)
local dog=r.scene.kennel and r.scene.kennel.pet
t.dogOnDuty=dog and not dog.down and t.animal and c.exists(dog.h)and c.dead(dog.h)==false
and r.scene.kennel.model==t.animal:upper()
end
function H.open(c,outside,hint)
local w,r=c.w,c.rt
local s=r.scene
if not hint or not hint.key or not s or s.i~=hint.site or not quiet(c,s)or not onFoot(c)then return end
local p=station(c,s,hint.key)
if not p or hint.h~=p.h or dist(r,p)>3 or not sight(c,p)then return end
local b=w.bases[s.i]
local t={house=true,i=s.i,uid=s.uid,handle=p.h,entry=hint.key,row=1,hours=6,
title=c.C.sites[s.i].label,manager=c.S.displayName(b.head),
dog=math.max(1,breed(b.watchDog)),animal=b.watchDog,pet=b.watchName}
numbers(c,t,outside)
t.posts=math.clamp(t.target,2,5)
t.bought=math.max(t.normal,b.paidPosts or 0)
t.rows={{"Guards","guards"},{"Guard dog","dog"},{"Name","name"},{"Sleep","bed"},
{"Coffee","coffee"},{"Snack","snack"}}
for i,it in ipairs(t.rows)do if it[2]==hint.key then t.row=i end end
return t
end
local function quote(t,k)
if k=="dog" and t.animal~=breeds[t.dog][2]then return 1800 end
if k=="guards" and t.posts>t.bought then return(t.posts-t.bought)*1250 end
return 0
end
local function commit(c,t,k,save)
local w,r=c.w,c.rt
local b=w.bases[t.i]
local amount=quote(t,k)
local row=breeds[t.dog]
local reason=if k=="dog" then "Guard dog" else "Guard posts"
if amount>0 then
if t.held<amount then t.msg="Short by "..dollars(amount-t.held)t.confirm=nil return end
local key=k.."/"..amount.."/"..t.held.."/"..t.posts.."/"..t.dog
if t.confirm~=key then t.confirm=key return end
end
t.confirm=nil
local count,bought,dog,name=b.postCount,b.paidPosts,b.watchDog,b.watchName
if t.animal~=dog or t.pet~=name or t.held~=w.families[c.C.player].funds then
t.msg="Site changed. Reopen the locker."
return
end
local function apply()
if k=="guards" then
b.postCount=t.posts b.paidPosts=math.max(t.bought,t.posts)
else b.watchDog=row[2]b.watchName=row[3]end
end
local function undo()b.postCount,b.paidPosts,b.watchDog,b.watchName=count,bought,dog,name end
local ok,why
if amount>0 then
ok,why=upgrades.spend(w,c.S,c.C,r,amount,reason,save,apply,undo)
else
apply()
ok=save(true)
if not ok then undo()end
end
if ok then
if k=="guards" then
t.target=t.posts t.bought=b.paidPosts
t.msg="New guard shift starts on your next visit."
else
t.animal=b.watchDog t.pet=b.watchName
t.msg=t.pet.."   /   "..row[1]
end
t.held=w.families[c.C.player].funds
else t.msg=why or "Could not save. No change made." end
end
local function typing(c,t,Name,dx,dy,accept,back,hit,save)
local draft=t.edit
if back then t.edit=nil return end
if hit then
local row,col=hit:match("^key:(%d+):(%d+)$")
if row then draft.row=tonumber(row)draft.col=tonumber(col)draft.side=0 end
end
local text=Name.navigate(draft,dx,dy,accept)
if text==nil then return end
if text==false then t.edit=nil return end
if#text>18 then draft.warning="18 characters maximum" return end
local b=c.w.bases[t.i]
if not b.watchDog or b.watchDog~=t.animal or t.pet~=b.watchName then t.edit=nil return end
b.watchName=text
if not save(true)then
b.watchName=t.pet
draft.warning="Could not save. No change made."
else
t.edit=nil t.pet=text t.msg=nil
end
end
function H.input(c,t,pointer,bridge,pad,pressed,dt,outside,Name,save)
local s=c.rt.scene
local b=c.w.bases[t.i]
if not s or not b or s.i~=t.i or s.uid~=t.uid or s.battle or s.handoff or s.owner~=c.C.player
or b.owner~=s.owner or b.head.uid~=t.uid or c.rt.car or c.w.claim then return true end
t.pointer=t.pointer or pointer.new(false)
t.gamepad=c.ui.gamepad t.changed=false
local dx,dy,enter,back=bridge.sample(t,pad,dt,pressed)
t.check=(t.check or 0)-dt
if enter or t.check<=0 then
if not quiet(c,s)or not onFoot(c)then return true end
local p=station(c,s,t.entry)
if not p or p.h~=t.handle or dist(c.rt,p)>4 then return true end
t.check=.1
if not sight(c,p)then
if back or t.obscured then return true end
t.obscured=true
return
end
t.obscured=nil
end
c.ui.gamepad=t.gamepad
c.ui.changed=c.ui.changed or t.changed
local m=t.pointer
local hit=m.free and m.hover or nil
if enter and(m.click or(m.free and t.gamepad))and not hit then enter=false end
if t.edit then
typing(c,t,Name,dx,dy,enter,back,hit,save)
return
end
if back then return true end
if m.wheelMoved and dy==0 then dy=-math.sign(m.zoom)m.free=false hit=nil end
local old=t.row
if hit and(m.moved or enter)then
local row,offset=hit:match("^station:(%d+):(%-?%d+)$")
if row then
t.row=tonumber(row)
if enter and offset~="0" then dx=tonumber(offset)enter=false end
elseif m.click then return end
end
if dy~=0 then t.row=(t.row+dy-1)%#t.rows+1 end
if dx~=0 or t.row~=old then t.msg=nil t.confirm=nil end
local k=t.rows[t.row][2]
if dx~=0 then
if k=="guards" then t.posts=math.clamp(t.posts+dx,2,5)
elseif k=="dog" then t.dog=(t.dog-1+dx)%#breeds+1
elseif k=="bed" then t.hours=(t.hours-1+dx)%8+1 end
end
if c.w.t>=(t.refresh or 0)then
t.refresh=c.w.t+.5
local funds=t.held
numbers(c,t,outside)
if funds~=t.held then t.confirm=nil end
end
if not enter then return end
c.ui.changed=true
pad.gate()
t.msg=nil
if k=="guards" then
if t.posts==t.target then t.msg="Choose the guard count with left or right."
else commit(c,t,k,save)end
elseif k=="dog" then
if breeds[t.dog][2]==t.animal then t.msg=t.pet
else commit(c,t,k,save)end
elseif k=="name" then
if t.animal then
t.edit=Name.open(t.pet)
t.edit.text=t.pet
t.edit.pet=true t.edit.side=0
table.clear(m.hits)
else t.msg="Choose a guard dog first." end
else return begin(c,t,k)end
end

local prompts={
guards="Guards start next visit. Your manager is counted separately.",
dog="Choose a breed. The new guard replaces the current dog at this site.",
name="Name your guard dog. Renaming is free.",
bed="Rest here to advance time and recover health and stamina.",
coffee="Recover stamina. The crew supplies the coffee.",
snack="Recover up to 15% of your health.",
}
local function value(t,k)
if k=="guards" then return tostring(t.posts)
elseif k=="dog" then return breeds[t.dog][1]
elseif k=="name" then return t.pet or "No guard dog"
elseif k=="bed" then return tostring(t.hours)..(if t.hours==1 then " hour" else " hours")
elseif k=="coffee" or k=="snack" then return "On the house"
end
end
function H.draw(v,rect,dot,line,label,face,paragraph,width,image,control,Name,colors,white,body,muted,mint,gold,night,translate)
local t=v.talk
local tone=colors.Crew or mint
if t.edit then
rect(-1800,-500,5200,2000,night,0,.9)
label("Name your guard dog",143,67,950,tone,face(43,3))
Name.draw(t.edit,rect,dot,line,label,paragraph,face,nil,colors,night,muted,white,muted,tone,mint,body,image,v.hit)
return
end
local y=437
for i=1,11 do rect(-1800,y-233+i*18,5200,18,night,0,.08*i-.02)end
rect(-1800,y-17,5200,1900,night,0,.88)
local f=if width(t.title,face(38,2))>477 then face(30,2)else face(38,2)
label(t.title,30,y,478,white,f)
image("swipe",27,y+49,310,7,.95,tone)
local function stat(title,s,at,color)
label(title,32,y+at,208,tone,face(24,2))
label(s,235,y+at,264,color or body,face(21),1,title=="Guard dog")
end
label("Site manager",32,y+77,445,tone,face(24,2))
label(t.manager,32,y+108,462,white,face(25,true))
stat("Income",dollars(t.income),168)
stat("Crew reserves",dollars(t.held),204)
stat("Guards on duty",tostring(t.live),260,white)
stat("Next shift",tostring(t.target),296)
if t.pet then
stat("Guard dog",t.pet,332)
label(if t.dogOnDuty then "On duty" else "Off duty",34,y+365,460,if t.dogOnDuty then mint else muted,face(20))
end
local current=t.rows[t.row][2]
local price=quote(t,current)
local hint=t.msg or(if t.confirm=="sleep" then "Confirm sleep"
elseif t.confirm then "Confirm purchase   /   "..dollars(price).."   /   "..dollars(t.held-price).." left"
elseif price>0 then dollars(price).."   /   "..(if t.held>=price then dollars(t.held-price).." left" else "Short by "..dollars(price-t.held))
else prompts[current])
if current=="dog" and t.pet and price>0 and not t.msg then
local old=translate("Current dog").."   "..t.pet.."   /   "..translate("Replace with").."   "..translate(breeds[t.dog][1]).."?"
label(old,550,y,845,gold,if width(old,face(22,true),true)>844 then face(19,true)else face(22,true),0,true)
label(hint,550,y+27,845,if t.confirm or price>t.held then gold else white,face(22,true))
else
paragraph(hint,550,y,845,if t.msg or t.confirm or price>t.held then gold else white,face(22,true),26,2)
end
for i,row in ipairs(t.rows)do
local k=row[2]
local yy=y+60+49*(i-1)
local active=t.row==i
local choose=k=="guards" or k=="dog" or k=="bed"
local x=if choose then 1254 else 1384
local locked=k=="name" and not t.pet
local tint=if active then tone elseif locked then muted else body
if v.hit then v.hit("station:"..i..":0",527,yy,x-527,46)end
if active then
dot(535,yy+21,4,tone)
image("swipe",548,yy+36,242,6,.97,tone)
end
label(if k=="dog" then "Breed" elseif k=="name" and not t.pet then "Current dog" else row[1],552,yy+4,305,tint,face(28,2))
label(value(t,k),902,yy+6,349,if active then white elseif locked then muted else body,face(22),1,k=="name" and t.pet~=nil)
if choose then
for _,d in ipairs({-1,1})do
if k=="guards" and(t.posts+d<2 or t.posts+d>5)then continue end
local px=if d==-1 then 1299 else 1368
local hot=v.pointer and v.pointer.free and v.pointer.hover=="station:"..i..":"..d
if v.hit then v.hit("station:"..i..":"..d,px-31,yy,62,46)end
for _,a in ipairs({-1,1})do
line(px+7*d,yy+22,px-6*d,yy+22+10*a,if hot then gold else tint,3)
end
end
end
end
local p=v.buttons
local mouse=v.pointer and v.pointer.free and not p
if not mouse then control(525,853,243,if p then "D-pad" else "WASD","Move",tone,0)end
control(776,853,310,if p then p.accept elseif mouse then "LMB" else "Enter",if t.confirm then "Confirm" else "Select",tone,.5)
control(1094,853,308,if p then p.back elseif mouse then "RMB" else "Backspace","Leave",tone,1)
end
function H.valid(b)
for _,v in pairs({post=b.postCount,paid=b.paidPosts})do
if type(v)~="number" or v%1~=0 or v<2 or v>5 then return false end
end
if not b.watchDog then return b.watchName==nil end
return breed(b.watchDog)>0 and type(b.watchName)=="string" and#b.watchName<=18 and b.watchName:find("%S")~=nil
and not b.watchName:find("[^%w '.,!@$&()_+?=%-]")
end
return H
end)()

local Progress=(function()
local P={}
local Budget=if Extended then Extended.saveBudget else require("./savebudget")
local INDEX="PerpetuitySharing1"
local ledger={"pending","banked","receipt","transfer","johnCredits","payAt","lastCalendar"}
local function valid(s)
return type(s)=="string" and(s:match("^SARC%d%d%d%d$")~=nil or s:match("^SAVE%d%d%d%d$")~=nil)
end
local function extract(w)
local t={}
for _,k in ipairs(ledger)do t[k]=w[k]end
return t
end
local function apply(w,t)
for _,k in ipairs(ledger)do w[k]=t[k]end
end
local function validIndex(t)
if type(t)~="table" or type(t.links)~="table" or type(t.archives)~="table" or t.version~=1 then return false end
if t.all and not(valid(t.all)and t.archives[t.all])then return false end
for s,done in pairs(t.archives)do if not valid(s)or done~=true then return false end end
for s,to in pairs(t.links)do
if not valid(s)or not valid(to)or t.links[to]or not t.archives[to]then return false end
end
return true
end
local function target(index,slot)
return index.all or index.links[slot]or slot
end
local function label(mode)
if mode.split then return "Separate copy" end
return if mode.all then "All saves / "..mode.to elseif mode.to then "Link / "..mode.to else "Per save"
end

function P.open(vise,slot,key,log,validateSource)
assert(valid(slot),"No confirmed story slot")
local db=vise.storage
local ok,index=pcall(db.get,INDEX)
local savedIndex=index
if ok and index==nil then index={version=1,links={},archives={}}end
if not ok or not validIndex(index)then
log("Cannot read campaign links for "..slot..". No writes allowed.")
return nil
end
local owner=target(index,slot)
local prefix=owner.."."
local p={owner=owner,slot=slot,native=db.native,atomic=db.atomic,order=db.order}
local budget=if db.native then{
used=0,read=function()end,refresh=function()end,
set=function(name,value)return db.set(prefix..name,value)end,
summary=function()return "SQLite / automatic backups" end
}else Budget.open(db,prefix,key,log)
p.budget=budget
budget.read(INDEX,savedIndex)
local deferred={}
local primary,others=nil,nil
local last="none this session"
local function describe()
return "story "..slot.." / campaign "..owner
end
if slot~=owner then log("Linked "..describe())end
if db.native then
function p.keys()
local a={}
for _,k in ipairs(db.keys())do
if k:sub(1,#prefix)==prefix then table.insert(a,k:sub(#prefix+1))end
end
return a
end
function p.remove(k)return db.remove(prefix..k)end
end
function p.get(k)
local worked,value=pcall(db.get,prefix..k)
if not worked then
log("Read exception / "..describe().." / "..k)
p.readError=true
error("Storage read failed")
end
budget.read(prefix..k,value)
return value
end
function p.enter(w,validate)
if w==nil then
return owner==slot and not index.archives[slot]and p.get("worldNews")==nil
and p.get("encounterReports")==nil and p.get("inPerpetuityJournalV1")==nil
end
if w.slotLedgers~=nil and type(w.slotLedgers)~="table" then return false end
for sid,account in pairs(w.slotLedgers or{})do
if not valid(sid)or sid==owner or type(account)~="table"
or type(account.pending)~="number" or type(account.banked)~="number" then return false end
end
if owner==slot then return true end
others=table.clone(w.slotLedgers or{})
primary=extract(w)
local t=others[slot]
if t==nil then t={pending=0,banked=0}end
if type(t)~="table" then return false end
apply(w,t)
w.slotLedgers=nil
return validate(w)
end
function p.alone()
if owner~=slot or target(index,slot)~=slot then return false end
for _,to in pairs(index.links)do if to==slot then return false end end
return true
end
function p.snapshot(w,pack)
if owner==slot then return pack(w)end
local t=table.clone(w)
local list=table.clone(others)
list[slot]=extract(w)
t.slotLedgers=list
apply(t,primary)
return pack(t)
end
function p.failed(reason,k)
if p.failure~=reason then
log("Save "..reason.." / "..describe().." / "..(k or key).." / last campaign write "..last..
(if db.native then ". Check PerpetuityStorage.asi, disk space and the database folder." else ". Check the runner's scripts/.data write access, disk space and VISE storage limit."))
end
p.failure=reason
return false
end
function p.set(k,v)
if p.readError then return p.failed("blocked after read error",k)end
local now=vise.perf.now_ms
local t=now()
local worked,saved=pcall(budget.set,k,v)
local ms=now()-t
if ms>=5 then log(string.format("Save %s %.1f ms",k,ms))end
if not worked or saved~=true then
local reason=if worked then "refused" else "exception"
if k==key then return p.failed(reason)end
if not deferred[k]then log("Save "..reason.." / "..describe().." / "..k.." / last campaign write "..last)end
deferred[k]=true
p.deferred=k
return false
end
if k==key then
last=owner.." seq "..tostring(v.seq).." at "..math.floor(t/1000).."s"
if p.failure then log("Campaign write recovered / "..last)end
p.failure=nil
elseif deferred[k]then
deferred[k]=nil
p.deferred=next(deferred)
end
return true
end
local function current()
return{to=index.all or index.links[slot],all=index.all~=nil}
end
function p.row(edit)
local m=if edit then edit.choices[edit.cursor]else current()
local note
if edit then
note=edit.problem or edit.preview
else
note=p.message or("Playing "..owner..". Choose a separate campaign, link this save to another, or share one across this runner. BuckMe stays per save. Changes apply on the next Story load.")
end
return{"Campaign saving",label(m),note}
end
function p.select(edit,step)
edit.cursor=(edit.cursor+step-1)%#edit.choices+1
edit.problem=nil edit.confirm=nil
local m=edit.choices[edit.cursor]
if m.split then
edit.preview="For a copied Story save. Start a new, separate campaign and ledger. After confirming, save GTA in the copy and reload it. The original campaign stays intact."
return
end
local to=m.to or slot
local read,w=pcall(db.get,to.."."..key)
if read and w==nil and not m.to and not index.archives[to]then
edit.preview="Stop sharing. Begin a separate campaign on this save at the next Story load. Other explicit links stay in effect."
return
end
if not read or type(w)~="table" or type(w.jobs)~="number" then
edit.problem="Source unavailable. No changes made."
return
end
local preview=to.." / "..tostring(w.jobs).." jobs. "
local hint=if m.all then "All saves on this runner, including new games, will use this campaign."
elseif m.to and index.all then "Stop sharing across this runner. Link this save only. Its original campaign stays separate."
elseif m.to then "Only link saves from one playthrough. This save's original campaign stays separate."
elseif index.all then "Stop sharing across this runner. Other explicit links stay in effect. Restore this save's own campaign."
else "Restore this save's independent campaign. Other saves keep their choices."
edit.preview=preview..hint.." BuckMe stays per save. Applies on next Story load."
end
function p.choose(edit)
local choices={{},{all=true,to=owner}}
local otherUser=false
for _,to in pairs(index.links)do if to==slot then otherUser=true end end
local listed,keys=pcall(db.campaigns or db.keys)
if not otherUser and listed and type(keys)=="table" then
table.sort(keys)
for _,k in ipairs(keys)do
local to=k:match("^(%w+)%.campaign$")
if valid(to)and to~=slot and not index.links[to]then table.insert(choices,{to=to})end
end
end
if p.split and not index.all then table.insert(choices,{split=true})end
edit.choices=choices edit.cursor=1
for i,m in ipairs(choices)do if label(m)==label(current())then edit.cursor=i break end end
p.select(edit,0)
end
local function archive(to,created)
local path=to..".beforeSharing."
for _,k in ipairs({key,"worldNews","encounterReports","inPerpetuityJournalV1"})do
local v=db.get(to.."."..k)
assert(v~=nil or k~=key)
if v~=nil then
local dst=path..k
assert(db.get(dst)==nil and db.set(dst,v)==true)
table.insert(created,dst)
end
end
end
function p.commit(edit,save,awaiting)
if edit.problem then return false end
local m=edit.choices[edit.cursor]
if label(m)==label(current())then return true end
if not edit.confirm then
edit.confirm=true
edit.preview="Confirm "..label(m).."? "..edit.preview
return false
end
if awaiting or not save()or p.deferred then
edit.problem="Wait for payments and saving to finish, then try again."
return false
end
if m.split then
local id,why=p.split()
if not id then edit.problem=why return false end
p.message="Separate copy "..id.." reserved. Save GTA in the copy and reload it. This session still uses "..owner.."."
p.split=nil
return true
end
local nextIndex={version=1,links=table.clone(index.links),archives=table.clone(index.archives)}
if m.all then nextIndex.all=m.to else nextIndex.links[slot]=m.to end
local created={}
local function link()
local source=m.to or slot
local v=db.get(source.."."..key)
if v or m.to or index.archives[source]then assert(validateSource(v))end
if m.to and not nextIndex.archives[m.to]then
if db.native then assert(db.archive(m.to.."."))else archive(m.to,created)end
nextIndex.archives[m.to]=true
end
assert(validIndex(nextIndex)and db.set(INDEX,nextIndex)==true)
return true
end
local wrote=pcall(function()
if db.native then assert(db.backup()and db.atomic(link))else link()end
end)
if not wrote then
for _,k in ipairs(created)do pcall(db.remove,k)end
log("Sharing change failed / "..describe()..". Check source, backup keys and available storage.")
edit.problem="Could not verify the campaign or save its backup and links. Check vise.log. No switch made."
return false
end
index=nextIndex
budget.refresh()
p.message="Saved. Still playing "..owner..". Load a Story save to switch. Independent campaigns and per-save BuckMe records are kept."
return true
end
return p
end
return P
end)()

local Neighborhoods=(function()
local landmarks={
{"Guardia",-1053,212},{"Guardia",-1298,443},{"Guardia",-1829,357},
{"Guardia",-2750,918},{"Guardia",-2068,1145},
{"S4S",-1134,1208},{"S4S",-629,1645},{"S4S",-622,1918},
{"PTT",-1411,-1281},{"PTT",-1707,-1772},{"PTT",-1653,-2047},{"PTT",-1756,-2422},
{"M7",-2966,-3442},{"M7",-2613,-3592},{"M7",-2574,-3051},{"M7",-2223,-3188}
}
local mix={"General","Guardia","S4S","PTT","M7","Polilla"}
local function district(x,y)
local best,key=625^2,nil
if x and y then
for _,p in ipairs(landmarks)do
local d=(x-p[2])^2+(y-p[3])^2
if d<best then best,key=d,p[1]end
end
end
return key
end
local function combine(words,more)
local seen,list={},{}
for _,source in ipairs({string.split(words," "),more or{}})do
for _,v in ipairs(source)do
if v~="" and not seen[v]then
table.insert(list,v)
seen[v]=true
end
end
end
return list
end
return function(C,data)
local pools={}
for id,r in pairs(data)do
local g=C.groups[id]or C.groups.Crew
pools[id]={combine(r[1]),combine(r[2],g.first),combine(r[3],g.last)}
end
for id,g in pairs(C.groups)do
if g.first and not pools[id]then
pools[id]={pools.General[1],combine(data.General[2],g.first),combine(data.General[3],g.last)}
end
end
return function(w,used,labels)
local cache={}
local function keep(p)
if not p or not p.name then return end
local key=p.name:lower()
used[key]=true
if p.uid and key~="" and not labels[key]and not cache[p.uid]then cache[p.uid]=p.name end
end
for _,b in ipairs(w.bases)do
keep(b.head)keep(b.localMember)
for _,p in ipairs(b.vets or{})do keep(p)end
end
for _,list in ipairs({w.crew or{},w.locals or{},w.displaced or{},w.links or{}})do
for _,p in ipairs(list)do keep(p)end
end
keep(w.job)
return function(id,owner,male,x,y)
if cache[id]then return cache[id]end
local n=(48271*id+43)%2147483647
local function roll(limit)
n=(n*48271)%2147483647
return n%limit+1
end
local who=if male==false then 1 elseif male==true or owner~="Civilian" then 2 else roll(2)
local family=pools[owner]
local area=not family and district(x,y)
local localPool=family or(area and roll(100)<=75 and pools[area])
local function draw(pool)
local given,last=pool[who],pool[3]
local a,b=given[roll(#given)],last[roll(#last)]
local name=a.." "..b
local key=name:lower()
if a==b or used[key]then return end
used[key]=true
cache[id]=name
return name
end
for k=1,64 do
local pool=if localPool and k<=16 then localPool
elseif not area and not family and k<=8 and roll(2)==1 then pools.General
else pools[mix[roll(#mix)]]
local name=draw(pool)
if name then return name end
end
local p=localPool or pools.General
local name=p[who][roll(#p[who])].." "..p[3][roll(#p[3])].."-"..p[3][roll(#p[3])]
cache[id]=name used[name:lower()]=true
return name
end,cache
end
end
end)()

local Bodyguard=Extended.bodyguard

local Assault=(function()
local duty=(Extended and Extended.duty)or require("./duty")
local raid={}
local function interior(call,h)
local id=call("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",h)
return type(id)=="number" and id>0
end
local function bearing(x,y)
if x*x+y*y<4 then return "close" end
return({"E","NE","N","NW","W","SW","S","SE"})[math.round(math.atan2(y,x)*4/math.pi)%8+1]
end
function raid.survey(w,s,rt,call,pos,cl,cfg)
local prev=s.tracked
if w.t<(s.surveyAt or 0)and not(prev and(prev.down or prev.unknown or prev.killed
or(prev.prone and(s.battle or cfg.countIncapacitated))))then return end
s.tracked=nil
s.surveyAt=w.t+.8
local wanted=nil
s.unconfirmed=nil
if cl then
wanted={}
for _,g in ipairs(cl.guards or{})do
if not g.dead and not(cfg.countIncapacitated and g.down)then wanted[g.uid]=true end
end
end
local focus,last,n=nil,nil,0
for _,p in ipairs(rt.actors)do
if p.role=="raider" or p.owner~=s.owner or p.killed or(wanted and not wanted[p.identity and p.identity.uid])then continue end
local x,y,z
if not(p.down or p.unknown)then x,y,z=pos(p.h)end
if not z then
if p.spottedAt and(not last or p.spottedAt>last.spottedAt)then last=p end
continue
end
if wanted then wanted[p.identity.uid]=nil end
if p.prone and(s.battle or cfg.countIncapacitated)then continue end
n+=1
p.spottedX,p.spottedY,p.spottedZ,p.spottedAt=x,y,z,w.t
if not focus or p.role=="head" then focus=p end
end
s.where=nil
if wanted then
local missing=0
for _ in pairs(wanted)do missing+=1 end
if missing>0 then s.unconfirmed=missing end
end
if n>2 or(not cl and not s.engaged and not s.alert)then return end
local target=focus or((cl or s.unseen or s.alert or s.engaged)and last)
if not target then return end
local dx,dy,dz=target.spottedX-rt.x,target.spottedY-rt.y,target.spottedZ-rt.z
local floor=if dz>2.6 then "above" elseif dz<-2.6 then "below"
elseif focus and interior(call,focus.h)then "inside" else nil
local clue=(if focus then "Defender " else "Last seen ")..bearing(dx,dy).." "..math.round(math.sqrt(dx*dx+dy*dy)).." m"
if floor then clue..=" / "..floor end
s.tracked=focus
s.where=clue
end
function raid.reconcile(s,actors,cl,w,S,check)
local rows=cl.guards
local index=s.frozen
local o=w.options
local guaranteed=o and(o.sbClaim or(cl.crewAttack and o.sbWin))
if not index or index.rows~=rows or index.count~=#rows then
index={rows=rows,count=#rows,byId={}}
for _,g in ipairs(rows)do
if g.uid and not index.byId[g.uid]then index.byId[g.uid]=g end
end
s.frozen=index
end
if not index.odds or index.guaranteed~=guaranteed then
index.odds=S.odds(cl,w)
index.guaranteed=guaranteed
end
local changed=false
for _,p in ipairs(actors)do
local uid=p.identity and p.identity.uid
if not uid then continue end
local g=index.byId[uid]
if g then
local dead,down=g.dead,g.down
check(p,g)
if g.dead~=dead or(not g.down)~=(not down)then changed=true end
elseif p.killed and p.killCredit and p.unnamed and p.role~="head" and p.role~="raider" and p.owner==s.owner then
local bonus={uid=uid,unnamed=true,dead=true,credit=true,bonus=true}
index.byId[uid]=bonus
table.insert(rows,bonus)
index.count+=1
changed=true
end
end
if not changed then return false end
local before=index.odds
index.odds=S.odds(cl,w)
return index.odds~=before
end
function raid.result(a,s,holding,attacking,resting,foesDown,allowDown,pending)
if not a.wave or pending then return end
local lost=a.lost+(if allowDown then resting else 0)
local beaten=a.defeated+(if allowDown then foesDown else 0)
if not attacking and beaten>=a.wave and(holding or a.defeated>=a.wave)then return false end
if not holding and attacking and lost>0 and lost>=s.defenseSize and(a.leaderDown or s.engaged)
and(lost>=(a.posts or 3)or(s.guardFailures or 0)>=3)then return true end
end
function raid.discover(w,s,rt,call,exists,dead,pos,closest,ownerOf,register,radius,crew)
if w.t<(s.sweepAt or 0)then return end
s.sweepAt=w.t+.38
local c=s.center
local n=s.search or 0
s.search=n+1
local rad=if n%3==0 then 0 elseif n%3==1 then 19 else math.min(37,radius-10)
local x,y,z=c.x+math.cos(n*2.4)*rad,c.y+math.sin(n*2.4)*rad,c.z
local origin=if rad==0 then "center" else "outer"
if n%4==0 and(rt.x-c.x)^2+(rt.y-c.y)^2<radius^2 then x,y,z,origin=rt.x,rt.y,rt.z,"player" end
local checked={}
local function member(h,pool)
if not h or checked[h]or h==rt.me or s.roster[h]or duty.byHandle(rt,h)
or(rt.outside and rt.outside[h])then return end
checked[h]=true
if not exists(h)then return end
local u,v,q=pos(h)
if not q or(u-c.x)^2+(v-c.y)^2>(if pool then 22^2 else radius^2)
or math.abs(q-c.z)>(if pool then 9 else 12)or dead(h)~=false then return end
if call("PED::IS_PED_HUMAN","h->b",h)~=true or call("PED::_IS_PED_A_COP","h->b",h)~=false
or call("PED::IS_PED_A_PLAYER","h->b",h)~=false or call("PED::IS_PED_INCAPACITATED","h->b",h)~=false
or call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)~=false then return end
local id=call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
if type(id)~="string" or id=="" then return end
local owner=ownerOf(h,id:upper())
if owner~=s.owner then
if crew and s.owner==crew and owner then
s.flank=s.flank or{}
if#s.flank<8 then table.insert(s.flank,h)end
end
return
end
register(s,h,s.owner,"guard",true,true)
end
local capacity,standing,attack=0,0,{}
for _,p in ipairs(rt.actors)do
if p.down then continue end
if p.role~="raider" then
capacity+=1
if not(p.prone or p.unknown or p.killed)then standing+=1 end
elseif not p.prone then table.insert(attack,p.h)end
end
local fallback=false
s.pages=s.pages or{}
local function sweep(u,v,q,key,flank)
if not q or capacity>=18 or#rt.actors>=48 then return end
local nearby,page
local offset=s.pages[key]or 0
if rt.candidates then nearby,page=rt.candidates(u,v,q,16,offset,8)end
if nearby then s.pages[key]=page or(offset+8)%math.max(1,#nearby)end
if not nearby or#nearby==0 then
fallback=true
if not closest then return end
if flank then u+=6*math.cos(n*2.4)v+=6*math.sin(n*2.4)end
nearby={closest(u,v,q,16,true)}
end
for i=1,math.min(#nearby,8)do
if capacity>=18 or#rt.actors>=48 then break end
local before=#rt.actors
member(nearby[if page~=nil then i else(offset+i-1)%#nearby+1])
capacity+=#rt.actors-before
standing+=#rt.actors-before
end
end
if#attack>0 then
local h=attack[n%#attack+1]
if exists(h)then
local u,v,q=pos(h)
sweep(u,v,q,h,true)
end
end
sweep(x,y,z,origin,false)
local delay=if fallback or s.unseen or s.unconfirmed or standing==0 then 2 else 4
if s.engaged and standing<=2 and capacity<18 and w.t>=(s.poolAt or 0)then
s.poolAt=w.t+delay
local size=call("VISE::_POOL_SNAPSHOT","i32->i32",0)
if type(size)=="number" and size>0 and size<65536 then
for j=1,math.min(size,10)do
if#rt.actors>=48 or capacity>=18 then break end
local k=(s.poolIndex or 0)%size
s.poolIndex=k+1
local h=call("VISE::_POOL_SNAPSHOT_AT","i32,i32->h",0,k)
local before=#rt.actors
if type(h)=="string" and#h==16 then member(h,true)end
capacity+=#rt.actors-before
end
end
end
end

function raid.advance(w,s,rt,call,pos,engage)
if w.t<(s.assaultAt or 0)then return end
s.assaultAt=w.t+.44
local attack,defend={},{}
for _,p in ipairs(rt.actors)do
if p.down or p.unknown or p.prone or p.killed or s.roster[p.h]~=p or p.h==rt.me or duty.byHandle(rt,p.h)then continue end
if p.role=="raider" then
if p.owner==s.owner or(s.battle and p.owner~=s.battle)then continue end
elseif p.owner~=s.owner then continue end
local model=call("ENTITY::GET_ENTITY_MODEL","h->u64",p.h)
if type(model)~="string" or model=="" then continue end
p.raidModel=p.raidModel or p.model or model:upper()
if model:upper()~=p.raidModel:upper()then continue end
local x,y,z=pos(p.h)
if z then
table.insert(if p.role=="raider" then attack else defend,{p=p,x=x,y=y,z=z,load=0})
end
end
if#defend==0 or(#attack==0 and not(s.intruders and next(s.intruders)))then return end
local function sight(h,row)
return call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",h,row.p.h,true,false)
end
local function order(row,opposition,push)
local p=row.p
local best,score,dist=nil,math.huge,0
local alt,second,range=nil,math.huge,0
for _,other in ipairs(opposition)do
local gap=math.sqrt((row.x-other.x)^2+(row.y-other.y)^2+(row.z-other.z)^2)
local close=gap<=12
local weight=gap+(if close then math.min(2,other.load*.7)-9 else other.load*8)
if p.objective==other.p.h then weight-=if close then 1 else 4 end
if weight<score then
alt,second,range=best,score,dist
best,score,dist=other,weight,gap
elseif weight<second then alt,second,range=other,weight,gap end
end
local clear=sight(p.h,best)
if clear==false and alt and range<=math.max(16,dist+7)and sight(p.h,alt)==true then
best,dist,clear=alt,range,true
end
best.load+=1
local foe=best.p.h
if p.objective~=foe then
p.objective=foe p.closeAt=nil p.pushAfter=nil p.progressAt=w.t p.gap=dist
p.against=nil p.nextTask=nil
end
if p.against==foe and call("PED::IS_PED_SHOOTING","h->b",p.h)==true then
local current=not p.station and call("PED::GET_CURRENT_TARGET_FOR_PED","h->h",p.h)
if current==foe and w.war and w.war.site==s.i and p.identity and not p.unnamed
and p.owner==s.owner and best.p.role=="raider" and best.p.owner==w.war.attacker then
p.foughtFor=w.war p.foughtAs=p.identity.uid
end
if not current or current==foe then p.progressAt=w.t p.gap=dist return end
end
if dist<=p.gap-2 then p.progressAt=w.t p.gap=dist end
local blocked=clear==false and dist>1.5
local pressing=push and(blocked or dist>16 and w.t-p.progressAt>3.8)
if p.closeAt and w.t<p.closeAt and(blocked or dist>13)then return end
if pressing and not p.closeAt and w.t>=(p.pushAfter or 0)then
local indoor=blocked and(math.abs(row.z-best.z)>2.6 or dist<9)
if blocked and not indoor then
if best.inside==nil then best.inside=interior(call,foe)end
indoor=best.inside
end
local duration=if indoor then 7 else 4.5
p.closeAt=w.t+duration p.pushAfter=p.closeAt+1.5
p.against=nil p.nextTask=nil
call("TASK::TASK_GO_TO_ENTITY","h,h,i32,f32,f32->",p.h,foe,duration*1000,if indoor then 1.25 elseif blocked then 2 else 5,2)
return
end
if p.closeAt then p.closeAt=nil p.progressAt=w.t end
if p.against==foe then
if w.t<(p.retryCombat or 0)then return end
if w.t-p.progressAt<2.5 and call("PED::IS_PED_IN_COMBAT","h,h->b",p.h,foe)==true then return end
p.against=nil p.nextTask=nil
end
engage(p,foe)
p.retryCombat=w.t+2.5
end
for _,row in ipairs(attack)do order(row,defend,true)end
if s.battle and s.intruders then
for h,p in pairs(s.intruders)do
if s.roster[h]or w.t>p.untilTime or h==rt.me or duty.byHandle(rt,h)or(rt.outside and rt.outside[h])
or not p.victim
or call("ENTITY::DOES_ENTITY_EXIST","h->b",h)~=true
or call("ENTITY::IS_ENTITY_DEAD","h->b",h)~=false
or call("PED::IS_PED_INCAPACITATED","h->b",h)~=false
or call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)~=false then continue end
local id=call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
if type(id)~="string" or id:upper()~=p.model then continue end
local x,y,z=pos(h)
if not z then continue end
local enemy={p=p,x=x,y=y,z=z,load=0}
local closest,best,alt,second=nil,math.huge,nil,math.huge
for _,row in ipairs(defend)do
if row.taken or row.p.owner==p.owner then continue end
local d=(row.x-x)^2+(row.y-y)^2+(row.z-z)^2
if d>38^2 then continue end
if row.p.h==p.victim then d-=2000 elseif row.p.objective==h then d-=100 end
if d<best then alt,second=closest,best closest,best=row,d
elseif d<second then alt,second=row,d end
end
if closest and sight(closest.p.h,enemy)~=true then
closest=if alt and sight(alt.p.h,enemy)==true then alt else nil
end
if closest then
closest.taken=true
order(closest,{enemy},false)
end
end
end
if#attack>0 then
for _,row in ipairs(defend)do if not row.taken then order(row,attack,false)end end
end
end
function raid.remember(s,war,base,crew,exists,dead,credit)
if not war or war.site~=s.i or s.owner~=crew or base.owner~=crew or base.head.uid~=war.uid then return end
local seen={}
for h,p in pairs(s.roster)do
if p.foughtFor~=war then continue end
p.foughtFor=nil
local person=p.identity
if person and person.uid and person.uid==p.foughtAs and not seen[person.uid]and p.owner==crew and h==p.h
and not(p.down or p.unknown or p.prone or p.killed or p.unnamed or p.role=="raider")
and exists(h)and dead(h)==false then
seen[person.uid]=true
credit(person,s.i)
end
end
end
return raid
end)()

local Raid=(function()
local duty=(Extended and Extended.duty)or require("./duty")
local attackers={
[2]=6,[3]=6,[11]=6,[13]=6,[16]=6,[25]=6,[27]=6,[29]=6,[31]=6,[37]=6,[38]=6,
[4]=8,[5]=8,[6]=8,[7]=8,[8]=8,[12]=8,[19]=8,[20]=8,[21]=8,[24]=8,[26]=8,[30]=8,[39]=8,
[1]=10,[10]=10,[15]=10,[22]=10,[28]=10,[34]=10,[35]=10,
[9]=12,[17]=12,[18]=12,[23]=12,[32]=12,[33]=12,[36]=12,
}
local defense={[6]=3,[8]=5,[10]=6,[12]=6}
local minGap,maxGap=8,25
local function pushGap(war)return maxGap-3*math.clamp(war.support or 0,0,3)end
local source=require
local function new(C,NPC,rt,walkable,register,exists,dead,log,call,factory)
local deployment=(factory or source("./deployment"))(rt,walkable,call,exists)
rt.deployment=deployment
local function requested(s,w)
if s.owner~=C.player then return end
local n=w.bases[s.i].postCount
if type(n)=="number" and n==n then return math.clamp(math.floor(n),2,5)end
end
function deployment.staffing(s,w)
local normal=if rt.independent then(defense[attackers[s.i]]or 3)-1 else 1
return normal,requested(s,w)or normal
end

local pending=NPC.Director.new({auto_cleanup_on_unload=false})
local function accompany(w,s,lead,staffing)
local j=if staffing then{}else w.job
local title=if staffing then "Crew guard" else "Contract guard"
local limit=if j.rank=="Boss" then 4 elseif j.rank=="Captain" then 3 else 2
if staffing then
local _,count=deployment.staffing(s,w)
limit=count
end
local nextTry,remaining=w.t,j.escortCount or limit
local existing,accepting
local interior
local sent,tries,timeouts=0,0,0
local missedLook=false
local function loss()
j.escortCount=math.max(0,(j.escortCount or limit)-1)
rt.dirtyAt=math.min(rt.dirtyAt,w.t+1)
end
local function enlist(a)
if a.onDefeat==loss then return end
remaining-=1
a.onDefeat=loss
if not staffing then a.escort=j.uid end
if a.killed then loss()end
end
local function posts(x,y,z)
for _,a in ipairs(rt.actors)do
if remaining<=0 then break end
if a.h~=lead and a.owner==s.owner and(a.role=="guard" or a.role=="officer")
and a.onDefeat~=loss and exists(a.h)then
local u,v,h=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",a.h,true)
if staffing and(a.down or a.prone or dead(a.h)~=false
or(a.staff and s.returningGuard)
or(a.resident and call("PED::IS_PED_FLEEING","h->b",a.h)))then continue end
if h and math.abs(h-z)<=4 and(u-x)^2+(v-y)^2<=22^2 then
local room=call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",u,v,h)
if room==interior or((not room or room<=0)and not interior)then enlist(a)end
end
end
end
end
local request
local function arrived(h,err)
if h and existing[h]then pending:untrack(h)return end
if not accepting or rt.scene~=s or rt.focus~=lead or(not staffing and w.job~=j)
or w.bases[s.i].head.uid~=s.uid or w.bases[s.i].owner~=s.owner then return end
if not h then
deployment.retry(s,request)
missedLook=true
if err=="spawned ped did not arrive before timeout" then timeouts+=1 end
nextTry=w.t+math.min(3,.4*tries)
log(title.." deferred / "..s.center.label.." / "..tostring(err))
return
end
if not s.roster[h]and remaining<=0 then pending:delete(h)return end
pending:untrack(h)
if not exists(h)then return end
s.guest:track(h)
if dead(h)==true then remaining-=1 loss()return end
register(s,h,s.owner,"guard")
if not s.roster[h]then return end
if staffing then s.roster[h].onDuty=true end
deployment.accept(s,request,h)
enlist(s.roster[h])
tries=0
sent+=1
missedLook=false
log(title.." arrived / "..s.center.label.." / "..sent)
end
return function(dt,active)
local ended=not active or(not staffing and j~=w.job)or rt.focus~=lead or not exists(lead)or dead(lead)~=false
if ended or(s.roster[lead]and s.roster[lead].prone)
or call("PED::IS_PED_INCAPACITATED","h->b",lead)==true then
if pending:pending_count()>0 then
accepting=false
pending:tick(dt)
pending:cleanup("delete")
end
if active and ended then s.escort=nil end
return
end
if w.t<nextTry then return end
local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",lead,true)
if not z then return end
local room=call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",x,y,z)
interior=if room and room>0 then room else nil
posts(x,y,z)
if pending:pending_count()>0 then
pending:tick(dt)
if pending:pending_count()>0 or w.t<nextTry then return end
end
if remaining<=0 or timeouts>=2 then s.escort=nil return end
local models=C.groups[s.owner].models
local slot=2+(sent+tries)%(if staffing and rt.independent then#models-1 else 2)
local alternate=if sent==0 and s.returningGuard then nil else C.pickWoman(s.owner,s.uid*31+sent)
local model=if s.guardModel and sent==0 and not missedLook then s.guardModel
elseif alternate and not missedLook and call("STREAMING::HAS_MODEL_LOADED","u64->b",alternate)==true then alternate
else models[slot]
local outfits=C.groups[s.owner].outfits
local returning=s.guardModel and sent==0 and s.returningGuard
if outfits and s.owner==C.player and not(returning and returning.originCrew)and not missedLook then
local female=C.womanModel(model)or model==outfits[2]or returning and C.isWoman(returning)
local chosen=outfits[if female then 2 else 1]
if call("STREAMING::HAS_MODEL_LOADED","u64->b",chosen)==true then
model=chosen
if returning then s.guardModel=chosen end
end
end
if call("STREAMING::HAS_MODEL_LOADED","u64->b",model)~=true then
model=models[if slot==2 then 3 else 2]
if call("STREAMING::HAS_MODEL_LOADED","u64->b",model)~=true then nextTry=w.t+.25 return end
end
local p,searching=deployment.pick(s,true,"escort",{x=x,y=y,z=z,interior=interior,relax=not staffing and tries>=3},w.t)
if searching then return end
tries+=1
if not p then nextTry=w.t+math.min(1,.25*tries)return end
request=p
existing=table.clone(s.roster)
accepting=true
pending:spawn_async({model=model,x=p.x,y=p.y,z=p.z,heading=math.atan2(p.x-x,y-p.y),
snap_ground=false,behavior="none",block_non_temp_events=staffing,search_radius=2.8,
async_candidates=if staffing and rt.staffCandidates then rt.staffCandidates(model)else rt.asyncCandidates,timeout_ms=3500},arrived)
pending:tick(dt)
end
end

local function standEasy(row)
row.against=nil row.nextTask=nil row.objective=nil row.retryCombat=nil
row.closeAt=nil row.pushAfter=nil row.gap=nil row.progressAt=nil
end
local function standDown(s,winner)
if winner then
local kept={}
for n=#rt.actors,1,-1 do
local row=rt.actors[n]
if row.role=="raider" and row.owner==winner and not row.down
and exists(row.h)and dead(row.h)==false then
s.wave:untrack(row.h)
standEasy(row)
row.role="guard" row.arrived=true
if winner==C.player then
row.homePost=true
row.station=rt.independent
end
table.insert(kept,table.remove(rt.actors,n))
end
end
return function(scene)
scene.guest=NPC.Director.new({auto_cleanup_on_unload=false})
for _,row in ipairs(kept)do
scene.guest:track(row.h)
scene.roster[row.h]=row
table.insert(rt.actors,row)
end
end
end
for n=#rt.actors,1,-1 do
local row=rt.actors[n]
if row.role=="raider" then
s.roster[row.h]=nil
table.remove(rt.actors,n)
else
if row.reinforcement and s.wave then
s.wave:untrack(row.h)
s.guest=s.guest or NPC.Director.new({auto_cleanup_on_unload=false})
if exists(row.h)then s.guest:track(row.h)end
row.reinforcement=nil
end
standEasy(row)
end
end
if s.wave then
if rt.cleanupCast then rt.cleanupCast(s.wave)else s.wave:cleanup("delete")end
end
s.wave=nil s.sentLeader=nil s.battle=nil s.engaged=nil s.defenseSize=nil s.raiders=0
s.unseen=nil s.pendingPost=nil s.resting=nil s.where=nil
s.entryBlocked=nil s.sendNext=nil s.positions=nil s.blocked=nil s.searchLanes=nil
s.intruders=nil s.flank=nil s.watchVisitor=nil
s.priorLosses=nil s.raidProbe=nil s.raidStart=nil s.nextArrival=nil s.retries=nil s.guardFailures=nil
end

local function residents(s,war,leaving,radius)
if leaving then
local list={war=war}
for _,row in ipairs(rt.actors)do
if row.resident and not row.transferred and not row.down and exists(row.h)then
table.insert(list,{row.h,call("ENTITY::GET_ENTITY_MODEL","h->u64",row.h),row.role})
end
end
rt.raidLocals=list
return
end
local list=rt.raidLocals
if not list or list.war~=war then return end
rt.raidLocals=nil
for _,v in ipairs(list)do
local h=v[1]
if not v[2]or not exists(h)or call("ENTITY::GET_ENTITY_MODEL","h->u64",h)~=v[2]
or call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)~=false then continue end
local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
local p=s.center
if z and(x-p.x)^2+(y-p.y)^2+(z-p.z)^2<=radius^2 then
register(s,h,s.owner,if v[3]=="head" then "officer" else v[3],true)
end
end
end

local function release(w,s,war,posts)
local sent=war.released or 0
local remaining=war.wave-sent
local groups=math.max(if sent==0 then 2 else 1,math.ceil(remaining/4))
local count=math.ceil(remaining/groups)
war.released=sent+count
war.nextPush=nil
if war.released<war.wave then
war.pushLoss=war.defeated
war.pushPosts=posts
else
war.pushLoss=nil war.pushPosts=nil
end
rt.dirtyAt=math.min(rt.dirtyAt,w.t+1)
log("Turf war / "..s.center.label.." / "..C.groups[war.attacker].label.." sending "..count
.." / "..war.released.." of "..war.wave.." committed")
end
local function raid(w,s,war,dt,defenders)
if w.war~=war then return end
local minimum=attackers[s.i]or 6
local window=if minimum>8 or defenders>8 then 90 else 60
if not war.wave and not war.extended and war.ends>w.t and war.ends<w.t+window then
war.extended=true
war.ends=w.t+window
rt.dirtyAt=math.min(rt.dirtyAt,w.t+1)
log("Turf war / "..s.center.label.." / late arrival, "..window.." seconds remaining")
end
local elapsed=w.t-(s.raidStart or s.since)
if elapsed<2 then return end
if s.wave and s.wave:pending_count()>0 then
s.wave:tick(dt)
return
end
if w.t<(s.nextArrival or 0)then return end
s.priorLosses=s.priorLosses or war.defeated
local sent=s.raiders+s.priorLosses
if war.wave and sent>=war.wave and not war.extra then return end
local waiting=war.released and sent>=war.released
if waiting and not war.nextPush then
war.nextPush=w.t+pushGap(war)
rt.dirtyAt=math.min(rt.dirtyAt,w.t+1)
end
local quota=if war.wave then war.posts or 3 else defense[minimum]
if not war.wave then
local count=requested(s,w)
if count then quota=count+1 end
end
local posts,onlyStaff=war.lost,true
for _,row in ipairs(rt.actors)do
if row.role~="raider" and not row.down and not row.killed then
posts+=1
if not row.staff then onlyStaff=false end
end
end
local lead=(posts<quota or(onlyStaff and posts>war.lost))and not rt.focus
and not war.leaderDown and not s.sentLeader and not rt.failed
and not w.bases[s.i].head.due and(s.owner==C.player or not s.original or s.stock)
if not war.wave then
if war.extra then quota=math.min(6,math.max(quota,posts))+war.extra end
if posts<quota and elapsed<2.5 then return end
war.posts=quota
war.wave=math.clamp(posts+(if lead then 1 else 0),minimum,12)
log("Turf war / "..s.center.label.." / "..defenders.." defenders present, "..quota.." posts")
release(w,s,war,math.max(quota,posts+(if lead then 1 else 0)))
waiting=sent>=war.released
if waiting then war.nextPush=w.t+pushGap(war)end
end
if sent>=war.wave and not war.extra then return end
local defending=(posts<quota or lead)and(s.guardFailures or 0)<3
if sent>=war.wave then
if not defending then return end
elseif(s.sendNext and(not waiting or w.t>=war.nextPush))or(not waiting and war.attacker==C.player and defenders>0 and not lead and s.raiders==0)then
defending=false
end
if waiting and not defending then
if w.t<war.nextPush-pushGap(war)+minGap then return end
if w.t<war.nextPush and war.defeated<=(war.pushLoss or war.defeated)
and posts<=(war.pushPosts or posts)then return end
release(w,s,war,posts)
end
lead=lead and defending
local p,searching=deployment.pick(s,defending,nil,nil,w.t)
if searching then return end
if not p then
if defending then s.sendNext=true else s.entryBlocked=true end
if defending and war.extra and sent>=war.wave then s.guardFailures=(s.guardFailures or 0)+1 end
s.nextArrival=w.t+.5
if w.t>=(s.raidWarning or 0)then
log("Turf war / "..s.center.label.." / looking for a clear arrival point")
s.raidWarning=w.t+12
end
return
end
local owner=if defending then s.owner else war.attacker
s.sendNext=defending and war.attacker==C.player and not waiting
local models=C.groups[owner].models
local index=if defending then posts+32 else sent
local model=if lead then models[1]else models[2+(index+(s.retries or 0))%2]
if not lead and(s.retries or 0)==0 then
model=C.pickWoman(owner,math.floor(war.ends*10)*97+s.i*71+index)or model
elseif lead and s.original then
if C.isWoman(w.bases[s.i].head)then
model=if(s.retries or 0)==0 then s.original else C.women[owner][1]
elseif(s.retries or 0)==0 and call("STREAMING::HAS_MODEL_LOADED","u64->b",s.original)then model=s.original end
end
if defending and not lead and s.guardModel and posts==1 and(s.retries or 0)==0
and call("STREAMING::HAS_MODEL_LOADED","u64->b",s.guardModel)then model=s.guardModel end
local outfits=C.groups[owner].outfits
local returning=defending and not lead and s.guardModel and posts==1 and s.returningGuard
if owner==C.player and outfits and(s.retries or 0)==0 and not(lead and w.bases[s.i].head.originCrew)
and not(returning and returning.originCrew)then
local female=C.womanModel(model)or model==outfits[2]or returning and C.isWoman(returning)
local chosen=outfits[if female then 2 else 1]
if call("STREAMING::HAS_MODEL_LOADED","u64->b",chosen)==true then
model=chosen
if returning then s.guardModel=chosen end
end
end
s.wave=s.wave or NPC.Director.new({auto_cleanup_on_unload=false})
s.nextArrival=w.t+.15
local role=if lead then "officer" elseif defending then "guard" else "raider"
local existing=table.clone(s.roster)
local wave=s.wave
s.pendingPost=defending
local localCrew=owner==C.player
wave:spawn_async({model=model,x=p.x,y=p.y,z=p.z,heading=math.atan2(p.x-s.center.x,s.center.y-p.y),
snap_ground=false,behavior="none",block_non_temp_events=localCrew,search_radius=2.8,
async_candidates=if localCrew and rt.staffCandidates then rt.staffCandidates(model)else rt.asyncCandidates,timeout_ms=if localCrew then 5000 else 3500},function(h,err)
if s.wave==wave then s.pendingPost=nil end
if h and(existing[h]or s.roster[h])then wave:untrack(h)return end
if rt.scene~=s or w.war~=war or s.wave~=wave then
if h and h~=rt.me and not duty.byHandle(rt,h)
and not(rt.scene and rt.scene.roster and rt.scene.roster[h])
and wave.peds and table.find(wave:peds(),h)and exists(h)and dead(h)==false
and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)==false
and call("ENTITY::GET_ENTITY_MODEL","h->u64",h)==model then wave:delete(h)end
return
end
if not h or not exists(h)or dead(h)~=false then
deployment.retry(s,p)
if not defending then s.entryBlocked=true end
if defending then s.guardFailures=(s.guardFailures or 0)+1 end
s.retries=(s.retries or 0)+1
s.nextArrival=w.t+.5
log("Turf war / "..s.center.label.." / arrival deferred / "..tostring(err))
return
end
register(s,h,owner,role)
local row=s.roster[h]
if not row or row.owner~=owner or row.role~=role or row.resident then s.wave:untrack(h)return end
deployment.accept(s,p,h)
if not defending then s.entryBlocked=nil end
if localCrew and not defending and call("PED::GET_PED_CONFIG_FLAG","h,i32->b",h,33)==true then
row.attackFriends=true
call("PED::SET_PED_CONFIG_FLAG","h,i32,b->",h,33,false)
end
local preset=NPC.LOADOUTS and NPC.LOADOUTS.POLICE_OFFICER
if(not row.station or not defending)and preset and NPC.give_loadout then
row.equipped=pcall(NPC.give_loadout,h,preset)
end
if localCrew then call("PED::SET_PED_COMBAT_ABILITY","h,i32->",h,2)end
for _,k in ipairs({7,8,65})do call("PED::SET_PED_COMBAT_ATTRIBUTES","h,i32,b->",h,k,k==7)end
call("PED::SET_PED_FLEE_ATTRIBUTES","h,i32,b->",h,0,false)
s.retries=nil
if defending then
row.reinforcement=true
if lead then s.sentLeader=h end
log("Turf war / "..s.center.label.." / "..role.." arrived / "..owner)
else
local timing=if w.t>=war.ends then "overtime" else math.ceil(war.ends-w.t).." s left"
log("Turf war / "..s.center.label.." / "..owner.." raider "..s.raiders..
" arrived / "..timing.." / "..tostring(p.source))
end
if not defending and war.released and war.released<war.wave
and s.raiders+s.priorLosses>=war.released and not war.nextPush then
war.nextPush=w.t+pushGap(war)
rt.dirtyAt=math.min(rt.dirtyAt,w.t+1)
elseif s.raiders+s.priorLosses>=war.wave then
log("Turf war / "..s.center.label.." / "..s.raiders.." attackers arrived, "..s.priorLosses.." prior losses")
end
end)
s.wave:tick(dt)
end
return raid,accompany,standDown,residents
end
return new
end)()

local Convoy=(function()
local duty=(Extended and Extended.duty)or require("./duty")
local loadModule=require
local history=if Extended then Extended.vehicles else loadModule("./vehicles")
local V={}
local zero=string.rep("\0",16)
local keys={"convoyFront","convoyRear"}
local models={
"0xBF0A70C52349C98F",-- vise-validate: model-hash (four-door sedan)
"0xAC66DA55BED1EB5F",-- vise-validate: model-hash (Baller)
}
local needed={"PED::SET_PED_INTO_VEHICLE","TASK::_TASK_VEHICLE_DRIVE_TO_COORD_2",
"TASK::TASK_LEAVE_ANY_VEHICLE","VEHICLE::SET_VEHICLE_ENGINE_ON",
"MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","PATH::IS_POINT_ON_ROAD",
"PED::IS_PED_IN_ANY_VEHICLE","VEHICLE::GET_VEHICLE_MODEL_NUMBER_OF_SEATS"}
local height,normal=buffer.create(4),buffer.create(16)
local function road(c,d,x,y,z)
buffer.writef32(normal,8,0)
if c.call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,buf->b",x,y,z+3,height,normal)~=true then return end
local h=buffer.readf32(height,0)
if math.abs(h-z)>2.1 or buffer.readf32(normal,8)<.93
or c.call("PATH::IS_POINT_ON_ROAD","v3->b",x,y,h)~=true then return end
local p={x=x,y=y,z=h}
if d.dry(p)then return p end
end
local function gap(a,b)
return(a.x-b.x)^2+(a.y-b.y)^2
end
local function clear(c,d,p)
return p and gap(p,c.rt)<104^2 and d.stage(p)
and c.call("INTERIOR::GET_INTERIOR_AT_COORDS","v3->i32",p.x,p.y,p.z+1)==0
and c.call("VEHICLE::GET_CLOSEST_VEHICLE","v3,f32,u64,i32->h",p.x,p.y,p.z,8,0,0)==zero
and not d.closest(p.x,p.y,p.z,4)
end
local function route(c,v,d)
local n=d.probe
d.probe+=1
local k=n%11
local offset=math.floor(n/11)
local a=d.angle+(if k%2==1 then 1 else -1)*math.ceil(k/2)*.265
local u,b=math.cos(a),math.sin(a)
local side=({3,-3,9,-9,16,-16})[offset+1]
local back=if offset<2 then 47 else 73
local x,y=c.rt.x-u*back-b*side,c.rt.y-b*back+u*side
if(x-v.x)^2+(y-v.y)^2>140^2 then return end
local lead=road(c,d,x,y,c.rt.z)
if not clear(c,d,lead)then return end
local rear=road(c,d,x-14*u,y-14*b,lead.z)
if not clear(c,d,rear)or not road(c,d,x-7*u,y-7*b,lead.z)then return end
for _,p in ipairs({lead,rear})do
for _,s in ipairs({-1.2,1.2})do
for _,t in ipairs({-2.6,2.6})do
local q=road(c,d,p.x+u*t-b*s,p.y+b*t+u*s,p.z)
if not q or math.abs(q.z-p.z)>.45 then return end
end
end
end
local finish=lead
for i=1,6 do
finish=road(c,d,x+u*i*8,y+b*i*8,finish.z)
if not finish then return end
end
if gap(finish,d.target)>=gap(lead,d.target)then return end
d.u,d.b,d.finish=u,b,finish
d.cars={}
for j,p in ipairs({lead,rear})do
d.cars[j]={start=p,age=0,heading=math.atan2(-u,b),model=history.model(c.w,v.attack.attacker,j,models),crew={}}
end
end

local function same(c,h,id)
if not h or h==c.rt.me or duty.byHandle(c.rt,h)or not c.exists(h)then return false end
local model=c.call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
return type(model)=="string" and model:upper()==id:upper()
end
local function seat(c,r,i)
return c.call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",r.car,i)
end
local function ours(c,r)
if r.car==c.rt.car or not same(c,r.car,r.model)or c.dead(r.car)~=false then return false end
for i=-1,2 do
local h=seat(c,r,i)
local p=r.crew[i+2]
if h~=zero and(not p or p.h~=h or not same(c,h,p.model))then return false end
end
return true
end
local function ready(c,p)
return same(c,p.h,p.model)and c.dead(p.h)==false
and c.call("PED::IS_PED_INCAPACITATED","h->b",p.h)==false
end
local function principal(c,a)
local w,S,C=c.w,c.S,c.C
local i=a.origin
local b=w.bases[i]
if not c.people or not S.rank or not b or a.attacker==C.player or a.attacker=="Independent"
or b.owner~=a.attacker or b.tasks or b.vacantUntil or C.sites[i].retired or i==a.site
or w.claim or w.event or(w.job and(w.job.active or w.job.site==i))then return end
local p=b.head
if not p or not p.uid or p.uid<=0 or p.due or p.rankAt or p.fallen or p.recruited
or S.rank(w,i)~="Boss" or(S.stillHere and S.stillHere(p.uid))
or(p.uid+math.floor(a.departed*10)+a.site)%4~=0 then return end
local target=w.bases[a.site]
if not target or target.owner==a.attacker or target.head.uid~=a.uid or target.vacantUntil or target.tasks then return end
local row=c.journal and c.journal:lookup(p.uid)
if row and row.status=="Dead" then return end
local pool=C.groups[b.owner].models
local model=pool[1]
if p.look then
if type(p.look)~="string" then return end
model=nil
for _,id in ipairs(pool)do if id:upper()==p.look:upper()then model=id break end end
elseif p.female then return end
if model then return p,model end
end
local function onDuty(c,v)
local a=v.attack
local b=c.w.bases[a.origin]
return c.w.war==a and b and b.owner==a.attacker and b.head==v.boss.identity
and not b.vacantUntil and not b.tasks and not b.head.due and not b.head.fallen
and not(c.w.claim and c.w.claim.site==a.origin)and c.S.rank(c.w,a.origin)=="Boss"
end
local function recruit(c,v,d)
local ix=#v.actors
local car=d.cars[1+math.floor(ix/2)]
local p=car.start
local side=if ix%2==0 then -2.5 else 2.5
local x,y=p.x-side*d.b,p.y+side*d.u
if not d.stage({x=x,y=y,z=p.z})or d.closest(x,y,p.z,1.8)then d.failed=true return end
local model=c.C.groups[v.attack.attacker].models[2+ix%2]
local boss
if ix==3 then
local who,look=principal(c,v.attack)
if who then boss=who model=look end
end
if not model then d.failed=true return end
v.dir:spawn_async({model=model,x=x,y=y,z=p.z,heading=car.heading,behavior="none",
block_non_temp_events=true,visible=false,snap_ground=true,search_radius=1.8,
async_candidates=c.rt.asyncCandidates,timeout_ms=2500},function(h)
if not h then d.failed=true return end
for _,other in ipairs(v.actors)do if other.h==h then d.failed=true return end end
if c.rt.scouts~=v or c.w.war~=v.attack or not same(c,h,model)
or c.call("PED::IS_PED_A_PLAYER","h->b",h)~=false then
v.dir:untrack(h)d.failed=true return
end
local actor={h=h,model=model,car=car,seat=ix%2-1}
local u,b,z=c.pos(h)
if not z or(u-x)^2+(b-y)^2>2^2 or math.abs(z-p.z)>2 or not ready(c,actor)
or not d.stage({x=u,y=b,z=z})then d.failed=true return end
if boss then
if c.people.namedResident(h,model:upper())then v.dir:untrack(h)d.failed=true return end
d.principal=boss
v.reserved=actor
end
table.insert(v.actors,actor)
table.insert(car.crew,actor)
end)
end
local function drive(c,r,q,speed)
c.call("TASK::_TASK_VEHICLE_DRIVE_TO_COORD_2","h,v3,f32,i32,i32,f32,f32->",
r.car,q.x,q.y,q.z,speed,0,0x104083,5,8)
end
local function visible(c,p)
c.call("ENTITY::SET_ENTITY_VISIBLE","h,b->",p.h,true)
c.call("ENTITY::SET_ENTITY_ALPHA","h,i32,b->",p.h,255,false)
end
local function setup(c,v,d)
local t=c.w.t
if d.failed or t-v.started>13 or v.attack.arrival-t<6 or gap(c.rt,v)>165^2 then return "foot" end
if not d.cars then
for _=1,3 do
route(c,v,d)
if d.cars then break end
if d.probe>=66 then return "foot" end
end
return
end
for _,r in ipairs(d.cars)do
if not r.car then
r.age+=c.dt
if not d.stage(r.start)then return "foot" end
local state=c.parking.prepare(c,r)
if state=="failed" then return "foot" end
return
end
if not d.boarded and(not d.stage(r.start)or not c.parking.still(c,r))then return "foot" end
end
if v.dir:pending_count()>0 then return end
if#v.actors<4 then recruit(c,v,d)return end
for _,p in ipairs(v.actors)do if not ready(c,p)then return "foot" end end
if d.principal then
local p,id=principal(c,v.attack)
if p~=d.principal or id~=v.reserved.model then return "foot" end
end
if not d.boarded then
for _,p in ipairs(v.actors)do
if c.call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",p.h,true,false,false)~=false then return "foot" end
local kit=c.NPC.LOADOUTS and c.NPC.LOADOUTS.POLICE_OFFICER
if kit and c.NPC.give_loadout then pcall(c.NPC.give_loadout,p.h,kit)end
c.call("PED::SET_PED_FLEE_ATTRIBUTES","h,i32,b->",p.h,0,false)
c.call("PED::SET_PED_INTO_VEHICLE","h,h,i32->",p.h,p.car.car,p.seat)
end
d.boarded=t
return
end
if t-d.boarded>1.5 then return "foot" end
for _,r in ipairs(d.cars)do
if not ours(c,r)then return "foot" end
for _,p in ipairs(r.crew)do if seat(c,r,p.seat)~=p.h then return end end
end
if d.principal then
local p=v.reserved
local a=v.attack
p.identity,p.owner,p.post,p.branch=d.principal,a.attacker,"Boss",a.origin
v.boss,v.reserved=p,nil
a.bossUid=p.identity.uid
d.encounter={site=a.origin,owner=a.attacker,person=a.bossUid,pendingDiscovery=true}
end
for _,p in ipairs(v.actors)do visible(c,p)end
for index,r in ipairs(d.cars)do
c.call("VEHICLE::SET_VEHICLE_ENGINE_ON","h,b,b,b->",r.car,true,true,false)
r.speed=if index==1 then 12 else 11.5
r.progress=t r.last=r.start
drive(c,r,d.finish,r.speed)
history.convoy(c,v,d,index,r)
end
d.active=true
v.attack.scouted=true
c.rt.dirtyAt=math.min(c.rt.dirtyAt or math.huge,t+1)
local words=c.rt.words
c.notify(words[7],c.C.groups[v.attack.attacker].label..words[9]..(d.destination or d.target.label).."."..(d.recognition or ""),5)
end

local turns={0,.18,-.18,.37,-.37,.59,-.59}
local function extend(c,d)
local p=d.finish
local heading=math.atan2(d.b,d.u)
local dx,dy=d.target.x-p.x,d.target.y-p.y
local steer=math.clamp(math.atan2(d.u*dy-d.b*dx,d.u*dx+d.b*dy),-.12,.12)
for _=1,2 do
d.turn=(d.turn or 0)+1
if d.turn>#turns then d.stop=true return end
local a=heading+turns[d.turn]+steer
local u,b=math.cos(a),math.sin(a)
local q=p
for j=1,5 do
q=road(c,d,p.x+u*j*8,p.y+b*j*8,q.z)
if not q then break end
end
if q and gap(q,d.target)<gap(p,d.target)then
d.u,d.b,d.finish,d.turn=u,b,q,nil
for _,r in ipairs(d.cars)do
if not r.out and not r.lost then drive(c,r,q,r.speed)end
end
return
end
end
end
local function casualties(c,v,d)
for _,p in ipairs(v.actors)do
local boss=p==v.boss
if p.done and not boss then continue end
if not same(c,p.h,p.model)then
v.dir:untrack(p.h)p.done=true
if boss then v.boss=nil end
continue
end
local dead=c.dead(p.h)
if boss and not onDuty(c,v)then continue end
if boss and type(dead)=="boolean" then
d.encounter.approached=not dead and c.call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",c.rt.me,p.h,true,false)==true
c.people.street(d.encounter,p,true)
if d.encounter.approached then history.passenger(c,p)end
if dead then
c.S.successor(c.w,v.attack.origin,p.identity.uid)
c.rt.dirtyAt=c.w.t
v.reserved=p
v.boss=nil
end
end
if p.done then continue end
if dead==false and c.call("PED::IS_PED_INCAPACITATED","h->b",p.h)==true then
p.downAt=p.downAt or c.w.t
else p.downAt=nil end
if dead==true or(p.downAt and c.w.t-p.downAt>=1.25)then
p.done=true
v.attack.defeated+=1
c.rt.dirtyAt=math.min(c.rt.dirtyAt or math.huge,c.w.t+1)
c.notify("Interception",c.rt.words[8]..(d.destination or d.target.label)..".",4)
end
end
end
local function dismount(c,d,r)
if not r.pos then return end
local speed=c.call("ENTITY::GET_ENTITY_SPEED","h->f32",r.car)
if type(speed)~="number" then return end
if speed>2 then
if not r.braking and not r.crew[1].done and seat(c,r,-1)==r.crew[1].h then
r.braking=true
local q=road(c,d,r.pos.x+d.u*8,r.pos.y+d.b*8,r.pos.z)
if q then drive(c,r,q,1.5)end
end
return
end
for _,p in ipairs(r.crew)do
if not p.done and not p.downAt and seat(c,r,p.seat)==p.h and c.w.t>=(p.exitAt or 0)then
c.call("TASK::TASK_LEAVE_ANY_VEHICLE","h,i32,i32->",p.h,0,0)
p.exitAt=c.w.t+4
end
end
end
local function active(c,v,d,map)
local r,t=c.rt,c.w.t
if v.boss and not onDuty(c,v)then return "done" end
casualties(c,v,d)
local live,near
for _,p in ipairs(v.actors)do
if p.done then continue end
local x,y,z=c.pos(p.h)
if z then
if not live then map.approach(c.w,x,y,z)live=true end
local dist=(x-r.x)^2+(y-r.y)^2+(z-r.z)^2
if dist<180^2 then near=true end
if c.hit(p.h,r.me)or(r.car and c.hit(p.h,r.car))or
(dist<27^2 and c.w.bases[v.attack.site].owner==c.C.player
and c.call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",p.h,r.me,true,false)==true)then
d.engaged=true
end
end
end
if not live or not near then return "done" end
local front
for _,car in ipairs(d.cars)do
if car.lost then continue end
if not ours(c,car)then
history.lost(c,car,c.w)
car.lost=true car.releaseOnly=true car.pos=nil
continue
end
local x,y,z=c.pos(car.car)
if not z then return "done" end
car.pos={x=x,y=y,z=z}
if c.hit(car.car,r.me)or(r.car and c.hit(car.car,r.car))then d.engaged=true history.hit(c.w,car)end
if gap(car.pos,car.last)>2^2 then car.progress=t car.last=car.pos end
if t-car.progress>5 or car.crew[1].done or seat(c,car,-1)~=car.crew[1].h then car.out=true end
if not car.out then front=front or car end
end
if front and not d.stop and not d.engaged and gap(front.pos,d.finish)<21^2 then extend(c,d)end
for _,car in ipairs(d.cars)do
if car.lost then continue end
if d.engaged or d.stop or car.out then
car.out=true
dismount(c,d,car)
end
end
for _,p in ipairs(v.actors)do
if p.done or p.downAt or not ready(c,p)
or c.call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",p.h,true,false,false)~=false then continue end
if not p.out then
p.out=true
c.call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS","h,b->",p.h,false)
if not d.engaged then
c.NPC.set_ambient_wander(p.h,{x=d.finish.x,y=d.finish.y,z=d.finish.z,radius=12})
end
end
if d.engaged and not p.fighting and c.dead(r.me)==false then
p.fighting=true
c.NPC.set_combat_target(p.h,r.me)
end
end
end

function V.start(c,v,stage,closest,dry)
local a,r=v.attack,c.rt
if not c.parking or not r.asyncCandidates or not dry or not c.S.enabled(c.w,"drive")
or a.arrival-c.w.t<17 or a.defeated>0 or r.driveCleanup or r.ownershipCleanup
or r.convoyFront or r.convoyRear or not c.parking.available(c,needed)then return end
local q=c.C.sites[a.site]
return{target=q,stage=stage,closest=closest,dry=dry,angle=math.atan2(q.y-v.y,q.x-v.x),probe=0,context=c}
end
function V.tick(c,v,map,x,y,z)
local d=v.convoy
d.context=c
v.dir:tick(c.dt)
if d.active then return active(c,v,d,map)end
map.approach(c.w,x,y,z)
return setup(c,v,d)
end
function V.clear(v)
local d=v.convoy
local c=d.context
if d.active and c.w.war==v.attack then casualties(c,v,d)end
for _,p in ipairs(v.actors)do
if not same(c,p.h,p.model)then v.dir:untrack(p.h)end
end
for _,r in ipairs(d.cars or{})do
if not r.lost then history.lost(c,r,c.w)end
if r.car and(d.active or not ours(c,r))then r.releaseOnly=true end
end
c.rt.cleanupCast(v.dir)
for j,r in ipairs(d.cars or{})do c.parking.clear(c,r,keys[j])end
end
function V.sweep(c)
for _,key in ipairs(keys)do
local car=c.rt[key]
if car then
if car.car and car.car==c.rt.car then car.releaseOnly=true end
c.parking.sweep(c,key)
end
end
end
return V
end)()

local Transit=(function()
local loadModule=require
local motor=Convoy or loadModule("./convoy")
local T={sweep=motor.sweep}
function T.depart(C,w)
local a=w.war
if not a or a.attacker==C.player or a.ends-w.t<60 then return end
local target=C.sites[a.site]
local origin,distance
for i,b in ipairs(w.bases)do
local p=C.sites[i]
if b.owner==a.attacker and not b.vacantUntil and not b.head.due and not p.retired
and not(w.claim and w.claim.site==i)then
local d=math.sqrt((p.x-target.x)^2+(p.y-target.y)^2)
if not distance or d<distance then origin,distance=i,d end
end
end
if not origin or distance<240 then return end
a.origin=origin
a.departed=w.t
a.arrival=w.t+math.min((a.ends-w.t)*.45,math.clamp(distance/18,15,105))
end
function T.valid(C,a)
if a.bossUid~=nil and(not a.origin or not a.scouted or type(a.bossUid)~="number"
or a.bossUid<=0 or a.bossUid%1~=0)then return false end
if not a.origin then return a.arrival==nil and a.departed==nil end
return type(a.origin)=="number" and C.sites[a.origin]~=nil and a.origin~=a.site
and type(a.arrival)=="number" and type(a.departed)=="number"
and a.departed>=0 and a.arrival>a.departed and a.arrival<a.ends
end
function T.moving(w)
return w.war and w.war.arrival and w.war.arrival>w.t
end
function T.away(w,i)
local a=w.war
if not a or not a.bossUid or a.origin~=i or not T.moving(w)then return false end
local b=w.bases[i]
return b~=nil and b.owner==a.attacker and b.head.uid==a.bossUid and not b.head.due
end
function T.fix(C,w)
if not T.moving(w)then return end
local a=w.war
local p,q=C.sites[a.origin],C.sites[a.site]
local t=math.clamp((w.t-a.departed)/(a.arrival-a.departed),0,1)
return p.x+(q.x-p.x)*t,p.y+(q.y-p.y)*t,p.z+(q.z-p.z)*t
end
function T.clear(rt)
local state=rt.scouts
if state then
rt.scouts=nil
if state.convoy then motor.clear(state)else rt.cleanupCast(state.dir)end
end
end
local function near(rt,x,y,range)
return(x-rt.x)^2+(y-rt.y)^2<range^2
end
function T.watch(c,map,walkable,stageClear,closest,clearArea,calm,dry)
local w,r,C=c.w,c.rt,c.C
local a,v=w.war,r.scouts
if r.footRaid~=a then r.footRaid=nil end
local x,y,z=T.fix(C,w)
if v and(v.attack~=a or not x or not clearArea or not c.S.enabled(w,"street")
or(v.convoy and not c.S.enabled(w,"drive")))then T.clear(r)v=nil end
if not x then map.approach()return false end
if not clearArea or not c.S.enabled(w,"street")then
map.approach(w,x,y,z)
return false
end
if not v then
map.approach(w,x,y,z)
if a.defeated>=2 or a.scouted or a.arrival-w.t<6 or not near(r,x,y,125)
or w.t<(r.probeRoute or 0)then return false end
r.probeRoute=w.t+.6
if not calm(w,r,c.ui,c.call)then return false end
v={attack=a,dir=c.NPC.Director.new({auto_cleanup_on_unload=false}),actors={},x=x,y=y,z=r.z,
timeout=w.t+5,probes=0,started=w.t}
r.scouts=v
if r.footRaid~=a then v.convoy=motor.start(c,v,stageClear,closest,dry)end
end
if v.convoy then
local status=motor.tick(c,v,map,x,y,z)
if not status then return true end
T.clear(r)
if status=="foot" then
r.footRaid=a r.probeRoute=w.t
return true
end
return false
end
local dir=v.dir
dir:tick(c.dt)
local first,living
for _,p in ipairs(v.actors)do
if p.done then continue end
local h=p.h
if not c.exists(h)or c.call("ENTITY::GET_ENTITY_MODEL","h->u64",h)~=p.model then
dir:untrack(h)p.done=true
elseif c.dead(h)==true or(c.call("PED::IS_PED_INCAPACITATED","h->b",h)==true
and p.downAt and w.t-p.downAt>=1.25)then
p.done=true
a.defeated+=1
r.dirtyAt=math.min(r.dirtyAt or math.huge,w.t+1)
c.notify("Interception",r.words[8]..C.sites[a.site].label..".",4)
else
if c.call("PED::IS_PED_INCAPACITATED","h->b",h)==true then
p.downAt=p.downAt or w.t
else p.downAt=nil end
local px,py,pz=c.pos(h)
if pz then
if not first then first=p map.approach(w,px,py,pz)end
if near(r,px,py,165)then living=true end
if not p.downAt and not p.fighting and(c.hit(h,r.me)or(w.bases[a.site].owner==C.player and near(r,px,py,32)))then
p.fighting=true
c.NPC.set_combat_target(h,r.me)
end
end
end
end
if not first then map.approach(w,x,y,z)end
if#v.actors>=2 or v.probes>=10 or w.t>=v.timeout or not near(r,v.x,v.y,145)then
if not living then T.clear(r)return false end
return true
end
if dir:pending_count()>0 or w.t<(v.next or 0)then return true end
v.next=w.t+.2
v.probes+=1
local angle=v.probes*2.4
local p=walkable(v.x+math.sin(angle)*10,v.y+math.cos(angle)*10,v.z,nil,"roam")
if not p or not stageClear(p)or closest(p.x,p.y,p.z,3)then return true end
if not dry(p)or c.call("PATH::IS_POINT_ON_ROAD","v3->b",p.x,p.y,p.z)~=false
or c.exists(c.call("VEHICLE::GET_CLOSEST_VEHICLE","v3,f32,u64,i32->h",p.x,p.y,p.z,3,0,0))then return true end
local g=C.groups[a.attacker]
local dest=C.sites[a.site]
dir:spawn_async({model=g.models[2+#v.actors]or g.models[1],x=p.x,y=p.y,z=p.z,
heading=math.atan2(p.x-dest.x,dest.y-p.y),behavior="none",snap_ground=true,
async_candidates=r.asyncCandidates,timeout_ms=3000,search_radius=2},function(h)
if not h or not c.exists(h)then return end
if r.scouts~=v or w.war~=a or not T.moving(w)or h==r.me then dir:release(h)return end
local px,py,pz=c.pos(h)
local model=c.call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
if not model or not pz or not stageClear({x=px,y=py,z=pz})then dir:delete(h)return end
a.scouted=true
r.dirtyAt=math.min(r.dirtyAt or math.huge,w.t+1)
table.insert(v.actors,{h=h,model=model})
if#v.actors==1 then c.notify(r.words[7],g.label..r.words[9]..dest.label..".",5)end
local dx,dy=dest.x-px,dest.y-py
local scale=22/math.max(22,math.sqrt(dx*dx+dy*dy))
c.NPC.set_ambient_wander(h,{x=px+dx*scale,y=py+dy*scale,z=pz,radius=17,time_between_walks=1})
end)
return true
end

function T.patrol(c,v,near)
local w,e,r=c.w,v.e,c.rt
local b=w.bases[e.site]
if not b or b.owner~=e.owner or b.head.uid~=e.uid or b.head.due or b.vacantUntil
or w.claim or(w.job and w.job.active)or not e.approached or not v.contact then return end
if near>12 or r.car or c.ui.open or c.ui.talk or c.inCombat(v.lead)or c.inCombat(v.contact)
or c.call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",r.me,v.lead,true,false)~=true then
v.listen=nil
return
end
if not v.listen then v.listen=w.t return end
if w.t-v.listen<3 or v.briefed then return end
v.briefed=true
local site=c.C.sites[e.site].label
local line
if c.S.onWatch(w,e.site)then
line="They hit one of ours. Double back to "..site.." and check the doors."
elseif w.plan and w.plan.attacker==e.owner then
line="Meet back at "..site.." before "..c.S.raidTime(w)..". We're moving out."
else
line="Last stop, "..site..". Check in with "..c.S.displayName(b.head).." when you get there."
end
b.tipUid=b.head.uid
if w.seek==b.tipUid then w.seek=nil end
c.S.say(w,"Overheard",line,e.site)
v.leaveAt=math.min(e.ends,w.t+5)
local x,y,z=c.pos(v.contact)
local u,s,t=c.pos(v.lead)
if z and t then
c.call("TASK::TASK_TURN_PED_TO_FACE_COORD","h,v3,i32->",v.lead,x,y,z,2200)
c.call("TASK::TASK_TURN_PED_TO_FACE_COORD","h,v3,i32->",v.contact,u,s,t,1800)
end
end
return T
end)()

local Funds=(function()
local M={}
local presets={25,50,100,250,500,1000,2500,5000,10000,15000,20000,25000,50000,100000,250000,500000}
local function money(n)
local digits=tostring(math.abs(n)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
return(if n<0 then "-$" else "$")..digits
end
local function limits(w,S,C,rt)
local f=w.families[C.player]
if rt.noSave or rt.blocked then return 0,0,"Transfers paused until the campaign can save." end
if w.transfer or rt.awaiting then return 0,0,"Wait for the current BuckMe payment to clear." end
local available=w.pending
for _,c in ipairs(w.johnCredits or{})do available-=c.amount end
return math.max(0,math.floor(math.min(available,S.bank.cap-f.funds))),math.floor(f.funds)
end
local function quote(w,S,C,rt,add)
local incoming,outgoing,why=limits(w,S,C,rt)
if why then return 0,why end
if add then
if outgoing>=S.bank.cap then return 0,"Crew reserves are full." end
if incoming<1 then
if w.pending>0 and w.johnCredits and w.johnCredits[1]then return 0,"These earnings are earmarked for BuckMe. Check again after payday." end
return 0,"Earn money from an operation before adding funds."
end
return incoming
end
if outgoing<1 then return 0,"There is no money in crew reserves." end
return outgoing
end
function M.back(t)
if t.statement then t.statement=nil return true end
if t.payoutReview then t.payoutReview=nil return true end
local q=t.funds
if not q then return false end
if q.confirm then q.confirm=nil else t.funds=nil end
return true
end
local function receipt(t,w,msg,ok,blocked)
t.funds=nil
t.cashReceipt={text=msg,ok=ok,blocked=blocked,untilTime=(t.wallTime or w.t)+7}
end
function M.input(t,w,S,C,rt,dy,enter,save)
if not enter and dy==0 then return end
local archived=Extended and Extended.archive and Extended.archive.enabled(w)
if t.statement and archived then
local a=t.statement
if enter then a.personal=not a.personal a.first=0
else a.first=math.clamp(a.first+dy,0,a.last or 0)end
return
end
t.cashReceipt=nil
local q=t.funds
if not q then
if dy<0 and t.at==1 then t.cursor=5 return end
if dy~=0 then t.payoutReview=nil end
t.at=math.clamp(t.at+dy,1,if archived then 4 else 3)
if not enter then return end
if t.at==4 then
t.statement={personal=false,first=0}
return
end
if t.at==3 then
local _,_,why=limits(w,S,C,rt)
if why then t.payoutReview=nil receipt(t,w,why,false,true)return end
if not t.payoutReview then t.payoutReview=true return end
t.payoutReview=nil
local old=w.internalFunds
w.internalFunds=if old then nil else true
if not save(true)then
w.internalFunds=old
receipt(t,w,"Could not save. Payouts unchanged.",false)
else
receipt(t,w,if old then "BuckMe payouts resumed." else "Earnings stay in Perpetuity.",true)
end
return
end
local add=t.at==1
local limit,why=quote(w,S,C,rt,add)
if why then receipt(t,w,why,false,true)return end
local amounts={}
for _,n in ipairs(presets)do
if n>=limit then break end
table.insert(amounts,n)
end
table.insert(amounts,limit)
t.funds={add=add,amounts=amounts,index=math.min(3,#amounts)}
return
end
if dy~=0 then
q.confirm=nil
q.index=math.clamp(q.index+dy,1,#q.amounts)
return
end
local amount=q.amounts[q.index]
local limit,why=quote(w,S,C,rt,q.add)
if why or not amount or amount<=0 or amount>limit or amount%1~=0 or(t.at==1)~=q.add then
receipt(t,w,why or "The balance changed. Choose a new amount.",false)
return
end
local f=w.families[C.player]
if not q.confirm then
q.confirm={amount=amount,balance=f.funds,pending=w.pending}
return
end
local approved=q.confirm
if approved.amount~=amount or approved.balance~=f.funds or approved.pending~=w.pending then
receipt(t,w,"The balance changed. Review the new totals.",false)
return
end
local delta=if q.add then amount else -amount
local change,reason=f.change,f.reason
S.bank.post(f,delta,if q.add then "Added from BuckMe" else "Moved to BuckMe",true)
w.pending-=delta
local ok,saved=pcall(function()return f.funds-approved.balance==delta and save(true)end)
if not ok or not saved then
w.pending=approved.pending
f.funds,f.change,f.reason=approved.balance,change,reason
receipt(t,w,"Could not save. No money moved.",false)
return
end
receipt(t,w,money(amount)..(if q.add then " added to crew reserves." elseif w.internalFunds then " added to held earnings." else " added to your next BuckMe payout."),true)
end

function M.view(v,t,w,S,C,rt)
local a=v.team
local pick=t.preview or t
local q=pick.funds
local f=w.families[C.player]
local incoming,outgoing,block=limits(w,S,C,rt)
local setting=pick.at==3 and not q
local add=pick.at==1
if q then add=q.add end
local limit,why=quote(w,S,C,rt,add)
if setting then why=block end
local amount=q and q.amounts[q.index]
local msg=pick.cashReceipt
if msg and((pick.wallTime or w.t)>=msg.untilTime or(msg.blocked and why~=msg.text))then msg=nil end
if amount and amount>limit and not why then why="The balance changed. Choose a smaller amount." end
local cash={
incoming=incoming,outgoing=outgoing,cap=S.bank.cap,pending=w.pending,reserves=f.funds,
reason=f.reason,change=f.change,pay=if w.internalFunds then "Held in Perpetuity" elseif rt.noClock then "Waiting for clock" else S.payTime(w),
internal=w.internalFunds,setting=setting,review=pick.payoutReview,
add=add,picking=q~=nil,confirm=q and q.confirm~=nil,amounts=q and q.amounts,index=q and q.index,
delta=if amount and not why then(if add then amount else -amount)else 0,
message=if msg then msg.text else why,success=msg and msg.ok,limit=limit,
blocked=why~=nil,denied=msg and not msg.ok
}
a.cash=cash
cash.archived=Extended and Extended.archive and Extended.archive.enabled(w)
if cash.archived and pick.at==4 and not q then
local h=pick.statement or{personal=false,first=0}
local entries,n,first=Extended.archive.funds(w,h.personal,h.first,5)
h.last=math.max(0,n-5)h.first=first
cash.rows={}
for i,row in ipairs(entries)do
cash.rows[i]={reason=row.label,gain=row.delta>=0,amount=(if row.delta>0 then "+" else "")..money(row.delta),
balance=money(row.balance),age=S.city.age(w.world-row.at)}
end
cash.personal,cash.selected=h.personal,pick.statement~=nil
cash.range=if n==0 then "No transactions yet" else(first+1).."–"..(first+#entries).." of "..n
if not t.cursor and not v.tabs then
v.primary=if not cash.selected then "Read ledger" elseif cash.personal then "Reserves" else "Earnings"
if cash.selected then v.back="Funds" end
end
return
end
if t.cursor or v.tabs then return end
if setting then
v.primary=if why then nil elseif cash.review then "Confirm" elseif cash.internal then "Resume BuckMe" else "Hold earnings"
if cash.review then v.back="Cancel" end
return
end
if q then v.back=if q.confirm then "Amount" else "Cancel" end
v.primary=if why then nil elseif cash.confirm then "Confirm" elseif q then "Review" else "Choose amount"
end

local amber={1,.77,.32}
function M.draw(a,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,pink,mint,lilac,rail,listRow,width,atTabs,image)
local c=a.cash
local small,base,bold=face(20),face(23),face(29,2)
local pen,brush,large=face(24,3),face(31,3),face(44,3)
local function tag(s,x,y,w,color,f,align)
if width(s,f)>w then f=brush end
if width(s,f)>w then f=bold end
label(s,x,y,w,color,f,align)
end
local source=if c.internal then "Held earnings" else "Pending BuckMe"
local title=if c.setting then "Earnings" elseif c.add then "Add to reserves" else "Withdraw"
local picking=c.picking
local index=if picking then c.index elseif c.setting then 3 elseif c.add then 1 else 2
local function option(i)
if picking then return if c.amounts[i]then money(c.amounts[i])else nil end
return if i==1 then "Add to reserves" elseif i==2 then "Withdraw" elseif i==3 then "Earnings" else nil
end
local selection=option(index)
if picking then
tag(if c.confirm then "Review transfer" else title,56,136,592,lilac,pen,.5)
end
if not c.confirm and not c.review then
local before,after=option(index-1),option(index+1)
if before then tag(before,151,245,484,muted,pen,.5)end
if after then tag(after,81,588,484,muted,pen,.5)end
end
local color=if c.confirm or c.review then mint else pink
tag(selection,58,369,586,color,large,.5)
local span=math.clamp(width(selection,large),130,485)
if image then image("swipe",355-span*.5,426,span,11,.93,color)end
dot(341-span*.5,435,4,color)
dot(333-span*.5,430,2.5,color)
if picking then
if not c.confirm then
local detail=if c.limit==c.amounts[index]then "Max" else index.." / "..#c.amounts
label(detail,86,462,531,lilac,base,.5)
end
elseif c.setting then
label(if c.internal then "Hold in Perpetuity" else "Automatic BuckMe payouts",58,467,585,white,base,.5)
else
label("Available    "..money(if c.add then c.incoming else c.outgoing),58,467,585,white,base,.5)
end

local function balance(y,key,now,change)
local value=now+change
label(key,742,y,644,lilac,base)
if picking then
label(money(now),742,y+40,220,muted,bold)
label((if change>0 then "+" else "")..money(change),963,y+40,172,if change<0 then amber else mint,bold,.5)
label(money(value),1139,y+37,250,white,face(32,true),1)
else
tag(money(value),742,y+32,644,white,brush)
end
end
if picking then
label("Now",742,147,208,muted,small)
label("Change",963,147,172,muted,small,.5)
label("After transfer",1139,147,250,muted,small,1)
else
label("Limit "..money(c.cap),1006,221,382,muted,small,1)
end
balance(220,"Crew reserves",c.reserves,c.delta)
balance(347,source,c.pending,-c.delta)
label("Next payout",742,492,206,lilac,base)
label(c.pay,954,487,434,white,bold,1)
if c.message then
paragraph(c.message,742,594,644,if c.success then mint else amber,bold,32,4)
elseif c.setting then
local msg=if c.internal then "Resume automatic BuckMe payouts? Pending earnings will be eligible for the next transfer to your story bank."
else "Hold earnings in Perpetuity? Payments stay pending. Move them to crew reserves here or resume BuckMe at any time."
paragraph(msg,742,594,642,if c.review then white else lilac,base,29,5)
elseif c.confirm then
paragraph((if c.add then "Move " else "Withdraw ")..money(math.abs(c.delta))..
(if c.add then " from pending earnings to crew reserves?" elseif c.internal then " from crew reserves to held earnings?" else " from crew reserves for your next BuckMe payout?"),
742,593,641,white,bold,33,4)
elseif not picking and c.reason and c.change then
label("Last reserve transaction",742,591,644,muted,small)
label(c.reason,742,627,411,white,bold)
label((if c.change>0 then "+" else "")..money(c.change),1156,627,231,if c.change>0 then mint else amber,bold,1)
else
local msg=if c.internal then(if c.add then "From held earnings" else "To held earnings")
elseif c.add then "From pending BuckMe earnings" else "To your next BuckMe payout"
label(msg,742,596,645,lilac,base)
end
end
return M
end)()

local Orders=(function()
local M={}
local window=360
local function dollars(n)
local m=tostring(math.abs(n)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
return(if n<0 then "-$" else "$")..m
end
function M.quote(w,S,C,i)
local b=w.bases[i]
if not b or not C.sites[i]or C.sites[i].retired or b.owner==C.player or b.owner=="Vacant" then return end
return{i=i,owner=b.owner,uid=b.head.uid,price=S.bank.raidCost(w.families[C.player])}
end
local function blocked(q,w,S,C,rt)
local site=C.sites[q.i]
local b=w.bases[q.i]
local f=w.families[C.player]
if not site or site.retired or not b or b.owner~=q.owner or b.head.uid~=q.uid or b.owner=="Vacant" or b.owner==C.player then
return "The site changed hands or leadership. Select a site again."
end
if not S.enabled(w,"wars")then return "Enable Gang wars in Options > Gameplay to order a raid." end
if rt.noSave or rt.blocked then return "Crew funds are locked until your campaign can save." end
if w.war or w.plan then return "A turf war is underway or planned. Wait for it to end." end
if w.claim then return "Finish your current takeover first." end
if b.head.due or b.tasks or b.vacantUntil then return "Wait for this operation to reopen." end
if w.job and w.job.site==q.i then return "This operation is tied to a contract. Finish or pass it first." end
if w.event and w.event.site==q.i then return "Finish the encounter at this site first." end
local source=false
for k,own in ipairs(w.bases)do
if own.owner==C.player and not C.sites[k].retired and not own.head.due and not own.tasks and not own.vacantUntil then
source=true break
end
end
if not source then return "Take an operation before sending a raid." end
if f.funds<q.price then return "Short by "..dollars(q.price-f.funds)..". Add money in Crew > Funds." end
if q.price~=S.bank.raidCost(f)then return "The deployment cost changed. Reopen the order to review it." end
end
function M.view(v,q,w,S,C,rt,dist)
local b=blocked(q,w,S,C,rt)
local funds=w.families[C.player].funds
v.order={site=C.sites[q.i],distance=dist(q.i),owner=q.owner,label=C.groups[q.owner].label,
funds=funds,price=q.price,message=b or q.error,extra=S.tactics.alert(w,q.owner)}
v.back="Cancel"
if not b then v.primary="Send raid" end
end
function M.commit(ui,w,S,C,rt,save)
local q=ui.raidOrder
if not q or blocked(q,w,S,C,rt)then return false end
local f=w.families[C.player]
local funds,change,reason=f.funds,f.change,f.reason
w.war={site=q.i,uid=q.uid,attacker=C.player,ends=w.t+window,defeated=0,lost=0}
S.tactics.fortify(w,w.war)
S.bank.launch(w)
if funds-f.funds~=q.price or not save()then
w.war=nil
f.funds,f.change,f.reason=funds,change,reason
q.error="Could not save this raid. Your balance is unchanged."
return false
end
ui.raidOrder=nil ui.siteAction=nil ui.routeWarning=nil
S.say(w,"Raid underway",C.groups[C.player].label.." moving on "..C.sites[q.i].label..".",q.i,nil,"War")
if w.war.extra then
S.say(w,"Reinforced",C.groups[q.owner].label.." called in reinforcements after losing ground.",q.i)
end
return true
end
function M.draw(q,rect,line,dot,label,paragraph,face,fit,colors,locator,ink,white,muted,body,rule,mint,gold,red)
local accent=colors[q.owner]or gold
local project=locator(43,146,593,607,1.46)
local x,y=project(q.site)
dot(x,y,20,ink)dot(x,y,18,white)dot(x,y,14,ink)dot(x,y,10,accent)
local function row(y,title,value,color)
label(title,731,y,307,muted,face(22))
label(value,1040,y-3,346,color,face(26,true),1)
end
label("Order raid",731,150,380,body,face(23,true))
label(q.distance,1170,150,216,muted,face(22),1)
fit(q.site.label,730,193,660,white,39)
dot(740,270,7,accent)
label(q.label,759,255,620,accent,face(24,true))
row(353,"Crew reserves",dollars(q.funds),white)
row(412,"Deployment",dollars(-q.price),gold)
row(505,"After deployment",dollars(q.funds-q.price),if q.funds<q.price then red else mint)
if q.extra and q.extra>0 then row(547,"Extra guard posts","+"..q.extra,gold)end
if q.message then
paragraph(q.message,731,597,651,gold,face(24),32,4)
else
paragraph("Your crew attacks immediately. Join them within six minutes or let them fight on their own.",731,592,650,body,face(23),32,3)
paragraph("The deployment cost applies even if the raid fails.",731,708,650,muted,face(20),26,2)
end
end
return M
end)()

local function classic(personnel,components,content,shared)
local modules=personnel.modules
local Notices,Team,Mail,ControlPass=personnel.notices,content.team,content.mail,content.control
local Controller,Figure,People,Emblems=content.controller,components.figure,components.people,content.emblems
local Locale=modules.locale

local ClassicView=(function()
return function(personnel,components,content,shared,Locale)
local Emblems,Team,Figure=content.emblems,content.team,components.figure
local translate=Locale and Locale.text or function(s)return s end

local brand=(function()
local paths={}
local function stroke(p)
local x,y,w=p[1],p[2],p[3]
for j=4,#p,5 do
local cx,cy,u,z,k=p[j],p[j+1],p[j+2],p[j+3],p[j+4]
local px,py=x,y
local bend=math.sqrt((x-2*cx+u)^2+(y-2*cy+z)^2)
local count=if bend<=6.4 then 2 elseif bend<=14.4 then 3 else 4
for i=1,count do
local t=i/count
local s=1-t
local a,b=s*s*x+2*t*s*cx+t*t*u,s*s*y+2*t*s*cy+t*t*z
table.insert(paths,{px,py,a,b,w*s+k*t})
px,py=a,b
end
x,y,w=u,z,k
end
end
stroke{16,51,2,17,31,49,27,3,71,25,61,43,5,53,56,31,55,2}
stroke{46,33,4,37,44,25,76,6,22,82,20,80,1}
local function e(x,y)
stroke{x-3,y-1,2,x+14,y-7,x+14,y-16,3,x+13,y-21,x+5,y-13,4,x-6,y+4,x+9,y,3,x+13,y-1,x+19,y-9,2}
end
e(44,68)
stroke{63,59,2,71,45,66,47,3,61,52,75,50,3,63,72,79,57,3}
stroke{85,45,4,75,65,70,81,5,68,85,66,85,1}
stroke{78,58,2,93,36,94,48,4,94,58,82,63,4,90,65,98,56,2}
e(98,62)
local function cross(x,y)
stroke{x-2,y-7,2,x+11,y-30,x+12,y-29,4,x-13,y+18,x+8,y-1,4,x+11,y-4,x+13,y-7,2}
stroke{x-4,y-18,2,x+2,y-19,x+19,y-21,2}
end
cross(117,60)
stroke{131,42,4,116,73,137,49,4,140,44,142,41,4,130,69,149,48,3}
stroke{153,39,4,139,68,161,46,3}
stroke{156,33,4,157,32,158,30,4}
cross(162,55)
stroke{176,36,4,162,68,184,43,4,187,39,189,35,4,174,70,165,72,5,155,72,169,60,2,187,48,200,38,2}
stroke{42,79,1,89,63,161,62,4,113,62,63,75,1}
local rust,amber,peach,shade={.83,.28,.14},{.99,.54,.18},{1,.78,.38},{.12,.083,.073}
local function palm(line,x,y,size,c)
local function mark(a,b,u,v,w)
line(x+a*size,y+b*size,x+u*size,y+v*size,c,size*w)
end
mark(0,0,-6,26,3)mark(-6,25,-9,56,4)
for _,p in ipairs({{-12,-14,-25,-5},{-16,-5,-24,12},{-12,6,-12,19},{5,-17,18,-13},{12,-8,23,4},{10,4,14,18},{1,-10,-4,-20}})do
mark(0,0,p[1]*.7,p[2]*.75,4)
mark(p[1]*.7,p[2]*.75,p[1],p[2],3)
mark(p[1],p[2],p[3],p[4],1.6)
end
end
return function(rect,dot,line,night,white)
dot(100,54,47,rust)
for i=0,5 do
local y=48+i*8
local dx=math.sqrt(47^2-(y-54)^2)
rect(100-dx-1,y,2*dx+2,2+i*.6,night)
end
rect(45,89,110,16,night)
rect(64,79,72,2,amber)
rect(77,85,42,1.5,peach)
palm(line,79,26,.92,night)
palm(line,122,32,.57,night)
for _,p in ipairs(paths)do line(p[1]+6,p[2]+2,p[3]+6,p[4]+2,shade,p[5]+2.5)end
for _,p in ipairs(paths)do line(p[1]+5,p[2],p[3]+5,p[4],white,p[5])end
end
end)()

local navigation=(function()
return function(v,tabs,rect,dot,line,label,face,ink,muted,white,blue,accent,rail,order)
local function symbol(i,x,y,c,bg)
local function stroke(a,b,d,e)line(x+a,y+b,x+d,y+e,c,2.2)end
local function box(a,b,w,h,r)
rect(x+a,y+b,w,h,c,r)
rect(x+a+2,y+b+2,w-4,h-4,bg,math.max(1,r-2))
end
local function person(a,b)
dot(x+a,y+b-5,4.6,c)
rect(x+a-8,y+b+1,16,9,c,5)
rect(x+a-8,y+b+6,16,4,c,2)
end
if i==1 then
box(-15,-10,30,21,4)stroke(-13,-7,0,2)stroke(0,2,13,-7)
elseif i==3 then
person(7,-1)dot(x-5,y-4,7,bg)rect(x-15,y,20,13,bg,6)person(-5,1)
elseif i==4 then
for k=-1,1 do
local a,b=k*9-4.5,k==0 and -12 or -8
stroke(a,b,a,b+20)stroke(a,b,a+9,-20-b)stroke(a,b+20,a+9,-b)
end
stroke(13.5,-12,13.5,8)
elseif i==5 then
box(-11,-13,22,27,5)dot(x,y-4,3.6,c)rect(x-6,y+1,12,7,c,3)
for k=-1,1 do stroke(-14,k*7,-8,k*7)end
elseif i==6 then
box(-13,-11,26,23,3)rect(x-9,y-7,9,8,c,1)
stroke(3,-6,9,-6)stroke(3,-1,9,-1)stroke(-9,6,9,6)
else
for k=-1,1 do
local a=k*6
stroke(-13,k*9,13,k*9)
dot(x+a,y+k*9,4.5,c)dot(x+a,y+k*9,2,bg)
end
end
end
local x=266
local widths={[1]=150,[3]=124,[4]=122,[5]=128,[6]=116,[7]=137}
local function center(index)
local at=266
for _,i in ipairs(order)do
if i==index then break end
at+=widths[i]+4
end
return at+widths[index]*.5
end
local old=v.previous or v.tab
local p=if v.previous then(1-(v.slide or 1))^3 else 0
local w=widths[v.tab]+(widths[old]-widths[v.tab])*p
local cx=center(v.tab)+(center(old)-center(v.tab))*p
local fill=if v.tabs then blue else{.105,.195,.31}
rect(cx-w/2,13,w,80,fill,20)
for _,i in ipairs(order)do
local title=tabs[i]
local selected=i==v.tab
local c=if selected then(if v.tabs then white else accent)else muted
symbol(i,center(i),38,c,if selected then fill else ink)
label(title,x,60,widths[i],c,face(20,true),.5)
x+=widths[i]+4
end
end
end)()

local inbox=(function()
return function(v,portrait,rect,dot,line,label,paragraph,face,width,rail,listRow,
white,body,muted,ink,panel,tile,rule,blue,accent,mint,gold,red,scale,drawContact)
local sub,em=face(20),face(22,true)
local pane=v.pane
local function button(x,w,name,on,destructive)
if not name then return end
local cancel=destructive and name~="NO"
rect(x,707,w,59,if on then(if cancel then{.74,.16,.16}else blue)else tile,20)
label(name,x+7,724,w-14,if on then white elseif cancel then red elseif destructive then body else accent,face(24,true),.5)
end
label("Inbox",49,137,253,white,face(32,true))
if v.row then label((v.first+v.selected-1).." of "..v.total,290,145,163,muted,sub,1)end
local reader=face(21)
local q=v.scroll
if v.answer then
label(v.answer.title,51,602,402,gold,em)
paragraph(v.answer.body,51,637,412,body,sub,24,4)
else
label(v.nextJob or v.record,51,605,412,body,em)
paragraph(v.jobHint or "Newest contracts first",51,645,410,muted,sub,24,3)
end
line(51,584,453,584,rule)
drawContact()
label(v.broker,606,129,302,white,face(28,true))
label(v.subject or "No active contract",607,166,578,muted,sub)
if v.opening then
line(525,206,1390,206,rule)
if pane=="text" then rect(505,222,4,289,accent,2)end
local pen,signature=body,accent
sub=reader
local capacity,leading=10,25
q.capacity=capacity
local language=Locale and Locale.code
if q.language~=language or q.scale~=scale or q.font~=sub or q.text~=v.opening[1]or q.closed~=v.closing or q.aside~=v.aside or q.enclosure~=v.enclosure then
q.language=language
q.enclosure=v.enclosure
q.aside=v.aside
q.scale=scale q.font=sub q.text=v.opening[1]q.closed=v.closing
local rows={}
local function push(s,c,align,space)
table.insert(rows,{s,c,align,space=space})
end
local function passage(text,c,align,brief)
local part=""
for gap,word in translate(text):gmatch("(%s*)(%S+)")do
local t=if part=="" then word else part..gap..word
local split=gap:find("\n",1,true)or(brief and gap:find("  ",1,true))
if part~="" and(split or width(t,sub,true)>827)then
push(part,c,align,split and not align)
part=word
else part=t end
end
if part~="" then push(part,c,align,true)end
end
local function letter(p)
for i=1,3 do passage(p[i],pen)end
if p==v.opening and v.aside then passage(v.aside,pen)end
passage(p[4],signature,if p.outgoing then 1 else nil)
if p==v.opening and v.enclosure then passage(v.enclosure,pen,nil,true)end
end
letter(v.opening)
if v.closing then
push("",rule)
push(translate("Completion"),signature,nil,true)
letter(v.closing)
end
local breaks,peak=0,1
for i=1,#rows-1 do
if rows[i].space then breaks+=1 end
if i>=capacity and rows[i-capacity+1].space then breaks-=1 end
peak=math.max(peak,breaks)
end
q.gap=math.min(11,math.floor((290-leading*capacity)/peak))
q.rows=rows q.last=math.max(0,#rows-capacity)
q.at=math.clamp(q.at,0,q.last)
end
local y=221
for i=q.at+1,math.min(#q.rows,q.at+capacity)do
local row=q.rows[i]
if row[2]==rule then line(526,y+12,1362,y+12,rule)
else label(row[1],526,y,830,row[2],sub,if row[3]then 1 else nil,true)end
y+=leading+(if row.space then q.gap else 0)
end
rail(1389,224,283,capacity,q.at+1,#q.rows)
if q.last>0 then
label((q.at+1).." - "..math.min(#q.rows,q.at+capacity).." of "..#q.rows,1204,166,183,if pane=="text" then accent else muted,face(18),1)
end
local j=v.contract
if j then
rect(515,525,882,167,panel,18)
label(j.name,535,538,539,white,face(26,true))
label("Base fee   "..j.base,1084,542,291,body,face(20),1)
label(j.site,535,574,510,body,em)
label(j.group.."     "..j.distance,1047,575,326,muted,face(20),1)
line(535,609,1376,609,rule)
for i,s in ipairs(j.extras)do
local f=if width(s,face(20))>414 then face(18)else face(20)
label(s,if i==1 then 535 else 959,620,418,if s:sub(1,4)=="Lost" then red elseif s:sub(1,7)=="Pending" then gold else mint,f)
end
if j.memory then paragraph(j.memory,50,716,404,body,face(18),21,3)end
if j.tier then
label("Target intel",535,655,137,gold,face(20,true))
label((j.tier+1).."x health, improved aim, protection and stamina",677,655,699,body,face(20))
end
label(if v.primary then "Available" else "Earned",526,725,124,muted,em)
label(j.total,655,718,221,mint,face(32,true))
elseif v.place then
line(526,526,1390,526,rule)
label(v.row.name,526,551,856,white,face(28,true))
label(v.place,526,594,856,body,face(23))
if v.amount then
label((if v.row.hunt then "Paid" elseif v.street then "Street" else "Base").."   /   $"..v.amount.." earned   /   "..v.count.." of 2 bonuses",526,638,855,mint,face(23))
end
end
if v.primary then
if v.retrySpawn then
button(802,165,v.primary,pane=="actions" and v.choice==0)
button(979,169,"Retry spawn",pane=="actions" and v.choice==1)
button(1160,237,v.secondary,pane=="actions" and v.choice==2,true)
else
button(922,214,v.primary,pane=="actions" and v.choice==0)
button(1150,247,v.secondary,pane=="actions" and v.choice==1,true)
end
elseif v.assessment or(v.pending and not j)then
local x=if j then 855 else 526
paragraph(v.assessment or v.pending,x,709,1392-x,if v.pending then gold else muted,face(20),23,3)
end
else
paragraph(v.empty,528,237,823,body,face(23),32,4)
end
for i,r in ipairs(v.inbox)do
local y=188+(i-1)*78
listRow(i,v.selected,y,425,74,pane~="list")
local live=r.status=="Offer" or r.status=="Active"
if live then dot(57,y+22,5,if i==v.selected and pane=="list" then white elseif r.status=="Offer" then accent else mint)end
label(r.name,73,y+9,if live then 272 else 364,white,em)
if live then label(r.status,351,y+10,94,if r.status=="Offer" then accent else mint,face(20,true),1)end
label(r.num,73,y+41,39,muted,face(18,true))
label(r.place or r.status,115,y+39,334,if live then body else muted,face(20))
end
rail(476,192,378,#v.inbox,v.first,v.total)
end
end)()

local familyview=(function()
return function(v,rect,line,dot,label,paragraph,headingFit,face,width,badge,colors,ink,panel,rule,white,body,muted,focusBlue,mint,red,gold,pink,lilac,officerPerk,management,locator)
local t=v.tree
local posts=t.posts
local n=#posts
local accent=colors[t.id]or mint
local small,normal,bold=face(20),face(23),face(22,true)
local function dollars(value)
local digits=tostring(math.abs(value))
local first=digits:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
return(if value<0 then "-$" else "$")..first
end

rect(1,108,451,681,panel,0,.66)
line(452,108,452,789,rule)
headingFit(v.title,36,129,380,accent,37)
paragraph((t.profile or ""):gsub("%s+/%s+"," / "),37,182,380,body,small,24,2)
line(36,249,416,249,rule)
local function stat(x,title,value)
label(title,x,270,132,muted,small)
label(tostring(value),x,297,127,white,face(32,true))
end
stat(36,"Sites",t.siteCount or n)
stat(168,"Members",t.members)
stat(306,"Supplies",t.supply)
local function pair(y,title,value,c)
label(title,36,y,158,muted,small)
label(value,196,y,220,c,bold,1)
end
if t.crew then
label(t.crewNote,36,357,380,body,small)
else
pair(357,"Standing",t.stance or "Independent",body)
end
pair(394,"Turf wars",t.results,body)
local heat=math.clamp(t.pressure or 0,0,10)
label("Pressure",36,433,131,muted,small)
for i=1,10 do
rect(150+21*(i-1),443,17,7,if i>heat then rule elseif heat>=8 then red else gold,3)
end
label(heat.."/10",360,430,56,white,small,1)
line(36,484,416,484,rule)
label("Reserves",36,506,156,muted,normal)
headingFit(t.fundsText or dollars(t.reserve),176,494,240,white,37,1)
local rate=t.rate or 0
pair(552,"Net per cycle",(if rate>0 then "+" else "")..dollars(rate),if rate<0 then red elseif rate>0 then mint else body)
pair(589,"Upkeep",dollars(t.upkeep or 0),body)
line(36,646,416,646,rule)
label("Last transaction",36,668,380,muted,small)
if t.cashLabel and t.cashChange then
local span=math.min(155,width(t.cashChange,bold)+3)
paragraph(t.cashLabel,36,704,364-span,body,small,25,2)
label(t.cashChange,416-span,702,span,if t.cashGain then mint else red,bold,1)
else
label("No transactions yet",36,704,380,body,small)
end

if t.record then
local d=t.record
headingFit(if d.cars then "Fleet history" else "Organization history",486,130,690,accent,34)
label(d.range,1178,142,216,muted,normal,1)
label(d.summary,487,196,906,body,normal)
for i,r in ipairs(d.rows)do
local y=254+(i-1)*127
line(486,y,1394,y,rule)
label(r.age,487,y+18,161,muted,small)
label(r.kind,659,y+16,509,accent,bold)
if r.count then label(r.count.." held",1178,y+16,216,body,normal,1)end
paragraph(r.text,487,y+55,905,white,normal,26,2)
end
return
end
if t.canRecord then
label((if v.buttons then "X" else "Space").."   /   Family history",37,754,379,mint,small)
end
local op=t.operation
local mapFocus=t.focus==false
local x,w=478,452
local left,right=978,1409
local span=right-left
line(954,130,954,764,rule)
local function title(x,text,active)
label(text,x,129,322,if active then white else body,face(26,true))
if active then rect(x,165,48,4,accent,2)end
end
title(x,"Territory",mapFocus and n>0)
title(left,if t.crew then "Crew assignments" else "Chain of command",not mapFocus and n>0)
if locator then
local project=locator(x,182,w,407,1)
if op then
label(op.index.." / "..n,x+w-100,133,100,muted,small,1)
local dense=n>8
local u,z
for _,pin in ipairs(t.pins)do
local px,py=project(pin)
px+=pin.dx py+=pin.dy
if pin.id==op.id then u,z=px,py
else
dot(px,py,if dense then 5.8 else 8,ink)
dot(px,py,if dense then 4.3 else 6,accent)
end
end
if u then
local radius=if dense then 11 else 15
dot(u,z,radius,ink)
dot(u,z,radius-1.5,if mapFocus then white else muted)
dot(u,z,radius-4,ink)
dot(u,z,radius-6,accent)
if mapFocus and not dense then
for _,s in ipairs({-1,1})do
line(u+s*16,z,u+s*20,z,white,2)
line(u,z+s*16,u,z+s*20,white,2)
end
end
end
local danger=op.kind=="War" or op.kind=="Planned"
local status=if op.status~="" then op.status else "Operating"
if op.timing then status..="   /   "..op.timing end
local state=if danger then red elseif op.kind=="Takeover" or op.kind=="Objectives" then gold else accent
dot(x+7,620,5,state)
label(status,x+22,607,302,state,face(20,true))
label(op.distance,x+w-125,607,125,body,small,1)
headingFit(op.site,x,if op.store or op.origin or op.warning then 636 else 646,w,white,30)
if op.warning then
paragraph(op.warning,x,686,w,red,small,24,3)
else
local note=op.store or op.origin
if note then label(note,x,676,w,muted,small)end
line(x,710,x+w,710,rule)
label(op.leader,x,720,w,body,small)
label("Income per cycle",x,752,250,muted,face(18))
label(dollars(op.rate),x+w-185,748,185,mint,bold,1)
end
end
end
if n==0 then
headingFit(if t.crew then "No assignments" else "No sites held",left,228,span,white,28)
paragraph(if t.crew then "Take a site to put a crew member in charge." else "Officers appear here when this family holds a site.",
left,274,span,muted,small,25,3)
return
end
local selected=math.clamp(t.selected or 1,1,n)
local chosen=posts[selected]
label(selected.." / "..n,right-100,133,100,muted,small,1)
local function status(p)
if p.unknown then return nil end
if p.down then return "Down","Down" end
if p.war then return "War","Turf war" end
if p.planned then return "Planned","Raid tip" end
if p.job then return "Contract","Contract" end
return nil
end
local rows=6
local fixed=if t.crew then 0 else math.min(2,n)
local room=rows-(if t.crew then 1 else fixed)
local offset=math.clamp(selected-fixed-math.ceil(room/2),0,math.max(0,n-fixed-room))
local bottom=right-(if n>fixed+room then 12 else 0)
local function node(i,y,level)
local p=posts[i]
local active=i==selected
local focus=active and not mapFocus
local role=if p then p.role else "Crew leader"
local name=if not p then "You" elseif p.due then "Vacant" else p.name
local mark=if p then status(p)else nil
local a=left+level*14
if level>0 then
line(a-7,y-24,a-7,y+21,rule,2)
line(a-7,y+21,a+4,y+21,rule,2)
end
if active then
rect(a,y,bottom-a,43,if focus then focusBlue else panel,10)
if not focus then rect(a,y+10,3,23,accent,2)end
end
label(role,a+12,y+11,115,if focus then white elseif level<2 then accent else muted,face(18))
local edge=bottom-(if mark then 32 else 10)
headingFit(name,a+126,y+9,edge-a-126,if p and p.due and not focus then muted else white,21,1)
if mark then badge(mark,bottom-16,y+21,10)end
end
local y=183
if t.crew then node(0,y,0)y+=47 end
for i=1,fixed do node(i,y,i-1)y+=47 end
if n>fixed+room then
local h=room*47-5
rect(right-4,y,4,h,rule,2)
rect(right-4,y+h*offset/(n-fixed),4,h*room/(n-fixed),muted,2)
end
for i=fixed+1+offset,math.min(n,fixed+room+offset)do
node(i,y,if t.crew then 1 elseif posts[i].role=="Enforcer" then 3 else 2)
y+=47
end
line(left,475,right,475,rule)
local m=v.memory
local kind,activity=status(chosen)
label(chosen.role,left,490,232,accent,face(20,true))
if activity then
label(activity,right-180,490,180,if kind=="War" or kind=="Planned" then red else gold,small,1)
elseif t.pinned and not chosen.unknown then
label("Pinned",right-180,490,180,pink,small,1)
elseif not t.crew and chosen.role=="Enforcer" and(t.lieutenants or 0)>1 and selected>2+t.lieutenants then
local lead=posts[3+(selected-3)%t.lieutenants]
if lead and not lead.due and lead.role=="Lieutenant" then
label("Under "..lead.name,left+114,492,span-114,muted,face(18),1)
end
end
headingFit(if chosen.due then "Vacant" else chosen.name,left,517,span,white,28)
if chosen.unknown then
label(if chosen.sought then "Ask a family member for a lead." else "Location unknown. Seek a lead.",
left,554,span,if chosen.sought then pink else muted,small)
else
label(chosen.site,left,554,span,body,small)
end
label(t.grudge,left,586,span,body,small)
local level=tonumber((t.grudge or ""):match("(%d+) / 5$"))
if level then
for k=1,5 do rect(right-150+(k-1)*31,595,26,7,if k>level then rule elseif t.crew then mint else gold,3)end
end
label(t.trait,left,618,span-76,white,face(20,true))
if m and m.rival then label("Rival",right-75,618,75,gold,face(20,true),1)end
local perk=t.temper and(if t.crew then management else officerPerk)[t.temper]
local detail=face(18)
y=if perk then paragraph(perk,left,646,span,body,detail,21,2)+3 else 646
y=paragraph(t.history or "",left,y,span,muted,detail,21,2)+3
if m and not chosen.unknown and not chosen.due then
local story=(m.arc~=m.trait and m.arc)or m.latest or m.change or m.turn or m.first
local room=math.floor((778-y)/21)
if story and room>1 then
y=paragraph(story,left,y,span,body,detail,21,math.min(2,room-1))+2
end
if m.bond and y<=757 then
paragraph(m.detail or m.bond,left,y,span,lilac,detail,21,math.floor((778-y)/21))
end
end
end
end)()

local atlas=(function()
local shift={
[1]={4,1},[2]={7,6},[3]={-6,-4},[4]={-10,-2},[5]={1,-6},[6]={5,-1},
[8]={2,-4},[9]={-7,2},[10]={-1,4},[12]={6,-4},[13]={-1,6},
[15]={-5,-3},[16]={0,-5},[17]={-8,2},[18]={-3,0},[19]={6,1},[29]={4,-2},[30]={-4,2}
}
local actions={"GPS site","Site history","Territory history","Assign Crew"}
local selection={.086,.427,.859}
local water={.078,.12,.134}
return function(v,rect,dot,line,label,face,heading,colors,landBands,coastline,shore,landColor,night,rule,white,muted,pink,badge,
paragraph,width,rail,listRow,signalColor,mint,gold,text,locator,terrain)
if v.ops then
local function icon(p,x,y,r)
if p.kind=="Operation" or p.kind=="Intel" then
local id=if p.status=="Home" then "Home" else p.owner
Emblems.draw(id,x,y,r,colors[p.owner]or muted,rect,dot,line,p.kind=="Intel")
else badge(p.kind,x,y,r,colors[p.owner])end
end
local row=v.ops[v.selected]
local battle=if v.conflict and v.conflict.site==row.id then v.conflict else nil
local kind=if battle then battle.kind else row.kind
local tone=colors[row.owner]or text
local signal=signalColor[kind]or tone
local sub,small,caption=face(23),face(20),face(20,true)
local title,strong=face(39,true),face(28,true)
local price="$"..row.rate
local right=1392
local span=right-math.max(105,width(price,strong))-744
label(row.site,718,137,span,white,if width(row.site,title)<=span then title else strong)
label(price,1250,133,142,white,strong,1)
label("per cycle",1250,165,142,muted,small,1)
if battle then badge(kind,736,212,16,tone)else icon(row,736,212,16)end
if battle then
local when=if battle.overtime then "Turf war   /   Fighting continues"
elseif battle.kind=="War" then "Turf war   /   "..battle.time.." remaining"
elseif battle.wait and battle.wait~="" then "Raid at "..battle.time..", "..battle.wait else "Raid pending"
label(when,768,197,624,signal,if width(when,face(24,true))<=624 then face(24,true)else small)
else
local status=if kind=="Takeover" then(if row.owner=="Vacant" then "Handoff pending" else "Claim on exit")else row.status
local owner=face(24,true)
local length=math.min(if status=="" then 624 else 392,math.ceil(width(row.label,owner))+1)
label(row.label,768,197,length,tone,owner)
if status~="" then
dot(785+length,212,2.5,muted)
label(status,802+length,198,590-length,if status=="Home" then text else signal,sub)
end
end
line(718,248,right,248,rule)
if v.timeline then
label("Site history",718,267,430,white,strong)
if(v.totalPosts or 0)>6 then
label((v.firstPost+1).."–"..(v.firstPost+#v.timeline).." of "..v.totalPosts,1150,272,239,muted,small,1)
end
if v.lastHit then label(v.lastHit,718,304,674,muted,small)end
local stride=if v.lastHit then 71 else 76
for k,r in ipairs(v.timeline)do
local y=(if v.lastHit then 342 else 315)+(k-1)*stride
local c=colors[r.owner]or muted
local current=k==1 and(v.firstPost or 0)==0
if k<#v.timeline then line(735,y+18,735,y+18+stride,rule,2)end
if current then dot(735,y+18,11,c)dot(735,y+18,8,night)end
dot(735,y+18,5,c)
local name=r.name or(if r.owner=="Vacant" then "Crew handoff" else "Leadership vacant")
label(name,763,y,468,if current then white else text,if current then strong else sub)
label(r.label,763,y+32,468,c,small)
label(if current then "Current" else r.age,1244,y+6,148,if current then mint else muted,if current then caption else small,1)
end
if#v.timeline==1 then label("No changes recorded here yet.",763,418,624,muted,sub)end
else
if battle then
local function side(top,role,group,count)
label(role,718,top,175,muted,caption)
if count then label(count.." standing",895,top,154,text,caption,1)end
label(group,718,top+25,331,white,if width(group,strong)<=331 then strong else face(24,true))
end
side(266,"ATTACKING",battle.attacker,battle.attackers)
if battle.reserve then label(battle.reserve,718,324,331,gold,small)end
side(if battle.reserve then 359 else 345,"DEFENDING",battle.defender,battle.defenders)
paragraph(row.leader,718,if battle.reserve then 419 else 405,331,text,small,23,2)
else
local pending=row.owner=="Vacant"
local objective=kind=="Objectives"
label(if objective then "SITE OBJECTIVES" elseif pending then "CREW ARRIVES" else "SITE LEADER",
718,276,331,if objective or pending then signal else muted,caption)
if objective then
paragraph(row.leader,718,312,331,white,sub,31,4)
else
local role,name=row.leader:match("^(.-)%s+/%s+(.+)$")
local vacant=role=="Vacant"
local primary=if vacant then role else name or row.leader
local y=paragraph(primary,718,309,331,white,strong,33,3)
if role then label(if vacant then name else role,718,y+5,331,muted,sub)
elseif primary=="Officer unidentified" and kind~="Takeover" then
paragraph("Question a member of this group for a lead.",718,y+11,331,muted,small,25,3)
end
end
end
for index,name in ipairs(v.mapCommands or actions)do
if index==4 and not row.owned then
if row.owner=="Vacant" then break end
name="Order raid"
end
local y=475+(index-1)*54
local active=v.siteAction==index
if active then rect(706,y,348,51,selection,11)
elseif index>1 and v.siteAction~=index-1 then line(718,y-2,1043,y-2,rule)end
local ink=if active then white elseif index==1 then pink else text
label(name,718,y+12,210,ink,if active or index==1 then face(24,true)else sub)
if index==1 then
label(row.distance,934,y+15,103,if active then white else muted,small,1)
else
local arrow=if active then white else muted
line(1029,y+21,1035,y+27,arrow,2)
line(1035,y+27,1029,y+33,arrow,2)
end
end
local project=locator(1072,270,320,411,1)
local sx,sy,hx,hy
for id,s in ipairs(v.sites)do
if s.retired or(v.known and not v.known[id])then continue end
local x,y=project(s)
if id==row.id then sx,sy=x,y
elseif v.conflict and id==v.conflict.site then hx,hy=x,y
else dot(x,y,4,night)dot(x,y,2.9,if v.owners then colors[v.owners[id]]or muted else muted)end
end
if hx and sx and(hx-sx)^2+(hy-sy)^2>35^2 then badge(v.conflict.kind,hx,hy,12)end
if sx then
if battle then dot(sx,sy,24,signal)end
dot(sx,sy,21,night)dot(sx,sy,19,white)
if battle then badge(kind,sx,sy,15,tone)else icon(row,sx,sy,15)end
end
line(718,701,right,701,rule)
if v.warning then paragraph(v.warning,718,710,674,gold,sub,28,2)
elseif v.siteAction then
local hint=if v.hint and v.hint~="" then v.hint else "GPS destination   /   "..(row.store or row.site)
paragraph(hint,718,715,674,text,sub,27,2)
else
badge("War",736,735,14)
label("Turf war",760,722,164,text,small)
badge("Planned",953,735,14)
label("Raid tip",977,722,162,text,small)
badge("Takeover",1170,735,14)
label("Takeover",1194,722,195,text,small)
end
end
label("Operations",54,137,360,white,strong)
label(v.first.." - "..(v.first+#v.ops-1).." of "..v.total,418,144,226,muted,small,1)
local offset=if v.progress then 71 else 0
if v.progress then
label(v.progress,54,192,602,mint,face(22,true))
label(v.exit,54,222,602,text,if width(v.exit,small)>602 then face(18)else small)
line(47,256,657,256,rule)
end
rail(678,198+offset,557-offset,#v.ops,v.first,v.total)
for i,p in ipairs(v.ops)do
local y=196+offset+(i-1)*71
local selected=listRow(i,v.selected,y,617,65,v.siteAction)
local focused=selected and not v.siteAction
local color=colors[p.owner]or text
icon(p,76,y+32,16)
label(p.site,108,y+4,416,if selected then white else text,face(24,true))
label(p.distance,530,y+7,110,if focused then white else muted,small,1)
local state=p.status
if p.timing and p.timing~="" then
local event=if p.kind=="Takeover" then(if p.owner=="Vacant" then "Crew" else "Claim")
elseif p.kind=="Planned" then "Raid" else "Turf war"
state=event.." "..p.timing
end
label(p.label,108,y+34,264,if focused then white else color,small)
if state~="" then
label(state,380,y+34,260,if focused then white else signalColor[p.kind]or muted,caption,1)
end
end
return
end
local a=v.atlas
local small,body,caption=face(20),face(22,true),face(20,true)
local function x(u)return 70+1.65*u end
local function y(u)return 137+1.65*u end
rect(32,135,621,632,water,14,.95)
local masked=terrain("terrain",x(0),y(0),304*1.65,380*1.65,1)
if not masked then
for _,b in ipairs(landBands)do rect(x(b[1]),y(b[2]),1.65*b[3],5.6,landColor)end
end
for i=0,8 do
rect(48+i*72.6,147,1,606,shore,0,.10)
rect(36,160+i*72.6,605,1,shore,0,.10)
end
if not masked then
for _,p in ipairs(coastline)do
for j=3,#p,2 do line(x(p[j-2]),y(p[j-1]),x(p[j]),y(p[j+1]),shore,1.6)end
end
end
label("Leonida",54,154,200,white,face(28,true))
label(a.sites..(if a.sites==1 then " known site" else " known sites"),54,192,209,muted,small)
dot(64,614,7,colors.Crew)
label("Current owner",84,601,168,white,small)
dot(64,650,10,white)
dot(64,650,8,night)
dot(64,650,6,colors.Crew)
label("Changed hands",84,637,168,white,small)
label("N",573,158,48,muted,body,.5)
line(597,188,597,218,muted,2)
line(589,201,597,188,muted,2)
line(605,201,597,188,muted,2)
label("2 km",528,700,82,muted,small,.5)
local west=606-2000*components.siteView.unit*1.65
line(west,733,606,733,muted,2)
line(west,726,west,734,muted,2)
line(606,726,606,734,muted,2)
local raidX,raidY,siteX,siteY
for i,s in ipairs(v.sites)do
if s.retired or not a.owners[i]or(v.known and not v.known[i])then continue end
local d=shift[i]
local px,py=components.siteView.project(s)
local u=x(px)+(if d then d[1]else 0)
local z=y(py)+(if d then d[2]else 0)
if v.conflict and v.conflict.site==i then raidX,raidY=u,z end
if i==a.selectedSite then siteX,siteY=u,z end
local focus=not a.selectedSite and a.selectedOwner==a.owners[i]
if(a.moves[i]or 0)>0 then dot(u,z,if focus then 11 else 10,white)end
dot(u,z,if focus then 9 else 8,night)
local tone=if a.selectedOwner and a.selectedOwner~=a.owners[i]then muted else colors[a.owners[i]]
dot(u,z,if focus then 7.5 elseif a.selectedOwner then 5.5 else 6.5,tone)
end
if v.mapPlayer then
local px,py=components.siteView.project(v.mapPlayer)
local u,z=x(px),y(py)
if u>40 and u<645 and z>143 and z<758 then
dot(u,z,11,night)dot(u,z,8,white)dot(u,z,5,pink)
dot(64,688,8,white)dot(64,688,5,pink)
label("You",84,676,153,white,small)
end
end
if raidX and badge then badge(v.conflict.kind,raidX,raidY,14)end
if siteX then
for _,dir in ipairs({-1,1})do
line(siteX+dir*14,siteY,siteX+dir*23,siteY,white,3)
line(siteX,siteY+dir*14,siteX,siteY+dir*23,white,3)
end
end
label("Territory history",716,137,488,white,face(39,true))
label("CAMPAIGN",1206,151,180,muted,caption,1)
local n=a.transfers
local transfers=(if a.partial then "At least " else "")..n..(if n==1 then " takeover" else " takeovers")
local across=" across "..a.touched..(if a.touched==1 then " site" else " sites")
label(if a.sites==0 then "No sites discovered yet" elseif n>0 then transfers..across elseif a.partial then "No takeovers on record" else "No known sites have changed hands",718,203,668,white,face(24,true))
local largest=1
for _,id in ipairs(a.order)do largest=math.max(largest,a.counts[id])end
local note
if a.sites==0 then
note="Totals include discovered sites only."
elseif a.peak>=2 then
note=(if a.ties>1 then a.ties.." sites tied" else v.sites[a.hot].label).."   /   "..a.peak.." takeovers"..(if a.ties>1 then " each" else "")
elseif(a.counts.Vacant or 0)>0 then
note="Awaiting a new owner   /   "..a.counts.Vacant
else
note="Site ownership at the start of the campaign and today"
end
label(note,718,242,670,muted,small)
line(718,288,1389,288,rule)
label("OWNER",748,302,281,muted,caption)
label("START",1036,302,84,muted,caption,1)
label("NOW",1150,302,134,muted,caption,1)
label("NET",1300,302,85,muted,caption,1)
local loss=if signalColor then signalColor.War else pink
for k,id in ipairs(a.order)do
local first,now=a.starting[id],a.counts[id]
local diff=now-first
local z=341+(k-1)*34
local c=colors[id]
if a.selectedOwner==id then
rect(706,z-3,693,34,c,7,.18)
rect(699,z,4,28,c,2)
elseif not a.selectedOwner and id=="Crew" then rect(706,z-3,693,34,c,7,.10)end
if Emblems then Emblems.draw(id,728,z+13,12,c,rect,dot,line)else dot(729,z+14,6.5,c)end
label(a.labels[id],748,z,281,c,if id=="Crew" then body else face(23))
label(tostring(first),1036,z,84,muted,small,1)
rect(1150,z+11,80,6,muted,3,.15)
if now>0 then rect(1150,z+11,math.max(4,80*now/largest),6,c,3,.86)end
label(tostring(now),1236,z,48,white,body,1)
label(if diff==0 then "0" else string.format("%+d",diff),1300,z,85,
if diff>0 then colors.Crew elseif diff<0 then loss else muted,if diff==0 then small else body,1)
end
line(718,722,1389,722,rule)
if a.selectedSite then
label(v.sites[a.selectedSite].label,718,736,440,white,body)
label(a.labels[a.selectedOwner],1158,736,230,colors[a.selectedOwner],small,1)
elseif a.sites==0 then
label("Visit a gang site to reveal it on your map.",718,736,670,muted,small)
else
label(if a.partial then "Earlier transfers are missing from this save." else "A takeover counts once the new owner moves in.",718,736,670,muted,small)
end
end
end)()

local function makeKeyboard()
local limit=22
local rows={"1234567890","QWERTYUIOP","ASDFGHJKL'","ZXCVBNM-.,","!@$&()_+?="}
local actions={"Case","Space","Backspace","Cancel","Save"}
local last=#rows+1
local function keyAt(s,row,col)
if row==last then return actions[col]end
local key=rows[row]:sub(col,col)
return if s.upper then key else key:lower()
end
return function(s,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,pink,mint,lilac)
local x,w=120,1200
label("Crew name",x,137,300,white,heading(31))
label(s.warning or "Select letters below",x+310,152,w-310,
if s.warning then pink else muted,face(20),1)
rect(x,192,w,80,rule,17,.56)
label(if s.text=="" then "Your crew" else s.text,x+24,209,w-200,
if s.text=="" then muted else white,face(39,true))
label(tostring(#s.text).." / "..limit,x+w-144,220,120,
if#s.text==limit then pink else muted,face(20,true),1)
local letters,commands=face(28,true),heading(29)
for row=1,last do
local command=row==last
local count=if command then#actions else#rows[row]
local step=(w+8)/count
local y=296+(row-1)*74+(if command then 12 else 0)
for col=1,count do
local key=keyAt(s,row,col)
local selected=row==s.row and col==s.col
local left=x+(col-1)*step
rect(left,y,step-8,64,if selected then{.086,.427,.859}else rule,13,if selected then 1 elseif command then .4 else .66)
local color=if selected then white elseif key=="Save" then mint
elseif command then lilac else white
label(key,left+8,y+16,step-24,color,if command then commands else letters,.5)
end
end
end
end
local crewname=makeKeyboard()

local crewpanel=(function()
local function money(n)
local digits=tostring(math.abs(n)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
return(if n<0 then "-$" else "$")..digits
end
local blue,fill,amber={.086,.427,.859},{.105,.111,.14},{1,.77,.32}
local function drawFunds(a,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,pink,mint,lilac,rail,listRow,width,atTabs)
local c=a.cash
local small,bold=face(20),face(22,true)
local focused=not a.cursor and not atTabs
label("Transfer",60,219,350,muted,small)
label("Available",424,219,202,muted,small,1)
local function action(y,add,title,detail,amount)
local active=not c.setting and not c.rows and c.add==add
local focus=active and focused and not c.picking
local color=if focus then white elseif add then mint else pink
if active then rect(40,y,610,88,if focus then blue else rule,15)end
dot(82,y+44,20,color)
local sign=if focus then blue else night
line(73,y+44,91,y+44,sign,3)
if add then line(82,y+35,82,y+53,sign,3)end
label(title,122,y+13,346,white,face(24,true))
label(detail,122,y+48,350,if focus then white else lilac,small)
label(money(amount),472,y+30,154,color,bold,1)
end
action(259,true,"Add to reserves",if c.internal then "From held earnings" else "From pending BuckMe earnings",c.incoming)
action(357,false,"Withdraw",if c.internal then "To held earnings" else "To your next BuckMe payout",c.outgoing)
if c.picking then
label(if c.confirm then "Selected amount" else "Amount",60,476,362,muted,small)
label(c.index.." / "..#c.amounts,442,476,183,muted,small,1)
local first=math.clamp(c.index-2,1,math.max(1,#c.amounts-4))
for i=first,math.min(first+4,#c.amounts)do
local y=514+(i-first)*49
local selected=i==c.index
if selected then rect(40,y,610,46,if c.confirm then rule else blue,12)end
label(money(c.amounts[i]),64,y+10,352,if selected then white else lilac,bold)
if c.amounts[i]==c.limit then label("Max",464,y+11,160,if selected then white else muted,small,1)end
end
rail(663,514,242,5,first,#c.amounts)
else
local focus=c.setting and focused
if c.setting then rect(40,455,610,88,if focus then blue else rule,15)end
label("Earnings",61,468,555,white,face(24,true))
label(if c.internal then "Held in Perpetuity" else "Pay out through BuckMe",61,503,551,if focus then white else lilac,small)
line(60,569,626,569,rule)
if c.archived then
if c.rows then rect(40,583,610,88,if focused then blue else rule,15)end
label("Ledger",61,596,555,white,face(24,true))
label("Reserve changes and personal earnings",61,631,551,lilac,small)
else label("Last reserve transaction",60,597,557,muted,small)end
if not c.archived and c.reason and c.change then
label(c.reason,60,635,370,white,bold)
label((if c.change>0 then "+" else "")..money(c.change),438,635,188,if c.change>0 then mint else lilac,bold,1)
elseif not c.archived then
label("No transactions yet",60,635,551,lilac,small)
end
end

label(a.name,722,132,665,mint,bold)
if c.rows then
label(if c.personal then "Personal earnings" else "Reserve ledger",721,167,662,white,face(37,true))
label(c.range,722,227,664,muted,small)
label("Change",1048,227,155,muted,small,1)
label("Balance",1214,227,171,muted,small,1)
for n,r in ipairs(c.rows)do
local y=271+(n-1)*92
label(r.reason,722,y,324,white,bold)
label(r.age,722,y+31,324,muted,small)
label(r.amount,1048,y,155,if r.gain then mint else amber,bold,1)
label(r.balance,1214,y,171,white,bold,1)
end
return
end
label(if c.confirm then "Review transfer" else "Crew funds",721,167,662,white,face(37,true))
local projected=c.reserves+c.delta
label("Reserves",723,239,320,muted,small)
label("Limit "..money(c.cap),1043,239,350,muted,small,1)
label(money(c.reserves),722,267,345,white,face(32,true))
if c.delta~=0 then
label((if c.delta>0 then "+" else "")..money(c.delta),1060,272,333,if c.add then mint else amber,face(28,true),1)
end
local filled=670*math.min(projected,c.reserves)/c.cap
local change=670*math.abs(c.delta)/c.cap
rect(723,321,670,11,rule,5)
if filled>0 then rect(723,321,filled,11,mint,5)end
if change>0 then rect(723+filled,321,change,11,if c.add then pink else amber,3)end
rect(720,368,676,184,fill,18)
local function row(y,key,now,after)
label(key,743,y,248,lilac,small)
if c.picking then label(money(now),1000,y,159,muted,small,1)end
local value=money(after)
label(value,1164,y-2,207,if after>now then mint else white,if width(value,bold)>207 then small else bold,1)
end
if c.picking then label("Now",1000,387,159,muted,small,1)end
label(if c.picking then "After transfer" else "Balance",1164,387,207,muted,small,1)
row(439,"Crew reserves",c.reserves,projected)
line(743,481,1370,481,rule)
row(502,if c.internal then "Held earnings" else "Pending BuckMe",c.pending,c.pending-c.delta)
label("Next payout",723,584,234,muted,small)
label(c.pay,962,582,429,white,bold,1)
if c.message then
paragraph(c.message,723,640,665,if c.success then mint else amber,bold,28,3)
elseif c.setting then
local note=if c.internal then "Resume BuckMe payouts for your earnings?" else "Keep earnings in Perpetuity and pause automatic BuckMe payouts?"
paragraph(note,723,640,665,if c.review then amber else lilac,bold,28,3)
elseif c.internal then
local note=if c.confirm then(if c.add then "Move "..money(c.delta).." into reserves?" else "Move "..money(-c.delta).." into held earnings?")
elseif c.add then "Set aside held earnings to support your crew." else "Withdrawals stay in Perpetuity until you resume BuckMe payouts."
paragraph(note,723,640,665,lilac,bold,28,3)
elseif c.confirm then
paragraph((if c.add then "Move " else "Withdraw ")..money(math.abs(c.delta))..
(if c.add then " from pending BuckMe earnings to crew reserves?" else " from crew reserves for your next BuckMe payout?"),
723,640,665,white,bold,28,3)
else
paragraph(if c.add then "Set aside unpaid earnings for raids. Only money still waiting for a BuckMe payout can go into reserves."
else "Withdrawals join your next BuckMe payout. Taking money out leaves less for raids.",
723,640,665,lilac,face(22),29,4)
end
end
local tabs={"Recruit","Roster","Assign","Name","Funds","Style","Upgrades","Runs"}
local tabX={41,122,198,275,344,414,478,582,649}
local localizedTabs={
fr={41,126,200,282,332,395,448,579,649},
es={41,126,207,287,369,446,506,588,649},
}
local function signed(n,cash)
return(if n<0 then "-" elseif n>0 then "+" else "")..(if cash then "$" else "")..math.abs(n)
end
local function dollars(n)
return(if n<0 then "-$" else "$")..math.abs(n)
end
local red,amber,blue={1,.41,.38},{1,.77,.32},{.086,.427,.859}
local fill,track={.105,.111,.14},{.15,.16,.193}
local function friendly(s)
if s and s:match("^%u+$")then return s:sub(1,1)..s:sub(2):lower()end
return s
end
return function(a,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,pink,mint,lilac,rail,listRow,width,atTabs,locator)
local sm,base,bold=face(20),face(23),face(22,true)
local function title(s,x,y,span)
local f=face(39,true)
if width(s,f)>span then f=face(32,true)end
if width(s,f)>span then f=face(28,true)end
label(s,x,y,span,white,f)
end
local function tone(s)
if s=="Under raid" or s=="Raid due" then return red end
if s=="Home" or s=="MANAGER" or s=="Manager" then return mint end
if s=="Vacant" or s=="BUSY" then return amber end
if s=="Foreman" then return lilac end
if s=="BODYGUARD" or s=="RESERVE" then return pink end
return muted
end
local function group(y,h)
rect(720,y,676,h,fill,19)
end
local function ruleAt(y)line(741,y,1376,y,rule)end
local function field(y,key,val,c,weight)
local span=if key=="Guard perk" then 200 else 176
label(key,741,y,span,muted,sm)
local f=if weight then bold else base
label(val,741+span,y-1,635-span,c or white,if width(val,f)>635-span then sm else f,1)
end
local function trust(y,n,info)
label("Trust",741,y,111,muted,sm)
for j=1,5 do rect(857+(j-1)*30,y+8,25,7,if j<=n then pink else rule,4)end
label(n.." / 5",1012,y,65,white,bold)
label(info,1077,y,299,lilac,sm,1)
end
if a.manage or a.posting then
label(if a.operation then "Assign Crew" elseif a.manage then "Assignments" else "Roster",48,133,592,pink,sm)
label(a.manage or a.title,48,160,595,white,face(28,true))
else
rect(40,132,610,59,track,17)
local edges=localizedTabs[Locale and Locale.code]or tabX
for k,s in ipairs(tabs)do
local x=edges[k]
local active=k==a.tab
local w=edges[k+1]-x
if active then rect(x+3,136,w-6,51,if a.cursor then blue else{.265,.277,.321},14)
elseif k>1 and k-1~=a.tab then line(x,150,x,174,rule)end
label(s,x,150,w,if active then white else lilac,face(18,true),.5)
end
end
if a.runs then
local q=a.runs
for i,row in ipairs(q.rows)do
local y=222+(i-1)*87
if i==a.at then rect(40,y,610,76,if atTabs or a.cursor then rule else blue,14)end
label(row.label,56,y+22,203,white,bold)
label(row.value,262,y+23,370,if i==a.at then white else mint,sm,1)
end
title("Drug runs",722,151,659)
paragraph(q.summary,722,226,660,mint,bold,30,2)
paragraph(q.rows[a.at].hint,722,319,660,white,base,32,4)
paragraph(q.note,722,505,660,lilac,sm,26,2)
if a.msg then paragraph(a.msg,722,615,660,if a.good then mint else amber,sm,26,3)end
return
end
if a.cash then return drawFunds(a,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,pink,mint,lilac,rail,listRow,width,atTabs)end
if a.style or a.upgrades then
local function item(i,key,value)
local y=231+(i-1)*85
local chosen=a.at==i
local focus=chosen and not atTabs and not a.cursor
if chosen then rect(40,y,610,76,if focus then blue else rule,14)
else line(61,y+80,628,y+80,rule)end
label(key,61,y+23,248,white,face(24,true))
label(value,314,y+25,314,if focus then white elseif chosen then mint else lilac,base,1)
end
local note,tone
if a.upgrades then
for i,q in ipairs(a.upgrades)do item(i,q.track.label,q.current)end
local q=a.upgrades[a.at]
local nextTier=q.item
label(a.name,722,134,660,a.tint or mint,bold)
title(q.track.label,722,171,669)
for i=1,#q.track do
local w=665/#q.track
rect(723+(i-1)*w,245,w-8,9,if i<=q.level then mint elseif i==q.level+1 then pink else rule,5)
end
group(284,294)
field(311,"Current",q.current)
field(357,"Next",if nextTier then nextTier.name else "Fully upgraded",if nextTier then pink else mint,true)
ruleAt(404)
field(429,"Crew reserves",money(q.balance))
if nextTier then
local balance=q.balance-nextTier.price
field(477,"Price",money(nextTier.price),if balance<0 then amber else white)
field(525,if balance<0 then "Still needed" else "After purchase",money(math.abs(balance)),if balance<0 then amber else mint,true)
end
if a.hint then paragraph(a.hint,723,602,668,lilac,base,28,3)end
if a.confirm and nextTier then note="Buy "..nextTier.name.." for "..money(nextTier.price).." from crew reserves?" end
else
local s=a.style
for i,r in ipairs(a.rows)do item(i,r.label,r.choice)end
local r=a.rows[a.at]
label(a.name,722,134,665,s.tint,bold,.5)
Emblems.preview(s.art,1056,292,94,s.tint,rect,dot,line)
label(r.choice,740,420,635,white,face(32,true),.5)
label(r.at.." / "..r.total,815,470,480,lilac,sm,.5)
if s.quote then
local q=s.quote
field(524,"Purchases",q.buy.." new / "..q.count.." hires")
field(571,"Cost",money(q.price),if q.price>s.balance then red else mint,true)
field(618,"Reserves",money(s.balance))
note=q.why or "Only missing weapons cost money. Stored kits stay available in Roster."
if q.why then tone=amber end
else
local info=if a.at==1 then "Your crew labels use this color."
elseif a.at==2 then "Home and bodyguards keep their own symbols."
elseif a.at==3 then "New guards and reinforcements use this look. Existing members change on their next visit."
else "Personal choices in Roster take priority. A model change can also change a face."
paragraph(info,730,549,651,lilac,base,28,4,.5)
if r.changed then note="Preview only. Apply to save." end
end
end
if a.msg or note then
group(690,83)
paragraph(a.msg or note,741,705,634,if a.msg then(if a.good then mint elseif a.confirm then white else amber)else tone or white,sm,24,2)
end
return
end
if a.tab==4 then
label("Current name",52,230,558,muted,sm)
title(a.name,52,266,583)
elseif a.n==0 then
label(if a.operation then "No available members" else "No entries",52,240,550,muted,base)
else
local sites=a.tab==3 or a.posting
if a.orders then
label("Orders",62,209,328,muted,sm)
label("Current",408,209,129,muted,sm,1)
elseif a.posting and not a.managing then
label("Manage",62,209,328,muted,sm)
elseif sites and not a.manage then
label("Operation",62,209,255,muted,sm)
label("In charge",349,209,185,muted,sm)
label("Income",541,209,92,muted,sm,1)
else
label(if a.manage then "Available crew" elseif a.tab==1 then "Candidate" else "Name",62,209,340,muted,sm)
label(if a.manage or a.tab==1 then "Trait" else "Role",418,209,119,muted,sm,1)
if a.manage or a.tab==2 then label(if a.manage then "Income" else "Net",541,209,92,muted,sm,1)end
end
end
local c=a.compare
if not a.foreman then
label(if c then "Staffing change" elseif a.localSite then "Site staff" elseif a.after then "Recruit" else a.name,722,132,430,mint,bold)
label(a.count.." hired",1148,134,243,muted,sm,1)
title(if c then c.site else a.title,721,165,670)
end
if c then
local b,p=c.before,c.after
local function side(x,caption,d,color)
label(caption,x,224,292,color,face(20,true))
paragraph(d.name,x,253,292,white,face(24,true),26,2)
end
side(724,"Current",b,muted)
line(1025,261,1045,261,pink,2)
line(1038,254,1045,261,pink,2)line(1038,268,1045,261,pink,2)
side(1070,"Proposed",p,pink)
group(320,215)
local function metric(y,key,now,proposed,d,unit)
label(key,741,y,148,muted,sm)
label(now,891,y,151,lilac,sm,1)
label(proposed,1049,y,168,white,bold,1)
if d~=nil then
label(if d==0 then "Even" else signed(d,unit),1225,y,151,
if d==0 then muted elseif d>0 then mint else red,bold,1)
end
end
label("Current",891,332,151,muted,face(18,true),1)
label("Proposed",1049,332,168,pink,face(18,true),1)
label("Change",1225,332,151,muted,face(18,true),1)
metric(364,"Trait",b.trait or "None",p.trait or "None")
metric(399,"Trust",if b.trust then b.trust.." / 5" else "N/A",if p.trust then p.trust.." / 5" else "N/A")
ruleAt(433)
metric(446,"Per cycle","$"..b.income,"$"..p.income,p.income-b.income,true)
if c.protected then metric(484,"Defense","Protected","Protected")
else metric(484,"Defense",signed(b.defense),signed(p.defense),p.defense-b.defense)end
paragraph(c.note,724,553,663,white,base,27,2)
if c.from then
label(c.from,724,618,669,lilac,bold)
label(signed(c.money,true).." per cycle    "..(if c.points then signed(c.points).." defense" else "Protected"),724,650,668,muted,sm)
else paragraph("Each level of Trust adds $1 per cycle and one defense point.",724,618,660,muted,sm,25,2)end
elseif a.localSite then
label("Foreman",724,220,310,lilac,bold)
label("No wages or crew slot",1038,220,352,mint,sm,1)
group(268,151)
field(283,"Operation",a.localSite,white,true)
ruleAt(318)
field(331,"Trait",a.trait or "Unknown")
field(376,"Defense",signed(a.defense).." points")
label("Included with the site",724,452,668,white,face(26,true))
paragraph("This foreman stays at the operation. Assign a hired manager to take over and earn Trust.",724,493,658,lilac,base,29,3)
label("Bodyguard duty",724,604,661,pink,bold)
paragraph("Choose a hired member in reserve to travel with you.",724,640,666,lilac,sm,25,2)
elseif a.foreman then
local project=locator(1054,132,342,304,.75)
for _,id in ipairs(a.owned)do
if id==a.site then continue end
local x,y=project(a.sites[id])
dot(x,y,4.2,night)dot(x,y,3.1,mint)
end
local x,y=project(a.sites[a.site])
rect(x-16,y-16,32,32,pink,16,.24)
dot(x,y,10,night)dot(x,y,8.5,white)dot(x,y,6,blue)
local status=if a.status=="Operating" then mint else tone(a.status)
dot(731,150,5,status)
label(a.status,746,137,138,status,bold)
label(a.count.." hired",884,138,150,muted,face(18),1)
local f=if width(a.title,face(32,true))>525 then face(28,true)else face(32,true)
local after=paragraph(a.title,722,176,317,white,f,35,2)
label(a.distance and a.distance.." away",724,after+5,296,lilac,sm)
local money=dollars(a.income)
label(money,722,304,300,mint,face(37,true))
label("per 10 min",733+width(money,face(37,true)),318,160,muted,sm)
line(724,365,1024,365,rule)
dot(732,401,8,white)dot(732,401,5.5,blue)
label("Selected",750,389,117,white,sm)
dot(878,401,4,mint)
label("Other sites",891,389,150,lilac,sm)

group(452,134)
label(a.position,741,466,165,tone(a.position),bold)
label(if a.position=="Vacant" then "No one assigned" else a.foreman,910,464,465,white,
if width(a.foreman,face(24,true))>465 then sm else face(24,true),1)
ruleAt(500)
if a.managerTrust then trust(511,a.managerTrust,a.managerTrait or "")
else field(511,"Trait",a.managerTrait or "Unassigned")end
field(549,"Defense",if a.held then "Protected" else signed(a.defense).." points",if a.held then mint else white,true)
local hint=if a.manage then "Moving Home shifts protection and locks it for 24 in-game hours."
elseif a.position=="Foreman" then "Foremen cost no wages. A hired manager can build Trust."
elseif a.position=="Manager" then "Recall this manager to return them to reserve."
elseif a.inReserve>0 then "Assign someone from reserve to fill this post."
else "Recruit someone or recall a manager to fill this post."
if not a.msg then paragraph(hint,724,599,668,lilac,sm,24,2)end
local home=if a.msg then 606 else 664
line(723,home-15,1393,home-15,rule)
label("Home",724,home,109,white,face(24,true))
label(a.home or "Not set",835,home+1,558,if a.home then mint else muted,bold,1)
local lock=if a.wait then "Can move in "..a.wait elseif a.held then "Choose another operation to move Home."
elseif a.block then a.block elseif a.home then "Available to move here" else "Available to set here"
label(lock,724,home+36,668,if a.wait or a.block and not a.held then amber else pink,bold)
if not a.msg then label("Safe from raids. Managers build Trust twice as fast.",724,home+72,669,muted,sm)end
elseif a.after then
local b,f=a.budget,a.after
label(a.source,724,220,333,muted,base)
label(a.trait.."   /   Trust "..a.trust.." of 5",1060,220,333,pink,bold,1)
group(263,104)
field(277,"As manager",signed(a.income,true).." per cycle     "..signed(a.defense).." defense",mint,true)
ruleAt(314)
field(328,"As bodyguard",a.perk,white,true)
label("Signing fee",725,390,220,muted,sm)
label("$"..b.signing,725,417,260,white,face(32,true))
line(1027,394,1027,448,rule)
label("Wages per cycle",1060,390,300,muted,sm)
label("$"..b.wage,1060,417,275,white,face(32,true))
group(475,176)
local function balance(y,text,now,after,total)
local fnt=if total then bold else sm
label(text,741,y,337,if total then white else muted,fnt)
label(now,1063,y,118,muted,fnt,1)
label(after,1187,y,187,if total then(if f.next<0 then red else mint)else white,fnt,1)
end
balance(487,"Operations","Now","With hire")
balance(525,"Net per 10-minute cycle",dollars(b.net),dollars(f.net))
balance(563,"Signing fees due",dollars(b.fees),dollars(f.fees))
ruleAt(595)
balance(610,"First cycle after fees",dollars(b.next),dollars(f.next),true)
elseif a.trust then
local role=if a.guardChoice or a.deployed then "Bodyguard" elseif a.managing then "Manager" else "Reserve"
label(role,724,218,300,if a.managing then mint else pink,bold)
label(a.trait,1030,218,361,lilac,bold,1)
local last=paragraph(a.hint,724,256,666,lilac,sm,25,3)
local progress=if a.trust==5 then "Maximum" elseif a.guardChoice or a.deployed then "+1 per job nearby"
elseif not a.managing then "Duty or contracts" else "Next in "..a.cycles..(if a.cycles==1 then " cycle" else " cycles")
local y=last+18
group(y,if a.guardChoice then 182 else 143)
trust(y+15,a.trust,progress)
ruleAt(y+49)
field(y+62,"Guard perk",a.perk,white,true)
if a.guardChoice then
field(y+101,"Health",if a.guardGod then "Invincible" else a.health.."x normal",mint,true)
field(y+139,"Accuracy",(a.aim or 60).." / 100",pink,true)
paragraph("Each Trust level adds 25% base health on the next call.",724,y+199,664,muted,sm,26,2)
elseif a.budget then
local b=a.budget
local value=(if a.managing then a.income else 0)-b.wage
field(y+103,"Net contribution",signed(value,true).." per cycle",if value>0 then mint elseif value<0 then red else white,true)
y+=165
label("Crew income",725,y,341,white,face(24,true))
label("Per 10-minute cycle",1050,y+3,339,muted,sm,1)
local n=math.min(a.guards or 0,b.reserves)
local reserves=(b.reserves-n).." in reserve"..(if n==2 then " + 2 guards" elseif n==1 then " + 1 guard" else "")
label("Operations",725,y+44,181,muted,sm)
label(dollars(b.gross),1177,y+44,210,white,bold,1)
label("Wages",725,y+80,110,muted,sm)
label(reserves,850,y+80,365,lilac,sm)
label(signed(-b.wages,true),1214,y+80,173,white,bold,1)
line(724,y+115,1390,y+115,rule)
label("Net",725,y+133,162,white,bold)
label(dollars(b.net),1105,y+125,282,if b.net>0 then mint elseif b.net<0 then red else white,face(32,true),1)
if not a.msg then
label("Fees due    $"..b.fees,725,y+178,325,muted,sm)
label("After fees    "..dollars(b.next),1050,y+178,337,white,sm,1)
end
else
field(y+103,"Manager",signed(a.income,true).." per cycle    "..signed(a.defense).." defense")
end
else
paragraph(a.hint,725,249,655,lilac,base,31,6)
if a.budget then
local b=a.budget
group(488,162)
field(507,"Income","$"..b.gross.." per cycle",mint,true)
field(555,"Signing fee","$"..b.signing.." once")
field(602,"Wages","$"..b.wage.." per cycle")
if b.fees>0 then label("Outstanding signing fees    $"..b.fees,725,670,665,white,sm)end
end
end
if a.msg then
rect(720,706,676,68,if a.confirm then{.1,.18,.29}else fill,15)
paragraph(a.msg,739,716,640,if a.good then mint elseif a.confirm then white else amber,sm,24,2)
elseif a.after then
paragraph(a.hint,725,672,664,muted,sm,24,2)
end
rail(665,245,513,#a.rows,a.first,a.n)
for n,r in ipairs(a.rows)do
local y=241+(n-1)*75
local sites=a.tab==3 or a.posting
local selected=listRow(n,a.at-a.first+1,y,611,72,a.cursor)
local primary=if selected then white else lilac
if r.position then
local status=if r.tag~=r.position then r.tag else nil
local big=face(24,true)
local wraps=width(r.label,big)>265
if wraps and not status then
paragraph(r.label,62,y+9,265,white,if width(r.label,big)>425 then bold else big,26,2)
else
label(r.label,62,y+(if status then 6 else 21),265,white,if wraps then face(20,true)else big)
if status then label(status,62,y+39,256,tone(status),face(18,true))end
end
line(334,y+13,334,y+59,rule)
if r.position=="Vacant" then
label("Vacant",349,y+24,195,amber,sm)
else
label(r.note,349,y+10,202,lilac,if width(r.note,sm)>202 then face(18)else sm)
label(r.position,349,y+39,202,tone(r.position),face(17,true))
end
label("$"..r.rate,553,y+23,80,mint,bold,1)
continue
end
local right=if sites or a.tab==2 then 537 else 633
local roleSpan=if r.tag=="BODYGUARD" then 172 else 129
local titleSpan=if r.tag then right-68-roleSpan else 559
local name=if r.mark then r.mark..".  "..r.label else r.label
local f=if width(name,face(22,true))>titleSpan then face(20,true)else face(22,true)
if not sites and not r.mark then name=content.team.rosterName(name,titleSpan,f,width)end
label(name,62,y+9,titleSpan,if r.mark then mint else white,f)
label(friendly(r.tag),right-roleSpan,y+10,roleSpan,tone(r.tag),sm,1)
label(r.detail or r.note,62,y+39,if r.flow then 391 else 541,if selected then primary else muted,sm)
if r.rate then label("$"..r.rate,544,y+9,89,mint,bold,1)
elseif r.flow then label(signed(r.flow,true),542,y+9,91,if r.flow>0 then mint else primary,bold,1)
elseif r.tag=="Foreman" then label("$0",542,y+9,91,muted,sm,1)end
end
end
end)()

local Display={}
local white,body,muted={.985,.987,1},{.862,.878,.91},{.659,.685,.737}
local ink,panel,tile,rule={.058,.063,.08},{.105,.111,.139},{.166,.179,.216},{.216,.23,.26}
local mint,gold,red={.30,.87,.70},{1,.76,.285},{1,.409,.383}
local focusBlue={.086,.427,.859}
local pink,lilac={.34,.692,1},{.763,.79,.864}
local night=ink
local signalColor={War=red,Planned=red,Takeover=mint,Down=gold,Objectives={1,.57,.24},Contract=gold,Pinned={.32,.87,1},Intel={.91,.89,.79}}
local officerPerk={Cautious="Spots threats from farther away",Hotheaded="Spots threats sooner",
Loyal="Stronger on defense",Bold="Stronger in turf wars",Resourceful="Brings in extra family funds"}
local questioning={Cautious="More open to a way out",Hotheaded="Resists demands from you",
Loyal="Less likely to give up a tip",Bold="Harder to intimidate",Resourceful="Often spots a bluff"}
local scarlet={.84,.15,.23}
local symbolPrefix={Cross="",Circle="",["A/Cross"]="A/",["B/Circle"]="B/"}
local colors={Crew=mint,S4S={1,.46,.73},M7={.99,.62,.26},Kingfishers={.27,.77,1},
FinalChapter={.74,.60,1},Kolt={.93,.87,.37},Polilla={.26,.85,.86},PTT={.64,.86,.33},
Guardia={.54,.62,1},Independent={.87,.86,.84},Vacant={.45,.52,.59}}
local names,spans={},{}
local parsed=0
function Display.useGroups(groups)
table.clear(spans)parsed=0
if groups.Crew and groups.Crew.tint then colors.Crew=groups.Crew.tint end
table.clear(names)names.s4s=colors.S4S
for id,g in pairs(groups)do
if id~="Vacant" and colors[id]and g.label~="" then names[g.label:lower()]=colors[id]end
end
end
local function mentions(s)
if spans[s]~=nil then return spans[s]end
local lower=s:lower()
local hits
for name,color in pairs(names)do
local at=1
while true do
local a,b=lower:find(name,at,true)
if not a then break end
at=b+1
if(a==1 or not lower:sub(a-1,a-1):match("%w"))and not lower:sub(at,at):match("%w")then
hits=hits or{}
table.insert(hits,{a,b,color})
end
end
end
if hits and#hits>1 then table.sort(hits,function(a,b)return a[1]<b[1]end)end
if parsed>=512 then table.clear(spans)parsed=0 end
spans[s]=hits or false parsed+=1
return hits
end
local tabs={[1]="Contracts",[3]="Crew",[4]="Map",[5]="People",[6]="News",[7]="Options"}
local categories={"All","Gang members","Civilians","Animals","Dead","Rivals"}
local categoryWidths={65,161,109,107,81,122}
Display.order={1,3,4,5,6,7}
Display.optionOrder={1,23,29,2,30,31,3,4,5,6,7,8,13,21,9,25,10,11,12,24,26,27,20,14,15,16,17,28,22,18,19}
Display.tabCount=#Display.order
Display.noticeCount=4
local portrait,font=shared.classicPortrait,shared.classicFont
local avatar,avatarScale,sprite={},nil,nil
local logo
local function uploadLogo(ui)
local data="~0000000001d44724ff010f1014ff01fc8a2eff01ffc761ff011f1513ff01fbfcffff018d8989ff01564f4eff01c4c2c4ff018a321eff01e38b76ff01d447246001a9a5a7ff01726c6cff01e0dfe2ff01db694dff01eaad9fff01fbfcff2001af3d21ff01d5a652ff01ad6757ff01401e18ff01f1cfc8ff013b3c40ff01735830ff01b48880ff01d37429ff01954b39ff01d19b8fff016e2b1aff01d447243001fbfcff5001d2d1d3ff01edeef0ff01fbfcff1001c2573dff01835b52ff019b9798ff01b6b4b5ff01fbfcff4001fbfcff7001645d5dff01fbfcff3001fcbc89ff012d2322ff019f7870ff01fbfcff6001683e35ff017f7a7aff014f2d25ff0180481fff013b3231ff01d4b1abff011f15138001cc8574ff01c76e59ff01d65232ff01fbfcff8001d447248f017e4537ff0159251aff01f4dad6ff01000000000200000000040000000008000000001000000000200000000040000000008000000000ffd44724ff02d44724ff04d44724ff08d44724ff10d44724ff200f1014ff020f1014ff040f1014ff080f1014ff100f1014ff20fc8a2eff02ffc761ff021f1513ff021f1513ff041f1513ff081f1513ff101f1513ff20fbfcffff02fbfcffff04fbfcffff08fbfcffff10fbfcffff20gggggggggggggggggggggggfdaWmd`!@@-\\+444jh444+\\-@@geda!m#Wcba@-\\44kji44\\-@gecba`!Wm#cb@\\4lj4\\@gecbam#Wc`!@-4lk4-@gecbWm#b`!Wm#!@\\4lkih4\\@geca`m#Wb`n^lkji4\\@gec`!Wm#b!Wn#7?4lkji4-gec`m#Wa`@\\&o&?+lkji+@geba`!Wm#a@4\"+on&^+lkjh\"4@gdcbaWWcm#W!-4h\"^n#4+?&nm#^+4lkj\"4-gdcb!nba`!Wm#4i\"n#7i4?7nm#7?4lkj4-gdca`nmba`!m#+i^n#+ih\"4+^nm#&?+lkih\"4@gdcanm#ba@++m&h\"?nm4jh\"+^&nm&^+lkih+@gdcWo#b`\\h\"&m+hnm&jih\"+?&nm+lkih\"\\gdba`ona`!@4i+m&\"+nm#kh4?7m#+lkj4@gdb`Wn#!WoW`!+ih\"&m+^nm#ki\"4++lkjh\"+gdbn#W`!WoW-j\"+mtnm^llki\"-gda!n#a`Wo+jh&o#+llkih\\gd`n#WbWnm#&4j\"^o#4llkih\"4@gcba`!n#b`!o7j\"o#&llkjh-gcbaWnWbaWo^jo#^ji++4llji\\gcb`n#ba`W7o?ih4o#+jh+&m&4llji4gca`!WnWba`@44&o+i\"&o#j\"+&n#^llji\"4@gcan#ba`!@h\"+o&4h\"+o#7i\"4?77nm#7lljih\"@gc!Wn#ba`!-i\"?o7h\"?o#?i+om#&4lljih\"-gba`!n#Wba`!-ih\"^o^h?o#4h\"7on#&4lljih\"-gba!n#b!m#W`!-j\"7o?\"^o&h+&om7+7m&4lki4^4kj-gb`n#Wb!o?4+?+i\"4&o+7o^\"?om&+h4&m7lki+#^kj\"-gbWnb`!onm^+h\"+oto^7om7i\"4&m7lki&#4kj\"-gbmWbap#^+\"?pon&4ih4&m7lkh\"+#^ih?#7k\"-gca`pn^&pom7j\"+m#^lkh\"&#4i\"m#7+4jih\"-gcaWqonm#+jh\"+m#^lkh+#^i+nm&?4ji\"@gc`!m#@\"4+^&qn#74ji\"+m#?lih+^4j\"&#4h\"7m&4+7m#&^+jh\"@gc`m&4i\"+qm#?k^m#+li4m&4j+#^h4m#?i+^&m#^+4ih\"4gc!m#?ih\"4^ponm#&+kh^m#+lh47m#&4j&#44&m#4ih\"+^&m#74ih4ec`LHyHLfdca`!m&jh\"+^pom#7ki\"^m#+l+&#&n+ih\"+#^+n4jh4?7#+ih\"\\ecACzCLfda3[[[[[PIIIIIIII3!#9(;1ji\"+^pnm#+kih\"7m&4kji\"47#&+\"^n&4ih&#7nkj-eba`[zy'H&Wfcba`!3AG|zy81jih+^pm#&+kj7m&4kjh\"+&#74h\"^n7ih+n#7kj\"@eba.{'tWfcb`I[H0|{y'2Zjih\"+7pm&?4kih7m&4kj\"^m?ih7n^i\"?n#?kj\"4eb`!L{yt&WfcaLP.B}'C2Zji\"?pnm^4ki4&m7kih\"4&#74ih\"+n#?i7n#4ih+7?k\"\\eb`G{'Hufba`!3AG*}{C,jh?&po#74kh\"4&m7ki\"?m?jh?n#+h4n#&i\"+&m#+k\"-eb3C{')uWfb!DI[HC}{zyC21i\"+&pon&4kh\"4&m7kh4&#&4ji^n&4\"?n#^h47nm+kheb*{'*u&Wfa!LJ.B}|zy8Z\"+&p&onm#&?4k\"+m#^k?m^i\"+4j7n7\"?n#+\"+nmt#+k\"+dbaLHyHLca[{y)u&Wf`D.|{'B./(((((.********0|'B7pm?4?&onm#+k\"+m#^jih7#&+i\"7m#7?+?+h4&n^7n#47n#&?\"4&#+k\"@db`LCzCLc`L{y*utWf!P0|z'0HR)wu&)*{zy9&om#7n#+h\"+7on#&kh+m#?ji+#7ih\"&o&^4+om#&nm+h\"4m4h18y81j4db`*zyH&WcB{y)utfP0|yC*(KNwvt&/0{z(to^4?n#4i\"4^on4kh^m7ji\"4j7om#tonm#&+i\"+#&4,CzCYj\\dbA{tWba`[{y*utWedcba!D[0|BG/9xtRC{yHt&n#74h7n&j4?&o&ki?74ki\"4#74?7pnm#7j+#(zy'H&?ih\"@da`!0{t&Wba3{y')utedcbaD[C{z'0HR)vt&9((9wv&N({'0um74in#^jh\"44\"+^&m?lji7#4h\"4&pn+jhV{'t^ih+da`[{Huba[{y*utWedcb`D[C{yC*()Nvu&N*z*Nwv&9{'Nu+i\"4n#+k4m7ljh\"4#7ih4?&onm#74jh1{yt&?ih@daA{'9uWb`!B{y)utedcb!D[C{y*)wt*zy*wvtC{)t&ih\"?n#4k\"&m4ljh^#+j\"4?&om#&4jh\"2{'Huih4d`!LC{.u&Wb`J{y*utWedca`!D[C{y*)wt&R{9&Wa`!Wm&444+??ut*{Rt&4ih7n&kh^m+lj\"4#&ji\"+on^4j1C{')u+ih-d`H{CNu&Wb!DC{y)utedca`D[C{y*)wu9C{(tWa`&m?ih4^u({.t&+ih&n7kh+m^lj\"^#+ji?onm#&+ih8{'*u&?ih4d`{'(utWb!.{y*utWcbIIecb`D[C{y.)wu&WB{'(t&a!@m&j\"47tK{Bt&^i\"4n#?kh4m&lj4#&jh\"?&p#&?4h\"2{y)u&?ih\"-d!{Hut&b!I{y')ut`DIA[G*B'CPb`!JCyCJeca`D.{y'.UwtWWW`[{y9t&Wa7m?jh\"479{'Nt7i\"+n#4kh\"7m4lih\"^#+j\"4&om&4?&o^\"1{y*ut+ih\"4d!HzyBNutWb!B{y*&9)/(.*0{yCWb!JzyJeca!B{y.UwWWa`L{y*u&`!@m#4ji4&{'.t&i\"^n#ki?m?lih\"tj4?&nm&?&m7h\"+&nm#\"_{y)utj\"@cba`!W9CzC9ut&b![|{zyCtWa`DCzyC&Wec`P{'.UvutWb`DB{'CUu&`!&m^jih&C{0t&4i&n7ki4m7lih?#?ih\"^nm#&?hm#?i\"4^^^m&2{y*ut?j\"4cba`!W&9HyH9ut&Wa`!DAC|{z'C/t&Wa!J{)tecP{.UvutWbaG{yKut`Wm#4jihR{yt&+h\"4n#?ki\"&m4li\"tih\"+nm#^4h4m#4jh#U{y')utjh\"@cba`Wvu&W!3I[G*B|{yC*(())ut&a!0{)tWeba`Lzy'.UvutWba!I{yHut&`Wm^jih\"8{'0t&7h\"+n#+ki\"^m+li?#?ih\"4m#7++4i?m#jh\"^({y*ut?jh\"+cba`WvN)R(*B|{0B{vuW`!J{Cueba!LCz'HUvutWba`D0{'CNutW`&m4jih1{y.u4h?n#4ki\"+m^li&#4j?#+j7m7jh\"+B{y)utji\"cba`!ut/C|{yR)UtR{vuW`DC{(uWeb`!3Cz'.vutWc.{yKut&`Wm7jih\"2{y9u+h7n&kih4m&lh\"+#^j\"?#4j&m?jh\",{y*ut?ji\"-cba`Wu&C|{y*u&0zy'Hvu`!G{'NuWeb`DBz'BNvuWc!A{yGut&W`7m4jih\"C{'Bu&?hn#^kih\"7m4lh&#4j\"?#4ih\"4m#+jhZC{y)utjih4cb`J**J!WuC{C*.()/C{y')u){Kvt&W`3{'.u&Wb`!PCCPdcb`DBz'BNvt&Wc`AC{'0NutW`@\"++jih\",{yRu&+\"4n#+kih\"?m?l\"+#^jh?#4ih\"+m#4jh2{y*ut?jih\"@cbBzB!Wt&/C'*H(K)utR{y'*u&.zy'Cvt&W`!H{'Uu&Wb!D.y'CWdcb!Hz'CNvtWc`!A{y')ut&`!\\kh8{yNu&4\"?n#4kih\"4m7l\"7#4jh?#4ih\"^m&jh1{y')uthZ1,228_'C,i\\ca`!JzyRW!WWvutH{y')uNCzy'Gut&WWWaA{'.utb!L0zCtWdca`.z'C9v&Wca!0{yGut&W`!4k\"Z{y.u&7h7n&kj\"&m4kjih\"4#7jh\"?#4ih\"&m^jh_{y*&9)/(.*C{yC?4h4ca`!0zy*tWWvu&){y'*u&/{9u&Wa`!DC{')utbJz'C/t&WdcaGz'C9vWca`[{yBut&W`!@kh,{y)u&?h&n7kj\"^m+l?4jh\"?#4ih4m#+j\"2|{zyCt7h@!LHyHLba`Izy'*t&Wvu&B{y')u&*zy'ButbH{'*utWa`DHz'B9u&dc`!Pzy/vWca`DC{y9ut&a\\khC{'0ut4\"4n#?kj\"+m^lji\"?#4ih+m#4ih\"Z,C|{z'C/t&7\"\\LCzCLba!Hzy'Rw/{y'*u&U{/u&Wa`!J{y)uta`I0z'GNutWdc!Pzy/vWca`![{yGut&a!4k\"1{y(u&^h+n#4kj\"4m&lji\"?#4ih?m&\"11228_|{y**(())ut&44*zyH&Wb`3zy'CNvut&NC{y')u&G{Nu&a`!3C{'0utWa![z'CKvWdcLzy(vWca`!DC{y)utWa@kh2{yUu&+h^n#kjh\"7m4lji?#4iZ1O(*B|{0*0z'C9vu?,{tWb!Gzy'.u&WWut&WW({y'But0zy'.uta`!*{y/utaD*z'BUv&dc3Cz'.vWcb.{y*ut&a!-k\"ZC{'Huth\"&n7kjh\"?m?lji?#4h,C|{yR)Ut&HzyHvu]C{t&WbCzy'9u&`!WWWa3{z/u&K{Ku&Wa`J{y0utW`!ICz'GvtWdc[z'.vWcb3{y')uta`4k\",{y/u&?h4n#?kjh\"4m7lji?#4hC|{y*u&U{vu*{Hua`!Pzy'*utb`H{y'0utHzy'0uta`L{y'Rut`!Gz'C)vtWdc!.zBNvcb!.{yHutWa`kh8{'Cut4h+n#+kji&m4ih\",8821kji\"11]#4hC{C*.()/C{y')u&.{vt&K{'9uWa`Bzy'/u&Wb!I{z/u&N{(u&Wa!LC{yCNu&W!3Bz'*NvtWdc`0y'0Nvcb!I{y'Uuta`@k\"1{yGu&7h\"?n#4kjZ11Z^m4\"12288z'C1kjh18z'_2OC'*H(K)utR{y'*u&NCzy'HvtSC{Hu&Wa!Lzy'0utWb!0{y'0utR{Uu&WaLC{y'(ut!ACz'(vt&dc`!3zGvcb`*{y.utWa`\\k1C{yUu&+h\"7n&kj2z>?+\",{y'07+kihZ2{'BNvuH{y')u&R{)u&77??48{'/u&Wa!.zy'(utb!J{z/utBzy'*utaLC{zNu&NGz'0)vtWdcaPz)ut&cb`I{yCUuta`!4jih\"Z_{yButin#^kih\"2zy;+1{z'9&^kh\"Z,C{y'Rvt&){y'*ut0zy'0u&?i1{'CutWaD{Uu&WbDC{y'0ut9{/u&W`!LC{z.u&9Bz'HNvtWdca!Hzut&cb`!B{y(utWa`!k_{y'Ku&^h\"4n#+kih1{UB{z'.t?k\",C{z'*vt&B{y')u&/{/u&?iC{'.uta![zy'.utb!G{z/ut.zy'Cut`!LC{z'Uu/Cz'Rvt&dca`!Cy'Hutcb`!P{yCNuta`!@jih\"2{y'.ut4h\"?n#4kih2{C{zyCt&4jih\"2|Kv&/{y'*ut*zy'CNu&+h\"2{y9u&Wa!0zy')u&WbG{z0utWCzy'.ut`LC{z'.t&N.z'09vtWdca`!LzRu&Wcb`!0{y(utWa`!-jih2{y0Kut7i7n&kihZC|{Kt?jih2|'0vNC{y')u&9{(uth\"1{y0uta!Azy'Buta`!DB{z'/utP{9u&W!3C{zy)t90z'.NvtWdcb[z9u&cb`!P{y0Nutb\\ji\",{yBNutGCz*9m#7kih2|{'.t7jiZ2|y')u77?;{y'But.{Uu&?h\"8{yRu&Wa!*zy'/uta`DB{z'0utWHzy'0ut!DB{zy*tRz'C/vt&dcb`*y'0u&Wcb`DC{y/utWb4ji1{yCNutGzy'CNm?ki\"ZC{zyHK)(zy'CNt4jhZ_{y'B)Rzy)t^h\"1{z/u&N{.ut4h,{y'Uu&a!3zy'CNu&Wa!LC{zy/ut3{Ru&WDB{zy')NHz'B9vtWdcb`Dz.u&Wcb`[{y0ut&b!4jh\"1C{'C9ut){')t4ki\"2{zy.t&U{/t^j\"1_{yCRtRz'0u4h8{y'0ut({)u&^hZC{yHuta!.zy'Guta!LC{zy'Nu&W[{Nu&DB{zy'0)0z'GNvtWdcb`!Az/u&cb`PC{yKutb`jh\"ZC{y)ut&0{')t^ki\"C{z'.u&Bzy'Ht&j1C{yBNt&Hz'(u?\"1{z/utCzy'But4h2{y'/u&WaDCzy'Uu&WaP|Hut!0zy'H/CC/&NB|Bz'CKvt&dcba!GzUuWcb!3C{y*utWb!@jhZ8{y/ut&({y)t&4kh\",{z'GutR{t&+ih1C{y*NuCz')u7\"C{y'0ut/{/u&7h1{y'CNu&aDBzy'*utaP|'Ku&WL{(CyCNB|zyBUvtWdcba`0y'Bu&Wcb!.{y')utb!om#RC{yGut&U{y')upm#0{z/ut&){unmH{y.u&9zyutR{z/utBzy'0utm9C{y'.ut`!DB{Ku&W`!G|'Cut![{BzB|zyGvt&dcba`!3zGu&cb!3{y'*utWb!o#)0{y'.v({y')&N))/((**0'CGo#/{z/vRzy'*un#N{y.utRz'*u&NC{y'0ut){(ut#9C{z)u&W`DB{0ut`!.{'CCzy'.u&W![}yC)vtWePzKu&cb![{y'9utb`nm#UH{z'NvG|{'Go0{y'/v&.zy'Gun#({'/ut&Hz'(u&G{z/ut.{Nut9C{z0ut`DB{'Rut!D*zy'C(R){Ku&W![}'*NvtWe!.zu&WcbDC{yCutWb`n#N({zy'Rut&#)|{'Ctn#){y'/v&#0zy'Ku&m#UC{/vCz')uU{z0utU{.utNC{z'(u&W!DB{yNu&WDBzy'C9tGzy'Cut`.|{zy'CRvt&e`!Cy'*u&WcbJ{y'.utba4h,C|*u&7h7G|{Ct&4h\"8{'C)v&4Z{Uu?h\"2zy'C9vGzyu&*{z/utV{9u&?_{zyUu&WDB{y.utL0zy'BUt&0zy'.u&W`*|{zyBUvtWe`!LzRu&cb!0{y'Uu&Wba418|y'Kt&7h\"t.|zy'.t&7h1{'0Nv&4\",zy'0u&+h1{/v/zyHu){z0ut?Czy'*u&NB{zy*utDB{y'9u&9Czy'BNt&9{9u&W`*|{z'Gvt&WeaLz9u&cbP{y'*utba!;|z'0t&4h\"t&.|zyUu+\"8{'9v7h\"2zy'Hu&4h8zy'0v9zyC9u0{z/utX{KuNB{zy'/u&NB{zu&KCzy'HNuGzy'0ut`!*|yH{'Cvt&ea`!.y.u&Wcb*{y')u&Wb!LJHC|zy')t4h\"uG{y**HGzy.u&?1{'Rv7i8zy'(u7h1{)ut&NCz'C9uR{z'Nu&^Czy'0uNB|NuNB{zBu/{.utCzy'Gu&W`!*|'/0{'Rv&Wea`!W&99utWca`!I{y'0uta`LJHC|yB)Rzy)t^h\"^t&Hz.tNu&(zyUu&?2{0v7i\"Czy')u^h8zy'*ut&7_zyKuNC{zHutY{R/CCRB|.uNB{z'*tU({(utK{9u&`!L0|/({'0v&WebWv&cbH{y'/ut`LJHC|zCRtRz'0u4h\"7tz')ut&NCz'.ut={'Rut&7i\"1{u&+\"1{)ut7VzyRu&R{z'Ku&^8zy'C)C{z'CzyKt&NBzy'BzyBRB{'/ut&.zy'0ut`JC|GRC{'Kut&Web`Wv&ca`!3{y'0u&N/.0|zy'BNt&Hz'(u?h\"4&Rz0v(zyUu&72{CNut^ih,zy'Bu&4\"Czy'Hut^Xzy.utR{zCutE{.B{z'/*zy)tNBzy'.)|CKvCzy'(u&WD*|'**{y*ut&Web`!WvWca`!.{y'B(((G*0|{'*NuCz')u7i4CzKut&NCz'.ut={'(ut?ih1{Gu&\",{Uut>zyBNutNC{y'.u&^,{*{z'/&*zy)&UBzy'.&){zy'C9vK{Uu&AC|BHC{y'9uteba`vca`PC}{y'.u&9zyu&7i2z.v(zyUu&72{CNu&7ihZC{/u7\"Czy'.u&9BzyCUvN0{yKu&+2zy'C{z'/t*zyGH{.t({zy09v&.zy'BuNG|.KH{z.utWeba`!utca`!C|{zy*(K{y.utRz'*u&?h\"ZCy'CUut&NCz'*ut=C{(ut4ih_{'Uu?2zy'CUu({)v&({yCut\"8|z/t&*{zy'.t&({z'C9v&D{Rt&90{zyC(UKC{zCUutec!WWWWcbC|{y*()t&({'/ut&Hz'(u&4h\"2z(ut7?;zy)ut>{'Uu&7ih2{'Gu&OCzy'(t&9B{/v#/{y'.u&^\"C|y'GuC{zy.u({zH9v&!P{Ut({zy*/&NH{zy(utWedba!G{y'*(((((()R0'*()utUC{/vCz')u7h\"1zCNut+ZCz'*utTC{.ut4i\",{'BNu/{CNt({(Nv#9C{y'9u&+\"|y'.u&{zy.u&/{'H/Nvt`Hzy'B&UB{zB(9t)0{zy0Nutedba`0{y')wt&.zy'C9vGzyutm#.z(ut&#(zy)ut.{'Uutn#9{'CUu.{'(&9Bzy'B9v&#NC{y'0ut#9|y.ut{z'Hut&Bz'H/Nvt&W`!{G/C{zGt&NG|/utWedba!A{y'*wt&U{/v/zyHu&m#Uz0Nut#NCz'*ut){'.utn#NC{')u.{'0&({(vt#KC{zGut#)|'.ut&{zHNut&N.y.Uvu&Wa|z'0)t&90z'BH{'*ut&edba`*{y'/wt&Hzy'0v9zyC9u&m#Hz/utm/zy)u&/C{'Uutn#B{'Rt&N*{y*Bzy'B9vt&/z'0{9u&m(|.v0{BRUwvt&Wa!H|y'HNt&(zy(U{y)utWedba!L{y'0wt&){)ut&NCz'C9utm)z0ut&m0z'*u&({y*utn9*{'.t&NB|y'(vuRz'B.zy'0utmH{zy'.v&Kz'0G9wvu&Wa!W9|'C/t&9Bz'0)&.{'HutWedba`.{y'/wt&*zy'*vBzyKut&m*z/utm/zy)t&N.{y'/utmNG{yBNt90zB0{zB9vu.zyKCzy'(utN*{zy'.vt&K0'0Kvu&!WwWa`W&({zy'*Ut&RzyGN&){yUutedba`3{y'CNw&WI{)ut7VzyRut&+46zBut&mGz'*t&NB{zUu&?4;C{yCUt9CzBN{zGNvt7+Vz'C/K{Uu&OC{zy'BNv+^wt`!vu&WWbWtB{z'(t&U*z'C)t&*{'(utWedba`H{y'(uta`!WWW`!0zy'Hut^Xzy.v\"ZCz)utm#*z'Kt9C{zHut1_{z)tKCzBGC{'.Kvu?1_z'C9&.zy'BuNG|GNv4\"+w&W`!Wv&WWb`!Wt9{y'B9t&/Cz'HNt&/{'CNutedba`[{zNu&WbaP{Uut>zyBNut&?Z_z.ut&m#Cz'9&/C{z'KuUH{z'RUGC{zy'C(Uvu7Y8zyC9&N{Rt&90{zyC(Nv&4h4wWa!WutWba`!t&({'GNt&/z'CKu&0{'RutWedba!DC{y'.utba!0zy'.u&9BzyCUut&7\"2zGut&m#Uzy&G{zy0t&N(C{z'0.|yC)vuF8zy'BNt/{Ut({zy0/Nvt4i^vuWWb!WWWW!IIIIII[[[[[[******{'CKu/z'HNu&.{'0ut&edba`P{zUu&Wba[zy'CUu({)ut&^\"2zHvm#Kz'BH{zy'RtK0}z'(t&9)/(.*B{'BNt&Hzy'B&UB{z'*Kvu4ih7t&))))))([[[[[******}HNu/z'RutR{y)utWedba`B{y'*utbaDCzy'(t&9B{/ut&7\",zBNut&n(|zyN9*|{C{zy'BC|CUu{G/C{z.9&))))))((((((*88888}|zy0/u&Gz'/ut){y*ut&edba`3{z(utbaPzy'CNt({(Nv41Cy'CUvnH|z'.9C|{C9.yB/&B|{'*9u&|z'0)9*}}{yu&.zC9utUC{y9utedba`!G{zKu&Wba[zy'(&9Bzy'B9v&4ZCz9vn#0|z'9H|zy'0/t&99t&N.|zy*)ut&H}}}yu.zC9ut&B{y.utWedba`!C{y'Cutba![zy0&({(vt+,Cz/vnm|z'B&|zyH)vu90|y*)v&9}}}'Ht&.zC9ut&.{y')utedba`!P{zGu&Wba!Gzy*Bzy'B9vt^,z'Gv^nmB{'.*{'/&|y'C.Uvut&N.{zy'CGut9)/((*C}}|{zy'C9t.zC9ut&/{y'HutWedba`!*{zUu&ba`*{zy(vt&7>z'Bv+?nm9CzB.R9U{'CtH|0RNwt&/Cz'C*H(()K))R(.*B}}}zy'H9&9HzC9ut&9C{yBNutedba`!3{z*utba`B{zB9vu.zyKut&o#&UR()Nu.{'Gt9C{zyC9wutU((G/K((**0}}|{y******(((((())))))u&NBz'BUut&N0{yC9utWedba`!G{z/u&Wba`{zGNvt&#.z'C/vovtNC{'Ut&9HyH(((((((((RNwN))R(.**}}{zB*****G(((((K)))))NwvuHz'BNv*{y'/ut&edcC{y'Cutba3[C{'.Kvu&)Bz'C9vomv&/{'Hwvut&U.*0}|zyB*.(((*B*****G(((((K)))))Nxwt&Kz'0Nv({y'Gut&Wedba`!P{zGutb`I.{'C(Uvu&)*zyC9vom#v&0{'KwvuU)(C}|B*((/)9xxvutNCz'GvK{y'*vedc*{zUu&Wb!.{y'C)vu)*zy'BNvonv){'0wv)/G*C}{yC*H(()G*H/xxwu&Hz'CNut&UC{yCNut&Wedba`!3{zButb!L{zy(t&9)/(.*B{'BNv&on#ut&.{'RwtN)(HB}{'**(R)9xxwvut&KzyKut&NB{y'9ut&WedcG{z/u&Wb!L{zy'BC|CUv7?????^nm#???7t7Q{yNu&7ut&9/(*C}zy0*.(K)Nxxx&WWWWUCz'Hut&KC{y'Rut&Wedc!0{y'CNu&b`!.yB/&B|{'*9v7ih+nm#ih\"2{'.ut\"?N)R.B}z'**(R)9xxw&WWWWWWWWWWWWba`!PzyCNu&U*{z.vedc!A{z.utb`W&99t&N.|zy*)v&^ih\"?nm#ihZC{'9t&9KG8C}y0*G(K)Nxwvut&777777??????-da`3zy'Ku&(C{zBNut&edc`H{z9u&Wb`Wv90|y*)vt^j?nm7ih2{'0RG*|{z'B./9&/(R)Uxvut&777??+44h44+44444kh@da`[zyHu)B{z'CUut&Wedc!3{zButb`!Wv&N.{zy'CGvt&+j\"^nm7i\"Z}zyCH()Nxwu&^4li\"4da`![zy*N&NG{zy'Kut&Wedc`[{z/u&Wb`!Wvt&/Cz'C*H(())vu&+jh7nm^i\"2}y*G/Uxvu&77?+44h\"444lj\\da`!I{0C{zy'(vedc`!0{y'CNu&WbavuU((/Uwu^jh\"7nm]128_|{zy'0HR)xvt77^?+4lkih@da`!&|{CNut&edc`!A{z.utba`xt&?jim#U(*C}*(KUxut&7^?+44lkji4dbU|zy'C9ut&edcaH{z9u&Wba`!WWWW!Wwvt?jihm9C|zBC'CzyB.R9xu77??+4lli-db)|zyHUut&Wedc`!3{zButca`!Wwut?jihZX.C|z'Bz'C*()Nwvu7^t&7^?+44lljh\"db!U|z0KvWedca[{z/u&Wcb!wuon#)(B|{y'BG/9wvutqqpom#da`!W*|yGNv&edca!0{zNu&Wcb`Wwom#U/HC{z'*.RH{y()wvut&qqponm#da`!WU0{zy'B9vtWedcaA{z.utcbaWuWWWp)GB{yHRU)K)K(*{y'Hwvuqqqnda`!W&NR*C{yCRvt&Wedca!.{z)u&WdaonURHC{'0GKt)RH0{zy'/wut&qqqo#da`!Wu&9/Hzy*Uvt&Wedca!D{z0utda!o#KG0{'CH/UU/G*z'C*(K.{yNwt&qqqon#da`!WvK*y*KvuWedca`J{zRu&Wda!n#URH{yBG)t&Bz'B./9uC{'Hvut&qqqpmdbwvWedcbB{zNu&Wda!#NK.0{'C./UutBCH()vK{yKvt&qqqpnmdbWwutedcb`{z.utdaLJ*{yB(9wut&.{'Cut??????????????????????????????????????????????????????????????????????????????????????????????????????????????????????&WWWWWdb!Wwt&Wedcb`!{z)u&WdDP.0{'C./NwvtC{'.u&^lllki\"4dc!Wvut&WedcbaD{y'0utcba`L[B{y*R9wvu&K{yKu&+lllki\"@dc`!WWWvtWedcba!G{y'Ru&Wcb`DP.C{'0.KNxH{'Cutlllki\"+dcbWutWedcba`L{y'ButWca`!IGB{y*R9wut7?vt&S{yGu&^lllki\"@dcb`WWWWf*{yBNutca!DHC{'0GKwut&^+4h+ut&#7\",{y9u&+lllki\\fdcba`!{'0Rut&Wca!H{HRUwut7?4ih\"4??n&4\"8{'0utlllki4fdcba`!P{'Uvca`HzBG)wut&^+4hrrrrr$<?ST<r{yGu&Trrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrr$ih\"@fdcba!B0{'(vWca`DHH/Uwut&W\\ihrrrrrrrr$M{y9u&<rrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrr$ih+fdcba`B{'0Nvca`!wvWW`orrrrrrrr$_{'Bu&7rrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrofdcba!WHzy'09vWca`!wuWWa`orrrrrrrr${yRu&Trrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrofdcba!&)y'C((/v&Wcbw&WWb!po#{yUu&qqqpnm#fdcbaWtU(RNvtWcb`vu&WWba!po#*{Butqqqpnm#fdcbaWwcb`!Wv&WWcpo){'Ku&qqqpofdcba!vut&cba!WuWWcapnm#N0{.utqqqpofdcba!Wvu&Wdcbpnm#Gzy'*Kut&qqqpofdcba`Wvt&Wdcb!pnm#Cz'0Nvqqqpo#fdcba`!v&Wdcb`!o77777777777777/zy)v&77777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777ofeWuWea`@ji_zyGv&^lllk@gca`@jh\"_0/GCCGv&Nssssssssssssssssssssssssssssssssssssssssl@gcb-jh+vutN5sssssssssssssssssssssssssssssssssssssssskjih\"-gcb`-j4vut:ssssssssssssssssssssssssssssssssssssssssskjih-gcba-ih\"?vu^lllk\"-gcba`-ih?vt&7lllk\"-gd-i\"4vt&4lllk-gdo#v&qqqpngcba`!omtmtqqqpnmfedc`!qqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqponfebqqqqqqpongggfdcb!"
local count=data:byte(1)-33
local runs={}
for n=0,count-1 do
local i=2+n*10
local function read(j)return tonumber(data:sub(i+j,i+j+1),16)end
runs[string.char(33+n)]=string.rep(string.char(read(0),read(2),read(4),read(6)),read(8))
end
local pixels=data:sub(count*10+2):gsub(".",runs)
if#pixels~=420*212*4 then return false end
logo=ui.canvas_create(420,212)
return type(logo)=="number" and logo>0 and ui.canvas_update(logo,buffer.fromstring(pixels))
end
local function signature(ui,left,top,scale)
if logo==false or not(ui.canvas_create and ui.canvas_update and ui.canvas_draw and ui.canvas_destroy)then return false end
if logo==nil then
local ok,ready=pcall(uploadLogo,ui)
if not ok or not ready then
if type(logo)=="number" and logo>0 then pcall(ui.canvas_destroy,logo)end
logo=false
return false
end
end
local ok,shown=pcall(ui.canvas_draw,logo,left,top,210*scale,106*scale)
if not ok then
pcall(ui.canvas_destroy,logo)
logo=false
end
return ok and shown
end
function Display.release(ui)
if sprite then pcall(ui.canvas_destroy,sprite)end
if logo then pcall(ui.canvas_destroy,logo)end
sprite,logo=nil,nil
end
local function contactImage(ui,x,y,size)
if sprite==nil then
local id=ui.canvas_create(80,80)
if type(id)~="number" or id<=0 then return false end
sprite=id
local pixels=buffer.create(80*80*4)
for _,s in ipairs(portrait)do
local dx=math.sqrt(1600-(s[2]-39.5)^2)
local left=math.max(s[1],math.round(40-dx))
local n=math.min(s[3],math.round(40+dx))-left
if n>0 then
local color=string.char(math.round(s[4]*255),math.round(s[5]*255),math.round(s[6]*255),255)
buffer.writestring(pixels,4*(s[2]*80+left),string.rep(color,n))
end
end
if not ui.canvas_update(id,pixels)then return false end
end
return ui.canvas_draw(sprite,x,y,size,size)
end
local sites=components.siteView
local shore,landColor,coastline,landBands=sites.shore,sites.land,sites.coastline,sites.bands

function Display.draw(ui,v,angle)
if not v.open then return end
shared.beginText(ui)
local sw,sh=ui.viewport_size()
if sw<320 or sh<200 then return end
local scale=math.min(sw*.90/1440,sh*.845/900)
local left,top=(sw-1440*scale)/2,(sh-900*scale)/2
local alpha=1
local function rect(x,y,w,h,c,r,a)
ui.draw_rect(left+x*scale,top+y*scale,w*scale,h*scale,c[1],c[2],c[3],(a or 1)*alpha,(r or 0)*scale)
end
local function dot(x,y,r,c)rect(x-r,y-r,r*2,r*2,c,r)end
local function line(x,y,u,z,c,thick)
ui.draw_line(left+x*scale,top+y*scale,left+u*scale,top+z*scale,c[1],c[2],c[3],alpha,math.max(1,(thick or 1)*scale))
end
local faces={}
local function face(n,bold)
if bold then
n=if n<=19 then 18 elseif n<=21 then 20 elseif n<=23 then 22 elseif n<=26 then 24 elseif n<=30 then 28 elseif n<=35 then 32 else 37
else
n=if n<=19 then 18 elseif n<=21 then 20 elseif n<=24 then 23 else 26
end
local key=if bold then -n else n
if not faces[key]then faces[key]=font(ui,math.clamp(math.floor(n*scale+.5),10,128),bold and true)end
return faces[key]
end
local small,normal,strong,big=face(23),face(26),face(28,true),face(39,true)
local function heading(n)return face(n,true)end
local function width(s,f,literal)
if not literal then s=translate(s or "")end
return shared.surfaceWidth(ui,s,f)/scale
end
local function fit(s,span,f)
if width(s,f,true)<=span then return s end
local function shorten(n)
while n>0 and n<#s and math.floor(string.byte(s,n+1)/64)==2 do n-=1 end
return s:sub(1,n).."..."
end
local lo,hi=0,#s
while lo<hi do
local n=math.ceil((lo+hi)/2)
if width(shorten(n),f,true)<=span then lo=n else hi=n-1 end
end
return shorten(lo)
end
local function badge(kind,x,y,r,owner)
local c=signalColor[kind]or owner or white
local u=r/16
dot(x,y,r+2,night)
dot(x,y,r,if kind=="War" or kind=="Planned" then scarlet else c)
if kind=="War" then
for sign=-1,1,2 do
local d=sign*u
line(x-6*d,y+9*u,x+5*d,y-9*u,white,2.6*u)
line(x+4*d,y-7*u,x+10*d,y-3*u,white,4*u)
line(x+2*d,y-4*u,x+8*d,y,white,3*u)
end
elseif kind=="Planned" then
rect(x-2*u,y-10*u,4*u,12*u,white,u)
dot(x,y+7*u,2.4*u,white)
elseif kind=="Intel" then
dot(x,y-5*u,4.5*u,night)
rect(x-8*u,y+u,16*u,7*u,night,3*u)
elseif kind=="Takeover" then
dot(x,y,13*u,night)
line(x,y+u,x,y-6*u,c,2.5*u)
line(x-u,y-u,x+5*u,y+3*u,c,2.5*u)
elseif kind=="Objectives" then
line(x,y-9*u,x,y+2*u,night,3*u)
dot(x,y+8*u,2*u,night)
elseif kind=="Down" then
rect(x-6*u,y-10*u,2.6*u,20*u,night)
rect(x-4*u,y-9*u,12*u,9*u,night)
elseif kind=="Pinned" then
dot(x,y-3*u,8*u,night)
line(x-4*u,y+2*u,x+u,y+10*u,night,3*u)
line(x+4*u,y+2*u,x-u,y+10*u,night,3*u)
dot(x,y-3*u,3*u,c)
elseif kind=="Contract" then
rect(x-10*u,y-7*u,20*u,14*u,night,1)
line(x-10*u,y-6*u,x,y+u,c,2*u)line(x,y+u,x+10*u,y-6*u,c,2*u)
else
rect(x-8*u,y-4*u,16*u,12*u,night)
line(x-9*u,y-3*u,x+u,y-9*u,night,3*u)line(x-u,y-9*u,x+9*u,y-3*u,night,3*u)
rect(x-5*u,y,10*u,8*u,c)
rect(x-5*u,y+3*u,10*u,1.6*u,night)
end
end
local onBlue=false
local function label(s,x,y,w,c,f,align,literal)
if not s or s=="" then return end
s=tostring(s)
if not literal then s=translate(s)end
if Locale and Locale.own and f and not literal then
local q=width(s,f,true)
if q>w then f=face(18,true)end
end
local hits=if c==ink or c==night then nil else mentions(s)
s=fit(s,w,f)
if align then x+=(w-width(s,f,true))*align end
local function draw(a,b,tone)
if b<a then return end
local px=x+(if a==1 then 0 else width(s:sub(1,a-1),f,true))
local r,g,bv=tone[1],tone[2],tone[3]
if onBlue then
if tone==white or tone==ink or tone==night then r,g,bv=1,1,1
elseif tone==muted or tone==body or tone==lilac then r,g,bv=.87,.93,1
else r,g,bv=.68+.32*r,.68+.32*g,.68+.32*bv end

end
ui.draw_text(math.floor(left+px*scale),math.floor(top+y*scale),s:sub(a,b),r,g,bv,alpha,f)
end
local start=1
if hits then
for _,h in ipairs(hits)do
if h[1]>#s then break end
if h[3]==c or h[1]<start then continue end
draw(start,h[1]-1,c)
draw(h[1],math.min(#s,h[2]),h[3])
start=h[2]+1
end
end
draw(start,#s,c)
end
local function paragraph(s,x,y,w,c,f,row,limit,align)
if not s or s=="" then return y end
s=translate(s)
if Locale and Locale.own and f and width(s,f,true)>w*limit*.92 then f=face(18)end
local n,part=1,""
local hits=mentions(s)
if hits then
for _,h in ipairs(hits)do
s=s:sub(1,h[1]-1)..s:sub(h[1],h[2]):gsub(" ","\1")..s:sub(h[2]+1)
end
end
for gap,word in s:gmatch("(%s*)(%S+)")do
if hits then word=word:gsub("\1"," ")end
local t=if part=="" then word else part..gap..word
if n<limit and part~="" and width(t,f,true)>w then
label(part,x,y,w,c,f,align,true)
y+=row n+=1 part=word
else part=t end
end
label(part,x,y,w,c,f,align,true)
return y+row
end
local function keyWidth(key,f)
local prefix=symbolPrefix[key]
if prefix then return if prefix=="" then 24 else width(prefix,f)+27 end
return width(key,f)
end
local function keyText(key,x,y,w,c,f,bg)
local prefix=symbolPrefix[key]
if not prefix then label(key,x,y,w,c,f,.5)return end
local span=keyWidth(key,f)
x+=(w-span)/2
if prefix~="" then label(prefix,x,y,span-24,c,f)end
x+=span-12 y+=12
if key=="Cross" or key=="A/Cross" then
line(x-8,y-8,x+8,y+8,c,3.5)
line(x-8,y+8,x+8,y-8,c,3.5)
else
dot(x,y,11,c)
dot(x,y,7.5,bg)
end
end
if v.live and v.live.show then
personnel.yard.live(v.live,sw,sh,scale,left,top,line,label,face)
return
end
ui.draw_rect(0,0,sw,sh,.008,.012,.028,.52,0)
local section=heading(29)
local function headingFit(text,x,y,span,fg,size,align)
local f=heading(size)
if width(text,f)>span then f=heading(math.max(17,math.floor(size*span/width(text,f))))end
label(text,x,y,span,fg,f,align)
end
rect(-1,-1,1442,892,rule,32,.78)
rect(0,0,1440,890,night,31)
if not signature(ui,left,top,scale)then brand(rect,dot,line,night,white)end
local split=if v.naming or v.atlas then nil elseif v.inbox then 490 elseif v.settings then 812 elseif v.inspect then 848
elseif v.tree then nil else 682
if split then
rect(1,108,split-1,681,panel,0,.66)
line(split,108,split,789,rule)
end
line(34,106,1406,106,rule)
line(34,790,1406,790,rule)
local prev,nextTab=(if v.buttons then v.buttons.tabs else "Q / E"):match("(%w+)%s*/%s*(%w+)")
local function shoulder(x,s)
if not s then return end
rect(x,35,37,35,tile,10)
label(s,x,42,37,body,face(18,true),.5)
end
shoulder(216,prev)shoulder(1144,nextTab)
navigation(v,tabs,rect,dot,line,label,face,night,muted,white,focusBlue,pink,rule,Display.order)
if v.switchKey and not(v.naming or v.binding)then
rect(1191,13,240,80,panel,16)
local key=v.switchKey
local kw=math.clamp(width(key,face(18,true))+18,54,126)
rect(1207,21,kw,31,mint,8)
label(key,1207,26,kw,night,face(18,true),.5)
label("Classic",1212+kw,26,204-kw,white,face(18,true),.5)
label("Switch to Experimental",1194,60,234,pink,face(18,true),.5)
local notice=v.alert or v.switchError
if notice or v.conflict then
rect(39,893,1362,38,panel,11)
if notice then label(notice,56,901,1328,if v.alert then red else gold,face(19,true),.5)
else
local e=v.conflict
badge(e.kind,69,912,13)
label((if e.kind=="War" then "Turf war" else "Raid tip").."   /   "..e.place.."   "..e.time,96,900,1257,white,face(20,true),.5)
end
end
elseif v.alert then
paragraph(v.alert,1200,14,230,red,face(20),23,3)
elseif v.conflict then
local e=v.conflict
local c=signalColor[e.kind]
local hot=e.kind=="War"
line(1194,20,1194,86,rule)
badge(e.kind,1222,27,16)
headingFit(if hot then "Turf war" else "Raid tip",1245,15,96,c,22)
if hot then label(e.time,1359,17,67,white,face(22,true),1)end
local lines=width(e.place,face(20,true))>218
if hot then paragraph(e.place,1212,if lines then 49 else 56,218,white,face(20,true),23,2)
else
label(e.short,1337,18,96,white,face(18),1)
paragraph(e.place,1212,if lines then 40 else 46,218,white,if lines then face(18,true)else face(20,true),20,2)
label(e.time,1212,if lines then 81 else 72,218,body,face(19))
end
elseif v.crewLabel then
label(v.crewLabel,1194,22,210,mint,face(24,true),1)
label(v.held..(if v.held==1 then " operation" else " operations"),1194,57,210,muted,face(19),1)
end
local pad=v.buttons
local find=v.people and v.find
local confirm=if pad then pad.accept else "Enter"
local back=if pad then pad.back else "Backspace"
local function keycap(x,key,verb,w,primary)
local button=pad and(key==confirm or key==back)
local f=face(20,true)
local dpad=pad and(key=="Up" or key=="Down" or key=="Left" or key=="Right" or key=="Left / Right" or key=="Up / Down" or key=="D-pad")
local kw=if dpad then 38 else math.max(38,keyWidth(key,f)+(if button then 15 else 18))
local span=w-kw-15
local vf=face(if primary then 22 else 21,true)
if width(verb,vf)>span then vf=face(18,true)end
if primary then
x+=math.max(0,span-width(verb,vf))
rect(x-10,815,kw+math.min(span,width(verb,vf))+39,57,focusBlue,19)
end
rect(x,825,kw,37,if primary then white else body,if button then 19 else 9)
if dpad then
local function arm(name,a,b,w,h)
rect(x+a,825+b,w,h,if key=="D-pad" or key:find(name,1,true)then night else{.71,.72,.77},1)
end
arm("Up",14,4,10,10)arm("Down",14,23,10,10)
arm("Left",5,14,10,9)arm("Right",23,14,10,9)
rect(x+14,839,10,9,if key=="D-pad" then night else{.71,.72,.77})
else keyText(key,x,832,kw,night,f,white)end
label(verb,x+kw+12,832,span,if primary then white else body,vf)
end
if v.inbox then
keycap(40,back,v.back,227)
if v.tabs then
keycap(285,"Down","Inbox",255)
keycap(570,confirm,"Open Contracts",321,true)
else
if v.pane~="text" and v.pane~="tools" then keycap(285,confirm,"Select",195)end
if v.pane=="text" then
keycap(285,"Left","List",182)
keycap(490,"Up / Down",if v.scroll.last>0 then "Scroll" else "Move",274)
if v.primary then keycap(770,confirm,"Actions",212)end
elseif v.pane=="actions" then
keycap(490,"Left","List",168)
keycap(678,"Up",if v.scroll.last>0 then "Letter" else "Tabs",254)
elseif v.pane=="list" then keycap(490,"Right","Open contract",358)
else keycap(490,"Up","List",271)end
end
label(v.ledger,950,if v.credit then 817 else 832,447,body,face(20),1)
label(v.credit,997,847,400,muted,face(19),1)
else
keycap(40,back,v.back,258)
if v.atlas then
if v.tabs then keycap(316,"Down","Owners",260)
elseif v.atlas.selectedSite then
keycap(316,"Up / Down","Site",305)
keycap(668,"Right","Owners",315)
else
keycap(316,"Up / Down","Owner",305)
keycap(668,"Left","Sites",315)
end
elseif v.tree then
if v.tree.record then
keycap(316,"Up / Down","History",340)
if v.tree.record.vehicles then keycap(682,"Left / Right",if v.tree.record.cars then "Sites" else "Vehicles",392)end
elseif v.tree.focus then
keycap(316,"Up / Down",v.nav,352)
keycap(705,"Left","Sites",302)
elseif v.tree.operation then
keycap(311,"Up / Down",v.nav,310)
if not v.tree.crew then keycap(646,"Left","Raid",200)end
keycap(868,"Right","Officers",225)
end
elseif v.tabs then keycap(316,if pad then "D-pad" else "<  >","Change tab",410)
elseif v.naming then
keycap(316,if pad then "D-pad" else "Arrows","Move",330)
elseif v.team then
local a=v.team
if a.cash and a.cash.selected then
keycap(313,"Up / Down","Scroll",295)
keycap(626,"Left / Right","Account",389)
elseif a.cash and a.cash.picking then
if not a.cash.confirm then keycap(313,"Up / Down","Amount",316)end
elseif a.cursor then
keycap(313,"Down","Open",295)
keycap(626,"Left / Right","Section",389)
elseif a.tab==3 and not a.manage and a.n>0 then
keycap(310,"Up / Down","Move",238)
keycap(570,if pad then "X" else "Space","GPS",230)
elseif a.pick and not a.posting and not a.manage and(a.tab==1 or a.tab==2)then
keycap(310,"Up / Down","Move",238)
if not a.deployed then keycap(570,if pad then "X" else "Space",if#a.pick>0 then "Mark ("..#a.pick..")" else "Mark",265)end
else
keycap(313,"Up / Down","Move",295)
if a.style or a.adjustable then keycap(626,"Left / Right","Change",340)
elseif not a.posting and not a.manage and not(a.cash and a.cash.review)then keycap(626,"Left / Right","Section",389)end
end
elseif v.inspect then
if v.selectHit then keycap(316,"Up / Down","Choose hit",420)
else
keycap(316,"Left / Right","Rotate",364)
keycap(713,"Up / Down","Zoom",334)
end
elseif v.memoryAt then
keycap(316,"Up / Down","History",370)
if v.hasCars and v.hasNotes then keycap(682,"Left / Right",if v.motorLog then "Contacts" else "Vehicles",392)end
elseif(v.contactCount or 0)>0 and not v.filterCursor and not(find and find.col)then
keycap(316,"Up / Down","Person",300)
keycap(637,if pad then "X" else "Space","History",355)
elseif v.news and v.linkedStory and v.earlier then
keycap(316,"Up / Down","Story",292)
keycap(620,"Left / Right",if v.newsAction then "Earlier report" else "View person",416)
elseif v.news then keycap(316,"Up / Down","Story",320)
elseif v.nav then
local across=v.editing or v.filterCursor or(find and find.col and find.enabled and not find.choices)
keycap(316,if across then "Left / Right" elseif find and find.choices then "Up / Down" elseif pad then "D-pad" else "Up / Down",v.nav,478)
if find and not v.filterCursor and not find.col and v.first==1 and v.selected==1 then
keycap(792,"Up","Sort & filter",287)
end
elseif v.secondary then keycap(316,"<  >","Choose",390)end
if v.tabs then
keycap(1055,confirm,if v.atlas then "Choose owner" else "Open "..tabs[v.tab],345,true)
elseif v.memoryAt then keycap(1095,confirm,"Details",305,true)
elseif v.primary and v.secondary then
keycap(856,if v.secondarySelected then "<" else confirm,v.primary,245,not v.secondarySelected)
keycap(1123,if v.secondarySelected then confirm else ">",v.secondary,277,v.secondarySelected)
elseif v.primary then
keycap(1095,confirm,v.primary,305,true)
elseif v.foot then label(v.foot,if v.earlier then 1000 else 866,831,if v.earlier then 400 else 534,muted,small,1)end
end

local function rail(x,y,h,n,start,total)
if not total or total<=n then return end
local thumb=math.max(28,h*n/total)
rect(x-1,y+(h-thumb)*(start-1)/(total-n),5,thumb,muted,3,.65)
end
local function listRow(i,selected,y,w,h,inactive)
local active=selected==i
onBlue=active and not v.tabs and not inactive
if active then
rect(40,y,w,h,if onBlue then focusBlue else tile,13)
elseif i+1~=selected then rect(59,y+h+2,w-33,1,muted,0,.22)end
return active
end
local function pages(x,w,n)
local unit=if v.ops then "sites" elseif v.people then(if n==1 then "person" else "people")else(if n==1 then "story" else "stories")
label(if n==v.total then n.." "..unit else v.first.." - "..(v.first+n-1).." of "..v.total,x,147,w,muted,small,1)
end
local function terrain(_,x,y,w,h,opacity)
if not ui.draw_image then return v.fog~=nil end
local runs=v.fog and personnel.paintMap.runs(v.fog)
local ox,oy=left+x*scale,top+y*scale
local sx,sy=w*scale/304,h*scale/380
local file="InPerpetuityWalls/terrain.png"
if not runs or(#runs==1 and runs[1][3]==304 and runs[1][4]==380)then
ui.draw_image(file,ox,oy,w*scale,h*scale,1,1,1,opacity)
elseif ui.push_clip_rect and ui.pop_clip_rect then
for _,r in ipairs(runs)do
ui.push_clip_rect(ox+r[1]*sx,oy+r[2]*sy,r[3]*sx,r[4]*sy)
ui.draw_image(file,ox,oy,w*scale,h*scale,1,1,1,opacity)
ui.pop_clip_rect()
end
end
return true
end
local function locator(x,y,w,h,z)
return sites.locator(rect,line,label,face,muted,x,y,w,h,z,terrain)
end
if v.order then return components.orders.draw(v.order,rect,line,dot,label,paragraph,face,headingFit,colors,locator,ink,white,muted,body,rule,mint,gold,red)end
if v.legend then return content.mapKey(v.legend,rect,dot,line,label,face,colors,night,white,body,muted,rule,badge)end
if v.atlas or v.ops then return atlas(v,rect,dot,line,label,face,heading,colors,landBands,coastline,shore,landColor,night,rule,white,muted,pink,badge,paragraph,width,rail,listRow,signalColor,mint,gold,body,locator,terrain)end
if v.naming then return crewname(v.naming,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,pink,mint,lilac)end
if v.team then return crewpanel(v.team,rect,dot,line,label,paragraph,face,heading,colors,night,rule,white,muted,pink,mint,lilac,rail,listRow,width,v.tabs,locator)end
if v.inbox then
local function drawContact()
local px,py,step=math.round(left+523*scale),math.round(top+128*scale),64*scale/80
if sprite~=false and ui.canvas_draw and ui.canvas_update and ui.canvas_destroy and ui.canvas_create then
local ok,shown=pcall(contactImage,ui,px,py,64*scale)
if ok and shown then return end
Display.release(ui)
sprite=false
end
if avatarScale~=step then
table.clear(avatar)
for _,s in ipairs(portrait)do
local dx=math.sqrt(1600-(s[2]+.5-40)^2)
local x,y=math.round(math.max(40-dx,s[1])*step),math.round(s[2]*step)
local w,h=math.round(math.min(40+dx,s[3])*step)-x,math.round((s[2]+1)*step)-y
if w>0 and h>0 then table.insert(avatar,{x,y,w,h,s[4],s[5],s[6]})end
end
avatarScale=step
end
for _,s in ipairs(avatar)do ui.draw_rect(px+s[1],py+s[2],s[3],s[4],s[5],s[6],s[7],1,0)end
end
return inbox(v,portrait,rect,dot,line,label,paragraph,face,width,rail,listRow,
white,body,muted,ink,panel,tile,rule,focusBlue,pink,mint,gold,red,scale,drawContact)
end
local function affiliation(p)
return if p.role=="Police officer" then p.role else p.group.."    /    "..p.role
end
local function condition(t)
return if t=="Dead" or t=="Dying" then red elseif t=="Wounded" or t=="Incapacitated" then gold else mint
end
local function health(p)
return if p.status=="Dead" then "Dead" else(p.report and p.report.outcome)or p.status
end
local function hitCaption(item)
if item.caption then return(if item.equipped then "Equipped   /   " else "Weapon   /   ")..item.caption end
return nil
end
local function lastSeen(p,x,y,w)
local state=health(p)
headingFit(state,x,y,w*.48,condition(state),31)
local age="Last seen  /  "..p.age
label(if width(age,face(20))>w*.52 then p.age else age,x+w*.48,y+7,w*.52,muted,face(20),1)
label(p.where,x,y+37,w,body,small)
end
local function contact(p,x,y)
if v.studio and v.likeness and v.likeness.uid==p.uid and
v.studio.draw(v.likeness,left+(x-32)*scale,top+(y-42)*scale,64*scale,84*scale)then return end
dot(x,y,35,tile)
local c=colors[p.owner]or muted
rect(x-35,y-35,70,70,c,35,.23)
if p.owner=="Animal" then
for _,a in ipairs({-1.1,-.36,.36,1.1})do dot(x+20*math.sin(a),y-17*math.cos(a),5,white)end
rect(x-13,y+2,26,18,white,9)
else
local first=p.name:match("^.[\128-\191]*")or ""
local last=p.name:match("%s(.[\128-\191]*)%S*$")or ""
label((first..last):upper(),x-33,y-16,66,white,strong,.5)
end
end
if v.inspect then
local p=v.inspect
local r=p.report or{}
local state=health(p)
local tint=condition(state)
local frames=r.frames
local multi=frames and#frames>1
local hit=if frames then frames[v.frame]or r else r
local total=r.hitCount or(frames and#frames)or 0
local topHit=total-(r.offset or 0)
local offset=if multi then 278 else 0
if multi then
label("Hit history",45,143,175,white,face(26,true))
label((topHit+1-v.frame).." / "..total,219,146,73,body,small,1)
local slot=260/#frames
for i=1,#frames do rect(40+(i-1)*slot,186,slot-4,4,if i==v.frame then pink else rule)end
for i,item in ipairs(frames)do
local top=207+(i-1)*96
local on=i==v.frame
local active=on and v.selectHit
if on then rect(40,top,260,88,if active then focusBlue else tile,12)else line(99,top+91,299,top+91,rule)end
label(tostring(topHit+1-i),55,top+27,32,if active then white elseif on then pink else muted,strong,.5)
label(item.part or "Unknown",99,top+15,194,if on then white else body,face(21,true))
label(if i==1 then(if topHit==total then "Latest" else "Earlier hit")elseif frames[1].t==item.t then "Same second" else(frames[1].t-item.t).."s earlier",99,top+48,191,if active then white else muted,face(20))
end
end
local mode,direction,located,estimated=Figure.draw(line,dot,rect,41+offset,139,782-offset,575,hit,Figure.subject(p),state=="Dead",angle or .38,v.zoom)
label(mode or "Pose unavailable",45+offset,730,356,muted,small)
label(string.format("%.2fx",v.zoom),692,729,130,white,face(22,true),1)
label("Encounter journal",873,141,359,muted,face(22,true))
label("#"..p.uid,1234,145,154,muted,small,1)
headingFit(p.name,873,176,515,white,43)
label(affiliation(p),873,227,515,colors[p.owner]or body,small)
line(873,267,1388,267,rule)
lastSeen(p,873,277,515)
line(873,357,1388,357,rule)
local which=if multi then "Hit "..(topHit+1-v.frame).." of "..total else "Hit"
label(if hit.region then which.."    /    "..(hit.part or hit.region)elseif r.outcome then "Impact location unknown" else "No injury recorded",873,373,515,if hit.region then white else muted,if hit.region then strong else small)
local caption=hitCaption(hit)
if caption then label(caption,873,411,515,body,face(21))end
if hit.injury then
label(if hit.path then "Simulated path" else "Estimated injury",873,457,280,muted,face(22,true))
if hit.severity then
label(({"Minor","Moderate","Severe","Critical"})[hit.severity],1176,456,210,if hit.severity==4 then red elseif hit.severity==3 then gold else body,face(22,true),1)
end
paragraph(hit.path or hit.injury,873,488,515,white,face(24,true),26,2)
end
if direction then
for i=0,4 do line(873+i*10,562,879+i*10,562,tint,2.5)end
label(if estimated then "Estimated point and direction" else "Estimated direction",940,549,433,muted,face(21))
elseif hit.region then
label(if located then "Direction unavailable" else "Region only   /   No exact impact point",873,549,515,muted,face(21))
end
local y=if hit.region then 608 elseif caption then 478 else 447
local lines=math.floor((758-y-36)/24)
line(873,y-16,1388,y-16,rule)
if r.answer and r.answer~="Refused to talk" then
label("Questioning",873,y,512,muted,face(22,true))
y+=35
for tip in r.answer:gmatch("[^\n]+")do
y=paragraph(tip,873,y,515,body,face(18),19,2)+2
end
elseif p.life then
label("John Dog's file",873,y,512,white,face(24,true))
paragraph(p.life..(if p.sighting then "  "..p.sighting.text else ""),873,y+34,512,body,face(21),24,lines)
elseif p.sighting then
label("Visual identification",873,y,512,white,face(24,true))
paragraph(p.sighting.where..". "..p.sighting.text,873,y+34,512,body,small,27,3)
else
if v.selectHit then
label("Select a hit to rotate and zoom.",873,661,515,body,normal)
elseif multi then
label("Back returns to hit history.",873,661,515,body,normal)
end
end
return
end
if v.news then
local stories=v.news
label("Leonida News",50,137,299,white,heading(32))
local p=stories[v.history]
if not p then label("No activity yet",711,410,675,white,big,.5)return end
pages(337,293,#stories)
rail(657,194,569,#stories,v.first,v.total)
for i,r in ipairs(stories)do
local y=193+(i-1)*96
listRow(i,v.history,y,594,91)
local title=r.headline or r.place or r.who
local span=width(title,face(24,true))
local single=span<=552
local top=y+(if single then 14 else 6)
label(r.topic or r.who,61,top,411,signalColor[r.signal]or muted,face(20,true))
label(r.age,479,top,134,muted,face(20),1)
paragraph(title,61,top+(if single then 30 else 26),552,white,face(if span>925 then 20 elseif single then 24 else 22,true),25,2)
end
onBlue=false
local title=p.headline or p.place or p.who
local x=717
if p.signal then badge(p.signal,733,155,16)x=760 end
label(p.topic or p.who,x,140,476,signalColor[p.signal]or pink,face(24,true))
label(p.age,1243,141,143,muted,small,1)
local long=width(title,heading(42))>1200
local y=paragraph(title,715,178,672,white,if long then big else heading(42),if long then 43 else 49,3)+14
if p.place and not title:find(p.place,1,true)then
label(p.place,717,y,669,lilac,face(22,true))
y+=35
end
line(717,y,1386,y,rule)
y+=18
local bottom=if v.earlier then 660 else 765
local q=v.newsScroll or{}
local code=Locale and Locale.code
if not q.lines or q.copy~=p.body or q.context~=p.context or q.scale~=scale or q.size~=small or q.code~=code then
local lines={}
local function wrap(copy,context)
if not copy or copy=="" then return end
local part=""
for gap,word in translate(copy):gmatch("(%s*)(%S+)")do
local t=if part=="" then word else part.." "..word
if part~="" and(gap:find("\n",1,true)or width(t,small,true)>648)then
table.insert(lines,{part,context})
part=word
else part=t end
end
if part~="" then table.insert(lines,{part,context})end
end
wrap(p.body,false)
wrap(p.context,true)
q.lines=lines q.copy=p.body q.context=p.context q.scale=scale q.size=small q.code=code
end
local count=math.max(1,math.floor((bottom-y)/29))
q.max=math.max(0,#q.lines-count)
q.line=math.clamp(q.line or 0,0,q.max)
rail(1387,y,bottom-y,count,q.line+1,#q.lines)
for i=q.line+1,math.min(q.line+count,#q.lines)do
local entry=q.lines[i]
label(entry[1],717,y,648,if entry[2]then muted else white,small,0,true)
y+=29
end
if v.earlier then
local topY=math.min(y+23,664)
rect(708,topY,684,108,panel,15)
label("Earlier report",730,topY+12,599,pink,face(20,true))
paragraph(v.earlier,730,topY+41,608,white,face(22,true),25,2)
line(1356,topY+46,1364,topY+54,pink,2)line(1364,topY+54,1356,topY+62,pink,2)
end
return
end
if v.people then
local items,sel=v.people,v.selected
label("People",50,140,299,white,section)
if v.linkedHeadline then
label("From News",710,141,654,pink,face(23,true))
local by=paragraph(v.linkedHeadline,57,316,557,white,strong,33,3)
paragraph(v.linkedBody,57,by+20,557,body,small,28,math.max(1,math.floor((749-by)/28)))
else
local x,from,to=707,707,707
local previous=v.filterFrom or v.filter or 1
local cursor=v.filterCursor or v.filter or 1
rect(707,130,681,51,panel,12)
for i,name in ipairs(categories)do
local w=categoryWidths[i]
local selected=i==v.filter
local focused=i==v.filterCursor
if i==previous then from=x end
if i==cursor then to=x end
if focused then rect(x,131,w,49,focusBlue,11)
elseif selected then rect(x+2,132,w-4,47,tile,10)end
label(name,x,142,w,if focused or selected then white else body,face(20,true),.5)
x+=w+7
end
local p=1-(1-(v.filterSlide or 1))^3
local oldSpan=categoryWidths[previous]
rect(from+(to-from)*p+12,178,oldSpan+(categoryWidths[cursor]-oldSpan)*p-24,3,pink,1)
if v.tabs then
elseif v.filterCursor then
label("Up    Tabs        Down    Results",984,729,401,body,small,1)
elseif not(find and find.col)then
label("Left / Right    Categories",984,729,401,body,small,1)
elseif not find.choices then
label("Up    Categories        Down    Results",984,729,401,body,small,1)
end
end
local choices=find and find.choices
if find then
local x=40
for i,w in ipairs({158,242,178})do
local focused=find.col==i
local enabled=i==1 or find.enabled
local tone=if focused then white elseif not enabled then muted elseif i==2 then colors[find.color]or pink else pink
if focused then rect(x,187,w,45,focusBlue,10)else line(x,232,x+w,232,rule)end
label(find.labels[i],x+14,198,w-49,tone,face(20,true))
if enabled then
local d=if focused and choices then -3 else 3
local cx=x+w-21
line(cx-7,210-d,cx,210+d,tone,2.5)
line(cx,210+d,cx+7,210-d,tone,2.5)
end
x+=w+8
end
if choices then
rect(40,241,594,#choices*47+8,panel)
for i,s in ipairs(choices)do
local y=245+(i-1)*47
local on=i==find.choice
if on then
rect(44,y,586,46,focusBlue,9)
end
label(s,66,y+10,502,if on then white else body,face(22,true))
if i==find.committed then
local c=if on then white else pink
line(590,y+22,597,y+29,c,3)line(597,y+29,612,y+14,c,3)
end
end
end
end
if find and(#items==0 or find.loading)then
if not find.loading then label("0 results",337,147,293,muted,small,1)end
label(if find.loading then "Sorting..." elseif find.active then "No matches" elseif v.filter==6 then "No active rivals" else "No encounters here yet",710,405,672,white,big,.5)
if v.filter==6 and not find.active and not find.loading then
label("A rival must beat you once or survive two fights with you.",708,465,678,muted,small,.5)
elseif find.active and not find.loading then
label("Try a different family or rank.",710,466,672,muted,normal,.5)
end
return
elseif#items==0 then
label("No encounters here yet",150,410,1140,white,big,.5)
return
end
pages(if v.live then 426 else 337,if v.live then 204 else 293,#items)
if v.live then label("Hold "..confirm.." for live view",175,147,244,gold,face(18,true))end
if not choices then rail(657,if find then 244 else 200,if find then 516 else 551,#items,v.first,v.total)end
for i,r in ipairs(items)do
if choices then break end
local y=if find then 244+(i-1)*87 else 198+(i-1)*94
local active=listRow(i,sel,y,594,if find then 81 else 86,v.filterCursor or(find and find.col))
if find then y-=4 end
label(r.name,66,y+10,if find then 383 else 448,if active then white else body,if width(r.name,strong)>383 then face(20,true)else strong)
label(r.age,if find then 455 else 518,y+14,if find then 154 else 91,muted,face(20),1)
local police=r.role=="Police officer"
local who=if police then r.role elseif colors[r.owner]then r.group.."  /  "..r.role else r.group
label(who,66,y+49,350,if police then{.53,.78,1}else colors[r.owner]or muted,if width(who,small)>350 then face(20)else small)
local state=health(r)
label(state,427,y+49,181,condition(state),face(20,true),1)
end
onBlue=false
local p=items[sel]
do
local tone=colors[p.owner]or body
local m=v.memory
if v.formerGang or v.vehicle or v.circumstances or(v.contactCount or 0)>0 then m=m or{}end
contact(p,743,233)
headingFit(p.name,795,195,592,white,43)
label(affiliation(p),796,246,387,tone,small)
label("Journal ID   #"..p.uid,1189,248,199,muted,face(20),1)
local notes,rows={},0
if v.memoryAt then
for i,item in ipairs(v.memories)do
table.insert(notes,{v.eventAges[i],item.text,2})
rows+=2
end
elseif m then
local function note(title,text)
if not text then return end
local lines=if width(text,face(20))>513 then 2 else 1
rows+=lines
table.insert(notes,{title,text,lines})
end
note("Lead",m.lead)
note("Finances",v.circumstances)
if v.vehicle then note("Vehicle",v.vehicle.kind.." · "..v.vehicle.label)end
if v.memories and v.memories[1]and(v.contactCount>3 or not m.first)then
note(v.contactCount.." events",v.memories[1].text)
end
note("First meeting",m.first)
note("Former gang",v.formerGang)
note("Turning point",m.change or m.turn)
if m.read then note(m.read.tag,m.read.cue)
elseif m.arc and m.arc~=m.trait then note("Personality",m.arc)else note("Latest",m.latest)end
local hint=if p.owner=="Crew" then Team.management[m.trait]else questioning[m.trait]
if hint then note("Trait",m.trait.."   /   "..hint)end
note(if m.rival then "Rival" else "Relationship",m.detail or m.bond)
if p.owner=="Crew" and m.trust then note("Trust",m.trust.." / 5")end
note("Nickname",m.earned)
end
for k=#notes,1,-1 do
if rows<=9 then break end
if notes[k][3]==2 then rows-=1 notes[k][3]=1 end
end
local r=p.report or{}
local beside=not v.memoryAt and rows>0 and#notes<=3 and not(p.life or p.sighting or r.outcome or r.region or r.answer or r.joined or r.personal)
local step=math.min(32,math.floor(200/math.max(1,rows)))
local bottom=if rows==0 or beside then 710 else 702-rows*step
local y=bottom+13
if rows>0 and not beside then
line(707,bottom,1388,bottom,rule)
for _,note in ipairs(notes)do
label(note[1],710,y,155,muted,face(18,true))
paragraph(note[2],872,y,515,body,face(20),step,note[3])
y+=step*note[3]
end
end
local state=health(p)
line(707,284,1387,284,rule)
local mode=Figure.draw(line,dot,rect,707,301,244,bottom-316,r,Figure.subject(p),state=="Dead",angle or .38,1)
local x=975
lastSeen(p,x,301,412)
line(x,379,1387,379,rule)
y=393
local spacing=math.min(30,math.floor((bottom-y-5)/5))
local function detail(t,c)
if t then label(t,x,y,412,c or body,face(20))y+=spacing end
end
if r.region then
local hits=if r.frames and#r.frames>1 then#r.frames.." hits" else "Hit"
detail(hits.."    /    "..(r.part or r.region),if state=="Dead" then red else gold)
elseif r.outcome then detail("Impact location unknown",muted)
elseif not p.life and not p.sighting then detail("No injury recorded",muted)end
detail(hitCaption(r),white)
if r.personal and p.status~="Dead" then detail(if p.waiting then "Outcome pending" else "Remembers you",gold)end
if r.joined then detail("Recruited by "..r.joined,tone)end
if r.answer then
local tips=string.split(r.answer,"\n")
detail(if#tips>1 then#tips.." answers   /   Inspect for details" else tips[1],body)
end
if beside then
for _,note in ipairs(notes)do
line(x,y+7,1387,y+7,rule)
label(note[1],x,y+17,412,muted,face(20))
y=paragraph(note[2],x,y+44,412,white,small,25,2)+3
end
elseif(p.life or p.sighting)and y+80<=bottom then
label(if p.life then "John Dog's file" else "Visual identification",x,y,412,white,face(24,true))
paragraph(p.life or p.sighting.text,x,y+32,412,body,face(21),24,math.floor((bottom-y-32)/24))
end
label(mode or "Pose unavailable",710,729,273,muted,small)
if v.memoryAt then label((if v.motorLog then "Vehicles  " else "History  ")..(v.memoryAt+1).."–"..(v.memoryAt+#notes).." of "..v.contactCount,982,729,405,mint,small,1)end
end
return
end

if v.settings then
local s,k=v.settings,v.selected
local groups=v.featureGroups or{[1]="Gameplay and display",[9]="Alerts and contracts",[14]="System",[18]="Campaign"}
local order=not v.featureGroups and Display.optionOrder
local cursor=if order then table.find(order,k)else k
local switches=Display.switches or{}
Display.switches=switches
local y=115
local group,selectedGroup
local limit=15
local first=math.clamp(cursor-7,1,math.max(1,#s-limit+1))
local last=math.min(#s,first+limit-1)
rail(792,133,620,limit,first,#s)
for row=1,last do
local i=if order then order[row]else row
local opt=s[i]
group=groups[i]or group
if row<first or not opt then continue end
if row==first or groups[i]then
label(group,57,y+4,370,muted,face(20,true))
if not v.featureGroups and row==first then
label(v.slot,461,y+4,194,muted,face(19),1)
label("v"..v.installed,662,y+4,98,muted,face(19),1)
end
y+=30
end
local danger=not v.featureGroups and i==22
if i==k then selectedGroup=group listRow(i,k,y,738,34)
elseif not groups[i]and row~=cursor+1 then line(58,y-2,760,y-2,rule)end
label(opt[1],58,y+5,363,if danger then red elseif v.featureGroups and opt[4]then muted else white,face(24,i==k))
local value=opt[2]
if(v.featureGroups or i>=9)and(value=="On" or value=="Off")then
local target=if value=="On" then 1 else 0
local channel=if v.sandbox then -100-i elseif v.featureGroups then -i else i
local p=if onBlue then target+((switches[channel]or target)-target)*.68 else target
switches[channel]=p
rect(708,y+4,52,26,{.29-.1*p,.3+.49*p,.33+.05*p},13)
dot(721+26*p,y+17,10,white)
elseif i==1 or i==15 or i==29 then
local ink=if i==k then white else muted
line(748,y+12,754,y+18,ink,2)
line(754,y+18,748,y+24,ink,2)
else
local editing=i==k and v.editing
label(if editing then "<   "..value.."   >" else value,420,y+6,340,if danger then red else body,small,1)
end
onBlue=false
y+=36
end
local opt=s[k]
label(selectedGroup,853,140,530,pink,face(20,true))
label(opt[1],852,175,536,white,if width(opt[1],big)>536 then strong else big)
if v.optionError or v.radioError then
paragraph("Could not save. Try again.",853,231,534,red,small,29,2)
return
end
local nextY=paragraph(opt[3],853,231,534,if v.update and v.update.state=="Update available" then gold else body,small,29,7)
if v.update then
local u=v.update
line(853,nextY+16,1387,nextY+16,rule)
label("Installed",853,nextY+36,196,muted,small)
label(v.installed.." Alpha",1050,nextY+36,337,white,small,1)
label("Latest release",853,nextY+75,196,muted,small)
label(u.latest or "Unknown",1050,nextY+75,337,if u.latest then mint else muted,small,1)
if u.notes then
label("Release notes",853,nextY+141,534,pink,face(24,true))
paragraph(u.notes,853,nextY+185,534,body,small,29,math.max(1,math.floor((765-nextY-185)/29)))
end
return
end
if v.featureGroups then
line(853,nextY+16,1387,nextY+16,rule)
label(opt[2],853,nextY+38,530,if opt[2]=="On" then mint else muted,face(28,true))
paragraph(v.featureNote or "Saved separately for each Story Mode slot.",853,nextY+92,531,if v.featureNote then gold else muted,small,29,4)
return
end
if k==1 then
line(853,nextY+16,1387,nextY+16,rule)
label("Contracts only",853,nextY+41,530,mint,face(25,true))
paragraph("Play John Dog's jobs without running territory, gang wars or street encounters. Switch back to restore your choices.",853,nextY+86,531,body,small,29,5)
return
end
if k>=18 then
line(853,nextY+16,1387,nextY+16,rule)
if v.choices and v.index then
local start=math.clamp(v.index-2,1,math.max(1,#v.choices-4))
for i=start,math.min(start+4,#v.choices)do
local y=nextY+34+50*(i-start)
if v.index==i then rect(846,y,547,46,if v.editing then focusBlue else panel,12)end
label(v.choices[i],868,y+9,498,if v.index==i then white else body,face(22,i==v.index),0,k==18)
end
rail(1401,nextY+34,246,5,start,#v.choices)
if v.problem then paragraph(v.problem,853,nextY+297,534,red,face(20),24,2)end
elseif k==22 then
label("Campaign",853,nextY+33,230,muted,small)
label(v.slot,1089,nextY+33,297,white,small,1)
else
label(opt[2],853,nextY+37,534,if opt[2]=="Off" then muted else mint,face(27,true))
end
return
end
if k==15 or k==17 then return end
if k==16 then
line(853,nextY+16,1387,nextY+16,rule)
if v.binding then
label("Press a key",853,nextY+41,531,gold,strong)
label("Esc to cancel",853,nextY+94,531,body,small)
elseif v.bindError then label("Could not save. Try again.",853,nextY+41,531,red,small)
else
label("Current key",853,nextY+41,230,muted,small)
label(v.activeKey,1089,nextY+41,297,white,small,1)
end
return
end
top+=math.min(0,nextY+33-461)*scale
label("Preview",853,461,228,white,face(22,true))
local valueColor=if opt[2]=="On" then mint elseif opt[2]=="Off" then muted else pink
label(opt[2],1077,458,310,valueColor,face(24,true),1)
line(853,498,1387,498,rule)
local x=1120
if k>=3 and k<=8 then
rect(853,520,534,165,panel,17)
if s[3][2]=="Off" and k<=6 then
label("Floating names are off",854,603,532,muted,small,.5)
else
local who=s[4][2]
local all=who=="Everyone nearby"
local target=who=="Contract targets"
if k==8 then
for _,d in ipairs({-1,1})do line(x+188*d,650,x+235*d,650,muted,2)end
end
alpha=v.opacity or 1
local size=(v.nameSize or 100)/100
local py=594-(v.nameHeight or 0)
local tint=if all then white else colors.S4S
label(if all then "Maya Cruz" else "Noel Pierre",856,py,528,tint,face(23*size,true),.5)
label(if all then "Civilian / Met" elseif target then "Under escort" else "San4San / Captain",
856,py+29*size,528,body,face(20*size),.5)
label(if all then "Likes you" else "Hates you",856,py+53*size,528,if all then mint else red,face(19*size),.5)
alpha=1
end
if k>=5 then
local n=if v.range and v.index then(v.index-1)/math.max(1,#v.range-1)else 0
rect(874,707,492,7,rule,4)
rect(874,707,492*n,7,pink,4)
dot(874+492*n,711,12,white)
local unit=if k==6 then " m" elseif k==8 then "" else "%"
if v.range then
label(v.range[1]..unit,865,734,115,muted,face(18))
label(v.range[#v.range]..unit,1262,734,115,muted,face(18),1)
end
end
elseif k==2 or k==12 or opt[1]=="Contract sites" then
rect(853,522,534,211,panel,17)
for _,d in ipairs({-174,-75,35,151})do line(x+d,526,x+d+44,729,rule,8)end
line(857,652,1383,573,rule,11)
line(857,725,1383,646,rule,7)
if k~=12 then
content.emblems.mask(955,660,19,{.32,.87,1},night,rect,dot,line)
if k==2 then badge("Planned",x,610,20)end
if opt[2]:find("^All")then
content.emblems.draw("M7",1034,569,19,colors.M7,rect,dot,line)
content.emblems.draw("Crew",1280,650,19,mint,rect,dot,line)
end
elseif opt[2]=="On" then
content.emblems.target(x,628,27,white,rect,dot,line)
else
rect(x-83,545,166,166,gold,83,.34)
dot(x,628,19,gold)
label("?",x-18,613,36,night,face(28,true),.5)
end
else
local sample=({
[10]={"BuckMe","Last credit   +$120"},[11]={"Search area","Look for the person in the letter."},
[14]={"Menu open","New message from John Dog","Promotion, loss or revenge"},
[13]={"Nova Auto Junkyard","GTA tasks 3   /   Regroup no","Defenders 8   /   Reassigned 0   /   Raiders 0"}})[k]
if opt[2]=="Off" then label("Hidden during play",854,556,532,muted,small,.5)
elseif k==9 then
left+=925*scale top+=522*scale
sites.draw({id="M7",owner="M7",title="Nova Auto Junkyard",action="Alerted",status="Leader active",remaining=8},
face,width,rect,dot,line,label,content.emblems,colors,night,white,body,mint,red,gold)
else
rect(853,522,534,40+32*#sample,panel,18)
for i,text in ipairs(sample)do
label(text,875,540+32*(i-1),490,if i==1 then white else body,face(if i==1 then 23 else 20,i==1))
end
end
end
return
end
if v.tree then
return familyview(v,rect,line,dot,label,paragraph,headingFit,face,width,badge,colors,ink,panel,rule,white,body,muted,
focusBlue,mint,red,gold,pink,lilac,officerPerk,Team.management,locator)
end
label(v.kicker,55,162,1300,mint,normal)
label(v.title,55,216,1312,white,big)
local y=304
for i,s in ipairs(v.lines or{})do
local active=not v.tabs and i==v.history
rect(50,y,1338,72,if active then tile elseif i%2==1 then panel else ink,0)
paragraph(s,71,y+12,1290,body,normal,28,2)
y+=78
end
end

return Display
end
end)()

local Display=ClassicView(personnel,components,content,shared,Locale)

local ClassicInput=(function()
local M={}
function M.open(ui)
ui.sandbox=nil ui.classic=true ui.open=true ui.canvas=nil ui.explore=nil
ui.tab=1 ui.tabs=true ui.ops=1 ui.option=1 ui.person=1 ui.feed=1
ui.mail=1 ui.choice=0 ui.angle=.38 ui.fam=nil
ui.chronicle=nil ui.memoryAt=nil ui.motorLog=nil
ui.slide=1 ui.filterSlide=1 ui.wallTime=ui.wallTime or 0 ui.changed=true
end

local function focusTab(ui,id,w,S,C,journal)
personnel.wallOptions.cancel(ui)
ui.restartError=nil ui.features=nil ui.sandbox=nil
ui.raidOrder=nil ui.team=nil ui.naming=nil ui.atlas=nil ui.legend=nil ui.siteAction=nil
ui.inspect=nil ui.selectHit=nil ui.peekAt=nil ui.angle=.38
ui.findCol=nil ui.pick=nil ui.filterCursor=nil ui.filterFrom=nil ui.filterSlide=1
if journal then journal.search=nil end
ui.ops=1 ui.timeline=nil ui.returnStory=nil ui.sorted=nil ui.routeWarning=nil ui.pane=nil ui.scroll=nil
ui.newsLink=nil ui.newsAction=nil ui.newsScroll=nil
ui.chronicle=nil ui.memoryAt=nil ui.motorLog=nil
ui.tab=id ui.cancel=nil ui.branch=nil ui.fam=nil ui.owner=C.player ui.treeFocus=nil ui.familySite=nil
ui.secondary=false ui.tabs=true ui.choice=0 ui.mail=1 ui.changed=true
if id==3 then ui.team=Team.open(w,S,C,journal)end
end
local function enterTab(ui,w,fromDown)
ui.tabs=false
if ui.tab==1 then
ui.pane=if fromDown and Mail.rows(w)>0 then "list" else nil
ui.choice=0 ui.cancel=nil
elseif ui.tab==4 then ui.atlas="owners"
end
end
local function cycleTab(ui,delta,w,S,C,journal)
local index=table.find(Display.order,ui.tab)or 1
ui.previous=ui.tab ui.slide=0
focusTab(ui,Display.order[(index-1+delta)%#Display.order+1],w,S,C,journal)
end
function M.select(ui,tab,w,S,C,journal)
if not table.find(Display.order,tab)then return end
focusTab(ui,tab,w,S,C,journal)
enterTab(ui,w)
if tab==7 then ui.option=23 end
end

local function upgradeInput(t,w,S,C,rt,dy,enter,save)
if dy~=0 then
t.upgradeConfirm=nil t.msg=nil
if dy<0 and t.upgradeAt==1 then t.cursor=7
else t.upgradeAt=math.clamp(t.upgradeAt+dy,1,3)end
elseif enter then
local upgrades=S.crew.upgrades
if t.upgradeConfirm then
t.good,t.msg=upgrades.purchase(w,S,C,rt,t.upgradeConfirm,save)
t.upgradeConfirm=nil
else
local q=upgrades.quote(w,C,t.upgradeAt)
t.good=false t.msg=upgrades.lock(w,rt)
if t.msg then return end
if not q.item then t.msg="Already fully upgraded."
elseif q.item.price>q.balance then
t.msg="Short by $"..(q.item.price-q.balance)..". Add to reserves in Funds."
else
t.upgradeConfirm=q
t.msg="Spend $"..q.item.price.." of $"..q.balance.." in reserves for "..q.item.name.."?"
end
end
end
end
local function markMember(t)
if t.cursor or t.posting or(t.tab~=1 and t.tab~=2)then return end
local r=t.rows[t.at]
if not r or r.localStaff or r.status or r.id==t.active or r.id==t.second then return end
t.confirm=nil t.msg=nil
t.pick=t.pick or{}
local k=table.find(t.pick,r.id)
if k then table.remove(t.pick,k)else table.insert(t.pick,r.id)end
if#t.pick==0 then t.pick=nil end
end
local function nextMarked(t)
while t.pick and t.pick[1]do
for i,r in ipairs(t.rows)do
if r.id==t.pick[1]and not r.localStaff and not r.status and r.id~=t.active and r.id~=t.second then
t.at=i t.confirm=nil
return
end
end
table.remove(t.pick,1)
end
t.pick=nil
end
local function crewInput(ui,w,S,C,journal,rt,dx,dy,enter,padInput,save,crewLabel)
local t=ui.team
ui.routeWarning=nil
local opening=t.cursor and(enter or(dy>0 and dx==0))
if opening then padInput.gate()end
if t.tab==5 and not t.cursor and(dx==0 or t.funds or t.statement)then
t.wallTime=ui.wallTime
components.funds.input(t,w,S,C,rt,dy,enter or(t.statement and dx~=0),save)
elseif dx~=0 and not t.posting and not t.manage and(t.cursor or t.tab~=6)then
t.upgradeConfirm=nil t.confirm=nil t.msg=nil t.payoutReview=nil t.pick=nil
t.cursor=((t.cursor or t.tab)-1+dx)%8+1
if t.runs then t.runs.dump=nil end
t.preview=nil
if t.cursor~=t.tab then
t.preview=if t.cursor>=7 then{tab=t.cursor}else Team.open(w,S,C,journal,t.cursor)
end
elseif opening and t.cursor==Team.naming then
ui.naming=personnel.crewName.open(C.groups[C.player].label)
elseif opening and t.cursor==7 then
ui.team={tab=7,upgradeAt=t.upgradeAt or 1}
elseif opening and t.cursor==8 then
ui.team={tab=8,runs=t.runs or{},at=1}
elseif t.tab==8 then
if opening then ui.team=t.preview
elseif not t.cursor and dy~=0 then
t.msg=nil t.runs.dump=nil
if t.at==1 and dy<0 then t.cursor=8
else t.at=math.clamp(t.at+dy,1,#S.runs.panel(w,t.runs,rt).rows)end
elseif not t.cursor and enter then
local a=w.runs and w.runs.active
t.good,t.msg=S.runs.choose(w,t.runs,rt,t.at,save)
if t.good and a~=w.runs.active then t.at=1 end
end
elseif t.tab==7 then
if opening then ui.team=t.preview
elseif not t.cursor then upgradeInput(t,w,S,C,rt,dy,enter,save)end
elseif t.cursor~=7 and t.cursor~=8 then
local tab=t.tab
if enter and t.posting then
local row=t.rows[t.at]
if row and row.key=="arm" and S.crew.upgrades.included(w,row.pick)then
t.confirm=nil t.good=false
t.msg="Already included. Select Crew issue."
return
end
end
local selected=t.rows and t.rows[t.at]
local marked=enter and t.pick and t.pick[1]and not t.cursor and not t.orders and not(selected and selected.status)
if marked and not t.posting then
local row=t.rows[t.at]
if not row or not table.find(t.pick,row.id)then nextMarked(t)return end
marked=row.id
elseif marked then marked=t.posting end
if Team.input(t,w,S,C,journal,dx,dy,enter or opening,save,crewLabel)then
save()
if marked and not t.posting and t.pick then
local k=table.find(t.pick,marked)
if k then table.remove(t.pick,k)end
if tab==1 and#t.pick>0 then
local more=Team.open(w,S,C,journal,1)
more.pick=t.pick
nextMarked(more)
if more.pick then ui.team=more else t.pick=nil end
else nextMarked(t)end
end
end
end
end
local function crewBack(ui)
local t=ui.team
ui.routeWarning=nil
if t.runs and t.runs.dump then t.runs.dump=nil t.msg=nil
elseif t.tab==8 and not t.cursor then t.cursor=8 t.msg=nil
elseif t.tab==8 and t.cursor==8 then t.cursor=nil ui.tabs=true
elseif t.upgradeConfirm then t.upgradeConfirm=nil t.msg=nil
elseif t.pick and not(t.posting or t.cursor or t.confirm)then t.pick=nil
elseif t.tab==7 and not t.cursor then t.cursor=7 t.msg=nil
elseif t.tab==7 and t.cursor==7 then t.cursor=nil ui.tabs=true
elseif t.posting and not t.confirm then
t.restore=t.posting
Team.back(t)
elseif not components.funds.back(t)and not Team.back(t)then
if t.operation then ui.team=nil ui.siteAction=4
else t.cursor=nil t.preview=nil ui.tabs=true end
end
end

local function visibleSites(w,S,id)
local land={}
for _,i in ipairs(S.command(w,id))do
if S.mapVisible(w,i)then table.insert(land,i)end
end
return land
end
local function mapInput(ui,w,S,C,journal,rt,dx,dy,enter,padInput,deps)
local operations,save,CREW=deps.operations,deps.save,C.player
local prior=operations[ui.ops]
deps.groupSites()
ui.ops=math.clamp(ui.ops or 1,1,math.max(1,#operations))
if not ui.fam and prior and operations[ui.ops]~=prior then
ui.team=nil ui.siteAction=nil ui.timeline=nil ui.atlas="owners"
return
end
local function track(site,id)
local b=site and w.bases[site]
if not b or b.owner~=id or not S.mapVisible(w,site)then return end
if id~="Vacant" and not b.head.due and not S.located(w,site)then
local old=w.seek
w.seek=if old==b.head.uid then nil else b.head.uid
if not save()then w.seek=old ui.routeWarning="Could not save. No change made." end
else
rt.pin=if rt.pin==site then nil else site
rt.leadPin=if rt.pin and S.informed(w,site)then{site=site,uid=b.head.uid}else nil
end
end
local function leaveFamily()
ui.branch=nil ui.fam=nil ui.treeFocus=nil ui.atlas="owners" ui.familySite=nil ui.routeWarning=nil
end
if ui.fam then
if ui.chronicle then
local d=rt.view and rt.view.tree and rt.view.tree.record
if enter then ui.chronicle=nil padInput.gate()
elseif d then Extended.lineage.move(ui.chronicle,d,dy,dx~=0)end
ui.changed=true
return
end
local id=S.teams[ui.fam]
local land=visibleSites(w,S,id)
if dx<0 and not ui.treeFocus and id~=CREW and table.find(land,ui.familySite)then
ui.raidOrder=components.orders.quote(w,S,C,ui.familySite)
padInput.gate()
else
components.siteView.familyInput(ui,w,S,C,rt,dx,dy,enter,function()track(ui.branch,id)end,leaveFamily,land)
end
return
end
if ui.atlas then
local a=if deps.currentAtlas then deps.currentAtlas()else S.city.overview(w,deps.known)
if ui.atlas=="sites" then
if#operations==0 then ui.atlas="owners" return end
if enter then ui.atlas=nil
elseif dx>0 then ui.atlas="owners"
elseif dy~=0 then ui.ops=(ui.ops-1+dy)%#operations+1 end
ui.owner=a.owners[operations[ui.ops]]
return
end
local id=ui.owner
local index=table.find(a.order,id)or 1
if dy<0 and index==1 then ui.atlas=nil ui.tabs=true
elseif dy~=0 then
local last=#a.order-(if a.counts.Vacant==0 then 1 else 0)
ui.owner=a.order[math.clamp(index+dy,1,last)]
elseif dx<0 or(enter and id=="Vacant")then
if#operations==0 then return end
if a.owners[operations[ui.ops]]~=id then
for k,i in ipairs(operations)do
if a.owners[i]==id then ui.ops=k break end
end
end
ui.owner=a.owners[operations[ui.ops]]
ui.atlas="sites"
if enter then ui.atlas=nil end
elseif enter or dx>0 then
ui.fam=table.find(S.teams,id)
if not ui.fam then return end
ui.branch=visibleSites(w,S,id)[1]ui.lastFamilySite=nil
ui.familySite=if a.owners[operations[ui.ops]]==id then operations[ui.ops]else nil
ui.routeWarning=nil
ui.treeFocus=false
ui.atlas=nil
end
return
end
if#operations==0 then ui.atlas="owners" ui.siteAction=nil ui.timeline=nil ui.team=nil return end
local site=operations[ui.ops]
local owned=w.bases[site].owner==CREW
if ui.team then
if not owned or site~=ui.team.manage then ui.team=nil ui.siteAction=nil
elseif Team.input(ui.team,w,S,C,journal,dx,dy,enter,save,deps.crewLabel)then
save()
ui.team=nil ui.siteAction=4
end
elseif ui.siteAction then
if enter then
ui.routeWarning=nil
if ui.siteAction==1 then rt.gpsSite=operations[ui.ops]
elseif ui.siteAction==2 then ui.timeline=true ui.past=0
elseif ui.siteAction==3 then track(site,w.bases[site].owner)
elseif ui.siteAction==4 then
if owned then ui.team=Team.forSite(w,S,C,journal,site)
else ui.raidOrder=components.orders.quote(w,S,C,site)end
end
ui.siteAction=nil
elseif dx<0 then ui.siteAction=nil
elseif dy~=0 then ui.siteAction=math.clamp(ui.siteAction+dy,1,if w.bases[site].owner=="Vacant" then 3 else 4)end
elseif dy<0 and ui.ops==1 and not ui.timeline then ui.atlas="sites" ui.owner=w.bases[site].owner ui.routeWarning=nil
elseif ui.timeline and dy~=0 and(ui.older or 0)>0 then ui.past=math.clamp((ui.past or 0)+dy,0,ui.older)
elseif dy~=0 then ui.ops=math.clamp(ui.ops+dy,1,#operations)ui.routeWarning=nil
elseif ui.timeline then
if enter then rt.gpsSite=operations[ui.ops]end
elseif enter or dx>0 then ui.siteAction=1 ui.routeWarning=nil padInput.gate()end
end

local function contracts(ui,w,S,padInput,dx,dy,enter,action,search)
local enabled=S.enabled
local count=Mail.rows(w)
local live=w.job and(w.job.active or enabled(w,"contracts"))and ui.mail==1 and S.live(w,w.job)
local pane=ui.pane or(if live then "actions" elseif count>0 then "text" else "tools")
local scroll=ui.scroll or{at=0,last=0}
local function focus(p)
ui.pane=p ui.choice=0 ui.cancel=nil
padInput.gate()
end
if pane=="actions" then
if not live then focus("list")
elseif dy<0 then
if scroll and scroll.last>0 then focus("text")
else ui.tabs=true padInput.gate()end
elseif dx<0 and ui.choice==0 then focus("list")
elseif dx~=0 then
local last=if w.job.active and w.job.hunt then 2 else 1
ui.choice=math.clamp(ui.choice+dx,0,last)ui.cancel=nil
elseif enter and ui.choice==1 and w.job.active and w.job.hunt then
local ok,reason=search.retry(w)
ui.retryJob=w.job ui.retryUntil=ui.wallTime+8
ui.retryNote=if ok then "Checking the ground for a new spot." else reason or "Waiting for a safe spot."
elseif enter then action(ui.choice==0)end
elseif pane=="list" then
if dy<0 and ui.mail==1 then ui.tabs=true
elseif dy>0 and ui.mail>=count then return
elseif dy~=0 then ui.mail+=dy ui.scroll=nil
elseif dx>0 or enter then focus(if live then "actions" else "text")end
elseif pane=="text" then
if enter and live then focus("actions")
elseif dx<0 then focus("list")
elseif dy<0 and scroll.at<=0 then ui.tabs=true
elseif dy>0 and scroll.at>=scroll.last then
if live then focus("actions")end
elseif dy~=0 then scroll.at=math.clamp(scroll.at+dy,0,scroll.last)end
else
if dy<0 then
if count==0 then ui.tabs=true else focus("list")end
elseif dx>0 and count>0 then focus(if live then "actions" else "text")end
end
end

local function peopleInput(ui,S,C,journal,rt,padInput,filters,dx,dy,enter)
if ui.memoryAt then
if enter then ui.memoryAt=nil
elseif dx~=0 and rt.view and rt.view.hasCars and rt.view.hasNotes then
ui.motorLog=not rt.view.motorLog ui.memoryAt=0 ui.changed=true
else ui.memoryAt=math.clamp(ui.memoryAt+dy+4*dx,0,math.max(0,(rt.view and rt.view.contactCount or 0)-4))end
elseif ui.inspect then
local frames=ui.inspect.report and ui.inspect.report.frames
if enter then
if frames and#frames>1 then ui.selectHit=not ui.selectHit ui.zoom=1
else ui.inspect=nil end
elseif ui.selectHit then
if dy~=0 then
if ui.inspect.report.hitCount and ui.inspect.report.hitCount>#frames then
Extended.records.hit(ui,journal,dy,Figure,components.injuries)
frames=ui.inspect.report.frames
else ui.frame=(ui.frame-1+dy)%#frames+1 end
ui.angle=Figure.openAngle(frames[ui.frame],Figure.subject(ui.inspect))
end
else
ui.angle=(ui.angle+dx*math.pi/12)%(2*math.pi)
ui.zoom=math.clamp(ui.zoom-dy*.25,1,3)
end
elseif ui.newsLink and not enter then return
elseif dx~=0 and(ui.filterCursor or not ui.findCol)then
ui.filterFrom=ui.filterCursor or ui.filter
ui.filterCursor=(ui.filterFrom-1+dx)%#filters+1 ui.filterSlide=0
elseif ui.filterCursor then
if enter or dy>0 then
local q=journal:preview(ui)
if ui.filter~=q.filter then ui.angle=.38 end
ui.filter,ui.person=q.filter,q.person
ui.order,ui.family,ui.rank=q.order,q.family,q.rank
ui.filterCursor=nil ui.findCol=nil
padInput.gate()
elseif dy<0 then
ui.filterFrom=ui.filterCursor ui.filterCursor=nil ui.filterSlide=0
ui.findCol=nil ui.tabs=true
padInput.gate()
end
elseif ui.findCol then
local col=ui.findCol
local controls=journal:filters(C,S.teams,ui)
local key=controls.field
if ui.pick then
if enter then
ui[key]=ui.pick ui.pick=nil ui.person=1 ui.angle=.38
elseif dy~=0 then ui.pick=(ui.pick-1+dy)%controls.size+1 end
elseif enter then ui.pick=ui[key]
elseif dy<0 then ui.filterCursor=ui.filter padInput.gate()
elseif dy>0 then ui.findCol=nil padInput.gate()
elseif dx~=0 then ui.findCol=math.clamp(col+dx,1,if controls.enabled then 3 else 1)end
elseif enter and rt.view and rt.view.people then
if rt.view.find and rt.view.find.loading then return end
local p=rt.view.people[rt.view.selected]
if p and(p.owner~="Animal" or Figure.supports(Figure.subject(p))or(p.report and p.report.pose))then
ui.inspect=table.clone(p)ui.peekAt=ui.wallTime
if p.report then
local pet=p.owner=="Animal" and(Figure.species(Figure.subject(p))or "Animal")
ui.inspect.report=components.injuries(p.report,pet)
end
ui.zoom=1 ui.frame=1
ui.angle=Figure.openAngle(p.report,Figure.subject(p))
ui.selectHit=p.report and p.report.frames and#p.report.frames>1 or false
end
elseif dy<0 and ui.person==1 then ui.findCol=1 padInput.gate()
elseif dy~=0 and not(journal.search and not journal.search.done)then
ui.person=math.clamp(ui.person+dy,1,math.max(1,ui.total or 0))ui.angle=.38
end
end

local function newsInput(ui,S,journal,rt,dx,dy,enter)
local news=rt.view
local scroll=ui.newsScroll
if scroll and dy~=0 and(scroll.max or 0)>0 then
local line=math.clamp(scroll.line+dy*3,0,scroll.max)
if line~=scroll.line then scroll.line=line return end
end
if dx~=0 and news and news.linkedStory and news.earlier then
ui.newsAction=dx>0
elseif enter and news and news.linkedStory and(not news.earlier or ui.newsAction)then
local story=news.linkedStory
if rt.stories[ui.feed]==story and journal:lookup(story.actor)then ui.newsLink=story end
elseif enter and rt.stories then
local link=S.city.related(rt.stories,ui.feed)
if link then
ui.returnStory=ui.returnStory or rt.stories[ui.feed]
ui.feed=link ui.newsAction=nil
end
elseif dy~=0 then
ui.returnStory=nil ui.newsAction=nil
ui.newsFromEnd=dy<0 and ui.feed>1
if dy<0 and ui.feed==1 then ui.tabs=true
else ui.feed=math.clamp(ui.feed+dy,1,math.max(1,ui.total or 0))end
end
end

local function gameplay(ui,w,S,C,rt,dy,enter,deps)
local enabled,CREW,cfg,save,map,flush,outside=S.enabled,C.player,deps.cfg,deps.save,deps.map,deps.flush,deps.outside
if dy~=0 then
ui.features=components.features.move(ui.features,dy)
ui.featureError=nil
elseif enter then
local sites=enabled(w,"sites")
local ok,reason=components.features.change(w,ui.features,cfg,save,CREW)
ui.featureError=reason
if not ok then return end
if not enabled(w,"questions")then rt.pendingAsk=nil rt.ask=nil end
if not enabled(w,"street")then
rt.street=nil w.event=nil
map.encounter(w,nil)
end
if sites~=enabled(w,"sites")then
if rt.scene then flush()end
outside.clear()rt.requestAt=nil
rt.pin=nil rt.leadPin=nil
map.resetSites()
end
rt.labelMode=nil rt.tags=nil rt.contact=nil
rt.notices=nil
end
end

local function back(ui,w,rt,operations)
if ui.tabs then ui.open=false
elseif ui.chronicle then ui.chronicle=nil
elseif ui.memoryAt then ui.memoryAt=nil
elseif ui.sandbox then ui.sandbox=nil ui.optionError=nil
elseif ui.features then ui.features=nil ui.featureError=nil
elseif ui.setting or ui.restartConfirm then personnel.wallOptions.cancel(ui)
elseif ui.inspect then
local frames=ui.inspect.report and ui.inspect.report.frames
if not ui.selectHit and frames and#frames>1 then ui.selectHit=true ui.zoom=1
else ui.inspect=nil ui.selectHit=nil ui.peekAt=nil end
elseif ui.newsLink then
ui.feed=table.find(rt.stories,ui.newsLink)or ui.feed
ui.newsLink=nil
elseif ui.returnStory then
ui.feed=table.find(rt.stories,ui.returnStory)or ui.feed
ui.returnStory=nil ui.newsAction=nil
elseif ui.team and not ui.tabs then crewBack(ui)
elseif ui.legend then ui.legend=nil
elseif ui.fam then
ui.branch=nil ui.fam=nil ui.treeFocus=nil ui.atlas="owners" ui.familySite=nil ui.routeWarning=nil
elseif ui.atlas=="sites" then ui.atlas="owners"
elseif ui.atlas then ui.atlas=nil ui.tabs=true
elseif ui.timeline then ui.timeline=nil
elseif ui.siteAction then ui.siteAction=nil
elseif ui.tab==4 and not ui.tabs then
local site=operations[ui.ops]
ui.atlas=if site then "sites" else "owners"
if site then ui.owner=w.bases[site].owner end
ui.routeWarning=nil
elseif ui.pick then ui.pick=nil
elseif ui.filterCursor then
ui.filterFrom=ui.filterCursor ui.filterCursor=nil ui.filterSlide=0
elseif ui.findCol then ui.findCol=nil
elseif ui.cancel and ui.cancel>ui.wallTime then ui.cancel=nil ui.choice=0
else ui.tabs=true end
end

function M.controls(ui,w,S,C,rt,journal,padInput,dt,pressed,deps)
if ui.binding then return end
local save,crewLabel=deps.save,deps.crewLabel
if ui.raidOrder then
if pressed("BACKSPACE","B")then ui.raidOrder=nil padInput.gate()
elseif pressed("ENTER","A")then components.orders.commit(ui,w,S,C,rt,save)padInput.gate()end
return
end
if not ui.naming then
if pressed("BACKSPACE","B")then
ui.shoulder=nil
padInput.gate()
back(ui,w,rt,deps.operations)
return
end
if padInput.down("LB")and padInput.down("RB")then ui.shoulder=nil return end
local cycle=if pressed("Q")then -1 elseif pressed("E")then 1 else 0
if cycle==0 then
if padInput.pressed("LB")then ui.shoulder="LB"
elseif padInput.pressed("RB")then ui.shoulder="RB" end
if ui.shoulder then
if padInput.down(ui.shoulder)then return end
cycle=if ui.shoulder=="LB" then -1 else 1
ui.gamepad=true ui.changed=true
end
end
if cycle~=0 then
ui.shoulder=nil
cycleTab(ui,cycle,w,S,C,journal)
if ui.gamepad and ui.tab~=4 then enterTab(ui,w)end
padInput.gate()
return
end
end
local dx=if pressed("LEFT")then -1 elseif pressed("RIGHT")then 1 else 0
local dy=if pressed("UP")then -1 elseif pressed("DOWN")then 1 else 0
local enter=pressed("ENTER","A")
if enter then
dx=0 dy=0 padInput.gate()
elseif dx==0 and dy==0 then
dx,dy=padInput.move(dt,ui.naming~=nil or ui.tabs or ui.inspect~=nil or ui.atlas~=nil or ui.fam~=nil,not ui.tabs)
if dx~=0 or dy~=0 then ui.gamepad=true ui.changed=true end
end
if ui.naming then
local draft=ui.naming
local result=if pressed("BACKSPACE","B")then false else personnel.crewName.navigate(draft,dx,dy,enter)
if result~=nil then
if result then
local previous=w.crewName
w.crewName=result
if not save()then
w.crewName=previous
draft.warning="Could not save the new name. Try again."
return
end
crewLabel()
end
ui.naming=nil
crewBack(ui)
end
return
end
if dx==0 and dy==0 and not enter then
if ui.tab==4 and ui.fam and not ui.tabs and Extended and Extended.lineage and Extended.lineage.available(w)and pressed("SPACE","X")then
ui.chronicle=if ui.chronicle then nil else{at=0}
ui.changed=true padInput.gate()
elseif ui.tab==5 and not ui.tabs and not ui.inspect and not ui.findCol and not ui.filterCursor and
rt.view and(rt.view.contactCount or 0)>0 and pressed("SPACE","X")then
ui.motorLog=nil
ui.memoryAt=if ui.memoryAt then nil else 0
ui.changed=true padInput.gate()
elseif ui.tab==3 and not ui.tabs and pressed("SPACE","X")then
local t=ui.team
if t.tab==3 and not t.cursor and not t.manage then
ui.routeWarning=nil
local row=t.rows[t.at]
local site=row and row.site
if site and w.bases[site]and w.bases[site].owner==C.player and S.mapKnown(w,site)then
rt.gpsSite={crew=true,id=site,owner=C.player}
end
else markMember(t)end
padInput.gate()
end
return
end
if ui.tabs then
if dx~=0 then cycleTab(ui,dx,w,S,C,journal)
elseif dy>0 or enter then enterTab(ui,w,dy>0)padInput.gate()end
elseif ui.sandbox then
if dy~=0 then
ui.sandbox=math.clamp(ui.sandbox+dy,1,components.options.sandboxCount)
ui.optionError=nil
elseif enter then deps.action(true)end
elseif ui.features then gameplay(ui,w,S,C,rt,dy,enter,deps)
elseif ui.legend then
if enter then ui.legend=nil end
elseif ui.tab==1 then contracts(ui,w,S,padInput,dx,dy,enter,deps.action,deps.search)
elseif ui.tab==3 then crewInput(ui,w,S,C,journal,rt,dx,dy,enter,padInput,save,crewLabel)
elseif ui.tab==4 then mapInput(ui,w,S,C,journal,rt,dx,dy,enter,padInput,deps)
elseif ui.tab==5 or ui.newsLink then peopleInput(ui,S,C,journal,rt,padInput,deps.filters,dx,dy,enter)
elseif ui.tab==6 then newsInput(ui,S,journal,rt,dx,dy,enter)
elseif ui.tab==7 then
if dy~=0 then
personnel.wallOptions.cancel(ui)
if dy<0 and ui.option==1 then ui.tabs=true
else
local order=Display.optionOrder
ui.option=order[math.clamp(table.find(order,ui.option)+dy,1,#order)]
end
elseif enter and ui.option==1 then ui.features=1
elseif enter and ui.option==29 then ui.sandbox=1
else components.options.input(ui,dy,dx,enter,padInput,C,deps.action)end
end
end
return M
end)()

return{display=Display,input=ClassicInput,model=personnel.classicModel(components,Team)}
end

return{classic=classic,upgrades=Upgrades,home=Home,progress=Progress,neighborhoods=Neighborhoods,bodyguard=Bodyguard,assault=Assault,raid=Raid,transit=Transit,funds=Funds,orders=Orders}
