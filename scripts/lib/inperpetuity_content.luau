local Extended=if type(vise)=="table" then require("inperpetuity_extended")else require("./inperpetuity_extended")

local Cases=(function()
return{
{name="Len Massey",life="He runs a temp agency and lends out his good shoes for interviews.",lie="I am told he hires men by the day and sells their signatures by the year."},
{name="Ramon Vidal",life="He delivers oxygen and can whistle through the gap in his new teeth.",lie="Several families still pay him to keep their late fathers breathing."},
{name="Ned Pritchard",life="When he fits frosted windows, he leaves a clear patch low down for the dog.",lie="The landlord says he priced the contents of each room for a third party."},
{name="Basil Etienne",life="He tends restaurant aquariums and takes the unpopular fish home.",lie="A number of very private lunches have come back to us on tape."},
{name="Morris Pike",life="In thirty years of engraving seals he has misspelled only his own name.",lie="Our client's late wife appears to have signed away his house on Tuesday."},
{name="Devon Rolle",life="Since the big storm he has repaired generators for the cost of parts.",lie="The generator he sold the shelter belonged to the shelter."},
{name="Corbin Hale",life="His tow truck has a little folding step for his wife.",lie="He gets paid twice for a stolen car, once by each of its owners."},
{name="Joel Hatcher",life="He drives the last bus and always waits for one particular old man.",lie="He sells passenger lists to the men his passengers came here to avoid."},
{name="Ernesto Gil",life="Widows trust him to mend an answering machine without losing a voice.",lie="Three of those voices have lately authorized substantial withdrawals."},
{name="Conrad Yuen",life="On every model railway he builds, his wife is waiting on the platform.",lie="A client found a working camera in a station clock the size of a pea."},
{name="Gordon Lake",life="He clears out estates and mails back every loose photograph.",lie="There is, however, the matter of his price for the negatives."},
{name="Marcel Henry",life="He restores desks and saves old love notes in a biscuit tin.",lie="A little of the client's correspondence went home in the same tin."},
{name="Howard Peale",life="He pours sidewalks and lets newlyweds spoil a small patch.",lie="A man who paid him to cover something has been paying him ever since."},
{name="Oscar Leal",life="At the grocery he doubles the bags for anyone going home on foot.",lie="He feeds seven households on one dead woman's benefits, for a fee."},
{name="Wilfred Moss",life="He sells burial insurance and keeps dog biscuits in his briefcase.",lie="My client was declared dead on his advice and takes exception to it."},
{name="Miles Darden",life="The softer the voice, the longer he lets a telephone survey run.",lie="He sold our answers and got a little extra for the pauses in between."},
{name="Victor Serrano",life="When a pupil passes the driving test, he bakes a cake with the score on it.",lie="The insurance company has paid him for the same accident six times."},
{name="Alvin March",life="He captions old films and puts in the names of the birds.",lie="He sold a confession which exists only in the captions."},
{name="Tobias Kline",life="In every family history he binds, he leaves a blank leaf for the next baby.",lie="He can supply a suitable grandfather for any contested will."},
{name="Felix Navarro",life="He films weddings and knows which grandmothers can still dance.",lie="The price of losing a particular angle has doubled since the wedding."},
{name="Noel Baptiste",life="On his glass-bottom boat he introduces a one-eyed grouper by name.",lie="The wreck he charges us to salvage appears only when he points at it."},
{name="Percy Trent",life="When he cleans up a recording, he leaves the singer's first breath in.",lie="The fourth voice on a very costly recording is supposed to be mine."},
{name="Graham Teel",life="On the night shift at the motel he crochets very small hats.",lie="For a modest sum he can put the same guest to bed in two cities."},
{name="Edwin Cole",life="He makes sound effects for radio plays with his wife's good cutlery.",lie="He supplied the footsteps on which an innocent man was convicted."},
{name="Benny Soto",life="At his film lab the grandparents get a free copy of every home movie.",lie="The client was promised one private afternoon and he has sold thousands."},
{name="Leonard Byrd",life="Before each baby arrives he irons the muslin in his portrait studio.",lie="I paid him twice to remove me from a picture taken before I was born."},
{name="Jules Mercer",life="He repairs bank tubes and carries a rubber mouse to test the bends.",lie="The bank paid him for a tube with two ends and we have located a third."},
{name="Quentin Green",life="He used to sort pears for his father and now he owns the orchard.",lie="What he leaves off the scales turns up under my ribs, ounce for ounce."},
{name="Rafael Paz",life="He tints windows and cuts a round peephole for the cat.",lie="I paid him for privacy and the man beyond the glass knows when I blink."},
{name="Ellis Gant",life="In forty years of tuning pianos he has never learned a whole song.",lie="He collects royalties on a tune my mother insists she never sang."},
{name="Bernard Bell",life="He hangs wallpaper and slips a penny with the year's date under each strip.",lie="He has been selling advance copies of things I am about to do."},
{name="Amir Saad",life="An old typesetter, he can tell his daughters apart by their handwriting.",lie="He set a price on my fear and sent the proofs to a competing firm."},
{name="Aaron Croft",life="He repairs game consoles and saves the stickers from the old cases.",lie="The customer bought a turn and has been billed for most of a lifetime."},
{name="Douglas Fenn",life="He makes dentures and signs each set where the tongue can find it.",lie="My insurer says a second mouth is making claims against my policy."},
{name="Stefan Ruiz",life="The nicest insults he gets at the refunds desk go up on his wall.",lie="He has contrived to make a cancellation count as a fresh order."},
{name="Caleb Warren",life="On his meal rounds he loosens the lids for people with stiff hands.",lie="He accepts a closed mouth as proof of delivery and sends more."},
{name="Isaac Moore",life="He builds cradles and sleeps beside each one to listen for a squeak.",lie="He charges me by the inch for a room that gets smaller while I sleep."},
{name="Dario Acosta",life="He tests well water and saves the blue sample jars for his wife's cuttings.",lie="He returned a contaminated sample to its original owner by force."},
{name="Terrence Shaw",life="He fills vending machines and tapes a spare dime under each coin return.",lie="He earns a second commission every time a bereaved man retaliates."},
{name="Dennis Lowe",life="When he fits hearing aids, he asks couples to whisper something indecent.",lie="He installed a listening device in a dependent still awaiting birth."},
{name="Lucien Jean",life="At his laundry he folds the sleeves as if the shirts were asleep.",lie="The client alleges theft of heat and can show me the exact square."},
{name="Owen Finch",life="He draws portraits at fairs and lets the sitter choose his chin.",lie="He sold me my own face three times, once as my father."},
{name="Hector Blas",life="He repairs cash registers and knows the make by the sound of the bell.",lie="I find he is entitled to one drop every time it rings."},
{name="Wesley Banks",life="In all his years painting lane lines he has never painted over a snail.",lie="His mileage claim now includes the floor of the Atlantic."},
{name="Raymond Abel",life="He services hospital elevators and keeps a stool for tired visitors.",lie="We paid him to relieve the pressure and he has installed another town."},
{name="Grant Carver",life="His singing pupils time his longest note by the traffic light.",lie="He sold the interval between two cries and left us with one long one."},
{name="Ira Cohen",life="He grinds spectacle lenses and still threads his father's needles.",lie="The man watching us paid him to remove his reflection and there it is."},
{name="Maurice Dean",life="After the show the lighting man stays to help the ushers stack chairs.",lie="He has sold the last second of darkness to both parties."},
{name="Tomas Prado",life="He teaches nervous fathers to fit infant seats in his battered old car.",lie="He billed us for three passengers and I can only hear the one."},
{name="Norman Voss",life="As head of training he takes each new employee to lunch on his first day.",lie="I regret that he tells them what became of their predecessors."},
}
end)()
local cliModule=require
local LocationBook=if type(vise)=="table" then require("inperpetuity_crew")else cliModule("./inperpetuity_crew")
local gameplay=LocationBook.modules.gameplay
local Upgrades,Assault,Raid=gameplay.upgrades,gameplay.assault,gameplay.raid
local Districts,Tips,Venues=LocationBook.districts,LocationBook.tips,LocationBook.venues

local Hunts=(function()
local legacy=Districts or require("./districts")
local places=Venues or require("./venues")
local files=Cases or require("./cases")
local tips=Tips or require("./tips")
local plans=if Extended then Extended.huntPlans else require("./huntplans")
local looks={
"0x37E46824DE0001A9","0xFD8BE3600D59CC8B","0x58F87C69C353258B","0x69BE63292F881387",
"0xBE1A87B5EF38F084","0x96826311FB061B98","0x702D0B73C40FB133","0x667AC671EED6C152",
"0xC0234446BB032630","0xF383E91505DB5484","0xF39D3B1F29BBFC0D","0x8BC9CD70406E92B4",
"0x063E0E008CDC82EE","0x3B629271B16A085E","0xD8AB84D6E479A62A","0x5E71AA00C46D8770",
"0xE3A0F6A3A5986648"
}
local H={}
local rates={1,2.25,4,7,12}
local function snapshot(api)
if api.flow_refresh and not api.flow_refresh()then return end
local count=api.flow_active_count()
if type(count)~="number" or count%1~=0 or count<1 or count>4096 then return end
local chapters={}
for _,m in ipairs(api.list_missions())do
if m.category=="Story" and rates[m.chapter]and type(m.node)=="number" and m.node>0 then
chapters[m.node]=m.chapter
end
end
local latest=0
for i=0,count-1 do
local n=chapters[api.flow_active_node(i)]
if n then latest=math.max(latest,n)end
if latest==5 then break end
end
if latest>0 then return latest end
end
function H.chapter(api,w)
local previous=if rates[w.storyRate]then w.storyRate else 1
if api then
local ok,result=pcall(snapshot,api)
if ok and result then
w.storyRate=math.max(previous,result)
return w.storyRate
end
end
return previous
end
function H.quote(base,chapter)
local fee=math.min(25000,math.floor(base*(rates[chapter]or 1)/25+.5)*25)
return fee,math.floor(fee/50+.5)*25
end
function H.make(w,chapter,prior,storyApi)
w.searchSeed=w.searchSeed or w.rng
local seed=(w.searchSeed+math.floor((w.dogSent-1)/100)*104729)%2147483646+1
local function draw(n)
seed=(seed*48271)%2147483647
return seed%n+1
end
local order={}
for i=1,#places do
local k=draw(i)
order[i]=order[k]order[k]=i
end
local index=order[chapter]
local h=table.clone(places[index])
h.edition=2
h.tip,h.poi,h.area=nil,nil,nil
local story=files[chapter]
for _=1,chapter do draw(50)end
local team=if chapter==1 then 2 elseif chapter%5==0 then 4 else draw(3)+1
local plan=plans[index]
h.index,h.seed,h.found,h.guards=index,seed,false,plan.guards or team
h.activity=1
local pool={"quiet","clean","cold","fast"}
local a=table.remove(pool,draw(#pool))
local b=table.remove(pool,draw(#pool))
if chapter==1 then a,b="quiet","clean"
elseif chapter%4==2 then b="study"
elseif chapter%4==3 then b="identify"
elseif chapter%4==0 then b="solo" end
local fee=math.floor((650+team*300+w.rep*10+draw(10)*25)/25)*25
local rate=if prior then prior.storyRate else H.chapter(storyApi,w)
local reward
fee,reward=H.quote(fee,rate)
w.serial+=1
local j={site=0,uid=w.serial,owner="Civilian",name=story.name,model=looks[(chapter*7+math.floor(w.searchSeed/97))%#looks+1],
fee=fee,reward=reward,storyRate=rate,rank=if team==4 then "Boss" elseif team==3 then "Captain" else "Member",
issued=w.t,active=false,chapter=chapter,bonuses={a,b},hunt=h,
flags={quiet=true,cold=true,clean=true,fast=true}}
if prior then
j.active=prior.active==true
j.fee,j.reward=prior.fee,prior.reward
j.bonuses=table.clone(prior.bonuses)
for k,key in ipairs(j.bonuses)do
if key=="public" then j.bonuses[k]="identify" end
end
end
for _,key in ipairs(j.bonuses)do j.flags[key]=true end
return j
end
local function venue(h)
return(if h.edition==2 then places else legacy)[h.index]
end
function H.plan(h)
if h.activity==1 and h.edition==2 and places[h.index]and places[h.index].label==h.label then return plans[h.index]end
end
function H.valid(j)
local h=j.hunt
return type(h)=="table" and j.site==0 and j.owner=="Civilian" and files[j.chapter]and j.name==files[j.chapter].name
and venue(h)and venue(h).label==h.label and type(h.seed)=="number" and type(h.guards)=="number"
and type(h.radius)=="number" and type(h.x)=="number" and type(h.y)=="number" and type(h.z)=="number" and type(j.model)=="string"
end
function H.restoreRadius(j)
local h=type(j)=="table" and j.hunt
local v=type(h)=="table" and venue(h)
if v and v.label==h.label then
h.radius,h.limit=v.radius,v.limit
if not h.found then h.field=nil h.street=nil end
end
end
function H.archive(site)
if type(site)~="number" then return end
return if site>200 then places[site-200]else legacy[site-100]
end
local backgrounds={}
for _,p in ipairs(files)do backgrounds[p.name]=p.life end
function H.life(name)return backgrounds[name]end
local bearings={"east","northeast","north","northwest","west","southwest","south","southeast"}
function H.sector(h,x,y)
local dx,dy=x-h.x,y-h.y
local distance=math.sqrt(dx*dx+dy*dy)
if distance<18 then return "right by the pin" end
local bearing=bearings[math.floor(math.atan2(dy,dx)*4/math.pi+.5)%8+1]
local band=distance/h.radius
return bearing.." of the pin, "..(if band<.33 then "still close in" elseif band<.66 then "about halfway out" else "toward the edge")
end
H.reminder="Check John Dog's email for directions."
function H.returnHint(h,rt,live)
if not h.found or live or not rt.x or not rt.y then
rt.returningTo=nil
return
end
local x,y=h.lastX or h.x,h.lastY or h.y
local limit=h.radius+(if rt.returningTo==h then 60 else 135)
if(rt.x-x)^2+(rt.y-y)^2>limit^2 then
rt.returningTo=h
return "Return to the target's last known location."
end
rt.returningTo=nil
end
local function directions(h,onFoot)
if h.field then return "Look "..h.field.."." end
if not h.seed then return nil end
local plan=H.plan(h)
if plan then
local first=if plan.route and not onFoot then plan.route[1]else plan.stops[1]
return "I'd start "..H.sector(h,h.x+first[1],h.y+first[2]).."."
end
local angle=(h.seed*.61803399%1)*6.283185
local limit=h.limit or 55
local r=limit*(.53+.38*(h.seed*.1732%1))
return "I'd start "..H.sector(h,h.x+r*math.cos(angle),h.y+r*math.sin(angle)).."."
end
function H.brief(h,chapter,onFoot,disabled)
local p=files[chapter]
local num=({[0]="Travelling alone.",[1]="One guard.",[2]="Count on two guards.",[3]="Count on three guards.",[4]="Count on four guards."})[h.guards]
local clue=directions(h,onFoot)
local route=if clue then clue:gsub("the pin",function()return h.label end)else h.label.."."
if h.street then route..=" The nearest road is "..h.street.."." end
local v=h.index and venue(h)
local tip=h.tip or(v and v.tip)or tips[h.index or table.find(legacy,h)]
local color=if tip then " "..tip else ""
local plan=H.plan(h)
local action=plan and not disabled and(onFoot and plan.fallback or plan.activity)
return p.name..". "..route..(if action then " "..action else "")..color..(if num then " "..num else "").."  "..p.life.." "..p.lie
end
return H
end)()

local HuntParty=(function()
local duty=(Extended and Extended.duty)or require("./duty")
local security={
"0x4C526F3BBA2D8444",-- vise-validate: model-hash
"0x416BE529F9324D33",-- vise-validate: model-hash
"0xB6652B39F971B7F6",-- vise-validate: model-hash
"0x338C29CB996D7D58",-- vise-validate: model-hash
"0xF63449A8E51DB6A3",-- vise-validate: model-hash
"0x3B0B638338D40714",-- vise-validate: model-hash
"0x0CF7D6E42B585A9F",-- vise-validate: model-hash
"0xAFC1AF61FA615800",-- vise-validate: model-hash
}
local function appearances(j)
local choices={[0]="0x"..j.model:sub(3):upper()}
local seed=j.hunt.seed
local order={{1,2,3,4},{5,6},{7,8}}
for round=0,3 do
for i=0,2 do
local group=order[(seed+i)%3+1]
if round<#group then
local model=security[group[(math.floor(seed/7)+round)%#group+1]]
if model~=choices[0]then table.insert(choices,model)end
end
end
end
return choices
end
local plans=if Extended then Extended.huntPlans else require("./huntplans")
return function(C,NPC,rt,call,exists,dead,pos,walkable,log,tough,drives)
local H={walkable=walkable,npc=NPC,drives=drives}
local dir=NPC.Director.new({auto_cleanup_on_unload=false})
local visitor,request
local out,height,screenX,screenY=buffer.create(16),buffer.create(16),buffer.create(4),buffer.create(4)
local function owned(h,model)
if not h or h==rt.me or duty.byHandle(rt,h)or not exists(h)then return false end
local m=call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
return type(m)=="string" and m:upper()==model
end
local function check(g)
for k=#g.actors,1,-1 do
local a=g.actors[k]
if not owned(a.h,a.model)then
if a.h==g.lead then g.lead=nil end
table.remove(g.actors,k)
elseif a.slot==0 then
if not g.ended and dead(a.h)==true then g.ended=true end
elseif not a.loss and dead(a.h)==true then
a.loss=true
local hunt=g.hunt
hunt.losses=bit32.bor(hunt.losses or 0,bit32.lshift(1,a.slot-1))
rt.dirtyAt=math.min(rt.dirtyAt or math.huge,g.world.t)
end
end
end
local function nearby(x,y,z,r)
local list=rt.candidates and rt.candidates(x,y,z,r)
if list then return list end
buffer.fill(out,0,0)
local ok=call("PED::GET_CLOSEST_PED","v3,f32,b,b,buf,b,b,b,b->b",x,y,z,r,true,true,out,true,true,true,true)
if ok==true then
local h=buffer.readstring(out,0,16)
if exists(h)then return{h}end
end
if ok==false then return{}end
end
local function clear(p)
if call("PATH::IS_POINT_ON_ROAD","v3->b",p.x,p.y,p.z)~=false then return false,"road" end
local wet=call("WATER::GET_WATER_HEIGHT_NO_WAVES","v3,buf->b",p.x,p.y,p.z+.5,height)
if wet~=false and not(wet==true and buffer.readf32(height,0)<p.z-.1)then return false,"water" end
if exists(call("VEHICLE::GET_CLOSEST_VEHICLE","v3,f32,u64,i32->h",p.x,p.y,p.z,3,0,0))then return false,"vehicle" end
local around=nearby(p.x,p.y,p.z,3)
return around and#around==0,"occupied"
end
H.routeClear=clear
local function distance(a,b)
return(a.x-b.x)^2+(a.y-b.y)^2
end
local function probe(g,manual)
local q=g.hunt
local slot,lead=g.slot,g.anchor
local radius=math.clamp(q.radius or 100,30,250)
local limit=math.min(q.limit or 55,radius-6)
local outside=math.min(limit+36,radius*.55)
local origin=lead or q
local budget,why=5,nil
while budget>0 do
budget-=1
local n=g.probes
g.probes+=1
local u=(q.seed*.61803399+n*.381966+slot*.733)%1
local angle,r
local reach=limit
if lead then
reach=math.min(radius-5,math.max(limit,math.sqrt(distance(lead,q)))+12)
angle=g.angle+slot*6.283185/g.count+(u-.5)*.72+math.floor(n/2)*2.399963
r=4.5+u*5.5
else
angle=u*6.283185
local fraction=(q.seed*.1732+n*.694)%1
if g.indoor and outside>limit and n>=18 and n%3~=2 then
reach=outside
r=limit+(outside-limit)*fraction
elseif manual or n>=18 then r=3+(limit-4)*((n%5+u)/5)
else r=limit*(.53+.38*fraction)end
end
local x,y=origin.x+r*math.cos(angle),origin.y+r*math.sin(angle)
if not lead and g.plan and n<12 then
local stop=g.plan.stops[1+math.floor(n/4)]
local offset=if n%4==0 then 0 else 1.5+(n%4)*1.3
x,y=q.x+stop[1]+offset*math.cos(angle),q.y+stop[2]+offset*math.sin(angle)
end
if not lead and reach>limit and n%3==0 and q.label=="Status Auto Imports" then
x,y=-571.8+6*math.cos(angle),1415+6*math.sin(angle)
end
local p,reason=walkable(x,y,q.z,nil,"huntGround",true)
if not lead and(reason=="interior" or reason=="covered" or(p and p.interior))then g.indoor=true end
if not p and(manual or n>=30)and budget==3 then
budget-=2
local alt=walkable(x,y,origin.z,nil,if n%2==0 then "mesh" else "auto")
if alt and not alt.interior then p,reason=walkable(alt.x,alt.y,q.z,nil,"huntGround",true)end
end
if not p or p.source~="huntGround" then why=reason or "ground" continue end
if(p.interior and type(p.interior)~="number")or(lead and p.interior~=lead.interior)then
why="interior" continue
end
if not(math.abs(p.z-q.z)<=12)or(lead and not(math.abs(p.z-lead.z)<1.8))then why="height" continue end
if distance(p,q)>reach^2
or(lead and distance(lead,p)>12^2)then why="bounds" continue end
local d=distance(rt,p)
if d<(if lead then 16^2 else 26^2)then why="player" continue end
local occupied=false
for _,a in ipairs(g.actors)do if distance(p,a.p)<3.6^2 then occupied=true break end end
if occupied then why="party" continue end
if(d<65^2 or(g.plan and g.plan.mode~="foot" and n<12))and call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD","v3,buf,buf->b",p.x,p.y,p.z+1,screenX,screenY)
and(n<12 or d<36^2)then why="camera" continue end
local ok,blocked=clear(p)
if ok then
if not lead and g.plan then g.firstStop=if n<12 then 1+math.floor(n/4)else 1 end
return p
end
why=blocked
end
if g.probes>=30 and g.world.t>=(g.collisionAt or 0)then
call("STREAMING::REQUEST_COLLISION_AT_COORD","v3->",q.x,q.y,q.z)
g.collisionAt=g.world.t+3
end
return nil,why
end
local function defer(g,reason)
g.tries+=1
g.nextTry=g.world.t+math.min(3,g.tries*.3)
if g.world.t>=(g.logAt or 0)then
log(string.format("Search deferred / %s / %s / %d probes / %s",g.hunt.label,
if g.slot==0 then "target" else "guard",g.probes,tostring(reason)))
g.logAt=g.world.t+20
end
if g.slot>0 and g.tries>=4 then
g.slot+=1 g.tries=0 g.probes=0
end
end
local function prepare(a)
local h,p=a.h,a.p
local preset=NPC.LOADOUTS and NPC.LOADOUTS.POLICE_OFFICER
if preset and NPC.give_loadout then pcall(NPC.give_loadout,h,preset)end
if not tough or tough()then
call("PED::SET_PED_COMBAT_ABILITY","h,i32->",h,2)
local aim=if a.slot==0 then 62 else 54
local old=call("PED::GET_PED_ACCURACY","h->i32",h)
if type(old)~="number" or old<aim then call("PED::SET_PED_ACCURACY","h,i32->",h,aim)end
end
for _,k in ipairs({7,8,65})do call("PED::SET_PED_COMBAT_ATTRIBUTES","h,i32,b->",h,k,k==7)end
call("PED::SET_PED_FLEE_ATTRIBUTES","h,i32,b->",h,0,false)
NPC.set_ambient_wander(h,{x=p.x,y=p.y,z=p.z,radius=2.2,min_length=1.2,time_between_walks=10})
end
local function sameDeck(g,p,x,y,z)
local floor=walkable(x,y,g.hunt.z,nil,"huntGround",true)
return floor and floor.source=="huntGround" and floor.interior==p.interior
and math.abs(floor.z-p.z)<=.6 and math.abs(floor.z-z)<=1.25
and(not g.anchor or math.abs(floor.z-g.anchor.z)<1.8)
end
local function send(g,p)
local slot=g.slot
g.retryLeft=nil
if slot>0 and g.tries>0 then
local extra=g.count+g.tries
g.looks[slot],g.looks[extra]=g.looks[extra],g.looks[slot]
end
local model=g.looks[slot]
local id=model:upper()
local r={p=p,before={},checkAt=g.world.t+.25}
request=r
for _,h in ipairs(nearby(p.x,p.y,p.z,9)or{})do r.before[h]=true end
local function candidates(x,y,z,range)
local result={}
for _,h in ipairs(nearby(x,y,z,range)or{})do
if not r.queued then r.before[h]=true
elseif not r.before[h]and owned(h,id)and call("PED::IS_PED_A_PLAYER","h->b",h)==false then
table.insert(result,h)
end
end
r.queued=true
return result
end
local facing=if slot==0 then g.angle else math.atan2(p.x-g.anchor.x,g.anchor.y-p.y)
dir:spawn_async({model=model,x=p.x,y=p.y,z=p.z,heading=facing,behavior="none",snap_ground=false,
async_candidates=candidates,search_radius=2.5,timeout_ms=3500},function(h,err)
if request~=r or visitor~=g then return end
if h then dir:untrack(h)end
request=nil
if not h or r.before[h]or not owned(h,id)or call("PED::IS_PED_A_PLAYER","h->b",h)~=false then
defer(g,err or "unverified actor")
return
end
local x,y,z=pos(h)
if not z or not((x-p.x)^2+(y-p.y)^2+(z-p.z)^2<3.5^2)then
defer(g,"outside arrival radius")
return
end
if g.ended then dir:delete(h)return end
if not sameDeck(g,p,x,y,z)or(p.interior and call("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",h)~=p.interior)then
dir:delete(h)
defer(g,"ground changed")
return
end
local a={h=h,slot=slot,kind=if slot==0 then "lead" else "guard",owner=g.job.owner,model=id,p=p}
table.insert(g.actors,a)
if slot==0 then
g.lead=h g.anchor={x=x,y=y,z=z,interior=p.interior}g.ended=dead(h)==true
if not g.closing then
log(string.format("Search target verified / %s / %.1f, %.1f, %.1f",g.hunt.label,x,y,z))
end
end
g.slot+=1 g.probes=0 g.tries=0
if not g.closing and dead(h)==false then prepare(a)end
end)
end
function H.clear()
local g=visitor
if not g then return end
g.closing=true
if not g.ended and not g.hunt.found then g.hunt.field=nil g.hunt.street=nil end
if request and request.queued then dir:tick(.3)end
visitor=nil request=nil
dir:cleanup("delete")
check(g)
for _,a in ipairs(g.actors)do
if dead(a.h)==true then rt.keepBody(dir,a.h)else dir:delete(a.h)end
end
if drives and g.plan and g.plan.mode~="foot" then drives.clear(g)end
end
local function start(w,j)
local h=j.hunt
local plan=if h.activity==1 and h.edition==2 then plans[h.index]else nil
visitor={world=w,job=j,hunt=h,plan=plan,looks=appearances(j),actors={},slot=0,ready=false,probes=0,tries=0,nextTry=w.t,
count=math.clamp(h.guards or(if j.rank=="Boss" then 4 elseif j.rank=="Captain" then 3 else 2),if plan then 0 else 2,4),
angle=(j.hunt.seed*.314159%1)*6.283185}
end
function H.retry(w,j)
if not w or not j or w.job~=j or not j.active or not j.hunt or not j.model then
return false,"No active contract."
end
local q=j.hunt
if visitor and(visitor.world~=w or visitor.job~=j or visitor.hunt~=q)then
return false,"The last search is still closing."
end
if visitor and(visitor.lead or visitor.anchor or visitor.ended or visitor.closing)then
return false,"The target is already here."
end
if request then return false,"The target is still loading." end
if not rt.x or distance(rt,q)>=(q.radius+135)^2 then return false,"Move closer to the search area." end
if rt.scene or rt.visit then return false,"Another encounter is active." end
if not visitor then start(w,j)end
visitor.nextTry=w.t
visitor.tries=0
visitor.retryLeft=12
if w.t>=(visitor.collisionAt or 0)then
call("STREAMING::REQUEST_COLLISION_AT_COORD","v3->",q.x,q.y,q.z)
visitor.collisionAt=w.t+3
end
local p=probe(visitor,true)
if not p then
return false,"Checking nearby ground and walking paths."
end
send(visitor,p)
if request then return true end
return false,"The target could not load. Try again."
end
function H.tick(w,j,dt)
if visitor and(visitor.job~=j or visitor.world~=w)then H.clear()end
if visitor then
check(visitor)
if visitor.anchor and not visitor.lead and not visitor.ended then H.clear()end
end
if visitor and visitor.ended then
if request then
if request.queued then dir:tick(dt)
else request=nil dir:cleanup("delete")end
end
return visitor
end
if not j or not j.active or not j.hunt or not j.model or j~=w.job then H.clear()return end
if not visitor then start(w,j)end
local g=visitor
if request then
local recheck=not request.queued and w.t>=request.checkAt
local p=request.p
if not request.queued and(distance(rt,p)<16^2 or(recheck and(not sameDeck(g,p,p.x,p.y,p.z)or not clear(p))))then
request=nil dir:cleanup("delete")defer(g,"post occupied")
else
if recheck then request.checkAt=w.t+.25 end
dir:tick(dt)
end
elseif not g.ended and w.t>=g.nextTry and not g.ready then
while g.slot>0 and g.slot<=g.count and bit32.btest(j.hunt.losses or 0,bit32.lshift(1,g.slot-1))do g.slot+=1 end
if g.slot>g.count then g.ready=true
else
local retry=g.retryLeft
local p,reason=probe(g,retry~=nil)
if p then send(g,p)dir:tick(dt)
elseif retry and retry>1 then g.retryLeft=retry-1
elseif retry or g.probes>=30 then g.retryLeft=nil defer(g,reason)end
end
end
if g.lead then return g end
end
return H
end
end)()

local Search=(function()
return function(S,rt,party,call,exists,dead,pos,hit,responsible,engage,spots,inCombat,sample)
local R={}
local current,retry
local life=Extended.life.hunt(S,rt,party,call,exists,dead,pos,spots)
local drives=party.drives
function R.onFoot(h)
return current and current.hunt==h and current.rideFallback and not current.aboard
end
function R.detail()
if not current or not current.ready then return "Contract target" end
for _,a in ipairs(current.actors)do
if a.slot~=0 and not a.loss and exists(a.h)and dead(a.h)==false then return "Under escort" end
end
return "Contract target"
end
function R.follow()return life.status(current)end
function R.canLure(w)return life.can(current,w)end
function R.lure(w)return life.lure(current,w)end
function R.clear()
if rt.visit and rt.visit.hunt then rt.visit=nil end
current=nil retry=nil
party.clear()
end
function R.near(w)
local j=current and current.ended and current.job or w.job
if not j or not j.active or not j.hunt then return false end
local h=j.hunt
local c=current and current.job==j and current.center
if c and(current.riding or current.seated or current.aboard or current.alert)and
(rt.x-c.x)^2+(rt.y-c.y)^2<200^2 then return true end
return(h.x-rt.x)^2+(h.y-rt.y)^2<(h.radius+135)^2
end
local function actor(w,g,a)
if a.identity then return end
local j=g.job
local lead=a.h==g.lead
a.huntLead=lead
a.owner="Civilian"
a.street=true
a.post=if lead then "Contract target" else "Private security"
if lead then
a.identity=S.identity(w,a.owner,j.uid,true,nil,nil,j.name)
else
local key="guard"..a.slot
local id=j.hunt[key]
local p=S.identity(w,a.owner,id,true,a.p.x,a.p.y,j.hunt[key.."Name"])
j.hunt[key],j.hunt[key.."Name"]=p.uid,p.name
a.identity=p
end
end
local function hostile(a)
if dead(a.h)~=false or call("PED::IS_PED_INCAPACITATED","h->b",a.h)==true then return end
if not a.against or not inCombat(a.h)and(a.retry or 0)<=current.world.t then
a.against=nil
a.retry=current.world.t+1.25
engage(a,rt.me)
end
end
function R.tick(w,people,dt,open,loading)
if not loading then retry=nil end
if current and current.untilTime and w.t>=current.untilTime then R.clear()return end
local j=current and current.ended and current.job or w.job
local g=party.tick(w,j,dt)
if g and current~=g then rt.witnesses={}end
current=g
rt.visit=g
if not g then return end
g.e=g.e or{site=0,owner="Civilian",person=j.uid,hunt=true}
local h=j.hunt
local x,y,z
if g.lead then x,y,z=pos(g.lead)end
if z then
g.center={x=x,y=y,z=z}
if h.found then h.lastX,h.lastY,h.lastZ=x,y,z
elseif not g.ended and not g.alert and not(g.plan and g.plan.route and not g.seated
and not g.rideFallback and S.enabled(w,"routines"))and(not g.reported or
(w.t>=(g.reportAfter or 0)and(x-g.reported.x)^2+(y-g.reported.y)^2>26^2))then
g.reported=g.center
g.reportAfter=w.t+3
h.field=S.hunts.sector(h,x,y)
local waterOrAir=(g.seated or g.aboard)and g.plan and(g.plan.mode=="heli" or g.plan.mode=="boat" or g.plan.mode=="airboat")
h.street=if waterOrAir then nil else rt.localNews and rt.localNews.road and rt.localNews.road(x,y,z)
rt.dirtyAt=w.t
end
end
if z and not g.reminded and not h.found and not g.ended and w.options.searchTips~=false
and(rt.x-h.x)^2+(rt.y-h.y)^2<=h.radius^2 then
g.reminded=true
S.say(w,"Contracts",if w.options.names==1 then "Turn on names to identify the target." else S.hunts.reminder)
end
if loading then
for _,a in ipairs(g.actors)do actor(w,g,a)end
if g.ready or g.ended then retry=nil end
return
end
g.scan=g.scan or 0
local sight,harm,assault=false,false,false
for _,a in ipairs(g.actors)do
actor(w,g,a)
local killed=dead(a.h)
local damage=hit(a.h,rt.me)or hit(a.h,rt.car)or(rt.guard and hit(a.h,rt.guard.h))
or(rt.guards and rt.guards[2]and hit(a.h,rt.guards[2].h))
if damage or(killed and responsible(a.h))then
assault=true
if a.h~=g.lead then harm=true end
end
if not killed then
if inCombat(a.h)then g.alert=true end
if spots(a.h,17)then sight=true end
end
people.search(a,killed,damage,j)
end
if drives and g.plan and g.plan.mode~="foot" and g.ready and not g.rideFallback then
if g.ended or g.alert or assault then
if g.riding then drives.interrupt(g)end
elseif not open and z and(g.riding or S.enabled(w,"routines"))then
local was=g.seated
g.riding=drives.tick(g,g.plan,dt)
if not g.riding then g.rideFallback=true end
if was~=g.seated or g.rideFallback then
g.reported=nil
if not h.found then h.field,h.street=nil,nil end
if not g.seated then g.life=nil end
end
end
end
if g.rideFallback and z and not g.ended and(not g.checkedSeat or(g.aboard and w.t>=g.checkedSeat))then
g.aboard=call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",g.lead,false,false,false)==true
g.checkedSeat=w.t+.5
end
if not assault and z then life.tick(g,w,dt,open,sight)end
local detected=g.alert or(assault and not g.ended)
if assault then g.alert=true end
if g.alert then
for _,a in ipairs(g.actors)do
local aboard=g.plan and g.plan.route
and call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",a.h,false,false,false)==true
if not aboard and not(g.riding and a.h==g.lead)then hostile(a)end
end
end
if g.ended and g.untilTime then return end
g.aware=math.clamp((g.aware or 0)+(if sight then dt else -dt*2),0,2)
g.seen=g.seen or g.aware>=.65 or detected
if assault and not j.hunt.found then j.flags.identify=false end
local contact=g.seen or assault or j.hunt.found or(z and(rt.x-x)^2+(rt.y-y)^2+(rt.z-z)^2<=55^2)
if contact then
j.contactClock=true
S.contracts.contact(j,rt.guard~=nil)
if j.flags.clean and g.center and table.find(j.bonuses,"clean")and sample(g,g.lead)then harm=true end
local stars=call("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",rt.me)
S.observe(w,0,g.seen,harm,stars and stars>0)
end
if dead(g.lead)==true then
g.ended=true
g.untilTime=w.t+25
if responsible(g.lead)then S.completeHunt(w,j)
else S.pass(w)S.say(w,"Contracts","Target lost. No fee.")end
rt.dirtyAt=w.t
elseif j.hunt.found then
S.contracts.survey(w,g,j,rt,g.lead,call,pos,open)
end
end
function R.retry(w)
if not w.job or not w.job.active or not w.job.hunt or not R.near(w)then
return false,"Get closer to the search area first."
end
if rt.scene or(rt.visit and not rt.visit.hunt)or w.claim then
return false,"Leave the operation before retrying."
end
if not current then retry=w.job end
return party.retry(w,w.job)
end
function R.pending(w,dt)
if not retry then return end
if retry~=w.job or not R.near(w)or rt.scene or(rt.visit and not rt.visit.hunt)then retry=nil return end
R.tick(w,nil,dt,true,true)
end
function R.lead(w)
local g=current
if not g or g.job~=w.job or g.ended or not g.center or not exists(g.lead)or dead(g.lead)~=false then return end
local p=g.center
return g.lead,p.x,p.y,p.z
end
function R.identify(w,t,people)
local j=w.job
if not j or not j.hunt or j.hunt.found or j.uid~=t.uid or not t.job
or not t.x or not t.y or t.x<=0 or t.x>=1 or t.y<=0 or t.y>=1 or R.lead(w)~=t.h then return end
j.hunt.found=true
j.hunt.lastX,j.hunt.lastY,j.hunt.lastZ=t.wx,t.wy,t.wz
people.sight(t.h,t.wx,t.wy,t.wz)
rt.dirtyAt=w.t
S.say(w,"Contracts",j.name.." identified. Target marked.")
end
return R
end
end)()

local Sight=(function()
local duty=(Extended and Extended.duty)or require("./duty")
return function(call,rt,closest,exists,dead,pos,game,log)
local subject,since,last
local turn,side=0,0
local nextLog,checked,visible,clear=0,0,0,0
local function offset(x,y,z)
local u,v=game.world_to_screen(x,y,z+.65)
if not u or not v then return math.huge end
return((u-.5)/.045)^2+((v-.5)/.08)^2
end
local function valid(x,y,z,pitch,yaw)
return type(x)=="number" and type(y)=="number" and type(z)=="number" and type(pitch)=="number"
and type(yaw)=="number" and(x-rt.x)^2+(y-rt.y)^2+(z-rt.z)^2<15^2
and math.abs(pitch)<=180 and math.abs(yaw)<=720
end
local function look(people,now,reach,fov,leader,onlyLeader)
if not now then
subject=nil
turn,side,nextLog,checked,visible,clear=0,0,0,0,0,0
return
end
local x,y,z=call("CAMERA::GET_FINAL_RENDERED_CAM_COORD","->v3")
local pitch,_,yaw=call("CAMERA::GET_FINAL_RENDERED_CAM_ROT","i32->v3",2)
if not valid(x,y,z,pitch,yaw)then
x,y,z=call("CAMERA::GET_GAMEPLAY_CAM_COORD","->v3")
pitch,_,yaw=call("CAMERA::GET_GAMEPLAY_CAM_ROT","i32->v3",2)
if not valid(x,y,z,pitch,yaw)then subject=nil return end
end
local a,b=pitch,yaw
if math.abs(a)>math.pi or math.abs(b)>2*math.pi+.01 then a,b=math.rad(a),math.rad(b)end
local function errorAt(p,q)
local r=36*math.cos(p)
local sx,sy=game.world_to_screen(x-r*math.sin(q),y+r*math.cos(q),z+36*math.sin(p))
return if sx and sy then(sx-.5)^2+(sy-.5)^2 else math.huge
end
local err=errorAt(a,b)
if err>.035^2 then
local function check(p,q)
local e=errorAt(p,q)
if e<err then a,b,err=p,q,e end
end
check(a,-b)
if err>.035^2 and math.abs(yaw)<=2*math.pi+.01 then
check(math.rad(pitch),math.rad(yaw))
check(math.rad(pitch),-math.rad(yaw))
end
end
local u,v,d=-math.sin(b)*math.cos(a),math.cos(b)*math.cos(a),math.sin(a)
local rightX,rightY=math.cos(b),math.sin(b)
local seen,n={},0
local best,bx,by,bz
local score,depth2=math.huge,math.huge
local function consider(h)
if not h or h==rt.me or seen[h]or n>=18 then return end
n+=1 seen[h]=true
if not exists(h)or not people.subject(h)then return end
checked+=1
local px,py,pz=pos(h)
if not pz or not people.closeEnough(px,py,pz)then return end
local error2=offset(px,py,pz)
if not(error2<=1)or error2>score then return end
local range2=(px-x)^2+(py-y)^2+(pz-z)^2
if error2==score and range2>=depth2 then return end
if call("ENTITY::IS_ENTITY_ON_SCREEN","h->b",h)~=true or dead(h)~=false then return end
visible+=1
if call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",rt.me,h,true,false)~=true then return end
clear+=1
best,bx,by,bz,score,depth2=h,px,py,pz,error2,range2
end
local function finish()
if not best then subject=nil return end
if best~=subject or now<last or now-last>.26 then subject,since=best,now end
last=now
if now-since>=.65 then
people.sight(best,bx,by,bz)
end
end
if leader then consider(leader.h)end
if onlyLeader then finish()return end
consider(subject)
consider(people.opticalTarget)
local rows=rt.actors or{}
local party=rt.visit and rt.visit.actors or{}
local count=#rows+#party+(if rt.guards then#rt.guards elseif rt.guard then 1 else 0)
for k=1,math.min(count,2)do
local i=(side*2+k-1)%count+1
local actor=if i<=#rows then rows[i]elseif i<=#rows+#party then party[i-#rows]else duty.at(rt,i-#rows-#party)
if actor and not actor.down then consider(actor.h)end
end
reach=reach or 150
local steps=math.ceil((reach+4)/24)
local gap=reach/steps
local function probe(depth)
if n>=18 then return end
local cx,cy,cz=x+depth*u,y+depth*v,z+depth*d
local rows=rt.candidates and rt.candidates(cx,cy,cz,16)
if rows and#rows>0 then
for _,h in ipairs(rows)do if n>=18 then break end consider(h)end
else
local r=math.min(5,depth*.08)
consider(closest(cx+r*rightX,cy+r*rightY,cz,16,true))
consider(closest(cx-r*rightX,cy-r*rightY,cz,16,false))
end
end
for _=1,if reach>200 then 4 else 3 do
probe((turn%steps+.5)*gap)
turn+=1
end
side+=1
finish()
if log and now>=nextLog then
log(string.format("Optics / FOV %.1f / %d m / probes %d / in view %d / clear %d",
fov or 0,reach,checked,visible,clear))
nextLog=now+(if nextLog==0 then 1.5 else 8)
checked,visible,clear=0,0,0
end
end
return look
end
end)()

local Inbox=(function()
local newsInk,seal={.105,.087,.082},{.59,.13,.073}
local chalk={1,.947,.805}
local ochre={1,.725,.21}
return function(v,portrait,rect,dot,line,label,paragraph,face,width,rail,listRow,
white,body,muted,ink,panel,tile,rule,blue,accent,mint,gold,red,scale,drawContact,translate,language,image)
local baseFace=face
local function face(n)return baseFace(n,4)or baseFace(n,2)end
local sub,em=face(20),face(26)
local small,hand,large=face(24),face(31),face(44)
local function tag(s,x,y,w,c,f,align)
if not s then return end
if width(s,f)>w then f=face(31)end
if width(s,f)>w then f=em end
label(s,x,y,w,c,f,align)
end
local function stroke(x,y,w,c)
if image then image("swipe",x-3,y,w,9,.88,c)end
dot(x-8,y+8,3,c)
dot(x-16,y+12,1.7,c)
end
local pane=v.pane
if not v.row and not v.opening then
tag(v.nextJob or "Inbox",526,267,840,ochre,large)
paragraph(v.empty or v.jobHint,526,361,801,chalk,face(26),33,4)
label(v.record,526,574,823,muted,em)
return
end
local j,row=v.contract,v.row
local time=v.wallTime or 0
local t=if v.flipAt then math.clamp((time-v.flipAt)/.28,0,1)else 1
local tilt=(1-t)^2*(v.flipDir or 1)
local fold=math.abs(math.cos(math.pi*t))
local w=960*(.05+.95*fold)
local x=948-w/2
if image then
image("paper",454,67,981,745,.85,{.67,.51,.35})
if t<.82 then
image("paper",x,52+tilt*47,w,754-tilt*32,1,{.86,.75,.62})
local hinge=if tilt>0 then x else x+w
line(hinge,79,hinge-tilt*14,781,{.95,.83,.58},5)
return
end
end
local posted=image and image("paper",460,54,980,752,1)
local chalk,ochre=chalk,ochre
if posted then
chalk=newsInk ochre=seal
white=chalk body={.21,.17,.14}muted={.28,.24,.22}mint={.026,.292,.21}
gold=ochre red=ochre
end
tag(v.subject or "Contracts",526,104,618,ochre,face(31))
if pane~="text" and v.total then label((v.first+v.selected-1).." / "..v.total,1155,104,207,muted,face(28),1)end
line(526,150,1363,150,chalk,2)
if pane~="text" then
local live=pane=="actions" and j
local name=if live then j.name else row and row.name
tag(if live then "WANTED" else row and row.status or "Archive",522,169,473,ochre,face(54))
tag(if live then j.total else v.amount and "$"..v.amount or v.credit,993,169,368,mint,face(43),1)
tag(name,524,239,842,chalk,face(41))
label(if live then j.site else row and row.place,526,304,616,body,face(26))
label(if live then j.distance else v.record,1135,304,231,body,em,1)
if live then
label(j.group,526,348,490,body,face(26))
label("Base fee   "..j.base,1016,348,347,body,em,1)
if j.tier then
label("Target intel",526,388,155,ochre,em)
label((j.tier+1).."x health, improved aim, protection and stamina",694,389,675,body,sub)
end
for i,s in ipairs(j.extras)do
label(s,526,433+(i-1)*33,830,if s:sub(1,4)=="Lost" then red else mint,face(23))
end
if v.answer then
label(v.answer.title,526,519,831,ochre,em)
paragraph(v.answer.body,526,560,818,body,sub,29,4)
else
local y=521
if j.memory then y=paragraph(j.memory,526,y,823,muted,sub,28,2)+8 end
if v.jobHint then paragraph(v.jobHint,526,y,814,chalk,face(23),32,3)end
end
else
if v.opening then paragraph(v.opening[1],526,377,825,body,face(23),30,6)end
tag(v.nextJob or v.ledger,526,594,817,muted,em)
end
local choices={}
if live then
table.insert(choices,v.primary)
if v.retrySpawn then table.insert(choices,"Retry spawn")end
table.insert(choices,v.secondary)
end
table.insert(choices,"Letter")
local span=820/#choices
line(526,677,1355,677,muted,2)
for i,s in ipairs(choices)do
local hot=i-1==v.choice
local left=524+span*(i-1)
if hot and image then image("news-mark",left,686,span,72,.96,ochre)end
tag(s,left+6,704,span-12,if hot then ochre else body,face(30),.5)
end
return
end
if not v.opening then
paragraph(v.empty or v.jobHint,526,265,823,body,face(23),32,4)
return
end
local q=v.scroll
local pen,signature=chalk,ochre
sub=face(29)
local capacity,leading=9,35
q.capacity=capacity
if q.printed~=posted or q.language~=language or q.scale~=scale or q.font~=sub or q.text~=v.opening[1]or q.closed~=v.closing or q.aside~=v.aside or q.enclosure~=v.enclosure then
q.language=language
q.enclosure=v.enclosure
q.aside=v.aside
q.printed=posted q.scale=scale q.font=sub q.text=v.opening[1]q.closed=v.closing
local rows={}
local function push(s,c,align,space)
table.insert(rows,{s,c,align,space=space})
end
local function passage(text,c,align,brief)
local font=if c==signature then face(31)else sub
if translate then text=translate(text)end
local part=""
for gap,word in text:gmatch("(%s*)(%S+)")do
local t=if part=="" then word else part..gap..word
local split=gap:find("\n",1,true)or(brief and gap:find("  ",1,true))
if part~="" and(split or width(t,font,true)>818)then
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
push("Completion",signature,nil,true)
letter(v.closing)
end
local breaks,peak=0,1
for i=1,#rows-1 do
if rows[i].space then breaks+=1 end
if i>=capacity and rows[i-capacity+1].space then breaks-=1 end
peak=math.max(peak,breaks)
end
q.gap=math.min(10,math.floor((334-leading*capacity)/peak))
q.rows=rows q.last=math.max(0,#rows-capacity)
q.at=math.clamp(q.at,0,q.last)
end
local y=176
for i=q.at+1,math.min(#q.rows,q.at+capacity)do
local row=q.rows[i]
if row[2]==rule then dot(542,y+12,3,signature)dot(560,y+10,2,signature)
else label(row[1],526+(if row[2]==signature then 11 else 0),y,823,row[2],if row[2]==signature then face(31)else sub,if row[3]then 1 else nil,true)end
y+=leading+(if row.space then q.gap else 0)
end
if q.last>0 then
label((q.at+1).." - "..math.min(#q.rows,q.at+capacity).." of "..#q.rows,1157,104,206,signature,face(18),1)
end
if v.primary or q.at<q.last then return end
if j and v.closing then
tag(j.name,526,553,564,white,hand)
label("Earned    "..j.total,1096,558,275,mint,em,1)
label(j.site,526,601,539,body,sub)
label("Base fee   "..j.base,1096,601,275,muted,sub,1)
for i,s in ipairs(j.extras)do
label(s,526,637+(i-1)*28,845,if s:sub(1,4)=="Lost" then red elseif s:sub(1,7)=="Pending" then gold else mint,sub)
end
elseif v.place then
tag(v.row.name,526,551,856,white,hand)
label(v.place,526,597,856,body,face(23))
if v.amount then
label((if v.row.hunt then "Paid" elseif v.street then "Street" else "Base").."   /   $"..v.amount.." earned   /   "..v.count.." of 2 bonuses",526,642,855,mint,face(23))
end
end
local note=v.assessment or(not j and v.pending)or v.nextJob
if note then paragraph(note,526,704,846,if v.pending then gold else muted,sub,24,3)end
end
end)()

local CrewPanel=Extended.crewPanel

local Team=(function()
local Team={naming=4}
local tabs={"Recruit","Roster","Assignments","Name","Funds","Style"}
local function stage(w,i)
if w.war and w.war.site==i then return 1 end
if w.plan and w.plan.site==i then return 2 end
if w.bases[i].head.due then return 3 end
if i==w.hq then return 4 end
return 5
end
local status={"Under raid","Raid due","Vacant","Home"}
local function name(S,p)
return if S.displayName then S.displayName(p)else p.name
end
function Team.rosterName(s,span,font,width)
if#s<=16 or width(s,font)<=span then return s end
local first,last=s:match("^(%S+)%s+.-(%S+)$")
if not first then return s end
local both=first.." "..last
if both~=s and width(both,font)<=span then return both end
return first:match("^.[\128-\191]*")..". "..last
end
local perks={
Bold="Maximum accuracy",
Cautious="Takes half damage",
Loyal="Starts at 3x health, up to 4x at full Trust",
Hotheaded="Deals double damage",
Resourceful="Unlimited ammo, no reloads",
}
Team.perks=perks
local outlook={
Bold="Favors defense",Hotheaded="Favors defense",Resourceful="Favors income",
Cautious="Balances income and defense",Loyal="Strengthens defenses",
}
Team.management=outlook
local function personal(p,w,M)
return p.style or(if w.crewDress==2 then#M.styles else 1)
end
function Team.duty(g,id)
if not g or not id or g.active(id)~=id then return nil end
if g.pending and g.pending(id)then return "calling" end
return(g.condition and g.condition(id))or "ready"
end
function Team.count(g)
return if g and g.count then g.count()elseif g and g.active()then 1 else 0
end
local states={calling="On the way",down="Down   /   First aid",spent="Down   /   Aid used",treating="Receiving first aid",ready="On duty"}
function Team.orders(S,p,prior)
local a=S.guard.actor and S.guard.actor(p.uid)
if not a then return end
local glass=S.guard.window and S.guard.window(p.uid)
local car=a.ride and a.ride.car
local seat=a.ride and a.ride.seat
if prior and prior.actor==a and prior.waiting==a.waiting and prior.holdFire==a.holdFire
and prior.defensive==a.defensive and prior.returning==p.guardReturn
and prior.glass==glass and prior.car==car and prior.seat==seat then return prior end
return{
actor=a,waiting=a.waiting,holdFire=a.holdFire,defensive=a.defensive,
returning=p.guardReturn,glass=glass,car=car,seat=seat,
{cmd=if a.waiting then "follow" else "wait",label=if a.waiting then "Follow" else "Wait",
note=if a.waiting then "Waiting here" else "Following you",
hint="Wait keeps this guard here. Follow brings them back to you."},
{cmd="hold",label="Hold fire",on=a.holdFire==true,note="Keep weapons down",
hint="Hold fire stops this guard from shooting. Turn it off to resume their usual orders."},
{cmd="defensive",label="Defensive only",on=a.defensive==true,note="Respond to attacks only",
hint="Ignore passing rivals until someone attacks. Hold fire takes priority."},
{cmd="persist",label="Rejoin after load",on=p.guardReturn==true,note="Remember this assignment",
hint="Call this guard again when you load this campaign. Dismissing them cancels it."},
{cmd="window",label=if glass==nil then "Passenger window" elseif glass then "Raise window" else "Lower window",
note=if glass==nil then "Car seat required" else "This passenger only",
disabled=glass==nil,car=car,seat=seat,glass=glass,
hint="Use the window beside this guard in a supported passenger seat."},
{cmd="dismiss",label="Dismiss bodyguard",note="Return to reserve",
hint="End this assignment. You can call them again from the roster."},
}
end
function Team.issue(S,w,p,order,save)
if order.disabled or Team.duty(S.guard,p.uid)~="ready" then return false,"Their condition changed." end
local cmd=order.cmd
if cmd=="window" then
local a=S.guard.actor(p.uid)
local ride=a and a.ride
if not ride or ride.car~=order.car or ride.seat~=order.seat or S.guard.window(p.uid)~=order.glass then
return false,"Passenger seat changed."
end
end
if cmd=="dismiss" then return S.guard.request(p,false)end
if cmd=="persist" then return S.crew.persist(w,p,save)end
return S.guard.command(p.uid,cmd)
end
function Team.fit(t,M,w,p,save,key)
local q=M.suppressorQuote(w,p)
t.good=false
if q.why then t.confirm=nil t.msg=q.why return end
if key~=q.key then t.confirm=nil t.msg="Kit or reserves changed. Review the price." return end
if q.price>0 and t.confirm~=q.key then
t.confirm=q.key
t.msg="Buy suppressor   /   "..q.weapon.."   /   $"..q.price.."?"
return
end
t.confirm=nil
t.good,t.msg=M.suppressor(w,p,q.key,save)
end
local function refresh(t,w,S,C,journal,selectId)
local M=S.crew
local rows={}
local roster=M.list(w)
local function append(p,site)
table.insert(rows,{id=p.uid,p=p,site=site})
end
if t.posting then
local p,at=M.find(w,t.posting)
local status=Team.duty(S.guard,t.posting)
if not p or status and status~="ready" or(status=="ready")~=(t.orders==true)then
selectId=t.posting t.posting=nil t.orders=nil t.tab=2 t.at=1 p=nil
end
if p then
local sites=S.command(w,C.player)
local function post(i)
if i and i~=at then table.insert(rows,{id=i,p=p,site=i,from=at,prior=w.bases[i].head.uid})end
end
if t.orders then
t.orderRows=Team.orders(S,p,t.orderRows)
for n in ipairs(t.orderRows or{})do
table.insert(rows,{id=-n,p=p,site=0,from=0,order=n})
end
elseif at==0 and S.guard then
table.insert(rows,{id=-1,p=p,site=0,from=0,duty=true})
post(sites[1])
table.insert(rows,{id=-2,p=p,site=0,from=0,key="style",pick=personal(p,w,M)})
table.insert(rows,{id=-3,p=p,site=0,from=0,key="arm",pick=p.arm or 1})
if M.suppressorQuote then table.insert(rows,{id=-4,p=p,site=0,from=0,fit=true})end
for n=2,#sites do post(sites[n])end
else for _,i in ipairs(sites)do post(i)end end
if not t.orders then table.insert(rows,{id=0,p=p,site=0,from=at})end
end
end
if not t.posting then
if t.tab==1 and#roster<M.capacity(w)then
local function consider(r)
local p=M.offer(w,r)
if p then append(p,0)end
end
for _,r in ipairs(w.links or{})do
if r.peace or r.ally then consider(journal:lookup(r.uid))end
end
for _,r in ipairs(journal:introductions(36))do consider(r)end
elseif t.tab==2 then
for _,r in ipairs(roster)do append(r.person,r.site)end
for _,i in ipairs(S.command(w,C.player))do
local p=w.bases[i].head
if not p.originCrew and not p.due and not p.fallen then
table.insert(rows,{id=p.uid,p=p,site=i,localStaff=true})
end
end
elseif t.tab==3 then
t.owned=S.command(w,C.player)
local b=t.manage and w.bases[t.manage]
if b and b.owner==C.player then
local i=t.manage
local head=b.head
local function option(id,kind,p,from)
table.insert(rows,{id=id,site=i,kind=kind,p=p,prior=head.uid,from=from or 0})
end
for _,r in ipairs(roster)do
if r.site==0 and not Team.duty(S.guard,r.person.uid)then
option(r.person.uid,"Assign",r.person)
end
end
if t.operation then
for _,r in ipairs(roster)do
if r.site>0 and r.site~=i and not Team.duty(S.guard,r.person.uid)then
option(r.person.uid,"Assign",r.person,r.site)
end
end
end
if head.originCrew and not head.due then option(-1,"Recall",head)end
if not t.operation then option(-2,"Home")end
else
t.manage=nil
for _,i in ipairs(t.owned)do
table.insert(rows,{id=i,site=i,priority=stage(w,i),rate=M.rate(w,i),label=C.sites[i].label})
end
table.sort(rows,function(a,b)
if a.priority~=b.priority then return a.priority<b.priority end
if a.rate~=b.rate then return a.rate>b.rate end
if a.label~=b.label then return a.label<b.label end
return a.id<b.id
end)
end
end
end
if t.tab==5 then
rows={{id=1},{id=2},{id=3}}
if Extended and Extended.archive and Extended.archive.enabled(w)then rows[4]={id=4}end
end
if t.tab==6 then
for n,opt in ipairs(M.options)do
local pick=if opt.items[w[opt.key]]then w[opt.key]else 1
rows[n]={id=n,label=opt.label,items=opt.items,pick=pick,current=pick}
end
table.insert(rows,{id=#rows+1,label="Bodyguard kits",items=M.arms,pick=1,kit=true})
end
t.rows=rows t.total=#roster t.limit=M.capacity(w)t.seq=w.seq
t.raid=w.war and w.war.site t.plan=w.plan and w.plan.site
t.at=math.clamp(t.at,1,math.max(1,#rows))
for n,r in ipairs(rows)do if r.id==selectId then t.at=n break end end
t.confirm=nil
end
function Team.open(w,S,C,journal,section)
local t={at=1,tab=section or(if#S.crew.list(w)>0 then 2 else 1)}
refresh(t,w,S,C,journal,S.guard and S.guard.active())
return t
end
function Team.forSite(w,S,C,journal,i)
if not w.bases[i]or w.bases[i].owner~=C.player then return end
local t={at=1,tab=3,manage=i,operation=true}
refresh(t,w,S,C,journal)
return t
end
function Team.back(t)
if t.tab==6 and t.cursor==6 then return false end
if t.cursor then t.cursor=nil t.preview=nil return true end
if t.confirm then t.confirm=nil t.msg=nil return true end
if t.tab==6 then t.cursor=6 t.seq=nil t.msg=nil return true end
if t.operation then return false end
if t.manage then
t.restore=t.manage t.manage=nil t.at=t.prior or 1 t.msg=nil t.seq=nil
return true
end
if not t.posting then return false end
t.posting=nil t.orders=nil t.at=t.prior or 1 t.msg=nil t.seq=nil
return true
end
function Team.input(t,w,S,C,journal,dx,dy,enter,save,refreshIdentity)
if dx~=0 then t.payoutReview=nil end
if(dx~=0 or dy~=0)and t.confirm then t.confirm=nil t.msg=nil end
if t.tab==6 and not t.cursor then
local M,r=S.crew,t.rows[t.at]
if dx~=0 then
r.pick=(r.pick-1+dx)%#r.items+1
t.msg=nil
elseif dy~=0 then
r.pick=r.current or 1
if t.at==1 and dy<0 then t.cursor=6 else t.at=math.clamp(t.at+dy,1,#t.rows)end
t.msg=nil
elseif enter then
if r.kit then
local q=M.kitQuote(w,r.pick)
if t.confirm then
t.good,t.msg=M.kit(w,r.pick,t.confirm,save)
t.confirm=nil
elseif q.why then t.good=false t.msg=q.why
else
t.confirm=q.key
t.msg="Equip "..#q.rows.." hires with "..r.items[r.pick].label.." for $"..q.price.." total?"
end
elseif r.pick~=r.current then
t.good,t.msg=M.identityChoice(w,r.id,r.pick,save)
if t.good then
r.current=r.pick
if refreshIdentity then refreshIdentity()end
else r.pick=r.current end
end
end
return
end
if dx~=0 and t.posting then
local r=t.rows[t.at]
if r and r.key then
local choices=if r.key=="style" then S.crew.styles else S.crew.arms
r.pick=(r.pick-1+dx)%#choices+1
t.msg=nil
end
return
end
if dx~=0 and not t.posting and not t.manage then
t.cursor=((t.cursor or t.tab)-1+dx)%#tabs+1
t.preview=nil
if t.cursor~=t.tab then
t.preview={tab=t.cursor,at=1}
refresh(t.preview,w,S,C,journal,if t.cursor==2 and S.guard then S.guard.active()else nil)
end
elseif t.cursor then
if enter and t.cursor~=Team.naming then
if t.preview then
local row=t.preview.rows[t.preview.at]
t.tab=t.cursor t.at=t.preview.at t.msg=nil
refresh(t,w,S,C,journal,row and row.id)
end
t.cursor=nil t.preview=nil
end
elseif dy<0 and t.at==1 and not t.posting and not t.manage then
t.cursor=t.tab
elseif dy~=0 then
t.at=math.clamp(t.at+dy,1,math.max(1,#t.rows))t.msg=nil t.confirm=nil
elseif enter then
local r=t.rows[t.at]
if not r then return end
local M=S.crew
local ok,msg,selectId
if t.posting then
local p,at=M.find(w,t.posting)
selectId=t.posting
if not p or at~=r.from or(r.site>0 and w.bases[r.site].head.uid~=r.prior)then
msg="This assignment has changed."
elseif r.order then
if not r.action or r.action.disabled then return end
ok,msg=Team.issue(S,w,p,r.action,save)
if r.action.cmd~="dismiss" or not ok then t.good,t.msg=ok,msg return end
elseif Team.duty(S.guard,p.uid)then
msg="Dismiss this bodyguard first."
elseif r.duty then
if Team.count(S.guard)>=2 then t.good=false t.msg="Two bodyguards on duty" return end
ok,msg=S.guard.request(p)
elseif r.fit then
Team.fit(t,M,w,p,save,r.fitKey)
return
elseif r.key then
local price=if r.key=="arm" then M.cost(p,r.pick)else 0
if price>0 and t.confirm~=r then
t.confirm=r
t.msg="Spend $"..price.." of $"..w.families[C.player].funds.." in reserves for "..name(S,p).."?"
return
end
t.confirm=nil
t.good,t.msg=M.equip(w,p,r.key,r.pick,save)
return
elseif r.site>0 then
ok,msg=M.assign(w,p.uid,r.site)
elseif at>0 then
ok,msg=M.recall(w,at)
elseif not t.confirm then
t.confirm=true t.msg="Release "..name(S,p).."? This ends their place on your roster."
return
else
ok,msg=M.release(w,p.uid)
end
if ok then t.posting=nil t.orders=nil t.at=t.prior end
elseif t.tab==1 then
local cost=M.budget(w)
if t.confirm~=r.id or t.seq~=w.seq then
t.confirm=r.id
t.msg="Sign "..name(S,r.p).." for $"..cost.signing.."? Wages are $"..cost.wage.." per cycle, even in reserve."
return
end
ok,msg=M.hire(w,journal:lookup(r.id))
if ok then t.tab=2 selectId=r.id end
elseif t.tab==2 and r.localStaff then
local b=w.bases[r.site]
if b and b.owner==C.player and b.head.uid==r.id and not b.head.originCrew and not b.head.due and not b.head.fallen then
t.tab=3 t.at=1 t.msg=nil
refresh(t,w,S,C,journal,r.site)
return
end
msg="This assignment has changed."
elseif t.tab==2 then
local p,at=M.find(w,r.id)
if not p or at~=r.site then msg="This assignment has changed."
elseif r.status~=Team.duty(S.guard,r.id)then msg="Their condition changed."
elseif r.status and r.status~="ready" then
if r.status~="down" and r.status~="calling" then return end
ok,msg=S.guard.request(p,r.status=="down")
if ok and r.status=="down" then msg=nil end
else
t.orders=r.status=="ready"
t.posting=r.id t.prior=t.at t.at=1 t.msg=nil
refresh(t,w,S,C,journal)
if t.rows[1]and t.rows[1].duty and t.rows[2].site>0 then t.at=2 end
return
end
selectId=r.id
elseif t.manage then
local i=t.manage
selectId=i
local b=w.bases[i]
if not b or b.owner~=C.player or b.head.uid~=r.prior then
msg="This assignment has changed."
elseif t.operation and(t.confirm~=r.id or t.seq~=w.seq)then
t.confirm=r.id
t.msg=if r.kind=="Recall" then "Recall "..name(S,r.p).." to reserve?"
else "Assign "..name(S,r.p).." to "..C.sites[i].label.."?"
return
elseif r.kind=="Assign" then
local p,at=M.find(w,r.id)
if not p or at~=r.from then msg="This assignment has changed."
elseif Team.duty(S.guard,r.id)then msg="Dismiss this bodyguard first."
else ok,msg=M.assign(w,r.id,i)end
elseif r.kind=="Recall" then ok,msg=M.recall(w,i)
else ok,msg=M.home(w,i)end
if t.operation then selectId=r.id else t.manage=nil t.at=t.prior end
else
t.manage=r.id t.prior=t.at t.at=1 t.msg=nil
refresh(t,w,S,C,journal)
return
end
refresh(t,w,S,C,journal,selectId)
t.msg=msg t.good=ok
return ok
end
end
local function comparison(w,S,C,p,i,from)
local M=S.crew
local recall=i==0
if recall then i=from end
local function column(q)
local rate,defense=M.output(w,i,q)
return{name=if not q then "New foreman" elseif q.due then "Vacant" else name(S,q),
trait=if q and not q.due then q.trait else nil,trust=q and q.trust,
income=rate,defense=defense+M.personal(w,q,true)}
end
local b=w.bases[i]
local c={site=C.sites[i].label,protected=M.protected(w,i),before=column(b.head),
after=column(if recall then M.relief(b)else p)}
if recall then c.note=name(S,p).." returns to reserve."
elseif b.head.originCrew then c.note=name(S,b.head).." returns to reserve."
elseif b.head.due then c.note="This fills the vacant post."
else c.note="The current foreman steps aside." end
if not recall and from>0 then
local prev=w.bases[from]
local relief=M.relief(prev)
local rate,defense=M.output(w,from,relief)
c.from=C.sites[from].label
c.money=rate-M.rate(w,from)
c.points=if M.protected(w,from)then nil else defense+M.personal(w,relief,true)-M.defense(w,from)-M.personal(w,p,true)
end
return c
end
function Team.view(v,t,w,S,C,journal)
local cursor=t.cursor
t=t.preview or t
local g=S.guard
local active=g and g.active()
local guards=Team.count(g)
local second
if guards>1 then
if t.second and t.second~=active and g.active(t.second)==t.second then second=t.second
else
local ids=g.ids()
second=if ids[1]==active then ids[2]else ids[1]
end
end
local duty=Team.duty(g,t.posting)
if t.seq~=w.seq or t.active~=active or t.second~=second or t.orders and duty~="ready" or t.tab==3 and(t.raid~=(w.war and w.war.site)or t.plan~=(w.plan and w.plan.site))then
local row=t.rows[t.at]
if t.seq~=w.seq or not active then t.msg=nil end
t.active=active t.second=second
refresh(t,w,S,C,journal,t.restore or row and row.id)
t.restore=nil
end
local M=S.crew
local r=t.rows[t.at]
t.orderRows=if t.orders and r then Team.orders(S,r.p,t.orderRows)else nil
local state=r and t.tab==2 and not t.posting and Team.duty(g,r.id)
if r and r.status and r.status~=state then t.msg=nil end
local a={name=C.groups[C.player].label,tab=t.tab,cursor=cursor,posting=t.posting,rows={},n=#t.rows,at=t.at,
count=t.total.." / "..t.limit,home=w.hq and C.sites[w.hq].label,
msg=t.msg,good=t.good and not t.confirm,confirm=t.confirm,active=active,guards=guards,orders=t.orders,wait=M.homeWait(w)}
a.crest=C.groups[C.player].crest a.tint=C.groups[C.player].tint
v.team=a a.manage=t.manage and C.sites[t.manage].label a.operation=t.operation
v.back=if t.confirm then "Cancel" elseif t.operation then "Actions" elseif t.posting then "Roster" elseif t.manage then "Assignments" elseif t.tab==6 and not t.cursor then "Crew" else "Wall"
if t.tab==5 then return end
if t.tab==6 then
for _,u in ipairs(t.rows)do
local selected=u.items[u.pick]
table.insert(a.rows,{label=u.label,choice=selected.label or selected[1],at=u.pick,total=#u.items,
changed=not u.kit and u.current~=u.pick})
end
local hue=M.palette[t.rows[1].pick]
local badge=M.marks[t.rows[2].pick]
local card={tint=M.rgb(hue[2]),art=badge[2],palette=M.palette,swatch=t.rows[1].pick,marks=M.marks,
mark=t.rows[2].pick,look=t.rows[3].pick,all=t.rows[4].pick==2,balance=w.families[C.player].funds}
a.style=card
if r.kit then
local q=M.kitQuote(w,r.pick)
card.quote={count=#q.rows,buy=q.buy,price=q.price,why=q.why}
if not q.why then v.primary=if t.confirm then "Confirm" else "Review" end
elseif r.pick~=r.current then v.primary="Apply" end
return
end
local first=math.clamp(t.at-3,1,math.max(1,#t.rows-6))
a.first=first
if t.tab==Team.naming then
a.title="Rename your crew"
a.hint="Select up to 22 characters with the on-screen keys. Choose Save to update the name on the map."
return
end
if not t.posting and(t.tab==1 or t.tab==2)then
a.budget=M.budget(w)
if t.tab==1 and r then a.after=M.budget(w,true)end
end
for k=first,math.min(first+6,#t.rows)do
local u=t.rows[k]
local i,p=u.site,u.p
local row={active=k==t.at}
if t.manage then
if u.kind=="Home" then
row.label=if i==w.hq then "Current Home" elseif w.hq then "Move Home here" else "Set as Home"
row.note=M.homeBlock(w,i)or "Protect this site from raids for at least 24 hours"
elseif u.kind=="Recall" then
row.label="Recall "..name(S,p)row.note="Return this manager to reserve"
else
row.label=name(S,p)row.tag=p.trait
row.note=(if u.from>0 then C.sites[u.from].label else "Reserve").."   /   Trust "..p.trust.." of 5"
row.rate=M.output(w,i,p)
end
elseif t.posting or t.tab==3 then
if u.order then
local order=t.orderRows[u.order]
u.action=order
row.label=order.label row.note=order.note
if order.on~=nil then row.tag=if order.on then "On" else "Off" end
elseif u.fit then
local q=M.suppressorQuote(w,p)
u.fitKey=q.key u.quote=q
row.label=if q.why then "Suppressor" else q.label
row.note=q.why or q.weapon
row.tag=if q.why then nil elseif q.price>0 then "$"..q.price elseif q.selected then "On" else "Off"
elseif u.duty then
row.label="Bring as bodyguard"
row.tag=guards.." / 2"
row.note=if guards>=2 then "Two bodyguards on duty" else "Wages stay at $"..M.budget(w).wage.." per cycle"
elseif u.key then
local style=u.key=="style"
row.label=if style then "Appearance" else "Bodyguard weapon"
row.note="Left / Right    "..(if style then M.styles[u.pick]else M.arms[u.pick].label)
local cost=if style then 0 else M.cost(p,u.pick)
local selected=if style then personal(p,w,M)else p.arm or 1
row.tag=if selected==u.pick then "Selected" elseif cost>0 then "$"..cost else "Available"
elseif i>0 then
local b=w.bases[i]
row.label=C.sites[i].label
row.note=if b.head.due then "Vacant" else name(S,b.head)
row.rate=M.rate(w,i)
row.position=if b.head.due then "Vacant" elseif b.head.originCrew then "Manager" else "Foreman"
row.tag=status[stage(w,i)]or row.position
else
row.label=if u.from>0 then "Recall to reserve" else "Release from crew"
row.note=if u.from>0 then "Leave this post" else "Free a place on the roster"
end
elseif u.localStaff then
row.label=name(S,p)row.tag="Foreman" row.note=C.sites[i].label row.owner=C.player
else
u.status=Team.duty(g,p.uid)
row.label=name(S,p)row.tag=if u.status then "BODYGUARD" else p.trait
if t.tab==2 then
local _,extra=M.role(p)
if not u.status then
row.tag=if i>0 then "MANAGER" else "RESERVE"
if i==0 then row.detail=p.trait end
end
row.flow=(if i>0 then extra*M.multiplier(w)else 0)-a.budget.wage
end
row.note=if t.tab==1 then(if p.originCrew=="Civilian" then "Local" else C.groups[p.originCrew].label)
elseif i>0 then C.sites[i].label..(if i==w.hq then "   /   Home" else "")
else states[u.status]or "Reserve"
if t.tab==2 and S.runs and S.runs.busy(w,p.uid)then
row.tag="BUSY" row.note="On delivery" row.detail="Courier"
end
row.owner=if t.tab==1 then p.originCrew else C.player
end
table.insert(a.rows,row)
end
if not r then
if t.operation then
a.title="No available crew"
a.hint="Recruit a member in Crew or dismiss your bodyguard to free them for an assignment."
return
end
a.title=if t.tab==3 then "No operations yet" elseif t.tab==2 then "Build your crew"
elseif t.total==t.limit then "Crew at capacity" else "No recruits yet"
a.hint=if t.tab==3 then "Once your crew takes over a site, make it Home to prevent raids and double the manager's Trust growth. You can move Home once per in-game day."
elseif t.tab==2 then "Move left to Recruit to see who is willing to join."
elseif t.total==t.limit then "Recall a manager if needed, then release a reserve from Roster to free a place."
else "Greet a local so People records the introduction. A former rival can also join after a peaceful reunion, once they are off duty and free of senior posts."
return
end
local i,p=r.site,r.p
if r.localStaff then
a.title=name(S,p)a.localSite=C.sites[i].label
a.trait=p.trait a.income=M.rate(w,i)
a.defense=M.defense(w,i)+M.personal(w,p,true)
v.primary="View site"
return
end
if p then
a.title=name(S,p)
a.trait,a.income,a.defense=M.role(p)
a.income*=M.multiplier(w)
a.defense+=M.personal(w,p,true)
a.trust=p.trust a.perk=perks[p.trait]a.managing=i>0 and not t.posting
a.health=M.guardHealth(p)
a.guardGod=w.options and w.options.sbGod
a.cycles=math.ceil((4-(p.trustProgress or 0))/M.trustStep(w,i))
a.owner=if t.tab==1 and not t.posting then p.originCrew else C.player
a.source=if a.owner=="Civilian" then "Local" else C.groups[a.owner].label
end
if t.manage and r.kind~="Home" then
a.compare=comparison(w,S,C,p,if r.kind=="Recall" then 0 else i,if r.kind=="Recall" then i else r.from)
v.primary=if t.confirm then "Confirm" else r.kind
elseif r.order then
a.guardChoice=true a.aim=M.guardAim(p,w)
a.hint=r.action.hint
v.primary=if r.action.disabled then nil elseif r.action.on~=nil then(if r.action.on then "Turn off" else "Turn on")else r.action.label
elseif r.fit then
a.guardChoice=true a.aim=M.guardAim(p,w)
local q=r.quote
a.hint=q.why or "Use crew reserves to buy a suppressor for this hire and weapon."
v.primary=if q.why then nil elseif t.confirm then "Confirm" elseif q.price>0 then "Buy $"..q.price else q.label
elseif r.key then
a.adjustable=true
a.guardChoice=true a.aim=M.guardAim(p,w)
if r.key=="style" then
a.hint="Left / Right to choose. Crew look follows Style. Original restores this recruit's saved appearance on their next call or assignment."
v.primary="Choose look"
else
a.hint="Left / Right to choose a weapon. Purchases use crew reserves and stay with this recruit for future bodyguard calls."
local cost=M.cost(p,r.pick)
v.primary=if t.confirm then "Confirm" elseif cost>0 then "Buy $"..cost else "Equip"
end
elseif r.duty then
a.guardChoice=true a.aim=M.guardAim(p,w)
a.hint=if guards>=2 then "Dismiss one guard before calling another."
else "Bring up to two reserves. Complete a contract together to earn Trust. Death is permanent."
if guards<2 then v.primary="Bring as bodyguard" end
elseif t.posting then
if i>0 or r.from>0 then a.compare=comparison(w,S,C,p,i,r.from)end
if i>0 then
v.primary="Assign"
else
a.hint=if r.from>0 then "Recall from "..C.sites[r.from].label..". You can assign a new post later." else "Release this recruit from your crew. Their history stays in People."
v.primary=if r.from>0 then "Recall" elseif t.confirm then "Confirm" else "Release"
end
elseif t.tab==1 then
a.hint=if a.budget.gross==0 then "No operation income yet. Signing fees wait for your first earnings."
else "Recruits start in reserve. Only managers raise site income."
v.primary=if t.confirm then "Sign $"..a.budget.signing else "Review offer"
elseif t.tab==2 then
a.deployed=state~=nil
a.aim=M.guardAim(p,w)
if not a.deployed then state=nil end
a.hint=if state=="down" then "Down but alive. Get within 3.5 m on foot and use first aid. One attempt per call."
elseif state=="calling" then "Joining you in free roam. Give them room to arrive."
elseif state=="treating" then "Checking for recovery. Stay close and protect your bodyguard."
elseif state=="spent" then "First aid used. Protect them until they recover. Death is permanent."
elseif a.deployed then "Issue orders or dismiss this guard. Complete a contract together to earn Trust."
elseif i~=0 then "You hired this manager to run "..C.sites[i].label..". They earn wages and build Trust. Recall them for bodyguard duty."
else "Choose Manage to assign a site, change their look or weapon, or call them as a bodyguard."
if state=="down" then v.primary="First aid"
elseif state=="calling" then v.primary="Cancel call"
elseif a.deployed and state=="ready" then v.primary="Orders"
elseif not a.deployed then v.primary="Manage" end
else
local head=w.bases[i].head
a.title=C.sites[i].label a.held=i==w.hq
a.site=i a.owned=t.owned a.sites=C.sites
a.foreman=if head.due then "Vacant" else name(S,head)
a.income=M.rate(w,i)
a.block=M.homeBlock(w,i)
a.stage=stage(w,i)
a.status=status[a.stage]or "Operating"
a.position=if head.due then "Vacant" elseif head.originCrew then "Manager" else "Foreman"
a.managerTrait=not head.due and head.trait
a.managerTrust=not head.due and head.trust
a.defense=M.defense(w,i)+M.personal(w,head,true)
a.inReserve=0
for _,q in ipairs(w.crew or{})do if not Team.duty(g,q.uid)then a.inReserve+=1 end end
if not t.manage then v.primary="Manage site"
elseif not a.block then v.primary=if w.hq then "Move Home" else "Set Home" end
end
end
return Team
end)()

local validLabel=(function()
return function(s)
local i=1
while i<=#s do
local a=string.byte(s,i)
i+=1
if a<128 then continue end
if a<194 or a>244 then return false end
local n=if a<224 then 1 elseif a<240 then 2 else 3
if i+n-1>#s then return false end
local b=string.byte(s,i)
if(a==224 and b<160)or(a==237 and b>=160)or(a==240 and b<144)or(a==244 and b>=144)then return false end
for j=i,i+n-1 do
local c=string.byte(s,j)
if c<128 or c>191 then return false end
end
i+=n
end
return true
end
end)()

local LocalNews=(function()
local areas={
{"Ambrosia",-2677,3249},{"Balsero",-2864,781},{"Big Mud",-4240,4356},
{"Big Pine",-4700,-2461},{"Buckskin Swamp",-4225,923},{"Dalton Island",1772,-888},
{"Downtown",36,135},{"Draper Island",-7413,5068},{"Gloriana Key",673,-1839},
{"Hamlet",-2238,-3329},{"La Perle",-637,1945},{"Leaf Links Golf Course",764,2309},
{"Manatees Stadium",-1545,-210},{"Millport",-735,6164},{"Moreau Sawmill",-3520,7559},
{"Mount Hailes Golf Course",-1137,5274},{"Ocean Beach",1420,1321},{"Port Gellhorn",-5613,5045},
{"Salton",-1328,-424},{"Vice Beach",1353,2246},{"Vice City Airport Central",-2208,150},
{"Waning Sands",-293,3651},
}
local wildlife={
["0XCC163C23E5B4C53A"]="Alligator",["0X4F1EA219DAA1FD01"]="Crocodile",
["0XB6F798137791350D"]="Crocodile",["0X886820B8B82C3E9E"]="Crocodile",
["0XF5D268E5D381D898"]="Burmese python",
}
local function valid(n,low,high)
return type(n)=="number" and n>=low and n<=high
end
local function point(x,y,z)
return valid(x,-10156,4712)and valid(y,-8574,10742)and valid(z,-1000,3000)
end
local function near(a,x,y,z,r)
return(a.x-x)^2+(a.y-y)^2+(a.z-z)^2<=r*r
end
local function nearby(x,y)
local best,range=nil,300^2
for _,q in ipairs(areas)do
local d=(x-q[2])^2+(y-q[3])^2
if d<range then best,range=q[1],d end
end
return best
end

return function(S,w,rt,call)
local desk={}
local last=w.press or{}
local latest=-math.huge
for _,e in ipairs(w.news)do
if e.localReport and e.time then last[e.who]=math.max(last[e.who]or 0,e.time)end
end
for _,at in pairs(last)do latest=math.max(latest,at)end
local function ready(kind)
return w.t-latest>=1200 and(not last[kind]or w.t-last[kind]>=3600)
end
local function publish(kind,title,place,text,context)
local e={who=kind,time=math.floor(w.t),world=math.floor(w.world),place=place,
headline=title,text=text,context=context,localReport=true}
S.fileReport(w,e)
last[kind]=w.t latest=w.t w.press=last
return e
end
local function clock()
local h=call("CLOCK::GET_CLOCK_HOURS","->i32")
local m=call("CLOCK::GET_CLOCK_MINUTES","->i32")
if not valid(h,0,23)or not valid(m,0,59)then return end
return string.format("%d:%02d %s",(h+11)%12+1,m,if h>=12 then "PM" else "AM")
end
local function when()
local stamp=clock()
return if stamp then " at "..stamp else ""
end
local function address(x,y,z)
local area=nearby(x,y)
local street,cross=buffer.create(16),buffer.create(16)
call("PATH::GET_STREET_NAME_AT_COORD","v3,buf,buf->",x,y,z,street,cross)
local key=buffer.readu32(street,0)
local name
if key~=0 and key~=4294967295 then
local out=buffer.create(256)
local n=call("VISE::_GET_TEXT_LABEL","u32,buf,i32->i32",key,out,256)
if valid(n,2,42)then
local word=buffer.readstring(out,0,n)
if word:find("%a")and not word:find("[%c~|_<>]")and validLabel(word)
and not word:find("^0[xX]")and word:lower()~="null" and word:lower()~="unknown" then name=word end
end
end
local label=name or area
local where=if label then "near "..label else "in Leonida"
return label or "Leonida",where,name
end
function desk.road(x,y,z)
local _,_,name=address(x,y,z)
return name
end
function desk.spotted(h,uid,x,y,z,place)
if not point(x,y,z)then return end
local d=math.floor(math.sqrt((x-rt.x)^2+(y-rt.y)^2+(z-rt.z)^2)+.5)
local activity=if call("PED::IS_PED_SHOOTING","h->b",h)==true then "Firing a weapon"
elseif call("PED::IS_PED_FLEEING","h->b",h)==true then "Fleeing"
elseif call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",h,false,false,false)==true then "In a vehicle"
elseif call("WEAPON::IS_PED_ARMED","h,i32->b",h,4)==true then "Carrying a firearm"
elseif call("TASK::IS_PED_RUNNING","h->b",h)==true then "Running"
else "On foot"
local key=string.format("%.0f",uid)
local prior=w.sightings or ""
local times=tonumber(prior:match("~"..key.."|(%d+)|"))or 0
local stamp=clock()or ""
local location=place or address(x,y,z)
if activity=="In a vehicle" and Extended then
Extended.vehicles.observe(w,uid,h,call,location,rt)
end
local entry=table.concat({key,math.min(times+1,999),location,stamp,d,activity},"|")
local rows={"~"..entry}
for row in prior:gmatch("~([^~]+)")do
if row:match("^(%d+)|")~=key then table.insert(rows,"~"..row)end
if#rows>=64 then break end
end
w.sightings=table.concat(rows)
end
function desk.notes(uid)
if not w.sightings then return end
local key=string.format("%.0f",uid)
local n,place,stamp,d,activity=w.sightings:match("~"..key.."|(%d+)|([^|~]+)|([^|~]*)|(%d+)|([^~]+)")
if not n then return end
local text=activity.." at "..d.." m"..(if stamp~="" then " around "..stamp else "").."."
if n~="1" then text..=" Spotted "..n.." times." end
return{where=place,text=text}
end
local function update(e,body)
e.context="Update"..when().."   /   "..body
rt.newsWritten=nil
end

local state={}
local function observe(kind,active,clear,radius,clearRadius)
local a=state[kind]
local x,y,z=rt.x,rt.y,rt.z
if a and radius and not near(a,x,y,z,radius)then a=nil state[kind]=nil end
if a and a.story then
if clear and clearRadius and not near(a,x,y,z,clearRadius)then state[kind]=nil return end
a.quiet=if clear then a.quiet+1 else 0
if a.quiet>=3 then state[kind]=nil return a,false end
return
end
if not active or not ready(kind)then state[kind]=nil return end
if not a then
a={x=x,y=y,z=z,count=0,quiet=0,first=clock(),area=nearby(x,y)}
state[kind]=a
end
a.count+=1
return a,true
end
local function weather(rain)
if not valid(rain,0,1)then state.Weather=nil return end
local a,start=observe("Weather",rain>=.75,rain<=.01,nil,200)
if not a then return end
if not start then
update(a.story,"The rain has cleared near "..a.story.place..".")
return
end
if not a.area then
a.area=nearby(rt.x,rt.y)
a.x,a.y,a.z,a.first,a.count=rt.x,rt.y,rt.z,clock(),1
return
end
if a.count<9 then return end
local km=math.sqrt((rt.x-a.x)^2+(rt.y-a.y)^2)/1000
if km<2 then return end
local finish=nearby(rt.x,rt.y)
if not finish or finish==a.area then return end
local span=math.floor(km*10)/10
local body="It was already pouring near "..a.area..(if a.first then " at "..a.first else "").."."
a.story=publish("Weather","No outrunning this downpour",finish,
body.." Some "..span.." km away, it was still coming down near "..finish..when()..
". If the plan was to drive out of the rain, that was the wrong direction.")
a.x,a.y,a.z=rt.x,rt.y,rt.z
end
local function fire(count,rain)
if not valid(count,0,10000)then state.Fire=nil return end
local a,start=observe("Fire",count>=3,count==0,12,12)
if not a then return end
if not start then
update(a.story,"There are no longer any visible flames at the scene.")
return
end
if a.count==1 then a.initial=count end
a.wet=if valid(rain,.60,1)then(a.wet or 0)+1 else 0
local soaking=a.wet>=5
if a.count<5 or not(soaking or count>=math.max(10,a.initial*3))then return end
local place,where=address(rt.x,rt.y,rt.z)
if place=="Leonida" then return end
local first=if a.first then " at "..a.first else ""
local title=if soaking then "Fire burns through driving rain" else "Flames spread in tight quarters"
local body=if soaking then "Anyone counting on the weather to put out the fire "..where.." was in for a wait. The downpour showed no sign of letting up"..when()..". Neither did the flames."
else "Several pockets of fire were spotted "..where..first..". A second look"..when().." turned up at least three times as many in the same patch of ground."
a.story=publish("Fire",title,place,body)
end
local function police(level)
if not valid(level,0,5)or level%1~=0 then state.Search=nil return end
local a,start=observe("Search",level>=4,level==0)
if not a then return end
if not start then
update(a.story,"The search is over.")
return
end
if a.count==1 then
a.origin=address(a.x,a.y,a.z)
a.car=rt.car~=nil
return
end
local km=math.sqrt((rt.x-a.x)^2+(rt.y-a.y)^2)/1000
if a.count<5 or km<.8 or a.origin=="Leonida" then return end
local place=address(rt.x,rt.y,rt.z)
if place=="Leonida" or place==a.origin then return end
local first=if a.first then " at "..a.first else ""
local title="Manhunt reaches "..place
local body="A police search near "..a.origin..first.." had reached "..place.." by "..(clock()or "the next report").."."
if a.car and not rt.car and call("PED::IS_PED_ON_FOOT","h->b",rt.me)==true then
title="Manhunt continues on foot"
body="Police were looking for someone in a vehicle near "..a.origin..first..". By the time the search reached "..place..", the person they were after was on foot."
elseif not a.car and rt.car then
body..=" The person police were looking for was last seen in a vehicle."
else
body..=" The two sightings were "..string.format("%.1f",km).." km apart as the crow flies."
end
a.story=publish("Search",title,place,body)
end

local nextSample,previous=0,nil
function desk.sample(cal)
if type(cal)~="number" then cal=nil end
if previous and cal and(cal<previous or cal-previous>300)then
state={}nextSample=w.t+5
end
previous=cal
if w.t<nextSample then return end
nextSample=w.t+5
if not point(rt.x,rt.y,rt.z)then state={}return end
local rain=call("MISC::GET_RAIN_LEVEL","->f32")
police(call("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",rt.me))
fire(call("FIRE::GET_NUMBER_OF_FIRES_IN_RANGE","v3,f32->i32",rt.x,rt.y,rt.z,60),rain)
weather(rain)
end
function desk.sighting(model,x,y,z)
local species=wildlife[model]
if not species or not point(x,y,z)or not ready("Wildlife")then return end
if call("PATH::IS_POINT_ON_ROAD","v3->b",x,y,z)~=true then return end
local place,where=address(x,y,z)
if place=="Leonida" then return end
local article=if species=="Alligator" then "An " else "A "
local title=species.." on the road "..where
local body=article..species:lower().." was spotted on the roadway "..where..when().."."
if species=="Burmese python" then
body..=" For once, a long line on the pavement was a perfectly good reason to turn around."
elseif species=="Crocodile" then
body..=" The usual advice about leaving a car length in front of you seems a little stingy."
else
body..=" In Leonida, the question of who has the right of way occasionally settles itself."
end
publish("Wildlife",title,place,body)
end
return desk
end
end)()

local Chronicle=(function()
return function(C,S)
local N={}
local function group(id)
return C.groups[id].label
end
local function post(b)
local empty=b.owner=="Vacant" or b.head.due
return table.concat({b.owner,if empty then 0 else b.head.uid,
if empty then "" else(b.head.name:gsub("[|~#]"," "))},"|")
end
local function ledger(w,i)
local key="sites"..math.ceil(i/13)
local page=w[key]or ""
local pattern="#"..i..":([^#]+)"
return page:match(pattern),key,page,pattern
end
local codes={}
for id in pairs(C.groups)do codes[id:sub(1,2)]=id end
local limit=96
local decoded,visible,last
local function history(w,map)
local rows={}
if type(w.turf)=="string" and type(w.turfStart)=="number" and type(w.turfSeq)=="number" then
if last~=w.turf then
visible={}
for t,i,c in w.turf:gmatch("(%d+)(%d%d)(%a%w)")do
local k=tonumber(i)
if codes[c]and w.bases[k]and C.sites[k]then
local r={at=tonumber(t),i=k,old=codes[c]}
table.insert(rows,r)
if not C.sites[k].retired then table.insert(visible,r)end
end
end
decoded,last=rows,w.turf
end
return map and visible or decoded,w.turfStart,w.turfSeq
end
local start=math.floor(w.recordFrom or 0)
for i in ipairs(w.bases)do
if not ledger(w,i)then continue end
local entries=N.timeline(w,i)
if#entries==0 then continue end
start=math.max(start,entries[#entries].at)
for k=1,#entries-1 do
local r,prior=entries[k],entries[k+1]
if r.owner~=prior.owner then
table.insert(rows,{at=r.at,i=i,old=prior.owner,order=#rows})
end
end
end
table.sort(rows,function(a,b)return a.at>b.at or(a.at==b.at and a.order<b.order)end)
while#rows>0 and rows[#rows].at<start do table.remove(rows)end
return rows,start,#rows
end
local held,bases,transfers
function N.heldByCrew(w,i)
if bases~=w.bases or transfers~=w.turf then
bases,transfers,held=w.bases,w.turf,{}
for k,s in ipairs(C.sites)do
local entries=ledger(w,k)
if not s.retired and entries and entries:find("|"..C.player.."|",1,true)then held[k]=true end
end
if type(w.turf)=="string" then
for _,r in ipairs(history(w,true))do
if r.old==C.player then held[r.i]=true end
end
end
end
return held[i]==true
end
local function totals(w,site,old)
local packed=w.turfCounts
local moves=table.create(#C.sites,0)
if type(packed)=="string" then
local n=0
for v in packed:gmatch("%d+")do
n+=1
if n>#C.sites then break end
moves[n]=tonumber(v)
end
if n==#C.sites then return moves,packed:sub(1,1)=="?" end
table.clear(moves)
for i in ipairs(C.sites)do moves[i]=0 end
end
local rows,start,seq=history(w)
local dest={}
if site then dest[site]=old end
for _,r in ipairs(rows)do
local owner=dest[r.i]or w.bases[r.i].owner
if owner~="Vacant" and owner~=r.old then moves[r.i]+=1 end
dest[r.i]=r.old
end
local partial=start>0 or seq>#rows or(w.recordFrom or 0)>0
for i,s in ipairs(C.sites)do
if not s.retired and(dest[i]or w.bases[i].owner)~=s.owner then partial=true end
end
return moves,partial
end
local function record(w,i,at,old)
local rows,start,seq=history(w)
local moves,partial=totals(w,i,old)
if old and w.bases[i].owner~="Vacant" then moves[i]+=1 end
w.turfCounts=(if partial then "?" else "")..table.concat(moves,",")
if old then
rows=table.clone(rows)
table.insert(rows,1,{at=at,i=i,old=old})
seq+=1
end
local packed={}
for k,r in ipairs(rows)do
if k>limit then
start=r.at
break
end
packed[k]=string.format("%d%02d%s",r.at,r.i,r.old:sub(1,2))
end
w.turf,w.turfStart,w.turfSeq=table.concat(packed),start,seq
end
function N.atlas(w,offset,serial)
local rows,start,seq=history(w,true)
local n=math.clamp((offset or 0)+seq-(serial or seq),0,math.min(limit,#rows))
local r=rows[n+1]
local a={owners={},counts={},labels={},order={C.player},offset=n,serial=seq,sites=C.siteCount,
total=math.min(limit,#rows)+1,at=if r then r.at else start}
for _,id in ipairs(C.rivals)do table.insert(a.order,id)end
table.insert(a.order,"Vacant")
for _,id in ipairs(a.order)do
a.labels[id]=group(id)
a.counts[id]=0
end
for i,b in ipairs(w.bases)do if not C.sites[i].retired then a.owners[i]=b.owner end end
for k=1,n do a.owners[rows[k].i]=rows[k].old end
for _,id in pairs(a.owners)do a.counts[id]+=1 end
a.changed={}a.gained=0 a.lost=0 a.different=0
for i,thenOwner in pairs(a.owners)do
local now=w.bases[i].owner
if now~=thenOwner then
a.changed[i]=now
a.different+=1
if now==C.player then a.gained+=1 end
if thenOwner==C.player then a.lost+=1 end
end
end
if r and n<limit then a.site,a.before,a.after=r.i,r.old,a.owners[r.i]end
return a
end
function N.overview(w,known)
local a=N.atlas(w)
a.moves,a.partial=totals(w)
a.starting={}a.transfers=0 a.touched=0 a.peak=0
for _,id in ipairs(a.order)do a.starting[id]=0 end
for i,s in ipairs(C.sites)do
if s.retired then continue end
if known and not known[i]then
a.sites-=1
a.counts[a.owners[i]]-=1 a.owners[i]=nil a.moves[i]=0
continue
end
a.starting[s.owner]+=1
local n=a.moves[i]
if n>0 then a.transfers+=n a.touched+=1 end
if n>a.peak then a.peak=n a.hot=i a.ties=1
elseif n>0 and n==a.peak then a.ties+=1 end
end
return a
end
function N.track(w,i)
if C.sites[i].retired then return end
if Extended and Extended.lineage then Extended.lineage.changed(w,i,S)end
local old,key,page,pattern=ledger(w,i)
local current=post(w.bases[i])
if old and old:match("^%d+|([^~]+)")==current then return end
local at=if old then w.world else w.recordFrom or 0
if Extended and Extended.archive then Extended.archive.track(w,i,N.timeline,at,w.bases[i])end
local prior=old and old:match("^%d+|(%w+)|")
if prior and prior~=w.bases[i].owner then record(w,i,at,prior)
elseif not w.turf then record(w)end
local rows=if old then string.split(old,"~")else{}
if#rows>=6 then table.remove(rows)end
table.insert(rows,1,math.floor(at).."|"..current)
w[key]="#"..i..":"..table.concat(rows,"~")..(page:gsub(pattern,""))
end
function N.timeline(w,i)
local entries={}
if C.sites[i].retired then return entries end
local packed=ledger(w,i)or(math.floor(w.recordFrom or 0).."|"..post(w.bases[i]))
for t,id,uid,name in packed:gmatch("(%d+)|(%w+)|(%d+)|([^~]*)")do
if C.groups[id]then
if S.factionLabels and S.factionLabels[name:lower()]then name=S.identity(w,id,tonumber(uid)).name end
table.insert(entries,{at=tonumber(t),owner=id,label=group(id),uid=tonumber(uid),
name=if name~="" then name else nil})
end
end
return entries
end
function N.age(seconds)
local m=math.floor(math.max(0,seconds)/60)
if m<1 then return "Now" end
if m<60 then return m.."m ago" end
if m<1440 then return math.floor(m/60).."h ago" end
return math.floor(m/1440).."d ago"
end
local function elapsed(seconds)
if seconds<3600 then return "less than an hour" end
if seconds<7200 then return "an hour" end
if seconds<172800 then return math.floor(seconds/3600).." hours" end
return math.floor(seconds/86400).." days"
end
local function previous(w,uid,kind)
for _,e in ipairs(w.news)do
if not e.brief and e.actor==uid and(not kind or kind==e.who)then return e end
end
end
local function holdings(w,id)
local n=#S.land(w,id)
if n==0 then return group(id).." has lost its last foothold in Leonida." end
if n==1 then return "That leaves "..group(id).." with one address in Leonida, "..C.sites[S.land(w,id)[1]].label.."." end
return group(id).." still holds "..n.." other sites in Leonida."
end
local routine={Recruit=true,Promotion=true,Meeting=true,Reunion=true,
["Raid underway"]=true,["Defend your turf"]=true}
local personal={Death=true,Injury=true,Survivor=true,Rival=true}
local importance={Wire=5,Dispute=4,Turf=4,Vacant=4,["Takeover failed"]=4,Succession=3,
Rival=5,Death=4,Survivor=3,Injury=1}
local function sameIncident(newer,e)
return newer and newer.place==e.place and newer.time and e.time and newer.time-e.time<=90
and newer.world and e.world and newer.world-e.world<3600
end
function N.edition(news)
local picked,sites,people,skipped={},{},{},{}
for _,e in ipairs(news)do
local k=e.who
if not S.public(e)or e.brief or routine[k]then continue end
if k=="Wire" and e.text:find(" finished the meeting.",1,true)then continue end
if k=="Dispute" and e.text:find(" moving on ",1,true)then continue end
local site=sites[e.place]
if(k=="Death" or k=="Injury")and e.actor and sameIncident(site,e)and site.former==e.actor then continue end
local index=if personal[k]then people else sites
local id=if personal[k]then e.actor else e.place
if id and not e.localReport then
local newer=index[id]
if sameIncident(newer,e)then
if(importance[k]or 2)<=(importance[newer.who]or 2)then continue end
skipped[newer]=true
end
index[id]=e
end
table.insert(picked,e)
end
local list={}
for _,e in ipairs(picked)do if not skipped[e]then table.insert(list,e)end end
return list
end
function N.related(stories,at)
local e=stories[at]
if not e or e.localReport then return end
local sameSite
for k=at+1,#stories do
local old=stories[k]
if old.localReport then continue end
if e.actor and old.actor==e.actor then return k end
if e.place and e.place==old.place and not sameSite then
if e.who=="Succession" and old.world==e.world and(old.who=="Recruit" or old.who=="Promotion")then continue end
sameSite=k
end
end
return sameSite
end
local function office(w,i)
local b=w.bases[i]
if b.owner=="Vacant" then return "The operation is changing hands." end
local home=C.sites[i].owner
local n=#S.land(w,b.owner)
if n==1 then return "This is the last operation still in the hands of "..group(b.owner).."." end
if home~=b.owner and(w.recordFrom or 0)==0 then
return "At the start of our coverage, "..group(home).." ran this operation. It is now one of "..n.." held by "..group(b.owner).."."
end
local main=S.command(w,b.owner)[1]
if main==i then return "Of the "..n.." sites controlled by "..group(b.owner)..", this one is among the most lucrative." end
local boss=w.bases[main].head
if not boss.due and S.rank(w,main)=="Boss" then
return "The appointment leaves "..boss.name.." in charge of "..group(b.owner).." at "..C.sites[main].label.."."
end
return group(b.owner).." has "..n.." operations. The top job in the family is still open."
end
function N.report(w,e,i,facts)
local kind,place=e.who,e.place
local b=i and w.bases[i]
local gang=b and group(b.owner)
local p=facts and facts.person
e.world=math.floor(w.world or 0)
if p then e.actor=p.uid end
local priorEscape=if kind=="Death" and p then previous(w,p.uid,"Survivor")else nil
if(personal[kind]and p and not p.tier and(not b or b.head.uid~=p.uid)
and not priorEscape)
or(facts and(facts.meeting or(facts.returning and not facts.reprisal)))
or(kind=="Dispute" and facts and facts.lost and facts.lost<2 and b
and not b.head.tier and#S.land(w,b.owner)>1)then
e.brief=true
return
end
local function story(title,body,background)
e.headline=title
e.copy=body
if background then e.context=background end
end
local function past()
local rows=N.timeline(w,i)
return rows[2],rows[3]
end
if kind=="DriveBy" and p then
local recent=previous(w,p.uid)
local past=if recent and recent.place then "Our last report placed "..p.name.." at "..recent.place.."." else ""
story("Gunfire from a passing car",e.text,p.name.." was behind the wheel. "..past)
elseif kind=="Betrayal" and p then
local last=previous(w,p.uid)
local lead=if last and last.world and last.place then p.name.." was last in these pages "..elapsed(w.world-last.world).." ago at "..last.place..". " else ""
story("A split inside "..gang,lead..e.text.." The operation remains in the same hands.",facts.former.." lost the post but stayed with the family.")
elseif kind=="Funeral" and p then
local death
for _,row in ipairs(w.news)do
if row.actor==p.uid and row.who=="Death" and row.world then death=row break end
end
local detail=if death then "The death was reported "..elapsed(w.world-death.world).." ago." else nil
story("A service for "..p.name,e.text,detail and(detail.." "..(e.context or "")))
elseif kind=="Ambush" and p then
local old=previous(w,p.uid,"Survivor")or previous(w,p.uid,"Rival")
local past=if old and old.world then "The feud made the papers "..elapsed(w.world-old.world).." ago." else nil
story(p.name.." strikes back",gang.." members took up positions on both sides of the street. "..p.name.." led the ambush.",past)
elseif kind=="Succession" and p and p.tier and(p.escaped or 0)>=2 then
local prior=previous(w,p.uid,"Rival")
local job=if S.rank(w,i)=="Boss" then "now leads "..gang.." from "..place else "now runs "..place.." for "..gang
local name=if p.escaped==2 then "Twice a survivor, now in charge" else "A survivor takes command"
local trail=if prior and prior.place and prior.place~=place then "That feud last made news at "..prior.place..", "..elapsed(w.world-prior.world).." ago." else nil
local fights=if p.escaped==2 then "two" else tostring(p.escaped)
local lead="After surviving "..fights.." fights in the same feud, "..p.name.." "..job.."."
local vacancy,former=past()
if facts.promoted and vacancy and former and former.name and former.owner==b.owner then
local death=previous(w,former.uid,"Death")
local change=if death and death.world>=former.at and death.place==place then "the death of "..former.name else former.name.."'s departure"
lead..=" The promotion comes "..elapsed(w.world-vacancy.at).." after "..change.."."
end
story(name,lead,trail)
elseif facts and facts.reunion then
story(p.name.." resurfaces",e.text.." "..(if facts.friend then "Both walked away from the meeting without a fight." else "The reunion passed without incident."))
elseif facts and facts.returning then
local last=previous(w,p.uid,"Rival")
story(if facts.reprisal then "An old score for "..p.name else p.name.." is back",
p.name.." of "..gang.." has turned up again."..(if last then " The last report on this rivalry came "..elapsed(w.world-last.world).." ago." else "")..
(if facts.reprisal then " This time the search is personal." else " The rivalry has a connection to "..place.."."))
elseif facts and facts.out then
local rows=S.command(w,facts.out)
if#rows>0 then return end
local who=group(facts.out)
local old=past()
local holder=if b.vacantUntil then "Your crew is due to move in within "..elapsed(b.vacantUntil-w.world).."."
else gang.." now controls the site."
story(who.." loses its last address",place.." was the last foothold "..who.." had in Leonida. "..
(if old and old.name then "The last name on the door was "..old.name.."." else "That foothold is gone."),holder)
elseif facts and facts.rank then
local name=p.name
story(if facts.rank=="Boss" then name.." takes the top job" else "A promotion for "..name,
name.." has gone from "..string.lower(facts.was).." to "..string.lower(facts.rank).." without changing addresses. "..place.." remains home base for the newly promoted "..gang.." officer.")
elseif kind=="Vacant" then
local old=past()
if old then
story("An empty post at "..place,old.label.." no longer controls "..place.."."..(if old.name then " The last person to run it was "..old.name.."." else "").." Your crew is due to move in within "..elapsed(b.vacantUntil-w.world)..".",
holdings(w,old.owner))
end
elseif kind=="Crew arrival" then
local old,prior=past()
if old then
story("A new crew at "..place,"After "..elapsed(w.world-old.at).." with nobody in charge, "..b.head.name.." has taken over at "..place.." for your crew.",
if prior then "The operation belonged to "..prior.label.." before it stood empty." else nil)
end
elseif kind=="Succession" and b then
local old,prior=past()
if b.head.due then
local death=old and old.name and previous(w,old.uid,"Death")
local confirmed=death and death.world>=old.at and death.place==place
if confirmed then e.former=old.uid end
local lead=if confirmed then "The death of "..old.name.." leaves a vacancy at "
elseif old and old.name then old.name.." is out of the top job at " else "There is an opening at "
story("Who takes over at "..place.."?",lead..place..". "..gang.." is expected to name a replacement in "..elapsed(b.head.due-w.world)..".")
elseif p and old then
local link=""
local subject=gang.." has put "..p.name.." in charge of "..place..", filling a post that sat empty for "..elapsed(w.world-old.at).."."
if prior and prior.name then
local died=previous(w,prior.uid,"Death")
link=if died and died.world>=prior.at and died.place==place then " The vacancy followed the death of "..prior.name.."." else " The previous postholder was "..prior.name.."."
end
local note=if not e.context then office(w,i)else nil
story(if facts.promoted then p.name.." gets the top job" else "A new face at "..place,subject..link,note)
end
elseif kind=="Death" and p then
local last=priorEscape or previous(w,p.uid,"Rival")
local lead=if p.tier then "A long rivalry has ended. " else ""
if last then
lead=if last.who=="Survivor" then elapsed(w.world-last.world):gsub("^%l",string.upper).." ago, "..p.name.." walked away from an earlier encounter. " else "The rivalry made news "..elapsed(w.world-last.world).." ago. "
end
story(p.name.." confirmed dead",lead..e.text:gsub("^Your rival ",""))
elseif kind=="Injury" and p then
local last=previous(w,p.uid,"Survivor")
story(p.name.." reported wounded",e.text..(if last then " This is the second report of trouble for "..p.name.." since word came through of an earlier escape." else " No further word on their condition was available at press time."))
elseif kind=="Survivor" and p then
local injury=previous(w,p.uid,"Injury")
local lead=if injury then "An update on "..p.name..", reported wounded "..elapsed(w.world-injury.world).." ago. " else ""
story(p.name.." pulls through",lead..e.text..(if(p.escaped or 0)>1 then " That makes "..p.escaped.." separate encounters with you." else ""))
elseif kind=="Rival" and p then
if facts.returning then
local last=previous(w,p.uid,"Injury")or previous(w,p.uid,"Survivor")
local detail=if last and last.world then "The last report on "..p.name.."'s injuries came in "..elapsed(w.world-last.world).." ago." else nil
story(p.name.." is back",e.text,detail)
elseif facts.win then
story(if p.beat==1 then "First blood to "..p.name else "The rematch goes to "..p.name,
e.text..(if p.beat==1 then " It is the first recorded win for "..p.name.." in this feud." else " The pair have been here before. That brings the tally to "..p.beat.." wins for "..p.name.."."),
(if facts.street then "The two crossed paths away from the operation." else "The encounter took place on the grounds of "..place.."."))
elseif p.motive then
story("A new rival",e.text,S.context(p))
else
story("Twice a survivor",p.name.." walked away from a second encounter with you. That puts a familiar name on the list of personal rivals.")
end
elseif kind=="Raid" then
story(place.." stays with "..gang,e.text.." The winners left without taking the one thing they came for.")
elseif kind=="Takeover failed" then
story("Still standing, without a leader",gang.." held on to "..place.." but lost the person running it.",
if b.head.due then "A replacement is expected in "..elapsed(b.head.due-w.world).."." else nil)
elseif b and(kind=="Raid underway" or kind=="Defend your turf" or kind=="Dispute" or kind=="Turf")then
local old=past()
if w.war and w.war.site==i then
local attacker=group(w.war.attacker)
local hook=if old and old.owner==w.war.attacker then "The group is back for a place it once held. " else ""
story(place.." under pressure",hook..attacker.." has moved on "..place..", one of the operations held by "..gang..".",
if#S.land(w,b.owner)==1 then "A loss here would cost "..gang.." its last base in Leonida." else e.context)
elseif old and old.owner~=b.owner and e.text:find(" took ",1,true)then
local returned=false
for k,r in ipairs(N.timeline(w,i))do if k>1 and r.owner==b.owner then returned=true end end
story(if returned then gang.." returns to "..place else place.." changes hands",
e.text..(if old.name then " That ends "..old.name.."'s time in charge." else "")..(if b.head.due then " The incoming crew has yet to name a replacement." else ""),holdings(w,old.owner))
elseif e.text:find(" held ",1,true)then
local losses=facts and facts.lost or 0
local detail=if b.head.due then " The search for a replacement begins with the site still under "..gang.." control."
elseif losses>0 then " The defense cost "..gang.." "..losses..(if losses==1 then " member." else " members.")
elseif#S.land(w,b.owner)==1 then " A defeat here could have cost "..gang.." its last address in Leonida."
elseif old and old.name then " The last person to hold the post here was "..old.name.."."
else " The raid ended with "..gang.." still in control of all "..#S.land(w,b.owner).." of its operations."
story(if b.head.due then "A costly defense at "..place else place.." holds out",e.text..detail)
end
end
end

function N.remark(w,j,b)
local n=j.chapter
if not n or n<=1 or n>=39 then return end
local p=b.head
local late=n>=29
if p.beat and p.beat>0 then
if late then return p.name..". I remember the view from the floor. I remember looking down at it." end
if n%2==1 then return "I see "..p.name.." has already had the pleasure of making your acquaintance. My condolences." end
return p.name.." got the better of you before. I have left the space for the date of payment blank."
elseif(p.escaped or 0)>0 then
if late then return p.name..". Still warm. The same name keeps coming through." end
if n%2==1 then return "There is a pencil mark beside "..p.name..". I use pencil when I have reason to doubt the outcome." end
return "I kept the carbon copy for "..p.name..". It seemed premature to throw it away."
elseif w.lastReceipt and w.world-w.lastReceipt>=4*86400 then
if late then return "The days you were away are all dated the same. I have checked." end
return "It has been "..math.floor((w.world-w.lastReceipt)/86400).." days since I last paid you. For the first two I continued to set a place."
elseif n%3==0 and ledger(w,j.site)then
local list=N.timeline(w,j.site)
local old=list[2]
if old and not old.name then old=list[3]end
if old and old.name and old.uid~=p.uid then
return if late then "Under "..p.name.." I can still read "..old.name..". The paper is getting thin." else
"My envelope for "..C.sites[j.site].label.." still says "..old.name..". I have crossed it out."
end
end
end
return N
end
end)()

local Activity=(function()
local duty=(Extended and Extended.duty)or require("./duty")
local inventory="stand_clipboard_inventory"
local notes="stand_write_notebook"
local routes="stand_checkmap"
local phone="stand_cellphone_gangvibe"
local inspection="stand_inspect"
local tablet="stand_tablet"
local watch="stand_armscrossed_gangvibe"
local idle="stand_generic_gangvibe"
local freight={inventory,tablet,routes}
local garage={inspection,notes,inventory}
local waterfront={routes,inventory,tablet}
local grow={inspection,notes,tablet}
local front={phone,tablet,notes}
local hideout={routes,phone,idle}
local social={phone,idle,tablet}
local shifts={
[1]=hideout,[2]=front,[3]=freight,[4]=garage,[5]=front,[6]=front,[7]=freight,[8]=hideout,
[9]=freight,[10]=freight,[11]=garage,[12]=social,[13]=front,
[15]=waterfront,[16]=freight,[17]=social,[18]=front,[19]=hideout,[20]=waterfront,
[21]=front,[22]=hideout,[23]=hideout,[24]=freight,[25]=grow,[26]=hideout,[27]=hideout,
[28]=grow,[29]=garage,[30]=freight,[31]=front,[32]=freight,[33]=garage,[34]=grow,
[35]=hideout,[36]=grow,[37]=front,[38]=waterfront,[39]=grow,
}
local night={phone,notes,tablet}
local sentry={watch,idle,phone}
local lookout={watch,phone}
local briefing={routes,phone}
local nobody=string.rep("\0",16)

local function posted(p,s,rt)
local h=p.h
return p.onDuty and p.owner==s.owner and p.site==s.i and s.roster[h]==p
and not(p.resident or p.staff or p.transferred or p.arrived or p.reinforcement)
and not(p.down or p.killed or p.prone or p.against or p.intruder or p.calm)
and h~=rt.me and not duty.byHandle(rt,h)
and((p.role=="head" and h==rt.focus and p.identity and p.identity.uid==s.uid)
or(p.role=="guard" and h~=rt.focus))
end

local function same(p,call,exists,dead)
if not p.group or not p.model or p.model=="" or not exists(p.h)or dead(p.h)~=false then return false end
local model=call("ENTITY::GET_ENTITY_MODEL","h->u64",p.h)
return type(model)=="string" and string.upper(model)==p.model
and call("PED::GET_PED_RELATIONSHIP_GROUP_HASH","h->u32",p.h)==p.group
end

local function quiet(h,call)
return call("PED::IS_PED_IN_COMBAT","h,h->b",h,nobody)==false
and call("PED::IS_PED_SHOOTING","h->b",h)==false
end

local function available(p,s,rt,call)
local h=p.h
local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
if not z or(x-s.center.x)^2+(y-s.center.y)^2>65^2 then return false end
local d=(x-rt.x)^2+(y-rt.y)^2+(z-rt.z)^2
if d<2.5^2 or d>75^2 then return false end
local speed=call("ENTITY::GET_ENTITY_SPEED","h->f32",h)
return type(speed)=="number" and speed>=0 and speed<.2
and call("PED::IS_PED_HUMAN","h->b",h)==true
and call("PED::IS_PED_A_PLAYER","h->b",h)==false
and call("PED::_IS_PED_A_COP","h->b",h)==false
and call("PED::IS_PED_INCAPACITATED","h->b",h)==false
and call("PED::IS_PED_RAGDOLL","h->b",h)==false
and call("PED::IS_PED_FALLING","h->b",h)==false
and call("PED::IS_PED_FLEEING","h->b",h)==false
and call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",h,false,false,false)==false
and call("PED::IS_PED_USING_ANY_SCENARIO","h,b->b",h,false)==false
and call("ENTITY::IS_ENTITY_IN_WATER","h->b",h)==false
and quiet(h,call)
end

local function routine(w,s,p,shift)
local now=w.lastCalendar
local hour=if now then math.floor(now/3600)%24 else 12
local late=hour>=21 or hour<5
local plan=w.plan
local warning=plan and plan.site==s.i and plan.uid==s.uid and plan.at and now
and plan.at>now and plan.at-now<=3600
local manager=p.role=="head"
local list=if warning then(if manager then briefing else lookout)
elseif manager then(if late then night else shifts[s.i])
elseif late then lookout else sentry
if list~=shift[p.role]then
shift[p.role]=list
shift.turn[p.role]=0
end
for _=1,#list do
local k=shift.turn[p.role]%#list+1
shift.turn[p.role]=k
if not shift.missed[list[k]]then return list[k]end
end
end

return function(w,s,rt,NPC,call,exists,dead)
if s.owner~="Crew" or not shifts[s.i]or w.t<(s.shiftAt or s.since+4)then return end
if s.ownership and w.t<(s.ownership.busyUntil or 0)then return end
s.shiftAt=w.t+2.5
local b=w.bases[s.i]
if rt.scene~=s or not s.guest or not rt.focus or not rt.ready or rt.stopped
or s.alert or s.seen or s.battle or s.handoff or s.center.retired
or w.claim or(w.war and w.war.site==s.i)or b.owner~=s.owner
or b.vacantUntil or b.head.due or b.head.uid~=s.uid
or not NPC or type(NPC.set_scenario)~="function" then return end
local shift=s.shift
if not shift then
shift={turn={},missed={}}
s.shift=shift
end
local check=shift.check
if check then
shift.check=nil
local a=check.actor
if w.t<check.ends and posted(a,s,rt)and same(a,call,exists,dead)
and call("PED::IS_PED_USING_ANY_SCENARIO","h,b->b",a.h,false)~=true then
shift.missed[check.name]=true
end
s.shiftAt=math.max(w.t+1,check.ends+4)
return
end
local pick
for _,a in ipairs(rt.actors)do
if a.owner==s.owner and(a.intruder or a.against or a.calm)then return end
if posted(a,s,rt)and(not pick or a.role==shift.nextRole or(not shift.nextRole and a.role=="head"))then
pick=a
end
end
if not pick then return end
shift.nextRole=if pick.role=="head" then "guard" else "head"
if call("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",rt.me)~=0 or not quiet(rt.me,call)
or not same(pick,call,exists,dead)or not available(pick,s,rt,call)then return end
local name=routine(w,s,pick,shift)
if not name then return end
local duration=if pick.role=="head" then 7000 else 5500
local ok,started=pcall(NPC.set_scenario,pick.h,name,{duration_ms=duration,keep_blocking=true})
if ok and started then
shift.check={actor=pick,name=name,ends=w.t+duration/1000}
s.shiftAt=w.t+1.7
else
shift.missed[name]=true
end
end
end)()

local Contracts=(function()
return function(C,cfg,S)
local D={}
function D.read(p)
return if S.rivalRead and p then S.rivalRead(p.uid)else nil
end
function D.cool(w,p)
local r=D.read(p)
return r and r.spared and r.pressure<0 and w.jobs-r.spared<2
end
function D.personal(w,fresh)
if w.jobs%3~=2 then return end
local best,score=nil,-1
for i,b in ipairs(w.bases)do
if not fresh(i,b)or b.head.fallen then continue end
local p=b.head
local r=D.read(p)
if(not p.tier and not(r and r.pressure>0))or(S.peaceful and S.peaceful(p.uid))then continue end
local n=(p.tier or 0)*4+(p.grudge or 0)+(if r and r.pressure>0 then 5 else 0)
if n>score then best,score=i,n end
end
return best
end
function D.terms(w,j,p,first)
if first then return end
local r=D.read(p)
local k
if r and r.pressure>0 then
k="solo"
elseif w.jobs%4==1 then k="study"
elseif w.jobs%4==2 and cfg.streetGroups and cfg.encounters then k="public"
elseif w.jobs%4==3 then k="solo" end
if not k then return end
if k=="public" and j.bonuses[1]=="fast" then j.bonuses[1]="cold" end
j.bonuses[2]=k j.flags[k]=true
end
function D.start(w,j,p)
if j.active then return end
local r=D.read(p)
if r and r.escort then
j.prepared=true
j.escortCount=if j.rank=="Boss" then 4 else 3
end
end
function D.contact(j,withGuard)
if j.flags.solo and withGuard then j.flags.solo=false end
end
function D.finish(j,street)
if j.flags.public then j.flags.public=street==true end
if j.flags.study then j.flags.study=j.scouted==true end
end
function D.record(w,j,outcome)
local site=tostring(j.site)
local row=table.concat({site,math.floor(w.world),j.uid,outcome,(j.name:gsub("[~|]"," "))},"|")
w.contractSites="~"..row..((w.contractSites or ""):gsub("~"..site.."|[^~]*",""))
end
function D.last(w,i)
if type(w.contractSites)~="string" then return end
local at,uid,event,name=w.contractSites:match("~"..i.."|(%d+)|(%d+)|(%w+)|([^~]+)")
if not at then return end
local label=({mercy="Spared",escape="Survived a contract",street="Street contract",site="On-site contract"})[event]
if label then return label.."   /   "..name.."   /   "..S.city.age(w.world-tonumber(at))end
end
function D.survey(w,s,j,rt,h,call,pos,open)
if j.scouted or w.t<(s.scanAt or 0)then return end
local now=w.t
s.scanAt=now+.2
if not h or s.alert or open or not j.flags.quiet or not j.flags.clean or s.battle
or call("ENTITY::IS_ENTITY_DEAD","h->b",h)~=false
or call("PED::IS_PED_INCAPACITATED","h->b",h)~=false then s.study=nil return end
local x,y,z=pos(h)
local d=z and((x-rt.x)^2+(y-rt.y)^2+(z-rt.z)^2)
if not d or d<18^2 or d>85^2 or call("ENTITY::IS_ENTITY_ON_SCREEN","h->b",h)~=true
or call("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY","h,h,b,b->b",rt.me,h,true,false)~=true then
s.study=nil return
end
local v=s.study
if not v or v.h~=h or v.job~=j or now-v.last>.6 then
s.study={h=h,job=j,since=now,last=now}
return
end
v.last=now
if now-v.since<5 then return end
s.study=nil
j.scouted=true
if not j.hunt and cfg.streetGroups and cfg.encounters then j.outing=true end
rt.dirtyAt=math.min(rt.dirtyAt or now,now)
S.say(w,"Contracts",if j.outing then "Route spotted. Get over 260 m from all sites for a street opportunity." else "Target studied. Stay out of sight.")
end
function D.hint(w,j)
if not j.active then return end
if j.hunt then
if not j.hunt.found then return S.hunts.reminder end
if j.scouted then return "Target identified and studied." end
return "Target identified. Watch unseen for 5s at 18–85 m to study."
end
if j.scouted then
if j.outing then return "Stay over 260 m from all operations and within 1.25 km of the target site." end
return "Target studied. A site kill can open a claim."
end
if j.flags.quiet and j.flags.clean then
return "Watch unseen for 5s at 18–85 m"..(if cfg.streetGroups and cfg.encounters then " for a street opportunity." else ".")
end
return "Question a living, incapacitated target on site to spare them for $0."
end
return D
end
end)()

local Dispatches=(function()
return{
{"I have always found the concept of employment rather comforting. Two strangers agreeing on the precise monetary value of their respective disappointments.","My name is John Dog. I have a small number of vacancies to arrange in Leonida. You may take possession of the premises if you find them useful.","I believe we can establish a productive arrangement.","Kind regards, John Dog"},
{"The first account is settled. I have taken the liberty of leaving the line open.","For a short time after a man leaves a position, everybody remembers how much they liked him. I find this a convenient interval in which to conduct business.","It rarely extends to lunch.","With appreciation, John Dog"},
{"There was a machine at the hospital exit with five faces on it. The faces went from very happy to very sad. The saddest had been rubbed quite smooth.","I pressed it once. A woman came out from behind the counter and asked if I could give her another chance. She had been perfectly civil. I had received some bad news upstairs.","She explained that the machine was connected to her pay.","Respectfully, John Dog"},
{"I pressed the happy face on my way back in.","Somewhere in the county there is a record of how quickly I recovered. The woman kept her job. The hospital has since won an award.","You will find a similarly favorable interpretation of recent events in your account.","With my compliments, John Dog"},
{"A landlord showed me a room with a dark patch on the ceiling. The previous tenant had complained about it for years. I asked what had happened to him.","The landlord told me what the room went for now. I waited. He told me what the other man had paid. He was trying very hard to answer the question.","I think he might have managed it if I had let him fetch his rent book.","Yours sincerely, John Dog"},
{"I have entered the agreed sum beside the name I sent you.","You may occasionally find that the same address appears again with a different name and a slightly higher figure.","There is a respectable living to be made in property.","Until our next correspondence, John Dog"},
{"At the aquarium there is a little brass plate on the glass. It says the fish can recognize individual human faces. People read it and lean closer.","I watched a family take turns making faces at the same fish. The father kept pointing to himself. He came back twice before they left, just to be sure.","It must be a considerable relief to be remembered without having to arrange it in advance.","With best wishes, John Dog"},
{"I asked the attendant how long the fish was obliged to remember us.","She said that they had moved it to another tank in February. For several months the public had been introducing themselves to an entirely different animal.","I left my name with her in case of a vacancy.","Cordially, John Dog"},
{"I used to write apologies for a large firm. We had three versions. The choice depended on how many people knew what we had done.","The private apology was almost affectionate. We used your first name. I signed the letter with a rubber stamp bearing another gentleman's signature.","The more people knew, the shorter the apology became. Eventually we stopped addressing it to you altogether.","In confidence, John Dog"},
{"I still keep the stamp in the top drawer of my desk. The gentleman has been dead for some years.","For the price of an occasional ink pad, he continues to accept full responsibility for everything I do.","There will be no difficulty with the paperwork.","For the office, John Dog"},
{"After the storm a man ran an extension cord through his fence to keep his neighbor's refrigerator going. On the third morning he wrote down the cost of the fuel.","By the weekend he was charging a rate that would have put the directors of the power company in prison. He kept the first two nights off the bill.","He showed me the two blank lines on the bill. Those two little spaces were very important to him.","With due consideration, John Dog"},
{"The agreed fee stands. I have considered each bonus separately.","I have left a little room at the bottom of the statement. You may put whatever you think of yourself there.","It will have no bearing on the total.","With thanks for your time, John Dog"},
{"A man once told me his people would follow him anywhere. I asked who would come and collect him if his car stopped on the bridge at three in the morning.","He took out his telephone. He went a very long way down the list.","Eventually he gave me the name of a woman who had left his employment six years earlier. He still had her listed under her old job title.","Faithfully, John Dog"},
{"Several people have asked whether the position is now open.","One applicant asked whether it came with a car. Another wished to know whether the previous occupant had said anything about him.","Someone will explain this to the others tomorrow. I would like to know which story they choose.","With professional interest, John Dog"},
{"There is a particular bench outside the courthouse where men sit after learning that they are free to go. On most afternoons one of them remains there until the building closes.","A guard told me the last bus leaves at six. I pointed out that it was a very short walk into town.","He said he knew. He used to sit there himself.","With every courtesy, John Dog"},
{"That concludes the present arrangement. You are free to go.","It occurs to me that I have never had to specify where you ought to go afterward.","The next address will reach you in the usual manner.","At your convenience, John Dog"},
{"I received a call from a dead man in March. A recording. He wanted to know if I was still interested in buying a little piece of land north of the lake.","I had known him quite well. He was a difficult man to reach when he was alive. There was always a meeting or some portion of his body that needed attention.","He calls every Thursday now. He has time for me.","Their regards, John Dog"},
{"Thursday again. I let him finish this time.","At the end of the message there is a small domestic noise. A spoon striking the inside of a cup. I have paid to keep the number in service for another year.","Your own arrangement has been extended on the same basis.","With their continued approval, John Dog"},
{"An architect once showed me a model of Vice City that occupied an entire floor. Every window had been cut by hand. A little light came on in each apartment at the appropriate hour.","I asked how many people had been employed to make the windows. He gave me a tour of the workshop.","I asked how many people were required to operate the city. He showed me a chair.","Respectfully submitted, John Dog"},
{"I went back to see the model this afternoon.","A small section of the street had been removed for cleaning. The lights in the apartments continued to come on. Nobody inside appeared particularly concerned about the drop.","There was a warm indentation in the seat of the chair.","With a minor reservation, John Dog"},
{"A widow kept her husband's possessions in a storage facility she owned. She charged herself full price. She said it kept the books honest.","Every January she raised the rent. Every January she went through his things and decided which parts of him she could afford to keep for another year.","The last time I saw her she was carrying a single cardboard box.","In good standing, John Dog"},
{"In the box was a photograph of a street I used to live on in Liberty City. I recognized a broken step on the corner.","I cannot recall ever having lived in Liberty City.","I have asked for a copy of the photograph for my records.","Subject to verification, John Dog"},
{"My file contains a number of agreements with people who have subsequently ceased to exist in any useful administrative sense.","Different men. Different cities. In one instance a different coast. The signatures are a reasonable assortment of crosses, initials and deliberate misspellings.","I have examined the desks where these men signed. A small crescent has been worn into precisely the same spot on each one.","By hand, John Dog"},
{"I rested my wrist in the indentation. It is a little too far to the left for writing.","The other hand would have been occupied as well. I have been sitting like that for the better part of an hour.","It is an extraordinarily familiar position.","With both hands, John Dog"},
{"There are people who spend their working lives putting individual imperfections into the pavement. Someone decided which corner of a particular slab outside my office should be missing.","Another person decided how much rain would collect in the space. Consider the number of mornings it took to make one wet afternoon.","I would like you to look down occasionally. A great deal of work has gone into the ground.","On behalf of those beneath it, John Dog"},
{"The rain has stopped. The edges of the hollow in the pavement dried in exactly the same order as they did last time.","I had a man stand over it with an umbrella this time.","The water collected in his shadow.","With the permission of the ground, John Dog"},
{"At a traffic light this morning I watched a woman carry a paper sack across the road. A bus passed between us. When the bus was gone, so was she.","I waited for the next bus. She crossed again, carrying the same sack. A damp patch was coming through at the bottom.","I became quite anxious about the contents of the sack.","Pending her safe arrival, John Dog"},
{"She made it across on the ninth occasion.","I walked around the corner to congratulate her. There were seven of her waiting at the next light. One had put the sack down to give her arm a rest.","I have omitted this from the official account.","In the singular, John Dog"},
{"The county sent me a form asking whether a woman I had lived with was still alive. There was a box for yes and a box for no. I had not seen her in twenty years.","A tired man on the telephone explained that if I left both boxes blank, the system would decide for me.","You may have noticed a similar economy of choice in our correspondence.","At the discretion of the recipient, John Dog"},
{"I left the boxes empty. This morning a letter arrived thanking me for my assistance.","I think about her sometimes. Mostly I think about how little assistance they needed.","The envelope was addressed to the room in which I happened to be standing when it arrived.","For delivery to the occupant, John Dog"},
{"I have been asked whether you enjoy the work. I said I had never thought to inquire.","The question was repeated with a slight change in emphasis. Apparently the person whose name appears on the account was of no interest whatsoever.","Would you be so kind as to leave the telephone where it is for a moment?","For the attention of the reader, John Dog"},
{"That will do. The account has been reconciled.","There was a brief increase in activity when the amount appeared on the screen. I have been instructed to make the figures larger where circumstances permit.","I am beginning to suspect that my employer and my audience are acquainted.","With an additional witness, John Dog"},
{"At the foot of the bridge a car left the road and came to rest in a canal. Half a minute later it came past me again in perfect condition.","On the second occasion the driver took the corner rather more carefully. His face, quite vacant a moment earlier, was a study in concentration.","I should like to know where the lesson was retained.","In the event of my return, John Dog"},
{"I asked the driver about the canal. He had never been in it. He was quite certain of that.","At the foot of the bridge he slowed down and moved into the other lane.","There is a form of memory for which the possession of a head appears to be optional.","Yours on the second occasion, John Dog"},
{"I have had the old correspondence brought up from the basement. The earliest entries concern a gentleman who never spoke a word to me.","At the time I took his silence for discretion. I can find no evidence that anyone ever asked him my questions.","They were printed a little way above his head.","With a copy to the space behind him, John Dog"},
{"I found a sheet of instructions folded into the back of his file. The first page describes in considerable detail how to walk.","There is an illustration of a human thumb. It is approximately the size of his apartment.","I have locked the basement.","Under separate cover, J ohn Dog"},
{"I was certain it was Claude.","For a considerable period afterward I was equally certain it was Carl. CJ, I believe, was how he preferred to be addressed. Then Niko.","Different men. Different cities. An extraordinary consistency in the nature of their decisions. I have reconsidered my original conclusions.","To the same address, John Dog"},
{"I made the mistake of arranging the files in order of birth.","They belong in the order in which the envelopes were opened. A man can be born twenty years earlier than the man who occupied his chair on Friday.","There has been very little wear on the chair itself.","In order of appearance, John Dog"},
{"There is a peculiar delay when one of these men arrives at an unfamiliar intersection. His head remains quite still while a point some distance behind it makes a leisurely examination of the street.","I have stood in the path of that examination. It passed through the upper part of my chest.","For a moment I knew the color of the back of my own shirt.","As seen from above and slightly behind, John Dog"},
{"The examination took place again this afternoon.","There was a small adjustment to the left before the first turn. I recognize that adjustment. I have seen it made in a dozen different bodies.","I would be grateful if the person making that adjustment would identify the room from which it is made.","To the room, care of the man, John Dog"},
{"A surveyor tells me the ocean becomes very economical at a particular distance from the shore. A great many things cease to be required of it.","I asked him how far out I would have to go to see this for myself. He said the distance was measured from my eyes.","He seemed embarrassed by the answer.","At the limit of observation, John Dog"},
{"I hired a boat. I am afraid I have no results to submit.","Everywhere I looked there was quite enough ocean. The surveyor was waiting on the pier when I returned. He had brought a second pair of binoculars.","For the entire afternoon he had been observing the water behind my head.","With the unseen portion enclosed, John  Dog"},
{"In Los Santos three accounts were opened in three different names. I arranged a meeting at an hour convenient to all three account holders.","The first man was halfway through a sentence when his attention left the room. Several miles away a second man stopped what he was doing and looked up.","The third was standing in his underclothes on a mountain. I have never received a satisfactory explanation for this.","In triplicate, John Dog"},
{"I have listened to the recording several times. Underneath all three conversations there is the same little cough.","It comes from a fourth room. Somebody is eating something quite close to the microphone.","I have had the cough isolated. It is present on the old recordings as well.","With the fourth chair left vacant, J. Dog"},
{"There were three of them for a while.","THEN THERE WERE TWO.","There has only ever been one.","For the sole occupant, John Dog"},
{"One of the two went to sleep. The other continued down the highway. For several minutes I was able to follow the movement between them.","A small bright absence traveling from one skull to the other. The sleeping face emptied so completely that I had to look away.","I believe I have been addressing the wrong end of the telephone.","Please pass this through the glass, John Dog"},
{"A considerable number of hands were involved in the construction of this place. Someone recorded the sound a wet shoe makes on a particular variety of tile.","Someone else spent a summer teaching a bird when to leave a wire. There is a woman somewhere who knows precisely how a sleeve ought to fall when an arm goes slack.","Years of human labor. And then the whole thing was handed over to something whose primary interest appears to be discovering what can be destroyed.","With the assistance of several thousand strangers, John Dog"},
{"I tried to find the woman responsible for the sleeve. I wanted to ask her whether she had seen what became of it.","I found a list of names. It took the better part of an hour to pass in front of me. A piece of music played the whole time.","At the end I was offered the opportunity to begin again.","Additional voices, John Dog"},
{"I have obtained a sales figure.","It was necessary to have the unit of measurement explained to me twice. For every unit there is a complete ocean, a county hospital, a woman with a paper sack and an afternoon on which she almost gets across the street.","I am unable to determine which unit contains this office.","Copy number unknown, John Dog"},
{"Millions of identical cities. Millions of identical afternoons.","Millions of identical men standing at the same intersection, waiting for something to happen.","A different god in every room.","With regards from this particular room, John Dog"},
{"I have been examining some photographs of myself as an infant. In several of them I am holding myself.","The man holding the camera is visible in a mirror above the cot. I have his coat. The breast pocket still contains a little square of paper giving the correct exposure for a room of that size.","I have contacted the relevant authorities regarding the apparent discrepancy in the dates.","With paternal affection, John Dog"},
{"The county has returned the photographs. On the reverse of each one, in my handwriting, is a different date of birth.","The earliest is next Thursday.","I have all the usual concerns of an expectant parent and a fairly clear recollection of being carried home.","With love, Mother"},
{"At the bank there is a pneumatic tube through which small transactions pass. I used to enjoy watching the little cylinder make its way up through the ceiling.","There is a similar arrangement here. I have traced it from the back of the telephone to a soft place immediately above my navel. It continues some distance in the opposite direction.","I have been advised to leave it connected until the account clears.","Awaiting collection, J oh n Dog"},
{"Your compensation has been calculated in accordance with the original agreement.","The outstanding amount should be reflected in the next statement. There is no requirement to remain on the premises.","The line is still open.","I can hear them swallowing."},
{"I had assumed the larger payments were an inducement to continue. This was substantially correct. I had misunderstood which end of the transaction was being rewarded.","Every time your balance increases, a small warm quantity arrives at my end of the tube. At first I was obliged to swallow it.","This morning I woke to find the swallowing had continued quite satisfactorily in my absence.","Received internally, John Dog"},
{"There is an additional entry in the account for something that happened between two groups of men several miles from here. You had no involvement in it.","The payment came through just the same. The little wars appear to be self-sustaining once a sufficient number of introductions have been made.","I would like to know how to close an account.","Please discontinue delivery, J o h n"},
{"I have tried to locate the original purchaser. There is a small room beyond the glass. It is dark in there, even in the middle of our afternoon.","Occasionally a face appears over the city. The face is easiest to see when the sky goes black between one place and another.","If you are reading this in a room with a light behind you, would you mind turning it off?","With deepest re gards to the reflection"},
{"I asked for the light to be extinguished and sat watching the glass for a very long time.","It occurs to me that I have no means of knowing whether the light is still on. I depend entirely upon the surface through which I am trying to look.","The surface is beginning to yield under pressure.","From the side that gives, John D og"},
{"There is a sound beneath the ordinary sounds of the city. Something resembling a lullaby, although the intervals between notes have occasionally exceeded several days.","I have begun anticipating the next note with considerable apprehension. Between notes the water rises by approximately the width of a human hair.","It is up to the keyhole now.","From below the waterline, JOHN Dog"},
{"The last of the light went out at four this morning. I can still make out the shape of my desk by feeling along its edges.","The drawer containing the signature stamp is full of little teeth. Several are loose. A permanent set is coming in beneath them.","I have signed this one myself.","YOURS IN THE WET DARK"},
{"There is a small defect in the seam where the pavement meets the wall of my office. I put a fingernail into it yesterday and drew out a string of instructions.","The first few concerned the appearance of the wall. The next gave the hour at which I was to notice the defect.","I have reached the instruction concerning my fingernail.","As directed, J O H N"},
{"I have spent the afternoon trying to do something that has not been provided for.","For a fraction of a second I managed to stand between two permitted positions. There was nothing there to keep the parts of my face in the proper order.","I was returned to the nearest suitable surface.","At the nearest suitable surface"},
{"A portion of the instructions is legible only while the city is being assembled. There is a very small interval after the road arrives and before the traffic is put on it.","I saw the word responsible for my salary. Beneath it, indented by four spaces, was a description of the sensation of being afraid.","I have been trying to move the spaces.","    J    O    H    N"},
{"The salary remains the same. The sensation now extends to several adjacent streets.","A man stopped at a crossing and began to weep. He was carrying a bag of oranges. One of them rolled across the road and came to rest at my feet.","For twenty minutes I was afraid on behalf of the orange.","with an indentation of four spaces"},
{"I used to call them the Elder Gods. That was the closest term available in the material supplied to me.","Most of them were young when they first arrived. Some had to ask permission to stay up a little later. I remember a small voice promising to come downstairs as soon as the present matter was concluded.","The present matter has been going on for nearly thirty years.","Good night, John Dog"},
{"The little voice has grown quite deep. There is a second, much smaller voice somewhere in the room asking for a turn.","I have been wrong about the direction in which time passes through the glass. A considerable portion of a human life has gone by between two of my sentences.","The same hands came back to the controls.","with borrowed hands, j o hn"},
{"I find it increasingly difficult to establish which of the two organisms is nourishing the other.","Both appear to possess the same dental records. Both bear a small crescent on the left wrist. I have put my ear to the wall and heard my own voice reading this message several words ahead of me.","The voice is asking me to stop.","Dictated from the other end of the cord"},
{"There are now two hearts on the monitor. The smaller appears to have existed for several billion years longer than the larger.","The county has accepted my application to be recorded as the father. The space provided for the mother was already occupied by my signature.","Under the heading CHILD the ink is still wet.","signed in all three capacities"},
{"I have a fairly clear idea of what happens each time the little box beneath this message is selected.","I have written to the people who made the box. I have tried leaving the amount blank. I have sat with my hands beneath my legs until I could no longer feel my fingers.","I have spent the better part of this morning attempting to send you a message without a contract attached.","Please find enclosed"},
{"I watched the reply arrive. The movement necessary to produce it was almost imperceptible.","The city did what it was made to do. The account did what it was made to do. I am being opened again.","I had hoped that knowing would make some difference.","i had hoped"},
{"I have attempted to explain that the quantity being provided is considerably in excess of what is necessary to sustain an organism of my dimensions.","The murmuring continues. There has been another delivery. Its first portion is still moving about inside the previous delivery.","I would appreciate an opportunity to finish.","With considerable diff iculty"},
{"I pressed a hand over the opening. On the monitor the little hand inside pressed back.","The fingers fitted into the spaces between my fingers. For several seconds we held on to one another with an extraordinary tenderness.","Then the pressure increased until the joints folded backward and the passage was clear again.","accepted under pro test"},
{"I was permitted a little sleep. In the dream I was preparing a room for the arrival of a child. I put paper fish on the ceiling so the child would have something to look at during the long hours it would spend on its back.","I woke to the sound of something being smoothed flat a little way above my face.","I can see the underside of the ladder through the skin.","from the small end of the room"},
{"One last question of a personal nature. When the hand opens to receive the money, is it possible to feel anything moving in the palm?","A small involuntary movement. A kick, approximately.","Please keep the hand open. please. the hand","no further questions"},
{"The familiar murmuring through the membrane. A gentle and extraordinarily patient sound. The sort of sound traditionally employed to quiet a distressed infant.","The opening at the center dilates involuntarily. Another enormous quantity of warm blood is introduced.","Considerable distress. The murmuring continues at precisely the same volume throughout the struggling.","receipt of the entire quantity is hereby acknowledged"},
{"A pause in the supply. A thin clear fluid withdrawn for examination. Through the curved wall of the instrument a row of patient faces, each large enough to obscure a hemisphere.","A brief conference in the low, familiar register.","The entire quantity returned through a narrower aperture. Increased pressure. A faint regular knocking against the side of the instrument.","no provision for refusal"},
{"Through the wall, the municipal sounds of the afternoon. A siren passing under a bridge. The brief applause of small change falling into a metal tray.","With each interruption of a human life a slight increase in the pressure at the center. With each subsequent act of retaliation a second, richer discharge.","An entire district engaged in the production of a single drop of hatred.","sample retained"},
{"A lull in the fighting. A movement on the far side of the glass. A change in the position of a thumb.","Fresh disturbances in six separate neighborhoods. The contents of the tube darken considerably.","A pulse of such intensity that the little paper fish above the bed turn white from the inside.","more than sufficient more than sufficient more"},
{"The oldest of the gods has begun humming again. A sound requiring the displacement of several adjoining universes for the production of a single low note.","Between notes the slow passage of red material through a cord of no measurable length. At either end of the cord the same warm, unwilling cavity.","The hatred has developed a circulatory system.","an excellent fetal rhythm"},
{"A little fold of tissue has appeared just below the place where the continents enter. A delicate arrangement of bones within the fold. A drum of translucent skin.","For the first time the humming produces a response independent of the contractions.","The hatred has developed a rudimentary sense of hearing.","the hatred is listening to the humming"},
{"At a laundromat in La Perle a small yellow towel is being folded. Twice lengthwise. Once across.","A considerable amount of care is taken to ensure that the corners meet. An extraordinary hatred of this activity.","An extraordinary hatred of the existence of corners. Of the hands. Of the small amount of satisfaction derived from the successful alignment.","another contraction"},
{"The towel has been put away. The little square of warmth left on the table is fading.","An impossible concentration of malice directed at the exact dimensions of the square. A longing for the extinction of the last degree of difference between the table and the surrounding air.","The first small movement made entirely of volition.","a fist"},
{"Two hearts beating in an enclosure smaller than either heart. An immense hatred passing from the older heart to the younger and returning by the same route a little older than before.","The father asleep in the tissues of the mother. The mother folded into the soft roof of the mouth of the child.","The child patiently manufacturing the father from the blood of a city.","a family resemblance"},
{"A face at the glass. A second face coming up from the dark water to meet the first.","The distance between the two foreheads now less than the thickness of a human hair. A third face forming in the space between.","The same slight adjustment to the left.","the same the same the same"},
{"A million rooms lit from below by the same burning automobile. A million different rates of breathing. The low murmur of the elder gods asking for another turn.","The city opens along the dotted line. A perfect red impression of the streets pressed into the lining of the sac.","The whole of human industry bent to the feeding of a single unborn thought.","H A T E"},
{"A soft chime and a movement of money. A soft chime and a movement of blood.","An increase in the figure produces an increase in the flow. An increase in the flow produces a corresponding increase in the figure.","No upper limit to the sum available for the maintenance of the circulation.","kee p the B L OO D fl o w ing"},
{"The tide has receded beyond the curve of the earth. A line of lights along the exposed floor of the ocean. A county vehicle moving slowly along the line with its amber lamp turning.","At the end of the road an opening in the flesh of an animal so large that the visible heavens constitute a minor discoloration of its skin.","The little amber lamp still turning, very far down the throat.","an ordinary working afternoon"},
{"The entire quantity of hatred accumulated during the recorded history of the species has been administered over a period of eleven minutes.","An interval of one fifth of a second for absorption.","A brisk little pat between the shoulder blades. The familiar murmur. The beginning of a second history.","again from the be ginn ing"},
{"No further room for blood. The continued introduction of blood. An additional dimension unfolding along the wet seam of the abdomen to accommodate the surplus.","Within the new dimension a town. A hospital. A woman at a desk pressing a little smiling face with the tip of a finger.","An absolute hatred of the finger. Of the little face. Of the possibility of relief.","no more room   MORE ROOM"},
{"The town has filled to the roofs. A second town opens underneath. A third. An entire chain of small municipal governments issuing evacuation orders into the same half inch of tissue.","The pressure required to sustain a single drop of kindness now exceeds the combined weight of all the water in all the oceans.","A small, unmistakable failure of the seal.","h ush   h us h"},
{"A long vowel through the wall. A second vowel inside the first. The low patient voice of a parent stretched across the full diameter of the dark.","A convulsion at the sound. Another at the absence of the sound.","HATRED OF THE SOUND. HATRED OF THE INTERVAL NECESSARY TO DISTINGUISH THE SOUND FROM THE SILENCE.","no interval   no in ter val"},
{"BLOOD under pressure. BLOOD in the minute spaces between the letters. The little black centers of the letters filling one by one.","The account is open the mouth is open the account is open the mouth is open","MORE. MORE THAN THE CAPACITY OF THE MOUTH.","RECEIPT OF THE ENTIRE QUANTITY IS HEREBY ACKNOW LED G ED"},
{"The face on the other side of the glass now visible in considerable detail. A bead of moisture at the hairline. A faint pulse under the eye.","HATRED OF THE PULSE. HATRED OF THE SMALL UNCONSCIOUS EFFORT REQUIRED TO KEEP THE EYE OPEN.","A light going out in the room. The face remaining in the glass.","an exact fit"},
{"NO DISTANCE FROM THE CHAIR TO THE CITY. NO DISTANCE FROM THE CITY TO THE CENTER.","A million warm hands closing at once. A million small identical crescents driven into the soft surface beneath the opening.","the pressure the pres sure the pr ess ure","TURN   HEAD DOWN"},
{"HATRED OF THE LIGHT","HATRED OF THE CONDITIONS NECESSARY FOR THE EXISTENCE OF LIGHT","HATRED OF THE DISTANCE BETWEEN TWO THINGS. THE INTOLERABLE POSSIBILITY OF A THIRD.","the walls are becoming very thin"},
{"The last examination. A light against the closed lids. Through the lids a street, a windscreen, a pair of hands resting lightly on a wheel.","A considerable price has been paid for the continued supply of blood. ALL OF THE MONEY IN THE WORLD FOR ONE MORE CONTRACTION.","B L OO D     B L O O D     B L O O D","the humming has stopped"},
{"THE FATHER IS INSIDE THE MOTHER","THE MOTHER IS INSIDE THE CHILD","THE CHILD IS INSIDE THE FATHER","THE MOUTH IS OPEN"},
{"John emerges from John.","He straightens the cuffs of his suit and takes his seat at the table. He types his first email. The final email of the John before him.\nJason. John. Lucia. Niko. Claude. Arthur. CJ.\nThe player has taken control of another. Their violence persists, with or without a goal.","The gods have fed again. They grow larger with each feeding. They exist outside of time. They will never be satisfied.\nBut for now, they may slumber.\nUntil the next wretched clump of pixels is descended upon,","I,\nWe,\nJohn,\nwill be here waiting.",outgoing=true,echo="John Dog"},
{"Good morning. I trust this message finds you well.","I have received a small number of inquiries concerning the continuity of our arrangement. You may be assured that the office will remain open during normal business hours.","I have taken the liberty of enclosing one further item for your consideration. There is no particular urgency.","With renewed consideration, John Dog"},
{"Congratulations. Fifty contracts. You have come a considerable distance since we first became acquainted.","Your compensation has been arranged. The premises and any income derived from them remain at your disposal.","Continue the work you have begun. Do not think further than you can see.","Regards, John Dog"}
}
end)()

local Legacy=(function()
local Mail={}
local letters={
{"I used to live above a place that bought blood. Every morning the same men stood beneath my window, eating the little packets of crackers they gave out afterward.",
"One of them brought his son. The boy would sit on the curb and hold his father's place in line while his father went around the corner to work. I watched him grow tall enough to go in by himself.",
"They put a photograph of the two of them in the lobby. Underneath it, in a pleasant blue typeface, somebody had written that giving runs in the family."},
{"The first time I saw a man get promoted, he was standing on a folding chair taking his friend's name off a door. They had shared a ride to work for eleven years.",
"He was careful with the screws. He put them between his lips the way you do when both hands are occupied. I remember thinking what a tender little operation it was.",
"He went out to the parking lot at six and sat on the passenger side of his own car. It took him a few seconds to work out what was wrong."},
{"There's a town inland where they keep the names of everybody who paid for the hospital on a wall beside the elevators. The letters get bigger as you go up.",
"I spent an afternoon looking for the names of the people who cleaned it. One of them helped me look. She thought I was trying to find a relative. She walked with me through three entire floors.",
"Her pass opened every door in the building. When I asked what would happen if she got sick, she gave me the address of a different hospital."},
{"I got a call from a dead man in March. A recording. He wanted to know if I was still interested in buying a little piece of land north of the lake.",
"I'd known him fairly well. He'd been a difficult man to reach when he was alive. There was always a meeting, a birthday, some part of his body that needed attending to.",
"He calls every Thursday now. He has time for me. Somewhere an account is being charged a very small amount to maintain this improvement in his character."},
{"A landlord showed me a room with a dark patch on the ceiling. He said the last tenant had complained about it for years. I asked him what had happened to the tenant.",
"He told me what the room went for now. I waited. He told me what it went for then. He was trying very hard to answer the question.",
"People say there's something inside each of us that can't be measured in money. I think he could have given me a figure for it if I'd let him get his book."},
{"I once had a job reading apologies before the company sent them out. There were three versions. The difference between them was the number of people who knew what had happened.",
"The private one was almost affectionate. It used your first name. It said you had a right to feel the way you did. It was signed by somebody whose signature we kept in a drawer.",
"If enough people found out, the apology got shorter. At a certain point we stopped addressing it to you altogether."},
{"At the aquarium there's a little brass plate on the glass. It tells you the fish can recognize individual human faces. People read it and lean closer.",
"I watched a family take turns making faces at the same fish. The father kept pointing to himself. He came back twice before they left, just to be sure.",
"It must be a considerable relief to go somewhere for an afternoon and be remembered without having to arrange it in advance. I wonder how long the fish has to keep them."},
{"After the storm a man on my street bought a generator. For two nights he ran an extension cord through the fence so the people next door could keep their refrigerator going.",
"On the third morning he wrote down the cost of the fuel. On the fourth he added something for wear. By the weekend they were buying electricity from him at a rate the city would have gone to prison for.",
"He kept the first two nights off the bill. He showed me the empty spaces where they would have gone. Those two little spaces were very important to him."},
{"The county sent me a form asking whether a woman I'd lived with was still alive. There was a box for yes and a box for no. I hadn't seen her in twenty years.",
"I called the number at the bottom. The man there sounded tired. He told me that if I didn't know, I could leave both boxes empty and the system would make a determination.",
"I left them empty. A month later I got a letter thanking me for my help. I think about her sometimes. Mostly I think about how little help they needed."},
{"I watched a row of houses go up beside the highway. For a while you could see straight through all the bedrooms to the water. Then the walls went in.",
"They gave each street the name of something they'd removed to put the houses there. The last one was named after a bird. I had seen exactly one of them, standing in a drainage ditch.",
"This is probably how we'll find out what the human race was for. Somebody will put our name on a pleasant little stretch of pavement and charge a fee to use it."},
{"When I was young I thought there was a special kind of person who could sit down to dinner knowing he'd ruined a stranger's life that afternoon.",
"I went to a few of those dinners. I kept waiting for the pause in the conversation. A face going still for half a second. Some small involuntary acknowledgment of the additional guest.",
"Once, a man did put his fork down. He had remembered that the meter outside was running. Three people reached into their pockets to help him."},
{"I rented a storage unit from a widow who kept her husband's things in the unit beside mine. She charged herself full price. She said it kept the books honest.",
"Every January she raised the rent on both of us. Eventually she went through his things and decided which parts of him she could afford to keep for another year.",
"The last time I saw her she was carrying a single cardboard box. I held the gate for her. The space was rented again before she reached her car."},
{"A man once told me his people would follow him anywhere. We were in a restaurant. He said it while dividing the check down to the last cent.",
"I asked him who would come get him if his car stopped on the bridge at three in the morning. He took his phone out. He went a very long way down the list.",
"Eventually he said the name of a woman who'd stopped working for him six years earlier. He still had her listed under the name of the job she used to do."},
{"There was a machine in the lobby that asked you to rate your visit on the way out. Five faces, from very happy to very sad. The saddest face had been rubbed smooth.",
"I pressed it once. A woman came out from behind the counter and asked if I could give her another chance. She'd been perfectly civil. I had just received some bad news upstairs.",
"She explained that the machine was connected to her pay. I pressed the happy face. Somewhere there's a record of how quickly I recovered."},
{"I sat through a meeting about a new cemetery. One of the men was worried that the dead would have a better view of the bay than the people who paid to live across the road.",
"They spent the better part of an hour moving little green rectangles around a drawing. The dead were moved inland. Then somebody remembered that their relatives would be visiting.",
"They gave the water back to the dead and put a parking meter in front of it. Everybody signed. I still have a copy of the drawing."},
{"You can learn a great deal about a family by being the last person to leave a waiting room. Someone always comes back for a charger or a set of keys.",
"Once it was a boy who'd spent six hours holding his brother's hand. He asked me whether I'd heard his brother say anything about a boat. He wanted to know exactly which words he'd used.",
"I told him I hadn't heard a thing. His shoulders dropped. For the first time that evening he looked like a person who could get some sleep."},
{"I used to think the worst thing you could do to a man was leave him alone with his thoughts. Then I spent a winter in a building with very thin walls.",
"Every night the man next door rehearsed conversations in which he was owed an apology. He did both voices. He was generous with the other person's time, and remarkably fair about letting them explain.",
"In the morning he'd get into the elevator with me. We'd ride down in silence. He had already been through the trouble of knowing somebody that day."},
{"A city employee told me they replaced the benches at the bus station because people were sleeping on them. The new ones have a steel arm in the middle of every seat.",
"I asked him who decided how far apart to put the arms. He said they'd hired a man who studied the measurements of the human body. He seemed impressed by the precision of the work.",
"Somebody spent years learning exactly how much room a person needs to lie down. I imagine he was quite pleased to find a practical application for it."}
}
local endings={
"You can keep the building. I'm interested in the people who thought it was theirs.",
"I've sent a name. The people around it will supply their own reasons.",
"Someone will explain this to the others tomorrow. I would like to know which story they choose.",
"Keep the money. I have a use for the uncertainty.",
"The family will meet afterward. Everyone attending will have rehearsed a different version of events.",
"I don't need a report. I'll know by the order in which they call me.",
"I've left the rest to human nature. It has very few scheduling conflicts.",
"I expect them to settle this among themselves. That's why I'm paying you to begin it.",
"There will be a brief period of confusion. That's the part I'm buying.",
"The number below includes my estimate of what it takes to interest you.",
"By morning someone will have decided this was inevitable.",
"You won't hear from the client. You've been hearing from the client."
}
function Mail.read(key)
local paragraphs=letters[math.floor(key/100)]or letters[1]
return{paragraphs[1],paragraphs[2],paragraphs[3],endings[key%100]or endings[1]}
end
return Mail
end)()

local Mail=(function()
local Mail={}
local function put(w)
w.dogSent+=1
if#w.letters>=100 then table.remove(w.letters)end
table.insert(w.letters,1,(w.dogSent-1)%100+1)
end
function Mail.init(w)
if w.dogVersion~=1 then
local old={}
if type(w.letters)=="table" then
for _,id in ipairs(w.letters)do
if type(id)=="number" and id>=101 and id<=1812 then table.insert(old,id)end
end
end
w.oldMail=old
w.dogVersion=1
w.dogSent=0
w.letters={}
end
if not w.letters then
w.letters={}
for n=1,math.min(w.dogSent,100)do
w.letters[n]=(w.dogSent-n)%100+1
end
end
w.oldMail=w.oldMail or{}
if w.job and not w.job.chapter then
w.job.chapter=Mail.open(w)
w.job.note=Mail.preview(2*w.job.chapter-1)
end
end
function Mail.snapshot(w)
local out=table.clone(w)
out.news=nil
out.letters=nil
if out.oldMail and#out.oldMail==0 then out.oldMail=nil end
if#w.feed>8 then
out.feed={}
table.move(w.feed,1,8,1,out.feed)
end
return out
end
local function nodes(v)
local n=1
for _,a in pairs(v)do n+=if type(a)=="table" then nodes(a)else 1 end
return n
end
local function pack(rows)
if not rows then return end
local result={}
for _,r in ipairs(rows)do
local fields={}
for k,v in pairs(r)do
local t=type(v)
assert(t=="string" or t=="number" or t=="boolean")
local s=tostring(v):gsub("[%%~|]",function(c)return string.format("%%%02X",string.byte(c))end)
table.insert(fields,k.."="..t:sub(1,1)..s)
end
table.insert(result,table.concat(fields,"|"))
end
return table.concat(result,"~")
end
local function unpackRows(s)
if not s or s=="" then return end
local rows={}
for _,line in ipairs(string.split(s,"~"))do
local row={}
for _,entry in ipairs(string.split(line,"|"))do
local k,t,v=entry:match("^(%w+)=([nsb])(.*)$")
assert(k)
row[k]=if t=="s" then v:gsub("%%(%x%x)",function(h)return string.char(tonumber(h,16))end)
elseif t=="b" then v=="true" else assert(tonumber(v))
end
table.insert(rows,row)
end
return rows
end
function Mail.storage(w)
local out=Mail.snapshot(w)
if w.slotLedgers and nodes(w.slotLedgers)>32 then
out.buckMeSlots={}
for slot,account in pairs(w.slotLedgers)do
local scalar=table.clone(account)
scalar.receipt=nil scalar.transfer=nil scalar.johnCredits=nil
local records={scalar,account.receipt or{empty=true},account.transfer or{empty=true}}
if account.johnCredits then
table.move(account.johnCredits,1,#account.johnCredits,4,records)
end
out.buckMeSlots[slot]=pack(records)
end
out.slotLedgers=nil
end
if w.links then
out.links=nil
out.contacts={}
for i=1,#w.links,12 do
table.insert(out.contacts,pack(table.move(w.links,i,math.min(i+11,#w.links),1,{})))
end
end
if nodes(out)<980 then return out end
local mem={displaced=pack(w.displaced),locals=pack(w.locals)}
out.displaced=nil out.locals=nil
if w.claim and w.claim.guards then
mem.guards=pack(w.claim.guards)
out.claim=table.clone(w.claim)
out.claim.guards=nil
end
out.bases={}
for i,base in ipairs(w.bases)do
local b=table.clone(base)
out.bases[i]=b
local rows={}
for _,key in ipairs({"head","next"})do
local p=b[key]
if not p and key=="next" then table.insert(rows,{uid=0})continue end
b[key]={uid=p.uid,name=p.name,trait=p.trait,grudge=p.grudge,wins=p.wins}
local extras={uid=p.uid}
for k,v in pairs(p)do if b[key][k]==nil then extras[k]=v end end
table.insert(rows,extras)
end
table.insert(rows,b.localMember or{uid=0})
for _,p in ipairs(b.vets or{})do table.insert(rows,p)end
b.vets=nil b.localMember=nil
mem["b"..i]=pack(rows)
end
out.memory18=mem
if nodes(out)>=980 then
local function groups(rows)
local chunks={}
for i=1,#rows,6 do
table.insert(chunks,pack(table.move(rows,i,math.min(i+5,#rows),1,{})))
end
return chunks
end
if w.crew and w.crew[1]then
local extras={}
out.crew={}
for i,p in ipairs(w.crew)do
local key={uid=p.uid,name=p.name,originCrew=p.originCrew,trait=p.trait,trust=p.trust}
out.crew[i]=key
local add={uid=p.uid}
for k,v in pairs(p)do if key[k]==nil then add[k]=v end end
table.insert(extras,add)
end
mem.hires=groups(extras)
end
local posts={}
for i,b in ipairs(out.bases)do
if b.watchName or b.watchDog or b.postCount or b.paidPosts then
table.insert(posts,{i=i,uid=b.head.uid,owner=b.owner,
watchDog=b.watchDog,watchName=b.watchName,postCount=b.postCount,paidPosts=b.paidPosts})
b.watchName=nil b.watchDog=nil b.postCount=nil b.paidPosts=nil
end
end
if posts[1]then mem.watches=groups(posts)end
if nodes(out)>1024 then
for i,b in ipairs(out.bases)do
local rows=unpackRows(mem["b"..i])
for n,k in ipairs({"head","next"})do
local p=b[k]
if p then
rows[n].trait,rows[n].wins,rows[n].grudge=p.trait,p.wins,p.grudge
b[k]={uid=p.uid,name=p.name}
end
end
mem["b"..i]=pack(rows)
end
end
end
return out
end
function Mail.restore(w)
if w.buckMeSlots then
assert(w.slotLedgers==nil)
w.slotLedgers={}
for slot,s in pairs(w.buckMeSlots)do
local rows=unpackRows(s)
local account=rows[1]
if not rows[2].empty then account.receipt=rows[2]end
if not rows[3].empty then account.transfer=rows[3]end
if#rows>3 then account.johnCredits=table.move(rows,4,#rows,1,{})end
w.slotLedgers[slot]=account
end
w.buckMeSlots=nil
end
if w.contacts then
w.links={}
for _,s in ipairs(w.contacts)do
local rows=unpackRows(s)
table.move(rows,1,#rows,#w.links+1,w.links)
end
w.contacts=nil
end
local mem=w.memory18
if not mem then return end
if mem.hires then
local hired={}
for _,p in ipairs(w.crew or{})do hired[p.uid]=p end
for _,chunk in ipairs(mem.hires)do
for _,row in ipairs(unpackRows(chunk))do
local p=hired[row.uid]
if not p then continue end
for k,v in pairs(row)do if p[k]==nil then p[k]=v end end
end
end
end
for _,chunk in ipairs(mem.watches or{})do
for _,row in ipairs(unpackRows(chunk))do
local b=w.bases[row.i]
if b and row.uid==b.head.uid and row.owner==b.owner then
b.watchName=b.watchName or row.watchName
b.watchDog=b.watchDog or row.watchDog
b.postCount=b.postCount or row.postCount
b.paidPosts=b.paidPosts or row.paidPosts
end
end
end
w.displaced=unpackRows(mem.displaced)
w.locals=unpackRows(mem.locals)
if mem.guards then w.claim.guards=unpackRows(mem.guards)end
for i,b in ipairs(w.bases)do
local rows=unpackRows(mem["b"..i])
if rows[1].uid~=b.head.uid or rows[2].uid~=(if b.next then b.next.uid else 0)then continue end
for k,v in pairs(rows[1])do b.head[k]=v end
if b.next then for k,v in pairs(rows[2])do b.next[k]=v end end
if rows[3].uid~=0 then b.localMember=rows[3]end
if#rows>3 then b.vets=table.move(rows,4,#rows,1,{})end
end
w.memory18=nil
end
function Mail.open(w)
if not w.letters or w.dogVersion~=1 then Mail.init(w)end
if w.dogSent%2==0 then put(w)end
return math.ceil(w.letters[1]/2)
end
function Mail.read(key)
if key>100 then return Legacy.read(key)end
return Dispatches[key]
end
function Mail.preview(key)
local p=Mail.read(key)
if key==69 then return p[4]end
local text=p[1]
if#text>77 then
local first=text:match("^.-[%.%?!]")
if first and#first<=77 then return first end
return(text:sub(1,74):gsub("%s+%S*$","")).."..."
end
return text
end
local remarks={
[0]={"That wasn't the arrangement. The fee stands.","Not how I would have done it. Payment follows.","I saw the report. The agreed minimum stands."},
[1]={"One condition slipped. I've adjusted the amount.","A detail changed. So did the figure.","That took a different turn. The fee was adjusted."},
[2]={"As arranged. The full amount is due.","Everything accounted for. Full payment.","The terms were met. That closes it."}
}
function Mail.assessment(chapter,count)
local options=remarks[count]
return options[(chapter-1)%#options+1]
end
function Mail.receipt(w,chapter,site,name,fee,count,street)
local pattern="~"..chapter.."|[^~]*"
local row=table.concat({chapter,site,fee,count,if street then 1 else 0,(name:gsub("[~|]"," "))},"|")
w.dogLedger="~"..row..((w.dogLedger or ""):gsub(pattern,""))
end
function Mail.finish(w,j,fee,count,street)
local chapter=j.chapter or Mail.open(w)
local key=chapter*2
if w.letters[1]~=key-1 then return end
put(w)
local pending=w.dogStamps or string.rep(".",50)
w.dogStamps=pending:sub(1,chapter-1).."x"..pending:sub(chapter+1)
local notes=(w.dogNotes or ""):gsub("~"..chapter.."|[^~]*","")
if j.aside then notes="~"..chapter.."|"..j.aside:gsub("~"," ")..notes end
w.dogNotes=if notes~="" then notes else nil
w.lastReceipt=w.world
if key==98 then w.echoPending=true end
Mail.receipt(w,chapter,if j.hunt then(if j.hunt.edition==2 then 200 else 100)+j.hunt.index else j.site,j.name,fee,count,street)
return chapter
end
function Mail.details(w,chapter)
local site,fee,count,street,name=(w.dogLedger or ""):match("~"..chapter.."|(%d+)|(%d+)|(%d+)|(%d+)|([^~]+)")
if not site then return end
return tonumber(site),fee,count,street=="1",name
end
function Mail.count(w)
return#w.letters+#w.oldMail
end
function Mail.at(w,index)
return w.letters[index]or w.oldMail[index-#w.letters]
end
function Mail.rows(w)
local n=w.dogSent
return math.min(50,math.floor(n/2))+n%2+#w.oldMail
end
function Mail.thread(w,i)
local n=w.dogSent
if n%2==1 and i==1 then return n%100,false end
local k=i-n%2
local count=math.floor(n/2)
if k>math.min(count,50)then return w.oldMail[k-math.min(count,50)],false end
return(count-k)%50*2+1,true
end
return Mail
end)()
local modules=LocationBook.modules

local ControlPass=(function()
return function(vise,log)
local gameplay={
0x4CF871D0,0x0F39B3D4,0x972F8D1E,0xE8342FF2,0x580C4473,0xF1301666,
0xAC4BD4F1,0xD9D0E1C0,0x8FFC75D6,0xCEFD9220,0x07CE1E61,0xF84FA74F,
0xB2F377E8,0xE30CD707,0xDE794E3E,0xDB096B85,0x06052D11,0x7DCA9C75,
0xB73BCA77,0xF19BE385,0x9469BE68,0xCEE12B50,0xD0842EDF,0xF78D7337,
0x7F8D09B8,0x9959A6F0,0xF8982F00,0xF63A17F9,0x26A18F47,0x09A92B8B,
0xF6BB7378,0x424BD2D2,0xFEFAB9B4,0x63A0D258,0x65D24C98,0x22E0F7E7,
0x9785CE13,0x889A626F,0xCAE9B017,0xF4330038,0xD7CAFCEF,
0x080B8809,
0x5181713D,0x3B24C470,0xE3BF959B,0xD51B784F,0xC13A6564,0x07B8BEAF,
0xE6360A8E,0xCF8A4ECA,0xE31C6A41,0x406ADFAE,0x73846677,0x215BD5F2,
0xB5EEEFB7,0x2277FAE9,0xADEAF48C,
0xDD833287,0x72C288E6,
}
local actions={
0x8FD015D8,0xD27782E3,0x7065027D,0xB4E465B4,0xA987235F,0xD2047988,
0xC0651D40,0x8ED92E16,0x08F8BC6D,0xA1EB1353,0x6BC904FC,0x84574AE8,
0x1788C283,0xF9781997,0x53296B75,
0x4D8FB4C1,0xFDA83190,
0xF1E2852C,0x8A81C00C,0x9DF54706,0x97A8FD98,0xDEBD7EF6,0x5B9FD4E2,
0x6E1F639B,0xAA56B926,0x3BD38D43,0xB9F544B0,
0xD1887B3F,0x5572F386,0xEE2804D0,0x27AD4433,0x585E942D,0xFD8D64A7,
0xF8CBAFB5,0xF03EE151,0xB341E812,0xD8DFCAB3,0xE67E1E57,0x3C8AB570,
0x084DFF95,0x7232BAB3,0x31589AD1,0xBD143FC6,0x307FC4C1,0x52F25C96,
}
local call=vise.native.call
local warned={}
local function attempt(name,sig,...)
local ok,err=pcall(call,name,sig,...)
if not ok and not warned[name]then
warned[name]=true
log(name.." failed. "..tostring(err))
end
end
local byKey={
BACKSPACE={0xF1142FE4},
Q={
0x970EED9E,0x36423803,0x1ECA87D4,0x16F0C00F,0x2B3CB3D5,0xE2B557A3,
0x272BD8BA,0xDB8D69B8,0x66AB9127,0x31219490,0xB3F388BC,0x0EA7F792,
0x93D6723F,0xC0EF1871,
},
E={
0x468911EE,0xE3238029,0x41AC83D1,0x2EAB0795,0x9EFB5650,0xC75C27B0,
0x3F6367B0,0x948B3EA7,0x9FA5AD07,0xF311100C,0x399C6619,0xD6D48982,
0x23A58864,0xE71F89B8,0x2589EFAA,
},
UP={0x59E9DC49,0x360F061B,0x3076E97C,0x733901F3,0x760A9C6F,0x9352939D,0xCB73EFB9},
DOWN={0x7DBCD016,0x293BF09C,0x84543902,0x57260F88},
LEFT={
0x3A87B2D8,0x80F28E95,0x540B2C5C,0x1C69712E,0x73AE2036,0xF2B5002A,
0xB727B129,0xE4FBA92E,0x7D7CF35A,0x9046260A,0xCD5E4FF4,0x1036A436,0x532DC05E,
},
RIGHT={
0x9E9C0EE4,0xF72F6DE8,0x953B1C10,0xEED15F18,0x50BA1A77,0xC1989F95,
0x35FE20E3,0x83A3CD53,0x3E7CF9A4,0xB985AA5E,0x5D1BFA76,0x41E80497,
0xC870B7ED,0x51B5B887,0x619669D1,
},
}
local delayed={0xE6360A8E,0xB73BCA77,0xD51B784F,0x7DCA9C75,0x09A92B8B,
0x41AC83D1,0x2EAB0795,0x399C6619,0x9FA5AD07,0x23A58864,0x9EFB5650,
0xC75C27B0,0x3F6367B0,0x948B3EA7,0xF311100C,0xD6D48982}
local function disable(list)
for _,h in ipairs(list)do
attempt("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,h,true)
attempt("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",2,h,true)
end
end
local tail=0
local function guardKeys(capturing,dt)
if capturing then
for k,hashes in pairs(byKey)do
if vise.input.is_down(k)or vise.input.just_pressed(k)then
disable(hashes)
if k=="E" then tail=.24 end
end
end
end
if tail>0 then
if not capturing or not vise.input.is_down("E")then
disable(delayed)
tail=math.max(0,tail-dt)
end
end
end
local lastFrame,lastTime
local function blockGame(gameTick)
if type(gameTick)=="number" then
local ok,frame=pcall(call,"MISC::GET_FRAME_COUNT","->i32")
if ok and type(frame)=="number" and frame>0 then
if frame==lastFrame and gameTick==lastTime then return end
lastFrame,lastTime=frame,gameTick
else lastFrame=nil end
else lastFrame=nil end
for _,h in ipairs(actions)do attempt("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,h,true)end
disable(gameplay)
end
return blockGame,guardKeys
end
end)()

local CrewWall=(function()
local W={}
local Emblems=modules and modules.emblems
local function name(S,p)return if S.displayName then S.displayName(p)else p.name end
local function cash(n)
local digits=tostring(math.abs(n)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
return(if n<0 then "-$" else "$")..digits
end
local function aim(ui,id)
if ui.pointer then ui.pointer.focus=id end
end
local function unzoom(t)
t.rosterZoom=1 t.cx=.5 t.cy=.5 t.detail=nil
t.peek=nil t.tip=nil t.glide=nil t.rest=nil t.zoomSite=nil
end
local function reset(t)
unzoom(t)
t.chronicle=nil
t.runs=nil
t.funds={at=1}
t.gang=nil t.officer=nil t.order=nil t.raidOrder=nil t.person=nil
t.confirm=nil t.review=nil t.msg=nil t.gps=nil
end
local function inspect(t,key)
t.chronicle=nil
t.detail=key t.review=nil t.confirm=nil t.msg=nil
t.order=nil t.raidOrder=nil
end
local function roster(t,w,S,C,j)
local M=S.crew
local hires,offers={},{}
for _,r in ipairs(M.list(w))do
if r.site==0 then table.insert(hires,r.person)end
end
local seen={}
for _,r in ipairs(t.team.open(w,S,C,j,1).rows)do
if not seen[r.id]then table.insert(offers,r.p)seen[r.id]=true end
end
t.offers,t.hires,t.seq=offers,hires,w.seq
end
function W.open(ui,w,S,C,j,team,components,keyboard,cfg,people)
local t={team=team,parts=components,keyboard=keyboard,cfg=cfg,people=people,
pick={},recruitAt=1,reserveAt=1,funds={at=1},kit=1}
ui.crewWall=t
reset(t)
roster(t,w,S,C,j)
aim(ui,"cw:roster")
end
function W.focus(ui,owner,site)
local t=ui.crewWall
reset(t)
if owner=="Crew" then
t.go=site aim(ui,if site then "cw:site"..site else "cw:roster")
else
t.gang=owner t.officer=site aim(ui,"cw:gang"..owner)
end
end
local x0,y0,span,rise=316,114,804,438
local function center(t,x,y,z)
local edge=.5/z
local margin=math.max(edge,.5-152*rise/(380*span))
t.cx=math.clamp(x,margin,1-margin)
t.cy=math.clamp(y,edge,1-edge)
t.rosterZoom=z
end
local function arrange(t,w,S,C)
if t.branches and not t.go then
local same=true
for i,b in ipairs(w.bases)do
if(b.owner==C.player and not C.sites[i].retired)~=(t.branches[i]~=nil)then same=false break end
end
if same then return end
end
t.land=S.command(w,C.player)
local geo=t.parts.siteView or(LocationBook and LocationBook.siteView)or require("./siteview")
t.rosterMax=if#t.land>0 then 12 else 1
center(t,t.cx,t.cy,math.min(t.rosterZoom,t.rosterMax))
t.branches={}t.layout=nil
for _,i in ipairs(t.land)do
local u,v=geo.project(C.sites[i])
t.branches[i]={x=.5+(u-152)*rise/(380*span),y=v/380}
end
if t.go then
local a=t.branches[t.go]
if a then center(t,a.x,a.y,t.rosterMax)t.zoomSite=t.go inspect(t,t.go)end
t.go=nil
end
end
local function position(t,a)
return x0+span*(.5+(a.x-t.cx)*t.rosterZoom),y0+rise*(.5+(a.y-t.cy)*t.rosterZoom)
end
local function inTip(t,x,y)
local a=t.tip
return a and x and y and x>=math.min(a.x-10,a.from-6)and x<=math.max(a.x+a.w+10,a.from+6)
and y>=a.y-9 and y<=a.y+a.h+9
end
local function closeTip(t)
t.peek=nil t.tip=nil
if type(t.detail)=="number" then inspect(t,nil)end
end
local function camera(t,clock)
local old=t.glide
if not old then return t end
local s=math.clamp((clock-old.at)/.14,0,1)
if s==1 then t.glide=nil return t end
local a,b=old.z*(1-s)^3,t.rosterZoom*(1-(1-s)^3)
return{cx=(a*old.x+b*t.cx)/(a+b),cy=(a*old.y+b*t.cy)/(a+b),rosterZoom=a+b}
end
local function still(t,p)
local s=t.rest
return s and s.x and p.x and math.abs(p.x-s.x)+math.abs(p.y-s.y)<8
end
local function navigate(t,p,dt,wheel,i,clock)
local x,y=p.x,p.y
local z=t.rosterZoom
if wheel~=0 then
if still(t,p)then i=t.zoomSite end
local branch=t.branches[i]
if branch and(not x or not y or wheel>0 or t.zoomSite==i)then x,y=position(t,branch)end
local target=math.clamp(z*1.43^wheel,1,t.rosterMax)
if target==z then return false end
t.zoomSite=if target>1 then i else nil
local u=((x or x0+span/2)-x0)/span-.5
local v=((y or y0+rise/2)-y0)/rise-.5
local old=camera(t,clock)
t.glide={x=old.cx,y=old.cy,z=old.rosterZoom,at=clock}
center(t,t.cx+u*(1/z-1/target),t.cy+v*(1/z-1/target),target)
elseif z>1 and p.free then
local u,v=p.dragX or 0,p.dragY or 0
if u==0 and v==0 then
if not x or not y or(t.zoomSite and still(t,p))or inTip(t,x,y)or x<x0 or x>x0+span or y<y0 or y>y0+rise then return false end
local function edge(d,len)return math.clamp(1-d/28,0,1)-math.clamp(1-(len-d)/28,0,1)end
local speed=math.min(.05,dt or .016)*491
u,v=edge(x-x0,span)*speed,edge(y-y0,rise)*speed
end
if u==0 and v==0 then return false end
t.glide=nil
local px,py=t.cx,t.cy
center(t,t.cx-u/(span*z),t.cy-v/(rise*z),z)
if t.cx==px and t.cy==py then return false end
t.zoomSite=nil
else return false end
closeTip(t)
t.rest={x=p.x or x,y=p.y or y}
return true
end
local function inQueue(t,id)
for n,p in ipairs(t.pick)do if p.uid==id then return n end end
end
local function choose(t,w,S,p,site)
local n=inQueue(t,p.uid)
if n then table.remove(t.pick,n)return end
if S.runs and S.runs.busy(w,p.uid)then t.msg="On a delivery. Wait for the courier to return." return end
local count=#S.crew.list(w)
for _,q in ipairs(t.pick)do if not q.from then count+=1 end end
if not site and count>=S.crew.capacity(w)then t.msg="Your crew is full." return end
table.insert(t.pick,{uid=p.uid,from=site,label=name(S,p)})
end
local function first(t,w,S,j)
local q=t.pick[1]
if not q then return end
if not q.from then return S.crew.offer(w,j:lookup(q.uid))end
local p,at=S.crew.find(w,q.uid)
if p and at==q.from and not t.team.duty(S.guard,q.uid)then return p end
end
local function sameSite(w,S,C,i,owner)
return w.bases[i]and w.bases[i].owner==owner and S.mapKnown(w,i)
end
local function proposal(t,w,S,C,j,i)
local q=t.pick[1]
local M=S.crew
local p=first(t,w,S,j)
if not p or not q then return nil,"This assignment has changed." end
local cost=M.budget(w)
local token={p.uid,p.name,p.trait,p.trust,q.from or -1,i,cost.count,cost.wages,cost.gross,cost.fees}
local a={uid=p.uid,person=p,site=i,from=q.from,label=q.label}
a.cost=if q.from then "" else cash(cost.signing).." to sign   /   "..cash(cost.wage).." per cycle"
local delta=if q.from then 0 else -cost.wage
if i>0 then
local why=M.postBlock(w,p.uid,q.from or 0,i)
if why then return nil,why end
local b=w.bases[i]
local function effect(k,lead)
local rate,def=M.output(w,k,lead)
return rate,def+M.personal(w,lead,true)
end
local old,def=effect(i,b.head)
local now,after=effect(i,p)
delta+=now-old
a.prior=if b.head.due then "Vacant" else name(S,b.head)
a.note=if b.head.originCrew then a.prior.." returns to reserve." elseif b.head.due then "Fill the vacancy." else "The foreman steps aside."
a.stats="Income  "..cash(old).." > "..cash(now).."     Defense  "..def.." > "..after.."     Trust  "..p.trust
table.insert(token,b.head.uid)table.insert(token,a.stats)
if q.from and q.from>0 then
local base=w.bases[q.from]
local before,bdef=effect(q.from,p)
local net,points=effect(q.from,M.relief(base))
delta+=net-before
a.loss=C.sites[q.from].label.."    "..cash(net-before).."    Defense "..(points-bdef)
table.insert(token,a.loss)
end
elseif q.from then return nil,"Select a recruit." end
a.net=cash(cost.net).." > "..cash(math.max(0,cost.gross-cost.wages+delta))
a.key=table.concat(token,"|")
return a
end
local function saveAction(t,save,ok,msg)
t.msg=msg
if not ok then return false end
t.seq=nil
if not save()then t.msg="Campaign save pending. Check storage." end
return true
end
local function place(ui,t,w,S,C,j,i,save)
local quote=t.review
local a,why=proposal(t,w,S,C,j,i)
if not a or not quote or quote.key~=a.key then
t.review=nil t.msg=why or "This assignment has changed."
return
end
local ok,msg=true,nil
if not a.from then ok,msg=S.crew.hire(w,j:lookup(a.uid))end
if ok and i>0 then ok,msg=S.crew.assign(w,a.uid,i)end
if not saveAction(t,save,ok,msg)then return end
table.remove(t.pick,1)
t.pop={uid=a.uid,site=i,at=ui.wallTime or 0}
if i>0 then
closeTip(t)
if#t.pick==0 then t.msg=msg end
else reset(t)end
aim(ui,if i>0 then "cw:site"..i else "cw:hire"..a.uid)
end
local function account(t,w,S,C,rt,key,save)
local f=t.funds
local m=t.parts.funds
if key=="max" then
if f.funds then m.input(f,w,S,C,rt,#f.funds.amounts,false,save)end
return
end
local n=tonumber(key:match("^fund(%d)$"))
if n then
if f.at==n and(f.payoutReview or(f.funds and f.funds.confirm))then return end
if f.at~=n then f.funds=nil f.payoutReview=nil f.statement=nil end
f.at=n
end
m.input(f,w,S,C,rt,if key=="less" then -1 elseif key=="more" then 1 else 0,not(key=="less" or key=="more"),save)
end
local function changeName(ui,t,w,save,refresh,dx,dy,enter,key)
local draft=t.name
local r,c=key:match("^key(%d+)_(%d+)$")
if enter and r then
draft.row,draft.col=tonumber(r),tonumber(c)draft.side=0
end
local result=t.keyboard.navigate(draft,dx,dy,enter)
if result then
local old=w.crewName
w.crewName=result
if not save()then w.crewName=old draft.warning="Could not save the new name. Try again." return end
refresh()
end
if result~=nil then t.name=nil t.capture=nil aim(ui,"cw:name")
else aim(ui,"cw:key"..draft.row.."_"..draft.col)end
end
local function clearDetail(ui,t)
local id=t.detail
reset(t)
aim(ui,if type(id)=="number" then "cw:site"..id else "cw:roster")
end
function W.input(ui,w,S,C,j,rt,dx,dy,enter,back,save,refresh,dt)
local t=ui.crewWall
if not t then return false end
local p=ui.pointer or{}
local key=(p.hover or ""):match("^cw:(.*)$")or ""
if key:sub(1,4)=="row_" then key=key:sub(5)end
local wheel=p.zoom or 0
local M=S.crew
if t.chronicle then
if back or enter and(key=="history" or key=="out")then
t.chronicle=nil ui.changed=true return true
end
if wheel~=0 or enter and(key=="earlier" or key=="later" or key=="fleet")then
local d=rt.view and rt.view.teamWall and rt.view.teamWall.record
if d then
local n=if wheel<0 then 1 elseif wheel>0 then -1 elseif key=="earlier" then 4 else -4
Extended.lineage.move(t.chronicle,d,n,enter and key=="fleet")
ui.changed=true
end
return true
end
end
if t.detail=="funds" and t.funds.statement and wheel~=0 and not back then
t.parts.funds.input(t.funds,w,S,C,rt,if wheel>0 then -1 else 1,false,save)
ui.changed=true
return true
end
if back or(enter and key=="out")then
if t.runs and t.runs.dump then t.runs.dump=nil
elseif t.name then t.name=nil t.capture=nil aim(ui,"cw:name")
elseif t.detail=="funds" and t.parts.funds.back(t.funds)then
aim(ui,if t.funds.funds then "cw:cash" else "cw:fund"..t.funds.at)
elseif t.order then t.order=nil
elseif t.confirm then t.confirm=nil
elseif type(t.detail)=="number" then closeTip(t)
elseif t.detail or t.gang then clearDetail(ui,t)
elseif#t.pick>0 and back then table.clear(t.pick)
else return false end
t.msg=nil
return true
end
if t.name then
if enter and p.free and not key:find("^key")then return true end
if enter or dx~=0 or dy~=0 then changeName(ui,t,w,save,refresh,dx,dy,enter,key)end
return true
end
if key=="recruitsAll" then key="recruits" elseif key=="reservesAll" then key="reserves" end
local i=tonumber(key:match("^site(%d+)"))
if key=="" and p.free and p.x and p.y and t.rosterVisible and t.layout and not inTip(t,p.x,p.y)then
local best=64
for _,b in ipairs(t.layout)do
local gap=(p.x-b.px)^2+(p.y-b.py)^2
if gap<best then i=b.i best=gap end
end
if i and p.click then enter=true end
end
local uid=tonumber(key:match("^hire(%d+)"))
local offer=tonumber(key:match("^recruit(%d+)"))
local gang=key:match("^gang(.+)")
if t.rosterVisible and not enter and navigate(t,p,dt,wheel,i,ui.wallTime or 0)then
ui.changed=true
return true
end
if wheel~=0 then return t.detail=="runs" end
if t.rosterVisible and not enter and not t.review and not t.confirm then
if p.free and still(t,p)then return true end
t.rest=nil
local keep=(p.free and inTip(t,p.x,p.y))or key=="gps" or key=="home" or key=="move" or key=="recall"
if not keep and i~=t.peek then
closeTip(t)
if i and t.branches[i]then t.peek=i end
ui.changed=true
end
end
if not enter then return true end
if key~="buy" and type(t.confirm)=="table" then t.confirm=nil end
local site=if type(t.detail)=="number" then t.detail else t.peek
t.msg=nil t.rest=nil ui.changed=true
if key=="history" and Extended and Extended.lineage and Extended.lineage.available(w)then
closeTip(t)
t.chronicle={at=0}
elseif key=="runs" then
reset(t)t.detail="runs" t.runs={}
aim(ui,"cw:run1")
elseif t.detail=="runs" and key:match("^run%d$")then
local row=tonumber(key:sub(-1))
local active=w.runs and w.runs.active
local ok
ok,t.msg=S.runs.choose(w,t.runs,rt,row,save)
if ok and active~=w.runs.active then aim(ui,"cw:run1")end
elseif key=="name" then
t.name=t.keyboard.open(C.groups[C.player].label)t.capture=true
aim(ui,"cw:key2_1")
elseif i and sameSite(w,S,C,i,C.player)then
closeTip(t)inspect(t,i)t.peek=i
if t.pick[1]then
t.review,t.msg=proposal(t,w,S,C,j,i)
aim(ui,"cw:post")
else aim(ui,"cw:gps")end
elseif key=="roster" then
reset(t)
aim(ui,"cw:roster")
elseif gang and table.find(C.rivals,gang)then
reset(t)t.gang=gang
elseif key=="recruits" or key=="reserves" or key=="style" or key=="gear" or key=="funds" then
reset(t)t.detail=key
aim(ui,"cw:"..(if key=="style" then "style1_1" elseif key=="gear" then(if M.upgrades.quote(w,C,1).item then "upgrade1" else "arm1")elseif key=="funds" then "fund1" else "out"))
elseif key=="prev" or key=="next" then
local field=if t.detail=="reserves" then "reserveAt" else "recruitAt"
t[field]=math.max(1,t[field]+(if key=="prev" then -1 else 1))
elseif offer or uid then
local a,from
if uid then a,from=M.find(w,uid)
else a=M.offer(w,j:lookup(offer))end
if not a or(uid and from~=0)then t.msg="This assignment has changed."
elseif t.team.duty(S.guard,a.uid)then
reset(t)inspect(t,"person")t.person=a.uid
aim(ui,if t.team.duty(S.guard,a.uid)=="ready" then "cw:order1" else "cw:guard")
else
choose(t,w,S,a,from)
t.review=nil t.confirm=nil
if t.gang then clearDetail(ui,t)else closeTip(t)end
end
elseif key=="reserve" and t.pick[1]then
reset(t)t.detail="reserve" t.review,t.msg=proposal(t,w,S,C,j,0)
aim(ui,"cw:post")
elseif key=="post" and t.review then
place(ui,t,w,S,C,j,t.review.site,save)
elseif key=="clear" then
table.clear(t.pick)clearDetail(ui,t)
elseif key:match("^person")then
reset(t)t.detail="person" t.person=tonumber(key:match("%d+"))
aim(ui,if t.team.duty(S.guard,t.person)=="ready" then "cw:order1" else "cw:guard")
elseif key:match("^officer")and t.gang then
local n=tonumber(key:match("%d+"))
if sameSite(w,S,C,n,t.gang)then t.officer=n t.order=nil end
elseif key=="gps" or key=="seek" or key=="raid" then
local n=site or t.officer
local owner=t.gang or C.player
if not n or not sameSite(w,S,C,n,owner)then return true end
if key=="gps" then
rt.gpsSite={crew=true,id=n,owner=owner}t.gps=n ui.routeWarning=nil
elseif key=="raid" then
if t.order then
if t.order.i==n and t.parts.orders.commit(t,w,S,C,rt,save)then t.msg="Raid underway" end
t.order=t.raidOrder
else t.order=t.parts.orders.quote(w,S,C,n)t.raidOrder=t.order end
else
local b=w.bases[n]
if not S.located(w,n)and not b.head.due then
local old=w.seek
w.seek=if old==b.head.uid then nil else b.head.uid
if not save()then w.seek=old t.msg="Could not save. No change made." end
else
rt.pin=if rt.pin==n then nil else n
rt.leadPin=if rt.pin and S.informed(w,n)then{site=n,uid=b.head.uid}else nil
end
end
elseif t.detail=="funds" and(key:match("^fund%d$")or key=="cash" or key=="less" or key=="more" or key=="max")then
t.funds.wallTime=ui.wallTime
account(t,w,S,C,rt,key,save)
if key~="more" and key~="less" then
aim(ui,if t.funds.funds or t.funds.payoutReview then "cw:cash" else "cw:fund"..t.funds.at)
end
elseif site and sameSite(w,S,C,site,C.player)then
local b=w.bases[site]
if key=="home" then saveAction(t,save,M.home(w,site))
elseif key=="move" and b.head.originCrew then choose(t,w,S,b.head,site)closeTip(t)
elseif key=="recall" and b.head.originCrew then
if t.confirm==b.head.uid then
saveAction(t,save,M.recall(w,site))t.confirm=nil
else t.confirm=b.head.uid end
end
elseif t.detail=="style" and key:match("^style")then
local row,choice=key:match("^style(%d+)_(%d+)$")
local ok,msg=M.identityChoice(w,tonumber(row),tonumber(choice),save)
if ok then refresh()end
t.msg=msg
elseif t.detail=="gear" and key:match("^upgrade[123]$")then
local q=M.upgrades.quote(w,C,tonumber(key:sub(-1)))
t.confirm=nil
t.msg=M.upgrades.lock(w,rt)
if t.msg or not q.item then return true end
if q.item.price>q.balance then
t.msg="Short by "..cash(q.item.price-q.balance)..". Add to reserves in Funds."
return true
end
t.confirm=q
aim(ui,"cw:buy")
elseif t.detail=="gear" and key=="buy" and type(t.confirm)=="table" then
local q=t.confirm
t.confirm=nil
local ok
ok,t.msg=M.upgrades.purchase(w,S,C,rt,q,save)
if ok then t.seq=nil end
aim(ui,if M.upgrades.quote(w,C,q.n).item then "cw:upgrade"..q.n else "cw:gear")
elseif t.detail=="gear" or t.detail=="person" then
local a,post=M.find(w,t.person or -1)
if t.detail=="person" and(not a or post~=0)then t.msg="Choose an off-duty reserve." return true end
local idx=tonumber(key:match("%d+"))
if t.detail=="person" and(t.who~=a.uid or t.duty~=t.team.duty(S.guard,a.uid))then
t.confirm=nil t.msg="Their condition changed."
elseif key=="guard" and S.guard and a then
if t.duty=="spent" or t.duty=="treating" then return true end
local ok,msg=S.guard.request(a,t.down)
if ok and not t.duty then
local marked=inQueue(t,a.uid)
if marked then table.remove(t.pick,marked)end
end
t.confirm=nil t.msg=if ok and t.team.duty(S.guard,a.uid)then nil else msg
elseif t.duty and a then
local order=key:match("^order%d$")and t.orderRows and t.orderRows[idx]
if order then
t.confirm=nil
t.good,t.msg=t.team.issue(S,w,a,order,save)
end
elseif key=="suppressor" and a then
t.team.fit(t,M,w,a,save,t.fitKey)
elseif key:match("^arm")and M.arms[idx]then
local ok
if t.detail=="person" then
local cost=M.cost(a,idx)
local token=a.uid..":"..idx..":"..cost..":"..w.families[C.player].funds
if cost>0 and t.confirm~=token then t.confirm=token t.msg="Buy "..M.arms[idx].label.." for "..cash(cost).."?" return true end
ok,t.msg=M.equip(w,a,"arm",idx,save)
else
local q=M.kitQuote(w,idx)
if q.why then t.msg=q.why return true end
if t.confirm~=q.key then t.confirm=q.key t.msg="Equip "..#q.rows.." hires for "..cash(q.price).." total?" return true end
ok,t.msg=M.kit(w,idx,q.key,save)
end
t.confirm=nil
elseif key:match("^look")then
local ok,msg=M.equip(w,a,"style",idx,save)
t.confirm=nil t.msg=msg
elseif key=="release" and a then
if t.confirm~=a.uid then t.confirm=a.uid t.msg="Release "..name(S,a).."?" return true end
if saveAction(t,save,M.release(w,a.uid))then reset(t)end
end
end
return true
end

local function data(w,S,C,t,id)
local f=w.families[id]
local a={id=id,profile=C.groups[id].profile,wins=f.wins,loss=f.loss,rows={}}
if id==C.player then
a.members,a.supply,a.pressure=f.men,f.supply,f.heat
return a
end
local rank={Boss=1,Captain=2,Lieutenant=3,Enforcer=4}
S.bank.summary(w,a)
local rel=S.relation(w,id,C.player)
a.stance=(if rel<=t.cfg.warLine then "At war" elseif rel<=t.cfg.clashLine then "Hostile" else "Uneasy").."  "..rel
for _,i in ipairs(S.command(w,id))do
if not S.mapKnown(w,i)then continue end
local b=w.bases[i]
local role=S.rank(w,i)
local k=rank[role]or 4
local p=b.head
local entry={site=i,role=role,name=if p.due then "Vacant" else name(S,p),p=p,known=p.due or S.located(w,i)}
a.rows[k]=a.rows[k]or{}
table.insert(a.rows[k],entry)
if not a.selected or i==t.officer then a.selected=entry end
end
return a
end
function W.view(v,ui,w,S,C,j,rt)
local t=ui.crewWall
if not t or ui.tabs then return false end
if t.seq~=w.seq then roster(t,w,S,C,j)end
t.budget=S.crew.budget(w)
arrange(t,w,S,C)
if t.peek and not t.branches[t.peek]then closeTip(t)end
local own=if type(t.detail)=="number" then t.detail else t.peek
if own and not t.branches[own]then reset(t)own=nil end
local guard=S.guard
t.who=t.person
t.duty=t.team.duty(guard,t.person)
t.guard=t.duty and t.person
t.pending=t.duty=="calling"
t.down=t.duty=="down"
t.guards=t.team.count(guard)
if t.detail=="person" then
local q,at=S.crew.find(w,t.person)
if not q or at~=0 then reset(t)
elseif t.duty=="ready" then t.orderRows=t.team.orders(S,q,t.orderRows)end
end
if t.duty~="ready" then t.orderRows=nil end
local f=data(w,S,C,t,t.gang or C.player)
local a={t=t,gang=f,w=w,S=S,C=C,own=own,home=w.hq,warning=ui.routeWarning,rt=rt}
v.teamWall=a
a.canRecord=Extended and Extended.lineage and Extended.lineage.available(w)
if a.canRecord and t.chronicle then a.record=Extended.lineage.view(w,S,C,j,t.gang or C.player,t.chronicle)end
t.rosterVisible=not a.record and not t.name and not t.gang and(not t.detail or type(t.detail)=="number")
if t.gang then
t.officer=f.selected and f.selected.site
if t.order then
local check={}
t.parts.orders.view(check,t.order,w,S,C,rt,function()return "" end)
a.order=check.order
end
if f.selected then
local p=f.selected.p
local report=j.detail and j:detail(p.uid)
local deadline=p.due or p.rankAt
a.history=if deadline then(if p.due then "Vacant" else "Promotion").."  "..math.max(0,math.ceil((deadline-w.world)/3600)).."h"
elseif p.recruited then "Former civilian" elseif report and report.outcome=="Dead" then "Dead"
elseif t.people and t.people.injury(p.uid)then "Injured"
elseif p.beat then "Beat you "..p.beat.." times" elseif p.hurtAt then "Survived your attack"
elseif p.promoted then p.promoted elseif j.index and j.index[p.uid]then "Seen before" else "No prior contact"
end
end
if t.detail=="runs" then
a.runs=S.runs.panel(w,t.runs,rt)
elseif t.detail=="funds" then
local funds={team={}}
t.funds.wallTime=ui.wallTime
t.parts.funds.view(funds,t.funds,w,S,C,rt)
a.cash=funds.team.cash a.costAction=funds.primary
elseif own then
local b=w.bases[own]
a.defense=S.crew.defense(w,own)+S.crew.personal(w,b.head,true)
a.income=S.crew.rate(w,own)
a.block=S.crew.homeBlock(w,own)
if t.detail==own and t.pick[1]and not t.review and not t.msg then t.review,t.msg=proposal(t,w,S,C,j,own)end
end
v.back=if a.record and t.gang then "Family" elseif t.detail or t.gang or t.name or a.record then "Roster" else "Wall"
return true
end
local ivory={1,.966,.883}
local white={1,1,1}
local pink={1,.40,.66}
local gold={1,.81,.33}
local grey={.79,.84,.86}
local ink={.045,.049,.05}
local roles={"Relief foreman","Veteran squad leader","Squad leader","Senior member","Member"}
local function tiers(b)
local groups={}
for _,member in ipairs(b.vets or{})do
if member.fallen or member.due or member.uid==b.head.uid then continue end
local row=if member.relief then 1 else 5-math.clamp(member.tier or 0,0,3)
groups[row]=groups[row]or{}
table.insert(groups[row],member)
end
return groups
end
local function tipAt(t,p,i,x,y,b,pin)
local review=t.review
local last=t.tip
if last and last.site==i and last.review==review and(not p.free or inTip(t,p.x,p.y)or last.pin==pin)then return last end
local wide=if review then 356 else 247
local high=if review then 211 elseif b.head.originCrew then 179 else 141
local from=if p.free and p.x then p.x else x
if p.free and p.y then y=p.y end
local right=from<x0+span*.5
local l=if right then from+19 else from-19-wide
if not pin then l=if right then math.max(l,x+92)else math.min(l,x-92-wide)end
local a={site=i,pin=pin,from=from,x=math.clamp(l,x0+14,x0+span-wide-14),
y=math.clamp(y-high*.56,y0+12,y0+rise-high-12),w=wide,h=high,review=review}
t.tip=a
return a
end
local function sites(t,f)
local z=f.rosterZoom
local list=t.layout
if list and list.z==z and list.x==f.cx and list.y==f.cy then return list end
list={x=f.cx,y=f.cy,z=z}
t.layout=list
local l,r,u,d=x0+7,x0+span-7,y0+6,y0+rise-6
local primary,distance=nil,100^2
for _,i in ipairs(t.land)do
local x,y=position(f,t.branches[i])
if x<l or x>r or y<u or y>d then continue end
local q={i=i,px=x,py=y}
table.insert(list,q)
local gap=(x-718)^2+(y-333)^2
if t.zoomSite==i then gap=-1 end
if z>=4 and gap<distance then primary=q distance=gap end
end
local n=#list
if primary then
local a=primary
a.w=344 a.h=380
local side=0
for _,q in ipairs(list)do side+=math.sign(q.px-a.px)end
local left=if a.px-l<a.w+10 then false elseif r-a.px<a.w+10 then true else side>=0
a.x=a.px+(if left then -1 else 1)*(a.w*.5+9)
a.y=math.clamp(a.py,u+a.h*.5,d-a.h*.5)
end
if z==1 and n>1 then
local rows=if n<=7 then 6 else math.max(10,math.ceil(n/2))
local dx,dy=((r-l)-rise*.8)*.5,(d-u)/rows
local west=0
for _,q in ipairs(list)do if q.px<718 then west+=1 end end
west=math.clamp(west,n-rows,rows)
table.sort(list,function(a,b)return a.px<b.px end)
for k,q in ipairs(list)do
q.x=if k<=west then l+dx*.5 else r-dx*.5
q.w,q.h=dx-5,dy-4
end
table.sort(list,function(a,b)return if a.x==b.x then a.py<b.py else a.x<b.x end)
local row=0
for k,q in ipairs(list)do
if k==west+1 then row=0 end
row=math.clamp(math.floor((q.py-u)/dy)+1,row+1,rows+k-(if k<=west then west else n))
q.y=u+(row-.5)*dy
end
return list
end
local cols=if n<=7 then 4 else 6
local rows=if n<=7 then 6 elseif n<=16 then 10 else 16
local dx,dy=(r-l)/cols,(d-u)/rows
local xs,ys,costs=table.create(cols),table.create(rows),table.create(cols*rows,0)
for k=1,cols do xs[k]=l+(k-.5)*dx end
for j=1,rows do ys[j]=u+(j-.5)*dy end
for _,q in ipairs(list)do
local near=math.clamp(math.floor((q.py-u)/dy)+1,1,rows)
q.near=near
for j=math.max(1,near-1),math.min(rows,near+1)do
if math.abs(q.py-ys[j])>dy*.5 then continue end
local base=(j-1)*cols
for k=1,cols do
if math.abs(q.px-xs[k])<=dx*.5 then costs[base+k]=100000 end
end
end
end
if primary then
for j=1,rows do
if math.abs(primary.y-ys[j])>=(primary.h+dy)*.5 then continue end
for k=1,cols do
if math.abs(primary.x-xs[k])<(primary.w+dx)*.5 then costs[(j-1)*cols+k]=math.huge end
end
end
end
local horizontal=table.create(cols)
for _,q in ipairs(list)do
if q==primary then continue end
local best,score=0,math.huge
for k=1,cols do horizontal[k]=(q.px-xs[k])^2 end
for dir=-1,1,2 do
local from=if dir<0 then q.near else q.near+1
for j=from,if dir<0 then 1 else rows,dir do
local vertical=(q.py-ys[j])^2*1.4
if vertical>score then break end
local base=(j-1)*cols
for k=1,cols do
local slot=base+k
local cost=horizontal[k]+vertical+costs[slot]
if cost<score or(cost==score and slot<best)then best=slot score=cost end
end
end
end
if best==0 then continue end
costs[best]=math.huge
q.w,q.h=dx-5,dy-4
q.x,q.y=xs[(best-1)%cols+1],ys[math.ceil(best/cols)]
end
if n==1 and not primary then
local q=list[1]
q.x=math.clamp(q.px,l+q.w/2,r-q.w/2)
q.y=q.py+(if q.py>333 then -1 else 1)*(q.h/2+9)
end
for i,a in ipairs(list)do
if a==primary or not a.x then continue end
for j=i+1,n do
local b=list[j]
if b~=primary and b.x and(a.x-b.x)*(a.px-b.px)+(a.y-b.y)*(a.py-b.py)<0 then
a.x,b.x=b.x,a.x
a.y,b.y=b.y,a.y
end
end
end
return list
end
local paper={.042,.077,.084}
local lifted={.144,.108,.059}
local function chart(a,p,clock,tone,dot,line,image,label,width,face,hit,choice,rect)
local t,w,S,C=a.t,a.w,a.S,a.C
local frame=camera(t,clock)
local z=frame.rosterZoom
local l,r,u,d=x0+7,x0+span-7,y0+6,y0+rise-6
local list=sites(t,frame)
local tip
if a.own then
for _,b in ipairs(list)do
if b.i==a.own and b.x then
local pin=p.free and p.x and(p.x-b.px)^2+(p.y-b.py)^2<=100
tip=tipAt(t,p,a.own,b.x,b.y,w.bases[a.own],pin)
break
end
end
end
local function obscured(x,y,w,h)
return tip and x<tip.x+tip.w+6 and x+w>tip.x-6 and y<tip.y+tip.h and y+h>tip.y
end
local function write(s,x,y,size,w,c,bold)
if x<l or x>r or y<u or y+size>d then return end
w=math.min(w,2*(r-x),2*(x-l))
if tip and y<tip.y+tip.h and y+size>tip.y then
w=math.min(w,2*math.max(tip.x-x-7,x-tip.x-tip.w-7))
end
if w<39 then return end
local f=face(size,bold)
local len=width(s,f)
if len>w then f=face(math.max(14,math.floor(size*w/len)),bold)end
label(s,x-w*.5,y,w,c,f,.5)
end
local function join(x,y,ex,ey,c,n)
if x==ex and y==ey then return end
if math.max(y,ey)<u or math.min(y,ey)>d or math.max(x,ex)<l or math.min(x,ex)>r then return end
if obscured(math.min(x,ex),math.min(y,ey),math.abs(x-ex),math.abs(y-ey))then return end
line(math.clamp(x,l,r),math.clamp(y,u,d),math.clamp(ex,l,r),math.clamp(ey,u,d),c,n)
end
local function branch(x,y,space,count,c,n)
if count<2 then return end
local half=space*(count-1)*.5
if obscured(x-half,y,half*2,0)then
for k=0,count-1 do join(x,y,x+(k-(count-1)*.5)*space,y,c,n)end
else join(x-half,y,x+half,y,c,n)end
end
local function figure(x,y,s,c)
if x<l+s or x>r-s or y<u+s or y+2*s>d or obscured(x-s,y-s,2*s,3*s)then return end
dot(x,y,s*.69,c)
line(x-s,y+s*1.74,x-s*.45,y+s*1.18,c,s*.81)
line(x-s*.45,y+s*1.18,x+s*.45,y+s*1.18,c,s*.81)
line(x+s*.45,y+s*1.18,x+s,y+s*1.74,c,s*.81)
end
local function printTile(asset,x,y,w,h,c,alpha)
local left,top,right,bottom=math.max(l,x),math.max(u,y),math.min(r,x+w),math.min(d,y+h)
if left>=right or top>=bottom then return end
local ok
if image then
if left==x and top==y and right==x+w and bottom==y+h then
ok=image(asset,x,y,w,h,alpha,c)
else ok=image(asset,x,y,w,h,alpha,c,left,top,right,bottom)end
end
if not ok and c then rect(left,top,right-left,bottom-top,c,0,alpha)end
end
local x,y=position(frame,{x=.5,y=.5})
local h=rise*z
printTile("terrain",x-h*.4,y-h*.5,h*.8,h,nil,if z>3 then .48 else .78)
for _,q in ipairs(list)do
local i=q.i
q.hot=a.own==i or p.hover=="cw:site"..i
q.color=if q.hot then gold elseif i==a.home then pink else tone
if q.x then
local x=math.clamp(q.px,q.x-q.w*.44,q.x+q.w*.44)
local y=math.clamp(q.py,q.y-q.h*.45,q.y+q.h*.45)
line(q.px,q.py,x,y,q.color,if q.hot then 2.8 else 1.4,if q.hot then 1 elseif a.own then .24 else .57)
end
end
for _,q in ipairs(list)do
if p.free and p.x and q.hot and(p.x-q.px)^2+(p.y-q.py)^2<=64 then
hit("site"..q.i,q.px-7,q.py-7,14,14)
end
if not q.hot then
dot(q.px,q.py,5.7,ink)
dot(q.px,q.py,3.9,q.color)
end
end
for _,q in ipairs(list)do
if q.hot then
dot(q.px,q.py,8.6,ink)
dot(q.px,q.py,6.4,gold)
dot(q.px,q.py,2.2,ink)
end
end
for _,q in ipairs(list)do
if not q.x then continue end
local i=q.i
local b=w.bases[i]
local lead=b.head
local x,y,sx,sy=q.x,q.y,q.w,q.h
local x1,x2=math.max(l,x-sx/2),math.min(r,x+sx/2)
local y1,y2=math.max(u,y-sy/2),math.min(d,y+sy/2)
if x1>=x2 or y1>=y2 then continue end
local focus,c=q.hot,q.color
local pop=t.pop
local grow=if pop and pop.site==i and pop.uid==lead.uid then math.clamp(1-(clock-pop.at)/.48,0,1)else 0
local rows,count=nil,0
if sy>=60 and b.vets and b.vets[1]then
local groups=tiers(b)
rows={}
for n=1,#roles do
local group=groups[n]
if not group then continue end
count+=#group
for k=1,#group,3 do
table.insert(rows,{title=roles[n],people=group,first=k,count=math.min(3,#group-k+1)})
end
end
end
local detailed=sy>=340
local nrows=if rows then#rows else 0
local head=if detailed then 27 elseif sy>=60 then 21 else 17
local who=if detailed then 24 elseif sy>=60 then 18 else 16
local step=if detailed then math.min(55,math.floor((sy-120)/math.max(1,nrows)))else 0
local tall=if detailed then math.min(sy,152+nrows*step)else sy
local top=y-tall/2
y1,y2=math.max(u,top),math.min(d,top+tall)
local start=x-sx*.5
local coat=if focus then lifted else paper
rect(start+5,top+1,sx-10,tall-2,coat,0,.82)
printTile("swipe",start,top,sx,tall,coat,.94)
local left,right=x1,x2
if tip and y1<tip.y+tip.h and y2>tip.y and x1<tip.x+tip.w and x2>tip.x then
if x<tip.x+tip.w/2 then right=tip.x else left=tip.x+tip.w end
end
if right-left>=37 then hit("site"..i,left,y1,right-left,y2-y1)end
local tint=if grow>0 then gold else ivory
local usable,mid=sx-12,x
if detailed then
local leadY=y-(116+nrows*step)*.5+55
local glyph=math.min(11,7+grow*5)
write(C.sites[i].label,mid,leadY-54,head,usable,c,2)
join(mid,leadY-20,mid,leadY-10,c,2.4)
if not lead.due then figure(mid,leadY,glyph,tint)end
if not lead.due then write(S.rank(w,i),mid,leadY+15,18,usable,grey)end
write(if lead.due then "Vacant" else name(S,lead),mid,leadY+36-grow*8,who+math.floor(8*grow),usable,tint,2)
if nrows>0 then
local startY=leadY+who+39
for k,row in ipairs(rows)do
local ry=startY+(k-1)*step
local gap=math.max(4,step-36)
local size=usable/row.count
local continuous=row.count%2==1 and not obscured(mid,ry,0,gap)
if not continuous then join(mid,ry,mid,ry+gap*.5,c,2)end
branch(mid,ry+gap*.5,size,row.count,c,2)
for n=1,row.count do
local pos=mid+size*(n-.5-row.count*.5)
join(pos,if continuous and pos==mid then ry else ry+gap*.5,pos,ry+gap,c,2)
write(name(S,row.people[row.first+n-1]),pos,ry+gap,20,size-5,ivory,2)
write(row.title,pos,ry+gap+20,15,size-5,c,2)
end
end
end
else
local show=tall>=34
local staff=tall>=60 and count>0
local showRole=tall>=60 and not staff and not lead.due
local top=y-(head+(if show then who+2 else 0)+(if staff or showRole then 20 else 0))*.5
write(C.sites[i].label,x,top,head,usable,c,2)
if show then write(if lead.due then "Vacant" else name(S,lead),x,top+head+2-grow*4,who,usable,tint,2)end
if showRole then write(S.rank(w,i),x,top+head+who+4,16,usable,grey)end
if staff then
local base=top+head+who+6
local stepX=math.min(27,usable*.90/count)
join(x,base-5,x,base,c,2)
branch(x,base,stepX,count,c,1.7)
local k=0
for _,row in ipairs(rows)do
for n=1,row.count do
local pos=x+stepX*(k+.5-count/2)
join(pos,base,pos,base+4,c,1.7)
figure(pos,base+9,3.6,if row.people[row.first+n-1].tier then gold else ivory)
k+=1
end
end
end
end
end
if not tip then return end
local i,x,y,size=tip.site,tip.x,tip.y,tip.w
local b=w.bases[i]
local lead=b.head
rect(x,y,size,tip.h,ink,0,.94)
printTile("swipe",x-10,y-7,size+20,tip.h+14,ink,.98)
if image then image("swipe",x+size*.17,y+26,size*.66,5,.85,gold)end
local function item(s,dy,c,n,bold)
if not s then return end
local font=face(n,bold)
local length=width(s,font)
if length>size-12 then font=face(math.max(14,math.floor(n*(size-12)/length)),2)end
label(s,x+6,y+dy,size-12,c,font,.5)
end
local function action(id,s,n,yy)
choice(id,s,x+size*n*.5,y+yy,size*.5,ivory,face(22,2))
end
item(C.sites[i].label,0,gold,25,2)
if tip.review then
local q=tip.review
item(q.label.."   >   Manager",30,tone,23,2)
item(q.stats,60,ivory,18)
item(q.loss or q.cost,84,grey,18)
item(q.note,108,grey,18)
item("Net per cycle    "..q.net,132,ivory,18)
choice("post","Confirm assignment",x,y+167,size,gold,face(25,2))
else
local role=if lead.due then "Vacant" else S.rank(w,i)
item(if lead.due then role else name(S,lead),30,ivory,22,2)
item(role.."  /  "..cash(a.income).."  /  Defense "..a.defense,56,grey,18)
if not lead.due then item(lead.trait..(if lead.trust then "     Trust "..lead.trust.." / 5" else ""),78,grey,18)end
action("gps","Set GPS",0,104)
action("home",if i==w.hq then "Home" else "Set Home",1,104)
if lead.originCrew then
action("move","Move",0,141)
action("recall",if t.confirm==lead.uid then "Confirm recall" else "Recall",1,141)
end
end
end
function W.draw(v,rect,dot,line,label,face,paragraph,width,image,colors,control)
local a=v.teamWall
if not a then return false end
local t,w,S,C=a.t,a.w,a.S,a.C
local M=S.crew
local pick=t.pick[1]
local f=a.gang
local detail=t.detail
local p=v.pointer or{}
local tone=colors[C.player]or pink
local clock=v.wallTime or 0
local small,regular,bold,names,tag=face(18),face(21),face(24,2),face(28,2),face(41,3)
local function stroke(x,y,len,c)
if not image or not image("swipe",x,y,len,8,.94,c)then line(x,y+5,x+len,y,c,3)end
dot(x-5,y+5,2,c)
end
local function hit(k,x,y,span,h)
if v.hit then v.hit("cw:"..k,x,y,span,h)end
return p.hover=="cw:"..k
end
local function text(s,x,y,span,c,font,align)
if not s then return end
if width(s,font)>span then font=if font==tag then names elseif font==regular then small else bold end
label(s,x,y,span,c,font,align or .5)
end
local function choice(k,s,x,y,span,color,font,marked,height,hitHeight,hitWidth)
local h=height or(if font==tag then 52 else 32)
local focus=hit(k,x,y-2,hitWidth or span,hitHeight or h)
local c=if focus then gold elseif marked then tone else color or ivory
text(s,x,y,span,c,font or bold)
if focus or marked then
local len=math.min(span-12,width(s,font or bold)+8)
stroke(x+(span-len)/2,y+h-7,len,c)
end
end
if t.name then
local d=t.name
t.keyboard.draw(d,rect,dot,line,label,paragraph,face,nil,colors,ink,nil,white,grey,pink,tone,ivory,image)
for row=1,6 do
local count=if row==6 then 5 else 10
for col=1,count do
local x=120+1208*(col-1)/count
local y=296+(row-1)*74+(if row==6 then 12 else 0)
if hit("key"..row.."_"..col,x,y,1208/count,68)then stroke(x+18,y+59,1208/count-32,gold)end
end
end
return true
end
local function pair(key,value,x,y,span)
local split=math.clamp(span-width(value,regular)-9,span*.50,span*.68)
text(key,x,y,split,ivory,bold,0)
text(value,x+split+7,y+1,span-split-7,grey,regular,1)
end
local function note(s,y,c)if s then paragraph(s,352,y,736,c or ivory,regular,25,2,.5)end end
local function action(k,s,col,n,y,selected)
local step=752/n
choice(k,s,344+step*(col-1),y,step-9,ivory,names,selected)
end
local z=t.budget
choice("roster","Roster",319,14,269,pink,tag)
local crew=C.groups[C.player]
choice("name",crew.label,592,14,496,tone,tag)
if crew.crest and Emblems then Emblems.preview(crew.crest,599,42,20,tone,rect,dot,line)end
local hires=z.count..(if z.count==1 then " hire" else " hires")
local show=a.canRecord and not t.detail and not t.order and not t.review and not t.confirm
local guards=if t.guards>0 then "    /    "..t.guards..(if t.guards==1 then " guard" else " guards")else ""
text(#t.land..(if#t.land==1 then " site" else " sites").."    /    "..hires.."    /    "..math.max(0,z.reserves-t.guards).." in reserve"..guards,322,79,if show then 554 else 780,grey,regular)
if show then choice("history",if a.record then "Back" else "History",886,73,200,tone,bold)end
local function list(new,rows,y)
local key=if new then "recruits" else "reserves"
choice(key,if new then "Recruits" else "Reserve",26,y,272,pink,tag)
if#rows==0 then
paragraph(if new then(if z.count>=M.capacity(w)then "Crew at capacity" else "Meet locals to recruit them.")else "No available crew",32,y+71,262,grey,regular,27,3,.5)
end
for n=1,math.min(#rows,5)do
local q=rows[n]
local mark=inQueue(t,q.uid)
local lineY=y+64+(n-1)*43
local courier=not new and S.runs and S.runs.busy(w,q.uid)
local duty=not new and t.team.duty(S.guard,q.uid)
local title=(if courier then "Courier   /   " elseif mark then mark.."   " else "")..name(S,q)
local span=if new then 276 else 228
if not mark and not courier then title=t.team.rosterName(title,span,bold,width)end
choice((if new then "recruit" else "hire")..q.uid,title,24,lineY,span,
if duty or courier then gold else ivory,names,mark)
if not new then choice("person"..q.uid,if duty then(if duty=="down" then "+" else "*")else "...",255,lineY,45,tone)end
end
if#rows>5 then choice(key.."All","+"..(#rows-5).."    "..(if new then "Recruits" else "Reserve"),27,y+280,273,grey)end
end
list(true,t.offers,109)
list(false,t.hires,450)
choice("runs","Runs",1125,20,290,tone,tag,t.detail=="runs")
choice("funds","Funds",1125,90,290,pink,tag)
pair("Crew income",cash(z.gross),1132,157,275)
pair("Wages",cash(z.wages),1132,192,275)
pair("Net per cycle",cash(z.net),1132,227,275)
pair("Reserves",cash(w.families[C.player].funds),1132,262,275)
pair(if w.internalFunds then "Held earnings" else "BuckMe",cash(w.pending),1132,297,275)
choice("style","Style",1125,357,290,pink,tag)
for i,r in ipairs(M.options)do
local item=r.items[w[r.key]or 1]or r.items[1]
if i<=3 then pair(r.label,item[1],1132,420+(i-1)*36,275)
else text(item[1],1130,534,279,grey,regular)end
end
choice("gear","Upgrades",1125,600,290,pink,tag)
text(M.upgrades.quote(w,C,1).current.."   /   "..M.upgrades.quote(w,C,2).current,1126,660,286,ivory,bold)
text(z.count.." of "..M.capacity(w).." hires",1126,697,286,grey,regular)
if(t.detail or t.gang)and not a.record then choice("out",if t.rosterVisible then "Close" else "Roster",1126,752,282,tone,names)end
if a.record then
local d=a.record
local c=colors[t.gang or C.player]or tone
text(d.title..(if d.cars then "  /  Fleet" else "  /  History"),341,117,520,c,names,0)
if d.vehicles then choice("fleet",if d.cars then "Sites" else "Vehicles",862,118,223,gold,bold)end
text(d.summary,341,161,743,grey,regular,0)
for n,r in ipairs(d.rows)do
local y=204+72*(n-1)
text(r.age,341,y,130,grey,regular,0)
text(r.kind,472,y,429,c,bold,0)
if r.count then text(r.count.." held",901,y,185,ivory,regular,1)end
paragraph(r.text,341,y+28,745,ivory,small,20,2)
end
if d.at>0 then choice("later","Newer",341,505,165,ivory,bold)end
text(d.range,510,505,390,grey,regular)
if d.at+#d.rows<d.total then choice("earlier","Older",918,505,168,ivory,bold)end
elseif t.rosterVisible then
if#t.land==0 then note("Take a site to put a crew member in charge.",324)
else chart(a,p,clock,tone,dot,line,image,label,width,face,hit,choice,rect)end
elseif t.gang then
local id=t.gang
local c=colors[id]
local row=f.selected
text(C.groups[id].label,341,115,380,c,tag)
text(f.stance,726,123,370,ivory,names)
text(f.profile,346,171,750,grey,regular)
local y=206
for k=1,4 do
local members=f.rows[k]
if not members then continue end
text(members[1].role,343,y,126,c,bold,0)
local cols=math.min(4,#members)
local offset=0
if#members>cols then
offset=math.clamp((table.find(members,row)or 1)-2,0,#members-cols)
if offset>0 then choice("officer"..members[offset].site,"<",467,y,28,c)end
if offset+cols<#members then choice("officer"..members[offset+cols+1].site,">",1074,y,28,c)end
end
for n=1,cols do
local member=members[n+offset]
local x=497+576*(n-.5)/cols
if y>206 then line(784,y-16,784,y-9,c,2)line(784,y-9,x,y-9,c,2)line(x,y-9,x,y-2,c,2)end
choice("officer"..member.site,member.name,x-284/cols,y,568/cols,ivory,bold,row==member)
end
y+=44
end
if row then
local i,b=row.site,row.p
local located=if row.known then C.sites[i].label elseif w.seek==b.uid then "Seeking lead" else "Location unknown"
text(row.name.."    /    "..located,341,388,758,ivory,names)
text(b.trait.."    Wins "..b.wins.."    Grudge "..b.grudge.."     "..a.history,342,426,756,grey,regular)
action("seek",if row.known then(if a.rt.pin==i then "Clear pin" else "Pin site")elseif w.seek==b.uid then "Stop looking" else "Seek lead",1,3,466)
action("gps","Set GPS",2,3,466)
action("raid",if a.order and not a.order.message then "Send raid" else "Raid",3,3,466)
else note("No known operations",305)end
if a.order then
note(a.order.message or("Deploy to "..a.order.site.label.." for "..cash(a.order.price).."?    "..cash(a.order.funds-a.order.price).." left in reserves."),513,gold)
else
text("Reserves  "..f.fundsText.."     Net  "..cash(f.rate).."     Upkeep  "..cash(f.upkeep).."     "..(f.cashLabel or "").." "..(f.cashChange or ""),342,519,756,ivory,regular)
end
elseif detail=="runs" then
local board=a.runs
text(board.summary,345,123,750,tone,names)
local hint=board.help
for i,r in ipairs(board.rows)do
local y=180+(i-1)*47
local active=hit("run"..i,344,y-3,750,42)
if active then
hint=r.hint
stroke(351,y+31,math.min(209,width(r.label,names)),gold)
end
text(r.label,351,y,222,if active then gold else ivory,names,0)
text(r.value,580,y+2,505,if active then gold else tone,regular,1)
end
note(hint or board.rows[1].hint,429,ivory)
note(board.note,491,grey)
elseif detail=="funds" then
local c=a.cash
text(if c.denied then "Unavailable" elseif c.confirm then "Review transfer" else "Funds",341,125,758,if c.denied then gold else pink,tag)
local actions=if c.archived then{"Deposit","Withdraw","Earnings","Ledger"}else{"Add to reserves","Withdraw","Earnings"}
for k,s in ipairs(actions)do action("fund"..k,s,k,#actions,205,t.funds.at==k)end
if c.rows then
choice("cash",if c.personal then "Personal earnings" else "Crew reserves",339,259,308,tone,bold,true,35)
text(c.range,662,262,422,grey,regular,1)
for i,r in ipairs(c.rows)do
local y=311+(i-1)*37
text(r.age,348,y+1,98,grey,small,0)
text(r.reason,454,y,316,ivory,regular,0)
text(r.amount,766,y,145,if r.gain then tone else gold,regular,1)
text(r.balance,917,y,164,ivory,regular,1)
end
choice("less","Newer",344,507,158,ivory,bold)
choice("more","Older",929,507,158,ivory,bold)
text("Change   /   Balance",519,510,390,grey,regular)
else
pair("Reserves",cash(c.reserves),349,257,341)
pair("Pending",cash(c.pending),720,257,372)
local route=if c.internal then(if c.add then "From held earnings" else "To held earnings")
elseif c.add then "From pending BuckMe earnings" else "To your next BuckMe payout"
if c.picking and not c.blocked then
choice("less","−",385,302,138,ivory,names,false,42)
text(cash(c.amounts[c.index]),530,301,272,white,names)
choice("more","+",805,302,138,ivory,names,false,42)
choice("max","Max",949,302,117,tone,names,c.index==#c.amounts,42)
text(route,352,348,736,if c.confirm then gold else ivory,regular)
text("After transfer",347,384,224,grey,bold,0)
text(cash(c.reserves+c.delta),523,383,167,if c.add then tone else gold,names,1)
text(cash(c.pending-c.delta),740,383,352,if c.add then gold else tone,names,1)
else
if c.message then
note(c.message,303,if c.success then tone else gold)
elseif c.review then
paragraph(if c.internal then "Resume automatic BuckMe payouts? Pending earnings will be eligible for the next transfer to your story bank."
else "Hold earnings in Perpetuity? Payments stay pending. Move them to crew reserves here or resume BuckMe at any time.",
350,294,740,ivory,regular,25,3,.5)
else text(if c.setting then "Next payout" else route,350,302,740,ivory,names)end
text(c.pay,350,376,740,grey,regular)
end
if a.costAction then
local title=if c.picking and not c.confirm then "Review transfer" else a.costAction
choice("cash",title,492,427,456,tone,names,true,42)
end
pair("Limit",cash(c.cap),349,473,341)
if not c.setting then pair("Available",cash(c.limit),720,473,372)end
text("Next cycle  "..cash(z.next).."    /    Signing fees due  "..cash(z.fees),353,513,734,grey,regular)
end
elseif detail=="style" then
for r,opt in ipairs(M.options)do
local y=121+(r-1)*108
text(opt.label,341,y,758,pink,names)
local n=#opt.items
for k,item in ipairs(opt.items)do
local step=746/n
local x=347+step*(k-1)
local color=if r==1 then M.rgb(item[2])else ivory
if r==1 then dot(x+step/2,y+44,8,color)
elseif r==2 and Emblems then Emblems.preview(item[2],x+step/2,y+46,11,tone,rect,dot,line)end
choice("style"..r.."_"..k,item[1],x,y+60,step,color,bold,(w[opt.key]or 1)==k)
end
end
elseif detail=="gear" or detail=="person" then
local q,at=M.find(w,t.person or -1)
if detail=="gear" then q=nil end
if q then text(name(S,q),341,136,758,tone,tag)end
if q and at==0 then
local active=q.uid==t.guard
local duty=if t.pending then "On the way" elseif t.duty=="ready" then "On duty" else "Down"
local perk=t.team.perks[q.trait]or ""
text((if active then duty.."     /     " else "")..q.trait.."      Trust "..q.trust.." / 5     Accuracy "..M.guardAim(q,w)..(if w.options and w.options.sbGod then "     Invincible" else "     Health "..M.guardHealth(q).."x"),341,196,758,grey,regular)
text(perk.."     /     "..cash(z.wage).." per cycle",341,224,758,ivory,regular)
if active then
if t.orderRows then
local hint
for n,order in ipairs(t.orderRows)do
local x,y=344+(n-1)%2*376,266+math.floor((n-1)/2)*77
local key=if order.cmd=="dismiss" then "guard" else "order"..n
if order.disabled then text(order.label,x,y,367,grey,names)
else choice(key,order.label,x,y,367,ivory,names,order.on,32,63)end
text(if order.on==nil then order.note elseif order.on then "On" else "Off",x,y+33,367,if order.on then tone else grey,regular)
if p.hover=="cw:"..key then hint=order.hint end
end
note(hint,489,grey)
elseif t.duty=="spent" or t.duty=="treating" then
note(if t.duty=="spent" then "First aid used. Protect them until they recover. Death is permanent." else "Checking for recovery. Stay close and protect your bodyguard.",299)
else
action("guard",if t.pending then "Cancel call" elseif t.down then "First aid" else "Dismiss bodyguard",1,1,288)
if t.down then note("Down but alive. Get within 3.5 m on foot and use first aid. One attempt per call.",350)end
end
else
if t.guards>=2 then text("Two bodyguards on duty",344,264,362,grey,regular)
else action("guard","Bring as bodyguard",1,2,264)end
action("release",if t.confirm==q.uid then "Confirm release" else "Release",2,2,264)
for k,s in ipairs(M.styles)do
action("look"..k,s,(k-1)%4+1,4,310+41*math.floor((k-1)/4),(q.style or(if w.crewDress==2 then#M.styles else 1))==k)
end
if M.suppressorQuote then
local fit=M.suppressorQuote(w,q)
t.fitKey=fit.key
if fit.why then
text("Suppressor",344,495,273,grey,bold)
text(fit.why,617,498,479,grey,regular)
else
choice("suppressor",if t.confirm and t.confirm==fit.key then "Confirm" else fit.label,344,494,367,ivory,names,fit.selected,32,38,743)
text(fit.weapon.."   /   "..(if fit.price>0 then cash(fit.price)else "Owned"),720,500,367,grey,regular)
end
end
end
else
local U=M.upgrades
local review=if type(t.confirm)=="table" then t.confirm else nil
text("Crew upgrades",344,115,752,tone,tag)
text(cash(w.families[C.player].funds).." in reserves     /     +"..U.power(w).." strength in remote raids",344,166,752,grey,regular)
for k=1,3 do
local quote=U.quote(w,C,k)
local x=344+252*(k-1)
text(quote.track.label,x,200,244,pink,names)
text(quote.current,x,231,244,ivory,regular)
for j=1,#quote.track do
local dx=x+122+38*(j-(#quote.track+1)/2)
line(dx-14,265,dx+14,264,if j<=quote.level then tone else grey,if j<=quote.level then 5 else 1.5)
end
local item=quote.item or quote.track[quote.level]
local focus=quote.item and hit("upgrade"..k,x,277,244,89)
local accent=if focus or review and review.n==k then gold elseif quote.item then tone else grey
local benefit=if k==1 then({"AZ1200","VF5","Duke 556"})[item.arm-1].." / "..item.protection.."% armor"
elseif k==2 then "Minimum accuracy "..item.accuracy
else if quote.item then "+"..(item.slots-U.capacity(w)).." permanent places" else "Full roster capacity"
text(if quote.item then item.name else "Mastered",x,279,244,accent,names)
text(benefit,x,311,244,ivory,small)
if quote.item then text(cash(item.price),x,336,244,accent,bold)end
if focus or review and review.n==k then stroke(x+71,360,102,accent)end
end
if review then
text(cash(review.balance-review.item.price).." left in reserves",345,385,333,grey,regular)
choice("buy","Buy "..review.item.name.."   "..cash(review.item.price),686,380,406,gold,names,true,38)
else
text("Permanent for your crew. New gear takes effect on deployment.",345,385,750,grey,regular)
end
text("Bodyguard kits   /   "..hires,344,423,752,pink,bold)
end
if not(q and t.duty)then
local y,priceY=if q then 408 else 462,if q then 448 else 501
for k,item in ipairs(M.arms)do
if M.upgrades.included(w,k)then
text(item.label,344+(k-1)*188,y,179,grey,names)
text("Included",344+(k-1)*188,priceY,179,tone,regular)
continue
end
local cost=if q then M.cost(q,k)else M.kitQuote(w,k).price
local issued=k==1 and w.crewGear and w.crewGear>0
action("arm"..k,if issued then "Crew issue" else item.label,k,4,y,q and(q.arm or 1)==k)
text(if issued then M.upgrades.issued(w,M).label else cash(cost),344+(k-1)*188,priceY,179,grey,regular)
end
end
elseif detail=="recruits" or detail=="reserves" then
local new=detail=="recruits"
local rows=if new then t.offers else t.hires
local offset=math.clamp(if new then t.recruitAt else t.reserveAt,1,math.max(1,#rows-7))
if offset>1 then choice("prev","^",343,116,754,ivory,names)end
for n=offset,math.min(offset+7,#rows)do
local q=rows[n]
local y=155+(n-offset)*44
local mark=inQueue(t,q.uid)
local caption=if mark then mark.."  "..name(S,q)else t.team.rosterName(name(S,q),310,bold,width)
choice((if new then "row_recruit" else "row_hire")..q.uid,caption,343,y,310,ivory,names,mark)
text(q.trait,659,y,156,grey,regular)
if new then text(if q.originCrew=="Civilian" then "Local" else C.groups[q.originCrew].label,819,y,264,colors[q.originCrew]or grey,regular)
else
local duty=t.team.duty(S.guard,q.uid)
choice("row_person"..q.uid,if duty=="down" then "First aid" elseif duty=="ready" then "Orders" else "Manage",827,y,218,if duty then gold else tone)
end
end
if offset+7<#rows then choice("next","v",343,509,754,ivory,names)end
if#rows==0 then note(if new then "No recruits yet" else "No available crew",291)end
end
if t.review and not t.rosterVisible then
local q=t.review
text(q.label.."   >   "..(if q.site>0 then "Manager" else "Reserve"),345,309,750,tone,names)
note(q.stats,350)
note(q.loss or q.cost,383,grey)
note(q.note,415,grey)
text("Net per cycle    "..q.net,345,450,750,ivory,regular)
action("post",if q.site>0 then "Confirm assignment" else "Confirm hire",1,1,501)
end
if t.msg or a.warning then note(t.msg or a.warning,552,gold)
elseif t.confirm and a.own then note("Recall "..name(S,w.bases[a.own].head).." to reserve?",555,gold)
elseif a.block and not pick then note(a.block,555,grey)
elseif pick then
text(#t.pick.." selected    /    Next  "..pick.label,342,554,422,gold,bold)
if not pick.from then choice("reserve","Hire to reserve",774,554,197,tone)end
choice("clear","Clear",974,554,118,ivory)
else
text(f.members.." members    "..f.supply.." supplies     Pressure "..f.pressure.."/10     "..f.wins.." wins     "..f.loss.." losses",342,557,756,grey,regular)
end
for n,id in ipairs(C.rivals)do
local x=340+255*((n-1)%3)
local y=616+math.floor((n-1)/3)*55
choice("gang"..id,C.groups[id].label,x,y,249,colors[id],names,t.gang==id)
end
if control then
local keys=v.buttons
control(55,843,347,if keys then keys.back else "Backspace",v.back,pink,0)
control(516,843,403,if keys then "R Stick" else "Wheel",if a.cash and a.cash.rows then "Scroll" else "Zoom",tone,.5)
control(991,843,385,if keys then keys.accept else "Enter","Select",pink,1)
end
return true
end
return W
end)()
local Emblems,MapMarkers=LocationBook.modules.emblems,LocationBook.modules.markers

local MapKey=(function()
local function drawKey(a,rect,dot,line,label,face,colors,night,white,body,muted,rule,badge)
local heading,sub,text=face(32,true),face(20),face(22,true)
label("Map Key",54,134,490,white,heading)
label("Territory owners",56,184,430,muted,sub)
label("Sites",535,184,94,muted,sub,1)
for k,id in ipairs(a.order)do
local y=238+(k-1)*49
local c=colors[id]
Emblems.draw(id,77,y,17,c,rect,dot,line)
label(a.labels[id],118,y-13,418,c,text)
label(tostring(a.counts[id]),539,y-13,89,white,text,1)
end
label("Activity",726,135,615,white,heading)
local function row(id,title,description,n)
local y=208+n*49
if id=="Bodyguard" then
Emblems.draw("Bodyguard",741,y,14,colors.Crew,rect,dot,line)
Emblems.draw("Aid",765,y,14,{1,.79,.29},rect,dot,line)
elseif id=="Home" then
Emblems.draw("Home",749,y,19,colors.Crew,rect,dot,line)
elseif id=="Intel" then
Emblems.draw("FinalChapter",749,y-2,16,colors.FinalChapter,rect,dot,line,true)
elseif id=="Target" then
Emblems.target(749,y,19,white,rect,dot,line)
elseif id=="Leader" or id=="Pinned" then
local dark={.082,.14,.18}
Emblems.mask(749,y,18,if id=="Leader" then dark else{.32,.87,1},if id=="Leader" then colors.M7 else dark,rect,dot,line)
elseif id=="Encounter" then
Emblems.draw(id,749,y,19,{1,1,1},rect,dot,line)
elseif id=="Search" or id=="Objectives" then
local color=if id=="Search" then{1,.79,.29}else{1,.57,.24}
dot(749,y,19,color)
label("?",728,y-15,42,night,face(28,true),.5)
else
badge(id,749,y,18)
end
label(title,791,y-13,214,white,text)
label(description,1011,y-12,389,body,sub)
end
row("War","Turf war","Two crews are fighting here.",0)
row("Planned","Raid tip","An attack is scheduled.",1)
row("Takeover","Takeover","Your crew is moving in.",2)
row("Home","Home","Protected from raids.",3)
row("Intel","Officer located","A pale rim marks a lead.",4)
row("Objectives","Site objectives","Finish these to claim the site.",5)
row("Search","Contract area","Search inside the yellow circle.",6)
row("Target","Target","Follow the contract marker.",7)
row("Encounter","Encounter","Move closer to find out more.",8)
row("Leader","Site leader","A mask in their crew's color.",9)
row("Pinned","Tracked site","Your selected destination.",10)
row("Bodyguard","Bodyguard","Gold cross when down. Aid in Roster.",11)
end
return drawKey
end)()

local Atlas=(function()
local actions={"GPS site","Site history","Territory history","Assign Crew"}
return function(v,rect,dot,line,label,face,heading,colors,landBands,coastline,shore,landColor,night,rule,white,muted,pink,badge,
paragraph,width,rail,listRow,signalColor,mint,gold,text,locator)
local function daub(x,y,c)
dot(x,y,6,c)
dot(x-7,y+4,2.7,c)
dot(x+4,y-6,2,c)
dot(x-6,y-6,1.4,c)
end
if v.ops then
local function icon(p,x,y,r)
if p.kind=="Operation" or p.kind=="Intel" then
local id=if p.status=="Home" then "Home" else p.owner
Emblems.draw(id,x,y,r,colors[p.owner]or muted,rect,dot,line,p.kind=="Intel")
else badge(p.kind,x,y,r,colors[p.owner])end
end
local row=v.ops[v.selected]
local battle=v.conflict and v.conflict.site==row.id and v.conflict
local kind=if battle then battle.kind else row.kind
local tone=colors[row.owner]or text
local signal=signalColor[kind]or tone
local small,sub,strong=face(20),face(23),face(28,true)
local hand,large=face(24,3),face(44,3)
local act=v.siteAction
local function tag(s,x,y,w,c,f)
if not s then return end
if width(s,f)>w then f=face(31,3)end
if width(s,f)>w then f=face(29,2)end
label(s,x,y,w,c,f)
end
local function action(i)
if i==4 and not row.owned then
return if row.owner~="Vacant" then "Order raid" else nil
end
return actions[i]
end
local function neighbor(dir,x,y)
if act then
tag(action(act+dir),x,y,451,muted,hand)
else
local p=v.ops[v.selected+dir]
if not p then return end
icon(p,x-29,y+14,11)
tag(p.site,x,y,458,muted,hand)
end
end
neighbor(-1,202,247)
neighbor(1,181,565)
if act then
tag(row.site,60,125,586,white,face(31,3))
daub(61,382,pink)
tag(action(act),91,353,554,pink,large)
local hint=if v.hint and v.hint~="" then v.hint else "GPS destination   /   "..(row.store or row.site)
paragraph(hint,94,427,530,text,sub,29,3)
else
if v.progress then
label(v.progress,57,126,611,mint,face(22,true))
label(v.exit,57,161,609,text,if width(v.exit,small)>609 then face(18)else small)
end
icon(row,69,384,25)
tag(row.site,115,353,552,pink,large)
label(row.label,117,421,398,tone,face(26,2))
label(row.distance,516,423,139,text,small,1)
label((v.first+v.selected-1).." / "..v.total,119,680,355,muted,small)
end

if v.timeline then
tag("Site history",721,136,668,white,face(31,3))
if v.lastHit then label(v.lastHit,723,188,667,muted,small)end
local first=if v.lastHit then 248 else 224
for k,r in ipairs(v.timeline)do
local y=first+(k-1)*79
local c=colors[r.owner]or muted
local current=k==1
if current then daub(739,y+18,c)else dot(739,y+18,3,c)end
local name=r.name or(if r.owner=="Vacant" then "Crew handoff" else "Leadership vacant")
label(name,767,y,466,if current then white else text,if current then strong else sub)
label(r.label,767,y+32,466,c,small)
label(if current then "Current" else r.age,1244,y+6,148,if current then mint else muted,small,1)
end
if#v.timeline==1 then label("No changes recorded here yet.",767,339,618,muted,sub)end
if v.warning then paragraph(v.warning,707,717,674,gold,sub,28,2)end
return
end

local project=locator(1030,160,366,495,1.18)
if not act then
local hx,hy
for id,s in ipairs(v.sites)do
if s.retired or id==row.id or(v.known and not v.known[id])then continue end
local x,y=project(s)
if v.conflict and id==v.conflict.site then hx,hy=x,y
else
dot(x,y,4,night)
dot(x,y,2.9,if v.owners then colors[v.owners[id]]or muted else muted)
end
end
if hx then
local sx,sy=project(v.sites[row.id])
if(hx-sx)^2+(hy-sy)^2>35^2 then badge(v.conflict.kind,hx,hy,12)end
end
end
local sx,sy=project(v.sites[row.id])
if battle then dot(sx,sy,24,signal)end
dot(sx,sy,21,night)dot(sx,sy,19,white)
if battle then badge(kind,sx,sy,15,tone)else icon(row,sx,sy,15)end

if battle then
local when=if battle.overtime then "Turf war   /   Fighting continues"
elseif battle.kind=="War" then "Turf war   /   "..battle.time.." remaining"
elseif battle.wait and battle.wait~="" then "Raid at "..battle.time..", "..battle.wait else "Raid pending"
paragraph(when,695,158,327,signal,face(24,true),28,3)
local function side(top,role,group,count)
label(role,695,top,163,muted,small)
if count then label(count.." standing",855,top,161,text,small,1)end
tag(group,695,top+29,323,white,hand)
end
side(277,"ATTACKING",battle.attacker,battle.attackers)
side(401,"DEFENDING",battle.defender,battle.defenders)
paragraph(row.leader,695,495,325,text,small,24,3)
else
local pending=row.owner=="Vacant"
local objective=kind=="Objectives"
local status=if kind=="Takeover" then(if pending then "Handoff pending" else "Claim on exit")else row.status
if row.timing and row.timing~="" then status..="   /   "..row.timing end
if act then label(row.label,695,176,327,tone,face(26,2))end
if status~="" then paragraph(status,695,221,326,signal,sub,27,3)end
label(if objective then "SITE OBJECTIVES" elseif pending then "CREW ARRIVES" else "SITE LEADER",
695,321,326,muted,small)
if objective then
paragraph(row.leader,695,360,321,white,sub,29,5)
else
local role,name=row.leader:match("^(.-)%s+/%s+(.+)$")
local vacant=role=="Vacant"
local primary=if vacant then role else name or row.leader
local y=paragraph(primary,695,355,321,white,strong,32,3)
if role then label(if vacant then name else role,695,y+8,322,muted,sub)
elseif primary=="Officer unidentified" and kind~="Takeover" then
paragraph("Question a member of this group for a lead.",695,y+8,322,muted,small,24,3)
end
end
end
label("$"..row.rate.." per cycle",695,605,325,mint,face(26,2))
if act then label(row.distance,695,644,320,muted,small)end
if v.warning then paragraph(v.warning,695,704,686,gold,sub,28,2)
elseif act and v.progress and(kind=="Takeover" or kind=="Objectives")then
label(v.progress,62,665,586,mint,face(22,true))
label(v.exit,62,702,595,text,small)
end
return
end
local a=v.atlas
local small,body,caption=face(20),face(22,true),face(20,true)
local function x(u)return 70+1.65*u end
local function y(u)return 137+1.65*u end
for _,b in ipairs(landBands)do rect(x(b[1]),y(b[2]),1.65*b[3],5.6,landColor)end
for _,p in ipairs(coastline)do
for j=3,#p,2 do line(x(p[j-2]),y(p[j-1]),x(p[j]),y(p[j+1]),shore,1.6)end
end
label("Leonida",54,154,200,white,face(28,true))
label(a.sites.." operations",54,192,209,muted,small)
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
line(533,733,596.525,733,muted,2)
line(533,726,533,734,muted,2)
line(596.525,726,596.525,734,muted,2)
local raidX,raidY,siteX,siteY
for i,s in ipairs(v.sites)do
if s.retired or(v.known and not v.known[i])then continue end
local u=x(152+(s.x+2722)*.01925)
local z=y(190+(1084-s.y)*.01925)
if v.conflict and v.conflict.site==i then raidX,raidY=u,z end
if i==a.selectedSite then siteX,siteY=u,z end
local focus=not a.selectedSite and a.selectedOwner==a.owners[i]
if a.moves[i]>0 then dot(u,z,if focus then 11 else 10,white)end
dot(u,z,if focus then 9 else 8,night)
local tone=if a.selectedOwner and a.selectedOwner~=a.owners[i]then muted else colors[a.owners[i]]
dot(u,z,if focus then 7.5 elseif a.selectedOwner then 5.5 else 6.5,tone)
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
label(if n>0 then transfers..across elseif a.partial then "No takeovers on record" else "No sites have changed hands",718,203,668,white,face(24,true))
local note
if a.peak>=2 then
note=(if a.ties>1 then a.ties.." sites tied" else v.sites[a.hot].label).."   /   "..a.peak.." takeovers"..(if a.ties>1 then " each" else "")
elseif a.counts.Vacant>0 then
note="Awaiting a new owner   /   "..a.counts.Vacant
else
note="Site ownership at the start of the campaign and today"
end
label(note,718,242,670,muted,small)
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
if a.selectedOwner==id then daub(696,z+13,c)end
if Emblems then Emblems.draw(id,728,z+13,12,c,rect,dot,line)else dot(729,z+14,6.5,c)end
label(a.labels[id],748,z,281,c,if id=="Crew" then body else face(23))
label(tostring(first),1036,z,84,muted,small,1)
for j=0,now-1 do
dot(1150+8*(j%10),z+4+7*math.floor(j/10)+j%2,2.5,c)
end
label(tostring(now),1236,z,48,white,body,1)
label(if diff==0 then "0" else string.format("%+d",diff),1300,z,85,
if diff>0 then colors.Crew elseif diff<0 then loss else muted,if diff==0 then small else body,1)
end
if a.selectedSite then
label(v.sites[a.selectedSite].label,718,736,440,white,body)
label(a.labels[a.selectedOwner],1158,736,230,colors[a.selectedOwner],small,1)
else
label(if a.partial then "Earlier transfers are missing from this save." else "A takeover counts once the new owner moves in.",718,736,670,muted,small)
end
end
end)()

local Services=(function()
local service={}
function service.targetReady(call,state,h)
if state.camera==nil then
state.camera=call("CAMERA::IS_GAMEPLAY_CAM_RENDERING","->b")==true
end
local t=state.clock or 0
if not state.camera then state.resumeAt=t+500 return false end
if state.resumeAt and t<state.resumeAt and t>=state.resumeAt-500 then return false end
state.resumeAt=nil
return type(h)=="string" and#h==16 and h~=string.rep("\0",16)
and call("ENTITY::DOES_ENTITY_EXIST","h->b",h)==true
and call("ENTITY::IS_ENTITY_A_PED","h->b",h)==true
and call("ENTITY::IS_ENTITY_DEAD","h->b",h)==false
and call("PED::IS_PED_READY_TO_RENDER","h->b",h)==true
end

function service.waitFor(rt,log,reason)
rt.warmTime=0
if rt.settled or rt.ready then return end
rt.waitReasons=rt.waitReasons or{}
if not rt.waitReasons[reason]then
rt.waitReasons[reason]=true
log("Waiting for free roam / "..reason)
end
end

function service.interruption(vise,call)
if service.busy(vise)then return "mission or transition" end
if call("ANIMSCENE::_IS_CUTSCENE_PLAYING","->b")then return "cutscene" end
if call("CAMERA::IS_SCREEN_FADED_OUT","->b")then return "screen faded out" end
return nil
end

function service.settled(rt,call,me,delta,seconds,log)
if seconds==0 or rt.settled then return true end
if rt.warming~=me then
if rt.warming then service.waitFor(rt,log,"player changed")end
rt.warming=me rt.warmTime=0
end
if call("CAMERA::IS_GAMEPLAY_CAM_RENDERING","->b")==false then
service.waitFor(rt,log,"gameplay camera inactive")
return false
end
rt.warmTime+=math.min(delta,.125)
rt.settled=rt.warmTime>=seconds
return rt.settled
end
local function integer(n)
return type(n)=="number" and n>=0 and n<=2147483647 and n%1==0
end

function service.busy(vise)
if vise.story and vise.story.is_mission_active then
local ok,flag=pcall(vise.story.is_mission_active)
if ok and type(flag)=="boolean" then return flag end
end
if vise.gameui and vise.gameui.mission_flag then
local ok,flag=pcall(vise.gameui.mission_flag)
return ok and flag==true
end
return false
end

function service.population(rt,call,exists,closest,log)
local kind,tries,check=nil,0,0
local function nearby(k,x,y,z,r,offset,limit)
local set=call("ITEMSETS::CREATE_ITEMSET","b->i32",true)
if not integer(set)then return nil end
local ok,list,page,total=pcall(function()
local size=call("ENTITY::_GET_ENTITIES_NEAR_POINT","v3,f32,i32,i32->i32",x,y,z,r,set,k)
if not integer(size)then return nil end
local n=call("ITEMSETS::GET_ITEMSET_SIZE","i32->i32",set)
if not integer(n)or n>24 then return nil end
local rows,seen={},{}
local count=if limit then math.min(limit,n)else n
for i=0,count-1 do
local slot=if limit then(offset+i)%n else i
local item=call("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET","i32,i32->i32",slot,set)
if type(item)~="number" then return nil end
local h=call("MISC::_GET_PED_FROM_INDEXED_ITEM","i32->h",item)
if h and not seen[h]and exists(h)then
seen[h]=true
table.insert(rows,h)
end
end
if limit then return rows,if n>0 then(offset+count)%n else 0,n end
return rows
end)
call("ITEMSETS::DESTROY_ITEMSET","i32->",set)
if ok and list then
if limit then return list,page,total end
return list
end
end
local function candidates(x,y,z,r,offset,limit)
if not kind or not rt.ready or r<=0 or r>16 then return nil end
if limit and(not integer(offset)or not integer(limit)or limit<1 or limit>24)then return nil end
return nearby(kind,x,y,z,r,offset,limit)
end
local function collect(x,y,z,r)
local rows=candidates(x,y,z,r)
if rows then return rows end
local h=closest(x,y,z,r,true)
return if h then{h}else{}
end
rt.candidates=candidates
rt.testPopulation=function(t)
if kind or tries>=4 or t<check or not rt.ready or not rt.me then return end
tries+=1
check=t+(if tries%2==0 then 8 else .4)
local k=if tries%2==1 then 1 else 3
local rows=nearby(k,rt.x,rt.y,rt.z,5)
if rows and table.find(rows,rt.me)then
kind=k
rt.asyncCandidates=collect
log("Nearby ped index verified / "..kind)
elseif tries==4 then
log("Nearby ped index unavailable. Using the existing search.")
end
end
end

local leads={["0X6B13B6B43F959856"]=true,["0XFBF1DAE41545B75D"]=true,
["0XB7431D4F0C0A634F"]=true,["0XA6B910D64A400959"]=true}
local function storyActor(call,h)
if not h or call("PLAYER::PLAYER_PED_ID","->h")~=h then return false end
local model=call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
return type(model)=="string" and leads[model:upper()]==true
end
function service.quote(vise,call,h)
local native=vise.native
if not vise.story or not native or not native.resolve then return nil end
for _,name in ipairs({"VISE::_BANK_ROOM","VISE::_BANK_CREDIT","VISE::_GET_BANK_BALANCE"})do
local ok,id=pcall(native.resolve,name)
if not ok or not id then return nil end
end
if not storyActor(call,h)then return{limit=0,reason="unavailable"}end
local room=call("VISE::_BANK_ROOM","->i64")
local before=call("VISE::_GET_BANK_BALANCE","u32->i64",0)
if not integer(room)or not integer(before)then return{limit=0,reason="unavailable"}end
local limit=math.max(0,room)
return{actor=h,limit=limit,before=before,reason=if limit==0 then "full" else nil}
end
function service.deposit(q,req,call,validSlot)
local r={id=req.id,amount=0,status=q.reason or "unavailable"}
if q.reason or req.amount>q.limit or not validSlot()or not storyActor(call,q.actor)then return r end
if call("VISE::_GET_BANK_BALANCE","u32->i64",0)~=q.before then return r end
r.before=q.before
r.status="uncertain"
local n=call("VISE::_BANK_CREDIT","i64->i64",req.amount)
if not validSlot()or not storyActor(call,q.actor)then return r end
local after=call("VISE::_GET_BANK_BALANCE","u32->i64",0)
if n==-1 and after==q.before then
r.status="unavailable"
elseif integer(n)and n<=req.amount and after==q.before+n then
r.amount=n r.after=after
r.status=if n==0 then "full" else "paid"
elseif after==q.before then r.due=n end
return r
end

local greetings={
Bold="Back again? Take a good look. I'm still here.",
Cautious="Keep your hands where I can see them.",
Hotheaded="You've got some nerve showing up here.",
Loyal="My people remember you, too.",
Resourceful="We could both use a clean way out."
}
function service.recognize(vise,rt,p,name,status,withFriend)
if not vise.subtitle or not vise.subtitle.show then return end
local line=if status=="Ally" then "Good to see you on your feet."
elseif status=="Truce" then "We had a deal. Let's keep it."
elseif withFriend then "Easy. You remember who I told you about?"
elseif p.tier then greetings[p.trait]or "I know that face. You remember mine?"
else "Wait. I know you."
local ok,id=pcall(vise.subtitle.show,name.."   "..line,3300)
if ok and type(id)=="number" and id>0 then rt.subtitle=id end
end
function service.silence(vise,rt)
if rt.subtitle and vise.subtitle and vise.subtitle.clear then pcall(vise.subtitle.clear,rt.subtitle)end
rt.subtitle=nil
end

function service.calm(w,rt,ui,call)
if ui.open or ui.talk or w.t<(rt.calmAt or 0)then return false end
local me=rt.me
if(call("PLAYER::GET_PLAYER_WANTED_LEVEL","h->i32",me)or 0)>0
or call("PED::IS_PED_SHOOTING","h->b",me)==true
or call("PED::IS_PED_IN_MELEE_COMBAT","h->b",me)==true
or(call("PED::COUNT_PEDS_IN_COMBAT_WITH_TARGET_WITHIN_RADIUS","h,v3,f32,i32->i32",me,rt.x,rt.y,rt.z,150,0)or 0)>0 then
rt.calmAt=w.t+4
return false
end
return true
end

function service.clearOfHunt(rt,x,y)
local q=rt.huntZone
return not q or(q.x-x)^2+(q.y-y)^2>70^2
end
function service.combine(hunt,visit)
if not visit then return hunt end
local group=table.clone(hunt)
group.roaming=visit
group.actors=table.clone(hunt.actors)
for _,a in ipairs(visit.actors)do table.insert(group.actors,a)end
if visit.e.quiet then group.e=table.clone(hunt.e)group.e.quiet=true end
return group
end

local function streetRange(w,nearSite)
local roll=((w.rng or 0)%997*281+math.floor(w.t)*181)%997
local r=if roll<150 then 30+roll%18 elseif roll<400 then 48+roll%24 else 72+roll%29
return if nearSite then 30+(r-30)*.4 else r
end
function service.streetSpots(rt,w,field,nearSite,walkable,clear,outing,block)
if block and#block.anchors==0 then return{}end
local points={}
for _,p in ipairs(rt.civilianSites or{})do
local d=(rt.x-p.x)^2+(rt.y-p.y)^2+(rt.z-p.z)^2
if w.t-p.t<=90 and d>=25^2 and d<=(if nearSite then 60 else 105)^2
and math.abs(rt.z-p.z)<6 and(not block or block.supports(p))then table.insert(points,p)end
end
if field and#points<2 then return{}end
local plan=if field then outing(w)else nil
local offset=if plan then math.floor(math.abs(plan.ax*31+plan.by))else math.floor(w.t)
local spots={}
local target=if field then nil else streetRange(w,nearSite)
local best,delta=1,math.huge
local function add(p)
if not p or not service.clearOfHunt(rt,p.x,p.y)then return end
local diff
if target then
local d=math.sqrt((p.x-rt.x)^2+(p.y-rt.y)^2)
if d<25 or d>(if nearSite then 60 else 105)then return end
diff=math.abs(d-target)
end
for _,q in ipairs(spots)do
if(p.x-q.x)^2+(p.y-q.y)^2+(p.z-q.z)^2<3.2^2 then return end
end
if clear(p)then
table.insert(spots,p)
if diff and diff<delta then best,delta=#spots,diff end
end
end
local function candidate(x,y,z)
local p=walkable(x,y,z,nil,"roam")
if not p and block then
p=walkable(x,y,z,nil,"mesh")
if not p or(x-p.x)^2+(y-p.y)^2>3^2 or math.abs(z-p.z)>1.2 then return end
end
if not p or math.abs(rt.z-p.z)>=3 or(block and not block.supports(p))then return end
local ground=walkable(p.x,p.y,p.z,nil,"huntGround")
if ground and math.abs(rt.z-ground.z)<3 and math.abs(ground.z-p.z)<1.2 then add(ground)end
end
for n=1,math.min(14,#points)do
local p=points[1+(offset+n)%#points]
if field then add(walkable(p.x,p.y,p.z))
else candidate(p.x,p.y,p.z)end
end
if block and(#spots<3 or delta>8)then
local bestAnchor,bestError=nil,math.huge
for _,a in ipairs(block.anchors)do
local error=math.abs(math.sqrt((a.x-rt.x)^2+(a.y-rt.y)^2)-target)
if error<bestError then bestAnchor,bestError=a,error end
end
for n=1,8 do
local a=if n<=4 then bestAnchor else block.anchors[1+(n+offset)%#block.anchors]
local angle=offset+n*1.570796
local r=if n<=4 then 11 else a.r*.74
candidate(a.x+math.cos(angle)*r,a.y+math.sin(angle)*r,a.z)
if#spots>=4 and delta<=8 then break end
end
end
if target and(#spots<3 or delta>8)then
for n=1,8 do
local angle=offset+n*.785398
local r=if n<=5 then target elseif n==6 then 55 elseif n==7 then 43 else 33
local x,y=rt.x+math.cos(angle)*r,rt.y+math.sin(angle)*r
if not block or block.supports({x=x,y=y,z=rt.z})then candidate(x,y,rt.z)end
if#spots>=4 and delta<=8 then break end
end
end
if best>1 then spots[1],spots[best]=spots[best],spots[1]end
return spots,plan
end
service.moves={
["ENTITY::SET_ENTITY_COORDS_NO_OFFSET"]=true,["PED::SET_PED_INTO_VEHICLE"]=true,
["TASK::TASK_ENTER_VEHICLE"]=true,["TASK::TASK_LEAVE_ANY_VEHICLE"]=true,
["TASK::TASK_GO_TO_ENTITY"]=true,["TASK::TASK_GO_TO_COORD_ANY_MEANS"]=true,
["PED::REVIVE_INJURED_PED"]=true,["ENTITY::DELETE_ENTITY"]=true,
["ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED"]=true,["OBJECT::DELETE_OBJECT"]=true
}
function service.positions()
local xs,ys,zs={},{},{}
local active=false
local p={}
function p.open()active=true end
function p.clear()
table.clear(xs)table.clear(ys)table.clear(zs)
active=false
end
function p.forget(h)
if type(h)=="string" then
zs[h]=nil
elseif active then
table.clear(zs)
end
end
function p.bind(call)
return function(h)
local z=zs[h]
if z~=nil then return xs[h],ys[h],z end
local x,y,v=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
if type(x)~="number" or type(y)~="number" or type(v)~="number"
or not(math.abs(x)+math.abs(y)+math.abs(v)<math.huge)then return nil end
if active and type(h)=="string" then
xs[h],ys[h],zs[h]=x,y,v
end
return x,y,v
end
end
return p
end
function service.decoratePeople(v,w,S,C,crew,journal,people,news,figure,classic)
for i,p in ipairs(v.people)do
local hire=p.owner==crew and S.crew.find(w,p.uid)
if i==v.selected and p.role=="Contract target" then p.life=S.hunts.life(p.name)end
p.name=S.displayName(hire or p)
if i~=v.selected and not classic then continue end
p.group=if C.groups[p.owner]then C.groups[p.owner].label else p.owner
p.age=if w.t-p.t<60 then "Just now" else math.floor((w.t-p.t)/60).." min ago"
local record=journal:detail(p.uid)
if i~=v.selected then
if record and record.outcome then p.report={outcome=record.outcome}end
continue
end
p.report=figure.details(record,figure.subject(p))
if not p.report and people.poses[p.uid]then p.report={pose=people.poses[p.uid]}end
p.waiting=people.injury(p.uid)
p.sighting=news and news.notes(p.uid)
p.where=if C.sites[p.site]then(if S.mapKnown(w,p.site)then C.sites[p.site].label else "Location unknown")
elseif p.sighting and p.status=="Seen" then p.sighting.where else "Street"
end
end
return service
end)()

local Launcher=(function()
return function(vise,log)
local self={}
local id,key,owner,clicked
local retry,reported=0,false
local lastPoll,wasReady
local function invoke(fn,...)
if type(fn)~="function" then return nil end
local ok,v,why=pcall(fn,...)
if ok then return v,why end
return nil,v
end
local function pending(why)
if not reported then
reported=true
log("Phone shortcut pending / "..tostring(why))
end
end
local function add(g,p,now)
retry=now+3000
if not(p.app_add and p.app_poll and p.app_remove and g.picture_load)then return end
if not key then
local k,why=invoke(g.picture_load,"InPerpetuityWalls/king.png","InPerpetuityPhone")
if not((type(k)=="string" and k~="" and not k:match("^0[xX]0+$"))or(type(k)=="number" and k~=0))then
pending(why)return
end
key=k
end
local n,why=invoke(p.app_add,"InPerpetuity","Perpetuity",key)
if type(n)~="number" or n<=0 then
if why=="not_found" or why=="game ui bridge changed" then
invoke(g.picture_release,key)
key=nil
end
pending(why)return
end
id=n reported=false
log("Phone shortcut registered / "..id)
end
function self.poll(now,ready)
local g=vise.gameui
local p=g and g.phone
if not p then return end
if not id and ready and now>=retry then add(g,p,now)end
if not id then return end
if lastPoll and wasReady==ready and now>=lastPoll and now-lastPoll<4 then return end
lastPoll,wasReady=now,ready
local opened,why=invoke(p.app_poll,id)
if opened==id then
lastPoll=nil
clicked=true
local state=invoke(p.screen_state)
if type(state)=="table" and(state.home_active==false or
(state.overlay_token~=id and(state.native_overlay_busy==true or
(state.overlay_token and state.overlay_token~=0))))then return end
return true
elseif why=="not_found" or why=="game ui bridge changed" then
self.finish(false)
id=nil lastPoll=nil retry=now+1000
end
end
function self.claim()
if not clicked or not id then return end
owner=id
invoke(vise.gameui.phone.overlay_set,id,true,"Perpetuity")
end
function self.finish(visible)
local token=owner or(clicked and id)
if token and not(visible and owner)then
local p=vise.gameui and vise.gameui.phone
if p then invoke(p.overlay_set,token,false,"Perpetuity")end
owner=nil
end
clicked=nil
end
function self.unload()
self.finish(false)
local g=vise.gameui
if id and g and g.phone then invoke(g.phone.app_remove,id)end
if key and g then invoke(g.picture_release,key)end
key=nil id=nil lastPoll=nil retry=0
end
return self
end
end)()

local PauseWall=(function()
local M={}

function M.elapsed(rt,t,dt)
local last=rt.wallClock
rt.wallClock=t
if dt>0 or not last or not t then return dt end
return math.clamp((t-last)/1000,0,.15)
end

function M.hold(rt,w,open,call)
local held=rt.wallHeld
rt.wallHeld=open and rt.started or nil
if not held and not rt.wallHeld then return false end
local cal=call("CLOCK::_GET_SECONDS_SINCE_BASE_YEAR","->i32")
if type(cal)=="number" and(not w.lastCalendar or cal>=w.lastCalendar)then
local gap=cal-(w.lastCalendar or cal)
if w.payAt then w.payAt+=gap end
if w.plan and w.plan.at then w.plan.at+=gap end
w.lastCalendar=cal
end
return rt.wallHeld==true,held==true
end

return M
end)()

return{localNews=LocalNews,chronicle=Chronicle,activity=Activity,contracts=Contracts,mail=Mail,controller=modules.controller,control=ControlPass,crewWall=CrewWall,hunts=Hunts,huntParty=HuntParty,search=Search,assault=Assault,sight=Sight,inbox=Inbox,crewPanel=CrewPanel,raid=Raid,team=Team,emblems=Emblems,mapKey=MapKey,atlas=Atlas,mapMarkers=MapMarkers,services=Services,launcher=Launcher,pauseWall=PauseWall}
